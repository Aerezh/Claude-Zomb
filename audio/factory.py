#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): the shipped foundry sounds (factory_loop, blast_hum, crucible, steam_*) are now built by
audio/factory_el.py from ElevenLabs takes (audio/factory_src/). Running this file would overwrite them with the old
library/synthesis build. Kept for reference.

Foundry sounds (the third map), remade in the PS2 style (brief.md 2.F, 2.I): a rhythmic machine-hall
bed, the hum of the blast furnaces, molten metal in the crucibles, and steam bursting from vents.
Built from library recordings (lib/, credited in audio/credits/factory.json), slowed and layered as
a sampler of the era would, plus synthesis for the hum and the press thump.

  factory_loop   16 s seamless STEREO bed (store 22.05 kHz), sfx.gd plays it non-positional at
                 -15 dB. 90 BPM, 6 bars, the press on beats 1 and 4 (as foundry_fx.gd's presses):
                 a synthesized body (110 -> 70 Hz, about 0.2 s) under a Gravity Sound metal-pole strike
                 slowed to 0.52-0.58x and a WWS anvil strike slowed to 0.38-0.42x; off-beat clanks (anvil and
                 pole strikes at other speeds, panned); a chain rattle on the eighths (the WWS chain
                 wardrobe's rattle, chopped); a grinding swell every two bars (WWS billet grinding
                 slowed to 0.7x); and under it the WWS mine-hoist machinery slowed to 0.8x, a
                 different stretch per channel, and a faint hiss of air (periodic noise, its own per
                 side); the machinery sits 10 dB under the events (FL_BED_DB) so the presses stand
                 out of it. The two
                 presses stand left and right and reach the far side 14-22 ms later
                 (L/R correlation about 0.1). Events are placed round a circle (an event that
                 runs past the end continues at the start), the recorded beds are crossfaded into
                 their heads, and the hall (RT60 2.2 s, dark) is baked cyclically: no seam. The
                 loop is rotated by whole bars less 50-60 ms, so the seam falls on the bed just
                 before a press and beat 1 (a press) lands that far into the file, close to today's
                 phase (neither was ever locked to foundry_fx.gd's clock).
  blast_hum      8 s seamless mono loop (store 16 kHz), 3D at -2 dB (unit 16): a mains-like hum on
                 50 Hz whose harmonics 2-6 carry it, a slow 4 s breath, and the deep roar of the
                 WWS blast-furnace recording (its low 156-170 s stretch) with a little of its
                 brighter roar slowed to 0.7x. Exactly periodic hum, crossfaded roar.
  crucible       6 s seamless mono loop (store 16 kHz), 3D at -4 dB (unit 9): molten metal. Thick
                 synthesized blubs (a resonant body rising 70-140 -> x2-3 as each bubble bursts)
                 with surface pops, over the WWS blast-furnace roar slowed to 0.5x (the molten
                 flow), a WWS bonfire's crackle slowed to 0.6x, the deep furnace roar slowed to 0.8x and
                 low-passed under it (heat), and a faint sizzle.
  steam_0..2     1.2-1.6 s mono one-shots (store 22.05 kHz), played by foundry_fx.gd on the Spu bus
                 (the hall is added live): DRY. A valve chuff (first 60 ms of a pressurised-flame burst,
                 at its own speed per take) into the hiss of water poured on a forge fire (WWS) and
                 water flashing to steam on hot stones (a different stretch per take), shaped (the
                 forge recording's 1.6 kHz whistle cut, each vent's own pipe resonance at 1.9 / 4.3 /
                 4.9 kHz, lifted round 8 kHz so the top survives the 22 kHz store; envelope_range
                 6-12 dB: not white), hard and dense; the pressure then dies away on an exponential
                 decay (t60 0.45-0.6 s from 55 % of the length), not a fade.

Targets outside the brief's ranges (ps2check on the mastered copies; one line each):
  - blast_hum 80-250 52 % (30-50): the hum's 100-250 Hz harmonics are the hum.
  (factory_loop, crucible and steam_0..2: every target in range.)
The three loops are rotated (ambience.calm_seam) so the seam falls on a steady stretch (6.4 'level';
factory_loop by whole bars only, so its presses keep today's phase; foundry_fx.gd's presses keep their
own clock).

Levels (the mix rule, brief 3): each file is gained (ps2fx.match_ref, on the exact mastered preview)
to the file it replaces: factory_loop and blast_hum on E1's Lbar (bass-compensated), crucible on
integrated loudness, steam on Mmax (class M, today's very hot -7.8 LUFS: a dense, limited hiss).

Files are written UNMASTERED (48 kHz Ogg q6); audio/ps2.py masters them in the final integration
step. Seeded: a re-run writes the same files.

Usage:  python3 factory.py [name ...] [--out DIR] [--no-match]
        (no names: every file, and audio/credits/factory.json is rewritten)
"""
import os
import sys

import numpy as np

sys.dont_write_bytecode = True
import ambience as A  # noqa: E402  (the shared helpers; also puts audio/ on the path)
import ps2fx as fx  # noqa: E402

FS = A.FS
HERE = A.HERE
OUT = os.path.join(HERE, "factory")

FURNACE = "wws_tappingofablastfurnace"
POLE = "metal_pole_hits_gs"
POLE_HITS = [2.80, 6.18, 9.91, 12.17, 10.61, 11.14]
ANVIL = ["wws_blacksmith8217sanvil_cut%02d" % k for k in (10, 1, 4, 7, 9, 11)]
CHAIN = "wws_wardrobechainloweringandraising"
BILLETS = "wws_grindingimperfectionsfrombillets"
HOIST = "wws_hoist"
BONFIRE = "wws_bonfireburning"
FORGE_WATER = "wws_waterpouredonthefireforge"
STONES = "water_vaporizing_on_hot_stones"
PFIRE = "pressurized_fire"


def _unit(x):
    return x / (np.max(np.abs(x)) + 1e-12)


# ================================================================== factory_loop

FL_BED_DB = -10.0      # the machinery bed and air re the events' RMS (was -2: it buried the presses)
FL_LIMIT_DB = -2.0     # peak control on the press tips (was -4: it flattened the rhythm)
FL_AIR_DB = -13.0      # the hiss of air re the events' RMS (the bed's 2-6 kHz, kept where it was)


def factory_loop(cr, out):
    rng = np.random.default_rng(11)
    beat = 60.0 / 90.0
    L = 24 * beat                                  # 16.0 s: 6 bars of 4
    n = fx.n_(L, FS)
    st = np.zeros((n, 2))

    def place(sig, t, pan=0.0, g_db=0.0, haas_ms=0.0):
        """Pan, and optionally reach the far side haas_ms later (as the hall would): decorrelated L/R."""
        g = fx.undb(g_db)
        for c, w in enumerate((np.sqrt((1 - pan) / 2), np.sqrt((1 + pan) / 2))):
            far = (c == 0 and pan > 0) or (c == 1 and pan < 0)
            A.circ_add(st[:, c], sig * g * w * np.sqrt(2), fx.n_(t + (haas_ms / 1000 if far else 0.0), FS))

    # sources, loaded once
    poles = []
    for k, t0 in enumerate(POLE_HITS):
        h, _, _ = cr.load(POLE, out, "press and clank strikes (one strike, slowed 0.5-0.75x)", start=t0 - 0.001,
                          end=t0 + 0.45, sr=FS)
        poles.append(fx.fade_out(h, FS, 60))
    anv = []
    for nm in ANVIL:
        a, _, _ = cr.load(nm, out, "press ring and off-beat clanks (slowed 0.4-0.65x)", sr=FS)
        anv.append(a)

    # the press: beats 1 and 4 of every bar
    tt = np.arange(fx.n_(0.5, FS)) / FS
    f = 70 + 40 * np.exp(-tt / 0.03)
    body = np.sin(2 * np.pi * np.cumsum(f) / FS) * np.exp(-tt / 0.07)
    body = fx.saturate(body, 6.0, "tanh")
    for b in range(24):
        if b % 4 not in (0, 3):
            continue
        k = int(rng.integers(0, 4))
        knock = _unit(fx.eq(fx.pitch(poles[k], rng.uniform(0.52, 0.58)), FS, [("hp", 80)]))
        ring = _unit(fx.pitch(anv[k], rng.uniform(0.38, 0.42)))
        ring = ring * fx.decay(len(ring) / FS, FS, 0.5)
        hit = fx.mix([(body, 0.0, 0.0), (knock, 0.0, 0.0), (ring, 0.002, -14.0)], FS)
        pan = rng.uniform(0.45, 0.6) * (-1 if b % 4 == 0 else 1)     # two presses: beat 1 left, beat 4 right
        place(hit, b * beat, pan, 0.0 if b % 4 == 0 else -2.5, haas_ms=rng.uniform(14, 22))
    # off-beat clanks, wandering left/right
    for b in range(24):
        if b % 2 != 1 or rng.random() < 0.25:
            continue
        k = int(rng.integers(0, len(anv)))
        c = _unit(fx.pitch(anv[k], rng.uniform(0.5, 0.65))) * fx.undb(-4)
        c = c * fx.decay(len(c) / FS, FS, 0.35)
        p = _unit(fx.eq(fx.pitch(poles[int(rng.integers(0, len(poles)))], rng.uniform(0.65, 0.75)), FS, [("hp", 120)]))
        place(fx.mix([(p, 0.0, 0.0), (c, 0.001, -4.0)], FS), b * beat + rng.uniform(0, 0.03),
              rng.uniform(-0.8, 0.8), rng.uniform(-11, -7))
    # a heavier double knock every two bars
    for bar in (1, 3, 5):
        t = (bar * 4 + 2) * beat
        for j in range(2):
            p = _unit(fx.pitch(poles[(bar + j) % len(poles)], 0.6))
            place(p, t + j * beat * 0.25, rng.uniform(-0.6, 0.6), -9.0 - 2 * j, haas_ms=rng.uniform(10, 18))
    # chain rattle on the eighths: short chops of the chain wardrobe's rattle
    ch, _, _ = cr.load(CHAIN, out, "chain rattle on the eighths (chopped 60 ms grains)", start=0.5, end=4.8, sr=FS)
    ch = fx.eq(ch, FS, [("hp", 900), ("peak", 3500, 4.0, 0.8), ("lp", 8000)])
    for e in range(48):
        i0 = int(rng.integers(0, len(ch) - fx.n_(0.07, FS)))
        g = ch[i0:i0 + fx.n_(0.07, FS)] * fx.decay(0.07, FS, 0.06)
        place(_unit(g), e * beat * 0.5 + rng.uniform(0, 0.01), rng.uniform(-0.5, 0.5),
              -17.0 if e % 2 else -13.0)
    # grinding swell every two bars
    for bar in (0, 2, 4):
        dur = 2 * 4 * beat * 0.75
        s0 = 6.0 + bar * 3.5
        gr, _, _ = cr.load(BILLETS, out, "grinding swell every two bars, slowed to 0.7x", start=s0,
                           end=s0 + dur * 0.7 + 0.05, sr=FS)
        gr = fx.pad(fx.pitch(gr, 0.7), fx.n_(dur, FS))
        gr = fx.eq(gr, FS, [("hp", 150), ("lp", 4000)])
        gr = _unit(gr) * fx.env([(0, 0), (dur * 0.5, 1.0), (dur, 0)], dur, FS, curve="cos")
        place(gr, bar * 4 * beat + 2 * beat, rng.uniform(-0.6, 0.6), -14.0)
    # the machinery under everything: the mine hoist slowed, a stretch per channel
    bed = []
    for c, s0 in enumerate((14.0, 42.0)):
        h = A.loop_rec(cr, HOIST, out, "machinery bed, channel %s, slowed to 0.8x" % "LR"[c], s0, n, 0.8, 1.5)
        h = fx.cyclic(lambda z: fx.eq(z, FS, [("hp", 60), ("peak", 3000, 7.0, 0.8), ("lp", 7000)]), h, FS)
        bed.append(h / (np.std(h) + 1e-12))
    bed = np.stack(bed, 1)
    lvl = np.sqrt(np.mean(st ** 2)) + 1e-12
    # the hall's air: blowers and leaking steam, a faint hiss (periodic noise, its own per side)
    air = np.stack([A.pnoise(n, rng, 1800, 7000) * (1 + 0.3 * A.pctl(n, rng, 8)) for _ in range(2)], 1)
    st = st + bed * lvl * fx.undb(FL_BED_DB) + air * lvl * fx.undb(FL_AIR_DB)
    st = A.stereo_hall_loop(st, rt60=2.2, wet_db=-6.0, predelay_ms=35.0, damp_hz=3000.0, lp_hz=5500.0)
    st = fx.cyclic(lambda z: fx.eq(z, FS, [("hp", 45)]), st, FS)
    # a little peak control (the press tips), so the bed reaches its level without hitting the ceiling
    st = fx.cyclic(lambda z: fx.limit(fx.normalize(z, -1.0), FS, FL_LIMIT_DB, release_ms=60), st, FS)
    # rotate by whole bars only, less a few tens of ms so the seam falls on the bed just before a
    # press (a press right on the seam fails the 6.4 level check): beat 1 lands at 50-60 ms
    bar = fx.n_(4 * beat, FS)
    cands = [k * bar - fx.n_(d, FS) for k in range(6) for d in (0.05, 0.06)]
    return fx.normalize(A.calm_seam(st, candidates=cands), -1.0)


# ================================================================== blast_hum

def blast_hum(cr, out):
    rng = np.random.default_rng(12)
    L = 8.0
    n = fx.n_(L, FS)
    hum = A.periodic_tone([(50.0 * k, a) for k, a in zip(range(1, 9), [0.7, 0.75, 0.55, 0.5, 0.45, 0.35, 0.25, 0.18])],
                          n, fm=0.002 * A.pctl(n, rng, 4), rng=rng)
    hum = np.tanh(1.3 * hum / (np.std(hum) + 1e-12))
    hum /= np.std(hum) + 1e-12
    deep = A.loop_rec(cr, FURNACE, out, "deep furnace roar (its low stretch)", 156.5, n, 1.0, 1.0)
    deep = fx.cyclic(lambda z: fx.eq(z, FS, [("hp", 55), ("lp", 1200)]), deep, FS)
    deep /= np.std(deep) + 1e-12
    roar = A.loop_rec(cr, FURNACE, out, "furnace roar, slowed to 0.7x", 40.0, n, 0.7, 1.0)
    roar = fx.cyclic(lambda z: fx.eq(z, FS, [("hp", 120), ("lp", 2000)]), roar, FS)
    roar /= np.std(roar) + 1e-12
    t = np.arange(n) / FS
    breathe = 1 + 0.22 * np.sin(2 * np.pi * t / 4.0)
    y = hum * 0.65 + deep * 0.6 * breathe + roar * 0.72 * breathe
    y = A.hall_loop(y, rt60=1.6, wet_db=-12.0)
    return fx.normalize(A.calm_seam(y), -1.0)


# ================================================================== crucible

def crucible(cr, out):
    rng = np.random.default_rng(13)
    L = 6.0
    n = fx.n_(L, FS)
    y = np.zeros(n)
    t0 = 0.0
    while t0 < L:
        t0 += rng.exponential(0.13)
        dur = rng.uniform(0.07, 0.2)
        m = fx.n_(dur, FS)
        tt = np.arange(m) / FS
        f = rng.uniform(100, 220) * (1 + rng.uniform(1.0, 2.0) * (tt / tt[-1]) ** 2)
        exc = rng.standard_normal(m) * np.sin(np.pi * tt / tt[-1]) ** 2
        b = np.sin(2 * np.pi * np.cumsum(f) / FS) * np.abs(np.sin(np.pi * tt / tt[-1])) ** 1.5
        b = b + 0.25 * fx.lowpass(exc, FS, 900)
        A.circ_add(y, b * rng.uniform(0.3, 1.0), fx.n_(t0, FS))
        if rng.random() < 0.35:                    # the bubble bursts at the surface
            pw = fx.n_(0.025, FS)
            pop = fx.bandpass(rng.standard_normal(pw), FS, 300, 2500) * fx.decay(0.025, FS, 0.02)[:pw]
            A.circ_add(y, pop * rng.uniform(0.3, 0.8), fx.n_(t0 + dur, FS))
    y = fx.cyclic(lambda z: fx.eq(z, FS, [("hp", 80), ("peak", 380, 4.0, 1.0), ("lp", 3000)]), y, FS)
    y /= np.std(y) + 1e-12
    flow = A.loop_rec(cr, FURNACE, out, "molten flow: furnace roar slowed to 0.5x", 70.0, n, 0.5, 1.0)
    flow = fx.cyclic(lambda z: fx.eq(z, FS, [("hp", 90), ("lp", 1400)]), flow, FS)
    flow /= np.std(flow) + 1e-12
    crk = A.loop_rec(cr, BONFIRE, out, "crackle and spit, slowed to 0.6x", 10.0, n, 0.6, 0.5)
    crk = fx.cyclic(lambda z: fx.eq(z, FS, [("hp", 400), ("lp", 5000)]), crk, FS)
    crk /= np.std(crk) + 1e-12
    heat = A.loop_rec(cr, FURNACE, out, "the heat under it: the deep furnace roar slowed to 0.8x", 160.0, n, 0.8, 1.0)
    heat = fx.cyclic(lambda z: fx.eq(z, FS, [("hp", 35), ("lp", 160, 4)]), heat, FS)
    heat /= np.std(heat) + 1e-12
    siz = A.pnoise(n, rng, 2500, 6000) * (1 + 0.5 * A.pctl(n, rng, 12))
    x = y * 0.8 + flow * 0.7 + crk * 0.4 + heat * 0.55 + siz * 0.14
    x = A.hall_loop(x, rt60=1.4, wet_db=-12.0)
    return fx.normalize(A.calm_seam(x), -1.0)


# ================================================================== steam

STEAM = [  # (forge-water start s, stones start s, duration s, chuff speed, vent resonance Hz, decay t60 s,
           #  air lift dB at 8.2 kHz)
    (3.0, 0.6, 1.6, 1.0, 1900.0, 0.55, 7.5),
    (8.5, 4.0, 1.95, 0.85, 4300.0, 0.6, 7.0),
    (14.0, 5.0, 1.45, 1.15, 4900.0, 0.45, 6.0),
]


def steam(i, cr, out):
    rng = np.random.default_rng(20 + i)
    fw0, ss0, dur, cs, vent, t60, air = STEAM[i]
    n = fx.n_(dur, FS)
    a, _, _ = cr.load(FORGE_WATER, out, "the hiss: water on a forge fire", start=fw0, end=fw0 + dur + 0.05, sr=FS)
    a = fx.pad(a, n)
    b, _, _ = cr.load(STONES, out, "steam texture: water flashing on hot stones, sped up 1.3x", start=ss0,
                      end=ss0 + dur * 1.3 + 0.05, sr=FS)
    b = fx.pad(fx.pitch(b, 1.3), n)
    # shaped hiss: 3-6 kHz forward, lows out, the forge recording's 1.6 kHz whistle notched, and each
    # vent's own pipe resonance (a different one per take)
    hiss = a / (np.std(a) + 1e-12) + 0.8 * b / (np.std(b) + 1e-12)
    hiss = fx.eq(hiss, FS, [("hp", 900, 4), ("peak", 1600, -9.0, 4.0), ("peak", 3500, -3.0, 0.8),
                            ("peak", vent, 2.0, 4.0), ("peak", 8200, air, 0.9), ("lp", 9800)])
    hiss /= np.std(hiss) + 1e-12
    c, _, _ = cr.load(PFIRE, out, "the valve chuff: a pressurised flame burst, first 60 ms", start=0.02, end=0.12, sr=FS)
    c = fx.pitch(c, cs)
    c = fx.eq(c, FS, [("hp", 300)])
    c = _unit(c[:fx.n_(0.06, FS)]) * fx.decay(0.06, FS, 0.05)[:len(c[:fx.n_(0.06, FS)])]
    att = rng.uniform(0.015, 0.035)
    hold = dur * rng.uniform(0.25, 0.4)
    # burst, hold, then the pressure dies away: a natural exponential decay (t60 0.45-0.6 s) from
    # 55 % of the length, not a fade to zero; finish() trims what falls under the floor
    d0 = dur * 0.55
    e = fx.env([(0, 0.0), (att, 1.0), (hold, 0.85), (d0, 0.55)], dur, FS, curve="cos")
    t = np.arange(n) / FS
    e = np.where(t < d0, e, 0.55 * 10 ** (-3.0 * (t - d0) / t60))
    e = np.maximum(e, 0) * (1 + 0.15 * A.slow(n, 12.0, rng))
    y = hiss * e * 0.25
    y = fx.mix([(y, 0.0, 0.0), (c * 0.4, 0.0, 0.0)], FS)
    y = fx.limit_to_crest(fx.normalize(y, -1.0), FS, 7.0)
    return fx.finish(y, FS)


# ================================================================== main

def builders():
    b = {"factory_loop": factory_loop, "blast_hum": blast_hum, "crucible": crucible}
    for k in range(3):
        b["steam_%d" % k] = (lambda k: lambda cr, o: steam(k, cr, o))(k)
    return b


def main(argv):
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument("names", nargs="*")
    ap.add_argument("--out", default=OUT)
    ap.add_argument("--no-match", action="store_true")
    a = ap.parse_args(argv)
    B = builders()
    names = a.names or list(B)
    cr = fx.Credits("factory")
    for nm in names:
        out = "audio/factory/%s.ogg" % nm
        y = B[nm](cr, out)
        p = A.level_and_write(y, "factory/" + nm, a.out, match=not a.no_match)
        print("%-14s %.2f s -> %s" % (nm, len(y) / FS, p))
    if not a.names:
        print("credits:", cr.dump())


if __name__ == "__main__":
    main(sys.argv[1:])
