#!/usr/bin/env python3
"""
THE MAN PIG's voice and body sounds (scripts/manpig_model.gd plays them), from ElevenLabs takes, made dark and
heavy (twice a man's mass), in the PS2 style.

Sources: audio/manpig_src/<slot>_<take>.mp3, takes generated with ElevenLabs Sound Effects (text-to-sound v3,
eleven_text_to_sound_v3, prompt influence 0.5) on the project owner's account (flow "Man Pig enemy SFX"), 4 takes
per slot, 44.1 kHz stereo MP3; the prompts are in audio/manpig_src/prompts.json (and the credits). Only the takes
used are kept (the folder has a .gdignore). Nothing here calls ElevenLabs: the script only processes the files.

Outputs (audio/manpig/manpig_<slot>_<i>: unmastered 48 kHz Ogg renders, then python3 -B audio/ps2.py manpig
masters each into the 16-bit .wav the game loads: storage rate 22050 Hz, 4-bit VAG, Gaussian droop, 32 kHz, the
10-bit / 16 kHz bit-crush). Common chain: mid (L+R)/2, 48 kHz, varispeed down (a sampler-style rate change:
pitch and formants drop together, so the voice is bigger), HP 35 Hz, a dark top (high shelf 3.5 kHz -4, LP 7 kHz),
a low shelf for weight, light tanh saturation on the voice, a natural end (slaughterhouse_el.natural_end: the take
dies away like a sound in a room inside the cap), then the level match.

  rage_scream_0..1  takes c, d, x0.92: a deep human roar that breaks into a shrieking squeal. Each is trimmed so
                    its roar-to-squeal break (the spectral centroid crossing 2.4 kHz, measured) lands 0.867 s after
                    the file starts: the model starts it on rage_scream "scream" (frame 26) and the break lands on
                    "squeal" (frame 52). (Takes a: all squeal, no roar; b: its roar is 0.6 s, too short.) Capped
                    at 2.5 s (it dies away with the clip, 2.47 s after "scream", not over the back-off after it).
  grunt_0..3        takes a-d, x0.86, low shelf 160 Hz +3, cap 2.4 s.
  charge_0..1       takes b, c (the clearest pounding clusters), x0.9, low shelf 120 Hz +4, from the first footfall,
                    cap 3.0 s: the bed under charge_run (faded out by the model when the run ends).
  bite_0..2         takes a, c, d, x0.92, from the first crunch (2 ms pre-roll), low shelf 200 Hz +3, cap 1.0 s.
  pain_0..3         takes a-d, x0.9, from the onset, cap 0.9 s.
  death_0..1        takes a, d, x0.94: a choking, gurgling squeal and the body hitting the wet tiles. Each is
                    placed so that body fall (the strongest broadband onset after 1.8 s in the take, measured) lands
                    at 3.267 s: the model starts it on death frame 0 and the fall lands on "body" (frame 98).
                    A body-fall layer is mixed in on "body" too (body_thud(): synthesised here, a two-stage boom,
                    shoulder then hip, with a wet slap; neither take has a clear thud of its own there).
  swipe_0..2        takes a, c, d, x0.9: placed so the whoosh's peak lands at 0.115 s (the model starts it on
                    whoosh, 3-4 frames before the hit frame).

Levels: the mastered preview's max momentary loudness (ps2fx.mmax) is matched to the zombie references (the
brute's voice is the zombie set) plus an offset (OFFSET: he is louder and bigger); the reference figures are
measured once and kept in audio/manpig_src/levels.json so a re-run matches the same targets.

Usage:  python3 -B audio/manpig_el.py [slots...]      (default: all)
        then: python3 -B audio/ps2.py manpig            (masters the renders into .wav)
        then: python3 -B audio/credits_md.py
"""
import json
import os
import subprocess
import sys
import warnings

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import numpy as np                            # noqa: E402
import ps2fx as fx                            # noqa: E402

SR = fx.SR
SRC_SR = 44100
AUDIO = fx.AUDIO
SRC = os.path.join(AUDIO, "manpig_src")
OUT = os.path.join(AUDIO, "manpig")
BREAK_AT = (52 - 26) / 30.0                    # 0.867 s: scream event -> squeal event
BODY_AT = 98 / 30.0                            # 3.267 s: death frame 0 -> body
WHOOSH_AT = 0.115

# slot -> (takes, varispeed, cap s)
PLAN = {
    "rage_scream": (["c", "d"], 0.92, 2.5),
    "grunt": (["a", "b", "c", "d"], 0.86, 2.4),
    "charge": (["b", "c"], 0.90, 3.0),
    "bite": (["a", "c", "d"], 0.92, 1.0),
    "pain": (["a", "b", "c", "d"], 0.90, 0.9),
    "death": (["a", "d"], 0.94, 4.4),
    "swipe": (["a", "c", "d"], 0.90, 0.8),
}
# slot -> (reference files, offset dB over their mean Mmax)
REFS = {
    "rage_scream": (["zombie/zroar_0", "zombie/zroar_1"], 3.0),
    "grunt": (["zombie/zsnarl_0", "zombie/zsnarl_1", "zombie/zsnarl_2", "zombie/zsnarl_3"], 1.0),
    "charge": (["zombie/zroar_0", "zombie/zroar_1"], -2.0),
    "bite": (["zombie/zsnarl_0", "zombie/zsnarl_1", "zombie/zsnarl_2", "zombie/zsnarl_3"], 2.0),
    "pain": (["zombie/zpain_0", "zombie/zpain_1", "zombie/zpain_2", "zombie/zpain_3"], 1.0),
    "death": (["zombie/zdeath_0", "zombie/zdeath_1", "zombie/zdeath_2"], 3.0),
    "swipe": (["sfx/swipe"], 2.0),
}
PROMPTS = json.load(open(os.path.join(SRC, "prompts.json")))


def load(take):
    b = subprocess.run(["ffmpeg", "-v", "quiet", "-i", os.path.join(SRC, take + ".mp3"), "-f", "f32le", "-ac", "2",
                        "-ar", str(SRC_SR), "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(b, np.float32).reshape(-1, 2).astype(np.float64).mean(1)
    return fx.resample(x, SRC_SR, SR)


def centroid_track(y, win=0.05):
    n = int(win * SR)
    out = []
    for i in range(0, len(y) - n, n // 2):
        seg = y[i:i + n] * np.hanning(n)
        F = np.abs(np.fft.rfft(seg))
        f = np.fft.rfftfreq(n, 1 / SR)
        out.append((i / SR, float((F * f).sum() / (F.sum() + 1e-12)), float(np.sqrt(np.mean(seg ** 2)))))
    return out


def squeal_break(y):
    """The first time after the roar starts that the centroid stays over 2.4 kHz for 0.15 s (loud frames only)."""
    tr = centroid_track(y)
    loud = max(r for _, _, r in tr)
    run = 0
    started = False
    for t, c, r in tr:
        if r < loud * 0.1:
            continue
        if not started and c < 2000:
            started = True
        if started and c > 2400:
            run += 1
            if run >= 6:
                return t - 0.125
        else:
            run = 0
    return 0.8


def body_fall(y):
    """The strongest broadband spectral-flux onset after 1.8 s."""
    from scipy import signal
    f, t, S = signal.spectrogram(y, SR, nperseg=1024, noverlap=512)
    L = np.log10(S + 1e-10)
    fl = np.maximum(0, np.diff(L, axis=1)).sum(0)
    m = t[1:] > 1.8
    i = int(np.argmax(np.where(m, fl, 0)))
    return float(t[i + 1]) - 512 / SR


def body_thud():
    """A heavy body hitting a wet tiled floor (twice a man's mass): a falling-pitch boom for the shoulder, a second
    for the hip 75 ms later, a short wet slap of skin over them. Deterministic (seeded)."""
    rng = np.random.default_rng(98)
    n = int(0.8 * SR)
    t = np.arange(n) / SR

    def boom(f0, t60, d):
        tt = np.clip(t - d, 0.0, None)
        f = f0 * (1.0 + 0.8 * np.exp(-tt / 0.025))
        ph = 2.0 * np.pi * np.cumsum(f) / SR
        return (t >= d) * np.sin(ph) * np.exp(-6.9 * tt / t60)
    low = boom(62.0, 0.35, 0.0) + 0.8 * boom(48.0, 0.45, 0.075)
    nz = rng.standard_normal(n)
    sl = (np.exp(-t / 0.018) + 0.7 * (t >= 0.075) * np.exp(-np.clip(t - 0.075, 0.0, None) / 0.03)) * nz
    sl = fx.highpass(fx.lowpass(sl, SR, 2200.0), SR, 140.0)
    y = low / np.abs(low).max() + 0.55 * sl / (np.abs(sl).max() + 1e-9)
    return fx.fade_in(y / np.abs(y).max(), SR, 1.0)


def add_at(y, z, at, rel_db):
    """Mix z into y from `at` s, its peak rel_db under y's."""
    i = int(round(at * SR))
    out = np.array(fx.pad(y, max(len(y), i + len(z))), float)
    out[i:i + len(z)] += z * fx.undb(rel_db) * np.abs(y).max()
    return out


def onset(y, rel_db=-30.0):
    e, h = env(y)
    i = np.where(e > rel_db)[0]
    return (i[0] * h) / SR if len(i) else 0.0


def env(y, win_ms=5.0):
    w = int(win_ms / 1000 * SR)
    h = SR // 1000
    e = 10 * np.log10(np.convolve(y ** 2, np.ones(w) / w, "same")[::h] + 1e-20)
    return e - e.max(), h


def place(y, src_t, dst_t, n_out=None):
    """Shift y so its time src_t lands at dst_t (silence before, a 3 ms fade-in where the take is cut)."""
    sh = int(round((dst_t - src_t) * SR))
    if sh >= 0:
        y = np.concatenate([np.zeros(sh), y])
    else:
        y = fx.fade_in(y[-sh:], SR, 3.0)
    return y if n_out is None else fx.pad(y, n_out)


def colour(y, slot):
    y = fx.highpass(y, SR, 35.0, order=4)
    y = fx.highshelf(y, SR, 3500.0, -4.0)
    y = fx.lowpass(y, SR, 7000.0, order=2)
    if slot in ("grunt", "rage_scream", "death", "pain"):
        y = fx.lowshelf(y, SR, 160.0, 3.0)
        y = fx.saturate(y, 3.0, mix=0.6)
    elif slot == "charge":
        y = fx.lowshelf(y, SR, 120.0, 4.0)
    elif slot == "bite":
        y = fx.lowshelf(y, SR, 200.0, 3.0)
    elif slot == "swipe":
        y = fx.lowshelf(y, SR, 150.0, 2.0)
    return y


def natural_end(y, cap):
    import slaughterhouse_el as sl
    return sl.natural_end(y, cap)


def ref_level(levels, slot):
    files, off = REFS[slot]
    vals = []
    for rel in files:
        if rel not in levels:
            import soundfile as sf
            p = os.path.join(AUDIO, rel + ".wav")
            x, r = sf.read(p, always_2d=True, dtype="float64")
            levels[rel] = round(float(fx.mmax(x, r)), 3)
        vals.append(levels[rel])
    return float(np.mean(vals)) + off


def match(y, rel, target, iters=6):
    x = np.asarray(y, float)
    best = None
    for _ in range(iters):
        p, r = fx.preview(x, SR, rel)
        v = float(fx.mmax(p, r))
        miss = v - target
        if best is None or abs(miss) < abs(best[1]):
            best = (x, miss, v, fx.peak_db(p))
        if abs(miss) <= 0.2:
            break
        x = fx.gain(x, -miss)
        if fx.peak_db(x) > -0.6:
            x = fx.limit(x, SR, -0.6, release_ms=10.0)
    return best


def build(slot, levels, report, credits):
    takes, vs, cap = PLAN[slot]
    target = ref_level(levels, slot)
    for i, tk in enumerate(takes):
        take = "%s_%s" % (slot, tk)
        y = fx.pitch(load(take), vs)
        info = {"take": take, "varispeed": vs}
        if slot == "rage_scream":
            t0 = onset(y, -30.0)
            br = squeal_break(y)
            y = place(y, br, BREAK_AT)
            info.update(onset=round(t0, 3), squeal_break=round(br, 3), shift=round(BREAK_AT - br, 3))
        elif slot == "death":
            bf = body_fall(y)
            y = place(y, bf, BODY_AT)
            y = add_at(y, body_thud(), BODY_AT, -3.0)
            info.update(body_fall=round(bf, 3), shift=round(BODY_AT - bf, 3), body_layer="body_thud -3 dB")
        elif slot == "swipe":
            e, h = env(y, 10.0)
            pk = int(np.argmax(e)) * h / SR
            y = place(y, pk, WHOOSH_AT)
            info.update(peak=round(pk, 3))
        else:
            t0 = onset(y, -28.0 if slot != "bite" else -24.0)
            y = place(y, t0, 0.002 if slot != "charge" else 0.01)
            info.update(onset=round(t0, 3))
        y = colour(y, slot)
        y = natural_end(y, cap)
        y = fx.gain(y, -1.0 - fx.peak_db(y))
        rel = "manpig/manpig_%s_%d.ogg" % (slot, i)
        y, miss, v, pk = match(y, rel, target)
        info.update(len_s=round(len(y) / SR, 3), mmax=round(v, 2), target=round(target, 2), miss_db=round(miss, 2),
                    mastered_peak=round(pk, 2))
        fx.write(os.path.join(OUT, "manpig_%s_%d.ogg" % (slot, i)), y, SR)
        report["manpig_%s_%d" % (slot, i)] = info
        p = PROMPTS.get(slot, {})
        credits.append({"output": "audio/manpig/manpig_%s_%d.wav" % (slot, i),
                        "source": "elevenlabs/sound-effects-v3/manpig",
                        "title": "ElevenLabs Sound Effects (text-to-sound v3): manpig",
                        "author": "the project owner (generated on their ElevenLabs account)",
                        "note": "Generated with ElevenLabs Sound Effects (text-to-sound v3) on the project owner's "
                                "account (flow 'Man Pig enemy SFX'); processed in audio/manpig_el.py",
                        "generator": "manpig_el",
                        "licence": "Generated (ElevenLabs Sound Effects, project owner's account)",
                        "page": "https://elevenlabs.io/sound-effects",
                        "use": "take audio/manpig_src/%s.mp3" % take,
                        "prompt": "%s (%.1f s, influence %.2f)" % (p.get("prompt", ""), p.get("duration_seconds", 0),
                                                                  p.get("prompt_influence", 0.5))})
        print(json.dumps({"out": "manpig_%s_%d" % (slot, i), **info}))


def main():
    warnings.simplefilter("ignore")
    slots = [a for a in sys.argv[1:] if not a.startswith("-")] or list(PLAN)
    os.makedirs(OUT, exist_ok=True)
    lp = os.path.join(SRC, "levels.json")
    levels = json.load(open(lp)) if os.path.exists(lp) else {}
    rp = os.path.join(SRC, "render_report.json")
    report = json.load(open(rp)) if os.path.exists(rp) else {}
    credits = []
    for s in slots:
        build(s, levels, report, credits)
    with open(lp, "w") as f:
        json.dump(levels, f, indent=1, sort_keys=True)
    with open(rp, "w") as f:
        json.dump(report, f, indent=1, sort_keys=True)
    cp = os.path.join(fx.CREDITS_DIR, "manpig_el.json")
    old = json.load(open(cp)) if os.path.exists(cp) else []
    built = {r["output"] for r in credits}
    rows = sorted([r for r in old if r["output"] not in built] + credits, key=lambda r: (r["output"], r["use"]))
    with open(cp + ".tmp", "w") as f:
        json.dump(rows, f, indent=1)
    os.replace(cp + ".tmp", cp)
    print("credits ->", cp, len(rows), "rows")


if __name__ == "__main__":
    main()
