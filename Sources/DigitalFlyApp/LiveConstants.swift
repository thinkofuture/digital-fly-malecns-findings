import Foundation

/// Synaptic persistence constants locked from M27 whole-network tau gate.
/// Visual-path L1 fanout exploded at global 5 ms persistence, so live tau stays 0.
enum M27Constants {
    static let literature_synaptic_tau: Float = 0.005
    static let live_synaptic_tau: Float = 0
}

/// Contact-count weight cap locked from M28 burst-cooling gate.
/// At 1 mV/event conversion, cap=15 matches the 15 mV rest-to-threshold gap.
enum M28Constants {
    static func threshold_weight_cap(parameters: LIFParameters = M8Configuration().neural_parameters) -> Float {
        parameters.one_count_threshold_current / parameters.synapse_current_per_count
    }

    static let live_synapse_weight_cap: Float = 15
}
