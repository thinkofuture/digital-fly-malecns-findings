import Foundation

struct M3Vec2: Equatable, Codable {
    var x: Float
    var y: Float

    static let zero = M3Vec2(x: 0, y: 0)

    static func +(lhs: M3Vec2, rhs: M3Vec2) -> M3Vec2 { M3Vec2(x: lhs.x + rhs.x, y: lhs.y + rhs.y) }
    static func *(lhs: M3Vec2, rhs: Float) -> M3Vec2 { M3Vec2(x: lhs.x * rhs, y: lhs.y * rhs) }
}

struct M3Boundary: Equatable, Codable {
    let minX: Float
    let maxX: Float
    let minY: Float
    let maxY: Float
}

struct M3Body: Equatable, Codable {
    var position: M3Vec2
    var velocity: M3Vec2
    var angle: Float
    var angularVelocity: Float
}

struct M3Stimulus: Equatable, Codable {
    var position: M3Vec2
    var radius: Float
    var strength: Float
    var height: Float = 0

    enum CodingKeys: String, CodingKey {
        case position
        case radius
        case strength
        case height
    }

    init(position: M3Vec2, radius: Float, strength: Float, height: Float = 0) {
        self.position = position
        self.radius = radius
        self.strength = strength
        self.height = height
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        position = try container.decode(M3Vec2.self, forKey: .position)
        radius = try container.decode(Float.self, forKey: .radius)
        strength = try container.decode(Float.self, forKey: .strength)
        height = try container.decodeIfPresent(Float.self, forKey: .height) ?? 0
    }
}

struct M3World: Equatable, Codable {
    var boundary: M3Boundary
    var body: M3Body
    var stimulus: M3Stimulus
}

struct M3WorldParameters: Equatable {
    var dt: Float = 0.001
    var bodyTickInterval: Int = 2
    var mass: Float = 1
    var momentOfInertia: Float = 1
    var linearDamping: Float = 0.4
    var angularDamping: Float = 0.4
    var sensoryRange: Float = 0.8
    var sensoryCurrentScale: Float = 24_000
    var bodyRadius: Float = 0.03
    var boundaryRestitution: Float = 0.25
    var motorForceGain: Float = 10
    var motorTorqueGain: Float = 0.5
    var sensoryEnabled: Bool = true
    var actuatorsEnabled: Bool = true

    func validate() throws {
        let values = [dt, mass, momentOfInertia, linearDamping, angularDamping,
                      sensoryRange, sensoryCurrentScale, bodyRadius,
                      boundaryRestitution, motorForceGain, motorTorqueGain]
        guard values.allSatisfy(\.isFinite), dt > 0, bodyTickInterval > 0, mass > 0, momentOfInertia > 0,
              sensoryRange > 0, sensoryCurrentScale >= 0, bodyRadius > 0,
              (0...1).contains(boundaryRestitution), motorForceGain >= 0,
              motorTorqueGain >= 0 else {
            throw NeuralEngineError.invalidParameters("M3 world parameters are invalid")
        }
    }
}

struct M3MotorMapping: Equatable {
    let forceXIndex: Int
    let forceYIndex: Int
    let torqueIndex: Int
}

struct M3Configuration: Equatable {
    var seed: UInt64 = 301
    var neural: LIFParameters = LIFParameters(synapsesEnabled: true)
    var world: M3WorldParameters = M3WorldParameters()
    var motorMapping = M3MotorMapping(forceXIndex: 1, forceYIndex: 2, torqueIndex: 3)

    static let fixtureGraph: CSRGraph = try! CSRGraph(
        indptr: [0, 3, 3, 3, 3], indices: [1, 2, 3], weights: [20_000, 18_000, 16_000])

    static let fixtureWorld = M3World(
        boundary: M3Boundary(minX: -1, maxX: 1, minY: -1, maxY: 1),
        body: M3Body(position: .zero, velocity: .zero, angle: 0, angularVelocity: 0),
        stimulus: M3Stimulus(position: M3Vec2(x: 0.35, y: 0), radius: 0.04, strength: 1))
}

struct M3SensorSample: Equatable, Codable {
    let visualCurrent: Float
    let distance: Float
}

struct M3Actuation: Equatable, Codable {
    let force: M3Vec2
    let torque: Float
}

enum M3WorldPhysics {
    static func sample_sensor(world: M3World, parameters: M3WorldParameters) -> M3SensorSample {
        let d_x = world.stimulus.position.x - world.body.position.x
        let d_y = world.stimulus.position.y - world.body.position.y
        let distance = sqrt(d_x * d_x + d_y * d_y)
        let range = parameters.sensoryRange
        let gap = max(0, distance - world.stimulus.radius - parameters.bodyRadius)
        let intensity = max(0, min(1, (range - gap) / range))
        let current = parameters.sensoryEnabled
            ? intensity * world.stimulus.strength * parameters.sensoryCurrentScale : 0
        return M3SensorSample(visualCurrent: current, distance: distance)
    }

    static func make_actuation(_ motor: [MotorReadout],
                               mapping: M3MotorMapping,
                               parameters: M3WorldParameters) -> M3Actuation {
        guard parameters.actuatorsEnabled else { return M3Actuation(force: .zero, torque: 0) }
        let x = motor.first(where: { $0.index == mapping.forceXIndex })
        let y = motor.first(where: { $0.index == mapping.forceYIndex })
        let torque = motor.first(where: { $0.index == mapping.torqueIndex })
        return M3Actuation(
            force: M3Vec2(x: x?.spike == true ? parameters.motorForceGain : 0,
                          y: y?.spike == true ? parameters.motorForceGain : 0),
            torque: torque?.spike == true ? parameters.motorTorqueGain : 0)
    }

    static func integrate(world: inout M3World,
                          actuation: M3Actuation,
                          dt: Float,
                          parameters: M3WorldParameters) {
        let acceleration = actuation.force * (1 / parameters.mass)
        world.body.velocity = (world.body.velocity + acceleration * dt)
            * max(0, 1 - parameters.linearDamping * dt)
        world.body.position = world.body.position + world.body.velocity * dt
        world.body.angularVelocity = (world.body.angularVelocity
                                      + actuation.torque / parameters.momentOfInertia * dt)
            * max(0, 1 - parameters.angularDamping * dt)
        world.body.angle += world.body.angularVelocity * dt

        let min_x = min(world.boundary.minX + parameters.bodyRadius,
                        world.boundary.maxX - parameters.bodyRadius)
        let max_x = max(world.boundary.minX + parameters.bodyRadius,
                        world.boundary.maxX - parameters.bodyRadius)
        let min_y = min(world.boundary.minY + parameters.bodyRadius,
                        world.boundary.maxY - parameters.bodyRadius)
        let max_y = max(world.boundary.minY + parameters.bodyRadius,
                        world.boundary.maxY - parameters.bodyRadius)
        if world.body.position.x < min_x {
            world.body.position.x = min_x
            world.body.velocity.x = abs(world.body.velocity.x) * parameters.boundaryRestitution
        }
        if world.body.position.x > max_x {
            world.body.position.x = max_x
            world.body.velocity.x = -abs(world.body.velocity.x) * parameters.boundaryRestitution
        }
        if world.body.position.y < min_y {
            world.body.position.y = min_y
            world.body.velocity.y = abs(world.body.velocity.y) * parameters.boundaryRestitution
        }
        if world.body.position.y > max_y {
            world.body.position.y = max_y
            world.body.velocity.y = -abs(world.body.velocity.y) * parameters.boundaryRestitution
        }
    }
}

struct M3TraceRow: Equatable, Codable {
    let step: Int
    let stimulus: M3Stimulus
    let sensoryBefore: M3SensorSample
    let spikes: [Bool]
    let membrane: [Float]
    let motor: [MotorReadout]
    let actuation: M3Actuation
    let bodyUpdated: Bool
    let bodyTick: Int
    let bodyAfter: M3Body
    let sensoryAfter: M3SensorSample
}

struct M3Snapshot: Equatable, Codable {
    let step: Int
    let bodyTick: Int
    let pendingForce: M3Vec2
    let pendingTorque: Float
    let pendingTicks: Int
    let world: M3World
    let neural: CPULIFSnapshot
}

enum M3StimulusEvent: Equatable {
    case replace(step: Int, stimulus: M3Stimulus)
}

/// Small deterministic world used only to verify the causal architecture.
/// It is an engineering fixture, not a biological model of MaleCNS or flight.
final class M3Simulation {
    let configuration: M3Configuration
    let mapping: M3MotorMapping
    let neural: CPULIFEngine
    private let sensoryIndex: Int
    private(set) var world: M3World
    private(set) var stepIndex = 0
    private(set) var bodyTick = 0
    private var pendingForce = M3Vec2.zero
    private var pendingTorque: Float = 0
    private var pendingTicks = 0

    init(configuration: M3Configuration = M3Configuration(),
         world: M3World = M3Configuration.fixtureWorld,
         activeMask: [Bool]? = nil,
         graph: CSRGraph = M3Configuration.fixtureGraph,
         sensoryIndex: Int = 0) throws {
        try configuration.world.validate()
        guard sensoryIndex >= 0 && sensoryIndex < graph.nodeCount else {
            throw NeuralEngineError.invalidParameters("M3 sensory index is out of range")
        }
        self.configuration = configuration
        self.mapping = configuration.motorMapping
        self.sensoryIndex = sensoryIndex
        self.world = world
        self.neural = try CPULIFEngine(graph: graph,
                                       parameters: configuration.neural,
                                       activeMask: activeMask)
    }

    func setStimulus(_ stimulus: M3Stimulus) throws {
        guard stimulus.position.x.isFinite, stimulus.position.y.isFinite,
              stimulus.radius.isFinite, stimulus.radius > 0,
              stimulus.strength.isFinite, stimulus.strength >= 0 else {
            throw NeuralEngineError.invalidParameters("M3 stimulus is invalid")
        }
        world.stimulus = stimulus
    }

    func setActiveMask(_ mask: [Bool]) throws { try neural.setActiveMask(mask) }

    func snapshot() -> M3Snapshot {
        M3Snapshot(step: stepIndex, bodyTick: bodyTick, pendingForce: pendingForce,
                   pendingTorque: pendingTorque, pendingTicks: pendingTicks,
                   world: world, neural: neural.snapshot())
    }

    func restore(_ snapshot: M3Snapshot) throws {
        guard snapshot.step >= 0, snapshot.bodyTick >= 0,
              snapshot.pendingTicks >= 0,
              snapshot.pendingTicks < configuration.world.bodyTickInterval,
              snapshot.pendingForce.x.isFinite, snapshot.pendingForce.y.isFinite,
              snapshot.pendingTorque.isFinite,
              snapshot.world.boundary.minX.isFinite, snapshot.world.boundary.maxX.isFinite,
              snapshot.world.boundary.minY.isFinite, snapshot.world.boundary.maxY.isFinite,
              snapshot.world.boundary.minX < snapshot.world.boundary.maxX,
              snapshot.world.boundary.minY < snapshot.world.boundary.maxY,
              snapshot.world.body.position.x.isFinite, snapshot.world.body.position.y.isFinite,
              snapshot.world.body.velocity.x.isFinite, snapshot.world.body.velocity.y.isFinite,
              snapshot.world.body.angle.isFinite, snapshot.world.body.angularVelocity.isFinite,
              snapshot.world.stimulus.position.x.isFinite, snapshot.world.stimulus.position.y.isFinite,
              snapshot.world.stimulus.radius.isFinite, snapshot.world.stimulus.radius > 0,
              snapshot.world.stimulus.strength.isFinite, snapshot.world.stimulus.strength >= 0 else {
            throw NeuralEngineError.invalidParameters("M3 snapshot scheduling state is invalid")
        }
        try neural.restore(snapshot.neural)
        world = snapshot.world
        stepIndex = snapshot.step
        bodyTick = snapshot.bodyTick
        pendingForce = snapshot.pendingForce
        pendingTorque = snapshot.pendingTorque
        pendingTicks = snapshot.pendingTicks
    }

    func run(events: [M3StimulusEvent], steps: Int) throws -> [M3TraceRow] {
        guard steps >= 0 else { throw NeuralEngineError.invalidParameters("M3 step count is invalid") }
        guard steps <= Int.max - stepIndex else {
            throw NeuralEngineError.invalidParameters("M3 step range overflows")
        }
        let endStep = stepIndex + steps
        var eventsByStep: [Int: M3Stimulus] = [:]
        for event in events {
            switch event {
            case .replace(let step, let stimulus):
                guard step >= stepIndex && step < endStep else {
                    throw NeuralEngineError.invalidParameters("M3 stimulus event absolute step is outside the requested run window")
                }
                eventsByStep[step] = stimulus
            }
        }
        var trace: [M3TraceRow] = []
        trace.reserveCapacity(steps)
        for _ in 0..<steps {
            if let stimulus = eventsByStep[stepIndex] { try setStimulus(stimulus) }
            trace.append(try step())
        }
        return trace
    }

    @discardableResult
    func step() throws -> M3TraceRow {
        let before = sampleSensor()
        let neuralOutput = try neural.step(inputs: configuration.world.sensoryEnabled
                                            ? [SensoryInput(index: sensoryIndex, current: before.visualCurrent)] : [])
        let motor = try neural.readout(indices: [mapping.forceXIndex, mapping.forceYIndex, mapping.torqueIndex])
        let actuation = makeActuation(motor)
        pendingForce = pendingForce + actuation.force
        pendingTorque += actuation.torque
        pendingTicks += 1
        var bodyUpdated = false
        if pendingTicks == configuration.world.bodyTickInterval {
            let interval = Float(configuration.world.bodyTickInterval)
            integrate(M3Actuation(force: pendingForce * (1 / interval),
                                  torque: pendingTorque / interval),
                     dt: configuration.world.dt * interval)
            pendingForce = .zero
            pendingTorque = 0
            pendingTicks = 0
            bodyTick += 1
            bodyUpdated = true
        }
        stepIndex += 1
        let after = sampleSensor()
        return M3TraceRow(step: stepIndex - 1, stimulus: world.stimulus,
                          sensoryBefore: before, spikes: neuralOutput.spikes,
                          membrane: neuralOutput.membrane, motor: motor,
                          actuation: actuation, bodyUpdated: bodyUpdated,
                          bodyTick: bodyTick, bodyAfter: world.body,
                          sensoryAfter: after)
    }

    private func sampleSensor() -> M3SensorSample {
        M3WorldPhysics.sample_sensor(world: world, parameters: configuration.world)
    }

    private func makeActuation(_ motor: [MotorReadout]) -> M3Actuation {
        M3WorldPhysics.make_actuation(motor, mapping: mapping, parameters: configuration.world)
    }

    private func integrate(_ actuation: M3Actuation, dt: Float) {
        M3WorldPhysics.integrate(world: &world, actuation: actuation,
                                 dt: dt, parameters: configuration.world)
    }

}
