import Foundation
import Metal
import Darwin

enum NeuralEngineError: Error, CustomStringConvertible {
    case invalidParameters(String)
    case invalidCSR(String)
    case invalidRuntime(String)
    case metalUnavailable(String)

    var description: String {
        switch self {
        case .invalidParameters(let message), .invalidCSR(let message),
             .invalidRuntime(let message), .metalUnavailable(let message): return message
        }
    }
}

struct LIFParameters: Equatable {
    static let reversal_drive_epsilon: Float = 1e-6

    var dt: Float = 0.001
    var restingPotential: Float = -65
    var resetPotential: Float = -65
    var threshold: Float = -50
    var membraneTimeConstant: Float = 0.020
    var refractorySteps: Int = 2
    var synapsesEnabled: Bool = false
    var synapse_current_per_count: Float = 1.0
    var excitatory_reversal: Float = 0
    var inhibitory_reversal: Float = -80
    var conductance_reversal_enabled: Bool = false
    var split_conductance_enabled: Bool = false
    var synaptic_tau: Float = 0
    var synapse_weight_cap: Float = 0

    var one_count_threshold_current: Float {
        (threshold - restingPotential) / dt
    }

    var one_millivolt_event_current: Float { 1 / dt }

    /// 0 means this-step current is discarded after the update (live default).
    var synaptic_decay_factor: Float {
        synaptic_tau > 0 ? exp(-dt / synaptic_tau) : 0
    }

    func validate() throws {
        let values = [
            dt,
            restingPotential,
            resetPotential,
            threshold,
            membraneTimeConstant,
            synapse_current_per_count,
            excitatory_reversal,
            inhibitory_reversal,
            synaptic_tau,
            synapse_weight_cap
        ]
        guard values.allSatisfy({ $0.isFinite }), dt > 0, membraneTimeConstant > 0,
              threshold > resetPotential, refractorySteps >= 0,
              synapse_current_per_count >= 0,
              synaptic_tau >= 0,
              synapse_weight_cap >= 0,
              excitatory_reversal > restingPotential,
              inhibitory_reversal < restingPotential else {
            throw NeuralEngineError.invalidParameters(
                "LIF parameters must be finite, dt/tau positive, threshold above reset, " +
                "refractory non-negative, synapse current conversion non-negative, " +
                "synaptic tau non-negative, " +
                "and reversal potentials on opposite sides of rest")
        }
    }

    /// CUBA explicit Euler unless reversal is on *and* a stored synaptic
    /// current is present. Sensory injection stays a current; only the
    /// synaptic term is converted to rest-matched g*(E_syn-V).
    ///
    /// When split conductance is on, `synaptic_current` is the excitatory
    /// magnitude and `inhibitory_current` is the inhibitory magnitude, so
    /// mixed input can occupy both reversals in one step. When split is
    /// off, `synaptic_current` is the signed net CUBA current and
    /// `inhibitory_current` is ignored.
    func integrate_membrane(
        voltage: Float,
        synaptic_current: Float,
        inhibitory_current: Float = 0,
        injection: Float) -> Float {
        if split_conductance_enabled, conductance_reversal_enabled,
           synaptic_current != 0 || inhibitory_current != 0 {
            let g_exc = max(synaptic_current, 0) / max(
                excitatory_reversal - restingPotential,
                Self.reversal_drive_epsilon)
            let g_inh = max(inhibitory_current, 0) / max(
                restingPotential - inhibitory_reversal,
                Self.reversal_drive_epsilon)
            let decay = 1 / membraneTimeConstant + g_exc + g_inh
            let drive = restingPotential / membraneTimeConstant
                + g_exc * excitatory_reversal
                + g_inh * inhibitory_reversal
                + injection
            return (voltage + dt * drive) / (1 + dt * decay)
        }
        if conductance_reversal_enabled, synaptic_current != 0 {
            var g_exc: Float = 0
            var g_inh: Float = 0
            if synaptic_current > 0 {
                g_exc = synaptic_current / max(
                    excitatory_reversal - restingPotential,
                    Self.reversal_drive_epsilon)
            } else {
                g_inh = (-synaptic_current) / max(
                    restingPotential - inhibitory_reversal,
                    Self.reversal_drive_epsilon)
            }
            let decay = 1 / membraneTimeConstant + g_exc + g_inh
            let drive = restingPotential / membraneTimeConstant
                + g_exc * excitatory_reversal
                + g_inh * inhibitory_reversal
                + injection
            return (voltage + dt * drive) / (1 + dt * decay)
        }
        let stored = split_conductance_enabled
            ? synaptic_current - inhibitory_current
            : synaptic_current
        let leak = (restingPotential - voltage) / membraneTimeConstant
        return voltage + dt * (leak + injection + stored)
    }
}

struct SensoryInput: Equatable, Codable {
    let index: Int
    let current: Float
}

struct MotorReadout: Equatable, Codable {
    let index: Int
    let spike: Bool
    let membrane: Float
}

struct CSRGraph {
    let indptr: [Int]
    let indices: [Int]
    let weights: [Float]

    var nodeCount: Int { indptr.count - 1 }
    var edgeCount: Int { indices.count }

    init(indptr: [Int], indices: [Int], weights: [Float]) throws {
        guard indptr.count >= 1, indptr.first == 0,
              indices.count == weights.count,
              indptr.last == indices.count else {
            throw NeuralEngineError.invalidCSR("CSR shape mismatch")
        }
        for i in 1..<indptr.count {
            guard indptr[i] >= indptr[i - 1] else {
                throw NeuralEngineError.invalidCSR("CSR indptr is not monotonic")
            }
        }
        let n = indptr.count - 1
        for (i, index) in indices.enumerated() {
            guard index >= 0 && index < n else {
                throw NeuralEngineError.invalidCSR("CSR index out of range at edge \(i)")
            }
            guard weights[i].isFinite && weights[i] > 0 else {
                throw NeuralEngineError.invalidCSR("CSR weight is not finite and positive at edge \(i)")
            }
        }
        self.indptr = indptr
        self.indices = indices
        self.weights = weights
    }

    /// Probe-only CSR scan: list all edges whose target equals `target`.
    func incoming_edges(target: Int) throws -> [(source: Int, weight: Float)] {
        let n = nodeCount
        guard target >= 0, target < n else {
            throw NeuralEngineError.invalidCSR(
                "incoming_edges: target \(target) is out of range [0, \(n))")
        }
        var edges: [(source: Int, weight: Float)] = []
        for source in 0..<n {
            let start = indptr[source]
            let end = indptr[source + 1]
            for edge in start..<end {
                if indices[edge] == target {
                    edges.append((source: source, weight: weights[edge]))
                }
            }
        }
        return edges
    }

    /// Probe-only CSR filter: for each key in `allowed`, keep only listed targets.
    /// Empty set zeroes that source out-degree. Sources not in `allowed` are unchanged.
    func restricting_outgoing(allowed: [Int: Set<Int>]) throws -> CSRGraph {
        let n = nodeCount
        for source in allowed.keys {
            guard source >= 0, source < n else {
                throw NeuralEngineError.invalidCSR(
                    "restricting_outgoing: source \(source) is out of range [0, \(n))")
            }
        }
        var new_indices: [Int] = []
        var new_weights: [Float] = []
        var new_indptr = [0]
        for source in 0..<n {
            let start = indptr[source]
            let end = indptr[source + 1]
            if let targets = allowed[source] {
                if !targets.isEmpty {
                    for target in targets.sorted() {
                        var found = false
                        for edge in start..<end {
                            if indices[edge] == target {
                                new_indices.append(target)
                                new_weights.append(weights[edge])
                                found = true
                                break
                            }
                        }
                        guard found else {
                            throw NeuralEngineError.invalidCSR(
                                "restricting_outgoing: source \(source) has no edge to target \(target)")
                        }
                    }
                }
            } else {
                for edge in start..<end {
                    new_indices.append(indices[edge])
                    new_weights.append(weights[edge])
                }
            }
            new_indptr.append(new_indices.count)
        }
        return try CSRGraph(indptr: new_indptr, indices: new_indices, weights: new_weights)
    }

    /// Probe-only CSR filter: keep only `source` edges whose target is in `targets`.
    /// All other sources are copied unchanged. Empty `targets` zeroes `source` out-degree.
    func restricting_outgoing(source: Int, to targets: Set<Int>) throws -> CSRGraph {
        let n = nodeCount
        guard source >= 0, source < n else {
            throw NeuralEngineError.invalidCSR(
                "restricting_outgoing: source \(source) is out of range [0, \(n))")
        }
        return try restricting_outgoing(allowed: [source: targets])
    }

    /// Probe-only CSR filter: for each `source` in `sources`, drop edges to `targets`
    /// and keep all other outgoing edges. Sources not in `sources` are unchanged.
    /// Sources with no edge to any `targets` member are omitted from the allowed map.
    func restricting_outgoing_except(sources: Set<Int>, targets: Set<Int>) throws -> CSRGraph {
        let n = nodeCount
        for source in sources {
            guard source >= 0, source < n else {
                throw NeuralEngineError.invalidCSR(
                    "restricting_outgoing_except: source \(source) is out of range [0, \(n))")
            }
        }
        var allowed: [Int: Set<Int>] = [:]
        for source in sources {
            let start = indptr[source]
            let end = indptr[source + 1]
            var keep = Set<Int>()
            var had_dropped_target = false
            for edge in start..<end {
                let target = indices[edge]
                if targets.contains(target) {
                    had_dropped_target = true
                } else {
                    keep.insert(target)
                }
            }
            if had_dropped_target {
                allowed[source] = keep
            }
        }
        return try restricting_outgoing(allowed: allowed)
    }
}

struct LIFStepOutput: Equatable {
    let spikes: [Bool]
    let membrane: [Float]
    let readout: [MotorReadout]
}

struct PendingInputSummary: Equatable {
    let finite: Bool
    let nonZeroCount: Int
    let sum: Double
}

struct CPULIFSnapshot: Equatable, Codable {
    let membrane: [Float]
    let refractory: [Int]
    let spikes: [Bool]
    let currentInput: [Float]
    let nextInput: [Float]
    let currentInhibitory: [Float]
    let nextInhibitory: [Float]
    let active: [Bool]
}

/// Deterministic Float32 oracle. Step order is: consume current input; leak/integrate;
/// threshold/reset/refractory; propagate this step's spikes through outgoing CSR into
/// next input; swap input buffers.
final class CPULIFEngine {
    static let max_delay_taps = 64
    let graph: CSRGraph
    let parameters: LIFParameters
    let source_signs: [Float]
    let graded: [Bool]
    let graded_release_gain: Float
    let delay_taps: [Int]
    let decay_factors: [Float]
    private(set) var membrane: [Float]
    private(set) var refractory: [Int]
    private(set) var spikes: [Bool]
    private var currentInput: [Float]
    private var nextInput: [Float]
    private var currentInhibitory: [Float]
    private var nextInhibitory: [Float]
    private var active: [Bool]
    private var spike_history: [UInt8]
    private var history_head: Int

    init(graph: CSRGraph, parameters: LIFParameters = LIFParameters(), initialMembrane: Float? = nil,
         activeMask: [Bool]? = nil, source_signs: [Float]? = nil,
         graded_indices: Set<Int>? = nil, graded_release_gain: Float = 1,
         delay_taps: [Int]? = nil, synaptic_taus: [Float]? = nil) throws {
        try parameters.validate()
        if let mask = activeMask, mask.count != graph.nodeCount {
            throw NeuralEngineError.invalidParameters("active mask length does not match node count")
        }
        let resolved_source_signs = source_signs ??
            Array(repeating: Float(1), count: graph.nodeCount)
        guard resolved_source_signs.count == graph.nodeCount,
              resolved_source_signs.allSatisfy({
                  $0.isFinite && ($0 == 1 || $0 == -1)
              }) else {
            throw NeuralEngineError.invalidParameters(
                "source signs must contain exactly one finite +1 or -1 value per node")
        }
        let graded_set = graded_indices ?? Set<Int>()
        guard graded_set.allSatisfy({ $0 >= 0 && $0 < graph.nodeCount }),
              graded_release_gain.isFinite, graded_release_gain >= 0 else {
            throw NeuralEngineError.invalidParameters(
                "graded indices must be in range and release gain finite non-negative")
        }
        self.graph = graph
        self.parameters = parameters
        self.source_signs = resolved_source_signs
        self.graded = (0..<graph.nodeCount).map { graded_set.contains($0) }
        self.graded_release_gain = graded_release_gain
        let resolved_delays = delay_taps ?? Array(repeating: 0, count: graph.nodeCount)
        guard resolved_delays.count == graph.nodeCount,
              resolved_delays.allSatisfy({ $0 >= 0 && $0 < Self.max_delay_taps }) else {
            throw NeuralEngineError.invalidParameters(
                "delay taps must contain exactly one 0..<max value per node")
        }
        self.delay_taps = resolved_delays
        let resolved_taus = synaptic_taus ?? Array(
            repeating: parameters.synaptic_tau, count: graph.nodeCount)
        guard resolved_taus.count == graph.nodeCount,
              resolved_taus.allSatisfy({ $0.isFinite && $0 >= 0 }) else {
            throw NeuralEngineError.invalidParameters(
                "synaptic taus must contain exactly one finite non-negative value per node")
        }
        self.decay_factors = resolved_taus.map {
            parameters.synapsesEnabled && $0 > 0 ? exp(-parameters.dt / $0) : 0
        }
        let initial = initialMembrane ?? parameters.restingPotential
        guard initial.isFinite else { throw NeuralEngineError.invalidParameters("initial membrane must be finite") }
        self.membrane = Array(repeating: initial, count: graph.nodeCount)
        self.refractory = Array(repeating: 0, count: graph.nodeCount)
        self.spikes = Array(repeating: false, count: graph.nodeCount)
        self.currentInput = Array(repeating: 0, count: graph.nodeCount)
        self.nextInput = Array(repeating: 0, count: graph.nodeCount)
        self.currentInhibitory = Array(repeating: 0, count: graph.nodeCount)
        self.nextInhibitory = Array(repeating: 0, count: graph.nodeCount)
        self.active = activeMask ?? Array(repeating: true, count: graph.nodeCount)
        self.spike_history = Array(
            repeating: 0, count: Self.max_delay_taps * graph.nodeCount)
        self.history_head = 0
    }

    func setActiveMask(_ mask: [Bool]) throws {
        guard mask.count == graph.nodeCount else {
            throw NeuralEngineError.invalidParameters("active mask length does not match node count")
        }
        active = mask
    }

    func snapshot() -> CPULIFSnapshot {
        CPULIFSnapshot(membrane: membrane, refractory: refractory, spikes: spikes,
                       currentInput: currentInput, nextInput: nextInput,
                       currentInhibitory: currentInhibitory,
                       nextInhibitory: nextInhibitory, active: active)
    }

    func restore(_ snapshot: CPULIFSnapshot) throws {
        let n = graph.nodeCount
        guard snapshot.membrane.count == n, snapshot.refractory.count == n,
              snapshot.spikes.count == n, snapshot.currentInput.count == n,
              snapshot.nextInput.count == n,
              snapshot.currentInhibitory.count == n,
              snapshot.nextInhibitory.count == n,
              snapshot.active.count == n,
              snapshot.membrane.allSatisfy(\.isFinite),
              snapshot.currentInput.allSatisfy(\.isFinite),
              snapshot.nextInput.allSatisfy(\.isFinite),
              snapshot.currentInhibitory.allSatisfy(\.isFinite),
              snapshot.nextInhibitory.allSatisfy(\.isFinite),
              snapshot.refractory.allSatisfy({ $0 >= 0 }) else {
            throw NeuralEngineError.invalidParameters("LIF snapshot shape or values are invalid")
        }
        membrane = snapshot.membrane
        refractory = snapshot.refractory
        spikes = snapshot.spikes
        currentInput = snapshot.currentInput
        nextInput = snapshot.nextInput
        currentInhibitory = snapshot.currentInhibitory
        nextInhibitory = snapshot.nextInhibitory
        active = snapshot.active
    }

    func readout(indices: [Int]) throws -> [MotorReadout] {
        for index in indices where index < 0 || index >= graph.nodeCount {
            throw NeuralEngineError.invalidParameters("readout index is out of range")
        }
        return indices.map { index in
            MotorReadout(index: index, spike: spikes[index], membrane: membrane[index])
        }
    }

    func graded_release(membrane_voltage: Float) -> Float {
        let span = parameters.threshold - parameters.restingPotential
        guard span > 0 else { return 0 }
        let ratio = (membrane_voltage - parameters.restingPotential) / span
        return graded_release_gain * min(1, max(0, ratio))
    }

    func step(inputs: [SensoryInput] = []) throws -> LIFStepOutput {
        var injection = Array(repeating: Float(0), count: graph.nodeCount)
        for input in inputs {
            guard input.index >= 0 && input.index < graph.nodeCount,
                  input.current.isFinite else {
                throw NeuralEngineError.invalidParameters("sensory input index/current is invalid")
            }
            injection[input.index] += input.current
        }

        for index in 0..<graph.nodeCount {
            guard active[index] else {
                membrane[index] = parameters.resetPotential
                refractory[index] = 0
                spikes[index] = false
                continue
            }
            let stored_current = parameters.synapsesEnabled ? currentInput[index] : 0
            let stored_inhibitory = parameters.synapsesEnabled ? currentInhibitory[index] : 0
            if refractory[index] > 0 {
                refractory[index] -= 1
                membrane[index] = parameters.resetPotential
                spikes[index] = false
                continue
            }
            membrane[index] = parameters.integrate_membrane(
                voltage: membrane[index],
                synaptic_current: stored_current,
                inhibitory_current: stored_inhibitory,
                injection: injection[index])
            if graded[index] {
                spikes[index] = false
                continue
            }
            if membrane[index] >= parameters.threshold {
                membrane[index] = parameters.resetPotential
                refractory[index] = parameters.refractorySteps
                spikes[index] = true
            } else {
                spikes[index] = false
            }
        }

        nextInput.withUnsafeMutableBufferPointer { excitatory_buffer in
            nextInhibitory.withUnsafeMutableBufferPointer { inhibitory_buffer in
                // Per-neuron decay (M104): uniform maps reduce to the old
                // scalar multiply elementwise, bit-identical.
                for index in excitatory_buffer.indices {
                    excitatory_buffer[index] = currentInput[index] * decay_factors[index]
                    inhibitory_buffer[index] = currentInhibitory[index] * decay_factors[index]
                }
                guard parameters.synapsesEnabled else { return }
                let tap_count = Self.max_delay_taps
                for source in 0..<graph.nodeCount where active[source] {
                    spike_history[history_head * graph.nodeCount + source] =
                        spikes[source] ? 1 : 0
                }
                for source in 0..<graph.nodeCount where active[source] {
                    let tap = delay_taps[source]
                    let fired: Bool
                    if tap == 0 {
                        fired = spikes[source] || graded[source]
                    } else {
                        let slot = (history_head - tap + tap_count) % tap_count
                        fired = spike_history[slot * graph.nodeCount + source] != 0
                    }
                    guard fired else { continue }
                    let release = graded[source] ? graded_release(membrane_voltage: membrane[source]) : 1
                    guard release > 0 else { continue }
                    for edge in graph.indptr[source]..<graph.indptr[source + 1] {
                        let target = graph.indices[edge]
                        guard active[target] else { continue }
                        let weight = graph.weights[edge]
                        let effective_weight = parameters.synapse_weight_cap > 0
                            ? min(weight, parameters.synapse_weight_cap)
                            : weight
                        let contribution = release * effective_weight * parameters.synapse_current_per_count
                        if parameters.split_conductance_enabled {
                            if source_signs[source] > 0 {
                                excitatory_buffer[target] += contribution
                            } else {
                                inhibitory_buffer[target] += contribution
                            }
                        } else {
                            excitatory_buffer[target] += contribution * source_signs[source]
                        }
                    }
                }
            }
        }
        history_head = (history_head + 1) % Self.max_delay_taps
        swap(&currentInput, &nextInput)
        swap(&currentInhibitory, &nextInhibitory)
        let n = graph.nodeCount
        let output = LIFStepOutput(spikes: spikes, membrane: membrane,
                                    readout: (0..<n).map {
                                        MotorReadout(index: $0, spike: spikes[$0], membrane: membrane[$0])
                                    })
        return output
    }
}

struct RuntimeManifest: Decodable {
    struct Counts: Decodable { let nodes: Int; let edges: Int; let isolated_nodes: Int }
    let runtime_schema: String
    let byte_order: String
    let counts: Counts
}

enum RuntimeCSRLoader {
    static func load(directory: URL) throws -> CSRGraph {
        let manifestURL = directory.appendingPathComponent("runtime-manifest.json")
        let manifest = try JSONDecoder().decode(RuntimeManifest.self, from: Data(contentsOf: manifestURL))
        guard manifest.runtime_schema == "digital-fly.runtime.v1", manifest.byte_order == "little-endian" else {
            throw NeuralEngineError.invalidRuntime("runtime schema/version or byte order is not locked")
        }
        let indptrBytes = (manifest.counts.nodes + 1) * MemoryLayout<Int64>.size
        let edgeIndexBytes = manifest.counts.edges * MemoryLayout<Int64>.size
        let weightBytes = manifest.counts.edges * MemoryLayout<Double>.size
        guard fileSize(directory, "csr.indptr.i64le") == indptrBytes,
              fileSize(directory, "csr.indices.i64le") == edgeIndexBytes,
              fileSize(directory, "csr.weights.f64le") == weightBytes else {
            throw NeuralEngineError.invalidRuntime("runtime CSR file size does not match manifest counts")
        }
        // Map and convert one file at a time. The returned arrays are the only
        // retained representation; no parallel Int64/Double staging arrays remain.
        let indptr = try readInt(directory, "csr.indptr.i64le", count: manifest.counts.nodes + 1)
        let indices = try readInt(directory, "csr.indices.i64le", count: manifest.counts.edges)
        let weights = try readDoubleAsFloat(directory, "csr.weights.f64le", count: manifest.counts.edges)
        guard indptr.first == 0, indptr.last == manifest.counts.edges else {
            throw NeuralEngineError.invalidRuntime("runtime CSR indptr boundary is invalid")
        }
        return try CSRGraph(indptr: indptr, indices: indices, weights: weights)
    }

    private static func fileSize(_ directory: URL, _ name: String) -> Int {
        (try? FileManager.default.attributesOfItem(atPath: directory.appendingPathComponent(name).path)[.size] as? NSNumber).map { $0.intValue } ?? -1
    }

    private static func readInt(_ directory: URL, _ name: String, count: Int) throws -> [Int] {
        let data = try Data(contentsOf: directory.appendingPathComponent(name), options: .mappedIfSafe)
        return data.withUnsafeBytes { raw in
            raw.bindMemory(to: Int64.self).prefix(count).map { Int(Int64(littleEndian: $0)) }
        }
    }

    private static func readDoubleAsFloat(_ directory: URL, _ name: String, count: Int) throws -> [Float] {
        let data = try Data(contentsOf: directory.appendingPathComponent(name), options: .mappedIfSafe)
        return data.withUnsafeBytes { raw in
            raw.bindMemory(to: UInt64.self).prefix(count).map { Float(Double(bitPattern: UInt64(littleEndian: $0))) }
        }
    }
}

/// Metal implementation uses the same Float32 parameters and step order as CPULIFEngine.
final class MetalLIFEngine {
    static let max_delay_taps = 64
    private static let snapshot_magic: UInt32 = 0x4D384E53
    private static let snapshot_version: UInt32 = 3
    private static let snapshot_array_count = 9
    private let device: MTLDevice
    private let queue: MTLCommandQueue
    private let integratePipeline: MTLComputePipelineState
    private let clearPipeline: MTLComputePipelineState
    private let scale_copy_pipeline: MTLComputePipelineState
    private let scale_copy_indexed_pipeline: MTLComputePipelineState
    private let propagatePipeline: MTLComputePipelineState
    private let graph: CSRGraph
    private let parameters: LIFParameters
    private var membrane: MTLBuffer
    private var refractory: MTLBuffer
    private var spikes: MTLBuffer
    private var currentInput: MTLBuffer
    private var nextInput: MTLBuffer
    private var currentInhibitory: MTLBuffer
    private var nextInhibitory: MTLBuffer
    private var injection: MTLBuffer
    private var active: MTLBuffer
    private let source_signs: MTLBuffer
    private let graded: MTLBuffer
    private let graded_release_gain: Float
    private let delay_class: MTLBuffer
    private let decay_factors: MTLBuffer
    private let has_custom_tau: Bool
    private var spike_history: MTLBuffer
    private var delay_head: UInt32 = 0
    private let delay_head_buffer: MTLBuffer
    private let delay_node_count_buffer: MTLBuffer

    private static func resolveLibrary(device: MTLDevice) throws -> MTLLibrary {
        if let defaultLib = device.makeDefaultLibrary(),
           defaultLib.makeFunction(name: "lifIntegrate") != nil {
            return defaultLib
        }
        let candidateBundles = [Bundle.main, Bundle(for: MetalLIFEngine.self)]
        for bundle in candidateBundles {
            if let url = bundle.url(forResource: "Probe.metal", withExtension: "src")
                ?? bundle.url(forResource: "Probe", withExtension: "metal"),
               let source = try? String(contentsOf: url, encoding: .utf8) {
                return try device.makeLibrary(source: source, options: nil)
            }
        }
        throw NeuralEngineError.metalUnavailable("Metal default library and bundled Probe.metal source unavailable")
    }

    init(graph: CSRGraph, parameters: LIFParameters = LIFParameters(),
         source_signs: [Float]? = nil,
         graded_indices: Set<Int>? = nil, graded_release_gain: Float = 1,
         delay_taps: [Int]? = nil,
         synaptic_taus: [Float]? = nil,
         device: MTLDevice? = MTLCreateSystemDefaultDevice()) throws {
        try parameters.validate()
        guard let device else { throw NeuralEngineError.metalUnavailable("no Metal device") }
        guard let queue = device.makeCommandQueue() else {
            throw NeuralEngineError.metalUnavailable("Metal command queue unavailable")
        }
        let library = try Self.resolveLibrary(device: device)
        do {
            self.integratePipeline = try device.makeComputePipelineState(function: library.makeFunction(name: "lifIntegrate")!)
            self.clearPipeline = try device.makeComputePipelineState(function: library.makeFunction(name: "clearFloat")!)
            self.scale_copy_pipeline = try device.makeComputePipelineState(function: library.makeFunction(name: "scaleCopyFloat")!)
            self.scale_copy_indexed_pipeline = try device.makeComputePipelineState(function: library.makeFunction(name: "scaleCopyFloatIndexed")!)
            self.propagatePipeline = try device.makeComputePipelineState(function: library.makeFunction(name: "propagateSpikes")!)
        } catch {
            throw NeuralEngineError.metalUnavailable("Metal LIF kernels unavailable: \(error)")
        }
        self.device = device
        self.queue = queue
        self.graph = graph
        self.parameters = parameters
        let n = graph.nodeCount
        let resolved_source_signs = source_signs ??
            Array(repeating: Float(1), count: graph.nodeCount)
        guard resolved_source_signs.count == graph.nodeCount,
              resolved_source_signs.allSatisfy({
                  $0.isFinite && ($0 == 1 || $0 == -1)
              }) else {
            throw NeuralEngineError.invalidParameters(
                "source signs must contain exactly one finite +1 or -1 value per node")
        }
        let graded_set = graded_indices ?? Set<Int>()
        guard graded_set.allSatisfy({ $0 >= 0 && $0 < graph.nodeCount }),
              graded_release_gain.isFinite, graded_release_gain >= 0 else {
            throw NeuralEngineError.invalidParameters(
                "graded indices must be in range and release gain finite non-negative")
        }
        self.graded_release_gain = graded_release_gain
        func buffer<T>(_: T.Type, count: Int) throws -> MTLBuffer {
            guard let result = device.makeBuffer(length: MemoryLayout<T>.stride * count, options: .storageModeShared) else {
                throw NeuralEngineError.metalUnavailable("Metal buffer allocation failed")
            }
            return result
        }
        self.membrane = try buffer(Float.self, count: n)
        self.refractory = try buffer(UInt32.self, count: n)
        self.spikes = try buffer(UInt32.self, count: n)
        self.currentInput = try buffer(Float.self, count: n)
        self.nextInput = try buffer(Float.self, count: n)
        self.currentInhibitory = try buffer(Float.self, count: n)
        self.nextInhibitory = try buffer(Float.self, count: n)
        self.injection = try buffer(Float.self, count: n)
        self.active = try buffer(UInt32.self, count: n)
        self.source_signs = try buffer(Float.self, count: n)
        self.graded = try buffer(UInt32.self, count: n)
        Self.initialize(Float.self, buffer: membrane, values: Array(repeating: parameters.restingPotential, count: n))
        Self.initialize(UInt32.self, buffer: refractory, values: Array(repeating: 0, count: n))
        Self.initialize(UInt32.self, buffer: spikes, values: Array(repeating: 0, count: n))
        Self.initialize(Float.self, buffer: currentInput, values: Array(repeating: 0, count: n))
        Self.initialize(Float.self, buffer: nextInput, values: Array(repeating: 0, count: n))
        Self.initialize(Float.self, buffer: currentInhibitory, values: Array(repeating: 0, count: n))
        Self.initialize(Float.self, buffer: nextInhibitory, values: Array(repeating: 0, count: n))
        Self.initialize(Float.self, buffer: injection, values: Array(repeating: 0, count: n))
        Self.initialize(UInt32.self, buffer: active, values: Array(repeating: 1, count: n))
        Self.initialize(Float.self, buffer: self.source_signs, values: resolved_source_signs)
        Self.initialize(UInt32.self, buffer: self.graded,
                        values: (0..<n).map { graded_set.contains($0) ? 1 : 0 })
        let resolved_delays = delay_taps ?? Array(repeating: 0, count: n)
        guard resolved_delays.count == n,
              resolved_delays.allSatisfy({ $0 >= 0 && $0 < Self.max_delay_taps }) else {
            throw NeuralEngineError.invalidParameters(
                "delay taps must contain exactly one 0..<max value per node")
        }
        self.delay_class = try buffer(UInt32.self, count: n)
        self.spike_history = try buffer(
            UInt32.self, count: Self.max_delay_taps * n)
        Self.writeUInt32(buffer: self.delay_class, values: resolved_delays)
        let resolved_taus = synaptic_taus ?? Array(
            repeating: parameters.synaptic_tau, count: n)
        guard resolved_taus.count == n,
              resolved_taus.allSatisfy({ $0.isFinite && $0 >= 0 }) else {
            throw NeuralEngineError.invalidParameters(
                "synaptic taus must contain exactly one finite non-negative value per node")
        }
        self.has_custom_tau = synaptic_taus != nil
        let decay_values = resolved_taus.map {
            parameters.synapsesEnabled && $0 > 0 ? exp(-parameters.dt / $0) : 0
        }
        self.decay_factors = try buffer(Float.self, count: n)
        Self.initialize(Float.self, buffer: self.decay_factors, values: decay_values)
        Self.initialize(
            UInt32.self, buffer: self.spike_history,
            values: Array(repeating: 0, count: Self.max_delay_taps * n))
        self.delay_head_buffer = try buffer(UInt32.self, count: 1)
        self.delay_node_count_buffer = try buffer(UInt32.self, count: 1)
        Self.writeUInt32(buffer: self.delay_head_buffer, values: [0])
        Self.writeUInt32(buffer: self.delay_node_count_buffer, values: [n])
        let indptr = try buffer(UInt32.self, count: graph.indptr.count)
        let indices = try buffer(UInt32.self, count: graph.indices.count)
        let weights = try buffer(Float.self, count: graph.weights.count)
        guard graph.indptr.allSatisfy({ $0 <= Int(UInt32.max) }),
              graph.indices.allSatisfy({ $0 <= Int(UInt32.max) }) else {
            throw NeuralEngineError.invalidRuntime("CSR values exceed Metal UInt32 range")
        }
        Self.writeUInt32(buffer: indptr, values: graph.indptr)
        Self.writeUInt32(buffer: indices, values: graph.indices)
        Self.initialize(Float.self, buffer: weights, values: graph.weights)
        self.indptr = indptr
        self.indices = indices
        self.weights = weights
    }

    private let indptr: MTLBuffer
    private let indices: MTLBuffer
    private let weights: MTLBuffer

    var node_count: Int { graph.nodeCount }

    func setActiveMask(_ mask: [Bool]) throws {
        guard mask.count == graph.nodeCount else {
            throw NeuralEngineError.invalidParameters("active mask length does not match node count")
        }
        let values = active.contents().assumingMemoryBound(to: UInt32.self)
        for index in 0..<graph.nodeCount { values[index] = mask[index] ? 1 : 0 }
    }

    func readout(indices: [Int]) throws -> [MotorReadout] {
        for index in indices where index < 0 || index >= graph.nodeCount {
            throw NeuralEngineError.invalidParameters("readout index is out of range")
        }
        let membraneValues = membrane.contents().assumingMemoryBound(to: Float.self)
        let spikeValues = spikes.contents().assumingMemoryBound(to: UInt32.self)
        return indices.map { index in
            MotorReadout(index: index, spike: spikeValues[index] != 0, membrane: membraneValues[index])
        }
    }

    func step(inputs: [SensoryInput] = []) throws -> LIFStepOutput {
        try prepareInjection(inputs: inputs, uniform: nil)
        try executeStep()
        let n = graph.nodeCount
        let membraneValues = read(Float.self, from: membrane, count: n)
        let spikeValues = read(UInt32.self, from: spikes, count: n).map { $0 != 0 }
        return LIFStepOutput(spikes: spikeValues, membrane: membraneValues,
                             readout: (0..<n).map { MotorReadout(index: $0, spike: spikeValues[$0], membrane: membraneValues[$0]) })
    }

    /// Executes a step without allocating or copying a full output readback.
    /// The optional uniform injection is used only by the explicit full-graph stress test.
    func stepWithoutReadback(sensory_inputs: [SensoryInput] = [],
                             uniformInjection: Float? = nil) throws {
        try prepareInjection(inputs: sensory_inputs, uniform: uniformInjection)
        try executeStep()
    }

    func stateIsFinite() -> Bool {
        let values = membrane.contents().assumingMemoryBound(to: Float.self)
        for index in 0..<graph.nodeCount where !values[index].isFinite { return false }
        return true
    }

    func spikeCount() -> Int {
        let values = spikes.contents().assumingMemoryBound(to: UInt32.self)
        var count = 0
        for index in 0..<graph.nodeCount where values[index] != 0 { count += 1 }
        return count
    }

    func pendingInputSummary() -> PendingInputSummary {
        let values = currentInput.contents().assumingMemoryBound(to: Float.self)
        var finite = true
        var nonZeroCount = 0
        var sum = 0.0
        for index in 0..<graph.nodeCount {
            let value = values[index]
            if !value.isFinite { finite = false }
            if value != 0 { nonZeroCount += 1 }
            sum += Double(value)
        }
        return PendingInputSummary(finite: finite, nonZeroCount: nonZeroCount, sum: sum)
    }

    /// Captures all persistent neural buffers in a compact, versioned binary form.
    /// The injection buffer is included even though normal callers overwrite it
    /// before every step, so restore is a complete Metal-state checkpoint.
    func snapshotData() -> Data {
        var snapshot_data = Data()
        Self.append_uint32(Self.snapshot_magic, to: &snapshot_data)
        Self.append_uint32(Self.snapshot_version, to: &snapshot_data)
        Self.append_uint64(UInt64(graph.nodeCount), to: &snapshot_data)
        Self.append_buffer(membrane, element_count: graph.nodeCount, to: &snapshot_data)
        Self.append_buffer(refractory, element_count: graph.nodeCount, to: &snapshot_data)
        Self.append_buffer(spikes, element_count: graph.nodeCount, to: &snapshot_data)
        Self.append_buffer(currentInput, element_count: graph.nodeCount, to: &snapshot_data)
        Self.append_buffer(nextInput, element_count: graph.nodeCount, to: &snapshot_data)
        Self.append_buffer(injection, element_count: graph.nodeCount, to: &snapshot_data)
        Self.append_buffer(active, element_count: graph.nodeCount, to: &snapshot_data)
        Self.append_buffer(currentInhibitory, element_count: graph.nodeCount, to: &snapshot_data)
        Self.append_buffer(nextInhibitory, element_count: graph.nodeCount, to: &snapshot_data)
        return snapshot_data
    }

    func restore(snapshot_data: Data) throws {
        let node_count = graph.nodeCount
        let header_size = MemoryLayout<UInt32>.stride * 2 + MemoryLayout<UInt64>.stride
        let array_size = MemoryLayout<UInt32>.stride * node_count
        guard node_count <= (Int.max - header_size) / (array_size * Self.snapshot_array_count),
              snapshot_data.count == header_size + array_size * Self.snapshot_array_count else {
            throw NeuralEngineError.invalidRuntime("M8 neural snapshot has the wrong binary size")
        }
        var reader = SnapshotReader(data: snapshot_data)
        guard try reader.read_uint32() == Self.snapshot_magic,
              try reader.read_uint32() == Self.snapshot_version,
              try reader.read_uint64() == UInt64(node_count) else {
            throw NeuralEngineError.invalidRuntime("M8 neural snapshot header is invalid")
        }
        let membrane_values = try reader.read_float_array(count: node_count)
        let refractory_values = try reader.read_uint32_array(count: node_count)
        let spike_values = try reader.read_uint32_array(count: node_count)
        let current_values = try reader.read_float_array(count: node_count)
        let next_values = try reader.read_float_array(count: node_count)
        let injection_values = try reader.read_float_array(count: node_count)
        let active_values = try reader.read_uint32_array(count: node_count)
        let current_inhibitory_values = try reader.read_float_array(count: node_count)
        let next_inhibitory_values = try reader.read_float_array(count: node_count)
        guard reader.offset == snapshot_data.count,
              membrane_values.allSatisfy(\.isFinite),
              current_values.allSatisfy(\.isFinite),
              next_values.allSatisfy(\.isFinite),
              injection_values.allSatisfy(\.isFinite),
              current_inhibitory_values.allSatisfy(\.isFinite),
              next_inhibitory_values.allSatisfy(\.isFinite),
              spike_values.allSatisfy({ $0 <= 1 }),
              active_values.allSatisfy({ $0 <= 1 }) else {
            throw NeuralEngineError.invalidRuntime("M8 neural snapshot contains invalid state")
        }
        Self.write_buffer(membrane, values: membrane_values)
        Self.write_buffer(refractory, values: refractory_values)
        Self.write_buffer(spikes, values: spike_values)
        Self.write_buffer(currentInput, values: current_values)
        Self.write_buffer(nextInput, values: next_values)
        Self.write_buffer(injection, values: injection_values)
        Self.write_buffer(active, values: active_values)
        Self.write_buffer(currentInhibitory, values: current_inhibitory_values)
        Self.write_buffer(nextInhibitory, values: next_inhibitory_values)
    }

    private func prepareInjection(inputs: [SensoryInput], uniform: Float?) throws {
        let n = graph.nodeCount
        let values = injection.contents().assumingMemoryBound(to: Float.self)
        if let uniform {
            guard uniform.isFinite else { throw NeuralEngineError.invalidParameters("uniform injection must be finite") }
            for index in 0..<n { values[index] = uniform }
            return
        }
        memset(values, 0, n * MemoryLayout<Float>.stride)
        for input in inputs {
            guard input.index >= 0 && input.index < n, input.current.isFinite else {
                throw NeuralEngineError.invalidParameters("sensory input index/current is invalid")
            }
            values[input.index] += input.current
        }
    }

    private func executeStep() throws {
        let n = graph.nodeCount
        try autoreleasepool {
            let commandBuffer = queue.makeCommandBuffer()!
            guard let encoder = commandBuffer.makeComputeCommandEncoder() else {
                throw NeuralEngineError.metalUnavailable("Metal encoder unavailable")
            }
            var p = MetalLIFParameters(
                dt: parameters.dt,
                resting: parameters.restingPotential,
                reset: parameters.resetPotential,
                threshold: parameters.threshold,
                tau: parameters.membraneTimeConstant,
                synapse_current_per_count: parameters.synapse_current_per_count,
                refractorySteps: UInt32(parameters.refractorySteps),
                synapsesEnabled: parameters.synapsesEnabled ? 1 : 0,
                excitatory_reversal: parameters.excitatory_reversal,
                inhibitory_reversal: parameters.inhibitory_reversal,
                conductance_reversal_enabled: parameters.conductance_reversal_enabled ? 1 : 0,
                split_conductance_enabled: parameters.split_conductance_enabled ? 1 : 0,
                synapse_weight_cap: parameters.synapse_weight_cap,
                gradedReleaseGain: graded_release_gain)
            let decay = parameters.synapsesEnabled ? parameters.synaptic_decay_factor : 0
            if has_custom_tau {
                // M104 front-end low-pass: per-neuron decay factors (the
                // buffer already encodes synapsesEnabled=false as zeros).
                encoder.setComputePipelineState(scale_copy_indexed_pipeline)
                encoder.setBuffer(currentInput, offset: 0, index: 0)
                encoder.setBuffer(nextInput, offset: 0, index: 1)
                encoder.setBuffer(decay_factors, offset: 0, index: 2)
                dispatch(encoder, scale_copy_indexed_pipeline, count: n)
                encoder.setBuffer(currentInhibitory, offset: 0, index: 0)
                encoder.setBuffer(nextInhibitory, offset: 0, index: 1)
                encoder.setBuffer(decay_factors, offset: 0, index: 2)
                dispatch(encoder, scale_copy_indexed_pipeline, count: n)
            } else if decay == 0 {
                encoder.setComputePipelineState(clearPipeline)
                encoder.setBuffer(nextInput, offset: 0, index: 0)
                dispatch(encoder, clearPipeline, count: n)
                encoder.setBuffer(nextInhibitory, offset: 0, index: 0)
                dispatch(encoder, clearPipeline, count: n)
            } else {
                var decay_value = decay
                encoder.setComputePipelineState(scale_copy_pipeline)
                encoder.setBuffer(currentInput, offset: 0, index: 0)
                encoder.setBuffer(nextInput, offset: 0, index: 1)
                encoder.setBytes(&decay_value, length: MemoryLayout<Float>.stride, index: 2)
                dispatch(encoder, scale_copy_pipeline, count: n)
                encoder.setBuffer(currentInhibitory, offset: 0, index: 0)
                encoder.setBuffer(nextInhibitory, offset: 0, index: 1)
                encoder.setBytes(&decay_value, length: MemoryLayout<Float>.stride, index: 2)
                dispatch(encoder, scale_copy_pipeline, count: n)
            }
            encoder.setComputePipelineState(integratePipeline)
            encoder.setBuffer(membrane, offset: 0, index: 0)
            encoder.setBuffer(refractory, offset: 0, index: 1)
            encoder.setBuffer(spikes, offset: 0, index: 2)
            encoder.setBuffer(currentInput, offset: 0, index: 3)
            encoder.setBuffer(injection, offset: 0, index: 4)
            encoder.setBuffer(active, offset: 0, index: 5)
            encoder.setBytes(&p, length: MemoryLayout<MetalLIFParameters>.stride, index: 6)
            encoder.setBuffer(currentInhibitory, offset: 0, index: 7)
            encoder.setBuffer(graded, offset: 0, index: 8)
            dispatch(encoder, integratePipeline, count: n)
            encoder.setComputePipelineState(propagatePipeline)
            encoder.setBuffer(spikes, offset: 0, index: 0)
            encoder.setBuffer(active, offset: 0, index: 1)
            encoder.setBuffer(indptr, offset: 0, index: 2)
            encoder.setBuffer(indices, offset: 0, index: 3)
            encoder.setBuffer(weights, offset: 0, index: 4)
            encoder.setBuffer(nextInput, offset: 0, index: 5)
            encoder.setBytes(&p, length: MemoryLayout<MetalLIFParameters>.stride, index: 6)
            encoder.setBuffer(source_signs, offset: 0, index: 7)
            encoder.setBuffer(nextInhibitory, offset: 0, index: 8)
            encoder.setBuffer(membrane, offset: 0, index: 9)
            encoder.setBuffer(graded, offset: 0, index: 10)
            encoder.setBuffer(delay_class, offset: 0, index: 11)
            encoder.setBuffer(spike_history, offset: 0, index: 12)
            Self.writeUInt32(buffer: delay_head_buffer, values: [Int(delay_head)])
            encoder.setBuffer(delay_head_buffer, offset: 0, index: 13)
            encoder.setBuffer(delay_node_count_buffer, offset: 0, index: 14)
            dispatch(encoder, propagatePipeline, count: n)
            delay_head = (delay_head + 1) % UInt32(Self.max_delay_taps)
            encoder.endEncoding()
            commandBuffer.commit()
            commandBuffer.waitUntilCompleted()
            if let error = commandBuffer.error { throw NeuralEngineError.metalUnavailable("Metal command failed: \(error)") }
            swap(&currentInput, &nextInput)
            swap(&currentInhibitory, &nextInhibitory)
        }
    }

    private func dispatch(_ encoder: MTLComputeCommandEncoder, _ pipeline: MTLComputePipelineState, count: Int) {
        let width = max(1, min(pipeline.maxTotalThreadsPerThreadgroup, 256))
        encoder.dispatchThreads(MTLSize(width: count, height: 1, depth: 1),
                                threadsPerThreadgroup: MTLSize(width: width, height: 1, depth: 1))
    }

    private static func initialize<T>(_ type: T.Type, buffer: MTLBuffer, values: [T]) {
        values.withUnsafeBytes { raw in
            buffer.contents().copyMemory(from: raw.baseAddress!, byteCount: raw.count)
        }
    }

    private static func writeUInt32(buffer: MTLBuffer, values: [Int]) {
        let destination = buffer.contents().assumingMemoryBound(to: UInt32.self)
        for index in 0..<values.count { destination[index] = UInt32(values[index]) }
    }

    private func read<T>(_ type: T.Type, from buffer: MTLBuffer, count: Int) -> [T] {
        Array(UnsafeBufferPointer(start: buffer.contents().assumingMemoryBound(to: T.self), count: count))
    }

    private static func append_uint32(_ value: UInt32, to data: inout Data) {
        var little_value = value.littleEndian
        withUnsafeBytes(of: &little_value) { data.append(contentsOf: $0) }
    }

    private static func append_uint64(_ value: UInt64, to data: inout Data) {
        var little_value = value.littleEndian
        withUnsafeBytes(of: &little_value) { data.append(contentsOf: $0) }
    }

    private static func append_buffer(_ buffer: MTLBuffer,
                                      element_count: Int,
                                      to data: inout Data) {
        data.append(Data(bytes: buffer.contents(),
                         count: MemoryLayout<UInt32>.stride * element_count))
    }

    private static func write_buffer<T>(_ buffer: MTLBuffer, values: [T]) {
        values.withUnsafeBytes { raw in
            buffer.contents().copyMemory(from: raw.baseAddress!, byteCount: raw.count)
        }
    }

    private struct SnapshotReader {
        let data: Data
        var offset = 0

        mutating func read_uint32() throws -> UInt32 {
            let byte_count = MemoryLayout<UInt32>.stride
            guard offset <= data.count - byte_count else {
                throw NeuralEngineError.invalidRuntime("M8 neural snapshot ended in its header")
            }
            let value = data.withUnsafeBytes {
                $0.loadUnaligned(fromByteOffset: offset, as: UInt32.self)
            }
            offset += byte_count
            return UInt32(littleEndian: value)
        }

        mutating func read_uint64() throws -> UInt64 {
            let byte_count = MemoryLayout<UInt64>.stride
            guard offset <= data.count - byte_count else {
                throw NeuralEngineError.invalidRuntime("M8 neural snapshot ended in its header")
            }
            let value = data.withUnsafeBytes {
                $0.loadUnaligned(fromByteOffset: offset, as: UInt64.self)
            }
            offset += byte_count
            return UInt64(littleEndian: value)
        }

        mutating func read_float_array(count: Int) throws -> [Float] {
            let byte_count = MemoryLayout<UInt32>.stride * count
            guard count >= 0, offset <= data.count - byte_count else {
                throw NeuralEngineError.invalidRuntime("M8 neural snapshot float buffer is truncated")
            }
            let start_offset = offset
            var values: [Float] = []
            values.reserveCapacity(count)
            data.withUnsafeBytes { raw in
                for index in 0..<count {
                    let bits = raw.loadUnaligned(
                        fromByteOffset: start_offset + MemoryLayout<UInt32>.stride * index,
                        as: UInt32.self)
                    values.append(Float(bitPattern: UInt32(littleEndian: bits)))
                }
            }
            offset += byte_count
            return values
        }

        mutating func read_uint32_array(count: Int) throws -> [UInt32] {
            let byte_count = MemoryLayout<UInt32>.stride * count
            guard count >= 0, offset <= data.count - byte_count else {
                throw NeuralEngineError.invalidRuntime("M8 neural snapshot integer buffer is truncated")
            }
            let start_offset = offset
            var values: [UInt32] = []
            values.reserveCapacity(count)
            data.withUnsafeBytes { raw in
                for index in 0..<count {
                    let bits = raw.loadUnaligned(
                        fromByteOffset: start_offset + MemoryLayout<UInt32>.stride * index,
                        as: UInt32.self)
                    values.append(UInt32(littleEndian: bits))
                }
            }
            offset += byte_count
            return values
        }
    }
}

private struct MetalLIFParameters {
    var dt: Float
    var resting: Float
    var reset: Float
    var threshold: Float
    var tau: Float
    var synapse_current_per_count: Float
    var refractorySteps: UInt32
    var synapsesEnabled: UInt32
    var excitatory_reversal: Float
    var inhibitory_reversal: Float
    var conductance_reversal_enabled: UInt32
    var split_conductance_enabled: UInt32
    var synapse_weight_cap: Float
    var gradedReleaseGain: Float
}
