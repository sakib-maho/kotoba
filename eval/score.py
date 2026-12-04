import argparse
import glob
import json
import os
import re

import mlx.core as mx
import numpy as np
from scipy.io import wavfile
from scipy.signal import resample_poly


def load(path, rate):
    sr, a = wavfile.read(path)
    a = a.astype(np.float32) / (32768.0 if a.dtype == np.int16 else 1.0)
    if a.ndim > 1:
        a = a.mean(axis=1)
    if sr != rate:
        g = np.gcd(sr, rate)
        a = resample_poly(a, rate // g, sr // g).astype(np.float32)
    return a


def norm(s):
    return re.sub(r"[\s、。，．,.!?！？「」]", "", s)


def cer(ref, hyp):
    r, h = norm(ref), norm(hyp)
    d = list(range(len(h) + 1))
    for i, rc in enumerate(r, 1):
        prev, d[0] = d[0], i
        for j, hc in enumerate(h, 1):
            prev, d[j] = d[j], min(d[j] + 1, d[j - 1] + 1, prev + (rc != hc))
    return d[len(h)] / max(len(r), 1)


def cosine(a, b):
    a, b = np.array(a).reshape(-1), np.array(b).reshape(-1)
    return float(a @ b / (np.linalg.norm(a) * np.linalg.norm(b)))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dir", required=True)
    ap.add_argument("--ref", required=True)
    ap.add_argument("--asr", required=True)
    ap.add_argument("--encoder", default="mlx-community/Qwen3-TTS-12Hz-0.6B-Base-bf16")
    a = ap.parse_args()
    import subprocess
    from mlx_audio.tts.utils import load_model as load_tts

    enc = load_tts(a.encoder)
    ref_emb = enc.extract_speaker_embedding(mx.array(load(a.ref, 24000)))
    result = json.load(open(os.path.join(a.dir, "result.json")))
    for row in result["rows"]:
        path = os.path.join(a.dir, row["file"])
        emb = enc.extract_speaker_embedding(mx.array(load(path, 24000)))
        row["speaker_sim"] = round(cosine(ref_emb, emb), 3)
        out = subprocess.run([a.asr, path, "ja-JP"], capture_output=True, text=True).stdout
        text = out.split("=>", 1)[1].strip() if "=>" in out else ""
        row["asr"] = text
        row["cer"] = round(cer(row["text"], text), 3)
    json.dump(result, open(os.path.join(a.dir, "scored.json"), "w"), ensure_ascii=False, indent=1)
    for r in result["rows"]:
        print(r["file"], "sim", r["speaker_sim"], "cer", r["cer"], r["asr"])


main()
