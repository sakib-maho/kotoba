import Foundation

enum NumberWords {
    /// The English recognizer writes "ten million" as "10000000", and Apple Translation then
    /// mistranslates ranges ("9 to 10000000 yen" became 9万〜1000000円). Written as "10 million" the
    /// same sentence translates correctly (900万〜1000万円).
    static func englishMagnitudes(_ text: String) -> String {
        guard let re = try? NSRegularExpression(pattern: #"(?<![\d.])\d{1,3}(?:,\d{3})+(?![\d,])|(?<![\d.,])\d{7,}(?![\d,])"#) else { return text }
        var out = text
        for m in re.matches(in: text, range: NSRange(text.startIndex..., in: text)).reversed() {
            guard let r = Range(m.range, in: text), let n = Double(text[r].replacingOccurrences(of: ",", with: "")) else { continue }
            let (unit, size): (String, Double) = n >= 1e9 ? ("billion", 1e9) : ("million", 1e6)
            guard n >= 1e6 else { continue }
            let v = n / size
            guard (v * 10).rounded() == v * 10 else { continue }
            let word = v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v)
            out.replaceSubrange(Range(m.range, in: out)!, with: "\(word) \(unit)")
        }
        return out
    }
}
