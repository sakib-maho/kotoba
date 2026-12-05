import AVFoundation

@MainActor
final class HearThemEngine {
    static let maxBacklog = 3
    static let maxAge: TimeInterval = 12

    private struct Item { let id: Int; let text: String; let language: String; let queued: Date }

    private let synth = AVSpeechSynthesizer()
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var attached = false
    private var queue: [Item] = []
    private var spoken = Set<Int>()
    private var running = false
    var onSpoke: ((_ text: String, _ language: String, _ seconds: Double) -> Void)?
    var rate: Float = AVSpeechUtteranceDefaultSpeechRate
    var userTalking: (() -> Bool)?
    /// Told when their translation starts and stops playing, to quiet the original voice.
    var onPlaying: ((Bool) -> Void)?

    /// How long the unfinished tail of a piece waits for the next piece before it is spoken alone.
    static let fragmentHold: TimeInterval = 6
    /// Translates a rebuilt source text; set by the app.
    var retranslate: ((String) async -> String?)?
    private var carry: (source: String, language: String, since: Date)?
    private var carryTask: Task<Void, Never>?
    private var chain: Task<Void, Never>?

    /// The recognizer cuts a little late, so a piece is often "whole sentences + the first words of
    /// the next one" ("…についてご" then "報告します。…"). Whole sentences are spoken at once; the
    /// unfinished tail is carried into the next piece and translated with it.
    func say(segment id: Int, source: String? = nil, sourceLanguage: String = "", text: String, language: String) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, !spoken.contains(id) else { return }
        spoken.insert(id)
        if spoken.count > 400, let oldest = spoken.min() { spoken.remove(oldest) }
        let src = source?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard Self.worthSaying(src, sourceLanguage: sourceLanguage) else {
            debugLog("hear them: skipped a filler or noise line")
            return
        }
        guard !src.isEmpty, retranslate != nil else { enqueue(clean, language); return }
        carryTask?.cancel()
        let previous = carry
        carry = nil
        let full = previous.map { Self.dropFalseEnd($0.source) + Self.joiner($0.source) + src } ?? src
        let (head, tail) = Self.splitAtLastSentenceEnd(full)
        let since = previous?.since ?? Date()
        if !head.isEmpty {
            let ready = previous == nil && tail.isEmpty ? clean : nil
            serially { [weak self] in
                var out = ready
                if out == nil { out = await self?.retranslate?(head) }
                if let out { self?.enqueue(out, language, queued: since) }
            }
        }
        if !tail.isEmpty {
            let tailSince = head.isEmpty ? since : Date()
            carry = (tail, language, tailSince)
            carryTask = Task { [weak self] in
                try? await Task.sleep(nanoseconds: UInt64(Self.fragmentHold * 1_000_000_000))
                guard !Task.isCancelled, let self, let c = self.carry, c.since == tailSince else { return }
                self.carry = nil
                self.serially { [weak self] in
                    if let out = await self?.retranslate?(c.source) { self?.enqueue(out, c.language, queued: c.since) }
                }
            }
        }
    }

    func stop() {
        queue.removeAll()
        carry = nil
        carryTask?.cancel()
        player.stop()
    }

    private func serially(_ work: @escaping @MainActor () async -> Void) {
        let previous = chain
        chain = Task { @MainActor in
            await previous?.value
            await work()
        }
    }

    nonisolated static let realEnders = Set<Character>("すたかねよいだうくぐつぬぶむるんわさぞなょゃ」』）")

    nonisolated static let fillers: Set<String> = ["うん", "うーん", "ううん", "えー", "えっと", "ええと", "あの", "あのー", "まあ", "あ", "え", "ん"]

    /// Fillers ("うん" became "Luck") and noise the recognizer forced into the wrong language ("Spe",
    /// "Inte canterou" while listening for Japanese) are shown as subtitles but not read aloud.
    nonisolated static func worthSaying(_ source: String, sourceLanguage: String) -> Bool {
        let core = source.filter { !"。、！？.,!?…ー〜 「」".contains($0) }
        guard !core.isEmpty else { return source.isEmpty }
        if fillers.contains(source.filter { !"。、！？.,!?… ".contains($0) }) { return false }
        if sourceLanguage.hasPrefix("ja") {
            let japanese = core.unicodeScalars.contains { (0x3040...0x30FF).contains($0.value) || (0x4E00...0x9FFF).contains($0.value) }
            if !japanese { return false }
        }
        return core.count >= 2 || core.unicodeScalars.contains { (0x4E00...0x9FFF).contains($0.value) }
    }

    nonisolated static func dropFalseEnd(_ text: String) -> String {
        let chars = Array(text)
        guard chars.count >= 2, chars.last == "。", !realEnders.contains(chars[chars.count - 2]) else { return text }
        return String(chars.dropLast())
    }

    nonisolated static func splitAtLastSentenceEnd(_ text: String) -> (head: String, tail: String) {
        let chars = Array(text)
        var cut: Int?
        for i in chars.indices {
            let c = chars[i]
            if "。！？".contains(c) {
                // The recognizer adds "。" where it was cut ("ご質問は。", "店舗向け。"): count it only
                // after an ending a spoken Japanese sentence really has (です, ました, か, ね, い…).
                if c == "。", i > 0, !Self.realEnders.contains(chars[i - 1]) { continue }
                cut = i + 1
                continue
            }
            if ".?!".contains(c), i + 1 == chars.count || chars[i + 1] == " " { cut = i + 1 }
        }
        guard let cut else { return ("", text) }
        let head = String(chars[..<cut]).trimmingCharacters(in: .whitespaces)
        let tail = String(chars[cut...]).trimmingCharacters(in: .whitespaces)
        return (head, tail)
    }

    private func enqueue(_ text: String, _ language: String, queued: Date = Date()) {
        queue.append(Item(id: 0, text: text, language: language, queued: queued))
        while queue.count > Self.maxBacklog { queue.removeFirst() }
        pump()
    }

    nonisolated static func endsSentence(_ text: String) -> Bool {
        guard let last = text.trimmingCharacters(in: .whitespacesAndNewlines).last else { return true }
        return "。！？.!?…」』".contains(last)
    }

    nonisolated static func joiner(_ text: String) -> String {
        text.unicodeScalars.contains { (0x3040...0x30FF).contains($0.value) || (0x4E00...0x9FFF).contains($0.value) } ? "" : " "
    }

    private func pump() {
        guard !running else { return }
        running = true
        Task { [weak self] in
            while let self {
                let waitStarted = Date()
                // Hold their voice while the user is talking, so the two never overlap.
                while self.userTalking?() == true, Date().timeIntervalSince(waitStarted) < Self.maxAge {
                    try? await Task.sleep(nanoseconds: 100_000_000)
                }
                guard let item = self.next() else { break }
                await self.play(item)
            }
            self?.running = false
        }
    }

    private func next() -> Item? {
        while let item = queue.first {
            queue.removeFirst()
            if Date().timeIntervalSince(item.queued) <= Self.maxAge { return item }
        }
        return nil
    }

    private func play(_ item: Item) async {
        let u = AVSpeechUtterance(string: item.text)
        u.voice = Self.voice(for: item.language)
        // Speed up as lines pile up (up to 1.4x), so the voice catches up instead of falling behind.
        u.rate = min(AVSpeechUtteranceMaximumSpeechRate, rate * min(1.4, 1 + 0.15 * Float(queue.count)))
        let buffers = await SpeechWriter.write(u, with: synth)
        guard let first = buffers.first else { return }
        if !attached {
            engine.attach(player)
            attached = true
        }
        engine.disconnectNodeOutput(player)
        engine.connect(player, to: engine.mainMixerNode, format: first.format)
        do { if !engine.isRunning { try engine.start() } } catch {
            debugLog("hear them: output failed \(error)")
            return
        }
        for b in buffers.dropLast() { player.scheduleBuffer(b, completionCallbackType: .dataConsumed) { _ in } }
        let seconds = buffers.reduce(0) { $0 + Double($1.frameLength) / $1.format.sampleRate }
        onPlaying?(true)
        player.play()
        await player.scheduleBuffer(buffers[buffers.count - 1], completionCallbackType: .dataPlayedBack)
        onPlaying?(false)
        debugLog("hear them: spoke \(item.language) \(String(format: "%.1f", seconds)) s, waited \(String(format: "%.1f", Date().timeIntervalSince(item.queued) - seconds)) s")
        contentLog("HEAR \(item.text)")
        onSpoke?(item.text, item.language, seconds)
    }

    nonisolated static func voice(for code: String) -> AVSpeechSynthesisVoice? {
        let voices = AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix(code) }
        return voices.max(by: { $0.quality.rawValue < $1.quality.rawValue }) ?? AVSpeechSynthesisVoice(language: code)
    }
}
