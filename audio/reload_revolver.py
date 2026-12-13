#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): every audio/reload/* file now comes from ElevenLabs takes, audio/reloads_el.py
(same names, lengths and main-hit offsets). Kept for reference (its event table documents each hit's offset);
running it would overwrite its gun's files with the old library build. (Other scripts may still import its kit.)

The .357 snub's (Taurus 856) reload foley for scripts/reloads/revolver.gd, remade in the PS2 style
(the brief's section B: close-miked library foley, dry, clicky, louder and crisper than life, a few
short events; voiced 1-4 kHz with a little low-mid clack; mono; written UNMASTERED at 48 kHz:
audio/ps2.py masters every file later, at the reload folder's 22.05 kHz storage rate).
Identity (README): an oiled, ticking cylinder; small, bright, precise steel and .38 brass.

Every name the reload plays, and only those (all eight: revolver.gd plays them, scripts/autoload/
sfx.gd loads them as "r_revolver_<event>"):

  event    plays at (revolver.gd, partial timeline)      hit at  what it is / how it is built
  open     0.11 s, -4 dB, with a view jolt               0.000   the thumbpiece pushed forward: its latch CLICK at 0 (the
                                                                 loudest moment, >= 2 dB over everything after it on the
                                                                 2 ms envelope), the crane swinging out with the cylinder
                                                                 free-spinning on its oiled ratchet (a run of ticks, fast
                                                                 then slowing, over a light ratchet whirr), the crane's
                                                                 stop knock at 0.09 s (timeline 0.20); the run dies away
                                                                 over its last 100 ms
  eject    0.45 s, -2 dB, jolt                           0.000   the flat palm strikes the ejector rod once: a flesh smack and
                                                                 the rod/star's steel clack at 0, and with it six cases
                                                                 sliding off the star: ONE continuous brass jingle (a dense
                                                                 run of recorded key clicks pitched down, plus case rings),
                                                                 its mass in 10-110 ms, decaying through 170 ms and below
                                                                 -40 dB re peak by 0.21 s, the partial reload's gap to pouch
  pouch    0.66 s, -14 dB, no jolt                        -      the hand in the pocket for the loader: cloth rustle (a swell,
                                                                 attack ~15 ms), the loader's body knocking (0.12 s), its six
                                                                 rounds shifting in it, the rustle dying away over 100 ms
  insert   1.00 s, -6 dB, no jolt                        0.000   the noses finding the chambers: brass/lead ticks on the steel
                                                                 face at 0, 12, 22 ms, the rounds sliding in (a "shink", to
                                                                 0.12 s), the loader's body meeting the face (0.13 s) and
                                                                 decaying over 60-80 ms
  twist    1.36 s, -5 dB, jolt                           0.020   the knob turned: a faint start (0-20 ms), its detent CLICK at
                                                                 20 ms (the loudest moment), the six rims dropping onto the
                                                                 cylinder face at 40 ms (a brass cluster) and settling
  close    1.88 s, -1 dB, jolt                           0.040   the thumb pushes the cylinder home: crane swinging in and the
                                                                 cylinder ticking round (0-40 ms), the crane LATCHING at 40 ms
                                                                 (the loudest moment) and the stop dropping into its notch
                                                                 (a small click 16 ms later)
  case     3D -14 dB, 15 m, when a fallen case lands     0.000   one empty .38 case on the ground: a bright brass tink with
           (0.42-0.52 s after it falls; every other case)        its ground knock, two bounces and a short roll (a recorded
                                                                 rattle, not synthetic clicks)
  drop     3D -9 dB, 15 m, the empty loader landing      0.000   the empty speedloader on the ground: a hollow polymer/alloy
           (0.42 s after it is let go at 1.56 s)                 clack, a bounce, then rocking to rest on its rim: varied
                                                                 recorded knocks (log and metal at different cut points and
                                                                 pitches, jittered, slowing) over a low continuous rattle

Sources (lib/, sources.json; credits in audio/credits/reload_revolver.json): the clicks are cut from
the PD "metal legs, guns and gizmos" toy-mechanism recording and the PD mechanical tack, pitched
down so their ring sits at 2-5 kHz; the cylinder's detents and ticks
from the PD metal rotary knob; the brass from the PD "ringing light metal piece on a hard floor"
(its 7.8/13.8 kHz partials pitched down to 3-6 kHz), the keys (CC BY 4.0) and the pill bottle
(CC BY 4.0) for the jingle of cases and rounds; the steel clacks from the blacksmith's anvil
(CC BY 4.0, its 2 kHz ring pitched and damped short); the loader's polymer knocks from the hollow
log knocks (CC BY 4.0). Synthesised: cloth rustle, slides and scrapes (shaped noise), small modal
knocks that give each click its low-mid body, the palm's flesh smack.

Targets missed (brief 2.0: one line each; measured on mastered copies, ps2check):
  open    t20 ~180 ms: the loud reference (Mmax -13.6) is met only by the ratchet run holding for 200 ms.
  open    80-250 ~3 %, 250-2k ~62 %, >6k ~2 %: a snub's ticks and whirr have no low body; autoeq's +-8 dB
          cannot add what is not there, and more top costs the level in the chain's droop.
  eject   t20 ~160 ms, crest100 ~8 (row 9): the -11.8 reference must be reached inside the 0.21 s gap to
          pouch, so the jingle is dense to 0.15 s; at crest100 9 the level missed by more than 1.5 dB.
  eject   80-250 ~4 %, 2-6k ~48 %, >6k ~1 %: a jingle of small brass cases lives at 2-6 kHz.
  pouch   attack ~120 ms: the loudest moment is the loader's knock at 0.12 s; the rustle itself
          swells in 15 ms.
  insert  t20 ~120 ms and one "dry" bump at ~121 ms: the loader's body meeting the face at 0.13 s.
  twist   2-6k ~47 %: the six rims' brass cluster at 40 ms.
  case    >6k ~5.6 % (row 5): a small .38 case is a bright tink; its bounces are the "dry" bumps.
  drop    attack at the hit ~3.7 ms, t20 ~22 ms: a hollow polymer knock rises over 3-4 ms and drops
          fast; the bounce, the rocking knocks and the rattle under them carry the rest (the
          "dry" bumps); no baked room in any file.

THE SHARED KIT below (Kit, knock, brass, ring, scrape, rustle, smack, roll, post, level, ...) is also
imported by audio/reload_finest.py and audio/reload_elephant.py (the same builder made all three):
change it only by adding. Its finishing chain (post): low cut, the hit moved to the script's offset,
voicing toward the row's bands (autoeq), the drive to a crest100 keeping the hit on top (drive),
then the mix rule by `level` instead of fx.match_ref: gain, a brickwall limiter (15 ms release) only
where the level needs it, and AFTER the limiter (so it cannot square them off) a late hit's approach
put back at its designed level and the sound's release `shape` (a dB curve: the last 60-100 ms of
the rustles, jingles and runs die away instead of ending in a cliff); the decoded render's peak is
held <= -0.35 dBFS. Case and round rings use ring() (each partial beating with a twin 1-4 Hz away,
a few cents of vibrato, a two-slope decay and a level wobble: no ruler-straight lines) under the
recorded metal ring; brass() stays for compatibility and is no longer used.

Usage:  python3 audio/reload_revolver.py [--out DIR]   -> audio/reload/revolver_*.ogg (8 files)
"""
import argparse
import os
import sys
import warnings

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import numpy as np  # noqa: E402
import ps2fx as fx  # noqa: E402

SR = fx.SR
OUT = os.path.join(HERE, "reload")


# ======================================================================== the shared kit

class Kit:
    """Source recordings, cut at a transient and pitched like a sampler, every use credited."""

    def __init__(self, generator):
        self.cr = fx.Credits(generator)
        self.cache = {}
        self.output = None          # the game file being built (credits)

    def raw(self, name, use):
        self.cr.use("audio/reload/%s.ogg" % self.output, name, use)
        if name not in self.cache:
            with warnings.catch_warnings():
                warnings.simplefilter("ignore")
                x, _, _ = fx.load(name, sr=SR, quiet=True)
            self.cache[name] = fx.highpass(x, SR, 60, 2)        # handling rumble out before anything
        return self.cache[name]

    def cut(self, name, t, dur, use, p=1.0, hp=150.0, lp=None, t60=None, search=0.015, tail=0.3):
        """A one-event cut of `name`: the steepest rise of its 1 ms envelope within +-search of t
        becomes sample 1 ms (so the hit sits at 1/p ms after pitching), dur s of it (source time),
        an exponential damping to t60 s if given (shortens a long ring), a cosine fade over the last
        `tail` of it, then pitched by p (>1 higher and shorter) and filtered (hp, lp)."""
        x = self.raw(name, use + (", pitched x%.2f" % p if p != 1 else ""))
        a, b = max(0, int((t - search) * SR)), min(len(x), int((t + search) * SR))
        k = max(1, int(.001 * SR))
        e = 10 * np.log10(np.convolve(x[max(0, a - 2 * k):b + 2 * k] ** 2, np.ones(k) / k, "same") + 1e-20)
        d = e[2 * k:] - e[:-2 * k]
        i0 = max(0, a - 2 * k) + int(np.argmax(d[:b - a])) + k            # the steepest 2 ms rise
        s = max(0, i0 - k)
        seg = x[s:s + int(dur * SR)].copy()
        seg = fx.fade_in(seg, SR, 0.5)
        if t60:
            tt = np.arange(len(seg)) / SR
            seg *= np.exp(-6.9078 * np.maximum(tt - .001, 0) / t60)
        nf = max(2, int(len(seg) * tail))
        seg[-nf:] *= np.exp(np.linspace(0, -6.9, nf)) * np.sqrt(0.5 + 0.5 * np.cos(np.linspace(0, np.pi, nf)))
        if p != 1:
            seg = fx.pitch(seg, p)
        if hp:
            seg = fx.highpass(seg, SR, hp, 2)
        if lp:
            seg = fx.lowpass(seg, SR, lp, 2)
        return seg / (np.max(np.abs(seg)) + 1e-12)

    def dump(self):
        return self.cr.dump()


def _r(rng):
    return rng if isinstance(rng, np.random.Generator) else np.random.default_rng(rng)


def burst(ms, rng, lp=None, hp=None):
    """A short decaying noise burst (an excitation)."""
    n = max(4, int(ms * 1e-3 * SR))
    x = _r(rng).standard_normal(n) * np.exp(-np.arange(n) / (n / 4))
    if lp:
        x = fx.lowpass(x, SR, lp, 2)
    if hp:
        x = fx.highpass(x, SR, hp, 2)
    return x


def knock(freqs, t60s, gains=None, rng=0, exc_ms=0.6, exc_lp=None, dur=None):
    """A struck part: a noise tap through resonant modes (steel: few modes, short t60; polymer and
    wood: low modes, very short t60). Normalised to peak 1."""
    y = fx.modes(burst(exc_ms, rng, lp=exc_lp), SR, freqs, t60s, gains, dur=dur)
    return y / (np.max(np.abs(y)) + 1e-12)


def brass(f0, t60=0.25, rng=0, dur=None, ratios=(1.0, 1.77, 2.64, 3.31), amps=(1.0, 0.7, 0.35, 0.22), detune=12):
    """A brass case's ring (a short tube's inharmonic partials), with a tap at its start."""
    g = _r(rng)
    dur = dur or min(1.2, t60 * 1.2)
    fr = [f0 * r for r in ratios]
    t60s = [t60 / (1 + 0.5 * i) for i in range(len(fr))]
    y = fx.partials(fr, amps, t60s, dur, SR, rng=g, detune_cents=detune)
    y = y + 0.6 * fx.pad(burst(0.4, g, hp=1500), len(y))
    return y / (np.max(np.abs(y)) + 1e-12)


def ring(f0, t60=0.25, rng=0, dur=None, ratios=(1.0, 1.77, 2.64, 3.31), amps=(1.0, 0.7, 0.35, 0.22), detune=12,
         beat=(1.0, 4.0), beat_db=(-6.0, -3.0), fast=0.55, fast_t60=0.2, vib_cents=(2.0, 6.0), vib_hz=(3.0, 8.0),
         wobble_db=2.5, wobble_hz=18.0, tap=0.6):
    """A brass case's ring that is NOT ruler-straight (the brief 4.3's synthetic tells): each partial
    beats with a twin 1-4 Hz away (-3..-6 dB), wanders by a few cents (vibrato 3-8 Hz), and decays on
    two slopes (a fast first drop: `fast` of its energy at fast_t60 x its t60, then the slow ring);
    the whole ring's level wobbles by about +-wobble_db (low-passed noise). Tap at the start."""
    g = _r(rng)
    dur = dur or min(1.2, t60 * 1.2)
    n = int(dur * SR)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for i, (rt, a) in enumerate(zip(ratios, amps)):
        if f0 * rt >= 0.45 * SR:
            continue
        f = f0 * rt * 2 ** (g.uniform(-1, 1) * detune / 1200)
        T = t60 / (1 + 0.5 * i)
        d = fast * np.exp(-6.9078 * t / (T * fast_t60)) + (1 - fast) * np.exp(-6.9078 * t / T)
        vr, vc = g.uniform(*vib_hz), g.uniform(*vib_cents)
        dev = f * (2 ** (vc / 1200) - 1)                      # Hz of vibrato
        ph = 2 * np.pi * f * t + (dev / vr) * np.sin(2 * np.pi * vr * t + g.uniform(0, 2 * np.pi)) + g.uniform(0, 2 * np.pi)
        tw = 2 * np.pi * (f + g.choice([-1, 1]) * g.uniform(*beat)) * t + g.uniform(0, 2 * np.pi)
        y += a * d * (np.sin(ph) + fx.undb(g.uniform(*beat_db)) * np.sin(tw))
    if wobble_db:
        w = fx.lowpass(g.standard_normal(n + 2000), SR, wobble_hz, 2)[1000:1000 + n]
        y *= fx.undb(wobble_db * w / (np.std(w) + 1e-12) / 1.5)
    y *= np.clip(t / 0.0005, 0, 1)
    if tap:
        y = y / (np.max(np.abs(y)) + 1e-12) + tap * fx.pad(burst(0.4, g, hp=1500), n)
    return y / (np.max(np.abs(y)) + 1e-12)


def scrape(dur, lo, hi, rng=0, grain=180.0, rough=0.6, a=0.01, r=0.03, curve=None):
    """Sliding friction (metal on metal, brass in a chamber): band noise, its level broken by
    stick-slip grains (`grain` per second, `rough` 0..1), shaped by an attack/release envelope or
    `curve` (breakpoints for fx.env)."""
    g = _r(rng)
    n = int(dur * SR)
    x = fx.bandpass(g.standard_normal(n), SR, lo, hi)
    x = fx.bandpass(x, SR, lo, hi)
    gr = np.abs(fx.crackle(dur, SR, grain, rng=g, width_ms=(0.6, 3.0), level_db=(-12, 0)))
    gr = fx.lowpass(gr, SR, 300, 1)
    gr = gr / (gr.max() + 1e-12)
    m = (1 - rough) + rough * gr
    if curve is None:
        curve = [(0, 0), (a, 1), (max(a, dur - r), 0.8), (dur, 0)]
    y = x * m * fx.env(curve, dur, SR)
    return y / (np.max(np.abs(y)) + 1e-12)


def rustle(dur, rng=0, lo=500.0, hi=6000.0, rate=90.0, a=0.015, curve=None):
    """Cloth or leather moving: crinkles (short bursts at `rate` per second) over a breath of noise,
    band-limited, in an envelope."""
    g = _r(rng)
    n = int(dur * SR)
    bed = fx.bandpass(fx.noise(dur, SR, "pink", rng=g), SR, lo, hi) * 0.35
    cr = fx.crackle(dur, SR, rate, rng=g, width_ms=(1.0, 6.0), level_db=(-14, 0))
    cr = fx.bandpass(cr, SR, lo * 1.5, hi)
    y = bed / (np.abs(bed).max() + 1e-12) * 0.35 + cr / (np.abs(cr).max() + 1e-12)
    if curve is None:
        curve = [(0, 0), (a, 1), (dur * 0.5, 0.7), (dur, 0)]
    y = y[:n] * fx.env(curve, dur, SR)
    return y / (np.max(np.abs(y)) + 1e-12)


def smack(rng=0, body=170.0, dur=0.09):
    """Flesh: a palm or a thumb on metal or wood: a dull slap (low-passed noise) and a short body
    thump (kept above 100 Hz: the TV speaker rule)."""
    g = _r(rng)
    n = int(dur * SR)
    t = np.arange(n) / SR
    slap = fx.lowpass(burst(5, g), SR, 2200, 2)
    th = np.sin(2 * np.pi * (body * t + 40 * t * np.exp(-t / .01))) * np.exp(-t / .018)
    y = fx.pad(slap / (np.abs(slap).max() + 1e-12), n) + 0.7 * th
    return y / (np.max(np.abs(y)) + 1e-12)


PLATE = (1.0, 1.47, 2.09, 2.56, 3.42, 4.3)


def clack(f0, t60=0.06, rng=0, exc_ms=0.8, exc_lp=6000.0, ratios=PLATE, tilt=0.7, dur=None):
    """The gun's own body answering a click: a few inharmonic plate-like modes from f0 up (the
    frame, the cylinder, the crane), each higher one quieter (tilt) and shorter. This is the
    low-mid clack that carries a click's weight (250-2k)."""
    fr = [f0 * r for r in ratios]
    gains = [tilt ** i for i in range(len(fr))]
    t60s = [t60 / (1 + 0.35 * i) for i in range(len(fr))]
    return knock(fr, t60s, gains, rng=rng, exc_ms=exc_ms, exc_lp=exc_lp, dur=dur)


def damp(x, t60, start=0.0):
    """Shorten a ring: exponential damping to t60 s after `start` s."""
    t = np.arange(len(x)) / SR
    return x * np.exp(-6.9078 * np.maximum(t - start, 0) / t60)


def onsets_ms(y, sr=SR):
    return fx.onsets(fx._mono(y), sr)


def env2(y):
    """The brief's 2 ms RMS envelope (6.2's onset detector), dB."""
    m = fx._mono(y)
    n = max(1, int(.002 * SR))
    return 10 * np.log10(np.convolve(m ** 2, np.ones(n) / n, "same") + 1e-20)


def fin(y, end_db=-80.0):
    """fx.finish on a copy padded with 60 ms of silence. (Workaround: fx.finish is not idempotent:
    on a signal whose decay already ends within its fade length of the end it takes its 'never
    decays' branch, and when the last sample is digital silence that branch's gain curve explodes
    (+16 dB per ... up to 10^6): a second finish() after match_ref turned a -0.3 dBFS file into
    +13 dBFS. Padding first always takes the normal branch.)"""
    return fx.finish(fx.pad(y, len(y) + int(.06 * SR)), SR, end_db=end_db, keep_start=True)


def bands_of(y, sr=SR):
    """The brief's five band shares (%), whole-file power spectrum (6.1)."""
    m = fx._mono(y)
    S = np.abs(np.fft.rfft(m * np.hanning(len(m)))) ** 2
    f = np.fft.rfftfreq(len(m), 1 / sr)
    T = S.sum() + 1e-20
    return np.array([100 * S[(f >= lo) & (f < hi)].sum() / T for lo, hi in
                     [(0, 80), (80, 250), (250, 2000), (2000, 6000), (6000, sr)]])


# the rows' band targets (80-250, 250-2k, 2-6k, >6k: the middle of each range, brief 2 B)
MECH_BANDS = (12.0, 47.0, 32.0, 5.0)
HEAVY_BANDS = (17.0, 47.0, 30.0, 4.0)
FLOOR_BANDS = (24.0, 50.0, 17.0, 3.0)
HAND_BANDS = (15.0, 55.0, 25.0, 3.0)


def autoeq(y, rel, target, tries=6, limit_db=8.0):
    """Voice the file toward its row's band shares as heard after mastering (the in-memory chain:
    its droop takes some of the top): four broad filters (a peak at 160 Hz, a wide peak at 800 Hz,
    a peak at 3.5 kHz, a shelf at 7 kHz), each moved by half the share's error in dB per pass, at
    most +-limit_db. A fine correction on a sound already built near its voice."""
    gains = np.zeros(4)
    tg = np.asarray(target, float)
    out = y
    for _ in range(tries):
        out = fx.eq(y, SR, [("peak", 160, gains[0], 0.9), ("peak", 800, gains[1], 0.45),
                            ("peak", 3500, gains[2], 0.7), ("hs", 7000, gains[3])])
        p, psr = fx.preview(fx.normalize(out, -1.0), SR, rel, exact=False)
        b = bands_of(p, psr)[1:]
        err = 10 * np.log10(np.maximum(tg, 0.3) / np.maximum(b, 0.3))
        if np.all(np.abs(err) < 0.8):
            break
        gains = np.clip(gains + 0.6 * err, -limit_db, limit_db)
    return out


def drive(y, rel, hit_ms, crest, win=(1.0, 10.0), tries=12, mode="both", margin_db=1.0):
    """Drive y to crest100 <= crest (fx.limit_to_crest) and keep the main hit at hit_ms the loudest
    moment of the 2 ms envelope (the reload sync detector's 'main onset') AS MASTERED (the chain's
    droop takes more off a bright click than off a dull knock): if anything outside the hit's
    window (hit -1 .. +10 ms) comes within margin_db of it, everything outside the window is turned
    down 1.5 dB before the drive and it is driven again."""
    n = len(y)
    t = np.arange(n) / SR * 1000
    w = np.ones(n)
    a, b = hit_ms - win[0], hit_ms + win[1]
    ramp = np.clip(np.minimum(t - (a - 1), (b + 2) - t), 0, 1)          # 1 inside, 1 ms ramps
    out = None
    for i in range(tries):
        yy = fx.normalize(y * w, -1.0)
        out = fx.limit_to_crest(yy, SR, crest, ceiling_db=-1.0, mode=mode) if crest else yy
        p, psr = fx.preview(out, SR, rel, exact=False)
        e = env2(p) if psr == SR else 10 * np.log10(np.convolve(p ** 2, np.ones(int(.002 * psr)) / int(.002 * psr), "same") + 1e-20)
        tt = np.arange(len(e)) / psr * 1000
        inside = (tt >= a - 2) & (tt <= b)
        if tries == 1 or not (~inside).any() or e[inside].max() >= e[~inside].max() + margin_db:
            return out
        w = w * (ramp + (1 - ramp) * fx.undb(-1.5))
    warnings.warn("drive %s: the hit at %.1f ms is not the envelope's peak by %.1f dB" % (rel, hit_ms, margin_db))
    return out


def shape_env(n, shape):
    """A gain curve from (t s, dB) breakpoints, linear in dB between them, held after the last."""
    t = np.arange(n) / SR
    ts, ds = zip(*shape)
    return fx.undb(np.interp(t, ts, ds))


def level(y, rel, at_ms=2.5, ceiling_db=-0.8, shape=None, end_db=-80.0, win0=1.0, max_gr=None, tol=0.2, iters=8):
    """The mix rule without letting the limiter shape the sound (it replaces fx.match_ref here): gain
    y, brickwall-limit it at ceiling_db if the gain needs it, THEN (so the limiter cannot square them
    off) restore a late hit's approach to its own level re the peak (the limiter took gr dB off the
    hit, not off the approach) and apply the release `shape` ((t, dB) breakpoints), finish (fin), and
    judge the exact mastered preview (Mmax, E1's Lbar). The gain is searched (secant) to the
    reference within tol; max_gr caps the limiting (the miss is then accepted, inside the brief's
    1.5 dB). The decoded render's peak is held <= -0.35 dBFS (Vorbis overshoot; brief 1.1 step 1:
    <= -0.3). Returns (y, report: judge_level + gain_db, limit_gr_db, render_peak)."""
    base = fx.peak_db(y)

    def make(g):
        z = fx.gain(y, g)
        gr = max(0.0, base + g - ceiling_db)
        if gr > 0:
            z = fx.limit(z, SR, ceiling_db, release_ms=15.0)
            if at_ms > 5:
                i = int((at_ms - win0 - 0.5) / 1000 * SR)
                xf = np.clip((np.arange(len(z)) - i) / (0.0005 * SR), 0, 1)
                z = z * (fx.undb(-min(gr, 6.0)) * (1 - xf) + xf)      # (the limiter trims a click's spike: at most 6 dB of it is level)
        if shape:
            z = z * shape_env(len(z), shape)
        return fin(z, end_db), gr

    g, hist, best = ceiling_db - base, [], None
    for _ in range(iters):
        if max_gr is not None:
            g = min(g, ceiling_db - base + max_gr)
        z, gr = make(g)
        p, psr = fx.preview(z, SR, rel)
        rep = fx.judge_level(p, rel, psr)
        rep.update(gain_db=g, limit_gr_db=gr, limited=gr > 0)
        if best is None or abs(rep["miss_db"]) < abs(best[1]["miss_db"]) - 0.05:
            best = (z, rep)
        if abs(rep["miss_db"]) <= tol or (max_gr is not None and gr >= max_gr - 1e-6 and rep["miss_db"] < 0):
            break
        hist.append((g, rep["miss_db"]))
        s = 1.0
        if len(hist) >= 2 and abs(hist[-1][0] - hist[-2][0]) > 1e-3:
            s = float(np.clip((hist[-1][1] - hist[-2][1]) / (hist[-1][0] - hist[-2][0]), 0.15, 1.2))
        g = g - rep["miss_db"] / s
    z, rep = best
    rp = fx.peak_db(fx.roundtrip(z, SR))
    for _ in range(5):
        if rp <= -0.35 and rep["peak"] <= -0.1:
            break
        z = fx.gain(z, min(-0.4 - rp, -0.15 - rep["peak"], -0.05))
        p, psr = fx.preview(z, SR, rel)
        rep = dict(rep, **fx.judge_level(p, rel, psr))
        rp = fx.peak_db(fx.roundtrip(z, SR))
    rep["render_peak"] = rp
    return z, rep


def post(y, rel, hit_s=0.0, at_ms=None, crest=None, hp=100.0, eq=None, bands=None, end_db=-80.0, mode="both",
         win=(1.0, 10.0), margin_db=1.0, dominate=True, ceiling_db=-0.8, shape=None, max_gr=None, crest_min=None):
    """The finishing chain every event shares. y has its main hit at hit_s. The low cut (the row's
    <80 Hz cap), optional EQ, the hit moved to at_ms (the script's hit_at; 2.5 ms for the events
    fired at 0, so the sync detector sees it start after silence), the voicing toward the row's
    bands (autoeq), the drive to a crest100 keeping the hit on top (drive; the approach before a
    late hit is kept at its own level re the peak, not driven up with the rest, so the hit still
    rises >= 10 dB out of it), a natural end (fin), and the mix rule (match_ref on the exact mastered
    preview: Mmax of the file it replaces, E1's Lbar for the bass-compensated ones). If the level
    needs the limiter to take more than 1 dB off the peaks, the drive is made denser (crest - 1 dB,
    up to 3 times). Returns (y, report)."""
    y = fx.highpass(y, SR, hp, 4)
    if eq:
        y = fx.eq(y, SR, eq)
    at_ms = 2.5 if at_ms is None else at_ms
    d = at_ms / 1000 - hit_s
    y = fx.shift(y, SR, d) if d >= 0 else y[int(-d * SR):]
    if at_ms < 5:
        # the sync detector needs the hit to rise out of silence: >= 1.5 ms of it before the first
        # layer (a layer whose own hit comes a little later than the main one's keeps its offset)
        lead = np.argmax(np.abs(y) > 1e-3 * np.max(np.abs(y))) / SR
        if lead < 0.0015:
            y = fx.shift(y, SR, 0.0015 - lead)
            at_ms += 1000 * (0.0015 - lead)
    if bands:
        y = autoeq(y, rel, bands)
    y0 = fx.normalize(y, -1.0)
    rep = None
    if crest is None:
        crests = [None]
    else:
        lo = crest - 3.0 if crest_min is None else crest_min
        crests = [c for c in (crest, crest - 1.0, crest - 2.0, crest - 3.0) if c >= lo - 1e-6]
    for c in crests:
        y = drive(y0, rel, at_ms, c, win=win, mode=mode, margin_db=margin_db, tries=12 if dominate else 1)
        if at_ms > 5:
            # the approach keeps its designed level re the peak (both are normalised to -1 dBFS)
            i = int((at_ms - win[0] - 0.5) / 1000 * SR)
            xf = np.clip((np.arange(len(y)) - i) / (0.0005 * SR), 0, 1)
            y = y0 * (1 - xf) + y * xf
        if bands:
            y = fx.normalize(autoeq(y, rel, bands, tries=4, limit_db=6.0), -1.0)
        y = fin(y, end_db)
        y, rep = level(y, rel, at_ms, ceiling_db, shape, end_db, win[0], max_gr)
        rep["crest_set"] = c
        # dense enough when the level is met with the limiter only trimming the first spikes of the
        # hit (on a click, even 10 dB of peak limiting with a 15 ms release leaves crest100 at 10-12)
        if crest is None or (abs(rep["miss_db"]) <= 0.4 and rep.get("limit_gr_db", 0.0) <= 12.0):
            break
    return y, rep


def build_all(builders, gen, out_dir, only=None, verbose=True):
    """Run each builder (name -> fn(kit) -> (signal, crest, post kwargs)), finish and level it,
    write it (unmastered Ogg q6, 48 kHz) to out_dir/<name>.ogg, and dump the credits."""
    kit = Kit(gen)
    reports = {}
    for name, fn in builders.items():
        kit.output = name
        y, kw = fn(kit)
        if only and name not in only:
            continue
        y, rep = post(y, "reload/" + name, **kw)
        path = os.path.join(out_dir, name + ".ogg")
        fx.write(path, y, SR)
        reports[name] = rep
        if verbose:
            on, main = onsets_ms(y)
            print("wrote %-24s %.3f s  peak %.2f  L %.1f (ref %.1f, miss %+.1f) crest %s lim %.1f  onsets %s main %.1f" % (
                os.path.relpath(path, os.path.dirname(HERE)) if path.startswith(os.path.dirname(HERE)) else path,
                len(y) / SR, fx.peak_db(y), rep["L"], rep.get("L_ref", float("nan")), rep["miss_db"], rep.get("crest_set"), rep.get("limit_gr_db", 0.0),
                ",".join("%.0f" % o for o in on[:6]), main))
    if not only:
        kit.dump()
    return reports


def cli(builders, gen):
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=OUT, help="output folder (default audio/reload)")
    ap.add_argument("--only", nargs="*", help="build only these names (no credits dump)")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    build_all(builders, gen, a.out, a.only)


# ======================================================================== the .357's sounds

GIZ = "foley/metal_legs_guns_and_gizmos.wav"
TACK = "foley/mechanical_tack.wav"
LOCK = "foley/342618_spacejoe_lock_1_close_lock_3.wav"
KNOB = "foley/metal_rotary_knob.wav"
RING = "metal/ringing_light_metal_piece_on_hard_floor.wav"
KEYS = "foley/keys_shaking_gs.wav"
PILL = "foley/pill_bottle_shake_once_gs.wav"
ANVIL = "metal/cuts/wws_blacksmith8217sanvil_cut02.wav"
LOG = "wood/cuts/hollow_log_knocking_gs_cut03.wav"


def click(k, t, p, use, dur=0.06, t60=None, hp=300):
    return k.cut(GIZ, t, dur, use, p=p, hp=hp, t60=t60)


def rv_open(k):
    g = np.random.default_rng(101)
    latch = k.cut(TACK, 0.109, 0.12, "the thumbpiece's latch click", p=0.8, hp=400, t60=0.08)
    tick0 = click(k, 9.398, 0.7, "the latch's attack click", t60=0.03)
    L = [(latch, 0.0, 0.0), (tick0, 0.0, -4.0), (clack(720, 0.08, rng=g), 0.0, 0.0),
         (clack(1380, 0.05, rng=g), 0.0, -4.0), (knock([210, 330], [0.03, 0.02], rng=g), 0.0, -8.0)]
    # the crane swings out, the cylinder free-spins on its oiled ratchet: a run of ticks, fast at
    # first and slowing, fading (a light ratchet whirr under them so the run is one motion)
    t, dt, i = 0.016, 0.009, 0
    while t < 0.215:
        lv = -4.0 - 65.0 * (t - 0.016) + g.uniform(-1.5, 1.5)
        tk = k.cut(KNOB, [6.056, 3.110, 6.292][i % 3], 0.04, "the cylinder's free-spinning ticks",
                   p=g.uniform(1.15, 1.3), hp=900, t60=0.025)
        L.append((tk, t, lv))
        L.append((clack(1650 + 90 * (i % 3), 0.03, rng=g), t, lv - 5))
        t += dt * g.uniform(0.85, 1.15)
        dt *= 1.13
        i += 1
    L.append((scrape(0.26, 900, 3500, rng=g, grain=140, rough=0.7,
                     curve=[(0, 0), (0.008, 1.0), (0.1, 0.7), (0.17, 0.3), (0.2, 0.12), (0.24, 0.03), (0.26, 0)]), 0.008, -2))
    L.append((scrape(0.24, 350, 1300, rng=g, grain=90, rough=0.5,
                     curve=[(0, 0), (0.01, 1.0), (0.1, 0.6), (0.18, 0.15), (0.22, 0.04), (0.24, 0)]), 0.01, -6))
    # the crane's stop knock
    stop = k.cut(ANVIL, 0.0, 0.2, "the crane's stop knock (steel)", p=0.6, hp=300, t60=0.07)
    L.append((stop, 0.09, -9))
    L.append((clack(470, 0.06, rng=g), 0.09, -10))
    # the latch click stays on top (drive: >= 2 dB over everything after it on the 2 ms envelope);
    # after the limiter the ticks die away over the last 100 ms instead of being cut
    shp = [(0, 0), (0.15, 0), (0.2, -6), (0.25, -22), (0.29, -45), (0.31, -60)]
    return fx.mix(L, SR), dict(hit_s=0.00125, crest=9.5, crest_min=8.5, bands=MECH_BANDS, win=(1.0, 12.0), margin_db=2.0,
                               shape=shp, max_gr=12.0)


def rv_eject(k):
    g = np.random.default_rng(102)
    # the palm on the rod: flesh smack, the rod and star's steel clack
    L = [(smack(g, body=190), 0.0, -4.0),
         (k.cut(ANVIL, 0.0, 0.25, "the ejector rod and star struck (steel)", p=1.0, hp=500, t60=0.06), 0.0, -4.0),
         (clack(900, 0.07, rng=g), 0.0, 0.0), (clack(1650, 0.05, rng=g), 0.0, -5.0),
         (knock([230, 360], [0.035, 0.025], rng=g), 0.0, -3.0),
         (click(k, 4.813, 0.6, "the rod's strike click", dur=0.08, t60=0.04), 0.0, -1.0)]
    # six cases sliding off the star: ONE continuous brass jingle starting with the strike, its mass
    # in 10-80 ms (the partial reload drops every case 12-50 ms after the strike, the empty one
    # 12-170 ms), decaying through 170 ms (no late swell: the keys cut starts on its main shake and
    # the pill-bottle cut stops before its second shake)
    cps = [1.834, 0.449, 1.416, 0.798, 2.659, 1.555, 0.349, 1.341, 0.529, 3.158]
    t, i = 0.004, 0
    while t < 0.18:
        lv = 0.0 - 60.0 * max(0.0, t - 0.11) + g.uniform(-1.5, 1.5)
        jin = k.cut(KEYS, cps[i % len(cps)], 0.1, "the six cases sliding off the star (jingle)",
                    p=g.uniform(0.4, 0.5), hp=500, lp=5500, search=0.01, t60=0.07)
        L.append((jin, t, lv))
        t += g.uniform(0.008, 0.014)
        i += 1
    L.append((k.cut(PILL, 0.319, 0.095, "the cases rattling off the star", p=0.75, hp=500), 0.008, -8.0))
    for i, t in enumerate([0.010, 0.022, 0.035, 0.05, 0.068, 0.09]):
        L.append((ring(2500 + 130 * i, 0.12, rng=g), t, -9.0 - (i % 3) - 0.6 * i))
    # after the limiter: let the jingle decay so the file is well under the next sound (pouch, -14 dB)
    # by 0.21 s (the partial reload's gap) and ends by about 0.25 s
    shp = [(0, 0), (0.15, 0), (0.18, -5), (0.21, -13), (0.25, -40), (0.28, -60)]
    return fx.mix(L, SR), dict(hit_s=0.001, crest=8.5, crest_min=8.0, bands=MECH_BANDS, win=(1.0, 250.0),
                               shape=shp, max_gr=12.0)


def rv_pouch(k):
    g = np.random.default_rng(103)
    L = [(rustle(0.22, g, lo=300, hi=5500, rate=110, a=0.02), 0.0, 0.0),
         (knock([220, 340], [0.04, 0.03], rng=g, exc_ms=3, exc_lp=1500), 0.12, -6.0),
         (k.cut(LOG, 0.0, 0.09, "the speedloader's polymer body knocking in the pocket", p=1.6, hp=400, t60=0.05), 0.12, -3.0),
         (clack(1250, 0.025, rng=g), 0.12, -10.0),
         (k.cut(PILL, 0.486, 0.12, "the loader's six rounds shifting", p=0.9, hp=700), 0.135, -9.0),
         (rustle(0.16, g, lo=400, hi=6000, rate=140, a=0.01, curve=[(0, 0), (0.01, 1), (0.05, 0.6), (0.16, 0)]), 0.19, -5.0)]
    # after the limiter: the hand leaves the pocket, the rustle dies away over 80-100 ms
    shp = [(0, 0), (0.2, 0), (0.25, -8), (0.3, -22), (0.35, -60)]
    return fx.mix(L, SR), dict(hit_s=0.0, at_ms=0.5, crest=9.0, crest_min=9.0, bands=HAND_BANDS, dominate=False,
                               shape=shp, max_gr=12.0)


def rv_insert(k):
    g = np.random.default_rng(104)
    L = [(click(k, 16.540, 0.7, "a nose ticking on the cylinder face", t60=0.03), 0.0, 0.0),
         (ring(3800, 0.06, rng=g), 0.0, -7.0), (clack(800, 0.05, rng=g), 0.0, -2.0), (clack(1500, 0.03, rng=g), 0.0, -6.0),
         (knock([240, 380], [0.035, 0.025], rng=g), 0.0, -4.0)]
    for t, lv, tt in [(0.012, -7.0, 5.850), (0.022, -9.0, 18.338)]:
        L += [(click(k, tt, 0.7, "the other noses ticking on the face", t60=0.025), t, lv),
              (clack(820 + 40 * lv, 0.03, rng=g), t, lv - 4)]
    L.append((scrape(0.11, 1800, 6000, rng=g, grain=250, rough=0.7, a=0.012, r=0.05), 0.026, -10.0))
    L.append((k.cut(PILL, 0.319, 0.095, "the rounds wiggling into the chambers", p=1.1, hp=800), 0.03, -15.0))
    L.append((k.cut(LOG, 0.0, 0.09, "the loader's body meeting the cylinder face", p=1.5, hp=400, t60=0.06), 0.13, -9.0))
    L.append((clack(1100, 0.05, rng=g), 0.13, -12.0))
    L.append((knock([260, 420, 980], [0.09, 0.07, 0.05], rng=g), 0.13, -13.0))
    # after the limiter: the loader's knock at 0.13 s decays over 50-60 ms instead of being cut
    shp = [(0, 0), (0.145, 0), (0.18, -10), (0.22, -28), (0.26, -60)]
    return fx.mix(L, SR), dict(hit_s=0.0012, crest=9.0, crest_min=9.0, bands=MECH_BANDS, shape=shp, max_gr=12.0)


def rv_twist(k):
    g = np.random.default_rng(105)
    H = 0.02
    L = [(scrape(0.022, 1500, 5000, rng=g, grain=200, a=0.006, r=0.004), 0.0, -22.0),
         (k.cut(KNOB, 6.292, 0.06, "the knob's detent click", p=1.0, hp=500, t60=0.04), H, 0.0),
         (clack(1250, 0.05, rng=g), H, -2.0), (click(k, 1.447, 0.75, "the detent's click", t60=0.02), H, -6.0),
         (knock([250, 400], [0.03, 0.02], rng=g), H, -7.0)]
    for i, t in enumerate([0.040, 0.0415, 0.043, 0.0445, 0.046, 0.048]):
        L.append((ring(3300 + 110 * i, 0.07, rng=g), t, -10.0 - 0.5 * i))
    L.append((clack(650, 0.05, rng=g), 0.040, -9.0))
    return fx.mix(L, SR), dict(hit_s=H + 0.001, at_ms=20.0, crest=10.0, bands=MECH_BANDS)


def rv_close(k):
    g = np.random.default_rng(106)
    H = 0.04
    L = [(scrape(0.042, 1200, 4000, rng=g, grain=100, a=0.01, r=0.004), 0.0, -20.0),
         (k.cut(KNOB, 3.110, 0.04, "the cylinder ticking round as it closes", p=1.2, hp=900, t60=0.015), 0.008, -18.0),
         (k.cut(KNOB, 6.056, 0.04, "the cylinder ticking round as it closes", p=1.2, hp=900, t60=0.015), 0.022, -16.0),
         (k.cut(ANVIL, 0.0, 0.2, "the crane latching (steel)", p=1.25, hp=500, t60=0.05), H, -2.0),
         (k.cut(TACK, 0.109, 0.1, "the crane's latch snapping", p=0.9, hp=400, t60=0.06), H, -2.0),
         (clack(820, 0.07, rng=g), H, 0.0), (knock([240, 380], [0.03, 0.02], rng=g), H, -8.0),
         (click(k, 7.136, 0.8, "the cylinder stop dropping into its notch", t60=0.02), H + 0.016, -10.0),
         (clack(1700, 0.03, rng=g), H + 0.016, -14.0)]
    return fx.mix(L, SR), dict(hit_s=H + 0.001, at_ms=40.0, crest=10.0, bands=MECH_BANDS)


def roll(k, dur, rng, p=0.8, use="rolling"):
    """A small piece rolling and rattling to rest: the recorded pill-bottle rattle (its grains, not
    synthetic clicks), pitched, its level falling and its grains thinning out."""
    x = k.cut(PILL, 0.319, 0.28, use, p=p, hp=700, search=0.005)
    n = int(dur * SR)
    x = fx.pad(x, n)[:n]
    return x * fx.pad(fx.env([(0, 1), (dur * 0.4, 0.45), (dur * 0.75, 0.12), (dur, 0)], dur, SR), n)


def rv_case(k):
    g = np.random.default_rng(107)
    L = [(damp(k.cut(RING, 6.426, 0.3, "the .38 case's tink on the ground", p=0.42, hp=600), 0.3), 0.0, 0.0),
         (clack(520, 0.03, rng=g), 0.0, -3.0), (knock([900, 1400], [0.02, 0.015], rng=g), 0.0, -6.0),
         (knock([190, 320], [0.03, 0.02], rng=g), 0.0, -5.0),
         (damp(k.cut(RING, 5.174, 0.2, "the case bouncing", p=0.45, hp=600), 0.2), 0.11, -8.0),
         (clack(560, 0.02, rng=g), 0.11, -14.0),
         (damp(k.cut(RING, 5.123, 0.15, "the case bouncing", p=0.47, hp=600), 0.15), 0.19, -14.0),
         (roll(k, 0.2, g, p=1.1, use="the case rolling to rest"), 0.21, -17.0)]
    return fx.mix(L, SR), dict(hit_s=0.0012, crest=10.0, bands=FLOOR_BANDS)


def rv_drop(k):
    g = np.random.default_rng(108)
    L = [(k.cut(LOG, 0.0, 0.09, "the empty loader's hollow clack on the ground", p=1.4, hp=300), 0.0, 0.0),
         (clack(600, 0.04, rng=g), 0.0, -4.0), (knock([180, 300], [0.03, 0.02], rng=g), 0.0, -6.0),
         (k.cut(LOG, 0.0, 0.09, "the loader bouncing", p=1.5, hp=300), 0.10, -8.0),
         (clack(640, 0.03, rng=g), 0.10, -12.0),
         # the loader rocking to rest on its rim: a low continuous rattle bed (its alloy star and the
         # knob loose in it) so the envelope never gates to silence between the knocks
         (roll(k, 0.34, g, p=0.7, use="the loader's star and knob rattling as it rocks"), 0.012, -21.0)]
    # the rocking: varied recorded knocks (log and the metal piece at different cut points and
    # pitches), jittered in time and level, slowing down
    cuts = [(LOG, 0.0, 1.25), (RING, 5.337, 0.55), (LOG, 0.0, 1.6), (RING, 6.127, 0.6), (LOG, 0.0, 1.35)]
    t = 0.155
    for i, (src, ct, p) in enumerate(cuts):
        t += 0.045 - 0.006 * i + g.uniform(-0.006, 0.006)
        lv = -12.0 - 2.6 * i + g.uniform(-1.5, 1.5)
        if src == LOG:
            x = k.cut(LOG, 0.0, 0.08, "the loader rocking on its rim", p=p * g.uniform(0.95, 1.05), hp=400, t60=0.03)
        else:
            x = damp(k.cut(RING, ct, 0.08, "the loader's alloy rim ticking as it rocks", p=p, hp=600), 0.04)
            lv -= 3.0
        L.append((x, t, lv))
    return fx.mix(L, SR), dict(hit_s=0.0012, crest=10.0, bands=FLOOR_BANDS, shape=[(0, 0), (0.26, 0), (0.31, -15), (0.35, -38), (0.38, -60)])


MAKERS = {"revolver_open": rv_open, "revolver_eject": rv_eject, "revolver_pouch": rv_pouch,
          "revolver_insert": rv_insert, "revolver_twist": rv_twist, "revolver_close": rv_close,
          "revolver_case": rv_case, "revolver_drop": rv_drop}


if __name__ == "__main__":
    cli(MAKERS, "reload_revolver")
