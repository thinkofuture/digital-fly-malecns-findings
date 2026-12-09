import Foundation

enum M9Constants {
    static let vision_left_index = 5_864
    static let vision_left_body_id = 16_394
    static let vision_right_index = 16_036
    static let vision_right_body_id = 27_769

    static let motion_hse_left_index = 26
    static let motion_hse_left_body_id = 10_034
    static let motion_hse_right_index = 11
    static let motion_hse_right_body_id = 10_016
    static let motion_vs_left_index = 4
    static let motion_vs_left_body_id = 10_006
    static let motion_vs_right_index = 8
    static let motion_vs_right_body_id = 10_012

    static let proprioception_jo_left_index = 21_508
    static let proprioception_jo_left_body_id = 33_970
    static let proprioception_jo_right_index = 94_083
    static let proprioception_jo_right_body_id = 126_689
    static let proprioception_snch10_left_index = 153_617
    static let proprioception_snch10_left_body_id = 811_623
    static let proprioception_snch10_right_index = 155_798
    static let proprioception_snch10_right_body_id = 814_353

    static let default_vision_scale: Float = 24_000
    static let default_motion_scale: Float = 1_000
    static let default_proprioception_scale: Float = 1_000
    static let full_graph_node_count = 166_700

    static let locked_indices = [
        vision_left_index,
        vision_right_index,
        motion_hse_left_index,
        motion_hse_right_index,
        motion_vs_left_index,
        motion_vs_right_index,
        proprioception_jo_left_index,
        proprioception_jo_right_index,
        proprioception_snch10_left_index,
        proprioception_snch10_right_index
    ]

    static func validate_indices(node_count: Int) throws {
        guard node_count > 0,
              locked_indices.allSatisfy({ $0 >= 0 && $0 < node_count }) else {
            throw NeuralEngineError.invalidRuntime(
                "M9 locked sensory/projection indices are outside the loaded graph")
        }
    }
}

struct M9SensoryConfiguration: Equatable {
    var vision_enabled = true
    var motion_enabled = true
    var proprioception_enabled = true
    var vision_scale: Float = M9Constants.default_vision_scale
    var motion_scale: Float = M9Constants.default_motion_scale
    var proprioception_scale: Float = M9Constants.default_proprioception_scale
    var proprio_contact_scale: Float = M9Constants.default_proprioception_scale
    var lattice_enabled = false
    var photoreceptor_current_scale: Float = M18Constants.default_photoreceptor_current_scale
    var acceptance_angle: Float = M18Constants.default_acceptance_angle
    var photoreceptor_rate_encoding_enabled = false
    var photoreceptor_dark_object_enabled = false
    var lmc_off_enabled = false
    var l2_off_enabled = false
    var world_sampling_enabled = false
    var luminance_highpass_enabled = false
    var l1_on_enabled = false
    var touch_lateralized_enabled = false

    func validate() throws {
        let scales = [
            vision_scale,
            motion_scale,
            proprioception_scale,
            proprio_contact_scale,
            photoreceptor_current_scale
        ]
        guard scales.allSatisfy(\.isFinite) && scales.allSatisfy({ $0 >= 0 }),
              acceptance_angle.isFinite,
              acceptance_angle > 0,
              acceptance_angle <= Float.pi else {
            throw NeuralEngineError.invalidParameters("M9 sensory scales must be finite and non-negative")
        }
    }
}

enum M9Sensory {
    static func currents(
        world: M3World,
        mouse_velocity: M3Vec2,
        world_parameters: M3WorldParameters,
        configuration: M9SensoryConfiguration = M9SensoryConfiguration(),
        contact_depth: Float = 0,
        in_contact: Bool = false,
        contact_lateral: Float = 0,
        height: Float = 0,
        pitch: Float = 0,
        lattice: M18Lattice = .empty,
        visual_yaw_offset: Float = 0) -> [SensoryInput] {
        var ignored_previous_luminance: [Float] = []
        return currents(
            world: world,
            mouse_velocity: mouse_velocity,
            world_parameters: world_parameters,
            configuration: configuration,
            contact_depth: contact_depth,
            in_contact: in_contact,
            contact_lateral: contact_lateral,
            height: height,
            pitch: pitch,
            lattice: lattice,
            visual_yaw_offset: visual_yaw_offset,
            previous_luminance: &ignored_previous_luminance)
    }

    static func currents(
        world: M3World,
        mouse_velocity: M3Vec2,
        world_parameters: M3WorldParameters,
        configuration: M9SensoryConfiguration = M9SensoryConfiguration(),
        contact_depth: Float = 0,
        in_contact: Bool = false,
        contact_lateral: Float = 0,
        height: Float = 0,
        pitch: Float = 0,
        lattice: M18Lattice = .empty,
        visual_yaw_offset: Float = 0,
        previous_luminance: inout [Float]) -> [SensoryInput] {
        guard world_parameters.sensoryEnabled,
              world_parameters.sensoryRange.isFinite,
              world_parameters.sensoryRange > 0,
              world_parameters.sensoryCurrentScale.isFinite,
              world_parameters.sensoryCurrentScale >= 0,
              world_parameters.bodyRadius.isFinite,
              world_parameters.bodyRadius > 0,
              world.body.position.x.isFinite,
              world.body.position.y.isFinite,
              world.body.angle.isFinite,
              world.body.velocity.x.isFinite,
              world.body.velocity.y.isFinite,
              world.body.angularVelocity.isFinite,
              world.stimulus.position.x.isFinite,
              world.stimulus.position.y.isFinite,
              world.stimulus.radius.isFinite,
              world.stimulus.radius > 0,
              world.stimulus.strength.isFinite,
              world.stimulus.strength >= 0,
              world.stimulus.height.isFinite,
              mouse_velocity.x.isFinite,
              mouse_velocity.y.isFinite,
              contact_depth.isFinite,
              contact_depth >= 0,
              contact_lateral.isFinite,
              height.isFinite,
              pitch.isFinite,
              visual_yaw_offset.isFinite else {
            return []
        }
        guard (try? configuration.validate()) != nil else { return [] }

        var inputs: [SensoryInput] = []
        inputs.reserveCapacity(
            configuration.lattice_enabled ? lattice.photoreceptors.count + 8 : 10)

        let delta_x = world.stimulus.position.x - world.body.position.x
        let delta_y = world.stimulus.position.y - world.body.position.y
        let distance = sqrt(delta_x * delta_x + delta_y * delta_y)
        let gap = max(
            0,
            distance - world.stimulus.radius - world_parameters.bodyRadius)
        let distance_decay = max(
            0,
            min(1, (world_parameters.sensoryRange - gap) / world_parameters.sensoryRange))
        let base_intensity = distance_decay * world.stimulus.strength

        // The body-frame transform makes the two photoreceptors respond to
        // opposite hemifields while preserving the existing M3 world frame.
        let stimulus_in_body_frame = rotate_to_body(
            M3Vec2(x: delta_x, y: delta_y),
            angle: world.body.angle)
        if configuration.vision_enabled {
            if configuration.lattice_enabled {
                if configuration.world_sampling_enabled {
                    inputs.append(contentsOf: M71WorldVision.currents(
                        world: world,
                        lattice: lattice,
                        photoreceptor_current_scale: configuration.photoreceptor_current_scale,
                        l2_off_enabled: configuration.l2_off_enabled,
                        body_height: height,
                        yaw: world.body.angle + visual_yaw_offset,
                        pitch: pitch,
                        luminance_highpass_enabled: configuration.luminance_highpass_enabled,
                        l1_on_enabled: configuration.l1_on_enabled,
                        previous_luminance: &previous_luminance))
                } else {
                    inputs.append(contentsOf: M18LatticeMapper.currents(
                        world: world,
                        world_parameters: world_parameters,
                        lattice: lattice,
                        photoreceptor_current_scale: configuration.photoreceptor_current_scale,
                        acceptance_angle: configuration.acceptance_angle,
                        rate_encoding_enabled: configuration.photoreceptor_rate_encoding_enabled,
                        dark_object_enabled: configuration.photoreceptor_dark_object_enabled,
                        lmc_off_enabled: configuration.lmc_off_enabled,
                        l2_off_enabled: configuration.l2_off_enabled,
                        body_height: height))
                }
            } else {
                let vision_scale_ratio = configuration.vision_scale / M9Constants.default_vision_scale
                let current_scale = world_parameters.sensoryCurrentScale * vision_scale_ratio
                append(
                    index: M9Constants.vision_left_index,
                    current: base_intensity * max(0, -stimulus_in_body_frame.x) * current_scale,
                    to: &inputs)
                append(
                    index: M9Constants.vision_right_index,
                    current: base_intensity * max(0, stimulus_in_body_frame.x) * current_scale,
                    to: &inputs)
            }
        }

        // Mouse velocity is converted to normalized world units before this
        // point. Motion channels use the body frame, not the stimulus point.
        let mouse_velocity_in_body_frame = rotate_to_body(
            mouse_velocity,
            angle: world.body.angle)
        if configuration.motion_enabled {
            append(
                index: M9Constants.motion_hse_right_index,
                current: max(0, mouse_velocity_in_body_frame.x) * configuration.motion_scale,
                to: &inputs)
            append(
                index: M9Constants.motion_hse_left_index,
                current: max(0, -mouse_velocity_in_body_frame.x) * configuration.motion_scale,
                to: &inputs)
            append(
                index: M9Constants.motion_vs_right_index,
                current: max(0, mouse_velocity_in_body_frame.y) * configuration.motion_scale,
                to: &inputs)
            append(
                index: M9Constants.motion_vs_left_index,
                current: max(0, -mouse_velocity_in_body_frame.y) * configuration.motion_scale,
                to: &inputs)
        }

        // Proprioception uses the body's existing angular velocity and world
        // x velocity. These are engineering mappings, not calibrated FeCO/JO
        // models or semantic balance variables. Contact and height are added
        // to these same locked channels so ground and air are distinguishable.
        if configuration.proprioception_enabled {
            let contact_current = in_contact
                ? (1 + contact_depth) * configuration.proprio_contact_scale
                : 0
            let height_current = max(0, height) * configuration.proprioception_scale
            // Lateralized touch (probe-only, live default off): wall side
            // splits the conserved contact current across the midline instead
            // of driving both sides equally. +lateral = wall on body-left.
            let lateral = configuration.touch_lateralized_enabled && in_contact
                ? max(-1, min(1, contact_lateral)) : 0
            let contact_left = contact_current * (1 + lateral)
            let contact_right = contact_current * (1 - lateral)
            append(
                index: M9Constants.proprioception_jo_left_index,
                current: max(0, world.body.angularVelocity) * configuration.proprioception_scale +
                    contact_left + height_current,
                to: &inputs)
            append(
                index: M9Constants.proprioception_jo_right_index,
                current: max(0, -world.body.angularVelocity) * configuration.proprioception_scale +
                    contact_right + height_current,
                to: &inputs)
            append(
                index: M9Constants.proprioception_snch10_left_index,
                current: max(0, world.body.velocity.x) * configuration.proprioception_scale +
                    contact_left + height_current,
                to: &inputs)
            append(
                index: M9Constants.proprioception_snch10_right_index,
                current: max(0, -world.body.velocity.x) * configuration.proprioception_scale +
                    contact_right + height_current,
                to: &inputs)
        }

        return inputs
    }

    static func currents(
        world: M3World,
        mouse_velocity: M3Vec2,
        world_parameters: M3WorldParameters,
        vision_enabled: Bool,
        motion_enabled: Bool,
        proprioception_enabled: Bool,
        vision_scale: Float,
        motion_scale: Float,
        proprioception_scale: Float) -> [SensoryInput] {
        currents(
            world: world,
            mouse_velocity: mouse_velocity,
            world_parameters: world_parameters,
            configuration: M9SensoryConfiguration(
                vision_enabled: vision_enabled,
                motion_enabled: motion_enabled,
                proprioception_enabled: proprioception_enabled,
                vision_scale: vision_scale,
                motion_scale: motion_scale,
                proprioception_scale: proprioception_scale))
    }

    private static func rotate_to_body(_ vector: M3Vec2, angle: Float) -> M3Vec2 {
        let cosine = cos(angle)
        let sine = sin(angle)
        return M3Vec2(
            x: cosine * vector.x + sine * vector.y,
            y: -sine * vector.x + cosine * vector.y)
    }

    private static func append(index: Int,
                               current: Float,
                               to inputs: inout [SensoryInput]) {
        guard current.isFinite, current > 0 else { return }
        inputs.append(SensoryInput(index: index, current: current))
    }
}

typealias M9SensoryMapper = M9Sensory

enum M9Runner {
    static func check() throws {
        let parameters = M3WorldParameters()
        let body = M3Body(
            position: .zero,
            velocity: .zero,
            angle: 0,
            angularVelocity: 0)
        let left_world = M3World(
            boundary: M3Boundary(minX: -1, maxX: 1, minY: -1, maxY: 1),
            body: body,
            stimulus: M3Stimulus(
                position: M3Vec2(x: -0.4, y: 0),
                radius: 0.04,
                strength: 1))
        let right_world = M3World(
            boundary: left_world.boundary,
            body: body,
            stimulus: M3Stimulus(
                position: M3Vec2(x: 0.4, y: 0),
                radius: 0.04,
                strength: 1))
        let left = M9Sensory.currents(
            world: left_world,
            mouse_velocity: .zero,
            world_parameters: parameters)
        let right = M9Sensory.currents(
            world: right_world,
            mouse_velocity: .zero,
            world_parameters: parameters)
        try require(
            current(M9Constants.vision_left_index, in: left) >
                current(M9Constants.vision_left_index, in: right) &&
                current(M9Constants.vision_right_index, in: right) >
                current(M9Constants.vision_right_index, in: left),
            "left/right directional vision did not separate")

        let forward_world = right_world
        let positive_x = M9Sensory.currents(
            world: forward_world,
            mouse_velocity: M3Vec2(x: 1, y: 0),
            world_parameters: parameters)
        let negative_x = M9Sensory.currents(
            world: forward_world,
            mouse_velocity: M3Vec2(x: -1, y: 0),
            world_parameters: parameters)
        try require(
            current(M9Constants.motion_hse_right_index, in: positive_x) >
                current(M9Constants.motion_hse_left_index, in: positive_x) &&
                current(M9Constants.motion_hse_left_index, in: negative_x) >
                current(M9Constants.motion_hse_right_index, in: negative_x) &&
                current(M9Constants.vision_right_index, in: positive_x) ==
                current(M9Constants.vision_right_index, in: negative_x),
            "horizontal motion did not separate HSE channels")

        let positive_y = M9Sensory.currents(
            world: forward_world,
            mouse_velocity: M3Vec2(x: 0, y: 1),
            world_parameters: parameters)
        let negative_y = M9Sensory.currents(
            world: forward_world,
            mouse_velocity: M3Vec2(x: 0, y: -1),
            world_parameters: parameters)
        try require(
            current(M9Constants.motion_vs_right_index, in: positive_y) >
                current(M9Constants.motion_vs_left_index, in: positive_y) &&
                current(M9Constants.motion_vs_left_index, in: negative_y) >
                current(M9Constants.motion_vs_right_index, in: negative_y),
            "vertical motion did not separate VS channels")

        var positive_angular_world = forward_world
        positive_angular_world.body.angularVelocity = 1
        var negative_angular_world = forward_world
        negative_angular_world.body.angularVelocity = -1
        let positive_angular = M9Sensory.currents(
            world: positive_angular_world,
            mouse_velocity: .zero,
            world_parameters: parameters)
        let negative_angular = M9Sensory.currents(
            world: negative_angular_world,
            mouse_velocity: .zero,
            world_parameters: parameters)
        try require(
            current(M9Constants.proprioception_jo_left_index, in: positive_angular) >
                current(M9Constants.proprioception_jo_right_index, in: positive_angular) &&
                current(M9Constants.proprioception_jo_right_index, in: negative_angular) >
                current(M9Constants.proprioception_jo_left_index, in: negative_angular),
            "angular proprioception did not separate JO channels")

        var positive_linear_world = forward_world
        positive_linear_world.body.velocity.x = 1
        var negative_linear_world = forward_world
        negative_linear_world.body.velocity.x = -1
        let positive_linear = M9Sensory.currents(
            world: positive_linear_world,
            mouse_velocity: .zero,
            world_parameters: parameters)
        let negative_linear = M9Sensory.currents(
            world: negative_linear_world,
            mouse_velocity: .zero,
            world_parameters: parameters)
        try require(
            current(M9Constants.proprioception_snch10_left_index, in: positive_linear) >
                current(M9Constants.proprioception_snch10_right_index, in: positive_linear) &&
                current(M9Constants.proprioception_snch10_right_index, in: negative_linear) >
                current(M9Constants.proprioception_snch10_left_index, in: negative_linear),
            "linear proprioception did not separate SNch10 channels")

        let motion_disabled = M9SensoryConfiguration(
            vision_enabled: true,
            motion_enabled: false,
            proprioception_enabled: true,
            vision_scale: M9Constants.default_vision_scale,
            motion_scale: M9Constants.default_motion_scale,
            proprioception_scale: M9Constants.default_proprioception_scale)
        try require(
            M9Sensory.currents(
                world: forward_world,
                mouse_velocity: M3Vec2(x: 1, y: 0),
                world_parameters: parameters,
                configuration: motion_disabled) ==
                M9Sensory.currents(
                    world: forward_world,
                    mouse_velocity: M3Vec2(x: -1, y: 0),
                    world_parameters: parameters,
                    configuration: motion_disabled),
            "motion ablation did not remove velocity differences")

        let vision_disabled = M9SensoryConfiguration(
            vision_enabled: false,
            motion_enabled: true,
            proprioception_enabled: true,
            vision_scale: M9Constants.default_vision_scale,
            motion_scale: M9Constants.default_motion_scale,
            proprioception_scale: M9Constants.default_proprioception_scale)
        try require(
            M9Sensory.currents(
                world: left_world,
                mouse_velocity: .zero,
                world_parameters: parameters,
                configuration: vision_disabled) ==
                M9Sensory.currents(
                    world: right_world,
                    mouse_velocity: .zero,
                    world_parameters: parameters,
                    configuration: vision_disabled),
            "vision ablation did not remove spatial differences")

        try require(
            M9Constants.locked_indices.allSatisfy({ $0 < M9Constants.full_graph_node_count }),
            "M9 locked index is outside the full graph")
        try require(
            M9Sensory.currents(
                world: left_world,
                mouse_velocity: .zero,
                world_parameters: parameters)
                .allSatisfy({ $0.current > 0 && $0.index >= 0 }),
            "M9 mapper emitted an invalid or zero current")
        print("M9 self-check: PASS directional vision, mouse motion, proprioception, ablations")
    }

    private static func current(_ index: Int, in inputs: [SensoryInput]) -> Float {
        inputs.first(where: { $0.index == index })?.current ?? 0
    }

    private static func require(_ condition: Bool, _ message: String) throws {
        guard condition else {
            throw NeuralEngineError.invalidRuntime(message)
        }
    }
}
