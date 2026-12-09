import Foundation

enum M8NTSignCategory: String, Codable, CaseIterable {
    case acetylcholine
    case gaba
    case histamine
    case glutamate
    case unsigned
}

struct M8NTSignDecision: Equatable {
    let category: M8NTSignCategory
    let sign: Float
}

struct M8NTSignCounts: Codable, Equatable {
    let acetylcholine: Int
    let gaba: Int
    let histamine: Int
    let glutamate: Int
    let unsigned: Int

    var total: Int {
        acetylcholine + gaba + histamine + glutamate + unsigned
    }
}

struct M8NTSignLoadResult {
    let source_signs: [Float]
    let counts: M8NTSignCounts
}

enum M8NTSignTable {
    static func map(consensus_nt: String?) -> M8NTSignDecision {
        let normalized_nt = consensus_nt?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        switch normalized_nt {
        case "acetylcholine":
            return M8NTSignDecision(category: .acetylcholine, sign: 1)
        case "gaba":
            return M8NTSignDecision(category: .gaba, sign: -1)
        case "histamine":
            return M8NTSignDecision(category: .histamine, sign: -1)
        case "glutamate":
            return M8NTSignDecision(category: .glutamate, sign: -1)
        default:
            return M8NTSignDecision(category: .unsigned, sign: 1)
        }
    }

    static func source_sign(consensus_nt: String?) -> Float {
        map(consensus_nt: consensus_nt).sign
    }

    static func load(source_url: URL, expected_count: Int) throws -> M8NTSignLoadResult {
        guard expected_count >= 0 else {
            throw NeuralEngineError.invalidRuntime("M8 NT sign loader received a negative node count")
        }
        var source_signs: [Float] = []
        source_signs.reserveCapacity(expected_count)
        var count_by_category = Dictionary(
            uniqueKeysWithValues: M8NTSignCategory.allCases.map { ($0, 0) })
        var line_number = 0
        let decoder = JSONDecoder()
        try stream_lines(at: source_url) { line_data in
            line_number += 1
            guard !line_data.isEmpty else {
                throw NeuralEngineError.invalidRuntime(
                    "M8 nodes.jsonl contains an empty line at \(line_number)")
            }
            let node: NodeRecord
            do {
                node = try decoder.decode(NodeRecord.self, from: line_data)
            } catch {
                throw NeuralEngineError.invalidRuntime(
                    "M8 nodes.jsonl line \(line_number) is malformed: \(error)")
            }
            let decision = map(consensus_nt: node.nt?.consensus_nt)
            source_signs.append(decision.sign)
            count_by_category[decision.category, default: 0] += 1
        }
        guard source_signs.count == expected_count else {
            throw NeuralEngineError.invalidRuntime(
                "M8 nodes.jsonl count \(source_signs.count) does not match CSR node count \(expected_count)")
        }
        let counts = M8NTSignCounts(
            acetylcholine: count_by_category[.acetylcholine, default: 0],
            gaba: count_by_category[.gaba, default: 0],
            histamine: count_by_category[.histamine, default: 0],
            glutamate: count_by_category[.glutamate, default: 0],
            unsigned: count_by_category[.unsigned, default: 0])
        return M8NTSignLoadResult(source_signs: source_signs, counts: counts)
    }

    static func disabled_source_signs(node_count: Int) throws -> [Float] {
        guard node_count >= 0 else {
            throw NeuralEngineError.invalidParameters("M8 disabled source-sign count is negative")
        }
        return Array(repeating: Float(1), count: node_count)
    }

    private struct NodeRecord: Decodable {
        struct NT: Decodable {
            let consensus_nt: String?
        }

        let nt: NT?
    }

    private static func stream_lines(
        at source_url: URL,
        body: (Data) throws -> Void) throws {
        let handle: FileHandle
        do {
            handle = try FileHandle(forReadingFrom: source_url)
        } catch {
            throw NeuralEngineError.invalidRuntime(
                "M8 nodes.jsonl cannot be opened at \(source_url.path): \(error)")
        }
        defer { try? handle.close() }

        var pending = Data()
        while let chunk = try handle.read(upToCount: 64 * 1024), !chunk.isEmpty {
            pending.append(chunk)
            while let newline = pending.firstIndex(of: 0x0A) {
                let line_data = Data(pending[..<newline])
                pending.removeSubrange(...newline)
                try body(line_data)
            }
        }
        if !pending.isEmpty {
            try body(pending)
        }
    }
}
