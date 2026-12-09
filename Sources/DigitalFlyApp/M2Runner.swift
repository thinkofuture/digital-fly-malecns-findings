import Foundation
import Metal
import Darwin

enum M2Fixture {
    static let graph: CSRGraph = try! CSRGraph(
        indptr: [0, 1, 2, 3, 3], indices: [1, 2, 3], weights: [20, 15, 10])

    static let stimulus: [[SensoryInput]] = [
        [SensoryInput(index: 0, current: 15_000)],
        [], [], [SensoryInput(index: 1, current: 15_000)], [], []
    ]
}

enum M2Runner {
    static func fixtureParity() throws {
        let parameters = LIFParameters(synapsesEnabled: true)
        let cpu = try CPULIFEngine(graph: M2Fixture.graph, parameters: parameters)
        let metal = try MetalLIFEngine(graph: M2Fixture.graph, parameters: parameters)
        var previous: [LIFStepOutput] = []
        for inputs in M2Fixture.stimulus {
            let expected = try cpu.step(inputs: inputs)
            let actual = try metal.step(inputs: inputs)
            guard expected.spikes == actual.spikes,
                  zip(expected.membrane, actual.membrane).allSatisfy({ abs($0 - $1) <= 0.0001 }) else {
                throw NeuralEngineError.metalUnavailable("fixture CPU/Metal parity mismatch")
            }
            previous.append(expected)
        }
        guard previous[0].spikes == [true, false, false, false],
              previous[1].spikes == [false, false, false, false],
              previous[2].spikes == [false, false, false, false],
              previous[3].spikes == [false, true, false, false] else {
            throw NeuralEngineError.invalidRuntime("fixture golden spike trace changed")
        }
        guard abs(previous[1].membrane[1] - (-64.98)) <= 0.00001 else {
            throw NeuralEngineError.invalidRuntime("fixture golden membrane trace changed")
        }
        print("M2 fixture parity: PASS (Float32 tolerance 1e-4)")
    }

    static func fullSmoke(directory: URL) throws {
        let graph = try RuntimeCSRLoader.load(directory: directory)
        guard graph.nodeCount == 166700, graph.edgeCount == 25582938 else {
            throw NeuralEngineError.invalidRuntime("full smoke CSR count mismatch")
        }
        let parameters = LIFParameters(synapsesEnabled: false)
        do {
            let cpu = try CPULIFEngine(graph: graph, parameters: parameters)
            let metal = try MetalLIFEngine(graph: graph, parameters: parameters)
            let input = [SensoryInput(index: 0, current: 20_000)]
            let cpuOutput = try cpu.step(inputs: input)
            let metalOutput = try metal.step(inputs: input)
            let selected = [0, graph.nodeCount / 2, graph.nodeCount - 1]
            let cpuSelected = try cpu.readout(indices: selected)
            let metalSelected = try metal.readout(indices: selected)
            let fullSelected = selected.map { cpuOutput.readout[$0] }
            guard cpuOutput.membrane.allSatisfy(\.isFinite), metalOutput.membrane.allSatisfy(\.isFinite),
                  cpuOutput.spikes == metalOutput.spikes,
                  zip(cpuOutput.membrane, metalOutput.membrane).allSatisfy({ abs($0 - $1) <= 0.0001 }),
                  cpuSelected == fullSelected, metalSelected == fullSelected else {
                throw NeuralEngineError.invalidRuntime("full smoke CPU/Metal parity or finite-state check failed")
            }
        }
        let stressInitStart = Date()
        let stress = try MetalLIFEngine(graph: graph, parameters: LIFParameters(synapsesEnabled: true))
        let stressInitElapsed = Date().timeIntervalSince(stressInitStart)
        let stressStart = Date()
        try stress.stepWithoutReadback(uniformInjection: 15_000)
        let stressElapsed = Date().timeIntervalSince(stressStart)
        let validationStart = Date()
        let pending = stress.pendingInputSummary()
        let expectedInputSum = graph.weights.reduce(0.0) { $0 + Double($1) }
        let relativeError = abs(pending.sum - expectedInputSum) / expectedInputSum
        guard stress.spikeCount() == graph.nodeCount, stress.stateIsFinite(), pending.finite,
              pending.nonZeroCount > 0, relativeError <= 0.00001 else {
            throw NeuralEngineError.invalidRuntime("full propagation stress did not spike every source or produced non-finite state")
        }
        let validationElapsed = Date().timeIntervalSince(validationStart)
        print(String(format: "M2 full smoke: PASS (nodes=%d, edges=%d, CPU/Metal parity, selected_readout=3; stress_init=%.3fs, propagation_stress=%.3fs, propagation_validation=%.3fs, all_sources_spiking=%d, pending_nonzero_targets=%d, pending_sum_expected=%.9g, pending_sum_actual=%.9g, pending_sum_relative_error=%.3g, numeric_anomalies=0)", graph.nodeCount, graph.edgeCount, stressInitElapsed, stressElapsed, validationElapsed, graph.nodeCount, pending.nonZeroCount, expectedInputSum, pending.sum, relativeError))
    }

    static func benchmark(duration: TimeInterval, directory: URL) throws {
        guard duration > 0, duration <= 3600 else {
            throw NeuralEngineError.invalidParameters("benchmark duration must be in (0, 3600]")
        }
        let loadStart = Date()
        let graph = try RuntimeCSRLoader.load(directory: directory)
        let loadElapsed = Date().timeIntervalSince(loadStart)
        guard graph.nodeCount == 166700, graph.edgeCount == 25582938 else {
            throw NeuralEngineError.invalidRuntime("benchmark requires the locked full CNS CSR")
        }
        let parameters = LIFParameters(synapsesEnabled: false)
        let engine = try MetalLIFEngine(graph: graph, parameters: parameters)
        let start = Date()
        var steps = 0
        var numericAnomalies = 0
        while Date().timeIntervalSince(start) < duration {
            try engine.stepWithoutReadback()
            if steps % 1024 == 0 && !engine.stateIsFinite() { numericAnomalies += 1 }
            steps += 1
        }
        let elapsed = Date().timeIntervalSince(start)
        if !engine.stateIsFinite() { numericAnomalies += 1 }
        let simulated = Double(steps) * Double(parameters.dt)
        let realtime = simulated / elapsed
        var usage = rusage()
        getrusage(RUSAGE_SELF, &usage)
        let rssMB = Double(usage.ru_maxrss) / 1_048_576.0
        let deviceName = MTLCreateSystemDefaultDevice()?.name ?? "unavailable"
        print("M2 benchmark: machine=\(ProcessInfo.processInfo.hostName) os=\(ProcessInfo.processInfo.operatingSystemVersionString) device=\(deviceName)")
        print(String(format: "M2 benchmark: graph_nodes=%d graph_edges=%d load_time=%.3fs steps=%d elapsed=%.3fs step_time=%.6fs realtime=%.3fx rss_max=%.1fMiB numeric_anomalies=%d workload=full-CNS-resident,166700-LIF-updates-per-step,synapses-disabled,silent,dt=1ms", graph.nodeCount, graph.edgeCount, loadElapsed, steps, elapsed, elapsed / Double(steps), realtime, rssMB, numericAnomalies))
    }
}
