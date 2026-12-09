import AppKit
import Foundation

enum M8Runner {
    static let locked_raw_path: [(source: Int, target: Int, weight: Float)] = [
        (5_864, 12_974, 63),
        (12_974, 66_368, 1),
        (66_368, 135_368, 5),
        (135_368, 6, 34),
        (6, 147_865, 20)
    ]

    static func check(runtime_directory: URL? = nil) throws {
        let directory = runtime_directory ?? M8Runtime.default_directory()
        let runtime = try M8Runtime(directory: directory)
        guard runtime.graph.nodeCount == M8Constants.node_count,
              runtime.graph.edgeCount == M8Constants.edge_count else {
            throw NeuralEngineError.invalidRuntime("M8 full-graph count assertion failed")
        }
        try check_raw_path(graph: runtime.graph)

        let live_configuration = M8Configuration()
        guard live_configuration.neural_parameters.synapsesEnabled else {
            throw NeuralEngineError.invalidRuntime("M8 live organism must enable synapses")
        }
        let live_organism = try M8Organism(
            runtime: runtime, configuration: live_configuration)
        guard live_organism.sensory_index == M8Constants.sensory_index,
              live_organism.motor_index == M8Constants.motor_index,
              live_organism.motor_indices == M10Constants.motor_indices,
              Set(live_organism.motor_indices).count == 6 else {
            throw NeuralEngineError.invalidRuntime("M8 locked sensory/motor indices changed")
        }
        let live_readout = try live_organism.readout(indices: M10Constants.motor_indices)
        guard live_readout.map(\.index) == M10Constants.motor_indices else {
            throw NeuralEngineError.invalidRuntime("M8 did not request all locked M10 motor readouts")
        }
        let live_step = try live_organism.step()
        guard live_step.motors.map(\.index) == M10Constants.motor_indices else {
            throw NeuralEngineError.invalidRuntime("M8 live step did not retain all M10 motor readouts")
        }
        let lattice_inputs = live_step.sensory_inputs.filter {
            runtime.lattice.index_set.contains($0.index)
        }
        let l2_off_inputs = live_step.sensory_inputs.filter {
            runtime.lattice.l2_index_set.contains($0.index)
        }
        guard live_configuration.lattice_enabled,
              live_configuration.photoreceptor_dark_object_enabled,
              live_configuration.l2_off_enabled,
              runtime.lattice.l2_index_set.count >= 100,
              lattice_inputs.count + l2_off_inputs.count >= 2 else {
            throw NeuralEngineError.invalidRuntime(
                "M8 live path did not inject the M18 lattice or M21 L2 OFF current")
        }

        try check_sensory_index(runtime: runtime)
        try check_synapses_disabled(runtime: runtime)
        try check_rejected_paths()
        print("M8 self-check: PASS (nodes=\(M8Constants.node_count), edges=\(M8Constants.edge_count), " +
              "sensory_index=\(M8Constants.sensory_index), motor_index=\(M8Constants.motor_index), " +
              "motor_indices=\(M10Constants.motor_indices), m9_mapper=PASS, m18_lattice=PASS, " +
              "m20_dark_object=PASS, m21_l2_off=PASS, m24_l2_only_off=PASS, raw_weights, " +
              "synapses_enabled=true, selected_readout=PASS, " +
              "synapses_disabled=PASS, no-demo-fallback=PASS)")
    }

    static func check_raw_path(graph: CSRGraph) throws {
        for path_edge in locked_raw_path {
            let edge_range = graph.indptr[path_edge.source]..<graph.indptr[path_edge.source + 1]
            guard let edge = edge_range.first(where: {
                graph.indices[$0] == path_edge.target
            }) else {
                throw NeuralEngineError.invalidRuntime(
                    "M8 locked raw-weight path edge \(path_edge.source)->\(path_edge.target) is missing")
            }
            let actual_weight = graph.weights[edge]
            guard actual_weight == path_edge.weight else {
                throw NeuralEngineError.invalidRuntime(
                    "M8 locked raw-weight path edge \(path_edge.source)->\(path_edge.target) changed")
            }
        }
    }

    private static func check_sensory_index(runtime: M8Runtime) throws {
        var configuration = M8Configuration()
        configuration.neural_parameters.synapsesEnabled = false
        configuration.vision_enabled = false
        configuration.motion_enabled = false
        configuration.proprioception_enabled = false
        let organism = try M8Organism(runtime: runtime, configuration: configuration)
        let readout_indices = [M8Constants.sensory_index] + M10Constants.motor_indices
        let rest = try organism.readout(indices: readout_indices)
        let driven = try organism.neural_step_for_check(
            sensory_inputs: [SensoryInput(index: M8Constants.sensory_index, current: 1_000)],
            readout_indices: readout_indices)
        guard rest[0].membrane == configuration.neural_parameters.restingPotential,
              driven[0].membrane != configuration.neural_parameters.restingPotential else {
            throw NeuralEngineError.invalidRuntime(
                "M8 sensory injection at index \(M8Constants.sensory_index) did not change that neuron")
        }
        guard driven.dropFirst().map(\.index) == M10Constants.motor_indices else {
            throw NeuralEngineError.invalidRuntime("M8 sensory check did not request all M10 readouts")
        }
    }

    private static func check_synapses_disabled(runtime: M8Runtime) throws {
        var configuration = M8Configuration()
        configuration.neural_parameters.synapsesEnabled = false
        configuration.vision_enabled = false
        configuration.motion_enabled = false
        configuration.proprioception_enabled = false
        let organism = try M8Organism(runtime: runtime, configuration: configuration)
        let readout_indices = [
            M8Constants.sensory_index,
        ] + M10Constants.motor_indices + [
            12_974,
            66_368,
            135_368,
            6,
            0,
            5
        ]
        let driven = try organism.neural_step_for_check(
            sensory_inputs: [SensoryInput(index: M8Constants.sensory_index, current: 15_000)],
            readout_indices: readout_indices)
        guard driven[0].spike,
              driven.dropFirst().allSatisfy({
                  !$0.spike &&
                  $0.membrane == configuration.neural_parameters.restingPotential
              }) else {
            throw NeuralEngineError.invalidRuntime(
                "M8 synapsesEnabled=false did not isolate sensory activity")
        }

        try check_non_sensory_injection(runtime: runtime, index: 0)
        try check_non_sensory_injection(runtime: runtime, index: 5)
    }

    private static func check_non_sensory_injection(runtime: M8Runtime,
                                                    index: Int) throws {
        var configuration = M8Configuration()
        configuration.neural_parameters.synapsesEnabled = false
        configuration.vision_enabled = false
        configuration.motion_enabled = false
        configuration.proprioception_enabled = false
        let organism = try M8Organism(runtime: runtime, configuration: configuration)
        let output = try organism.neural_step_for_check(
            sensory_inputs: [SensoryInput(index: index, current: 1_000)],
            readout_indices: [index, M8Constants.sensory_index])
        guard output[0].index == index,
              output[0].membrane != configuration.neural_parameters.restingPotential,
              output[1].index == M8Constants.sensory_index,
              output[1].membrane == configuration.neural_parameters.restingPotential else {
            throw NeuralEngineError.invalidRuntime(
                "M8 incorrectly treated local index \(index) as the sensory organ")
        }
    }

    private static func check_rejected_paths() throws {
        let missing_directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("digitalfly-m8-missing-\(UUID().uuidString)", isDirectory: true)
        guard (try? M8Runtime(directory: missing_directory)) == nil else {
            throw NeuralEngineError.invalidRuntime("M8 accepted a missing runtime directory")
        }
        let demo_url = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent("ETL/demo-circuit.json")
        do {
            _ = try M8Runtime(directory: demo_url)
            throw NeuralEngineError.invalidRuntime(
                "M8 accepted ETL/demo-circuit.json as the organism runtime")
        } catch let error as NeuralEngineError {
            guard error.description.contains("six-node demo") ||
                    error.description.contains("full MaleCNS") else {
                throw NeuralEngineError.invalidRuntime(
                    "M8 rejected the demo path without the required full-runtime explanation")
            }
        }
    }
}

final class M8OverlayView: NSView {
    var body_position = M3Vec2.zero { didSet { needsDisplay = true } }
    var body_yaw: Float = 0 { didSet { needsDisplay = true } }
    var boundary = M3Boundary(minX: -1, maxX: 1, minY: -1, maxY: 1) { didSet { needsDisplay = true } }
    var stimulus = M3Stimulus(position: .zero, radius: 0.04, strength: 1) { didSet { needsDisplay = true } }

    override func draw(_ dirty_rect: NSRect) {
        let inset: CGFloat = 8
        let arena = bounds.insetBy(dx: inset, dy: inset)
        NSColor(calibratedWhite: 0.12, alpha: 1).setFill()
        NSBezierPath(rect: arena).fill()

        let span_x = boundary.maxX - boundary.minX
        let span_y = boundary.maxY - boundary.minY
        guard span_x > 0, span_y > 0 else { return }

        func world_to_view(_ point: M3Vec2) -> NSPoint {
            let normalized_x = CGFloat((point.x - boundary.minX) / span_x)
            let normalized_y = CGFloat((point.y - boundary.minY) / span_y)
            return NSPoint(
                x: arena.minX + normalized_x * arena.width,
                y: arena.minY + normalized_y * arena.height)
        }

        let checker_size = CGFloat(M71Constants.checker_cell_size)
        let cells_x = max(1, Int(ceil(Double(span_x / M71Constants.checker_cell_size))))
        let cells_y = max(1, Int(ceil(Double(span_y / M71Constants.checker_cell_size))))
        for cell_x in 0..<cells_x {
            for cell_y in 0..<cells_y {
                let world_x = boundary.minX + Float(cell_x) * M71Constants.checker_cell_size
                let world_y = boundary.minY + Float(cell_y) * M71Constants.checker_cell_size
                let is_light = (cell_x + cell_y).isMultiple(of: 2)
                let color = is_light
                    ? NSColor(calibratedWhite: 0.75, alpha: 1)
                    : NSColor(calibratedWhite: 0.25, alpha: 1)
                color.setFill()
                let origin = world_to_view(M3Vec2(x: world_x, y: world_y))
                let next = world_to_view(M3Vec2(
                    x: min(boundary.maxX, world_x + M71Constants.checker_cell_size),
                    y: min(boundary.maxY, world_y + M71Constants.checker_cell_size)))
                let rect = NSRect(
                    x: origin.x,
                    y: origin.y,
                    width: max(checker_size, next.x - origin.x),
                    height: max(checker_size, next.y - origin.y))
                NSBezierPath(rect: rect).fill()
            }
        }

        let wall_stripe_width: CGFloat = 3
        let wall_segments = max(
            1,
            Int(ceil(Double((boundary.maxX - boundary.minX) / M71Constants.checker_cell_size))))
        func wall_color(cell_index: Int) -> NSColor {
            cell_index.isMultiple(of: 2)
                ? NSColor(calibratedWhite: 0.75, alpha: 1)
                : NSColor(calibratedWhite: 0.25, alpha: 1)
        }
        let bottom_left = world_to_view(M3Vec2(x: boundary.minX, y: boundary.minY))
        let top_right = world_to_view(M3Vec2(x: boundary.maxX, y: boundary.maxY))
        let arena_width = top_right.x - bottom_left.x
        let arena_height = top_right.y - bottom_left.y
        let segment_width = arena_width / CGFloat(wall_segments)
        let segment_height = arena_height / CGFloat(wall_segments)
        for segment in 0..<wall_segments {
            wall_color(cell_index: segment).setFill()
            NSBezierPath(rect: NSRect(
                x: bottom_left.x + CGFloat(segment) * segment_width,
                y: bottom_left.y - wall_stripe_width,
                width: segment_width,
                height: wall_stripe_width)).fill()
            NSBezierPath(rect: NSRect(
                x: bottom_left.x + CGFloat(segment) * segment_width,
                y: top_right.y,
                width: segment_width,
                height: wall_stripe_width)).fill()
            wall_color(cell_index: segment + 1).setFill()
            NSBezierPath(rect: NSRect(
                x: bottom_left.x - wall_stripe_width,
                y: bottom_left.y + CGFloat(segment) * segment_height,
                width: wall_stripe_width,
                height: segment_height)).fill()
            NSBezierPath(rect: NSRect(
                x: top_right.x,
                y: bottom_left.y + CGFloat(segment) * segment_height,
                width: wall_stripe_width,
                height: segment_height)).fill()
        }

        let stimulus_center = world_to_view(stimulus.position)
        let stimulus_radius = CGFloat(stimulus.radius / span_x) * arena.width
        NSColor(calibratedWhite: 0.05, alpha: 1).setFill()
        NSBezierPath(ovalIn: NSRect(
            x: stimulus_center.x - stimulus_radius,
            y: stimulus_center.y - stimulus_radius,
            width: stimulus_radius * 2,
            height: stimulus_radius * 2)).fill()

        let body_center = world_to_view(body_position)
        let text = NSAttributedString(string: "🪰", attributes: [
            .font: NSFont.systemFont(ofSize: 28),
            .foregroundColor: NSColor.black
        ])
        let size = text.size()
        NSGraphicsContext.current?.saveGraphicsState()
        let transform = NSAffineTransform()
        transform.translateX(by: body_center.x, yBy: body_center.y)
        transform.rotate(byDegrees: CGFloat(body_yaw * 180 / Float.pi))
        transform.concat()
        text.draw(at: NSPoint(x: -size.width / 2, y: -size.height / 2))
        NSGraphicsContext.current?.restoreGraphicsState()
    }
}

final class M8OverlayAppDelegate: NSObject, NSApplicationDelegate {
    private let smoke_seconds: TimeInterval?
    private let snapshot_url: URL
    private let organism: M8Organism
    private let geometry = M4LiveGeometryAdapter()
    private var window: NSWindow?
    private var view: M8OverlayView?
    private var status_item: NSStatusItem?
    private var timer: Timer?
    private var stop_timer: Timer?
    private(set) var paused = false
    private(set) var passed = false
    private(set) var runtime_error: Error?
    private(set) var persistence_error: Error?

    init(smoke_seconds: TimeInterval?,
         snapshot_url: URL,
         runtime_directory: URL = M8Runtime.default_directory()) throws {
        guard smoke_seconds == nil || (smoke_seconds! > 0 && smoke_seconds! <= 60) else {
            throw NeuralEngineError.invalidParameters("M8 overlay smoke duration must be in (0, 60]")
        }
        self.smoke_seconds = smoke_seconds
        self.snapshot_url = snapshot_url
        self.organism = try M8Organism(runtime_directory: runtime_directory)
        super.init()
        if FileManager.default.fileExists(atPath: snapshot_url.path) {
            try M8SnapshotStore.load(from: snapshot_url, into: organism)
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard NSScreen.screens.first != nil else {
            fputs("M8 overlay unavailable: no screen geometry\n", stderr)
            NSApp.terminate(nil)
            return
        }
        let size = NSSize(width: 240, height: 240)
        let content = NSRect(origin: .zero, size: size)
        let window = NSWindow(
            contentRect: content,
            styleMask: .borderless,
            backing: .buffered,
            defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.level = .floating
        window.ignoresMouseEvents = true
        window.hasShadow = false
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let view = M8OverlayView(frame: content)
        window.contentView = view
        window.orderFrontRegardless()
        self.window = window
        self.view = view

        status_item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        status_item?.button?.title = "🪰"
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Pause", action: #selector(pause), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Resume", action: #selector(resume), keyEquivalent: ""))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit DigitalFly", action: #selector(quit), keyEquivalent: "q"))
        menu.items[0].target = self
        menu.items[1].target = self
        menu.items[3].target = self
        status_item?.menu = menu
        update_menu_state()
        guard !window.isOpaque, window.ignoresMouseEvents, window.level == .floating else {
            fputs("M8 overlay smoke failed: window attributes\n", stderr)
            NSApp.terminate(nil)
            return
        }
        passed = true
        timer = Timer.scheduledTimer(
            withTimeInterval: 1.0 / 60.0,
            repeats: true) { [weak self] _ in self?.tick() }
        if let smoke_seconds {
            stop_timer = Timer.scheduledTimer(
                withTimeInterval: smoke_seconds,
                repeats: false) { _ in NSApp.terminate(nil) }
        }
    }

    @objc private func pause(_ sender: NSMenuItem) {
        paused = true
        update_menu_state()
    }

    @objc private func resume(_ sender: NSMenuItem) {
        paused = false
        update_menu_state()
    }

    @objc private func quit(_ sender: Any?) {
        NSApp.terminate(nil)
    }

    private func update_menu_state() {
        guard let items = status_item?.menu?.items, items.count >= 2 else { return }
        items[0].isEnabled = !paused
        items[1].isEnabled = paused
    }

    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate()
        stop_timer?.invalidate()
        window?.orderOut(nil)
    }

    private func tick() {
        let capture = geometry.capture()
        do {
            try organism.setMouseVelocity(M4InputAdapter.mouse_velocity(from: capture))
            if let stimulus = M4InputAdapter.stimulus(from: capture) {
                try organism.setStimulus(stimulus)
            }
        } catch {
            runtime_error = error
            NSApp.terminate(nil)
            return
        }
        guard !paused else {
            update_overlay(capture: capture)
            return
        }
        do {
            // Simulation time advances by one neural dt per completed step and
            // is never rescaled to wall time; see docs/runtime-baseline.md.
            _ = try organism.step()
        } catch {
            runtime_error = error
            fputs("M8 live step failed: \(error)\n", stderr)
            NSApp.terminate(nil)
            return
        }
        update_overlay(capture: capture)
    }

    private func update_overlay(capture: M4GeometrySnapshot) {
        guard let screen = capture.screens.first else { return }
        let visible = screen.visibleFrame.cgRect
        let body = organism.world.body.position
        let x = visible.minX + CGFloat((body.x + 1) / 2) * visible.width
        let y = visible.minY + CGFloat((body.y + 1) / 2) * visible.height
        let size = window?.frame.size ?? NSSize(width: 240, height: 240)
        window?.setFrameOrigin(NSPoint(
            x: x - size.width / 2,
            y: y - size.height / 2))
        view?.body_position = body
        view?.body_yaw = organism.m11_body.yaw
        view?.boundary = organism.world.boundary
        view?.stimulus = organism.world.stimulus
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        do {
            try M8SnapshotStore.save(organism, to: snapshot_url)
            return .terminateNow
        } catch {
            persistence_error = error
            fputs("M8 snapshot save failed: \(error)\n", stderr)
            return .terminateNow
        }
    }
}

enum M8OverlayRunner {
    static func run(smoke_seconds: TimeInterval?,
                    snapshot_url: URL,
                    runtime_directory: URL = M8Runtime.default_directory()) throws {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let delegate = try M8OverlayAppDelegate(
            smoke_seconds: smoke_seconds,
            snapshot_url: snapshot_url,
            runtime_directory: runtime_directory)
        app.delegate = delegate
        app.run()
        guard delegate.passed,
              delegate.runtime_error == nil,
              delegate.persistence_error == nil else {
            throw NeuralEngineError.invalidRuntime("M8 overlay did not complete cleanly")
        }
        if smoke_seconds != nil {
            FileHandle.standardError.write(
                Data("M8 overlay smoke: PASS (one full-graph step per display tick)\n".utf8))
        }
    }
}
