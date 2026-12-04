# Kotoba

Live two-way voice translation for meetings on your Mac, built for Japanese and English. Kotoba listens to what the other side says and shows translated subtitles, reads the translation aloud in your earphones, and speaks what you say in their language into Google Meet, Zoom and other call apps.

Everything works on-device by default: speech recognition and translation use Apple's frameworks, and the voices are macOS voices. No account, no key and no recurring cost are needed.

Kotoba is a fork of [Cicada](https://github.com/wquguru/cicada) (Apache-2.0). See [NOTICE](NOTICE).

## What it does

- **Interpreter mode:** one switch in the menu bar. It listens to the call, reads the other side's translation aloud in your earphones, translates what you say into their language (hands-free, no key to hold), and records the meeting on your Mac.
- **Subtitles:** system audio is captured with a Core Audio process tap; recognition and translation run on-device on Apple silicon.
- **Hear them:** each translated sentence is read aloud on your normal output. Sentences the recognizer cut in half are joined before they are spoken, and their voice waits while you are talking.
- **Speak to them:** your translated voice goes out through the BlackHole 2ch virtual microphone. Hold right `⌥`, or use hands-free (Interpreter mode turns it on).
- **Records:** each meeting is kept as a bilingual transcript with audio.

Measured on an M3 MacBook Pro with on-device translation: their Japanese becomes English audio about 1 s after each piece of speech is recognized (2 to 3 s after a short sentence ends); your English reaches the call in Japanese about 1 s after you stop.

## Use it in Google Meet or Zoom

One-time setup:

1. Install [BlackHole 2ch](https://existential.audio/blackhole/) (or let Kotoba install it from the menu bar panel).
2. Download the Japanese and English packs in System Settings › General › Language & Region › Translation Languages.
3. Open Kotoba and allow System Audio Recording and Microphone when macOS asks.
4. In Meet, set the microphone to **Default** (in Zoom, **Same as System**). Kotoba switches the Mac's default microphone to BlackHole while Interpreter mode is on, so the call follows it.

Each meeting:

1. Put on earphones, so their translated voice does not leak into the call.
2. Click the Kotoba icon in the menu bar and turn on **Interpreter mode**.
3. Turn it off when the meeting ends. Your microphone goes back to normal (also after a crash, the next time Kotoba opens).

## Install

Download the latest `Kotoba-<version>-macOS-AppleSilicon.dmg` from [Releases](https://github.com/sakib-maho/kotoba/releases). Releases are ad-hoc signed, not notarized, so macOS blocks the first open. To allow it, open System Settings › Privacy & Security and click **Open Anyway** next to the Kotoba message, or build from source instead.

## Requirements

- Apple silicon Mac, macOS 14.4 or newer (macOS 26 or newer for on-device translation).
- Xcode Command Line Tools to build from source.

## Build

```bash
scripts/test.sh
scripts/build.sh && open build/Kotoba.app
```

The dev build uses its own bundle id (`io.github.sakib-maho.kotoba.dev`) and keeps its data in a separate `Kotoba Dev` folder. It is ad-hoc signed and opens without a Gatekeeper override because it is built on your Mac.

## Privacy

- Audio, transcripts and recordings stay on your Mac, in `~/Library/Application Support/Kotoba/Sessions/` (`Kotoba Dev` for dev builds). Turn recording off in Settings.
- Translation runs on the Mac first. Only if on-device translation is unavailable does Kotoba send short pieces of transcript text to Google Translate (`translate.googleapis.com`).
- Nothing goes to an AI service unless you add a key in Settings.
- Kotoba checks GitHub releases once a day for updates. There is no analytics or telemetry.
- Recording other people may need their consent where you live: tell the other side before you record.

## Roadmap

- Start Interpreter mode automatically when a call begins, and warn when the call app is not using BlackHole.
- Local voice cloning, so the translated speech keeps your own voice (research and benchmarks in [docs/voice-cloning-research.md](docs/voice-cloning-research.md)).
- A full evaluation harness for latency, translation quality and speaker similarity (first scripts in `eval/`).
- A setting to turn off the Google fallback entirely.

## License

Apache License 2.0, see [LICENSE](LICENSE) and [NOTICE](NOTICE).
