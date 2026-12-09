import Darwin
import Foundation

enum M18Constants {
    static let schema = "digital-fly.m18.lattice.v1"
    static let file_name = "photoreceptor-lattice.json"
    static let default_photoreceptor_current_scale: Float = 2_000
    static let default_acceptance_angle: Float = 5 * Float.pi / 180
    static let minimum_mapped_count = 3_000
}

struct M18Photoreceptor: Codable, Equatable {
    let index: Int
    let body_id: Int
    let side: String
    let hex1: Int
    let hex2: Int
    let l1_index: Int
    let l1_body_id: Int
    let l1_weight: Float
    let l2_index: Int?
    let l2_body_id: Int?
    let l2_weight: Float?
    let azimuth: Float
    let elevation: Float
}

struct M18Lattice: Equatable {
    let photoreceptors: [M18Photoreceptor]
    let index_set: Set<Int>
    let l1_index_set: Set<Int>
    let l2_index_set: Set<Int>
    let checksum: String

    static let empty = M18Lattice(
        photoreceptors: [],
        index_set: [],
        l1_index_set: [],
        l2_index_set: [],
        checksum: "none")

    var is_empty: Bool { photoreceptors.isEmpty }

    func column_subset(r_index: Int) -> M18Lattice {
        guard let cell = photoreceptors.first(where: { $0.index == r_index }) else {
            return M18Lattice(
                photoreceptors: [],
                index_set: [],
                l1_index_set: [],
                l2_index_set: [],
                checksum: "column-\(r_index)-missing")
        }
        var l2_index_set = Set<Int>()
        if let l2_index = cell.l2_index {
            l2_index_set.insert(l2_index)
        }
        return M18Lattice(
            photoreceptors: [cell],
            index_set: [cell.index],
            l1_index_set: [cell.l1_index],
            l2_index_set: l2_index_set,
            checksum: "column-\(r_index)")
    }

    static func load_if_present(directory: URL, node_count: Int) throws -> M18Lattice {
        let url = directory.appendingPathComponent(M18Constants.file_name)
        guard FileManager.default.fileExists(atPath: url.path) else {
            return .empty
        }
        return try load(url: url, node_count: node_count)
    }

    static func load(url: URL, node_count: Int) throws -> M18Lattice {
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            throw NeuralEngineError.invalidRuntime(
                "M18 photoreceptor lattice cannot be read: \(error)")
        }
        let document: Document
        do {
            document = try JSONDecoder().decode(Document.self, from: data)
        } catch {
            throw NeuralEngineError.invalidRuntime(
                "M18 photoreceptor lattice is malformed: \(error)")
        }
        guard document.schema == M18Constants.schema else {
            throw NeuralEngineError.invalidRuntime(
                "M18 photoreceptor lattice schema \(document.schema) is unsupported")
        }
        guard document.photoreceptors.count >= M18Constants.minimum_mapped_count else {
            throw NeuralEngineError.invalidRuntime(
                "M18 photoreceptor lattice mapped \(document.photoreceptors.count) R1-R6 cells")
        }
        var index_set = Set<Int>()
        index_set.reserveCapacity(document.photoreceptors.count)
        var l1_index_set = Set<Int>()
        l1_index_set.reserveCapacity(document.photoreceptors.count)
        var l2_index_set = Set<Int>()
        var has_locked_left = false
        for cell in document.photoreceptors {
            guard cell.index >= 0,
                  cell.index < node_count,
                  cell.l1_index >= 0,
                  cell.l1_index < node_count,
                  cell.azimuth.isFinite,
                  cell.elevation.isFinite,
                  cell.l1_weight.isFinite,
                  cell.l1_weight > 0,
                  cell.side == "L" || cell.side == "R",
                  index_set.insert(cell.index).inserted else {
                throw NeuralEngineError.invalidRuntime(
                    "M18 photoreceptor lattice row \(cell.index) is invalid")
            }
            if let l2_index = cell.l2_index {
                guard l2_index >= 0,
                      l2_index < node_count,
                      let l2_weight = cell.l2_weight,
                      l2_weight.isFinite,
                      l2_weight > 0,
                      cell.l2_body_id != nil else {
                    throw NeuralEngineError.invalidRuntime(
                        "M18 photoreceptor lattice L2 row \(cell.index) is invalid")
                }
                l2_index_set.insert(l2_index)
            }
            l1_index_set.insert(cell.l1_index)
            if cell.index == M9Constants.vision_left_index {
                has_locked_left = true
            }
        }
        guard has_locked_left else {
            throw NeuralEngineError.invalidRuntime(
                "M18 photoreceptor lattice omitted locked R1-R6_L index \(M9Constants.vision_left_index)")
        }
        return M18Lattice(
            photoreceptors: document.photoreceptors,
            index_set: index_set,
            l1_index_set: l1_index_set,
            l2_index_set: l2_index_set,
            checksum: M8Checksum.data(data))
    }

    private struct Document: Decodable {
        let schema: String
        let photoreceptors: [M18Photoreceptor]
    }
}

enum M19Constants {
    static let target_first_spike_steps = 5

    static func rate_current(parameters: LIFParameters = LIFParameters()) -> Float {
        let gap = parameters.threshold - parameters.restingPotential
        let tau = parameters.membraneTimeConstant
        let dt = parameters.dt
        let rise = 1 - exp(-dt * Float(target_first_spike_steps) / tau)
        guard gap.isFinite, tau > 0, rise > 0 else {
            return parameters.one_count_threshold_current
        }
        return gap / (tau * rise)
    }
}

struct M18StimulusGeometry: Equatable {
    let stimulus_azimuth: Float
    let stimulus_elevation: Float
    let angular_radius: Float
    let edge: Float
}

enum M18LatticeMapper {
    static func angular_distance(
        cell: M18Photoreceptor,
        stimulus_azimuth: Float,
        stimulus_elevation: Float) -> Float {
        let azimuth_error = wrap_angle(cell.azimuth - stimulus_azimuth)
        let elevation_error = cell.elevation - stimulus_elevation
        return hypot(azimuth_error, elevation_error)
    }

    static func stimulus_geometry(
        world: M3World,
        acceptance_angle: Float,
        body_height: Float = 0) -> M18StimulusGeometry? {
        guard acceptance_angle.isFinite,
              acceptance_angle > 0,
              acceptance_angle <= Float.pi,
              world.stimulus.height.isFinite,
              body_height.isFinite else {
            return nil
        }
        let delta_x = world.stimulus.position.x - world.body.position.x
        let delta_y = world.stimulus.position.y - world.body.position.y
        let delta_z = world.stimulus.height - body_height
        let planar = sqrt(delta_x * delta_x + delta_y * delta_y)
        let distance = sqrt(planar * planar + delta_z * delta_z)
        guard distance.isFinite, distance > 0 else { return nil }
        let stimulus_in_body = rotate_to_body(
            M3Vec2(x: delta_x, y: delta_y),
            angle: world.body.angle)
        let stimulus_azimuth = atan2(stimulus_in_body.x, stimulus_in_body.y)
        let stimulus_elevation: Float
        if planar > 0 {
            stimulus_elevation = atan2(delta_z, planar)
        } else if delta_z > 0 {
            stimulus_elevation = Float.pi / 2
        } else {
            stimulus_elevation = -Float.pi / 2
        }
        let angular_radius = atan2(world.stimulus.radius, distance)
        let edge = acceptance_angle + angular_radius
        guard edge > 0 else { return nil }
        return M18StimulusGeometry(
            stimulus_azimuth: stimulus_azimuth,
            stimulus_elevation: stimulus_elevation,
            angular_radius: angular_radius,
            edge: edge)
    }

    static func l2_driven_indices(
        world: M3World,
        world_parameters: M3WorldParameters,
        lattice: M18Lattice,
        photoreceptor_current_scale: Float,
        acceptance_angle: Float,
        rate_encoding_enabled: Bool = true,
        dark_object_enabled: Bool = true,
        body_height: Float = 0) -> Set<Int> {
        let inputs = currents(
            world: world,
            world_parameters: world_parameters,
            lattice: lattice,
            photoreceptor_current_scale: photoreceptor_current_scale,
            acceptance_angle: acceptance_angle,
            rate_encoding_enabled: rate_encoding_enabled,
            dark_object_enabled: dark_object_enabled,
            lmc_off_enabled: false,
            l2_off_enabled: true,
            body_height: body_height)
        var driven = Set<Int>()
        for input in inputs where lattice.l2_index_set.contains(input.index) {
            driven.insert(input.index)
        }
        return driven
    }

    static func min_angular_distance_for_l2(
        lattice: M18Lattice,
        l2_index: Int,
        stimulus_azimuth: Float,
        stimulus_elevation: Float) -> Float? {
        var min_distance: Float?
        for cell in lattice.photoreceptors where cell.l2_index == l2_index {
            let distance = angular_distance(
                cell: cell,
                stimulus_azimuth: stimulus_azimuth,
                stimulus_elevation: stimulus_elevation)
            if let current_min = min_distance {
                min_distance = min(current_min, distance)
            } else {
                min_distance = distance
            }
        }
        return min_distance
    }

    static func currents(
        world: M3World,
        world_parameters: M3WorldParameters,
        lattice: M18Lattice,
        photoreceptor_current_scale: Float,
        acceptance_angle: Float,
        rate_encoding_enabled: Bool = false,
        dark_object_enabled: Bool = false,
        lmc_off_enabled: Bool = false,
        l2_off_enabled: Bool = false,
        body_height: Float = 0) -> [SensoryInput] {
        guard !lattice.is_empty,
              photoreceptor_current_scale.isFinite,
              photoreceptor_current_scale > 0,
              acceptance_angle.isFinite,
              acceptance_angle > 0,
              acceptance_angle <= Float.pi,
              world.stimulus.height.isFinite,
              body_height.isFinite else {
            return []
        }
        let delta_x = world.stimulus.position.x - world.body.position.x
        let delta_y = world.stimulus.position.y - world.body.position.y
        let delta_z = world.stimulus.height - body_height
        let planar = sqrt(delta_x * delta_x + delta_y * delta_y)
        let distance = sqrt(planar * planar + delta_z * delta_z)
        guard distance.isFinite, distance > 0 else { return [] }
        let gap = max(
            0,
            distance - world.stimulus.radius - world_parameters.bodyRadius)
        guard gap < world_parameters.sensoryRange else { return [] }
        let base_intensity: Float
        if rate_encoding_enabled {
            base_intensity = world.stimulus.strength
        } else {
            let distance_decay = max(
                0,
                min(1, (world_parameters.sensoryRange - gap) / world_parameters.sensoryRange))
            base_intensity = distance_decay * world.stimulus.strength
        }
        guard base_intensity > 0 else { return [] }

        guard let geometry = stimulus_geometry(
            world: world,
            acceptance_angle: acceptance_angle,
            body_height: body_height) else {
            return []
        }
        let stimulus_azimuth = geometry.stimulus_azimuth
        let stimulus_elevation = geometry.stimulus_elevation
        let edge = geometry.edge

        var inputs: [SensoryInput] = []
        inputs.reserveCapacity(64)
        var l1_max_coverage: [Int: Float] = [:]
        var l2_max_coverage: [Int: Float] = [:]
        for cell in lattice.photoreceptors {
            let angular_distance = angular_distance(
                cell: cell,
                stimulus_azimuth: stimulus_azimuth,
                stimulus_elevation: stimulus_elevation)
            let coverage = max(0, 1 - angular_distance / edge)
            guard coverage > 0 else { continue }
            if !dark_object_enabled {
                let current = base_intensity * coverage * photoreceptor_current_scale
                if current.isFinite, current > 0 {
                    inputs.append(SensoryInput(index: cell.index, current: current))
                }
            }
            if lmc_off_enabled {
                l1_max_coverage[cell.l1_index] = max(
                    l1_max_coverage[cell.l1_index] ?? 0,
                    coverage)
            }
            if l2_off_enabled, let l2_index = cell.l2_index {
                l2_max_coverage[l2_index] = max(
                    l2_max_coverage[l2_index] ?? 0,
                    coverage)
            }
        }
        if lmc_off_enabled {
            for (l1_index, coverage) in l1_max_coverage {
                guard !lattice.index_set.contains(l1_index) else { continue }
                let current = base_intensity * coverage * photoreceptor_current_scale
                guard current.isFinite, current > 0 else { continue }
                inputs.append(SensoryInput(index: l1_index, current: current))
            }
        }
        if l2_off_enabled {
            for (l2_index, coverage) in l2_max_coverage {
                guard !lattice.index_set.contains(l2_index),
                      !lattice.l1_index_set.contains(l2_index) else { continue }
                let current = base_intensity * coverage * photoreceptor_current_scale
                guard current.isFinite, current > 0 else { continue }
                inputs.append(SensoryInput(index: l2_index, current: current))
            }
        }
        return inputs
    }

    static func rotate_to_body(_ vector: M3Vec2, angle: Float) -> M3Vec2 {
        let cosine = cos(angle)
        let sine = sin(angle)
        return M3Vec2(
            x: cosine * vector.x + sine * vector.y,
            y: -sine * vector.x + cosine * vector.y)
    }

    static func wrap_angle(_ angle: Float) -> Float {
        atan2(sin(angle), cos(angle))
    }

    static func stimulus_on_ray(
        azimuth: Float,
        elevation: Float,
        radius: Float,
        ray_distance: Float = 0.4,
        strength: Float = 1) -> M3Stimulus {
        let planar = ray_distance * cos(elevation)
        let height = ray_distance * sin(elevation)
        return M3Stimulus(
            position: M3Vec2(x: planar * sin(azimuth), y: planar * cos(azimuth)),
            radius: radius,
            strength: strength,
            height: height)
    }

    static func fixture_lattice() -> M18Lattice {
        var photoreceptors: [M18Photoreceptor] = []
        let step = Float.pi / 18
        for sample in -6...6 {
            let azimuth = Float(sample) * step
            photoreceptors.append(
                M18Photoreceptor(
                    index: sample + 6,
                    body_id: sample + 6,
                    side: sample < 0 ? "L" : "R",
                    hex1: sample + 20,
                    hex2: 20,
                    l1_index: sample + 106,
                    l1_body_id: sample + 106,
                    l1_weight: 1,
                    l2_index: sample + 206,
                    l2_body_id: sample + 206,
                    l2_weight: 1,
                    azimuth: azimuth,
                    elevation: 0))
        }
        return M18Lattice(
            photoreceptors: photoreceptors,
            index_set: Set(photoreceptors.map(\.index)),
            l1_index_set: Set(photoreceptors.map(\.l1_index)),
            l2_index_set: Set(photoreceptors.compactMap(\.l2_index)),
            checksum: "fixture")
    }
}
