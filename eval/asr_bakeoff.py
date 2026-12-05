import argparse
import json
import os
import time

import numpy as np
from scipy.io import wavfile


def segments(session, rate, audio):
    them = [l for l in json.load(open(session))["lines"] if l["speaker"] == "them"]
    out = []
    for i, l in enumerate(them):
        start = max(0.0, l["t"] - 0.5)
        end = them[i + 1]["t"] if i + 1 < len(them) else start + 10
        end = min(end, start + 12, len(audio) / rate)
        if end - start >= 0.5:
            out.append((l, audio[int(start * rate):int(end * rate)]))
    return out


def transcribe(model, path, language):
    for kwargs in ({"language": language}, {}):
        try:
            r = model.generate(path, **kwargs)
            return (getattr(r, "text", None) or str(r)).strip()
        except TypeError:
            continue
    return ""


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--session", required=True)
    ap.add_argument("--wav", required=True)
    ap.add_argument("--models", nargs="+", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--language", default="ja")
    a = ap.parse_args()
    from mlx_audio.stt.utils import load_model

    rate, audio = wavfile.read(a.wav)
    segs = segments(a.session, rate, audio)
    os.makedirs(a.out, exist_ok=True)
    clips = []
    for i, (_, clip) in enumerate(segs):
        p = os.path.join(a.out, f"seg{i:02d}.wav")
        wavfile.write(p, rate, clip)
        clips.append(p)
    rows = [{"i": i, "apple": l["src"]} for i, (l, _) in enumerate(segs)]
    for m in a.models:
        model = load_model(m)
        transcribe(model, clips[0], a.language)
        total = 0.0
        for row, p in zip(rows, clips):
            t = time.perf_counter()
            row[m] = transcribe(model, p, a.language)
            total += time.perf_counter() - t
        print(f"{m}: {total / len(clips):.2f}s per line", flush=True)
        del model
    json.dump(rows, open(os.path.join(a.out, "asr.json"), "w"), ensure_ascii=False, indent=1)


main()
