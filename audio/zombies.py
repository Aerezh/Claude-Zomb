#!/usr/bin/env python3
"""
Zombie and Shade vocals, remade in the PS2 style (brief section 2.G): processed human performances
at the core (recorded growls, groans and grunts, pitched by playback rate, layered two or three deep,
saturated, voiced for a TV with chest at 80-250 Hz and an edge at 1-4 kHz), short barks instead of
5 s drones, dry (the game's Spu/Cave room is added live), mono. Synthesis only where the library has
nothing: the Shade's blink pop and drone, the whisperers' vowel formants (excited by a recorded
breath), the throat fry layers and a few bubbles.

Writes UNMASTERED 48 kHz mono .ogg files to audio/zombie/ (ps2.py masters them later at store 22050:
this generator never masters its own outputs), audio/credits/zombies.json and audio/zombie_levels.json.
Seeded: a re-run gives the same files.

    python3 audio/zombies.py [group ...]       e.g. python3 audio/zombies.py zmoan sblink

WHERE THEY PLAY (scripts/enemy.gd _vocal: play3d_pitched(Sfx.pick(group), head, vol, pitch, 0.08, dist);
Sfx.pick never repeats a variant twice in a row; the 3D distance low-pass dulls far voices, so the
identity lives at 300 Hz-4 kHz)
  walkers pitch 1.0, runners 1.08, brutes 0.85; Shade (etype "shade") idles on swhisper at 1.0.

THE EDGE (every creature voice): the 1.4-6 kHz bite is the recording's own harmonics (edge(): its clean
200-1200 Hz band overdriven, only what the drive makes above 1.4 kHz kept, two throat formant peaks),
not band noise. An earlier white-noise "rasp" layer, lifted up to 14 dB by the band fit, made the
identity band read as flat noise (1-4 kHz spectral flatness -3.2 to -4.5 dB, white noise -2.6); it is
gone, and fit_bands may now tilt a band by at most 6 dB (a voicing touch, not a lift of a noise floor).

THE SOUNDS (group, count, who plays it -> what it is now)
  zmoan_0..5    idle moan of walkers (-3 dB, 45 m) and brutes (+1 dB, pitch 0.85), on rising (-1 dB).
                1.55-2.3 s swells of 1-3 syllables, f0 70-130 Hz, an "uh/oh/aa" throat, fry, an in-drawn
                breath before one. Each variant a different performance and source:
                0 gregoryweir's zombie moan pitched -15 % over a fry undertone; 1 two syllables of a dense
                stilgar growl (monster_growls_2 cut05), the first rising, the second sagging, over an "a"
                fry; 2 a long stilgar growl as a slow "ooh" swell after a drawn-in breath; 3 a stilgar
                growl pitched -18 % with a synthetic "uh-aah" fry voice under it (-7 dB); 4 a stilgar
                growl (monster_growls_2 cut01) carved into three syllables "uh-oh-aa", the synthetic fry
                voice under it at -7 dB for the vowel shapes; 5 stilgar's beast laughter slowed to
                0.75x: a stuttering, syllabic "uh-uh-uhh".
  zsnarl_0..3   runners'/walkers' lunge snarl (+1 dB) and attack snarl (-1 dB). 0.85-1.05 s stilgar monster
                growls (pitched -4..-10 %) over a bear growl (pitched -20 %), their overdriven edge, a low
                teeth/hiss edge cut from the alligator hiss at 3-6.5 kHz (-22 dB) following the growl;
                front-loaded (falls 13-17 dB).
  zshriek_0..2  runners (pitch 1.08: idle, lunge, attack). 0.9-1.2 s harsh shrieks: 0 nick121087's CC0
                scream (0.55-1.85 s) held, a piercing-shriek whistle pitched down under it; 1 a rising
                squeal: stilgar's pig squeals pitched +35/+50 % open it and the scream's last, breaking
                0.85 s (1.9-2.75 s, no overlap with 0) rises -6 % -> +14 % out of them, whistle under it;
                2 UncleSigmund's CC0 yell pitched +40 % with the whistle. A fry layer for chest.
  zroar_0..1    brutes (pitch 0.85: idle +1 dB, attack -1 dB). 1.7-1.8 s open-vowel roars: stilgar
                growls pitched -12/-15 % over a bear growl pitched -28 %, a fry, saturated, the growl's
                overdriven edge, held up by slow compression, then a natural 0.45-0.6 s release.
  zpain_0..3    hit reactions (-3..+1 dB, 35 m; can repeat every hit). 0.45-0.65 s barks (incl. the
                exhale): stilgar's male pain grunts (cuts 01/05/03/08) pitched -21..-26 %, a fry layer
                following them, a light tanh drive on the bark, its overdriven edge added after the
                voicing, the ragged exhale after the bark; front-loaded. (A hard drive on the whole mix
                intermodulated into a noise wash at 1-4 kHz: removed.)
  zdeath_0..2   70 % of deaths (-3 dB, 40 m). 1.15-1.55 s: a creaky dying groan whose pitch falls by a
                third or more (held up by slow compression), driven and given its edge on its own,
                running into a death rattle (stilgar's pig snorts slowed to 0.5x: 15-25 Hz throat
                pulses) with a gurgle (stephan's wet slime smacks pitched -40 %, band-passed, their
                onsets softened, plus a few synthetic bubbles); the rattle is low-passed at 2.5 kHz AFTER
                the groan's drive, so no smack reaches 4-10 kHz.
  sblink_0..2   the Shade's blink pop (0 dB, 45 m, both ends of every blink), its eye flash at pitch
                0.45 (+4 dB), the sacrifice box's swallow at 0.55 (+2 dB). 1.05-1.3 s: a displaced-air
                pop (a 4 ms crack and a falling thump that ends at 200-230 Hz) running straight into an
                inhuman throb (a reversed, level-flattened stilgar growl started on its loud part and a
                ring-modulated harmonic drone with a weak fundamental, pulsed at 6-8.5 Hz, the pulse
                fading in over the first 0.25 s so the throb holds under the decaying pop). One attack:
                no hole after the pop, no second hit. At 0.45x the pulse slows to 3-4 Hz and the body sits
                at 90-250 Hz (<80 Hz 1-8 %): a deep pulse, not a rumble.
  swhisper_0..3 the sacrifice box whispering (pitch 0.6-0.7, -8/-2 dB) and the Shade's idle voice
                (pitch 1.0, -3 dB, 45 m). 1.5-2.15 s garbled half-speech: two whisperers (ezwa's recorded
                heavy breathing, level-flattened, through moving vowel formants; sibilants; plosives
                band-limited to 1.5-6 kHz at about the voiced level; random syllables, no words), one
                played backwards, over a recorded breath; high-passed at 300 Hz, 2-6 kHz kept so the
                0.6-0.7x copies stay whispery.
  shiss_0..1    the Shade's stare/lunge hiss (+2 dB, 30 m). 1.1-1.2 s: a synthetic throat hiss (shaped
                noise with throat formants at 2.6/4.6/7 kHz and a 19-23 Hz flutter) over the alligator
                hiss and gregoryweir's dragon wheeze pitched +25 %, rounded by a tanh drive (the old hiss
                is dense; the drive replaces a 3-4 dB limiter pass that flattened the onset).

THE CHAIN (master_shape, every file): band fit to the brief's windows (a smooth zero-phase EQ, flat
per band with soft steps at the edges, at most 6 dB, judged on the chain's in-memory preview), trim
and a natural end (finish), the peak-to-loudness ratio the mix rule needs (fit_crest: plain files aim
their peak near the top of the reference's window; E1 files 1.2 dB above its floor, and at most 2
light transient passes, so the body after a pop is never carved out), the first-100 ms peaks of
swells limited to the row's crest100 (tame_onset), a second band fit of at most 2 dB, then the mix
rule on the exact mastered preview (fx.match_ref; the peak window and the end rule re-checked: a peak
over the window is limited, one under it gets one light onset sharpening).

TARGETS MISSED ON PURPOSE (ps2check on mastered copies; every HARD check passes on all 31 files):
  - reverb "dry" (most files flagged): the check counts any >= 6 dB rise of the 10 ms envelope after
    t20 as an echo bump; here they are syllables, glottal-fry, growl and rattle pulses and the Shade's
    throb pulse. No file carries a baked room or a discrete echo.
  - zdeath_0/1/2 t20 (300-900): creaky voice: the fry's glottal pulses swing the 5 ms envelope
    10-15 dB, so the first trough after the peak reads as the -20 dB point (on 20/50 ms envelopes the
    groan holds 0.4-1.3 s).
  - band shares the sources cannot reach without lifting a noise floor more than 6 dB (the old fit
    reached them by +13..+24 dB lifts of noise): zshriek_0/2 80-250 Hz 0.3-0.4 % (3-12; the scream and
    yell recordings have no chest, the old shrieks had 0.0 %); zshriek_1 >6k under 1 % (1-6; the pig
    squeals and the scream's end are dark); zroar_0 2-6k 4-5 % (5-15); zdeath_1 2-6k about 3 % (3-12);
    zsnarl_1 80-250 28 % and 2-6k 7 % (10-28 / 8-20; monster_growls cut06 is the darkest growl);
    swhisper_2 >6k 3 % (5-15; the recorded breath has little above 6 kHz, more air turned it to hiss).
  - edge misses of a few ms or tenths of a dB, left as they are: zshriek_0 t20 about 920 ms (900),
    attack of a snarl/pain bark a few ms under 10 / 5 ms where the recording hits at once, sblink
    crest100 8.0-8.9 (8-13) after E1's lower full-range level, zdeath_1 crest100 about 13 (9-13).
  - 1-4 kHz spectral flatness (not a brief target, an independent check's tell): most creature files
    now -5 to -12 dB (old remake -3.2 to -4.5); zshriek_0, zroar_1, the snarls and zmoan_0 sit at -4.5
    to -5.7 because the brief's 2-6 kHz windows tilt the spectrum: the source recordings alone, EQ'd
    into the same windows, measure -4.0 to -6.3 (growls cut01/02, the moan, pain cut01). The Shade's
    hiss, whispers and blink air are noise by design (the recorded alligator hiss and breath measure
    -4.7 to -4.9).

SOURCES (lib/; every use is listed per output in audio/credits/zombies.json)
  stilgar (PD): monster_growls, monster_growls_2, male_pain_grunts, man_grunts_like_pig, beast_laughter
  gregoryweir (PD): zombie_moan, dragon_wheeze;  U.S. Fish and Wildlife Service (PD): alligatorhiss
  Shizhao (CC BY 3.0): bear_growl;  stephan (PD): piercing_shriek, slime_wet_smacking
  ezwa (PD): heavy_breathing_2 (the whisperers' breath)
  nick121087 (CC0): demonic woman scream;  UncleSigmund (CC0): "ahhh" yell (both wordless)
The synthetic fry voice is the formant model of screams.py's render_voice, copied below (_render_voice)
so this generator does not depend on a module it does not own.

LEVELS: each file meets the brief's mix rule against the file it replaces (E2: Mmax; sblink E1 on
Lbar, about 1.5-1.9 dB lower full-range Mmax than the bass-heavy old blinks). OFFSET holds deliberate
settings (dB re parity) for swhisper: the old files span 2.8 dB (Mmax -12.9 .. -15.7), more than the
brief's 2 dB group spread allows; the settings pull the group in (the measured result is in
zombie_levels.json). zombie_levels.json (the old integrated-loudness targets) is superseded by the mix
rule and is rewritten here as a record of the new levels.
"""
import json
import os
import sys
import warnings

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True

import numpy as np

import ps2fx as fx

SR = fx.SR
OUT = os.path.join(fx.AUDIO, "zombie")
GROUPS = {"zmoan": 6, "zsnarl": 4, "zshriek": 3, "zroar": 2, "zpain": 4, "zdeath": 3,
          "sblink": 3, "swhisper": 4, "shiss": 2}
LEVELS = os.path.join(fx.AUDIO, "zombie_levels.json")
cr = fx.Credits("zombies")



# ------------------------------------------------------------------ sources

def src(name, out, use, start=None, end=None):
    """A lib recording at SR, mono, peak 1, recorded in the credits for `out`."""
    x, _, _ = cr.load(name, output="audio/zombie/%s.ogg" % out, use=use, start=start, end=end, sr=SR, quiet=True)
    x = x - np.mean(x)
    return x / (np.max(np.abs(x)) + 1e-12)


# ------------------------------------------------------------------ the formant voice model
# A copy of render_voice / seg / VOWELS from screams.py (owned by the screams generator; copied so
# this generator does not depend on it): a glottal pulse train with jitter, shimmer, vibrato, pressed
# phonation and an optional sub-octave fry pulse, through five moving formant resonators, at 44.1 kHz.

VSR = 44100
VOWELS = {
    "a": ([880, 1280, 2700, 3500, 4500], [110, 120, 170, 250, 320]),
    "o": ([570, 920, 2550, 3400, 4300], [90, 100, 160, 240, 320]),
    "u": ([390, 880, 2350, 3300, 4200], [80, 100, 160, 240, 320]),
    "e": ([640, 1760, 2620, 3500, 4400], [90, 110, 160, 240, 320]),
    "i": ([340, 2250, 2950, 3600, 4500], [70, 120, 170, 250, 320]),
    "n": ([290, 1100, 2300, 3300, 4300], [60, 350, 350, 350, 420]),
    "l": ([380, 1050, 2650, 3400, 4300], [80, 140, 200, 260, 320]),
}


def _vseg(dur, ph, f0, amp, breath=0.08):
    return {"dur": dur, "ph": ph, "f0": f0, "amp": amp, "breath": breath}


def _smooth_noise(n, rate, rng):
    k = max(2, int(n / VSR * rate) + 2)
    pts = rng.uniform(-1, 1, k)
    return np.interp(np.linspace(0, k - 1, n), np.arange(k), pts)


def _render_voice(segments, rng, crack_prob=0.25, rough_amt=0.22, jitter_amt=0.012, vib_amt=0.028, vib_rate=None,
                  tp=0.32, tn=0.12, subharm=0.0):
    """segments: dicts {dur, ph, f0, amp, breath}; values are targets reached at the END of each
    segment (linear glide). Same rng draws in the same order as screams.render_voice."""
    from scipy.signal import butter, lfilter, sosfilt
    times = [0.0]
    for s in segments:
        times.append(times[-1] + s["dur"])
    n = int(times[-1] * VSR)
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


def synth_voice(segs, rng, **kw):
    """The formant voice at SR, peak 1."""
    segs = list(segs[:-1]) + [tuple(segs[-1][:4]) + (0.0,)]      # no breath left hanging at the end
    y, _ = _render_voice([_vseg(*s) for s in segs], rng, **kw)
    y = fx.resample(y, VSR, SR)
    return y / (np.max(np.abs(y)) + 1e-12)


# ------------------------------------------------------------------ processing

def voice(x, hp=70, chest=(170, 3.0), presence=(2400, 3.0), lp=8500, drive=6.0, kind="tanh", wet=1.0, post_hp=None):
    """The era's voicing for a creature voice: high-pass the rumble, chest at 150-200 Hz, presence
    at 2-3 kHz, a low-pass, then tanh saturation (keeps the peak); post_hp high-passes again after
    the saturation (asymmetric drive leaves an envelope-following offset: low-frequency thump)."""
    y = fx.highpass(x, SR, hp, order=2)
    if chest:
        y = fx.peak(y, SR, chest[0], chest[1], q=0.8)
    if presence:
        y = fx.peak(y, SR, presence[0], presence[1], q=0.9)
    if lp:
        y = fx.lowpass(y, SR, lp, order=2)
    if drive:
        y = fx.saturate(y, drive, kind, mix=wet)
    if post_hp:
        y = fx.highpass(y, SR, post_hp, order=2)
    return y


def env_follow(x, ms=25.0):
    e = fx.follow(x, SR, 3.0, ms)
    return e / (np.max(e) + 1e-12)


def fry(dur, f0, vowel, rng, follow=None, sub=0.8):
    """A synthetic vocal-fry layer: an irregular low pulse voice with a vowel throat; optionally
    following another sound's envelope."""
    segs = [(0.03, vowel, f0 * 0.9, 0.0, 0.2), (0.08, vowel, f0, 1.0, 0.25), (dur - 0.16, vowel, f0 * 0.92, 1.0, 0.3),
            (0.05, vowel, f0 * 0.8, 0.0, 0.3)]
    y = synth_voice(segs, rng, crack_prob=0.0, rough_amt=0.6, jitter_amt=0.06, vib_amt=0.02, vib_rate=4.0,
                    tp=0.18, tn=0.06, subharm=sub)
    y = fx.pad(y, fx.n_(dur, SR))
    if follow is not None:
        y = y * fx.pad(env_follow(follow), len(y))
    return y


def bubbles(dur, rate, rng, f=(300, 1100), t=(0.008, 0.025)):
    """Wet gurgle: random bubbles, each a decaying sine whose pitch rises (how a real bubble rings)."""
    n = fx.n_(dur, SR)
    y = np.zeros(n)
    tt = 0.0
    while True:
        tt += rng.exponential(1.0 / rate)
        i = fx.n_(tt, SR)
        if i >= n:
            break
        d = rng.uniform(*t)
        k = fx.n_(d * 4, SR)
        f0 = rng.uniform(*f)
        fr = f0 * (1 + 1.5 * np.linspace(0, 1, k) ** 1.3)
        b = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-np.arange(k) / (d * SR))
        m = min(k, n - i)
        y[i:i + m] += b[:m] * rng.uniform(0.3, 1.0)
    return y / (np.max(np.abs(y)) + 1e-12)


def breath_out(dur, rng, lo=400, hi=3500):
    """The ragged exhale after a bark: throat-coloured noise, quick onset, decaying."""
    nz = fx.formants(fx.bandpass(fx.noise(dur, SR, "pink", rng), SR, lo, hi), SR,
                     [(700, 300, 6), (1300, 400, 4), (2600, 600, 3)])
    t = np.arange(len(nz)) / SR
    y = nz * np.clip(t / 0.02, 0, 1) * np.exp(-t / (dur / 4.5)) * (0.7 + 0.3 * np.sin(2 * np.pi * rng.uniform(18, 26) * t))
    return y / (np.max(np.abs(y)) + 1e-12)


def edge(x, drive=18.0, src_band=(200, 1200), lo=1400, hi=6000, f=(1250, 2600), kind="asym"):
    """The throat's 1-4 kHz edge made from the voice itself, not from noise (an exciter, as the era's
    outboard did it): the recording's clean low-mid band (its strongest harmonics, 200-1200 Hz) is
    overdriven, and only the harmonics the drive makes above 1.4 kHz are kept, with two throat
    formant peaks. They stay locked to the voice's own glottal pulses, so the band reads as a voice
    (1-4 kHz flatness of the recordings, -6 to -26 dB) where the old white rasp layer read as a
    synth's flat noise (-3 to -4.5 dB)."""
    y = fx.bandpass(x, SR, src_band[0], src_band[1], order=2)
    y = fx.saturate(y, drive, kind)
    y = fx.bandpass(y, SR, lo, hi, order=2)
    y = fx.peak(fx.peak(y, SR, f[0], 4.0, q=1.2), SR, f[1], 5.0, q=1.4)
    y = fx.lowpass(y, SR, hi, order=4)
    return y / (np.max(np.abs(y)) + 1e-12)


def from_hit(x, db=-14.0, pre=0.006):
    """Start a recording just before it gets loud (within db of its 5 ms RMS peak), so a bark starts
    on its attack instead of on a slow lead-in."""
    e = fx.rms_env(x, SR, 5.0)
    i = int(np.argmax(e >= np.max(e) * 10 ** (db / 20)))
    y = x[max(0, i - fx.n_(pre, SR)):]
    return fx.fade_in(y, SR, 3)


def hold(x, thr=-14.0, ratio=4.0, rel_ms=250.0):
    """Hold a bark's level up after its peak (slow-release compression): a groan that sustains."""
    return fx.compress(x, SR, threshold_db=fx.peak_db(x) + thr, ratio=ratio, attack_ms=10, release_ms=rel_ms, knee_db=6)


def tilt(x, db=-8.0, hold_s=0.12):
    """Front-load a sustained bark: flat for hold_s, then a dB-linear fall of `db` to the end (the
    loudest moment comes first, as in a performed snarl or roar, not at the end of a crescendo)."""
    t = np.arange(len(x)) / SR
    T = max(len(x) / SR - hold_s, 1e-3)
    return x * 10 ** (db * np.clip((t - hold_s) / T, 0, 1) / 20)


def swell(x, a, r=None, lo=0.0):
    """Fade x in over a seconds (cos) and optionally out over its last r seconds."""
    n = len(x)
    w = np.ones(n)
    k = min(n, fx.n_(a, SR))
    w[:k] = lo + (1 - lo) * (0.5 - 0.5 * np.cos(np.pi * np.arange(k) / k))
    if r:
        k = min(n, fx.n_(r, SR))
        w[-k:] *= 0.5 + 0.5 * np.cos(np.pi * np.arange(k) / k)
    return x * w


# The brief's band targets per group (2.G): % of power <80 / 80-250 / 250-2k / 2-6k / >6k.
BANDS = {
    "zmoan": [(0, 5), (15, 35), (50, 75), (3, 12), (0, 2)],
    "zsnarl": [(0, 4), (10, 28), (50, 70), (8, 20), (0, 3)],
    "zshriek": [(0, 2), (3, 12), (35, 55), (25, 45), (1, 6)],
    "zroar": [(0, 6), (18, 35), (50, 70), (5, 15), (0, 3)],
    "zpain": [(0, 4), (12, 30), (55, 75), (5, 15), (0, 2)],
    "zdeath": [(0, 5), (15, 32), (55, 75), (3, 12), (0, 2)],
    "sblink": [(0, 15), (25, 45), (35, 55), (4, 12), (0, 2)],
    "swhisper": [(0, 0.5), (0, 5), (30, 55), (30, 50), (5, 15)],
    "shiss": [(0, 0.5), (0, 3), (10, 30), (40, 60), (15, 35)],
}
MAX_EQ = {}      # per-group cap of fit_bands' first pass (dB), default 6
EDGES = [0, 80, 250, 2000, 6000, 24000]


def _shares(y, sr=SR):
    S = np.abs(np.fft.rfft(y * np.hanning(len(y)))) ** 2
    f = np.fft.rfftfreq(len(y), 1 / sr)
    tot = S.sum() + 1e-20
    return np.array([100 * S[(f >= EDGES[k]) & (f < EDGES[k + 1])].sum() / tot for k in range(5)])


def _band_curve(f, g, width_oct=0.12):
    """A zero-phase EQ curve (dB) that is g[k] inside band k, with smooth steps (logistic in
    log-frequency, about width_oct wide) at the band edges, so energy sitting near an edge moves
    with its own band."""
    lf = np.log2(np.maximum(f, 10.0))
    curve = np.full(len(f), g[0], dtype=float)
    for k in range(1, 5):
        step = 1.0 / (1.0 + np.exp(-(lf - np.log2(EDGES[k])) / width_oct))
        curve += (g[k] - g[k - 1]) * step
    return curve


def fit_bands(y, group, rel, margin=0.35, iters=8, max_db=6.0):
    """Tilt the spectrum just enough that each band's share of the power lands inside the brief's
    window (`margin` of the way in from the nearer edge): a smooth, zero-phase EQ, flat inside each
    band with soft steps at the band edges, at most max_db per band (6 dB: a voicing touch, never a
    lift that turns a quiet noise layer into the band's content; a band the sources cannot reach is
    left short and its reason written in the header). Judged on the chain's in-memory
    preview (the mastering's droop and ceiling included)."""
    win = BANDS[group]
    P = fx.n_(0.25, SR)                      # zero padding both sides: the FFT EQ is circular
    n0 = len(y)
    y = np.concatenate([np.zeros(P), y, np.zeros(P)])
    f = np.fft.rfftfreq(len(y), 1 / SR)
    total_db = np.zeros(5)
    for _ in range(iters):
        # measured on the sound as it will be cut (the brief's shares use one Hann window over the
        # whole file, so padding would change which part of the sound they weight)
        p, psr = fx.preview(y[P:P + n0], SR, rel, exact=False)
        sh = _shares(p, psr)
        want = np.array([np.clip(sh[k], lo + margin * (hi - lo), hi - margin * (hi - lo)) for k, (lo, hi) in enumerate(win)])
        if np.all(np.abs(want - sh) < 0.5):
            break
        g = 10 * np.log10((want + 1e-3) / (sh + 1e-3))
        g = np.clip(g, -max_db - total_db, max_db - total_db)
        total_db += g
        y = np.fft.irfft(np.fft.rfft(y) * 10 ** (_band_curve(f, g) / 20), len(y))
    return y[P:P + n0]


def fit_crest(y, rel, slack=0.3):
    """Give the render the peak-to-loudness ratio the mix rule needs: after match_ref sets the level,
    the peak must land in the reference's window (brief 3, rule 5). Limits the peaks if the render is
    too peaky; sharpens the onsets a little (at most 3 transient passes, 2 for E1) if it is too dense,
    and reports the gap it could not close (returns it).
    The aim: plain files near the top of their window (peak_ref - slack); E1 files (sblink) 1.2 dB
    above the window's floor (peak_ref - 1.5 - E1drop): their full-range level drops by E1, and
    aiming them at the old peak would demand a peak-to-loudness ratio that only repeated transient
    shaping reaches, which carves the body after the pop into a hole."""
    t = fx.target(rel)
    y = fx.normalize(y, 0.0)
    passes = 0
    for _ in range(10):
        L = fx.mmax(y, SR)
        if t["e1"]:
            _, D, _ = fx.loudness(y, SR, "M")
            L_new = t["Lbar_ref"] + D / 2
            peak_aim = min(t["peak_ref"] - slack, t["peak_ref"] - 1.5 - max(0.0, (t["D_ref"] - D) / 2) + 1.2)
        else:
            L_new = t["L_ref"]
            peak_aim = t["peak_ref"] - slack
        L_new += OFFSET.get(rel, 0.0)
        pm_want = peak_aim - L_new
        pm = fx.peak_db(y) - L
        if pm < pm_want - 0.4:
            if passes >= (2 if t["e1"] else 3):
                return y, pm - pm_want
            # too dense for the reference's peak window: sharpen the onsets (syllable and bark
            # attacks) until the peak sits where the mix rule needs it
            y = fx.normalize(fx.transient(y, SR, attack_db=3.0, sens_db=3.0), 0.0)
            passes += 1
            continue
        if pm <= pm_want + 0.3:
            return y, pm - pm_want
        y = fx.normalize(fx.limit(y, SR, -(pm - pm_want) * 1.1, release_ms=40, lookahead_ms=1.5), 0.0)
    return y, pm - pm_want


def tailoff(x, sec, depth_db=48.0, curve=1.0):
    """A natural release over the last `sec`: a dB-linear (exponential) fall of depth_db, like a
    voice running out of breath, instead of a cosine fade that drops off a cliff at its end."""
    n = min(len(x), fx.n_(sec, SR))
    y = x.copy()
    y[-n:] *= 10 ** (-depth_db * np.linspace(0, 1, n) ** curve / 20)
    return y


def release(y, sec=0.25, depth_db=50.0):
    """If the render still sounds at its end (the last 30 ms above -55 dB re peak), let it die away:
    an exponential decay over its last `sec` (a dB-linear fall of depth_db, like a voice running out
    of breath), so finish() never has to chop it."""
    k = fx.n_(0.03, SR)          # the last 30 ms (a natural run-down that is already low is left alone)
    if 20 * np.log10(np.sqrt(np.mean(y[-k:] ** 2)) / (np.max(np.abs(y)) + 1e-12) + 1e-12) <= -55:
        return y
    n = min(len(y), fx.n_(sec, SR))
    y = y.copy()
    y[-n:] *= 10 ** (-depth_db * np.linspace(0, 1, n) ** 1.2 / 20)
    return y


# Deliberate offsets from exact parity (settings, dB, inside the +-1.5 dB window; the mastered result
# lands within about 0.3 dB of them): the old swhisper files span 2.8 dB (Mmax -12.9 .. -15.7), more
# than the brief's 2 dB group spread allows; these pull them in.
OFFSET = {"zombie/swhisper_0": 0.2, "zombie/swhisper_1": 1.0, "zombie/swhisper_2": -0.5, "zombie/swhisper_3": -0.6}


CREST_MAX = {"zmoan": 14, "zsnarl": 13, "zshriek": 12, "zroar": 12, "zpain": 12, "zdeath": 13, "sblink": 13,
             "swhisper": 15, "shiss": 12}


def _crest100(y):
    """The brief's crest100 (peak over RMS in the first 100 ms after the -40 dB onset)."""
    e = fx.rms_env(y, SR, 5.0)
    st = int(np.argmax(e > np.max(e) * 10 ** (-40 / 20)))
    w = y[st:st + fx.n_(0.1, SR)]
    return 20 * np.log10(np.max(np.abs(w)) / (np.sqrt(np.mean(w ** 2)) + 1e-12)), st


def tame_onset(y, group, margin=None):
    """A swell's first 100 ms (the brief's crest100 window) carries stray spikes (a glottal pulse or
    a breath crackle on a quiet rising ramp): limit only that window's peaks to the row's crest100
    ceiling minus `margin`, fading the limiter in and out over 20 ms. The loud body is untouched."""
    c, st = _crest100(y)
    want = CREST_MAX[group] - (margin if margin is not None else {"shiss": 3.0, "zmoan": 2.5, "zdeath": 2.5}.get(group, 1.5))
    if c <= want:
        return y
    w0, w1 = st, st + fx.n_(0.1, SR)
    rms = np.sqrt(np.mean(y[w0:w1] ** 2))
    ceil = rms * 10 ** (want / 20)
    lim = fx.limit(y / ceil, SR, 0.0, release_ms=20, lookahead_ms=1.0) * ceil
    k = fx.n_(0.02, SR)
    m = np.zeros(len(y))
    m[max(0, w0 - k):w1 + 2 * k] = 1.0
    m = fx.lowpass(m, SR, 25, zero_phase=True)
    m = np.clip(m, 0, 1)
    return y * (1 - m) + lim * m


def _settle(y, rel):
    """match_ref plus this file's OFFSET, judged on the exact mastered preview."""
    y, rep = fx.match_ref(y, SR, rel)
    off = OFFSET.get(rel, 0.0)
    if off:
        # the mastered loudness does not follow a gain change exactly (VAG's coarse steps land on
        # the loud transients): step towards L_ref + offset on the exact preview, keep the best
        best = (abs(rep["miss_db"] - off), y, dict(rep))
        g = off
        for _ in range(4):
            y2 = fx.gain(best[1], g)
            p, psr = fx.preview(y2, SR, rel)
            r2 = dict(rep)
            r2.update(fx.judge_level(p, rel, psr))
            err = r2["miss_db"] - off
            if abs(err) < best[0]:
                best = (abs(err), y2, r2)
            if best[0] <= 0.2:
                break
            g = -(best[2]["miss_db"] - off)
        y, rep = best[1], best[2]
    return y, rep


def master_shape(y, rel, group, end_db=-64.0):
    """Common end of every chain: the band windows, the peak-to-loudness ratio, the one-shot
    trimming rules, the mix rule (with the peak window: if VAG and Vorbis push the mastered peak
    over the window, the peaks are limited by the excess and the level matched again)."""
    y = fit_bands(fx.pad(release(y), len(y) + fx.n_(0.1, SR)), group, rel, max_db=MAX_EQ.get(group, 6.0))
    y = fx.finish(y, SR, end_db=end_db, fade_ms=10)
    y, gap = fit_crest(release(y), rel)
    y = tame_onset(y, group)
    y = fx.finish(fx.pad(fx.normalize(y, -1.0), len(y) + fx.n_(0.05, SR)), SR, end_db=end_db, fade_ms=10)
    # second, lighter band pass: trimming and the crest shaping move the shares a little
    y = fit_bands(fx.pad(y, len(y) + fx.n_(0.05, SR)), group, rel, margin=0.3, iters=4, max_db=2.0)
    y = fx.finish(fx.normalize(y, -1.0), SR, end_db=end_db, fade_ms=10)
    y, rep = _settle(y, rel)
    for _ in range(3):
        p, psr = fx.preview(y, SR, rel)
        if fx.check_oneshot(p, psr)["end_db"] > -61:
            # limiting raised the tail re the peak: let the last 150 ms run down further
            y = tailoff(y, 0.15, 24, 1.0)
            y = fx.finish(fx.pad(y, len(y) + fx.n_(0.02, SR)), SR, end_db=end_db, fade_ms=10)
            y, rep = _settle(y, rel)
            continue
        if rep.get("peak_ok", True):
            break
        if rep["peak"] < rep.get("peak_lo", -99.0):
            # too dense for the window's floor: one light onset sharpening, then the level again
            y = fx.normalize(fx.transient(fx.normalize(y, -1.0), SR, attack_db=2.0, sens_db=3.0), -1.0)
        else:
            over = rep["peak"] - rep["peak_hi"] + 0.25
            y = fx.limit(fx.normalize(y, -1.0), SR, -1.0 - max(over, 0.2), release_ms=40, lookahead_ms=1.5)
        y = fx.finish(y, SR, end_db=end_db, fade_ms=10)
        y, rep = _settle(y, rel)
    rep["crest_gap"] = gap
    return y, rep


# ------------------------------------------------------------------ the groups

def zmoan(i, rng):
    out = "zmoan_%d" % i
    if i == 0:
        m = src("voice/zombie_moan", out, "the moan, pitched -15 % (and its overdriven harmonics: the edge)")
        m = fx.pitch(m[fx.n_(0.08, SR):], 0.85)
        f = fry(len(m) / SR, 82, "o", rng, follow=m)
        y = fx.mix([(m, 0, 0), (f, 0, -5), (edge(m), 0, -18)], SR)
        y = voice(y, chest=(150, 3.0), presence=(2200, 3.0), drive=0)
        y = fx.transient(swell(y, 0.2, 0.35), SR, attack_db=6, sens_db=4)
    elif i == 1:
        # a different throat from zmoan_0: two syllables of a dense stilgar growl, the first rising,
        # the second sagging, over an "a" fry
        m = src("voice/cuts/monster_growls_2_cut05", out, "two syllables, the first rising (-20..-13 %), the second falling (-18..-34 %)", 0.95, 2.35)
        a = m[:fx.n_(0.70, SR)]
        b = m[fx.n_(0.74, SR):]
        a = fx.varispeed(swell(a, 0.2, 0.14, lo=0.3), np.linspace(0.80, 0.87, 200))
        b = fx.varispeed(swell(b, 0.06, 0.4), np.linspace(0.82, 0.66, 200))
        y = fx.mix([(a, 0, 0), (b, len(a) / SR - 0.1, -1)], SR)
        f = fry(len(y) / SR, 74, "a", rng, follow=y)
        y = voice(fx.mix([(y, 0, 0), (f, 0, -6), (edge(y), 0, -9)], SR), chest=(160, 2.0), presence=(2200, 2.0), drive=3)
    elif i == 2:
        g = src("voice/cuts/monster_growls_cut08", out, "a slow 'ooh' swell, pitched -6..-14 % (and its overdriven harmonics: the edge)", 0.2, 2.0)
        g = fx.varispeed(g, np.linspace(0.94, 0.86, 200))
        g = swell(g, 0.1, 0.5, lo=0.2)
        bx, spans = breath_bursts(out, "the in-drawn breath before the swell")
        br = breath_bed(0.24, rng, bx, spans)
        br = fx.bandpass(br, SR, 500, 4500) * np.sin(np.pi * np.arange(len(br)) / len(br)) ** 0.8
        y = fx.mix([(br, 0, -20), (g, 0.18, 0), (edge(g), 0.18, -14)], SR)
        y = voice(y, chest=(140, 3.0), presence=(2000, 3.0), drive=0)
        y = fx.transient(y, SR, attack_db=3, sens_db=3)
    elif i == 3:
        g = src("voice/cuts/monster_growls_2_cut03", out, "growl body, pitched -18 % (and its overdriven harmonics: the edge)", 0.05, 1.95)
        g = fx.pitch(g, 0.82)
        segs = [(0.05, "u", 70, 0.0, 0.3), (0.25, "u", 95, 1.0, 0.2), (0.7, "a", 105, 1.0, 0.25),
                (0.8, "a", 80, 0.8, 0.3), (0.3, "a", 65, 0.0, 0.4)]
        s = synth_voice(segs, rng, crack_prob=0.0, rough_amt=0.5, jitter_amt=0.05, vib_amt=0.03, tp=0.22,
                        tn=0.08, subharm=0.7)
        y = fx.mix([(swell(g, 0.2, 0.45, lo=0.2), 0, 0), (s, 0, -7), (edge(g), 0, -12)], SR)
        y = voice(y, chest=(150, 4.0), presence=(2000, 2.0), drive=5)
    elif i == 4:
        # three syllables "uh-oh-aa": a recorded growl leads, carved into the syllables of a
        # synthetic fry voice that sits under it (-7 dB) for the vowel shapes
        segs = [(0.04, "a", 80, 0.0, 0.3), (0.2, "a", 115, 1.0, 0.2), (0.22, "a", 100, 0.25, 0.3),
                (0.18, "o", 120, 0.8, 0.2), (0.25, "o", 105, 0.7, 0.2), (0.12, "o", 95, 0.2, 0.4),
                (0.25, "u", 100, 0.75, 0.25), (0.55, "u", 82, 0.6, 0.3), (0.4, "u", 68, 0.0, 0.5)]
        s = synth_voice(segs, rng, crack_prob=0.0, rough_amt=0.55, jitter_amt=0.05, vib_amt=0.025, tp=0.2,
                        tn=0.07, subharm=0.8)
        g = src("voice/cuts/monster_growls_2_cut01", out, "the lead growl, pitched -6..-14 %, carved into three syllables", 0.0, 1.15)
        g2 = src("voice/cuts/monster_growls_2_cut01", out, "the lead growl's last syllable, pitched -16 %", 1.5, 2.0)
        g = fx.varispeed(g, np.linspace(0.94, 0.88, 200))
        g = fx.concat(g, fx.pitch(g2, 0.84), SR, xfade_ms=40)
        g = fx.pad(g, len(s)) * (0.2 + 0.8 * env_follow(s, 40))
        y = fx.mix([(g, 0, 0), (s, 0, -7), (edge(g), 0, -6)], SR)
        y = voice(y, chest=(160, 3.0), presence=(2200, 3.0), drive=5)
        y = swell(y, 0.15, lo=0.25)
    else:
        b = src("voice/cuts/beast_laughter_cut01", out, "syllabic 'uh-uh-uhh', slowed to 0.75x (and its overdriven harmonics: the edge)", 0.0, 1.75)
        b = fx.pitch(b, 0.75)
        f = fry(len(b) / SR, 80, "o", rng, follow=b)
        y = fx.mix([(b, 0, 0), (f, 0, -10), (edge(b), 0, -10)], SR)
        y = voice(y, hp=110, chest=(170, 1.0), presence=(2000, 4.0), drive=3)
        y = swell(y, 0.25, 0.3, lo=0.1)
    return y


def zsnarl(i, rng):
    out = "zsnarl_%d" % i
    cuts = [("voice/cuts/monster_growls_cut02", 0.0, 0.92, 0.96),
            ("voice/cuts/monster_growls_cut06", 0.0, 0.83, 0.96),
            ("voice/cuts/monster_growls_cut05", 0.0, 1.05, 0.94),
            ("voice/cuts/monster_growls_cut10", 0.0, 0.92, 0.9)][i]
    name, a, b, p = cuts
    g = src(name, out, "the snarl, pitched %+d %% (and its overdriven harmonics: the edge)" % round((p - 1) * 100), a, b)
    g = from_hit(fx.pitch(g, p))
    bear_at = [0.05, 1.85, 3.45, 5.45][i]
    br = src("voice/bear_growl", out, "animal growl layer, pitched -20 %", bear_at, bear_at + 0.9)
    br = fx.pitch(br, 0.8)
    br = fx.pad(br, len(g)) * env_follow(g, 60)
    hs = src("voice/alligatorhiss", out, "a low teeth/hiss edge, band-passed 3-6 kHz", 5.0 + i * 0.8, 6.4 + i * 0.8)
    hs = fx.bandpass(hs, SR, 3000, 6500, order=2)
    hs = fx.pad(hs, len(g)) * env_follow(g, 30) ** 1.5
    y = fx.mix([(g, 0, 0), (br, 0, -9), (hs / (np.max(np.abs(hs)) + 1e-12), 0, -22)], SR)
    y = voice(y, chest=(180, 2.0), presence=(2800, 3.0), drive=8, kind="asym", wet=0.3)
    # the snarl's 1.4-6 kHz bite: the growl's own overdriven harmonics (edge) leading, the recorded
    # hiss only a low teeth edge under it (louder, it made the identity band a noise wash)
    y = fx.mix([(y, 0, 0), (edge(g), 0, [2, 5, 2, 3][i])], SR)
    y = swell(tilt(y, [-16, -13, -13, -17][i]), [0.05, 0.05, 0.03, 0.03][i])
    return y


def zshriek(i, rng):
    out = "zshriek_%d" % i
    if i == 0:
        s = src("voice/nick121087_demonic_woman_scream_cc0_freesound", out, "shriek, pitched +6 %", 0.55, 1.85)
        s = hold(from_hit(fx.pitch(s, 1.06)), -12, 3.0)
        w = src("voice/piercing_shriek", out, "whistle layer, pitched to 0.45x", 1.0, 2.0)
        w = fx.pitch(w, 0.45)
        y = fx.mix([(s, 0, 0), (fx.pad(w, len(s)) * env_follow(s), 0, -12)], SR)
    elif i == 1:
        # a rising squeal, not zshriek_0's held shriek: stilgar's pig squeals pitched up open it, the
        # scream's last, breaking 0.75 s (none of it shared with zshriek_0) rises out of them
        q1 = src("voice/cuts/man_grunts_like_pig_cut12", out, "squeal onset, pitched +35 %")
        q2 = src("voice/cuts/man_grunts_like_pig_cut08", out, "second squeal, pitched +50 %")
        q = fx.mix([(fx.pitch(q1, 1.35), 0, 0), (fx.pitch(q2, 1.5), 0.13, -3)], SR)
        s = src("voice/nick121087_demonic_woman_scream_cc0_freesound", out, "the rising shriek, pitched -6 % rising to +14 %", 1.9, 2.75)
        s = fx.varispeed(s, np.linspace(0.94, 1.14, 200))
        s = swell(s, 0.12, lo=0.15)
        w = src("voice/piercing_shriek", out, "whistle layer, pitched to 0.55x", 0.3, 1.3)
        w = fx.pitch(w, 0.55)
        y = fx.mix([(q, 0, 0), (s, 0.16, -1), (fx.pad(w, len(s)) * env_follow(s), 0.16, -14)], SR)
    else:
        s = src("voice/unclesigmund_ahhh_cc0_freesound", out, "yell, pitched +40 % into a shriek", 0.05, 1.75)
        s = fx.pitch(s, 1.4)
        w = src("voice/piercing_shriek", out, "whistle layer, pitched to 0.5x", 1.6, 2.6)
        w = fx.pitch(w, 0.5)
        y = fx.mix([(s, 0, 0), (fx.pad(w, len(s)) * env_follow(s), 0, -10)], SR)
    y = fx.mix([(y, 0, 0), (fry(len(y) / SR, [150, 140, 160][i], "a", rng, follow=y, sub=0.4), 0, -12)], SR)
    y = voice(y, hp=120, chest=(220, 3.0), presence=(2600, 4.0), lp=9000, drive=[5, 8, 8][i], kind="asym", wet=0.3)
    y = swell(tilt(y, [-24, -15, -12][i], 0.2), [0.045, 0.03, 0.03][i])
    return y


def zroar(i, rng):
    out = "zroar_%d" % i
    if i == 0:
        g = src("voice/cuts/monster_growls_cut01", out, "the roar, pitched -12 % (and its overdriven harmonics: the edge)", 0.0, 1.6)
        g = fx.pitch(g, 0.88)
        bear_at = 0.0
    else:
        g = src("voice/cuts/monster_growls_cut07", out, "the roar, pitched -15 % (and its overdriven harmonics: the edge)", 0.0, 1.45)
        g = fx.pitch(g, 0.85)
        bear_at = 8.85
    br = src("voice/bear_growl", out, "animal roar layer, pitched -28 %", bear_at, bear_at + 1.3)
    br = fx.pitch(br, 0.72)
    br = fx.pad(br, len(g)) * env_follow(g, 80)
    g = from_hit(g, -10, 0.03)
    br = fx.pad(br, len(g))
    f = fry(len(g) / SR, 62, "a", rng, follow=g)
    y = fx.mix([(g, 0, 0), (br, 0, -7), (f, 0, -10)], SR)
    y = voice(y, chest=(150, 4.0), presence=(1800, 3.0), lp=8000, drive=8, kind="asym", wet=0.25, post_hp=90)
    # the 1.4-6 kHz edge: the growl's own overdriven harmonics (the recordings, pitched down, carry
    # little above 2 kHz), not band noise
    y = fx.mix([(y, 0, 0), (edge(g), 0, [0, -3][i])], SR)
    y = hold(y, -16, 3.0, 300)                    # the roar holds its breath: no dips mid-roar
    y = tailoff(swell(tilt(y, [-9, -11][i], 0.3), 0.07), [0.6, 0.45][i], [36, 45][i], [1.6, 1.3][i])
    return y


def zpain(i, rng):
    out = "zpain_%d" % i
    name, p = [("voice/cuts/male_pain_grunts_cut01", 0.84), ("voice/cuts/male_pain_grunts_cut05", 0.86),
               ("voice/cuts/male_pain_grunts_cut03", 0.8), ("voice/cuts/male_pain_grunts_cut08", 0.8)][i]
    g = src(name, out, "the pained bark, pitched %+d %%; its overdriven harmonics are the 1.4-6 kHz edge" % round((p * 0.92 - 1) * 100))
    g = from_hit(fx.pitch(g, p * 0.92), -6, 0.008)
    f = fry(len(g) / SR, [70, 64, 76, 60][i], ["a", "u", "a", "o"][i], rng, follow=g)
    # the recordings carry almost nothing above 2 kHz (0-1 % of their power): the bark's edge is the
    # bark's own overdriven harmonics (edge), added after the voicing; the drive on the bark itself
    # stays light (a hard drive on the whole mix intermodulated into a noise wash at 1-4 kHz)
    core = fx.mix([(g, 0, 0), (f, 0, -8), (breath_out(0.28, rng), len(g) / SR - 0.1, -26)], SR)
    core = voice(core, hp=110, chest=(200, 1.0), presence=(2600, 3.0), drive=4, kind="tanh", wet=0.5, post_hp=140)
    y = fx.mix([(core, 0, 0), (edge(g), 0, [-5, -3, -5, -5][i])], SR)
    y = swell(tilt(y, -8, 0.08), 0.016)          # front-loaded: the bark, then its exhale
    return y


def zdeath(i, rng):
    out = "zdeath_%d" % i
    name, a, b, p0, p1 = [("voice/cuts/male_pain_grunts_cut10", 0.0, 0.88, 0.86, 0.6),
                          ("voice/cuts/male_pain_grunts_cut06", 0.08, 0.71, 0.84, 0.58),
                          ("voice/cuts/male_pain_grunts_cut02", 0.0, 0.66, 0.82, 0.62)][i]
    # 1. the dying groan: pitch falling by a third or more, held up (slow-release compression) so it
    #    sustains for 0.5-0.8 s instead of spiking and dropping away
    g = src(name, out, "the dying groan, pitch falling from %.2fx to %.2fx (and its overdriven harmonics: the edge)" % (p0 * 0.92, p1 * 0.85), a, b)
    g = fx.varispeed(from_hit(g, -10, 0.03), np.linspace(p0 * 0.92, p1 * 0.85, 300))
    g = hold(hold(g, -24, 6.0, 500), -14, 3.0, 300)
    g = tailoff(tilt(g, -3, 0.15), 0.25, 30, 1.5)
    f = fry(len(g) / SR, [66, 60, 72][i], ["a", "o", "u"][i], rng, follow=g)
    # creaky voice: the fry's sharp glottal pulses give the groan its peaks while its level holds
    groan = fx.mix([(g, 0, 0), (f, 0, -6)], SR)
    # the drive goes on the groan alone (on the mix it regrew the gurgle's smacks into 3-10 kHz
    # blocks); its 1.4-6 kHz edge is the groan's own overdriven harmonics
    groan = voice(groan, hp=80, chest=(160, 2.0), presence=(2000, 2.0), drive=4, kind="asym", wet=0.3, post_hp=90)
    groan = fx.mix([(groan, 0, 0), (edge(g), 0, [0, 10, 6][i])], SR)
    # 2. the death rattle: stilgar's pig snorts slowed to 0.5x become 15-25 Hz throat pulses,
    #    overlapping the end of the groan and running down
    rt = src("voice/cuts/man_grunts_like_pig_cut0%d" % [2, 4, 9][i], out, "death rattle: snorts slowed to 0.5x")
    rt = fx.lowpass(fx.pitch(rt, 0.5), SR, 2600)
    rl = [0.75, 0.8, 0.7][i]
    rt = from_hit(fx.pad(rt, fx.n_(rl, SR)), -12, 0.01)[:fx.n_(rl, SR)]
    rt = tailoff(hold(rt, -18, 3.0, 200), rl * 0.8, 40, 1.2)
    rl = len(rt) / SR
    # 3. the gurgle: wet smacks (stephan's slime recording) pitched down an octave into throat
    #    bubbling, plus a few synthetic bubbles, following the rattle
    sl = src("impacts/slime_wet_smacking", out, "throat gurgle, pitched -40 %, band-passed 200-2200 Hz",
             [2.45, 2.7, 2.95][i], [2.45, 2.7, 2.95][i] + 0.6)
    sl = fx.bandpass(fx.pitch(sl, 0.6), SR, 200, 2200, order=2)
    # each smack softened (a 3-5 ms rise instead of a one-sample click: transient cut on its onsets)
    sl = fx.transient(sl, SR, attack_db=-9.0, sens_db=3.0)
    sl = fx.pad(sl, len(rt)) * env_follow(rt, 60)
    bub = fx.bandpass(bubbles(rl, 14, rng, f=(250, 700), t=(0.006, 0.014)), SR, 200, 1800) * env_follow(rt, 60)
    rattle = fx.mix([(rt, 0, 0), (sl / (np.max(np.abs(sl)) + 1e-12), 0, -8), (bub, 0, -20)], SR)
    rattle = fx.highpass(fx.lowpass(rattle, SR, 2500, order=4), SR, 90, order=2)   # wet and dark: nothing reaches 4-10 kHz
    t_r = len(g) / SR - [0.3, 0.25, 0.3][i]
    y = fx.mix([(groan, 0, 0), (rattle, t_r, -7)], SR)
    y = tailoff(swell(y, 0.035), 0.3, 40, 1.2)
    return y


def sblink(i, rng):
    out = "sblink_%d" % i
    dur = [1.3, 1.45, 1.2][i]
    n = fx.n_(dur, SR)
    t = np.arange(n) / SR
    # the pop: a crack, a falling thump (it ends at 200 Hz, so the 0.45x eye flash stays a pulse at
    # 90 Hz and up instead of a sub rumble), a band of displaced air
    crack = fx.highpass(fx.noise(0.004, SR, "white", rng), SR, 1500) * fx.decay(0.004, SR, 0.003)
    f_th = [200, 200, 230][i] + [380, 380, 470][i] * np.exp(-np.arange(fx.n_(0.5, SR)) / ([0.04, 0.04, 0.028][i] * SR))
    thump = fx.tone(f_th, 0.5, SR) * fx.decay(0.5, SR, [0.42, 0.6, 0.4][i])
    air = fx.bandpass(fx.noise(0.18, SR, "pink", rng), SR, 300, 1800) * fx.decay(0.18, SR, 0.12)
    pop = fx.mix([(crack, 0, -4), (thump, 0, 0), (air, 0, -5)], SR)
    # the throb: a reversed growl and a ring-modulated drone, chopped by a pulse
    g = src(["voice/cuts/monster_growls_2_cut06", "voice/cuts/monster_growls_2_cut04", "voice/cuts/monster_growls_cut04"][i],
            out, "reversed throb layer, pitched -30 %")
    g = g[::-1]
    # reversed, the growl opens on its own quiet tail: start it where it is already loud, so the throb
    # is there from the pop on (a quiet opening left a hole after the pop and then a second attack)
    ge0 = fx.follow(g, SR, 5.0, 60.0)
    g = g[max(0, int(np.argmax(ge0 >= 0.4 * np.max(ge0))) - fx.n_(0.01, SR)):]
    g = fx.pitch(g, 0.7)
    g = fx.bandpass(fx.pad(g, n), SR, 180, 2500)
    # level-flattened (a slow AGC): the throb's shape comes from the pulse and the body envelope,
    # not from the growl's own swells
    ge = fx.follow(g, SR, 5.0, 60.0)
    g = g / np.maximum(ge, 0.08 * np.max(ge))
    f0 = [150, 130, 175][i] * (1 - 0.18 * t / dur)
    drone = fx.harmonic(f0, dur, SR, [0.1, 1, 0.6, 0.45, 0.35, 0.25, 0.15, 0.1]) * (0.62 + 0.38 * fx.tone([37, 43, 31][i], dur, SR))
    pr = [7.0, 6.0, 8.5][i]
    pulse = 0.5 + 0.5 * (0.5 + 0.5 * np.cos(2 * np.pi * pr * (t - [0.08, 0.035, 0.035][i]))) ** 2
    # the pulse fades in over the first 0.25 s: right after the pop the throb holds (a trough there,
    # under the decaying pop, read as a gap and a second hit)
    pulse = 1 - (1 - pulse) * np.clip((t - 0.05) / 0.2, 0, 1)
    body_env = np.clip(t / 0.015, 0, 1) * np.exp(-t / [0.36, 0.4, 0.33][i]) * (1 - t / dur) ** 1.5
    throb = (fx.mix([(g / (np.max(np.abs(g)) + 1e-12), 0, 0), (drone, 0, -3)], SR)[:n]) * pulse * body_env
    hiss = fx.bandpass(fx.noise(dur, SR, "pink", rng), SR, 2000, 6000, order=2) * body_env * pulse
    y = fx.mix([(pop, 0, [10, 6, 11][i]), (throb, 0.02, -2), (hiss / (np.max(np.abs(hiss)) + 1e-12), 0.02, -16)], SR, dur=dur)
    y = fx.eq(y, SR, [("hp", 130, 2), ("peak", 180, 2, 0.8), ("peak", 900, 2, 0.8), ("lp", 7000)])
    y = fx.saturate(y, 6, "tanh", mix=0.4)
    return y


_BREATH = {}


def breath_bursts(out, use):
    """ezwa's heavy breathing (PD), high-passed at 300 Hz, and the spans (s) of its breath bursts
    (50 ms RMS within 10 dB of its loud end, at least 0.45 s long). Credited for `out`."""
    x = src("voice/heavy_breathing_2", out, use)
    if "spans" not in _BREATH:
        h = fx.highpass(x, SR, 300, order=4)
        e = fx.rms_env(h, SR, 50)
        on = (20 * np.log10(e / np.percentile(e, 99) + 1e-12) > -10).astype(int)
        d = np.diff(on)
        st, en = np.where(d == 1)[0], np.where(d == -1)[0]
        en = en[en > st[0]]
        _BREATH["spans"] = [(a / SR, b / SR) for a, b in zip(st, en) if (b - a) / SR > 0.45]
    return fx.highpass(x, SR, 300, order=4), _BREATH["spans"]


def breath_bed(dur, rng, x, spans):
    """A continuous recorded-breath excitation `dur` long: the middles of randomly picked breath
    bursts, each level-flattened, joined with 30 ms crossfades."""
    y = np.zeros(0)
    while len(y) < fx.n_(dur, SR) + fx.n_(0.05, SR):
        a, b = spans[rng.integers(len(spans))]
        seg = x[fx.n_(a + 0.1 * (b - a), SR):fx.n_(b - 0.1 * (b - a), SR)]
        ge = fx.follow(seg, SR, 5.0, 80.0)
        seg = seg / np.maximum(ge, 0.3 * np.max(ge))
        y = seg if not len(y) else fx.concat(y, seg, SR, xfade_ms=30)
    y = y[:fx.n_(dur, SR)]
    return y / (np.max(np.abs(y)) + 1e-12)


def _whisperer(dur, rng, f_shift=1.0, exc=None):
    """Garbled half-speech: a breath (exc; white noise if None) through moving vowel formants, with
    sibilants and plosives."""
    n = fx.n_(dur, SR)
    nz = fx.noise(dur, SR, "white", rng) if exc is None else fx.pad(exc, n)
    vow = ["a", "o", "u", "e", "i"]
    # a syllable plan: (start, length, vowel, consonant)
    plan, tt = [], 0.0
    while tt < dur - 0.12:
        ln = rng.uniform(0.09, 0.22)
        plan.append((tt, ln, vow[rng.integers(len(vow))], ["s", "sh", "t", "k", "h", "f", "", ""][rng.integers(8)]))
        tt += ln + rng.uniform(0.01, 0.08)
    # formant tracks, block-wise
    F = np.zeros((4, n))
    B = np.zeros((4, n))
    amp = np.zeros(n)
    for (s0, ln, v, c) in plan:
        i0, i1 = fx.n_(s0, SR), min(n, fx.n_(s0 + ln, SR))
        fv, bv = VOWELS[v]
        for k in range(4):
            F[k, i0:i1] = fv[k] * f_shift
            B[k, i0:i1] = bv[k] * 2.2
        k = i1 - i0
        if k > 4:
            amp[i0:i1] = np.sin(np.pi * np.arange(k) / k) ** 1.4
    for k in range(4):        # glide between syllables
        F[k] = fx.lowpass(np.where(F[k] > 0, F[k], np.nan_to_num(F[k])), SR, 25, zero_phase=True)
        F[k] = np.maximum(F[k], 200)
        B[k] = np.maximum(fx.lowpass(B[k], SR, 25, zero_phase=True), 120)
    y = np.zeros(n)
    from scipy.signal import lfilter
    for k, g in enumerate([1.0, 0.8, 0.45, 0.3]):
        out = np.zeros(n)
        z = np.zeros(2)
        for j in range(0, n, 64):
            r = np.exp(-np.pi * B[k, j] / SR)
            b1, b2 = 2 * r * np.cos(2 * np.pi * F[k, j] / SR), -r * r
            o, z = lfilter([1 - b1 - b2], [1, -b1, -b2], nz[j:j + 64], zi=z)
            out[j:j + 64] = o
        y += out * g
    y = y * fx.lowpass(amp, SR, 40, zero_phase=True)
    # consonants: plosives band-limited to 1.5-6 kHz and kept near the voiced level (louder and
    # full-band they drew vertical stripes up to the ceiling)
    for (s0, ln, v, c) in plan:
        if not c:
            continue
        cd = {"s": 0.09, "sh": 0.1, "t": 0.025, "k": 0.03, "h": 0.06, "f": 0.07}[c]
        band = {"s": (4500, 9500), "sh": (1800, 5000), "t": (2000, 6000), "k": (1500, 4000), "h": (700, 3500), "f": (2500, 9000)}[c]
        b = fx.bandpass(fx.noise(cd, SR, "white", rng), SR, band[0], band[1], order=2)
        if c in "tk":
            b = fx.lowpass(fx.highpass(b, SR, 1500, order=2), SR, 6000, order=2)
        b = b * (fx.decay(cd, SR, cd * 1.2, attack=0.004) if c in "tk" else np.sin(np.pi * np.arange(len(b)) / len(b)))
        lvl = {"s": 1.2, "sh": 1.0, "t": 1.0, "k": 0.9, "h": 0.4, "f": 0.6}[c] * np.max(np.abs(y)) / (np.max(np.abs(b)) + 1e-12)
        i0 = fx.n_(max(0.0, s0 - cd * 0.7), SR)
        m = min(len(b), n - i0)
        y[i0:i0 + m] += b[:m] * lvl * 0.6
    return y / (np.max(np.abs(y)) + 1e-12)


def swhisper(i, rng):
    out = "swhisper_%d" % i
    dur = [1.9, 2.2, 1.6, 2.0][i]
    bx, spans = breath_bursts(out, "the whisperers' breath (their excitation through moving vowel formants) and the breath under them")
    a = _whisperer(dur, rng, [1.0, 1.08, 0.94, 1.0][i], exc=breath_bed(dur, rng, bx, spans))
    b = _whisperer(dur * 0.9, rng, [1.12, 0.96, 1.05, 1.15][i], exc=breath_bed(dur * 0.9, rng, bx, spans))[::-1]
    br = fx.pad(breath_bed(dur, rng, bx, spans), fx.n_(dur, SR))
    br = fx.bandpass(br, SR, 700, 6000) * np.sin(np.pi * np.clip(np.arange(len(br)) / len(br), 0, 1)) ** 0.8
    y = fx.mix([(a, 0, 0), (b, [0.12, 0.2, 0.08, 0.15][i], -9), (br / (np.max(np.abs(br)) + 1e-12), 0, -20)], SR)
    y = fx.eq(y, SR, [("hp", 300, 4), ("peak", 3000, 3, 0.8), ("hs", 5500, [6, 6, 11, 6][i]), ("lp", 9500)])
    y = y * np.linspace(1.0, [0.55, 0.42, 0.55, 0.55][i], len(y))
    y = swell(y, 0.12, 0.25, lo=0.25)
    return y


def shiss(i, rng):
    out = "shiss_%d" % i
    dur = [1.15, 1.3][i]
    n = fx.n_(dur, SR)
    t = np.arange(n) / SR
    nz = fx.noise(dur, SR, "white", rng)
    h = fx.formants(fx.highpass(nz, SR, 1800, order=4), SR, [(2600, 700, 4), (4600, 1100, 6), (7000, 1800, 3)])
    a_t = [0.04, 0.05][i]
    ov = [0.25, 0.45][i]            # the onset's overshoot (shiss_0 lighter: a denser body needs no limiting)
    e = np.clip(t / a_t, 0, 1) ** 2 * ((1 - ov) + ov * np.exp(-t / 0.08)) * np.exp(-np.maximum(t - 0.45, 0) / 0.22)
    e *= 1 + 0.18 * np.sin(2 * np.pi * [23, 19][i] * t)          # a throat flutter
    h = h * e
    al = src("voice/alligatorhiss", out, "hiss texture, high-passed", [9.2, 5.6][i], [9.2, 5.6][i] + dur)
    al = fx.highpass(fx.pad(al, n), SR, 1500, order=4) * np.clip(t / 0.05, 0, 1) * np.exp(-t / 0.5)
    wz = src("voice/dragon_wheeze", out, "throat wheeze at the onset, pitched +25 %")
    wz = fx.highpass(fx.pitch(wz, 1.25), SR, 900)
    y = fx.mix([(h / np.max(np.abs(h)), 0, 0), (al / (np.max(np.abs(al)) + 1e-12), 0, -8), (wz, 0, -6)], SR, dur=dur + 0.05)
    # noise peaks 11-12 dB over its RMS; the reference hiss is denser than that, so the noise is
    # rounded by a tanh drive here (a hot, grainy hiss) instead of a limiter pass at the end
    y = fx.saturate(y, [8, 6][i], "tanh")
    y = fx.eq(y, SR, [("hp", 700, 4), ("lp", 9800)])
    return y


BUILDERS = {"zmoan": zmoan, "zsnarl": zsnarl, "zshriek": zshriek, "zroar": zroar, "zpain": zpain,
            "zdeath": zdeath, "sblink": sblink, "swhisper": swhisper, "shiss": shiss}

def build(group, i):
    rng = np.random.default_rng(1000 + 37 * list(GROUPS).index(group) + i)
    y = BUILDERS[group](i, rng)
    if group in ("zmoan", "swhisper"):
        # sustained voices run out of breath over their last 0.4 s (a dB-linear fall), not a cliff
        y = tailoff(y, 0.4, 36, 1.3)
    rel = "zombie/%s_%d" % (group, i)
    y, rep = master_shape(y, rel, group)
    fx.write(os.path.join(OUT, "%s_%d.ogg" % (group, i)), y, SR)
    return rep


def main(argv):
    groups = [g for g in argv if g in GROUPS] or list(GROUPS)
    os.makedirs(OUT, exist_ok=True)
    levels = {}
    if os.path.exists(LEVELS):
        try:
            levels = json.load(open(LEVELS))
        except ValueError:
            levels = {}
    # the credits file keeps the other groups' rows when only some groups are rebuilt
    old = []
    cpath = os.path.join(fx.CREDITS_DIR, "zombies.json")
    if os.path.exists(cpath) and len(groups) < len(GROUPS):
        old = [r for r in json.load(open(cpath)) if not any("/%s_" % g in r["output"] for g in groups)]
    for g in groups:
        for i in range(GROUPS[g]):
            rep = build(g, i)
            levels["%s_%d" % (g, i)] = {"Mmax": round(rep["L"], 2), "L_ref": round(rep["L_ref"], 2),
                                        "metric": "Mmax (brief section 3, E2%s)" % (", E1 Lbar" if g == "sblink" else ""),
                                        "peak": round(rep["peak"], 2)}
            print("%-11s L %6.1f (ref %6.1f, miss %+.1f)  peak %5.1f  crest gap %+.1f %s" % (
                "%s_%d" % (g, i), rep["L"], rep["L_ref"], rep["miss_db"], rep["peak"], rep["crest_gap"],
                "" if rep.get("level_ok", True) and rep.get("peak_ok", True) else "  <-- LEVEL/PEAK"))
    cr.entries = old + cr.entries
    cr.dump()
    with open(LEVELS, "w") as f:
        json.dump(dict(sorted(levels.items())), f, indent=1)


if __name__ == "__main__":
    with warnings.catch_warnings():
        warnings.simplefilter("ignore", RuntimeWarning)
        main(sys.argv[1:])
