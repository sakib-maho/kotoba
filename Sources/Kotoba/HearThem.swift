import AVFoundation

@MainActor
final class HearThemEngine {
    static let maxBacklog = 3
    static let maxAge: TimeInterval = 8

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

    func say(segment id: Int, text: String, language: String) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, !spoken.contains(id) else { return }
        spoken.insert(id)
        if spoken.count > 400, let oldest = spoken.min() { spoken.remove(oldest) }
        queue.append(Item(id: id, text: clean, language: language, queued: Date()))
        while queue.count > Self.maxBacklog { queue.removeFirst() }
        pump()
    }

    func stop() {
        queue.removeAll()
        player.stop()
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
        u.rate = rate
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
        player.play()
        await player.scheduleBuffer(buffers[buffers.count - 1], completionCallbackType: .dataPlayedBack)
        debugLog("hear them: spoke \(item.language) \(String(format: "%.1f", seconds)) s, waited \(String(format: "%.1f", Date().timeIntervalSince(item.queued) - seconds)) s")
        onSpoke?(item.text, item.language, seconds)
    }

    nonisolated static func voice(for code: String) -> AVSpeechSynthesisVoice? {
        let voices = AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix(code) }
        return voices.max(by: { $0.quality.rawValue < $1.quality.rawValue }) ?? AVSpeechSynthesisVoice(language: code)
    }
}
