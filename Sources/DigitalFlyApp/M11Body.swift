import Foundation

struct M11Vec3: Equatable, Codable {
    var x: Float
    var y: Float
    var z: Float

    static let zero = M11Vec3(x: 0, y: 0, z: 0)
    static let ground_normal = M11Vec3(x: 0, y: 0, z: 1)

    var is_finite: Bool {
        x.isFinite && y.isFinite && z.isFinite
    }

    static func +(lhs: M11Vec3, rhs: M11Vec3) -> M11Vec3 {
        M11Vec3(x: lhs.x + rhs.x, y: lhs.y + rhs.y, z: lhs.z + rhs.z)
    }

    static func *(lhs: M11Vec3, rhs: Float) -> M11Vec3 {
        M11Vec3(x: lhs.x * rhs, y: lhs.y * rhs, z: lhs.z * rhs)
    }
}

struct M11Pose: Equatable, Codable {
    var position: M3Vec2
    var velocity: M3Vec2
    var height: Float
    var height_velocity: Float
    var yaw: Float
    var yaw_velocity: Float
    var pitch: Float
    var pitch_velocity: Float

    init(position: M3Vec2 = .zero,
         velocity: M3Vec2 = .zero,
         height: Float = 0,
         height_velocity: Float = 0,
         yaw: Float = 0,
         yaw_velocity: Float = 0,
         pitch: Float = 0,
         pitch_velocity: Float = 0) {
        self.position = position
        self.velocity = velocity
        self.height = height
        self.height_velocity = height_velocity
        self.yaw = yaw
        self.yaw_velocity = yaw_velocity
        self.pitch = pitch
        self.pitch_velocity = pitch_velocity
    }

    init(x: Float,
         y: Float,
         velocity_x: Float = 0,
         velocity_y: Float = 0,
         height: Float = 0,
         height_velocity: Float = 0,
         yaw: Float = 0,
         yaw_velocity: Float = 0,
         pitch: Float = 0,
         pitch_velocity: Float = 0) {
        self.init(
            position: M3Vec2(x: x, y: y),
            velocity: M3Vec2(x: velocity_x, y: velocity_y),
            height: height,
            height_velocity: height_velocity,
            yaw: yaw,
            yaw_velocity: yaw_velocity,
            pitch: pitch,
            pitch_velocity: pitch_velocity)
    }

    var x: Float {
        get { position.x }
        set { position.x = newValue }
    }

    var y: Float {
        get { position.y }
        set { position.y = newValue }
    }

    var velocity_x: Float {
        get { velocity.x }
        set { velocity.x = newValue }
    }

    var velocity_y: Float {
        get { velocity.y }
        set { velocity.y = newValue }
    }

    var is_finite: Bool {
        position.x.isFinite && position.y.isFinite &&
            velocity.x.isFinite && velocity.y.isFinite &&
            height.isFinite && height_velocity.isFinite &&
            yaw.isFinite && yaw_velocity.isFinite &&
            pitch.isFinite && pitch_velocity.isFinite
    }
}

struct M11Contact: Equatable, Codable {
    var in_contact: Bool
    var contact_normal: M11Vec3
    var contact_depth: Float

    init(in_contact: Bool = false,
         contact_normal: M11Vec3 = .zero,
         contact_depth: Float = 0) {
        self.in_contact = in_contact
        self.contact_normal = contact_normal
        self.contact_depth = contact_depth
    }

    var is_finite: Bool {
        contact_normal.is_finite && contact_depth.isFinite && contact_depth >= 0
    }
}

struct M11BodyParameters: Equatable, Codable {
    var gravity: Float = 9.81
    var gravity_enabled: Bool = true
    var contact_enabled: Bool = true
    var ground_height: Float = 0
    var contact_spring: Float = 220
    var contact_damper: Float = 30
    var wall_spring: Float = 220
    var wall_damper: Float = 30
    var wall_restitution: Float = 0.25
    var height_mass: Float = 1
    var pitch_moment_of_inertia: Float = 1
    var pitch_damping: Float = 0.4
    var pitch_torque_gain: Float = 0.05
    var body_radius: Float = 0.03

    func validate() throws {
        let values = [
            gravity,
            ground_height,
            contact_spring,
            contact_damper,
            wall_spring,
            wall_damper,
            wall_restitution,
            height_mass,
            pitch_moment_of_inertia,
            pitch_damping,
            pitch_torque_gain,
            body_radius
        ]
        guard values.allSatisfy(\.isFinite),
              gravity >= 0,
              contact_spring >= 0,
              contact_damper >= 0,
              wall_spring >= 0,
              wall_damper >= 0,
              (0...1).contains(wall_restitution),
              height_mass > 0,
              pitch_moment_of_inertia > 0,
              pitch_damping >= 0,
              pitch_torque_gain >= 0,
              body_radius >= 0 else {
            throw NeuralEngineError.invalidParameters("M11 body parameters are invalid")
        }
    }
}

typealias M11Parameters = M11BodyParameters

struct M11Actuation: Equatable, Codable {
    var plane_force: M3Vec2
    var height_thrust: Float
    var yaw_torque: Float
    var pitch_torque: Float

    static let zero = M11Actuation(
        plane_force: .zero,
        height_thrust: 0,
        yaw_torque: 0,
        pitch_torque: 0)

    var is_finite: Bool {
        plane_force.x.isFinite && plane_force.y.isFinite &&
            height_thrust.isFinite && yaw_torque.isFinite && pitch_torque.isFinite
    }

    static func make(
        motors: [MotorReadout],
        body_yaw: Float,
        force_gain: Float,
        torque_gain: Float,
        pitch_torque_gain: Float,
        actuators_enabled: Bool,
        ttmn_left_enabled: Bool,
        ttmn_right_enabled: Bool,
        dlm_enabled: Bool,
        dvm_enabled: Bool,
        b1_left_enabled: Bool,
        b1_right_enabled: Bool) -> M11Actuation {
        guard actuators_enabled,
              body_yaw.isFinite,
              force_gain.isFinite,
              torque_gain.isFinite,
              pitch_torque_gain.isFinite,
              force_gain >= 0,
              torque_gain >= 0,
              pitch_torque_gain >= 0 else {
            return .zero
        }

        let ttmn_force_body_x =
            (ttmn_right_enabled && is_spiking(M10Constants.ttmn_right_index, motors)
                ? force_gain : 0) -
            (ttmn_left_enabled && is_spiking(M10Constants.ttmn_left_index, motors)
                ? force_gain : 0)
        let signed_body_y =
            (dlm_enabled && is_spiking(M10Constants.dlm_index, motors)
                ? force_gain : 0) -
            (dvm_enabled && is_spiking(M10Constants.dvm_index, motors)
                ? force_gain : 0)
        let cosine = cos(body_yaw)
        let sine = sin(body_yaw)
        let plane_force = M3Vec2(
            x: cosine * ttmn_force_body_x,
            y: sine * ttmn_force_body_x)
        let yaw_torque =
            (b1_left_enabled && is_spiking(M10Constants.b1_left_index, motors)
                ? torque_gain : 0) -
            (b1_right_enabled && is_spiking(M10Constants.b1_right_index, motors)
                ? torque_gain : 0)
        return M11Actuation(
            plane_force: plane_force,
            height_thrust: signed_body_y,
            yaw_torque: yaw_torque,
            pitch_torque: signed_body_y * pitch_torque_gain)
    }

    private static func is_spiking(_ index: Int, _ motors: [MotorReadout]) -> Bool {
        guard let motor = motors.first(where: { $0.index == index }) else { return false }
        return motor.spike && motor.membrane.isFinite
    }
}

struct M11Body: Equatable, Codable {
    var pose: M11Pose
    var contact: M11Contact

    init(pose: M11Pose = M11Pose(), contact: M11Contact = M11Contact()) {
        self.pose = pose
        self.contact = contact
    }

    init(world: M3World, height: Float = 0) {
        let safe_height = height.isFinite ? height : 0
        self.pose = M11Pose(
            position: world.body.position,
            velocity: world.body.velocity,
            height: safe_height,
            height_velocity: 0,
            yaw: world.body.angle,
            yaw_velocity: world.body.angularVelocity,
            pitch: 0,
            pitch_velocity: 0)
        self.contact = safe_height <= 0
            ? M11Contact(
                in_contact: true,
                contact_normal: .ground_normal,
                contact_depth: max(0, -safe_height))
            : M11Contact()
    }

    var position: M3Vec2 {
        get { pose.position }
        set { pose.position = newValue }
    }

    var velocity: M3Vec2 {
        get { pose.velocity }
        set { pose.velocity = newValue }
    }

    var height: Float {
        get { pose.height }
        set { pose.height = newValue }
    }

    var height_velocity: Float {
        get { pose.height_velocity }
        set { pose.height_velocity = newValue }
    }

    var yaw: Float {
        get { pose.yaw }
        set { pose.yaw = newValue }
    }

    var yaw_velocity: Float {
        get { pose.yaw_velocity }
        set { pose.yaw_velocity = newValue }
    }

    var pitch: Float {
        get { pose.pitch }
        set { pose.pitch = newValue }
    }

    var pitch_velocity: Float {
        get { pose.pitch_velocity }
        set { pose.pitch_velocity = newValue }
    }

    var in_contact: Bool {
        get { contact.in_contact }
        set { contact.in_contact = newValue }
    }

    var contact_normal: M11Vec3 {
        get { contact.contact_normal }
        set { contact.contact_normal = newValue }
    }

    var contact_depth: Float {
        get { contact.contact_depth }
        set { contact.contact_depth = newValue }
    }

    var is_finite: Bool {
        pose.is_finite && contact.is_finite
    }

    func validate() throws {
        guard is_finite else {
            throw NeuralEngineError.invalidRuntime("M11 pose or contact contains a non-finite value")
        }
    }

    mutating func integrate(
        actuation: M11Actuation = .zero,
        dt: Float,
        parameters: M11BodyParameters = M11BodyParameters(),
        boundary: M3Boundary = M3Boundary(minX: -1, maxX: 1, minY: -1, maxY: 1),
        world_parameters: M3WorldParameters = M3WorldParameters(),
        leg_planar_damping: (forward: Float, lateral: Float)? = nil) {
        guard dt.isFinite, dt > 0,
              actuation.is_finite,
              pose.is_finite,
              boundary.minX.isFinite, boundary.maxX.isFinite,
              boundary.minY.isFinite, boundary.maxY.isFinite,
              boundary.minX < boundary.maxX,
              boundary.minY < boundary.maxY,
              (try? parameters.validate()) != nil,
              (try? world_parameters.validate()) != nil,
              leg_planar_damping.map({ $0.forward.isFinite && $0.lateral.isFinite && $0.forward >= 0 && $0.lateral >= 0 }) ?? true else {
            return
        }

        let previous_position = pose.position
        let previous_height = pose.height
        let previous_height_velocity = pose.height_velocity

        let plane_acceleration = actuation.plane_force * (1 / world_parameters.mass)
        if let leg_damping = leg_planar_damping {
            let cosine = cos(pose.yaw)
            let sine = sin(pose.yaw)
            let updated_velocity = pose.velocity + plane_acceleration * dt
            let forward_speed = updated_velocity.x * cosine + updated_velocity.y * sine
            let lateral_speed = -updated_velocity.x * sine + updated_velocity.y * cosine
            let damped_forward = forward_speed * max(0, 1 - leg_damping.forward * dt)
            let damped_lateral = lateral_speed * max(0, 1 - leg_damping.lateral * dt)
            pose.velocity = M3Vec2(
                x: damped_forward * cosine - damped_lateral * sine,
                y: damped_forward * sine + damped_lateral * cosine)
        } else {
            pose.velocity = (pose.velocity + plane_acceleration * dt)
                * max(0, 1 - world_parameters.linearDamping * dt)
        }
        pose.position = pose.position + pose.velocity * dt

        let ground_approach =
            previous_height <= parameters.ground_height ||
            previous_height + previous_height_velocity * dt <= parameters.ground_height
        var height_acceleration = actuation.height_thrust / parameters.height_mass
        if parameters.gravity_enabled {
            height_acceleration -= parameters.gravity
        }
        if parameters.contact_enabled && ground_approach {
            let depth = max(0, parameters.ground_height - previous_height)
            height_acceleration += (
                parameters.contact_spring * depth -
                parameters.contact_damper * previous_height_velocity
            ) / parameters.height_mass
        }
        pose.height_velocity += height_acceleration * dt
        pose.height += pose.height_velocity * dt

        let yaw_acceleration = actuation.yaw_torque / world_parameters.momentOfInertia
        pose.yaw_velocity = (pose.yaw_velocity + yaw_acceleration * dt)
            * max(0, 1 - world_parameters.angularDamping * dt)
        pose.yaw += pose.yaw_velocity * dt

        let pitch_acceleration =
            actuation.pitch_torque / parameters.pitch_moment_of_inertia -
            parameters.pitch_damping * pose.pitch_velocity
        pose.pitch_velocity += pitch_acceleration * dt
        pose.pitch += pose.pitch_velocity * dt

        if parameters.contact_enabled {
            apply_wall_contact(
                previous_position: previous_position,
                dt: dt,
                parameters: parameters,
                boundary: boundary,
                world_parameters: world_parameters)
        }
        update_contact(
            previous_position: previous_position,
            previous_height: previous_height,
            previous_height_velocity: previous_height_velocity,
            dt: dt,
            parameters: parameters,
            boundary: boundary)
    }

    private mutating func apply_wall_contact(
        previous_position: M3Vec2,
        dt: Float,
        parameters: M11BodyParameters,
        boundary: M3Boundary,
        world_parameters: M3WorldParameters) {
        let min_x = boundary.minX + parameters.body_radius
        let max_x = boundary.maxX - parameters.body_radius
        let min_y = boundary.minY + parameters.body_radius
        let max_y = boundary.maxY - parameters.body_radius
        guard min_x < max_x, min_y < max_y else { return }

        if pose.position.x < min_x ||
            (previous_position.x >= min_x && previous_position.x + pose.velocity.x * dt < min_x) {
            if previous_position.x >= min_x && pose.velocity.x < 0 {
                pose.velocity.x = abs(pose.velocity.x) * parameters.wall_restitution
            }
            let depth = max(0, min_x - pose.position.x)
            pose.velocity.x += (
                parameters.wall_spring * depth -
                parameters.wall_damper * pose.velocity.x
            ) / world_parameters.mass * dt
        } else if pose.position.x > max_x ||
                    (previous_position.x <= max_x && previous_position.x + pose.velocity.x * dt > max_x) {
            if previous_position.x <= max_x && pose.velocity.x > 0 {
                pose.velocity.x = -abs(pose.velocity.x) * parameters.wall_restitution
            }
            let depth = max(0, pose.position.x - max_x)
            pose.velocity.x += (
                -parameters.wall_spring * depth -
                parameters.wall_damper * pose.velocity.x
            ) / world_parameters.mass * dt
        }

        if pose.position.y < min_y ||
            (previous_position.y >= min_y && previous_position.y + pose.velocity.y * dt < min_y) {
            if previous_position.y >= min_y && pose.velocity.y < 0 {
                pose.velocity.y = abs(pose.velocity.y) * parameters.wall_restitution
            }
            let depth = max(0, min_y - pose.position.y)
            pose.velocity.y += (
                parameters.wall_spring * depth -
                parameters.wall_damper * pose.velocity.y
            ) / world_parameters.mass * dt
        } else if pose.position.y > max_y ||
                    (previous_position.y <= max_y && previous_position.y + pose.velocity.y * dt > max_y) {
            if previous_position.y <= max_y && pose.velocity.y > 0 {
                pose.velocity.y = -abs(pose.velocity.y) * parameters.wall_restitution
            }
            let depth = max(0, pose.position.y - max_y)
            pose.velocity.y += (
                -parameters.wall_spring * depth -
                parameters.wall_damper * pose.velocity.y
            ) / world_parameters.mass * dt
        }
    }

    private mutating func update_contact(
        previous_position: M3Vec2,
        previous_height: Float,
        previous_height_velocity: Float,
        dt: Float,
        parameters: M11BodyParameters,
        boundary: M3Boundary) {
        guard parameters.contact_enabled else {
            contact = M11Contact()
            return
        }

        var normal = M11Vec3.zero
        var depth: Float = 0
        let ground_approach =
            previous_height <= parameters.ground_height ||
            previous_height + previous_height_velocity * dt <= parameters.ground_height
        if pose.height <= parameters.ground_height || ground_approach {
            normal = normal + .ground_normal
            depth = max(depth, max(0, parameters.ground_height - pose.height))
        }

        let min_x = boundary.minX + parameters.body_radius
        let max_x = boundary.maxX - parameters.body_radius
        let min_y = boundary.minY + parameters.body_radius
        let max_y = boundary.maxY - parameters.body_radius
        if pose.position.x <= min_x ||
            (previous_position.x > min_x && pose.position.x < min_x) {
            normal.x += 1
            depth = max(depth, max(0, min_x - pose.position.x))
        }
        if pose.position.x >= max_x ||
            (previous_position.x < max_x && pose.position.x > max_x) {
            normal.x -= 1
            depth = max(depth, max(0, pose.position.x - max_x))
        }
        if pose.position.y <= min_y ||
            (previous_position.y > min_y && pose.position.y < min_y) {
            normal.y += 1
            depth = max(depth, max(0, min_y - pose.position.y))
        }
        if pose.position.y >= max_y ||
            (previous_position.y < max_y && pose.position.y > max_y) {
            normal.y -= 1
            depth = max(depth, max(0, pose.position.y - max_y))
        }

        let magnitude = sqrt(
            normal.x * normal.x + normal.y * normal.y + normal.z * normal.z)
        guard magnitude.isFinite, magnitude > 0 else {
            contact = M11Contact()
            return
        }
        contact = M11Contact(
            in_contact: true,
            contact_normal: normal * (1 / magnitude),
            contact_depth: max(0, depth))
    }
}

enum M11Runner {
    static func check() throws {
        try check_air_fall()
        try check_ground_contact()
        try check_residual_pose_dynamics()
        try check_proprioception_contact()
        try check_motor_force_coupling()
        try check_contact_lesion()
        try check_leg_planar_damping()
        try check_leg_damping_nil_preserves_isotropic()
        print("M11 self-check: PASS air gravity, spring contact, residual pose, proprioception, motor force, lesion, leg damping")
    }

    private static func check_air_fall() throws {
        var body = M11Body(pose: M11Pose(height: 0.5))
        let parameters = M11BodyParameters()
        let initial_height = body.height
        body.integrate(actuation: .zero, dt: 0.01, parameters: parameters)
        try require(body.height < initial_height && !body.in_contact,
                    "air gravity did not reduce height without contact")
    }

    private static func check_ground_contact() throws {
        var body = M11Body(pose: M11Pose(height: 0.01, height_velocity: -1))
        let parameters = M11BodyParameters()
        body.integrate(actuation: .zero, dt: 0.01, parameters: parameters)
        let first_height = body.height
        let first_velocity = body.height_velocity
        body.integrate(actuation: .zero, dt: 0.01, parameters: parameters)
        try require(
            body.in_contact &&
                abs(body.height) < 0.1 &&
                body.contact_depth.isFinite &&
                body.contact_depth >= 0 &&
                body.height_velocity != first_velocity &&
                body.height != first_height,
            "ground contact did not retain spring-damper derivatives")
    }

    private static func check_residual_pose_dynamics() throws {
        var body = M11Body(
            pose: M11Pose(yaw_velocity: 0.5, pitch_velocity: 0.3),
            contact: M11Contact(
            in_contact: true,
            contact_normal: .ground_normal,
            contact_depth: 0))
        let initial_yaw = body.yaw
        let initial_pitch = body.pitch
        for _ in 0..<5 {
            body.integrate(actuation: .zero, dt: 0.01)
        }
        try require(
            body.in_contact && body.yaw != initial_yaw && body.pitch != initial_pitch,
            "contact integration froze residual yaw or pitch")
    }

    private static func check_proprioception_contact() throws {
        let world = M3World(
            boundary: M3Boundary(minX: -1, maxX: 1, minY: -1, maxY: 1),
            body: M3Body(position: .zero, velocity: .zero, angle: 0, angularVelocity: 0),
            stimulus: M3Stimulus(
                position: M3Vec2(x: 0.2, y: 0),
                radius: 0.04,
                strength: 1))
        let air = M9Sensory.currents(
            world: world,
            mouse_velocity: .zero,
            world_parameters: M3WorldParameters(),
            contact_depth: 0,
            in_contact: false)
        let contact = M9Sensory.currents(
            world: world,
            mouse_velocity: .zero,
            world_parameters: M3WorldParameters(),
            contact_depth: 0.01,
            in_contact: true)
        let air_values = Dictionary(uniqueKeysWithValues: air.map { ($0.index, $0.current) })
        let contact_values = Dictionary(uniqueKeysWithValues: contact.map { ($0.index, $0.current) })
        try require(
            air_values != contact_values &&
                (contact_values[M9Constants.proprioception_jo_left_index] ?? 0) >
                (air_values[M9Constants.proprioception_jo_left_index] ?? 0) &&
                (contact_values[M9Constants.proprioception_snch10_left_index] ?? 0) >
                (air_values[M9Constants.proprioception_snch10_left_index] ?? 0),
            "contact and air proprioception were indistinguishable")
    }

    private static func check_motor_force_coupling() throws {
        let motors = M10Constants.motor_indices.map { index in
            MotorReadout(
                index: index,
                spike: index == M10Constants.dlm_index,
                membrane: -65)
        }
        let down_motors = M10Constants.motor_indices.map { index in
            MotorReadout(
                index: index,
                spike: index == M10Constants.dvm_index,
                membrane: -65)
        }
        let up_actuation = M11Actuation.make(
            motors: motors,
            body_yaw: 0,
            force_gain: 10,
            torque_gain: 0.5,
            pitch_torque_gain: 0.05,
            actuators_enabled: true,
            ttmn_left_enabled: true,
            ttmn_right_enabled: true,
            dlm_enabled: true,
            dvm_enabled: true,
            b1_left_enabled: true,
            b1_right_enabled: true)
        let down_actuation = M11Actuation.make(
            motors: down_motors,
            body_yaw: 0,
            force_gain: 10,
            torque_gain: 0.5,
            pitch_torque_gain: 0.05,
            actuators_enabled: true,
            ttmn_left_enabled: true,
            ttmn_right_enabled: true,
            dlm_enabled: true,
            dvm_enabled: true,
            b1_left_enabled: true,
            b1_right_enabled: true)
        var up_body = M11Body(pose: M11Pose(height: 0.5))
        var down_body = M11Body(pose: M11Pose(height: 0.5))
        let parameters = M11BodyParameters()
        up_body.integrate(actuation: up_actuation, dt: 0.01, parameters: parameters)
        down_body.integrate(actuation: down_actuation, dt: 0.01, parameters: parameters)
        try require(
            up_body.height > down_body.height &&
                up_body.height_velocity > down_body.height_velocity,
            "DLM/DVM did not couple through height force")
    }

    private static func check_contact_lesion() throws {
        var parameters = M11BodyParameters()
        parameters.contact_enabled = false
        var body = M11Body(pose: M11Pose(height: 0))
        body.integrate(actuation: .zero, dt: 0.01, parameters: parameters)
        try require(body.height < 0 && !body.in_contact && body.contact_depth == 0,
                    "contact lesion still applied a ground response")
    }

    private static func check_leg_planar_damping() throws {
        var forward_body = M11Body(pose: M11Pose(
            position: .zero,
            velocity: M3Vec2(x: 1, y: 0),
            yaw: 0))
        var parameters = M11BodyParameters()
        parameters.gravity_enabled = false
        parameters.contact_enabled = false
        forward_body.integrate(
            actuation: .zero, dt: 0.01, parameters: parameters,
            leg_planar_damping: (forward: 0, lateral: 100))
        try require(
            abs(forward_body.velocity.x - 1) < 1e-6 &&
                abs(forward_body.velocity.y) < 1e-6,
            "forward motion along yaw=0 must be undamped with forward=0")
        var sideways_body = M11Body(pose: M11Pose(
            position: .zero,
            velocity: M3Vec2(x: 0, y: 1),
            yaw: 0))
        sideways_body.integrate(
            actuation: .zero, dt: 0.01, parameters: parameters,
            leg_planar_damping: (forward: 0, lateral: 100))
        try require(
            abs(sideways_body.velocity.y) < 1e-6,
            "lateral motion must be fully damped with lateral=100 at dt=0.01")
        var invalid_body = M11Body(pose: M11Pose(
            position: .zero, velocity: M3Vec2(x: 1, y: 0)))
        let before = invalid_body.velocity
        invalid_body.integrate(
            actuation: .zero, dt: 0.01, parameters: parameters,
            leg_planar_damping: (forward: -1, lateral: 0))
        try require(
            invalid_body.velocity.x == before.x && invalid_body.velocity.y == before.y,
            "negative leg damping must refuse integration")
    }

    private static func check_leg_damping_nil_preserves_isotropic() throws {
        var via_nil = M11Body(pose: M11Pose(
            position: M3Vec2(x: 0.2, y: -0.1),
            velocity: M3Vec2(x: 0.7, y: 0.3),
            yaw: 0.6,
            yaw_velocity: -0.2))
        var via_matched = via_nil
        let parameters = M11BodyParameters()
        let world_parameters = M3WorldParameters()
        let actuation = M11Actuation(
            plane_force: M3Vec2(x: 3, y: -2),
            height_thrust: 1,
            yaw_torque: 0.4,
            pitch_torque: 0.05)
        via_nil.integrate(
            actuation: actuation, dt: 0.01,
            parameters: parameters,
            world_parameters: world_parameters)
        let forward = world_parameters.linearDamping
        via_matched.integrate(
            actuation: actuation, dt: 0.01,
            parameters: parameters,
            world_parameters: world_parameters,
            leg_planar_damping: (forward: forward, lateral: forward))
        try require(
            abs(via_nil.pose.position.x - via_matched.pose.position.x) < 1e-6 &&
                abs(via_nil.pose.position.y - via_matched.pose.position.y) < 1e-6 &&
                abs(via_nil.pose.velocity.x - via_matched.pose.velocity.x) < 1e-6 &&
                abs(via_nil.pose.velocity.y - via_matched.pose.velocity.y) < 1e-6,
            "nil leg damping must match isotropic leg damping within float noise")
    }

    private static func require(_ condition: Bool, _ message: String) throws {
        guard condition else {
            throw NeuralEngineError.invalidRuntime(message)
        }
    }
}
