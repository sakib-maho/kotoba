import sys
import time

import mlx.core as mx
from mlx_audio.tts.utils import load_model

model_id, ref, text = sys.argv[1], sys.argv[2], sys.argv[3]
m = load_model(model_id)


def timed(label, fn):
    t = time.perf_counter()
    out = fn()
    mx.eval(out)
    print(f"{label}: {time.perf_counter() - t:.2f}s")
    return out


audios = [m._load_ref_waveform(ref)]
for _ in range(2):
    ref_latent, ref_mask = timed("encode reference", lambda: m._encode_ref_audios(audios, max_ref_seconds=None))
for steps in (None, 3, 2):
    kw = {} if steps is None else {"num_steps": steps}
    for _ in range(2):
        t = time.perf_counter()
        lat, n = m.generate_latents(text=text, ref_latent=ref_latent, ref_mask=ref_mask, rng_seed=0,
                                    min_seconds=0.5, max_seconds=30.0, **kw)
        mx.eval(lat)
        d = time.perf_counter() - t
    print(f"diffusion steps={steps or 'default'}: {d:.2f}s")
    t = time.perf_counter()
    audio = m.dacvae.decode(mx.transpose(lat, (0, 2, 1)), chunk_size=50)
    mx.eval(audio)
    print(f"  decode: {time.perf_counter() - t:.2f}s, audio {audio.shape[1] / 48000:.2f}s")

lat, n = m.generate_latents(text=text, ref_latent=ref_latent, ref_mask=ref_mask, rng_seed=0,
                            min_seconds=0.5, max_seconds=30.0)
mx.eval(lat)
x = mx.transpose(lat, (0, 2, 1))
print("latent frames:", x.shape[2])
for chunk in (50, 100, 200):
    mx.reset_peak_memory()
    t = time.perf_counter()
    mx.eval(m.dacvae.decode(x, chunk_size=chunk))
    print(f"decode chunk_size={chunk}: {time.perf_counter() - t:.2f}s peak {mx.get_peak_memory() / 1e9:.1f} GB")
t = time.perf_counter()
mx.eval(m.dacvae.decode(x[:, :, :50], chunk_size=50))
print(f"first 50 frames only: {time.perf_counter() - t:.2f}s")
