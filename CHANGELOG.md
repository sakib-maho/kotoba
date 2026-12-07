# Changelog

## 0.3.1

- Opening Kotoba no longer pops up the meetings window; it lives in the menu bar and, while listening, shows only the subtitle bar.

## 0.3.0

- New: while their translation is read aloud, their original voice is muted, so you hear one voice at a time.
- New: in Interpreter mode the other side hears your own voice quietly under the translation, so there is no dead air.
- New: Kotoba learns the names and jargon your meetings keep using and gives them to the recognizer, so the same word is heard the same way next time. Terms stay on your Mac.
- Japanese lines that stop on a particle wait a little longer for the verb, so a short pause no longer cuts a phrase in half.
- Fillers and noise are shown as subtitles but not read aloud; large numbers are translated as "million" or "billion".
- Their voice speeds up when sentences pile up, and a line no longer waits for you unless you are talking.
- The menu bar popup is simpler: Interpreter mode first, everything else under "More settings".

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
