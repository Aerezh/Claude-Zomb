#!/usr/bin/env python3
"""
The Helios laser's voice: deep and heavy rather than a thin sci-fi zap. A sub-
bass hum you feel more than hear, a growling detuned drone on top of it that
pulses slowly, electric crackle, and a faint high whine riding over it all.

  laser_loop    2 s seamless loop while the beam runs
  laser_start   the charge-up: a low whine climbing, then a deep hit as it fires
  laser_stop    the power-down: the drone falling away into a sub thump

Usage:  python3 laser.py   -> audio/laser/*.ogg
        then  python3 -B ps2.py --crush-migrate laser   (the game's bit-crush, Dec 2026: the
        laser is never VAG-mastered, but it is crushed; a regenerated file is crushed again)
"""
import os
import subprocess
import wave

import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "laser")
rng = np.random.default_rng(66)


def lp(x, f, o=2):
    return sosfilt(butter(o, f, btype="low", fs=SR, output="sos"), x)


def hp(x, f, o=2):
    return sosfilt(butter(o, f, btype="high", fs=SR, output="sos"), x)


def bp(x, lo, hi, o=2):
    return sosfilt(butter(o, [lo, hi], btype="band", fs=SR, output="sos"), x)


def saw(phase):
    return 2.0 * (phase / (2 * np.pi) % 1.0) - 1.0


def drone(t, f0, wob_rate, wob_depth=0.35):
    """The heart of it: sub sine + two slightly detuned saws through a low,
    growling filter, swelling and ebbing at `wob_rate`."""
    ph = 2 * np.pi * f0 * t
    sub = np.sin(ph) * 0.9 + np.sin(ph * 0.5) * 0.35
    s1 = saw(ph)
    s2 = saw(ph * (1.0 + 1.0 / (f0 * 2.0)) + 1.3)      # an exact extra cycle per 2 s: still loops
    grit = lp(s1 * 0.5 + s2 * 0.5, 520, 4)
    wob = 1.0 - wob_depth + wob_depth * (0.5 + 0.5 * np.sin(2 * np.pi * wob_rate * t))
    body = np.tanh((sub + grit * 1.3 * wob) * 1.6)
    return body


def crackle(n, density, level):
    x = np.zeros(n)
    k = int(density * n / SR)
    idx = rng.integers(0, n - 200, k)
    for i in idx:
        w = int(rng.integers(20, 120))
        x[i:i + w] += rng.uniform(-1, 1) * np.exp(-np.arange(w) / (w * 0.25))
    return bp(x, 1800, 9000) * level


def norm(y, peak=0.9):
    return y / (np.max(np.abs(y)) + 1e-9) * peak


def write(name, y):
    os.makedirs(OUT, exist_ok=True)
    tmp = os.path.join(OUT, "_tmp.wav")
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(y, -1, 1) * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", tmp, "-c:a", "libvorbis", "-q:a", "6",
                    os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(tmp)


def loop():
    # everything in it repeats exactly every 2 s; render three periods and keep
    # the middle one, once the filters have settled, so the seam is seamless
    n = int(2.0 * SR)
    t = np.arange(n * 3) / SR
    y = drone(t, 45.0, 3.0) * 0.85
    # a faint, high, singing whine over the bass (whole cycles in 2 s)
    y += np.sin(2 * np.pi * 1760.0 * t + 0.6 * np.sin(2 * np.pi * 6.0 * t)) * 0.035
    # electric crackle: one period of it, repeated
    c = crackle(n, 55, 0.22)
    y += np.tile(c, 3)
    y = hp(y, 22)
    return norm(y[n:2 * n], 0.85)


def start():
    dur = 1.0
    n = int(dur * SR)
    t = np.arange(n) / SR
    # charge: a low whine climbing for 0.35 s
    ch = 0.35
    f = np.geomspace(60, 420, n)
    whine = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.clip(t / ch, 0, 1) ** 2 * (t < ch + 0.02) * 0.4
    # then the hit: a sub drop and the drone slamming in and settling
    tt = np.clip(t - ch, 0, None)
    fire = (t >= ch).astype(float)
    hit = np.sin(2 * np.pi * np.cumsum(38 + 80 * np.exp(-tt / 0.06)) / SR) * np.exp(-tt / 0.35) * fire * 1.2
    body = drone(t, 45.0, 3.0) * fire * np.minimum(tt / 0.04, 1.0) * 0.8
    crack = bp(rng.standard_normal(n), 1200, 8000) * np.exp(-tt / 0.05) * fire * 0.6
    return norm(hp(whine + hit + body + crack, 20), 0.9)


def stop():
    dur = 0.9
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = 45.0 * np.exp(-t / 0.45) + 12.0
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = np.tanh((np.sin(ph) + lp(saw(ph), 400, 4)) * 1.4) * np.exp(-t / 0.35)
    y += crackle(n, 30, 0.12) * np.exp(-t / 0.25)
    return norm(hp(y, 18), 0.7)


# ---------------------------------------------------------------- from a recording
# If audio/laser/source_laserFX.wav is there (the reference sound), the laser is
# built from it instead: the recording looped seamlessly (stereo kept), a
# start that pitches up into it, and a stop that sinks out of it.

SRC = os.path.join(OUT, "source_laserFX.wav")


def read_src():
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", SRC, "-f", "s16le", "-ac", "2", "-ar", str(SR), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype="<i2").reshape(-1, 2).astype(float) / 32768.0


def write_st(name, y):
    os.makedirs(OUT, exist_ok=True)
    tmp = os.path.join(OUT, "_tmp.wav")
    with wave.open(tmp, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(y, -1, 1) * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", tmp, "-c:a", "libvorbis", "-q:a", "6",
                    os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(tmp)


def resample_var(x, rate):
    """Play `x` at a varying speed (rate per output sample): pitch slides."""
    pos = np.cumsum(rate)
    pos = pos[pos < len(x) - 1]
    return np.stack([np.interp(pos, np.arange(len(x)), x[:, c]) for c in range(2)], axis=1)


def smooth_loop(x, dur=6.0):
    """A long, even, seamless loop that sounds like the recording without its
    pulsing: the bass (< 150 Hz) rebuilt as steady tones at the recording's own
    frequencies (drifting a little, whole cycles per loop so it wraps cleanly),
    and everything above it made from short overlapping grains of the
    recording scattered at random and wrapped round the loop's ends, each
    levelled to the same loudness."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    mono = x.mean(axis=1)
    # --- the bass: find the recording's low partials and hold them steady
    S = np.abs(np.fft.rfft(mono * np.hanning(len(mono))))
    f = np.fft.rfftfreq(len(mono), 1 / SR)
    low = (f > 25) & (f < 200)
    idx = np.where(low)[0]
    peaks = [i for i in idx[1:-1] if S[i] > S[i - 1] and S[i] > S[i + 1] and S[i] > S[low].max() * 0.12]
    # the strongest few, kept well apart (close pairs beat against each other and throb)
    keep = []
    for i in sorted(peaks, key=lambda i: -S[i]):
        if all(abs(f[i] - f[j]) > 22.0 for j in keep):
            keep.append(i)
        if len(keep) >= 5:
            break
    peaks = keep
    bass = np.zeros((n, 2))
    for k, i in enumerate(peaks):
        fq = round(f[i] * dur) / dur                     # whole cycles in the loop
        a = (S[i] / S[peaks[0]]) ** 1.5
        drift = 0.04 * np.sin(2 * np.pi * (1.0 / dur) * (k % 3 + 1) * t + k)   # slow, wraps cleanly
        ph = 2 * np.pi * fq * t + rng.uniform(0, 6.28)
        for c in range(2):
            bass[:, c] += a * np.sin(ph + (0.0 if c == 0 else 0.35 * k)) * (1.0 + drift)
    # --- above the bass: a granular bed of the recording itself
    hi = np.stack([hp(x[:, c], 150, 4) for c in range(2)], axis=1)
    g = int(0.22 * SR)
    win = np.hanning(g)[:, None]
    bed = np.zeros((n, 2))
    target = np.sqrt(np.mean(hi ** 2)) + 1e-9
    hop = g // 8
    for start in range(0, n, hop):
        src = int(rng.integers(0, len(hi) - g))
        grain = hi[src:src + g] * win
        grain *= target / (np.sqrt(np.mean(grain ** 2)) + 1e-9) * 0.35
        idxs = (np.arange(g) + start) % n                 # wrap round: no seam
        bed[idxs] += grain
    # balance them like the recording (about three quarters of its energy is the bass)
    def rms(v):
        return np.sqrt(np.mean(v ** 2)) + 1e-9
    bass *= rms(hi) * 1.0 / rms(bass)
    out = bass + bed
    return out / np.max(np.abs(out)) * 0.85


def from_recording():
    x = read_src()
    gain = 0.85 / (np.max(np.abs(x)) + 1e-9)
    x = x * gain
    body = smooth_loop(x)
    write_st("laser_loop", body)
    # the start: pitching up from an octave below into the beam, fading in
    n = int(0.55 * SR)
    rate = np.geomspace(0.45, 1.0, n)
    st = resample_var(np.concatenate([x, x]), rate)
    env = (np.linspace(0, 1, len(st)) ** 1.5)[:, None]
    st = st * env
    # and a short bass thump as it catches
    t = np.arange(int(0.4 * SR)) / SR
    thump = np.sin(2 * np.pi * np.cumsum(40 + 60 * np.exp(-t / 0.05)) / SR) * np.exp(-t / 0.18) * 0.7
    out = np.zeros((len(st) + len(thump), 2))
    out[:len(st)] += st
    out[len(st) - 2000:len(st) - 2000 + len(thump)] += thump[:, None]
    write_st("laser_start", out / (np.max(np.abs(out)) + 1e-9) * 0.9)
    # the stop: the beam sinking an octave and fading out
    n = int(0.8 * SR)
    rate = np.geomspace(1.0, 0.35, n)
    sp = resample_var(x, rate)
    sp = sp * (np.linspace(1, 0, len(sp)) ** 1.6)[:, None]
    write_st("laser_stop", sp)


if __name__ == "__main__":
    if os.path.exists(SRC):
        from_recording()
        print("built the laser from", SRC)
    else:
        write("laser_loop", loop())
        write("laser_start", start())
        write("laser_stop", stop())
    print("wrote laser sounds to", OUT)
