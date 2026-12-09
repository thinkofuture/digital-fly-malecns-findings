import Foundation

enum DemoWalk {
    static let default_steps = 2048
    static let map_columns = 41
    static let map_rows = 21

    static func run(steps: Int = default_steps) throws {
        guard steps > 0 else {
            throw NeuralEngineError.invalidParameters("demo walk steps must be positive")
        }
        let runtime = try M8Runtime(directory: M8Runtime.default_directory())
        let configuration = M8Configuration()
        let organism = try M8Organism(
            runtime: runtime,
            configuration: configuration,
            world: M3Configuration.fixtureWorld)
        var trace: [M3Vec2] = []
        trace.reserveCapacity(steps + 1)
        trace.append(organism.m11_body.position)
        var left_spikes = 0
        var right_spikes = 0
        var m10_spikes = 0
        for step in 0..<steps {
            let result = try organism.step()
            for readout in result.leg_motors where readout.spike {
                if readout.index == M86LegConstants.left_index {
                    left_spikes += 1
                }
                if readout.index == M86LegConstants.right_index {
                    right_spikes += 1
                }
            }
            for motor in result.motors where motor.spike {
                m10_spikes += 1
            }
            trace.append(organism.m11_body.position)
            if (step + 1) % 2048 == 0 {
                print(String(
                    format: "  [@%d] pos=(%.3f,%.3f) yaw=%+.4f rad (%+.1f°) L/R=%d/%d",
                    step + 1,
                    organism.m11_body.position.x, organism.m11_body.position.y,
                    organism.m11_body.yaw, organism.m11_body.yaw * 180 / Float.pi,
                    left_spikes, right_spikes))
            }
        }
        let end_yaw = organism.m11_body.yaw
        var path: Float = 0
        for index in 1..<trace.count {
            path += hypot(
                trace[index].x - trace[index - 1].x,
                trace[index].y - trace[index - 1].y)
        }
        let seconds = Float(steps) * configuration.world_parameters.dt
        print("DEMO live walk: steps=\(steps) path=\(path) "
            + "yaw=\(end_yaw) L/R=\(left_spikes)/\(right_spikes) "
            + "m10=\(m10_spikes) speed=\(path / seconds) u/s")
        print(render_map(trace: trace))
    }

    static func render_map(trace: [M3Vec2]) -> String {
        var grid = Array(
            repeating: Array(repeating: "·", count: map_columns),
            count: map_rows)
        func cell(_ point: M3Vec2) -> (Int, Int) {
            let column = min(map_columns - 1, max(0, Int(
                (point.x + 1) / 2 * Float(map_columns - 1) + 0.5)))
            let row = min(map_rows - 1, max(0, Int(
                (1 - (point.y + 1) / 2) * Float(map_rows - 1) + 0.5)))
            return (row, column)
        }
        for point in trace {
            let (row, column) = cell(point)
            grid[row][column] = "•"
        }
        if let first = trace.first {
            let (row, column) = cell(first)
            grid[row][column] = "S"
        }
        if let last = trace.last {
            let (row, column) = cell(last)
            grid[row][column] = "E"
        }
        var lines = ["+" + String(repeating: "-", count: map_columns) + "+"]
        for row in grid {
            lines.append("|" + row.joined() + "|")
        }
        lines.append("+" + String(repeating: "-", count: map_columns) + "+")
        lines.append("S=start E=end •=path (x: -1 left, +1 right; y: +1 top)")
        return lines.joined(separator: "\n")
    }
}
