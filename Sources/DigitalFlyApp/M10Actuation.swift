import Foundation

enum M10MotorChannel: String, CaseIterable {
    case ttmn_left
    case ttmn_right
    case dlm
    case dvm
    case b1_left
    case b1_right
}

struct M10EffectorRecord: Equatable {
    let channel: M10MotorChannel
    let runtime_index: Int
    let body_id: Int
    let instance: String
    let type: String
}

enum M10Constants {
    static let ttmn_left_index = 147_865
    static let ttmn_right_index = 144_432
    static let dlm_index = 145_797
    static let dvm_index = 144_620
    static let b1_left_index = 145_298
    static let b1_right_index = 147_588

    static let reduced_effector_set = [
        M10EffectorRecord(
            channel: .ttmn_left,
            runtime_index: ttmn_left_index,
            body_id: 804_642,
            instance: "TTMn_L",
            type: "TTMn"),
        M10EffectorRecord(
            channel: .ttmn_right,
            runtime_index: ttmn_right_index,
            body_id: 800_146,
            instance: "TTMn_R",
            type: "TTMn"),
        M10EffectorRecord(
            channel: .dlm,
            runtime_index: dlm_index,
            body_id: 801_970,
            instance: "DLMn a, b_L",
            type: "DLMn a, b"),
        M10EffectorRecord(
            channel: .dvm,
            runtime_index: dvm_index,
            body_id: 800_412,
            instance: "DVMn 1a-c_L",
            type: "DVMn 1a-c"),
        M10EffectorRecord(
            channel: .b1_left,
            runtime_index: b1_left_index,
            body_id: 801_310,
            instance: "b1 MN_L",
            type: "b1 MN"),
        M10EffectorRecord(
            channel: .b1_right,
            runtime_index: b1_right_index,
            body_id: 804_301,
            instance: "b1 MN_R",
            type: "b1 MN")
    ]

    static let motor_indices = [
        ttmn_left_index,
        ttmn_right_index,
        dlm_index,
        dvm_index,
        b1_left_index,
        b1_right_index
    ]

    static func validate_indices(node_count: Int) throws {
        guard reduced_effector_set.count == 6,
              Set(motor_indices).count == motor_indices.count,
              motor_indices.allSatisfy({ $0 >= 0 && $0 < node_count }) else {
            throw NeuralEngineError.invalidRuntime(
                "M10 reduced effector indices are not six unique full-graph nodes")
        }
    }
}

enum M10Actuation {
    static func make_actuation(
        motors: [MotorReadout],
        body_angle: Float,
        force_gain: Float,
        torque_gain: Float,
        actuators_enabled: Bool,
        ttmn_left_enabled: Bool,
        ttmn_right_enabled: Bool,
        dlm_enabled: Bool,
        dvm_enabled: Bool,
        b1_left_enabled: Bool,
        b1_right_enabled: Bool) -> M3Actuation {
        guard actuators_enabled,
              body_angle.isFinite,
              force_gain.isFinite,
              torque_gain.isFinite,
              force_gain >= 0,
              torque_gain >= 0 else {
            return M3Actuation(force: .zero, torque: 0)
        }

        let force_body = M3Vec2(
            x: (ttmn_right_enabled && is_spiking(M10Constants.ttmn_right_index, motors)
                ? force_gain : 0)
                - (ttmn_left_enabled && is_spiking(M10Constants.ttmn_left_index, motors)
                   ? force_gain : 0),
            y: (dlm_enabled && is_spiking(M10Constants.dlm_index, motors)
                ? force_gain : 0)
                - (dvm_enabled && is_spiking(M10Constants.dvm_index, motors)
                   ? force_gain : 0))
        let cosine = cos(body_angle)
        let sine = sin(body_angle)
        let force_world = M3Vec2(
            x: cosine * force_body.x - sine * force_body.y,
            y: sine * force_body.x + cosine * force_body.y)
        let torque =
            (b1_left_enabled && is_spiking(M10Constants.b1_left_index, motors)
                ? torque_gain : 0)
                - (b1_right_enabled && is_spiking(M10Constants.b1_right_index, motors)
                   ? torque_gain : 0)
        return M3Actuation(force: force_world, torque: torque)
    }

    private static func is_spiking(_ index: Int, _ motors: [MotorReadout]) -> Bool {
        guard let motor = motors.first(where: { $0.index == index }) else { return false }
        return motor.spike && motor.membrane.isFinite
    }
}
