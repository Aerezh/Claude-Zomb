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
  death_0..1        takes a, d, x0.94: a choking, gurgling squeal and the body hitting the wet tiles. Death v4 (Dec
                    2026: the heavy topple and the stuck-hog thrash, build_anim_c.py) hits the floor at frame 24, so
                    each take now starts on its onset (the squeal from death frame 0) and the body-fall layer
                    (body_thud(): synthesised here, a two-stage boom, shoulder then hip, with a wet slap) is mixed in
                    at "body" = frame 24 (0.8 s), -3 dB; lighter thumps of it land on the thrash's four leg kicks
                    (KICKS: frames 34, 46, 60, 76, -11 to -17 dB). The take's own fall (2.5-3.5 s after its onset)
                    now sounds in the thrash as a last heave against the floor.
  swipe_0..2        takes a, c, d, x0.9: placed so the whoosh's peak lands at 0.115 s (the model starts it on
                    whoosh, 3-4 frames before the hit frame).

The v3 voice (Dec 2026, the retreat / stalk / last-stand update; flow "Man Pig v3 voice", the same model,
4 takes per slot, prompts in prompts.json with "flow": "v3"; voice slots get the voice colour: low shelf
160 Hz +3, tanh saturation):
  oink_0..7         takes a-d (quiet rooting snorts, 2 per take), x0.88: each take is split into its single
                    oinks/snorts (split_events(): 10 ms envelope over the take's own straw-noise floor, gaps
                    under 60 ms merged, events 0.12-0.8 s kept, 30 ms pre-roll, the tail let die to the floor
                    and faded), the 8 with the best event-to-floor ratio kept, each capped at 0.9 s. Level:
                    10 dB under the grunts (zsnarl -9): faint in the file; the game plays them with a wide unit size
                    (manpig_model.gd SND) so they carry 15-25 m while he stalks, still under the grunts.
  charge_squeal_0..3  takes a-d, x0.94, from the onset (2 ms pre-roll), cap 1.4 s: the angry squeal on every
                    charge windup ("snort1"), the return and the circle cut-ins. (Its natural end fades over
                    0.3 s, not 0.6, so the squeal keeps its sustain inside the short cap.)
  hurt_squeal_0..3  takes e-h (a second run of the node with a tonal prompt; the first run, a-d, came out
                    as breathy noise bursts with no pitch and was dropped), x0.95, from the onset, cap 0.8 s: the
                    short frightened squeal (a pitched shriek gliding up and cracking) when he is hurt (the model
                    rate-limits it). Natural-end fade 0.2 s.
  retreat_scream_0..2  takes a, c, d, x0.93, cap 2.0 s: the panic shriek cracking into a human scream as he
                    wheels away (flee_wheel "flinch"). (b: its first 0.3 s is a smeared breath.)
  stalk_scream_0..2  takes a, b, c, x0.90, cap 3.2 s: the long wavering half-human wail he lets out while
                    stalking, from where he is (no baked reverb: the room reverb and the distance do it).
                    (d: its three wail bursts read as a spoken "whoa!".)
  circle_scream_0..2  takes a, b, c, x0.92, cap 2.8 s: a deep roar breaking into a manic stuttering squeal as he
                    starts circling. (d: no squeal break.)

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
BODY_AT = 24 / 30.0                            # 0.8 s: death frame 0 -> body (the floor impact, death v4)
KICKS = [(34, -11.0), (46, -13.0), (60, -15.0), (76, -17.0)]   # death v4 kick1..kick4: frame, dB under the take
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
    # v3 voice (flow "Man Pig v3 voice")
    "oink": (["a", "b", "c", "d"], 0.88, 0.9),
    "charge_squeal": (["a", "b", "c", "d"], 0.94, 1.4),
    "hurt_squeal": (["e", "f", "g", "h"], 0.95, 0.8),
    "retreat_scream": (["a", "c", "d"], 0.93, 2.0),
    "stalk_scream": (["a", "b", "c"], 0.90, 3.2),
    "circle_scream": (["a", "b", "c"], 0.92, 2.8),
}
VOICE = ("grunt", "rage_scream", "death", "pain", "oink", "charge_squeal", "hurt_squeal", "retreat_scream",
         "stalk_scream", "circle_scream")
OINKS = 8
SHORT_FADE = {"charge_squeal": 0.3, "hurt_squeal": 0.2}
# slot -> (reference files, offset dB over their mean Mmax)
REFS = {
    "rage_scream": (["zombie/zroar_0", "zombie/zroar_1"], 3.0),
    "grunt": (["zombie/zsnarl_0", "zombie/zsnarl_1", "zombie/zsnarl_2", "zombie/zsnarl_3"], 1.0),
    "charge": (["zombie/zroar_0", "zombie/zroar_1"], -2.0),
    "bite": (["zombie/zsnarl_0", "zombie/zsnarl_1", "zombie/zsnarl_2", "zombie/zsnarl_3"], 2.0),
    "pain": (["zombie/zpain_0", "zombie/zpain_1", "zombie/zpain_2", "zombie/zpain_3"], 1.0),
    "death": (["zombie/zdeath_0", "zombie/zdeath_1", "zombie/zdeath_2"], 3.0),
    "swipe": (["sfx/swipe"], 2.0),
    "oink": (["zombie/zsnarl_0", "zombie/zsnarl_1", "zombie/zsnarl_2", "zombie/zsnarl_3"], -9.0),
    "charge_squeal": (["zombie/zroar_0", "zombie/zroar_1"], 1.0),
    "hurt_squeal": (["zombie/zpain_0", "zombie/zpain_1", "zombie/zpain_2", "zombie/zpain_3"], 1.0),
    "retreat_scream": (["zombie/zroar_0", "zombie/zroar_1"], 2.0),
    "stalk_scream": (["zombie/zroar_0", "zombie/zroar_1"], 2.0),
    "circle_scream": (["zombie/zroar_0", "zombie/zroar_1"], 3.0),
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
    if slot in VOICE:
        y = fx.lowshelf(y, SR, 160.0, 3.0)
        y = fx.saturate(y, 3.0, mix=0.6)
    elif slot == "charge":
        y = fx.lowshelf(y, SR, 120.0, 4.0)
    elif slot == "bite":
        y = fx.lowshelf(y, SR, 200.0, 3.0)
    elif slot == "swipe":
        y = fx.lowshelf(y, SR, 150.0, 2.0)
    return y


def natural_end(y, cap, fade_s=0.6):
    import slaughterhouse_el as sl
    return sl.natural_end(y, cap, fade_s=fade_s)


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


def split_events(y, take):
    """Single oinks/snorts in a take: the 10 ms envelope over the take's noise floor (its 20th percentile)
    + 9 dB, gaps under 60 ms merged, events 0.12-0.8 s kept. Each is cut with a 30 ms pre-roll and a tail
    that runs on until the envelope is back within 3 dB of the floor (at most 0.25 s), faded out over its
    last 40 % . Returns [(take, start s, cut, snr dB)]."""
    h = int(0.01 * SR)
    e = 10 * np.log10(np.array([np.mean(y[i:i + h] ** 2) for i in range(0, len(y) - h, h)]) + 1e-20)
    floor = float(np.percentile(e, 20))
    on = e > floor + 9.0
    regs, i = [], 0
    while i < len(on):
        if on[i]:
            j = i
            while j < len(on) and on[j]:
                j += 1
            if regs and i - regs[-1][1] < 6:
                regs[-1][1] = j
            else:
                regs.append([i, j])
            i = j
        else:
            i += 1
    out = []
    for a, b in regs:
        if not (12 <= b - a <= 80):
            continue
        k = b
        while k < min(len(e), b + 25) and e[k] > floor + 3.0:
            k += 1
        s0 = max(0, a * h - int(0.03 * SR))
        cut = np.array(y[s0:k * h], float)
        cut = fx.fade_in(cut, SR, 3.0)
        nf = max(1, int(0.4 * (k - b) * h)) if k > b else int(0.03 * SR)
        cut[-nf:] *= np.linspace(1.0, 0.0, nf) ** 2
        out.append((take, round(s0 / SR, 3), cut, round(float(e[a:b].max() - floor), 1)))
    return out


def build(slot, levels, report, credits):
    takes, vs, cap = PLAN[slot]
    target = ref_level(levels, slot)
    jobs = []
    if slot == "oink":
        ev = []
        for tk in takes:
            ev += split_events(fx.pitch(load("oink_" + tk), vs), "oink_" + tk)
        ev = sorted(ev, key=lambda r: -r[3])[:OINKS]
        ev = sorted(ev, key=lambda r: (r[0], r[1]))
        jobs = [(take, {"event_at": at, "event_snr_db": snr}, cut) for take, at, cut, snr in ev]
    else:
        jobs = [("%s_%s" % (slot, tk), {}, None) for tk in takes]
    for i, (take, extra, pre) in enumerate(jobs):
        y = fx.pitch(load(take), vs) if pre is None else pre
        info = {"take": take, "varispeed": vs, **extra}
        if slot == "oink":
            pass
        elif slot == "rage_scream":
            t0 = onset(y, -30.0)
            br = squeal_break(y)
            y = place(y, br, BREAK_AT)
            info.update(onset=round(t0, 3), squeal_break=round(br, 3), shift=round(BREAK_AT - br, 3))
        elif slot == "death":
            t0 = onset(y, -30.0)
            bf = body_fall(y)
            y = place(y, t0, 0.002)
            th = body_thud()
            y = add_at(y, th, BODY_AT, -3.0)
            for fr, db in KICKS:
                y = add_at(y, th, fr / 30.0, db)
            info.update(onset=round(t0, 3), take_fall_at=round(bf - t0 + 0.002, 3),
                        body_layer="body_thud -3 dB at %.3f s, kicks %s" % (BODY_AT, KICKS))
        elif slot == "swipe":
            e, h = env(y, 10.0)
            pk = int(np.argmax(e)) * h / SR
            y = place(y, pk, WHOOSH_AT)
            info.update(peak=round(pk, 3))
        else:
            t0 = onset(y, -28.0 if slot != "bite" else -24.0)
            if t0 < 0.005:
                y = fx.fade_in(y, SR, 4.0)        # the take starts mid-sound (some squeal takes): no click
            y = place(y, t0, 0.002 if slot != "charge" else 0.01)
            info.update(onset=round(t0, 3))
        y = colour(y, slot)
        if slot == "oink":
            y = fx.fade_out(y[:int(cap * SR)], SR, 30.0)
        else:                                    # the short squeals keep their sustain: a short fade
            y = natural_end(y, cap, SHORT_FADE.get(slot, 0.6))
        y = fx.gain(y, -1.0 - fx.peak_db(y))
        rel = "manpig/manpig_%s_%d.ogg" % (slot, i)
        y, miss, v, pk = match(y, rel, target)
        info.update(len_s=round(len(y) / SR, 3), mmax=round(v, 2), target=round(target, 2), miss_db=round(miss, 2),
                    mastered_peak=round(pk, 2))
        fx.write(os.path.join(OUT, "manpig_%s_%d.ogg" % (slot, i)), y, SR)
        report["manpig_%s_%d" % (slot, i)] = info
        p = PROMPTS.get(slot, {})
        flow = "Man Pig v3 voice" if p.get("flow") == "v3" else "Man Pig enemy SFX"
        credits.append({"output": "audio/manpig/manpig_%s_%d.wav" % (slot, i),
                        "source": "elevenlabs/sound-effects-v3/manpig",
                        "title": "ElevenLabs Sound Effects (text-to-sound v3): manpig",
                        "author": "the project owner (generated on their ElevenLabs account)",
                        "note": "Generated with ElevenLabs Sound Effects (text-to-sound v3) on the project owner's "
                                "account (flow '%s'; the Man Pig's takes come from the flows 'Man Pig enemy SFX' and 'Man Pig v3 "
                                "voice'); processed in audio/manpig_el.py" % flow,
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
