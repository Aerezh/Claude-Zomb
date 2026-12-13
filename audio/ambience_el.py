#!/usr/bin/env python3
"""
The foundry's distant hall ambience (audio/ambience/: furnace_loop, grind_0..5, strain_0..2, clank_0..3) from
ElevenLabs takes, in the PS2 style. This replaces audio/ambience.py's outputs (ambience.py is kept: its helpers are
still imported by factory.py and forest.py; running it would overwrite these files with the old library build).

Sources: audio/ambience_src/*.mp3, takes generated with ElevenLabs Sound Effects (text-to-sound v3,
eleven_text_to_sound_v3) on the project owner's account (44.1 kHz stereo MP3), named <slot>_<take>.mp3; the prompts
are in audio/ambience_src/prompts.json and the credits (audio/credits/ambience_el.json). Only the takes used are kept
(the folder has a .gdignore). Nothing here calls ElevenLabs.

    python3 -B audio/ambience_el.py [names...]     names: furnace grind strain clank (default: all)
    flock <gp_ps2.lock> python3 -B audio/ps2.py audio/ambience/<name>.ogg ... audio/ambience/furnace_loop.wav

Writes UNMASTERED 48 kHz renders: one-shots as audio/ambience/<name>.ogg (ps2.py masters them into the 16-bit .wav
files the game loads: store 22.05 kHz, strain 16 kHz), the bed as float audio/ambience/furnace_loop.wav (ps2.py writes
the .ogg cyclically, store 16 kHz). Names, lengths and channel counts are the old ones (no game code changes).

HOW THEY PLAY (unchanged): the one-shots fire 28-55 m away on the dry SFX bus behind a 2.6 kHz distance low-pass, so
each carries its own dark distant hall: the takes were asked "far away in a vast hall" and carry one, so a light extra
SPU-like hall (ps2fx.baked "hall", wet -12 dB) only lengthens the tail; everything is slowed down (fx.pitch, a sampler
rate change: x0.8-0.85, bigger) and darkened (LP 4-5 kHz). The bed furnace_loop is non-positional.

THE CHAIN (one-shots): mid at 48 kHz, DC out, cut at the onset (lead_trim; the takes swell in, so 20-40 ms of the
swell is kept as in the old files), varispeed, HP, EQ, the light hall, cut at the old length on a natural end
(slaughterhouse_el.natural_end: the dry dies away at its quietest point near the cap and a dark SPU tail carries the
last 0.3-0.4 s), level matched to the old file on the mix rule's metric on the exact mastered preview (el_common.Out),
crush_end.

  furnace_loop  48.00 s seamless STEREO bed (store 16 kHz): take a (the one steady roar of the four: b, c and d
                each jump up 5 dB at a sudden surge) and a copy of it reversed with L/R swapped (a stationary roar
                reads the same backwards), joined [a][a'] on the circle with 2 s equal-power crossfades at both joins
                (the slaughterhouse bed_loop method); slow surges in the band under 300 Hz (+-2 dB over 16 s, +-1 dB
                over 9.6 s); a 41 Hz drone family (41 / 82 / 123 Hz, whole cycles in 48 s) at -16 dB re the bed,
                breathing +-1.5 dB over 9.6 s; peak 300 Hz +3 (the weight at 80-250 Hz), HP 25 Hz, LP 5 kHz, all
                cyclic.
  grind_0..2    grind_a takes b / c / d (huge parts grinding far away), x0.82, HP 80, LP 5 kHz: 2.28 / 2.85 / 2.48 s.
  grind_3..5    grind_b takes a / c / d (a beam dragged on steel: stick-slip squeal), x0.85, HP 80, LP 5 kHz:
                2.40 / 2.38 / 2.89 s (grind_4's take carries the pulley-like squeal).
  strain_0..2   strain takes c (from 0.65 s: its groan), d (from 0.42 s) and a (from 0.22 s), x0.85, HP 40, LP 2.5 kHz,
                low shelf 200 Hz +2 (centroid ~350 Hz as the old ones): 2.60 / 2.90 / 2.73 s.
  clank_0..3    clank takes a-d (something heavy knocking on iron far away), hit at 0, x0.8, HP 40, high shelf 1 kHz -4,
                LP 2.5 kHz (the old knocks' centroid was 300-500 Hz):
                1.54 / 1.64 / 1.42 / 1.50 s.

Rejected takes: grind_a_a (the brightest, centroid 3.6 kHz), grind_b_b (a rhythmic scrape, not a groan), strain_b
(decays from its start: no swell), furnace b-d (sudden surges). Every variant is a different take
(xcorr checked). Seeded/deterministic (no random numbers).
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


def far(take, L, vs, a=None, b=None, hp=80, spec=(), hall_db=-12.0, on_db=-36.0, pre_ms=30.0, fade_s=0.5,
        tail_s=0.35):
    import slaughterhouse_el as sl
    y = T.mono(take, a, b)
    y = y - np.mean(y)
    y = E.lead_trim(y, on_db, pre_ms)
    y = fx.fade_in(y, SR, min(pre_ms, 20.0))
    if vs != 1.0:
        y = fx.pitch(y, vs)
    y = fx.highpass(y, SR, hp, 4)
    if spec:
        y = fx.eq(y, SR, list(spec))
    if hall_db is not None:
        y = fx.baked(y, SR, "hall", wet_db=hall_db)
    y = sl.natural_end(y, L, fade_s=fade_s, tail_s=tail_s, rt60=1.4, wet_db=-10.0, lp_hz=2500.0)
    return y


def furnace():
    N = 48 * SR
    a = E.take2(T, "furnace_loop_a")
    a = a - a.mean(0)
    b = a[::-1, ::-1]                                    # a reversed, channels swapped: a stationary roar
    y = E.loop_two(a, b, N)
    t = np.arange(N) / SR
    surge = 2.0 * np.sin(2 * np.pi * t / 16.0) + 1.0 * np.sin(2 * np.pi * t / 9.6 + 0.8)
    lo = E.cyc_eq(y, [("lp", 300), ("lp", 300)])
    y = y + lo * (fx.undb(surge) - 1.0)[:, None]         # slow surges in the low roar
    br = 1.5 * np.sin(2 * np.pi * t / 9.6)
    sub = np.sin(2 * np.pi * 41.0 * t) + 0.6 * np.sin(2 * np.pi * 82.0 * t + 0.9) + 0.3 * np.sin(2 * np.pi * 123.0 * t + 2.0)
    sub *= fx.undb(br)
    sub *= E.rms(y) * fx.undb(-16.0) / E.rms(sub)
    y = y + sub[:, None]
    return E.cyc_eq(y, [("hp", 25), ("hp", 25), ("peak", 300, 3.0, 0.7), ("lp", 5000)])


GRIND = [("grind_a_b", 0.82), ("grind_a_c", 0.82), ("grind_a_d", 0.82),
         ("grind_b_a", 0.85), ("grind_b_c", 0.85), ("grind_b_d", 0.85)]
STRAIN = [("strain_c", 0.65), ("strain_d", 0.42), ("strain_a", 0.22)]
CLANK = ["clank_a", "clank_b", "clank_c", "clank_d"]


def grind(i, L):
    tk, vs = GRIND[i]
    return far(tk, L, vs, spec=[("lp", 5000)])


def strain(i, L):
    tk, a = STRAIN[i]
    return far(tk, L, 0.85, a=a, hp=40, spec=[("ls", 200, 2.0), ("lp", 2500)], on_db=-30.0, pre_ms=20.0)


def clank(i, L):
    return far(CLANK[i], L, 0.8, hp=40, spec=[("hs", 1000, -4.0), ("lp", 2500)], pre_ms=1.0, fade_s=0.4, tail_s=0.3)


GROUPS = {"grind": (6, grind), "strain": (3, strain), "clank": (4, clank)}


def main():
    global T, O
    E.warnings_off()
    T = E.Takes("ambience")
    O = E.Out("ambience", T)
    want = [a for a in sys.argv[1:] if a in GROUPS or a == "furnace"] or ["furnace"] + list(GROUPS)
    for g in want:
        if g == "furnace":
            O.loop("ambience/furnace_loop", furnace())
            continue
        for i in range(GROUPS[g][0]):
            rel = "ambience/%s_%d" % (g, i)
            O.oneshot(rel, GROUPS[g][1](i, O.target(rel)["len_s"]))
    O.dump()
    if not os.environ.get("GP_EL_OUT"):
        T.credits("ambience_el", "Generated with ElevenLabs Sound Effects (text-to-sound v3) on the project owner's "
                  "account; processed in audio/ambience_el.py",
                  out_ext=lambda r: ".ogg" if r.endswith("furnace_loop") else ".wav")


if __name__ == "__main__":
    main()
