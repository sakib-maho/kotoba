import SwiftUI

extension AppModel {
    var interpreterOn: Bool { running && settings.speakEnabled && settings.hearThem }

    func setInterpreter(_ on: Bool) {
        if on {
            settings.hearThem = true
            settings.speakHandsFree = true
            settings.recordAudio = true
            if !settings.speakEnabled { enableSpeaking(true) }
            if !running { setRunning(true) }
        } else {
            if running { setRunning(false) }
            if settings.speakEnabled { enableSpeaking(false) }
            settings.hearThem = false
            settings.speakHandsFree = false
            hearThemEngine.stop()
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
                Text("请戴耳机，避免回声").font(.system(size: 11)).foregroundStyle(Palette.tertiary)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Palette.ground))
    }
}
