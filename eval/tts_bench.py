import argparse
import json
import os
import resource
import time

import mlx.core as mx
import numpy as np
from scipy.io import wavfile


def run(model_id, ref_wav, ref_text, texts, out_dir, language, extra):
    from mlx_audio.tts.utils import load_model

    os.makedirs(out_dir, exist_ok=True)
    t0 = time.time()
    model = load_model(model_id)
    load_s = time.time() - t0
    rows = []
    for i, text in enumerate(texts + texts[:1]):
        mx.reset_peak_memory()
        kwargs = dict(text=text, ref_audio=ref_wav)
        if ref_text:
            kwargs["ref_text"] = ref_text
        if language:
            kwargs["language"] = language
        kwargs.update(extra)
        start = time.time()
        first = None
        chunks = []
        for r in model.generate(**kwargs):
            if first is None:
                first = time.time() - start
            chunks.append(np.array(r.audio, dtype=np.float32).reshape(-1))
            rate = r.sample_rate
        wall = time.time() - start
        audio = np.concatenate(chunks) if chunks else np.zeros(1, dtype=np.float32)
        seconds = len(audio) / rate
        name = f"{i:02d}.wav"
        wavfile.write(os.path.join(out_dir, name), rate, (np.clip(audio, -1, 1) * 32767).astype(np.int16))
        rows.append({"file": name, "warmup": i == len(texts), "text": text, "wall_s": round(wall, 2),
                     "first_chunk_s": round(first or wall, 2), "audio_s": round(seconds, 2),
                     "rtf": round(wall / seconds, 2) if seconds else None,
                     "mlx_peak_gb": round(mx.get_peak_memory() / 1e9, 2)})
    summary = {"model": model_id, "load_s": round(load_s, 1),
               "process_peak_rss_gb": round(resource.getrusage(resource.RUSAGE_SELF).ru_maxrss / 1e9, 2),
               "rows": rows}
    json.dump(summary, open(os.path.join(out_dir, "result.json"), "w"), ensure_ascii=False, indent=1)
    return summary


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", required=True)
    ap.add_argument("--ref", required=True)
    ap.add_argument("--ref-text", default="")
    ap.add_argument("--texts", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--language", default="")
    ap.add_argument("--extra", default="{}")
    a = ap.parse_args()
    texts = [t.strip() for t in open(a.texts, encoding="utf-8") if t.strip()]
    s = run(a.model, a.ref, a.ref_text, texts, a.out, a.language, json.loads(a.extra))
    print(json.dumps(s, ensure_ascii=False, indent=1))
