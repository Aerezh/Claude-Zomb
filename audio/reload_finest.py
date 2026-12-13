#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): every audio/reload/* file now comes from ElevenLabs takes, audio/reloads_el.py
(same names, lengths and main-hit offsets). Kept for reference (its event table documents each hit's offset);
running it would overwrite its gun's files with the old library build. (Other scripts may still import its kit.)

THE FINEST's (Magnum Research BFR, .600 Nitro) reload foley for scripts/reloads/finest.gd, remade in
the PS2 style (the brief's section B, heavy-gun mechanism and floor-drop rows: close-miked library
foley, dry, the click on top with a low-mid clack under it; mono; written UNMASTERED at 48 kHz:
audio/ps2.py masters every file later at the reload folder's 22.05 kHz storage rate).
Identity (README): the .357's oiled steel, but huge and deep: the same kind of clicks pitched about
a third lower, bigger bodies (400-700 Hz), long heavy brass.

Every name finest.gd plays, and only those (all six; sfx.gd loads them as "r_finest_<event>"):

  event  plays at (finest.gd; c = the chamber's cycle start)    hit at  what it is / how it is built
  gate   0.13 s, -3 dB, jolt                                     0.000   the loading gate flipped open: its detent letting go
                                                                         (a hard steel click, the loudest moment) and the flap
                                                                         swinging out to its stop (30 ms)
  turn   c - 0.04, -12 dB, no jolt, once a chamber               0.000   the cylinder rolled by a fingertip: the BFR freewheels
                                                                         with the gate open, so NO detent clicks: the finger's
                                                                         touch at 0, then steel and brass whispering past the
                                                                         recoil shield (a friction swell peaking at 70 ms and
                                                                         easing off, with the cylinder's mass under it in a
                                                                         low band, released over its last 80-100 ms: 0.3 s)
  rod    c + 0.125, -3 dB, jolt (rod's tip meets the case at     0.070   the rod sliding back in its housing (the approach,
         c + 0.195)                                                      0-70 ms, quiet), the tip striking the case mouth at 70 ms
                                                                         (the loudest moment), the long case dragged out
                                                                         through the gate (brass on steel, to 0.15 s; the case's
                                                                         ring is the recorded metal piece), the rim
                                                                         clearing the gate (0.135 s), the rod eased back home
                                                                         with a dull knock (0.19 s = c + 0.315, the animation's
                                                                         rod-home at u 0.48)
  case   3D -10 dB, 15 m, 0.45 s after each case falls           0.000   one big empty .600 case landing: a deep brass clank
                                                                         with its ground knock, two bounces, a short roll (a
                                                                         recorded rattle)
  round  c + 0.465, -4 dB, no jolt (the rim tapped flush at      0.110   the nose finding the chamber (a small tick at 0), the
         c + 0.575)                                                      long brass "shink" of the round sliding down the
                                                                         chamber (the approach), the thumb tapping the rim flush at
                                                                         110 ms (the loudest moment): flesh and steel; the seated
                                                                         brass is held by the chamber walls (ring t60 0.13 s), the
                                                                         big steel cylinder and frame ring on under the blow
  shut   cs + 0.1, -1 dB, jolt                                   0.000   the gate pushed shut onto its detent (the loudest moment),
                                                                         the cylinder nudged round and its bolt dropping into a
                                                                         stop notch: one click at 90 ms (the script's lock kick at
                                                                         cs + 0.19)

Sources (lib/, sources.json; credits in audio/credits/reload_finest.json): clicks from the PD
"metal legs, guns and gizmos" recording, the PD mechanical tack and the CC0 SpaceJoe lock, pitched
down x0.55-0.65; the bolt's detent from the PD metal rotary knob; the steel strikes from the
blacksmith's anvil (CC BY 4.0, pitched x0.55-0.7 and damped short); the brass from the PD "ringing
light metal piece on a hard floor" (pitched x0.28-0.3: the 7.8/13.8 kHz partials of a small piece
become the 2.2/3.9 kHz of a 3-inch case); the rod's home knock and the case's ground knock from the
hollow log knocks (CC BY 4.0). Synthesised: the frame's low-mid clack (plate modes), slides and
friction, the thumb's flesh tap. The shared kit (cutting, synthesis, the finishing chain) lives in
audio/reload_revolver.py.

Targets missed (brief 2.0: one line each; measured on mastered copies, ps2check):
  gate   tail40 ~53 ms (60-250) and one "dry" bump at ~23 ms: a detent click and the flap's stop at
         30 ms; it rings no longer.
  turn   t20 ~140 ms, >6k ~0.6 %: a continuous friction swell (loud reference -12.8) voiced 0.14-6 kHz.
  rod    t20 ~135 ms, >6k ~1.8 %: the case's brass drag holds after the strike (loud reference -12.2).
  case   tail40 ~460 ms, 2-6k ~32 %: a 3-inch case's ring, two bounces and a roll (the "dry" bumps).
  round  t20 ~87 ms: the big steel cylinder and frame ring on under the blow (loud reference -13.5;
         the seated brass itself is damped short); attack at the hit ~3 ms: flesh and steel under
         the click; >6k ~0.5 %: a thumb on a rim has no air.
  shut   one "dry" bump: the bolt's notch click at 90 ms (the script's lock kick).

Usage:  python3 audio/reload_finest.py [--out DIR]   -> audio/reload/finest_*.ogg (6 files)
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import numpy as np  # noqa: E402
import ps2fx as fx  # noqa: E402
from reload_revolver import (SR, HEAVY_BANDS, FLOOR_BANDS, GIZ, TACK, LOCK, KNOB, RING, LOG, ANVIL,  # noqa: E402
                             clack, cli, damp, knock, ring, roll, scrape, smack)


def gate(k):
    g = np.random.default_rng(201)
    L = [(k.cut(LOCK, 0.437, 0.12, "the gate's detent letting go", p=0.6, hp=300, t60=0.06), 0.0, 0.0),
         (k.cut(TACK, 0.109, 0.1, "the gate's detent snap", p=0.62, hp=300, t60=0.05), 0.0, -4.0),
         (clack(520, 0.05, rng=g), 0.0, -2.0), (clack(1100, 0.035, rng=g), 0.0, -6.0),
         (knock([190, 300], [0.03, 0.02], rng=g), 0.0, -7.0),
         # the flap swinging out to its stop
         (k.cut(GIZ, 5.850, 0.06, "the gate flap reaching its stop", p=0.6, hp=300, t60=0.04), 0.03, -12.0),
         (clack(760, 0.05, rng=g), 0.03, -13.0)]
    return fx.mix(L, SR), dict(hit_s=0.0017, crest=13.0, bands=HEAVY_BANDS)


def turn(k):
    g = np.random.default_rng(202)
    L = [(k.cut(GIZ, 9.398, 0.05, "the fingertip's touch on the cylinder", p=0.55, hp=300, t60=0.02), 0.0, 0.0),
         (clack(600, 0.03, rng=g), 0.0, -4.0),
         # steel and brass whispering past the recoil shield: a friction swell that eases off, the
         # finger's push uneven (rough stick-slip, slow), with the cylinder's mass under it (low band)
         (scrape(0.3, 700, 3800, rng=g, grain=30, rough=0.45,
                 curve=[(0, 0), (0.02, 0.55), (0.07, 1.0), (0.12, 0.8), (0.18, 0.55), (0.23, 0.25), (0.27, 0.08), (0.3, 0)]),
          0.004, -5.0),
         (scrape(0.22, 2000, 6000, rng=g, grain=25, rough=0.35,
                 curve=[(0, 0), (0.03, 0.7), (0.1, 0.55), (0.16, 0.2), (0.22, 0)]), 0.02, -12.0),
         (scrape(0.28, 140, 600, rng=g, grain=20, rough=0.3,
                 curve=[(0, 0), (0.03, 0.8), (0.08, 1.0), (0.17, 0.5), (0.24, 0.12), (0.28, 0)]), 0.006, -6.0)]
    # after the limiter: an exponential release of the last 80-100 ms (the limiter cannot square it off)
    shp = [(0, 0), (0.17, 0), (0.22, -8), (0.27, -24), (0.31, -45), (0.33, -60)]
    return fx.mix(L, SR), dict(hit_s=0.0018, crest=10.5, crest_min=10.0, bands=HEAVY_BANDS, win=(1.0, 250.0),
                               shape=shp, max_gr=12.0)


def rod(k):
    g = np.random.default_rng(203)
    H = 0.07
    L = [(k.cut(GIZ, 15.683, 0.05, "the ejector knob taken back", p=0.6, hp=300, t60=0.02), 0.0, -20.0),
         (scrape(0.07, 900, 4000, rng=g, grain=150, rough=0.6, a=0.015, r=0.005), 0.002, -20.0),
         # the rod's tip on the case mouth
         (clack(560, 0.07, rng=g), H, 0.0), (clack(1150, 0.05, rng=g), H, -5.0),
         (k.cut(ANVIL, 0.0, 0.22, "the rod's tip striking the case (steel)", p=0.7, hp=300, t60=0.06), H, -3.0),
         (k.cut(GIZ, 5.929, 0.07, "the rod's strike click", p=0.55, hp=300, t60=0.03), H, -3.0),
         (knock([170, 280], [0.035, 0.025], rng=g), H, -5.0),
         # the long case dragged out through the gate: brass on steel, the case ringing in the chamber
         (scrape(0.08, 1200, 4500, rng=g, grain=300, rough=0.6, a=0.004, r=0.03), H + 0.006, -6.0),
         (damp(k.cut(RING, 6.426, 0.2, "the long case ringing as it is dragged", p=0.29, hp=300), 0.2), H + 0.004, -7.0),
         (ring(1900, 0.2, rng=g), H + 0.004, -9.0), (ring(1150, 0.18, rng=g), H + 0.004, -12.0),
         (ring(2350, 0.08, rng=g), 0.135, -12.0),
         (scrape(0.045, 900, 3500, rng=g, grain=120, rough=0.5, a=0.01, r=0.02), 0.15, -20.0),
         # the rod home
         (clack(480, 0.05, rng=g), 0.19, -15.0),
         (k.cut(LOG, 0.0, 0.08, "the rod knocking home", p=1.1, hp=200, t60=0.04), 0.19, -17.0)]
    return fx.mix(L, SR), dict(hit_s=H + 0.0015, at_ms=70.0, crest=9.0, bands=HEAVY_BANDS, win=(1.0, 50.0))


def case(k):
    g = np.random.default_rng(204)
    L = [(damp(k.cut(RING, 6.426, 0.18, "the big .600 case clanking on the ground", p=0.28, hp=300), 0.45), 0.0, 0.0),
         (clack(380, 0.04, rng=g), 0.0, -3.0), (knock([160, 260], [0.035, 0.025], rng=g), 0.0, -5.0),
         (k.cut(LOG, 0.0, 0.08, "the case's ground knock", p=0.9, hp=200, t60=0.04), 0.0, -6.0),
         (damp(k.cut(RING, 5.174, 0.12, "the case bouncing", p=0.3, hp=300), 0.3), 0.14, -6.0),
         (clack(400, 0.03, rng=g), 0.14, -10.0),
         (damp(k.cut(RING, 5.123, 0.1, "the case bouncing", p=0.31, hp=300), 0.2), 0.23, -12.0)]
    L.append((roll(k, 0.22, g, p=0.7, use="the big case rolling to rest"), 0.26, -17.0))
    return fx.mix(L, SR), dict(hit_s=0.0035, crest=9.0, bands=FLOOR_BANDS, win=(1.0, 60.0))


def round_(k):
    g = np.random.default_rng(205)
    H = 0.11
    L = [(ring(2600, 0.04, rng=g), 0.0, -18.0),
         (scrape(0.10, 1200, 5000, rng=g, grain=60, rough=0.4,
                 curve=[(0, 0), (0.01, 0.6), (0.06, 1.0), (0.095, 0.9), (0.1, 0)]), 0.005, -5.0),
         (scrape(0.10, 400, 1500, rng=g, grain=40, rough=0.4,
                 curve=[(0, 0), (0.015, 0.5), (0.07, 1.0), (0.1, 0)]), 0.006, -9.0),
         (ring(2000, 0.12, rng=g) * 0.4, 0.006, -22.0),
         # the thumb taps the rim flush: a seated round is damped by the chamber walls (short ring)
         (smack(g, body=220, dur=0.06), H, -7.0),
         (clack(700, 0.1, rng=g), H, 0.0), (clack(1300, 0.06, rng=g), H, -4.0),
         (damp(k.cut(RING, 6.426, 0.15, "the rim seating: the case's damped ring", p=0.29, hp=300), 0.13), H, -4.0),
         (ring(2200, 0.13, rng=g), H, -9.0), (ring(1250, 0.13, rng=g), H, -11.0),
         # the blow goes into the big steel cylinder and frame, which ring on briefly (steel, not
         # the seated brass: the brass is held by the chamber walls)
         (k.cut(ANVIL, 0.0, 0.3, "the cylinder and frame ringing under the thumb's blow (steel)", p=0.6, hp=300, t60=0.22), H, -3.0),
         (knock([300, 520, 860], [0.2, 0.15, 0.1], rng=g), H, -6.0),
         (k.cut(GIZ, 16.540, 0.06, "the rim seating flush", p=0.6, hp=300, t60=0.03), H, -5.0)]
    shp = [(0, 0), (0.19, 0), (0.24, -10), (0.28, -30), (0.31, -60)]
    return fx.mix(L, SR), dict(hit_s=H + 0.001, at_ms=110.0, crest=9.0, crest_min=7.0, bands=HEAVY_BANDS, win=(1.0, 40.0),
                               shape=shp, max_gr=14.0)


def shut(k):
    g = np.random.default_rng(206)
    L = [(k.cut(ANVIL, 0.0, 0.2, "the gate shut onto its detent (steel)", p=0.55, hp=300, t60=0.05), 0.0, 0.0),
         (clack(450, 0.06, rng=g), 0.0, 0.0), (clack(950, 0.04, rng=g), 0.0, -5.0),
         (k.cut(TACK, 0.109, 0.1, "the gate's detent catching", p=0.6, hp=300, t60=0.05), 0.0, -4.0),
         (knock([170, 270], [0.03, 0.02], rng=g), 0.0, -5.0),
         (scrape(0.06, 900, 3500, rng=g, grain=100, rough=0.5, a=0.01, r=0.01), 0.025, -22.0),
         (k.cut(KNOB, 6.292, 0.07, "the cylinder bolt dropping into its stop notch", p=0.8, hp=300, t60=0.05), 0.09, -9.0),
         (clack(1000, 0.05, rng=g), 0.09, -12.0)]
    return fx.mix(L, SR), dict(hit_s=0.0018, crest=11.0, bands=HEAVY_BANDS)


MAKERS = {"finest_gate": gate, "finest_turn": turn, "finest_rod": rod, "finest_case": case,
          "finest_round": round_, "finest_shut": shut}


if __name__ == "__main__":
    cli(MAKERS, "reload_finest")
