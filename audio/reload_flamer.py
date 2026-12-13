#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): every audio/reload/* file now comes from ElevenLabs takes, audio/reloads_el.py
(same names, lengths and main-hit offsets). Kept for reference (its event table documents each hit's offset);
running it would overwrite its gun's files with the old library build. (Other scripts may still import its kit.)

THE BRAZIER's reload foley (scripts/reloads/flamer.gd; spec section 7.3): a fuel canister swap on a
heavy iron flamethrower, in the PS2 style (brief.md section B): close-miked library foley, dry,
clicky and louder than life, the click on top even for this heavy gun (which adds a low-mid clack),
every event short, mono, its main transient where the reload script expects it (`hit_at`, the
offset inside the sound that lands on the animation's beat; the brief's 6.2 onset detector).

  event   hit_at  beat (s)            what it is
  clamp   0.00    0.40                the canister clamp's iron lever flipped open: a heavy clack, a short ratchet
  twist   0.02    0.50                the canister turned a quarter off its coupling: the lugs breaking free,
                                      a metal grind, the line valve's short hiss
  out     0.03    0.72                pulled off the coupling: a pressure pop-hiss and a hollow clunk
  land    0.00    (3D, -6 dB)         the empty canister hits the floor: a hollow steel-drum clang, two
                                      bounces and a roll-rattle
  pouch   0.00    1.15 (-8 dB)        a fresh canister off the back: cloth and strap, a sloshing heavy can
  in      0.04    1.98                pushed onto the coupling: a heavy seat clunk (a short scrape before it)
  lock    0.00    2.05                turned to lock: 3 ratchet clicks over ~0.15 s, the first the loudest
  shut    0.03    2.35                the clamp slammed shut with the heel of the hand: a big iron clang
  prime   0.08    2.62, 2.84 (empty)  one stroke of the primer pump: the plunger drawn (a rising air
                                      squeak), driven home (the clack at 0.08) with a squirt-hiss
  pilot   0.02    3.02 (empty)        the pilot relit: a spark tick (the onset the 6.2 detector reads, on the
                                      beat), the "pomf" of the flame catching 6 ms later, a gas hiss

Levels: no file is replaced, so there is no reference; the spec asks Mmax -13 to -17, about -15 (the
middle of the heavy guns' reload events), on the mastered file (22.05 kHz store). Rows: the heavy-gun
mechanism row (80-250 Hz up to 30 %, centroid 1000-2500 Hz), land the floor-drop row, pouch the hand
row. Written UNMASTERED (48 kHz Ogg); audio/ps2.py masters them:
  flock /tmp/gp_ps2.lock python3 audio/ps2.py audio/reload/flamer_*.ogg

Sources (lib/, credited in audio/credits/reload_flamer.json): Gravity Sound "Tight door lock" (CC BY
4.0), Gravity Sound "Metal pole hit" (CC BY 4.0), WWS "Blacksmith's anvil" (CC BY 4.0), "Metal drop
thump" (PD), "Tools ratchet" (CC0), "Mechanical tack" (PD), SpaceJoe "Lock 3 Open" (CC0), "Water
vaporizing on hot stones" (PD). Synthesis (struck modes, stick-slip friction, band-passed noise) does
the bodies, scrapes, cloth, slosh and gas.

Nobody can listen in this pipeline: judged by measurements and spectrograms. Targets missed on
purpose: REASONS (printed by --why).
Usage: python3 audio/reload_flamer.py [events...]   (no events: all ten)    --check: measure them
"""
import os
import sys
import warnings

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True                  # no __pycache__ in audio/ (a Godot resource folder)
import numpy as np  # noqa: E402
import ps2fx as fx  # noqa: E402
from flamer import knock, tick, friction, src, damp, fit, at, norm, shape, n_, tail_end, lfo  # noqa: E402

SR = fx.SR
GEN = "reload_flamer"
OUT = os.path.join(HERE, "reload")
EVENTS = ["clamp", "twist", "out", "land", "pouch", "in", "lock", "shut", "prime", "pilot"]
HIT = {"clamp": 0.0, "twist": 0.02, "out": 0.03, "land": 0.0, "pouch": 0.0, "in": 0.04, "lock": 0.0,
       "shut": 0.03, "prime": 0.08, "pilot": 0.02}
AIM = -15.0                                   # Mmax on the mastered file (spec 7.3)
PEAK_GAP = {"pouch": 11.0, "land": 14.4, "shut": 14.0}      # peak - Mmax the spikes are limited to (default 13 dB)
SEEDS = {e: 8100 + 13 * i for i, e in enumerate(EVENTS)}
LEAD_S = 0.0025                              # events fired at 0: their transient this far in (the 6.2 detector needs it)

# Targets missed on purpose (brief 2.0: one line each). Common to all: the band shares are measured on the
# whole file under one Hann window, which weights the middle of a short file (the ring and decay) and hardly
# counts a hit near its start, so a bright click on top of a ringing iron body reads darker than it plays.
REASONS = {
    "clamp": "centroid ~2900 Hz and >6k ~10 % (heavy row 1000-2500, 2-10): the lever clack recording and the "
             "ratchet pawl are bright; the iron body is under them (crest100 9.1, t20 ~90 ms: the ratchet holds).",
    "twist": "80-250 under 1 %, 2-6k ~48 %, t20 ~130 ms: the quarter-turn grind IS the event (row allows up to 0.6 s).",
    "in": "250-2k ~73 %, 2-6k ~16 % (row 35-60, 20-45): a heavy iron canister seating; its modes ring at 0.2-1.5 "
          "kHz, the click is on top at the hit.",
    "shut": "250-2k ~81 %, 2-6k ~17 %: the big iron clang rings at 0.5-2.4 kHz (as in), the hit is bright.",
    "land": "250-2k ~77 %, 2-6k ~9 % (floor row 40-60, 10-25): a hollow steel drum (the canister), not a magazine.",
    "pouch": "t20 ~340 ms (hand row 40-150), 80-250 ~1 %: the cloth and strap rustle holds while the can is drawn.",
    "pilot": "250-2k ~72 %, t20 ~150 ms: the pomf is a small flame body (140-1400 Hz) with its flutter.",
}


def era_eq(y, hp=80.0, presence=(2300.0, 2.0, 0.8), air=0.0):
    """The foley voicing: the sub off, a little presence; air = a 6 kHz shelf so a click keeps its edge
    after the 22 kHz store's droop."""
    y = fx.highpass(y, SR, hp, 2)
    if presence:
        y = fx.peak(y, SR, *presence)
    if air:
        y = fx.highshelf(y, SR, 6000.0, air)
    return y


def mix(layers, dur=None):
    y = fx.mix(layers, SR, dur)
    return y if dur is not None else np.concatenate([y, np.zeros(n_(0.05))])


def o(ev):
    return "audio/reload/flamer_%s.ogg" % ev


# ------------------------------------------------------------------ the ten events

def clamp(cr, rng):
    lever = src(cr, o("clamp"), "tight_door_lock_gs", "the clamp lever's clack (pitched down)", 0.3305, 0.2, 0.7, hp=150)
    lever = damp(lever, 0.12)
    iron = knock(rng, [380, 870, 1560, 2450, 3600], [0.09, 0.07, 0.05, 0.04, 0.03], [1, .85, .6, .4, .25], exc_ms=0.6)
    body = knock(rng, [170, 320], [0.06, 0.05], [1, .6], exc_ms=2.0, lp=2000)
    rat = np.zeros(n_(0.2))
    for k, (ts, g) in enumerate([(0.035, -8), (0.058, -10), (0.079, -12), (0.098, -15)]):
        r = src(cr, o("clamp"), "tools_ratchet_cut03", "the clamp's ratchet pawl (pitched down)", 0.0975, 0.04, 0.5,
                hp=300)
        rat += at(r, ts, len(rat)) * fx.undb(g)
    y = mix([(lever, 0, 0), (iron, 0, -1), (body, 0, 3), (rat, 0, -9)])
    return era_eq(y, 80, (2000, 1.5, 0.8), -3)


def twist(cr, rng):
    h = HIT["twist"]
    d = 0.42
    clunk = knock(rng, [240, 560, 1050, 1900, 2900], [0.07, 0.06, 0.045, 0.035, 0.025], [1, .9, .7, .45, .3], exc_ms=0.8)
    snap = src(cr, o("twist"), "342706_spacejoe", "the lugs breaking free (detent snap, pitched down)", 0.12, 0.08,
               0.42, hp=250, lp=6000)
    grind = friction(rng, d - h, 300, 4200, 260, 0.75, 1.2, res=[(820, 9, 6), (1650, 10, 3), (2600, 8, 1)])
    grind = grind * shape([(0, 0.0), (0.01, 0.8), (0.06, 1.0), (0.25, 0.85), (0.33, 0.3), (d - h, 0.0)], d - h)
    hiss = fx.bandpass(rng.standard_normal(n_(0.25)), SR, 2500, 7000, 2)
    hiss = norm(hiss) * shape([(0, 0), (0.02, 1), (0.08, 0.6), (0.25, 0)], 0.25, "exp")
    appr = friction(rng, h, 500, 3000, 300, 0.7, 1.0) * shape([(0, 0.2), (h, 1.0)], h)
    low = knock(rng, [150, 290], [0.06, 0.05], [1, .6], exc_ms=2.5, lp=1500)
    y = mix([(appr, 0, -26), (clunk, h, 0), (low, h, -2), (snap, h, -6), (grind, h + 0.004, -9), (hiss, h + 0.03, -20)])
    return era_eq(y, 80, (2300, 2.0, 0.8), 0)


def out_(cr, rng):
    h = HIT["out"]
    pop = fx.bandpass(rng.standard_normal(n_(0.05)), SR, 600, 5000, 2)
    pop = norm(pop) * np.exp(-np.arange(n_(0.05)) / SR / 0.006)
    hollow = knock(rng, [260, 610, 1150, 1720], [0.09, 0.07, 0.05, 0.04], [1, .8, .55, .35], exc_ms=1.5, lp=5000)
    hiss = src(cr, o("out"), "water_vaporizing_on_hot_stones", "the coupling's pressure hiss", 0.5, 0.3, hp=1800,
               lp=8000)
    hiss = hiss * shape([(0, 1), (0.05, 0.6), (0.3, 0)], 0.3, "exp")
    appr = friction(rng, h, 400, 3500, 250, 0.7, 1.0, res=[(900, 8, 3)]) * shape([(0, 0.3), (h, 1)], h)
    y = mix([(appr, 0, -24), (pop, h, -2), (hollow, h + 0.002, 0), (hiss, h + 0.004, -12)])
    return era_eq(y, 80, (2300, 2.0, 0.8), 3)


def land(cr, rng):
    def hit(g, big=1.0):
        k = knock(rng, [420 * big, 980, 1650, 2400, 3300, 4500], [0.2, 0.18, 0.16, 0.14, 0.11, 0.08],
                  [.7, 1, .9, .8, .65, .45], exc_ms=0.5)
        th = knock(rng, [140, 230], [0.07, 0.05], [1, .6], exc_ms=3.0, lp=1200)
        return mix([(k, 0, g), (th, 0, g - 4)])
    thump = src(cr, o("land"), "metal_drop_thump", "the canister's weight on the floor", 0.459, 0.25, 1.0, hp=160)
    thump = damp(thump, 0.15)
    roll = friction(rng, 0.25, 500, 4000, 60, 0.9, 2.0, res=[(790, 10, 4), (1240, 10, 2)])
    roll = roll * shape([(0, 1), (0.25, 0)], 0.25, "exp")
    roll = fx.highpass(roll, SR, 1500, 2)
    y = mix([(hit(0), 0, 0), (thump, 0, -9), (hit(-15, 1.02), 0.115, 0), (hit(-21, 0.98), 0.19, 0), (roll, 0.22, -16)])
    return era_eq(y, 120, (2800, 5.0, 0.8), 7)


def pouch(cr, rng):
    d = 0.4
    cloth = friction(rng, d, 300, 5000, 140, 0.75, 3.0, res=[(1100, 3, 3), (2300, 4, 1)])
    cloth = cloth * shape([(0, 0), (0.012, 0.7), (0.04, 1.0), (0.12, 0.6), (0.25, 0.5), (0.34, 0.15), (d, 0)], d)
    strap = friction(rng, 0.12, 700, 3200, 90, 0.9, 1.5, res=[(1500, 10, 4)])
    strap = strap * shape([(0, 0), (0.02, 1), (0.12, 0)], 0.12)
    # the slosh: fuel moving in a heavy can (resonant blips 250-900 Hz under low-passed noise)
    sl = np.zeros(n_(0.3))
    ts = 0.0
    while ts < 0.24:
        nn = n_(0.025)
        f = rng.uniform(180, 600)
        b = np.sin(2 * np.pi * np.cumsum(np.linspace(f, f * 1.35, nn)) / SR) * np.exp(-np.arange(nn) / SR / 0.007)
        b = b * (1 - np.exp(-np.arange(nn) / SR / 0.003))
        sl += at(b, ts, len(sl)) * rng.uniform(0.3, 1.0)
        ts += rng.uniform(0.012, 0.03)
    wash = fx.bandpass(rng.standard_normal(n_(0.3)), SR, 200, 1500, 2) * shape([(0, 0), (0.05, 1), (0.3, 0)], 0.3)
    slosh = norm(sl) + 0.5 * norm(wash)
    can = knock(rng, [170, 300, 720, 1280], [0.07, 0.06, 0.05, 0.04], [.8, 1, .7, .4], exc_ms=1.5, lp=5000)
    y = mix([(cloth, 0, 0), (can, 0.004, -3), (strap, 0.05, -6), (slosh, 0.07, -13)])
    return era_eq(y, 90, (2000, 1.5, 0.8), 0)


def in_(cr, rng):
    h = HIT["in"]
    clunk = src(cr, o("in"), "tight_door_lock_gs", "the canister seating on the coupling (clunk)", 0.3305, 0.25, 0.6,
                hp=120)
    clunk = damp(clunk, 0.14)
    anv = src(cr, o("in"), "wws_blacksmith8217sanvil_cut03", "steel knock (damped anvil strike, pitched down)", 0.0,
              0.3, 0.5, hp=120)
    anv = damp(anv, 0.12)
    body = knock(rng, [180, 400, 840, 1500], [0.09, 0.07, 0.05, 0.04], [1, .8, .6, .4], exc_ms=2.0, lp=3500)
    snap = tick(rng, 2.5, 3500, 9000)
    appr = friction(rng, h, 300, 3500, 280, 0.6, 1.2, res=[(1100, 8, 3)]) * shape([(0, 0.2), (h - 0.004, 1), (h, 0.3)], h)
    y = mix([(appr, 0, -22), (clunk, h, 0), (anv, h, -4), (body, h, -1), (snap, h, 1)])
    return era_eq(y, 75, (2800, 4.0, 0.8), 7)


def lock(cr, rng):
    y = np.zeros(n_(0.3))
    for ts, g in [(0.0, 0), (0.065, -3.5), (0.14, -2.5)]:
        r = src(cr, o("lock"), "tools_ratchet_cut03", "the coupling's ratchet clicks (pitched down)", 0.0975, 0.05, 0.42,
                hp=300)
        k = knock(rng, [520, 1250, 2300, 3500], [0.05, 0.04, 0.03, 0.02], [1, .8, .5, .3], exc_ms=0.5)
        b = knock(rng, [210, 430], [0.04, 0.03], [1, .6], exc_ms=1.5, lp=2000)
        c = mix([(r, 0, -2), (k, 0, 0), (b, 0, -5)], 0.12)
        y += at(c, ts, len(y)) * fx.undb(g)
    grind = friction(rng, 0.16, 500, 3500, 200, 0.7, 1.0, res=[(1300, 8, 3)]) * shape([(0, 0), (0.02, 1), (0.16, 0.3)],
                                                                                         0.16)
    y = y + at(grind, 0.006, len(y)) * fx.undb(-22)
    return era_eq(y, 80, (2300, 2.0, 0.8), 4)


def shut(cr, rng):
    h = HIT["shut"]
    anv = src(cr, o("shut"), "wws_blacksmith8217sanvil_cut03", "the clamp slammed shut (anvil strike, pitched down)",
              0.0, 0.3, 0.72, hp=120)
    anv = damp(anv, 0.2)
    pole = src(cr, o("shut"), "metal_pole_hit_gs", "the clamp's iron ring", 0.302, 0.2, 0.85, hp=150)
    pole = damp(pole, 0.16)
    clang = knock(rng, [520, 1240, 2350, 3400, 4600], [0.15, 0.15, 0.14, 0.12, 0.09], [.7, 1, 1, .8, .55], exc_ms=0.4)
    body = knock(rng, [160, 340, 620], [0.08, 0.06, 0.05], [1, .8, .5], exc_ms=2.5, lp=2500)
    swing = fx.bandpass(rng.standard_normal(n_(h)), SR, 400, 2500, 2) * shape([(0, 0.1), (h, 1.0)], h, "exp")
    y = mix([(swing, 0, -40), (anv, h, -3), (pole, h, -5), (clang, h, 0), (body, h, -3)])
    return era_eq(y, 75, (3000, 5.0, 0.8), 7)


def prime(cr, rng):
    h = HIT["prime"]
    tt = np.arange(n_(h)) / SR
    squeak = np.sin(2 * np.pi * np.cumsum(700 + 1100 * tt / h) / SR) * (0.6 + 0.4 * np.clip(rng.standard_normal(len(tt)), -1, 1))
    squeak = fx.bandpass(squeak, SR, 600, 3500, 2)
    air = fx.bandpass(rng.standard_normal(len(tt)), SR, 1200, 5000, 2)
    draw = (norm(squeak) * 0.5 + norm(air) * 0.5) * shape([(0, 0.2), (h * 0.7, 1.0), (h - 0.004, 0.6), (h, 0)], h)
    clk = src(cr, o("prime"), "mechanical_tack", "the plunger driven home (clack, pitched down)", 0.1085, 0.08, 0.55,
              hp=200, lp=8000)
    clk = damp(clk, 0.06)                                     # the tack's ring would sing on for 0.15 s
    stl = knock(rng, [610, 1420, 2500, 3800], [0.07, 0.05, 0.04, 0.03], [1, .8, .55, .35], exc_ms=0.5)
    body = knock(rng, [200, 450], [0.06, 0.04], [1, .6], exc_ms=1.5, lp=2000)
    sq = fx.bandpass(rng.standard_normal(n_(0.25)), SR, 1500, 6500, 2)
    sq = norm(sq) * shape([(0, 0), (0.008, 1), (0.05, 0.5), (0.25, 0)], 0.25, "exp") * \
        (1 + 0.4 * np.clip(lfo(0.25, 20, 60, rng), -2, 2))
    y = mix([(draw, 0, -18), (clk, h, 0), (stl, h, -2), (body, h, -5), (sq, h + 0.006, -13)])
    return era_eq(y, 80, (2300, 2.0, 0.8), 3)


def pilot(cr, rng):
    h = HIT["pilot"]
    gas = fx.bandpass(rng.standard_normal(n_(0.5)), SR, 2200, 7000, 2)
    gas = norm(gas) * shape([(0, 0.4), (0.03, 0.7), (0.25, 0.4), (0.5, 0)], 0.5)
    spark = mix([(tick(rng, 2.0, 3000, 9500), 0, 0), (tick(rng, 1.5, 1500, 4000), 0.0005, -6)], 0.01)
    nn = n_(0.3)
    t = np.arange(nn) / SR
    pomf = fx.bandpass(rng.standard_normal(nn), SR, 140, 1400, 2)
    pomf = fx.peak(pomf, SR, 320, 5, 1.0)
    pomf = norm(pomf) * (1 - np.exp(-t / 0.0025)) * np.exp(-t / 0.05)      # the flame catching: the beat
    fl = fx.bandpass(rng.standard_normal(nn), SR, 300, 2000, 2) * (1 + 0.6 * np.clip(lfo(0.3, 15, 30, rng), -1.5, 1.5))
    fl = norm(fl) * np.clip(t / 0.03, 0, 1) * np.exp(-t / 0.12)
    y = mix([(gas, 0, -19), (spark, h - 0.006, -12), (pomf, h, 0), (fl, h + 0.008, -10)])
    return era_eq(y, 90, (2000, 1.5, 0.8), 2)


BUILD = {"clamp": clamp, "twist": twist, "out": out_, "land": land, "pouch": pouch, "in": in_, "lock": lock,
         "shut": shut, "prime": prime, "pilot": pilot}


# ------------------------------------------------------------------ level, sync, trimming

def tame(y, gap):
    """Bring peak - Mmax down to gap dB with a fast limiter (only the spike moves)."""
    y = fx.normalize(y, -1.0)
    for _ in range(12):
        pm = fx.peak_db(y) - fx.mmax(y, SR)
        if pm <= gap + 0.3:
            break
        y = fx.normalize(fx.limit(fx.gain(y, pm - gap), SR, -1.0, release_ms=8.0), -1.0)
    return y


def ogg_safe(z, ceil=-0.3, margin=0.05):
    for _ in range(6):
        over = fx.peak_db(fx.roundtrip(z, SR)) - (ceil - margin)
        if over <= 0:
            break
        z = fx.limit(z, SR, fx.peak_db(z) - over - margin, release_ms=8.0)
    return z


def level(z, rel):
    for _ in range(6):
        p = fx.preview(z, SR, rel)[0]
        miss = fx.mmax(p[:, None], fx.OUT_RATE) - AIM
        if abs(miss) <= 0.25:
            break
        z = ogg_safe(fx.gain(z, -miss))
    return z, p


def render(ev, cr):
    rng = np.random.default_rng(SEEDS[ev])
    y = BUILD[ev](cr, rng)
    h = HIT[ev]
    if h > 0:
        y = fx.align(y, SR, 1000 * h)
    else:
        y = fx.shift(fx.trim(y, SR, -80, 0.0, trail=False), SR, LEAD_S)
    y = fx.finish(y, SR, end_db=-95, keep_start=True)
    y = tame(y, PEAK_GAP.get(ev, 13.0))
    rel = "reload/flamer_" + ev
    for t60 in (0.08, 0.14, 0.22, 0.35):
        z = fx.finish(tail_end(y, -32, t60), SR, end_db=-90, keep_start=True)
        z, p = level(ogg_safe(z), rel)
        end = fx.measure(p[:, None], fx.OUT_RATE)["end_db"]
        if end <= -61:
            break
    return z


def check(events):
    import json
    hits = {}
    for ev in events:
        p = os.path.join(OUT, "flamer_%s.ogg" % ev)          # a render ps2.py has not mastered yet,
        if not os.path.exists(p):                              # else the shipped one (16-bit PCM .wav)
            p = os.path.join(OUT, "flamer_%s%s" % (ev, fx.ps2.game_ext("reload/flamer_%s.ogg" % ev)))
        x, sr = fx.read(p, mono=True)
        if sr != fx.OUT_RATE:
            tmp = os.path.join(fx._tmpdir(), "flamer_%s%s" % (ev, fx.ps2.game_ext("reload/flamer_%s.ogg" % ev)))
            fx.master_copy(p, tmp, "reload/flamer_" + ev)
            p = tmp
        m = fx.metrics(p, store=22050)
        on = [round(v, 1) for v in m["onsets_ms"]]
        hits[ev] = m["onset_main_ms"]
        print("%-6s dur %.3f Mmax %.1f peak %.1f b %s cent %4d crest %.1f t20 %3.0f tail40 %3.0f lead %.1f trail %.1f "
              "end %.0f  main onset %.1f ms (hit_at %.0f)  onsets %s" % (
                  ev, m["dur"], m["Mmax"], m["peak"], [round(m[k], 1) for k in ("b80", "b250", "b2k", "b6k", "bhi")],
                  m["centroid"], m["crest100"], m["t20_ms"], m["tail40_ms"], m["lead_ms"], m["trail_ms"], m["end_db"],
                  m["onset_main_ms"], 1000 * HIT[ev], on[:6]))
    return hits


def main(argv):
    if "--why" in argv:
        for k, v in REASONS.items():
            print("%s: %s" % (k, v))
        return
    evs = [a for a in argv if not a.startswith("-")] or EVENTS
    if "--check" in argv:
        check(evs)
        return
    cr = fx.Credits(GEN)
    os.makedirs(OUT, exist_ok=True)
    for ev in EVENTS:                                   # the credits always cover all ten
        with warnings.catch_warnings():
            warnings.simplefilter("ignore")
            if ev not in evs:
                BUILD[ev](cr, np.random.default_rng(SEEDS[ev]))
                continue
            y = render(ev, cr)
        fx.write(os.path.join(OUT, "flamer_%s.ogg" % ev), y, SR)
        print("wrote audio/reload/flamer_%s.ogg  %.3f s  peak %.2f (unmastered)" % (ev, len(y) / SR, fx.peak_db(y)))
    cr.dump()


if __name__ == "__main__":
    main(sys.argv[1:])
