#!/usr/bin/env python3
"""
Dark 20-second sketches: a banjo plucked slowly on a steady 60 BPM pulse - a
bar of playing, then a bar or two of rest to leave room for the ambience - a
low cello section underneath, and a wordless female voice in the style of
Mongolian long-song: pentatonic lines that glide up to a long, swelling peak
note whose vibrato starts straight and widens, a fast ornamental flip at the
peak (breaking up into head voice and back), a quick melismatic run down, and
a held home note. Warm and present rather than ghostly.

  sample_1_hollow_steppe   E Phrygian
  sample_2_black_water     D Aeolian
  sample_3_salt_and_iron   A Phrygian dominant

Usage:  python3 samples.py   -> music/preview/samples/*.mp3 (+ .wav)
"""
import os
import subprocess
import sys

import numpy as np
from scipy.signal import lfilter

import compose as C
from compose import SR, note_hz, lp, hp, bp, peak, pan, add_at, make_ir, reverb

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "audio"))
import screams as V  # noqa: E402  (the formant voice model)

OUT = os.path.join(HERE, "preview", "samples")
LENGTH = 20.0


# ------------------------------------------------------------------ banjo

def banjo(f0, rng, vel=1.0, dur=1.6):
    """A plucked banjo string: Karplus-Strong through a bright, ringing drum
    head. Short, twangy, quick to die - the head doesn't sustain."""
    n = int(dur * SR)
    N = SR / f0
    Ni = int(N)
    frac = N - Ni
    # excitation: a short bright noise burst, combed by the pick position near the bridge
    burst = rng.uniform(-1, 1, Ni + 2)
    pick = max(1, int(Ni * rng.uniform(0.1, 0.16)))
    burst[pick:] -= burst[:-pick] * 0.9
    x = np.zeros(n)
    x[:len(burst)] = burst
    # y[n] = x[n] + g * ((1-frac) * y[n-N] + frac * y[n-N-1]) averaged: the string loop
    g = 0.994 - 0.00002 * f0
    a = np.zeros(Ni + 3)
    a[0] = 1.0
    a[Ni] -= g * 0.5 * (1 - frac)
    a[Ni + 1] -= g * 0.5
    a[Ni + 2] -= g * 0.5 * frac
    y = lfilter([1.0], a, x)
    # a real string goes slightly sharp as it's plucked and settles: bend into the pitch
    t0 = np.arange(n) / SR
    warp = np.cumsum(1.0 + 0.006 * np.exp(-t0 / 0.05))
    y = np.interp(np.minimum(warp, n - 1), np.arange(n), y)
    # the drum head: a warm thump under a bright ring, not too nasal
    y = peak(y, 380, 4, 1.8)
    y = peak(y, 2400, 2.5, 1.4)
    y = lp(y, 6500)
    y = hp(y, 110)
    t = np.arange(n) / SR
    y *= np.exp(-t / 0.45) * 0.75 + np.exp(-t / 0.12) * 0.25
    # the pluck's own click
    ck = int(0.004 * SR)
    y[:ck] += hp(rng.standard_normal(ck), 3000) * np.linspace(1, 0, ck) * 0.15
    return y / (np.max(np.abs(y)) + 1e-9) * vel


BPM = 60.0
# rhythms for one bar, in beats: quarters, a dotted figure, a pickup into beat 3...
FIGURES = [[0, 1, 2], [0, 1.5, 2.5], [0, 2], [0.5, 1, 2], [0, 1, 1.5, 3], [0, 1.5, 3], [1, 2, 2.5]]


def banjo_part(scale, rng, buf, start=1.0, end=LENGTH - 1.5):
    """On a steady pulse: a bar of slow plucking, then one or two bars of rest
    for the ambience. Small timing and force differences, like a player."""
    beat = 60.0 / BPM
    bar = 4 * beat
    t = start
    deg = int(rng.integers(0, 3))
    while t < end:
        fig = FIGURES[int(rng.integers(0, len(FIGURES)))]
        for k, b in enumerate(fig):
            when = t + b * beat + rng.normal(0, 0.012)
            if when > end:
                break
            step = [-1, 1, -2, 2, 0] if k else [0, -1, 1]
            deg = int(np.clip(deg + rng.choice(step), 0, len(scale) - 1))
            if k == len(fig) - 1 and rng.random() < 0.6:
                deg = 0 if rng.random() < 0.5 else 4     # phrases settle on the root or the fifth
            vel = (0.85 if b % 1 == 0 else 0.65) * rng.uniform(0.85, 1.0)
            add_at(buf, pan(banjo(note_hz(scale[deg]), rng, vel), rng.uniform(-0.3, -0.1)), when)
        t += bar * (1.0 + float(rng.choice([0.5, 1.0])))   # then half a bar to a bar of nothing


# ------------------------------------------------------------------ voice

FEMALE = {k: ([f * 1.17 for f in fs[:3]] + list(fs[3:]), bws) for k, (fs, bws) in V.VOWELS.items()}


def sing(events, vowel, rng):
    """A long-song style line. events:
      ("glide", note, secs)            portamento up or down onto a note
      ("hold", note, secs, depth)      a long note that swells, vibrato growing to `depth`
      ("trill", note, upper, secs)     the ornament: fast flips between the note and the one
                                       above, breaking into head voice on the upper one
      ("run", [notes], secs_each)      a quick melismatic run
      ("fall", secs)                   the phrase sighs away
    The vibrato is written into the pitch line itself so it can start straight
    and widen as the note grows, the way a singer leans into a long tone."""
    segs = [V.seg(0.3, "n", note_hz(events[0][1]) * 0.97, 0.0, 0.35)]
    cur = note_hz(events[0][1])
    amp = 0.5
    for ev in events:
        kind = ev[0]
        if kind == "glide":
            f = note_hz(ev[1])
            segs.append(V.seg(ev[2], vowel, f, 0.7, 0.18))
            cur, amp = f, 0.7
        elif kind == "hold":
            f, d, depth = note_hz(ev[1]), ev[2], ev[3]
            rate = rng.uniform(5.2, 5.8)
            half = 0.5 / rate
            steps = max(2, int(d / half))
            for k in range(steps):
                u = k / steps
                dep = depth * np.clip((u - 0.15) / 0.6, 0, 1)            # straight, then widening
                a = 0.6 + 0.4 * np.sin(np.pi * min(u * 1.2, 1.0))          # swell into the middle of the note
                sign = 1 if k % 2 == 0 else -1
                segs.append(V.seg(half, vowel, f * (1 + sign * dep), a, 0.14 + 0.06 * (1 - a)))
            cur, amp = f, 0.7
        elif kind == "trill":
            f, fu, d = note_hz(ev[1]), note_hz(ev[2]), ev[3]
            steps = max(4, int(d * 14))
            for k in range(steps):
                up = k % 2 == 1
                segs.append(V.seg(1 / 14, vowel, fu if up else f, 0.75 if up else 0.9, 0.3 if up else 0.15))
            segs.append(V.seg(0.08, vowel, f, 0.85, 0.15))
            cur = f
        elif kind == "run":
            for nm in ev[1]:
                f = note_hz(nm)
                segs.append(V.seg(ev[2] * 0.35, vowel, f, 0.8, 0.16))
                segs.append(V.seg(ev[2] * 0.65, vowel, f, 0.75, 0.16))
                cur = f
        elif kind == "fall":
            segs.append(V.seg(ev[1] * 0.6, vowel, cur * 0.985, 0.4, 0.3))
            segs.append(V.seg(ev[1] * 0.4, vowel, cur * 0.93, 0.0, 0.5))
    saved = V.VOWELS
    V.VOWELS = FEMALE
    try:
        y, _ = V.render_voice(segs, rng, crack_prob=0.0, rough_amt=0.015, jitter_amt=0.0025, vib_amt=0.003,
                              vib_rate=5.5, tp=0.4, tn=0.16)
    finally:
        V.VOWELS = saved
    y = hp(y, 140)
    y = peak(y, 380, 2.0, 1.0)             # warmth of the chest voice
    y = peak(y, 2600, 2.5, 1.2)            # an open, forward ring - present, not ghostly
    y = lp(y, 5200)
    return y / (np.max(np.abs(y)) + 1e-9)


# ------------------------------------------------------------------ the sketches

SKETCHES = {
    # the voice sings pentatonic lines over the darker modes below: open, not eerie
    "sample_1_hollow_steppe": dict(
        seed=11, banjo=["E3", "F3", "G3", "A3", "B3", "C4", "D4", "E4"],
        cello=[(["E2", "B2"], 0.0, 9.0), (["C3", "E2"], 9.5, 10.0)],
        voice=[(1.8, "a", [("glide", "E4", 0.6), ("hold", "E4", 1.0, 0.008), ("glide", "B4", 0.5), ("hold", "B4", 2.4, 0.022),
                           ("trill", "B4", "D5", 0.5), ("run", ["A4", "G4", "A4"], 0.2), ("hold", "G4", 1.4, 0.016), ("fall", 0.8)]),
               (11.0, "e", [("glide", "A4", 0.6), ("hold", "A4", 0.9, 0.01), ("glide", "D5", 0.6), ("hold", "D5", 2.0, 0.024),
                            ("trill", "D5", "E5", 0.45), ("run", ["B4", "A4", "G4"], 0.18), ("glide", "E4", 0.5), ("hold", "E4", 1.6, 0.018), ("fall", 0.9)])]),
    "sample_2_black_water": dict(
        seed=22, banjo=["D3", "E3", "F3", "G3", "A3", "Bb3", "C4", "D4"],
        cello=[(["D2", "A2"], 0.0, 7.5), (["Bb2", "D2"], 8.0, 6.0), (["A2", "D2"], 14.2, 6.0)],
        voice=[(2.0, "o", [("glide", "D4", 0.6), ("hold", "D4", 0.8, 0.008), ("glide", "A4", 0.7), ("hold", "A4", 2.6, 0.022),
                           ("trill", "A4", "C5", 0.55), ("run", ["G4", "F4", "G4"], 0.2), ("hold", "F4", 1.2, 0.014), ("fall", 0.8)]),
               (11.2, "a", [("glide", "C5", 0.8), ("hold", "C5", 2.2, 0.025), ("trill", "C5", "D5", 0.5),
                            ("run", ["A4", "G4", "F4"], 0.2), ("glide", "D4", 0.6), ("hold", "D4", 2.0, 0.018), ("fall", 1.0)])]),
    "sample_3_salt_and_iron": dict(
        seed=33, banjo=["A3", "Bb3", "C#4", "D4", "E4", "F4", "G4", "A4"],
        cello=[(["A2", "E2"], 0.0, 10.0), (["F2", "A2"], 10.4, 9.0)],
        voice=[(2.2, "a", [("glide", "A4", 0.6), ("hold", "A4", 1.2, 0.01), ("glide", "E5", 0.6), ("hold", "E5", 2.2, 0.024),
                           ("trill", "E5", "G5", 0.45), ("run", ["D5", "C5", "D5"], 0.18), ("hold", "C5", 1.3, 0.016), ("fall", 0.8)]),
               (11.6, "o", [("glide", "D5", 0.6), ("hold", "D5", 1.8, 0.022), ("trill", "D5", "E5", 0.5), ("run", ["C5", "A4", "G4"], 0.2),
                            ("glide", "A4", 0.5), ("hold", "A4", 2.4, 0.02), ("fall", 1.0)])]),
}


# ------------------------------------------------------------------ Salt and Iron, the full piece
# Three minutes in A Phrygian dominant (cello and banjo), the voice on A minor
# pentatonic over it. 0:00 opening (the sketch), 0:20 first section, 1:00 the
# build (more chord movement, peaks climbing), 1:40 the climax (her highest
# peaks, a second voice holding underneath), 2:20 the return and the last
# long phrase home.

def _line_len(line):
    """How long a sung line lasts (matches sing())."""
    t = 0.3
    for e in line:
        if e[0] in ("glide", "hold"):
            t += e[2]
        elif e[0] == "trill":
            t += max(4, int(e[3] * 14)) / 14 + 0.08
        elif e[0] == "run":
            t += len(e[1]) * e[2]
        elif e[0] == "fall":
            t += e[1]
    return t


def _full_salt_and_iron():
    P = {   # phrases, each built the same way: rise, a long peak, the flip, a run down, home
        "open1": ("a", [("glide", "A4", 0.6), ("hold", "A4", 1.2, 0.01), ("glide", "E5", 0.6), ("hold", "E5", 2.2, 0.024),
                        ("trill", "E5", "G5", 0.45), ("run", ["D5", "C5", "D5"], 0.18), ("hold", "C5", 1.3, 0.016), ("fall", 0.8)]),
        "open2": ("o", [("glide", "D5", 0.6), ("hold", "D5", 1.8, 0.022), ("trill", "D5", "E5", 0.5), ("run", ["C5", "A4", "G4"], 0.2),
                        ("glide", "A4", 0.5), ("hold", "A4", 2.4, 0.02), ("fall", 1.0)]),
        "low1": ("o", [("glide", "E4", 0.7), ("hold", "E4", 1.4, 0.01), ("glide", "A4", 0.6), ("hold", "A4", 2.0, 0.02),
                       ("trill", "A4", "C5", 0.4), ("run", ["G4", "E4", "G4"], 0.2), ("hold", "E4", 1.8, 0.016), ("fall", 0.9)]),
        "low2": ("a", [("glide", "G4", 0.6), ("hold", "G4", 1.2, 0.012), ("glide", "C5", 0.5), ("hold", "C5", 2.0, 0.022),
                       ("run", ["A4", "G4", "E4"], 0.2), ("glide", "D4", 0.6), ("hold", "D4", 1.0, 0.012), ("glide", "E4", 0.4), ("hold", "E4", 1.8, 0.018), ("fall", 0.9)]),
        "rise1": ("a", [("glide", "C5", 0.6), ("hold", "C5", 1.0, 0.012), ("glide", "G5", 0.7), ("hold", "G5", 2.4, 0.026),
                        ("trill", "G5", "A5", 0.5), ("run", ["E5", "D5", "E5"], 0.18), ("hold", "D5", 1.6, 0.018), ("fall", 0.9)]),
        "rise2": ("e", [("glide", "E5", 0.6), ("hold", "E5", 1.4, 0.02), ("glide", "A5", 0.7), ("hold", "A5", 2.6, 0.028),
                        ("trill", "A5", "C6", 0.45), ("run", ["G5", "E5", "D5", "E5"], 0.18), ("hold", "E5", 2.0, 0.022), ("fall", 1.0)]),
        "peak1": ("a", [("glide", "E5", 0.5), ("hold", "E5", 0.9, 0.015), ("glide", "A5", 0.6), ("hold", "A5", 3.2, 0.03),
                        ("trill", "A5", "C6", 0.7), ("run", ["G5", "E5", "D5", "C5"], 0.17), ("hold", "D5", 1.0, 0.018), ("glide", "E5", 0.4), ("hold", "E5", 2.2, 0.024), ("fall", 1.0)]),
        "peak2": ("o", [("glide", "E5", 0.6), ("hold", "E5", 1.6, 0.022), ("glide", "A5", 0.7), ("hold", "A5", 2.8, 0.03),
                        ("trill", "A5", "C6", 0.5), ("run", ["G5", "E5", "D5"], 0.18), ("glide", "E5", 0.5), ("hold", "E5", 2.4, 0.026), ("fall", 1.2)]),
        "home1": ("o", [("glide", "C5", 0.7), ("hold", "C5", 1.6, 0.016), ("run", ["A4", "G4", "A4"], 0.22), ("hold", "E4", 2.0, 0.014), ("fall", 1.0)]),
        "home2": ("a", [("glide", "E4", 0.8), ("hold", "E4", 1.4, 0.01), ("glide", "A4", 0.7), ("hold", "A4", 2.4, 0.02),
                        ("trill", "A4", "C5", 0.4), ("run", ["G4", "E4", "D4"], 0.22), ("glide", "A4", 0.8), ("hold", "A4", 4.0, 0.018), ("fall", 2.0)]),
    }
    # the phrases in order; each starts after the last has finished plus a breath
    order = ["open1", "open2", "low1", "low2", "open1", "rise1", "open2", "rise2", "rise1",
             "peak1", "peak2", "rise2", "peak1", "home1", "low1", "home2"]
    breaths = [1.6, 2.2, 1.8, 2.0, 1.6, 2.2, 1.7, 1.9, 1.5, 1.6, 1.5, 1.6, 2.4, 1.8, 2.0]
    voice = []
    harmony = []
    t = 2.2
    for i, k in enumerate(order):
        voice.append((t, P[k][0], P[k][1]))
        if k.startswith("peak") or (k == "rise2" and i > 8):
            # the climax: a second voice holding the home note underneath
            nm = {"peak1": "A4", "peak2": "E4", "rise2": "A4"}[k]
            harmony.append((t + 1.2, "o", [("glide", nm, 0.8), ("hold", nm, _line_len(P[k][1]) - 3.0, 0.012), ("fall", 1.2)]))
        t += _line_len(P[k][1]) + (breaths[i] if i < len(breaths) else 0.0)
    prog = [["A2", "E2"], ["F2", "A2"], ["A2", "E2"], ["D2", "A2"], ["A2", "E2"], ["F2", "C3"], ["G2", "D2"], ["A2", "E2"],
            ["F2", "A2"], ["D2", "A2"], ["Bb2", "F2"], ["A2", "E2"], ["F2", "C3"], ["G2", "D2"], ["A2", "E2"], ["F2", "A2"],
            ["D2", "A2"], ["A2", "E2"]]
    cello = [(ch, i * 10.0, 10.4) for i, ch in enumerate(prog)]
    return dict(seed=33, length=180.0, banjo=["A3", "Bb3", "C#4", "D4", "E4", "F4", "G4", "A4"],
                cello=cello, voice=voice, harmony=harmony)


def render(name, sk):
    rng = np.random.default_rng(sk["seed"])
    length = sk.get("length", LENGTH)
    n = int((length + 4.0) * SR)
    banjo_b = np.zeros((2, n))
    cello_b = np.zeros((2, n))
    voice_b = np.zeros((2, n))
    room_b = np.zeros((2, n))
    banjo_part(sk["banjo"], rng, banjo_b, end=length - 4.0)
    for notes, t, d in sk["cello"]:
        add_at(cello_b, C.cello_section(notes, d, rng, 0.9), t)
    for t, vowel, line in sk["voice"]:
        v = sing(line, vowel, rng)
        add_at(voice_b, pan(v, 0.05), t)
    for t, vowel, line in sk.get("harmony", []):
        # a second, quieter voice underneath at the climax, a little to the side
        add_at(voice_b, pan(sing(line, vowel, rng) * 0.4, -0.35), t)
    # the room: a low, slow breath of air (where the game's ambience will sit)
    air = lp(rng.standard_normal(n), 300) * (0.5 + 0.5 * np.sin(2 * np.pi * np.arange(n) / SR / 9.0))
    room_b += np.stack([air, np.roll(air, 900)]) * 0.04
    # spaces: banjo fairly close, cello in a big dark hall, voice in a huge one
    ir_mid = make_ir(2.8, 4.0, 0.6, rng)
    ir_big = make_ir(5.5, 7.0, 0.9, rng, predelay=0.06)
    mix = (reverb(banjo_b, ir_mid, 0.3) * 0.6
           + reverb(lp_st(cello_b, 1800), ir_big, 0.5) * 0.9
           + reverb(voice_b, ir_big, 0.45, dry=0.9) * 0.5
           + room_b)
    mix = mix[:, : int(length * SR)]
    fade = int((1.5 if length <= 30 else 7.0) * SR)
    mix[:, -fade:] *= np.linspace(1, 0, fade)
    mix[:, : int(0.3 * SR)] *= np.linspace(0, 1, int(0.3 * SR))
    mix = mix / (np.max(np.abs(mix)) + 1e-9) * 0.89
    os.makedirs(OUT, exist_ok=True)
    wav = os.path.join(OUT, name + ".wav")
    C.write_wav(wav, mix)
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", wav, "-b:a", "192k", os.path.join(OUT, name + ".mp3")], check=True)
    print("wrote", name)


def lp_st(x, fc):
    return np.stack([lp(x[0], fc), lp(x[1], fc)])


def main():
    only = sys.argv[1:]
    pieces = dict(SKETCHES)
    pieces["salt_and_iron_full"] = _full_salt_and_iron()
    for name, sk in pieces.items():
        if not only or any(o in name for o in only):
            render(name, sk)


if __name__ == "__main__":
    main()
