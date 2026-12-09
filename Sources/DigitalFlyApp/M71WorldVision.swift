import Foundation

enum M71Constants {
    static let sky_luminance: Float = 1.0
    static let stimulus_luminance: Float = 0.05
    static let ground_luminance_dark: Float = 0.25
    static let ground_luminance_light: Float = 0.75
    static let checker_cell_size: Float = 0.08
    static let eye_height_offset: Float = 0.02
    static let minimum_eye_height: Float = 0.001
    static let hit_epsilon: Float = 1e-5
}

enum M71WorldVision {
    enum HitKind: Equatable {
        case sky
        case ground
        case wall
        case stimulus
    }

    static func body_frame_direction(azimuth: Float, elevation: Float, pitch: Float) -> M11Vec3 {
        let adjusted_elevation = elevation + pitch
        let cos_el = cos(adjusted_elevation)
        return M11Vec3(
            x: cos_el * sin(azimuth),
            y: cos_el * cos(azimuth),
            z: sin(adjusted_elevation))
    }

    static func world_direction(body_direction: M11Vec3, yaw: Float) -> M11Vec3 {
        let cosine = cos(yaw)
        let sine = sin(yaw)
        return M11Vec3(
            x: cosine * body_direction.x - sine * body_direction.y,
            y: sine * body_direction.x + cosine * body_direction.y,
            z: body_direction.z)
    }

    static func eye_origin(world: M3World, body_height: Float) -> M11Vec3 {
        let safe_height = max(body_height, M71Constants.minimum_eye_height)
        return M11Vec3(
            x: world.body.position.x,
            y: world.body.position.y,
            z: safe_height + M71Constants.eye_height_offset)
    }

    static func checker_luminance(u: Float, v: Float) -> Float {
        let cell_u = Int(floor(u / M71Constants.checker_cell_size))
        let cell_v = Int(floor(v / M71Constants.checker_cell_size))
        let is_light = (cell_u + cell_v).isMultiple(of: 2)
        return is_light
            ? M71Constants.ground_luminance_light
            : M71Constants.ground_luminance_dark
    }

    static func ground_checker_luminance(x: Float, y: Float) -> Float {
        checker_luminance(u: x, v: y)
    }

    static func wall_checker_luminance(u: Float, v: Float) -> Float {
        checker_luminance(u: u, v: v)
    }

    private struct RayTraceResult {
        let kind: HitKind
        let hit_point: M11Vec3
        let wall_axis: WallAxis?
    }

    static func sample_hit_kind(
        world: M3World,
        azimuth: Float,
        elevation: Float,
        body_height: Float,
        yaw: Float,
        pitch: Float) -> HitKind {
        trace_ray(
            world: world,
            azimuth: azimuth,
            elevation: elevation,
            body_height: body_height,
            yaw: yaw,
            pitch: pitch).kind
    }

    static func sample_luminance(
        world: M3World,
        azimuth: Float,
        elevation: Float,
        body_height: Float,
        yaw: Float,
        pitch: Float) -> Float {
        let trace = trace_ray(
            world: world,
            azimuth: azimuth,
            elevation: elevation,
            body_height: body_height,
            yaw: yaw,
            pitch: pitch)
        switch trace.kind {
        case .sky:
            return M71Constants.sky_luminance
        case .ground:
            return ground_checker_luminance(
                x: trace.hit_point.x,
                y: trace.hit_point.y)
        case .wall:
            switch trace.wall_axis {
            case .x:
                return wall_checker_luminance(
                    u: trace.hit_point.y,
                    v: trace.hit_point.z)
            case .y:
                return wall_checker_luminance(
                    u: trace.hit_point.x,
                    v: trace.hit_point.z)
            case .none:
                return M71Constants.ground_luminance_light
            }
        case .stimulus:
            return M71Constants.stimulus_luminance
        }
    }

    private static func trace_ray(
        world: M3World,
        azimuth: Float,
        elevation: Float,
        body_height: Float,
        yaw: Float,
        pitch: Float) -> RayTraceResult {
        let origin = eye_origin(world: world, body_height: body_height)
        let body_direction = body_frame_direction(
            azimuth: azimuth,
            elevation: elevation,
            pitch: pitch)
        let direction = normalize(world_direction(body_direction: body_direction, yaw: yaw))
        guard direction.is_finite else {
            return RayTraceResult(
                kind: .sky,
                hit_point: M11Vec3.zero,
                wall_axis: nil)
        }

        var nearest_t: Float?
        var nearest_kind: HitKind?
        var nearest_wall_axis: WallAxis?
        var nearest_hit = M11Vec3.zero

        if direction.z < 0 {
            let t = -origin.z / direction.z
            if t > M71Constants.hit_epsilon {
                let hit_x = origin.x + t * direction.x
                let hit_y = origin.y + t * direction.y
                if point_in_boundary_xy(
                    x: hit_x,
                    y: hit_y,
                    boundary: world.boundary) {
                    nearest_t = t
                    nearest_kind = .ground
                    nearest_wall_axis = nil
                    nearest_hit = M11Vec3(x: hit_x, y: hit_y, z: 0)
                }
            }
        }

        consider_wall_hit(
            origin: origin,
            direction: direction,
            wall_coordinate: world.boundary.minX,
            axis: .x,
            boundary: world.boundary,
            nearest_t: &nearest_t,
            nearest_kind: &nearest_kind,
            nearest_wall_axis: &nearest_wall_axis,
            nearest_hit: &nearest_hit)
        consider_wall_hit(
            origin: origin,
            direction: direction,
            wall_coordinate: world.boundary.maxX,
            axis: .x,
            boundary: world.boundary,
            nearest_t: &nearest_t,
            nearest_kind: &nearest_kind,
            nearest_wall_axis: &nearest_wall_axis,
            nearest_hit: &nearest_hit)
        consider_wall_hit(
            origin: origin,
            direction: direction,
            wall_coordinate: world.boundary.minY,
            axis: .y,
            boundary: world.boundary,
            nearest_t: &nearest_t,
            nearest_kind: &nearest_kind,
            nearest_wall_axis: &nearest_wall_axis,
            nearest_hit: &nearest_hit)
        consider_wall_hit(
            origin: origin,
            direction: direction,
            wall_coordinate: world.boundary.maxY,
            axis: .y,
            boundary: world.boundary,
            nearest_t: &nearest_t,
            nearest_kind: &nearest_kind,
            nearest_wall_axis: &nearest_wall_axis,
            nearest_hit: &nearest_hit)

        let sphere_center = M11Vec3(
            x: world.stimulus.position.x,
            y: world.stimulus.position.y,
            z: world.stimulus.height)
        if let sphere_t = ray_sphere_hit(
            origin: origin,
            direction: direction,
            center: sphere_center,
            radius: world.stimulus.radius),
           sphere_t > M71Constants.hit_epsilon,
           nearest_t == nil || sphere_t < nearest_t! {
            nearest_t = sphere_t
            nearest_kind = .stimulus
            nearest_wall_axis = nil
            nearest_hit = M11Vec3(
                x: origin.x + sphere_t * direction.x,
                y: origin.y + sphere_t * direction.y,
                z: origin.z + sphere_t * direction.z)
        }

        return RayTraceResult(
            kind: nearest_kind ?? .sky,
            hit_point: nearest_hit,
            wall_axis: nearest_wall_axis)
    }

    static func currents(
        world: M3World,
        lattice: M18Lattice,
        photoreceptor_current_scale: Float,
        l2_off_enabled: Bool,
        body_height: Float,
        yaw: Float,
        pitch: Float,
        luminance_highpass_enabled: Bool = false,
        l1_on_enabled: Bool = false) -> [SensoryInput] {
        var ignored_previous_luminance: [Float] = []
        return currents(
            world: world,
            lattice: lattice,
            photoreceptor_current_scale: photoreceptor_current_scale,
            l2_off_enabled: l2_off_enabled,
            body_height: body_height,
            yaw: yaw,
            pitch: pitch,
            luminance_highpass_enabled: luminance_highpass_enabled,
            l1_on_enabled: l1_on_enabled,
            previous_luminance: &ignored_previous_luminance)
    }

    static func encode_photoreceptor_currents(
        luminance: Float,
        previous_luminance: Float,
        photoreceptor_current_scale: Float,
        luminance_highpass_enabled: Bool,
        l2_off_enabled: Bool,
        l2_allowed: Bool,
        l1_on_enabled: Bool = false,
        l1_allowed: Bool = true) -> (r_current: Float, l2_current: Float, l1_current: Float) {
        if luminance_highpass_enabled {
            let prev = previous_luminance.isNaN ? luminance : previous_luminance
            let on_current = max(0, luminance - prev) * photoreceptor_current_scale
            let off_current = max(0, prev - luminance) * photoreceptor_current_scale
            let l2_current = l2_off_enabled && l2_allowed ? off_current : 0
            let l1_current = l1_on_enabled && luminance >= 0.5 && l1_allowed
                ? luminance * photoreceptor_current_scale
                : 0
            return (on_current, l2_current, l1_current)
        }
        let r_current = luminance * photoreceptor_current_scale
        let l2_current: Float
        if l2_off_enabled, luminance < 0.5, l2_allowed {
            l2_current = (1 - luminance) * photoreceptor_current_scale
        } else {
            l2_current = 0
        }
        let l1_current = l1_on_enabled && luminance >= 0.5 && l1_allowed
            ? luminance * photoreceptor_current_scale
            : 0
        return (r_current, l2_current, l1_current)
    }

    static func currents(
        world: M3World,
        lattice: M18Lattice,
        photoreceptor_current_scale: Float,
        l2_off_enabled: Bool,
        body_height: Float,
        yaw: Float,
        pitch: Float,
        luminance_highpass_enabled: Bool,
        l1_on_enabled: Bool = false,
        previous_luminance: inout [Float]) -> [SensoryInput] {
        guard !lattice.is_empty,
              photoreceptor_current_scale.isFinite,
              photoreceptor_current_scale > 0,
              body_height.isFinite else {
            return []
        }

        if previous_luminance.count != lattice.photoreceptors.count {
            previous_luminance = Array(
                repeating: Float.nan,
                count: lattice.photoreceptors.count)
        }

        var inputs: [SensoryInput] = []
        inputs.reserveCapacity(lattice.photoreceptors.count)
        for cell_index in lattice.photoreceptors.indices {
            let cell = lattice.photoreceptors[cell_index]
            let luminance = sample_luminance(
                world: world,
                azimuth: cell.azimuth,
                elevation: cell.elevation,
                body_height: body_height,
                yaw: yaw,
                pitch: pitch)
            let l2_allowed = cell.l2_index.map {
                !lattice.index_set.contains($0) && !lattice.l1_index_set.contains($0)
            } ?? false
            let l1_allowed = !lattice.index_set.contains(cell.l1_index)
            let encoded = encode_photoreceptor_currents(
                luminance: luminance,
                previous_luminance: previous_luminance[cell_index],
                photoreceptor_current_scale: photoreceptor_current_scale,
                luminance_highpass_enabled: luminance_highpass_enabled,
                l2_off_enabled: l2_off_enabled,
                l2_allowed: l2_allowed,
                l1_on_enabled: l1_on_enabled,
                l1_allowed: l1_allowed)
            if encoded.r_current.isFinite, encoded.r_current > 0 {
                inputs.append(SensoryInput(index: cell.index, current: encoded.r_current))
            }
            if encoded.l2_current.isFinite,
               encoded.l2_current > 0,
               let l2_index = cell.l2_index,
               l2_allowed {
                inputs.append(SensoryInput(index: l2_index, current: encoded.l2_current))
            }
            if encoded.l1_current.isFinite,
               encoded.l1_current > 0,
               l1_allowed {
                inputs.append(SensoryInput(index: cell.l1_index, current: encoded.l1_current))
            }
            previous_luminance[cell_index] = luminance
        }
        return inputs
    }

    private enum WallAxis {
        case x
        case y
    }

    private static func normalize(_ vector: M11Vec3) -> M11Vec3 {
        let length = sqrt(vector.x * vector.x + vector.y * vector.y + vector.z * vector.z)
        guard length.isFinite, length > 0 else {
            return M11Vec3.zero
        }
        return vector * (1 / length)
    }

    private static func point_in_boundary_xy(
        x: Float,
        y: Float,
        boundary: M3Boundary) -> Bool {
        x >= boundary.minX && x <= boundary.maxX &&
            y >= boundary.minY && y <= boundary.maxY
    }

    private static func consider_wall_hit(
        origin: M11Vec3,
        direction: M11Vec3,
        wall_coordinate: Float,
        axis: WallAxis,
        boundary: M3Boundary,
        nearest_t: inout Float?,
        nearest_kind: inout HitKind?,
        nearest_wall_axis: inout WallAxis?,
        nearest_hit: inout M11Vec3) {
        let component: Float
        let origin_component: Float
        let min_other: Float
        let max_other: Float
        let hit_other: (Float) -> Float
        switch axis {
        case .x:
            component = direction.x
            origin_component = origin.x
            min_other = boundary.minY
            max_other = boundary.maxY
            hit_other = { origin.y + $0 * direction.y }
        case .y:
            component = direction.y
            origin_component = origin.y
            min_other = boundary.minX
            max_other = boundary.maxX
            hit_other = { origin.x + $0 * direction.x }
        }
        guard abs(component) > M71Constants.hit_epsilon else { return }
        let t = (wall_coordinate - origin_component) / component
        guard t > M71Constants.hit_epsilon else { return }
        let other = hit_other(t)
        guard other >= min_other, other <= max_other else { return }
        let hit_z = origin.z + t * direction.z
        guard hit_z >= 0 else { return }
        if nearest_t == nil || t < nearest_t! {
            nearest_t = t
            nearest_kind = .wall
            nearest_wall_axis = axis
            switch axis {
            case .x:
                nearest_hit = M11Vec3(
                    x: wall_coordinate,
                    y: origin.y + t * direction.y,
                    z: hit_z)
            case .y:
                nearest_hit = M11Vec3(
                    x: origin.x + t * direction.x,
                    y: wall_coordinate,
                    z: hit_z)
            }
        }
    }

    private static func ray_sphere_hit(
        origin: M11Vec3,
        direction: M11Vec3,
        center: M11Vec3,
        radius: Float) -> Float? {
        guard radius.isFinite, radius > 0 else { return nil }
        let oc_x = origin.x - center.x
        let oc_y = origin.y - center.y
        let oc_z = origin.z - center.z
        let b = 2 * (
            oc_x * direction.x +
            oc_y * direction.y +
            oc_z * direction.z)
        let c = oc_x * oc_x + oc_y * oc_y + oc_z * oc_z - radius * radius
        let discriminant = b * b - 4 * c
        guard discriminant >= 0 else { return nil }
        let sqrt_discriminant = sqrt(discriminant)
        let t1 = (-b - sqrt_discriminant) / 2
        let t2 = (-b + sqrt_discriminant) / 2
        if t1 > M71Constants.hit_epsilon { return t1 }
        if t2 > M71Constants.hit_epsilon { return t2 }
        return nil
    }
}
