import Foundation
import Testing

/// Una view che contiene se stessa compila senza errori, ma manda in crash l'app appena viene
/// mostrata (1.9.0, `SelectionMark`). Qui si leggono i sorgenti, così il controllo vale anche per
/// le righe delle liste, che senza una scansione vera non compaiono mai.
enum ViewCycles {
    static let sourcesDirectory = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("Sources/DiskWand")

    static func appSources() throws -> [String] {
        let files = FileManager.default.enumerator(at: sourcesDirectory, includingPropertiesForKeys: nil)?
            .compactMap { $0 as? URL }
            .filter { $0.pathExtension == "swift" } ?? []
        return try files.map { try String(contentsOf: $0, encoding: .utf8) }
    }

    /// Nomi delle view che finiscono per contenere se stesse, anche passando da altre.
    static func find(in sources: [String]) -> [String] {
        let sources = sources.map(withoutStringsAndComments)
        let viewPattern = #"\bstruct\s+(\w+)\s*(?:<[^{]*?>)?\s*:[^{]*\b(?:View|ViewModifier|\w+Style|NSViewRepresentable)\b[^{]*\{"#
        var bodies: [String: String] = [:]
        for source in sources {
            for (name, body) in declarations(viewPattern, in: source) { bodies[name, default: ""] += body }
        }
        for source in sources {
            for (name, body) in declarations(#"\bextension\s+(\w+)\b[^{]*\{"#, in: source) where bodies[name] != nil {
                bodies[name, default: ""] += body
            }
        }

        let uses = bodies.mapValues { body in
            Set(matches(#"\b([A-Z]\w*)\s*[({<]"#, in: body).map { substring(body, $0.range(at: 1)) })
                .filter { bodies[$0] != nil }
        }
        return uses.keys.filter { name in
            var pending = Array(uses[name] ?? [])
            var visited: Set<String> = []
            while let next = pending.popLast() {
                if next == name { return true }
                if visited.insert(next).inserted { pending += uses[next] ?? [] }
            }
            return false
        }.sorted()
    }

    private static func withoutStringsAndComments(_ source: String) -> String {
        [#""(?:\\.|[^"\\\n])*""#, #"//[^\n]*"#, #"(?s)/\*.*?\*/"#].reduce(source) {
            $0.replacingOccurrences(of: $1, with: " ", options: .regularExpression)
        }
    }

    /// Nome e contenuto, fino alla graffa che la chiude, di ogni dichiarazione trovata.
    private static func declarations(_ pattern: String, in source: String) -> [(String, String)] {
        matches(pattern, in: source).compactMap { match in
            guard let start = Range(match.range, in: source)?.upperBound else { return nil }
            var depth = 1
            var end = start
            while end < source.endIndex {
                if source[end] == "{" { depth += 1 }
                if source[end] == "}" { depth -= 1 }
                if depth == 0 { break }
                end = source.index(after: end)
            }
            return (substring(source, match.range(at: 1)), String(source[start..<end]))
        }
    }

    private static func matches(_ pattern: String, in text: String) -> [NSTextCheckingResult] {
        let regex = try? NSRegularExpression(pattern: pattern)
        return regex?.matches(in: text, range: NSRange(text.startIndex..., in: text)) ?? []
    }

    private static func substring(_ text: String, _ range: NSRange) -> String {
        Range(range, in: text).map { String(text[$0]) } ?? ""
    }
}

struct ViewCycleTests {
    @Test func noViewContainsItself() throws {
        let sources = try ViewCycles.appSources()
        // Se la cartella si sposta il controllo non deve passare a vuoto.
        try #require(sources.contains { $0.contains("struct SelectionMark: View") })
        let cycles = ViewCycles.find(in: sources)
        #expect(cycles.isEmpty, "Queste view contengono se stesse e mandano in crash l'app")
    }

    @Test func findsTheCrashOfVersion190() {
        let source = """
        struct SelectionMark: View {
            let isSelected: Bool
            var body: some View {
                SelectionMark(isSelected: isSelected)
                    .foregroundStyle(.red)
            }
        }
        """
        #expect(ViewCycles.find(in: [source]) == ["SelectionMark"])
    }

    @Test func findsViewsThatContainEachOther() {
        let sources = [
            "struct Row: View { var body: some View { HStack { Badge(text: \"}\") } } }",
            "private struct Badge<Content: View>: View { var body: some View { inner } }",
            "extension Badge { var inner: some View { Row() } }",
            "struct Screen: View { var body: some View { Row() } }"
        ]
        #expect(ViewCycles.find(in: sources) == ["Badge", "Row"])
    }

    @Test func ignoresCommentsAndStrings() {
        let source = """
        struct Mark: View {
            // Mark() da solo non basta
            var body: some View { Text("Mark()") }
        }
        """
        #expect(ViewCycles.find(in: [source]).isEmpty)
    }
}
