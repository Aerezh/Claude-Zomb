#!/usr/bin/env python3
"""
Grim Perimeter - soundtrack sketches, synthesized from scratch.

Three layers per track, each also written out as a stem so tracks can be
extended, rearranged or remixed:
  industrial  - the main body: machine drone, friction creaks, ventilation air,
                deep rumble, pistons and steam, mains hum, wind, distant booms
  cello       - a bowed section far in the back, following the guitar's chords
  guitar      - a dark, low acoustic guitar playing written phrases: slowly
                rolled chords, a simple melody answering them, then space

Usage:   python3 compose.py                 # render every track
         python3 compose.py rust_perimeter  # render one
         python3 compose.py --length 180    # longer versions (same material, extended)

Each track is a small score in TRACKS at the bottom: a tempo, guitar phrases
(chords + melody notes on a beat grid), a form that orders the phrases, and
settings for the industrial bed. The form repeats to fill --length, so
longer renders extend the piece. To write more music, add phrases to a track
and put them in its form.
"""
import argparse
import os
import sys

import numpy as np
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

SR = 44100
OUT = os.path.dirname(os.path.abspath(__file__))


# ------------------------------------------------------------------ helpers

def note_hz(name):
    """'D2' -> Hz.  Supports sharps (C#3) and flats (Bb2)."""
    names = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
    n = names[name[0]]
    i = 1
    if name[i] == "#":
        n += 1
        i += 1
    elif name[i] == "b":
        n -= 1
        i += 1
    octave = int(name[i:])
    midi = 12 * (octave + 1) + n
    return 440.0 * 2 ** ((midi - 69) / 12)


def lp(x, fc, order=2):
    return sosfilt(butter(order, min(fc, SR * 0.45) / (SR / 2), output="sos"), x)


def hp(x, fc, order=2):
    return sosfilt(butter(order, fc / (SR / 2), btype="high", output="sos"), x)


def bp(x, lo, hi, order=2):
    return sosfilt(butter(order, [lo / (SR / 2), min(hi, SR * 0.45) / (SR / 2)], btype="band", output="sos"), x)


def peak(x, f0, gain_db, q):
    """RBJ peaking EQ."""
    A = 10 ** (gain_db / 40)
    w = 2 * np.pi * f0 / SR
    al = np.sin(w) / (2 * q)
    b = [1 + al * A, -2 * np.cos(w), 1 - al * A]
    a = [1 + al / A, -2 * np.cos(w), 1 - al / A]
    return lfilter(np.array(b) / a[0], np.array(a) / a[0], x)


def pan(x, p):
    """p in [-1, 1] -> stereo (constant power)."""
    a = (p + 1) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)])


def add_at(buf, sig, t):
    """Mix a stereo or mono signal into a stereo buffer at time t (seconds)."""
    if sig.ndim == 1:
        sig = np.stack([sig, sig])
    i = int(t * SR)
    if i >= buf.shape[1]:
        return
    n = min(sig.shape[1], buf.shape[1] - i)
    buf[:, i:i + n] += sig[:, :n]


def smooth_env(n, attack, release, total):
    t = np.arange(n) / SR
    e = np.clip(t / max(attack, 1e-3), 0, 1)
    e = np.sin(e * np.pi / 2) ** 2
    rel = np.clip((total - t) / max(release, 1e-3), 0, 1)
    return e * rel


def make_ir(t60, length, darkness, rng, predelay=0.03):
    """Stereo reverb impulse response: decaying noise that darkens over time."""
    n = int(length * SR)
    t = np.arange(n) / SR
    out = []
    for ch in range(2):
        nz = rng.standard_normal(n)
        bright = lp(nz, 7000)
        dark = lp(nz, 900)
        mix = np.clip(t / darkness, 0, 1)
        ir = (bright * (1 - mix) + dark * mix) * np.exp(-6.9 * t / t60)
        # a few early reflections
        for k in range(6):
            d = int((0.011 + 0.013 * k + rng.uniform(0, 0.006)) * SR)
            ir[d] += rng.uniform(0.3, 0.7) * (-1) ** k
        pd = int(predelay * SR)
        ir = np.concatenate([np.zeros(pd), ir])[:n]
        out.append(ir / np.sqrt(np.sum(ir ** 2)))
    return out


def reverb(stereo, ir, wet, dry=1.0):
    n = stereo.shape[1]
    w = np.stack([fftconvolve(stereo[0], ir[0])[:n], fftconvolve(stereo[1], ir[1])[:n]])
    return stereo * dry + w * wet


# ------------------------------------------------------------------ instruments

def cello(f0, dur, rng, vel=1.0):
    """One bowed cello voice: band-limited saw with delayed vibrato, bow noise
    and wooden body resonances. Slow attack, long release."""
    rel = 2.2
    n = int((dur + rel) * SR)
    t = np.arange(n) / SR
    vib_amt = np.clip((t - 0.7) / 1.5, 0, 1)
    vib = 1 + 0.0045 * np.sin(2 * np.pi * rng.uniform(4.6, 5.6) * t + rng.uniform(0, 6.28)) * vib_amt
    drift = 1 + 0.0012 * np.sin(2 * np.pi * rng.uniform(0.1, 0.3) * t + rng.uniform(0, 6.28))
    ph = 2 * np.pi * f0 * np.cumsum(vib * drift) / SR
    sig = np.zeros(n)
    k_max = int(4200 / f0)
    for k in range(1, k_max + 1):
        sig += np.sin(k * ph) / k * np.exp(-k * f0 / 1500.0)
    bow = lp(rng.standard_normal(n), 2500) * 0.035
    # bow pressure breathes slowly
    press = 0.85 + 0.15 * np.sin(2 * np.pi * rng.uniform(0.08, 0.2) * t + rng.uniform(0, 6.28))
    sig = (sig + bow) * press
    for f, g, q in [(210, 6, 2.5), (560, 4, 2.0), (1150, 3, 2.2), (2600, -4, 1.5)]:
        sig = peak(sig, f, g, q)
    sig = lp(sig, 3200)
    env = smooth_env(n, 0.9 + rng.uniform(0, 0.6), rel, dur + rel)
    return sig * env * vel * 0.16


def cello_section(notes, dur, rng, vel=1.0):
    """A small section: each note played by two slightly detuned players."""
    n = int((dur + 2.2) * SR)
    out = np.zeros((2, n))
    for i, nm in enumerate(notes):
        f = note_hz(nm)
        for p in range(2):
            det = 2 ** (rng.uniform(-5, 5) / 1200)
            v = cello(f * det, dur, rng, vel * (0.8 if i > 0 else 1.0))
            out += pan(v, -0.45 + 0.9 * (i + p * 0.5) / max(len(notes), 1))[:, :n]
    return out


def guitar(f0, rng, vel=1.0, length=9.0, bright=0.0):
    """A dark, warm acoustic guitar note (Karplus-Strong). Thumb-soft pluck near
    the middle of the string, long sustain, a slight bend into pitch on the
    attack, and a woody body that favours the low end."""
    n = int(length * SR)
    period = SR / f0
    N = int(period - 0.5)
    t60 = np.interp(f0, [70, 400], [10.0, 5.5])
    g = 0.001 ** (1.0 / (t60 * f0))
    # string pulled into a triangle at the pluck point: natural 1/k^2 harmonics
    pick = max(2, int(N * rng.uniform(0.22, 0.32)))
    tri = np.concatenate([np.linspace(0, 1, pick, endpoint=False), np.linspace(1, 0, N - pick)])
    exc = tri - tri.mean()
    exc = exc + lp(rng.uniform(-1, 1, N), 900) * 0.06
    exc = lp(exc, 900 + 1100 * vel + 1500 * bright)
    x = np.zeros(n)
    x[:N] = exc
    a = np.zeros(N + 2)
    a[0] = 1.0
    a[N] = -0.5 * g
    a[N + 1] = -0.5 * g
    y = lfilter([1.0], a, x)
    # exact pitch (the integer delay line runs sharp) plus a small bend settling into the note
    f_eff = SR / (N + 0.5)
    t = np.arange(n) / SR
    rate = (f0 / f_eff) * (1.0 + 0.0035 * np.exp(-t / 0.08))
    y = np.interp(np.cumsum(rate), np.arange(n), y)
    for f, gn, q in [(98, 6, 1.8), (196, 4, 2.2), (420, -2, 1.2), (1800, -3, 0.8)]:
        y = peak(y, f, gn, q)
    y = lp(hp(y, 55), 3200)
    fade = np.clip((length - t) / 0.8, 0, 1)
    return y * fade * vel * 0.5


def finger_slide(rng):
    """The squeak of a finger sliding along a wound string between chords."""
    dur = 0.35
    n = int(dur * SR)
    t = np.arange(n) / SR
    nz = rng.standard_normal(n)
    out = np.zeros(n)
    block = 256
    zi = np.zeros((1, 2))
    f_start, f_end = rng.uniform(900, 1300), rng.uniform(1600, 2400)
    for i in range(0, n, block):
        fc = f_start + (f_end - f_start) * (i / n)
        sos = butter(1, [fc * 0.85 / (SR / 2), fc * 1.15 / (SR / 2)], btype="band", output="sos")
        out[i:i + block], zi = sosfilt(sos, nz[i:i + block], zi=zi)
    env = np.sin(np.pi * t / dur) ** 2
    return out * env * 0.05


def creak(dur, rng):
    """Stick-slip friction: a jittery train of tiny impulses through a woody
    resonance, like a heavy hatch or hull straining. Noisy, never ringing."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    rate = rng.uniform(14, 28)
    pos = 0.0
    while pos < dur:
        r = rate * (1 + 0.5 * np.sin(2 * np.pi * pos / dur * rng.uniform(0.7, 1.5)))
        pos += 1.0 / max(r, 4.0) * rng.uniform(0.6, 1.4)
        i = int(pos * SR)
        if i < n:
            out[i] += rng.uniform(0.4, 1.0)
    lo = rng.uniform(140, 260)
    out = bp(out, lo, lo * 2.6)
    out += bp(rng.standard_normal(n), 60, 220) * 0.15
    env = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.5
    return np.tanh(out * env * 3.0) * 0.12


def vent(total, rng):
    """Ventilation / distant machinery air: band-limited noise that surges slowly."""
    n = int(total * SR)
    t = np.arange(n) / SR
    s = bp(rng.standard_normal(n), 250, 900)
    surge = 0.55 + 0.45 * np.sin(2 * np.pi * t / 13.0 + 1.0) * np.sin(2 * np.pi * t / 5.3)
    flutter = 1.0 + 0.15 * np.sin(2 * np.pi * 3.1 * t)
    return s * surge * flutter * 0.045


def rumble(dur, rng):
    """A long, deep swell of rumble, like something huge moving in the dark."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    s = lp(rng.standard_normal(n), 90, 4) * 4.0
    env = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 2
    return np.tanh(s * env) * 0.3


def piston(rng):
    """A heavy machine stroke: pitch-dropping thump, then a hiss of steam."""
    dur = 1.6
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = 62 * np.exp(-t * 3) + 32
    thump = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.28)
    thump += lp(rng.standard_normal(n), 500) * np.exp(-t / 0.06) * 0.8
    steam = lp(hp(rng.standard_normal(n), 2500), 8000) * np.clip((t - 0.25) / 0.05, 0, 1) * np.exp(-np.clip(t - 0.25, 0, None) / 0.35) * 0.055
    return np.tanh(thump * 1.5) * 0.5 + steam


def boom(rng):
    """A huge impact somewhere far away."""
    dur = 5.0
    n = int(dur * SR)
    t = np.arange(n) / SR
    s = lp(rng.standard_normal(n), 220, 4) * np.exp(-t / 1.1) * 3.0
    s += np.sin(2 * np.pi * 38 * t) * np.exp(-t / 0.9) * 0.6
    return np.tanh(s) * 0.35


def drone(root, total, rng, sweep_period=23.0, drive=1.6):
    """The machine room: detuned saws + sub through a slowly sweeping filter."""
    n = int(total * SR)
    t = np.arange(n) / SR
    s = np.zeros(n)
    for mult, det in [(1, 0.0), (1, 0.31), (2, -0.42), (0.5, 0.0)]:
        f = root * mult * (1 + det / 100)
        ph = (f * t + rng.uniform()) % 1.0
        s += (2 * ph - 1) * (0.5 if mult < 1 else 1.0)
    s += np.sin(2 * np.pi * root * 0.5 * t) * 1.2
    # block-wise sweeping low-pass
    out = np.zeros(n)
    block = 256
    zi = np.zeros((1, 2))
    for i in range(0, n, block):
        tc = i / SR
        fc = 110 + 380 * (0.5 + 0.5 * np.sin(2 * np.pi * tc / sweep_period)) * (0.7 + 0.3 * np.sin(2 * np.pi * tc / 7.3))
        sos = butter(2, fc / (SR / 2), output="sos")
        out[i:i + block], zi = sosfilt(sos, s[i:i + block], zi=zi)
    return np.tanh(out * drive) * 0.22


def hum(total, rng, mains=50.0):
    n = int(total * SR)
    t = np.arange(n) / SR
    s = sum(np.sin(2 * np.pi * mains * k * t) / k ** 1.5 for k in range(1, 7))
    s *= 0.6 + 0.4 * np.sin(2 * np.pi * 0.13 * t)
    crackle = np.zeros(n)
    idx = rng.integers(0, n, int(total * 2))
    crackle[idx] = rng.uniform(-1, 1, len(idx))
    crackle = bp(crackle, 1500, 7000)
    return s * 0.025 + crackle * 0.12


def wind(total, rng):
    n = int(total * SR)
    t = np.arange(n) / SR
    brown = np.cumsum(rng.standard_normal(n))
    brown = hp(brown - np.mean(brown), 30)
    brown /= np.max(np.abs(brown)) + 1e-9
    g = 0.5 + 0.5 * np.sin(2 * np.pi * t / 17.0) * np.sin(2 * np.pi * t / 11.0 + 1)
    return lp(brown, 600) * g * 0.5


# ------------------------------------------------------------------ arrangement

def guitar_events(spec, length):
    """Lay the phrases of the form end to end (with rests) until `length` is filled.
    Returns (time, kind, notes) events and the chord timeline for the cellos."""
    beat = 60.0 / spec["bpm"]
    t = spec.get("guitar_start", 12.0)
    events = []
    chords = []
    form = spec["form"]
    k = 0
    while True:
        ph = spec["phrases"][form[k % len(form)]]
        ph_len = ph["length"] * beat
        if t + ph_len > length - 4.0:
            break
        for ev in ph["events"]:
            et = t + ev[1] * beat
            events.append((et, ev[0], ev[2]))
            if ev[0] == "chord":
                chords.append((et, ev[2]))
        t += ph_len + spec["rest"] * beat
        k += 1
    return events, chords, t


def render(name, spec, length, seed=None):
    rng = np.random.default_rng(seed if seed is not None else spec["seed"])
    total = length + 7.0  # tails
    n = int(total * SR)
    ind = np.zeros((2, n))
    cel = np.zeros((2, n))
    gtr = np.zeros((2, n))
    root = note_hz(spec["drone"])

    # ---- industrial bed (the main part) - nothing that rings or chimes
    d = drone(root, total, rng, spec.get("sweep", 23.0))
    ind += np.stack([d, np.roll(d, int(0.011 * SR))])
    ind += pan(hum(total, rng), 0.3)
    w = wind(total, rng)
    ind += np.stack([w, np.roll(w, int(0.4 * SR))])
    v = vent(total, rng)
    ind += np.stack([v, np.roll(v, int(0.23 * SR))]) * spec.get("vent", 1.0)
    t = rng.uniform(3, 7)
    while t < length:
        add_at(ind, pan(creak(rng.uniform(1.5, 3.5), rng), rng.uniform(-0.9, 0.9)), t)
        t += rng.uniform(*spec.get("creak_gap", (6, 12)))
    t = rng.uniform(5, 12)
    while t < length:
        add_at(ind, pan(rumble(rng.uniform(6, 10), rng), rng.uniform(-0.4, 0.4)), t)
        t += rng.uniform(14, 24)
    if spec.get("pulse"):
        period = 60.0 / spec["pulse"]
        t = spec.get("pulse_start", 8.0)
        k = 0
        while t < length - 2:
            if k % spec.get("pulse_skip", 4) != spec.get("pulse_skip", 4) - 1:
                add_at(ind, pan(piston(rng) * (0.6 + 0.4 * min(1.0, t / 30)), rng.uniform(-0.2, 0.2)), t)
            t += period
            k += 1
    for bt in spec.get("booms", []):
        if bt < length:
            add_at(ind, pan(boom(rng), rng.uniform(-0.5, 0.5)), bt)

    # ---- guitar phrases: rolled chords, then a melody answering them
    events, chords, end_t = guitar_events(spec, length)
    last_chord_t = -10.0
    for (et, kind, notes) in events:
        et += rng.uniform(-0.025, 0.025)  # human timing
        if kind == "chord":
            if et - last_chord_t > 1.5 and rng.uniform() < 0.6:
                add_at(gtr, pan(finger_slide(rng), 0.15), et - 0.32)
            last_chord_t = et
            roll = spec.get("roll", 0.11)
            for i, nm in enumerate(notes):
                vel = 0.85 - 0.08 * i + rng.uniform(-0.05, 0.05)
                add_at(gtr, pan(guitar(note_hz(nm), rng, vel), -0.15 + 0.1 * i), et + i * roll * rng.uniform(0.8, 1.25))
        else:
            add_at(gtr, pan(guitar(note_hz(notes), rng, rng.uniform(0.75, 0.9), 9.0, 0.15), 0.1), et)

    # ---- cellos: follow the guitar's chords, sustaining through the rests
    cello_from = spec.get("cello_start", 6.0)
    first = chords[0][1] if chords else ["D2", "A2"]
    timeline = [(cello_from, first)] + [(ct, ch) for ct, ch in chords if ct > cello_from + 1.0]
    for i, (ct, ch) in enumerate(timeline):
        nxt = timeline[i + 1][0] if i + 1 < len(timeline) else length - 1.0
        dur = max(nxt - ct + 1.2, 3.0)
        lowest = ch[0]
        f_low = note_hz(lowest)
        cn = [lowest if f_low >= note_hz("C2") else lowest[:-1] + str(int(lowest[-1]) + 1)]
        if len(ch) > 1:
            cn.append(ch[1])
        add_at(cel, cello_section(cn, dur, rng, 0.9), ct - 0.6)

    # ---- spaces: big dark hall for the bed and cellos; guitar in a room with a long tail
    hall = make_ir(5.5, 7.0, 1.2, rng)
    room = make_ir(2.4, 3.5, 0.8, rng)
    ind = reverb(ind, hall, 0.55)
    cel = reverb(lp_st(cel, 2400), hall, 0.9, 0.5)
    gtr = reverb(reverb(gtr, room, 0.45), hall, 0.18)

    # ---- fade in/out, mix, master
    fade = np.ones(n)
    fi = int(spec.get("fade_in", 4.0) * SR)
    fade[:fi] = np.linspace(0, 1, fi) ** 2
    fo0 = int((length - 5.0) * SR)
    fade[fo0:] = np.clip(np.linspace(1, 0, n - fo0) * 1.3, 0, 1) ** 1.5
    stems = {"industrial": ind * fade * spec.get("ind_gain", 1.0),
             "cello": cel * fade * spec.get("cello_gain", 0.45),
             "guitar": gtr * fade * spec.get("guitar_gain", 2.5)}
    mix = sum(stems.values())
    peak_v = np.max(np.abs(mix)) + 1e-9
    gain = 0.89 / peak_v
    mix = np.tanh(mix * gain * 1.1) / np.tanh(1.1)
    mix *= 0.89 / (np.max(np.abs(mix)) + 1e-9)
    for k in stems:
        stems[k] = stems[k] * gain
    return mix, stems


def lp_st(x, fc):
    return np.stack([lp(x[0], fc), lp(x[1], fc)])


def write_wav(path, stereo):
    import wave
    data = np.clip(stereo.T, -1, 1)
    pcm = (data * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


# ------------------------------------------------------------------ the scores
#
# Guitar phrases are written on a beat grid: ("chord", beat, [low..high]) rolls a
# chord upward; ("note", beat, "F3") is a melody note. "length" is the phrase
# length in beats, "rest" the silence after every phrase (room for the drone),
# and "form" the order the phrases are played in (it repeats to fill --length).
# The guitar sits low: drop-D range, melody on the middle strings.

TRACKS = {
    # D minor, 56 BPM. A falling line over Dm, an answer over Bb, a question
    # left hanging on A major; the B phrase climbs and comes home to D.
    "rust_perimeter": {
        "seed": 11, "drone": "D2", "sweep": 23.0, "bpm": 56, "rest": 5, "roll": 0.12,
        "guitar_start": 13.0, "cello_start": 7.0, "form": ["A", "B", "A"],
        "phrases": {
            "A": {"length": 14, "events": [
                ("chord", 0, ["D2", "A2", "D3", "F3"]),
                ("note", 2, "A3"), ("note", 3, "G3"), ("note", 4, "F3"), ("note", 5, "E3"),
                ("chord", 6, ["Bb2", "F3", "Bb3"]),
                ("note", 8, "D3"), ("note", 8.5, "E3"), ("note", 9, "F3"),
                ("chord", 10, ["A2", "E3", "A3", "C#4"]),
                ("note", 12, "E3")]},
            "B": {"length": 14, "events": [
                ("chord", 0, ["G2", "D3", "G3", "Bb3"]),
                ("note", 2, "A3"), ("note", 3, "Bb3"), ("note", 4, "A3"), ("note", 5, "G3"),
                ("chord", 6, ["F2", "C3", "F3", "A3"]),
                ("note", 8, "G3"), ("note", 9, "F3"), ("note", 9.5, "E3"),
                ("chord", 10, ["D2", "A2", "D3", "F3"]),
                ("note", 12, "D3")]},
        },
        "booms": [34.0, 66.0],
    },
    # A Phrygian, locked to the 46 BPM piston. A four-note motif falls over Am,
    # then again a step higher over the dark Bb; B answers and settles.
    "foundry_hymn": {
        "seed": 23, "drone": "A1", "sweep": 31.0, "bpm": 46, "rest": 3, "roll": 0.1,
        "guitar_start": 14.0, "cello_start": 9.0, "form": ["A", "B", "A", "B"],
        "pulse": 46, "pulse_start": 6.0, "pulse_skip": 4,
        "phrases": {
            "A": {"length": 8, "events": [
                ("chord", 0, ["A2", "E3", "A3", "C4"]),
                ("note", 1.5, "C4"), ("note", 2, "B3"), ("note", 2.5, "A3"), ("note", 3, "E3"),
                ("chord", 4, ["Bb2", "F3", "Bb3", "D4"]),
                ("note", 5.5, "D4"), ("note", 6, "C4"), ("note", 6.5, "Bb3"), ("note", 7, "A3")]},
            "B": {"length": 8, "events": [
                ("chord", 0, ["G2", "D3", "G3", "Bb3"]),
                ("note", 1.5, "A3"), ("note", 2, "Bb3"), ("note", 3, "G3"),
                ("chord", 4, ["A2", "E3", "A3", "C4"]),
                ("note", 6, "A3")]},
        },
        "booms": [48.0],
    },
    # E minor, 50 BPM. The emptiest: long rests, a melody that sighs down from B
    # to E, a hopeful Cmaj7, then the B major that never quite resolves.
    "last_light": {
        "seed": 37, "drone": "E2", "sweep": 41.0, "bpm": 50, "rest": 6, "roll": 0.14,
        "guitar_start": 10.0, "cello_start": 5.0, "form": ["A", "B", "A"],
        "phrases": {
            "A": {"length": 13, "events": [
                ("chord", 0, ["E2", "B2", "E3", "G3"]),
                ("note", 2, "B3"), ("note", 3, "A3"), ("note", 4, "G3"), ("note", 5.5, "F#3"), ("note", 6, "E3"),
                ("chord", 8, ["C3", "G3", "B3", "E4"]),
                ("note", 10, "D4"), ("note", 11, "B3")]},
            "B": {"length": 14, "events": [
                ("chord", 0, ["A2", "E3", "A3", "C4"]),
                ("note", 2, "B3"), ("note", 3, "C4"), ("note", 4, "B3"), ("note", 5, "A3"),
                ("chord", 7, ["B2", "F#3", "A3", "D#4"]),
                ("note", 9, "F#3"),
                ("chord", 11, ["E2", "B2", "E3", "G3"])]},
        },
        "booms": [26.0, 58.0],
        "ind_gain": 0.9, "cello_gain": 0.5, "guitar_gain": 2.7, "creak_gap": (8, 15), "vent": 0.7,
    },
}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("tracks", nargs="*")
    ap.add_argument("--length", type=float, default=80.0)
    ap.add_argument("--no-stems", action="store_true")
    args = ap.parse_args()
    names = args.tracks or list(TRACKS)
    os.makedirs(os.path.join(OUT, "tracks"), exist_ok=True)
    os.makedirs(os.path.join(OUT, "stems"), exist_ok=True)
    for i, name in enumerate(names):
        print("rendering", name, "...", flush=True)
        mix, stems = render(name, TRACKS[name], args.length)
        idx = list(TRACKS).index(name) + 1
        write_wav(os.path.join(OUT, "tracks", "%02d_%s.wav" % (idx, name)), mix)
        if not args.no_stems:
            for k, s in stems.items():
                write_wav(os.path.join(OUT, "stems", "%02d_%s_%s.wav" % (idx, name, k)), np.clip(s, -1, 1))
    print("done")


if __name__ == "__main__":
    sys.exit(main())
