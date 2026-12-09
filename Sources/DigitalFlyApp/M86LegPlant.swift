import Foundation

enum M86LegConstants {
    static let left_index = 2779
    static let right_index = 4287
    static let pair_name = "DN1a"
    static let leg_indices = [left_index, right_index]

    static func validate_indices(node_count: Int) throws {
        guard left_index != right_index,
              leg_indices.allSatisfy({ $0 >= 0 && $0 < node_count }),
              !M10Constants.motor_indices.contains(left_index),
              !M10Constants.motor_indices.contains(right_index) else {
            throw NeuralEngineError.invalidRuntime(
                "M86 leg indices are not two distinct full-graph nodes outside M10")
        }
    }
}

/// Second live leg pair (M103, user-approved): touch-descending DNp73.
/// Instance-audited as DNp73_L=410 / DNp73_R=327 (M94/M98); shares the
/// M86 differential gains as a ledger engineering approximation.
enum M103Dnp73Constants {
    static let left_index = 410
    static let right_index = 327
    static let pair_name = "DNp73"
    static let leg_indices = [left_index, right_index]

    static func validate_indices(node_count: Int) throws {
        guard left_index != right_index,
              leg_indices.allSatisfy({ $0 >= 0 && $0 < node_count }),
              !M10Constants.motor_indices.contains(left_index),
              !M10Constants.motor_indices.contains(right_index),
              !M86LegConstants.leg_indices.contains(left_index),
              !M86LegConstants.leg_indices.contains(right_index) else {
            throw NeuralEngineError.invalidRuntime(
                "M103 DNp73 indices are not two distinct full-graph nodes outside M10/DN1a")
        }
    }
}

enum M86LegPlant {
    static func drive_spikes(left_spike: Bool, right_spike: Bool) -> Int {
        (left_spike ? 1 : 0) + (right_spike ? 1 : 0)
    }

    static func turn_spikes(left_spike: Bool, right_spike: Bool) -> Int {
        (left_spike ? 1 : 0) - (right_spike ? 1 : 0)
    }

    static func plane_force(
        left_spike: Bool,
        right_spike: Bool,
        body_yaw: Float,
        drive_gain: Float) -> M3Vec2 {
        guard body_yaw.isFinite, drive_gain.isFinite, drive_gain >= 0 else {
            return .zero
        }
        let drive = Float(drive_spikes(left_spike: left_spike, right_spike: right_spike)) * drive_gain
        let cosine = cos(body_yaw)
        let sine = sin(body_yaw)
        return M3Vec2(x: drive * cosine, y: drive * sine)
    }

    static func yaw_torque(
        left_spike: Bool,
        right_spike: Bool,
        turn_gain: Float) -> Float {
        guard turn_gain.isFinite, turn_gain >= 0 else { return 0 }
        return Float(turn_spikes(left_spike: left_spike, right_spike: right_spike)) * turn_gain
    }

    static func is_spiking(_ index: Int, _ readouts: [MotorReadout]) -> Bool {
        guard let readout = readouts.first(where: { $0.index == index }) else { return false }
        return readout.spike && readout.membrane.isFinite
    }
}
