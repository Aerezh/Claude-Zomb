#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): every audio/reload/* file now comes from ElevenLabs takes, audio/reloads_el.py
(same names, lengths and main-hit offsets). Kept for reference (its event table documents each hit's offset);
running it would overwrite its gun's files with the old library build. (Other scripts may still import its kit.)

The RPG-7's reload foley (scripts/reloads/rpg.gd), remade in the PS2 style (brief.md section B):
close-miked library foley, dry, clicky and louder than life, the click on top even for this heavy
launcher (which adds a low-mid clack), every event short, mono, its main transient where the reload
script expects it. Recordings from the sound library (sources below) do the clicks, clunks and rings,
pitched down so their identity sits at 1-4 kHz as the era's sampler did it (varispeed, no stretch);
synthesis (struck modes, band-passed friction) does the canvas, the scrapes and the bodies.

Every file is written UNMASTERED (48 kHz Ogg); audio/ps2.py masters them all at the end (22.05 kHz
store, VAG, Gaussian droop). Levels follow the mix rule against the file each replaces
(ps2fx.match_ref on the mastered preview; rpg_seat is E1: its old file was 48 % below 80 Hz).

What plays them (scripts/reloads/rpg.gd, `_at(r, key, ev, s, s_hit, hit_at, vol)`; the beat in the
3.5 s reload; the impact offset inside the sound; the volume):

  rpg_safe     0.10 s and 3.16 s, at 0, -9 dB, no jolt. The cross-bolt safety pushed through the
               trigger housing, to SAFE and later to FIRE: a small, sharp steel tick with a spring-
               loaded detent snap (the "safety clip ping": a short bright ring on top). The quiet end
               of the row (today a full-scale spike at Mmax -22.3): crest100 at the top of the row.
               Lock-click recording pitched 0.45 + struck steel modes 1.15-3.9 kHz + the housing body.
  rpg_grab     0.48 s, at 0, -6 dB. The round pulled out of its canvas carrier at the hip: coarse
               canvas friction swelling for 0.3 s (synthesized: band-passed noise with stick-slip
               grains, two canvas resonances, a low cloth layer), the hand's snatch at the start, the
               warhead's base knocking the carrier frame at 0.13 s. A dense, loud reference (Mmax -11.6): the
               rustle holds for 300 ms (crest100 at the dense end).
  rpg_insert   1.10 s, at 0, -6 dB. The PG-7P booster's tail knocking on the muzzle rim (the clank at
               0: a pole strike pitched up into the bore's steel, plus struck modes), then its
               cardboard case sliding 55 cm down the 40 mm steel bore: a dry scrape through the
               tube's resonances (open-tube modes from 170 Hz), the folded fins ticking inside, a
               soft stop at 0.41 s: 0.47 s in all (the row caps mechanism events at 0.5 s), done
               well before the clock is fired (0.67 s later). Dense, loud
               reference (Mmax -11.2): t20 runs past the row's 70 ms because the slide IS the sound.
  rpg_clock    1.77 s, impact 0.05 s in (lands 1.82), -5 dB. The key stud dragged round the muzzle
               face (a light steel scrape, 0-48 ms), then dropping into the notch at 12 o'clock: a
               rotary-detent click recording pitched 0.7 over a steel clack. Short: the seat follows
               80 ms after the click.
  rpg_seat     1.90 s, at 0, -1 dB, jolt. The round pushed the last cm home: a heavy, dry steel clunk
               (a door-lock clunk pitched 0.8, an anvil strike pitched 0.55 and damped to a knock, the
               tube's low-mid body), the fins settling. E1: its old file put 48 % below 80 Hz, so it
               lands quieter full-range and louder on a small speaker (section 3).
  rpg_cap      2.23 s, at 0, -7 dB, no jolt. The fuze's nose cap pulled off: a plastic pop (a
               mechanical tack recording pitched 0.6 plus a hollow body and a low tock), a short rubbery squeak as it
               clears the nose, the pull-ring's small ring. Quiet, sharp reference (Mmax -21.9).
  rpg_cock     2.66 s, impact 0.08 s in (lands 2.74), -3 dB, jolt. The external hammer drawn back by
               the thumb against its mainspring (a coil-spring creak, 0-78 ms), then the sear catching
               it: a karabiner-gate click pitched 0.5 over a struck steel clack and a small thump, the
               hammer's settle tick right after.
  rpg_capland  3D, -12 dB, unit range 15 m, 0.45 s after the cap is flicked away. The cap landing on
               the ground: a plastic knock with a crunch of grit, three small bounces and a roll;
               a light-metal tink (the pull ring) pitched 0.4 under it.

Sources (lib/, credited in audio/credits/reload_rpg.json): SpaceJoe "Lock 3 Open" (CC0), Rudmer
Rotteveel "Karabiner click 02" (CC0), "Mechanical tack" (PD), "Metal rotary knob" (PD), Gravity Sound
"Tight door lock" (CC BY 4.0), Gravity Sound "Metal pole hit" (CC BY 4.0), WWS "Blacksmith's anvil"
(CC BY 4.0), "Ringing light metal piece on hard floor" (PD).

Rows, targets and the one-line reasons for targets missed on purpose: see REASONS below (printed by
--why). Usage: python3 audio/reload_rpg.py [names...]   (no names: all eight)
"""
import os
import sys
import warnings

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True                  # no __pycache__ in audio/ (a Godot resource folder)
import numpy as np  # noqa: E402
import ps2fx as fx  # noqa: E402

SR = fx.SR
GEN = "reload_rpg"
OUT = os.path.join(HERE, "reload")
NAMES = ["rpg_safe", "rpg_grab", "rpg_insert", "rpg_clock", "rpg_seat", "rpg_cap", "rpg_cock", "rpg_capland"]
# impact offsets inside each sound (s), as scripts/reloads/rpg.gd fires them
HIT = {"rpg_clock": 0.05, "rpg_cock": 0.08}
# events fired at 0 whose transient starts LEAD_S into the file: the brief's 6.2 onset detector only
# sees an onset with a few ms before it, and these have later transients (bounces, fins) it would
# otherwise take for the main one
LEAD = {"rpg_insert", "rpg_capland", "rpg_seat", "rpg_safe", "rpg_cap"}
LEAD_S = 0.0025
AIM = {"rpg_cap": -1.2, "rpg_safe": -1.0}                     # per-event offset of the peak-to-loudness aim, dB

# targets a file misses on purpose (brief 2.0: a one-line reason in the header)
REASONS = {
    "rpg_insert": "t20/tail40 longer than the mechanism row (and a fin tick read as a bump at 0.4 s): the "
                  "0.45 s slide down the bore is the event, and the reference is dense and loud (Mmax -11.2, "
                  "brief B 'loud references'); 0.47 s keeps it under the row's 0.5 s cap.",
    "rpg_grab": "t20 ~220 ms (hand row 40-150): the canvas rustle holds ~300 ms to reach the dense "
                "reference (Mmax -11.6) at its peak; its loudest moment is the warhead base knocking the "
                "carrier at ~0.1-0.13 s (the hand's snatch starts the file at 0).",
    "rpg_cap": "crest/tail at the sharp end, 250-2k a hair over 60 % and 80-250 a hair under 5 % (marginal, "
               "0.4-1 points: the plastic pop's hollow body sits at 430-880 Hz): the reference is a full-scale spike at "
               "Mmax -21.9 (brief B, quiet end: crest at the top of the row, t20 15-40 ms).",
    "rpg_safe": "crest100 15.2 (row 9-15): same reason as rpg_cap (reference Mmax -22.3 at peak -1.1).",
    "rpg_capland": "'echo bumps' are the cap's own bounces (72, 128, 172 ms), as the old file had.",
    "rpg_seat": "attack 4.6 ms at the hit: the clunk recording's peak comes a few ms after its onset; 'dry' "
                "FAIL: the last fin settling tick (0.093 s) reads as an echo bump.",
}


# ------------------------------------------------------------------ building blocks

_cache = {}


def src(cr, name, out, use, onset, length, ratio=1.0, hp=None, lp=None):
    """A stretch of a library recording from its transient at `onset` s (measured by the 6.2 detector)
    for `length` s of the file, pitched by `ratio` (varispeed, so it lasts length/ratio), faded at
    both ends; credited to audio/reload/<out>.ogg."""
    start, end = onset - 0.0005, onset + length
    key = (name, start, end)
    if key not in _cache:
        x, _, _ = fx.load(name, start, end, sr=SR, quiet=True)
        _cache[key] = x
    cr.use("audio/reload/%s.ogg" % out, name, "%s (%.3f-%.3f s of the file%s)" % (
        use, start, end, "" if ratio == 1.0 else ", pitched x%.2f" % ratio))
    x = _cache[key].copy()
    if ratio != 1.0:
        x = fx.pitch(x, ratio)
    if hp:
        x = fx.highpass(x, SR, hp, 2)
    if lp:
        x = fx.lowpass(x, SR, lp, 2)
    t = np.arange(len(x)) / SR
    x = x * 10 ** (-3.0 * np.clip((t / t[-1] - 0.25) / 0.75, 0, 1) ** 1.5)   # 0 dB .. -60 dB at its end
    x = fx.fade_in(x, SR, 0.5)
    x = fx.fade_out(x, SR, 3.0)
    return x / (np.abs(x).max() + 1e-12)


def damp(x, t60):
    """Shorten a ring: multiply by an exponential decay (-60 dB at t60)."""
    t = np.arange(len(x)) / SR
    return x * np.exp(-6.9078 * t / t60)


def knock(rng, freqs, t60s, gains=None, exc_ms=0.8, lp=9000.0, dur=None):
    """A struck body: a short noise burst through resonant modes (steel parts, the tube, a cap)."""
    n = max(4, fx.n_(exc_ms / 1000, SR))
    e = rng.standard_normal(n) * np.exp(-np.arange(n) / (n / 3.0))
    e = fx.lowpass(e, SR, lp, 2)
    y = fx.modes(e, SR, freqs, t60s, gains, dur if dur is not None else 1.3 * float(np.max(t60s)))
    return y / (np.abs(y).max() + 1e-12)


def tick(rng, ms, lo, hi):
    """A tiny band-passed click (a detent, a fin, a grain)."""
    n = fx.n_(ms / 1000, SR)
    y = fx.bandpass(rng.standard_normal(n), SR, lo, hi, 2) * np.exp(-np.arange(n) / (n / 4.0))
    return y / (np.abs(y).max() + 1e-12)


def friction(rng, dur, lo, hi, grain_hz, depth=0.8, smooth_ms=2.0, res=()):
    """Rubbing, rustling, scraping: band-passed noise whose level jumps grain by grain (stick-slip),
    optionally through resonances res = [(f, q, gain_db), ...] (canvas, a tube, a blade)."""
    n = fx.n_(dur, SR)
    nz = fx.bandpass(rng.standard_normal(n), SR, lo, hi, 2)
    k = max(2, int(n * grain_hz / SR))
    g = rng.uniform(1 - depth, 1, k) ** 2
    pos = np.sort(rng.uniform(0, n, k)).astype(int)
    env = np.interp(np.arange(n), pos, g)
    env = fx.lowpass(env, SR, 1000.0 / smooth_ms, 1)
    y = nz * np.abs(env)
    if res:
        y = y + sum(fx.resonator(y, SR, f, q) * fx.undb(gd) for f, q, gd in res)
    return y / (np.abs(y).max() + 1e-12)


def shape(points, dur, curve="lin"):
    return fx.env(points, dur, SR, curve=curve)


def mix(layers, dur=None):
    y = fx.mix(layers, SR, dur)
    return y if dur is not None else np.concatenate([y, np.zeros(fx.n_(0.05, SR))])


def tame(y, rel, aim=0.0):
    """Bring the peak-to-loudness ratio (peak - Mmax) to the reference's (+aim dB) with a fast
    limiter (8 ms release: only the spike is touched, the tail stays where it was). The mix rule
    holds both the level and the peak (brief 3.5), so a click must be exactly as spiky as the one
    it replaces; doing it here leaves match_ref only a gain to apply."""
    t = fx.target(rel)
    want = t["peak_ref"] - t["L_ref"] + aim
    y = fx.normalize(y, -1.0)
    for _ in range(10):
        pm = fx.peak_db(y) - fx.mmax(y, SR)
        if pm <= want + 0.3:
            break
        y = fx.normalize(fx.limit(fx.gain(y, pm - want), SR, -1.0, release_ms=8.0), -1.0)
    return y


def tail_out(y, from_db=-30.0, t60=0.1):
    """A natural end after the limiting in tame(): from the last point the 5 ms envelope is above
    from_db (re the peak), the sound decays exponentially (-60 dB in t60 s) instead of stopping, so
    the last 10 ms are quiet in the mastered file too (Vorbis spreads a chop's noise into them)."""
    y = np.concatenate([np.asarray(y, float), np.zeros(fx.n_(1.3 * t60, SR))])
    e = 20 * np.log10(fx.rms_env(y, SR, 5.0) / (np.abs(y).max() + 1e-12) + 1e-12)
    i = int(np.where(e > from_db)[0][-1])
    g = np.ones(len(y))
    g[i:] = np.exp(-6.9078 * np.arange(len(y) - i) / (t60 * SR))
    return y * g


def era_eq(y, hp=90.0, presence=(2500.0, 2.0, 0.8), air=0.0):
    """The foley voicing: high-pass the sub, a little presence at 1-4 kHz; air = a high shelf at
    6 kHz (dB) so a click keeps some edge after the 22 kHz store's droop."""
    y = fx.highpass(y, SR, hp, 2)
    if presence:
        y = fx.peak(y, SR, *presence)
    if air:
        y = fx.highshelf(y, SR, 6000.0, air)
    return y


# ------------------------------------------------------------------ the eight events

def safe(cr, rng):
    o = "rpg_safe"
    clk = src(cr, "342706_spacejoe", o, "the detent snap", 0.1205, 0.12, 0.45, hp=250, lp=5000)
    stl = knock(rng, [1150, 1700, 2600, 3900], [0.1, 0.08, 0.07, 0.05], [1, .8, .6, .4], exc_ms=0.4)
    bod = knock(rng, [190, 420, 760], [0.05, 0.045, 0.04], [1, .8, .6], exc_ms=0.8, lp=3000)
    ping = fx.partials([4150, 6050], [1, .35], [0.1, 0.06], 0.12, SR, rng)
    y = mix([(clk, 0, -10), (stl, 0, 0), (bod, 0, 0), (ping, 0.004, -18)])
    return era_eq(y, 70, None, 6)


def grab(cr, rng):
    d = 0.42
    can = friction(rng, d, 200, 5000, 150, 0.75, 3.0, res=[(1000, 4, 3), (1900, 5, 1)])
    can = can * shape([(0, 0.0), (0.008, 0.9), (0.02, 1.0), (0.06, 0.55), (0.1, 0.7), (0.24, 0.62), (0.3, 0.3),
                       (0.35, 0.08), (0.4, 0.015), (d, 0.0)], d)
    low = friction(rng, d, 90, 420, 60, 0.7, 6.0) * shape([(0, 0), (0.01, 1), (0.08, 0.5), (0.3, 0.35), (d, 0)], d)
    snatch = friction(rng, 0.03, 500, 5000, 500, 0.5, 0.6) * shape([(0, 1), (0.03, 0)], 0.03, "exp")
    base = knock(rng, [480, 1050, 1800], [0.06, 0.05, 0.04], [1, .7, .4], exc_ms=1.5, lp=5000)
    clink = knock(rng, [2450, 3800], [0.06, 0.04], [1, .5], exc_ms=0.3)
    thup = knock(rng, [140, 250], [0.06, 0.05], [1, .6], exc_ms=3, lp=1500)
    y = mix([(can, 0, 0), (low, 0, -6), (snatch, 0.004, -3), (base, 0.13, -5), (clink, 0.132, -17), (thup, 0.128, -7)])
    return era_eq(y, 70, None)


def insert(cr, rng):
    o = "rpg_insert"
    d = 0.46
    rim = src(cr, "metal_pole_hit_gs", o, "the booster's tail on the muzzle rim", 0.3015, 0.2, 1.3, hp=150)
    rim = damp(rim, 0.15)
    clank = knock(rng, [760, 1380, 2280, 3550], [0.08, 0.06, 0.05, 0.03], [1, .75, .5, .3], exc_ms=0.5)
    body = knock(rng, [170, 340, 510], [0.1, 0.08, 0.06], [1, .7, .5], exc_ms=2, lp=2500)
    tube = [(170, 18, 12), (340, 16, 6), (510, 14, 3), (850, 12, 2), (1190, 10, 0)]
    scr = friction(rng, d, 120, 3800, 300, 0.5, 1.5, res=tube)
    scr = fx.compress(scr, SR, -14, 6, 2, 40)
    scr = scr / (np.abs(scr).max() + 1e-12)
    scr = scr * shape([(0, 0), (0.02, 0.5), (0.05, 1.0), (0.3, 0.95), (0.36, 0.5), (0.41, 0.1), (0.44, 0.02), (d, 0.0)], d)
    fins = fx.crackle(d, SR, 26, rng, (0.2, 0.8), (-14, 0))
    fins = fx.bandpass(fins, SR, 2500, 8000, 2) * shape([(0, 0), (0.05, 1), (0.36, 0.8), (0.42, 0)], d)
    stop = knock(rng, [430, 980, 1900], [0.05, 0.04, 0.03], [1, .6, .4], exc_ms=1.5, lp=5000)
    y = mix([(rim, 0, 0), (clank, 0, -6), (body, 0, 1), (scr, 0.012, -3), (fins, 0.015, -17), (stop, 0.41, -16)])
    return era_eq(y, 70, None, 6)


def clock(cr, rng):
    o = "rpg_clock"
    h = HIT[o]
    drag = friction(rng, h, 1200, 5000, 420, 0.7, 0.6, res=[(2600, 6, 2)])
    drag = drag * shape([(0, 0.3), (0.008, 0.6), (h - 0.016, 1.0), (h - 0.008, 0.0), (h, 0.0)], h)
    det = src(cr, "metal_rotary_knob", o, "the stud dropping into the notch", 0.3555, 0.12, 0.7, hp=200, lp=9000)
    stl = knock(rng, [1250, 2050, 3250], [0.09, 0.07, 0.05], [1, .8, .6], exc_ms=0.3)
    low = knock(rng, [200, 410, 690], [0.07, 0.06, 0.05], [1, .7, .5], exc_ms=1, lp=2500)
    rat = fx.bandpass(fx.crackle(0.06, SR, 120, rng, (0.2, 0.6), (-12, 0)), SR, 1200, 5000, 2)
    settle = tick(rng, 3, 1500, 4000)
    y = mix([(drag, 0, -27), (det, h, -2), (stl, h, 0), (low, h, -5), (settle, h + 0.013, -16), (rat, h + 0.008, -16)])
    return era_eq(y, 70, None, 6)


def seat(cr, rng):
    o = "rpg_seat"
    clunk = src(cr, "tight_door_lock_gs", o, "the round's shoulder home in the muzzle (clunk)", 0.3305, 0.3, 0.8, hp=120)
    clunk = damp(clunk, 0.18)
    anv = src(cr, "wws_blacksmith8217sanvil", o, "steel knock (damped anvil strike)", 29.6715, 0.5, 0.55, hp=120)
    anv = damp(anv, 0.16)
    body = knock(rng, [160, 330, 700], [0.1, 0.08, 0.06], [1, .8, .6], exc_ms=2, lp=3000)
    snap = tick(rng, 2.5, 4000, 10000)
    fin1, fin2, fin3 = tick(rng, 3, 1800, 4500), tick(rng, 2, 2000, 5000), tick(rng, 2, 1500, 4000)
    y = mix([(clunk, 0, 0), (anv, 0, -4), (body, 0, -2), (snap, 0, 2),
             (fin1, 0.034, -19), (fin2, 0.061, -22), (fin3, 0.093, -25)])
    return era_eq(y, 70, None, 6)


def cap(cr, rng):
    o = "rpg_cap"
    pop = src(cr, "mechanical_tack", o, "the cap's pop off the fuze", 0.1085, 0.07, 0.6, hp=150, lp=7000)
    hol = knock(rng, [430, 880, 1450], [0.07, 0.055, 0.045], [1, .7, .5], exc_ms=0.6)
    tock = knock(rng, [190, 260], [0.04, 0.03], [1, .6], exc_ms=1.5, lp=1500)
    snap = tick(rng, 1.2, 5000, 9000)
    t = np.arange(fx.n_(0.04, SR)) / SR
    sq = np.sin(2 * np.pi * np.cumsum(880 + 260 * t / 0.04) / SR) * (1 + 0.6 * np.sign(np.sin(2 * np.pi * 95 * t)))
    sq = fx.bandpass(sq, SR, 700, 4000, 2) * shape([(0, 0), (0.004, 1), (0.03, 0.5), (0.04, 0)], 0.04)
    ring = fx.partials([3950, 5900], [1, .4], [0.1, 0.06], 0.12, SR, rng)
    y = mix([(pop, 0, 0), (hol, 0, -5), (tock, 0, 2), (snap, 0, 0), (sq, 0.006, -20), (ring, 0.012, -24)])
    return era_eq(y, 70, None, 8)


def cock(cr, rng):
    o = "rpg_cock"
    h = HIT[o]
    t = np.arange(fx.n_(h, SR)) / SR
    spring = np.sin(2 * np.pi * np.cumsum(620 + 900 * t / h) / SR) * (0.6 + 0.4 * rng.standard_normal(len(t)).clip(-1, 1))
    spring = fx.bandpass(spring, SR, 500, 3000, 2)
    creak = friction(rng, h, 700, 3600, 160, 0.9, 1.0, res=[(1450, 8, 3)])
    appr = mix([(spring, 0, -6), (creak, 0, 0)], h) * shape([(0, 0.3), (0.01, 0.5), (h - 0.006, 1.0), (h, 0)], h)
    sear = src(cr, "karabiner_click", o, "the sear catching the hammer", 1.0765, 0.08, 0.5, hp=200, lp=4500)
    stl = knock(rng, [830, 1660, 2900, 4300], [0.06, 0.05, 0.04, 0.03], [1, .8, .5, .3], exc_ms=0.4)
    thump = knock(rng, [190, 420], [0.05, 0.04], [1, .6], exc_ms=1.5, lp=2500)
    settle = src(cr, "342706_spacejoe", o, "the hammer's settle tick", 0.1205, 0.1, 0.5, hp=250, lp=7000)
    y = mix([(appr, 0, -18), (sear, h, 0), (stl, h, -3), (thump, h, -5), (settle, h + 0.022, -15)])
    return era_eq(y, 70, None, 6)


def capland(cr, rng):
    o = "rpg_capland"
    def hit(g):
        k = knock(rng, [780, 1540, 2650, 3900], [0.09, 0.07, 0.05, 0.04], [1, .8, .5, .3], exc_ms=0.5, lp=8000)
        th = knock(rng, [180, 320], [0.05, 0.04], [1, .7], exc_ms=2, lp=1500)
        cr_ = tick(rng, 6, 3500, 10000)
        return mix([(k, 0, g), (th, 0, g - 2), (cr_, 0, g - 4)])
    tink = src(cr, "ringing_light_metal_piece_on_hard_floor", o, "the pull ring's tink", 2.6375, 0.2, 0.4, hp=400)
    tink = damp(tink, 0.15)
    roll = friction(rng, 0.12, 400, 3000, 90, 0.9, 2) * shape([(0, 1), (0.12, 0)], 0.12, "exp")
    roll = friction(rng, 0.2, 500, 4000, 70, 0.9, 2) * shape([(0, 1), (0.2, 0)], 0.2, "exp")
    y = mix([(hit(0), 0, 0), (tink, 0.001, 4), (hit(-10), 0.072, 0), (hit(-15), 0.128, 0), (hit(-21), 0.172, 0),
             (roll, 0.185, -24)])
    return era_eq(y, 70, None, 8)


BUILD = {"rpg_safe": safe, "rpg_grab": grab, "rpg_insert": insert, "rpg_clock": clock, "rpg_seat": seat,
         "rpg_cap": cap, "rpg_cock": cock, "rpg_capland": capland}
SEEDS = {n: 7100 + i for i, n in enumerate(NAMES)}


def render(name, cr):
    """Build one event, trim it to the one-shot rules, set its level by the mix rule."""
    rng = np.random.default_rng(SEEDS[name])
    y = BUILD[name](cr, rng)
    h = HIT.get(name, 0.0)
    if h > 0:
        y = fx.align(y, SR, 1000 * h)                 # the impact exactly hit_at into the file
    elif name in LEAD:
        y = fx.shift(fx.trim(y, SR, -80, 0.0, trail=False), SR, LEAD_S)
    y = fx.finish(y, SR, end_db=-95, keep_start=h > 0 or name in LEAD)
    return finalize(y, "reload/" + name, AIM.get(name, 0.0))


def ogg_safe(z, ceil=-0.3, margin=0.05):
    """Brief 1.1 step 1 on the file as WRITTEN: Vorbis overshoots a limited peak by up to ~0.6 dB, so
    decode a test encode (fx.roundtrip, the same q6 writer) and, while its peak is over ceil, take the
    excess off the render's spikes (8 ms release: only the spike moves, the loudness stays)."""
    for _ in range(5):
        over = fx.peak_db(fx.roundtrip(z, SR)) - (ceil - margin)
        if over <= 0:
            break
        z = fx.limit(z, SR, fx.peak_db(z) - over - margin, release_ms=8.0)
    return z


def finalize(y, rel, aim=0.0, from_db=-30.0):
    """tame() the peak, end the sound naturally, set the level (match_ref), and check the end on the
    mastered preview: Vorbis spreads a loud block's coding noise ~40 ms into a quiet end, so a dense
    sound gets a longer exponential tail until its last 10 ms are at or below -61 dB re peak."""
    y = tame(y, rel, aim)
    for t60 in (0.1, 0.16, 0.25, 0.4):
        z = fx.finish(tail_out(y, from_db, t60), SR, end_db=-72, keep_start=True)
        z, rep = fx.match_ref(z, SR, rel)
        if rep.get("limited"):                        # limiting lifts the tail re the peak: end it again
            z = fx.finish(tail_out(z, from_db, t60), SR, end_db=-72, keep_start=True)
        z = ogg_safe(z)
        for k in range(4):                            # the spike limiting can move the level a little: re-gain
            p = fx.preview(z, SR, rel)[0]
            rep = fx.judge_level(p, rel)
            if abs(rep["miss_db"]) <= 0.25 or k == 3:
                break
            z = ogg_safe(fx.gain(z, -rep["miss_db"]))
        rep["end_db"] = fx.measure(p[:, None] if p.ndim == 1 else p, fx.OUT_RATE)["end_db"]
        rep["tail_t60"] = t60
        if rep["end_db"] <= -61:
            break
    return z, rep


def main(argv):
    if "--why" in argv:
        for k, v in REASONS.items():
            print("%s: %s" % (k, v))
        return
    names = [a for a in argv if not a.startswith("-")] or NAMES
    cr = fx.Credits(GEN)
    os.makedirs(OUT, exist_ok=True)
    for name in NAMES:                                 # credits always cover all eight
        with warnings.catch_warnings():
            warnings.simplefilter("ignore")
            if name not in names:
                BUILD[name](cr, np.random.default_rng(SEEDS[name]))
                continue
            y, rep = render(name, cr)
        fx.write(os.path.join(OUT, name + ".ogg"), y, SR)
        print("wrote audio/reload/%s.ogg  L %.1f (ref %.1f%s)  peak %.1f  end %.0f  ok=%s/%s" % (
            name, rep["L"], rep["L_ref"], ", Lbar %.1f vs %.1f" % (rep["Lbar"], rep["Lbar_ref"]) if rep.get("e1") else "",
            rep["peak"], rep.get("end_db", 0), rep["level_ok"], rep["peak_ok"]))
    cr.dump()


if __name__ == "__main__":
    main(sys.argv[1:])
