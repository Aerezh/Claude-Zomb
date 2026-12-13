#!/usr/bin/env python3
"""
The forest map's sounds (audio/forest/: forest_wind, gust_0..3, crow_0..4, creak_0..3) from ElevenLabs takes, in the
PS2 style. This replaces audio/forest.py (the library build, kept for reference: running it would overwrite these
files with the old design).

Sources: audio/forest_src/*.mp3, takes generated with ElevenLabs Sound Effects (text-to-sound v3,
eleven_text_to_sound_v3) on the project owner's account (44.1 kHz stereo MP3), named <slot>_<take>.mp3; the prompts
are in audio/forest_src/prompts.json and the credits (audio/credits/forest_el.json). Only the takes used are kept
(the folder has a .gdignore). Nothing here calls ElevenLabs.

    python3 -B audio/forest_el.py [names...]       names: wind gust crow creak (default: all)
    flock <gp_ps2.lock> python3 -B audio/ps2.py audio/forest/forest_wind.wav audio/forest/<name>.ogg ...

Writes UNMASTERED 48 kHz renders: forest_wind as a float .wav (ps2.py writes the .ogg cyclically, store 32 kHz), the
one-shots as .ogg (mastered to 16-bit .wav: gusts and crows 22.05 kHz, creaks 16 kHz). Names, lengths and channel
counts are the old ones (gusts and the wind STEREO, crows and creaks mono): no game code changes.

A dark pine forest, no drones: the wind is the bed; crows and creaks carry their own space (they play on the dry SFX
bus); the gust files' LENGTH drives the visual gust (forest map code), and each gust swells to its peak at 0.45 of its
length, as before.

  forest_wind  40.00 s seamless STEREO bed (store 32 kHz): the two channels are different takes, so L/R stay
               decorrelated: L = the mids of takes a and b, R = the mids of takes c and d, each pair FFT-fitted to
               21 s and joined on the circle with 1 s equal-power crossfades at both joins (the slaughterhouse bed_loop
               method); HP 250 Hz (no rumble), LP 6 kHz, cyclic.
  gust_0..3    STEREO, 5.54 / 4.11 / 4.49 / 5.58 s (the old lengths): gust takes a / b / c / d from their onset, fitted
               to the length (a varispeed of at most 12 %, FFT; b and c, longer than that, first cut round their peak),
               then time-warped so the 200 ms RMS peak lands at 0.45 of the length (el_common.warp_peak: the part before
               and after the peak each refitted), a 0.15 s fade-in and a 0.6 s dB-linear tail-off
               (to -30 dB); HP 120, high shelf
               1.5 kHz +4 (the old gusts' 1.9 kHz brightness; the takes sit at ~1.1 kHz), LP 7 kHz.
  crow_0..2    crow_a takes a / b / c (a crow cawing high in cold trees, distant), from the first caw, high shelf
               4 kHz -3, cut at the old lengths (1.90 / 1.73 / 2.38 s) on a natural end (the dry dies away between
               caws, a dark tail carries the end).
  crow_3..4    crow_b takes a / b (two harsh caws echoing), same chain, 1.42 / 0.99 s (crow_4 keeps one caw and its
               echo).
  creak_0..3   creak takes a-d (a trunk creaking under snow), from 0.25 s before the take is within 14 dB of
               its loudest (the takes creep in over ~1 s), x0.9 (deeper), HP 60, LP
               3.5 kHz, low shelf 250 Hz +2, natural end at 2.67 / 2.35 / 2.66 / 2.69 s.

Rejected takes: crow_a_d (a single long caw, repeated). Every variant is a different take. Deterministic.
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


def wind():
    N = 40 * SR
    ch = []
    for p, q in (("a", "b"), ("c", "d")):
        a = T.mono("forest_wind_" + p)
        b = T.mono("forest_wind_" + q)
        ch.append(E.loop_two(a - a.mean(), b - b.mean(), N))
    y = np.stack(ch, 1)
    return E.cyc_eq(y, [("hp", 250), ("hp", 250), ("lp", 6000)])


GUST = ["gust_a", "gust_b", "gust_c", "gust_d"]


def gust(i, L):
    x = E.take2(T, GUST[i])
    x = x - x.mean(0)
    x = E.lead_cut(x, -40.0, 20.0)
    n = int(L * SR)
    if len(x) > 1.12 * n:                                # cut round its peak first
        m = x.mean(1)
        e = np.convolve(m ** 2, np.ones(int(0.2 * SR)), "same")
        p = int(np.argmax(e))
        w = int(1.1 * n)
        a = int(np.clip(p - 0.45 * w, 0, len(x) - w))
        x = x[a:a + w]
    x = E.fft_len(x, n)
    x = E.warp_peak(x, 0.45)
    x = fx.fade_in(x, SR, 150)
    x = E.end_fade(x, n, 600.0, -30.0)          # (to -30 dB: the 10-bit crush would turn a deeper fade into dead air)
    return fx.eq(x, SR, [("hp", 120), ("hs", 1500, 4.0), ("lp", 7000)])


CROW = ["crow_a_a", "crow_a_b", "crow_a_c", "crow_b_a", "crow_b_b"]


def crow(i, L):
    import slaughterhouse_el as sl
    y = T.mono(CROW[i])
    y = y - np.mean(y)
    y = fx.fade_in(E.lead_trim(y, -30.0, 5.0), SR, 3.0)
    y = fx.eq(fx.highpass(y, SR, 150, 2), SR, [("hs", 4000, -3.0)])
    return sl.natural_end(y, L, fade_s=0.3 if L < 1.2 else 0.45, tail_s=0.25, rt60=1.1, wet_db=-12.0, lp_hz=3000.0)


CREAK = ["creak_a", "creak_b", "creak_c", "creak_d"]


def creak(i, L):
    import slaughterhouse_el as sl
    y = T.mono(CREAK[i])
    y = y - np.mean(y)
    e = fx.rms_env(y, SR, 50.0)
    i = int(np.argmax(e >= e.max() * fx.undb(-14.0)))          # the takes creep in over ~1 s: from near the creak
    y = fx.fade_in(y[max(0, i - int(0.25 * SR)):], SR, 60.0)
    y = fx.pitch(y, 0.9)
    y = fx.eq(fx.highpass(y, SR, 60, 4), SR, [("ls", 250, 2.0), ("lp", 3500)])
    return sl.natural_end(y, L, fade_s=0.5, tail_s=0.3, rt60=1.1, wet_db=-12.0, lp_hz=2000.0)


GROUPS = {"gust": (4, gust), "crow": (5, crow), "creak": (4, creak)}


def main():
    global T, O
    E.warnings_off()
    T = E.Takes("forest")
    O = E.Out("forest", T)
    want = [a for a in sys.argv[1:] if a in GROUPS or a == "wind"] or ["wind"] + list(GROUPS)
    for g in want:
        if g == "wind":
            O.loop("forest/forest_wind", wind())
            continue
        for i in range(GROUPS[g][0]):
            rel = "forest/%s_%d" % (g, i)
            O.oneshot(rel, GROUPS[g][1](i, O.target(rel)["len_s"]), exact_len=(g == "gust"))
    O.dump()
    if not os.environ.get("GP_EL_OUT"):
        T.credits("forest_el", "Generated with ElevenLabs Sound Effects (text-to-sound v3) on the project owner's "
                  "account; processed in audio/forest_el.py",
                  out_ext=lambda r: ".ogg" if r.endswith("forest_wind") else ".wav")


if __name__ == "__main__":
    main()
