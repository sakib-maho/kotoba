# Changelog

## 0.2.0

- New: Interpreter mode, one switch in the menu bar that turns on listening, their translation read aloud, hands-free talking and local recording.
- New: Interpreter mode hears Japanese and translates into your language, instead of guessing the language.
- Translation runs on the Mac first (Apple on-device); Google is only a fallback.
- Their translated voice no longer speaks sentences the recognizer cut in half, and waits while you are talking.
- After a crash or force-quit, opening Kotoba puts your microphone back instead of leaving it on BlackHole.
- Kotoba keeps its data in its own folder (`~/Library/Application Support/Kotoba`).
- Voice cloning benchmark and scoring scripts (`eval/`), with results in `docs/voice-cloning-research.md`.

## 0.1.0

- Forked from Cicada 1.11.0 and renamed to Kotoba, Mac app only.
- New: read the other side's translation aloud in your earphones.
- New logo.

The history before the fork is in [docs/UPSTREAM-CHANGELOG.md](docs/UPSTREAM-CHANGELOG.md).
