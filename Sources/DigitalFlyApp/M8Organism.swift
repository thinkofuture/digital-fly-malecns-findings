import CryptoKit
import Foundation

enum M8Constants {
    static let node_count = 166_700
    static let edge_count = 25_582_938
    static let sensory_index = M9Constants.vision_left_index
    static let motor_index = M10Constants.ttmn_left_index
    static let motor_indices = M10Constants.motor_indices
    static let runtime_schema = "digital-fly.runtime.v1"
    static let snapshot_schema = "digital-fly.m103.snapshot.v1"
    static let model_version = "digital-fly.m103.leg-wiring.v1"
    static let data_version = "digital-fly.runtime.v1"

    static let missing_runtime_message =
        "M8 requires the full MaleCNS runtime at data/generated/full; the six-node demo is not the organism"
}

struct M8Runtime {
    let directory: URL
    let manifest_checksum: String
    let graph: CSRGraph
    let source_signs: [Float]
    let nt_sign_counts: M8NTSignCounts
    let lattice: M18Lattice

    static func default_directory() -> URL {
        let relative_directory = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent("data/generated/full", isDirectory: true)
        if FileManager.default.fileExists(
            atPath: relative_directory.appendingPathComponent("runtime-manifest.json").path) {
            return relative_directory
        }
        if var search_directory = Bundle.main.executableURL?.deletingLastPathComponent() {
            for _ in 0..<10 {
                let bundled_project_directory = search_directory
                    .appendingPathComponent("data/generated/full", isDirectory: true)
                if FileManager.default.fileExists(
                    atPath: bundled_project_directory
                        .appendingPathComponent("runtime-manifest.json").path) {
                    return bundled_project_directory
                }
                search_directory.deleteLastPathComponent()
            }
        }
        return relative_directory
    }

    init(directory: URL = M8Runtime.default_directory()) throws {
        let file_manager = FileManager.default
        var is_directory = ObjCBool(false)
        guard file_manager.fileExists(atPath: directory.path, isDirectory: &is_directory),
              is_directory.boolValue else {
            throw NeuralEngineError.invalidRuntime(
                "\(M8Constants.missing_runtime_message); missing directory: \(directory.path)")
        }
        guard directory.pathExtension.lowercased() != "json" else {
            throw NeuralEngineError.invalidRuntime(
                "\(M8Constants.missing_runtime_message); \(directory.path) is an artifact file")
        }
        let manifest_url = directory.appendingPathComponent("runtime-manifest.json")
        guard file_manager.fileExists(atPath: manifest_url.path) else {
            throw NeuralEngineError.invalidRuntime(
                "\(M8Constants.missing_runtime_message); runtime-manifest.json is missing at \(directory.path)")
        }
        let manifest_data: Data
        do {
            manifest_data = try Data(contentsOf: manifest_url)
        } catch {
            throw NeuralEngineError.invalidRuntime(
                "\(M8Constants.missing_runtime_message); manifest cannot be read: \(error)")
        }
        let graph: CSRGraph
        do {
            graph = try RuntimeCSRLoader.load(directory: directory)
        } catch {
            throw NeuralEngineError.invalidRuntime("M8 full MaleCNS runtime rejected: \(error)")
        }
        guard graph.nodeCount == M8Constants.node_count,
              graph.edgeCount == M8Constants.edge_count else {
            throw NeuralEngineError.invalidRuntime(
                "M8 requires the full MaleCNS runtime (\(M8Constants.node_count) nodes, " +
                "\(M8Constants.edge_count) edges); the supplied runtime has " +
                "\(graph.nodeCount) nodes and \(graph.edgeCount) edges")
        }
        try M9Constants.validate_indices(node_count: graph.nodeCount)
        try M10Constants.validate_indices(node_count: graph.nodeCount)
        try M86LegConstants.validate_indices(node_count: graph.nodeCount)
        try M103Dnp73Constants.validate_indices(node_count: graph.nodeCount)
        let nodes_url = directory.appendingPathComponent("nodes.jsonl")
        guard file_manager.fileExists(atPath: nodes_url.path) else {
            throw NeuralEngineError.invalidRuntime(
                "\(M8Constants.missing_runtime_message); nodes.jsonl is missing at \(directory.path)")
        }
        let nt_sign_load = try M8NTSignTable.load(
            source_url: nodes_url,
            expected_count: graph.nodeCount)
        let lattice = try M18Lattice.load_if_present(
            directory: directory,
            node_count: graph.nodeCount)
        self.directory = directory
        self.manifest_checksum = M8Checksum.data(manifest_data)
        self.graph = graph
        self.source_signs = nt_sign_load.source_signs
        self.nt_sign_counts = nt_sign_load.counts
        self.lattice = lattice
    }
}

struct M8Configuration: Equatable {
    static func live_neural_parameters() -> LIFParameters {
        var parameters = LIFParameters(synapsesEnabled: true)
        parameters.synapse_current_per_count = parameters.one_millivolt_event_current
        parameters.synaptic_tau = M27Constants.live_synaptic_tau
        parameters.synapse_weight_cap = M28Constants.live_synapse_weight_cap
        parameters.conductance_reversal_enabled = true
        parameters.split_conductance_enabled = true
        return parameters
    }

    var seed: UInt64 = 801
    var neural_parameters = M8Configuration.live_neural_parameters()
    var sign_mapping_enabled = true
    var world_parameters = M3WorldParameters()
    var ttmn_left_enabled = true
    var ttmn_right_enabled = true
    var dlm_enabled = true
    var dvm_enabled = true
    var b1_left_enabled = true
    var b1_right_enabled = true
    var vision_enabled = true
    var motion_enabled = false
    var proprioception_enabled = true
    var leg_enabled = true
    var dnp73_leg_enabled = true
    var leg_drive_gain: Float = 10
    var leg_turn_gain: Float = 0.5
    var leg_forward_damping: Float = 2
    var leg_lateral_damping: Float = 8
    var vision_scale: Float = M9Constants.default_vision_scale
    var motion_scale: Float = M9Constants.default_motion_scale
    var proprioception_scale: Float = M9Constants.default_proprioception_scale
    var proprio_contact_scale: Float = M9Constants.default_proprioception_scale
    var lattice_enabled = true
    var photoreceptor_rate_encoding_enabled = true
    var photoreceptor_dark_object_enabled = true
    var lmc_off_enabled = false
    var l2_off_enabled = true
    var world_sampling_enabled = true
    var luminance_highpass_enabled = false
    var l1_on_enabled = false
    var touch_lateralized_enabled = false
    var photoreceptor_current_scale: Float = M19Constants.rate_current()
    var acceptance_angle: Float = M18Constants.default_acceptance_angle
    var m11 = M11BodyParameters()

    var m11_parameters: M11BodyParameters {
        get { m11 }
        set { m11 = newValue }
    }

    func validate() throws {
        try neural_parameters.validate()
        try world_parameters.validate()
        try m11.validate()
        try M9SensoryConfiguration(
            vision_enabled: vision_enabled,
            motion_enabled: motion_enabled,
            proprioception_enabled: proprioception_enabled,
            vision_scale: vision_scale,
            motion_scale: motion_scale,
            proprioception_scale: proprioception_scale,
            proprio_contact_scale: proprio_contact_scale,
            lattice_enabled: lattice_enabled,
            photoreceptor_current_scale: photoreceptor_current_scale,
            acceptance_angle: acceptance_angle,
            photoreceptor_rate_encoding_enabled: photoreceptor_rate_encoding_enabled,
            photoreceptor_dark_object_enabled: photoreceptor_dark_object_enabled,
            lmc_off_enabled: lmc_off_enabled,
            l2_off_enabled: l2_off_enabled,
            world_sampling_enabled: world_sampling_enabled,
            luminance_highpass_enabled: luminance_highpass_enabled,
            l1_on_enabled: l1_on_enabled,
            touch_lateralized_enabled: touch_lateralized_enabled).validate()
        try M10Constants.validate_indices(node_count: M8Constants.node_count)
        try M86LegConstants.validate_indices(node_count: M8Constants.node_count)
        try M103Dnp73Constants.validate_indices(node_count: M8Constants.node_count)
        guard leg_drive_gain.isFinite, leg_drive_gain >= 0,
              leg_turn_gain.isFinite, leg_turn_gain >= 0,
              leg_forward_damping.isFinite, leg_forward_damping >= 0,
              leg_lateral_damping.isFinite, leg_lateral_damping >= 0 else {
            throw NeuralEngineError.invalidParameters("M86 leg gains/damping must be finite and non-negative")
        }
    }

    func parameter_checksum() -> String {
        let fingerprint = M8ParameterFingerprint(
            seed: seed,
            dt: neural_parameters.dt,
            resting_potential: neural_parameters.restingPotential,
            reset_potential: neural_parameters.resetPotential,
            threshold: neural_parameters.threshold,
            membrane_time_constant: neural_parameters.membraneTimeConstant,
            refractory_steps: neural_parameters.refractorySteps,
            synapses_enabled: neural_parameters.synapsesEnabled,
            sign_mapping_enabled: sign_mapping_enabled,
            synapse_current_per_count: neural_parameters.synapse_current_per_count,
            synaptic_tau: neural_parameters.synaptic_tau,
            synapse_weight_cap: neural_parameters.synapse_weight_cap,
            excitatory_reversal: neural_parameters.excitatory_reversal,
            inhibitory_reversal: neural_parameters.inhibitory_reversal,
            conductance_reversal_enabled: neural_parameters.conductance_reversal_enabled,
            split_conductance_enabled: neural_parameters.split_conductance_enabled,
            body_tick_interval: world_parameters.bodyTickInterval,
            mass: world_parameters.mass,
            moment_of_inertia: world_parameters.momentOfInertia,
            linear_damping: world_parameters.linearDamping,
            angular_damping: world_parameters.angularDamping,
            sensory_range: world_parameters.sensoryRange,
            sensory_current_scale: world_parameters.sensoryCurrentScale,
            body_radius: world_parameters.bodyRadius,
            boundary_restitution: world_parameters.boundaryRestitution,
            motor_force_gain: world_parameters.motorForceGain,
            motor_torque_gain: world_parameters.motorTorqueGain,
            sensory_enabled: world_parameters.sensoryEnabled,
            actuators_enabled: world_parameters.actuatorsEnabled,
            gravity: m11.gravity,
            gravity_enabled: m11.gravity_enabled,
            contact_enabled: m11.contact_enabled,
            ground_height: m11.ground_height,
            contact_spring: m11.contact_spring,
            contact_damper: m11.contact_damper,
            wall_spring: m11.wall_spring,
            wall_damper: m11.wall_damper,
            wall_restitution: m11.wall_restitution,
            height_mass: m11.height_mass,
            pitch_moment_of_inertia: m11.pitch_moment_of_inertia,
            pitch_damping: m11.pitch_damping,
            pitch_torque_gain: m11.pitch_torque_gain,
            m11_body_radius: m11.body_radius,
            vision_enabled: vision_enabled,
            motion_enabled: motion_enabled,
            proprioception_enabled: proprioception_enabled,
            vision_scale: vision_scale,
            motion_scale: motion_scale,
            proprioception_scale: proprioception_scale,
            proprio_contact_scale: proprio_contact_scale,
            lattice_enabled: lattice_enabled,
            photoreceptor_current_scale: photoreceptor_current_scale,
            acceptance_angle: acceptance_angle,
            photoreceptor_rate_encoding_enabled: photoreceptor_rate_encoding_enabled,
            photoreceptor_dark_object_enabled: photoreceptor_dark_object_enabled,
            lmc_off_enabled: lmc_off_enabled,
            l2_off_enabled: l2_off_enabled,
            world_sampling_enabled: world_sampling_enabled,
            luminance_highpass_enabled: luminance_highpass_enabled ? true : nil,
            l1_on_enabled: l1_on_enabled ? true : nil,
            touch_lateralized_enabled: touch_lateralized_enabled ? true : nil,
            ttmn_left_index: M10Constants.ttmn_left_index,
            ttmn_right_index: M10Constants.ttmn_right_index,
            dlm_index: M10Constants.dlm_index,
            dvm_index: M10Constants.dvm_index,
            b1_left_index: M10Constants.b1_left_index,
            b1_right_index: M10Constants.b1_right_index,
            ttmn_left_enabled: ttmn_left_enabled,
            ttmn_right_enabled: ttmn_right_enabled,
            dlm_enabled: dlm_enabled,
            dvm_enabled: dvm_enabled,
            b1_left_enabled: b1_left_enabled,
            b1_right_enabled: b1_right_enabled,
            leg_enabled: leg_enabled,
            dnp73_leg_enabled: dnp73_leg_enabled,
            leg_drive_gain: leg_drive_gain,
            leg_turn_gain: leg_turn_gain,
            leg_forward_damping: leg_forward_damping,
            leg_lateral_damping: leg_lateral_damping,
            leg_left_index: M86LegConstants.left_index,
            leg_right_index: M86LegConstants.right_index)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = (try? encoder.encode(fingerprint)) ?? Data()
        return M8Checksum.data(data)
    }
}

private struct M8ParameterFingerprint: Codable {
    let seed: UInt64
    let dt: Float
    let resting_potential: Float
    let reset_potential: Float
    let threshold: Float
    let membrane_time_constant: Float
    let refractory_steps: Int
    let synapses_enabled: Bool
    let sign_mapping_enabled: Bool
    let synapse_current_per_count: Float
    let synaptic_tau: Float
    let synapse_weight_cap: Float
    let excitatory_reversal: Float
    let inhibitory_reversal: Float
    let conductance_reversal_enabled: Bool
    let split_conductance_enabled: Bool
    let body_tick_interval: Int
    let mass: Float
    let moment_of_inertia: Float
    let linear_damping: Float
    let angular_damping: Float
    let sensory_range: Float
    let sensory_current_scale: Float
    let body_radius: Float
    let boundary_restitution: Float
    let motor_force_gain: Float
    let motor_torque_gain: Float
    let sensory_enabled: Bool
    let actuators_enabled: Bool
    let gravity: Float
    let gravity_enabled: Bool
    let contact_enabled: Bool
    let ground_height: Float
    let contact_spring: Float
    let contact_damper: Float
    let wall_spring: Float
    let wall_damper: Float
    let wall_restitution: Float
    let height_mass: Float
    let pitch_moment_of_inertia: Float
    let pitch_damping: Float
    let pitch_torque_gain: Float
    let m11_body_radius: Float
    let vision_enabled: Bool
    let motion_enabled: Bool
    let proprioception_enabled: Bool
    let vision_scale: Float
    let motion_scale: Float
    let proprioception_scale: Float
    let proprio_contact_scale: Float
    let lattice_enabled: Bool
    let photoreceptor_current_scale: Float
    let acceptance_angle: Float
    let photoreceptor_rate_encoding_enabled: Bool
    let photoreceptor_dark_object_enabled: Bool
    let lmc_off_enabled: Bool
    let l2_off_enabled: Bool
    let world_sampling_enabled: Bool
    let luminance_highpass_enabled: Bool?
    let l1_on_enabled: Bool?
    let touch_lateralized_enabled: Bool?
    let ttmn_left_index: Int
    let ttmn_right_index: Int
    let dlm_index: Int
    let dvm_index: Int
    let b1_left_index: Int
    let b1_right_index: Int
    let ttmn_left_enabled: Bool
    let ttmn_right_enabled: Bool
    let dlm_enabled: Bool
    let dvm_enabled: Bool
    let b1_left_enabled: Bool
    let b1_right_enabled: Bool
    let leg_enabled: Bool
    let dnp73_leg_enabled: Bool
    let leg_drive_gain: Float
    let leg_turn_gain: Float
    let leg_forward_damping: Float
    let leg_lateral_damping: Float
    let leg_left_index: Int
    let leg_right_index: Int
}

struct M8StepResult: Equatable {
    let step_index: Int
    let sensory_before: M3SensorSample
    let sensory_current: Float
    let sensory_inputs: [SensoryInput]
    let motor: MotorReadout
    let motors: [MotorReadout]
    let leg_motors: [MotorReadout]
    let actuation: M3Actuation
    let m11_actuation: M11Actuation
    let body_updated: Bool
    let body_tick: Int
    let body_after: M3Body
    let m11_body_after: M11Body
    let sensory_after: M3SensorSample
}

struct M8SnapshotEnvelope: Codable, Equatable {
    let schema: String
    let model_version: String
    let data_version: String
    let seed: UInt64
    let runtime_checksum: String
    let parameter_checksum: String
    let node_count: Int
    let edge_count: Int
    let step_index: Int
    let body_tick: Int
    let pending_plane_force: M3Vec2
    let pending_height_thrust: Float
    let pending_yaw_torque: Float
    let pending_pitch_torque: Float
    let pending_ticks: Int
    let world: M3World
    let m11_body: M11Body
    let mouse_velocity: M3Vec2
    let neural_file_bytes: Int
    let neural_checksum: String
}

final class M8Organism {
    let runtime: M8Runtime
    let configuration: M8Configuration
    private let lattice: M18Lattice
    private let neural: MetalLIFEngine
    private(set) var world: M3World
    private(set) var m11_body: M11Body
    private(set) var step_index = 0
    private(set) var body_tick = 0
    private let engine_graph: CSRGraph
    private(set) var mouse_velocity = M3Vec2.zero
    private var visual_yaw_offset: Float = 0
    private var pending_plane_force = M3Vec2.zero
    private var pending_height_thrust: Float = 0
    private var pending_yaw_torque: Float = 0
    private var pending_pitch_torque: Float = 0
    private var pending_ticks = 0
    private var previous_luminance: [Float] = []

    convenience init(runtime_directory: URL = M8Runtime.default_directory(),
                     configuration: M8Configuration = M8Configuration(),
                     world: M3World = M3Configuration.fixtureWorld,
                     m11_body: M11Body? = nil,
                     lattice_override: M18Lattice? = nil,
                     graph_override: CSRGraph? = nil,
                     graded_indices: Set<Int>? = nil,
                     graded_release_gain: Float = 1,
                     synaptic_delays: [Int: Int]? = nil,
                     synaptic_tau_map: [Int: Float]? = nil) throws {
        let runtime = try M8Runtime(directory: runtime_directory)
        try self.init(
            runtime: runtime,
            configuration: configuration,
            world: world,
            m11_body: m11_body,
            lattice_override: lattice_override,
            graph_override: graph_override,
            graded_indices: graded_indices,
            graded_release_gain: graded_release_gain,
            synaptic_delays: synaptic_delays,
            synaptic_tau_map: synaptic_tau_map)
    }

    init(runtime: M8Runtime,
         configuration: M8Configuration = M8Configuration(),
         world: M3World = M3Configuration.fixtureWorld,
         m11_body: M11Body? = nil,
         lattice_override: M18Lattice? = nil,
         graph_override: CSRGraph? = nil,
         graded_indices: Set<Int>? = nil,
         graded_release_gain: Float = 1,
         synaptic_delays: [Int: Int]? = nil,
         synaptic_tau_map: [Int: Float]? = nil) throws {
        try configuration.validate()
        try M10Constants.validate_indices(node_count: runtime.graph.nodeCount)
        try M86LegConstants.validate_indices(node_count: runtime.graph.nodeCount)
        try M103Dnp73Constants.validate_indices(node_count: runtime.graph.nodeCount)
        try world_parameters_validate(world: world, parameters: configuration.world_parameters)
        let initial_m11_body = m11_body ?? M11Body(world: world)
        try initial_m11_body.validate()
        if configuration.lattice_enabled,
           configuration.vision_enabled,
           configuration.world_parameters.sensoryEnabled,
           runtime.lattice.is_empty {
            throw NeuralEngineError.invalidRuntime(
                "M18 live lattice requires photoreceptor-lattice.json next to the MaleCNS runtime")
        }
        self.runtime = runtime
        self.configuration = configuration
        self.lattice = lattice_override ?? runtime.lattice
        self.world = world
        self.m11_body = initial_m11_body
        let resolved_graph = graph_override ?? runtime.graph
        self.engine_graph = resolved_graph
        let engine_source_signs: [Float]
        if configuration.sign_mapping_enabled {
            engine_source_signs = runtime.source_signs
        } else {
            engine_source_signs = try M8NTSignTable.disabled_source_signs(
                node_count: runtime.graph.nodeCount)
        }
        var resolved_taus: [Float]? = nil
        if let tau_map = synaptic_tau_map {
            var taus = Array(
                repeating: configuration.neural_parameters.synaptic_tau,
                count: resolved_graph.nodeCount)
            for (index, tau) in tau_map {
                guard index >= 0, index < resolved_graph.nodeCount,
                      tau.isFinite, tau >= 0 else {
                    throw NeuralEngineError.invalidParameters(
                        "M8 synaptic tau index/value out of range")
                }
                taus[index] = tau
            }
            resolved_taus = taus
        }
        var resolved_delays = Array(
            repeating: 0, count: resolved_graph.nodeCount)
        if let delay_map = synaptic_delays {
            for (index, tap) in delay_map {
                guard index >= 0, index < resolved_graph.nodeCount,
                      tap >= 0, tap < MetalLIFEngine.max_delay_taps else {
                    throw NeuralEngineError.invalidParameters(
                        "M8 synaptic delay index/tap out of range")
                }
                resolved_delays[index] = tap
            }
        }
        self.neural = try MetalLIFEngine(
            graph: resolved_graph,
            parameters: configuration.neural_parameters,
            source_signs: engine_source_signs,
            graded_indices: graded_indices,
            graded_release_gain: graded_release_gain,
            delay_taps: resolved_delays,
            synaptic_taus: resolved_taus)
        if !lattice.is_empty {
            previous_luminance = Array(
                repeating: Float.nan,
                count: lattice.photoreceptors.count)
        }
        sync_world_from_m11()
    }

    var sensory_index: Int { M8Constants.sensory_index }
    var motor_index: Int { M8Constants.motor_index }
    var motor_indices: [Int] { M10Constants.motor_indices }
    var neural_node_count: Int { runtime.graph.nodeCount }
    var neural_edge_count: Int { engine_graph.edgeCount }

    func outgoing_degree(of index: Int) -> Int {
        engine_graph.indptr[index + 1] - engine_graph.indptr[index]
    }

    func setStimulus(_ stimulus: M3Stimulus) throws {
        guard stimulus.position.x.isFinite, stimulus.position.y.isFinite,
              stimulus.radius.isFinite, stimulus.radius > 0,
              stimulus.strength.isFinite, stimulus.strength >= 0,
              stimulus.height.isFinite else {
            throw NeuralEngineError.invalidParameters("M8 stimulus is invalid")
        }
        world.stimulus = stimulus
    }

    func setMouseVelocity(_ mouse_velocity: M3Vec2) throws {
        guard mouse_velocity.x.isFinite, mouse_velocity.y.isFinite else {
            throw NeuralEngineError.invalidParameters("M8 mouse velocity is invalid")
        }
        self.mouse_velocity = mouse_velocity
    }

    func setVisualYawOffset(_ offset: Float) throws {
        guard offset.isFinite else {
            throw NeuralEngineError.invalidParameters("M8 visual_yaw_offset is not finite")
        }
        visual_yaw_offset = offset
    }

    /// Wall side in body frame: +1 = wall on body-left, −1 = body-right,
    /// 0 = head-on / ground / no wall. Ground normals carry no z-lateral.
    static func contact_lateral(normal: M11Vec3, yaw: Float) -> Float {
        guard normal.x.isFinite, normal.y.isFinite, yaw.isFinite else { return 0 }
        let lateral = -normal.x * sin(yaw) + normal.y * cos(yaw)
        return max(-1, min(1, lateral))
    }

    @discardableResult
    func step(sensory_current_override: Float? = nil,
              sensory_inputs_override: [SensoryInput]? = nil) throws -> M8StepResult {
        let sensory_before = M3WorldPhysics.sample_sensor(
            world: world, parameters: configuration.world_parameters)
        let sensory_inputs: [SensoryInput]
        if sensory_current_override != nil, sensory_inputs_override != nil {
            throw NeuralEngineError.invalidParameters(
                "M8 cannot combine sensory_current_override and sensory_inputs_override")
        } else if let sensory_inputs_override {
            for input in sensory_inputs_override {
                guard input.index >= 0,
                      input.index < neural_node_count,
                      input.current.isFinite else {
                    throw NeuralEngineError.invalidParameters(
                        "M8 sensory_inputs_override entry is invalid")
                }
            }
            sensory_inputs = sensory_inputs_override
        } else if let sensory_current_override {
            // This scalar path is retained only as an explicit full-graph
            // probe; the live path below always uses the M9 mapper.
            guard sensory_current_override.isFinite else {
                throw NeuralEngineError.invalidParameters("M8 sensory current is not finite")
            }
            sensory_inputs = configuration.world_parameters.sensoryEnabled
                ? [SensoryInput(index: M9Constants.vision_left_index,
                                current: sensory_current_override)] : []
        } else {
            sensory_inputs = M9Sensory.currents(
                world: world,
                mouse_velocity: mouse_velocity,
                world_parameters: configuration.world_parameters,
                configuration: M9SensoryConfiguration(
                    vision_enabled: configuration.vision_enabled,
                    motion_enabled: configuration.motion_enabled,
                    proprioception_enabled: configuration.proprioception_enabled,
                    vision_scale: configuration.vision_scale,
                    motion_scale: configuration.motion_scale,
                    proprioception_scale: configuration.proprioception_scale,
                    proprio_contact_scale: configuration.proprio_contact_scale,
                    lattice_enabled: configuration.lattice_enabled,
                    photoreceptor_current_scale: configuration.photoreceptor_current_scale,
                    acceptance_angle: configuration.acceptance_angle,
                    photoreceptor_rate_encoding_enabled:
                        configuration.photoreceptor_rate_encoding_enabled,
                    photoreceptor_dark_object_enabled:
                        configuration.photoreceptor_dark_object_enabled,
                    lmc_off_enabled: configuration.lmc_off_enabled,
                    l2_off_enabled: configuration.l2_off_enabled,
                    world_sampling_enabled: configuration.world_sampling_enabled,
                    luminance_highpass_enabled: configuration.luminance_highpass_enabled,
                    l1_on_enabled: configuration.l1_on_enabled,
                    touch_lateralized_enabled: configuration.touch_lateralized_enabled),
                contact_depth: m11_body.contact_depth,
                in_contact: m11_body.in_contact,
                contact_lateral: Self.contact_lateral(
                    normal: m11_body.contact_normal, yaw: m11_body.yaw),
                height: m11_body.height,
                pitch: m11_body.pitch,
                lattice: lattice,
                visual_yaw_offset: visual_yaw_offset,
                previous_luminance: &previous_luminance)
        }
        let sensory_current = sensory_inputs.first(
            where: { $0.index == M9Constants.vision_left_index })?.current ?? 0
        try neural.stepWithoutReadback(sensory_inputs: sensory_inputs)
        let motors = try neural.readout(indices: M10Constants.motor_indices)
        guard motors.count == M10Constants.motor_indices.count,
              let motor = motors.first(where: { $0.index == M8Constants.motor_index }) else {
            throw NeuralEngineError.invalidRuntime("M10 reduced motor readouts were not returned")
        }
        let leg_motors = try neural.readout(indices: M86LegConstants.leg_indices)
        guard leg_motors.map(\.index) == M86LegConstants.leg_indices else {
            throw NeuralEngineError.invalidRuntime("M86 leg readouts were not returned")
        }
        let actuation = M10Actuation.make_actuation(
            motors: motors,
            body_angle: world.body.angle,
            force_gain: configuration.world_parameters.motorForceGain,
            torque_gain: configuration.world_parameters.motorTorqueGain,
            actuators_enabled: configuration.world_parameters.actuatorsEnabled,
            ttmn_left_enabled: configuration.ttmn_left_enabled,
            ttmn_right_enabled: configuration.ttmn_right_enabled,
            dlm_enabled: configuration.dlm_enabled,
            dvm_enabled: configuration.dvm_enabled,
            b1_left_enabled: configuration.b1_left_enabled,
            b1_right_enabled: configuration.b1_right_enabled)
        let m11_actuation = M11Actuation.make(
            motors: motors,
            body_yaw: m11_body.yaw,
            force_gain: configuration.world_parameters.motorForceGain,
            torque_gain: configuration.world_parameters.motorTorqueGain,
            pitch_torque_gain: configuration.m11.pitch_torque_gain,
            actuators_enabled: configuration.world_parameters.actuatorsEnabled,
            ttmn_left_enabled: configuration.ttmn_left_enabled,
            ttmn_right_enabled: configuration.ttmn_right_enabled,
            dlm_enabled: configuration.dlm_enabled,
            dvm_enabled: configuration.dvm_enabled,
            b1_left_enabled: configuration.b1_left_enabled,
            b1_right_enabled: configuration.b1_right_enabled)
        var leg_plane_force = M3Vec2.zero
        var leg_yaw_torque: Float = 0
        if configuration.leg_enabled,
           configuration.world_parameters.actuatorsEnabled {
            let left_spike = M86LegPlant.is_spiking(M86LegConstants.left_index, leg_motors)
            let right_spike = M86LegPlant.is_spiking(M86LegConstants.right_index, leg_motors)
            leg_plane_force = M86LegPlant.plane_force(
                left_spike: left_spike,
                right_spike: right_spike,
                body_yaw: m11_body.yaw,
                drive_gain: configuration.leg_drive_gain)
            leg_yaw_torque = M86LegPlant.yaw_torque(
                left_spike: left_spike,
                right_spike: right_spike,
                turn_gain: configuration.leg_turn_gain)
            // M103 second leg pair (user-approved): touch-descending DNp73
            // shares the M86 differential gains (ledger engineering
            // approximation); its own flag so probes can isolate it.
            if configuration.dnp73_leg_enabled {
                let dnp73_readout = try neural.readout(indices: M103Dnp73Constants.leg_indices)
                let dnp73_left = M86LegPlant.is_spiking(
                    M103Dnp73Constants.left_index, dnp73_readout)
                let dnp73_right = M86LegPlant.is_spiking(
                    M103Dnp73Constants.right_index, dnp73_readout)
                leg_plane_force = leg_plane_force + M86LegPlant.plane_force(
                    left_spike: dnp73_left,
                    right_spike: dnp73_right,
                    body_yaw: m11_body.yaw,
                    drive_gain: configuration.leg_drive_gain)
                leg_yaw_torque = leg_yaw_torque + M86LegPlant.yaw_torque(
                    left_spike: dnp73_left,
                    right_spike: dnp73_right,
                    turn_gain: configuration.leg_turn_gain)
            }
        }
        pending_plane_force = pending_plane_force + m11_actuation.plane_force + leg_plane_force
        pending_height_thrust += m11_actuation.height_thrust
        pending_yaw_torque += m11_actuation.yaw_torque + leg_yaw_torque
        pending_pitch_torque += m11_actuation.pitch_torque
        pending_ticks += 1
        var body_updated = false
        if pending_ticks == configuration.world_parameters.bodyTickInterval {
            let interval = Float(configuration.world_parameters.bodyTickInterval)
            m11_body.integrate(
                actuation: M11Actuation(
                    plane_force: pending_plane_force * (1 / interval),
                    height_thrust: pending_height_thrust / interval,
                    yaw_torque: pending_yaw_torque / interval,
                    pitch_torque: pending_pitch_torque / interval),
                dt: configuration.world_parameters.dt * interval,
                parameters: configuration.m11,
                boundary: world.boundary,
                world_parameters: configuration.world_parameters,
                leg_planar_damping: configuration.leg_enabled
                    ? (forward: configuration.leg_forward_damping,
                       lateral: configuration.leg_lateral_damping)
                    : nil)
            sync_world_from_m11()
            pending_plane_force = .zero
            pending_height_thrust = 0
            pending_yaw_torque = 0
            pending_pitch_torque = 0
            pending_ticks = 0
            body_tick += 1
            body_updated = true
        }
        step_index += 1
        return M8StepResult(
            step_index: step_index - 1,
            sensory_before: sensory_before,
            sensory_current: sensory_current,
            sensory_inputs: sensory_inputs,
            motor: motor,
            motors: motors,
            leg_motors: leg_motors,
            actuation: actuation,
            m11_actuation: m11_actuation,
            body_updated: body_updated,
            body_tick: body_tick,
            body_after: world.body,
            m11_body_after: m11_body,
            sensory_after: M3WorldPhysics.sample_sensor(
                world: world, parameters: configuration.world_parameters))
    }

    private func sync_world_from_m11() {
        world.body.position = m11_body.position
        world.body.velocity = m11_body.velocity
        world.body.angle = m11_body.yaw
        world.body.angularVelocity = m11_body.yaw_velocity
    }

    func readout(indices: [Int]) throws -> [MotorReadout] {
        try neural.readout(indices: indices)
    }

    /// This low-level probe is used only by the full-graph self-check.
    func neural_step_for_check(sensory_inputs: [SensoryInput],
                               readout_indices: [Int]) throws -> [MotorReadout] {
        try neural.stepWithoutReadback(sensory_inputs: sensory_inputs)
        return try neural.readout(indices: readout_indices)
    }

    func snapshot_parts() throws -> (M8SnapshotEnvelope, Data) {
        let neural_data = neural.snapshotData()
        let envelope = M8SnapshotEnvelope(
            schema: M8Constants.snapshot_schema,
            model_version: M8Constants.model_version,
            data_version: M8Constants.data_version,
            seed: configuration.seed,
            runtime_checksum: runtime.manifest_checksum,
            parameter_checksum: configuration.parameter_checksum(),
            node_count: runtime.graph.nodeCount,
            edge_count: runtime.graph.edgeCount,
            step_index: step_index,
            body_tick: body_tick,
            pending_plane_force: pending_plane_force,
            pending_height_thrust: pending_height_thrust,
            pending_yaw_torque: pending_yaw_torque,
            pending_pitch_torque: pending_pitch_torque,
            pending_ticks: pending_ticks,
            world: world,
            m11_body: m11_body,
            mouse_velocity: mouse_velocity,
            neural_file_bytes: neural_data.count,
            neural_checksum: M8Checksum.data(neural_data))
        return (envelope, neural_data)
    }

    func restore(envelope: M8SnapshotEnvelope, neural_data: Data) throws {
        guard envelope.schema == M8Constants.snapshot_schema,
              envelope.model_version == M8Constants.model_version,
              envelope.data_version == M8Constants.data_version else {
            throw NeuralEngineError.invalidRuntime(
                "M8 snapshot schema/model/data version mismatch; refusing reset")
        }
        guard envelope.seed == configuration.seed,
              envelope.runtime_checksum == runtime.manifest_checksum,
              envelope.parameter_checksum == configuration.parameter_checksum(),
              envelope.node_count == runtime.graph.nodeCount,
              envelope.edge_count == runtime.graph.edgeCount,
              envelope.neural_file_bytes == neural_data.count,
              envelope.neural_checksum == M8Checksum.data(neural_data),
              envelope.step_index >= 0,
              envelope.body_tick >= 0,
              envelope.pending_ticks >= 0,
              envelope.pending_ticks < configuration.world_parameters.bodyTickInterval,
              envelope.pending_plane_force.x.isFinite,
              envelope.pending_plane_force.y.isFinite,
              envelope.pending_height_thrust.isFinite,
              envelope.pending_yaw_torque.isFinite,
              envelope.pending_pitch_torque.isFinite,
              envelope.mouse_velocity.x.isFinite,
              envelope.mouse_velocity.y.isFinite else {
            throw NeuralEngineError.invalidRuntime("M8 snapshot metadata or clocks are invalid")
        }
        try world_parameters_validate(world: envelope.world, parameters: configuration.world_parameters)
        try envelope.m11_body.validate()
        try neural.restore(snapshot_data: neural_data)
        world = envelope.world
        m11_body = envelope.m11_body
        sync_world_from_m11()
        mouse_velocity = envelope.mouse_velocity
        step_index = envelope.step_index
        body_tick = envelope.body_tick
        pending_plane_force = envelope.pending_plane_force
        pending_height_thrust = envelope.pending_height_thrust
        pending_yaw_torque = envelope.pending_yaw_torque
        pending_pitch_torque = envelope.pending_pitch_torque
        pending_ticks = envelope.pending_ticks
    }
}

private func world_parameters_validate(world: M3World,
                                       parameters: M3WorldParameters) throws {
    guard world.boundary.minX.isFinite, world.boundary.maxX.isFinite,
          world.boundary.minY.isFinite, world.boundary.maxY.isFinite,
          world.boundary.minX < world.boundary.maxX,
          world.boundary.minY < world.boundary.maxY,
          world.body.position.x.isFinite, world.body.position.y.isFinite,
          world.body.velocity.x.isFinite, world.body.velocity.y.isFinite,
          world.body.angle.isFinite, world.body.angularVelocity.isFinite,
          world.stimulus.position.x.isFinite, world.stimulus.position.y.isFinite,
          world.stimulus.radius.isFinite, world.stimulus.radius > 0,
          world.stimulus.strength.isFinite, world.stimulus.strength >= 0 else {
        throw NeuralEngineError.invalidRuntime("M8 world state is invalid")
    }
    try parameters.validate()
}

enum M8Checksum {
    static func data(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}

enum M8SnapshotStore {
    static func default_url() throws -> URL {
        let directory = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true)
            .appendingPathComponent("DigitalFly", isDirectory: true)
        return directory.appendingPathComponent("m8-snapshot.json")
    }

    static func neural_url(for snapshot_url: URL) -> URL {
        snapshot_url.deletingPathExtension().appendingPathExtension("neural.bin")
    }

    static func save(_ organism: M8Organism, to snapshot_url: URL) throws {
        let (envelope, neural_data) = try organism.snapshot_parts()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let envelope_data = try encoder.encode(envelope)
        let directory = snapshot_url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let neural_url = neural_url(for: snapshot_url)
        let neural_temp = directory.appendingPathComponent(
            ".m8-neural-\(UUID().uuidString).tmp")
        let envelope_temp = directory.appendingPathComponent(
            ".m8-envelope-\(UUID().uuidString).tmp")
        defer {
            try? FileManager.default.removeItem(at: neural_temp)
            try? FileManager.default.removeItem(at: envelope_temp)
        }
        try neural_data.write(to: neural_temp, options: .atomic)
        try envelope_data.write(to: envelope_temp, options: .atomic)
        try replace(neural_temp, at: neural_url)
        try replace(envelope_temp, at: snapshot_url)
    }

    static func load(from snapshot_url: URL, into organism: M8Organism) throws {
        let envelope_data: Data
        do {
            envelope_data = try Data(contentsOf: snapshot_url)
        } catch {
            throw NeuralEngineError.invalidRuntime("M8 snapshot cannot be read; refusing reset: \(error)")
        }
        let envelope: M8SnapshotEnvelope
        do {
            envelope = try JSONDecoder().decode(M8SnapshotEnvelope.self, from: envelope_data)
        } catch {
            throw NeuralEngineError.invalidRuntime("M8 snapshot envelope is malformed; refusing reset")
        }
        let neural_url = neural_url(for: snapshot_url)
        let neural_data: Data
        do {
            neural_data = try Data(contentsOf: neural_url)
        } catch {
            throw NeuralEngineError.invalidRuntime(
                "M8 neural snapshot is missing or unreadable; refusing reset: \(error)")
        }
        try organism.restore(envelope: envelope, neural_data: neural_data)
    }

    private static func replace(_ temporary_url: URL, at destination_url: URL) throws {
        if FileManager.default.fileExists(atPath: destination_url.path) {
            _ = try FileManager.default.replaceItemAt(destination_url, withItemAt: temporary_url)
        } else {
            try FileManager.default.moveItem(at: temporary_url, to: destination_url)
        }
    }
}
