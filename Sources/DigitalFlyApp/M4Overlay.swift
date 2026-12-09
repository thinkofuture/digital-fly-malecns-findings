import AppKit
import Foundation

struct M4OverlayScheduler {
    private(set) var accumulatedTime: TimeInterval = 0
    let stepDuration: TimeInterval = 0.001

    mutating func consume(frameDuration: TimeInterval) -> Int {
        guard frameDuration.isFinite, frameDuration >= 0 else { return 0 }
        accumulatedTime += min(frameDuration, 0.1)
        var count = 0
        while accumulatedTime >= stepDuration {
            accumulatedTime -= stepDuration
            count += 1
        }
        return count
    }
}

final class M4Session {
    let configuration: M3Configuration
    let snapshotURL: URL
    private let simulation: M3Simulation
    private var closed = false

    init(snapshotURL: URL, configuration: M3Configuration = M3Configuration()) throws {
        self.configuration = configuration
        self.snapshotURL = snapshotURL
        self.simulation = try M3Simulation(configuration: configuration)
        if FileManager.default.fileExists(atPath: snapshotURL.path) {
            try simulation.restore(M4SnapshotStore.load(from: snapshotURL, configuration: configuration))
        }
    }

    var bodyPosition: M3Vec2 { simulation.world.body.position }
    var stepIndex: Int { simulation.stepIndex }

    func setStimulus(_ stimulus: M3Stimulus) throws { try simulation.setStimulus(stimulus) }
    @discardableResult func step() throws -> M3TraceRow { try simulation.step() }
    func run(events: [M3StimulusEvent], steps: Int) throws -> [M3TraceRow] {
        try simulation.run(events: events, steps: steps)
    }
    func snapshot() -> M3Snapshot { simulation.snapshot() }

    func close() throws {
        guard !closed else { return }
        try M4SnapshotStore.save(simulation.snapshot(), configuration: configuration, to: snapshotURL)
        closed = true
    }
}

final class M4OverlayView: NSView {
    var bodyPosition = M3Vec2.zero { didSet { needsDisplay = true } }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.setFill()
        NSBezierPath(ovalIn: bounds.insetBy(dx: 8, dy: 8)).fill()
    }
}

final class M4OverlayAppDelegate: NSObject, NSApplicationDelegate {
    private let smokeDuration: TimeInterval?
    private let session: M4Session
    private let geometry = M4LiveGeometryAdapter()
    private var window: NSWindow?
    private var view: M4OverlayView?
    private var timer: Timer?
    private var stopTimer: Timer?
    private var scheduler = M4OverlayScheduler()
    private var lastTickTime: TimeInterval?
    private(set) var passed = false
    private(set) var persistenceError: Error?

    init(smokeDuration: TimeInterval?, snapshotURL: URL) throws {
        self.smokeDuration = smokeDuration
        self.session = try M4Session(snapshotURL: snapshotURL)
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard NSScreen.screens.first != nil else {
            fputs("M4 overlay unavailable: no screen geometry\n", stderr)
            NSApp.terminate(nil)
            return
        }
        let size = NSSize(width: 48, height: 48)
        let content = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: content, styleMask: .borderless,
                              backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.level = .floating
        window.ignoresMouseEvents = true
        window.hasShadow = false
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let view = M4OverlayView(frame: content)
        window.contentView = view
        window.orderFrontRegardless()
        self.window = window
        self.view = view
        guard window.isOpaque == false, window.ignoresMouseEvents,
              window.level == .floating else {
            fputs("M4 overlay smoke failed: window attributes\n", stderr)
            NSApp.terminate(nil)
            return
        }
        passed = true
        if smokeDuration != nil {
            FileHandle.standardError.write(Data("M4 overlay window attributes: PASS\n".utf8))
        }
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in self?.tick() }
        if let smokeDuration {
            stopTimer = Timer.scheduledTimer(withTimeInterval: smokeDuration, repeats: false) { _ in NSApp.terminate(nil) }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate()
        stopTimer?.invalidate()
        window?.orderOut(nil)
    }

    private func tick() {
        let now = ProcessInfo.processInfo.systemUptime
        let elapsed = lastTickTime.map { now - $0 } ?? (1.0 / 60.0)
        lastTickTime = now
        let capture = geometry.capture()
        if let stimulus = M4InputAdapter.stimulus(from: capture) {
            try? session.setStimulus(stimulus)
        }
        let neuralSteps = scheduler.consume(frameDuration: elapsed)
        for _ in 0..<neuralSteps { guard (try? session.step()) != nil else { return } }
        guard let screen = capture.screens.first else { return }
        let visible = screen.visibleFrame.cgRect
        let body = session.bodyPosition
        let x = visible.minX + CGFloat((body.x + 1) / 2) * visible.width
        let y = visible.minY + CGFloat((body.y + 1) / 2) * visible.height
        let size = window?.frame.size ?? NSSize(width: 48, height: 48)
        window?.setFrameOrigin(NSPoint(x: x - size.width / 2, y: y - size.height / 2))
        view?.bodyPosition = body
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        do {
            try session.close()
            return .terminateNow
        } catch {
            persistenceError = error
            fputs("M4 snapshot save failed: \(error)\n", stderr)
            if smokeDuration != nil { exit(EXIT_FAILURE) }
            return .terminateCancel
        }
    }
}

enum M4OverlayRunner {
    static func run(smokeDuration: TimeInterval?, snapshotURL: URL) throws {
        if let smokeDuration, !(smokeDuration > 0 && smokeDuration <= 60) {
            throw M4SnapshotError.invalid("overlay smoke duration must be in (0, 60]")
        }
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let delegate = try M4OverlayAppDelegate(smokeDuration: smokeDuration, snapshotURL: snapshotURL)
        app.delegate = delegate
        app.run()
        guard delegate.passed else { throw M4SnapshotError.invalid("overlay did not start") }
        guard delegate.persistenceError == nil else { throw M4SnapshotError.invalid("overlay snapshot save failed") }
        if smokeDuration != nil {
            let message = "M4 overlay smoke: PASS transparent floating click-through body overlay\n"
            FileHandle.standardError.write(Data(message.utf8))
        }
    }
}
