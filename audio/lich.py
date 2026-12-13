#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): the Lich's sounds are now ElevenLabs takes processed by audio/lich_el.py, which imports this
file's era ceiling, band windows, natural ends and level setting (shape), the syllable measure (gd_lines) and the
checks (python3 -B audio/lich.py --check still measures the shipped files). Building with this file would overwrite
them with the old synthesis below (and write audio/credits/lich.json, whose recordings no longer ship).

THE LICH: its sounds and its lesser zombies' (spec section 7; PS2 brief sections 0, 1, 2.0, G, 3).

An original grave-fire sorcerer: a pauper's grave turned against the living. Nothing here copies any
game's or film's lich, laugh or voice: no words, no recognisable laugh. The voices are this file's own
formant voice model (a glottal pulse train through moving vowel resonators, the model of screams.py /
zombies.py, copied below), made inhuman (a sub-voice an octave below, a period-doubling rasp, a hollow
skull resonance, a bony rattle, teeth chattering) with transformed recordings from the sound library
layered in (pitched, gated onto our own rhythm, band-passed); every use is credited in
audio/credits/lich.json.

Writes UNMASTERED 48 kHz mono .ogg renders to audio/lich/ (peak <= -0.3 dBFS, no baked random pitch, no
bit-crush, dry: the game's Spu/Cave bus adds the room). Mastering is ps2.py's ("lich" is in its DIRS); it
ships each one as <name>.wav (16-bit PCM, ps2.game_ext) and removes the render, so a lich/*.ogg left in the
folder is a render ps2.py has not mastered yet:
    python3 audio/lich.py                 build every group, master them, measure, update lich_sfx.gd
    python3 audio/lich.py laugh summon    only these groups (then master + update as above)
    python3 audio/lich.py --check [--png out.png] [--json out.json]   measure the files in audio/lich
    python3 audio/lich.py --nomaster ...  write the renders only (then: python3 audio/ps2.py lich)
    python3 audio/lich.py --master        only master (and update lich_sfx.gd)
`--master` (also done after every build) runs ps2.master on every lich file the manifest has not seen (what
`python3 audio/ps2.py lich` does) and merges only the lich entries into ps2_manifest.json in one quick
read-modify-replace, so a concurrent ps2.py run of the sound team loses nothing.

ERA CEILING. ps2.py's catch-all rule masters lich/* at store 32000, linear (no loop handling). So this
generator bakes the era's ceiling itself: every render is band-limited at 0.45 x 22050 = 9.9 kHz (the
store of the zombie vocals and foley) with ps2.py's own band-limiter (fx.era) before it is written.
(VAG at 32 kHz still adds a little ADPCM grit above that, at 10-16 kHz: measured and reported by --check
as hf_excess(22050); the only cure is a STORE line ("lich/*", 22050) in ps2.py, which the spec reserves.)
No loop files: the aura is a stream of overlapping one-shot crackle grains (lich_sfx.gd plays them).

WHERE THEY PLAY (scripts/lich_sfx.gd: event(e, kind, data), aura_tick(e, delta); positions at the
Lich's chest, else data[0]; Sfx.play3d_pitched unless noted)
  lich_laugh_0..3   laugh (data[0] = variant), +3 dB, 90 m, pitch exactly 1.0. The laugh lasts exactly its
                    file (LC.LAUGH_LEN 1.05/1.35/1.65/1.95 s); the model chatters its jaw on LAUGH_SYLL.
  lich_summon_0..1  summon, +2 dB, 70 m, pitch exactly 1.0: 2.00 s, accents on PUMP_PEAKS.
  lich_enter_0      enter, +2 dB, 80 m.        lich_death_0   death, +4 dB, 100 m.
  lich_whoosh_0..2  dodge, 0 dB, 40 m, pitch var 0.08.
  lich_hurt_0..3    hurt, -1 dB, 50 m, at most one per 0.35 s per Lich.
  lich_bones_0..2   bones (data[0] = pos; the model, first bone landing), 0 dB, 35 m.
  lich_rise_0..3    rise (data[0] = pos; LesserFx.burst), -1 dB, 40 m.
  lich_unbind_0..2  unbind (data[0] = pos; LesserFx.collapse_puff), -4 dB, 30 m.
  lich_crackle_0..3 the aura: aura_tick starts a grain every 1.0 +-0.15 s at -8 dB, 30 m, unit 4, on an
                    AudioStreamPlayer3D parented to the Lich, at most 2 alive.

THE SOUNDS (spec 7's table: dur, Mmax target, bands % <80 / 80-250 / 250-2k / 2-6k)
  laugh   an unhuman cackle: staccato "heh/hah" syllables at 5-7 per s on a falling contour, a dry
          period-doubled rasp, a sub-voice an octave below, a hollow skull resonance, teeth chattering at
          10-14 clicks/s; stilgar's beast laughter pitched down and gated onto our own syllables as the
          throat's grain. 0 a quick six-beat cackle; 1 a hissed intake, then seven high beats; 2 nine
          beats rolling down; 3 the gloat: a rising "hhAAH", eight beats, a long rattling exhale.
  summon  three dissonant voices (a semitone cluster and a tritone) chanting vowels that change on each
          accent, accents on 0.38/0.83/1.28/1.73 s, building +9 dB to 1.5 s, over a ground rumble that
          swells; the ground cracks from 0.8 s; the release hit (fire whoomp + thump + crack) on 1.73 s.
  rise    one lesser breaking out: a stone/frozen-earth crack and thump, a green-fire "fwoomp", falling
          grit, a dry first in-drawn gasp.
  crackle the aura grain: a soft fire roar and crackle with a faint hollow resonance (the fire is wrong:
          green), 60 ms swell in, dying out over its last 300 ms.
  whoosh  the dodge: a linen snap, a swept fire whoosh.
  hurt    a hissing rasp (a breathy, period-doubled throat with an alligator's hiss in it) and a bone
          rattle.
  death   a long falling wail that splits in two (one voice keening up, one sinking), the aura sucked in
          and blown out at 0.8 s (whoomp), the voice crumbling into a garbled whisper.
  bones   light dry bones clattering on stone and earth: a hollow skull knock bouncing, rib and arm-bone
          clacks, a little grit.
  enter   a roaring swell of green fire (the pillar), a low two-voice chant under it, the eye fires
          catching at the end.
  unbind  a lesser's magic snuffed: a puff and a fire fizzle with a sigh.

CHECKS (python3 audio/lich.py --check, on the mastered files; last run: every hard rule passes on all 29:
exact lengths, lead <= 10 ms, trail <= 20 ms, end <= -60 dB, mono, peak <= -0.1 dBFS, <80 Hz under the cap,
level within 1.5 dB of the table's Mmax / integrated target, variants' cross-correlation <= 0.90).
TARGETS MISSED ON PURPOSE:
  - hf_excess(22050) -44 to -59 dB (the brief's -55 dB applies at store < 32 kHz): the renders are band-limited
    at 9.9 kHz, but ps2.py masters lich/* at store 32000 (catch-all) and its VAG pass at 32 kHz refills
    10-16 kHz with ADPCM grit, most on the clicky files (bones -45..-47, crackles -44..-53). A STORE line
    ("lich/*", 22050) in ps2.py would take it below -180 dB (measured); the spec reserves ps2.py.
  - bones_2 80-250 Hz 9.1 % (10-25): light, dry bones; the knocks are pitched up, little body.
  - the summons' accents (20 ms envelope maxima, 250-4000 Hz) land within 0.03 s of PUMP_PEAKS, not exactly
    on them: the ground cracks and the release hit sit beside the chant's swells.
  - whoosh, bones, crackle crest100 12-16 dB: sharp snaps and clicks (no crest target in the spec's table).

SOURCES (lib/; per output in audio/credits/lich.json)
  stilgar (PD): beast_laughter; gregoryweir (PD): dragon_wheeze; U.S. Fish and Wildlife Service (PD):
  alligatorhiss; Work With Sounds (CC BY 4.0): bonfire burning, tapping of a blast furnace; pressurised
  fire (PD); breaking spaghetti (PD); rocks dropped on the ground (CC BY 4.0); small pebbles on concrete
  (PD); hollow log knocking (CC BY 4.0); pill bottle shake (CC BY 4.0); water vaporising on hot stones
  (PD); swipe (CC BY 4.0). Synthesis: the voices, the whisper, clicks, rumble, sweeps.
"""
import json
import os
import sys
import warnings

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True

import numpy as np

import ps2
import ps2fx as fx

SR = fx.SR
OUT = os.path.join(fx.AUDIO, "lich")
ERA = 22050                         # the era ceiling baked into every render (0.45 x 22050 = 9.9 kHz)
SFX_GD = os.path.join(fx.PROJECT, "scripts", "lich_sfx.gd")
cr = fx.Credits("lich")
warnings.filterwarnings("ignore", message=".*music/bed.*")

# group: count, dur range (s) or exact, class/target, bands (<80, 80-250, 250-2k, 2-6k) windows, centroid
LAUGH_LEN = [1.05, 1.35, 1.65, 1.95]
PUMP_PEAKS = [0.38, 0.83, 1.28, 1.73]
TABLE = {
    "laugh": dict(n=4, exact=LAUGH_LEN, cls="M", L=-10.5, bands=[(0, 6), (15, 35), (45, 65), (10, 25)], cen=(600, 1400)),
    "summon": dict(n=2, exact=[2.0, 2.0], cls="M", L=-11.0, bands=[(0, 25), (25, 45), (35, 55), (5, 15)]),
    "rise": dict(n=4, dur=(0.8, 1.4), cls="M", L=-16.0, bands=[(0, 15), (20, 40), (40, 60), (8, 20)]),
    "crackle": dict(n=4, exact=[1.6] * 4, cls="I", L=-27.0, bands=[(0, 5), (10, 25), (40, 60), (15, 35)], rate=(5, 20)),
    "whoosh": dict(n=3, dur=(0.35, 0.6), cls="M", L=-14.0, bands=[(0, 8), (15, 30), (45, 65), (10, 25)]),
    "hurt": dict(n=4, dur=(0.3, 0.7), cls="M", L=-14.0, bands=[(0, 5), (12, 30), (50, 70), (10, 20)]),
    "death": dict(n=1, dur=(2.6, 3.2), cls="M", L=-8.5, bands=[(0, 20), (20, 40), (40, 60), (8, 20)]),
    "bones": dict(n=3, dur=(0.6, 1.2), cls="M", L=-15.0, bands=[(0, 8), (10, 25), (45, 65), (15, 30)]),
    "enter": dict(n=1, exact=[2.0], cls="M", L=-11.0, bands=[(0, 20), (20, 40), (40, 60), (5, 15)]),
    "unbind": dict(n=3, dur=(0.4, 0.8), cls="M", L=-20.0, bands=[(0, 5), (10, 25), (45, 65), (15, 30)]),
}
DEBUG = {}          # layers of the last build (development)


def rel_of(name):
    return "lich/%s" % name


def outp(name):
    return "audio/lich/%s.ogg" % name


# ------------------------------------------------------------------ sources

def src(name, out, use, start=None, end=None, quiet=True):
    """A lib recording at SR, mono, DC-free, peak 1, credited for `out`."""
    x, _, _ = cr.load(name, output=outp(out), use=use, start=start, end=end, sr=SR, quiet=quiet)
    x = x - np.mean(x)
    return x / (np.max(np.abs(x)) + 1e-12)


def loudest(x, dur):
    """The loudest `dur` seconds of x (by RMS), as a start index."""
    k = fx.n_(dur, SR)
    if len(x) <= k:
        return 0
    cs = np.concatenate([[0.0], np.cumsum(x ** 2)])
    return int(np.argmax(cs[k:] - cs[:-k]))


# ------------------------------------------------------------------ the formant voice model
# The glottal-pulse formant voice of screams.py's render_voice (as copied into zombies.py), copied
# again so this generator does not depend on files another team is editing. Two vowels added: "O"
# (a dark, hollow "oh") and "H" (a skull's narrow "heh").

VSR = 44100
VOWELS = {
    "a": ([880, 1280, 2700, 3500, 4500], [110, 120, 170, 250, 320]),
    "o": ([570, 920, 2550, 3400, 4300], [90, 100, 160, 240, 320]),
    "u": ([390, 880, 2350, 3300, 4200], [80, 100, 160, 240, 320]),
    "e": ([640, 1760, 2620, 3500, 4400], [90, 110, 160, 240, 320]),
    "i": ([340, 2250, 2950, 3600, 4500], [70, 120, 170, 250, 320]),
    "n": ([290, 1100, 2300, 3300, 4300], [60, 350, 350, 350, 420]),
    "O": ([480, 800, 2400, 3300, 4200], [60, 70, 120, 200, 300]),
    "H": ([700, 1650, 2900, 3700, 4600], [60, 80, 110, 180, 260]),
}


def _smooth_noise(n, rate, rng):
    k = max(2, int(n / VSR * rate) + 2)
    pts = rng.uniform(-1, 1, k)
    return np.interp(np.linspace(0, k - 1, n), np.arange(k), pts)


def _render_voice(segments, rng, crack_prob=0.25, rough_amt=0.22, jitter_amt=0.012, vib_amt=0.028, vib_rate=None,
                  tp=0.32, tn=0.12, subharm=0.0):
    """segments: dicts {dur, ph, f0, amp, breath}; values are targets reached at the END of each
    segment (linear glide)."""
    from scipy.signal import butter, lfilter, sosfilt
    times = [0.0]
    for s in segments:
        times.append(times[-1] + s["dur"])
    n = int(round(times[-1] * VSR))
    t = np.arange(n) / VSR
    tracks = {}
    for k in ["f0", "amp", "breath"]:
        tracks[k] = np.interp(t, times, [segments[0][k]] + [s[k] for s in segments])

    def shape(i):
        ph = segments[i]["ph"]
        if ph in VOWELS:
            return VOWELS[ph]
        for j in range(i + 1, len(segments)):
            if segments[j]["ph"] in VOWELS:
                return VOWELS[segments[j]["ph"]]
        return VOWELS["a"]
    fmt_f = np.zeros((5, n))
    fmt_b = np.zeros((5, n))
    s0 = shape(0)
    for f in range(5):
        fmt_f[f] = np.interp(t, times, [s0[0][f]] + [shape(i)[0][f] for i in range(len(segments))])
        fmt_b[f] = np.interp(t, times, [s0[1][f]] + [shape(i)[1][f] for i in range(len(segments))])
    f0 = tracks["f0"]
    vr = vib_rate if vib_rate else rng.uniform(5.0, 6.5)
    vib = 1 + vib_amt * np.sin(2 * np.pi * vr * t) * np.clip(t / 0.4, 0, 1)
    drift = 1 + 0.035 * _smooth_noise(n, 3.0, rng)
    jit = 1 + jitter_amt * _smooth_noise(n, 180.0, rng)
    f0 = f0 * vib * drift * jit
    if rng.uniform() < crack_prob * 4:
        for _ in range(rng.integers(1, 3)):
            if rng.uniform() < crack_prob * 2:
                c0 = rng.uniform(0.25, 0.8) * times[-1]
                cl = rng.uniform(0.06, 0.16)
                m = (t > c0) & (t < c0 + cl)
                f0[m] *= rng.uniform(1.18, 1.35)
    ph = np.cumsum(f0 / VSR)
    p = ph % 1.0
    cyc = np.floor(ph).astype(int)
    g = np.where(p < tp, 0.5 * (1 - np.cos(np.pi * p / tp)),
                 np.where(p < tp + tn, np.cos(np.pi * (p - tp) / (2 * tn)), 0.0))
    src_ = np.diff(g, prepend=0.0) * VSR / np.maximum(f0, 50.0) * 0.08
    shimmer = 1 + 0.12 * _smooth_noise(n, 90.0, rng)
    rough = 1 - rough_amt * (cyc % 2) * np.clip(tracks["amp"], 0, 1)
    voiced = src_ * shimmer * rough * tracks["amp"]
    if subharm > 0.0:
        sub_p = (ph * 0.5) % 1.0
        voiced += np.where(sub_p < 0.12, np.sin(np.pi * sub_p / 0.12), 0.0) * subharm * tracks["amp"] * 0.6
    asp = sosfilt(butter(2, [700 / (VSR / 2), 7000 / (VSR / 2)], btype="band", output="sos"),
                  rng.standard_normal(n)) * (0.35 + 0.65 * g)
    y = voiced + asp * tracks["breath"] * 0.5
    for f in range(5):
        out = np.zeros(n)
        z = np.zeros(2)
        for i in range(0, n, 64):
            r = np.exp(-np.pi * fmt_b[f, i] / VSR)
            b1 = 2 * r * np.cos(2 * np.pi * fmt_f[f, i] / VSR)
            b2 = -r * r
            o, z = lfilter([1 - b1 - b2], [1, -b1, -b2], y[i:i + 64], zi=z)
            out[i:i + 64] = o
        y = out
    return np.diff(y, prepend=0.0), n


def seg(dur, ph, f0, amp, breath=0.08):
    return {"dur": dur, "ph": ph, "f0": f0, "amp": amp, "breath": breath}


def render(segs, rng, n=None, **kw):
    """The formant voice at SR, peak 1, cut/padded to n samples."""
    y, _ = _render_voice(segs, rng, **kw)
    y = fx.resample(y, VSR, SR)
    y = y / (np.max(np.abs(y)) + 1e-12)
    return fx.pad(y, n) if n else y


# ------------------------------------------------------------------ building blocks

def env_pts(points, n, db=False):
    """Breakpoint envelope over n samples at SR: [(t_s, level), ...] (level in dB if db)."""
    t = np.arange(n) / SR
    ts = [p[0] for p in points]
    vs = [p[1] for p in points]
    e = np.interp(t, ts, vs)
    return 10 ** (e / 20) if db else e


def place(dst, x, at, g_db=0.0):
    """Add x into dst at time `at` (s), with gain; clipped at the end of dst."""
    i = fx.n_(at, SR)
    if i >= len(dst):
        return dst
    m = min(len(x), len(dst) - i)
    dst[i:i + m] += x[:m] * 10 ** (g_db / 20)
    return dst


def click(rng, freqs=(1900, 3100, 4400), t60=(0.014, 0.010, 0.007), jitter=0.12):
    """A bony click: a 1-sample tick through a few short, slightly random resonances."""
    fr = [f * (1 + rng.uniform(-jitter, jitter)) for f in freqs]
    tt = [t * rng.uniform(0.8, 1.25) for t in t60]
    ex = np.zeros(fx.n_(max(tt) * 1.3, SR) + 8)
    ex[0] = 1.0
    ex[1] = -0.6
    y = fx.modes(ex, SR, fr, tt, gains=[rng.uniform(0.6, 1.0) for _ in fr])
    return y / (np.max(np.abs(y)) + 1e-12)


def chatter(n, rng, rate=(10, 14), start=0.0, end=None, level=(-6, 0)):
    """Teeth chattering: bony clicks at 10-14 per s (jittered), in [start, end) s."""
    y = np.zeros(n)
    end = end if end is not None else n / SR
    r = rng.uniform(*rate)
    t = start + rng.uniform(0, 1 / r)
    while t < end:
        c = click(rng, freqs=(rng.uniform(1600, 2300), rng.uniform(2800, 3500), rng.uniform(4000, 4800)),
                  t60=(0.012, 0.008, 0.006))
        place(y, c, t, rng.uniform(*level))
        t += (1 / r) * rng.uniform(0.8, 1.2)
    return y


def thump(dur, f0, f1, t60, sr=SR):
    """A pitched-down sine thump (the ground answering), f0 -> f1 Hz."""
    n = fx.n_(dur, sr)
    f = np.geomspace(f0, f1, n)
    y = np.sin(2 * np.pi * np.cumsum(f) / sr) * fx.decay(dur, sr, t60, attack=0.002)
    return y


def gated(x, e):
    """x shaped by envelope e (padded/cut to len(e))."""
    return fx.pad(x, len(e)) * e


def syl_env(plan, n, att=0.012, rel=0.05):
    """A smooth envelope that is 1 over each syllable (onset, length) and 0 between."""
    e = np.zeros(n)
    for on, ln, *_ in plan:
        a = fx.n_(on, SR)
        b = min(n, fx.n_(on + ln, SR))
        k = max(1, fx.n_(att, SR))
        r = max(1, fx.n_(rel, SR))
        seg_ = np.clip(np.arange(max(0, b - a)) / k, 0, 1)
        e[a:b] = np.maximum(e[a:b], seg_)
        if b < n:
            m = min(r, n - b)
            e[b:b + m] = np.maximum(e[b:b + m], np.exp(-np.arange(m) / (r / 4)))
    return e


def era(y):
    """The era's ceiling: band-limit to 0.45 x 22050 = 9.9 kHz with ps2.py's own band-limiter."""
    return fx.era(y, SR, ERA)


def whisper_noise(dur, rng, vowels, rate=(6, 9), f0=60.0):
    """Garbled half-speech: noise through moving vowel formants (the model with no voicing), random
    syllables, no words."""
    segs = []
    t = 0.0
    while t < dur:
        d = 1 / rng.uniform(*rate)
        v = vowels[rng.integers(len(vowels))]
        segs.append(seg(d * 0.35, v, f0, 0.0, rng.uniform(0.6, 1.0)))
        segs.append(seg(d * 0.65, v, f0, 0.0, rng.uniform(0.05, 0.3)))
        t += d
    return render(segs, rng, fx.n_(dur, SR), crack_prob=0.0)


# ------------------------------------------------------------------ the shaping chain

EDGES = [0, 80, 250, 2000, 6000, 24000]


def shares(y, sr=SR):
    S = np.abs(np.fft.rfft(y * np.hanning(len(y)))) ** 2
    f = np.fft.rfftfreq(len(y), 1 / sr)
    tot = S.sum() + 1e-20
    return np.array([100 * S[(f >= EDGES[k]) & (f < EDGES[k + 1])].sum() / tot for k in range(5)])


def _band_curve(f, g, width_oct=0.12):
    lf = np.log2(np.maximum(f, 10.0))
    curve = np.full(len(f), g[0], dtype=float)
    for k in range(1, 5):
        step = 1.0 / (1.0 + np.exp(-(lf - np.log2(EDGES[k])) / width_oct))
        curve += (g[k] - g[k - 1]) * step
    return curve


def fit_bands(y, group, rel, margin=0.35, iters=10, max_db=12.0):
    """zombies.py's band fit, on spec 7's four windows: a smooth zero-phase EQ, flat inside each band
    with soft steps at the edges (above 6 kHz follows the 2-6 kHz gain), at most max_db per band,
    judged on the chain's in-memory preview."""
    win = TABLE[group]["bands"]
    P = fx.n_(0.25, SR)
    n0 = len(y)
    y = np.concatenate([np.zeros(P), y, np.zeros(P)])
    f = np.fft.rfftfreq(len(y), 1 / SR)
    total = np.zeros(4)
    for _ in range(iters):
        p, psr = fx.preview(y[P:P + n0], SR, rel, exact=False)
        sh = shares(p, psr)[:4]
        want = np.array([np.clip(sh[k], lo + margin * (hi - lo), hi - margin * (hi - lo)) for k, (lo, hi) in enumerate(win)])
        if np.all(np.abs(want - sh) < 0.5):
            break
        g = 10 * np.log10((want + 1e-3) / (sh + 1e-3))
        g = np.clip(g, -max_db - total, max_db - total)
        total += g
        y = np.fft.irfft(np.fft.rfft(y) * 10 ** (_band_curve(f, np.append(g, g[3])) / 20), len(y))
    return y[P:P + n0]


def end_db(y):
    k = fx.n_(0.01, SR)
    return 20 * np.log10(np.sqrt(np.mean(y[-k:] ** 2)) / (np.max(np.abs(y)) + 1e-12) + 1e-12)


def runout(y, sec, depth_db=70.0, curve=1.3):
    """A natural release over the last `sec`: a dB-linear fall of depth_db (no cliff at the end)."""
    n = min(len(y), fx.n_(sec, SR))
    y = y.copy()
    y[-n:] *= 10 ** (-depth_db * np.linspace(0, 1, n) ** curve / 20)
    return y


def runout_to(y, sec, end_level=-70.0, curve=1.3):
    """A natural release over the last `sec` that lands the last 10 ms at about end_level dB re peak
    (dB-linear fall; deep enough for the end rule, not so deep that the end turns to digital
    silence and counts as trailing dead air)."""
    n = min(len(y), fx.n_(sec, SR))
    pk = np.max(np.abs(y)) + 1e-12
    best = None
    lo, hi = 0.0, 120.0
    for _ in range(14):
        d = 0.5 * (lo + hi)
        z = y.copy()
        z[-n:] *= 10 ** (-d * np.linspace(0, 1, n) ** curve / 20)
        e = 20 * np.log10(np.sqrt(np.mean(z[-fx.n_(0.01, SR):] ** 2)) / pk + 1e-12)
        if best is None or abs(e - end_level) < abs(best[1] - end_level):
            best = (z, e)
        if e > end_level:
            lo = d
        else:
            hi = d
    return best[0]


def settle(y, rel, cls, L, iters=7, tol=0.15):
    """Set the level on the EXACT mastered preview (Ogg -> ps2.master -> decode): Mmax (class M) or
    integrated loudness (class I) = L. A gain that would lift the render's peak over -0.3 dBFS is
    taken by a limiter instead (reported). Returns (y, report)."""
    best = None
    limited = 0.0
    for _ in range(iters):
        p, psr = fx.preview(y, SR, rel)
        Lm = fx.mmax(p, psr) if cls == "M" else fx.integrated(fx._2d(p), psr)
        miss = Lm - L
        if best is None or abs(miss) < abs(best[1]):
            best = (y, miss, Lm, fx.peak_db(p))
        if abs(miss) <= tol:
            break
        y = fx.gain(y, -miss)
        if fx.peak_db(y) > -0.3:
            gr = fx.peak_db(y) + 0.3
            y = fx.limit(y, SR, -0.3, release_ms=40, lookahead_ms=1.5)
            limited = max(limited, gr)
    y, miss, Lm, pk = best
    return y, {"L": Lm, "miss": miss, "peak": pk, "limit_db": limited}


def shape(y, group, name, exact=None, tail=0.25):
    """Every file's chain: the era ceiling, the band windows, a natural end (exact-length files keep
    their length: a run-out over their last `tail` s; others: fx.finish), then the level."""
    rel = rel_of(name)
    T = TABLE[group]
    y = np.asarray(y, float)
    y = y - np.mean(y)
    y = fx.highpass(y, SR, 30, order=2)
    if exact is not None:
        y = fx.pad(y, fx.n_(exact, SR))
    y = era(y)
    if exact is None:
        # cut it to its natural length first: the band shares weight the file with one Hann window,
        # so they must be fitted on the length that will be written
        y = fx.finish(fx.pad(fx.normalize(y, -1.0), len(y) + fx.n_(0.05, SR)), SR, end_db=-66, fade_ms=10)
    y = fit_bands(y, group, rel)
    y = era(y)
    y = fx.normalize(y, -1.0)
    if exact is not None:
        y = fx.fade_in(y, SR, 1.5)
        y = runout_to(y, tail)
    else:
        y = fx.finish(fx.pad(y, len(y) + fx.n_(0.05, SR)), SR, end_db=-66, fade_ms=10)
    y, rep = settle(y, rel, T["cls"], T["L"])
    for _ in range(3):
        p, psr = fx.preview(y, SR, rel)
        if fx.check_oneshot(p, psr)["end_db"] <= -61:
            break
        y = runout_to(y, tail, -72.0) if exact is not None else \
            fx.finish(runout(fx.pad(y, len(y) + fx.n_(0.02, SR)), 0.15, 30.0, 1.0), SR, end_db=-66, fade_ms=10)
        y, rep = settle(y, rel, T["cls"], T["L"])
    return y, rep


# ------------------------------------------------------------------ the laugh

def laugh_plan(i):
    """(onset s, voiced length s, vowel, f0 Hz, amp) per syllable; falling contour throughout."""
    if i == 0:          # 1.05 s: a quick six-beat cackle
        on = [0.0, 0.155, 0.31, 0.465, 0.625, 0.79]
        ln = [0.085, 0.085, 0.09, 0.09, 0.10, 0.22]
        vw = "HHHaaO"
        f0 = np.linspace(255, 165, 6)
        amp = [0.95, 1.0, 0.95, 0.9, 0.85, 0.8]
    elif i == 1:        # 1.35 s: a hissed intake, then seven high beats
        on = [0.11, 0.255, 0.40, 0.55, 0.705, 0.865, 1.03]
        ln = [0.08, 0.08, 0.085, 0.085, 0.09, 0.095, 0.25]
        vw = "eHHaaaO"
        f0 = np.linspace(250, 150, 7)
        amp = [1.0, 0.95, 0.95, 0.9, 0.9, 0.85, 0.8]
    elif i == 2:        # 1.65 s: nine beats rolling down
        on = [0.0, 0.165, 0.315, 0.455, 0.595, 0.745, 0.905, 1.08, 1.27]
        ln = [0.09, 0.085, 0.08, 0.08, 0.085, 0.09, 0.10, 0.11, 0.30]
        vw = "aOaOaOaOO"
        f0 = np.geomspace(235, 132, 9)
        amp = [1.0, 0.95, 0.95, 0.95, 0.9, 0.9, 0.85, 0.8, 0.75]
    else:               # 1.95 s: the gloat: "hhAAH", eight beats, a long rattling exhale
        on = [0.0, 0.37, 0.51, 0.65, 0.79, 0.94, 1.095, 1.255, 1.43]
        ln = [0.30, 0.08, 0.08, 0.08, 0.085, 0.09, 0.095, 0.10, 0.40]
        vw = "aHHHaaaOO"
        f0 = [175] + list(np.geomspace(250, 140, 7)) + [118]
        amp = [1.0, 0.95, 0.95, 0.9, 0.9, 0.9, 0.85, 0.8, 0.7]
    return [(on[k], ln[k], vw[k], float(f0[k]), amp[k]) for k in range(len(on))]


def laugh_segments(plan, D, fmul=1.0, vmap=None, gloat=False):
    segs = []
    t = 0.0
    for k, (on, ln, v, f0, a) in enumerate(plan):
        v = vmap.get(v, v) if vmap else v
        f0 *= fmul
        if on > t + 1e-4:
            segs.append(seg(on - t, v, f0, 0.0, 0.02))
            t = on
        asp, att, rel = 0.016, 0.016, 0.035
        if gloat and k == 0:        # "hhAAH": a breathy rise into an open, swelling vowel
            segs += [seg(0.05, v, f0 * 0.9, 0.15 * a, 0.9), seg(0.10, v, f0 * 1.15, a, 0.4),
                     seg(ln - 0.05 - 0.10 - 0.06, v, f0 * 1.25, a * 0.9, 0.3), seg(0.06, v, f0, 0.0, 0.15)]
        elif k == len(plan) - 1:    # the last beat runs out on a breath
            body = max(0.03, ln - asp - att - 0.12)
            segs += [seg(asp, v, f0 * 1.02, 0.12 * a, 0.9), seg(att, v, f0 * 1.06, a, 0.35),
                     seg(body, v, f0 * 0.86, a * 0.75, 0.35), seg(0.12, v, f0 * 0.62, 0.0, 0.5)]
        else:
            body = max(0.02, ln - asp - att - rel)
            segs += [seg(asp, v, f0 * 1.02, 0.12 * a, 0.9), seg(att, v, f0 * 1.06, a, 0.35),
                     seg(body, v, f0 * 0.9, a * 0.8, 0.25), seg(rel, v, f0 * 0.78, 0.0, 0.08)]
        t = on + sum(s["dur"] for s in segs[-4:])
    segs.append(seg(max(0.02, D + 0.05 - t), "O", 80.0 * fmul, 0.0, 0.0))
    return segs


def laugh(i, rng):
    name = "lich_laugh_%d" % i
    D = LAUGH_LEN[i]
    n = fx.n_(D, SR)
    plan = laugh_plan(i)
    # the voice: a pressed, period-doubled cackle on a falling contour
    main = render(laugh_segments(plan, D, gloat=(i == 3)), rng, n, crack_prob=0.15, rough_amt=0.5,
                  jitter_amt=0.03, vib_amt=0.01, tp=0.26, tn=0.08)
    # the sub-voice an octave below, dark and hollow
    sub = render(laugh_segments(plan, D, fmul=0.5, vmap={"H": "O", "a": "O", "e": "o", "O": "u"}, gloat=(i == 3)),
                 rng, n, crack_prob=0.0, rough_amt=0.35, jitter_amt=0.04, vib_amt=0.0, tp=0.2, tn=0.07, subharm=0.5)
    # a breathy shadow a little sharp of the main voice (two throats, not quite in tune)
    shadow = render(laugh_segments(plan, D, fmul=1.06, vmap={"H": "i", "a": "e"}, gloat=(i == 3)), rng, n,
                    crack_prob=0.0, rough_amt=0.7, jitter_amt=0.05, vib_amt=0.0)
    se = syl_env([(p[0], p[1]) for p in plan], n, att=0.01, rel=0.06)
    # stilgar's beast laughter, pitched down and gated onto our syllables: the throat's grain
    cut = ["voice/cuts/beast_laughter_cut01", "voice/cuts/beast_laughter_cut02",
           "voice/cuts/beast_laughter_cut03", "voice/cuts/beast_laughter_cut01"][i]
    pr = [0.82, 0.78, 0.86, 0.74][i]
    bl = src(cut, name, "throat grain: pitched to %.2fx, band-passed 150-2500 Hz, gated onto the synthetic "
                        "laugh's own syllables (its rhythm and contour are not used)" % pr)
    bl = fx.pitch(bl, pr)
    o = [0.1, 0.4, 0.05, 0.6][i]
    bl = bl[fx.n_(o, SR):]
    bl = fx.bandpass(bl, SR, 150, 2500, order=2)
    bl = gated(bl / (np.max(np.abs(bl)) + 1e-12), se)
    # the throat: inhuman voicing
    # the breath going out after the last beat, to the end of the file (a rattling exhale)
    lo_, ll_ = plan[-1][0], plan[-1][1]
    t_ex = lo_ + 0.5 * ll_
    exh = render([seg(t_ex, "O", 70, 0.0, 0.0), seg(0.06, "O", 70, 0.0, 0.7), seg(D + 0.05 - t_ex - 0.06, "u", 60, 0.0, 0.08)],
                 rng, n, crack_prob=0.0)
    v = main + (0.9 if i == 1 else 0.55) * sub + 0.28 * shadow + 0.35 * bl + 0.18 * exh
    v = v + 0.45 * fx.comb(v, SR, rng.uniform(2.6, 3.4), 0.38)           # the hollow skull
    t = np.arange(n) / SR
    v = v * (1 - 0.32 * (0.5 + 0.5 * np.sin(2 * np.pi * rng.uniform(34, 42) * t)))   # a rattling throat
    v = fx.highpass(v, SR, 70, order=2)
    v = fx.peak(v, SR, 180, 3.0, q=0.8)
    v = fx.peak(v, SR, 2400, 3.0, q=0.9)
    v = fx.saturate(v / (np.max(np.abs(v)) + 1e-12), 9.0, "asym")
    v = fx.highpass(v, SR, 60, order=2)
    # the rasp: the voice's own overdriven harmonics at 1.4-6 kHz
    r = fx.bandpass(v, SR, 200, 1200, order=2)
    r = fx.bandpass(fx.saturate(r, 18.0, "asym"), SR, 1400, 6000, order=2)
    r = fx.peak(fx.peak(r, SR, 1500, 4.0, q=1.2), SR, 2900, 5.0, q=1.4)
    v = v / (np.max(np.abs(v)) + 1e-12) + 0.22 * r / (np.max(np.abs(r)) + 1e-12)
    # teeth chattering through it, 10-14 per s, louder in the gaps
    ch = chatter(n, rng, start=plan[0][0], end=D - 0.12, level=(-4, 0))
    ch *= 0.55 + 0.45 * (1 - se)
    y = v / (np.max(np.abs(v)) + 1e-12) + 0.16 * ch
    if i == 1:          # the hissed intake before the cackle
        h = fx.formants(fx.bandpass(fx.noise(0.11, SR, "pink", rng), SR, 900, 6000), SR,
                        [(1900, 400, 6), (3100, 500, 6)])
        h = h * np.sin(np.pi * np.clip(np.arange(len(h)) / len(h), 0, 1)) ** 0.6
        y = place(y, 0.35 * h / (np.max(np.abs(h)) + 1e-12), 0.0)
    y = fx.compress(y, SR, threshold_db=-16, ratio=3.0, attack_ms=3, release_ms=60, knee_db=6)
    tail = {0: 0.2, 1: 0.24, 2: 0.3, 3: 0.4}[i]
    return shape(y, "laugh", name, exact=D, tail=tail)


# ------------------------------------------------------------------ the summon

def summon(i, rng):
    name = "lich_summon_%d" % i
    D = 2.0
    n = fx.n_(D, SR)
    t = np.arange(n) / SR
    vow = [["o", "a", "e", "a", "o"], ["o", "e", "a", "o", "a"]][i]
    clus = [[82.4, 87.3, 116.5], [77.8, 82.4, 110.0]][i]
    # three voices; on each accent: a dip, a consonant, a swell peaking ON the pump peak
    voices = []
    for k, f0 in enumerate(clus):
        segs = [seg(0.05, vow[0], f0 * 0.97, 0.35, 0.3)]
        tc = 0.05
        for a, pk in enumerate(PUMP_PEAKS):
            dip = pk - 0.075
            segs.append(seg(dip - tc, vow[a], f0, 0.32, 0.1))
            segs.append(seg(0.02, vow[a + 1], f0 * 1.01, 0.3, 0.8))          # the consonant: a breathy catch
            segs.append(seg(0.055, vow[a + 1], f0 * 1.05, 1.0, 0.25))        # the accent lands on the peak
            tc = pk
            if a < 3:
                segs.append(seg(0.12, vow[a + 1], f0 * 1.02, 0.7, 0.15))
                tc = pk + 0.12
        segs.append(seg(0.08, vow[4], f0 * 0.98, 0.45, 0.2))
        segs.append(seg(0.14, vow[4], f0 * 0.9, 0.0, 0.05))
        segs.append(seg(D + 0.05 - (tc + 0.22), vow[4], f0 * 0.85, 0.0, 0.0))
        v = render(segs, rng, n, crack_prob=0.0, rough_amt=0.45, jitter_amt=0.03, vib_amt=0.012, vib_rate=4.5,
                   tp=0.24, tn=0.08, subharm=0.4 if k == 0 else 0.0)
        voices.append(v)
    ch = voices[0] + 0.85 * voices[1] + 0.7 * voices[2]
    ch = ch + 0.4 * fx.comb(ch, SR, 4.1 + i * 0.5, 0.35)
    ch = fx.saturate(ch / (np.max(np.abs(ch)) + 1e-12), 7.0, "tanh")
    ch = fx.peak(fx.highpass(ch, SR, 60, order=2), SR, 1100, 3.0, q=0.9)
    # level the chant (its vowels differ by up to 8 dB), so the accents and the build are set by `pulse` and `build`
    lev = fx.lowpass(fx.rms_env(ch, SR, 60), SR, 3, zero_phase=True)
    ch = ch / np.maximum(lev, 0.05 * np.max(lev))
    # accent consonants: a short breathy "kh" just before each peak
    acc = np.zeros(n)
    for pk in PUMP_PEAKS:
        h = fx.bandpass(fx.noise(0.05, SR, "pink", rng), SR, 1200, 4500) * fx.decay(0.05, SR, 0.05, attack=0.004)
        place(acc, h / (np.max(np.abs(h)) + 1e-12), pk - 0.03)
    # the rumble under it, swelling
    rb = fx.lowpass(fx.noise(D, SR, "brown", rng), SR, 160, order=2)
    rb = fx.highpass(rb, SR, 45, order=2)
    crush = src("rock/kleemann_crushing_plant_koskela_depot", name,
                "ground rumble: grinding rock, pitched to 0.6x, low-passed at 500 Hz, its level flattened", start=20.0 + 9 * i, end=25.0 + 9 * i)
    crush = fx.pad(fx.lowpass(fx.pitch(crush, 0.6), SR, 500, order=2), n)
    crush = crush / (fx.lowpass(fx.rms_env(crush, SR, 50), SR, 4, zero_phase=True) + 1e-4 * np.max(np.abs(crush)))
    rb = rb / (np.max(np.abs(rb)) + 1e-12) + 0.5 * crush / (np.max(np.abs(crush)) + 1e-12)
    # the ground answering each accent
    for a, pk in enumerate(PUMP_PEAKS):
        place(rb, thump(0.35, 120, 60, 0.3), pk - 0.01, -6 + 2 * a)
    # cracks from 0.8 s: stone and frozen earth splitting, denser later; big ones where the dead rise
    cr_ = np.zeros(n)
    sp = src("wood/breaking_spaghetti", name, "ground cracks: snaps pitched to 0.45-0.6x (stone splitting)")
    rk = src("rock/dropping_rocks_on_ground_gs", name, "grit and stone settling, pitched to 0.7-0.8x")
    snaps = [loudest(sp[s:s + fx.n_(0.6, SR)], 0.05) + s for s in range(0, len(sp) - fx.n_(0.7, SR), fx.n_(0.35, SR))]
    small = [u for u in rng.uniform(0.8, 1.9, 40) if min(abs(u - pk) for pk in PUMP_PEAKS) > 0.13][:7]
    times = sorted(small + [0.825, 1.275, 1.725])
    for k, tt in enumerate(times):
        s0 = snaps[(k * 3 + i * 5) % len(snaps)]
        c = sp[max(0, s0 - fx.n_(0.005, SR)):s0 + fx.n_(0.25, SR)]
        c = fx.fade_in(fx.pitch(c, rng.uniform(0.45, 0.6)), SR, 1)
        c = fx.highpass(c, SR, 120)
        big = min(abs(tt - r) for r in (0.825, 1.275, 1.725)) < 0.02
        place(cr_, c, tt, (0 if big else -9) + 4 * (tt - 0.8))
    g = fx.pitch(rk[fx.n_(1.0 + i, SR):fx.n_(2.4 + i, SR)], 0.75)
    g = fx.bandpass(g, SR, 200, 5000)
    place(cr_, g / (np.max(np.abs(g)) + 1e-12) * env_pts([(0, 0), (0.3, 0.6), (1.1, 0.35), (1.3, 0.0)], len(g)), 0.85, -8)
    # the release on the last peak: fire whoomp, thump, crack
    pf = src("fire/pressurized_fire", name, "release whoomp: pitched to 0.7x, high-passed at 110 Hz")
    w = fx.highpass(fx.pitch(pf, 0.7), SR, 110, order=2)
    w = w[loudest(w, 0.03):]
    w = fx.fade_in(w, SR, 2) * fx.decay(len(w) / SR, SR, 0.22, attack=0.002)
    rel_ = np.zeros(n)
    place(rel_, w / (np.max(np.abs(w)) + 1e-12), 1.725)
    place(rel_, thump(0.27, 140, 55, 0.2), 1.728, -2)
    # the build: +9 dB from 0 to 1.5 s, the chant falls away after the last peak
    build = env_pts([(0, -9.0), (1.5, 0.0), (D, 0.0)], n, db=True)
    chant_env = env_pts([(0, 1.0), (1.76, 1.0), (1.98, 0.0), (D, 0.0)], n)
    # the accents: the chant swells to each pump peak and sinks back (dB pulses, peak exactly on PUMP_PEAKS)
    pts = [(0.0, -9.0)]
    for pk in PUMP_PEAKS:
        pts += [(pk - 0.09, -9.0), (pk, 0.0), (pk + 0.12, -5.0), (pk + 0.3, -9.0)]
    pulse = env_pts(sorted(pts) + [(D, -9.0)], n, db=True)
    y = (ch / (np.max(np.abs(ch)) + 1e-12) * chant_env * pulse + 0.35 * acc) * build
    y = y + 0.22 * build * rb / (np.max(np.abs(rb)) + 1e-12) * env_pts([(0, 0.6), (1.5, 1.0), (1.75, 1.0), (D, 0.0)], n)
    y = y + 0.8 * cr_ / (np.max(np.abs(cr_)) + 1e-12)
    y = y + 0.9 * rel_ / (np.max(np.abs(rel_)) + 1e-12)
    DEBUG.update(chant=ch / (np.max(np.abs(ch)) + 1e-12) * chant_env * pulse * build, acc=0.35 * acc * build,
                 rumble=0.22 * build * rb / (np.max(np.abs(rb)) + 1e-12), cracks=0.8 * cr_ / (np.max(np.abs(cr_)) + 1e-12),
                 release=0.9 * rel_ / (np.max(np.abs(rel_)) + 1e-12), mix=y.copy())
    y = fx.compress(y, SR, threshold_db=-12, ratio=2.0, attack_ms=8, release_ms=80, knee_db=6)
    y = runout(y, 0.22, 60.0, 1.5)
    return shape(y, "summon", name, exact=D, tail=0.22)


# ------------------------------------------------------------------ a lesser rising

def rise(i, rng):
    name = "lich_rise_%d" % i
    D = [1.1, 1.25, 1.05, 1.3][i]
    n = fx.n_(D, SR)
    sp = src("wood/breaking_spaghetti", name, "the crack: snaps pitched to 0.5-0.65x (frozen earth breaking)")
    rk = src("rock/dropping_rocks_on_ground_gs", name, "falling grit and stones, pitched to 0.8-0.95x")
    pf = src("fire/pressurized_fire", name, "the green-fire fwoomp: pitched to 0.8-1.0x, high-passed at 150 Hz")
    y = np.zeros(n)
    # the crack + thump
    s0 = loudest(sp[fx.n_(0.3 + 0.9 * i, SR):], 0.04) + fx.n_(0.3 + 0.9 * i, SR)
    c = sp[max(0, s0 - fx.n_(0.003, SR)):s0 + fx.n_(0.3, SR)]
    c = fx.highpass(fx.fade_in(fx.pitch(c, [0.55, 0.6, 0.5, 0.65][i]), SR, 1), SR, 240, order=2)
    place(y, c / (np.max(np.abs(c)) + 1e-12), 0.0, -6)
    s1 = loudest(sp[fx.n_(2.0 + 0.4 * i, SR):], 0.04) + fx.n_(2.0 + 0.4 * i, SR)
    c2 = fx.highpass(fx.pitch(sp[s1:s1 + fx.n_(0.25, SR)], 0.7), SR, 240, order=2)
    place(y, c2 / (np.max(np.abs(c2)) + 1e-12), 0.045 + 0.02 * i, -10)
    place(y, thump(0.25, 180, 95, 0.16), 0.0, -12)
    # the fwoomp: the fire column bursting up
    w = fx.highpass(fx.pitch(pf, [0.9, 0.82, 1.0, 0.86][i]), SR, 260, order=4)
    w = w[loudest(w, 0.05):]
    w = fx.fade_in(w, SR, 15) * fx.decay(len(w) / SR, SR, 0.55, attack=0.03)
    nz = fx.noise(0.7, SR, "pink", rng)
    k = fx.n_(0.7, SR)
    fc = np.interp(np.arange(k) / SR, [0, 0.12, 0.7], [250, 1800, 700])
    sw = fx.sweep(nz, SR, fc, q=1.1, mode="bp") * env_pts([(0, 0.0), (0.09, 1.0), (0.3, 0.55), (0.7, 0.0)], k) ** 1.4
    place(y, w / (np.max(np.abs(w)) + 1e-12), 0.02, 0)
    place(y, sw / (np.max(np.abs(sw)) + 1e-12), 0.03, 0)
    # grit falling back
    g0 = fx.n_(0.5 + 1.3 * i, SR)
    g = fx.pitch(rk[g0:g0 + fx.n_(0.8, SR)], rng.uniform(0.8, 0.95))
    g = fx.bandpass(g, SR, 250, 6000)
    g = g * np.exp(-np.arange(len(g)) / (0.35 * SR))
    place(y, g / (np.max(np.abs(g)) + 1e-12), 0.12, -7)
    # the first dry gasp: an in-drawn, rasping breath with a scrap of voice
    gt = [0.56, 0.7, 0.58, 0.72][i]
    gd = [0.32, 0.36, 0.3, 0.38][i]
    vv = ["a", "o", "e", "a"][i]
    gv = render([seg(0.03, vv, 120, 0.0, 0.9), seg(gd * 0.4, vv, 135, 0.1, 1.0), seg(gd * 0.45, vv, 150, 0.06, 0.9),
                 seg(gd * 0.15, vv, 140, 0.0, 0.2)], rng, None, crack_prob=0.0, rough_amt=0.8, jitter_amt=0.08)
    gv = gv * np.sin(np.pi * np.clip(np.arange(len(gv)) / len(gv), 0, 1)) ** 0.7
    place(y, fx.highpass(gv, SR, 300), gt, -10)
    y = fx.compress(y / (np.max(np.abs(y)) + 1e-12), SR, threshold_db=-16, ratio=2.5, attack_ms=4, release_ms=70)
    y = runout(y, 0.2, 60, 1.4)
    return shape(y, "rise", name)


# ------------------------------------------------------------------ the aura grain

def crackle(i, rng):
    name = "lich_crackle_%d" % i
    D = 1.6
    n = fx.n_(D, SR)
    bf = src("fire/wws_bonfireburning", name, "fire roar and crackle: a 1.6 s stretch pitched to 1.06-1.12x",
             start=4.0 + 11.0 * i, end=6.2 + 11.0 * i)
    b = fx.pad(fx.pitch(bf, [1.08, 1.06, 1.12, 1.1][i]), n)
    b = fx.highpass(b, SR, 120, order=2)
    # extra crackles: dry grass pops band-passed into the mid band
    dg = src("fire/dry_grass_burning_in_open_fireplace", name, "fast crackle: pops band-passed 900-6000 Hz",
             start=3.0 + 4.5 * i, end=5.0 + 4.5 * i)
    dg = fx.bandpass(fx.pad(dg, n), SR, 900, 6000, order=2)
    sc = fx.crackle(D, SR, rng.uniform(7, 10), rng, width_ms=(0.3, 1.5), level_db=(-18, 0))
    sc = fx.bandpass(sc, SR, 1200, 5500)
    y = b / (np.max(np.abs(b)) + 1e-12) + 0.35 * dg / (np.max(np.abs(dg)) + 1e-12) + 0.3 * sc / (np.max(np.abs(sc)) + 1e-12)
    # the fire is wrong: a faint hollow, slowly drifting resonance on the roar
    t = np.arange(n) / SR
    y = y + 0.25 * fx.comb(fx.lowpass(y, SR, 2500), SR, [2.2, 2.6, 3.0, 2.4][i], 0.45)
    y = y * (1 + 0.12 * np.sin(2 * np.pi * rng.uniform(1.5, 2.5) * t + rng.uniform(0, 6)))
    # 60 ms swell in, dying out over the last 300 ms
    y = fx.fade_in(y, SR, 60)
    y = runout(y, 0.3, 66, 1.2)
    return shape(y, "crackle", name, exact=D, tail=0.3)


# ------------------------------------------------------------------ the dodge

def whoosh(i, rng):
    name = "lich_whoosh_%d" % i
    D = [0.48, 0.42, 0.55][i]
    n = fx.n_(D, SR)
    y = np.zeros(n)
    # the linen snap: a fluttering burst of cloth
    sn = fx.bandpass(fx.noise(0.09, SR, "white", rng), SR, 700, 4000, order=2)
    tt = np.arange(len(sn)) / SR
    sn = sn * np.exp(-tt / 0.025) * (0.55 + 0.45 * np.sign(np.sin(2 * np.pi * rng.uniform(40, 60) * tt)))
    sn = fx.fade_in(sn, SR, 0.5)
    place(y, sn / (np.max(np.abs(sn)) + 1e-12), 0.0)
    sw = src("foley/swipe_gs", name, "cloth swish: pitched to 0.55-0.65x, band-passed 300-5000 Hz")
    s = fx.bandpass(fx.pitch(sw, [0.6, 0.55, 0.65][i]), SR, 300, 5000)
    s = s[loudest(s, 0.15):]
    place(y, fx.fade_in(s / (np.max(np.abs(s)) + 1e-12), SR, 5), 0.01, -6)
    # the fire whoosh: a swept band of roar
    nz = fx.noise(D, SR, "pink", rng)
    pk = [0.12, 0.1, 0.15][i]
    fc = np.interp(np.arange(n) / SR, [0, pk, D], [350, [1700, 2100, 1500][i], 500])
    w = fx.sweep(nz, SR, fc, q=1.1, mode="bp") * env_pts([(0, 0.05), (pk, 1.0), (D, 0.0)], n) ** 1.3
    pf = src("fire/pressurized_fire", name, "fire body of the whoosh: pitched to 1.3-1.5x, high-passed at 160 Hz")
    f = fx.highpass(fx.pitch(pf, [1.4, 1.3, 1.5][i]), SR, 160, order=2)
    f = f[loudest(f, 0.1):]
    f = fx.pad(f, n) * env_pts([(0, 0.0), (pk * 0.8, 1.0), (D, 0.0)], n) ** 1.5
    y = y + 0.8 * w / (np.max(np.abs(w)) + 1e-12) + 0.7 * f / (np.max(np.abs(f)) + 1e-12)
    y = runout(y, 0.15, 60, 1.3)
    return shape(y, "whoosh", name)


# ------------------------------------------------------------------ hurt

def hurt(i, rng):
    name = "lich_hurt_%d" % i
    D = [0.5, 0.42, 0.58, 0.46][i]
    n = fx.n_(D, SR)
    vv = ["a", "e", "H", "o"][i]
    f0 = [108, 130, 104, 140][i]
    # a hissing rasp: a breathy, period-doubled throat
    hv = render([seg(0.008, vv, f0 * 1.1, 0.6, 1.0), seg(0.06, vv, f0 * 1.15, 0.85, 1.0),
                 seg(D * 0.45, vv, f0 * 0.9, 0.5, 1.0), seg(D * 0.4, vv, f0 * 0.7, 0.0, 0.6),
                 seg(0.05, vv, f0 * 0.6, 0.0, 0.0)], rng, n, crack_prob=0.2, rough_amt=0.9, jitter_amt=0.09)
    hv = fx.saturate(hv, 10.0, "asym")
    al = src("voice/alligatorhiss", name, "hiss layer: a stretch band-passed 700-6000 Hz", start=1.0 + 2.2 * i, end=1.0 + 2.2 * i + 0.8)
    al = fx.bandpass(al, SR, 700, 6000)
    al = fx.pad(al[loudest(al, 0.2):], n) * env_pts([(0, 0.0), (0.01, 1.0), (D * 0.5, 0.5), (D, 0.0)], n)
    y = hv + 0.45 * al / (np.max(np.abs(al)) + 1e-12)
    if i % 2:
        dw = src("voice/dragon_wheeze", name, "wheeze under the hiss: pitched to 0.8x")
        dw = fx.pitch(dw, 0.8)
        dw = dw[loudest(dw, 0.2):]
        place(y, fx.fade_in(dw / (np.max(np.abs(dw)) + 1e-12), SR, 3), 0.0, -6)
    # the bone rattle: dry clicks in a quick shake, and a pill-bottle rattle pitched down
    ra = np.zeros(n)
    t = rng.uniform(0.0, 0.02)
    for _ in range(rng.integers(5, 9)):
        place(ra, click(rng, freqs=(rng.uniform(900, 1500), rng.uniform(2000, 2800), rng.uniform(3300, 4300)),
                        t60=(0.03, 0.018, 0.01)), t, rng.uniform(-8, 0))
        t += rng.uniform(0.018, 0.04)
    pb = src("foley/pill_bottle_shake_once_gs", name, "bone rattle: pitched to 0.55-0.7x")
    pb = fx.pitch(pb, [0.6, 0.7, 0.55, 0.65][i])
    pb = pb[loudest(pb, 0.12):]
    place(ra, 0.6 * pb / (np.max(np.abs(pb)) + 1e-12), 0.01)
    y = y / (np.max(np.abs(y)) + 1e-12) + 0.45 * ra / (np.max(np.abs(ra)) + 1e-12)
    y = fx.compress(y, SR, threshold_db=-14, ratio=3, attack_ms=2, release_ms=50)
    y = runout(y, 0.15, 60, 1.3)
    return shape(y, "hurt", name)


# ------------------------------------------------------------------ death

def death(i, rng):
    name = "lich_death_%d" % i
    D = 3.0
    n = fx.n_(D, SR)
    t = np.arange(n) / SR
    # the wail: two voices together, splitting at 0.45 s: A sinks, B keens up and frays
    A = [seg(0.03, "a", 280, 0.3, 0.4), seg(0.09, "a", 360, 1.0, 0.25), seg(0.33, "a", 345, 1.0, 0.25),
         seg(0.35, "o", 290, 0.95, 0.3), seg(0.6, "o", 190, 0.8, 0.45), seg(0.6, "u", 115, 0.45, 0.7),
         seg(0.5, "u", 85, 0.0, 0.5), seg(0.55, "u", 80, 0.0, 0.0)]
    B = [seg(0.03, "a", 285, 0.25, 0.4), seg(0.09, "a", 365, 0.9, 0.25), seg(0.33, "e", 355, 0.9, 0.25),
         seg(0.4, "i", 470, 0.75, 0.4), seg(0.45, "i", 520, 0.35, 0.8), seg(0.3, "i", 500, 0.0, 0.4),
         seg(1.5, "i", 480, 0.0, 0.0)]
    a = render(A, rng, n, crack_prob=0.2, rough_amt=0.45, jitter_amt=0.03, vib_amt=0.04, vib_rate=7.0, tp=0.26, tn=0.08)
    b = render(B, rng, n, crack_prob=0.2, rough_amt=0.55, jitter_amt=0.04, vib_amt=0.05, vib_rate=8.5)
    sub = render([dict(s, f0=s["f0"] * 0.5, ph={"a": "O", "o": "u"}.get(s["ph"], s["ph"])) for s in A], rng, n,
                 crack_prob=0.0, rough_amt=0.4, jitter_amt=0.05, vib_amt=0.0, tp=0.2, tn=0.07, subharm=0.5)
    w = a + 0.6 * b + 0.85 * sub
    w = w + 0.4 * fx.comb(w, SR, 3.0, 0.4)
    w = w * (1 - 0.3 * (0.5 + 0.5 * np.sin(2 * np.pi * np.interp(t, [0, 2.0], [30, 12]) * t)) * np.clip((t - 0.9) / 0.5, 0, 1))
    w = fx.saturate(w / (np.max(np.abs(w)) + 1e-12), 9.0, "asym")
    w = fx.peak(fx.highpass(w, SR, 70, order=2), SR, 2500, 3.0, q=0.9)
    # the whisper it crumbles into
    wh = whisper_noise(1.75, rng, ["a", "e", "o", "u", "i", "n"])
    wh = fx.highpass(wh, SR, 300) * env_pts([(0, 0), (0.35, 1.0), (1.0, 0.7), (1.75, 0.0)], len(wh)) ** 1.2
    wv = np.zeros(n)
    place(wv, wh / (np.max(np.abs(wh)) + 1e-12), 1.2)
    # the aura sucked in (0.55-0.8 s) and blown out at 0.8 s
    pf = src("fire/pressurized_fire", name, "the blow-out: reversed (the suck-in) and forward pitched to 0.65x")
    p = fx.highpass(fx.pitch(pf, 0.65), SR, 90, order=2)
    ip = loudest(p, 0.02)
    suck = fx.pad(p[ip:ip + fx.n_(0.25, SR)][::-1], fx.n_(0.25, SR)) * np.linspace(0, 1, fx.n_(0.25, SR)) ** 2
    blow = p[ip:] * fx.decay(len(p[ip:]) / SR, SR, 1.0, attack=0.002)
    fx_ = np.zeros(n)
    place(fx_, suck / (np.max(np.abs(suck)) + 1e-12), 0.55, -6)
    place(fx_, blow / (np.max(np.abs(blow)) + 1e-12), 0.8)
    nz = fx.noise(0.9, SR, "pink", rng)
    sw = fx.sweep(nz, SR, np.geomspace(4500, 250, len(nz)), q=0.9, mode="lp") * fx.decay(0.9, SR, 0.8, attack=0.002)
    place(fx_, sw / (np.max(np.abs(sw)) + 1e-12), 0.8, -3)
    place(fx_, thump(0.5, 110, 45, 0.45), 0.8, -2)
    bf = src("fire/wws_bonfireburning", name, "ember shower after the blow-out (1.0 s), high-passed at 300 Hz", start=30.0, end=31.2)
    bfx = fx.highpass(bf, SR, 300) * fx.decay(len(bf) / SR, SR, 0.9, attack=0.01)
    place(fx_, bfx / (np.max(np.abs(bfx)) + 1e-12), 0.83, -9)
    # the wail is pinched off as the aura is sucked in (0.62-0.8 s), then returns under the blow-out
    wenv = env_pts([(0, -2.0), (0.6, -2.0), (0.76, -12.0), (0.86, -6.0), (1.3, -5.0), (2.0, -12.0), (D, -30.0)], n, db=True)
    y = 0.8 * w / (np.max(np.abs(w)) + 1e-12) * wenv + 1.0 * fx_ / (np.max(np.abs(fx_)) + 1e-12) + 0.45 * wv
    y = fx.compress(y, SR, threshold_db=-10, ratio=2.0, attack_ms=10, release_ms=120, knee_db=6)
    y = runout(y, 0.5, 60, 1.4)
    return shape(y, "death", name)


# ------------------------------------------------------------------ bones landing

def bones(i, rng):
    name = "lich_bones_%d" % i
    D = [0.95, 0.85, 1.1][i]
    n = fx.n_(D, SR)
    y = np.zeros(n)
    lg = src("wood/hollow_log_knocking_gs", name, "skull and long-bone knocks: single knocks pitched to 1.25-1.9x")
    # the knocks in the recording
    e = fx.rms_env(lg, SR, 5)
    thr = np.max(e) * 0.25
    ks = []
    j = 0
    while j < len(e):
        if e[j] > thr:
            ks.append(j)
            j += fx.n_(0.3, SR)
        else:
            j += 1
    def knock(k, pr, dur=0.18):
        s = max(0, ks[k % len(ks)] - fx.n_(0.003, SR))
        x = fx.pitch(lg[s:s + fx.n_(dur * pr, SR)], pr)
        x = fx.fade_in(x, SR, 0.5) * fx.decay(len(x) / SR, SR, dur * 0.8, attack=0.0005)
        return x / (np.max(np.abs(x)) + 1e-12)
    # the skull lands and bounces
    t = 0.0
    gap = [0.17, 0.15, 0.19][i]
    lvl = 0.0
    for b in range(5):
        place(y, knock(i + b, 1.25 + 0.05 * b), t, lvl)
        place(y, click(rng, freqs=(rng.uniform(700, 900), rng.uniform(1600, 1900), rng.uniform(2700, 3100)),
                       t60=(0.05, 0.03, 0.02)), t, lvl - 6)
        t += gap
        gap *= 0.62
        lvl -= 4.5
    # ribs and arm bones clattering down around it
    for _ in range([16, 14, 18][i]):
        tt = rng.uniform(0.03, D * 0.6)
        if rng.uniform() < 0.5:
            place(y, knock(int(rng.integers(0, 50)), rng.uniform(1.6, 1.9), 0.1), tt, rng.uniform(-12, -4))
        else:
            place(y, click(rng, freqs=(rng.uniform(1100, 1600), rng.uniform(2300, 3000), rng.uniform(3500, 4500)),
                           t60=(0.04, 0.025, 0.015)), tt, rng.uniform(-12, -3))
    # a little grit and earth
    pb = src("rock/small_pebbles_on_concrete", name, "grit under the bones: pebbles high-passed at 400 Hz")
    pb = fx.highpass(pb, SR, 400, order=4)
    pb = pb[loudest(pb, 0.4):]
    place(y, fx.fade_in(pb / (np.max(np.abs(pb)) + 1e-12), SR, 3) * 1.0, 0.04, -12)
    y = fx.highpass(y, SR, 140, order=4)
    y = fx.compress(y / (np.max(np.abs(y)) + 1e-12), SR, threshold_db=-26, ratio=4.0, attack_ms=0.5, release_ms=40)
    y = fx.saturate(y / (np.max(np.abs(y)) + 1e-12), 5.0, "tanh")
    y = runout(y, 0.2, 60, 1.3)
    return shape(y, "bones", name)


# ------------------------------------------------------------------ enter

def enter(i, rng):
    name = "lich_enter_%d" % i
    D = 2.0
    n = fx.n_(D, SR)
    t = np.arange(n) / SR
    bf = src("fire/wws_bonfireburning", name, "the pillar's roar: 2.1 s pitched to 0.85x", start=15.0, end=17.6)
    fu = src("fire/wws_tappingofablastfurnace", name, "roaring flame under the pillar (2.4 s)", start=40.0, end=42.6)
    roar = fx.pad(fx.pitch(bf, 0.85), n) / 1.0 + 0.8 * fx.pad(fu, n)
    roar = fx.highpass(roar, SR, 90, order=2)
    # the pillar roaring up: a swelling, rising band
    nz = fx.noise(D, SR, "pink", rng)
    fc = np.interp(t, [0, 0.9, 1.5, D], [180, 2400, 1300, 600])
    sw = fx.sweep(nz, SR, fc, q=0.9, mode="bp")
    sw = sw / (np.max(np.abs(sw)) + 1e-12)
    roar = roar / (np.max(np.abs(roar)) + 1e-12) + 0.6 * sw
    roar *= env_pts([(0, -26), (0.4, -12), (1.05, 0), (1.55, -2), (D, -14)], n, db=True)
    # a low chant under it
    ch = []
    for f0 in (62.0, 65.7):
        ch.append(render([seg(0.3, "u", f0, 0.0, 0.05), seg(0.4, "u", f0, 0.6, 0.1), seg(0.5, "O", f0 * 1.03, 1.0, 0.15),
                          seg(0.45, "o", f0, 0.8, 0.15), seg(0.3, "u", f0 * 0.95, 0.0, 0.05), seg(0.1, "u", f0, 0.0, 0.0)],
                         rng, n, crack_prob=0.0, rough_amt=0.45, jitter_amt=0.03, vib_amt=0.01, vib_rate=4.0, subharm=0.3))
    c = ch[0] + 0.9 * ch[1]
    c = fx.peak(fx.highpass(fx.saturate(c / (np.max(np.abs(c)) + 1e-12), 6.0), SR, 55), SR, 900, 4.0, q=0.9)
    # the eye fires catching at the end: two quick bright fwips
    pf = src("fire/pressurized_fire", name, "the eye fires igniting: two fwips pitched to 1.8x and 2.0x, high-passed at 400 Hz")
    ig = np.zeros(n)
    for k, (tt, pr) in enumerate([(1.58, 1.8), (1.66, 2.0)]):
        f = fx.highpass(fx.pitch(pf, pr), SR, 400, order=2)
        f = f[loudest(f, 0.03):][:fx.n_(0.3, SR)]
        f = fx.fade_in(f, SR, 2) * fx.decay(len(f) / SR, SR, 0.22, attack=0.002)
        place(ig, f / (np.max(np.abs(f)) + 1e-12), tt, -2 * k)
    y = roar / (np.max(np.abs(roar)) + 1e-12) + 0.32 * c / (np.max(np.abs(c)) + 1e-12) + 0.5 * ig / (np.max(np.abs(ig)) + 1e-12)
    y = fx.compress(y, SR, threshold_db=-14, ratio=2.5, attack_ms=10, release_ms=120)
    y = runout(y, 0.3, 60, 1.4)
    return shape(y, "enter", name, exact=D, tail=0.3)


# ------------------------------------------------------------------ unbind

def unbind(i, rng):
    name = "lich_unbind_%d" % i
    D = [0.6, 0.5, 0.72][i]
    n = fx.n_(D, SR)
    y = np.zeros(n)
    # the puff: the fire in its eyes and mouth blown out
    nz = fx.noise(0.35, SR, "pink", rng)
    pu = fx.sweep(nz, SR, np.geomspace(3500, 400, len(nz)), q=1.0, mode="bp") * fx.decay(0.35, SR, 0.3, attack=0.004)
    place(y, pu / (np.max(np.abs(pu)) + 1e-12), 0.0)
    # the fizzle: a hot sizzle dying
    st = src("fire/water_vaporizing_on_hot_stones", name, "the fizzle: a sizzle stretch band-passed 1-6 kHz",
             start=2.0 + 3.0 * i, end=3.0 + 3.0 * i)
    st = fx.bandpass(st, SR, 1000, 6000) * np.exp(-np.arange(len(st)) / (0.18 * SR))
    place(y, fx.fade_in(st / (np.max(np.abs(st)) + 1e-12), SR, 4), 0.01, -4)
    sc = fx.bandpass(fx.crackle(D * 0.6, SR, 14, rng, width_ms=(0.2, 1.0)), SR, 1500, 6000)
    sc = sc * np.exp(-np.arange(len(sc)) / (0.12 * SR))
    place(y, sc / (np.max(np.abs(sc)) + 1e-12), 0.02, -8)
    # the sigh: the borrowed breath going out of it
    vv = ["a", "o", "e"][i]
    body = fx.bandpass(fx.noise(0.3, SR, "brown", rng), SR, 110, 450) * fx.decay(0.3, SR, 0.25, attack=0.006)
    place(y, body / (np.max(np.abs(body)) + 1e-12), 0.0, -2)
    sg = render([seg(0.04, vv, 105, 0.45, 1.0), seg(D * 0.35, vv, 95, 0.35, 0.8), seg(D * 0.35, "u", 80, 0.0, 0.4),
                 seg(0.05, "u", 75, 0.0, 0.0)], rng, None, crack_prob=0.0, rough_amt=0.8, jitter_amt=0.06)
    place(y, sg, 0.04, -3)
    y = runout(y, 0.18, 60, 1.3)
    return shape(y, "unbind", name)


BUILDERS = {"laugh": laugh, "summon": summon, "rise": rise, "crackle": crackle, "whoosh": whoosh, "hurt": hurt,
            "death": death, "bones": bones, "enter": enter, "unbind": unbind}
SEEDS = {g: 7100 + 37 * k for k, g in enumerate(BUILDERS)}


def names(group):
    return ["lich_%s_%d" % (group, i) for i in range(TABLE[group]["n"])]


# ------------------------------------------------------------------ mastering (what `ps2.py lich` does)

def master_all():
    """ps2.master every audio/lich/*.ogg render the manifest has not seen (store and processing as ps2.py's
    rules give them; it writes <name>.wav and removes the render), then merge the lich entries into
    ps2_manifest.json in one quick replace, keyed by the file written (as ps2.py main() does)."""
    man = json.load(open(ps2.MANIFEST)) if os.path.exists(ps2.MANIFEST) else {}
    new, gone = {}, []
    for f in sorted(os.listdir(OUT)):
        if not f.endswith(".ogg"):
            continue
        p = os.path.join(OUT, f)
        rel = "lich/" + f
        if ps2._done(man.get(rel), ps2._sig(p)):
            continue
        info = ps2.master(p, rel=rel)
        new[info["rel"]] = {"sig": ps2._sig(info["path"]), "store": info["store"], "loop": info["loop"],
                            "chain": ps2.CHAIN_VERSION}
        if info["rel"] != rel:
            gone.append(rel)                  # the render's key: that file is gone
    if new:
        man = json.load(open(ps2.MANIFEST)) if os.path.exists(ps2.MANIFEST) else {}
        for k in gone:
            man.pop(k, None)
        man.update(new)
        tmp = ps2.MANIFEST + ".lich.tmp"
        json.dump(man, open(tmp, "w"), indent=0)
        os.replace(tmp, ps2.MANIFEST)
    print("mastered %d lich files to PS2 (store %s Hz, VAG, Gaussian droop, 32 kHz, 16-bit PCM .wav)" %
          (len(new), ps2.store_for("lich/x")))
    return new


# ------------------------------------------------------------------ measuring

def _file(nm):
    """The file to measure for a sound: a fresh render (<nm>.ogg, not mastered yet: _mastered previews it)
    when there is one, else the file the game plays (<nm>.wav: ps2.py ships the lich one-shots as PCM)."""
    p = os.path.join(OUT, nm + ".ogg")
    return p if os.path.exists(p) else os.path.join(OUT, nm + ps2.game_ext(rel_of(nm) + ".ogg"))


def _mastered(path):
    """The file as the game plays it: as is if already 32 kHz, else a mastered copy."""
    x, sr = fx.read(path)
    if sr == ps2.RATE:
        return x, sr
    p, psr = fx.preview(x, sr, "lich/" + os.path.basename(path))
    return p, psr


def syllables(y, sr, min_gap=0.08, rise_db=7.0):
    """Syllable onsets of a laugh: the 150-1500 Hz band's 10 ms RMS envelope rising >= rise_db within
    40 ms, to within 22 dB of its peak; the onset is the start of the steepest rise."""
    from scipy.signal import butter, sosfiltfilt
    m = fx._2d(y).mean(1)
    b = sosfiltfilt(butter(4, [150, 1500], "bandpass", fs=sr, output="sos"), m)
    k = max(1, int(0.01 * sr))
    e = 10 * np.log10(np.convolve(b ** 2, np.ones(k) / k, "same") + 1e-20)
    pk = e.max()
    lag = int(0.04 * sr)
    out = []
    i = lag
    while i < len(e):
        if e[i] >= pk - 22 and e[i] - e[i - lag:i].min() >= rise_db:
            j0 = i - lag + int(np.argmin(e[i - lag:i]))
            d = np.diff(e[j0:i + 1])
            on = j0 + int(np.argmax(d >= 0.5 * d.max())) if len(d) else j0
            if not out or (on - out[-1]) / sr >= min_gap:
                out.append(on)
            i += int(min_gap * sr)
            continue
        i += 1
    if not out or out[0] / sr > 0.03:
        # a laugh that starts on its first syllable: the file's first audible sample is that onset
        first = int(np.argmax(np.abs(m) > np.max(np.abs(m)) * 10 ** (-40 / 20)))
        if not out or (out[0] - first) / sr >= min_gap:
            out.insert(0, first)
    return [round(o / sr, 3) for o in out]


def accents(y, sr, near):
    """For the summon: the time of the 20 ms-envelope maximum of the 250-4000 Hz band within +-0.1 s
    of each expected accent."""
    from scipy.signal import butter, sosfiltfilt
    m = fx._2d(y).mean(1)
    b = sosfiltfilt(butter(4, [250, 4000], "bandpass", fs=sr, output="sos"), m)
    k = max(1, int(0.02 * sr))
    e = np.convolve(b ** 2, np.ones(k) / k, "same")
    out = []
    for t in near:
        a, c = int((t - 0.1) * sr), int((t + 0.1) * sr)
        out.append(round((a + int(np.argmax(e[a:c]))) / sr, 3))
    return out


def crackle_rate(y, sr):
    """Crackles per second: 2-6 kHz band's 2 ms envelope peaks >= 9 dB over its 60 ms median."""
    from scipy.signal import butter, sosfiltfilt
    from scipy.ndimage import median_filter
    m = fx._2d(y).mean(1)
    b = sosfiltfilt(butter(4, [2000, 6000], "bandpass", fs=sr, output="sos"), m)
    e = 10 * np.log10(np.convolve(b ** 2, np.ones(int(.002 * sr)) / int(.002 * sr), "same") + 1e-20)
    med = median_filter(e, int(0.06 * sr))
    hits = []
    i = 0
    while i < len(e):
        if e[i] - med[i] >= 9 and e[i] > e.max() - 35:
            hits.append(i)
            i += int(0.025 * sr)
        else:
            i += 1
    return len(hits) / (len(m) / sr)


def check(png=None, js=None):
    rows = []
    allok = True
    grp_y = {}
    for g, T in TABLE.items():
        for k, nm in enumerate(names(g)):
            p = _file(nm)
            if not os.path.exists(p):
                print("%-18s MISSING" % nm)
                allok = False
                continue
            y, sr = _mastered(p)
            m = fx.metrics((y, sr), store=ERA)
            m32 = fx.metrics((y, sr), store=32000)
            L = m["Mmax"] if T["cls"] == "M" else m["I"]
            hard = []
            if "exact" in T:
                if abs(m["dur"] - T["exact"][k]) > 0.02:
                    hard.append("dur %.3f != %.2f" % (m["dur"], T["exact"][k]))
            elif not (T["dur"][0] <= m["dur"] <= T["dur"][1]):
                hard.append("dur %.2f" % m["dur"])
            if m["lead_ms"] > 10:
                hard.append("lead %.1f ms" % m["lead_ms"])
            if m["trail_ms"] > 20:
                hard.append("trail %.1f ms" % m["trail_ms"])
            if m["end_db"] > -60:
                hard.append("end %.1f dB" % m["end_db"])
            if m["ch"] != 1:
                hard.append("not mono")
            if m["peak"] > -0.1:
                hard.append("peak %.2f" % m["peak"])
            if m["b80"] > T["bands"][0][1]:
                hard.append("<80 %.1f%%" % m["b80"])
            if abs(L - T["L"]) > 1.5:
                hard.append("L %.1f (target %.1f)" % (L, T["L"]))
            soft = []
            for b, (lo, hi), key in zip(range(4), T["bands"], ["b80", "b250", "b2k", "b6k"]):
                if b and not (lo - 0.05 <= m[key] <= hi + 0.05):
                    soft.append("%s %.1f (%g-%g)" % (key, m[key], lo, hi))
            if "cen" in T and not (T["cen"][0] <= m["centroid"] <= T["cen"][1]):
                soft.append("centroid %.0f" % m["centroid"])
            extra = {}
            if g == "laugh":
                extra["syll"] = syllables(y, sr)
                rate = 1.0 / float(np.median(np.diff(extra["syll"])))
                extra["syl_rate"] = round(rate, 2)
            if g == "summon":
                extra["accents"] = accents(y, sr, PUMP_PEAKS)
                if max(abs(a - b) for a, b in zip(extra["accents"], PUMP_PEAKS)) > 0.05:
                    soft.append("accents %s" % extra["accents"])
            if g == "crackle":
                extra["crackles_per_s"] = round(crackle_rate(y, sr), 1)
                if not (5 <= extra["crackles_per_s"] <= 20):
                    soft.append("crackles/s %.1f" % extra["crackles_per_s"])
            ok = not hard
            allok &= ok
            row = dict(name=nm, dur=round(m["dur"], 3), L=round(L, 2), L_target=T["L"], cls=T["cls"],
                       peak=round(m["peak"], 2), lead_ms=round(m["lead_ms"], 1), trail_ms=round(m["trail_ms"], 1),
                       end_db=round(m["end_db"], 1), b80=round(m["b80"], 1), b250=round(m["b250"], 1),
                       b2k=round(m["b2k"], 1), b6k=round(m["b6k"], 1), bhi=round(m["bhi"], 1),
                       centroid=round(m["centroid"]), crest100=round(m["crest100"], 1), t20_ms=round(m["t20_ms"]),
                       attack_ms=round(m["attack_ms"], 1), hf_excess_22050=round(m["hf_excess"], 1) if m["hf_excess"] is not None else None,
                       bw40=m["bw40"], env_range=round(m["env_range"], 1), hard=hard, soft=soft, **extra)
            rows.append(row)
            grp_y.setdefault(g, []).append((nm, y, sr))
            print("%-17s %s dur %.3f %s %6.2f (%5.1f) pk %5.2f lead %4.1f trail %4.1f end %6.1f | %4.1f %4.1f %4.1f %4.1f %4.1f"
                  " cen %4.0f crest %4.1f hf22k %6.1f  %s%s %s" % (
                      nm, "OK  " if ok else "FAIL", m["dur"], "M" if T["cls"] == "M" else "I", L, T["L"], m["peak"],
                      m["lead_ms"], m["trail_ms"], m["end_db"], m["b80"], m["b250"], m["b2k"], m["b6k"], m["bhi"],
                      m["centroid"], m["crest100"], m["hf_excess"] or 0, "; ".join(hard), (" | targets: " + "; ".join(soft)) if soft else "",
                      json.dumps(extra) if extra else ""))
    # variants differ
    for g, L_ in grp_y.items():
        for a in range(len(L_)):
            for b in range(a + 1, len(L_)):
                c = fx.xcorr(L_[a][1], L_[b][1])
                if c > 0.9:
                    print("VARIANTS %s %s xcorr %.2f > 0.90" % (L_[a][0], L_[b][0], c))
                    allok = False
        if len(L_) > 1:
            Ls = [r["L"] for r in rows if r["name"].startswith("lich_%s_" % g)]
            if max(Ls) - min(Ls) > 2.0:
                print("SPREAD %s %.1f dB > 2" % (g, max(Ls) - min(Ls)))
    print("ALL HARD CHECKS PASS" if allok else "HARD CHECK FAILURES")
    if js:
        json.dump(rows, open(js, "w"), indent=1)
    if png:
        items, titles = [], []
        for g in TABLE:
            for nm, y, sr in grp_y.get(g, []):
                items.append((y, sr))
                titles.append(nm)
        k = 0
        for s in range(0, len(items), 8):
            out = png if s == 0 else png.replace(".png", "_%d.png" % (s // 8 + 1))
            fx.spectrogram(items[s:s + 8], out, titles=titles[s:s + 8], store=ERA)
            k += 1
    return rows, allok


def gd_lines(rows=None):
    """The LAUGH_SYLL / LAUGH_LEN lines for lich_sfx.gd, measured from the mastered laughs."""
    syl, ln = [], []
    for i in range(4):
        p = _file("lich_laugh_%d" % i)
        y, sr = _mastered(p)
        syl.append(syllables(y, sr))
        ln.append(round(len(y) / sr, 3))
    a = "const LAUGH_SYLL := [%s]" % ", ".join("[%s]" % ", ".join("%.3f" % s for s in S) for S in syl)
    b = "const LAUGH_LEN := [%s]" % ", ".join("%.3f" % v for v in ln)
    return a, b, syl, ln


def update_gd():
    a, b, syl, ln = gd_lines()
    print(a)
    print(b)
    for v, w in zip(ln, LAUGH_LEN):
        if abs(v - w) > 0.03:
            print("WARNING: laugh length %.3f differs from LC.LAUGH_LEN %.2f" % (v, w))
    if os.path.exists(SFX_GD):
        s = open(SFX_GD).read().split("\n")
        changed = False
        for k, line in enumerate(s):
            if line.startswith("const LAUGH_SYLL :=") and line != a:
                s[k] = a
                changed = True
            elif line.startswith("const LAUGH_LEN :=") and line != b:
                s[k] = b
                changed = True
        if changed:
            open(SFX_GD, "w").write("\n".join(s))
            print("updated", os.path.relpath(SFX_GD, fx.PROJECT))


# ------------------------------------------------------------------ main

def merge_credits(built):
    """Keep the credits of groups not rebuilt this run."""
    path = os.path.join(fx.CREDITS_DIR, "lich.json")
    old = json.load(open(path)) if os.path.exists(path) else []
    outs = {outp(nm) for g in built for nm in names(g)}
    keep = [r for r in old if r["output"] not in outs]
    for r in keep:
        if r not in cr.entries:
            cr.entries.append(r)
    cr.dump()


def main(argv):
    args = [a for a in argv if not a.startswith("--")]
    opts = [a for a in argv if a.startswith("--")]
    if "--check" in opts:
        png = argv[argv.index("--png") + 1] if "--png" in argv else None
        js = argv[argv.index("--json") + 1] if "--json" in argv else None
        args = [a for a in args if a not in (png, js)]
        check(png, js)
        return
    if "--master" in opts:
        master_all()
        update_gd()
        return
    groups = args or list(BUILDERS)
    os.makedirs(OUT, exist_ok=True)
    for g in groups:
        for i in range(TABLE[g]["n"]):
            rng = np.random.default_rng(SEEDS[g] + i)
            y, rep = BUILDERS[g](i, rng)
            nm = "lich_%s_%d" % (g, i)
            fx.write(os.path.join(OUT, nm + ".ogg"), y, SR)
            print("%-18s %.3f s  L %.2f (miss %+.2f)  pre-master peak %.2f  limited %.1f dB" %
                  (nm, len(y) / SR, rep["L"], rep["miss"], fx.peak_db(y), rep["limit_db"]), flush=True)
    merge_credits(groups)
    if "--nomaster" not in opts:
        master_all()
        update_gd()


if __name__ == "__main__":
    main(sys.argv[1:])
