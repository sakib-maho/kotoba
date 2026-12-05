# Local voice cloning research (Apple silicon)

Goal: speak Japanese in the user's own voice, locally, for free. Measured on a MacBook Pro M3 with 24 GB, macOS 27.2, mlx-audio 0.6.9, with a synthetic English reference (macOS "Samantha", 5 s) and three Japanese test sentences. No real voice recording was used or uploaded.

## Results

| Model | Cross-lingual cloning to Japanese | Speed (compute s per audio s) | MLX peak memory | Speaker similarity* | Japanese ASR error (CER)** |
|---|---|---|---|---|---|
| Qwen3-TTS 0.6B Base (bf16, Apache-2.0) | yes | 0.84 to 0.87 warm, 2.5 cold | 5.6 to 6.0 GB | 0.982 to 0.985 | 0.0 to 0.18 |
| Irodori-TTS v4.1 Small (8-bit, Japanese only), 40 steps | yes | 1.21 to 1.74 | 4.3 GB | 0.976 to 0.979 | 0.0 to 0.06 |
| Irodori-TTS v4.1 Small (8-bit), 10 steps, alternating guidance | yes | 0.55 to 0.69 | 4.3 GB | 0.966 to 0.970 | 0.0 to 0.06 |
| **Irodori-TTS v4.1 Small MF (fp16, MeanFlow, 4 steps)** | yes | **0.45 to 0.54** | 4.9 GB | 0.974 to 0.978 | 0.0 to 0.06 |

\* Cosine of the Qwen3-TTS speaker encoder embedding against the reference. Weak metric: a different voice scored 0.939 (male English) to 0.954 (female Japanese), so the useful range is narrow. Use a dedicated verification model for real decisions.

\** Apple's on-device ja-JP recognizer on the output, against the intended text. Differences like 三時 vs 3時 count as errors, which inflates both numbers. One Qwen3 output was misheard as "民主の会議" for "明日の会議" (a pronunciation fault), so Irodori sounded more accurate on these three lines.

## Making Irodori faster

- The MeanFlow checkpoint (`Irodori-TTS-v4.1-Small-MF-fp16`) is the best choice: about 2.5 to 3 times faster than the 40-step model (1.7 to 2.0 s to speak 3.8 s of audio) with the same recognition errors and almost the same similarity. It needs no extra arguments.
- Cutting the standard model to 10 steps is as fast but loses about 0.01 similarity.
- Per-stage time for one 3.8 s sentence (MF, warm): reference encoding 0.22 s, diffusion 0.65 s at 4 steps (0.53 s at 2), decoding 0.84 s. Decoding at a larger chunk size (200) takes 0.66 s but uses 6.2 GB instead of 4.9 GB.
- Next savings: encode the reference once and reuse it (about 0.2 s per sentence), and decode with a larger chunk. Together that should take a sentence to about 1.4 s. Chunked streaming does not help much because decode has a fixed cost of about 0.7 s even for 50 frames. Measured with `eval/irodori_profile.py`.

## Takeaways

- Both run fully local with no cost. Qwen3-TTS needs about 3 s to speak a 3.5 s sentence; Irodori MF needs about 1.7 s to 2 s. Total delay for "they speak Japanese, you hear English" is not affected (that uses macOS voices); it matters for "you speak English, they hear Japanese in your voice", where it would add about 3 s on top of the roughly 1 s for recognition and translation.
- Streaming output (start playing before the sentence is finished) is the main lever for latency and is untested.
- Not yet tested: OmniVoice, Chatterbox multilingual, CosyVoice 3, and any model with the user's real voice.
- Qwen3-TTS 0.6B first load downloads about 2 GB; Irodori's first load took about 10 minutes, mostly download.

## Reproduce

```bash
python3.13 -m venv venv && venv/bin/pip install mlx-audio
venv/bin/python eval/tts_bench.py --model mlx-community/Qwen3-TTS-12Hz-0.6B-Base-bf16 \
  --ref ref.wav --ref-text "<what ref.wav says>" --texts ja.txt --out out --language ja
swiftc -O tools/transcribe.swift -o transcribe
venv/bin/python eval/score.py --dir out --ref ref.wav --asr ./transcribe
```

## Plugging a local voice into Kotoba (findings, not built yet)

- `mlx_audio.server` serves an OpenAI-style `POST /v1/audio/speech` and accepts `ref_audio` (a file path on the server) and `ref_text` for cloning. Kotoba and the server run on the same Mac, so the path of Kotoba's saved recording (`voice/reference.wav` under Application Support) can be passed directly.
- Kotoba only sends a voice reference to providers marked `clones` (today only Ling), and for other providers it sends just `voice`. A local provider needs a small change: mark it as cloning when its address is on this Mac, and send `ref_audio` and `ref_text` instead of `references`.
- Sample rates differ: Kotoba plays streamed speech as 24 kHz mono, while Irodori produces 48 kHz. Either the server resamples, or Kotoba reads the rate from a WAV header instead of assuming raw 24 kHz PCM.
- The server reloads nothing between requests once the model is loaded, but it re-encodes the reference every time (about 0.2 s with Irodori MF). Caching it needs a small server-side wrapper.
- Your own 10 to 30 s recording is needed for a real test; it stays on this Mac.

## Recognition and translation on the first real call (2026-12-05)

Measured on 25 of the other side's lines from a 12-minute Google Meet call (M3, 24 GB), scored by hand on the 10 lines with real content.

| Recognizer | Time per line | Correct | Notes |
|---|---|---|---|
| Apple SpeechAnalyzer (current) | about 0.3 s, streaming | 7/10 | missed 外資, 出張, ディノ |
| Qwen3-ASR 0.6B | 0.27 s | 5/10 | heard 綺麗 as 嫌い |
| Qwen3-ASR 1.7B | 1.32 s | 7/10 | best on mixed Japanese and English |
| SenseVoice Small | 0.06 s | 7.5/10 | weaker on loanwords |
| Whisper large-v3 turbo | 2.10 s | 8/10 | invents text in silence ("ご視聴ありがとうございました") |

No recognizer is clearly better than Apple, and only Apple streams partial text, so Apple stays.

| Translator (56 lines, with the last 4 lines as context) | Time per line | Notes |
|---|---|---|
| Apple Translation (current) | about 0.1 s | literal; "9 to 10 million yen" became 9千円 |
| Qwen3-4B Instruct (4-bit) | 0.86 s median | numbers wrong (90万円), flipped "your wife" to "my wife" |
| Qwen3-8B (4-bit) | 1.48 s median offline | best: numbers right (900万円から1000万円), natural phrasing |

Inside Kotoba during a live meeting, Qwen3-8B took 4 to 11 s per line (about 13 tokens/s on a base M3, sharing the GPU with recognition, speech and live notes), so it is too slow for live use on this Mac. It remains a good candidate for re-translating the record after a meeting. Scripts: `eval/asr_bakeoff.py`, `eval/mt_bakeoff.py`.
