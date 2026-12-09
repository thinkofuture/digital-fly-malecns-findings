import AppKit
import Foundation
import Metal

private func printUsage() {
    print("""
    Digital Fly — MaleCNS v1.0 Whole-CNS Connectome Runtime (M0–M104 Findings Release)

    Usage:
      DigitalFly --self-check                  Run Metal/CPU fixture parity + core sensory/body self-checks (no dataset needed)
      DigitalFly --benchmark [--duration-seconds N] [--runtime-dir PATH]
                                               Run full 166,700-node resident Metal LIF throughput benchmark
      DigitalFly --full-smoke [--runtime-dir PATH]
                                               Run full 25.58M-edge CSR load + propagation stress check
      DigitalFly --demo-walk [--steps N]       Run closed-loop DN1a leg walk and print ASCII trajectory map
      DigitalFly [--runtime-dir PATH]          Launch live macOS 2.5D overlay driven by full MaleCNS runtime
    """)
}

private func optionValue(_ flag: String, in arguments: [String]) -> String? {
    guard let idx = arguments.firstIndex(of: flag), idx + 1 < arguments.count else {
        return nil
    }
    return arguments[idx + 1]
}

private func defaultSnapshotURL() -> URL {
    let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        ?? FileManager.default.temporaryDirectory
    return support
        .appendingPathComponent("DigitalFly", isDirectory: true)
        .appendingPathComponent("m103-snapshot.json")
}

private func runSelfCheck() throws {
    guard MTLCreateSystemDefaultDevice() != nil else {
        throw NeuralEngineError.metalUnavailable("Metal device unavailable")
    }
    try M2Runner.fixtureParity()
    try M9Runner.check()
    try M11Runner.check()
    print("DigitalFly self-check: PASS")
}

let arguments = Array(CommandLine.arguments.dropFirst())

if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil {
    let app = NSApplication.shared
    app.setActivationPolicy(.prohibited)
    app.run()
    exit(EXIT_SUCCESS)
}

do {
    if arguments.contains("--help") || arguments.contains("-h") {
        printUsage()
        exit(EXIT_SUCCESS)
    }

    if arguments.contains("--self-check") || arguments.contains("--m2-self-check") {
        try runSelfCheck()
        exit(EXIT_SUCCESS)
    }

    let runtimeDir = optionValue("--runtime-dir", in: arguments)
        .map { URL(fileURLWithPath: $0, isDirectory: true) }
        ?? M8Runtime.default_directory()

    if arguments.contains("--full-smoke") {
        try M2Runner.fullSmoke(directory: runtimeDir)
        exit(EXIT_SUCCESS)
    }

    if arguments.contains("--benchmark") || arguments.contains("--m2-benchmark") {
        let duration = optionValue("--duration-seconds", in: arguments).flatMap(TimeInterval.init) ?? 10
        try M2Runner.benchmark(duration: duration, directory: runtimeDir)
        exit(EXIT_SUCCESS)
    }

    if arguments.contains("--demo-walk") {
        let steps = optionValue("--steps", in: arguments).flatMap(Int.init)
            ?? optionValue("--demo-steps", in: arguments).flatMap(Int.init)
            ?? DemoWalk.default_steps
        try DemoWalk.run(steps: steps)
        exit(EXIT_SUCCESS)
    }

    let smokeSeconds = optionValue("--smoke-seconds", in: arguments).flatMap(TimeInterval.init)
    let snapshotURL = optionValue("--snapshot", in: arguments).map { URL(fileURLWithPath: $0) }
        ?? defaultSnapshotURL()
    try M8OverlayRunner.run(
        smoke_seconds: smokeSeconds,
        snapshot_url: snapshotURL,
        runtime_directory: runtimeDir)
} catch {
    fputs("DigitalFly error: \(error)\n", stderr)
    exit(EXIT_FAILURE)
}
