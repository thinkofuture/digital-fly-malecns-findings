import AppKit
import CoreGraphics
import CryptoKit
import Foundation

struct M4Point: Equatable, Codable {
    let x: CGFloat
    let y: CGFloat
}

struct M4Rect: Equatable, Codable {
    let x: CGFloat
    let y: CGFloat
    let width: CGFloat
    let height: CGFloat

    init(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) {
        self.x = x; self.y = y; self.width = width; self.height = height
    }

    init(_ rect: CGRect) {
        self.init(x: rect.origin.x, y: rect.origin.y, width: rect.size.width, height: rect.size.height)
    }

    var cgRect: CGRect { CGRect(x: x, y: y, width: width, height: height) }
}

struct M4Screen: Equatable, Codable {
    let frame: M4Rect
    let visibleFrame: M4Rect
}

struct M4Window: Equatable, Codable {
    let id: UInt32
    let owner: String
    let title: String
    let frame: M4Rect
}

enum M4Availability: String, Codable {
    case available
    case limited
    case unavailable
}

struct M4CaptureStatus: Equatable, Codable {
    let screens: M4Availability
    let windows: M4Availability
    let mouse: M4Availability
    let reservedRegions: M4Availability
    let note: String

    init(screens: M4Availability, windows: M4Availability, mouse: M4Availability,
         reservedRegions: M4Availability = .limited, note: String) {
        self.screens = screens; self.windows = windows; self.mouse = mouse
        self.reservedRegions = reservedRegions; self.note = note
    }
}

struct M4GeometrySnapshot: Equatable, Codable {
    let screens: [M4Screen]
    let windows: [M4Window]
    let reservedRegions: [M4Rect]
    let mouse: M4Point?
    let mouseVelocity: M4Point?
    let status: M4CaptureStatus
}

enum M4GeometryEventKind: String, Codable {
    case windowOpened
    case windowMoved
    case windowClosed
    case mouseMoved
}

struct M4GeometryEvent: Equatable, Codable {
    let kind: M4GeometryEventKind
    let windowID: UInt32?
    let fromFrame: M4Rect?
    let toFrame: M4Rect?
    let fromPoint: M4Point?
    let toPoint: M4Point?
}

enum M4GeometryAdapter {
    static func diff(from old: M4GeometrySnapshot, to new: M4GeometrySnapshot) -> [M4GeometryEvent] {
        let oldWindows = Dictionary(uniqueKeysWithValues: old.windows.map { ($0.id, $0) })
        let newWindows = Dictionary(uniqueKeysWithValues: new.windows.map { ($0.id, $0) })
        var events: [M4GeometryEvent] = []
        for id in oldWindows.keys.sorted() where newWindows[id] == nil {
            events.append(M4GeometryEvent(kind: .windowClosed, windowID: id,
                                           fromFrame: oldWindows[id]?.frame, toFrame: nil,
                                           fromPoint: nil, toPoint: nil))
        }
        for id in newWindows.keys.sorted() {
            guard let window = newWindows[id] else { continue }
            if let oldWindow = oldWindows[id] {
                if oldWindow.frame != window.frame {
                    events.append(M4GeometryEvent(kind: .windowMoved, windowID: id,
                                                   fromFrame: oldWindow.frame, toFrame: window.frame,
                                                   fromPoint: nil, toPoint: nil))
                }
            } else {
                events.append(M4GeometryEvent(kind: .windowOpened, windowID: id,
                                               fromFrame: nil, toFrame: window.frame,
                                               fromPoint: nil, toPoint: nil))
            }
        }
        if old.mouse != new.mouse {
            events.append(M4GeometryEvent(kind: .mouseMoved, windowID: nil,
                                           fromFrame: nil, toFrame: nil,
                                           fromPoint: old.mouse, toPoint: new.mouse))
        }
        return events
    }
}

final class M4LiveGeometryAdapter {
    private var previousMouse: M4Point?
    private var previousTime: TimeInterval?

    func capture() -> M4GeometrySnapshot {
        let screens = NSScreen.screens.map { M4Screen(frame: M4Rect($0.frame), visibleFrame: M4Rect($0.visibleFrame)) }
        let reservedRegions = screens.flatMap { screen -> [M4Rect] in
            let frame = screen.frame.cgRect
            let visible = screen.visibleFrame.cgRect
            guard visible != frame else { return [] }
            var strips: [M4Rect] = []
            if visible.minY > frame.minY { strips.append(M4Rect(CGRect(x: frame.minX, y: frame.minY, width: frame.width, height: visible.minY - frame.minY))) }
            if visible.minX > frame.minX { strips.append(M4Rect(CGRect(x: frame.minX, y: frame.minY, width: visible.minX - frame.minX, height: frame.height))) }
            if visible.maxX < frame.maxX { strips.append(M4Rect(CGRect(x: visible.maxX, y: frame.minY, width: frame.maxX - visible.maxX, height: frame.height))) }
            return strips
        }

        let windowResult = captureWindows()
        let now = ProcessInfo.processInfo.systemUptime
        let mouse = M4Point(x: NSEvent.mouseLocation.x, y: NSEvent.mouseLocation.y)
        let velocity: M4Point?
        if let previousMouse, let previousTime, now > previousTime {
            velocity = M4Point(x: (mouse.x - previousMouse.x) / CGFloat(now - previousTime),
                               y: (mouse.y - previousMouse.y) / CGFloat(now - previousTime))
        } else {
            velocity = nil
        }
        self.previousMouse = mouse
        self.previousTime = now
        return M4GeometrySnapshot(
            screens: screens, windows: windowResult.windows, reservedRegions: reservedRegions,
            mouse: mouse, mouseVelocity: velocity,
            status: M4CaptureStatus(screens: screens.isEmpty ? .unavailable : .available,
                                    windows: windowResult.status,
                                    mouse: .available,
                                    reservedRegions: .limited,
                                    note: windowResult.note + " Reserved regions are frame/visibleFrame differences; Dock identity is unavailable from this public API, and the top menu strip is never labeled as Dock."))
    }

    private func captureWindows() -> (windows: [M4Window], status: M4Availability, note: String) {
        guard let infoList = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return ([], .unavailable, "CGWindowListCopyWindowInfo returned no capture")
        }
        let windows = infoList.compactMap { info -> M4Window? in
            guard let id = (info[kCGWindowNumber as String] as? NSNumber)?.uint32Value,
                  let owner = info[kCGWindowOwnerName as String] as? String,
                  owner != "DigitalFly",
                  let layer = (info[kCGWindowLayer as String] as? NSNumber)?.intValue,
                  layer == 0,
                  let bounds = info[kCGWindowBounds as String] as? [String: Any],
                  let x = (bounds["X"] as? NSNumber)?.doubleValue,
                  let y = (bounds["Y"] as? NSNumber)?.doubleValue,
                  let width = (bounds["Width"] as? NSNumber)?.doubleValue,
                  let height = (bounds["Height"] as? NSNumber)?.doubleValue else { return nil }
            let title = info[kCGWindowName as String] as? String ?? ""
            return M4Window(id: id, owner: owner, title: title,
                            frame: M4Rect(CGRect(x: x, y: y, width: width, height: height)))
        }.sorted { $0.id < $1.id }
        return (windows, windows.isEmpty ? .limited : .available,
                windows.isEmpty ? "No eligible on-screen layer-0 windows were returned; no geometry was fabricated." : "Public CoreGraphics window list captured without requesting accessibility permission.")
    }
}

enum M4InputAdapter {
    /// Just below π/2 so `stimulus_on_ray` stays finite, and high enough that
    /// locked R elevation ≈74° (1.29 rad) is reachable from the mixed y∈[-0.9,0.9].
    static let elevation_clamp: Float = Float.pi / 2 - 0.05

    static func stimulus(from snapshot: M4GeometrySnapshot) -> M3Stimulus? {
        guard let screen = snapshot.screens.first, let mouse = snapshot.mouse else { return nil }
        let visible = screen.visibleFrame.cgRect
        guard visible.width > 0, visible.height > 0 else { return nil }
        let mouseX = ((mouse.x - visible.minX) / visible.width) * 2 - 1
        let mouseY = ((mouse.y - visible.minY) / visible.height) * 2 - 1
        let windowCenter: CGPoint
        if let window = snapshot.windows.first {
            let frame = window.frame.cgRect
            windowCenter = CGPoint(x: frame.midX, y: frame.midY)
        } else {
            windowCenter = CGPoint(x: mouse.x, y: mouse.y)
        }
        let windowX = ((windowCenter.x - visible.minX) / visible.width) * 2 - 1
        let x = max(-0.9, min(0.9, 0.7 * mouseX + 0.3 * windowX))
        let azimuth = M18LatticeMapper.wrap_angle(Float(x) * Float.pi)
        let elevation = max(
            -elevation_clamp,
            min(elevation_clamp, Float(mouseY) * Float.pi / 2))
        return M18LatticeMapper.stimulus_on_ray(
            azimuth: azimuth,
            elevation: elevation,
            radius: 0.04,
            ray_distance: 0.4,
            strength: 1)
    }

    static func mouse_velocity(from snapshot: M4GeometrySnapshot) -> M3Vec2 {
        guard let screen = snapshot.screens.first,
              let mouse_velocity = snapshot.mouseVelocity else {
            return .zero
        }
        let visible = screen.visibleFrame.cgRect
        guard visible.width > 0, visible.height > 0,
              mouse_velocity.x.isFinite, mouse_velocity.y.isFinite else {
            return .zero
        }
        return M3Vec2(
            x: Float((mouse_velocity.x * 2) / visible.width),
            y: Float((mouse_velocity.y * 2) / visible.height))
    }
}

struct M4ParameterFingerprint: Codable, Equatable {
    let neural: [String: String]
    let world: [String: String]
    let motorMapping: [String: Int]
}

struct M4SnapshotEnvelope: Codable, Equatable {
    let schema: String
    let modelVersion: String
    let dataVersion: String
    let seed: UInt64
    let parameterChecksum: String
    let state: M3Snapshot
}

enum M4SnapshotError: Error, CustomStringConvertible {
    case invalid(String)
    var description: String { if case .invalid(let message) = self { return message }; return "invalid M4 snapshot" }
}

enum M4SnapshotStore {
    static let schema = "digital-fly.m4.snapshot.v1"
    static let modelVersion = "m3-engineering-fixture.v1"
    static let dataVersion = "maleCNS-v1.0-runtime.v1"

    static func defaultURL() throws -> URL {
        let directory = try FileManager.default.url(for: .applicationSupportDirectory,
                                                     in: .userDomainMask, appropriateFor: nil, create: true)
            .appendingPathComponent("DigitalFly", isDirectory: true)
        return directory.appendingPathComponent("m4-snapshot.json")
    }

    static func save(_ state: M3Snapshot, configuration: M3Configuration, to url: URL) throws {
        let envelope = M4SnapshotEnvelope(schema: schema, modelVersion: modelVersion,
                                          dataVersion: dataVersion, seed: configuration.seed,
                                          parameterChecksum: try parameterChecksum(configuration), state: state)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(envelope)
        let directory = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let temp = directory.appendingPathComponent(".m4-snapshot-\(UUID().uuidString).tmp")
        try data.write(to: temp, options: .atomic)
        if FileManager.default.fileExists(atPath: url.path) {
            _ = try FileManager.default.replaceItemAt(url, withItemAt: temp)
        } else {
            try FileManager.default.moveItem(at: temp, to: url)
        }
    }

    static func load(from url: URL, configuration: M3Configuration) throws -> M3Snapshot {
        let data: Data
        do { data = try Data(contentsOf: url) } catch { throw M4SnapshotError.invalid("snapshot cannot be read") }
        let envelope: M4SnapshotEnvelope
        do { envelope = try JSONDecoder().decode(M4SnapshotEnvelope.self, from: data) }
        catch { throw M4SnapshotError.invalid("snapshot is malformed") }
        guard envelope.schema == schema, envelope.modelVersion == modelVersion,
              envelope.dataVersion == dataVersion, envelope.seed == configuration.seed else {
            throw M4SnapshotError.invalid("snapshot schema/model/data version mismatch")
        }
        guard envelope.parameterChecksum == (try parameterChecksum(configuration)) else {
            throw M4SnapshotError.invalid("snapshot parameter checksum mismatch")
        }
        do {
            let validator = try M3Simulation(configuration: configuration)
            try validator.restore(envelope.state)
        } catch {
            throw M4SnapshotError.invalid("snapshot state is invalid")
        }
        return envelope.state
    }

    static func parameterChecksum(_ configuration: M3Configuration) throws -> String {
        let p = configuration.neural
        let w = configuration.world
        let fingerprint = M4ParameterFingerprint(
            neural: ["dt": String(p.dt), "rest": String(p.restingPotential), "reset": String(p.resetPotential),
                     "threshold": String(p.threshold), "tau": String(p.membraneTimeConstant),
                     "refractory": String(p.refractorySteps), "synapses": String(p.synapsesEnabled)],
            world: ["dt": String(w.dt), "bodyTickInterval": String(w.bodyTickInterval), "mass": String(w.mass),
                    "inertia": String(w.momentOfInertia), "linearDamping": String(w.linearDamping),
                    "angularDamping": String(w.angularDamping), "sensoryRange": String(w.sensoryRange),
                    "sensoryScale": String(w.sensoryCurrentScale), "bodyRadius": String(w.bodyRadius),
                    "restitution": String(w.boundaryRestitution), "forceGain": String(w.motorForceGain),
                    "torqueGain": String(w.motorTorqueGain), "sensoryEnabled": String(w.sensoryEnabled),
                    "actuatorsEnabled": String(w.actuatorsEnabled)],
            motorMapping: ["forceX": configuration.motorMapping.forceXIndex,
                           "forceY": configuration.motorMapping.forceYIndex,
                           "torque": configuration.motorMapping.torqueIndex])
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let digest = SHA256.hash(data: try encoder.encode(fingerprint))
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}
