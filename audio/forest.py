#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): the shipped forest sounds (forest_wind, gust_*, crow_*, creak_*) are now built by audio/forest_el.py
from ElevenLabs takes (audio/forest_src/). Running this file would overwrite them with the old library build. Kept
for reference.

Dark Forest ambience, remade in the PS2 style (brief.md section F row forest_wind, section I rows
crow / creak (tree) / gust). Wind high in the pines, gusts that sweep across, crows somewhere up in
the trees, trunks creaking under the snow. No drones, nothing low and steady.

How the game plays them (scripts/autoload/sfx.gd, set_ambience / _forest_tick / _play_around):
  forest_wind  the forest's bed: non-positional, SFX bus (dry), -6 dB, looped (loop = true).
  gust_0..3    non-positional, SFX bus, -4..0 dB, every 7-18 s. The file's LENGTH drives the
               visual gust (leaves and snow follow wind_strength = (u/0.45)^1.6 then
               exp(-(u-0.45)/0.22), u = t / length): every gust here swells to its peak at 0.45 of
               its length so the sound and the leaves peak together.
  crow_0..4    3D on the SFX bus (dry: they carry their own space), 20-45 m away, 6-12 m up,
               unit 12, max 90 m, -2..+2 dB, every 10-30 s, pitch 0.93-1.07.
  creak_0..3   3D on the SFX bus, 6-22 m, 1-5 m up, -6..0 dB, every 5-14 s (sooner in strong wind),
               pitch 0.93-1.07.
  All files are written UNMASTERED (48 kHz float renders as Ogg); audio/ps2.py masters them later
  (forest_wind stored at 32 kHz stereo, gusts 22.05 kHz stereo, crows 22.05 kHz mono, creaks
  16 kHz mono). Nothing here calls ps2.master.

What each sound is and how it is built (recordings first, as the era did: library and field
material, edited, pitched by playback rate, band-limited, layered 2-3 deep). Every judgement below
was made from spectrograms and measurements of mastered copies; nobody listened.

  forest_wind  40.00 s seamless stereo loop (stored 32 kHz, streamed-bed style). A real forest wind
               recording (Gravity Sound, "Wind in forest") as two takes from different times of the
               file for L and R (decorrelated, L/R correlation 0.00), high-passed at 250 Hz twice (no
               rumble, no drone), a 900 Hz body lift, its narrow 5.4 kHz whine notched out, steep
               6 kHz low-pass (the era's dark top). The recording also has a whistle wandering
               2.62-2.91 kHz at 5.2-11.4 s, which landed in both takes (R, then L 5.4 s later) and
               marked the loop: that band is cut 15 dB only while it sounds (a time-gated band
               subtraction, 100 ms ramps); a static notch dulled the whole bed and left it +7 dB proud.
               Under it a "moving band-passed wind": noise through a bank of fixed half-octave
               band-passes (pink-weighted) whose weights follow a slowly wandering centre
               (400 Hz-3.6 kHz), one wander and one slow swell per channel. Rendered 4 s long and the
               overhang equal-power crossfaded into the head (fx.loop_xfade); no fade at the ends. Its
               level movement is mostly the recording's own: 1 s RMS moves about 7 dB per channel
               (5th-95th percentile; 6 dB in the mono sum).
  gust_0..3    5.54 / 4.11 / 4.49 / 5.58 s stereo swells (old: 6.39 / 4.32 / 4.63 / 6.16; the visual
               gusts get 3-14 % shorter). Each peaks at 0.45 of its length (the visual gust's peak;
               measured 250 ms RMS at u = 0.45 is within 0.7 dB of the maximum), but each has its own
               shape and character (GUST_SHAPE): rise exponent, decay time, a lull or a second smaller
               swell at its own place, its own whoosh range, layer balance and 2.2 kHz shelf (gust_0 a
               moaning gust that sags and puffs again; gust_1 a quick bright leafy rush with a
               hesitation before it; gust_2 a slow smooth swell with a late second breath; gust_3 a
               stuttering gust, two lulls, one last puff). Layers, the recordings leading: the forest
               wind recording brightening as the gust arrives (low-pass opening 1.4 -> 4.5 kHz with
               the envelope); the CC0 "Howling wind" recording (gusty body and moan, band-passed
               300-3500 Hz, panned with the gust); the "Windy day" recording band-limited 400 Hz-4.5 kHz
               (leaf ticks and rattles); a whoosh under them (noise through a narrow band that climbs
               with the envelope and wanders). Most of the recordings' own slow swells are levelled
               (300 ms RMS, 70 %, at most +-6 dB) so the designed shape is the one heard; a 1.5 dB
               limiter takes the loudest leaf ticks off the peak. The gust travels across the stereo
               field (pan from one side to the other over its length).
  crow_0..4    3 / 2 / 4 / 2 / 1 caws, cut from public-domain recordings: crow_0 and crow_3 G McGrane's
               American crow (x0.92, x0.95), crow_1 Oona Raisanen's hooded crow (x1.04), crow_2 and
               crow_4 the US NPS Yellowstone raven (x0.86, x0.8). Each caw is gated out of its
               background (crow_0 skips 10 ms of each caw's slow build-up and opens on its sharpest
               caw), pitched by playback rate, evened by a fast compressor, given a harder front edge
               (transient shaper), then the call is high-passed at 380 Hz, given a per-source presence
               EQ (the American crow's caw is one 1.5-1.7 kHz formant 15 dB over everything else:
               shelf up above 2.2-2.4 kHz), a little tanh rasp (none on crow_0: it flattened the
               front), a 5.5 kHz distance low-pass, and a baked distant forest space (fx.baked
               "forest": SPU-like reverb at 22.05 kHz, RT60 1.3 s (crow_1 1.5, crow_2 1.2), wet
               -7.5 dB, dark). Measured decay after the last caw (10 ms RMS, fit -20..-55 dB): 0.83-0.99 s.
  creak_0..3   a trunk groaning: segments of a public-domain squeaky door hinge recording (leonmire)
               pitched down 0.2-0.24x (a 0.3-0.5 s squeak becomes a 1.5-2.4 s groan: the hinge's
               stick-slip turns into slow wooden pulses and its harmonics land at 150-900 Hz), layered
               with a synthesized stick-slip pulse train (8-28 Hz, swelling and easing, through wood
               modes at 140-880 Hz, low-passed 2.5 kHz) and a rasp layer (the pulse train driven hard
               through tanh, band-passed 1-3 kHz: a little grit marks each slip), a per-creak low shelf
               for the trunk's weight (high-passed 75 Hz), a +6 dB lift at 1 kHz (wood, not a moan,
               over the bed's 250-2k), compressed so the groan holds, a 40 ms onset and a 6 dB sag
               over its length, a touch of tanh, a limiter that keeps crest100 <= 12.5 dB, then a short
               baked forest space (RT60 0.6 s, wet -11 dB). creak_3 ends in a branch snapping further
               off (breaking spaghetti, public domain, pitched x0.45, 150 Hz-3.5 kHz, a 4 ms fade-in
               on the cut), as the old creak_3 did. How bright they can be is capped by the row: with
               80-250 Hz at 15-35 % and 250-2k at most 75 %, the centroid lands at 353-585 Hz.

Targets outside their row: none (ps2check on the mastered files; all HARD checks pass).
Deliberate level choices (mix rule: each file within +-1.5 dB of the file it replaces, group spread
<= 2 dB): the old crows, creaks and gusts spread 3.0-3.7 dB, over the 2 dB group rule, so crow_2,
creak_3 and gust_3 sit 1.1 dB above their (unusually quiet) references, creak_2 and the other
crows 0.3-1.1 dB below theirs (LEVEL below).

Sources (all from the sound library, lib/sources.json; credits in audio/credits/forest.json):
  wind/wind_in_forest_gs.wav   Gravity Sound, CC BY 4.0, "Wind in forest (Gravity Sound).wav"
  wind/howling_wind.wav        Tvabutzku1234, CC0, "Howling wind.ogg"
  wind/windy_day_gs.wav        Gravity Sound, CC BY 4.0, "Windy day (Gravity Sound).wav"
  birds/american_crow.wav      G McGrane, public domain, "American Crow.ogg"
  birds/corvus_cornix.wav      Oona Raisanen (Mysid), public domain, "Corvus cornix.ogg"
  birds/yellowstone_sound_library_common_raven_001.wav   NPS/David Restivo, public domain
  wood/squeaky_door.wav        leonmire, public domain, "Squeaky door.ogg"
  wood/breaking_spaghetti.wav  stilgar, public domain (branch snap in creak_3)

Usage:  python3 audio/forest.py [name ...]   -> audio/forest/<name>.ogg (all 14 by default)
Seeded: a re-run writes the same files.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True        # no __pycache__ in audio/ (a Godot resource folder)

import numpy as np                    # noqa: E402
import ps2fx as fx                    # noqa: E402

SR = fx.SR
OUT = os.path.join(fx.AUDIO, "forest")
cr = fx.Credits("forest")

# Level targets (integrated LUFS on the mastered file). Each is within 1.5 dB of the file it replaces
# (audio/ps2_ref_levels.json) and each group's spread is <= 2 dB (brief 3, rule 6).
LEVEL = {
    "forest_wind": None,                                   # = reference (-16.3)
    "gust_0": -14.5, "gust_1": -14.1, "gust_2": -13.8, "gust_3": -15.5,
    "crow_0": -17.8, "crow_1": -17.8, "crow_2": -19.2, "crow_3": -17.7, "crow_4": -17.7,
    "creak_0": -22.5, "creak_1": -22.1, "creak_2": -21.6, "creak_3": -23.0,
}


def outp(name):
    return "audio/forest/%s.ogg" % name


# ------------------------------------------------------------ shared pieces

def moving_band(n, rng, lo, hi, cycles, n_bands=10, width_oct=0.9, centre=None):
    """Noise through a bank of fixed band-passes (lo..hi, log-spaced, half an octave wide) weighted
    by a Gaussian bump around a slowly wandering centre: a band-passed wind whose colour moves.
    Vectorised (no per-sample filter). The centre's wander has `cycles` integer cycles over n
    samples, so it is seamless when the result is looped. centre: an explicit centre curve
    (0..1 over lo..hi) instead of the wander."""
    nz = rng.standard_normal(n)
    cs = np.geomspace(lo, hi, n_bands)
    c = (periodic_curve(n, rng, cycles) if centre is None else np.clip(centre, 0, 1)) * np.log2(hi / lo)
    y = np.zeros(n)
    for f in cs:
        b = fx.bandpass(nz, SR, f / 2 ** 0.25, f * 2 ** 0.25, order=2)
        y += b * np.sqrt(lo / f) * np.exp(-0.5 * ((np.log2(f / lo) - c) / width_oct) ** 2)   # pink: equal power per band
    return y


def periodic_curve(n, rng, cycles, k_max=4):
    """A smooth random curve with integer cycles over n samples (seamless when looped), 0..1."""
    t = np.arange(n) / n * 2 * np.pi
    c = np.zeros(n)
    for k in range(1, k_max + 1):
        c += rng.uniform(0.4, 1.0) / k * np.sin(k * cycles * t + rng.uniform(0, 2 * np.pi))
    return (c - c.min()) / (np.ptp(c) + 1e-9)


def level_to(y, name):
    """Match the mix rule (match_ref on the mastered preview), then move to LEVEL[name]."""
    rel = "forest/" + name
    y, rep = fx.match_ref(y, SR, rel)
    want = LEVEL.get(name)
    best = (y, rep)
    for _ in range(6 if want is not None else 0):        # the mastered level moves a little with gain (VAG, peak)
        if abs(rep["L"] - want) <= 0.12:
            break
        y = fx.gain(y, want - rep["L"])
        p, psr = fx.preview(y, SR, rel)
        rep = fx.judge_level(p, rel, psr)
        if abs(rep["L"] - want) < abs(best[1]["L"] - want):
            best = (y, rep)
    if want is not None:
        y, rep = best                                     # keep the closest preview, not merely the last
    if fx.peak_db(y) > -0.3:
        y = fx.limit(y, SR, -0.3)
    return y, rep


# ------------------------------------------------------------ forest_wind

def whistle_gate(n, spans, ramp=0.1):
    """0..1 gate: 1 inside each (start, end) span in seconds, 100 ms raised-cosine ramps outside."""
    g = np.zeros(n)
    k = fx.n_(ramp, SR)
    r = np.sin(np.linspace(0, np.pi / 2, k)) ** 2
    for t0, t1 in spans:
        i0, i1 = fx.n_(t0, SR), min(n, fx.n_(t1, SR))
        g[i0:i1] = 1.0
        g[max(0, i0 - k):i0] = np.maximum(g[max(0, i0 - k):i0], r[k - (i0 - max(0, i0 - k)):])
        e = min(n, i1 + k)
        g[i1:e] = np.maximum(g[i1:e], r[::-1][:e - i1])
    return g


def forest_wind():
    name = "forest_wind"
    rng = np.random.default_rng(101)
    L = fx.loop_len(40.0)
    OV = 4.0
    n = fx.n_(L + OV, SR)
    loop_n = fx.n_(L, SR)
    a, _, _ = cr.load("wind/wind_in_forest_gs", outp(name), "the bed (L from 2.5-46.5 s, R from 7.9-51.9 s), "
                      "high-passed 250 Hz, low-passed 6 kHz, 900 Hz body lift, top shelved down", sr=SR)
    # a small handling tick at 19.8 s: replace 250 ms with the 250 ms that follows (crossfaded)
    i0, k = fx.n_(19.72, SR), fx.n_(0.25, SR)
    w = np.sin(np.linspace(0, np.pi, k)) ** 2
    a[i0:i0 + k] = a[i0:i0 + k] * (1 - w) + a[i0 + k:i0 + 2 * k] * w
    # a whistle wandering 2.62-2.91 kHz in the recording at 5.2-11.4 s (and briefly at 30.2-30.5 s): it
    # lands in both takes (R at loop 2.6-3.4 s, then L at 2.8-8.8 s) and would mark the 40 s loop.
    # Cut that band by 15 dB only while it sounds (time-gated, 100 ms ramps); a static notch dulls the
    # whole bed and leaves the whistle +7 dB proud.
    a = a - (1 - fx.undb(-15)) * whistle_gate(len(a), [(5.0, 11.6), (30.0, 30.6)]) * \
        fx.bandpass(a, SR, 2580, 2950, order=4, zero_phase=True)
    rec = []
    for off in (2.5, 7.9):
        s = a[fx.n_(off, SR):fx.n_(off, SR) + n]
        s = fx.pad(s, n)
        s = fx.eq(s, SR, [("hp", 250), ("hp", 250), ("peak", 900, 2, 0.7),
                          ("peak", 5400, -12, 3.0)])         # a narrow whine in the recording at 5.4 kHz
        s = fx.lowpass(s, SR, 6000, order=6)
        rec.append(s / (np.sqrt(np.mean(s ** 2)) + 1e-12))
    syn = []
    for ch in range(2):
        m = moving_band(n, rng, 400, 3600, 5)
        lvl = 0.45 + 0.55 * periodic_curve(n, rng, 3 + ch)         # slow swells, periodic over the loop
        m = m * lvl
        m = fx.lowpass(fx.highpass(m, SR, 250), SR, 6000, order=4)
        syn.append(m / (np.sqrt(np.mean(m ** 2)) + 1e-12))
    # the recording's own slow level (about 7 dB of movement per channel, 5th-95th percentile) plus the synthetic sweep
    st = np.stack([rec[0] + 0.8 * syn[0], rec[1] + 0.8 * syn[1]], 1)
    y = fx.loop_xfade(st, SR, OV, n_out=loop_n, power=True)
    y = y / np.max(np.abs(y)) * 0.5
    return name, y


# ------------------------------------------------------------ gusts

GUSTS = {   # name: (length s, seed, pan from, pan to, howling-wind offset s, forest offset, windy-day offset)
    "gust_0": (5.7, 201, -0.7, 0.6, 28.5, 31.0, 1.5),
    "gust_1": (4.3, 202, 0.6, -0.5, 44.0, 12.0, 8.0),
    "gust_2": (4.6, 203, -0.4, 0.7, 63.0, 15.0, 12.0),
    "gust_3": (5.8, 204, 0.7, -0.6, 95.0, 34.0, 16.0),
}
# Each gust's own shape around the shared peak at u = 0.45 (the visual gust needs that): rise exponent,
# decay time constant (fraction of the length), secondary structure [(u, width, dB)]: a lull (-) or a
# second, smaller swell (+); the whoosh band's range (Hz); the layer balance (forest rush, howling moan,
# whoosh, windy-day leaves) and a 2.2 kHz shelf (dB), so each gust has its own character:
#   gust_0 a moaning gust that sags and puffs again; gust_1 a quick bright leafy rush with a hesitation
#   before it; gust_2 a slow smooth swell with a long tail and a late second breath; gust_3 a stuttering
#   gust (two lulls) that puffs once more at the end.
GUST_SHAPE = {
    "gust_0": (0.8, 0.22, [(0.60, 0.045, -5.0), (0.74, 0.06, 6.0)], (350, 2000), (0.6, 1.0, 0.6, 0.5), 6.0),
    "gust_1": (0.7, 0.17, [(0.22, 0.05, -4.0), (0.80, 0.05, 5.5)], (500, 3200), (0.9, 0.4, 0.6, 0.9), -0.5),
    "gust_2": (1.8, 0.30, [(0.70, 0.07, 3.0)], (300, 1800), (0.8, 0.7, 0.8, 0.4), 2.5),
    "gust_3": (0.9, 0.20, [(0.21, 0.05, -5.0), (0.57, 0.035, -4.0), (0.82, 0.06, 5.0)], (420, 2600), (0.7, 0.8, 0.7, 0.6), 1.5),
}


def gust_env(n, name):
    rise, tau, bumps = GUST_SHAPE[name][:3]
    u = np.arange(n) / n
    e = np.where(u < 0.45, np.sin(np.pi / 2 * np.clip(u / 0.45, 0, 1)) ** rise, np.exp(-(u - 0.45) / tau))
    d = np.zeros(n)
    for uc, w, db in bumps:
        d += db * np.exp(-0.5 * ((u - uc) / w) ** 2)
    e = e * fx.undb(d)
    tap = np.where(u < 0.7, 1.0, np.cos(np.pi / 2 * np.clip((u - 0.7) / 0.3, 0, 1)) ** 2)
    return e * tap


def gust(name):
    dur, seed, p0, p1, how_off, for_off, day_off = GUSTS[name]
    rng = np.random.default_rng(seed)
    n = fx.n_(dur, SR)
    env = gust_env(n, name)
    wlo, whi = GUST_SHAPE[name][3]
    g_for, g_how, g_who, g_day = GUST_SHAPE[name][4]
    out = np.zeros((n, 2))
    pos = np.linspace(p0, p1, n)
    # 1. forest wind recording, brightening with the gust
    fw, _, _ = cr.load("wind/wind_in_forest_gs", outp(name), "leaf and needle rush, low-pass opening 1.4-4.5 kHz with the gust",
                       start=for_off, end=for_off + dur + 1.2, sr=SR)
    for ch, off in enumerate((0, fx.n_(0.9, SR))):
        s = fx.pad(fw[off:off + n], n)
        s = fx.highpass(fx.highpass(s, SR, 300), SR, 300)
        # low-pass opening 1.4 -> 4.5 kHz with the envelope: crossfade a dark and a bright copy
        dark = fx.lowpass(s, SR, 1400, order=4)
        bright = fx.lowpass(s, SR, 4500, order=4)
        s = dark * (1 - env) + bright * env
        out[:, ch] += s / (np.sqrt(np.mean(s ** 2)) + 1e-12) * g_for
    # 2. howling wind: the gust's moan
    hw, _, _ = cr.load("wind/howling_wind", outp(name), "gust body and moan, band-passed 300-3500 Hz",
                       start=how_off, end=how_off + dur + 1.2, sr=SR)
    h = fx.bandpass(fx.pad(hw[:n], n), SR, 300, 3500, order=2)
    h = h / (np.sqrt(np.mean(h ** 2)) + 1e-12)
    hs = fx.pan(h, pos) * g_how
    out += hs
    # 4. the whoosh: noise through a band that climbs with the gust (per gust, e.g. 350 Hz -> 1.6 kHz) and
    #    falls; under the recordings, not over them
    for ch in range(2):
        cen = 0.04 + 0.7 * env + 0.35 * (periodic_curve(n, rng, 3) - 0.5) * env
        m = moving_band(n, rng, wlo, whi, 1, n_bands=16, width_oct=0.4, centre=cen)
        out[:, ch] += m / (np.sqrt(np.mean(m ** 2)) + 1e-12) * g_who
    # 3. windy day: leaf ticks and rattles at the peak
    wd, _, _ = cr.load("wind/windy_day_gs", outp(name), "leaf ticks and rattles, band-limited 400 Hz-4.5 kHz",
                       start=day_off, end=day_off + dur + 1.2, sr=SR)
    for ch, off in enumerate((0, fx.n_(0.6, SR))):
        d = fx.pad(wd[off:off + n], n)
        d = fx.lowpass(fx.eq(d, SR, [("hp", 400), ("hp", 400), ("peak", 1800, 3, 1.0)]), SR, 4500, order=4)
        out[:, ch] += d / (np.sqrt(np.mean(d ** 2)) + 1e-12) * g_day
    # travel across the field: weight L/R by the pan law (keeps both channels alive, decorrelated)
    a = (np.clip(pos, -1, 1) + 1) * np.pi / 4
    out[:, 0] *= np.cos(a) * 1.25 + 0.25
    out[:, 1] *= np.sin(a) * 1.25 + 0.25
    # level out most of the recordings' own slow swells (300 ms RMS, 70 %, at most +-6 dB) so the shape
    # above (peak at 0.45, its lulls and second swells) is the one heard; the ticks and flutter stay
    w = fx.n_(0.3, SR)
    c = np.concatenate([[0.0], np.cumsum(np.mean(out ** 2, 1))])
    ls = np.sqrt(np.maximum((c[w:] - c[:-w]) / w, 1e-20))
    ls = np.interp(np.arange(n), np.arange(len(ls)) + w / 2, ls)
    out *= np.clip((ls / np.median(ls)) ** -0.7, fx.undb(-6), fx.undb(6))[:, None]
    y = out * env[:, None]
    if GUST_SHAPE[name][5]:
        y = fx.eq(y, SR, [("hs", 2200, GUST_SHAPE[name][5])])
    # a fast 1.5 dB limiter on the loudest few leaf ticks: the swell, not one tick, is the gust's peak
    y = fx.limit(y / np.max(np.abs(y)), SR, -1.5, 40.0)
    y = fx.finish(y / np.max(np.abs(y)) * 0.5, SR, end_db=-66)
    return name, y


# ------------------------------------------------------------ crows

CAWS = {   # source, [(start, end) of each caw in the file], playback ratio, gaps after each caw
    "crow_0": ("birds/american_crow", [(2.585, 2.77), (0.205, 0.40), (2.235, 2.405)], 0.92, [0.30, 0.22]),
    "crow_1": ("birds/corvus_cornix", [(0.945, 1.36), (1.905, 2.32)], 1.04, [0.24]),
    "crow_2": ("birds/yellowstone_sound_library_common_raven_001",
               [(3.905, 4.17), (4.96, 5.24), (5.71, 5.96), (6.585, 6.86)], 0.86, [0.12, 0.16, 0.11]),
    "crow_3": ("birds/american_crow", [(4.10, 4.275), (4.665, 4.825)], 0.95, [0.34]),
    "crow_4": ("birds/yellowstone_sound_library_common_raven_001", [(8.49, 8.745)], 0.8, []),
}


# per crow: presence EQ (the sources differ in where their formant sits: the American crow's caw
# is a 1.5-1.7 kHz formant 15 dB over everything else), rasp drive dB, compressor threshold dB,
# and how much of each caw's slow build-up to skip (s)
CAW_FX = {"crow_0": ([("hs", 2200, 15)], 0, -6, 0.01),
          "crow_1": ([("hs", 2200, -1)], 4, -12, 0.0),
          "crow_2": ([("hs", 2200, 15)], 6, -30, 0.03),
          "crow_3": ([("peak", 1550, -8, 1.5), ("hs", 2400, 17)], 4, -12, 0.0),
          "crow_4": ([("hs", 2200, 16)], 6, -30, 0.035)}
CROW_EDGE = {"crow_0": 14, "crow_1": 10, "crow_3": 12}   # transient-shaper attack dB (the American crow's caw has no front)
CROW_RT60 = {"crow_1": 1.5, "crow_2": 1.2}   # baked forest space RT60 per crow (default 1.3 s; the hooded crow's caw stops dead, crow_2 is the longest call)


def caw_cut(src, a, b, name, ratio):
    x, _, _ = cr.load(src, outp(name), "caw, gated from its background, pitched x%.2f, band-passed, "
                      "baked distant forest space" % ratio, start=a - 0.015, end=b + 0.05, sr=SR)
    n = len(x)
    g = np.ones(n)
    k1, k2 = fx.n_(0.012, SR), fx.n_(0.06, SR)
    g[:k1] = np.sin(np.linspace(0, np.pi / 2, k1)) ** 2
    g[-k2:] = np.cos(np.linspace(0, np.pi / 2, k2)) ** 2
    x = x * g
    x = fx.gate(x, SR, threshold_db=-30, attack_ms=2, hold_ms=25, release_ms=50, floor_db=-60)
    return fx.pitch(x, ratio)


def crow(name):
    src, cuts, ratio, gaps = CAWS[name]
    parts = []
    for i, (a, b) in enumerate(cuts):
        c = caw_cut(src, a + CAW_FX[name][3], b, name, ratio)
        c = c / (np.max(np.abs(c)) + 1e-12)
        # the caw's own swell evened out: a fast compressor puts it near full level within ~15 ms
        c = fx.compress(c, SR, threshold_db=CAW_FX[name][2], ratio=3, attack_ms=1, release_ms=80, knee_db=6)
        c = fx.transient(c, SR, attack_db=CROW_EDGE.get(name, 6))   # a harder front edge
        parts.append(c / (np.max(np.abs(c)) + 1e-12) * (1.0 if i == 0 else 0.9))
        if i < len(gaps):
            parts.append(np.zeros(fx.n_(gaps[i], SR)))
    y = np.concatenate(parts)
    y = fx.eq(y, SR, [("hp", 380), ("hp", 380), ("peak", 1400, 2, 0.9)] + CAW_FX[name][0])
    y = fx.saturate(y, CAW_FX[name][1], "tanh")                           # the rasp: harmonics up to 5 kHz
    y = fx.lowpass(y, SR, 5500, order=4)                    # distance: the top goes first
    y = fx.baked(y, SR, "forest", rt60=CROW_RT60.get(name, 1.3), wet_db=-7.5)
    y = fx.finish(y / np.max(np.abs(y)) * 0.5, SR)
    return name, y


# ------------------------------------------------------------ creaks

CREAKS = {   # door segment (s), playback ratio, stick-slip rate curve (Hz at start, mid, end), mode set, seed
    "creak_0": ((4.43, 4.95), 0.22, (9, 22, 12), 0, 301),
    "creak_1": ((6.3, 6.8), 0.24, (14, 27, 10), 1, 302),
    "creak_2": ((2.55, 3.05), 0.21, (8, 15, 20), 2, 303),
    "creak_3": ((1.06, 1.37), 0.2, (11, 24, 9), 0, 304),
}
CREAK_SRC = {}   # all: wood/squeaky_door (wood/door_handle_creaking was tried for creak_1: its handle clacks read as a door)
CREAK_MIX = {"creak_0": (17.0, 0.5, 1.0), "creak_1": (4.0, 0.4, 1.6),        # low shelf dB, slip mix,
             "creak_2": (8.0, 0.6, 1.6), "creak_3": (5.0, 0.6, 2.4)}         # rasp re the slip layer
MODESETS = [
    ([155, 230, 340, 470, 640, 880], [0.09, 0.07, 0.05, 0.04, 0.03, 0.02]),
    ([180, 265, 395, 540, 760], [0.08, 0.06, 0.05, 0.035, 0.025]),
    ([140, 210, 310, 450, 600, 820], [0.1, 0.08, 0.06, 0.04, 0.03, 0.02]),
]


def stick_slip(dur, rates, modeset, rng):
    """A bending trunk: a pulse train whose rate swells and falls (8-28 Hz), each slip a short
    noisy click through wood modes."""
    n = fx.n_(dur, SR)
    u = np.linspace(0, 1, n)
    r = np.interp(u, [0, 0.5, 1], rates)
    ph = np.cumsum(r) / SR
    ex = np.zeros(n)
    idx = np.where(np.diff(np.floor(ph)) > 0)[0]
    for i in idx:
        j = min(n - 1, i + int(rng.integers(-60, 60)))
        k = fx.n_(0.002, SR)
        ex[j:j + k] += rng.uniform(0.5, 1.0) * rng.standard_normal(min(k, n - j)) * np.hanning(k)[:min(k, n - j)]
    fr, t60 = MODESETS[modeset]
    y = fx.modes(ex, SR, [f * rng.uniform(0.95, 1.05) for f in fr], t60, gains=np.geomspace(2.0, 0.6, len(fr)), dur=dur)
    return y * np.sin(np.pi * u) ** 0.8


def creak(name):
    (a, b), ratio, rates, ms, seed = CREAKS[name]
    rng = np.random.default_rng(seed)
    src = CREAK_SRC.get(name, "wood/squeaky_door")
    x, _, _ = cr.load(src, outp(name), "creak pitched x%.2f into a trunk groan" % ratio,
                      start=a, end=b, sr=SR)
    k = fx.n_(0.04, SR)
    x[:k] *= np.linspace(0, 1, k)
    x[-k:] *= np.linspace(1, 0, k)
    g = fx.pitch(x, ratio)
    g = fx.eq(g, SR, [("hp", 90), ("hp", 90), ("peak", 230, 3, 0.8), ("lp", 2400)])
    g = g / (np.max(np.abs(g)) + 1e-12)
    s = stick_slip(len(g) / SR, rates, ms, rng)
    s = s / (np.max(np.abs(s)) + 1e-12)
    rasp = fx.bandpass(fx.saturate(s, 12, "tanh"), SR, 1000, 3000, order=2)   # each slip marked by a little 1-3 kHz rasp
    s = fx.lowpass(s, SR, 2500, order=2)
    s = s / (np.max(np.abs(s)) + 1e-12)
    shelf, slip, rg = CREAK_MIX[name]
    y = g * 0.85 + s * slip + rasp / (np.max(np.abs(rasp)) + 1e-12) * slip * rg
    y = fx.highpass(fx.lowshelf(y, SR, 260, shelf), SR, 75)   # the trunk's weight (not a sub rumble)
    y = fx.eq(y, SR, [("peak", 1000, 6, 0.7)])                # wood, not a moan: lift 700-1500 Hz over the bed
    y = y / np.max(np.abs(y))
    y = fx.compress(y, SR, threshold_db=-24, ratio=4, attack_ms=5, release_ms=120)   # a groan that holds
    k = fx.n_(0.04, SR)
    y[:k] *= np.sin(np.linspace(0, np.pi / 2, k)) ** 2                                # the trunk takes the load
    y *= fx.undb(np.linspace(0, -6, len(y)))                                          # and slowly gives
    y = fx.saturate(y, 3, "tanh")
    y = fx.limit_to_crest(y, SR, 12.5, mode="limit")       # no rasp spike in the first 100 ms (crest100 8-14)
    if name == "creak_3":
        sn, _, _ = cr.load("wood/breaking_spaghetti", outp(name), "a branch snapping further off, pitched x0.45, darkened",
                           start=0.88, end=1.32, sr=SR)
        sn = fx.lowpass(fx.highpass(fx.pitch(sn, 0.45), SR, 150), SR, 3500, order=4)
        kf = fx.n_(0.004, SR)
        sn[:kf] *= np.linspace(0, 1, kf)                     # the cut lands mid-crackle: 4 ms fade-in
        sn = sn / (np.max(np.abs(sn)) + 1e-12) * 0.3
        y = fx.mix([(y, 0.0, 0.0), (sn, len(y) / SR + 0.05, 0.0)], SR)
    y = fx.baked(y, SR, "forest", rt60=0.6, wet_db=-11.0, predelay_ms=25.0)
    y = fx.finish(y / np.max(np.abs(y)) * 0.5, SR)
    return name, y


# ------------------------------------------------------------ main

JOBS = {"forest_wind": forest_wind}
JOBS.update({g: (lambda g=g: gust(g)) for g in GUSTS})
JOBS.update({c: (lambda c=c: crow(c)) for c in CAWS})
JOBS.update({c: (lambda c=c: creak(c)) for c in CREAKS})


def main(names=None):
    os.makedirs(OUT, exist_ok=True)
    names = names or list(JOBS)
    for nm in names:
        name, y = JOBS[nm]()
        y, rep = level_to(y, name)
        fx.write(os.path.join(OUT, name + ".ogg"), y, SR)
        print("%-12s %5.2f s  %s  L %.2f (ref %.2f, miss %+.2f)  peak %.2f" % (
            name, len(y) / SR, "stereo" if y.ndim == 2 else "mono", rep["L"], rep["L_ref"], rep["miss_db"],
            fx.peak_db(y)))
    if set(names) == set(JOBS):
        cr.dump()
    else:   # partial run: merge with the existing credits so the file stays complete
        import json
        p = os.path.join(fx.CREDITS_DIR, "forest.json")
        old = json.load(open(p)) if os.path.exists(p) else []
        done = {outp(n) for n in names}
        cr.entries = [r for r in old if r["output"] not in done] + cr.entries
        cr.dump()


if __name__ == "__main__":
    main(sys.argv[1:] or None)
