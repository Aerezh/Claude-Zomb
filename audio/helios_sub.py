#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): audio/helios/* now come from ElevenLabs takes, audio/helios_el.py. Kept for
reference: running this file would overwrite them with the old synthesis.

helios_sub.py: the Helios laser rifle's SUB LAYER, a sub-bass roar that warbles, played on top of the
beam's own sounds (audio/laser/*, the user's own: never touched, never mastered). The user asked for
"some sub bass roaring and warbling" on the Helios (Nov 2026).

    PYTHONDONTWRITEBYTECODE=1 python3 audio/helios_sub.py      -> audio/helios/* (UNMASTERED renders: the
                                                                   one-shots .ogg, the loop a float .wav)
    flock /tmp/gp_ps2.lock python3 audio/ps2.py helios           (masters them: 16 kHz store; the one-shots
                                                                   become .wav, the loop stays .ogg)

OUTPUTS AND WHAT THEY SIGNAL IN THE GAME (weapon_rig.gd: the beam; avatar.gd: a teammate's beam, 3D)
  helios/helios_sub_start   0.95 s, with laser_start as the beam comes on: the roar spinning up from
                            ~16 Hz to its pitch, a saturated sub drop on the beam's own deep hit (0.52 s
                            into laser_start), settling into the loop's level
  helios/helios_sub_loop    4.00 s seamless loop while the beam runs (with the laser loop): the ROAR, a
                            saturated stack at 41 / 43.25 (beating 2.25 Hz) / 61.5 / 20.5 Hz driven into an
                            asymmetric tanh, so it carries its harmonics up to ~500 Hz (heard on small
                            speakers too) and a band of low noise growling under it; the WARBLE, the pitch
                            wobbling +-3.5 % at 5.5 Hz (plus a slow 0.75 Hz drift) and the level pulsing
                            at 7.25 Hz, with the beating partials. Every rate is a whole number of cycles in
                            4 s and the noise is periodic, so the loop has no seam. The game fades it in
                            over 0.45 s (under the start layer)
  helios/helios_sub_stop    ~1 s, with laser_stop: a sub thump as the beam cuts, then the roar winding
                            down for ~0.7 s, its pitch falling 41 -> ~21 Hz and the warble slowing
Fully synthesized (no recordings: nothing to credit). Seeded: a re-run gives the same audio.
"""
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np  # noqa: E402

import ps2fx as fx  # noqa: E402

SR = fx.SR
OUT = os.path.join(fx.AUDIO, "helios")
T_LOOP = 4.0                     # a multiple of 40 ms (ps2.py's loop rule)
PARTS = [(41.0, 0.9), (43.25, 0.7), (61.5, 0.32), (20.5, 0.45)]    # Hz, weight: F * 4 s is whole for each
VIB = [(5.5, 0.035, 0.0), (0.75, 0.015, 1.0)]                       # pitch warble: rate Hz, depth, phase
AM = (7.25, 0.30)                                                    # level warble: rate Hz, depth


def periodic_noise(n, lo, hi, rng):
    """Noise of exactly n samples whose spectrum is band lo..hi Hz (random phases): it loops seamlessly."""
    f = np.fft.rfftfreq(n, 1 / SR)
    mag = ((f >= lo) & (f <= hi)).astype(float) / np.sqrt(np.maximum(f, 1.0))      # pinkish inside the band
    ph = rng.uniform(0, 2 * np.pi, len(f))
    x = np.fft.irfft(mag * np.exp(1j * ph), n)
    return x / (np.max(np.abs(x)) + 1e-12)


def roar(fscale, t, vib_scale=1.0, drive=2.6, bias=0.28):
    """The saturated partial stack. fscale: the pitch factor along t (1 = the loop's pitch), applied to the
    instantaneous frequency; the warble's pitch wobble is added on top (vib_scale). Returns the driven sum."""
    n = len(t)
    v = np.zeros(n)
    for r, d, p in VIB:
        v += vib_scale * d * np.sin(2 * np.pi * r * t + p)
    y = np.zeros(n)
    for F, w in PARTS:
        inst = F * fscale * (1.0 + v)
        y += w * np.sin(2 * np.pi * np.cumsum(inst) / SR)
    y = np.tanh(drive * y / 1.6 + bias) - np.tanh(bias)
    return y


def roar_loop(t, n, rng):
    """The loop: the roar computed with the exact phase integral (so it closes on itself), its low noise
    growl, the level warble."""
    y = np.zeros(n)
    integ = t.copy()                                  # int_0^t (1 + vib) dt, in closed form
    for r, d, p in VIB:
        integ += d * (np.cos(p) - np.cos(2 * np.pi * r * t + p)) / (2 * np.pi * r)
    for F, w in PARTS:
        y += w * np.sin(2 * np.pi * F * integ)
    y = np.tanh(2.6 * y / 1.6 + 0.28) - np.tanh(0.28)
    growl = periodic_noise(n, 30, 170, rng)
    swell = 1.0 + 0.35 * np.sin(2 * np.pi * 1.25 * t + 0.4)
    am = 1.0 - AM[1] * (0.5 + 0.5 * np.sin(2 * np.pi * AM[0] * t))
    z = (y + 0.55 * growl * swell) * am
    return z


def voice(x, loop=False):
    """Keep it a sub roar: DC and the very bottom out (< 24 Hz), a low-pass at 900 Hz, a lift at
    110-300 Hz so its harmonics read on small speakers."""
    def f(z):
        return fx.eq(z, SR, [("hp", 24, 2), ("lp", 900, 2), ("peak", 180, 3.0, 0.7)])
    return fx.cyclic(f, x, SR, pad_s=0.5) if loop else f(x)


def build_loop(rng):
    n = int(round(T_LOOP * SR))
    t = np.arange(n) / SR
    z = voice(roar_loop(t, n, rng), loop=True)
    return z / (np.max(np.abs(z)) + 1e-12) * fx.undb(-1.0)


def build_start(rng, loop):
    dur = 0.95
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    hit = 0.52                                         # laser_start's deep hit
    fs = 0.38 + 0.62 * (1 - np.exp(-np.maximum(t, 0) / 0.16))          # spinning up to pitch (16 -> 41 Hz)
    y = roar(fs, t, vib_scale=np.clip(t / 0.5, 0, 1))
    growl = fx.lowpass(fx.highpass(fx.noise(dur, SR, "brown", rng), SR, 30, 2), SR, 170, 2)
    y = y + 0.5 * growl / (np.max(np.abs(growl)) + 1e-12)
    am = 1.0 - AM[1] * (0.5 + 0.5 * np.sin(2 * np.pi * AM[0] * t))
    lvl = fx.env([(0, 0.0), (0.06, 0.25), (hit - 0.02, 0.8), (hit + 0.03, 1.0), (dur, 0.62)], dur, SR)
    y = y * am * lvl
    # the sub drop on the hit: a falling sine driven into tanh
    tt = np.maximum(t - hit, 0)
    f = 30 + 34 * np.exp(-tt / 0.05)
    drop = np.tanh(3.0 * np.sin(2 * np.pi * np.cumsum(f) / SR)) * np.exp(-6.9 * tt / 0.4) * (t >= hit)
    drop = drop * np.clip((t - hit) / 0.003, 0, 1)
    z = voice(y + 0.8 * drop)
    z = fx.fade_in(z, SR, 5)
    z = fx.fade_out(z, SR, 60)                         # it hands over to the loop (playing under it)
    return z / (np.max(np.abs(z)) + 1e-12) * fx.undb(-1.0)


def build_stop(rng):
    dur = 1.1
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    fs = 0.5 + 0.5 * np.exp(-t / 0.3)                  # 41 -> ~21 Hz
    y = roar(fs, t, vib_scale=np.exp(-t / 0.5), drive=2.4)
    am = 1.0 - AM[1] * (0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(AM[0] * (0.4 + 0.6 * np.exp(-t / 0.3))) / SR))
    growl = fx.lowpass(fx.highpass(fx.noise(dur, SR, "brown", rng), SR, 28, 2), SR, 150, 2)
    y = (y + 0.45 * growl / (np.max(np.abs(growl)) + 1e-12)) * am * np.exp(-6.9 * t / 1.05)
    th = np.tanh(2.5 * np.sin(2 * np.pi * np.cumsum(28 + 20 * np.exp(-t / 0.04)) / SR)) * np.exp(-6.9 * t / 0.25)
    z = voice(y + 0.35 * th)
    z = fx.fade_in(z, SR, 4)
    z = fx.finish(z, SR, end_db=-64, fade_ms=20)
    return z / (np.max(np.abs(z)) + 1e-12) * fx.undb(-1.5)


def main():
    rng = np.random.default_rng(4141)
    os.makedirs(OUT, exist_ok=True)
    loop = build_loop(rng)
    assert fx.loop_ok(len(loop), SR)
    out = {"helios_sub_loop": loop, "helios_sub_start": build_start(rng, loop), "helios_sub_stop": build_stop(rng)}
    for name, y in out.items():
        # the loop is rendered as a float .wav: an Ogg render's encoder edges broke its seam (jump 47 on
        # loop_seam; the array itself: 0.1); ps2.py writes it as the Ogg the game loads and removes the .wav
        ext = ".wav" if name.endswith("_loop") else ".ogg"
        fx.write(os.path.join(OUT, name + ext), y, SR, q=8)
        print("%-18s %.2f s  peak %.2f dBFS  rms %.1f dB" % (name, len(y) / SR, fx.peak_db(y), fx.rms_db(y)))


if __name__ == "__main__":
    main()
