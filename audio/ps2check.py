#!/usr/bin/env python3
"""
ps2check: check remade sound files against the PS2 sound brief (brief.md, sections 2-4).

  python3 audio/ps2check.py <category> <files...> [--png out.png] [--json out.json]
                            [--folder F | --rel folder/name] [--master | --as-is] [--hit-at ev=sec ...]

For each file it prints the metrics, the brief's targets for that file's row with PASS/FAIL per
target, and the loudness against the file it replaces (audio/ps2_ref_levels.json, the snapshot of
every sound before the remake). Then group checks over the files given together (variants differ:
cross-correlation <= 0.90; level spread <= 2 dB, guns 1.5 dB; gun centroids within +-20 % of the
median). Exit status 1 if any HARD check failed.

  category   guns | reload (reload-a..d) | impacts | ui | world | loops | voices (zombie, screams) |
             ambience (amb-industrial, amb-nature, factory, forest, mine) | all. It tells the checker
             which folders a bare file name may belong to; the targets always come from the file's
             own row (sawbow_fire is checked as a gun, sawbow_whirr as a loop, whatever the category).
  files      the new renders (any rate, .ogg/.wav). Each file's game name is its parent folder plus
             its stem ("guns/pistol_0") when the parent is a game folder; otherwise the stem is looked
             up in the category's folders (use --folder or --rel when that is ambiguous).
  mastering  metrics are measured on the MASTERED file (brief 2.0). By default a file whose rate is
             not 32 kHz is treated as an unmastered render and mastered to a temporary copy with
             ps2.master (storage rate, VAG, Gaussian droop, then the container the game loads: 16-bit
             PCM .wav for one-shots, Vorbis for loops); a 32 kHz file is taken as already mastered. --master forces mastering a copy, --as-is forces measuring the file as given.
  --png      spectrograms of each new (mastered) file above the old file it replaces: each pair on
             one time axis, every panel on one frequency scale (split into out.png, out_2.png ...
             beyond 8 pairs).
  --json     every number and verdict, machine-readable.
  --hit-at   override a reload sync offset (seconds into the sound): --hit-at ak_in=0.17.
             By default the offsets are read from scripts/reloads/*.gd (the hit_at argument of each
             _snd/_at/_rsnd_at call) and fall back to the brief's table.

HARD checks (brief 2.0, 4.1): known name; channels; duration; <80 Hz share under the row's cap;
hf_excess(store) <= -55 dB and bw40 <= 0.6 x store (store < 32 kHz); one-shots: leading silence
<= 10 ms (swells: <= the row's minimum attack), trailing silence <= 20 ms, last 10 ms <= -60 dB re
peak; the mix rule (|L - L_ref| <= 1.5 dB, E1 files on Lbar; a mono file against a stereo
reference, or the reverse, is compared as Godot plays it: mono = both speakers, +3.01 dB) and the
peak (<= -0.1 dBFS; class M also within the reference's -1.5 (- E1drop) .. +1.5 dB); loops:
seam jump <= 1.0, level step <= 1.0 dB, length a multiple of 40 ms and within +-50 % of today's,
no fade at the ends, stereo beds L/R correlation < 0.5; automatics t20 <= the fire interval;
reload sync; the explosion's 0.5x pitch test.
TARGETS (aim; out of range needs a one-line reason in the generator header): attack, t20, tail40,
band shares, centroid, crest100, the row's peak range, dry/slap, gun centroid spread.
FLAGS (look at it): the white-noise tell (envelope_range < 4 dB on the unmastered render).
"""
import argparse
import glob
import json
import os
import re
import sys
import tempfile
import warnings

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True       # keep audio/ free of __pycache__ (it is a Godot resource folder)
import ps2  # noqa: E402
import ps2fx as fx  # noqa: E402

PROJECT = fx.PROJECT
FOLDERS = ["guns", "reload", "zombie", "screams", "ambience", "factory", "forest", "mine", "sfx", "slaughter"]
CATS = {
    "guns": ["guns", "sfx", "reload"], "reload": ["reload", "sfx"], "reload-a": ["reload"], "reload-b": ["reload"],
    "reload-c": ["reload"], "reload-d": ["reload"], "impacts": ["sfx", "reload"], "ui": ["sfx"], "world": ["sfx"],
    "loops": ["sfx", "ambience", "factory", "forest", "mine", "reload"], "voices": ["zombie", "screams"],
    "zombie": ["zombie"], "screams": ["screams"], "ambience": ["ambience", "factory", "forest", "mine"],
    "amb-industrial": ["ambience", "factory"], "amb-nature": ["forest", "mine"], "factory": ["factory"],
    "forest": ["forest"], "mine": ["mine"], "slaughter": ["slaughter"], "all": FOLDERS,
}

# ------------------------------------------------------------ the brief's target rows
# r(dur, attack, t20, tail40, b80, b250, b2k, b6k, bhi, centroid, crest100): each a (lo, hi) pair, None
# for "no target"; lo or hi None = open. "0" in the brief = (None, 0.5).


def R(sec, name, dur, attack, t20, tail40, b80, b250, b2k, b6k, bhi, centroid, crest, **kw):
    row = dict(sec=sec, row=name, dur=dur, attack=attack, t20=t20, tail40=tail40, b80=b80, b250=b250, b2k=b2k,
               b6k=b6k, bhi=bhi, centroid=centroid, crest100=crest, ch={1}, loop=False, reverb="dry")
    row.update(kw)
    if "b80cap" not in row:
        row["b80cap"] = (b80[1] if b80 and b80[1] is not None else 15.0)
    a = row["attack"]
    row["swell"] = bool(a and a[0] is not None and a[0] >= 40)
    return row


Z = (None, 0.5)        # the brief's "0"


def le(v):
    return (None, v)


GUNS = {
    "pistol": R("A", "pistol", (.35, .6), le(1), (60, 140), (200, 500), (3, 15), (12, 30), (40, 65), (8, 22), (.3, 3), (700, 1500), (5, 8), interval_ms=150),
    "rifle": R("A", "rifle (AR-7)", (.3, .55), le(1), (50, 95), (200, 450), (3, 12), (12, 28), (40, 65), (10, 24), (.3, 3), (800, 1700), (5, 8), interval_ms=97),
    "m16": R("A", "m16", (.3, .55), le(1), (40, 60), (200, 450), (3, 12), (12, 28), (40, 65), (10, 24), (.3, 3), (800, 1700), (5, 8), interval_ms=63),
    "sentry": R("A", "sentry", (.25, .5), le(1), (40, 110), (150, 350), (2, 10), (10, 25), (45, 65), (12, 28), (.5, 4), (1000, 2000), (5, 8), interval_ms=120),
    "ak": R("A", "ak", (.4, .7), le(1), (60, 95), (250, 550), (8, 20), (18, 35), (38, 58), (6, 15), (.2, 2), (550, 1100), (5, 8), interval_ms=100),
    "mg": R("A", "mg", (.4, .7), le(1), (50, 80), (250, 550), (8, 22), (20, 38), (35, 55), (5, 14), (.2, 2), (450, 1000), (5, 8), interval_ms=85),
    "revolver": R("A", "revolver", (.6, 1.1), le(1), (100, 220), (500, 900), (8, 20), (18, 35), (35, 55), (6, 15), (.2, 2), (550, 1100), (5, 8)),
    "shotgun": R("A", "shotgun", (.7, 1.2), le(1.5), (120, 260), (600, 1000), (10, 22), (20, 38), (35, 55), (4, 12), (.2, 2), (450, 950), (5, 8)),
    "finest": R("A", "finest", (.9, 1.5), le(1.5), (150, 320), (700, 1300), (12, 28), (25, 42), (28, 45), (3, 10), le(2), (350, 750), (5, 8)),
    "elephant": R("A", "elephant", (1.0, 1.6), le(1.5), (180, 300), (800, 1400), (12, 30), (25, 42), (25, 42), (3, 10), le(2), (300, 700), (5, 8)),
    "gl": R("A", "gl (hollow thoomp)", (.4, .8), le(3), (70, 160), (250, 600), (10, 28), (30, 48), (25, 45), (2, 8), le(1.5), (300, 700), (6, 9)),
    "rpg": R("A", "rpg (crack + whoosh)", (.8, 1.4), le(3), (200, 500), (600, 1200), (8, 22), (18, 35), (35, 55), (6, 16), (.5, 3), (500, 1200), (6, 9)),
}
for _g in GUNS.values():
    _g.update(peak=(-1.0, -0.1), reverb="slap")
SAWBOW_FIRE = R("A", "sawbow_fire", (.3, .8), le(2), (60, 200), (250, 700), le(8), (10, 28), (40, 60), (12, 30), (1, 6), (900, 2200), (7, 11), peak=(-1.0, -0.1), reverb="slap")
EXPLOSION = R("A", "explosion", (1.6, 2.6), le(3), (250, 600), (1200, 2300), (10, 25), (28, 45), (30, 45), (3, 10), le(2), (350, 800), (4, 7), peak=(-1.0, -0.1), reverb="slap", pitch_test=True)

MECH = R("B", "mechanism event", (.08, .5), le(2), (15, 70), (60, 250), le(4), (5, 22), (35, 60), (20, 45), (2, 10), (1500, 3500), (9, 15), at_hit=True)
MECH_SLIDE = dict(MECH, row="mechanism event (slide/rack)", dur=(.08, .7))
HEAVY = dict(MECH, row="heavy-gun mechanism", b250=(5, 30), centroid=(1000, 2500))
HEAVY_SLIDE = dict(HEAVY, row="heavy-gun mechanism (slide/rack)", dur=(.08, .7))
HAND = R("B", "hand and cloth", (.15, .5), (5, 30), (40, 150), (120, 350), le(4), (8, 25), (45, 65), (15, 35), (1, 6), (900, 2200), (8, 13))
HAND_DRAW = dict(HAND, row="hand and cloth (draw)", dur=(.15, .7))
FLOOR = R("B", "floor drop", (.2, .6), le(2), (30, 100), (150, 400), le(8), (15, 35), (40, 60), (10, 25), (1, 5), (700, 1800), (9, 14), at_hit=True)
EMPTY = R("B", "sfx/empty (dry-fire click)", (.03, .08), le(1), (5, 20), (20, 60), Z, le(3), (25, 50), (45, 70), (3, 12), (2000, 4000), (10, 15))
PUMP = R("B", "sfx/pump (action cycle)", (.3, .6), le(2), (15, 60), (100, 300), le(4), (5, 20), (35, 60), (25, 45), (2, 10), (1500, 3500), (10, 15))

IMPACT = {
    "hit": R("C", "hit (thud + squelch)", (.1, .25), le(3), (25, 70), (80, 220), le(8), (18, 38), (40, 62), (6, 16), le(4), (500, 1200), (7, 11)),
    "headshot": R("C", "headshot", (.2, .5), le(2), (40, 120), (150, 400), le(6), (12, 28), (40, 60), (12, 28), (1, 6), (900, 2000), (7, 11)),
    "sawbow_cut": R("C", "sawbow_cut", (.3, .8), le(5), (80, 250), (250, 700), le(6), (10, 25), (40, 60), (15, 30), (2, 8), (1000, 2500), (8, 12)),
    # sawbow_clang: a long ring (brief C, changed after the toolkit tests: the first row, t20 60-200 ms and crest100
    # 10-15, could not reach today's Mmax -7.9 at -0.1 dBFS by ~6 dB)
    "sawbow_clang": R("C", "sawbow_clang (ringing blade)", (.5, 1.2), le(2), (300, 800), (600, 1150), le(4), (5, 15), (30, 50), (30, 50), (3, 10), (1800, 3500), (6, 9)),
    "swipe": R("C", "swipe (fwoosh)", (.18, .4), (40, 120), (60, 160), (120, 300), le(3), (4, 14), (45, 70), (15, 35), (1, 8), (900, 2200), (6, 10)),
    "hurt": R("C", "hurt (grunt + thud)", (.25, .6), (5, 30), (120, 300), (250, 600), le(6), (12, 30), (55, 75), (5, 15), le(2), (500, 1100), (7, 10)),
    "step": R("C", "step (boot on snow/dirt)", (.08, .2), le(5), (20, 60), (60, 150), le(8), (25, 45), (40, 60), (5, 15), le(3), (300, 900), (8, 12)),
}

UI = {
    "click": R("D", "click", (.015, .06), le(1), None, le(80), None, None, (30, 60), (30, 60), le(10), (1500, 3500), (8, 14)),
    "good": R("D", "good", (.12, .3), le(2), None, (120, 400), None, None, (45, 70), (15, 35), None, (1000, 2500), (8, 12)),
    "perfect": R("D", "perfect", (.25, .6), le(2), None, (300, 700), None, None, None, (25, 45), (3, 10), (1500, 3000), (8, 12)),
    "bad": R("D", "bad", (.2, .45), le(5), None, (200, 450), None, (25, 45), (45, 65), None, None, (300, 800), (6, 10)),
    "buy": R("D", "buy", (.3, .8), le(2), None, (300, 800), None, None, (30, 50), (35, 55), (3, 10), (2000, 4000), (10, 15)),
    "reload": R("D", "reload (generic refill)", (.3, .6), le(2), None, (100, 300), le(4), None, (35, 60), (25, 45), None, (1500, 3500), (10, 15)),
    "wave": R("D", "wave (bell/gong stinger)", (2.5, 5), le(5), None, (2000, 4500), le(10), (20, 40), (45, 65), (3, 12), None, (350, 900), (6, 10), ch={1, 2}, reverb="baked"),
    "clear": R("D", "clear (cadence stinger)", (2, 3.5), (5, 60), None, (1500, 3000), None, (15, 35), (50, 70), (4, 12), None, (400, 1200), (8, 12), ch={1, 2}, reverb="baked"),
}

WORLD = {
    "door": R("E", "door (creak + latch)", (.6, 1.5), (5, 60), (150, 500), (500, 1400), le(5), (10, 25), (55, 75), (5, 15), le(3), (600, 1300), (8, 12)),
    "build": R("E", "build (1-3 knocks)", (.15, .6), le(2), (20, 60), (100, 300), le(8), (25, 45), (40, 60), (4, 12), le(2), (400, 1000), (8, 12)),
    "break": R("E", "break (crash + debris)", (.8, 2.0), le(5), (150, 400), (700, 1800), (3, 12), (15, 30), (40, 60), (10, 25), (1, 6), (900, 2000), (7, 10)),
    "shell": R("E", "shell (casing tink)", (.08, .35), le(1), (10, 40), (60, 250), Z, Z, (5, 20), (55, 80), (8, 25), (3000, 6000), (10, 16)),
}


def L_(name, ch, today_s, b80, b250, b2k, b6k, bhi, centroid, corr=None):
    return R("F", name, None, None, None, None, b80, b250, b2k, b6k, bhi, centroid, None, ch=ch, loop=True,
             today_s=today_s, corr_max=corr, reverb="bed")


LOOPS = {
    "sfx/wind": L_("wind (default bed)", {1, 2}, 8, None, (10, 25), (50, 70), (10, 25), None, (500, 1500)),
    "sfx/embers": L_("embers", {1}, 4, None, None, None, (30, 50), None, (1500, 3500)),
    "sfx/flies": L_("flies", {1}, 6, None, (20, 40), (45, 65), (5, 15), None, (500, 1000)),
    "ambience/furnace_loop": L_("furnace_loop", {2}, 48, le(40), (30, 50), (15, 35), le(5), None, (120, 400), corr=0.5),
    "factory/factory_loop": L_("factory_loop", {2}, 16, le(30), (30, 50), (20, 40), (3, 10), None, (200, 600), corr=0.5),
    "factory/blast_hum": L_("blast_hum", {1}, 8, le(30), (30, 50), (15, 35), None, None, (150, 500)),
    "factory/crucible": L_("crucible", {1}, 6, le(20), (30, 50), (25, 45), None, None, (200, 600)),
    "forest/forest_wind": L_("forest_wind", {2}, 40, None, None, (50, 70), (25, 40), le(5), (1200, 2500), corr=0.5),
    "mine/wind_loop": L_("mine wind_loop", {1, 2}, 60, None, (20, 40), (50, 70), None, None, (250, 700)),
    "reload/sawbow_whirr": L_("sawbow_whirr", {1}, 1.2, None, None, None, None, None, (1500, 3000)),
    # --- slaughter (new loops: "new" = the length check uses today_s, not the aliased reference's length)
    "slaughter/bed_loop": dict(L_("slaughter bed_loop (duct drone)", {2}, 60, le(40), (40, 80), (12, 55), le(5), None, (130, 600), corr=0.5), new=True),
    "slaughter/flies_swarm_loop": dict(L_("flies_swarm_loop", {1}, 20, None, (3, 45), (50, 95), le(8), None, (400, 1200)), new=True),
    "slaughter/lamp_buzz_loop": dict(L_("lamp_buzz_loop", {1}, 16, None, (10, 40), (55, 85), le(8), None, (600, 1600)), new=True),   # (16 s since slaughterhouse_el.py: two 8 s cycles, so a stutter does not repeat every 8 s)
    "slaughter/flies_loop": dict(L_("flies_loop (carcass flies)", {1}, 12.72, None, (3, 45), (50, 95), le(8), None, (400, 1200)), new=True),   # (slaughterhouse_el.py: as the swarm's row)
}

VOICE = {
    "zmoan": R("G", "zmoan", (1.5, 3.0), (80, 300), "sustained", "end", le(5), (15, 35), (50, 75), (3, 12), le(2), (450, 900), (9, 14)),
    "zsnarl": R("G", "zsnarl", (.5, 1.4), (10, 60), (150, 500), (300, 1000), le(4), (10, 28), (50, 70), (8, 20), le(3), (700, 1400), (9, 13)),
    "zshriek": R("G", "zshriek", (.6, 1.6), (20, 80), (300, 900), (500, 1400), le(2), (3, 12), (35, 55), (25, 45), (1, 6), (1500, 3000), (8, 12)),
    "zroar": R("G", "zroar", (1.0, 2.2), (30, 150), (400, 1200), (800, 1800), le(6), (18, 35), (50, 70), (5, 15), le(3), (500, 1000), (8, 12)),
    "zpain": R("G", "zpain", (.25, .8), (5, 30), (80, 300), (200, 700), le(4), (12, 30), (55, 75), (5, 15), le(2), (600, 1200), (8, 12)),
    "zdeath": R("G", "zdeath", (.8, 2.0), (10, 80), (300, 900), (700, 1800), le(5), (15, 32), (55, 75), (3, 12), le(2), (400, 900), (9, 13)),
    "sblink": R("G", "sblink (Shade blink pop)", (.6, 1.6), le(5), (150, 700), (400, 1400), le(15), (25, 45), (35, 55), (4, 12), le(2), (300, 800), (8, 13), pitch_info=0.45),
    "swhisper": R("G", "swhisper", (1.2, 2.5), (50, 300), "sustained", "end", Z, le(5), (30, 55), (30, 50), (5, 15), (1500, 3500), (10, 15)),
    "shiss": R("G", "shiss", (.8, 1.5), (20, 100), (300, 900), (600, 1400), Z, le(3), (10, 30), (40, 60), (15, 35), (3000, 6000), (8, 12)),
}
SCREAM = R("H", "distant scream (baked)", (2.5, 6.0), (50, 400), None, (1500, 3500), Z, (3, 12), (70, 90), (5, 15), le(1), (700, 1300), (9, 14), reverb="baked")


def I_(name, dur, attack, b80, b250, b2k, b6k, bhi, centroid, crest=(8, 14), ch={1}, cap=None):
    kw = dict(ch=ch, reverb="baked")
    if cap is not None:
        kw["b80cap"] = cap
    return R("I", name, dur, attack, None, None, b80, b250, b2k, b6k, bhi, centroid, crest, **kw)


AMB = {
    "ambience/grind": I_("grind", (2, 4), (100, 800), None, (10, 30), (45, 70), (8, 20), None, (700, 1800)),
    "ambience/strain": I_("strain", (1.5, 3.5), (200, 1000), le(20), (30, 50), (30, 50), None, None, (200, 600)),
    "ambience/clank": I_("clank", (.8, 2.5), le(5), le(20), (20, 35), (35, 55), None, None, (300, 900), crest=(10, 16)),
    "factory/steam": dict(I_("steam (burst)", (.8, 2.0), (10, 80), None, None, (15, 30), (25, 45), (15, 35), (3000, 6000)), reverb="slap", noise_flag=True),
    "forest/crow": I_("crow", (.6, 2.5), (10, 30), None, None, (65, 85), (10, 30), None, (1000, 2000)),
    "forest/creak": I_("forest creak", (.8, 3.0), (50, 400), None, (15, 35), (55, 75), None, None, (300, 900)),
    "forest/gust": I_("gust", (3.5, 7), (600, 2000), None, None, (55, 75), (20, 35), None, (800, 2000), crest=None, ch={2}),
    "mine/drip": I_("drip", (.6, 1.8), le(2), None, None, (60, 80), (15, 30), None, (1200, 2500), crest=(10, 16)),
    "mine/pebble": I_("pebble", (.8, 2.5), le(2), None, None, None, (50, 75), None, (2000, 3500), crest=(10, 16)),
    "mine/rockfall_near": I_("rockfall_near", (2.5, 4.5), le(5), le(25), (25, 40), (25, 40), (8, 18), None, (400, 1200)),
    "mine/rockfall_far": I_("rockfall_far", (2.5, 4.5), (20, 300), le(40), (45, 65), None, None, None, (120, 300)),
    "mine/howl": I_("howl", (3, 6), (300, 2000), None, None, None, None, None, (400, 900), crest=None),
    "mine/whisper": I_("mine whisper", (1.5, 3.5), (50, 400), None, None, None, None, None, (800, 2500), crest=None),
    "mine/creak": I_("mine creak (pit prop)", (1, 3), (50, 400), None, (30, 60), (35, 60), None, None, (200, 600)),
    # --- slaughter: the slaughterhouse (audio/slaughterhouse.py; new sounds: their own rows, references via ps2fx.REF_ALIAS)
    "slaughter/squeal_far": I_("squeal_far (far pig squeal, baked hall)", (2, 4.5), le(1000), le(3), le(8), (80, 99), (1, 20), Z, (900, 1800), crest=None),
    "slaughter/squeal_near": I_("squeal_near (close pig squeal)", (1.5, 3), le(80), le(3), le(8), (65, 92), (8, 35), le(5), (1100, 2600), crest=None),
    "slaughter/grunt": I_("grunt (pig grunts + snorts)", (.6, 2.5), le(30), le(12), (30, 70), (25, 65), le(5), le(3), (250, 700), crest=None),
    "slaughter/chain": I_("chain (hook trolley on a rail)", (1.5, 3), le(10), le(8), le(10), (45, 92), (8, 40), le(5), (800, 2200), crest=None),
    "slaughter/creak": I_("creak (gambrel hook)", (1, 3), (20, 400), le(3), le(8), (80, 100), le(5), le(3), (350, 900), crest=None),
    "slaughter/drip": I_("drip (blood into a pool)", (.5, 2.0), le(3), None, le(8), (80, 100), le(15), None, (500, 1500), crest=(8, 14)),
    "slaughter/machine": I_("machine (far dead machinery)", (2, 5), le(900), le(70), (1, 75), (5, 80), le(15), Z, (100, 1200), crest=None),
    "slaughter/ice": I_("ice (freezer ticks and creaks)", (.4, 1.5), le(3), None, None, None, None, None, (250, 5000), crest=None),
    "slaughter/step_tile": R("C", "step_tile (boot on wet tile)", (.1, .3), le(3), (10, 110), (40, 200), le(8), le(30), (40, 90), (3, 30), le(8), (800, 2500), (9, 15)),
    "slaughter/step_grate": R("C", "step_grate (boot on steel grating)", (.15, .35), le(3), (40, 200), (100, 300), le(8), le(25), (50, 90), (5, 40), le(5), (800, 2200), (9, 15)),
}

FLOOR_EV = {"drop", "land", "landfull", "case", "capland"}
HAND_EV = {"pouch", "pat", "grab", "grip", "cloth", "hook", "unhook", "enter", "stirrup", "draw", "lay"}
SLIDE_EV = {"rack", "pump", "back", "pull"}
HEAVY_GUNS = {"ak", "elephant", "finest", "rpg"}

# reload sync offsets from the brief (fallback when the scripts can't be parsed)
BRIEF_HIT = {"ak_in": .17, "ak_home": .03, "m16_out": .0765, "m16_in": .072, "pistol_out": .05, "pistol_drop": .045,
             "laser_in": .06, "shotgun_back": .085, "shotgun_close": .075, "rifle_seat": .06, "rifle_seathard": .06,
             "rifle_hook": .03, "rifle_pull": .03, "rifle_home": .025, "finest_rod": .07, "finest_round": .11,
             "revolver_close": .04, "revolver_twist": .02, "rpg_clock": .05, "rpg_cock": .08, "sawbow_home": .12,
             "sawbow_grab": .06}


def _key(rel):
    rel = rel.replace("\\", "/")
    return rel[:-4] if rel.endswith((".ogg", ".wav")) else rel


def row_for(rel):
    """The brief's target row for a game file ("guns/pistol_0", "reload/ak_in", "sfx/hit", ...), or None."""
    k = _key(rel)
    folder, name = k.split("/", 1)
    if k in LOOPS:
        return LOOPS[k]
    base = re.sub(r"_\d+$", "", name)
    if folder == "guns":
        return GUNS.get(base)
    if folder == "sfx":
        if base == "explosion":
            return EXPLOSION
        if base == "empty":
            return EMPTY
        if base == "pump":
            return PUMP
        for T in (IMPACT, UI, WORLD):
            if base in T:
                return T[base]
        return None
    if folder == "reload":
        if name == "sawbow_fire":
            return SAWBOW_FIRE
        if name in ("sawbow_cut", "sawbow_clang"):
            return IMPACT[name]
        model, _, ev = name.partition("_")
        evb = re.sub(r"\d+$", "", ev)
        if evb in FLOOR_EV:
            return FLOOR
        if evb in HAND_EV:
            return HAND_DRAW if evb == "draw" else HAND
        heavy = model in HEAVY_GUNS or (model == "sawbow" and evb in ("latch", "home"))
        slide = evb in SLIDE_EV
        return (HEAVY_SLIDE if slide else HEAVY) if heavy else (MECH_SLIDE if slide else MECH)
    if folder == "zombie":
        return VOICE.get(base)
    if folder == "screams":
        return SCREAM
    return AMB.get(folder + "/" + base)


# ------------------------------------------------------------ reload sync offsets from the scripts

def _split_args(s):
    out, depth, cur, q = [], 0, "", None
    for ch in s:
        if q:
            cur += ch
            if ch == q:
                q = None
            continue
        if ch in "\"'":
            q = ch
            cur += ch
        elif ch in "([{":
            depth += 1
            cur += ch
        elif ch in ")]}":
            if depth == 0:
                break
            depth -= 1
            cur += ch
        elif ch == "," and depth == 0:
            out.append(cur.strip())
            cur = ""
        else:
            cur += ch
    if cur.strip():
        out.append(cur.strip())
    return out


def hit_offsets():
    """{"reload/<model>_<ev>": set of hit_at seconds} parsed from scripts/reloads/*.gd and weapon_rig.gd."""
    tab = {}

    def add(model, ev, v):
        tab.setdefault("reload/%s_%s" % (model, ev), set()).add(round(float(v), 4))
    for gd in sorted(glob.glob(os.path.join(PROJECT, "scripts", "reloads", "*.gd"))):
        model = os.path.basename(gd)[:-3]
        txt = open(gd).read()
        consts = {m.group(1): float(m.group(2)) for m in re.finditer(r"const\s+(\w+)\s*:?=\s*(-?[\d.]+)", txt)}

        def val(tok):
            try:
                return float(tok)
            except ValueError:
                return consts.get(tok)
        for ln in txt.splitlines():
            s = ln.strip()
            if s.startswith(("func", "static func", "#")):
                continue
            for m in re.finditer(r"(?<![\w.])(r\._rsnd_at|r\._rsnd|_snd|_at)\(", s):
                args = _split_args(s[m.end():])
                fn = m.group(1)
                lits = lambda a: re.findall(r'"([a-z0-9_]+)"', a)
                if fn == "_snd" and len(args) >= 5 and args[0] == "r":
                    evs, h = lits(args[1]), val(args[4])
                elif fn == "_at" and len(args) >= 6 and args[0] == "r" and args[2].startswith('"'):
                    evs, h = lits(args[2]), val(args[5])
                elif fn == "_at" and len(args) >= 5 and args[0] == "r":
                    evs, h = lits(args[1]), val(args[4])
                elif fn == "r._rsnd_at" and len(args) >= 4:
                    evs, h = lits(args[0]), val(args[3])
                elif fn == "r._rsnd" and args:
                    evs, h = lits(args[0]), 0.0
                else:
                    continue
                if h is None:
                    continue
                for ev in evs:
                    add(model, ev, h)
        for m in re.finditer(r'Sfx\.play\("r_%s_([a-z0-9_]+)"' % model, txt):
            add(model, m.group(1), 0.0)
    rig = os.path.join(PROJECT, "scripts", "weapon_rig.gd")
    if os.path.exists(rig):
        for ev in re.findall(r'_rsnd\("([a-z0-9_]+)"', open(rig).read()):
            add("shotgun", ev, 0.0)            # the rig's own _rsnd calls (pump, shell) are the shotgun's
    for k, v in BRIEF_HIT.items():
        tab.setdefault("reload/" + k, {v})
    return tab


# ------------------------------------------------------------ checks

class Res:
    def __init__(self):
        self.items = []

    def add(self, kind, name, ok, detail):
        self.items.append(dict(kind=kind, name=name, ok=None if ok is None else bool(ok), detail=detail))


def _in(v, rng):
    if rng is None or v is None or (isinstance(v, float) and np.isnan(v)):
        return None
    lo, hi = rng
    return (lo is None or v >= lo - 1e-9) and (hi is None or v <= hi + 1e-9)


def _rs(rng, unit=""):
    lo, hi = rng
    if lo is None:
        return "<= %g%s" % (hi, unit)
    if hi is None:
        return ">= %g%s" % (lo, unit)
    return ("%g to %g%s" if lo < 0 or hi < 0 else "%g-%g%s") % (lo, hi, unit)


def bumps_after(m, sr, t20_ms, onset_ms=0.0):
    """Discrete echo bumps: 10 ms RMS envelope rises >= 6 dB (vs the minimum of the previous 30 ms)
    after t20, while above -50 dB re peak (brief 2.0 'dry')."""
    k = max(1, int(.01 * sr))
    e = 10 * np.log10(np.convolve(m ** 2, np.ones(k) / k, "same") + 1e-20)
    e -= e.max()
    hop = max(1, int(.001 * sr))
    ip = int(np.argmax(e))
    i0 = ip + int(t20_ms * sr / 1000)
    out = []
    w = int(.03 * sr)
    i = max(i0, w)
    while i < len(e):
        if e[i] > -50 and e[i] - e[i - w:i].min() >= 6:
            out.append(1000 * (i - ip) / sr)
            i += int(.03 * sr)
            continue
        i += hop
    return out


def check_file(path, rel, mode, hits, tmpdir):
    res = Res()
    row = row_for(rel)
    ref = fx.ref(rel)
    key = _key(rel)
    store = ps2.store_for(key)
    loop = ps2.is_loop(key)
    import soundfile as sf
    raw, sr_raw = sf.read(path, always_2d=True, dtype="float64")
    mastered = None
    if mode == "master" or (mode == "auto" and sr_raw != 32000):
        ext = ps2.game_ext(key)              # the container the game loads: .wav (16-bit PCM) or .ogg
        tmp = os.path.join(tmpdir, key.replace("/", "__") + ext)
        ps2.master(path, rel=key + ext, out=tmp)
        x, sr = sf.read(tmp, always_2d=True, dtype="float64")
        mastered = "mastered a temporary copy (store %s Hz%s, %s)" % (store, ", cyclic" if loop else "", ext[1:])
    else:
        x, sr = raw, sr_raw
        mastered = "measured as given (%s)" % ("assumed already mastered: 32 kHz" if mode == "auto" else "--as-is")
    met = fx.metrics((x, sr), store=store)
    m = x.mean(1)
    info = dict(file=path, rel=key, row=(row or {}).get("row"), sec=(row or {}).get("sec"), store=store, loop=loop,
                mastering=mastered, sr_in=sr_raw, ch_in=raw.shape[1], dur_in=len(raw) / sr_raw)

    # --- names
    known = ref is not None or key in ("sfx/step",)
    res.add("HARD", "known game name", known and row is not None,
            "%s%s" % ("reference " + ("found" if ref is not None else "missing"), "" if row else "; no brief row"))
    if row is None:
        return info, met, res, x, sr
    # --- channels
    res.add("HARD", "channels", met["ch"] in row["ch"], "%d (allowed %s)" % (met["ch"], "/".join(map(str, sorted(row["ch"])))))
    # --- duration
    if row["loop"]:
        n_in = len(raw)
        ok40 = fx.loop_ok(n_in, sr_raw) and fx.loop_ok(len(x), sr)
        res.add("HARD", "loop length multiple of 40 ms", ok40, "%.4f s in, %.4f s mastered" % (n_in / sr_raw, len(x) / sr))
        today = row.get("today_s") if row.get("new") else ((ref or {}).get("duration") or row.get("today_s"))
        res.add("HARD", "loop length within +-50 % of today's", 0.5 * today <= met["dur"] <= 1.5 * today,
                "%.2f s (today %.2f s)" % (met["dur"], today))
    elif row["dur"]:
        res.add("HARD", "duration", _in(met["dur"], row["dur"]), "%.3f s (%s)" % (met["dur"], _rs(row["dur"], " s")))
    # --- sub-bass
    res.add("HARD", "<80 Hz share under cap", met["b80"] <= row["b80cap"], "%.1f %% (cap %g %%)" % (met["b80"], row["b80cap"]))
    # --- the era's ceiling
    if store and store < 32000:
        res.add("HARD", "hf_excess(store) <= -55 dB", met["hf_excess"] is not None and met["hf_excess"] <= -55,
                "%.1f dB (store %d)" % (met["hf_excess"] if met["hf_excess"] is not None else float("nan"), store))
        res.add("HARD", "bw40 <= 0.6 x store", met["bw40"] <= 0.6 * store, "%.0f Hz (limit %.0f)" % (met["bw40"], 0.6 * store))
    # --- one-shot trimming / loop seam
    if row["loop"]:
        j, lv = met["seam_jump"], met["seam_level"]
        res.add("HARD", "loop seam jump <= 1.0", j <= 1.0, "%.2f" % j)
        res.add("HARD", "loop seam level <= 1.0 dB", lv <= 1.0, "%.2f dB" % lv)
        n50 = int(.05 * sr)
        k = len(m) // n50
        lv50 = 10 * np.log10(np.mean(m[:k * n50].reshape(k, n50) ** 2, 1) + 1e-12)
        med = np.median(lv50)
        fade = min(lv50[0], lv50[-1]) < med - 10
        res.add("HARD", "no fade at the loop ends", not fade,
                "first/last 50 ms %.1f/%.1f dB vs median %.1f dB" % (lv50[0], lv50[-1], med))
        if row.get("corr_max") and met["ch"] == 2:
            res.add("HARD", "stereo bed L/R correlation < %.1f" % row["corr_max"], met["corr"] < row["corr_max"], "%.2f" % met["corr"])
    else:
        lead_lim = row["attack"][0] if row["swell"] else 10.0
        res.add("HARD", "leading silence <= %g ms" % lead_lim, met["lead_ms"] <= lead_lim, "%.1f ms" % met["lead_ms"])
        res.add("HARD", "trailing silence <= 20 ms", met["trail_ms"] <= 20, "%.1f ms" % met["trail_ms"])
        res.add("HARD", "end (last 10 ms) <= -60 dB", met["end_db"] <= -60, "%.1f dB" % met["end_db"])
    # --- loudness: the mix rule
    lv = None
    if ref is not None:
        lv = fx.judge_level(x, key, sr)
        extra = ""
        if lv["chan_db"]:
            extra = "; %d ch vs a %d ch reference: %+.2f dB (Godot plays mono on both speakers)" % (lv["ch"], lv["ch_ref"], lv["chan_db"])
        if lv["e1"]:
            d = "%s %.1f, D %.1f -> Lbar %.1f vs ref Lbar %.1f (ref %s %.1f, D %.1f): miss %+.1f dB%s" % (
                lv["metric"], lv["L"], lv["D"], lv["Lbar"], lv["Lbar_ref"], lv["metric"], lv["L_ref"], lv["D_ref"], lv["miss_db"], extra)
        else:
            d = "%s %.1f vs ref %.1f: miss %+.1f dB%s" % (lv["metric"], lv["L"], lv["L_ref"], lv["miss_db"], extra)
        res.add("HARD", "mix rule (%s%s)" % (lv["metric"], ", E1" if lv["e1"] else ""), lv["level_ok"], d)
        if lv["cls"] == "M":
            res.add("HARD", "peak window", lv["peak_ok"], "%.2f dBFS (allowed %.1f..%.1f, ref %.1f)" % (
                lv["peak"], lv["peak_lo"], lv["peak_hi"], lv["peak_ref"]))
        else:
            res.add("HARD", "peak <= -0.1 dBFS", lv["peak_ok"], "%.2f dBFS" % lv["peak"])
        info["level"] = lv
    # --- automatics
    if row.get("interval_ms"):
        res.add("HARD", "t20 <= fire interval", met["t20_ms"] <= row["interval_ms"], "%.0f ms (interval %d ms)" % (met["t20_ms"], row["interval_ms"]))
    # --- explosion pitch test
    if row.get("pitch_test"):
        h = fx.measure(x, sr // 2)
        res.add("HARD", "0.5x pitch test (250-2k >= 12 %, <80 <= 50 %)", h["b2k"] >= 12 and h["b80"] <= 50,
                "at 0.5x: 250-2k %.1f %%, <80 %.1f %%" % (h["b2k"], h["b80"]))
    if row.get("pitch_info"):
        h = fx.measure(x, int(sr * row["pitch_info"]))
        res.add("INFO", "at %.2fx" % row["pitch_info"], None, "bands <80 %.0f / 80-250 %.0f / 250-2k %.0f / 2-6k %.0f %%, centroid %.0f Hz" % (
            h["b80"], h["b250"], h["b2k"], h["b6k"], h["centroid"]))
    # --- reload sync
    if key.startswith("reload/") and row["sec"] == "B":
        name = key.split("/", 1)[1]
        offs = sorted(hits.get(key, {0.0}))
        on = met["onsets_ms"]
        for h in offs:
            if h > 0:
                near = [o for o in on if abs(o - 1000 * h) <= 5]
                res.add("HARD", "sync: onset at hit_at %.0f ms +-5" % (1000 * h), bool(near),
                        "onsets %s ms, main %.1f" % (", ".join("%.1f" % o for o in on[:8]), met["onset_main_ms"]))
            elif row.get("at_hit"):
                # mechanism events and floor drops: the main transient itself starts within 5 ms
                ok = met["onset_main_ms"] <= 5 or (not on and met["attack_ms"] <= 5)
                res.add("HARD", "sync: fired at 0, main transient within 5 ms", ok,
                        "main onset %.1f ms, first %s, attack %.1f ms" % (met["onset_main_ms"], ("%.1f" % on[0]) if on else "-", met["attack_ms"]))
            else:
                # hand and cloth (attack 5-30 ms by design): the sound itself starts within 5 ms
                ok = (bool(on) and on[0] <= 5) or met["lead_ms"] <= 5
                res.add("HARD", "sync: fired at 0, starts within 5 ms", ok,
                        "lead %.1f ms, first onset %s, attack %.1f ms" % (met["lead_ms"], ("%.1f" % on[0]) if on else "-", met["attack_ms"]))
        info["hit_at"] = offs
    # --- targets
    att_key = "attack_hit_ms" if row.get("at_hit") else "attack_ms"
    for nm, k, unit in [("attack" + (" (at the hit)" if row.get("at_hit") else ""), att_key, " ms"),
                        ("t20", "t20_ms", " ms"), ("tail40", "tail40_ms", " ms"), ("<80 Hz %", "b80", " %"),
                        ("80-250 Hz %", "b250", " %"), ("250-2k Hz %", "b2k", " %"), ("2-6k Hz %", "b6k", " %"),
                        (">6k Hz %", "bhi", " %"), ("centroid", "centroid", " Hz"), ("crest100", "crest100", " dB")]:
        rk = {"attack_hit_ms": "attack", "attack_ms": "attack", "t20_ms": "t20", "tail40_ms": "tail40"}.get(k, k)
        rng = row.get(rk)
        if isinstance(rng, str):
            res.add("TARGET", nm, None, "%.1f%s (%s: n/a)" % (met[k], unit, rng))
            continue
        if rng is None:
            continue
        res.add("TARGET", nm, _in(met[k], rng), "%.1f%s (%s)" % (met[k], unit, _rs(rng, unit)))
    if row.get("peak"):
        res.add("TARGET", "peak (row)", _in(met["peak"], row["peak"]), "%.2f dBFS (%s)" % (met["peak"], _rs(row["peak"], " dBFS")))
    if not row["loop"] and row["reverb"] in ("dry", "slap"):
        b = bumps_after(m, sr, met["t20_ms"])
        allow = 0 if row["reverb"] == "dry" else 2
        res.add("TARGET", "reverb: " + ("dry" if allow == 0 else "dry or one slap"), len(b) <= allow,
                "%d echo bump(s) after t20%s" % (len(b), (" at %s ms" % ", ".join("%.0f" % v for v in b[:5])) if b else ""))
    # --- flags
    er = fx.envelope_range(raw.mean(1), sr_raw) if len(raw) > 512 else float("nan")
    res.add("FLAG" if er < 4 else "INFO", "white-noise tell (envelope_range, unmastered)", None if er >= 4 else False,
            "%.1f dB%s" % (er, " < 4: unshaped white noise?" if er < 4 else ""))
    return info, met, res, x, sr


def group_checks(results):
    """Variants of one group checked together."""
    out = Res()
    groups = {}
    for info, met, res, x, sr in results:
        k = info["rel"]
        g = re.sub(r"_\d+$", "", k)
        if g != k:
            groups.setdefault(g, []).append((info, met, x, sr))
    for g, items in sorted(groups.items()):
        if len(items) < 2:
            continue
        names = [i[0]["rel"].split("/")[-1] for i in items]
        worst = (0.0, "")
        for a in range(len(items)):
            for b in range(a + 1, len(items)):
                c = fx.xcorr(items[a][2], items[b][2])
                if c > worst[0]:
                    worst = (c, "%s/%s" % (names[a], names[b]))
        out.add("HARD", "%s: variants differ (xcorr <= 0.90)" % g, worst[0] <= 0.90, "max %.2f (%s)" % worst)
        Ls = [i[0].get("level", {}).get("L") for i in items]
        if all(v is not None for v in Ls):
            lim = 1.5 if g.startswith("guns/") else 2.0
            sp = max(Ls) - min(Ls)
            out.add("HARD", "%s: level spread <= %.1f dB" % (g, lim), sp <= lim, "%.2f dB" % sp)
        if g.startswith("guns/"):
            cs = [i[1]["centroid"] for i in items]
            med = float(np.median(cs))
            dev = max(abs(c / med - 1) for c in cs)
            out.add("TARGET", "%s: centroids within +-20 %% of the median" % g, dev <= 0.2, "max %.0f %% (median %.0f Hz)" % (100 * dev, med))
    return out


def old_path(rel):
    k = _key(rel)
    for p in (os.path.join(fx.ORIG, k + ".ogg"), os.path.join(fx.ORIG, k + ".wav")):
        if os.path.exists(p):
            return p
    r = fx.ref(k)
    if r and r.get("source"):
        p = os.path.join(fx.WORK, r["source"])
        if os.path.exists(p):
            return p
    return None


def resolve(path, cat, folder=None, rel=None):
    stem = os.path.splitext(os.path.basename(path))[0]
    if rel:
        return _key(rel)
    if folder:
        return folder + "/" + stem
    parent = os.path.basename(os.path.dirname(os.path.abspath(path)))
    if parent in FOLDERS:
        return parent + "/" + stem
    cands = [d + "/" + stem for d in CATS.get(cat, FOLDERS) if fx.ref(d + "/" + stem) is not None or (d, stem) == ("sfx", "step")]
    if len(cands) == 1:
        return cands[0]
    if not cands:
        raise SystemExit("%s: no game file named %r in %s (use --folder or --rel)" % (path, stem, "/".join(CATS.get(cat, FOLDERS))))
    raise SystemExit("%s: ambiguous (%s): use --folder or --rel" % (path, ", ".join(cands)))


def fmt_metrics(met):
    s = ("dur %.3f s  ch %d  peak %.2f  Mmax %.1f  I %.1f%s  D_M %.1f  attack %.1f ms (at hit %.1f)  t20 %.0f  tail40 %.0f ms\n"
         "      bands <80 %.1f | 80-250 %.1f | 250-2k %.1f | 2-6k %.1f | >6k %.1f %%   centroid %.0f Hz  roll95 %.0f Hz  "
         "crest100 %.1f  crest %.1f dB\n      lead %.1f ms  trail %.1f ms  end %.1f dB  bw40 %.0f Hz  hf_excess %s  onsets %s ms")
    return s % (met["dur"], met["ch"], met["peak"], met["Mmax"], met["I"], " (padded)" if met["I_padded"] else "", met["D_M"],
                met["attack_ms"], met["attack_hit_ms"], met["t20_ms"], met["tail40_ms"], met["b80"], met["b250"], met["b2k"],
                met["b6k"], met["bhi"], met["centroid"], met["roll95"], met["crest100"], met["crest"], met["lead_ms"],
                met["trail_ms"], met["end_db"], met["bw40"],
                "%.1f dB" % met["hf_excess"] if met["hf_excess"] is not None else "n/a",
                ", ".join("%.1f" % o for o in met["onsets_ms"][:8]) or "-")


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[1], formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("category", choices=sorted(CATS))
    ap.add_argument("files", nargs="+")
    ap.add_argument("--png")
    ap.add_argument("--json")
    ap.add_argument("--folder", choices=FOLDERS)
    ap.add_argument("--rel")
    g = ap.add_mutually_exclusive_group()
    g.add_argument("--master", action="store_true")
    g.add_argument("--as-is", action="store_true")
    ap.add_argument("--hit-at", action="append", default=[])
    a = ap.parse_args(argv)
    if a.rel and len(a.files) > 1:
        ap.error("--rel names one file")
    mode = "master" if a.master else ("asis" if a.as_is else "auto")
    hits = hit_offsets()
    for h in a.hit_at:
        k, v = h.split("=")
        hits["reload/" + k] = {float(v)}
    warnings.filterwarnings("ignore")
    results = []
    hard_fail = 0
    out_json = []
    with tempfile.TemporaryDirectory(dir=fx._tmpdir()) as tmpdir:
        for p in a.files:
            rel = resolve(p, a.category, a.folder, a.rel)
            info, met, res, x, sr = check_file(p, rel, mode, hits, tmpdir)
            results.append((info, met, res, x, sr))
            print("=" * 100)
            print("%s   [%s %s]   %s" % (info["rel"], info["sec"] or "?", info["row"] or "NO ROW", p))
            print("   %s; input %d Hz, %d ch, %.3f s" % (info["mastering"], info["sr_in"], info["ch_in"], info["dur_in"]))
            print("   metrics: " + fmt_metrics(met))
            for it in res.items:
                tag = "PASS" if it["ok"] else ("FAIL" if it["ok"] is False else "  - ")
                if it["kind"] == "FLAG" and it["ok"] is False:
                    tag = "LOOK"
                print("   %-6s %-50s %s   %s" % (it["kind"], it["name"], tag, it["detail"]))
            nh = [i for i in res.items if i["kind"] == "HARD"]
            nt = [i for i in res.items if i["kind"] == "TARGET" and i["ok"] is not None]
            fh = sum(1 for i in nh if not i["ok"])
            hard_fail += fh
            print("   -> HARD %d/%d pass, TARGETS %d/%d in range" % (len(nh) - fh, len(nh), sum(1 for i in nt if i["ok"]), len(nt)))
            out_json.append(dict(info=info, metrics={k: v for k, v in met.items()}, checks=res.items))
        gr = group_checks(results)
        if gr.items:
            print("=" * 100)
            print("GROUP CHECKS")
            for it in gr.items:
                tag = "PASS" if it["ok"] else "FAIL"
                print("   %-6s %-55s %s   %s" % (it["kind"], it["name"], tag, it["detail"]))
                if it["kind"] == "HARD" and not it["ok"]:
                    hard_fail += 1
        print("=" * 100)
        print("%d file(s); %d HARD failure(s)" % (len(results), hard_fail))
        if a.png:
            items, titles, stores, groups = [], [], [], []
            for gi, (info, met, res, x, sr) in enumerate(results):
                items.append((x, sr))
                groups.append(gi)
                titles.append("NEW %s (%s)" % (info["rel"], "mastered" if "mastered a" in info["mastering"] else "as given"))
                stores.append(info["store"] if info["store"] and info["store"] < 32000 else None)
                op = old_path(info["rel"])
                if op:
                    items.append(op)
                    titles.append("OLD %s" % os.path.relpath(op, fx.WORK))
                    stores.append(None)
                    groups.append(gi)
            per = 16
            outs = []
            for i in range(0, len(items), per):
                base, ext = os.path.splitext(a.png)
                op = a.png if i == 0 else "%s_%d%s" % (base, i // per + 1, ext)
                fx.spectrogram(items[i:i + per], op, titles=titles[i:i + per], store=stores[i:i + per], groups=groups[i:i + per])
                outs.append(op)
            print("spectrograms: " + ", ".join(outs))
        if a.json:
            def conv(o):
                if isinstance(o, (np.floating, np.integer)):
                    return o.item()
                if isinstance(o, set):
                    return sorted(o)
                return str(o)
            json.dump(dict(files=out_json, groups=gr.items, hard_failures=hard_fail), open(a.json, "w"), indent=1, default=conv)
    return 1 if hard_fail else 0


if __name__ == "__main__":
    sys.exit(main())
