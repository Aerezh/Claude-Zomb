#!/usr/bin/env python3
"""
The Helios's SUB LAYER (audio/helios/: start, loop, stop: the sub-bass roar that warbles under the beam), from
ElevenLabs takes. This replaces audio/helios_sub.py's synthesis (kept for reference: running it would overwrite these
files). The beam's own sounds (audio/laser/*, the user's) are never touched.

Sources: audio/helios_src/*.mp3 (ElevenLabs Sound Effects, text-to-sound v3, on the project owner's account; prompts
in audio/helios_src/prompts.json and the credits, audio/credits/helios_el.json).

    python3 -B audio/helios_el.py [start loop stop]
    flock .../gp_ps2.lock python3 -B audio/ps2.py helios       (16 kHz store; start/stop -> .wav, the loop stays .ogg)

The takes roar at 44-66 Hz; each is played slower (a sampler's rate change: pitch and its warble drop together) so its
fundamental sits on the old layer's 41 Hz, low-passed at 900 Hz and driven into an asymmetric tanh (harmonics up to
~500 Hz: it still reads on small speakers), DC out.
  helios_sub_start  0.95 s: take c (43.9 Hz) x0.934; its big swell (main onset 0.891 s of the take) lands on 0.531 s,
                    the beam's own deep hit in laser_start (as the old layer); before it the roar spins up from
                    silence: a rate ramp 0.55 -> 1 over the first 0.45 s (pitch rising) under a fade-in (dB-linear from
                    -30 dB over 0.30 s, so it is heard from the first ms as the old one); ends on a 60 ms fade to -40 dB.
  helios_sub_loop   4.00 s seamless: take a (63 Hz) x0.651: the steadiest 2.60 s of it (least 50 ms level spread)
                    plus 0.25 s of its continuation crossfaded (equal power) over its head, then FFT-resampled whole to
                    192000 samples (scipy.signal.resample: the cycle stays periodic, the rate change in one step);
                    every filter cyclic (fx.cyclic); float .wav render (ps2.py LOOPS: mastered cyclically).
  helios_sub_stop   0.96 s: take a (42.5 Hz): its thump at 0, the roar's rate falling 0.965 -> 0.48 over 0.7 s (the
                    pitch winding down to about half, 41 -> ~20 Hz), natural fade.
Levels: no snapshot entry (the layer is new since Nov 2026): matched to the old files on the TV-speaker curve
(fx.tv: what is heard of a sub layer; README's mix rule for sub-heavy files): Mmax for start/stop, integrated loudness
for the loop, measured once into audio/helios_src/levels.json.
"""
import json
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np                            # noqa: E402
from scipy import signal                      # noqa: E402

import ps2fx as fx                            # noqa: E402
import el_common as E                         # noqa: E402

SR = fx.SR
T = E.Takes("helios")
LV = E.Levels("helios")
OUT = os.environ.get("GP_EL_OUT") or fx.AUDIO
REPORT = {}
DRIVE = 12.0                 # dB into the asymmetric tanh (the takes are purer than the old sine stack: more drive)


def game_path(name):
    for ext in (".wav", ".ogg"):
        p = os.path.join(fx.AUDIO, "helios", name + ext)
        if os.path.exists(p):
            return p
    raise FileNotFoundError(name)


def vrate(x, rate):
    """Play x at a time-varying rate (array per OUTPUT sample, < 1 slower/lower): read position = cumsum(rate)."""
    pos = np.concatenate([[0.0], np.cumsum(rate)[:-1]])
    pos = pos[pos < len(x) - 1]
    return np.interp(pos, np.arange(len(x)), x)


def voice(y, loop=False):
    """LP 900 Hz (4th order), the asymmetric drive (harmonics to ~500 Hz, heard on small speakers), HP 16 Hz, DC out
    (cyclic on the loop)."""
    def f(b):
        b = fx.lowpass(b, SR, 900, 4)
        b = fx.saturate(E.norm(b) * 0.9, DRIVE, "asym")
        return fx.highpass(fx.lowpass(b, SR, 900, 2), SR, 16, 2)
    y = fx.cyclic(f, y, SR, pad_s=0.5) if loop else f(y)
    return y - np.mean(y)


def finish(name, y, loop=False):
    rel = "helios/" + name
    tgt = LV.target(rel, game_path(name), loop=loop)
    y = y * fx.undb(-1 - fx.peak_db(y))
    y, rep = E.match_level(y, rel, tgt, loop=loop, ceiling_db=-1.0, peak_max=-0.3, limit_ok=not loop)
    for _ in range(6):                                # the loop: denser (a cyclic limiter, so the seam holds)
        if not loop or rep["miss_db"] > -0.5:
            break
        g = -1.5 * rep["miss_db"] + 0.5
        y = fx.cyclic(lambda b: fx.limit(b * fx.undb(g), SR, -1.0, release_ms=80.0), y, SR, pad_s=0.5)
        y = y - np.mean(y)
        y, rep = E.match_level(y, rel, tgt, loop=loop, ceiling_db=-1.0, peak_max=-0.3, limit_ok=False)
        rep["cyclic_limit_db"] = round(g, 1)
    T.done(rel)
    fx.write(os.path.join(OUT, rel + (".wav" if loop else ".ogg")), y, SR)
    rep.update(len_s=round(len(y) / SR, 3))
    if loop:
        rep["seam"] = round(fx.loop_seam(y, SR)[0], 3)
    REPORT[rel] = rep
    print("%-24s %s" % (rel, rep), flush=True)


def start():
    r = 41.0 / 64.5
    y = T.mono("helios_sub_start_a")
    y = E.lead_trim(y - y.mean(), -30.0, 5.0)         # (from the take's onset: its first ~60 ms are near silence,
    n_out = int(0.95 * SR)                            #  which the slow start of the rate ramp stretched to 0.15 s)
    ramp = np.ones(int(1.2 * SR)) * r
    k = int(0.50 * SR)
    ramp[:k] = r * (0.55 + 0.45 * np.sin(np.linspace(0, np.pi / 2, k)))      # spinning up: the rate (pitch) rising
    z = fx.pad(vrate(y, ramp), n_out)[:n_out]
    t = np.arange(n_out) / SR
    # the fade-in dB-linear from -30 dB (a (t/0.35)^2 curve left its first 120 ms under the 10-bit crush's floor:
    # digital silence before the spin-up; the old layer was audible from 10 ms), 3 ms onto the first sample
    z = E.norm(z) * fx.undb(-30.0 * (1 - np.clip(t / 0.30, 0, 1))) * np.clip(t / 0.003, 0, 1)
    hit = int(0.531 * SR)
    z[hit - int(0.04 * SR):hit] *= fx.undb(-8.0 * np.sin(np.linspace(0, np.pi / 2, int(0.04 * SR))))   # (the breath in)
    z = z * fx.undb(-2.0 * np.clip((t - 0.56) / 0.03, 0, 1))   # (the roar after the hit 2 dB under: the drop stays
    tt = np.maximum(t - 0.531, 0)                                #  the loudest moment, so the main onset reads 0.531 s)
    drop = np.sin(2 * np.pi * np.cumsum(41.0 + 49.0 * np.exp(-tt / 0.04) * (t >= 0.531)) / SR) * (t >= 0.531)
    drop = drop * (1 - np.exp(-tt / 0.002)) * np.exp(-tt / 0.18)
    drop = np.tanh(2.5 * drop + 0.3) - np.tanh(0.3)
    z = z + 2.6 * E.norm(drop)
    z = voice(z)
    z = E.end_fade(z, n_out, 60.0, depth_db=-40.0)    # (a natural end, as the old layer's: -45 dB in its last 10 ms;
                                                      #  -12 dB over 40 ms sounded cut off)
    finish("helios_sub_start", z)


def loop():
    r = 41.0 / 63.0
    N = 4 * SR
    M = int(round(N * r))
    xf = int(0.25 * SR)
    y = T.mono("helios_sub_loop_a")
    y = y - y.mean()
    w = int(0.05 * SR)
    best = None
    for a in np.arange(0.2, len(y) / SR - (M + xf) / SR - 0.1, 0.05):
        seg = y[int(a * SR):int(a * SR) + M]
        k = len(seg) // w
        sc = float(np.std(10 * np.log10(np.mean(seg[:k * w].reshape(k, w) ** 2, 1) + 1e-12)))
        if best is None or sc < best[0]:
            best = (sc, a)
    a = int(best[1] * SR)
    seg = y[a:a + M + xf]
    fi, fo = E.ep_ramp(xf)
    c = seg[:M].copy()
    c[:xf] = seg[:xf] * fi + seg[M:M + xf] * fo
    z = signal.resample(c, N)
    z = voice(z, loop=True)
    print("  loop: take a from %.2f s (50 ms level spread %.2f dB)" % (best[1], best[0]))
    finish("helios_sub_loop", z, loop=True)


def stop():
    y = T.mono("helios_sub_stop_d")
    y = y - y.mean()
    y = y[max(0, int((E.main_onset(y) - 0.002) * SR)):]
    n_out = int(0.96 * SR)
    t = np.arange(int(1.5 * SR)) / SR
    rate = 1.035 * (0.5 / 1.035) ** np.clip(t / 0.7, 0, 1)
    z = vrate(y, rate)
    z = fx.pad(z, n_out)[:n_out]
    z = fx.fade_in(z, SR, 1.0)
    z = voice(z)
    z = z * np.exp(-np.clip(np.arange(n_out) / SR - 0.25, 0, None) / 0.25)
    z = E.end_fade(z, n_out, 120.0)
    finish("helios_sub_stop", z)


BUILD = {"start": start, "loop": loop, "stop": stop}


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
        T.credits("helios_el", "Generated with ElevenLabs Sound Effects (text-to-sound v3) on the project owner's "
                  "account; processed in audio/helios_el.py")


if __name__ == "__main__":
    main()
