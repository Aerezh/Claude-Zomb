#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): the shipped compound ambience (furnace_loop, grind_*, strain_*, clank_*) is now built by
audio/ambience_el.py from ElevenLabs takes (audio/ambience_src/). Running this file would overwrite it with the old
library build. Kept because factory.py and forest.py import its helpers (hall_loop, stereo_hall_loop, calm_seam, ...)
and factory_el.py uses stereo_hall_loop.

Industrial ambience for the compound, remade in the PS2 style (brief.md 2.F, 2.I): a blast furnace
droning somewhere behind the walls, and now and then huge metal parts grinding, a frame straining
or something heavy knocking far away. sfx.gd plays the bed non-positional on the dry SFX bus and
places the one-shots in 3D 28-55 m away (unit 14, a 2600 Hz distance low-pass, pitch 0.8-1.1), so
every file carries its own space: a dark, SPU-like distant hall baked in (ps2fx.baked "hall":
discrete early taps at 40-120 ms, 4 damped combs and 2 allpasses run at 22.05 kHz).

Built from library recordings (lib/, credited in audio/credits/ambience.json) slowed down the way a
sampler of the era pitched things, plus synthesis where the library has nothing (the drone's
harmonics, stick-slip squeal and groan through resonant modes).

  furnace_loop   48 s seamless STEREO bed (store 16 kHz). The roar of a blast furnace being tapped
                 (WWS "Tapping of a blast furnace", the steady 33-95 s stretch, a different stretch
                 per channel, slowed to 0.55x and darkened), a synthesized drone on 41 Hz whose
                 harmonics 2-6 (82-250 Hz) carry the weight, detuned between L and R so it beats
                 slowly, roughened by flame flutter and soft-clipped (mid-range grit), a blower moan
                 (noise wandering round 300 Hz) and slow surges. The synthesized layers are exactly
                 periodic in 48 s (frequencies on the 1/48 Hz grid, controls built from Fourier
                 bins); the recorded layers are crossfaded into their own head (equal power); the
                 hall is baked cyclically, so the seam is clean before and after mastering.
  grind_0..5     2.4-3.1 s, mono, store 22.05 kHz: metal dragged on metal. A stretch of the WWS
                 billet-grinding recording (a different stretch per take) slowed to 0.72-0.9x, with
                 stick-slip squeal on top: catch-and-release pulses at 14-40 per second driving four
                 inharmonic metal modes (520-1100 Hz and up). The squeal is unsteady (squeal_glide):
                 it drifts 2-4 semitones up or down over the drag, wanders, wobbles +-20-40 cents at
                 about 3-10 Hz and is yanked flat at every catch; it swells after each catch and
                 chokes before the next. Takes 1 and 4 add a pulley squeal from the WWS chain-wardrobe
                 recording (its 8.6 kHz squeal isolated and slowed to about 0.16x, so it screeches at
                 1.3-1.5 kHz), bending and wobbling the same way. Swell in (attack 180-550 ms), drag,
                 release, hall tail.
  strain_0..2    2.6-2.9 s, mono, store 16 kHz: a big steel frame groaning under load. Stick-slip
                 catches that speed up from a creak (6-10 per second) into a groan (28-60 per
                 second) and relax again, each catch ringing six low frame modes on 85-130 Hz;
                 under it a creak from the WWS wooden bevel gear slowed to 0.5x (wood becomes a
                 deep, slow creak). Soft-clipped, hall tail.
  clank_0..3     1.2-1.8 s, mono, store 22.05 kHz: something heavy struck or dropped far off. One
                 strike from the Gravity Sound metal-pole recording slowed to 0.68-0.8x (a dull
                 knock), a dropped-metal thump under it for weight, the knock ringing a heavy steel
                 body (two low modes, 0.48 and 0.8 x a 135-175 Hz plate: 65-84 Hz and 108-140 Hz)
                 and the plate's higher modes, a forge-anvil strike from WWS "Blacksmith's anvil"
                 slowed to 0.42-0.5x as a short ring; clank_1 and clank_3 bounce once (knock, ring
                 and body again, smaller). The takes' strikes differ, so each is balanced on its own
                 (CLANK_TONE / CLANK_TAKE). Hall tail.

Targets outside the brief's ranges (ps2check on the mastered copies; one line each, as the brief asks):
  - clank_1 250-2k 57 % (35-55): its strike (pole hit 2) is mid-heavy all through its own 0.6 s tail;
    taking more out would need more <80 Hz (cap 20, HARD) or more 80-250 (cap 35). The knock itself
    (first 150 ms) is about 20/35/44 % in <80/80-250/250-2k, like the other takes.
  - clank_0/1/2 crest100 9.4/8.2/9.5 (10-16) and clank_0 attack 5.9 ms (<= 5): the heavy body modes (65-140 Hz,
    t60 0.6-0.8 s) carry the 100 ms after the knock, which is what a heavy knock is; and the peak
    window (HARD: today's clanks peak only ~12 dB over their Mmax) needs a limiter on the front.
  - grind_0 250-2k 70.6 % (45-70) and 2-6k 7.5 % (8-20), grind_1 crest100 14.2 (8-14): the slowed
    recording's own balance and swell; within a point of the window.
  - strain_1 80-250 58 % (30-50), strain_2 250-2k 51 % (30-50) and attack 148 ms (200-1000): each take
    has its own frame pitch (142/108/124 Hz) and creak; the low one sits low, the attack is the first
    creak catching before the swell peaks.
  - furnace_loop: all targets in range (<80 Hz 24 %, cap 40 %: the drone keeps its 41 Hz fundamental).

Levels (the mix rule, brief 3; ps2_ref_levels.json): every file is gained (ps2fx.match_ref, on the
exact mastered preview) to the file it replaces: grind on integrated loudness (class I), strain and
furnace_loop on E1's Lbar (bass-compensated: the new files have far less sub-bass, so their
full-range loudness drops by (D_ref - D_new)/2), clank on Mmax with E1. Where a group's references
span more than the rule's 2 dB group spread (grind I -17.7..-21.4, clank Lbar -19.8..-23.4), the
outliers are moved toward the group, inside +-1.5 dB of their own reference (LEVEL_OFFSET).
Loops are rotated (calm_seam) so the seam falls on a steady stretch: the 6.4 'level' check
(factory.py's factory_loop only by whole bars less 50-60 ms: its press keeps about its phase).

Files are written UNMASTERED (48 kHz Ogg q6); audio/ps2.py masters them (store rate, VAG, Gaussian
droop, 32 kHz) in the final integration step. Seeded: a re-run writes the same files.

Usage:  python3 ambience.py [name ...] [--out DIR] [--no-match]
        (no names: every file, and audio/credits/ambience.json is rewritten)

forest.py imports this module: SR, HERE, OUT, lp/hp/bp, smooth, swept_bp, room, norm, seamless,
write and encode below are kept exactly as they were (the legacy 44.1 kHz helpers it renders with).
factory.py imports the new helpers (FS, pnoise, pctl, circ_add, loop_rec, finish_loop, ...).
"""
import os
import subprocess
import sys
import wave

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True             # no __pycache__ in audio/ (a Godot resource folder)
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", "music"))
import compose as C  # noqa: E402  (lp/hp/bp for the legacy helpers)
import ps2fx as fx  # noqa: E402

SR = 44100                                  # legacy helpers' rate (forest.py renders with A.SR)
OUT = os.path.join(HERE, "ambience")
lp, hp, bp = C.lp, C.hp, C.bp
FS = fx.SR                                  # 48000: the render rate of the remade sounds


# ================================================================== legacy helpers (forest.py)

def smooth(n, rate, rng):
    """Slow random control signal in about -1..1."""
    k = max(int(n / SR * rate) + 3, 4)
    pts = rng.standard_normal(k)
    return np.interp(np.linspace(0, k - 1, n), np.arange(k), pts) / 1.5


def swept_bp(x, centre, width, rng_q=None):
    """Band-pass whose centre frequency follows the array `centre` (block-wise)."""
    out = np.zeros(len(x))
    block = 256
    zi = None
    for i in range(0, len(x), block):
        c = float(np.mean(centre[i:i + block]))
        lo, hi = max(c / width, 30.0), min(c * width, SR / 2 - 100)
        sos = butter(2, [lo / (SR / 2), hi / (SR / 2)], btype="band", output="sos")
        if zi is None:
            zi = np.zeros((sos.shape[0], 2))
        out[i:i + block], zi = sosfilt(sos, x[i:i + block], zi=zi)
    return out


def room(st, rng, t60=2.6, wet=0.45):
    n = int(t60 * 1.2 * SR)
    t = np.arange(n) / SR
    out = []
    for ch in range(2):
        ir = lp(rng.standard_normal(n), 2200) * np.exp(-6.9 * t / t60)
        ir /= np.sqrt(np.sum(ir ** 2))
        w = fftconvolve(st[ch], ir)[:len(st[ch])]
        out.append(st[ch] + w * wet)
    return np.array(out)


def norm(x, peak=0.9):
    return x / (np.max(np.abs(x)) + 1e-9) * peak


def seamless(st, xfade):
    """Crossfade the tail into the head so the loop has no seam."""
    k = int(xfade * SR)
    head, body, tail = st[:, :k], st[:, k:-k], st[:, -k:]
    fade = np.sin(np.linspace(0, np.pi / 2, k)) ** 2
    joined = tail * (1 - fade) + head * fade
    return np.concatenate([body, joined], axis=1)


def write(path, st, mono=False):
    st = norm(st, 0.9)
    data = st.mean(axis=0) if mono else st.T.reshape(-1)
    with wave.open(path, "wb") as w:
        w.setnchannels(1 if mono else 2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((data * 32767).astype("<i2").tobytes())


def encode(wav, name):
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "4",
                    os.path.join(OUT, name + ".ogg")], check=True)


# ================================================================== shared helpers (factory.py too)

def slow(n, rate, rng, sr=FS):
    """Slow random control in about -1..1 (rate: points per second), smooth (cubic-ish via cos)."""
    k = max(int(n / sr * rate) + 3, 4)
    pts = rng.uniform(-1, 1, k)
    u = np.linspace(0, k - 1, n)
    i = np.minimum(u.astype(int), k - 2)
    f = u - i
    w = 0.5 - 0.5 * np.cos(np.pi * f)
    return pts[i] * (1 - w) + pts[i + 1] * w


def pnoise(n, rng, lo=20.0, hi=None, slope_db_oct=0.0, sr=FS):
    """Noise that is exactly periodic over n samples (random-phase spectrum): a soft band lo..hi
    (4th-order skirts) with a slope in dB/octave re 1 kHz. Unit RMS."""
    f = np.fft.rfftfreq(n, 1 / sr)
    f1 = np.maximum(f, 1e-3)
    mag = 1 / np.sqrt(1 + (lo / f1) ** 8)
    if hi:
        mag = mag / np.sqrt(1 + (f1 / hi) ** 8)
    mag = mag * (f1 / 1000.0) ** (slope_db_oct / 6.0206)
    mag[0] = 0
    spec = mag * (rng.standard_normal(len(f)) + 1j * rng.standard_normal(len(f)))
    y = np.fft.irfft(spec, n)
    return y / (np.std(y) + 1e-12)


def pctl(n, rng, k, tilt=0.5):
    """Slow control exactly periodic over n samples: Fourier bins 1..k (the fastest wiggle has period
    n/k), zero mean, scaled to peak 1."""
    spec = np.zeros(n // 2 + 1, complex)
    kk = np.arange(1, k + 1)
    spec[1:k + 1] = (rng.standard_normal(k) + 1j * rng.standard_normal(k)) / kk ** tilt
    y = np.fft.irfft(spec, n)
    return y / (np.max(np.abs(y)) + 1e-12)


def circ_add(buf, sig, i):
    """Add sig into buf starting at sample i, wrapping round the end (events in a loop)."""
    n = len(buf)
    sig = np.asarray(sig, float)
    i %= n
    while len(sig):
        m = min(len(sig), n - i)
        buf[i:i + m] += sig[:m]
        sig = sig[m:]
        i = 0
    return buf


def periodic_tone(freqs_amps, n, sr=FS, fm=None, rng=None):
    """Sum of sines exactly periodic over n samples: each frequency is snapped to the loop's grid
    (sr/n Hz); fm: optional periodic zero-mean control for a shared relative pitch wobble (e.g.
    0.004 * pctl(...)), integrated so every partial still closes its cycle at the seam."""
    grid = sr / n
    t = np.arange(n) / sr
    base = 2 * np.pi * np.cumsum(fm) / sr if fm is not None else 0.0
    y = np.zeros(n)
    for f, a in freqs_amps:
        fq = round(f / grid) * grid
        ph0 = rng.uniform(0, 2 * np.pi) if rng is not None else 0.0
        y += a * np.sin(2 * np.pi * fq * t + fq * base + ph0)
    return y


def loop_rec(cr, name, output, use, start, n, ratio, xfade_s, sr=FS):
    """A recorded layer for a loop: `name` from `start` s, varispeed `ratio`, n samples long and
    seamless (the overhang crossfaded into the head, equal power). Credited."""
    need = (n / sr + xfade_s) * ratio + 0.2
    x, _, _ = cr.load(name, output, use, start=start, end=start + need, sr=sr)
    y = fx.pitch(x, ratio)
    k = int(xfade_s * sr)
    y = fx.pad(y, n + k)
    return fx.loop_xfade(y, sr, xfade_s, n_out=n, power=True)


def hall_loop(x, sr=FS, pad_s=4.0, **kw):
    """Bake the distant hall into a loop cyclically (the tail of the end wraps into the head)."""
    kw = dict(kw)
    kw.setdefault("tail", False)
    return fx.cyclic(lambda z: fx.baked(z, sr, "hall", **kw), x, sr, pad_s=pad_s)


def stereo_hall_loop(st, sr=FS, pad_s=4.0, **kw):
    """Hall baked cyclically into a stereo loop with decorrelated L/R tails."""
    kw = dict(kw)
    kw.update(tail=False, stereo=True)
    return fx.cyclic(lambda z: fx.baked(z, sr, "hall", **kw), st, sr, pad_s=pad_s)


def calm_seam(x, sr=FS, search_s=None, step_s=0.01, candidates=None):
    """Rotate a (seamless) loop so its start/end fall where the level is steady: the 50 ms either
    side of the seam closest in level (brief 6.4 'level'), and a quiet moment rather than a hit.
    Rotation keeps the loop cyclic; a bed that is not synced to anything may start anywhere.
    candidates: only these rotations (in samples) are tried, e.g. whole bars of a rhythmic loop so
    its beat keeps its phase."""
    X = np.asarray(x, float)
    m = X.mean(1) if X.ndim == 2 else X
    n = len(m)
    w = fx.n_(0.05, sr)
    c = np.concatenate([[0.0], np.cumsum(np.concatenate([m, m[:w]]) ** 2)])
    lv = 10 * np.log10((c[w:w + n] - c[:n]) / w + 1e-20)          # level of the 50 ms starting at i
    best, bi = None, 0
    lim = n if search_s is None else fx.n_(search_s, sr)
    tries = range(0, lim, max(1, fx.n_(step_s, sr))) if candidates is None else [int(c) % n for c in candidates]
    for i in tries:
        step = abs(lv[i] - lv[(i - w) % n])
        score = step + 0.05 * (lv[i] - np.median(lv))                # steady, and not on a hit
        if best is None or score < best:
            best, bi = score, i
    return np.roll(X, -bi, axis=0)


def slip_train(rate, rng, sr=FS, jitter=0.25, burst_ms=2.5, amp=(0.45, 1.0)):
    """Stick-slip excitation: one short noise burst at every catch. rate: catches per second, an
    array along the output. jitter: random timing as a fraction of the period."""
    n = len(rate)
    ph = np.cumsum(rate) / sr
    idx = np.where(np.diff(np.floor(ph)) > 0)[0]
    exc = np.zeros(n)
    w = max(2, int(burst_ms * 1e-3 * sr))
    shape = np.exp(-np.arange(w) / (w / 3))
    for i in idx:
        per = sr / max(rate[i], 1e-3)
        j = int(i + rng.uniform(-jitter, jitter) * per)
        if 0 <= j < n - w:
            exc[j:j + w] += rng.standard_normal(w) * shape * rng.uniform(*amp)
    return exc


def level_and_write(y, rel, out_dir, match=True, report=None, offset_db=0.0):
    """The mix rule on the exact mastered preview, then write the UNMASTERED render. offset_db moves
    the target off the reference (inside the rule's +-1.5 dB) where a group's references are spread
    wider than the rule's 2 dB group spread allows (LEVEL_OFFSET)."""
    y = fx.normalize(y, -1.0)
    if match:
        y, rep = fx.match_ref(y, FS, rel)
        if offset_db:
            y = fx.gain(y, offset_db)
            if fx.peak_db(y) > -0.3:
                y = fx.limit(y, FS, -0.3)
            p, psr = fx.preview(y, FS, rel)
            rep = dict(fx.judge_level(p, rel, psr), gain_db=rep["gain_db"] + offset_db, limited=rep["limited"])
        if report is not None:
            report[rel] = rep
        print("  %-24s L %.2f D %.2f Lbar %.2f  miss %+.2f  peak %.2f  gain %+.1f%s" % (
            rel, rep["L"], rep["D"], rep["Lbar"], rep["miss_db"], rep["peak"], rep["gain_db"],
            "  LIMITED %.1f dB" % rep.get("limit_gr_db", 0) if rep.get("limited") else ""))
    path = os.path.join(out_dir, os.path.basename(rel) + ".ogg")
    fx.write(path, y, FS)
    return path


# The rule wants each file within +-1.5 dB of the one it replaces AND a group's variants within 2 dB
# of each other; today's grinds span 3.7 dB (I -17.7..-21.4) and the clanks 3.6 dB (Lbar), so the
# outliers are pulled toward the group (still inside +-1.5 dB of their own reference).
LEVEL_OFFSET = {"ambience/grind_0": -1.0, "ambience/grind_1": +0.4, "ambience/grind_2": -0.8, "ambience/grind_4": +1.4,
                "ambience/clank_1": +1.2, "ambience/clank_2": -0.9}


# ================================================================== the furnace bed

FURNACE = "wws_tappingofablastfurnace"


def furnace_loop(cr, out):
    rng = np.random.default_rng(77)
    L = 48.0
    n = fx.n_(L, FS)
    ch = []
    roar_starts = (33.0, 63.5)
    for c in range(2):
        # the furnace roar, slowed: a different stretch per channel (decorrelated L/R)
        roar = loop_rec(cr, FURNACE, out, "furnace roar, channel %s, slowed to 0.55x, darkened" % "LR"[c],
                        roar_starts[c], n, 0.55, 3.0)
        roar = fx.cyclic(lambda z: fx.eq(z, FS, [("hp", 45), ("lp", 1100), ("peak", 380, 3.0, 0.8)]), roar, FS)
        roar = roar / (np.std(roar) + 1e-12)
        # the drone: 41 Hz with harmonics; R detuned by 1/16 Hz so the two sides beat every 16 s
        f0 = 41.0 + (0.0625 if c else 0.0)
        wob = 0.004 * pctl(n, rng, 9)
        amps = [1.8, 1.0, 0.85, 0.7, 0.55, 0.38, 0.26, 0.18, 0.12, 0.08, 0.05]
        dr = periodic_tone([(f0 * (k + 1), a) for k, a in enumerate(amps)], n, fm=wob, rng=rng)
        # flame flutter on the drone (rough, irregular), then soft-clipped: the grit
        flutter = pnoise(n, rng, 6.0, 40.0)
        dr = dr * (1 + 0.28 * np.tanh(flutter))
        dr = np.tanh(0.9 * dr / (np.std(dr) + 1e-12)) * 1.0
        dr = dr / (np.std(dr) + 1e-12)
        # the blower moan: noise in a band round 300 Hz
        bl = pnoise(n, rng, 200.0, 480.0)
        # slow surges (periods of 5-48 s) on the roar and blower
        surge = 1 + 0.35 * pctl(n, rng, 10)
        grit = pnoise(n, rng, 1200.0, 6000.0, slope_db_oct=-3.0) * (1 + 0.5 * pctl(n, rng, 20))
        x = roar * 0.7 * surge + dr * 0.85 + bl * 0.22 * (1 + 0.4 * pctl(n, rng, 6)) + grit * 0.06
        ch.append(x)
    st = np.stack(ch, 1)
    st = stereo_hall_loop(st, rt60=2.2, wet_db=-7.0, predelay_ms=45.0)
    st = fx.cyclic(lambda z: fx.eq(z, FS, [("hp", 30), ("lp", 5500)]), st, FS, pad_s=0.5)
    return fx.normalize(calm_seam(st), -1.0)


# ================================================================== one-shots

BILLETS = "wws_grindingimperfectionsfrombillets"
CHAIN = "wws_wardrobechainloweringandraising"
GRIND_TAKES = [(3.6, 0.82), (11.6, 0.76), (19.0, 0.88), (23.4, 0.72), (30.6, 0.80), (34.4, 0.90)]


def squeal_glide(m, body, rng, ph=None, span=(200, 400), jit=(20, 40)):
    """A varispeed contour (ratio per input sample, m samples) that makes a squeal's partials bend
    and wobble instead of lying flat: a drift of 2-4 semitones up or down over the drag (eased, with a
    slow wander on it), a fast unsteady wobble of +-20-40 cents at about 3-10 Hz, and, when the
    stick-slip phase ph is given, a small pitch kick at every catch (the squeal is yanked flat as the
    surfaces grab and recovers as they slip)."""
    u = np.clip(np.arange(m) / max(fx.n_(body, FS), 1), 0, 1)
    ease = 0.5 - 0.5 * np.cos(np.pi * u)
    cents = rng.choice([-1.0, 1.0]) * rng.uniform(*span) * ease + 50.0 * slow(m, 1.5, rng)
    cents += rng.uniform(*jit) * slow(m, rng.uniform(7, 18), rng)
    if ph is not None:
        p = np.interp(np.arange(m), np.arange(len(ph)), ph)
        cents -= 25.0 * np.exp(-(p - np.floor(p)) * 5.0)
    return 2.0 ** (cents / 1200.0)


def grind(i, cr, out):
    rng = np.random.default_rng(900 + i)
    st0, ratio = GRIND_TAKES[i]
    body = rng.uniform(1.4, 2.1)
    n = fx.n_(body, FS)
    src, _, _ = cr.load(BILLETS, out, "the grind, slowed to %.2fx (and a 0.55x copy under it for weight)" % ratio,
                        start=st0, end=st0 + body * ratio + 0.1, sr=FS)
    g = fx.pad(fx.pitch(src, ratio), n)
    g = fx.eq(g, FS, [("hp", 90), ("peak", 3200, 8.0, 0.7)])
    g /= np.std(g) + 1e-12
    low = fx.pad(fx.pitch(src, ratio * 0.55), n)          # the same scrape, an octave down: the weight
    low = fx.eq(low, FS, [("hp", 85), ("lp", 420, 4)])
    low /= np.std(low) + 1e-12
    # stick-slip: the surfaces catch and let go 14-40 times a second; each catch is a burst that
    # rings gliding metal modes (the squeal), and the scrape itself pulses with it
    rate = rng.uniform(14, 40) * (1 + 0.35 * slow(n, 1.2, rng))
    ph = np.cumsum(rate) / FS
    frac = ph - np.floor(ph)
    am = 0.5 + 0.5 * np.exp(-frac * rng.uniform(3, 6))
    exc = slip_train(rate, rng)
    f0 = rng.uniform(520, 1100)
    fr = f0 * np.array([1.0, 1.51, 2.27, 2.96]) * (1 + rng.uniform(-0.02, 0.02, 4))
    sq = fx.modes(exc, FS, fr, [0.32, 0.24, 0.16, 0.1], gains=[1.0, 0.7, 0.45, 0.3], dur=body + 0.4)
    sq = fx.pad(fx.varispeed(sq, squeal_glide(len(sq), body, rng, ph)), n)
    # the squeal sounds only while the surfaces slip: it swells after each catch and chokes before
    # the next (deeper than the scrape's own pulse)
    sq *= 0.3 + 0.7 * np.exp(-frac * rng.uniform(2.5, 4.5))
    sq /= np.std(sq) + 1e-12
    y = g * am + 1.35 * low * am + 0.9 * sq
    if i in (1, 4):
        # a pulley squeal: the 8.6 kHz squeal of the chain wardrobe, isolated and slowed
        r2 = 0.155 if i == 1 else 0.17
        s0 = 9.0 + i * 0.7
        sqr, _, _ = cr.load(CHAIN, out, "pulley squeal (its 8.6 kHz squeal isolated), slowed to %.3fx" % r2,
                            start=s0, end=s0 + body * r2 + 0.05, sr=FS)
        sqr = fx.bandpass(sqr, FS, 7600, 9800, order=4, zero_phase=True)
        sqr = fx.pitch(sqr, r2)
        sqr = fx.pad(fx.varispeed(sqr, squeal_glide(len(sqr), body, rng, None, span=(80, 180), jit=(30, 50))), n)
        sqr /= np.std(sqr) + 1e-12
        y += 0.6 * sqr * (0.5 + 0.5 * np.clip(slow(n, 2.0, rng) + 0.5, 0, 1)) * am
    a = rng.uniform(0.18, 0.55)
    r = rng.uniform(0.45, 0.8)
    e = fx.env([(0, 0.0), (a, 1.0), (body - r, 0.8), (body, 0.0)], body, FS, curve="cos")
    e = e * (1 + 0.25 * slow(n, 2.5, rng))
    y = fx.saturate(y * e, 4.0, "tanh")
    y = fx.eq(y, FS, [("hp", 80), ("lp", 9000)])
    y = fx.baked(y, FS, "hall", rt60=rng.uniform(1.2, 1.6), wet_db=rng.uniform(-6.0, -4.5))
    return fx.finish(y, FS)


HOIST = "wws_hoist"
HOIST_STARTS = [21.0, 37.5, 55.0]
BEVEL_CUTS = ["wws_woddenbevelgear_cut01", "wws_woddenbevelgear_cut02", "wws_woddenbevelgear_cut04"]


def strain(i, cr, out):
    rng = np.random.default_rng(950 + i)
    body = rng.uniform(1.5, 2.1)
    n = fx.n_(body, FS)
    r0, r1 = rng.uniform(6, 10), rng.uniform(28, 60)
    contour = fx.env([(0, r0), (body * rng.uniform(0.35, 0.55), r1), (body * 0.8, r1 * 0.8), (body, r0 * 1.5)],
                     body, FS, curve="cos")
    rate = contour * (1 + 0.15 * slow(n, 3.0, rng))
    exc = slip_train(rate, rng, jitter=0.15, burst_ms=3.0)
    f0 = (142.0, 108.0, 124.0)[i] * rng.uniform(0.98, 1.02)
    fr = f0 * np.array([1.0, 1.58, 2.24, 2.87, 3.71, 4.6, 6.3, 8.1]) * (1 + rng.uniform(-0.03, 0.03, 8))
    gr = fx.modes(exc, FS, fr, [0.35, 0.28, 0.22, 0.18, 0.15, 0.12, 0.08, 0.06],
                  gains=[0.7, 0.8, 0.9, 0.9, 0.8, 0.7, 0.5, 0.35], dur=body)
    gr /= np.std(gr) + 1e-12
    cut, _, _ = cr.load(BEVEL_CUTS[i], out, "wooden creak, slowed to 0.5x", sr=FS)
    wc = fx.pad(fx.pitch(cut, 0.5), n)
    wc = fx.eq(wc, FS, [("hp", 110), ("lp", 2500)])
    wc /= np.std(wc) + 1e-12
    # the load in the structure: hoist machinery slowed to 0.5x, only its low rumble
    h0 = HOIST_STARTS[i]
    ho, _, _ = cr.load(HOIST, out, "low structural rumble, slowed to 0.5x, low-passed", start=h0, end=h0 + body * 0.5 + 0.1, sr=FS)
    rum = fx.pad(fx.pitch(ho, 0.5), n)
    rum = fx.eq(rum, FS, [("hp", 45), ("lp", 160, 4)])
    rum /= np.std(rum) + 1e-12
    a = rng.uniform(0.3, 0.75)
    r = rng.uniform(0.35, 0.55)
    e = fx.env([(0, 0.0), (a, 1.0), (body - r, 0.85), (body, 0.0)], body, FS, curve="cos")
    y = (gr + 0.6 * wc + 0.65 * rum) * e
    y = fx.saturate(y, 6.0, "tanh")
    y = fx.eq(y, FS, [("hp", 45), ("lp", 3200)])
    y = fx.baked(y, FS, "hall", rt60=rng.uniform(1.3, 1.7), wet_db=-5.0)
    return fx.finish(y, FS)


POLE = "metal_pole_hits_gs"
THUMP = "metal_drop_thump"
THUMP_AT = 0.070
POLE_HITS = [2.80, 6.18, 9.91, 12.17]
ANVIL_CUTS = ["wws_blacksmith8217sanvil_cut10", "wws_blacksmith8217sanvil_cut04", "wws_blacksmith8217sanvil_cut01",
              "wws_blacksmith8217sanvil_cut09"]


# The tone of the knock (re-balanced after review: the body sits on 0.48 x f0 (65-84 Hz, the weight)
# AND 0.8 x f0 (108-140 Hz, the knock's own body); the dropped-metal thump is up, the 1.4 kHz lift is
# gone and the 2.5 kHz shelf is down, so the first 150 ms are about 20/35/40 % in <80/80-250/250-2k).
# Takes differ in their strike, so each is balanced on its own (CLANK_TAKE overrides CLANK_TONE).
CLANK_TONE = dict(sub_g=4.5, body_g=0.4, low_pk=0.0, hs=5.0, ring_db=-19.0, thump_db=-4.0, lim=-5.5,
                  bounce_body_db=0.0)
CLANK_TAKE = {1: dict(sub_g=5.0, body_g=2.0, ring_db=-30.0, hs=2.0, low_pk=2.0, lim=-4.0, bounce_body_db=2.5),
              2: dict(body_g=0.15, low_pk=-3.0, hs=6.0, lim=-11.0),
              3: dict(sub_g=3.5, body_g=0.8, ring_db=-23.0, hs=3.0, low_pk=0.0, lim=-4.0, bounce_body_db=1.0)}


def clank(i, cr, out):
    k_ = dict(CLANK_TONE, **CLANK_TAKE.get(i, {}))
    rng = np.random.default_rng(980 + i)
    t0 = POLE_HITS[i]
    r1 = rng.uniform(0.68, 0.8)
    hit, _, _ = cr.load(POLE, out, "the knock: one strike, slowed to %.2fx" % r1, start=t0 - 0.001, end=t0 + 0.5, sr=FS)
    hit = fx.fade_out(hit, FS, 80)
    knock = fx.pitch(hit, r1)
    knock = fx.eq(knock, FS, [("hp", 70)])
    knock /= np.max(np.abs(knock)) + 1e-12
    r2 = rng.uniform(0.42, 0.5)
    an, _, _ = cr.load(ANVIL_CUTS[i], out, "the ring: an anvil strike slowed to %.2fx" % r2, sr=FS)
    ring = fx.pitch(an, r2)
    ring = ring * fx.decay(len(ring) / FS, FS, rng.uniform(0.6, 0.9))       # damped: a short ring
    ring /= np.max(np.abs(ring)) + 1e-12
    # low steel-plate modes rung by the first 25 ms of the knock
    f0 = rng.uniform(135, 175)
    # (a heavy body mode under it, the plate's low modes, and two high steel partials for the edge)
    fr = np.concatenate([[f0 * 0.48, f0 * 0.8], f0 * np.array([1.0, 1.93, 2.71, 3.6, 4.9]),
                         rng.uniform(2600, 3000) * np.array([1.0, 1.37])])
    plate = fx.modes(knock[:int(0.025 * FS)], FS, fr, [0.8, 0.6, 0.35, 0.3, 0.25, 0.2, 0.15, 0.7, 0.55],
                     gains=[k_["sub_g"], k_["body_g"], 0.6, 0.8, 0.8, 0.6, 0.45, 1.1, 0.8])
    plate /= np.max(np.abs(plate)) + 1e-12
    # the strike's own first milliseconds, unslowed: a hard front edge
    front = fx.highpass(hit[:int(0.03 * FS)], FS, 300) * fx.decay(0.03, FS, 0.03)[:len(hit[:int(0.03 * FS)])]
    front /= np.max(np.abs(front)) + 1e-12
    th, _, _ = cr.load(THUMP, out, "the weight under the knock: a dropped-metal thump", start=THUMP_AT - 0.002,
                       end=THUMP_AT + 0.5, sr=FS)
    th = fx.pitch(th * fx.decay(len(th) / FS, FS, 0.45), 0.85)
    th = fx.eq(th, FS, [("hp", 40)])
    th /= np.max(np.abs(th)) + 1e-12
    layers = [(knock, 0.0, 0.0), (ring, 0.002, k_["ring_db"]), (plate, 0.0, -6.0), (front, 0.0, 3.0), (th, 0.0, k_["thump_db"])]
    if i in (1, 3):
        # a bounce: the same piece landing again, smaller
        bt = rng.uniform(0.13, 0.28)
        layers.append((fx.pitch(knock, 1.08), bt, -9.0))
        layers.append((fx.pitch(ring, 1.08), bt + 0.002, -24.0))
        layers.append((fx.pitch(plate, 1.08), bt, -6.0 - 9.0 + k_["bounce_body_db"]))   # its weight too
    y = fx.mix(layers, FS)
    y = fx.saturate(y, 3.0, "tanh")
    y = fx.eq(y, FS, [("hp", 40), ("peak", 150, k_["low_pk"], 1.0), ("hs", 2500, k_["hs"]), ("lp", 7000)])
    y = fx.normalize(y, -1.0)
    y = fx.limit(y, FS, k_["lim"], release_ms=40)          # a denser hit: today's clanks peak only ~12 dB over Mmax
    y = fx.baked(y, FS, "hall", rt60=rng.uniform(1.4, 1.8), wet_db=rng.uniform(-6.0, -4.5))
    return fx.finish(y, FS)


# ================================================================== main

def builders():
    b = {"furnace_loop": lambda cr, o: furnace_loop(cr, o)}
    for k in range(6):
        b["grind_%d" % k] = (lambda k: lambda cr, o: grind(k, cr, o))(k)
    for k in range(3):
        b["strain_%d" % k] = (lambda k: lambda cr, o: strain(k, cr, o))(k)
    for k in range(4):
        b["clank_%d" % k] = (lambda k: lambda cr, o: clank(k, cr, o))(k)
    return b


def main(argv):
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument("names", nargs="*")
    ap.add_argument("--out", default=os.path.join(HERE, "ambience"))
    ap.add_argument("--no-match", action="store_true")
    a = ap.parse_args(argv)
    B = builders()
    names = a.names or list(B)
    cr = fx.Credits("ambience")
    for nm in names:
        out = "audio/ambience/%s.ogg" % nm
        y = B[nm](cr, out)
        p = level_and_write(y, "ambience/" + nm, a.out, match=not a.no_match,
                            offset_db=LEVEL_OFFSET.get("ambience/" + nm, 0.0))
        print("%-14s %.2f s -> %s" % (nm, len(y) / FS, p))
    if not a.names:
        print("credits:", cr.dump())


if __name__ == "__main__":
    main(sys.argv[1:])
