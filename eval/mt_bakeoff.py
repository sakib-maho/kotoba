import argparse
import json
import time

NAMES = {"ja": "Japanese", "en": "English"}


def prompt(tok, history, line):
    src, dst = NAMES[line["srcLang"]], NAMES[line["dstLang"]]
    context = "\n".join(f"{h['speaker']}: {h['src']}" for h in history[-4:])
    system = (f"You are a live meeting interpreter. Translate the last line from {src} into natural {dst}. "
              "Earlier lines are context only. Keep numbers, names and money amounts exact. "
              "Output only the translation.")
    user = (f"Context:\n{context}\n\n" if context else "") + f"Translate: {line['src']}"
    msgs = [{"role": "system", "content": system}, {"role": "user", "content": user}]
    try:
        return tok.apply_chat_template(msgs, add_generation_prompt=True, tokenize=False, enable_thinking=False)
    except TypeError:
        return tok.apply_chat_template(msgs, add_generation_prompt=True, tokenize=False)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--session", required=True)
    ap.add_argument("--models", nargs="+", required=True)
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    from mlx_lm import generate, load

    lines = [l for l in json.load(open(a.session))["lines"] if l.get("srcLang") in NAMES and l.get("dstLang") in NAMES]
    rows = [{"speaker": l["speaker"], "src": l["src"], "apple": l.get("dst", "")} for l in lines]
    for m in a.models:
        model, tok = load(m)
        generate(model, tok, prompt(tok, [], lines[0]), max_tokens=8)
        times = []
        for i, (row, line) in enumerate(zip(rows, lines)):
            t = time.perf_counter()
            out = generate(model, tok, prompt(tok, lines[:i], line), max_tokens=200)
            times.append(time.perf_counter() - t)
            row[m] = out.split("</think>")[-1].strip()
        times.sort()
        print(f"{m}: median {times[len(times) // 2]:.2f}s max {times[-1]:.2f}s per line", flush=True)
        del model
    json.dump(rows, open(a.out, "w"), ensure_ascii=False, indent=1)


main()
