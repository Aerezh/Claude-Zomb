#!/usr/bin/env python3
"""
The mine map's sounds (audio/mine/: wind_loop, howl_0..3, drip_0..3, pebble_0..2, rockfall_far_0..2,
rockfall_near_0..2, creak_0..3, whisper_0..2) from ElevenLabs takes, in the PS2 style. This replaces audio/mine.py
(the library build, kept for reference: running it would overwrite these files with the old design).

Sources: audio/mine_src/*.mp3, takes generated with ElevenLabs Sound Effects (text-to-sound v3,
eleven_text_to_sound_v3) on the project owner's account (44.1 kHz stereo MP3), named <slot>_<take>.mp3; the prompts
are in audio/mine_src/prompts.json and the credits (audio/credits/mine_el.json). Only the takes used are kept (the
folder has a .gdignore). Nothing here calls ElevenLabs.

    python3 -B audio/mine_el.py [names...]   names: wind howl drip pebble rockfall_far rockfall_near creak whisper
    flock <gp_ps2.lock> python3 -B audio/ps2.py audio/mine/wind_loop.wav audio/mine/<name>.ogg ...

Writes UNMASTERED 48 kHz renders: wind_loop as a float .wav (ps2.py writes the .ogg cyclically, store 22.05 kHz), the
one-shots as mono .ogg (mastered to 16-bit .wav: howl, creak, whisper 16 kHz; rockfall_far 11.025 kHz; drip, pebble,
rockfall_near 22.05 kHz). Names, lengths and channel counts are the old ones: no game code changes.

HOW THEY PLAY (unchanged): every one-shot is placed in 3D with area_mask 0 (no live Cave reverb), so each carries its
own CAVE: the takes were asked "in a cave / echo" and carry one; where a take is drier a light baked cave
(ps2fx.baked "cave_far", wet -10..-12 dB) is added; identity below ~4 kHz (LP 3-5 kHz).

THE CHAIN (one-shots): mid at 48 kHz, DC out, cut at the onset (lead_trim; swells keep their first 50-100 ms),
varispeed where asked (deeper, bigger), HP, EQ, the cave, cut at the old length on a natural end
(slaughterhouse_el.natural_end), level matched to the old file on the mix rule's metric on the exact mastered
preview (el_common.Out), crush_end.

  wind_loop        60.00 s seamless STEREO bed (store 22.05 kHz): takes c (steady hollow moan) and a (moaning
                   swells), each FFT-fitted to 32 s (x0.94: a little deeper), joined [c][a] on the circle with 2 s
                   equal-power crossfades at both joins (exactly the slaughterhouse bed_loop method); HP 40, high shelf
                   1 kHz +3 (the takes are darker than the old bed), LP 5 kHz; and the shaft's WHISTLE (whistle():
                   the four mine takes carry nothing over 1.5 kHz, the old bed's 1.5-4 kHz band was at -11.5 dB):
                   the forest wind node's take d (forest_wind_d.mp3, broad rushing air) fitted to 30 s, laid twice,
                   through two resonances drifting on whole-cycle LFOs (1.1-1.9 and 2.2-3.4 kHz, Q 6), its level
                   breathing +-4 dB; its momentary max held within 2 dB of the old bed's (Out.cap_mmax).
  howl_0..3        howl takes a-d (a gust howling down a shaft), from 0.1 s before the onset (they swell in over
                   0.4-1.4 s), x0.92, HP 80, LP 4 kHz, a light cave (-12 dB), natural end at 5.06 / 4.70 / 5.38 /
                   4.79 s.
  drip_0..3        drip takes a-d (a drop into a puddle, its echo; a and c two or three drops: drip_2 is take c, the
                   pair), hit at 0 (cut 1 ms before the first frame within 20 dB of the peak), HP 150, LP 6 kHz, natural end at
                   1.10 / 1.09 / 1.29 / 1.10 s.
  pebble_0..2      pebble takes b / c / d (a stone falling from the roof, bouncing), hit at 0, HP 150, LP 6 kHz,
                   natural end at 1.32 / 1.27 / 1.48 s; quiet (matched to the old -22..-23 LUFS Mmax).
  rockfall_far_*   rockfall_far takes a / b / c (a distant collapse, muffled), from 5 ms before the onset; the takes
                   sit almost entirely under 150 Hz (centroid 50-90 Hz, the old ~200), so HP 70 Hz (4th order), peak
                   250 Hz +8, peak 500 Hz +4, LP 1.5 kHz; natural end at 3.51 / 4.14 / 4.17 s; store 11.025 kHz.
  rockfall_near_*  rockfall_near takes b / c / d (rocks collapsing nearby, grit, echo), hit at 0, HP 50, LP 6 kHz,
                   natural end at 2.76 / 2.71 / 2.87 s.
  creak_0..3       creak_mine takes a-d (an old support beam groaning under rock), from 50 ms before the onset, x0.85
                   (lower: centroid ~300 Hz as the old ones), HP 50, LP 3 kHz, a light cave (-12 dB), natural end at
                   2.70 / 2.16 / 3.00 / 2.33 s.
  whisper_0..2     whisper takes a / b / d (faint unintelligible whispering, breathy), x0.92, HP 150, LP 4 kHz, a
                   cave (-10 dB), natural end at 2.73 / 2.47 / 3.00 s; very quiet (the old -24 LUFS).

Rejected takes: wind b/d (dips that would mark the cycle), pebble_a (late onset), rockfall_far_d, rockfall_near_a
(late onset), whisper_c (the darkest, mostly breath). Every variant is a different take. Deterministic.
"""
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np                            # noqa: E402

import ps2fx as fx                            # noqa: E402
import el_common as E                         # noqa: E402

SR = fx.SR
T = None
O = None


def cave(take, L, vs=1.0, a=None, hp=80, spec=(), cave_db=None, on_db=-30.0, pre_ms=5.0, fade_s=0.5, tail_s=0.35,
         lp_tail=2500.0):
    import slaughterhouse_el as sl
    y = T.mono(take, a)
    y = y - np.mean(y)
    y = E.lead_trim(y, on_db, pre_ms)
    y = fx.fade_in(y, SR, min(pre_ms, 30.0) if pre_ms > 1 else 0.3)
    if vs != 1.0:
        y = fx.pitch(y, vs)
    y = fx.highpass(y, SR, hp, 4)
    if spec:
        y = fx.eq(y, SR, list(spec))
    if cave_db is not None:
        y = fx.baked(y, SR, "cave_far", wet_db=cave_db)
    return sl.natural_end(y, L, fade_s=fade_s, tail_s=tail_s, rt60=1.6, wet_db=-9.0, lp_hz=lp_tail)


def wind():
    N = 60 * SR
    M = 32 * SR
    c = E.fft_len(E.take2(T, "mine_wind_c"), M)
    a = E.fft_len(E.take2(T, "mine_wind_a"), M)
    y = E.loop_two(c - c.mean(0), a - a.mean(0), N)
    y = E.cyc_eq(y, [("hp", 40), ("hp", 40), ("hs", 1000, 3.0), ("lp", 5000)])
    return y + whistle(N, y)


WHISTLE_DB = -17.0    # the whistle's 1.5-4 kHz share of the bed's render (mastered: about -11.5 dB, as the old bed's; the moan takes alone: -40)


def whistle(N, bed):
    """The shaft's whistle and howl over the moan (the old bed had one; the four mine wind takes carry nothing over
    1.5 kHz): the forest wind node's take d (broad rushing air, 21 s) FFT-fitted to 30 s (x0.70: lower, slower) and
    laid twice round the 60 s cycle; through two resonant band-passes whose centres drift
    on whole-cycle LFOs (1.1-1.9 and 2.2-3.4 kHz, Q 6: a whistle, not a hiss), cut 1.2-4.5 kHz, its level breathing
    +-4 dB on a 3-per-cycle LFO; set so its 1.5-4 kHz band sits WHISTLE_DB re the bed's whole energy."""
    from scipy import signal as sg
    w = E.fft_len(E.take2(T, "forest_wind_d"), N // 2)
    w = w - w.mean(0)
    w = np.concatenate([w, w])                    # (a 30 s cycle twice: seamless; the drifts below run over 60 s)
    t = np.arange(N) / SR
    out = np.zeros_like(w)
    for lo, hi, ph in ((1100.0, 1900.0, 0.0), (2200.0, 3400.0, 2.1)):
        fc = np.sqrt(lo * hi) * (hi / lo) ** (0.5 * np.sin(2 * np.pi * t / (N / SR) + ph))
        # time-varying resonant band-pass: blocks of 50 ms, each filtered with its centre (state carried), cyclic
        blk = int(0.05 * SR)
        x = np.concatenate([w[-SR:], w])                  # 1 s of the cycle's end first: the filter's state settles
        f2 = np.concatenate([fc[-SR:], fc])
        zi = None
        res = np.zeros_like(x)
        for i in range(0, len(x), blk):
            b, a = sg.iirpeak(f2[i] / (SR / 2), 6.0)
            if zi is None:
                zi = np.zeros((max(len(a), len(b)) - 1, x.shape[1]))
            res[i:i + blk], zi = sg.lfilter(b, a, x[i:i + blk], axis=0, zi=zi)
        out += res[SR:]
    out = E.cyc_eq(out, [("hp", 1200), ("hp", 1200), ("lp", 4500)])
    out = out * fx.undb(4.0 * np.sin(2 * np.pi * t * 3 / (N / SR) + 0.7))[:, None]

    def band(z):
        f, P = sg.welch(z.mean(1), SR, nperseg=4096)
        return P[(f > 1500) & (f < 4000)].sum(), P.sum()
    bw, _ = band(out)
    _, tot = band(bed)
    return out * np.sqrt(fx.undb(WHISTLE_DB) * tot / bw)


def howl(i, L):
    return cave("howl_" + "abcd"[i], L, 0.92, hp=80, spec=[("lp", 4000)], cave_db=-12.0, pre_ms=100.0, fade_s=0.8,
                tail_s=0.4)


def drip(i, L):
    return cave("drip_" + "abcd"[i], L, hp=150, spec=[("lp", 6000)], on_db=-20.0, pre_ms=1.0, fade_s=0.4, tail_s=0.3)


def pebble(i, L):
    return cave("pebble_" + "bcd"[i], L, hp=150, spec=[("lp", 6000)], pre_ms=1.0, fade_s=0.4, tail_s=0.3)


def rockfall_far(i, L):
    return cave("rockfall_far_" + "abc"[i], L, hp=70, spec=[("peak", 250, 8.0, 0.7), ("peak", 500, 4.0, 0.8), ("lp", 1500)],
                pre_ms=5.0,
                fade_s=0.8, tail_s=0.4, lp_tail=1200.0)


def rockfall_near(i, L):
    return cave("rockfall_near_" + "bcd"[i], L, hp=50, spec=[("lp", 6000)], pre_ms=2.0, fade_s=0.6, tail_s=0.4)


def creak(i, L):
    return cave("creak_mine_" + "abcd"[i], L, 0.85, hp=50, spec=[("lp", 3000)], cave_db=-12.0, pre_ms=50.0,
                fade_s=0.5, tail_s=0.35, lp_tail=2000.0)


def whisper(i, L):
    return cave("whisper_" + "abd"[i], L, 0.92, hp=150, spec=[("lp", 4000)], cave_db=-10.0, pre_ms=30.0, fade_s=0.6,
                tail_s=0.4)


GROUPS = {"howl": (4, howl), "drip": (4, drip), "pebble": (3, pebble), "rockfall_far": (3, rockfall_far),
          "rockfall_near": (3, rockfall_near), "creak": (4, creak), "whisper": (3, whisper)}


def main():
    global T, O
    E.warnings_off()
    T = E.Takes("mine")
    O = E.Out("mine", T)
    want = [a for a in sys.argv[1:] if a in GROUPS or a == "wind"] or ["wind"] + list(GROUPS)
    for g in want:
        if g == "wind":
            O.loop("mine/wind_loop", wind())
            continue
        for i in range(GROUPS[g][0]):
            rel = "mine/%s_%d" % (g, i)
            O.oneshot(rel, GROUPS[g][1](i, O.target(rel)["len_s"]))
    O.dump()
    if not os.environ.get("GP_EL_OUT"):
        T.credits("mine_el", "Generated with ElevenLabs Sound Effects (text-to-sound v3) on the project owner's "
                  "account; processed in audio/mine_el.py",
                  out_ext=lambda r: ".ogg" if r.endswith("wind_loop") else ".wav")


if __name__ == "__main__":
    main()
