#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): the menu screams are now ElevenLabs takes processed by audio/screams_el.py, which imports
this file's distance chain, band fit, crest fit and level offsets unchanged. Running this file would overwrite them
with the old formant performances below (and write audio/credits/screams.json). Kept for reference, as that toolkit,
and because music/samples.py imports its voice model (seg, VOWELS, render_voice).

Distant human screams behind the main menu, remade in the PS2 style (brief section 2.H).

WHAT THEY ARE. Seven files, audio/screams/scream_{aaah,agony,cries,help,no_no,nooo,why}.ogg, played
only by scripts/menu_scene.gd (_scream): AudioStreamPlayer3D on the dry SFX bus, 26-48 m from the
camera and 1-4 m up, unit_size 9, max 150 m, volume 0..+4 dB, pitch 0.95-1.05, one every 8-19 s (20 %:
3-6 s), never the same file twice in a row, the first at about 30 s. Men screaming somewhere out in the
dark. "help" ("help... HELP"), "no_no" ("no, no, NO"), "nooo" and "why" are words and must stay
intelligible; "aaah", "agony" and "cries" (three sobbing "ah"s) are wordless.

HOW THEY ARE BUILT. There is no recording of these words in the library, and the brief allows no
recognisable words from any recording but our own, so the voice is this file's formant performance,
the one the menu has always had (render_voice: a pressed glottal pulse train with jitter, shimmer,
period doubling and voice cracks through five moving formant resonators; consonants h, n, l, p; the
original seeds 100-106, so the same words, timings and pitch contours). What is new is everything
around it, the era's way of building a far-off voice from a performance:
  1. perform(): the voice rendered with render_voice_parts' two optional controls (their randomness
     from a second generator, so the voice's own draws and words are untouched): a human vibrato
     (rate wandering +-15 %, depth 0.4-1.5x, delayed onset; not one fixed LFO) and real period
     doubling at full effort (alternate glottal cycles alternately longer/shorter and weaker, plus
     an alternate-cycle weighting (1 + k sin(pi x glottal phase)) locked to the glottis, k per scream
     in PLAN: pdk). That puts a whole subharmonic series (every odd multiple of f0/2) under the
     voice's own formants, f0/2 sitting about level with the fundamental (-3 to +2 dB), never a lone
     sub-octave line. Then rasp: the voice's own upper band driven into tanh, band-passed 1.8-5 kHz
     (harsh upper harmonics that follow the formants, so the vowel stays the vowel; help and why
     already carry bright e/i vowels and h/p consonants, so they get almost none). The render's last
     segment still carries breath when the array stops, so the last 0.25 s is faded (cos^2): without
     it the voice's end was a 10-15 dB step through 2-7 kHz.
  2. Under the wordless aaah, agony and cries only: UncleSigmund's CC0 male "ahhh" yell (lib/voice),
     started where the voice gets loud and shaped by the voice's envelope, -9/-9/-12 dB: a real
     throat under the synthetic one (the brief allows the two CC0 screams only as wordless layers).
  3. distance_ps2(): high-pass 130 Hz, chest +3 dB at 220 Hz, tanh 1.5 dB (a touch), air absorption
     (low-pass 4.2 kHz, 24 dB/oct), +2 dB presence at 1.1 kHz, then a baked distant space: ps2fx's
     SPU-like reverb, preset "distant" (early reflections 30/52/79/118 ms, tail run at 22.05 kHz,
     nothing above 5.5 kHz) with rt60 3.0 s, fed through a 280 Hz-2.6 kHz band (the reflections
     travel further and lose more air, the preset's early taps are otherwise flat to 4 kHz; and the
     tail must not hum with the voice's low partials), wet -8 dB re dry (no_no and cries -6: their
     loudest syllable is the last one). The old files were about half reverb (3.2 s, wet ~ dry),
     which smeared the words.
  4. fit_bands (a gentle zero-phase tilt onto the brief's band windows, at most 10 dB, never adding
     sub-bass or air, and no futile boost of an 80-250 Hz band the voice cannot fill), finish
     (trimmed: no digital silence, natural decay to -64 dB), fit_crest (the mix rule's peak window:
     a 2-4 dB glottal-attack accent, a 63 ms smooth gain bump, on the later syllable onsets and the
     loudest moment where the render is too dense; a slow limiter where too peaky), match_ref (Mmax parity with the file replaced, E2; aaah +0.15 and why -0.15 dB off exact
     parity, OFFSET, to keep the 7 files' spread under the brief's 2 dB).
Written UNMASTERED, 48 kHz mono; audio/ps2.py masters them at store 16000 (content to 7.2 kHz).
Self-contained: uses ps2fx only (nothing from zombies.py). Seeded: a re-run gives the same files.

SOURCES. lib/voice/unclesigmund_ahhh_cc0_freesound.wav (UncleSigmund, CC0, Wikimedia Commons
"UncleSigmund - ahhh (cc0) (freesound).mp3") in aaah, agony, cries. Everything else is synthesized
here. Credits: audio/credits/screams.json.

TARGETS OUTSIDE THE BRIEF'S ROW (measured on mastered copies; every HARD check and the mix rule pass):
  - 80-250 Hz (3-12 %): aaah 0.0, agony 0.1, cries 0.0, why 2.9 %. A 400-560 Hz scream has nothing
    below 250 Hz but its subharmonics, and its f0/2 sits at 235-290 Hz, at or above the band's top
    (the CC0 recorded male yell in lib/voice measures 0.0 % there too). Only a sub-octave line far
    louder than the fundamental filled it (the previous build's f0/2 sine, +10..+16 dB over f0, a
    ruler-straight hum that rang on in the tails); brief 4.3 forbids that "one pure line". why's
    f0/2 is about 1.7 dB over its fundamental already.
  - tail40 (1500-3500 ms): agony 1.23 s, cries 1.44 s, no_no 1.34 s. tail40 runs from the loudest
    5 ms moment: in agony that is a 0.0 dB tie between 0.30 s (2.4 s of tail from there) and 1.65 s;
    no_no and cries peak on their last syllable. Their baked tails run 0.7-1.1 s after the voice;
    more wet brings back the old smear of the words.
  - crest100 (9-14 dB): no_no 16.9, why 15.5: the first 100 ms is a soft consonant ("n", "w")
    rising into the vowel; the first syllable is deliberately not accented.

Usage:  python3 audio/screams.py [names...]   -> audio/screams/scream_<name>.ogg (+ credits when all
        seven are built). GP_SCREAMS_DEBUG=<dir> also writes each dry performance there.

Importers: music/samples.py imports seg, VOWELS and render_voice (and swaps VOWELS for a female set
while it renders; render_voice_parts reads VOWELS at call time, so that still works). zombies.py
keeps its own copy (_render_voice); forest.py no longer imports this file. render_voice's signature
and output are unchanged (sample-identical to the original for all seeds and keyword paths: the new
controls are optional and default to the old behaviour), as are the old helpers (lp/hp/bp, distance,
build, write_wav, the scream_* performances).
"""
import os
import subprocess
import wave

import numpy as np
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

SR = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "screams")

# formant frequencies (Hz) and bandwidths for an adult male, nudged up the way
# a shouting vocal tract opens up
VOWELS = {
    "a": ([880, 1280, 2700, 3500, 4500], [110, 120, 170, 250, 320]),
    "o": ([570, 920, 2550, 3400, 4300], [90, 100, 160, 240, 320]),
    "u": ([390, 880, 2350, 3300, 4200], [80, 100, 160, 240, 320]),
    "e": ([640, 1760, 2620, 3500, 4400], [90, 110, 160, 240, 320]),
    "i": ([340, 2250, 2950, 3600, 4500], [70, 120, 170, 250, 320]),
    "n": ([290, 1100, 2300, 3300, 4300], [60, 350, 350, 350, 420]),
    "l": ([380, 1050, 2650, 3400, 4300], [80, 140, 200, 260, 320]),
}


def lp(x, fc, order=2):
    return sosfilt(butter(order, fc / (SR / 2), output="sos"), x)


def hp(x, fc, order=2):
    return sosfilt(butter(order, fc / (SR / 2), btype="high", output="sos"), x)


def bp(x, lo, hi, order=2):
    return sosfilt(butter(order, [lo / (SR / 2), hi / (SR / 2)], btype="band", output="sos"), x)


def smooth_noise(n, rate, rng):
    """Slowly wandering noise in [-1, 1] (for jitter, drift, shimmer)."""
    k = max(2, int(n / SR * rate) + 2)
    pts = rng.uniform(-1, 1, k)
    return np.interp(np.linspace(0, k - 1, n), np.arange(k), pts)


# ------------------------------------------------------------------ voice model

def render_voice(segments, rng, crack_prob=0.25, rough_amt=0.22, jitter_amt=0.012, vib_amt=0.028, vib_rate=None,
                 tp=0.32, tn=0.12, subharm=0.0):
    """segments: list of dicts {dur, ph (vowel key or 'h'/'p'/'_'), f0, amp, breath}.
    Values are targets reached at the END of each segment (linear glide). Returns (y, n).
    (music/samples.py calls this: its signature and output stay as they were.)"""
    y, n, _ = render_voice_parts(segments, rng, crack_prob, rough_amt, jitter_amt, vib_amt, vib_rate, tp, tn, subharm)
    return y, n


def render_voice_parts(segments, rng, crack_prob=0.25, rough_amt=0.22, jitter_amt=0.012, vib_amt=0.028,
                       vib_rate=None, tp=0.32, tn=0.12, subharm=0.0, vib_ctl=None, pd_ctl=None):
    """render_voice, also returning the voice's internals (dict: ph = glottal phase in cycles, f0 =
    the final f0 track, amp = the amplitude track, shimmer). Same rng draws in the same order: the
    same voice. With the two optional controls left at None the output is sample-identical to
    render_voice (music/samples.py relies on that). Both take their randomness from their own
    generator, never from rng, so the words, timings and pitch contours stay the same:
      vib_ctl = dict(rng=<Generator>, rate_wander=0.15, depth=(0.4, 1.5), wander_hz=1.5,
                     onset=(0.15, 0.4)): a human vibrato instead of one fixed LFO: the rate
                     wanders +-rate_wander around the drawn rate, the depth between depth[0] and
                     depth[1] x vib_amt (smooth noise at wander_hz), and it sets in after a random
                     onset delay (s) with a 0.4 s ramp.
      pd_ctl = dict(rng=<Generator>, amp=(0.15, 0.55), time=(0.0, 0.05), wander_hz=2.0): real
                     period doubling: alternate glottal cycles are weaker (amp, replacing
                     rough_amt) and alternately longer/shorter (time = fraction of the period),
                     both wandering, both scaled by the voice's effort (its amplitude track). This
                     puts energy at every odd multiple of f0/2, shaped by the formants."""
    # build per-sample parameter tracks
    times = [0.0]
    for s in segments:
        times.append(times[-1] + s["dur"])
    n = int(times[-1] * SR)
    t = np.arange(n) / SR
    keys = ["f0", "amp", "breath"]
    tracks = {}
    for k in keys:
        vals = [segments[0][k]] + [s[k] for s in segments]
        tracks[k] = np.interp(t, times, vals)
    # formant tracks: each segment's phoneme shape is the target at its end;
    # consonants 'h'/'p'/'_' borrow the shape of the next voiced segment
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
    start_shape = shape(0)
    for f in range(5):
        fv = [start_shape[0][f]] + [shape(i)[0][f] for i in range(len(segments))]
        bv = [start_shape[1][f]] + [shape(i)[1][f] for i in range(len(segments))]
        # formants move a little faster than the segment glide (articulation)
        fmt_f[f] = np.interp(t, times, fv)
        fmt_b[f] = np.interp(t, times, bv)

    f0 = tracks["f0"]
    # vibrato + slow drift + jitter: a straining human voice is never steady
    vr = vib_rate if vib_rate else rng.uniform(5.0, 6.5)
    if vib_ctl is None:
        vib = 1 + vib_amt * np.sin(2 * np.pi * vr * t) * np.clip(t / 0.4, 0, 1)
    else:
        vg = vib_ctl["rng"]
        wz = vib_ctl.get("wander_hz", 1.5)
        rate = vr * (1 + vib_ctl.get("rate_wander", 0.15) * smooth_noise(n, wz, vg))
        dlo, dhi = vib_ctl.get("depth", (0.4, 1.5))
        depth = vib_amt * (dlo + (dhi - dlo) * 0.5 * (1 + smooth_noise(n, wz * 1.3, vg)))
        o0, o1 = vib_ctl.get("onset", (0.15, 0.4))
        d0 = vg.uniform(o0, o1)
        vib = 1 + depth * np.sin(2 * np.pi * np.cumsum(rate) / SR + vg.uniform(0, 2 * np.pi)) \
            * np.clip((t - d0) / 0.4, 0, 1)
    drift = 1 + 0.035 * smooth_noise(n, 3.0, rng)
    jit = 1 + jitter_amt * smooth_noise(n, 180.0, rng)
    f0 = f0 * vib * drift * jit
    # voice cracks: brief upward breaks
    if rng.uniform() < crack_prob * 4:
        for _ in range(rng.integers(1, 3)):
            if rng.uniform() < crack_prob * 2:
                c0 = rng.uniform(0.25, 0.8) * times[-1]
                cl = rng.uniform(0.06, 0.16)
                m = (t > c0) & (t < c0 + cl)
                f0[m] *= rng.uniform(1.18, 1.35)
    ph = np.cumsum(f0 / SR)
    pd_amp = None
    if pd_ctl is not None:
        pg = pd_ctl["rng"]
        wz = pd_ctl.get("wander_hz", 2.0)
        eff = np.clip(tracks["amp"], 0, 1)
        a0, a1 = pd_ctl.get("amp", (0.15, 0.55))
        pd_amp = (a0 + (a1 - a0) * 0.5 * (1 + smooth_noise(n, wz, pg))) * eff
        t0_, t1_ = pd_ctl.get("time", (0.0, 0.05))
        d = (t0_ + (t1_ - t0_) * 0.5 * (1 + smooth_noise(n, wz * 0.8, pg))) * eff
        # warp the phase inside each pair of cycles: the first takes (1+d)/2 of the pair's time,
        # the second (1-d)/2 (continuous and monotonic: no clicks)
        q = ph / 2.0
        u = q % 1.0
        h1 = (1 + d) / 2
        ph = 2 * np.floor(q) + np.where(u < h1, u / h1, 1 + (u - h1) / (1 - h1))
    p = ph % 1.0
    cyc = np.floor(ph).astype(int)
    # pressed phonation: short open phase, sharp closure (bright, strained)
    g = np.where(p < tp, 0.5 * (1 - np.cos(np.pi * p / tp)),
                 np.where(p < tp + tn, np.cos(np.pi * (p - tp) / (2 * tn)), 0.0))
    src = np.diff(g, prepend=0.0) * SR / np.maximum(f0, 50.0) * 0.08
    # shimmer + a little period doubling = the roughness of a scream
    shimmer = 1 + 0.12 * smooth_noise(n, 90.0, rng)
    if pd_amp is None:
        rough = 1 - rough_amt * (cyc % 2) * np.clip(tracks["amp"], 0, 1)
    else:
        rough = 1 - pd_amp * (cyc % 2)
    voiced = src * shimmer * rough * tracks["amp"]
    if subharm > 0.0:
        # vocal fry / growl: a sub-octave pulse riding on the voice
        sub_p = (ph * 0.5) % 1.0
        voiced += np.where(sub_p < 0.12, np.sin(np.pi * sub_p / 0.12), 0.0) * subharm * tracks["amp"] * 0.6
    # breath: aspiration noise, pulsing with the glottal cycle
    asp = bp(rng.standard_normal(n), 700, 7000) * (0.35 + 0.65 * g)
    excitation = voiced + asp * tracks["breath"] * 0.5

    # cascade of five formant resonators, coefficients updated every 64 samples
    y = excitation
    block = 64
    for f in range(5):
        out = np.zeros(n)
        z = np.zeros(2)
        for i in range(0, n, block):
            F = fmt_f[f, i]
            B = fmt_b[f, i]
            r = np.exp(-np.pi * B / SR)
            b1 = 2 * r * np.cos(2 * np.pi * F / SR)
            b2 = -r * r
            a0 = 1 - b1 - b2
            seg = y[i:i + block]
            o, z = lfilter([a0], [1, -b1, -b2], seg, zi=z)
            out[i:i + block] = o
        y = out
    # lip radiation (first difference) and a gentle presence lift
    y = np.diff(y, prepend=0.0)
    return y, n, dict(ph=ph, f0=f0, amp=tracks["amp"], shimmer=shimmer)


def seg(dur, ph, f0, amp, breath=0.08):
    return {"dur": dur, "ph": ph, "f0": f0, "amp": amp, "breath": breath}


def burst(n_len, rng):
    b = hp(rng.standard_normal(n_len), 1500) * np.exp(-np.arange(n_len) / (0.006 * SR))
    return b


# ------------------------------------------------------------------ the screams

def scream_aaah(rng):
    pk = rng.uniform(470, 560)
    return [seg(0.05, "h", 230, 0.0, 0.9), seg(0.12, "a", pk * 0.85, 1.0, 0.25), seg(0.5, "a", pk, 1.0, 0.15),
            seg(0.9, "a", pk * 1.05, 0.95, 0.15), seg(0.55, "a", pk * 0.7, 0.5, 0.35), seg(0.25, "a", pk * 0.5, 0.0, 0.5)]


def scream_nooo(rng):
    pk = rng.uniform(420, 500)
    return [seg(0.02, "n", 240, 0.0, 0.0), seg(0.14, "n", 280, 0.55, 0.02), seg(0.14, "o", pk * 0.9, 1.0, 0.1),
            seg(0.9, "o", pk, 1.0, 0.12), seg(0.45, "u", pk * 0.8, 0.7, 0.2), seg(0.3, "u", pk * 0.55, 0.0, 0.4)]


def scream_help(rng):
    p1 = rng.uniform(360, 420)
    p2 = rng.uniform(470, 540)
    return [seg(0.06, "h", 250, 0.0, 0.9), seg(0.08, "e", p1, 1.0, 0.2), seg(0.28, "e", p1 * 1.05, 0.95, 0.15),
            seg(0.08, "l", p1 * 0.9, 0.7, 0.05), seg(0.07, "_", p1 * 0.9, 0.0, 0.0), seg(0.38, "_", p1, 0.0, 0.0),
            seg(0.07, "h", 300, 0.0, 0.9), seg(0.12, "e", p2 * 0.9, 1.0, 0.2), seg(0.8, "e", p2, 1.0, 0.15),
            seg(0.12, "l", p2 * 0.85, 0.7, 0.05), seg(0.08, "_", p2 * 0.8, 0.0, 0.0), seg(0.3, "_", 200, 0.0, 0.0)], [
            # 'p' release bursts at the two plosives (seconds into the scream)
            0.06 + 0.08 + 0.28 + 0.08 + 0.07, sum([0.06, 0.08, 0.28, 0.08, 0.07, 0.38, 0.07, 0.12, 0.8, 0.12, 0.08])]


def scream_cries(rng):
    out = []
    base = rng.uniform(380, 430)
    for k, (d, gap) in enumerate([(0.35, 0.28), (0.4, 0.25), (1.1, 0.0)]):
        pk = base * (1 + 0.12 * k)
        out += [seg(0.04, "h", pk * 0.7, 0.0, 0.8), seg(0.08, "a", pk, 1.0, 0.2), seg(d, "a", pk * 0.92, 0.9, 0.2),
                seg(0.12, "a", pk * 0.7, 0.0, 0.5)]
        if gap:
            out += [seg(gap, "_", pk * 0.7, 0.0, 0.05)]
    return out


def scream_no_no(rng):
    out = []
    base = rng.uniform(300, 340)
    for k in range(3):
        pk = base * (1 + 0.15 * k)
        out += [seg(0.02, "n", pk * 0.8, 0.0, 0.0), seg(0.08, "n", pk * 0.85, 0.6, 0.02), seg(0.06, "o", pk, 1.0, 0.1),
                seg(0.24 + 0.1 * k, "o", pk * 1.05, 0.95, 0.12), seg(0.08, "u", pk * 0.8, 0.0, 0.3), seg(0.16, "_", pk * 0.8, 0.0, 0.0)]
    out += [seg(0.5, "_", 200, 0.0, 0.0)]
    return out


def scream_why(rng):
    pk = rng.uniform(450, 520)
    return [seg(0.05, "u", 260, 0.0, 0.2), seg(0.12, "u", pk * 0.75, 0.9, 0.12), seg(0.35, "a", pk, 1.0, 0.12),
            seg(0.7, "i", pk * 1.08, 1.0, 0.12), seg(0.4, "i", pk * 0.75, 0.55, 0.3), seg(0.25, "i", pk * 0.5, 0.0, 0.5)]


def scream_agony(rng):
    pk = rng.uniform(380, 440)
    return [seg(0.06, "h", 220, 0.0, 0.9), seg(0.25, "a", pk, 1.0, 0.3), seg(0.5, "o", pk * 1.1, 1.0, 0.25),
            seg(0.6, "a", pk * 1.15, 1.0, 0.25), seg(0.5, "a", pk * 0.8, 0.6, 0.45), seg(0.35, "a", pk * 0.55, 0.0, 0.6)]


SCREAMS = {"aaah": scream_aaah, "nooo": scream_nooo, "help": scream_help, "cries": scream_cries,
           "no_no": scream_no_no, "why": scream_why, "agony": scream_agony}


# ------------------------------------------------------------------ distance

def make_ir(rng, t60=3.2, length=4.5):
    n = int(length * SR)
    t = np.arange(n) / SR
    nz = rng.standard_normal(n)
    ir = (lp(nz, 5000) * np.exp(-t / 0.4) * 0.3 + lp(nz, 1400) * (1 - np.exp(-t / 0.4))) * np.exp(-6.9 * t / t60)
    # a couple of slap echoes off distant buildings
    for d, g in [(0.11, 0.5), (0.23, 0.35), (0.41, 0.2)]:
        ir[int(d * SR)] += g
    ir = np.concatenate([np.zeros(int(0.04 * SR)), ir])
    return ir / np.sqrt(np.sum(ir ** 2))


def distance(y, rng):
    y = hp(y, 160)
    y = np.tanh(y / (np.max(np.abs(y)) + 1e-9) * 1.4) * 0.8  # a raw throat, not a bitcrusher
    y = lp(y, 4200)  # air absorption over distance
    ir = make_ir(rng)
    wet = fftconvolve(y, ir)
    dry = np.concatenate([y, np.zeros(len(wet) - len(y))])
    out = dry * 0.55 + wet * 0.5
    fade = np.clip((len(out) - np.arange(len(out))) / (0.5 * SR), 0, 1)
    out *= fade
    return out / (np.max(np.abs(out)) + 1e-9) * 0.9


def write_wav(path, mono):
    pcm = (np.clip(mono, -1, 1) * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def build(name, fn, seed, keep_dry=False):
    rng = np.random.default_rng(seed)
    res = fn(rng)
    bursts = []
    if isinstance(res, tuple):
        segs, bursts = res
    else:
        segs = res
    y, n = render_voice(segs, rng)
    for bt in bursts:
        i = int(bt * SR)
        b = burst(int(0.03 * SR), rng) * 0.25 * np.max(np.abs(y))
        m = max(0, min(len(b), n - i))
        y[i:i + m] += b[:m]
    dry = y / (np.max(np.abs(y)) + 1e-9)
    return dry, distance(dry, rng)




# ================================================================== the PS2-era remake (brief 2.H)
#
# Everything below is self-contained on purpose: it uses ps2fx (the shared toolkit) and nothing
# from zombies.py, so the zombie generator can change freely.

# Per scream: seed (the original ones, 100 + index in SCREAMS, so the words and pitch contours are the
# ones the menu has always had), rasp dB re the voice, the CC0 yell layer dB (None: no layer), and
# optionally wet dB, rt60 s, fmargin (fit_bands' margin when the chest band is out of reach) and pdk
# (the period doubling's alternate-cycle weighting range, default 0.8-1.6; no_no and why, the lowest voices, 1.3-2.2 so their f0/2 (150-260 Hz) fills the brief's
# 80-250 Hz chest band).
PLAN = {
    "aaah": dict(seed=100, rasp=-8.0, yell=-9.0, rt60=3.0, fmargin=0.03),
    "nooo": dict(seed=101, rasp=-8.0, yell=None, rt60=3.0),
    "help": dict(seed=102, rasp=-22.0, yell=None, rt60=3.0),
    "cries": dict(seed=103, rasp=-8.0, yell=-12.0, wet=-6.0, rt60=3.0),
    "no_no": dict(seed=104, rasp=-8.0, yell=None, wet=-6.0, rt60=3.0, pdk=(1.3, 2.2)),
    "why": dict(seed=105, rasp=-24.0, yell=None, rt60=3.0, pdk=(1.3, 2.2)),
    "agony": dict(seed=106, rasp=-8.0, yell=-9.0, rt60=3.0),
}
YELL = "voice/unclesigmund_ahhh_cc0_freesound"

# Deliberate offsets from exact Mmax parity (dB, well inside the +-1.5 dB window): the old files span
# 1.9 dB (why -10.7 .. aaah -12.6), at the edge of the brief's 2 dB spread for a group; these pull
# the two ends in by 0.15 dB each so the measured spread stays clear of it.
OFFSET = {"aaah": 0.15, "why": -0.15}

# The brief's band windows for the screams (2.H): % of power <80 / 80-250 / 250-2k / 2-6k / >6k.
BANDS_SCREAM = [(0, 0.5), (3, 12), (70, 90), (5, 15), (0, 1)]
EDGES = [0, 80, 250, 2000, 6000, 24000]


def _fx():
    import sys
    sys.dont_write_bytecode = True
    sys.path.insert(0, HERE)
    import ps2fx
    return ps2fx


def perform(name, rasp_db=-12.0, pd=(0.1, 0.35), pd_time=(0.0, 0.06), pdk=(0.8, 1.6), fade_s=0.25):
    """The dry performance of one scream at the toolkit's render rate (48 kHz), normalised: the
    original formant voice (same seed, same segments, same rng draws, so the same words and
    contours), rendered with two of render_voice_parts' optional controls (their randomness from
    a second generator, so the voice's own draws are untouched):
      - real period doubling (pd_ctl): a screaming throat drops in and out of it; alternate glottal
        cycles weaker (pd) and alternately longer and shorter (pd_time, fraction of the period),
        wandering, scaled by effort. Energy appears at every odd multiple of f0/2 (150-280 Hz and
        up, between the harmonics), shaped by the formants like the rest of the voice: the chest
        the 80-250 Hz band needs, and the rough, unstable partials of a strained voice.
      - a human vibrato (vib_ctl): rate wandering +-15 %, depth 0.4-1.5x, a delayed onset, instead
        of one fixed 5-6.5 Hz sine for the whole file.
    Plus rasp: the voice's own 1.4 kHz+ band driven hard into tanh and band-passed 1.8-5 kHz, so
    the harsh upper harmonics follow the voice's formants (the vowel stays the vowel) and give the
    2-6 kHz edge the cascade formant filter lacks.
    The voice's last segment still carries breath when the render stops (the dry performance
    ends 15-28 dB under its peak and drops to zero), so the last fade_s is faded out (cos^2):
    without it the dry end showed as a 10-15 dB step through 2-7 kHz once the wet tail no longer
    hid it."""
    fx = _fx()
    rng = np.random.default_rng(PLAN[name]["seed"])
    res = SCREAMS[name](rng)
    segs, bursts = (res if isinstance(res, tuple) else (res, []))
    r2 = np.random.default_rng(PLAN[name]["seed"] + 1000)   # the controls' own draws: the voice is untouched
    y, n, parts = render_voice_parts(
        segs, rng,
        vib_ctl=dict(rng=r2, rate_wander=0.15, depth=(0.4, 1.5), wander_hz=1.5, onset=(0.1, 0.35)),
        pd_ctl=dict(rng=r2, amp=pd, time=pd_time, wander_hz=2.0))
    for bt in bursts:
        i = int(bt * SR)
        b = burst(int(0.03 * SR), rng) * 0.25 * np.max(np.abs(y))
        m = max(0, min(len(b), n - i))
        y[i:i + m] += b[:m]
    # the period doubling's alternate-cycle weighting, phase-locked to the (warped) glottis: the
    # voice times (1 + k sin(pi x glottal phase)) makes every other cycle stronger, which moves
    # each harmonic h f0 to (h +- 1/2) f0 at k/2 its level: a full subharmonic series under the
    # same formant envelope (f0/2 about 9-16 dB under the fundamental), smooth (no splatter)
    r3 = np.random.default_rng(PLAN[name]["seed"] + 2000)
    eff = np.clip((parts["amp"] - 0.6) / 0.4, 0, 1)    # only at full effort: not in the onsets and fades
    k = (pdk[0] + (pdk[1] - pdk[0]) * 0.5 * (1 + smooth_noise(n, 2.5, r3))) * eff
    y = y * (1 + k * np.sin(np.pi * parts["ph"]))
    y = y / (np.max(np.abs(y)) + 1e-12)
    hi = hp(y, 1400, order=2)
    rasp = bp(np.tanh(hi / (np.max(np.abs(hi)) + 1e-12) * 4.0), 1800, 5000)
    rasp *= np.sqrt(np.mean(y ** 2)) / (np.sqrt(np.mean(rasp ** 2)) + 1e-12) * 10 ** (rasp_db / 20)
    v = fx.resample(y + rasp, SR, fx.SR)
    if fade_s:
        k = fx.n_(fade_s, fx.SR)
        v[-k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2
    return v / (np.max(np.abs(v)) + 1e-12)


def _env(fx, x, ms=25.0):
    e = fx.follow(x, fx.SR, 3.0, ms)
    return e / (np.max(e) + 1e-12)


def _from_hit(fx, x, db=-14.0, pre=0.006):
    """Start a recording just before it gets loud (within db of its 5 ms RMS peak)."""
    e = fx.rms_env(x, fx.SR, 5.0)
    i = int(np.argmax(e >= np.max(e) * 10 ** (db / 20)))
    return fx.fade_in(x[max(0, i - fx.n_(pre, fx.SR)):], fx.SR, 3)


def yell_layer(fx, y, cr, out, db):
    """The CC0 male "ahhh" yell (wordless) riding under a wordless scream: started where the voice
    gets loud, shaped by the voice's own envelope so it adds a real throat without adding a word."""
    a, _, _ = cr.load(YELL, output=out, sr=fx.SR, quiet=True,
                      use="wordless yell layer under the synthetic scream, following its envelope, %+.0f dB" % db)
    a = _from_hit(fx, a / (np.max(np.abs(a)) + 1e-12), -10, 0.01)
    st = int(np.argmax(_env(fx, y, 40) > 0.3))
    a = fx.pad(fx.shift(a, fx.SR, st / fx.SR), len(y)) * _env(fx, y, 80)
    return fx.mix([(y, 0, 0), (a / (np.max(np.abs(a)) + 1e-12), 0, db)], fx.SR)


def distance_ps2(fx, y, wet_db=-8.0, rt60=1.8, send_hp=280.0):
    """The era's way of putting a voice far away: a band like a voice across a compound (high-pass
    130 Hz, chest kept at 220 Hz), a touch of tanh saturation (the strained throat, and a slightly
    'recorded' grain), air absorption (low-pass 4.2 kHz, 24 dB/oct), presence at 1.1 kHz, then a baked distant
    space: ps2fx's SPU-like reverb with the 'distant' preset (early reflections at 30/52/79/118 ms,
    a 1.8 s tail run at 22.05 kHz, nothing above 5.5 kHz) fed through a further 2.6 kHz low-pass,
    because a reflection travels further than the direct sound and loses more air (the preset's
    own send is flat to 4 kHz: its early taps are undamped). Wet energy wet_db re the dry."""
    R = fx.SR
    y = fx.highpass(y, R, 130, order=2)
    y = fx.peak(y, R, 220, 3.0, q=0.9)
    y = fx.saturate(y, 1.5, "tanh")
    y = fx.lowpass(y, R, 4200, order=4)
    y = fx.peak(y, R, 1100, 2.0, q=0.8)
    send = fx.highpass(fx.lowpass(y, R, 2600, order=2), R, send_hp, order=2)
    w = fx.baked(send, R, "distant", dry=False, rt60=rt60)
    w *= np.sqrt(np.sum(y ** 2) * 10 ** (wet_db / 10) / (np.sum(w ** 2) + 1e-20))
    return fx.pad(y, len(w)) + w


def _shares(y, sr):
    S = np.abs(np.fft.rfft(y * np.hanning(len(y)))) ** 2
    f = np.fft.rfftfreq(len(y), 1 / sr)
    tot = S.sum() + 1e-20
    return np.array([100 * S[(f >= EDGES[k]) & (f < EDGES[k + 1])].sum() / tot for k in range(5)])


def fit_bands(fx, y, rel, margin=0.3, iters=10, max_db=10.0, freeze=(), fmargin=0.08):
    """A smooth zero-phase tilt, just enough that each band's share lands inside the brief's window
    (judged on the in-memory mastering preview, as the game will hold it). Each step is the odds
    ratio (a band holding 90 % needs far more than 10log10(84/90) dB to reach 84 %). A band the tilt
    cannot fill (the 80-250 Hz chest of a 400-560 Hz scream, whose f0/2 sits at 235-290 Hz: still
    under half its window after the full boost) is left flat instead: boosting an empty band only
    lifts 250-300 Hz and pushes the 250-2k share over its window. freeze: band indices given no tilt
    of their own (they follow the 250-2k band)."""
    R = fx.SR
    P = fx.n_(0.25, R)
    n0 = len(y)
    y0 = y
    y = np.concatenate([np.zeros(P), y, np.zeros(P)])
    f = np.fft.rfftfreq(len(y), 1 / R)
    centres = np.array([50, 150, 700, 3500, 8000])
    total = np.zeros(5)
    for _ in range(iters):
        p, psr = (fx.preview(y, R, rel) if freeze else
                  fx.preview(y, R, None, store=16000, loop=False, exact=False))
        sh = _shares(p, psr)
        want = np.array([min(sh[k], hi - margin * (hi - lo)) if lo == 0 else
                         np.clip(sh[k], lo + margin * (hi - lo), hi - margin * (hi - lo))
                         for k, (lo, hi) in enumerate(BANDS_SCREAM)])   # never add sub-bass or air
        for k in freeze:
            want[k] = sh[k]
        if np.all(np.abs(want - sh) < (0.15 if freeze else 0.5)):
            break
        odds = lambda v: (v + 1e-3) / (100.0 - v + 1e-3)
        g = 10 * np.log10(odds(want) / odds(sh)) * 0.7    # damped: every band's step moves the others
        for k in freeze:
            g[k] = g[2]                                      # frozen = no tilt there, relative to the voice
        g = np.clip(g, -max_db - total, max_db - total)
        total += g
        curve = np.interp(np.log10(np.maximum(f, 20)), np.log10(centres), g)
        y = np.fft.irfft(np.fft.rfft(y) * 10 ** (curve / 20), len(y))
    if 1 not in freeze:
        p, psr = fx.preview(y, R, None, store=16000, loop=False, exact=False)
        if _shares(p, psr)[1] < 0.5 * BANDS_SCREAM[1][0]:
            # without the chest band the other windows only just fit (250-2k <= 90 needs 2-6k >= ~9.5 %
            # when 2-6k may hold at most 15): aim with a narrower margin, fmargin (aaah 0.03: its
            # mids average ~1150 Hz, so every % moved into 2-6k costs it the centroid's 1300 Hz limit)
            # (judged on the exact mastering preview: the quick one reads 250-2k about 0.6 % low)
            return fit_bands(fx, y0, rel, fmargin, 25, max_db, freeze=tuple(freeze) + (1,))
    return y[P:P + n0], total


def syllable_onsets(fx, y, rise_db=-14.0, gap_s=0.06):
    """Sample indices where a syllable starts: the 20 ms RMS envelope rises through rise_db (re its
    maximum) after at least gap_s below it (the file's first onset always counts)."""
    e = 20 * np.log10(fx.rms_env(y, fx.SR, 20.0) + 1e-12)
    e -= e.max()
    above = e > rise_db
    out, quiet = [], fx.n_(gap_s, fx.SR)
    for i in np.where(above[1:] & ~above[:-1])[0] + 1:
        if not out or (~above[max(0, i - quiet):i]).all():
            out.append(int(i))
    return out


def accent(fx, y, db, at=None):
    """A hard glottal attack on each syllable: a smooth gain bump (3 ms rise, 10 ms hold, 50 ms fall,
    raised cosine) of db dB starting 10 ms before each onset. Smooth enough not to splatter (no
    broadband clicks), short enough that the 400 ms loudness barely moves: it raises the peak, as a
    real scream's first instant does."""
    R = fx.SR
    g = np.zeros(len(y))
    a, h, r = fx.n_(0.003, R), fx.n_(0.010, R), fx.n_(0.050, R)
    shape = np.concatenate([0.5 - 0.5 * np.cos(np.pi * np.arange(a) / a), np.ones(h),
                            0.5 + 0.5 * np.cos(np.pi * np.arange(r) / r)])
    for i in (syllable_onsets(fx, y) if at is None else at):
        i0 = max(0, i - fx.n_(0.010, R))
        k = min(len(shape), len(y) - i0)
        g[i0:i0 + k] = np.maximum(g[i0:i0 + k], shape[:k])
    return y * 10 ** (db * g / 20)


def fit_crest(fx, y, rel, slack=0.8):
    """Give the render the peak-to-Mmax ratio the mix rule's peak window needs (brief 3, rule 5),
    aiming slack dB under the reference peak: too dense -> a glottal-attack accent on each syllable
    (accent(), the smallest of 2..10 dB that is enough); too peaky -> a slow, smooth limiter (a fast
    one, like a fast transient shaper, splatters every gain step into a broadband click, which showed
    as vertical stripes through the voice). Returns (y, gap dB, actions)."""
    t = fx.target(rel)
    want = (t["peak_ref"] - slack) - t["L_ref"]
    pm_of = lambda z: fx.peak_db(z) - fx.mmax(z, fx.SR)
    y = fx.normalize(y, 0.0)
    acts = []
    if pm_of(y) < want - 0.1:
        on = syllable_onsets(fx, y)
        top = int(np.argmax(fx.rms_env(y, fx.SR, 20.0)))      # and the loudest moment, the cry's peak
        if all(abs(top - i) > fx.n_(0.15, fx.SR) for i in on):
            on = sorted(on + [top])
        if len(on) > 1:
            on = on[1:]          # not the file's first 100 ms: the brief's crest100 window (9-14 dB) sits there
        for db in (2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 10.0):
            z = fx.normalize(accent(fx, y, db, on), 0.0)
            if pm_of(z) >= want - 0.1 or db == 10.0:
                y = z
                acts.append("accent %+g dB at %d onsets" % (db, len(on)))
                break
    for _ in range(4):
        pm = pm_of(y)
        if pm <= want + 0.3:
            break
        y = fx.normalize(fx.limit(y, fx.SR, -(pm - want) * 1.1, release_ms=150, lookahead_ms=6), 0.0)
        acts.append("limit %.1f dB" % ((pm - want) * 1.1))
    return y, pm_of(y) - want, acts


def build_ps2(name, cr, debug_dir=None):
    """One scream, era style, written UNMASTERED (48 kHz mono) to audio/screams/scream_<name>.ogg."""
    fx = _fx()
    p = PLAN[name]
    rel = "screams/scream_%s" % name
    out = "audio/%s.ogg" % rel
    y = perform(name, p["rasp"], p.get("pd", (0.1, 0.35)), p.get("pd_time", (0.0, 0.06)), p.get("pdk", (0.8, 1.6)))
    if debug_dir:
        fx.write(os.path.join(debug_dir, "dry_%s.wav" % name), y * 0.5, fx.SR)
    if p["yell"] is not None:
        y = yell_layer(fx, y, cr, out, p["yell"])
    y = distance_ps2(fx, y, p.get("wet", -8.0), p.get("rt60", 1.8))
    y, tilt = fit_bands(fx, y, rel, fmargin=p.get("fmargin", 0.08))
    y = fx.finish(y, fx.SR, end_db=-64.0, fade_ms=10)
    y, gap, acts = fit_crest(fx, y, rel)
    y = fx.finish(fx.pad(fx.normalize(y, -1.0), len(y) + fx.n_(0.05, fx.SR)), fx.SR, end_db=-64.0, fade_ms=10)
    y, rep = fx.match_ref(y, fx.SR, rel)
    if OFFSET.get(name):
        y = fx.gain(y, OFFSET[name])
        pv, psr = fx.preview(y, fx.SR, rel)
        rep.update(fx.judge_level(pv, rel, psr))
    path = os.path.join(OUT, "scream_%s.ogg" % name)
    fx.write(path, y, fx.SR)
    os.chmod(path, 0o644)
    rep["tilt_db"] = [round(float(v), 1) for v in tilt]
    rep["crest_gap"] = gap
    rep["crest_acts"] = acts
    return rep


def main():
    import sys
    fx = _fx()
    debug_dir = os.environ.get("GP_SCREAMS_DEBUG")
    if debug_dir:
        os.makedirs(debug_dir, exist_ok=True)
    os.makedirs(OUT, exist_ok=True)
    names = [a for a in sys.argv[1:] if a in PLAN] or list(PLAN)
    cr = fx.Credits("screams")
    for name in names:
        rep = build_ps2(name, cr, debug_dir)
        if not (rep["level_ok"] and rep["peak_ok"]):
            print("WARNING: %s misses the mix rule: %s" % (name, rep))
        print("scream %-6s Mmax %6.1f (ref %6.1f, miss %+.1f)  peak %5.1f  crest gap %+.1f %s  tilt %s" % (
            name, rep["L"], rep["L_ref"], rep["miss_db"], rep["peak"], rep["crest_gap"], rep["crest_acts"], rep["tilt_db"]))
    if len(names) == len(PLAN):
        cr.dump()


if __name__ == "__main__":
    main()
