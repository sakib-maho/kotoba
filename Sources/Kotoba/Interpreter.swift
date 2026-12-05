import SwiftUI

extension AppModel {
    var interpreterOn: Bool { running && settings.speakEnabled && settings.hearThem }

    func setInterpreter(_ on: Bool) {
        let saved = UserDefaults.standard
        if on {
            let mine = settings.speakFromLang.code
            if !interpreterOn {
                saved.set(sourceSelection, forKey: "interpreterSavedSource")
                saved.set(settings.target, forKey: "interpreterSavedTarget")
                saved.set(settings.displayMode, forKey: "interpreterSavedDisplay")
            }
            // Subtitles first: the translation shows in about a second, the voice follows.
            setDisplayMode("bar")
            // A two-person call has a known pair: hear the other language, translate into yours.
            // Auto-detect mistakes short Japanese for English, so it is not used here.
            sourceSelection = mine.hasPrefix("ja") ? "en-US" : "ja-JP"
            if targetLanguages.contains(where: { $0.code == mine }) { settings.target = mine }
            settings.hearThem = true
            settings.speakHandsFree = true
            settings.recordAudio = true
            if !settings.speakEnabled { enableSpeaking(true) }
            if !running { setRunning(true) }
            if speak.passthrough == nil, let mic = speak.outputDevice() { speak.passthrough = VoicePassthrough(device: mic) }
            debugLog("interpreter: passthrough \(speak.passthrough == nil ? "none" : "ready") to \(speak.outputDevice()?.name ?? "-")")
        } else {
            if running {
                setRunning(false)
                // "Continue recording" in the end-meeting question keeps the whole mode on.
                if running { objectWillChange.send(); return }
            }
            if settings.speakEnabled { enableSpeaking(false) }
            settings.hearThem = false
            settings.speakHandsFree = false
            if let source = saved.string(forKey: "interpreterSavedSource") { sourceSelection = source }
            if let target = saved.string(forKey: "interpreterSavedTarget") { settings.target = target }
            if let display = saved.string(forKey: "interpreterSavedDisplay") { setDisplayMode(display) }
            hearThemEngine.stop()
            listen.muteOriginal(false)
            speak.passthrough?.stop()
            speak.passthrough = nil
        }
        objectWillChange.send()
    }
}

struct InterpreterCard: View {
    @ObservedObject var model: AppModel
    @ObservedObject var settings: AppSettings

    private var status: String {
        model.interpreterOn ? L("在听 · 念译文 · 自动翻译你说的话 · 本机录音") : L("一键：听对方、念译文、自动翻译你说的话")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("口译模式").font(.system(size: 14, weight: .semibold)).foregroundStyle(Palette.ink)
                    Text(status).font(.system(size: 12)).foregroundStyle(Palette.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Toggle("口译模式", isOn: Binding(get: { model.interpreterOn }, set: { model.setInterpreter($0) }))
                    .toggleStyle(.switch).labelsHidden().tint(Palette.accent)
            }
            if model.interpreterOn {
                let speakers = AudioDevices.defaultOutput.map { !$0.isVirtualMic && $0.name.localizedCaseInsensitiveContains("speaker") } ?? false
                Text("请戴耳机，避免回声").font(.system(size: 11, weight: speakers ? .semibold : .regular))
                    .foregroundStyle(speakers ? Palette.accentInk : Palette.tertiary)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Palette.ground))
    }
}
