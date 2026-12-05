import AVFoundation
import AudioToolbox

/// Sends the user's own voice quietly into the call (the virtual mic) under the translation, so the
/// other side hears them start talking at once instead of silence until the translation is ready.
final class VoicePassthrough: @unchecked Sendable {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let lock = NSLock()
    private var format: AVAudioFormat?
    private let deviceID: AudioObjectID
    let level: Float

    init(device: OutputDevice, level: Float = 0.15) {
        deviceID = device.id
        self.level = level
        engine.attach(player)
    }

    func push(_ buf: AVAudioPCMBuffer) {
        guard buf.frameLength > 0, let copy = Self.copy(buf) else { debugLog("voice passthrough: bad buffer \(buf.format)"); return }
        lock.withLock {
            if format != copy.format {
                player.stop()
                engine.stop()
                if let unit = engine.outputNode.audioUnit {
                    var id = deviceID
                    AudioUnitSetProperty(unit, kAudioOutputUnitProperty_CurrentDevice, kAudioUnitScope_Global, 0,
                                         &id, UInt32(MemoryLayout<AudioObjectID>.size))
                }
                engine.disconnectNodeOutput(player)
                engine.connect(player, to: engine.mainMixerNode, format: copy.format)
                player.volume = level
                format = copy.format
                do { try engine.start() } catch { debugLog("voice passthrough: start failed \(error)"); format = nil; return }
                debugLog("voice passthrough: on at \(Int(copy.format.sampleRate)) Hz, level \(level)")
            }
            player.scheduleBuffer(copy, completionHandler: nil)
            if !player.isPlaying { player.play() }
        }
    }

    func stop() {
        lock.withLock {
            player.stop()
            engine.stop()
            format = nil
        }
    }

    private static func copy(_ buf: AVAudioPCMBuffer) -> AVAudioPCMBuffer? {
        guard let out = AVAudioPCMBuffer(pcmFormat: buf.format, frameCapacity: buf.frameLength),
              let src = buf.floatChannelData, let dst = out.floatChannelData else { return nil }
        out.frameLength = buf.frameLength
        for c in 0..<Int(buf.format.channelCount) {
            dst[c].update(from: src[c], count: Int(buf.frameLength))
        }
        return out
    }
}
