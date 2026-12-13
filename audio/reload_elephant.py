#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): every audio/reload/* file now comes from ElevenLabs takes, audio/reloads_el.py
(same names, lengths and main-hit offsets). Kept for reference (its event table documents each hit's offset);
running it would overwrite its gun's files with the old library build. (Other scripts may still import its kit.)

The ELEPHANT GUN's (a British boxlock double rifle in .577 Nitro Express, with ejectors) reload
foley for scripts/reloads/elephant.gd, remade in the PS2 style (the brief's section B, heavy-gun
mechanism row: close-miked library foley, dry, the click on top with a low-mid clack under it;
mono; written UNMASTERED at 48 kHz: audio/ps2.py masters every file later at 22.05 kHz).
Identity (README): walnut and fine steel: crisp, expensive-sounding clicks, a solid wooden "clunk"
in the big moves, long fat .577 brass.

This generator writes ALL of the gun's reload files (the older open / extract / close that
audio/reloads.py used to write are rebuilt here), every name elephant.gd plays and only those:

  event    plays at (elephant.gd: fractions of the reload)     hit at  what it is / how it is built
  open     T_LEV1 (the lever fully over), -2 dB, jolt         0.000   the top lever's SNICK at 0 (the loudest moment), the
                                                                        barrels falling on the cross pin (a quiet hinge swell,
                                                                        faster and faster) and hitting their stop at 0.21 s
                                                                        (STOP_S: a heavy steel-and-walnut clunk; the extract
                                                                        fires on the same frame)
  extract  the stop (both barrels fired), -2 dB, jolt          0.000   both ejector kickers tripping (two spring snaps 4 ms
                                                                        apart, the loudest moment), the two big cases thrown
                                                                        ringing over the shoulder (the recorded metal ring under
                                                                        a quieter synthetic one), landing behind, far and dull
                                                                        (0.27, 0.30 s, about 19-21 dB under the kick)
  eject1   the stop (one barrel fired), -2 dB, jolt            0.000   one kicker: one snap, one case thrown ringing, landing
                                                                        behind (0.24 s, about 19 dB under the kick); ends by
                                                                        about 0.3 s: the partial reload fires belt 0.27 s after
                                                                        the kick (2.9 x 0.88 s reload), whose first 0.1 s is a
                                                                        quiet leather approach
  belt     T_BELT_HIT - 0.12 s, -6 dB, no jolt                 0.120   the pair pulled out of the leather cartridge loops
                                                                        (leather creak and cloth, the approach), the two rounds
                                                                        knocking together as they clear the loops at 0.12 s
                                                                        (SND_BELT) and 8 ms later
  load2    T_SEAT - 0.07 s, -2 dB, jolt                        0.070   both rounds sliding down the chambers (brass on steel,
                                                                        the approach), the rims landing on the raised ejector
                                                                        legs at 70 ms (SND_SEAT, the loudest) and 82 ms; the
                                                                        seated cases ring short (t60 0.09 s, chamber-damped)
  load1    T_SEAT - 0.07 s, -2 dB, jolt (one round)            0.070   one round: the slide, its rim landing at 70 ms
  close    T_LOCK, 0 dB, jolt (the slam)                       0.000   the barrels lifted onto the action: the bolt snapping
                                                                        into the bites with the fore-end's walnut clunk (the
                                                                        loudest moment), the top lever springing back to centre
                                                                        12 ms later, the walnut answering under the steel ring

Sources (lib/, sources.json; credits in audio/credits/reload_elephant.json): the snicks and snaps
from the CC0 SpaceJoe lock, the PD mechanical tack and the PD "metal legs, guns and gizmos", pitched
down x0.6-0.75; the steel from the blacksmith's anvil (CC BY 4.0, pitched x0.5-0.9, damped short);
the walnut clunks from the hollow log knocks (CC BY 4.0, pitched down); the brass rings from the PD
"ringing light metal piece on a hard floor" (pitched x0.16-0.3: its 7.8/13.8 kHz partials become a long case's 1.2-2.2 kHz) and synthesised case partials.
Synthesised: the frame's plate modes, the hinge's friction swell, leather creak and cloth, the
ejector springs. The shared kit lives in audio/reload_revolver.py.

Level changes on purpose: open and close are E1 files (their references were mostly sub-bass
thumps: 65 % and 96 % below 80 Hz), so their full-range Mmax drops by (D_ref - D_new)/2 to hold the
brief's Lbar (section 3, E1), audibly the same on a TV, no longer a sub thump.
Targets missed (brief 2.0: one line each; measured on mastered copies, ps2check):
  open     tail40 ~285 ms and 2 "dry" bumps: the barrels' stop knock at 0.21 s (STOP_S) after the snick.
  extract  t20 ~85 ms, tail40 ~310 ms, "dry" bumps: the thrown cases' ring and their landings behind
           (the old file's landed at 0.27 s and later too); 80-250 ~1 %: a kicker snap and a ringing
           case have no low body.
  eject1   t20 ~80 ms, tail40 ~245 ms, one "dry" bump: the case's ring and its landing (0.24 s);
           80-250 <1 %, >6k ~0.1 %: the same; attack at the hit ~2.5 ms.
  belt     crest100 ~18 (9-15): its first 100 ms are the quiet leather approach before the hit at 0.12 s.
  load1    250-2k ~64 %, >6k ~1.6 %: one rim landing on its steel leg inside the chamber, damped.

Usage:  python3 audio/reload_elephant.py [--out DIR]   -> audio/reload/elephant_*.ogg (7 files)
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import numpy as np  # noqa: E402
import ps2fx as fx  # noqa: E402
from reload_revolver import (SR, HEAVY_BANDS, GIZ, TACK, LOCK, RING, LOG, ANVIL,  # noqa: E402
                             clack, cli, damp, knock, ring, rustle, scrape, smack)

SEAT = 0.07      # elephant.gd SND_SEAT
STOP = 0.21      # elephant.gd STOP_S (the barrels' stop inside "open")
BELT = 0.12      # elephant.gd SND_BELT

CASE577 = (1.0, 1.83, 2.71, 3.6)      # a long thick case's partials
LAND = {1: [0.24], 2: [0.27, 0.3]}     # when the thrown cases land behind (s after the kick)


def spring(f0, t60, rng):
    """An ejector spring's short twang: a few inharmonic partials, fast decay."""
    return ring(f0, t60, rng=rng, ratios=(1.0, 2.76, 5.4), amps=(1.0, 0.5, 0.2), detune=25)


def open_(k):
    g = np.random.default_rng(301)
    L = [(k.cut(LOCK, 0.437, 0.1, "the top lever's snick", p=0.65, hp=300, t60=0.05), 0.0, 0.0),
         (k.cut(TACK, 0.109, 0.1, "the top lever's spring snapping over", p=0.7, hp=300, t60=0.05), 0.0, -3.0),
         (clack(680, 0.05, rng=g), 0.0, -1.0), (clack(1500, 0.03, rng=g), 0.0, -6.0),
         (knock([200, 320], [0.03, 0.02], rng=g), 0.0, -6.0),
         # the barrels falling on the pin, faster and faster
         (scrape(0.2, 350, 2200, rng=g, grain=60, rough=0.5,
                 curve=[(0, 0), (0.05, 0.25), (0.15, 0.7), (0.195, 1.0), (0.2, 0)]), 0.01, -20.0),
         # the stop: steel and walnut
         (k.cut(ANVIL, 0.0, 0.2, "the barrels hitting their stop (steel)", p=0.5, hp=200, t60=0.07), STOP, -6.0),
         (clack(380, 0.08, rng=g), STOP, -4.0),
         (k.cut(LOG, 0.0, 0.09, "the walnut fore-end's knock at the stop", p=0.8, hp=150, t60=0.05), STOP, -6.0),
         (knock([150, 240], [0.04, 0.03], rng=g), STOP, -6.0)]
    return fx.mix(L, SR), dict(hit_s=0.0016, crest=10.0, bands=HEAVY_BANDS)


def _kick(k, g, n, ring_t60, ring_p=0.16):
    L = [(k.cut(TACK, 0.109, 0.1, "the ejector kicker tripping", p=0.72, hp=300, t60=0.05), 0.0, 0.0),
         (k.cut(ANVIL, 0.0, 0.18, "the ejector kicker striking (steel)", p=0.9, hp=300, t60=0.04), 0.0, -4.0),
         (clack(900, 0.05, rng=g), 0.0, -1.0), (knock([220, 350], [0.03, 0.02], rng=g), 0.0, -7.0),
         (spring(1150, 0.12, g), 0.002, -11.0),
         (k.cut(GIZ, 4.813, 0.06, "the kicker's click", p=0.75, hp=300, t60=0.03), 0.0, -5.0)]
    if n == 2:
        L += [(k.cut(LOCK, 0.437, 0.1, "the second kicker tripping", p=0.62, hp=300, t60=0.05), 0.004, -2.0),
              (clack(960, 0.045, rng=g), 0.004, -3.0)]
    # the thrown case's ring: the recorded metal piece (pitched down to a .577 case) is the main
    # layer, the synthetic partials (beating, wandering, two-slope decay) a quieter support
    for i in range(n):
        L.append((damp(k.cut(RING, [6.426, 5.174][i], 0.06, "a thrown .577 case ringing", p=ring_p + 0.015 * i, hp=300), ring_t60),
                  0.008 + 0.005 * i, (-5.0 if n == 2 else -7.0) - i))
        L.append((ring(1700 + 160 * i, ring_t60, rng=g, ratios=CASE577), 0.008 + 0.005 * i, -11.0 - i))
    if n == 1:
        # one kicker alone: more of the action's own body and click under the single case
        L += [(knock([180, 270, 430], [0.06, 0.045, 0.035], rng=g, exc_ms=1.5, exc_lp=2500), 0.0, -2.0),
              (k.cut(GIZ, 9.017, 0.05, "the kicker's spring click", p=0.9, hp=1500, t60=0.02), 0.001, -3.0)]
        # the single case's upper partials (a second recorded ring cut, higher): the lone case is
        # otherwise one 1.6 kHz line
        L.append((damp(k.cut(RING, 6.127, 0.06, "a thrown .577 case ringing (upper partials)", p=0.29, hp=300), ring_t60 * 0.8),
                  0.009, -6.0))
    # landing behind the player: far and dull, early enough that it is over before the belt sound
    # starts (the partial reload: 0.27 s after the kick); its level is set after the limiter (shape)
    for i, t in enumerate(LAND[n]):
        land = fx.lowpass(damp(k.cut(RING, [5.337, 6.127][i], 0.12, "a thrown case landing behind", p=0.3, hp=300), 0.06), SR, 2600, 2)
        L.append((land, t, -14.0))
        L.append((knock([300, 520], [0.02, 0.015], rng=g), t, -17.0))
    return L


def extract(k):
    g = np.random.default_rng(302)
    # after the limiter: the landings sit about 19-21 dB under the kick, and end by about 0.36 s
    shp = [(0, 0), (0.22, -2), (0.26, -9), (0.33, -11), (0.38, -40), (0.41, -60)]
    return fx.mix(_kick(k, g, 2, 0.22), SR), dict(hit_s=0.0014, crest=10.0, bands=HEAVY_BANDS, win=(1.0, 15.0),
                                                   shape=shp, max_gr=12.0)


def eject1(k):
    g = np.random.default_rng(303)
    # after the limiter: the landing sits about 19 dB under the kick, and the file ends by about 0.33 s
    shp = [(0, 0), (0.2, -2), (0.23, -18), (0.29, -21), (0.33, -45), (0.36, -60)]
    return fx.mix(_kick(k, g, 1, 0.26, ring_p=0.21), SR), dict(hit_s=0.0014, crest=9.0, bands=HEAVY_BANDS, win=(1.0, 15.0),
                                                   shape=shp, max_gr=12.0)


def belt(k):
    g = np.random.default_rng(304)
    H = BELT
    L = [(rustle(0.13, g, lo=300, hi=4000, rate=70, a=0.02,
                 curve=[(0, 0), (0.02, 0.6), (0.1, 1.0), (0.13, 0.5)]), 0.0, -14.0),
         (scrape(0.1, 350, 1500, rng=g, grain=35, rough=0.6, a=0.03, r=0.02), 0.015, -17.0),   # leather creak
         (ring(1700, 0.12, rng=g, ratios=CASE577), H, 0.0), (clack(800, 0.03, rng=g), H, -6.0),
         (ring(1850, 0.1, rng=g, ratios=CASE577), H + 0.008, -3.0),
         (k.cut(GIZ, 9.017, 0.05, "the two rounds clicking together", p=0.6, hp=300, t60=0.02), H, -6.0),
         (smack(g, body=200, dur=0.05), H, -10.0),
         (rustle(0.1, g, lo=300, hi=4000, rate=60, a=0.01, curve=[(0, 0), (0.01, 1), (0.05, 0.45), (0.08, 0.12), (0.1, 0)]), H + 0.01, -16.0)]
    return fx.mix(L, SR), dict(hit_s=H + 0.0005, at_ms=120.0, crest=10.0, bands=HEAVY_BANDS, win=(1.0, 20.0))


def _load(k, g, n):
    L = [(scrape(SEAT, 1300, 4800, rng=g, grain=200, rough=0.6, a=0.01, r=0.003), 0.0, -18.0)]
    if n == 2:
        L.append((scrape(SEAT - 0.004, 1150, 4200, rng=g, grain=200, rough=0.6, a=0.01, r=0.003), 0.004, -19.0))
    for i in range(n):
        t, lv = SEAT + 0.012 * i, -3.0 * i
        # a rim landing on its ejector leg: the case is in the chamber, so its ring is damped short
        L += [(damp(k.cut(RING, [6.426, 5.174][i], 0.03, "a seated .577 case's damped ring", p=0.2, hp=300), 0.09), t, lv),
              (ring(1950 - 150 * i, 0.09, rng=g, ratios=CASE577), t, lv - 6),
              (clack(900 + 50 * i, 0.05, rng=g), t, lv - 2),
              (knock([200, 330], [0.03, 0.02], rng=g), t, lv - 6)]
    L.append((k.cut(GIZ, 9.398, 0.05, "a rim landing on the ejector leg", p=0.6, hp=300, t60=0.02), SEAT, -4.0))
    return L


def load2(k):
    g = np.random.default_rng(305)
    return fx.mix(_load(k, g, 2), SR), dict(hit_s=SEAT + 0.0005, at_ms=70.0, crest=10.0, bands=HEAVY_BANDS, win=(1.0, 25.0))


def load1(k):
    g = np.random.default_rng(306)
    return fx.mix(_load(k, g, 1), SR), dict(hit_s=SEAT + 0.0005, at_ms=70.0, crest=10.0, bands=HEAVY_BANDS, win=(1.0, 12.0))


def close(k):
    g = np.random.default_rng(307)
    L = [(k.cut(ANVIL, 0.0, 0.2, "the bolt snapping into the bites (steel)", p=0.5, hp=200, t60=0.06), 0.0, 0.0),
         (clack(400, 0.08, rng=g), 0.0, 0.0), (clack(820, 0.05, rng=g), 0.0, -4.0),
         (k.cut(LOG, 0.0, 0.09, "the walnut fore-end's clunk", p=0.75, hp=150, t60=0.05), 0.0, -3.0),
         (knock([140, 230], [0.04, 0.03], rng=g), 0.0, -3.0),
         (k.cut(TACK, 0.109, 0.1, "the bolt's catch", p=0.65, hp=300, t60=0.05), 0.0, -3.0),
         (k.cut(LOCK, 0.437, 0.1, "the top lever springing back to centre", p=0.7, hp=300, t60=0.04), 0.012, -7.0),
         (clack(1400, 0.03, rng=g), 0.012, -10.0),
         (damp(k.cut(ANVIL, 0.0, 0.4, "the barrels' fine steel ringing on after the lock", p=0.62, hp=300), 0.25), 0.004, -14.0),
         # the walnut stock and fore-end answering the slam: a damped wooden body under the ring
         (knock([210, 340, 560], [0.22, 0.16, 0.1], rng=g, exc_ms=2.0, exc_lp=1500), 0.002, -16.0)]
    return fx.mix(L, SR), dict(hit_s=0.002, crest=10.0, bands=HEAVY_BANDS, win=(1.0, 20.0))


MAKERS = {"elephant_open": open_, "elephant_extract": extract, "elephant_eject1": eject1, "elephant_belt": belt,
          "elephant_load2": load2, "elephant_load1": load1, "elephant_close": close}


if __name__ == "__main__":
    cli(MAKERS, "reload_elephant")
