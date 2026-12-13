#!/usr/bin/env python3
"""
The Brazier's dry-fire and vent (audio/flamer/flamer_dry, flamer_vent), from ElevenLabs takes. ONLY these two: the
Brazier's firing sequence the user tuned (flamer_ignite, flamer_loop, flamer_ghosts, flamer_rumble, flamer_stop,
flamer_relight and flamer_env.json) stays audio/flamer.py's and is never touched here (scripts/weapon_rig.gd's
FLAME_GHOST_DB stays 0.34). flamer.py still builds these two if asked by name (its dry() / vent()), which would
overwrite them with the old synthesis: run it only for its firing sounds.

Sources: audio/flamer_src/*.mp3 (ElevenLabs Sound Effects, text-to-sound v3, on the project owner's account; prompts in
audio/flamer_src/prompts.json and the credits, audio/credits/flamer_el.json).

    python3 -B audio/flamer_el.py [dry vent]
    flock .../gp_ps2.lock python3 -B audio/ps2.py audio/flamer/flamer_dry.ogg audio/flamer/flamer_vent.ogg

  flamer_dry   ~0.98 s (old 0.98): the canister running dry mid-burn. The takes (a)-(d) roar steadily (no stutter of
               their own), so the stutter is cut from take d's roar: three whoomphs at 0, 0.21 and 0.43 s (gains 0, -6,
               -12 dB; each a 0.26 s slice of the roar, a hard 1 ms attack, -20 dB at 0.10 / 0.08 / 0.06 s), each with
               flamer.py's saturated sub boom under it (a sine falling 66 -> 38 Hz, tanh-driven: the old file was 79 %
               under 150 Hz), then take c's own dying end (its last 0.30 s: the fire guttering out, a spit) high-passed
               at 900 Hz as the gurgle-and-hiss at 0.55 s, -9 dB. End: dB-linear to -54 dB over the last 0.12 s
               (flamer.py's TAIL for it).
  flamer_vent  0.80 s: take c (an iron thunk and a falling hiss). Under it flamer.py's body thump (a sine 88 -> 40 Hz,
               tau 20 ms, decay 70 ms, driven) and the relief valve's low whump (46 -> 27 Hz, decay 110 ms) and a 28-110 Hz
               bleed rumble; the take's hiss kept, high shelf 4 kHz -3 dB. The rig scales it by the charge.
Levels: matched to the old files (Mmax on the mastered preview; audio/flamer_src/levels.json).
"""
import json
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np                            # noqa: E402

import ps2fx as fx                            # noqa: E402
import el_common as E                         # noqa: E402

SR = fx.SR
T = E.Takes("flamer")
LV = E.Levels("flamer")
OUT = os.environ.get("GP_EL_OUT") or fx.AUDIO
REPORT = {}
BOOM = 0.45                  # the whoomphs' sub boom re the roar slice (0.9 put the sub 5 dB over the old file's)


def game_path(name):
    return os.path.join(fx.AUDIO, "flamer", name + ".wav")


def sweep_sine(f0, f1, tau, n):
    t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t / tau)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def finish(name, y):
    rel = "flamer/" + name
    tgt = LV.target(rel, game_path(name))
    y = y * fx.undb(-1 - fx.peak_db(y))
    y, rep = E.match_dense(y, rel, tgt, ceiling_db=-0.6, peak_max=-0.3)
    T.done(rel)
    fx.write(os.path.join(OUT, rel + ".ogg"), y, SR)
    rep.update(len_s=round(len(y) / SR, 3))
    REPORT[rel] = rep
    print("%-20s %s" % (rel, rep), flush=True)


def dry():
    N = int(0.98 * SR)
    roar = T.mono("flamer_dry_d")
    roar = roar - roar.mean()
    y = np.zeros(N)
    rng = np.random.default_rng(6601)
    for (ts, g, t20, src_s, size) in [(0.0, 0.0, 0.10, 0.20, 1.0), (0.21, -6.0, 0.08, 0.55, 0.85),
                                      (0.43, -12.0, 0.06, 0.85, 0.7)]:
        n = int(0.26 * SR)
        t = np.arange(n) / SR
        w = E.norm(roar[int(src_s * SR):int(src_s * SR) + n])
        w = fx.highpass(w, SR, 60, 2)
        env = (1 - np.exp(-t / 0.001)) * np.exp(-t / (t20 / np.log(10)))
        w = w * env
        boom = sweep_sine(66.0, 38.0, 0.07, n) * (1 - np.exp(-t / 0.003)) * np.exp(-t / (0.15 * size))
        boom = np.tanh(2.5 * boom + 0.3) - np.tanh(0.3)
        crack = fx.bandpass(rng.standard_normal(n), SR, 300, 6000, 2) * np.exp(-t / 0.005)
        part = E.norm(w) + BOOM * E.norm(boom) + 0.25 * E.norm(crack)
        part = fx.saturate(E.norm(part), 5.0 * size, "asym", mix=0.7)
        part = part * np.cos(np.clip((t - 0.18) / 0.08, 0, 1) * np.pi / 2)
        i = int(ts * SR)
        y[i:i + n] += E.norm(part)[:N - i] * fx.undb(g)
    end = T.mono("flamer_dry_c")
    end = end - end.mean()
    tail = fx.highpass(end[-int(0.30 * SR):], SR, 900, 2)
    tail = fx.fade_in(E.norm(tail), SR, 20)
    i = int(0.55 * SR)
    y[i:i + len(tail)] += tail[:N - i] * fx.undb(-9.0)
    y = fx.eq(y, SR, [("lp", 7000), ("hs", 4000, -2.0)])
    y = fx.fade_in(y, SR, 0.5)
    k = int(0.12 * SR)
    y[-k:] *= fx.undb(np.linspace(0, -54, k))
    finish("flamer_dry", y)


def vent():
    N = int(0.80 * SR)
    x = T.mono("flamer_vent_c")
    x = x - x.mean()
    x = x[max(0, int((E.main_onset(x) - 0.001) * SR)):]
    x = E.norm(fx.pad(fx.fade_in(x, SR, 0.5), N)[:N])
    x = fx.highshelf(x, SR, 4000, -3.0)
    t = np.arange(N) / SR
    thump = sweep_sine(88.0, 40.0, 0.02, N) * np.exp(-t / 0.07) * (1 - np.exp(-t / 0.0008))
    thump = np.tanh(2.0 * thump + 0.25) - np.tanh(0.25)
    whump = sweep_sine(46.0, 27.0, 0.05, N) * (1 - np.exp(-t / 0.002)) * np.exp(-t / 0.11)
    whump = np.tanh(2.0 * whump + 0.3) - np.tanh(0.3)
    rng = np.random.default_rng(6602)
    bleed = fx.lowpass(fx.highpass(rng.standard_normal(N), SR, 28, 2), SR, 110, 4)
    bleed = E.norm(bleed) * (1 - np.exp(-t / 0.02)) * np.exp(-t / 0.15)
    y = x + 0.5 * E.norm(thump) + 0.35 * E.norm(whump) + 0.2 * bleed
    y = fx.saturate(E.norm(y) * 0.9, 3.0, "asym", mix=0.6)
    k = int(0.12 * SR)
    y[-k:] *= fx.undb(np.linspace(0, -50, k))
    finish("flamer_vent", y)


BUILD = {"dry": dry, "vent": vent}


def main():
    E.warnings_off()
    want = [a for a in sys.argv[1:] if not a.startswith("-")] or list(BUILD)
    for w in want:
        BUILD[w]()
    rp = os.environ.get("GP_EL_REPORT")
    if rp:
        old = json.load(open(rp)) if os.path.exists(rp) else {}
        old.update(REPORT)
        json.dump(old, open(rp, "w"), indent=1, default=float)
    if not os.environ.get("GP_EL_OUT"):
        T.credits("flamer_el", "Generated with ElevenLabs Sound Effects (text-to-sound v3) on the project owner's "
                  "account; processed in audio/flamer_el.py")
        p = os.path.join(fx.CREDITS_DIR, "flamer.json")          # flamer.py's rows for these two no longer ship
        if os.path.exists(p):
            rows = json.load(open(p))
            keep = [r for r in rows if r["output"] not in ("audio/flamer/flamer_dry.ogg", "audio/flamer/flamer_vent.ogg")]
            if len(keep) != len(rows):
                with open(p + ".tmp", "w") as f:
                    json.dump(keep, f, indent=1)
                os.replace(p + ".tmp", p)


if __name__ == "__main__":
    main()
