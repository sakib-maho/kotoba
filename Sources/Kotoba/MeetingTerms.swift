import Foundation

/// Terms this user's meetings keep using (department names, products, people). Learned from what was
/// recognized, kept on this Mac, and handed back to the recognizer so the same word is heard the same
/// way next time. Nothing is built in: it adapts to whatever the meetings are about.
struct MeetingTerms: Codable, Equatable {
    private(set) var counts: [String: Double] = [:]
    var minimumCount = 2.0
    var limit = 120

    mutating func learn(_ text: String, language: String) {
        for term in Self.candidates(in: text, language: language) { counts[term, default: 0] += 1 }
        if counts.count > 2000 {
            counts = counts.filter { $0.value >= 2 }
        }
    }

    var terms: [String] {
        counts.filter { $0.value >= minimumCount }
            .sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }
            .prefix(limit).map(\.key)
    }

    /// Older terms fade, so one old project does not crowd out today's.
    mutating func fade(by factor: Double = 0.7) {
        counts = counts.compactMapValues { $0 * factor >= 0.5 ? $0 * factor : nil }
    }

    private enum Script { case kanji, katakana, latin, other }

    private static func script(_ c: Character) -> Script {
        guard let v = c.unicodeScalars.first?.value else { return .other }
        if (0x4E00...0x9FFF).contains(v) || v == 0x3005 { return .kanji }
        if (0x30A0...0x30FF).contains(v) { return .katakana }
        if c.isLetter, c.isASCII { return .latin }
        return .other
    }

    /// Names and jargon stand out by script, with no dictionary: runs of kanji (開発部), katakana
    /// (クラウド) and capitalized Latin words that do not start a sentence (Atlas).
    static func candidates(in text: String, language: String) -> Set<String> {
        var found = Set<String>()
        var run = "", kind = Script.other, sentenceStart = true
        func flush() {
            defer { run = ""; kind = .other }
            guard kind != .other else { return }
            let n = run.count
            switch kind {
            case .kanji, .katakana: if n >= 2, n <= 10 { found.insert(run) }
            case .latin:
                if n >= 3, n <= 20, run.first?.isUppercase == true, !sentenceStart { found.insert(run) }
                sentenceStart = false
            case .other: break
            }
        }
        for c in text {
            let k = script(c)
            if k == kind, k != .other { run.append(c); continue }
            flush()
            if k != .other { run = String(c); kind = k }
            if "。.!?！？".contains(c) { sentenceStart = true }
        }
        flush()
        return found
    }

    static var file: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent(DevBuild.supportFolder).appendingPathComponent("meeting-terms.json")
    }

    static func load() -> MeetingTerms {
        guard let data = try? Data(contentsOf: file), var v = try? JSONDecoder().decode(MeetingTerms.self, from: data) else { return MeetingTerms() }
        v.fade()
        return v
    }

    func save() {
        try? FileManager.default.createDirectory(at: Self.file.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(self) { try? data.write(to: Self.file, options: .atomic) }
    }
}
