#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): every audio/reload/* file now comes from ElevenLabs takes, audio/reloads_el.py
(same names, lengths and main-hit offsets). Kept for reference (its event table documents each hit's offset);
running it would overwrite its gun's files with the old library build. (Other scripts may still import its kit.)

The AK-12's reload foley (scripts/reloads/ak.gd), remade in the PS2 style (brief.md section B):
close-miked library foley, dry, clicky, "louder and crisper than life", the click on top even for
a heavy gun (which adds a low-mid clack), short metal rings, band-limited by audio/ps2.py at the
end. This file also holds the small foley KIT that audio/reload_laser.py and
audio/reload_shotgun.py import (same owner): recorded transients cut from the source library,
struck-metal modes, scrapes, rustles, springs, rattles, and the level fitting.

The AK-12: a stamped-steel receiver with a big steel carrier and bolt, a steel-reinforced polymer
30-round magazine rocked in about its front lug, a right-side charging handle, a polymer handguard.
Its voice (README: heavy, gritty, loose): the lowest steel of the three guns in this file (rings
480-3900 Hz), recorded clacks pitched down 20-40 %, grit in every slide, a short pressed-steel
rattle after each hard contact, a little tanh crunch (heavy-gun row: 80-250 Hz up to 30 %).

  event        fired at (design s, ak.gd)   impact in file  what it is (and how it is built)
  ak_pouch     0.38 (-8 dB, no jolt)        0.000   the fresh magazine drawn from a chest-rig pouch:
                                                    webbing crunch (jump_into_snow, +25 %) and cloth,
                                                    the flap's tab letting go (a soft recorded click,
                                                    -45 %), two polymer magazines knocking (seatbelt
                                                    clack, -30 %, 55 ms: the loudest moment, no new
                                                    onset there, so the 6.2 main onset stays at 0) and
                                                    steel lips ticking; the magazine knocks the pouch
                                                    mouth on the way out (130 ms, well under). Hand row.
  ak_release   0.75 (-6 dB)                 0.000   the fresh mag's nose pushes the paddle forward: a
                                                    stiff lever click (metal_legs 48.431 s, -25 %) on
                                                    the paddle's ring, the catch spring, a 60 ms loose
                                                    pressed-steel rattle. Sharp (ref Mmax -19.7).
  ak_out       0.78 (-3 dB)                 0.000   the strike: the fresh mag shoves the old one, a hard
                                                    polymer-on-polymer clack (seatbelt clack, -25 %)
                                                    with the receiver's steel ring, the old mag rocking
                                                    out about its lug (a steel grind 10-80 ms) and
                                                    unhooking at 80 ms (a tick: the S_DROP frame).
  ak_in        1.13 (hit 1.30)              0.170   the front lug into its recess (a small clack at 0,
                                                    -14 dB), the mag rocked back grinding (20-150 ms,
                                                    held 6 dB or more under the hit and falling off
                                                    before it), then the SEAT at 170 ms: ONE slam, a
                                                    polymer clack (seatbelt clack, -30 %), the catch
                                                    snapping over (metal_legs double click, -30 %, 4 ms
                                                    later), the receiver ringing, decaying straight
                                                    through (185-235 ms at -15 dB or lower); the tug
                                                    (S_TUG, +60 ms) only a faint knock (-30 dB).
  ak_pull      1.62 (stop 1.76)             0.000   the hand takes the knob and the bolt unlocks (a
                                                    sharp double click, metal_legs 41.353 s, -30 %: the
                                                    peak), the carrier grinding back over its rails
                                                    against the return spring (gritty scrape, 5-140 ms),
                                                    the rear stop's knock at 140 ms (metal pole hit,
                                                    +10 %, with the carrier's modes), the spring buzzing.
                                                    A loud reference (Mmax -12.4): dense, the grind
                                                    holds, t20 beyond the row (reason below).
  ak_home      1.79 (hit 1.82)              0.030   the last of the carrier's run (0-30 ms) and the
                                                    slam into battery at 30 ms: a door-lock clunk
                                                    (tight_door_lock, -20 %) on the carrier's modes,
                                                    the carrier's steel face on the trunnion (a hard
                                                    click on the same instant: the bite, 2-6 kHz), the
                                                    bolt rotating shut (a tick 6 ms later, under), the
                                                    handle ringing in its slot, a loose rattle. The
                                                    loudest beat of the reload.
  ak_pat       2.26 / 1.78 (-9, no jolt)    0.000   the palm back onto the polymer handguard: a dull,
                                                    fleshy slap (a 6 ms swell, low-passed at 5 kHz), the
                                                    palm's weight (190 Hz), a polymer knock, the sleeve's
                                                    cloth holding 0.25 s, a fingertip tick.
  ak_land      3D, S_DROP + 0.47            0.000   the empty polymer magazine at your feet: a dull
                                                    thud and a rattle (brief B). A polymer clack
                                                    (seatbelt clack, -35 %, low-passed) on the ground's
                                                    knock (hollow log, -20 %), the polymer body, the
                                                    lips and follower rattling through the gap, one
                                                    bounce (110 ms, about 6 dB under) and a settle
                                                    (180 ms) that dies out by 0.215 s.
  ak_landfull  3D (rounds left in it)       0.000   heavier and duller, the rounds shifting inside
                                                    (pill_bottle, -25 %), hardly a bounce, the
                                                    cartridges settling (pill_bottle, -30 %).

(audio/reloads.py once wrote ak_drop and ak_rack for this gun: no script plays them any more (the
AK-12 has no bolt catch; ak.gd's rack is pull + home; its "drop" is a _once key, not a sound), so
they are not written, and the stale audio/reload/ak_drop.ogg (+ .import) was deleted.)

Sync: ak.gd's _snd fires `in` 0.17 s and `home` 0.03 s before their frames (hit_at); the impacts
are built at exactly those offsets, and the approach before each stays 6 dB or more under it on
the 2 ms envelope of the mastered file (fit() checks it). The pull's rear stop is built at 0.14 s
(S_STOP - S_RACK). Measured on the mastered files: see the reload-b report.

Density (densify(), used by fit()): a short click is far peakier than the loud file it replaces, so
fit() thickens it with a limiter until the mix rule and the peak window both hold. A limiter's
release lifts whatever follows a hard limited hit (a bounce, a tug, the next stroke) towards the
hit, and drives a timed hit's quiet approach up to it. So: on a timed impact only the part from
the hit is driven (its crest measured from the hit) and the approach keeps its level re the hit;
macro_ms/lift_db cap how far any later stretch may rise re the loudest moment (the drive thickens
each contact, not the file's shape); clip=True adds the tanh soft clip where the limiter alone
cannot get a short snap dense enough (the era's crunch). fit() rejects a level that needs more
than 4 dB of match_ref's own limiting on those events, since that would flatten them again.

Levels: each file meets the mix rule against the file it replaces (ps2fx.match_ref on the mastered
preview: Mmax, or E1's Lbar for ak_out, ak_in, ak_home, ak_pat, ak_land, ak_landfull), and the
peak window (fit(): the crest is lowered step by step, a few dB of limiting at most, until both
hold). Files are written UNMASTERED at 48 kHz; audio/ps2.py masters them (store 22050). Seeded: a
re-run gives the same files.

Targets missed on purpose (brief 2.0: one line each; the measured numbers are in the report):
  >6 kHz share under 2 % on most events: the 22.05 kHz store, the SPU droop and the 0.45 x store
      ceiling leave little there (the old files had it only from VAG grit at 32 kHz).
  t20 / tail40 beyond the row on ak_pull (a "loud reference", Mmax -12.4: the mix rule's Mmax and
      peak window are HARD and win): the carrier's grind and its rear stop hold 200 ms.
  crest100 above 15 on ak_release (a sharp paddle click at the quiet end, ref Mmax -19.7 with a
      near-full-scale peak: brief B wants it at the top of the row) and just above 14 on the floor
      drops (ak_land, ak_landfull: a thud's one contact; more density lifts the bounce to the hit).
  ak_land: 250-2k about 63 %, 2-6k about 9 %, >6k under 1 %, centroid about 800 Hz: the dull thud
      plus rattle brief B asks for (a polymer magazine on the ground, low-passed; the bright clack
      the first remake had read as a click, not a magazine).
  ak_pouch attack about 2 ms (hand row 5-30): it starts on the flap's tab letting go, a contact.
  ak_pat 250-2k about 69 % (row 45-65): a dull palm slap low-passed at 5 kHz, as the hand row's
      "fleshy" asks (the first remake's bright tick read as a click); ak_pull 250-2k about 62 %:
      the carrier's grind.
  "reverb: dry" flagged where a bounce, a tug or a rear stop comes after t20: those are the events'
      own beats (timed to ak.gd's frames), not echoes.

Sources (lib/, credited per output in audio/credits/reload_ak.json): metal_legs_guns_and_gizmos (PD,
stephan), buckling_on_seatbelt_clattering (PD), tight_door_lock (CC BY 4.0, Gravity Sound),
metal_pole_hit (CC BY 4.0, Gravity Sound), hollow_log_knocking (CC BY 4.0, Gravity Sound),
jump_into_snow (CC BY 4.0, Gravity Sound), pill_bottle_shake_once (CC BY 4.0, Gravity Sound).

Usage:  python3 audio/reload_ak.py [event ...]   -> audio/reload/ak_<event>.ogg (all, or the named)
"""
import os
import sys
import warnings

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True       # no __pycache__ in audio/ (a Godot resource folder)
import numpy as np  # noqa: E402
import ps2fx as fx  # noqa: E402

SR = fx.SR

# ============================================================ KIT (also used by reload_laser / reload_shotgun)

LEGS = "foley/metal_legs_guns_and_gizmos"
# recorded transients: key -> (lib file, approximate onset s, length kept s, what it is)
CLICKS = {
    "legs_tick": (LEGS, 9.404, 0.09, "a single clean mechanism tick"),
    "legs_clack": (LEGS, 34.036, 0.12, "a broad clack with a 2-3 kHz ring"),
    "legs_dbl": (LEGS, 41.353, 0.10, "a double click 15 ms apart"),
    "legs_lever": (LEGS, 48.431, 0.04, "a lever click"),
    "legs_one": (LEGS, 31.731, 0.09, "a clean single click"),
    "legs_soft": (LEGS, 36.944, 0.09, "a softer single click"),
    "legs_snap": (LEGS, 4.842, 0.10, "a small spring catch snapping"),
    "legs_wide": (LEGS, 48.843, 0.12, "a single click with a 4-5 kHz ring"),
    "jo_open": ("foley/342706_spacejoe_lock_3_open_lock_3", 0.117, 0.07, "a small lock opening: one crisp click"),
    "jo_close": ("foley/342618_spacejoe_lock_1_close_lock_3", 0.443, 0.09, "a small lock closing: a latch click"),
    "kara": ("foley/457456_rudmer_rotteveel_karabiner_click_02", 0.788, 0.08, "a karabiner gate click"),
    "kara2": ("foley/457456_rudmer_rotteveel_karabiner_click_02", 1.073, 0.08, "a karabiner gate click"),
    "belt_clack": ("foley/buckling_on_seatbelt_clattering", 3.919, 0.12, "a seatbelt buckle clacking home"),
    "belt_click": ("foley/buckling_on_seatbelt_clattering", 1.811, 0.09, "a seatbelt buckle click"),
    "belt_latch": ("foley/buckling_on_seatbelt_clattering", 0.713, 0.10, "a seatbelt latch clack"),
    "lock_clunk": ("foley/tight_door_lock_gs", 0.271, 0.18, "a heavy door-lock bolt clunking home"),
    "pole": ("metal/metal_pole_hit_gs", 0.257, 0.20, "a metal pole struck: a clank with a low-mid ring"),
    "log": ("wood/hollow_log_knocking_gs", 0.522, 0.10, "a hollow wooden knock"),
    "log2": ("wood/hollow_log_knocking_gs", 4.629, 0.10, "a hollow wooden knock"),
    "tack": ("foley/mechanical_tack", 0.106, 0.10, "a mechanical tack with a 4.5 kHz ring"),
}
TEXTURES = {
    "crunch": ("foley/jump_into_snow_gs", 0.13, 0.40, "a crunchy landing in snow (webbing/cloth texture)"),
    "swish": ("foley/sword_swipe_gs", 0.035, 0.20, "a fast swish (a hand or sleeve moving)"),
    "rounds": ("foley/pill_bottle_shake_once_gs", 0.40, 0.20, "small hard objects rattling in a bottle"),
}


def rng_for(name, seed=0):
    """A generator seeded by the event's name: a re-run gives the same file, events differ."""
    return np.random.default_rng(seed * 1000003 + sum((i + 1) * ord(c) for i, c in enumerate(name)))


def _peak1(x):
    return x / (np.max(np.abs(x)) + 1e-12)


class Kit:
    """Loads and credits lib material for one generator; builds the recorded layers."""

    def __init__(self, generator):
        self.cr = fx.Credits(generator)

    def _src(self, name, start, end, out, use):
        x, sr, _e = self.cr.load(name, output=out, use=use, start=start, end=end, sr=SR, quiet=True)
        return x

    def click(self, out, key, pitch=1.0, t60=None, hp=180.0, hold=0.004, use=""):
        """A recorded transient from CLICKS: cut at its onset, high-passed, its tail made to decay
        with t60 after `hold` (the recording's room and hiss go), pitched by resampling (the era's
        sampler: pitch < 1 is lower and longer). Onset at sample 0, peak 1."""
        name, t0, length, what = CLICKS[key]
        a = max(0.0, t0 - 0.02)
        x = self._src(name, a, t0 + length + 0.04, out,
                      "%s%s" % (use or what, "" if pitch == 1.0 else ", pitched %+d %%" % round(100 * (pitch - 1))))
        x = fx.highpass(x, SR, hp, 2)
        i0 = int((t0 - a - 0.012) * SR)
        w = np.abs(x[i0:i0 + int(0.035 * SR)])
        on = i0 + int(np.argmax(w > 0.3 * w.max()))
        while on > i0 and np.abs(x[on - 1]) > 0.02 * w.max():
            on -= 1
        on = max(0, on - int(0.0003 * SR))
        y = x[on:on + int(length * SR)].copy()
        k = int(0.0003 * SR)
        y[:k] *= np.linspace(0, 1, k)
        if t60 is not None:
            t = np.arange(len(y)) / SR
            y *= np.where(t < hold, 1.0, np.exp(-6.9078 * (t - hold) / t60))
        y = fx.fade_out(y, SR, 3)
        if pitch != 1.0:
            y = fx.pitch(y, pitch)
        return _peak1(y)

    def texture(self, out, key, pitch=1.0, hp=250.0, lp=None, dur=None, use=""):
        """A stretch of a recorded texture (cloth crunch, a swish, rattling rounds), decaying to
        -80 dB by its end (never chopped)."""
        name, t0, length, what = TEXTURES[key]
        x = self._src(name, t0, t0 + length, out,
                      "%s%s" % (use or what, "" if pitch == 1.0 else ", pitched %+d %%" % round(100 * (pitch - 1))))
        x = fx.highpass(x, SR, hp, 2)
        if lp:
            x = fx.lowpass(x, SR, lp, 2)
        if pitch != 1.0:
            x = fx.pitch(x, pitch)
        if dur is not None:
            x = fx.pad(x, int(dur * SR))[:int(dur * SR)]
        t = np.arange(len(x)) / len(x)
        x = x * np.where(t < 0.4, 1.0, np.exp(-9.2 * (t - 0.4) / 0.6))
        x = fx.fade_in(x, SR, 1.0)
        x = fx.fade_out(x, SR, 4)
        return _peak1(x)


def mt(base, n, tilt=0.85):
    """t60s for a mode set: the lowest mode rings `base` s, each higher one `tilt` times as long."""
    return [base * tilt ** k for k in range(n)]


def burst(dur, rng, hp=1500.0, lp=None, t60=None):
    """A contact transient: a short noise burst."""
    n = max(4, int(dur * SR))
    x = rng.standard_normal(n) * np.exp(-np.arange(n) / (n * 0.25 if t60 is None else t60 * SR / 6.9))
    x = fx.highpass(x, SR, hp, 2)
    if lp:
        x = fx.lowpass(x, SR, lp, 2)
    return _peak1(x)


def ring(freqs, t60, rng, dur=None, gains=None, tilt=0.85, exc_ms=1.2, exc_hp=500.0, detune=0.01):
    """A struck part: a noise tap through resonant modes, each with a slightly detuned twin (a real
    part is never symmetric: the pair beats, so the ring wobbles instead of decaying as a ruler-
    straight synthetic line). t60: the lowest mode's ring (s), higher ones `tilt` times as long."""
    f = [v * (1 + rng.uniform(-detune, detune)) for v in freqs]
    t60s = mt(t60, len(freqs), tilt) if np.isscalar(t60) else list(t60)
    gains = gains if gains is not None else [1.0, 0.9, 0.8, 0.7, 0.6, 0.5][:len(freqs)]
    exc = burst(exc_ms / 1000, rng, hp=exc_hp)
    dur = dur if dur is not None else float(np.max(t60s)) * 0.9 + 0.01
    tw = [v * (1 + rng.uniform(0.003, 0.009) * rng.choice([-1, 1])) for v in f]
    y = fx.modes(exc, SR, f + tw, list(t60s) + [t * 0.85 for t in t60s], list(gains) + [g * 0.6 for g in gains], dur=dur)
    y = fx.fade_out(y, SR, min(10.0, dur * 300))
    return _peak1(y)


def body(f, rng, t60=0.05, dur=None, drop=0.25):
    """The low-mid weight under a contact (100-300 Hz): a damped knock whose pitch falls a little."""
    dur = dur or t60 * 1.2
    n = int(dur * SR)
    t = np.arange(n) / SR
    fr = f * (1 + drop * np.exp(-t / 0.01))
    y = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-6.9 * t / t60)
    y += 0.3 * fx.lowpass(rng.standard_normal(n), SR, f * 3, 2) * np.exp(-6.9 * t / (t60 * 0.4))
    y *= np.clip(t / 0.0008, 0, 1)
    return _peak1(fx.fade_out(y, SR, 4))


def clack(f, rng, t60=0.03, dur=0.08, hp=90.0):
    """A low-mid knock (a polymer body, a pad, a frame): a few damped modes around f."""
    exc = burst(0.002, rng, hp=200.0)
    y = fx.modes(exc, SR, [f, f * 1.58, f * 2.31, f * 3.4], [t60, t60 * 0.8, t60 * 0.6, t60 * 0.4],
                 [1.0, 0.7, 0.45, 0.3], dur=dur)
    y = fx.highpass(y, SR, hp, 2)
    return _peak1(fx.fade_out(y, SR, 5))


def scrape(dur, lo, hi, rng, rate=220.0, rough=0.6, rise=0.5, fall=0.2, ribs=None):
    """Metal or polymer sliding: band-passed noise broken into stick-slip grains; it swells over
    `rise` (fraction of dur) and falls over `fall`. ribs: a period (s) of regular ticks (a carrier's
    rails, a ribbed part dragging past an edge)."""
    n = int(dur * SR)
    x = fx.bandpass(rng.standard_normal(n), SR, lo, hi, 2)
    g = np.zeros(n)
    for i in rng.integers(0, n, max(1, int(rate * dur))):
        w = int(SR * rng.uniform(0.0008, 0.004))
        m = min(w, n - i)
        g[i:i + m] += rng.uniform(0.3, 1.0) * np.hanning(m * 2)[:m][::-1]
    if ribs:
        for t in np.arange(rng.uniform(0, ribs), dur, ribs):
            i = int(t * SR)
            w = int(0.0025 * SR)
            m = min(w, n - i)
            g[i:i + m] += 1.6 * np.exp(-np.arange(m) / (w / 4))
    gl = fx.lowpass(g, SR, 400, 1)
    env = (1 - rough) + rough * gl / (np.max(gl) + 1e-9)
    shape = np.ones(n)
    a, b = int(rise * n), int(fall * n)
    if a:
        shape[:a] = np.linspace(0.15, 1, a) ** 1.5
    if b:
        shape[n - b:] *= np.linspace(1, 0, b) ** 1.3
    return _peak1(x * env * shape)


def rustle(dur, rng, lo=500.0, hi=4500.0, rate=90.0, rise=0.15):
    """Cloth and skin: soft band-passed noise with a crackle of fibres in it."""
    n = int(dur * SR)
    x = fx.bandpass(fx.noise(dur, SR, "pink", rng), SR, lo, hi, 2)
    cr = fx.bandpass(fx.crackle(dur, SR, rate, rng, (0.3, 1.5), (-18, 0)), SR, lo * 1.5, hi, 2)
    t = np.arange(n) / SR
    a = rise * dur
    e = np.where(t < a, (t / a) ** 1.5, np.exp(-6.9 * 1.25 * (t - a) / (dur - a)))
    return _peak1((0.6 * _peak1(x) + 0.5 * _peak1(cr)) * e)


def spring(f0, dur, rng, t60=0.15, glide=-0.02, flutter=33.0, depth=0.55, bright=1.0):
    """A coil spring set ringing: stretched partials with a slight fall in pitch and a fast flutter
    (the coils knocking), plus a little noise."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    fr = f0 * (1 + glide * (1 - np.exp(-t / 0.05)))
    y = np.zeros(n)
    for k, (m, a) in enumerate([(1.0, 1.0), (2.76, 0.55 * bright), (5.4, 0.3 * bright), (8.9, 0.15 * bright)]):
        y += a * np.sin(2 * np.pi * np.cumsum(fr * m) / SR + rng.uniform(0, 6.28)) * np.exp(-6.9 * t / (t60 / (1 + 0.4 * k)))
    fl = 1 - depth * (0.5 + 0.5 * np.sin(2 * np.pi * flutter * t + rng.uniform(0, 6.28)))
    y = y * fl + 0.08 * fx.bandpass(rng.standard_normal(n), SR, f0, min(9000.0, f0 * 6), 2) * np.exp(-6.9 * t / t60)
    return _peak1(fx.fade_out(y, SR, 5))


def rattle(dur, rng, freqs, rate=80.0, t60=0.025, level_db=(-18, 0)):
    """Loose parts chattering: a stream of tiny taps through small rings, settling."""
    taps = fx.crackle(dur, SR, rate, rng, (0.2, 0.8), level_db)
    taps *= np.exp(-6.9 * np.arange(len(taps)) / len(taps))
    y = fx.modes(taps, SR, freqs, [t60] * len(freqs), [1.0, 0.7, 0.5, 0.35][:len(freqs)], dur=dur + t60)
    y = fx.highpass(y, SR, 300, 2)
    return _peak1(fx.fade_out(y, SR, 8))


def build(layers, dur=None):
    """Premix (x, at_s, gain_db) layers."""
    return fx.mix(layers, SR, dur)


def crush(y, drive_db):
    """The era's crunch on a heavy part: a little tanh saturation (oversampled), same peak."""
    return fx.saturate(y, drive_db, "tanh") if drive_db > 0 else y


def pre_event(y, hp=110.0, shelf_db=3.0, drive_db=0.0):
    """The common voicing of every event: a sub cut (<80 Hz stays under the row's cap; the TV-speaker
    rule), the hyped presence of library foley against the SPU droop, optional tanh crunch, peak -1."""
    y = fx.highpass(y, SR, hp, 2)
    y = fx.highpass(y, SR, hp * 0.7, 2)
    y = fx.highshelf(y, SR, 4500, shelf_db)
    y = crush(y, drive_db)
    return fx.normalize(y, -1.0)


def _rms(x):
    return float(np.sqrt(np.mean(np.square(x))) + 1e-12)


def densify(y, crest, hit=0.0, macro_ms=None, lift_db=6.0, post_lift_db=None, clip=False):
    """Lower crest100 with a transparent brickwall (the era's hot, compressed foley).
    hit > 0 (a timed impact): only the part from the hit is driven, its crest measured from the hit
    (measured from the file's start it would count the quiet approach and drive the hit flat), and
    the approach is scaled by what the drive did to the hit's first 10 ms (its level re the HIT stays
    as built; scaled by the peak instead, a 20 dB drive would leave it level with the hit).
    macro_ms: afterwards no stretch of the sound may stand more than lift_db higher re the loudest
    moment (RMS over macro_ms) than it was built: the drive may thicken a contact and its decay by
    up to lift_db, but cannot lift a later beat (a bounce, a tug, a second stroke) or an approach up
    to the main one, as a 40 ms release does after a hard limited hit. post_lift_db (timed impacts
    only): the cap from the hit on (None: the hit's own decay is free; only the approach is held).
    clip: drive through ps2fx's tanh soft clip into the limiter (the era's crunch) where the
    limiter alone cannot reach the crest (its release holds a short decay down with the hit)."""
    mode = "both" if clip else "limit"
    if crest is None:
        return y
    y0 = y
    if hit > 0:
        n = int((hit - 0.0002) * SR)
        post = fx.limit_to_crest(y0[n:], SR, crest, ceiling_db=-1.0, mode=mode, release_ms=40.0)
        k10 = int(0.010 * SR)
        a = _rms(post[:k10]) / _rms(y0[n:n + k10])
        k = int(0.0005 * SR)
        w = np.concatenate([np.ones(n - k), np.linspace(1, 0, k), np.zeros(len(y0) - n)])
        y = w * y0 * a + (1 - w) * np.concatenate([y0[:n] * a, post])
    else:
        y = fx.limit_to_crest(y0, SR, crest, ceiling_db=-1.0, mode=mode, release_ms=40.0)
    if macro_ms:
        e0 = fx.rms_env(y0, SR, macro_ms)
        e1 = fx.rms_env(y, SR, macro_ms)
        lift = np.full(len(y), float(lift_db))
        if hit > 0:
            lift[int((hit - 0.002) * SR):] = 120.0 if post_lift_db is None else post_lift_db
        r = 10 ** (lift / 20) * (e0 / (e0.max() + 1e-12)) / (e1 / (e1.max() + 1e-12) + 1e-9)
        r = fx.lowpass(np.minimum(r, 1.0), SR, 1000.0 / macro_ms, 1)
        y = fx.normalize(y * np.clip(r, 0.0, 1.0), -1.0)
    return y


LEAD = 0.0015        # events fired at 0: 1.5 ms of silence first, so the onset detector (brief 6.2)
#                      sees their transient rise (a sound that starts on its first sample registers none)


def finish_event(y, crest=None, hit=0.0, end_db=-75.0, macro_ms=None, lift_db=6.0, post_lift_db=None, clip=False):
    y = densify(np.concatenate([y, np.zeros(int(0.03 * SR))]), crest, hit, macro_ms, lift_db, post_lift_db, clip)
    y = fx.finish(y, SR, end_db=end_db, fade_ms=6, keep_start=True)
    return np.concatenate([np.zeros(int(LEAD * SR)), y]) if not hit else y


def refinish(z, end_db=-75.0):
    """finish() again after match_ref limited a file (its tail rose re the peak). Works around
    ps2fx.finish (toolkit bug, reported): on a file that already ends right at its decay point
    (the last sample above end_db is within the fade of the end), finish() takes its "never
    decays" branch with the level of the LAST 5 ms (e.g. -300 dB for a zero tail) and multiplies
    the last 60 ms by up to 10^((end_db - 16 - level) / 20): +200 dB, a blown-up file. Here
    finish() runs only where its normal cut applies or the sound really is still above end_db at
    its end; otherwise the end is only faded."""
    pk = np.max(np.abs(z)) + 1e-12
    e = 20 * np.log10(fx.rms_env(z, SR, 5.0) / pk + 1e-20)
    ip = int(np.argmax(e))
    above = np.where(e[ip:] > end_db)[0]
    k = int(0.006 * SR)
    if (len(above) and ip + above[-1] + 1 + k <= len(z)) or e[-1] > end_db:
        return fx.finish(z, SR, end_db=end_db, fade_ms=6, keep_start=True)
    return fx.fade_out(z, SR, 3)


def approach_margin(z, hit):
    """dB by which a timed impact's 2 ms RMS peak (hit-3 .. hit+10 ms) clears everything before
    hit-4 ms (the approach): brief B wants the approach quieter than the hit; 6 dB is the floor."""
    k = max(1, int(0.002 * SR))
    e = 10 * np.log10(np.convolve(z ** 2, np.ones(k) / k, "same") + 1e-20)
    i = int(hit * SR)
    return float(e[i - int(0.003 * SR):i + int(0.010 * SR)].max() - e[:i - int(0.004 * SR)].max())


APPROACH_DB = 6.0


def ladder(floor=8.0, top=16.0):
    """The crests fit() tries, gentlest first: no limiting, then top .. floor in 0.5 dB steps."""
    return [None] + list(np.arange(top, floor - 0.01, -0.5))


def fit(name, y, crests, hit=0.0, end_db=-75.0, macro_ms=None, lift_db=6.0, post_lift_db=None, clip=False):
    """Meet the mix rule (Mmax or E1 Lbar, on the mastered preview) AND the peak window together:
    try each crest in `crests` (None = no limiting) until the matched file's peak lands in the
    window. A sound too peaky for its reference needs density, not more gain. -> (y, report)."""
    rel = "reload/" + name
    best = None
    for c in crests:
        z = finish_event(y, c, hit, end_db, macro_ms, lift_db, post_lift_db, clip)
        with warnings.catch_warnings():
            warnings.simplefilter("ignore")
            z, rep = fx.match_ref(z, SR, rel)
        if rep.get("limited"):
            z = refinish(z, end_db)
        rep["crest_set"] = c
        rep["approach_db"] = approach_margin(z, hit) if hit > 0 else None
        app_ok = hit <= 0 or rep["approach_db"] >= APPROACH_DB
        gr = rep.get("limit_gr_db", 0.0) if rep.get("limited") else 0.0
        gr_ok = not macro_ms or gr <= 4.0           # match_ref's own limiter would flatten the beats again
        ok = abs(rep["miss_db"]) <= 0.5 and rep["peak_ok"] and app_ok and gr_ok
        score = (0 if ok else 1, abs(rep["miss_db"]) + max(0, rep["peak"] - rep.get("peak_hi", 0)) + max(0, rep.get("peak_lo", -99) - rep["peak"])
                 + (0 if app_ok else APPROACH_DB - rep["approach_db"]) + (0 if gr_ok else 0.2 * (gr - 4.0)))
        if best is None or score < best[0]:
            best = (score, z, rep)
        if ok:
            break
        if rep["peak"] < rep.get("peak_lo", -99):          # already too dense: more limiting only makes it worse
            break
    return best[1], best[2]


def write_event(name, y, rep):
    fx.write(os.path.join(fx.AUDIO, "reload", name + ".ogg"), y, SR)
    print("wrote audio/reload/%s.ogg  %s %.1f (ref %.1f%s) miss %+.1f  peak %.1f [%.1f..%.1f] %s  crest set %s%s" % (
        name, "Mmax", rep["L"], rep["L_ref"], ", Lbar %.1f vs %.1f" % (rep["Lbar"], rep["Lbar_ref"]) if rep.get("e1") else "",
        rep["miss_db"], rep["peak"], rep["peak_lo"], rep["peak_hi"], "ok" if rep["level_ok"] and rep["peak_ok"] else "OUT",
        rep["crest_set"], "" if rep.get("approach_db") is None else "  approach %.1f dB under the hit" % rep["approach_db"]))


def main_for(generator, sounds, only=None):
    """Render, fit (mix rule + peak window, on the mastered preview) and write every event; dump the
    credits. sounds: name -> fn(kit, out, rng) returning (y, crests, hit) or (y, crests, hit, opts),
    opts: keyword arguments for fit() (macro_ms)."""
    kit = Kit(generator)
    reps = {}
    for name, fn in sounds.items():
        out = "audio/reload/%s.ogg" % name
        res = fn(kit, out, rng_for(name))       # always built, so the credits are complete
        if only and name not in only:
            continue
        y, crests, hit = res[:3]
        y, rep = fit(name, y, crests, hit, **(res[3] if len(res) > 3 else {}))
        write_event(name, y, rep)
        reps[name] = rep
    kit.cr.dump()
    return reps


# ============================================================ THE AK-12

RECV = [620, 1050, 1720, 2600, 3900]        # the stamped receiver (rattly, low for a rifle)
CARRIER = [480, 830, 1390, 2250, 3400]      # the bolt carrier: heavy steel
LIPS = [1350, 2300, 3500, 5200]             # the magazine's steel feed lips / insert, the paddle
POLY = 640                                  # the polymer magazine body


def pouch(kit, out, rng):
    y = build([(kit.texture(out, "crunch", 1.25, hp=500, dur=0.24, use="the webbing and flap"), 0.0, -2.0),
               (rustle(0.30, rng, 500, 4200, rate=150, rise=0.12), 0.0, -4.0),
               (kit.click(out, "legs_soft", 0.55, t60=0.05, hp=300, use="the pouch flap's tab letting go"), 0.004, -4.0),
               (kit.click(out, "belt_clack", 0.7, t60=0.05, hp=250, use="two polymer magazines knocking"), 0.055, -3.0),
               (clack(POLY * 1.1, rng, 0.035, 0.08), 0.055, -8.0),
               (ring(LIPS, 0.07, rng, 0.09), 0.057, -16.0),
               (kit.click(out, "belt_clack", 0.62, t60=0.04, hp=250, use="the magazine knocking the pouch mouth"), 0.13, -20.0),
               (clack(POLY, rng, 0.03, 0.07), 0.13, -24.0),
               (body(170, rng, 0.08), 0.055, -6.0)])
    return pre_event(y, hp=120), ladder(8.5), 0.0


def release(kit, out, rng):
    y = build([(kit.click(out, "legs_lever", 0.75, t60=0.04, hp=400, use="the paddle pushed forward"), 0.0, 0.0),
               (ring(LIPS, 0.08, rng, 0.11), 0.0005, -7.0),
               (clack(900, rng, 0.03, 0.07), 0.0, -10.0),
               (body(200, rng, 0.05), 0.0, -12.0),
               (spring(980, 0.10, rng, 0.08, flutter=55, depth=0.5), 0.003, -20.0),
               (rattle(0.07, rng, [1700, 2450, 3300], rate=110, t60=0.02), 0.006, -17.0)])
    return pre_event(y, hp=150), ladder(12.0), 0.0


def out_(kit, out, rng):
    y = build([(kit.click(out, "belt_clack", 0.75, t60=0.06, hp=250, use="the fresh magazine striking the old one"), 0.0, 0.0),
               (clack(POLY * 0.9, rng, 0.045, 0.1), 0.0, -4.0),
               (body(165, rng, 0.12), 0.0, -5.0),
               (ring(RECV, 0.12, rng, 0.16), 0.0008, -10.0),
               (scrape(0.075, 700, 3600, rng, rate=380, rough=0.8, rise=0.2, fall=0.4), 0.008, -10.0),
               (rattle(0.10, rng, [1250, 1900, 2800], rate=120, t60=0.022), 0.006, -13.0),
               (kit.click(out, "legs_tick", 0.7, t60=0.04, hp=400, use="the old magazine's lug unhooking"), 0.080, -9.0),
               (clack(POLY * 0.8, rng, 0.03, 0.06), 0.080, -14.0)])
    return pre_event(y, hp=110, drive_db=3.0), ladder(9.0), 0.0


def in_(kit, out, rng):
    H = 0.170
    y = build([(kit.click(out, "belt_click", 0.7, t60=0.03, hp=300, use="the front lug into its recess"), 0.0, -15.0),
               (clack(POLY, rng, 0.025, 0.05), 0.0, -20.0),
               (scrape(H - 0.022, 600, 3200, rng, rate=420, rough=0.5, rise=0.5, fall=0.25), 0.02, -11.0),
               (kit.click(out, "belt_clack", 0.7, t60=0.07, hp=250, use="the magazine rocked back onto the catch"), H, 0.0),
               (clack(POLY * 0.85, rng, 0.05, 0.1), H, -6.0),
               (body(160, rng, 0.08), H, -9.0),
               (kit.click(out, "legs_dbl", 0.7, t60=0.05, hp=500, use="the catch snapping over the rear lug"), H + 0.004, -3.0),
               (ring(RECV, 0.08, rng, 0.12), H + 0.001, -9.0),
               (rattle(0.07, rng, [1300, 2000, 2900], rate=100, t60=0.015), H + 0.008, -22.0),
               (clack(POLY * 0.8, rng, 0.02, 0.05), H + 0.06, -30.0),
               (ring(RECV[1:], 0.04, rng, 0.06), H + 0.06, -34.0)])
    return pre_event(y, hp=110, drive_db=3.0), ladder(9.5), H, dict(macro_ms=5.0, lift_db=1.0, post_lift_db=5.0)


def pull(kit, out, rng):
    S = 0.140
    y = build([(kit.click(out, "legs_dbl", 0.7, t60=0.03, hp=500, use="the knob taken, the bolt unlocking"), 0.0, 0.0),
               (ring(CARRIER[1:], 0.05, rng, 0.07), 0.0005, -10.0),
               (scrape(S - 0.004, 650, 4200, rng, rate=520, rough=0.85, rise=0.25, fall=0.06, ribs=0.019), 0.004, -5.0),
               (spring(330, S + 0.02, rng, 0.25, glide=0.08, flutter=26, depth=0.7), 0.006, -18.0),
               (kit.click(out, "pole", 1.1, t60=0.07, hp=300, use="the carrier on its rear stop"), S, -11.0),
               (ring(CARRIER, 0.13, rng, 0.17), S + 0.0008, -13.0),
               (body(150, rng, 0.07), S, -12.0),
               (spring(400, 0.2, rng, 0.16, glide=-0.03, flutter=30, depth=0.65, bright=1.5), S + 0.003, -17.0),
               (rattle(0.12, rng, [1100, 1650, 2500], rate=110, t60=0.025), S + 0.004, -15.0),
               (clack(900, rng, 0.03, 0.06), 0.0, -6.0),
               (body(170, rng, 0.05), 0.0, -7.0)])
    return pre_event(y, hp=120, drive_db=4.0), ladder(8.0), 0.0


def home(kit, out, rng):
    H = 0.030
    y = build([(scrape(H + 0.003, 700, 4000, rng, rate=520, rough=0.8, rise=0.7, fall=0.04), 0.001, -28.0),
               (kit.click(out, "lock_clunk", 0.8, t60=0.08, hp=250, use="the carrier slamming into battery"), H, 0.0),
               (ring(CARRIER, 0.16, rng, 0.22), H + 0.0005, -10.0),
               (body(140, rng, 0.08), H, -7.0),
               (kit.click(out, "legs_one", 0.9, t60=0.03, hp=1200, use="the carrier's steel face striking the trunnion"), H, -1.0),
               (kit.click(out, "legs_tick", 0.75, t60=0.05, hp=500, use="the bolt rotating shut"), H + 0.006, -12.0),
               (ring(RECV[1:], 0.22, rng, 0.3, tilt=1.0), H + 0.006, -16.0),
               (rattle(0.14, rng, [1150, 1700, 2600], rate=90, t60=0.025), H + 0.008, -14.0)])
    y = fx.peak(y, SR, 3000, 5.0, q=0.8)          # the steel's bite (2-6 kHz) over the clunk
    return pre_event(y, hp=110, shelf_db=8.0, drive_db=4.0), ladder(9.5), H


def soft_onset(y, sec):
    """A hand arriving, not a tool: the first `sec` s swell in (attack 5-30 ms on the hand row)."""
    n = int(sec * SR)
    y = y.copy()
    y[:n] *= np.linspace(0, 1, n) ** 1.5
    return y


def pat(kit, out, rng):
    y = build([(burst(0.02, rng, hp=250, lp=3200), 0.0, -4.0),
               (body(190, rng, 0.1), 0.002, 6.0),
               (clack(POLY * 1.0, rng, 0.04, 0.08), 0.003, -7.0),
               (rustle(0.28, rng, 450, 4200, rate=140, rise=0.22), 0.0, -4.0),
               (kit.click(out, "legs_soft", 0.5, t60=0.03, hp=300, use="the fingers on the handguard"), 0.06, -20.0)])
    y = soft_onset(fx.lowpass(y, SR, 5000, 2), 0.006)
    return pre_event(y, hp=120, shelf_db=0.0), ladder(9.5), 0.0


def land(kit, out, rng):
    lp = lambda x, f=5000: fx.lowpass(x, SR, f, 2)
    y = build([(kit.click(out, "log", 0.8, t60=0.08, hp=150, use="the ground under the magazine"), 0.0, -6.0),
               (lp(kit.click(out, "belt_clack", 0.65, t60=0.06, hp=150, use="the polymer magazine striking the ground")), 0.0, 2.0),
               (body(175, rng, 0.08), 0.0, -16.0),
               (clack(POLY * 0.95, rng, 0.05, 0.1), 0.0, -12.0),
               (lp(ring(LIPS, 0.08, rng, 0.1)), 0.001, -12.0),
               (lp(rattle(0.11, rng, [1600, 2400, 3400], rate=90, t60=0.02)), 0.008, -14.0),
               (lp(spring(1150, 0.2, rng, 0.15, flutter=40, depth=0.6, bright=1.0)), 0.004, -21.0),
               (lp(kit.click(out, "belt_clack", 0.5, t60=0.04, hp=200, use="the bounce"), 4500), 0.11, -20.0),
               (clack(POLY * 0.8, rng, 0.03, 0.06), 0.11, -21.0),
               (body(190, rng, 0.04), 0.11, -22.0),
               (clack(POLY * 0.8, rng, 0.025, 0.05), 0.18, -26.0),
               (body(200, rng, 0.03), 0.18, -26.0)], dur=0.30)
    t = np.arange(len(y)) / SR
    y = y * np.where(t < 0.2, 1.0, np.exp(-6.9 * (t - 0.2) / 0.05))       # the settle dies out, no chop
    return pre_event(lp(y, 8000), hp=110, shelf_db=0.0), ladder(9.5), 0.0, dict(macro_ms=5.0, lift_db=4.0)


def landfull(kit, out, rng):
    y = build([(kit.click(out, "log", 0.48, t60=0.07, hp=140, use="the ground under the magazine"), 0.0, 0.0),
               (kit.click(out, "belt_clack", 0.52, t60=0.05, hp=200, use="the loaded magazine striking the ground"), 0.0, -3.0),
               (body(150, rng, 0.11), 0.0, -2.0),
               (ring([v * 0.85 for v in LIPS], 0.06, rng, 0.08), 0.001, -18.0),
               (kit.texture(out, "rounds", 0.75, hp=400, lp=2500, dur=0.16, use="the cartridges shifting inside"), 0.006, -10.0),
               (rattle(0.09, rng, [2600, 3600], rate=130, t60=0.015), 0.008, -25.0),
               (clack(POLY * 0.85, rng, 0.02, 0.04), 0.09, -18.0),
               (body(150, rng, 0.04), 0.09, -16.0),
               (kit.texture(out, "rounds", 0.7, hp=400, lp=3500, dur=0.2, use="the cartridges settling"), 0.10, -20.0),
               (clack(POLY * 0.8, rng, 0.02, 0.04), 0.17, -26.0)])
    return pre_event(fx.lowpass(y, SR, 3500, 2), hp=105, shelf_db=0.0), ladder(9.0), 0.0


SOUNDS = {
    "ak_pouch": pouch, "ak_release": release, "ak_out": out_, "ak_in": in_, "ak_pull": pull,
    "ak_home": home, "ak_pat": pat, "ak_land": land, "ak_landfull": landfull,
}


def main():
    only = set(sys.argv[1:]) or None
    main_for("reload_ak", SOUNDS, only)


if __name__ == "__main__":
    main()
