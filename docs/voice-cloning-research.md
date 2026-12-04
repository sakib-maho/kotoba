# Local voice cloning research (Apple silicon)

Goal: speak Japanese in the user's own voice, locally, for free. Measured on a MacBook Pro M3 with 24 GB, macOS 27.2, mlx-audio 0.6.9, with a synthetic English reference (macOS "Samantha", 5 s) and three Japanese test sentences. No real voice recording was used or uploaded.

## Results

| Model | Cross-lingual cloning to Japanese | Speed (compute s per audio s) | MLX peak memory | Speaker similarity* | Japanese ASR error (CER)** |
|---|---|---|---|---|---|
| Qwen3-TTS 0.6B Base (bf16, Apache-2.0) | yes | 0.84 to 0.87 warm, 2.5 cold | 5.6 to 6.0 GB | 0.982 to 0.985 | 0.0 to 0.18 |
| Irodori-TTS v4.1 Small (8-bit, Japanese only) | yes | 1.21 to 1.74 | 4.3 GB | 0.976 to 0.979 | 0.0 to 0.06 |

\* Cosine of the Qwen3-TTS speaker encoder embedding against the reference. Weak metric: a different voice scored 0.939 (male English) to 0.954 (female Japanese), so the useful range is narrow. Use a dedicated verification model for real decisions.

\** Apple's on-device ja-JP recognizer on the output, against the intended text. Differences like 三時 vs 3時 count as errors, which inflates both numbers. One Qwen3 output was misheard as "民主の会議" for "明日の会議" (a pronunciation fault), so Irodori sounded more accurate on these three lines.

## Takeaways

- Both run fully local with no cost, but neither is fast enough to add nothing: even the faster one needs about 3 s to speak a 3.5 s sentence without streaming. Total delay for "they speak Japanese, you hear English" is not affected (that uses macOS voices); it matters for "you speak English, they hear Japanese in your voice", where it would add about 3 s on top of the roughly 1 s for recognition and translation.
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
