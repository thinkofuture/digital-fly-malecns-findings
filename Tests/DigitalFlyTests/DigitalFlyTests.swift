import XCTest
import Metal
@testable import DigitalFly

final class DigitalFlyTests: XCTestCase {
    func testCPUGoldenTraceIsBitIdentical() throws {
        let parameters = LIFParameters(synapsesEnabled: true)
        let first = try CPULIFEngine(graph: M2Fixture.graph, parameters: parameters)
        let second = try CPULIFEngine(graph: M2Fixture.graph, parameters: parameters)
        for inputs in M2Fixture.stimulus {
            let a = try first.step(inputs: inputs)
            let b = try second.step(inputs: inputs)
            XCTAssertEqual(a, b)
        }
    }

    func testCPUMetalFixtureParity() throws {
        guard MTLCreateSystemDefaultDevice() != nil else { return }
        try M2Runner.fixtureParity()
    }

    func testSplitConductanceAndReversalBoundsCPUMetalParity() throws {
        guard MTLCreateSystemDefaultDevice() != nil else { return }
        // Node 0 excites node 2 (+1), node 1 strongly inhibits node 2 (-1).
        let graph = try CSRGraph(
            indptr: [0, 1, 2, 2],
            indices: [2, 2],
            weights: [20, 40])
        var params = LIFParameters(synapsesEnabled: true)
        params.synapse_current_per_count = 1_000
        params.conductance_reversal_enabled = true
        params.split_conductance_enabled = true
        let signs: [Float] = [1, -1, 1]

        let cpu = try CPULIFEngine(graph: graph, parameters: params, source_signs: signs)
        let metal = try MetalLIFEngine(graph: graph, parameters: params, source_signs: signs)

        let drive = [
            SensoryInput(index: 0, current: 20_000),
            SensoryInput(index: 1, current: 20_000)
        ]
        let c1 = try cpu.step(inputs: drive)
        let m1 = try metal.step(inputs: drive)
        XCTAssertEqual(c1.spikes, m1.spikes)

        let c2 = try cpu.step()
        let m2 = try metal.step()
        XCTAssertEqual(c2.spikes, m2.spikes)
        // Reversal potential clamps inhibition above E_inh (-80 mV)
        XCTAssertGreaterThanOrEqual(c2.membrane[2], Float(-80.1))
        XCTAssertTrue(zip(c2.membrane, m2.membrane).allSatisfy { abs($0 - $1) <= 0.01 })
    }

    func testGradedAndPerNeuronTauCPUMetalParity() throws {
        guard MTLCreateSystemDefaultDevice() != nil else { return }
        let graph = try CSRGraph(indptr: [0, 1, 1], indices: [1], weights: [10])
        var params = LIFParameters(synapsesEnabled: true)
        params.synapse_current_per_count = 1_000
        params.conductance_reversal_enabled = true
        params.split_conductance_enabled = true

        let cpu = try CPULIFEngine(
            graph: graph,
            parameters: params,
            source_signs: [1, 1],
            graded_indices: Set([0]),
            synaptic_taus: [0.005, 0])
        let metal = try MetalLIFEngine(
            graph: graph,
            parameters: params,
            source_signs: [1, 1],
            graded_indices: Set([0]),
            synaptic_taus: [0.005, 0])

        for step in 0..<5 {
            let input = step == 0 ? [SensoryInput(index: 0, current: 12_000)] : []
            let co = try cpu.step(inputs: input)
            let mo = try metal.step(inputs: input)
            // Graded neuron must never spike
            XCTAssertFalse(co.spikes[0])
            XCTAssertEqual(co.spikes, mo.spikes)
            XCTAssertTrue(zip(co.membrane, mo.membrane).allSatisfy { abs($0 - $1) <= 0.02 })
        }
    }

    func testSensoryActuationAndReducedBodyContracts() throws {
        try M9Runner.check()
        try M11Runner.check()
    }

    func testLegDifferentialPairSymmetry() {
        let commonForce = M86LegPlant.plane_force(
            left_spike: true, right_spike: true,
            body_yaw: 0, drive_gain: 10)
        let commonYaw = M86LegPlant.yaw_torque(
            left_spike: true, right_spike: true,
            turn_gain: 0.5)
        XCTAssertGreaterThan(commonForce.x, 0)
        XCTAssertEqual(commonForce.y, 0, accuracy: 1e-5)
        XCTAssertEqual(commonYaw, 0, accuracy: 1e-5)

        let leftYaw = M86LegPlant.yaw_torque(
            left_spike: true, right_spike: false,
            turn_gain: 0.5)
        let rightYaw = M86LegPlant.yaw_torque(
            left_spike: false, right_spike: true,
            turn_gain: 0.5)
        XCTAssertEqual(leftYaw, -rightYaw, accuracy: 1e-5)
        XCTAssertNotEqual(leftYaw, 0)
    }
}
