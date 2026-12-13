#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): the shipped mine sounds (wind_loop, howl_*, drip_*, pebble_*, rockfall_far_*, rockfall_near_*, creak_*,
whisper_*) are now built by audio/mine_el.py from ElevenLabs takes (audio/mine_src/). Running this file would
overwrite them with the old library build. Kept for reference.

The coal mine's sound, remade in the PS2 style (brief.md, sections 2.F and 2.I).

How the game plays these (scripts/autoload/sfx.gd): wind_loop is the mine's bed, non-positional on
the dry SFX bus at -5 dB, looped by Godot. Every other file is a one-shot that _mine_tick() fires at
random intervals (MINE_GROUPS) and _play_around() places in 3D around the listener on the SFX bus
with area_mask 0 (no live Cave reverb: the cave is baked into these files), pitch 0.93-1.07, unit
size 6-30 m, max 90 m, Godot's default distance low-pass (5 kHz, -24 dB). So each file carries its
own cave space, mono, and its identity has to live below about 4 kHz.

  wind_loop        60.00 s seamless STEREO bed (store 22050): a recorded howling wind pitched down
                   to a hollow shaft moan (its whistle drops from ~800 Hz to ~500 Hz), different
                   stretches of it left and right (L/R decorrelated), a slow low moan (noise through
                   wandering 110-220 Hz pipe resonances) and a layer of air (1.4-4.2 kHz), all in a dark
                   cave reverb run cyclically so the seam stays clean.
  howl_0..3        3-6 s (store 16000): a gust howling down a shaft. A stretch of the recorded wind,
                   varispeed along a rise-bend-fall pitch contour, sharpened by two band-pass
                   resonances that follow it (the whistle-moan at 250-800 Hz), swelling in over
                   0.4-1.4 s, in the far cave space.
  drip_0..3        0.6-1.8 s (store 22050): a drop into a puddle: a short bubble "plip" whose chirp
                   (650-900 Hz up to 1.8-2.1 kHz) is over in ~12-15 ms and whose ring is 20 dB down by
                   ~35-50 ms (van den Doel bubble: a decaying sine whose pitch rises as the bubble
                   shrinks, with a +-1.5 % wobble), a tiny surface tick, a short splash of noise;
                   drip_1/drip_3 throw a smaller droplet back up, drip_2 is a pair of drops; then
                   the near cave's dense early reflections and dark tail.
  pebble_0..2      0.8-2.5 s (store 22050): a stone falling from the roof: a first strike with 2-4
                   chips flying off it, then 4-7 bounces, each sooner and softer, all recorded rock
                   clicks (dropping_rocks) pitched -5..-30 %, band-passed bright, driven hot
                   (crest ~12 dB), in the near cave. Grains are levelled by their loudest 5 ms as
                   the file's eq hears them, the first strike is a clean front-loaded click, and the
                   tail is ducked 3 dB under it, so the strike is the loudest moment.
  creak_0..3       1-3 s (store 16000): a pit prop groaning under the rock: the stick-slip creak
                   texture of a recorded wooden bevel gear (band-passed to its 380-1500 Hz
                   resonances, pitched down an octave, -8 dB), a door hinge squeak pitched down
                   2.5-3.5 octaves into the timber's groan, and a synthesised stick-slip body
                   (pulses at 6-28 Hz, a different pace per prop, jittered +-15 % in time and +-4 dB, ringing 118-604 Hz wood modes) for the weight, compressed to
                   an even groan; creak_3 ends in a crack and a trickle of grit. Near cave.
  whisper_0..2     1.5-3.5 s (store 16000): far half-speech. Recorded breath (heavy_breathing_2),
                   chopped into syllables: a fricative burst (s/sh/f/h bands) then a whispered vowel
                   (the breath through F1/F2/F3 formants gliding between random vowels), 6-12
                   syllables in 2-3 garbled "words" (no real words) over a faint breath, band-limited
                   and in the far cave. Each word fills in over ~30 ms (dB ramp, and a 0.5 dB/ms
                   slew limit on the level before and after the cave): never a switched-on band.
  rockfall_near_0..2  2.5-4.5 s (store 22050): rock coming down close by: a crack as it lets go
                   (a recorded rock hit plus a short noise snap), 3-6 heavy impacts (recorded rock
                   hits pitched down to boulders, each over a saturated 140->60 Hz thud), a
                   rumbling slide (recorded gravel pour pitched down, its pebble 'tings' clamped,
                   + earthquake rumble), debris clicks settling (decayed, low-passed), near cave.
                   Saturated a little, then low-passed (order 8 at 6 kHz) so no stone ring shows.
  rockfall_far_0..2   2.5-4.5 s (store 11025): the same somewhere deep in the mine: built like the
                   near one, low-passed to a rumble under ~1 kHz (again after the clip/limiter, so
                   their splatter cannot put a near-sounding tick on a boulder), softer attack, in
                   the far cave (early taps 28-72 ms, wet -3..-3.5 dB), limited after the cave.

Building it: recordings from lib/ (credits in audio/credits/mine.json), pitched by resampling (as the
era did), layered at most 3-4 elements, band-limited, a baked SPU-like cave (ps2fx.baked, run at
22.05 kHz: early taps + 4 damped combs + 2 allpasses). Unmastered 48 kHz output; audio/ps2.py
masters it later (never here). Levels: ps2fx.match_ref against each file's own reference (brief 3).
Seeded: a re-run writes the same files.

Out-of-range targets and why (one line each; all HARD checks pass, see the report):
  - pebble group: pebble_0 sits +1.0 dB and pebble_1 -0.8 dB from their own references (inside
    +-1.5, 0.5 dB margin) so the group spread stays under 2 dB; today's references span 3.3 dB.
  - pebble_2: attack 2.2 ms (row <= 2): its strike grain's own rise after the 22.05 kHz VAG master.
  - rockfall_far group: rockfall_far_1 +0.5 dB, rockfall_far_2 -1.1 dB from their references (Lbar)
    for the same reason (today's span 2.9 dB).
  - (rockfall_near meets its row: each variant is voiced separately at 150 / 700 / 2800 Hz; the band
    shares are Hann-windowed over the whole file, so they move a few points with every eq step.)
  - drip: the ring holds ~35-50 ms to -20 dB (brief: a plip <= 10 ms): the chirp itself is over in
    ~12-15 ms, but a shorter ring cannot carry the reference's level inside its peak window (the
    level is Mmax over 400 ms, the peak window +-1.5 dB): a 10 ms plip needs +6..9 dB more peak.
  - creak: 2-6 kHz ~0 % (no row target): pit props groan under 1 kHz, the squeak pitched down.

Sources (lib/, all PD / CC0 / CC BY; see audio/credits/mine.json):
  wind/howling_wind (CC0), rock/dropping_rocks_on_ground_gs (CC BY 4.0, Gravity Sound),
  rock/assorted_gravel_rock_and_stones (PD),
  explosions/earthquake (PD), wood/wws_woddenbevelgear (CC BY 4.0, WWS), wood/squeaky_door (PD),
  voice/heavy_breathing_2 (PD).

Usage:  python3 audio/mine.py [names...]     names: wind howl drip pebble creak whisper
                                              rockfall_near rockfall_far (default: all)
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True                 # no __pycache__ in audio/ (a Godot resource folder)
import numpy as np                            # noqa: E402
import ps2fx as fx                            # noqa: E402

SR = fx.SR
OUT = os.path.join(fx.AUDIO, "mine")
cr = fx.Credits("mine")
REPORT = {}


def out_rel(name):
    return "audio/mine/%s.ogg" % name


# ------------------------------------------------------------ source helpers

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


def grains(name, rise=12.0, min_gap=0.04, win=0.09, clean_db=36.0, start=None, end=None):
    """Isolated transients (rock clicks) in a recording: list of (t_s, peak_db, centroid_hz), each a
    rise of >= rise dB within 4 ms with the 30 ms before it at least clean_db under its peak."""
    key = ("grains", name, start, end)
    if key in _CACHE:
        return _CACHE[key]
    x, _, _ = fx.load(name, start, end, sr=SR, quiet=True)
    e = fx.db(fx.rms_env(x, SR, 2) + 1e-9)
    lag = int(.004 * SR)
    out = []
    i = lag
    W = int(win * SR)
    while i < len(e) - W:
        if e[i] - e[i - lag] >= rise:
            s = max(0, i - lag)
            seg = x[s:s + W]
            pk = fx.peak_db(seg)
            pre = fx.db(np.sqrt(np.mean(x[max(0, s - int(.03 * SR)):s] ** 2)) + 1e-9) if s > 0 else -120
            if pk - pre >= clean_db:
                S = np.abs(np.fft.rfft(seg * np.hanning(len(seg)))) ** 2
                f = np.fft.rfftfreq(len(seg), 1 / SR)
                out.append(((start or 0.0) + s / SR, pk, float((f * S).sum() / S.sum())))
            i += int(min_gap * SR)
        else:
            i += 1
    _CACHE[key] = out
    return out


def grain(name, t, output, use, length=0.09, ratio=1.0, fade_ms=25.0):
    """One click cut from t (s) for length (s), faded out, pitched by ratio (varispeed)."""
    x = src(name, output, use, t - 0.001, t + length)
    x = fx.fade_in(x, SR, 0.5)
    x = fx.fade_out(x, SR, fade_ms, "exp")
    return fx.pitch(x, ratio) if ratio != 1.0 else x


def cave(x, kind="near", **over):
    """Bake the brief's cave (dense early reflections 15-60 ms, dark tail): kind near / far. The input
    is padded with an RT60 of silence so a sound that is still loud at its end gets the whole
    tail (finish() then ends it where it has decayed)."""
    sp = "cave_near" if kind == "near" else "cave_far"
    rt = over.get("rt60", fx.SPACES[sp]["rt60"])
    return fx.baked(fx.pad(x, len(x) + fx.n_(1.0 * rt, SR)), SR, sp, **over)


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


def block_bp(x, sr, fc, q, block=256):
    """Time-varying band-pass (blockwise biquad with carried state): fast enough for long beds."""
    from scipy.signal import lfilter
    import math
    y = np.zeros(len(x))
    zi = np.zeros(2)
    for a in range(0, len(x), block):
        f = float(np.mean(fc[a:a + block]))
        w = 2 * math.pi * min(f, 0.45 * sr) / sr
        al = math.sin(w) / (2 * q)
        b = np.array([al, 0, -al]) / (1 + al)
        aa = np.array([1, -2 * math.cos(w) / (1 + al), (1 - al) / (1 + al)])
        y[a:a + block], zi = lfilter(b, aa, x[a:a + block], zi=zi)
    return y


def finalize(name, y, offset_db=0.0):
    """Trim (one-shot rules), match the mix rule on the mastered preview, write UNMASTERED."""
    rel = "mine/" + name
    if name != "wind_loop":
        y = fx.finish(y, SR)
    y = y * fx.undb(-1.0 - fx.peak_db(y))
    y, rep = fx.match_ref(y, SR, rel)
    if name != "wind_loop" and rep.get("limited"):
        y = fx.finish(y, SR)
    if offset_db:                                    # a deliberate offset from the reference (reported)
        y = fx.gain(y, offset_db)
        p, psr = fx.preview(y, SR, rel)
        rep = dict(fx.judge_level(p, rel, psr), gain_db=rep["gain_db"] + offset_db, limited=rep["limited"])
    fx.write(os.path.join(OUT, name + ".ogg"), y, SR)
    REPORT[name] = {k: (round(v, 2) if isinstance(v, float) else v) for k, v in rep.items()
                    if k in ("L", "L_ref", "Lbar", "Lbar_ref", "miss_db", "level_ok", "peak", "peak_ok",
                             "gain_db", "limited", "limit_gr_db", "chan_db")}
    print("%-16s %s" % (name, REPORT[name]), flush=True)
    return y


# ------------------------------------------------------------ drip

def drip(i):
    name = "drip_%d" % i
    rng = np.random.default_rng(200 + i)
    # a drop into a puddle: the entrained bubble's "plip" (van den Doel: a decaying sine whose pitch
    # rises as the bubble shrinks). The whole chirp, f0 -> f1, is over in ~12-15 ms and the ring has
    # died 20 dB by ~40-70 ms (no slow 100 ms sweep: that was the cartoon "bloop"; no long steady ring
    # either: the cave would hold it as a ruler-straight line). Its pitch wobbles a little. It is
    # driven hot (tanh, then limited to crest100 ~12 dB) as era library drips were, which is also
    # what holds the peak window at the reference's level. The cave carries the rest. Variants
    # differ by pitch and by shape: drip_1 and drip_3 throw a smaller droplet back up (140 / 95 ms),
    # drip_2 is a pair of drops (310 ms).
    f0 = [760.0, 650.0, 900.0, 640.0][i]             # bubble resonance at contact
    f1 = [2000.0, 1800.0, 2100.0, 1950.0][i]         # where the chirp ends (1-3 kHz, brief 2.I)
    rise = [0.0050, 0.0045, 0.0050, 0.0055][i]       # chirp time constant (s): done in ~3 x rise
    tau = [0.013, 0.012, 0.011, 0.014][i]            # ring decay (amplitude, s)
    n = fx.n_(0.12, SR)
    t = np.arange(n) / SR
    wob = fx.lowpass(rng.standard_normal(n), SR, 200)
    jit = 1 + 0.015 * wob / (np.std(wob) + 1e-9)     # +-1.5 % wobble (no ruler line)
    f = (f0 + (f1 - f0) * (1 - np.exp(-t / rise))) * (1 + 2.0 * t) * jit
    plip = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / tau) * np.minimum(t / 0.0003, 1)
    plip += 0.15 * np.sin(2 * np.pi * np.cumsum(2.0 * f) / SR) * np.exp(-t / (tau * 0.7))
    plip = np.tanh(2.0 * plip) / np.tanh(2.0)       # a hot plip, as era library drips were
    tick = fx.bandpass(rng.standard_normal(fx.n_(0.004, SR)), SR, 1800, 5500) * fx.decay(0.004, SR, 0.003)
    bf = [380.0, 520.0, 650.0, 450.0][i]             # the puddle's body (a different "thup" per variant)
    body = fx.lowpass(rng.standard_normal(fx.n_(0.03, SR)), SR, bf) * fx.decay(0.03, SR, 0.02)
    # the splash: a short spray of band-passed noise (1.8-5.5 kHz) over the plip's first ~30 ms
    sp = fx.bandpass(rng.standard_normal(fx.n_(0.05, SR)), SR, 1800, 5500, order=2) * fx.decay(0.05, SR, [0.035, 0.03, 0.04, 0.03][i])
    sp = fx.lowpass(sp, SR, 4500)
    sp *= np.sqrt(np.mean(plip[:len(sp)] ** 2) / np.mean(sp ** 2))     # level re the plip's energy
    layers = [(plip, 0.0, 0.0), (tick, 0.0, -18.0), (body, 0.0, -20.0), (sp, 0.001, [-7.0, -9.0, -12.0, -6.0][i])]
    if i in (1, 3):                                  # a smaller droplet thrown back up, landing again
        g0, g1 = f0 * 1.5, f1 * 1.35
        p2 = np.sin(2 * np.pi * np.cumsum((g0 + (g1 - g0) * (1 - np.exp(-t / 0.0018))) * jit[::-1]) / SR)
        p2 *= np.exp(-t / (tau * 0.7)) * np.minimum(t / 0.0003, 1)
        layers.append((p2, [0.0, 0.14, 0.0, 0.095][i], -10.0))
    if i == 2:                                       # a second drop from the same seam, farther off
        layers.append((plip * 0.9, 0.31, -11.0))
    y = fx.mix(layers, SR)
    y = fx.eq(y, SR, [("hp", 300), ("lp", 7000)])
    y = fx.limit_to_crest(y, SR, 12.0)               # driven hot like an era library drip (and the peak window)
    y = cave(y, "near", wet_db=[-8.0, -8.5, -8.0, -8.0][i], rt60=[1.8, 1.6, 2.0, 1.7][i],
             predelay_ms=[17.0, 14.0, 21.0, 15.0][i], damp_hz=4800.0, lp_hz=7500.0)
    return finalize(name, y)


# ------------------------------------------------------------ pebble

ROCKS = "rock/dropping_rocks_on_ground_gs"
GRAVEL = "rock/assorted_gravel_rock_and_stones"


def _rock_clicks():
    g = grains(ROCKS, clean_db=34.0)
    return [x for x in g if x[1] > -14.0]


def _from_main(g, within_db=6.0, pre_ms=1.0):
    """Cut a grain so it starts pre_ms before its envelope first comes within within_db of its
    loudest 2 ms (some detected clicks have a small precursor ~20 ms before the real hit)."""
    e = fx.db(fx.rms_env(g, SR, 2) + 1e-12)
    k = int(np.argmax(e >= e.max() - within_db))
    return g[max(0, k - fx.n_(pre_ms / 1000.0, SR)):]


def _front_load(y, under_db=3.0, after_ms=6.0, smooth_ms=5.0):
    """Keep the first strike the loudest moment (brief: pebble attack <= 2 ms): after after_ms, any
    5 ms stretch that comes within under_db of the strike's loudest 5 ms is turned down to that
    line (a smooth gain curve, i.e. a ducking limiter on the tail only)."""
    from scipy.ndimage import minimum_filter1d
    e = fx.rms_env(fx.lowpass(y, SR, 9500, 4), SR, 5)          # roughly as the 22.05 kHz store hears it
    a = fx.n_(after_ms / 1000.0, SR)
    line = e[:a].max() * fx.undb(-under_db)
    g = np.ones(len(y))
    g[a:] = np.minimum(1.0, line / (e[a:] + 1e-12))
    k = fx.n_(smooth_ms / 1000.0, SR)
    g = minimum_filter1d(g, 2 * k + 1)
    g = np.convolve(g, np.hanning(2 * k + 1) / np.hanning(2 * k + 1).sum(), "same")
    return y * np.minimum(g, 1.0)


def pebble(i):
    name = "pebble_%d" % i
    rng = np.random.default_rng(400 + i)
    clicks = _rock_clicks()
    nb = [5, 7, 4][i]                                 # bounces after the first hit
    dt0 = [0.21, 0.16, 0.26][i]                       # first bounce interval
    r = [0.68, 0.74, 0.62][i]                         # each bounce shorter by r
    ratio = [0.85, 0.95, 0.78][i]                     # stone size: lower = bigger
    order = rng.permutation(len(clicks))
    hpf = [800, 1000, 1000][i]
    use = "stone hits, fragments and bounces, pitched %d..%d %%" % (round(100 * (ratio * 0.9 - 1)),
                                                                     round(100 * (ratio * 1.25 - 1)))
    layers = []
    j = 0

    def hit(t, gdb, rr, front=False):
        nonlocal j
        while True:
            c = clicks[order[j % len(order)]]
            j += 1
            g = fx.pitch(_from_main(fx.load(ROCKS, c[0] - 0.001, c[0] + 0.09, sr=SR, quiet=True)[0]), rr)
            z = np.zeros(fx.n_(0.03, SR))
            e = fx.db(fx.rms_env(fx.highpass(np.concatenate([z, g, z]), SR, 1000), SR, 5) + 1e-12)[len(z):len(z) + len(g)]
            # the first strike must be one clean hit: loudest in its first 4 ms, 6 dB down by 15 ms
            if not front or (len(e) > fx.n_(0.04, SR) and np.argmax(e) < fx.n_(0.004, SR)
                             and e[fx.n_(0.015, SR):].max() < e.max() - 6):
                break
        g = grain(ROCKS, c[0], name, use, length=0.09, ratio=rr, fade_ms=30)
        g = fx.fade_in(_from_main(g), SR, 0.3)[:fx.n_(0.07, SR)]   # the click's main hit at t, not a precursor
        z = np.zeros(fx.n_(0.03, SR))                     # (zero-padded: no filter edge effects at the cut)
        heard = fx.eq(np.concatenate([z, g, z]), SR, [("hp", hpf), ("hp", hpf), ("peak", 3000, 4, 0.9), ("lp", 7500)])   # as the file's eq leaves it
        lv = fx.db(fx.rms_env(heard, SR, 5).max() + 1e-12)   # levelled by its loudest 5 ms, not its peak:
        layers.append((g, t, gdb - lv))                 # a pitched-down broad grain must not outweigh the strike

    # the first strike: the stone and 2-4 chips flying off it within ~70 ms
    hit(0.0, 0.0, ratio, front=True)
    for k in range([3, 2, 4][i]):
        hit(rng.uniform(0.025, 0.08), -rng.uniform(15, 20), ratio * rng.uniform(1.0, 1.25))
    # the bounces, each sooner and softer, then the chips rattling to rest
    t = dt0
    lvl = -rng.uniform(4.0, 6.0)
    for k in range(nb):
        hit(t, lvl, ratio * rng.uniform(0.95, 1.1) * (1 + 0.04 * k))
        if rng.uniform() < 0.5:
            hit(t + rng.uniform(0.01, 0.04), lvl - rng.uniform(6, 10), ratio * rng.uniform(1.0, 1.25))
        t += dt0 * r ** (k + 1) * rng.uniform(0.8, 1.2)
        lvl -= rng.uniform(2.0, 4.0)
    y = fx.mix(layers, SR)
    y = fx.eq(y, SR, [("hp", hpf), ("hp", hpf), ("peak", 3000, 4, 0.9), ("lp", 7500)])
    y = fx.limit_to_crest(y, SR, [13.5, 11.5, 12.3][i])       # hot, as era library clicks were
    y = _front_load(y)                                        # the first strike stays the loudest moment
    y = cave(y, "near", wet_db=[-9.0, -9.5, -8.5][i], rt60=[1.6, 1.4, 1.8][i], damp_hz=5000.0, lp_hz=7500.0)
    # group spread <= 2 dB although today's references span 3.3 dB (-24.2 / -20.9 / -22.7):
    # pebble_0 sits 1.0 dB over its reference, pebble_1 0.8 dB under (0.5 dB margin to +-1.5)
    return finalize(name, y, offset_db=[1.0, -0.8, 0.0][i])


# ------------------------------------------------------------ creak (pit prop)

GEAR = "wood/wws_woddenbevelgear"
DOOR = "wood/squeaky_door"
# stick-slip creak trains in the bevel-gear recording, and hinge squeaks in the door recording
GEAR_CUTS = [(31.25, 33.6), (92.5, 94.6), (67.0, 69.6), (44.75, 46.9)]
DOOR_CUTS = [(4.15, 5.65), (5.9, 6.55), (1.05, 1.75), (2.95, 3.85)]


def creak(i):
    name = "creak_%d" % i
    rng = np.random.default_rng(300 + i)
    dur = [1.9, 1.5, 2.2, 1.6][i]                    # dry length; the cave adds the tail
    n = fx.n_(dur, SR)
    # A: the recorded stick-slip train, an octave down (bigger timber), gated off its noise floor
    a0, a1 = GEAR_CUTS[i]
    gr = [0.52, 0.48, 0.56, 0.5][i]
    A = src(GEAR, name, "stick-slip creak texture, band-passed, pitched %d %%" % round(100 * (gr - 1)), a0, a1)
    A = fx.bandpass(A, SR, 380, 1500, order=4)          # its creak resonances, not its hiss floor
    A = fx.fit(fx.pitch(A, gr), n)
    # B: a hinge squeak pitched down 2-3 octaves: the timber's groan
    b0, b1 = DOOR_CUTS[i]
    br = [0.22, 0.15, 0.19, 0.15][i]
    B = src(DOOR, name, "hinge squeak pitched %d %% into a timber groan" % round(100 * (br - 1)), b0, b1)
    B = fx.eq(B, SR, [("hp", 400), ("lp", 4500)])
    B = fx.pitch(B, br)
    B = fx.fit(B, n) * fx.env([(0, 0), (0.25, 1), (dur * 0.7, 0.8), (dur, 0)], dur, SR, "cos")
    # C: synthesised stick-slip body: pulses at a wandering 6-28 Hz (a pace per prop), jittered, ringing low wood modes
    rate = slow(n, 3.0, [6, 10, 15, 20][i], [11, 15, 22, 28][i], rng)   # each prop its own pace
    ph = np.cumsum(rate) / SR
    k = np.where(np.diff(np.floor(ph)) > 0)[0]
    k = k + np.round(rng.uniform(-0.15, 0.15, len(k)) * SR / rate[k]).astype(int)   # +-15 % timing
    k = np.clip(k, 0, n - 1)                                                       # (no robot pulse train)
    exc = np.zeros(n)
    exc[k] = fx.undb(rng.uniform(-8.0, 0.0, len(k)))                               # and +-4 dB level
    exc = np.convolve(exc, np.hanning(fx.n_(0.0015, SR)), "same")
    C = fx.modes(exc, SR, [118, 173, 262, 391, 604], [0.08, 0.07, 0.06, 0.05, 0.04],
                 [0.8, 1.0, 0.8, 0.5, 0.3], dur=dur)
    C = fx.saturate(C, 4, "tanh")
    shape = fx.env([(0, 0), ([0.12, 0.25, 0.3, 0.15][i], 1), (dur * 0.6, 0.85), (dur, 0)], dur, SR, "cos")
    A = A / (np.sqrt(np.mean(A ** 2)) + 1e-9)
    B = B / (np.sqrt(np.mean(B ** 2)) + 1e-9)
    C = C / (np.sqrt(np.mean(C ** 2)) + 1e-9)
    y = fx.mix([(A * shape, 0, -8), (B, 0, [0, 0, 0, -9][i]), (C * shape, 0, [-2, -1, 0, -1][i])], SR)
    layers = [(y, 0, 0)]
    if i == 3:                                        # it gives a little: a crack and some grit falls
        c = _rock_clicks()[3]
        layers.append((grain(ROCKS, c[0], name, "crack as the prop gives, pitched -60 %", length=0.08,
                             ratio=0.4), dur - 0.25, -9 - c[1]))
        for k_, c in enumerate(_rock_clicks()[6:10]):
            layers.append((grain(ROCKS, c[0], name, "grit falling, pitched -40 %", length=0.06, ratio=0.6),
                           dur - 0.12 + 0.07 * k_ + rng.uniform(0, 0.04), -20 - 3 * k_ - c[1]))
    y = fx.mix(layers, SR)
    y = fx.eq(y, SR, [("hp", 90), ("hp", 90), ("peak", 200, 2, 1.0), ("lp", 5000)])
    y = fx.compress(fx.normalize(y, -1.0), SR, threshold_db=-14, ratio=3, attack_ms=4, release_ms=200)  # an even groan
    y *= fx.fit(fx.env([(0, 0), ([0.12, 0.15, 0.2, 0.1][i], 1), (len(y) / SR, 1)], len(y) / SR, SR, "cos"), len(y))   # it builds
    y = cave(y, "near", wet_db=[-10.0, -11.0, -9.0, -10.0][i], rt60=[1.5, 1.3, 1.7, 1.4][i])
    return finalize(name, y)


# ------------------------------------------------------------ howl

WIND = "wind/howling_wind"
HOWL_CUTS = [(28.0, 31.2), (44.0, 47.0), (83.5, 86.4), (101.0, 104.0)]


def howl(i):
    name = "howl_%d" % i
    rng = np.random.default_rng(100 + i)
    a, b = HOWL_CUTS[i]
    base = [0.62, 0.7, 0.55, 0.66][i]
    x = src(WIND, name, "gust, varispeed along a rise-bend-fall contour around %d %%" % round(100 * (base - 1)), a, b)
    m = 400
    u = np.linspace(0, 1, m)
    bend = [0.35, 0.25, 0.45, 0.3][i]
    contour = base * (1 + bend * np.sin(np.pi * u) ** 1.5 - 0.12 * u + 0.04 * np.sin(2 * np.pi * u * [2.3, 3.1, 1.7, 2.7][i]))
    y = fx.varispeed(x, contour)
    n = len(y)
    dur = n / SR
    # the whistle-moan: two band-pass resonances following the contour (shaft modes)
    cv = np.interp(np.linspace(0, 1, n), u, contour) / base
    fA = [430.0, 520.0, 360.0, 470.0][i] * cv
    r1 = block_bp(y, SR, fA, [9, 11, 8, 10][i])
    r2 = block_bp(y, SR, fA * [1.52, 1.47, 1.6, 1.5][i], 12)
    y = fx.mix([(y, 0, -6), (r1, 0, 6), (r2, 0, -1)], SR)
    att = [0.9, 0.5, 0.8, 0.7][i]
    y *= fx.env([(0, 0), (att, 1), (dur * 0.62, 0.85), (dur, 0)], dur, SR, "cos")
    y = fx.eq(y, SR, [("hp", 140), ("lp", 3200)])
    y = cave(y, "far", wet_db=[-5.0, -6.0, -4.0, -5.5][i], rt60=[2.0, 1.8, 2.3, 2.0][i])
    return finalize(name, y)


# ------------------------------------------------------------ whisper

BREATH = "voice/heavy_breathing_2"
VOWELS = {"a": (750, 1250, 2600), "e": (480, 1900, 2600), "i": (320, 2250, 3000), "o": (520, 900, 2500),
          "u": (360, 800, 2400), "@": (550, 1500, 2500)}
FRIC = {"s": (4200, 7000), "sh": (2200, 4200), "f": (1500, 6500), "h": (900, 3000), "ch": (2500, 5500)}
BREATH_CUTS = [(0.6, 1.8), (3.0, 4.6), (8.2, 9.6)]


def _soften_onsets(y, db_per_ms=0.5, win_ms=3.0):
    """A slew limit on the level: the 3 ms envelope may rise at most db_per_ms (falls are free), so
    a word fills in over tens of ms like a far voice smeared by the cave, never switches on."""
    e = fx.db(fx.rms_env(y, SR, win_ms) + 1e-9)
    step = db_per_ms * 1000.0 / SR
    s = e.copy()
    floor = e.max() - 30.0                          # from a gap a word takes <= ~60 ms to fill in
    for n in range(1, len(e)):                       # (a plain loop: ~0.1 s for a 3 s file)
        s[n] = min(e[n], max(s[n - 1], floor) + step)
    g = fx.undb(s - e)
    k = fx.n_(0.002, SR)
    g = np.convolve(g, np.ones(k) / k, "same")
    return y * g


def whisper(i):
    name = "whisper_%d" % i
    rng = np.random.default_rng(500 + i)
    a, b = BREATH_CUTS[i]
    br = src(BREATH, name, "breath as the whisper's excitation", a, b)
    br = fx.eq(br, SR, [("hp", 300)])
    br = br / (np.sqrt(np.mean(br ** 2)) + 1e-9)
    words = [[3, 2, 4], [2, 4], [4, 3, 2]][i]
    pieces = []
    t = 0.0
    pos = 0
    for w, nsyl in enumerate(words):
        for s in range(nsyl):
            fr = list(FRIC)[rng.integers(len(FRIC))]
            v1, v2 = rng.choice(list(VOWELS), 2)
            lf = rng.uniform(0.03, 0.08)
            lv = rng.uniform(0.09, 0.2)
            L = lf + lv
            nL = fx.n_(L, SR)
            if pos + nL >= len(br):
                pos = 0
            e = br[pos:pos + nL]
            pos += nL + fx.n_(rng.uniform(0.01, 0.1), SR)
            nf = fx.n_(lf, SR)
            lo, hi = FRIC[fr]
            fric = fx.bandpass(e, SR, lo, min(hi, 7000), order=2) * fx.env([(0, 0), (lf * 0.85, 1), (lf * 1.3, 0.3), (L, 0)], L, SR, "cos")
            F1 = np.interp(np.linspace(0, 1, nL), [0, 1], [VOWELS[v1][0], VOWELS[v2][0]])
            F2 = np.interp(np.linspace(0, 1, nL), [0, 1], [VOWELS[v1][1], VOWELS[v2][1]])
            vow = block_bp(e, SR, F1, 5, 128) + 0.8 * block_bp(e, SR, F2, 7, 128) + \
                0.35 * fx.resonator(e, SR, VOWELS[v1][2], 8)
            vow *= fx.env([(0, 0), (lf * 0.7, 0.2), (lf + lv * 0.3, 1), (L, 0)], L, SR, "cos")
            syl = fric * [0.7, 0.55, 0.8][i] * rng.uniform(0.6, 1.1) + vow * rng.uniform(0.7, 1.0)
            # the onset fills in over ~30 ms (a dB-linear ramp from -30 dB), not a switched-on band
            ramp = fx.undb(np.minimum(0.0, -30.0 + 30.0 * np.arange(nL) / fx.n_(0.03, SR)))
            syl = syl * ramp
            stress = (1.0 if s == 0 else rng.uniform(0.5, 0.85)) * (1.0 if w == 0 else [0.75, 0.55, 0.75][i])
            pieces.append((syl * stress, t, 0.0))
            t += L * rng.uniform(0.75, 0.95)
        t += rng.uniform(0.12, 0.28)
    y = fx.mix(pieces, SR)
    dur = len(y) / SR
    # a breath under it all, so the gaps between words are not dead silence
    bed = br[:len(y)] if len(br) >= len(y) else np.resize(br, len(y))
    bed = fx.bandpass(bed, SR, 500, 3000) * fx.env([(0, 0), (0.08, 1), (dur - 0.1, 1), (dur, 0)], dur, SR, "cos")
    y = y + bed * fx.undb(-26.0) * np.sqrt(np.mean(y ** 2)) / (np.sqrt(np.mean(bed ** 2)) + 1e-9)
    y *= fx.env([(0, 0.2), (0.14, 1.0), (dur * 0.45, [0.7, 0.55, 0.7][i]), (dur, 0.45)], dur, SR, "cos")   # front-loaded
    y = fx.eq(y, SR, [("hp", 350), ("peak", 1800, 3, 0.8), ("lp", 5500)])
    y = fx.compress(fx.normalize(y, -1.0), SR, threshold_db=-16, ratio=4, attack_ms=8, release_ms=120,
                    lookahead_ms=8)   # even syllables (lookahead: no overshoot at a word's onset)
    y = _soften_onsets(y)
    y = cave(y, "far", wet_db=[-4.0, -5.0, -4.5][i], rt60=[1.9, 2.1, 1.8][i])
    y = _soften_onsets(y)                            # again: the cave's early taps can stack a step
    return finalize(name, y)


# ------------------------------------------------------------ rockfall

QUAKE = "explosions/earthquake"
GRAVEL_POURS = [(16.7, 18.0), (20.7, 22.0), (25.6, 27.4), (40.6, 43.6), (12.2, 14.2), (34.4, 35.6)]


def _tonality(t0, length=0.05):
    """How much a rock click rings (dB of its strongest 2-12 kHz bin over that band's median): a
    stone 'ting' that, pitched down, would draw a lone tonal line through a rockfall."""
    key = ("tonal", t0)
    if key not in _CACHE:
        g, _, _ = fx.load(ROCKS, t0 - 0.001, t0 + length, sr=SR, quiet=True)
        S = 20 * np.log10(np.abs(np.fft.rfft(g * np.hanning(len(g)), 8192)) + 1e-12)
        f = np.fft.rfftfreq(8192, 1 / SR)
        b = (f >= 2000) & (f < 12000)
        _CACHE[key] = float(S[b].max() - np.median(S[b]))
    return _CACHE[key]


def _clamp_tings(x, lo=1500.0, hi=7000.0, over_db=15.0):
    """Short-time clamp of tonal 'tings' in a recording (a pebble ringing inside the gravel pour,
    which pitched down and boosted would stand as a lone line through the rockfall): in each
    46 ms frame, any lo-hi bin more than over_db over that frame's lo-hi median is pulled down to it."""
    from scipy.signal import stft, istft
    f, _, Z = stft(x, SR, nperseg=2048)
    b = (f >= lo) & (f <= hi)
    A = np.abs(Z[b]) + 1e-12
    cap = np.median(A, 0, keepdims=True) * fx.undb(over_db)
    Z[b] *= np.minimum(1.0, cap / A)
    return istft(Z, SR, nperseg=2048)[1][:len(x)]


def thud(rng, f_hi=140.0, f_lo=58.0, length=0.16):
    n = fx.n_(length, SR)
    t = np.arange(n) / SR
    f = f_lo + (f_hi - f_lo) * np.exp(-t / 0.025)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (length * 0.35))
    y = fx.saturate(y, 9, "tanh")
    return y * np.minimum(t / 0.0008, 1)


def rockfall_dry(name, rng, far, crack_db=0.0):
    """The fall itself, before the cave: crack, impacts over thuds, slide, debris."""
    clicks = _rock_clicks()
    order = rng.permutation(len(clicks))
    layers = []
    # crack as it lets go
    c = clicks[order[0]]
    cg = grain(ROCKS, c[0], name, "the crack as it lets go, pitched -35 %", length=0.1, ratio=0.65)
    cg = cg * fx.decay(len(cg) / SR, SR, 0.07)[:len(cg)]                  # no ringing stone tone
    layers.append((cg, 0.0, -fx.peak_db(cg) + (0.0 if far else 9.0) + crack_db))
    snap = fx.bandpass(rng.standard_normal(fx.n_(0.03, SR)), SR, 1200, 5000) * fx.decay(0.03, SR, 0.02)
    layers.append((snap, 0.0, (-6.0 if far else 4.0) + crack_db))
    layers.append((thud(rng, 170, 70, 0.12), 0.0, -9.0))
    # heavy impacts: boulders (rock hits pitched far down) over saturated thuds
    t = rng.uniform(0.12, 0.25)
    nimp = rng.integers(3, 7)
    for k in range(nimp):
        c = clicks[order[1 + k]]
        rr = rng.uniform(0.3, 0.45)
        bg = grain(ROCKS, c[0], name, "boulder impacts, pitched -55..-70 %", length=0.12, ratio=rr, fade_ms=40)
        bg = fx.lowpass(bg * fx.decay(len(bg) / SR, SR, 0.12)[:len(bg)], SR, 2500, 4)   # thump, not a whistle
        layers.append((bg, t, -fx.peak_db(bg) - 3.0 - 1.5 * k - rng.uniform(0, 2)))
        layers.append((thud(rng, rng.uniform(120, 170), rng.uniform(50, 70), rng.uniform(0.12, 0.22)),
                       t, (-3.0 if far else -8.0) - 1.5 * k - rng.uniform(0, 2)))
        t += rng.uniform(0.07, 0.3)
    t_imp = t
    # the slide: a gravel pour pitched down, with earthquake rumble under it
    p0, p1 = GRAVEL_POURS[rng.integers(len(GRAVEL_POURS))]
    spr = 0.55 if far else 0.75
    sl = src(GRAVEL, name, "the rumbling slide, gravel pour pitched %d %%" % round(100 * (spr - 1)), p0, p1)
    sl = _clamp_tings(fx.lowpass(fx.pitch(fx.highpass(sl, SR, 80), spr), SR, 3500 if far else 5000, 4))   # (its container's ring goes)
    sd = len(sl) / SR
    sl *= fx.fit(fx.env([(0, 0), (0.15, 1), (sd * 0.5, 0.7), (sd, 0)], sd, SR, "cos"), len(sl))
    layers.append((sl / (np.sqrt(np.mean(sl ** 2)) + 1e-9) * (0.12 if far else 0.11), rng.uniform(0.08, 0.2), 0.0))
    q0 = rng.uniform(5, 150)
    qd = rng.uniform(1.8, 2.4)
    rum = src(QUAKE, name, "rumble under the slide", q0, q0 + qd)
    rum = fx.eq(rum, SR, [("hp", 55), ("hp", 55), ("lp", 700)])
    rum *= fx.fit(fx.env([(0, 0), (0.1, 1), (qd * 0.35, 0.8), (qd, 0)], qd, SR, "cos"), len(rum))
    rum = rum / (np.sqrt(np.mean(rum ** 2)) + 1e-9) * (0.3 if far else 0.15)
    layers.append((rum, 0.02, 0.0))
    # debris settling: small rock clicks thinning out
    tt = t_imp * 0.5
    nd = rng.integers(14, 24)
    quiet = [clicks[o] for o in order[8:]] + [clicks[o] for o in order[:8]]
    quiet = [c for c in quiet if _tonality(c[0]) < 30.0]           # no ringing stones in the debris
    for k in range(nd):
        c = quiet[k % len(quiet)]
        tt += rng.exponential(0.06 + 0.012 * k)
        if tt > t_imp + 1.0:
            break
        dg = grain(ROCKS, c[0], name, "debris clicks, pitched -20..-50 %", length=0.05,
                   ratio=rng.uniform(0.5, 0.8), fade_ms=20)
        dg = fx.lowpass(dg * fx.decay(len(dg) / SR, SR, 0.04)[:len(dg)], SR, 5000, 4)   # no ringing stone tone
        layers.append((dg, tt, -c[1] - (10 if far else 3) - 0.8 * k - rng.uniform(0, 6)))
    return fx.mix(layers, SR)


def rockfall_near(i):
    name = "rockfall_near_%d" % i
    rng = np.random.default_rng(600 + i)
    y = rockfall_dry(name, rng, False, crack_db=[0.0, 0.0, 6.0][i])   # near_2: its first boulder outweighed the crack
    y = fx.eq(y, SR, [("hp", 60), ("ls", 120, -5), ("peak", 150, [-3, -6, -3][i], 0.8), ("peak", 700, [-3, -3.5, -7.0][i], 0.7),
                      ("peak", 2800, [8, 8, 7][i], 0.8), ("lp", 6000, 4)])   # voiced to the row: 80-250 / 250-2k ~35 % each
    y = fx.saturate(y, [4, 6, 4][i], "tanh")
    y = fx.lowpass(y, SR, 6000, 8)                    # after the saturation: no stone-ring lines up near 8-9 kHz
    y = cave(y, "near", wet_db=[-9.0, -8.5, -10.0][i], rt60=[1.8, 2.0, 1.6][i], damp_hz=4500.0, lp_hz=7000.0)
    return finalize(name, y)


def rockfall_far(i):
    name = "rockfall_far_%d" % i
    rng = np.random.default_rng(700 + i)
    y = rockfall_dry(name, rng, True)
    y = fx.eq(y, SR, [("hp", 45), ("ls", 80, -3), ("lp", [750, 850, 750][i], 4), ("peak", 160, [3, -1, 0][i], 1.0)])
    y = fx.limit_to_crest(y, SR, 10.0)
    y = fx.limit(y, SR, fx.peak_db(y) - 6.0)          # no lone spikes over the rumble
    y = fx.lowpass(y, SR, [750, 850, 750][i], 4)      # again AFTER the clip and limiter: their splatter
    y = fx.lowpass(y, SR, 1400, 4)                    # put a near-sounding tick at 1.5-5 kHz on a boulder
    # distance: a softer front (the first 20-300 ms swell in)
    d = len(y) / SR
    y *= fx.fit(fx.env([(0, 0.05), ([0.06, 0.12, 0.09][i], 1.0), (d, 1.0)], d, SR, "cos"), len(y))
    y = cave(y, "far", wet_db=[-3.0, -3.5, -3.0][i], rt60=[2.3, 2.5, 2.2][i], predelay_ms=28.0,
             early_taps=[(28, -1), (37, -2), (47, -2), (58, -3), (72, -4)])
    y = fx.limit(y, SR, fx.peak_db(y) - [3.0, 10.5, 3.0][i])   # the cave's early taps must not rebuild a spike
    y = fx.lowpass(y, SR, 1400, 4)
    # group spread <= 2 dB although today's Lbar references span 2.9 dB (-22.0 / -22.7 / -19.8)
    return finalize(name, y, offset_db=[0.0, 0.6, -1.0][i])


# ------------------------------------------------------------ wind loop

def wind_loop():
    name = "wind_loop"
    rng = np.random.default_rng(1886)
    L = 60.0
    xf = 4.0
    ratio = 0.62
    need = (L + xf) * ratio + 0.5
    chans = []
    for ch, a in enumerate([3.0, 62.0]):
        x = src(WIND, name, "the bed (%s), pitched -38 %% into a shaft moan" % "LR"[ch], a, a + need)
        x = fx.pitch(x, ratio)[:fx.n_(L + xf, SR)]
        chans.append(x)
    n = fx.n_(L + xf, SR)
    W = np.stack(chans, 1)
    # the low hollow moan: noise through wandering pipe resonances, rendered at 12 kHz
    lr = 12000
    nl = int((L + xf) * lr)
    moan = []
    for ch in range(2):
        nz = rng.standard_normal(nl)
        fc = slow(nl, 0.07, 110, 220, rng)
        m = block_bp(nz, lr, fc, 7) + 0.6 * block_bp(nz, lr, fc * 2.01, 9)
        m *= 0.35 + 0.65 * slow(nl, 0.09, 0.0, 1.0, rng) ** 2
        moan.append(fx.pad(fx.resample(m, lr, SR), n))
    M = np.stack(moan, 1)
    M = M / np.sqrt(np.mean(M ** 2)) * np.sqrt(np.mean(W ** 2))
    # thin air: band-passed noise, slowly moving level
    A = np.stack([fx.bandpass(rng.standard_normal(n), SR, 1400, 4200) * (0.5 + 0.5 * slow(n, 0.15, 0, 1, rng))
                  for _ in range(2)], 1)
    A = A / np.sqrt(np.mean(A ** 2)) * np.sqrt(np.mean(W ** 2))
    y = fx.mix([(W, 0, 0), (M, 0, 1.0), (A, 0, -4.0)], SR)
    y = fx.eq(y, SR, [("hp", 60), ("hp", 60), ("lp", 4500)])
    y = fx.loop_xfade(y, SR, xf, fx.n_(L, SR), power=True)
    y = fx.cyclic(lambda b: fx.spu_reverb(b, SR, rt60=2.2, predelay_ms=22, wet_db=-7.0, damp_hz=2200,
                                          lp_hz=4500, hp_hz=120, size=1.2, stereo=True, tail=False,
                                          early_taps=[(22, 0), (31, -1), (44, -2), (58, -3)]),
                  y, SR, pad_s=3.0)
    return finalize(name, y)


BUILD = {
    "wind": lambda: [wind_loop()],
    "howl": lambda: [howl(i) for i in range(4)],
    "drip": lambda: [drip(i) for i in range(4)],
    "creak": lambda: [creak(i) for i in range(4)],
    "pebble": lambda: [pebble(i) for i in range(3)],
    "whisper": lambda: [whisper(i) for i in range(3)],
    "rockfall_near": lambda: [rockfall_near(i) for i in range(3)],
    "rockfall_far": lambda: [rockfall_far(i) for i in range(3)],
}


def main():
    want = [a for a in sys.argv[1:] if not a.startswith("-")] or list(BUILD)
    os.makedirs(OUT, exist_ok=True)
    for w in want:
        BUILD[w]()
    if set(want) == set(BUILD):
        cr.dump()
        print("credits ->", os.path.join(fx.CREDITS_DIR, "mine.json"))
    else:
        print("(partial run: credits not written; run with no arguments for the full set)")


if __name__ == "__main__":
    main()
