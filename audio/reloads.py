#!/usr/bin/env python3
"""
SUPERSEDED: unused since the per-gun reload_<model>.py builds, which are themselves superseded
(Dec 2026) by audio/reloads_el.py (ElevenLabs takes).

Reload foley, one set per weapon, synthesized and bit-crushed.

Every sound is built from a few physical pieces: the transient of two parts
striking (a noise click), the parts ringing afterwards (inharmonic modes whose
pitch depends on the size and material: a thin pressed-steel mag rings high and
short, a heavy steel frame low and long, polymer barely rings at all), friction
(band-passed noise grains for metal sliding on metal), springs (a short
chirped ring), and brass (bright, long-ringing tinks). Each gun gets its own
material and size, so no two guns share a sound.

Everything is then crushed - sample-and-hold to a low rate and quantized to a
few bits - for the same lo-fi grit as the rest of the game, with the depth set
per weapon (the laser is crushed hardest, the old elephant gun is warm 8-bit).

  pistol_*    M9: release, out, in, rack, drop (slide released from lock)      (alloy frame, steel slide)
  rifle_*     AR-7: release, out, in, rack     (stamped steel, small charging handle)
  m16_*       M16A2: release, out, in, rack    (aluminium mag, buffer spring twang)
  ak_*        AK-47: release, out, in, rack    (heavy steel mag rocked in, big carrier)
  laser_*     Helios: release, out, in, rack   (latch, cell hiss, seat, charge whine)
  shotgun_*   Pump-12: shell, pump
  revolver_*  .357: open, eject, load, close
  finest_*    BFR .600: open, eject, load, close (bigger, deeper, heavier brass)
  elephant_*  double .577: open, extract, load, close
  rpg_*       RPG-7: grab, slide, seat

Usage:  python3 reloads.py   -> audio/reload/*.ogg
"""
import os
import sys
import subprocess
import wave

import numpy as np
from scipy.signal import butter, sosfilt

SR = 22050
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "reload")
rng = np.random.default_rng(1977)


# ------------------------------------------------------------------ pieces

def n_(sec):
    return max(1, int(sec * SR))


def bp(x, lo, hi, order=2):
    hi = min(hi, SR * 0.49)
    return sosfilt(butter(order, [lo, hi], btype="band", fs=SR, output="sos"), x)


def hp(x, f):
    return sosfilt(butter(2, f, btype="high", fs=SR, output="sos"), x)


def lp(x, f):
    return sosfilt(butter(2, min(f, SR * 0.49), btype="low", fs=SR, output="sos"), x)


def modes(freqs, decays, amps, dur, jitter=0.0):
    """Ringing of a struck part: decaying sines at inharmonic frequencies."""
    t = np.arange(n_(dur)) / SR
    y = np.zeros_like(t)
    for f, d, a in zip(freqs, decays, amps):
        f = f * (1 + rng.uniform(-jitter, jitter))
        y += a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / d)
    return y


def snap(bright, dur=0.006):
    """The contact transient itself: a very short burst of filtered noise."""
    k = n_(dur)
    env = np.exp(-np.arange(k) / (k * 0.18))
    nz = rng.standard_normal(k) * env
    return hp(nz, bright)


# material: (mode ratios, decay scale, transient brightness)
MATS = {
    "steel":    ([1.0, 2.71, 4.13, 5.4, 7.9], 1.0, 2500),
    "alloy":    ([1.0, 2.43, 3.9, 6.2], 0.6, 3000),
    "pressed":  ([1.0, 1.9, 3.2, 4.4, 6.1], 0.45, 3500),    # thin stamped sheet: rattly
    "polymer":  ([1.0, 2.2, 3.7], 0.12, 1500),
    "brass":    ([1.0, 2.76, 5.4, 8.9], 2.2, 4000),
    "wood":     ([1.0, 2.9, 4.6], 0.08, 900),
}


def hit(f0, mat, size=1.0, level=1.0, dur=None):
    """One part striking another: transient + the part ringing at f0 (Hz)."""
    ratios, dk, bright = MATS[mat]
    dur = dur or (0.05 + 0.25 * dk) * size
    fr = [f0 * r for r in ratios]
    dec = [0.02 * dk * size / (1 + 0.35 * i) for i in range(len(fr))]
    amp = [1.0 / (1 + 0.6 * i) for i in range(len(fr))]
    ring = modes(fr, dec, amp, dur, jitter=0.03)
    tr = snap(bright)
    y = ring * 0.6
    y[: len(tr)] += tr * 0.9
    if mat not in ("brass",):
        # the weight behind it: a low thud you feel, bigger parts thud lower and harder
        th = thump(float(np.clip(f0 * 0.09, 55, 170)), 0.06 + 0.05 * size, 0.0)
        tl = np.arange(len(th)) / SR
        f = float(np.clip(f0 * 0.09, 55, 170))
        th = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.8 * np.exp(-tl / 0.012))) / SR) * np.exp(-tl / (0.025 + 0.02 * size))
        if len(th) > len(y):
            y = np.concatenate([y, np.zeros(len(th) - len(y))])
        y[: len(th)] += th * min(0.9, 0.35 + 0.3 * size)
    return y * level


def scrape(dur, lo, hi, rough=0.5, level=0.5, rise=0.3):
    """Metal sliding on metal (or a mag dragging up the well)."""
    k = n_(dur)
    nz = rng.standard_normal(k)
    # roughness: grains of friction, sticking and slipping
    grains = np.repeat(rng.uniform(1 - rough, 1 + rough, k // 40 + 2), 40)[:k]
    y = bp(nz * grains, lo, hi)
    t = np.linspace(0, 1, k)
    env = np.minimum(t / max(rise, 1e-3), 1.0) * np.clip((1 - t) * 4, 0, 1)
    return y * env * level


def spring(f0, dur=0.12, level=0.4, chirp=0.25):
    """A spring released: a short ring that slides in pitch."""
    t = np.arange(n_(dur)) / SR
    f = f0 * (1 + chirp * np.exp(-t / 0.03))
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) * np.exp(-t / (dur * 0.3)) * level


def thump(f0, dur=0.12, level=0.8):
    """Low body thud of a heavy part seating (felt in the hands)."""
    t = np.arange(n_(dur)) / SR
    f = f0 * (1 + 0.6 * np.exp(-t / 0.015))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (dur * 0.3)) * level


def rustle(dur, level=0.3):
    """Cloth and webbing: a pouch flap, the rocket coming off the back."""
    k = n_(dur)
    nz = rng.standard_normal(k)
    env = np.abs(np.convolve(rng.standard_normal(k), np.ones(400) / 400, "same"))
    env = env / (env.max() + 1e-9)
    return bp(nz, 500, 3500) * env * level


def whine(dur, f0, f1, level=0.3):
    t = np.arange(n_(dur)) / SR
    f = np.geomspace(f0, f1, len(t))
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.3 * np.sin(4 * np.pi * np.cumsum(f) / SR)
    env = np.minimum(t / 0.05, 1.0) * np.exp(-np.maximum(t - dur * 0.7, 0) / 0.05)
    return y * env * level


def hiss(dur, level=0.3, lo=2500, hi=9000):
    k = n_(dur)
    t = np.linspace(0, 1, k)
    return bp(rng.standard_normal(k), lo, hi) * np.exp(-t * 4) * level


def brass_fall(count, f0, spread=0.5, level=0.5, big=1.0):
    """Casings tumbling out and bouncing: tinks spread over a moment."""
    out = np.zeros(n_(spread + 0.6))
    for c in range(count):
        t0 = rng.uniform(0.0, spread)
        for b in range(rng.integers(2, 4)):
            at = n_(t0 + b * rng.uniform(0.08, 0.16) * big)
            y = hit(f0 * rng.uniform(0.92, 1.08), "brass", big, level * (0.65 ** b))
            end = min(len(out), at + len(y))
            out[at:end] += y[: end - at]
    return out


class Mix:
    def __init__(self, dur):
        self.y = np.zeros(n_(dur))

    def at(self, t, s, gain=1.0):
        a = n_(t)
        if a >= len(self.y):
            return self
        e = min(len(self.y), a + len(s))
        self.y[a:e] += s[: e - a] * gain
        return self


def crush(y, keep_every, bits):
    """Sample-and-hold to SR/keep_every, then quantize to `bits`."""
    y = y / (np.abs(y).max() + 1e-9) * 0.95
    held = np.repeat(y[::keep_every], keep_every)[: len(y)]
    q = 2 ** (bits - 1)
    return np.round(held * q) / q


def heavy(y):
    """Weight, like the gunshots: the lows pushed up, saturated, glued with a compressor."""
    y = y / (np.abs(y).max() + 1e-9)
    y = y + lp(y, 220) * 1.6 + lp(y, 90) * 0.8
    y = np.tanh(y * 2.0)
    e = np.sqrt(np.abs(lp(y * y, 40)) + 1e-9)
    y = y / np.maximum(1.0, (e / 0.3) ** 0.45)
    return y


def write(name, y, keep, bits):
    y = heavy(y)
    # (PS2: no crushing here any more; ps2.py masters it to 32 kHz VAG ADPCM)
    tail = n_(0.01)
    y[-tail:] *= np.linspace(1, 0, tail)
    tmp = os.path.join(OUT, "_tmp_%s_%d.wav" % (name, os.getpid()))     # (several writers can run at once)
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((y * 0.9 * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", tmp, "-c:a", "libvorbis", "-q:a", "5",
                    os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(tmp)


# ------------------------------------------------------------------ guns
# each entry: name -> (sound, sample-hold factor, bits)

# ------------------------------------------------------------------ more pieces

def ratchet(n, rate, f0, mat="steel", level=0.5, size=0.3):
    """A pawl clicking over teeth: n crisp ticks, `rate` per second."""
    m = Mix(n / rate + 0.1)
    for i in range(n):
        m.at(i / rate + rng.uniform(-0.002, 0.002), hit(f0 * rng.uniform(0.97, 1.03), mat, size, level * rng.uniform(0.8, 1.0)))
    return m.y


def rattle(dur, f0, density=40, level=0.3, mat="pressed"):
    """Loose parts chattering: a cheap stamped gun, a rocket's fins, a loose sling swivel."""
    m = Mix(dur + 0.1)
    for _ in range(int(density * dur)):
        m.at(rng.uniform(0, dur), hit(f0 * rng.uniform(0.85, 1.2), mat, 0.2, level * rng.uniform(0.3, 1.0)))
    return m.y


def palm(level=0.8, f0=160):
    """The heel of a gloved hand slapping something home: a dull, fleshy thud."""
    k = n_(0.07)
    t = np.arange(k) / SR
    nz = lp(rng.standard_normal(k), 1200) * np.exp(-t / 0.012)
    return (nz * 0.7 + thump(f0, 0.07, 0.6)[:k]) * level


def room(y, size=0.5, amount=0.25):
    """A few early reflections off nearby walls: places the sound in a space."""
    out = np.concatenate([y, np.zeros(n_(0.12 * size + 0.05))])
    for d, g in ((0.011, 0.5), (0.019, 0.35), (0.031, 0.25), (0.047, 0.15)):
        k = n_(d * size)
        out[k:k + len(y)] += lp(y, 3500) * g * amount
    return out


def tail(y, sec=0.06):
    return np.concatenate([y, np.zeros(n_(sec))])


# ------------------------------------------------------------------ box-magazine guns

def magazine_gun(prefix, p):
    """release / out / in / rack / drop for a box-mag gun, from its parameters."""
    s = {}
    mat_m = p["mag"]
    # release: the mag catch, its tiny spring
    m = Mix(0.22).at(0, hit(p["catch"], p["frame"], 0.35, 0.8)).at(0.003, spring(p["catch"] * 0.45, 0.06, 0.18))
    if p.get("loose"):
        m.at(0.01, rattle(0.12, p["mag_f"] * 1.4, 60, 0.25, p["frame"]))
    s["release"] = m.y
    # out: the mag pulled or dropping free (with whatever it does on the way)
    m = Mix(0.55)
    if p.get("rock"):
        m.at(0.0, hit(p["mag_f"] * 0.8, mat_m, p["mag_size"] * 1.3, 1.0))         # thumbed forward off the lug: a clack
        m.at(0.02, scrape(0.09, p["scr_lo"], p["scr_hi"], 0.8, 0.5, 0.2))
        m.at(0.12, hit(p["mag_f"] * 0.7, mat_m, p["mag_size"], 0.5))
    else:
        m.at(0, scrape(p["drag"], p["scr_lo"], p["scr_hi"], 0.6, 0.45, 0.2))
        m.at(p["drag"] * 0.85, hit(p["mag_f"], mat_m, p["mag_size"], 0.6))
        if p.get("follower"):
            m.at(p["drag"] * 0.9, spring(p["follower"], 0.12, 0.15, 0.2))         # the follower's spring humming in the empty mag
    if p.get("loose"):
        m.at(0.02, rattle(0.2, p["mag_f"], 45, 0.3, mat_m))
    s["out"] = room(m.y, 0.6, 0.2)
    # in: the fresh mag in, then (the hand's) palm slap that seats it, the catch snapping over
    m = Mix(0.6)
    if p.get("rock"):
        m.at(0, hit(p["mag_f"] * 0.9, mat_m, p["mag_size"], 0.7))                 # hooked on the front lug
        m.at(0.08, scrape(0.08, p["scr_lo"], p["scr_hi"], 0.8, 0.45, 0.3))         # rocked back, grinding
        seat = 0.17
    else:
        m.at(0, scrape(p["drag"] * 0.8, p["scr_lo"], p["scr_hi"], 0.5, 0.4, 0.4))
        seat = p["drag"] * 0.8
    m.at(seat, hit(p["seat_f"], p["frame"], p["frame_size"], 1.0))
    m.at(seat, palm(0.7 if not p.get("rock") else 0.4, p["thump"]))
    m.at(seat + 0.01, hit(p["catch"] * 1.1, p["frame"], 0.35, 0.6))
    if p.get("tug"):
        m.at(seat + 0.12, hit(p["seat_f"] * 0.9, p["frame"], 0.5, 0.3))           # tugged to check it's seated
    if p.get("loose"):
        m.at(seat, rattle(0.15, p["mag_f"] * 1.2, 50, 0.25, p["frame"]))
    s["in"] = room(m.y, 0.6, 0.2)
    # rack: the bolt/slide/charging handle back against its spring and let fly home
    m = Mix(0.7)
    m.at(0, hit(p["bolt_f"] * 1.3, p["bolt"], 0.4, 0.5))                           # the hand grabs it, it unlocks
    if p.get("handle"):
        m.at(0.0, hit(p["handle"], "alloy", 0.4, 0.6))                             # the charging handle's latch
    m.at(0.01, scrape(p["pull"], p["bscr_lo"], p["bscr_hi"], p.get("grit", 0.4), 0.5, 0.15))
    m.at(p["pull"], hit(p["bolt_f"] * 0.9, p["bolt"], 0.7, 0.6))                   # the rear stop
    m.at(p["pull"], spring(p["spring"], 0.18, 0.25, 0.4))
    home = p["pull"] + p.get("fly", 0.05)
    m.at(home - 0.035, scrape(0.035, p["bscr_lo"], p["bscr_hi"], 0.3, 0.45, 0.05))
    m.at(home, hit(p["bolt_f"], p["bolt"], p["bolt_size"], 1.0))                   # slams into battery
    m.at(home, thump(p["thump"] * 1.1, 0.09, 0.6))
    if p.get("ping"):
        m.at(home, spring(p["ping"], 0.35, 0.2, 0.05))                            # the buffer spring's twang
    if p.get("handle"):
        m.at(home + 0.05, hit(p["handle"] * 0.9, "alloy", 0.4, 0.5))              # the handle pushed home and latched
    if p.get("assist"):
        m.at(home + 0.12, ratchet(3, 40, p["assist"], "steel", 0.35))              # forward assist thumped home
    if p.get("loose"):
        m.at(home, rattle(0.18, p["bolt_f"] * 1.5, 50, 0.3, p["frame"]))
    s["rack"] = room(m.y, 0.6, 0.25)
    # drop: the slide (or bolt) released from its catch - a thumbed lever, then home
    m = Mix(0.45)
    m.at(0, hit(p["catch"] * 0.8, p["frame"], 0.35, 0.65))
    m.at(0.008, scrape(0.035, p["bscr_lo"], p["bscr_hi"], 0.3, 0.45, 0.05))
    m.at(0.045, hit(p["bolt_f"], p["bolt"], p["bolt_size"], 1.0))
    m.at(0.045, thump(p["thump"] * 1.1, 0.08, 0.55))
    if p.get("ping"):
        m.at(0.045, spring(p["ping"], 0.3, 0.15, 0.05))
    s["drop"] = room(m.y, 0.6, 0.25)
    return {prefix + "_" + k: v for k, v in s.items()}


def sounds():
    out = {}
    # M9: a precise service pistol. Light alloy frame, a steel slide; the mag
    # kicked out on its own spring; slapped home; the slide snapping forward hard.
    out.update({k: (v, 2, 7) for k, v in magazine_gun("pistol", dict(
        frame="alloy", catch=3300, mag="steel", mag_f=2600, mag_size=0.45, seat_f=1700, frame_size=0.55, thump=190,
        drag=0.06, scr_lo=2800, scr_hi=8500, bolt="steel", bolt_f=1900, bolt_size=0.75, pull=0.075, fly=0.035,
        bscr_lo=2500, bscr_hi=8000, spring=950, follower=1400)).items()})
    # AR-7: a cheap folding survival rifle. Thin stamped sheet and plastic that
    # rattles; a tinny mag; a tiny bolt knob that clacks rather than rings.
    out.update({k: (v, 3, 6) for k, v in magazine_gun("rifle", dict(
        frame="pressed", catch=2400, mag="pressed", mag_f=1700, mag_size=0.6, seat_f=1250, frame_size=0.7, thump=170,
        drag=0.09, scr_lo=1600, scr_hi=6000, bolt="pressed", bolt_f=1500, bolt_size=0.7, pull=0.09, fly=0.04,
        bscr_lo=1500, bscr_hi=5500, spring=820, loose=True, grit=0.7)).items()})
    # M16A2: aluminium receiver, the buffer spring's long twang, the T-handle
    # latch, a tug on the mag, and the forward assist ratcheted home.
    out.update({k: (v, 2, 7) for k, v in magazine_gun("m16", dict(
        frame="alloy", catch=3500, mag="alloy", mag_f=2000, mag_size=0.75, seat_f=1350, frame_size=0.8, thump=150,
        drag=0.09, scr_lo=2300, scr_hi=8000, bolt="steel", bolt_f=1450, bolt_size=0.9, pull=0.12, fly=0.05,
        bscr_lo=1900, bscr_hi=7000, spring=620, ping=1180, handle=3800, assist=2600, tug=True, follower=1100)).items()})
    # AK-47: heavy, crude, loose and gritty. The steel mag rocked in with a big
    # clack, the reciprocating handle yanked back over grit and slammed home.
    out.update({k: (v, 3, 6) for k, v in magazine_gun("ak", dict(
        frame="pressed", catch=1800, mag="steel", mag_f=900, mag_size=1.4, seat_f=720, frame_size=1.4, thump=105,
        drag=0.08, scr_lo=800, scr_hi=4200, bolt="steel", bolt_f=780, bolt_size=1.5, pull=0.14, fly=0.06,
        bscr_lo=700, bscr_hi=3800, spring=400, rock=True, grit=0.9, loose=True)).items()})
    # the Helios: built from its own firing recording (see laser_reload)
    out.update(laser_reload())
    # Pump-12: a plastic-hulled shell with a brass head pushed past the loading
    # gate's click into the tube; the pump: wood fore-end, a heavy chk-chunk.
    sh = Mix(0.3).at(0, hit(650, "polymer", 0.7, 0.5)).at(0.0, hit(2400, "brass", 0.25, 0.3))
    sh.at(0.012, scrape(0.05, 900, 3500, 0.5, 0.4, 0.3)).at(0.06, hit(2300, "steel", 0.35, 0.7)).at(0.062, spring(900, 0.07, 0.15))
    sh.at(0.065, palm(0.35, 220))
    out["shotgun_shell"] = (room(sh.y, 0.6, 0.2), 3, 6)
    m = Mix(0.55)
    m.at(0, hit(240, "wood", 1.0, 0.5)).at(0.0, hit(1400, "steel", 0.5, 0.5))
    m.at(0.005, scrape(0.09, 600, 2800, 0.6, 0.6, 0.12)).at(0.095, hit(880, "steel", 1.1, 1.0)).at(0.095, hit(210, "wood", 1.2, 0.6))
    m.at(0.1, hit(2600, "brass", 0.4, 0.35))                                                  # the empty hull flicked out
    m.at(0.16, scrape(0.08, 600, 2800, 0.6, 0.6, 0.1)).at(0.245, hit(1100, "steel", 1.2, 1.0)).at(0.245, thump(115, 0.12, 0.7))
    m.at(0.245, hit(230, "wood", 1.2, 0.6))
    out["shotgun_pump"] = (room(m.y, 0.6, 0.25), 3, 6)

    def revolver(prefix, scale, keep, bits, casings, heavy):
        f = 1.0 / scale
        r = {}
        # open: the latch thumbed, the crane swinging out, the cylinder ticking round on its ratchet
        m = Mix(0.45).at(0, hit(2700 * f, "steel", 0.45 * scale, 0.7)).at(0.02, scrape(0.07 * scale, 1800 * f, 6500 * f, 0.25, 0.3, 0.3))
        m.at(0.1 * scale, hit(1300 * f, "steel", 0.8 * scale, 0.6)).at(0.13 * scale, ratchet(3, 30, 3600 * f, "steel", 0.22, 0.25))
        r["open"] = room(m.y, 0.5, 0.2)
        # eject: the rod punched, the empties sliding out, falling, bouncing on the floor
        m = Mix(1.4).at(0, hit(1900 * f, "steel", 0.6 * scale, 0.7)).at(0.01, scrape(0.05 * scale, 2500 * f, 8000, 0.4, 0.4, 0.2))
        m.at(0.03, brass_fall(casings, 3400 * f, 0.12 * scale, 0.45, scale))
        if heavy:
            m.at(0.01, thump(90, 0.12, 0.5))
        r["eject"] = room(m.y, 0.8, 0.25)
        # load: the rounds rattling into the chambers, the speedloader's knob twisted, it drops away
        m = Mix(0.5).at(0, brass_fall(4, 3800 * f, 0.03, 0.3, 0.5 * scale)).at(0.05, scrape(0.05, 2500 * f, 8000, 0.5, 0.3))
        m.at(0.1, ratchet(2, 25, 2400 * f, "polymer", 0.5, 0.4)).at(0.17, hit(3000 * f, "steel", 0.35, 0.35))
        r["load"] = room(m.y, 0.5, 0.2)
        # close: flicked shut, the cylinder spinning a moment and locking with a hard snap
        m = Mix(0.5).at(0, scrape(0.04, 1500 * f, 5000 * f, 0.3, 0.3, 0.2)).at(0.04, hit(1100 * f, "steel", 1.2 * scale, 1.0))
        m.at(0.04, thump(150 * f, 0.1, 0.6)).at(0.05, ratchet(4, 55, 3300 * f, "steel", 0.25, 0.2)).at(0.13, hit(2900 * f, "steel", 0.4, 0.55))
        r["close"] = room(m.y, 0.5, 0.25)
        return {prefix + "_" + k: (v, keep, bits) for k, v in r.items()}

    # .357: an oiled, precise action; THE FINEST (BFR .600): enormous, deep, chunky
    out.update(revolver("revolver", 1.0, 2, 7, 6, False))
    out.update(revolver("finest", 1.7, 3, 6, 5, True))
    # elephant gun: an old, fine double rifle. Walnut and blued steel; the top
    # lever's crisp snick, the barrels swinging down, the ejectors kicking the
    # huge cases out with a ring, new ones slid in by hand, closed with a deep clunk.
    out["elephant_open"] = (room(Mix(0.55).at(0, hit(1500, "steel", 0.7, 0.8)).at(0.003, spring(520, 0.15, 0.25, 0.3))
                            .at(0.07, scrape(0.13, 600, 2500, 0.3, 0.35, 0.3)).at(0.21, hit(600, "steel", 1.7, 0.9)).at(0.21, thump(85, 0.15, 0.7))
                            .at(0.215, hit(200, "wood", 1.2, 0.5)).y, 0.7, 0.25), 2, 8)
    out["elephant_extract"] = (room(Mix(1.4).at(0, hit(2100, "steel", 0.55, 0.85)).at(0.002, spring(1150, 0.12, 0.3, 0.5))
                               .at(0.01, hit(2600, "brass", 1.6, 0.5)).at(0.27, brass_fall(2, 2200, 0.08, 0.6, 1.7)).y, 0.8, 0.25), 2, 8)
    out["elephant_load"] = (room(Mix(0.5).at(0, scrape(0.1, 1400, 4800, 0.3, 0.35, 0.4)).at(0.1, hit(1950, "brass", 0.9, 0.7))
                            .at(0.2, scrape(0.1, 1400, 4800, 0.3, 0.35, 0.4)).at(0.3, hit(1800, "brass", 0.9, 0.7)).y, 0.6, 0.2), 2, 8)
    out["elephant_close"] = (room(Mix(0.6).at(0, hit(540, "steel", 1.9, 1.0)).at(0, thump(75, 0.2, 0.95)).at(0.025, hit(1600, "steel", 0.55, 0.65))
                             .at(0.03, hit(210, "wood", 1.2, 0.7)).at(0.03, spring(700, 0.12, 0.15, 0.2)).y, 0.8, 0.3), 2, 8)
    # RPG-7: the rocket pulled out of its canvas carrier, its fins rattling,
    # the motor scraped down the steel tube, the detent clunking it home and
    # the safety clip pulled with a ping.
    out["rpg_grab"] = (room(Mix(0.6).at(0, rustle(0.45, 0.55)).at(0.25, rattle(0.25, 1800, 40, 0.35, "pressed"))
                       .at(0.32, hit(480, "wood", 1.0, 0.5)).y, 0.7, 0.2), 3, 6)
    out["rpg_slide"] = (room(Mix(0.5).at(0, scrape(0.32, 380, 2000, 0.8, 0.6, 0.4)).at(0.0, rattle(0.3, 1400, 30, 0.25, "pressed"))
                        .at(0.3, hit(700, "steel", 1.0, 0.5)).y, 0.8, 0.25), 3, 6)
    out["rpg_seat"] = (room(Mix(0.6).at(0, hit(400, "steel", 2.2, 1.0)).at(0, thump(65, 0.22, 0.95)).at(0.04, hit(1800, "steel", 0.5, 0.6))
                       .at(0.04, spring(620, 0.1, 0.2)).at(0.22, hit(3600, "steel", 0.3, 0.45)).at(0.222, spring(2400, 0.15, 0.2, 0.1)).y, 0.8, 0.3), 3, 6)
    # the sawblade crossbow: a heavy blade drawn from the quiver with a long
    # ring, ground onto the steel rail, then the string winched back on a
    # ratcheting crank, creaking, until it locks with a clank
    out["sawbow_grab"] = (room(Mix(0.9).at(0, rustle(0.15, 0.3)).at(0.06, hit(2500, "steel", 2.2, 0.8)).at(0.06, hit(5400, "steel", 1.6, 0.35)).y, 0.6, 0.25), 2, 7)
    out["sawbow_slide"] = (room(Mix(0.55).at(0, scrape(0.32, 1800, 7500, 0.85, 0.6, 0.2)).at(0.0, ratchet(10, 32, 3200, "steel", 0.2, 0.2))
                           .at(0.31, hit(1900, "steel", 0.9, 0.7)).y, 0.6, 0.2), 2, 7)
    out["sawbow_seat"] = (room(Mix(0.75).at(0, ratchet(8, 22, 1500, "steel", 0.45, 0.5)).at(0.0, whine(0.36, 140, 210, 0.15))
                          .at(0.38, hit(1300, "steel", 0.7, 1.0)).at(0.38, thump(130, 0.09, 0.65)).at(0.395, spring(720, 0.22, 0.3, 0.3)).y, 0.6, 0.25), 2, 7)
    t = np.arange(n_(0.9)) / SR
    whn = np.sin(2 * np.pi * np.cumsum(np.geomspace(900, 520, len(t))) / SR) * np.exp(-t / 0.35) * 0.45
    whn += bp(rng.standard_normal(len(t)), 2000, 7000) * np.exp(-t / 0.2) * 0.3
    out["sawbow_fire"] = (Mix(0.9).at(0, hit(180, "steel", 2.0, 1.0)).at(0, thump(70, 0.15, 1.0)).at(0, spring(260, 0.25, 0.6, 0.6))
                          .at(0.01, whn).y, 2, 7)
    out.update(sawblade())
    return out


# ------------------------------------------------------------------ the Helios, from its recording

def laser_src():
    """The Helios's firing recording (audio/laser/source_laserFX.wav), mono at SR."""
    src = os.path.join(HERE, "laser", "source_laserFX.wav")
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", src, "-f", "s16le", "-ac", "1", "-ar", str(SR), "-"],
                         capture_output=True, check=True).stdout
    x = np.frombuffer(raw, dtype="<i2").astype(float) / 32768.0
    return x / (np.abs(x).max() + 1e-9)


def varispeed(x, rate):
    """Play x at a varying speed (rate per output sample): pitch slides."""
    pos = np.cumsum(rate)
    pos = pos[pos < len(x) - 1]
    return np.interp(pos, np.arange(len(x)), x)


def crackle(dur, density, level, lo=1500, hi=8000):
    n = n_(dur)
    y = np.zeros(n)
    for i in rng.integers(0, max(1, n - 200), int(density * dur)):
        w = int(rng.integers(15, 90))
        y[i:i + w] += rng.uniform(-1, 1) * np.exp(-np.arange(w) / (w * 0.25))
    return bp(y, lo, hi) * level


def laser_reload():
    """The Helios reloaded in its own voice: the same bass hum and electric grit
    as the beam. The latch lets go and the hum collapses; the spent cell spits
    out crackling as it discharges; the new one seats with a heavy thump that
    lights it up; then the capacitor charges, the recording itself climbing from
    a growl up to the beam's pitch."""
    x = laser_src()
    out = {}
    # release: a heavy latch, the hum sinking an octave and dying
    n = n_(0.45)
    sink = varispeed(x, np.geomspace(1.0, 0.4, n))
    sink = sink * np.linspace(1, 0, len(sink)) ** 1.5
    out["laser_release"] = (room(Mix(0.5).at(0, hit(700, "steel", 1.6, 0.9)).at(0, thump(90, 0.12, 0.8)).at(0.01, sink * 0.7)
                            .at(0.0, crackle(0.2, 60, 0.6)).y, 0.6, 0.25), 2, 6)
    # out: the cell pulled free, discharging: crackle and a sputtering, falling buzz
    n = n_(0.5)
    sp = varispeed(x[len(x) // 3:], np.geomspace(0.7, 0.3, n))
    sp = sp * np.exp(-np.arange(len(sp)) / (0.18 * SR)) * (0.5 + 0.5 * (rng.random(len(sp)) > 0.35))
    out["laser_out"] = (room(Mix(0.6).at(0, scrape(0.1, 800, 3000, 0.5, 0.4)).at(0.05, sp * 0.8)
                        .at(0.03, crackle(0.4, 90, 0.9)).at(0.08, hit(500, "steel", 1.4, 0.6)).y, 0.6, 0.25), 2, 6)
    # in: the new cell seated, a deep clunk, and the hum catching for a moment
    n = n_(0.3)
    catch = varispeed(x, np.full(n, 0.6))[:n] * np.exp(-np.arange(n) / (0.07 * SR))
    out["laser_in"] = (room(Mix(0.5).at(0, scrape(0.05, 600, 2500, 0.3, 0.3)).at(0.05, hit(420, "steel", 2.0, 1.0))
                       .at(0.05, thump(60, 0.18, 1.0)).at(0.06, catch * 0.6).at(0.06, crackle(0.12, 80, 0.5)).y, 0.6, 0.25), 2, 6)
    # rack: the capacitor charging: the recording pitching up into the beam, a hard click when it's ready
    n = n_(0.75)
    rise = varispeed(np.concatenate([x, x]), np.geomspace(0.35, 1.05, n))
    rise = rise * np.linspace(0.15, 1.0, len(rise)) ** 1.2
    out["laser_rack"] = (room(Mix(0.9).at(0, rise * 0.85).at(0.0, crackle(0.75, 50, 0.4)).at(0.72, hit(2600, "alloy", 0.7, 0.8))
                         .at(0.72, thump(110, 0.08, 0.5)).y, 0.6, 0.25), 2, 6)
    return out


# ------------------------------------------------------------------ the sawblade

def sawblade():
    """A real saw blade: spinning, its teeth chop the air into a buzz (teeth x
    revolutions) under a bright metallic whine with harmonics, with the air
    tearing round it; the pitch drifts (Doppler, the blade slowing). When it
    hits a zombie it bites: the whine bogs down, the buzz gets coarse and wet
    with meat and bone; when it hits something hard, a sharp ringing ding."""
    out = {}
    # in flight: 1.2 s, loops-ish
    dur = 1.2
    t = np.arange(n_(dur)) / SR
    f = 1850 * (1.0 - 0.06 * t / dur)                               # slowing slightly
    ph = 2 * np.pi * np.cumsum(f) / SR
    whine = np.sin(ph) * 0.5 + np.sin(2 * ph) * 0.25 + np.sin(3 * ph + 0.4) * 0.15 + np.sin(4.02 * ph) * 0.08
    teeth = 2 * np.pi * np.cumsum(f / 8.8) / SR                     # ~210 Hz: the teeth chopping the air
    buzz = np.sign(np.sin(teeth)) * 0.5 + np.sin(teeth * 2) * 0.2
    air = bp(rng.standard_normal(len(t)), 2500, 9000) * (0.55 + 0.45 * np.abs(np.sin(teeth / 2)))
    y = whine * (0.75 + 0.25 * np.sin(teeth)) + lp(buzz, 2500) * 0.45 + air * 0.35
    y *= np.minimum(t / 0.03, 1.0) * np.clip((dur - t) / 0.15, 0, 1)
    out["sawbow_whirr"] = (y, 1, 8)
    # the cut: bogging down through flesh and bone
    dur = 0.45
    t = np.arange(n_(dur)) / SR
    f = 1850 * np.exp(-t / 0.12) * 0.55 + 650
    ph = 2 * np.pi * np.cumsum(f) / SR
    grind = np.sign(np.sin(ph / 6.0)) * 0.6 + np.sin(ph) * 0.4
    wet = bp(rng.standard_normal(len(t)), 300, 2200) * (0.6 + 0.4 * (rng.random(len(t)) > 0.5))
    crunch = crackle(dur, 70, 1.0, 600, 4000)[:len(t)]
    y = lp(grind, 3000) * 0.6 + wet * 0.55 + crunch * 0.7
    y *= np.exp(-t / 0.22) * np.minimum(t / 0.005, 1.0)
    out["sawbow_cut"] = (Mix(dur).at(0, y).at(0, thump(110, 0.1, 0.8)).y, 1, 7)
    # the ding: a thin steel disc struck hard, ringing (with a little grit at the strike)
    dur = 1.1
    t = np.arange(n_(dur)) / SR
    parts = [(3150, 1.0, 0.55), (5230, 0.6, 0.35), (7400, 0.35, 0.22), (1680, 0.3, 0.4), (9300, 0.2, 0.15)]
    ring = sum(a * np.sin(2 * np.pi * fr * t + rng.uniform(0, 6)) * np.exp(-t / dc) for fr, a, dc in parts)
    ring *= 1.0 + 0.15 * np.sin(2 * np.pi * 7.0 * t)              # the disc wobbling as it rings
    out["sawbow_clang"] = (Mix(dur).at(0, ring * 0.8).at(0, snap(4000, 0.003) * 1.2).at(0, hit(900, "steel", 0.8, 0.3)).y, 1, 8)
    return out


# the older sets' sounds no reload plays any more (each gun's own scripts/reloads/<model>.gd
# and audio/reload_<model>.py replaced them): not written
RETIRED = {"ak_rack", "elephant_load", "finest_close", "finest_eject", "finest_load", "finest_open", "m16_rack", "pistol_in", "pistol_rack", "revolver_load", "rifle_in", "rifle_out", "rifle_rack", "rifle_release", "rpg_slide", "sawbow_slide"}


def main():
    # every reload sound now belongs to its gun's own audio/reload_<model>.py (which uses
    # the helpers in this file); this file's old sets are only written with --legacy
    if "--legacy" not in sys.argv:
        print("reloads.py is a helper library now: run audio/reload_<model>.py for a gun's sounds")
        return
    os.makedirs(OUT, exist_ok=True)
    s = {k: v for k, v in sounds().items() if k not in RETIRED}
    for name, (y, keep, bits) in s.items():
        write(name, y, keep, bits)
    print("wrote %d sounds to %s" % (len(s), OUT))
    print(" ".join(sorted(s)))


if __name__ == "__main__":
    main()
