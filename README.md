# Kotoba

Live two-way voice translation for meetings on your Mac, built for Japanese and English. Kotoba listens to what the other side says and shows translated subtitles, reads the translation aloud in your earphones, and speaks what you say in their language into Google Meet, Zoom and other call apps.

Everything works on-device by default: speech recognition and translation use Apple's frameworks, and the voices are macOS voices. No account, no key and no recurring cost are needed.

Kotoba is a fork of [Cicada](https://github.com/wquguru/cicada) (Apache-2.0). See [NOTICE](NOTICE).

## What it does

- **Subtitles:** system audio is captured with a Core Audio process tap; recognition and translation are on-device on Apple silicon.
- **Hear them (new):** *Settings › Interpreting › Hear their translation* reads each translated sentence aloud on your normal output. Use earphones so the voice does not leak back into the call.
- **Speak to them:** hold right `⌥` (or turn on Hands-free) and your translated voice goes out through the BlackHole 2ch virtual microphone.
- **Notes and records:** each meeting is kept as a bilingual transcript with audio, stored on your Mac.

## Requirements

- Apple silicon Mac, macOS 14.4 or newer (macOS 26 or newer for on-device translation).
- Xcode Command Line Tools.
- [BlackHole 2ch](https://existential.audio/blackhole/) for speaking into calls.
- For on-device translation, download the Japanese and English packs in System Settings › General › Language & Region › Translation Languages.

## Build

```bash
scripts/test.sh
scripts/build.sh && open build/Kotoba.app
```

The dev build uses its own bundle id (`io.github.sakib-maho.kotoba.dev`), so its settings and permissions are separate from a release build. It is ad-hoc signed and opens without a Gatekeeper override. Releases are not yet signed or notarized.

## Privacy

- Audio and transcripts stay on your Mac unless you add an AI service key in Settings.
- Without a key, Kotoba may send short pieces of transcript text to Google Translate (`translate.googleapis.com`) as a fallback. On macOS 26 and newer with the translation packs installed, Apple's on-device translation is available instead.
- Kotoba checks GitHub releases once a day for updates. There is no analytics or telemetry.

## Roadmap

- Local voice cloning so the translated speech keeps your own voice.
- A repeatable evaluation harness for latency, translation quality and speaker similarity.
- Turn off the Google fallback with a setting.

## License

Apache License 2.0, see [LICENSE](LICENSE) and [NOTICE](NOTICE).
