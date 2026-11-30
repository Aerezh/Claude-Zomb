#!/usr/bin/env python3
"""
SUPERSEDED (Nov 2026): the slaughterhouse's shipped sounds are now built by audio/slaughterhouse_el.py from
ElevenLabs takes (audio/slaughter_src/), processed to be heavier and darker, and its credits replace this
script's. This all-synthesis build is kept for reference only: running it would overwrite audio/slaughter/*
(and audio/credits/slaughterhouse.json) with the old sounds. It does not write flies_loop (the carcass
flies' own voice, new in slaughterhouse_el.py). The description below is of the old sounds.

The slaughterhouse's sound (THE SLAUGHTERHOUSE map, scripts/maps/slaughterhouse.gd), in the PS2 style.

How the game plays these (scripts/autoload/sfx.gd): bed_loop is the map's bed, non-positional on the
dry SFX bus at -8 dB, looped by Godot. The one-shots are fired by _slaughter_tick() at random intervals
(SLAUGHTER_GROUPS) and placed by _play_around() in 3D: at the map's sound anchors (amb_spots: pen
centres for the squeals and grunts, the rails for the chains, the machines, under the hanging carcasses
for the drips) when one is in range, else in a random direction round the listener, with area_mask 0
(the space is baked into these files). ice_* plays only while the listener stands in the freezer.
flies_swarm_loop is the voice of the "big" fly emitters over the corpse pit (the other fly spots use
sfx/flies); lamp_buzz_loop is an optional positional loop for the pens' failing lamps. step_tile_* and
step_grate_* replace the player's "step" on this map (tile everywhere, grate on the pit walkways). Every
gameplay sound on this map plays through the "Cave" bus, whose reverb follows the room the listener is
in (sfx.gd SLAUGHTER_ZONES), and every 3D one also through its source room's Area3D bus (AbBig, AbPit,
AbRoom, AbSmall, AbCorridor, AbFreezer).

  bed_loop          60.00 s seamless STEREO bed (store 22050): the dead plant's room tone. A ventilation
                    duct drone (noise through wandering 60-180 Hz duct resonances, two detuned 71/73.5 Hz
                    fan tones beating slowly), a faint 50 Hz mains hum with lamp-ballast buzz harmonics
                    (100 Hz family, 200-1600 Hz), far viscous drips and the odd far metal tick, all in a
                    big dark hall run cyclically (seam clean). L/R decorrelated.
  squeal_far_0..5   2-4.5 s (store 16000): a pig squealing somewhere far off in the building. Synthesised
                    voice: a harsh harmonic source on an f0 contour that rises 450-600 -> 1100-1500 Hz and
                    breaks (a crack down ~40 % for 60-120 ms with period doubling), 1-3 bursts with a
                    noisy in-breath between, jitter 2-3 %, shimmer, a subharmonic roughness that comes and
                    goes, aspiration noise pulsed with the glottis, nasal formants (~1.1/2.3/3.3 kHz with
                    a 600 Hz nasal pole), driven hot; band-limited to 3.5 kHz; in a far big hall
                    (predelay 60-90 ms, early taps to ~210 ms, RT60 2.4-3.0 s, mostly wet).
                    squeal_far_3 and _5 are slowed 25-32 % (lower, longer: uncanny).
  squeal_near_0..2  1.5-3 s (store 22050): the same, close and harsher (6 kHz top, more drive, a room
                    reverb, predelay 12-20 ms): a rare jump scare.
  grunt_0..3        0.6-1.8 s (store 16000): grunts and snorts. A 70-140 Hz glottal pulse train (falling
                    contour per grunt, jitter 4 %) through formants (F1 ~450, F2 ~1100, nasal 250 Hz),
                    2-5 grunts, nasal snort bursts (noise 400-2000 Hz fluttering at 25-40 Hz), a quiet
                    layer of a man imitating a pig (public domain, pitched -15..-25 %, -9 dB re the
                    synthesis: a texture, never presented as a pig), in a medium room.
  chain_0..3        1.5-3 s (store 22050): a hook trolley jolted into rolling a little way along a meat
                    rail: a jolt (thud + struck rail partials), the wheel's roll (bumps at 7-14 Hz exciting
                    the rail's modes, slowing), chain rattle (a recorded chain, gated to the motion, plus
                    synthesised clinks), the chain slapping a carcass (dull thuds), a knock as it stops.
                    Hall.
  creak_0..3        1-2.5 s (store 16000): a gambrel hook creaking under a swaying carcass: metal
                    stick-slip (pulses at 14-45 Hz whose rate follows the sway's speed: two creaks per
                    sway) ringing hook/trolley modes 380-2300 Hz, a faint squeal tone riding it. Room.
  drip_0..3         0.5-1.5 s (store 22050): thick blood dripping into a pool: a slower, lower bubble than
                    the mine's water (350-700 Hz, chirp time constant 9-14 ms, ring 18-26 ms), a dull
                    viscous "thup" body, a sticky pop; drip_2 is a pair, drip_3 a string of three
                    smaller drops. Big room.
  machine_0..2      2-4 s (store 22050): dead machinery somewhere in the plant: a conveyor lurching
                    (motor whine and gear rattle, clunks), a compressor kicking on, sputtering and dying
                    (piston knocks slowing, hum falling), a hydraulic sigh (a valve clunk, hiss falling
                    from 3 kHz to 600 Hz, a groan). Far hall, band-limited to 3.5 kHz.
  ice_0..2          0.6-1.5 s (store 22050): the freezer: frost ticks (tiny clicks, accelerating), an ice
                    creak (slow stick-slip through 200-900 Hz with a crackle), an ice crack (a dispersive
                    falling chirp "pew" 4 kHz -> 800 Hz and ticks). A small dead (damped) room.
  flies_swarm_loop  20.00 s seamless mono (store 16000): a dense swarm over the pit: 34 flies, each a
                    buzzing tone 160-280 Hz with wing harmonics (to ~3 kHz), its pitch wandering and
                    Doppler-tied to its approach, its level swelling as it passes; a faint layer of a
                    bumblebee recording (public domain) pitched up for body; the whole swarm swelling.
  lamp_buzz_loop    8.00 s seamless mono (store 16000): a failing lamp ballast: a 100 Hz buzz (rectified
                    mains, harmonics to ~3 kHz), stuttering cut-outs with arcing ticks. Every tone is an
                    integer number of cycles per 8 s, so the loop is periodic.
  step_tile_0..3    0.18-0.26 s (store 22050): a boot on wet tile: a hard heel click (tile modes 1.8-5 kHz),
                    the boot's thud, a short squelch (sucking noise and 1-2 small bubble pops). DRY.
  step_grate_0..3   0.22-0.32 s (store 22050): a boot on steel grating: a clank (inharmonic bar modes
                    420-3300 Hz), the deck's short ring and a second rattle 10-25 ms later. DRY.

Building it: synthesis first (ps2fx), a few recordings from lib/ as layers (credits in
audio/credits/slaughterhouse.json), band-limited, baked SPU-like spaces (ps2fx.spu_reverb). Unmastered
48 kHz output; audio/ps2.py masters it later (never here). No real pig recordings are used: the pigs
are synthesised (the one human pig imitation is a grunt texture under the synthesis). Levels:
ps2fx.match_ref against each file's reference (ps2fx.REF_ALIAS: squeal_far <-> mine/howl_*,
squeal_near <-> zombie/zshriek_*, grunt <-> zombie/zmoan_*, chain/creak <-> mine/creak_*,
drip <-> mine/drip_*, machine <-> ambience/clank_*, ice <-> mine/pebble_*, steps <-> sfx/hit (as
sfx/step), bed <-> mine/wind_loop, swarm and lamp buzz <-> sfx/flies). The relative offsets the design
asks (grunts -6 dB under the moans, the bed -3 dB under the mine's wind, the swarm +2 dB over the
flies) are set in sfx.gd's play volumes (grunt -10..-4 dB, bed -8 vs the mine's -5, swarm voice -2 vs
-4), so every file meets its own reference here.
Seeded: a re-run writes the same files.

Checks: python3 -B audio/ps2check.py slaughter audio/slaughter/*  (rows: ps2check.py "--- slaughter"; the
brief has no rows for these new sounds, so the rows describe this design). All HARD checks pass.
Out-of-range targets and why (one line each):
  - step_grate_1: 2-6 kHz 60 % / tail40 98 ms: its deck rattles brighter and shorter than the others (a variant).
  - step_tile_0: "dry: 1 echo bump at 80 ms": the squelch's second bubble pop, not a reflection.
  - drips 1.3-1.7 s (design 0.5-1.5): the big room's tail (RT60 1.4-1.6 s) carries the level the mine's drips have.

Sources (lib/, all PD / CC BY; see audio/credits/slaughterhouse.json):
  voice/man_grunts_like_pig (PD, stilgar), metal/wws_wardrobechainloweringandraising (CC BY 4.0, Work With
  Sounds / Technical Museum of Slovenia), insects/hummel_bee (PD, soerena).

Usage:  python3 -B audio/slaughterhouse.py [names...]   names: bed squeal_far squeal_near grunt chain
                                                     creak drip machine ice swarm lamp step_tile
                                                     step_grate (default: all)
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True                 # no __pycache__ in audio/ (a Godot resource folder)
import numpy as np                            # noqa: E402
import ps2fx as fx                            # noqa: E402

SR = fx.SR
OUT = os.environ.get("GP_SL_OUT") or os.path.join(fx.AUDIO, "slaughter")   # (GP_SL_OUT: a scratch folder, for checks)
cr = fx.Credits("slaughterhouse")
REPORT = {}
LOOPS = ("bed_loop", "flies_swarm_loop", "lamp_buzz_loop")


def out_rel(name):
    return "audio/slaughter/%s.ogg" % name


_CACHE = {}


def src(name, output, use, start=None, end=None):
    """A lib recording (or a stretch) at SR, mono, recorded in the credits for output."""
    key = (name, start, end)
    if key not in _CACHE:
        x, _, _ = fx.load(name, start, end, sr=SR, quiet=True)
        _CACHE[key] = x
    cr.use(out_rel(output), name, use + ("" if start is None and end is None else
                                         " (%.3f-%.3f s of the file)" % (start or 0.0, end)))
    return _CACHE[key].copy()


def slow(n, rate, lo, hi, rng, pts=None):
    """A slowly wandering control curve between lo and hi (cosine-interpolated random points)."""
    k = pts or max(4, int(n / SR * rate) + 4)
    v = rng.uniform(lo, hi, k)
    t = np.linspace(0, 1, k)
    u = np.linspace(0, 1, n)
    i = np.clip(np.searchsorted(t, u, side="right") - 1, 0, k - 2)
    w = (u - t[i]) / (t[i + 1] - t[i])
    w = 0.5 - 0.5 * np.cos(np.pi * w)
    return v[i] + (v[i + 1] - v[i]) * w


def lpn(n, fc, rng, sr=SR):
    """Unit-std low-passed noise (a jitter / shimmer control)."""
    z = fx.lowpass(rng.standard_normal(n), sr, fc, 2)
    return z / (np.std(z) + 1e-12)


def rms(x):
    return float(np.sqrt(np.mean(np.asarray(x) ** 2)) + 1e-12)


def unit(x):
    return x / rms(x)


def space(x, rt60, predelay, wet, taps, lp=5000.0, damp=3000.0, size=1.2, hp=120.0, stereo=False):
    """A baked SPU-like space; the input is padded so the whole tail fits (finish() trims it)."""
    x = fx.pad(x, len(x) + fx.n_(1.1 * rt60, SR))
    return fx.spu_reverb(x, SR, rt60=rt60, predelay_ms=predelay, wet_db=wet, damp_hz=damp, lp_hz=lp,
                         hp_hz=hp, early_taps=taps, size=size, stereo=stereo)


def finalize(name, y, loop=False, end_db=-72.0):
    """Trim (one-shot rules), match the mix rule on the mastered preview, write UNMASTERED (.ogg).
    Class-M references also set a peak window: a file whose peak sits over it gets its peaks
    limited by the excess (and is matched again), so the loudest moment stays in the reference's
    proportion to its level."""
    rel = "slaughter/" + name
    if not loop:
        y = fx.finish(y, SR, end_db=end_db)
    y = y * fx.undb(-1.0 - fx.peak_db(y))
    y, rep = fx.match_ref(y, SR, rel)
    for _ in range(4):
        hi = rep.get("peak_hi")
        if hi is None or rep["peak"] <= hi - 0.4:
            break
        y = fx.limit(y, SR, fx.peak_db(y) - (rep["peak"] - (hi - 0.8)), release_ms=40.0)
        y, rep = fx.match_ref(y, SR, rel)
    if not loop and (rep.get("limited") or rep.get("peak_hi") is not None):
        y = fx.finish(y, SR, end_db=end_db)
    fx.write(os.path.join(OUT, name + ".ogg"), y, SR)
    REPORT[name] = {k: (round(v, 2) if isinstance(v, float) else v) for k, v in rep.items()
                    if k in ("L", "L_ref", "Lbar", "Lbar_ref", "miss_db", "level_ok", "peak", "peak_ok",
                             "gain_db", "limited", "limit_gr_db")}
    print("%-18s %5.2f s %s" % (name, len(y) / SR, REPORT[name]), flush=True)
    return y


def env_pts(pts, n):
    """Breakpoint envelope over n samples, points (t_s, level), cosine segments."""
    d = n / SR
    return fx.fit(fx.env(pts, d, SR, "cos"), n)


# ------------------------------------------------------------ the pig voice

def pig_voice(f0, rng, nharm=9, tilt=0.65, jitter=0.025, shimmer=0.18, sub=None, breath_db=-10.0,
              forms=None, drive=8.0, ceiling=7000.0, rough=0.3):
    """A harsh voiced source on the per-sample contour f0: band-limited harmonics with a spectral tilt
    (1/k^tilt), jitter (low-passed f0 noise), shimmer (amplitude noise), a subharmonic (f0/2 AM) whose
    depth `sub` (per-sample 0..1) roughens it, aspiration noise pulsed with the glottis, then formants
    and a tanh drive. Returns the voice (unit RMS)."""
    n = len(f0)
    f = f0 * (1.0 + jitter * lpn(n, 45.0, rng)) * (1.0 + 0.4 * jitter * lpn(n, 9.0, rng))
    amps = [1.0 / k ** tilt for k in range(1, nharm + 1)]
    v = fx.harmonic(f, n / SR, SR, amps, ceiling=ceiling)
    ph = 2 * np.pi * np.cumsum(f) / SR
    if sub is not None:
        v = v * (1.0 + sub * np.sin(0.5 * ph + 0.7))          # period doubling: energy at f0/2 multiples
    v = v * np.clip(1.0 + shimmer * lpn(n, 60.0, rng), 0.2, 2.0)
    v = v * np.clip(1.0 + rough * lpn(n, 32.0, rng), 0.05, 2.5)     # a ragged, fluttering throat
    pulse = (0.5 + 0.5 * np.cos(ph)) ** 4
    asp = fx.bandpass(rng.standard_normal(n), SR, 1200, 5500) * pulse
    v = unit(v) + fx.undb(breath_db) * unit(asp) * 1.6
    forms = forms or [(600, 220, -7.0), (1150, 260, 0.0), (2300, 380, -2.0), (3300, 520, -6.0)]
    y = fx.formants(v, SR, forms) + 0.35 * v
    y = fx.saturate(unit(y) * 0.3, drive, "tanh")
    return unit(y)


def squeal_burst(rng, dur, f_lo, f_hi, brk, harsh=1.0):
    """One squeal: f0 rises f_lo -> f_hi over the first ~30 %, wobbles, (optionally) cracks down ~40 %
    with period doubling, then sags at the end. Returns (voice, amplitude envelope applied)."""
    n = fx.n_(dur, SR)
    u = np.linspace(0, 1, n)
    rise = rng.uniform(0.18, 0.35)
    c = f_lo + (f_hi - f_lo) * (1 - np.exp(-u / (rise / 3)))
    c *= 1 - rng.uniform(0.12, 0.3) * np.clip((u - 0.78) / 0.22, 0, 1) ** 1.5     # the sag at the end
    c *= 1 + 0.035 * np.sin(2 * np.pi * rng.uniform(5.5, 8.0) * u * dur)          # a tremble
    c *= 1 + 0.05 * lpn(n, 3.0, rng)                                              # and a wander
    sub = 0.35 * harsh * (0.5 + 0.5 * slow(n, 4.0, 0.0, 1.0, rng))
    if brk:
        b0 = rng.uniform(0.45, 0.7)
        bl = rng.uniform(0.06, 0.12) / dur
        w = np.clip(np.minimum((u - b0) / 0.012, (b0 + bl - u) / 0.012), 0, 1)
        c *= 1 - 0.4 * w                                                          # the crack
        sub = sub + 0.75 * w
    v = pig_voice(c, rng, sub=np.clip(sub, 0, 1), drive=8.0 + 4.0 * harsh, jitter=0.022 + 0.01 * harsh)
    a = env_pts([(0, 0), (rng.uniform(0.03, 0.06), 1), (dur * 0.5, rng.uniform(0.8, 1.0)),
                 (dur - 0.12, 0.85), (dur, 0)], n)
    return v * a


def inbreath(rng, dur):
    """The noisy, whistling in-breath between squeals."""
    n = fx.n_(dur, SR)
    x = fx.bandpass(rng.standard_normal(n), SR, 1400, 4200)
    x = x + 0.5 * fx.resonator(rng.standard_normal(n), SR, rng.uniform(1800, 2600), 14)
    return unit(x) * env_pts([(0, 0), (dur * 0.7, 1), (dur, 0)], n)


def squeal_dry(rng, nb, harsh=1.0, fl=(450, 600), fh=(1100, 1500)):
    layers = []
    t = 0.0
    for b in range(nb):
        d = rng.choice([rng.uniform(0.2, 0.35), rng.uniform(0.45, 1.1)]) if b < nb - 1 else rng.uniform(0.7, 1.3)
        fhi = rng.uniform(*fh) * (1.0 - 0.06 * b)
        layers.append((squeal_burst(rng, d, rng.uniform(*fl), fhi, brk=rng.uniform() < 0.7, harsh=harsh),
                       t, -1.5 * b))
        t += d
        if b < nb - 1:
            g = rng.uniform(0.1, 0.28)
            layers.append((inbreath(rng, g), t, -12.0))
            t += g
    return fx.mix(layers, SR)


def squeal_far(i):
    name = "squeal_far_%d" % i
    rng = np.random.default_rng(1100 + i)
    nb = [2, 1, 3, 2, 2, 1][i]
    y = squeal_dry(rng, nb, harsh=[1.0, 0.8, 1.0, 0.9, 1.2, 1.0][i])
    slowr = {3: 0.75, 5: 0.68}.get(i)
    if slowr:                                           # uncanny: slowed (lower and longer)
        y = fx.pitch(y, slowr)
    y = fx.eq(y, SR, [("hp", 280), ("hp", 280), ("peak", 1300, 3, 1.0), ("lp", 3500, 4), ("lp", 3500, 4)])
    pre = [70.0, 85.0, 62.0, 90.0, 75.0, 66.0][i]
    y = space(y, rt60=[2.6, 2.9, 2.4, 2.6, 2.7, 2.8][i], predelay=pre, wet=[-1.5, -0.5, -2.0, 0.0, -1.0, -1.0][i],
              taps=[(pre, -1), (pre + 23, -2), (pre + 51, -3), (pre + 88, -5), (pre + 131, -7)],
              lp=3400.0, damp=2200.0, size=1.5, hp=200.0)
    y = fx.lowpass(y, SR, 3500, 4)
    y *= env_pts([(0, 0.4), (0.06, 1.0), (len(y) / SR, 1.0)], len(y))   # distance softens the onset
    return finalize(name, y)


def squeal_near(i):
    name = "squeal_near_%d" % i
    rng = np.random.default_rng(1200 + i)
    y = squeal_dry(rng, [2, 1, 2][i], harsh=1.5, fl=(520, 700), fh=(1250, 1600))
    y = fx.eq(y, SR, [("hp", 220), ("peak", 2400, 3, 1.0), ("lp", 6500, 4)])
    y = fx.limit_to_crest(y, SR, 10.0)
    pre = [14.0, 18.0, 12.0][i]
    y = space(y, rt60=[1.3, 1.4, 1.0][i], predelay=pre, wet=-9.0,
              taps=[(pre, -2), (pre + 9, -3), (pre + 21, -5), (pre + 37, -7)], lp=6500.0, damp=4000.0, size=1.0)
    return finalize(name, y, end_db=-78.0)


# ------------------------------------------------------------ grunts

PIG_MAN = "voice/man_grunts_like_pig"
PIG_MAN_CUTS = [(0.25, 1.0), (4.0, 4.75), (13.75, 14.6), (18.75, 19.5)]


def grunt_one(rng, dur, f_hi, f_lo):
    n = fx.n_(dur, SR)
    u = np.linspace(0, 1, n)
    f0 = f_lo + (f_hi - f_lo) * np.exp(-u / rng.uniform(0.3, 0.6))
    f = f0 * (1 + 0.04 * lpn(n, 70.0, rng))
    v = fx.harmonic(f, dur, SR, [1.0 / k ** 1.05 for k in range(1, 46)], ceiling=6500)
    v *= np.clip(1 + 0.3 * lpn(n, 40.0, rng), 0.1, 2.0)                    # a rough, gravelly voice
    v = unit(v) + 0.15 * unit(fx.bandpass(rng.standard_normal(n), SR, 300, 2500))
    y = fx.formants(v, SR, [(250, 90, 2.0), (450, 140, 0.0), (1100, 220, -4.0), (2400, 400, -12.0)]) + 0.2 * v
    y = fx.saturate(unit(y) * 0.3, 6, "tanh")
    return unit(y) * env_pts([(0, 0), (0.025, 1), (dur * 0.6, 0.8), (dur, 0)], n)


def snort(rng, dur):
    n = fx.n_(dur, SR)
    x = fx.bandpass(rng.standard_normal(n), SR, 400, 2000)
    t = np.arange(n) / SR
    flutter = 0.55 + 0.45 * np.sin(2 * np.pi * rng.uniform(25, 40) * t) ** 2
    x = fx.formants(x, SR, [(700, 200, 0.0), (1400, 300, -3.0)]) + 0.3 * x
    x = fx.lowpass(x, SR, 2500, 4)                          # a wet nasal snort, not a hiss
    return unit(x * flutter) * env_pts([(0, 0), (0.01, 1), (dur * 0.4, 0.6), (dur, 0)], n)


def grunt(i):
    name = "grunt_%d" % i
    rng = np.random.default_rng(1300 + i)
    k = [3, 2, 4, 3][i]
    layers = []
    t = 0.0
    for j in range(k):
        d = rng.uniform(0.12, 0.32)
        layers.append((grunt_one(rng, d, rng.uniform(110, 140), rng.uniform(70, 90)), t, -rng.uniform(0, 4)))
        if rng.uniform() < 0.35 or (i == 1 and j == 1):
            layers.append((snort(rng, rng.uniform(0.12, 0.22)), t + d + 0.02, -10.0))
            t += 0.2
        t += d + rng.uniform(0.04, 0.22)
    syn = fx.mix(layers, SR)
    a, b = PIG_MAN_CUTS[i]
    ratio = [0.82, 0.78, 0.85, 0.75][i]
    man = src(PIG_MAN, name, "a man imitating a pig's grunt, pitched %d %%, a quiet texture under the "
              "synthesised grunts (-9 dB)" % round(100 * (ratio - 1)), a, b)
    man = fx.eq(fx.pitch(man, ratio), SR, [("hp", 90), ("lp", 3000)])
    man = fx.fit(man, len(syn)) * env_pts([(0, 1), (len(syn) / SR * 0.8, 1), (len(syn) / SR, 0)], len(syn))
    y = unit(syn) + fx.undb(-9.0) * unit(man)
    y = fx.eq(y, SR, [("hp", 60), ("hp", 60), ("lp", 3600, 4)])
    y = fx.compress(fx.normalize(y, -1.0), SR, threshold_db=-20, ratio=4, attack_ms=3, release_ms=120, lookahead_ms=3)
    y = fx.limit_to_crest(y, SR, 11.0)
    y = space(y, rt60=[1.3, 1.5, 1.2, 1.4][i], predelay=25.0, wet=-7.0,
              taps=[(25, -1), (37, -2), (52, -4), (74, -6)], lp=4000.0, damp=2600.0, size=1.1, hp=90.0)
    return finalize(name, y)


# ------------------------------------------------------------ chains (hook trolley on the rail)

CHAIN = "metal/wws_wardrobechainloweringandraising"
RAIL_MODES = [523.0, 1187.0, 1873.0, 2934.0, 4120.0]


def thud(rng, f_hi=130.0, f_lo=60.0, length=0.15):
    n = fx.n_(length, SR)
    t = np.arange(n) / SR
    f = f_lo + (f_hi - f_lo) * np.exp(-t / 0.025)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (length * 0.35))
    return fx.saturate(y, 6, "tanh") * np.minimum(t / 0.0008, 1)


def clinks(rng, n, density, lo=1800.0, hi=5200.0):
    """Small metal clinks: an excitation train (density per sample) through short inharmonic partials."""
    exc = np.zeros(n)
    p = np.clip(density, 0, None) / SR
    hits = np.where(rng.uniform(size=n) < p)[0]
    exc[hits] = fx.undb(rng.uniform(-14, 0, len(hits)))
    fr = list(rng.uniform(lo, hi, 5))
    return fx.modes(exc, SR, fr, [0.05, 0.07, 0.04, 0.09, 0.06], [1.0, 0.7, 0.8, 0.5, 0.4], dur=n / SR)


def chain(i):
    name = "chain_%d" % i
    rng = np.random.default_rng(1400 + i)
    dur = [1.6, 2.0, 1.4, 1.9][i]
    n = fx.n_(dur, SR)
    roll = [0.9, 1.3, 0.7, 1.2][i]                               # how long it rolls (s)
    # motion: a jolt, then speed decaying to a stop at `roll`
    t = np.arange(n) / SR
    speed = np.clip(1.0 - t / roll, 0, 1) ** 0.8 * np.minimum(t / 0.04, 1)
    rate = 7.0 + 7.0 * speed                                      # wheel bumps per second
    ph = np.cumsum(rate * (speed > 0.02)) / SR
    k = np.where(np.diff(np.floor(ph)) > 0)[0]
    exc = np.zeros(n)
    exc[k] = speed[k] * fx.undb(rng.uniform(-6, 0, len(k)))
    exc = np.convolve(exc, np.hanning(fx.n_(0.002, SR)), "same")
    rail = fx.modes(exc, SR, [f * rng.uniform(0.97, 1.03) for f in RAIL_MODES], [0.25, 0.2, 0.15, 0.12, 0.08],
                    [0.7, 1.0, 0.6, 0.4, 0.25], dur=dur)
    rumble = fx.lowpass(rng.standard_normal(n), SR, 380, 2) * speed
    # the jolt and the stop
    jolt = fx.partials([f * 0.98 for f in RAIL_MODES], [1.0, 0.8, 0.6, 0.4, 0.3], [0.6, 0.5, 0.4, 0.3, 0.2], 0.8, SR, rng)
    knock = fx.partials([f * 1.02 for f in RAIL_MODES], [0.8, 1.0, 0.5, 0.4, 0.2], [0.4, 0.35, 0.3, 0.2, 0.15], 0.6, SR, rng)
    # the chain: a recorded chain rattle gated to the motion, plus synthesised clinks
    c0 = [8.5, 10.4, 12.3, 14.1][i]
    ch = src(CHAIN, name, "chain rattle, band-passed, gated to the trolley's motion", c0, c0 + dur + 0.1)
    ch = fx.fit(fx.bandpass(ch, SR, 700, 6000, order=2), n)
    ch_env = np.clip(speed * 1.2 + 0.25 * np.exp(-np.maximum(t - roll, 0) / 0.15) * (t > 0.0), 0, 1)
    cl = clinks(rng, n, 60.0 * speed + 25.0 * np.exp(-np.maximum(t - roll, 0) / 0.12))
    layers = [(unit(rail), 0, -10.0), (unit(rumble), 0, -14.0), (unit(jolt), 0, -2.0), (thud(rng, 140, 65, 0.14), 0, -8.0),
              (unit(ch * ch_env), 0, -5.0), (unit(cl), 0, -9.0),
              (unit(knock), roll, -5.0), (thud(rng, 120, 60, 0.12), roll, -10.0)]
    for s in range([2, 1, 1, 2][i]):                               # the chain slapping a carcass
        layers.append((fx.lowpass(thud(rng, 110, 70, 0.1), SR, 500), rng.uniform(0.15, roll), -9.0))
    y = fx.mix(layers, SR)
    y = fx.eq(y, SR, [("hp", 80), ("peak", 250, -3, 1.0), ("lp", 7000, 4)])
    y = fx.compress(fx.normalize(y, -1.0), SR, threshold_db=-16, ratio=3, attack_ms=3, release_ms=150)
    y = fx.limit_to_crest(y, SR, 12.0)                     # the jolt stays a hit, not a spike over the roll
    y = space(y, rt60=[1.8, 1.9, 1.7, 1.9][i], predelay=35.0, wet=-7.0,
              taps=[(35, -1), (51, -2), (73, -4), (104, -6)], lp=5500.0, damp=3000.0, size=1.3)
    return finalize(name, y)


# ------------------------------------------------------------ creak (gambrel hook under a swaying carcass)

def creak(i):
    name = "creak_%d" % i
    rng = np.random.default_rng(1500 + i)
    dur = [1.4, 1.5, 1.1, 1.7][i]
    n = fx.n_(dur, SR)
    t = np.arange(n) / SR
    sway = [1.3, 1.0, 1.6, 1.15][i]                     # sway period (s): two creaks per sway
    spd = np.abs(np.sin(np.pi * t / (sway / 2) * 0.5 + rng.uniform(0, 0.4))) ** 1.5
    rate = [14, 18, 22, 16][i] + [24, 22, 23, 27][i] * spd
    ph = np.cumsum(rate) / SR
    k = np.where(np.diff(np.floor(ph)) > 0)[0]
    k = np.clip(k + np.round(rng.uniform(-0.12, 0.12, len(k)) * SR / rate[k]).astype(int), 0, n - 1)
    exc = np.zeros(n)
    exc[k] = spd[k] ** 0.7 * fx.undb(rng.uniform(-6, 0, len(k)))
    exc = np.convolve(exc, np.hanning(fx.n_(0.0012, SR)), "same")
    fr = [f * rng.uniform(0.94, 1.06) for f in [380.0, 610.0, 1040.0, 1550.0, 2300.0]]
    body = fx.modes(exc, SR, fr, [0.18, 0.15, 0.12, 0.1, 0.07], [0.6, 1.0, 0.8, 0.5, 0.3], dur=dur)
    body = fx.saturate(body, 5, "tanh")
    sq = fx.fm(np.full(n, [820.0, 960.0, 760.0, 900.0][i]) * (1 + 0.06 * spd), 0.5, 0.8 * spd, dur, SR)
    sq *= spd * (0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(rate) / SR) ** 2)
    shape = env_pts([(0, 0), (0.08, 1), (dur * 0.8, 0.9), (dur, 0)], n)
    y = (unit(body) + fx.undb(-14.0) * unit(sq)) * shape
    y = fx.eq(y, SR, [("hp", 160), ("peak", 900, 2, 0.8), ("lp", 5000)])
    y = fx.compress(fx.normalize(y, -1.0), SR, threshold_db=-14, ratio=3, attack_ms=4, release_ms=160)
    y = space(y, rt60=[1.4, 1.5, 1.3, 1.4][i], predelay=20.0, wet=-9.0,
              taps=[(20, -1), (31, -2), (45, -4), (63, -6)], lp=5000.0, damp=3000.0, size=1.1)
    return finalize(name, y)


# ------------------------------------------------------------ drip (blood into a pool)

def blob(rng, f0, f1, rise, tau, n_s=0.16):
    """A viscous drop into a pool: a slow, low bubble chirp, a dull body, a sticky pop."""
    n = fx.n_(n_s, SR)
    t = np.arange(n) / SR
    jit = 1 + 0.012 * lpn(n, 150.0, rng)
    f = (f0 + (f1 - f0) * (1 - np.exp(-t / rise))) * jit
    plip = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / tau) * np.minimum(t / 0.0006, 1)
    plip += 0.2 * np.sin(2 * np.pi * np.cumsum(2.0 * f) / SR) * np.exp(-t / (tau * 0.6))
    plip = np.tanh(1.6 * plip) / np.tanh(1.6)
    body = fx.lowpass(rng.standard_normal(fx.n_(0.05, SR)), SR, 260) * fx.decay(0.05, SR, 0.04)
    pop = fx.bandpass(rng.standard_normal(fx.n_(0.012, SR)), SR, 600, 1800) * fx.decay(0.012, SR, 0.01)
    return fx.mix([(plip, 0, 0.0), (unit(body) * rms(plip), 0, -6.0), (unit(pop) * rms(plip), 0.004, -10.0)], SR)


def drip(i):
    name = "drip_%d" % i
    rng = np.random.default_rng(1600 + i)
    f0 = [420.0, 350.0, 480.0, 520.0][i]
    f1 = [700.0, 610.0, 760.0, 820.0][i]
    layers = [(blob(rng, f0, f1, [0.011, 0.014, 0.010, 0.009][i], [0.022, 0.026, 0.020, 0.018][i]), 0, 0.0)]
    if i == 2:                                            # a pair
        layers.append((blob(rng, f0 * 1.1, f1 * 1.08, 0.010, 0.019), 0.42, -4.0))
    if i == 3:                                            # a string of smaller drops
        for k, at in enumerate([0.21, 0.36]):
            layers.append((blob(rng, f0 * (1.15 + 0.1 * k), f1 * (1.12 + 0.08 * k), 0.008, 0.015), at, -5.0 - 3 * k))
    y = fx.mix(layers, SR)
    y = fx.eq(y, SR, [("hp", 150), ("lp", 5000)])
    y = fx.limit_to_crest(y, SR, [9.5, 9.0, 9.5, 11.0][i])     # thick: a denser drop than the mine's water (peak window)
    y = space(y, rt60=[1.5, 1.6, 1.4, 1.5][i], predelay=24.0, wet=[-8.0, -8.5, -8.0, -9.0][i],
              taps=[(24, 0), (35, -1), (49, -3), (68, -5)], lp=5500.0, damp=3500.0, size=1.3, hp=150.0)
    return finalize(name, y)


# ------------------------------------------------------------ machines (far, dead)

def motor(rng, f, n, harms=12):
    v = fx.harmonic(f, n / SR, SR, [1.0 / k ** 0.9 for k in range(1, harms + 1)], ceiling=4000)
    return v * (1 + 0.2 * lpn(n, 20.0, rng))


def machine(i):
    name = "machine_%d" % i
    rng = np.random.default_rng(1700 + i)
    if i == 0:                                            # a conveyor lurching
        dur = 2.6
        n = fx.n_(dur, SR)
        t = np.arange(n) / SR
        sp = env_pts([(0, 0), (0.35, 1), (1.4, 0.85), (1.9, 0), (dur, 0)], n)
        whine = motor(rng, 28 + 60 * sp, n) * sp
        gear = fx.tone(650 + 250 * sp, dur, SR) * sp ** 2
        cl = clinks(rng, n, 45 * sp, 900, 3200)
        layers = [(unit(whine), 0, 0.0), (unit(gear), 0, -14.0), (unit(cl), 0, -8.0),
                  (thud(rng, 120, 55, 0.25), 0.0, -2.0), (thud(rng, 100, 50, 0.3), 1.9, 0.0),
                  (unit(fx.partials([310, 720, 1190, 1730], [1, .7, .5, .3], [.6, .5, .4, .3], 0.8, SR, rng)), 1.9, -6.0)]
    elif i == 1:                                          # a compressor kicking on and dying
        dur = 3.4
        n = fx.n_(dur, SR)
        t = np.arange(n) / SR
        sp = env_pts([(0, 0), (0.5, 1), (1.2, 0.9), (1.5, 0.5), (1.7, 0.85), (2.9, 0), (dur, 0)], n)
        sput = np.clip(1 - 0.8 * ((t > 1.25) & (t < 1.6)) * (rng.uniform(size=n) < 1) * (0.5 + 0.5 * np.sin(2 * np.pi * 11 * t)), 0, 1)
        sput = fx.lowpass(sput, SR, 40)
        hum = motor(rng, 25 + 25 * sp, n) * sp * sput
        kr = 4 + 16 * sp
        ph = np.cumsum(kr) / SR
        kk = np.where(np.diff(np.floor(ph)) > 0)[0]
        exc = np.zeros(n)
        exc[kk] = sp[kk]
        knocks = fx.modes(np.convolve(exc, np.hanning(fx.n_(0.003, SR)), "same"), SR, [140, 330, 610, 980],
                          [0.12, 0.09, 0.07, 0.05], [1, .8, .5, .3], dur=dur)
        layers = [(unit(hum), 0, 0.0), (unit(knocks), 0, -3.0), (thud(rng, 110, 50, 0.2), 0.0, -4.0),
                  (thud(rng, 90, 45, 0.25), 2.9, -6.0)]
    else:                                                 # a hydraulic sigh
        dur = 2.8
        n = fx.n_(dur, SR)
        t = np.arange(n) / SR
        fc = 3000 * (600 / 3000) ** np.clip((t - 0.1) / 2.2, 0, 1)
        hiss = fx.sweep(rng.standard_normal(n), SR, fc, q=1.5, mode="bp")
        hiss *= env_pts([(0, 0), (0.12, 0), (0.25, 1), (1.6, 0.6), (2.5, 0), (dur, 0)], n)
        groan = fx.tone(68 + 10 * np.exp(-t / 0.8), dur, SR) * env_pts([(0, 0), (0.3, 1), (2.2, 0.3), (dur, 0)], n)
        groan = fx.saturate(groan, 9, "tanh")
        layers = [(thud(rng, 150, 70, 0.18), 0.0, 0.0),
                  (unit(fx.partials([420, 980, 1640, 2300], [1, .8, .5, .3], [.5, .4, .3, .2], 0.6, SR, rng)), 0.0, -4.0),
                  (unit(hiss), 0.1, -3.0), (unit(groan), 0.05, -9.0), (thud(rng, 120, 60, 0.14), 2.4, -8.0)]
    y = fx.mix(layers, SR)
    y = fx.eq(y, SR, [("hp", 45), ("lp", 3400, 4), ("lp", 3400, 4)])
    y = fx.compress(fx.normalize(y, -1.0), SR, threshold_db=-16, ratio=3, attack_ms=5, release_ms=200)
    y = fx.limit_to_crest(y, SR, [30.0, 10.5, 30.0][i])         # machine_1: its knocks inside the peak window
    pre = [60.0, 70.0, 55.0][i]
    y = space(y, rt60=[2.4, 2.4, 2.3][i], predelay=pre, wet=-3.0,
              taps=[(pre, -1), (pre + 27, -2), (pre + 60, -4), (pre + 105, -6)], lp=3400.0, damp=2200.0, size=1.5, hp=60.0)
    y = fx.lowpass(y, SR, 3500, 4)
    return finalize(name, y)


# ------------------------------------------------------------ ice (the freezer)

def tick(rng, f=None):
    n = fx.n_(0.02, SR)
    x = fx.bandpass(rng.standard_normal(n), SR, 2200, 7000) * fx.decay(0.02, SR, rng.uniform(0.004, 0.012))
    fr = f or rng.uniform(3000, 6000)
    x = x + 0.6 * unit(fx.partials([fr, fr * 1.53], [1, .5], [0.02, 0.012], 0.02, SR, rng)) * rms(x)
    return x


def ice(i):
    name = "ice_%d" % i
    rng = np.random.default_rng(1800 + i)
    layers = []
    if i == 0:                                            # frost ticks, accelerating
        t = 0.0
        for k in range(rng.integers(9, 14)):
            layers.append((tick(rng), t, -rng.uniform(0, 9)))
            t += rng.uniform(0.02, 0.12) * (1.0 - 0.05 * k)
    elif i == 1:                                          # an ice creak
        dur = 0.9
        n = fx.n_(dur, SR)
        rate = slow(n, 6.0, 8.0, 20.0, rng)
        ph = np.cumsum(rate) / SR
        k = np.where(np.diff(np.floor(ph)) > 0)[0]
        exc = np.zeros(n)
        exc[k] = fx.undb(rng.uniform(-8, 0, len(k)))
        cr_ = fx.modes(np.convolve(exc, np.hanning(fx.n_(0.001, SR)), "same"), SR, [210, 380, 560, 890],
                       [0.1, 0.08, 0.06, 0.05], [1, .8, .6, .4], dur=dur)
        layers.append((unit(cr_) * env_pts([(0, 0), (0.1, 1), (0.7, 0.8), (dur, 0)], n) * 0.3, 0, 0.0))
        for k2 in range(5):
            layers.append((tick(rng), dur - 0.15 + 0.05 * k2 + rng.uniform(0, 0.03), 8 - 2 * k2 - fx.db(0.3)))
    else:                                                 # an ice crack: a dispersive "pew" and ticks
        n = fx.n_(0.12, SR)
        t = np.arange(n) / SR
        f = 800 + 3200 * np.exp(-t / 0.018)
        pew = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.016)
        layers.append((pew, 0.0, -6.0))
        layers.append((tick(rng, 5200), 0.0, 4.0))
        for k in range(6):
            layers.append((tick(rng), 0.08 + 0.06 * k + rng.uniform(0, 0.04), -8 - 2 * k))
    y = fx.mix(layers, SR)
    y = fx.eq(y, SR, [("hp", 150), ("lp", 8000)])
    y = fx.limit_to_crest(y, SR, [18.5, 30.0, 15.5][i])     # sparse ticks: a high crest, as the pebbles' (peak window)
    y = space(y, rt60=0.55, predelay=6.0, wet=-15.0, taps=[(6, -3), (11, -6), (17, -9)], lp=6000.0,
              damp=1800.0, size=0.7, hp=200.0)
    return finalize(name, y)


# ------------------------------------------------------------ the bed

def bed_loop():
    name = "bed_loop"
    rng = np.random.default_rng(6661)
    L = 60.0
    xf = 4.0
    n = fx.n_(L + xf, SR)
    t = np.arange(n) / SR
    chans = []
    for ch in range(2):
        # the duct drone: noise through wandering duct resonances, rendered at 12 kHz
        lr = 12000
        nl = fx.n_(L + xf, lr)
        nz = rng.standard_normal(nl)
        from scipy.signal import lfilter
        import math
        fc = slow(nl, 0.06, 60, 180, rng)
        d = np.zeros(nl)
        zi = np.zeros(2)
        for a in range(0, nl, 256):
            f = float(np.mean(fc[a:a + 256]))
            w = 2 * math.pi * f / lr
            al = math.sin(w) / (2 * 6.0)
            b = np.array([al, 0, -al]) / (1 + al)
            aa = np.array([1, -2 * math.cos(w) / (1 + al), (1 - al) / (1 + al)])
            d[a:a + 256], zi = lfilter(b, aa, nz[a:a + 256], zi=zi)
        d = d * (0.6 + 0.4 * slow(nl, 0.08, 0, 1, rng))
        d = fx.pad(fx.resample(d, lr, SR), n)
        fan = fx.harmonic(np.full(n, 71.0 + 0.3 * ch), L + xf, SR, [1, .5, .3, .15]) + \
            fx.harmonic(np.full(n, 73.5 - 0.2 * ch), L + xf, SR, [1, .4, .2])
        hum = fx.harmonic(np.full(n, 50.0), L + xf, SR, [0.3, 1.0, 0.5, 0.25])
        buzz = fx.harmonic(np.full(n, 100.0), L + xf, SR, [0.0] + [1.0 / k ** 0.7 for k in range(2, 17)])
        buzz = fx.bandpass(buzz, SR, 200, 1600) * (0.5 + 0.5 * slow(n, 0.1, 0.2, 1.0, rng))
        air = fx.bandpass(rng.standard_normal(n), SR, 400, 2500) * (0.5 + 0.5 * slow(n, 0.12, 0, 1, rng))
        chans.append(fx.mix([(unit(d), 0, 0.0), (unit(fan), 0, -9.0), (unit(hum), 0, -18.0),
                             (unit(buzz), 0, -15.0), (unit(air), 0, -17.0)], SR)[:n])
    Y = np.stack(chans, 1)
    # far events: drips and metal ticks, panned
    ev = np.zeros((n, 2))
    tt = rng.uniform(0.5, 2.0)
    while tt < L + xf - 1.0:
        if rng.uniform() < 0.7:
            e = blob(rng, rng.uniform(350, 520), rng.uniform(600, 800), 0.012, 0.022)
            g = -rng.uniform(18, 26)
        else:
            fr = rng.uniform(900, 2400)
            e = fx.partials([fr, fr * 1.47, fr * 2.31], [1, .6, .3], [0.4, 0.3, 0.2], 0.5, SR, rng) * 0.5
            g = -rng.uniform(20, 28)
        p = rng.uniform(-0.8, 0.8)
        a = fx.n_(tt, SR)
        m = min(len(e), n - a)
        ev[a:a + m, 0] += e[:m] * fx.undb(g) * np.cos((p + 1) * np.pi / 4) * rms(Y)/0.3
        ev[a:a + m, 1] += e[:m] * fx.undb(g) * np.sin((p + 1) * np.pi / 4) * rms(Y)/0.3
        tt += rng.exponential(2.2) + 0.4
    y = Y + ev
    y = fx.eq(y, SR, [("hp", 40), ("hp", 40), ("ls", 150, -4), ("lp", 4000), ("lp", 4000)])
    y = fx.loop_xfade(y, SR, xf, fx.n_(L, SR), power=True)
    y = fx.cyclic(lambda b: fx.spu_reverb(b, SR, rt60=2.8, predelay_ms=45, wet_db=-4.0, damp_hz=2200,
                                          lp_hz=4500, hp_hz=80, size=1.5, stereo=True, tail=False,
                                          early_taps=[(45, 0), (63, -1), (88, -2), (121, -4)]),
                  y, SR, pad_s=4.0)
    return finalize(name, y, loop=True)


# ------------------------------------------------------------ flies over the pit

BEE = "insects/hummel_bee"


def swarm_loop():
    name = "flies_swarm_loop"
    rng = np.random.default_rng(6662)
    L = 20.0
    xf = 3.0
    lr = 16000                                            # rendered at 16 kHz (the store), then up
    nl = fx.n_(L + xf, lr)
    tot = np.zeros(nl)
    for v in range(34):
        base = rng.uniform(160, 280)
        near = slow(nl, rng.uniform(0.15, 0.5), 0.0, 1.0, rng, ) ** 2       # passing close and away
        dop = np.gradient(near) * lr                                      # approaching: higher
        f = base * (1 + 0.035 * lpn(nl, 3.0, rng, lr) + 0.015 * np.sin(2 * np.pi * rng.uniform(4, 9) * np.arange(nl) / lr)
                    + 0.03 * np.clip(dop, -1, 1))
        amps = [0.8, 0.75, 0.6, 0.45, 0.38, 0.3, 0.24, 0.18, 0.14, 0.11, 0.09, 0.07, 0.05, 0.04]
        x = fx.harmonic(f, nl / lr, lr, amps, ceiling=3200)
        x *= (0.08 + 0.92 * near) * (1 + 0.15 * lpn(nl, 25.0, rng, lr))
        tot += x * rng.uniform(0.5, 1.0)
    bee = src(BEE, name, "bumblebee buzz pitched +25 %, a faint body layer under the synthesised swarm", 2.0, 2.0 + (L + xf) / 1.25 + 0.5)
    bee = fx.pad(fx.resample(fx.pitch(bee, 1.25), SR, lr), nl)
    tot = unit(tot) + fx.undb(-14.0) * unit(fx.bandpass(bee, lr, 150, 3000))
    tot *= 0.75 + 0.25 * slow(nl, 0.12, 0.0, 1.0, rng)                    # the swarm swells
    y = fx.pad(fx.resample(tot, lr, SR), fx.n_(L + xf, SR))
    y = fx.eq(y, SR, [("hp", 200), ("hp", 200), ("lp", 3400)])
    y = fx.loop_xfade(y, SR, xf, fx.n_(L, SR), power=True)
    return finalize(name, y, loop=True)


# ------------------------------------------------------------ the failing lamp

def lamp_loop():
    name = "lamp_buzz_loop"
    rng = np.random.default_rng(6663)
    L = 8.0
    n = fx.n_(L, SR)
    t = np.arange(n) / SR
    # rectified mains: a 100 Hz buzz with odd/even harmonics (all integer cycles per 8 s: periodic)
    y = np.zeros(n)
    for k in range(1, 31):
        f = 100.0 * k
        y += (1.0 / k ** 0.8) * np.sin(2 * np.pi * f * t + rng.uniform(0, 2 * np.pi))
    y = np.tanh(1.5 * y / np.max(np.abs(y)) * 2)
    # stutters: cut-outs at fixed positions with arcing ticks (built on the circle: wraps cleanly)
    g = np.ones(n)
    ticks = np.zeros(n)
    for c in [0.7, 2.35, 2.6, 4.9, 6.2, 6.3, 7.4]:
        dl = rng.uniform(0.03, 0.18)
        a = fx.n_(c, SR)
        m = fx.n_(dl, SR)
        idx = (np.arange(a, a + m)) % n
        g[idx] = rng.uniform(0.0, 0.25)
        for j in range(rng.integers(2, 5)):
            p = (a + fx.n_(rng.uniform(0, dl), SR)) % n
            tk = fx.bandpass(rng.standard_normal(fx.n_(0.004, SR)), SR, 1500, 6000) * fx.decay(0.004, SR, 0.003)
            idx2 = (np.arange(p, p + len(tk))) % n
            ticks[idx2] += tk * rng.uniform(0.3, 1.0)
    # smooth the gate on the circle
    k = fx.n_(0.004, SR)
    gg = np.concatenate([g[-k:], g, g[:k]])
    g = np.convolve(gg, np.ones(k) / k, "same")[k:k + n]
    y = y * g * (1 + 0.08 * np.sin(2 * np.pi * 0.25 * t))
    y = unit(y) + 0.25 * unit(ticks)
    y = fx.limit_to_crest(y, SR, 13.0)
    y = fx.cyclic(lambda b: fx.eq(b, SR, [("hp", 150), ("peak", 1200, 4, 1.0), ("lp", 3400)]), y, SR, pad_s=0.5)
    return finalize(name, y, loop=True)


# ------------------------------------------------------------ footsteps

def step_tile(i):
    name = "step_tile_%d" % i
    rng = np.random.default_rng(1900 + i)
    exc = np.zeros(fx.n_(0.2, SR))
    exc[0] = 1.0
    exc[fx.n_(rng.uniform(0.004, 0.009), SR)] = 0.4               # heel then a scuff of the sole
    fr = [f * rng.uniform(0.93, 1.07) for f in [1850.0, 2700.0, 3900.0, 5200.0]]
    click = fx.modes(exc, SR, fr, [0.04, 0.035, 0.03, 0.02], [1, .8, .5, .3], dur=0.2)
    snap = fx.bandpass(rng.standard_normal(fx.n_(0.006, SR)), SR, 2000, 8000) * fx.decay(0.006, SR, 0.004)
    boot = thud(rng, 150, 80, 0.06)
    sq_n = fx.n_(0.12, SR)
    sq = fx.bandpass(rng.standard_normal(sq_n), SR, 350, 1600) * env_pts([(0, 0), (0.02, 1), (0.06, 0.5), (0.12, 0)], sq_n)
    sq *= 0.6 + 0.4 * np.sin(2 * np.pi * rng.uniform(30, 55) * np.arange(sq_n) / SR) ** 2
    pops = [(blob(rng, rng.uniform(600, 900), rng.uniform(1000, 1400), 0.004, 0.008, 0.04), rng.uniform(0.04, 0.09), -4.0)
            for _ in range(rng.integers(1, 3))]
    y = fx.mix([(unit(click), 0, 0.0), (unit(snap), 0, -4.0), (unit(boot), 0.002, -6.0),
                (unit(sq), 0.025, [-9.0, -8.0, -10.0, -8.5][i])] +
               [(unit(p) * 1.0, at, g - 8.0) for p, at, g in pops], SR)
    y = fx.eq(y, SR, [("hp", 70), ("lp", 9000)])
    y = fx.limit_to_crest(y, SR, 13.0)
    return finalize(name, y)


def step_grate(i):
    name = "step_grate_%d" % i
    rng = np.random.default_rng(2000 + i)
    n = fx.n_(0.32, SR)
    exc = np.zeros(n)
    exc[0] = 1.0
    exc[fx.n_(rng.uniform(0.010, 0.025), SR)] = rng.uniform(0.35, 0.6)      # the deck rattles in its frame
    fr = [f * rng.uniform(0.95, 1.05) for f in [420.0, 980.0, 1650.0, 2480.0, 3300.0, 4550.0]]
    ring = fx.modes(exc, SR, fr,
                    [0.2, 0.18, 0.15, 0.12, 0.1, 0.07],
                    [g * np.sin(2 * np.pi * f / SR) / np.sin(2 * np.pi * 1000 / SR)        # (fx.modes' resonators
                     for g, f in zip([0.35, 0.8, 1.0, 0.85, 0.7, 0.45], fr)], dur=0.32)   # favour low modes: level them)
    clank = fx.bandpass(rng.standard_normal(fx.n_(0.01, SR)), SR, 1500, 7000) * fx.decay(0.01, SR, 0.006)
    boot = thud(rng, 140, 75, 0.07)
    y = fx.mix([(unit(ring), 0, 0.0), (unit(clank), 0, 0.0), (unit(boot), 0.001, -5.0)], SR)
    y = fx.eq(y, SR, [("hp", 90), ("lp", 9000)])
    y = fx.limit_to_crest(y, SR, 14.0)
    return finalize(name, y)


BUILD = {
    "bed": lambda: [bed_loop()],
    "squeal_far": lambda: [squeal_far(i) for i in range(6)],
    "squeal_near": lambda: [squeal_near(i) for i in range(3)],
    "grunt": lambda: [grunt(i) for i in range(4)],
    "chain": lambda: [chain(i) for i in range(4)],
    "creak": lambda: [creak(i) for i in range(4)],
    "drip": lambda: [drip(i) for i in range(4)],
    "machine": lambda: [machine(i) for i in range(3)],
    "ice": lambda: [ice(i) for i in range(3)],
    "swarm": lambda: [swarm_loop()],
    "lamp": lambda: [lamp_loop()],
    "step_tile": lambda: [step_tile(i) for i in range(4)],
    "step_grate": lambda: [step_grate(i) for i in range(4)],
}


def main():
    want = [a for a in sys.argv[1:] if not a.startswith("-")] or list(BUILD)
    os.makedirs(OUT, exist_ok=True)
    for w in want:
        BUILD[w]()
    if set(want) == set(BUILD):
        cr.dump()
        print("credits ->", os.path.join(fx.CREDITS_DIR, "slaughterhouse.json"))
    else:
        print("(partial run: credits not written; run with no arguments for the full set)")


if __name__ == "__main__":
    main()
