#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): every audio/reload/* file now comes from ElevenLabs takes, audio/reloads_el.py
(same names, lengths and main-hit offsets). Kept for reference (its event table documents each hit's offset);
running it would overwrite its gun's files with the old library build. (Other scripts may still import its kit.)

The P-17's reload foley (scripts/reloads/pistol.gd), remade in the PS2 style (brief.md section B):
close-miked library foley, dry, clicky, "louder and crisper than life", the click on top, short
metal rings, band-limited by audio/ps2.py at the end. This file also holds the small foley kit
that audio/reload_rifle.py and audio/reload_m16.py import (KIT section below).

How the kit builds an event (v2, after the independent check of v1):
  - RECORDINGS CARRY IT. Every contact is a recorded transient cut from lib/ (CLICKS: metal_legs
    clicks and click-clusters, SpaceJoe locks, a karabiner, a seatbelt buckle, a rotary knob's
    detents, a stick on a wire fence (knocks with a metal rattle), a socket ratchet, keys jingling, a
    ratcheting cord, a struck pole and wire cage, a door-lock clunk, thuds), pitched per gun by
    resampling. Kit.click KEEPS each recording's own decay: 25 ms untouched, then an optional extra
    exponential decay takes the room and hiss away under it. Rattles, magazine knocks and the
    density of the loud events are recorded clusters and jingles, not synthesis.
  - SYNTHESIS ONLY UNDER IT: ring() modes sit 14-20 dB under the recorded click and die in 25-120 ms,
    with a 0.5-1 % pitch fall over the first 20-30 ms, a random-walk wander (+-0.2 %), a detuned twin
    on its own walk and a two-stage decay (the strike's fast drop to about -16 dB by 18 ms, then the
    ring's tail); each event of a gun shifts its mode set, so no two share a chord. spring() coils
    knock at an irregular rate (each gap +-35 %, each knock its own depth, dying faster than the ring).
    body/clack (low-mid weight), scrape (approaches), rustle (cloth) fill in.
  - DRIVE: the store's band-limit first, then a tanh soft clip in two stages (2/3 + 1/3 of the drive,
    band-limited after each), toward a crest100 but never by more than 6 dB (DRIVE_MAX); no limiter
    (match_ref is run with limit_ok=False). Measured lift of body/tail re peak: median 1-4 dB.
  - LEVEL: fx.match_ref (gain only), then _write_exact writes the Ogg, masters a copy with ps2.master
    as the integration will, judges the mix rule on it and re-scales (gain only) until the mastered
    level lands, the DECODED render peaking at or under -0.3 dBFS (brief 1.1 step 1).
  - ENDS: a natural decay to -75 dB, then 12 ms of digital silence (the master's final Vorbis encode
    smears the last block; without it short events read -45 to -58 dB in their last 10 ms).
  - VOICING: +3 dB at 900 Hz (weight in the low mids), except the loud dense references (BRIGHT: a
    +4 dB shelf at 5 kHz instead, where the K-weighted level is reachable without more drive).

The P-17 (scripts/guns/pistol.gd): the Laugo Arms Alien, a 9 mm competition pistol: a machined
steel slide over a fixed barrel, a light frame, a double-stack steel magazine with a polymer base
pad. Its voice: crisp and precise, the highest and tightest of the three guns, polymer thocks
rather than wood or alloy rings.

  event            fired at (design s)  impact in file  what it is
  pistol_release   0.11                 0.000           a sharp click: the button's lock click
                                                        (SpaceJoe lock_3_open -20 %), the catch letting
                                                        go 4 ms later (a knob detent), the magazine
                                                        ticking loose (11, 19 ms), the polymer frame.
  pistol_out       0.20 (hit 0.25)      0.050           steel on polymer (a scrape under the hit), then
                                                        the base clearing the mouth and 40 ms of the
                                                        magazine rattling free (recorded clicks, a fence
                                                        knock, a keys jingle for the follower); damped
                                                        after 40 ms so it is under -24 dB re the pouch
                                                        at the pouch's start (0.30 s).
  pistol_pouch     0.30                 0.000           webbing crunch, the retention tab (a seatbelt
                                                        tongue click), the magazine knocking the pouch's
                                                        mouth at 95 ms (two recorded knocks).
  pistol_enter     0.66                 0.000           the back edge into the well, the magazine
                                                        scraping up it with the rims ticking (a fence
                                                        knock, a ratcheting cord, a click cluster).
  pistol_seat      0.86                 0.000           a sharp click: the palm's polymer thwack, the
                                                        catch (seatbelt buckle click) 6 ms later, its
                                                        second tick and the magazine settling (19 ms).
  pistol_drop      1.005 (hit 1.05)     0.045           the slide stop (a lever click), a rising scrape,
                                                        the slam at 45 ms: a door-lock clunk +60 %, the
                                                        barrel lug's tick, the slide's ringing click,
                                                        the frame and stop rattling, the recoil spring.
                                                        The loudest sound of the reload.
  pistol_grip      1.3 / end-0.1        0.000           the palm on the stippled grip: a palm slap, a
                                                        footstep-in-snow crunch as skin, a finger tap.
  pistol_land      3D (drop + 0.42 s)   0.000           the empty magazine: the thud, the struck pole
                                                        (+50 %) as its steel body, its lips, a small metal
                                                        piece's ring, one bounce at 105 ms.
  pistol_landfull  3D                   0.000           part-loaded: the thud, a dropped-metal thump,
                                                        the steel lips and pad, the 9 mm rounds shifting
                                                        (pill bottle) for 0.2 s; no bounce, no gap.

(audio/reloads.py once wrote pistol_in and pistol_rack: no script plays them, so they are not written.)

Sync: pistol.gd fires `out` 50 ms and `drop` 45 ms before their frames (_snd's hit_at); the impacts
are built at exactly those offsets (measured on the mastered files: 49 / 44 ms).

Targets missed on purpose (brief 2.0; the measured numbers are in the reload-a report):
  band shares and centroid: ps2check's spectrum is Hanning-windowed over the whole file, so it
      weighs the middle of each sound: the recorded clicks' 2-6 kHz tails dominate there (2-6k above
      the row, 250-2k under it on the mechanism events); the loud dense references keep the bright
      voicing their level needs.
  "reverb: dry" bumps after t20: recorded clusters (a click's second tick, a bounce), not echoes.
  attack 0-4 ms on hand events (row 5-30): they start on a contact; "starts within 5 ms" is met.
  pistol_drop: ps2check files it under "floor drops" (its name; dur >= 0.2 s is met); it is the
      slide going home, built as a mechanism event.

Sources (lib/, credited per output in audio/credits/reload_pistol.json). Usage:
  python3 audio/reload_pistol.py   -> audio/reload/pistol_<event>.ogg (the events above) + credits
"""
import os
import stat
import sys
import warnings

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True       # no __pycache__ in audio/ (a Godot resource folder)
import numpy as np  # noqa: E402
import ps2fx as fx  # noqa: E402

SR = fx.SR

# ============================================================ KIT (shared by reload_rifle / reload_m16)

LEGS = "foley/metal_legs_guns_and_gizmos"
FENCE = "metal/stick_on_metal_fence_rattle_gs"
KNOB = "foley/metal_rotary_knob"
KEYS = "foley/keys_shaking_gs"
# recorded transients: key -> (lib file, approximate onset s, length kept s (source time), what it is)
CLICKS = {
    "legs_snap": (LEGS, 4.842, 0.10, "a small spring catch snapping, 2-4 kHz body"),
    "legs_tick": (LEGS, 9.404, 0.09, "a single clean mechanism tick"),
    "legs_clack": (LEGS, 34.036, 0.14, "a broad clack with a 2 kHz ring"),
    "legs_dbl": (LEGS, 41.353, 0.10, "a double click 15 ms apart"),
    "legs_lever": (LEGS, 48.431, 0.04, "a lever click"),
    "legs_one": (LEGS, 31.731, 0.09, "a clean single click"),
    "legs_soft": (LEGS, 36.944, 0.09, "a softer single click"),
    "legs_dbl2": (LEGS, 25.744, 0.10, "a double click with 2-4 kHz content"),
    "legs_k": (LEGS, 41.032, 0.09, "a single click"),
    "legs_b": (LEGS, 48.843, 0.10, "a bright single click"),
    "legs_c": (LEGS, 5.927, 0.10, "a click with a 5 kHz body"),
    "legs_d": (LEGS, 33.953, 0.08, "a broad click"),
    "legs_e": (LEGS, 36.696, 0.10, "a click with a long bright tail"),
    "legs_f": (LEGS, 9.015, 0.08, "a short bright click"),
    "legs_cl1": (LEGS, 38.862, 0.20, "a cluster of three ratchet clicks"),
    "legs_cl2": (LEGS, 45.403, 0.12, "a pair of quick clicks"),
    "legs_cl3": (LEGS, 45.514, 0.42, "a run of loose clicks"),
    "legs_cl4": (LEGS, 14.630, 0.30, "three loose clicks"),
    "jo_open": ("foley/342706_spacejoe_lock_3_open_lock_3", 0.117, 0.07, "a small lock opening: one crisp click"),
    "jo_close": ("foley/342618_spacejoe_lock_1_close_lock_3", 0.443, 0.09, "a small lock closing: a latch click"),
    "kara": ("foley/457456_rudmer_rotteveel_karabiner_click_02", 0.788, 0.08, "a karabiner gate click"),
    "kara2": ("foley/457456_rudmer_rotteveel_karabiner_click_02", 1.073, 0.08, "a karabiner gate click"),
    "belt_clack": ("foley/buckling_on_seatbelt_clattering", 3.919, 0.12, "a seatbelt buckle clacking home"),
    "belt_click": ("foley/buckling_on_seatbelt_clattering", 1.811, 0.09, "a seatbelt buckle click"),
    "belt_latch": ("foley/buckling_on_seatbelt_clattering", 0.713, 0.10, "a seatbelt latch clack"),
    "belt_tab": ("foley/buckling_on_seatbelt_clattering", 1.139, 0.08, "a seatbelt tongue click"),
    "belt_rat": ("foley/buckling_on_seatbelt_clattering", 4.206, 0.30, "the buckle clattering"),
    "lock_clunk": ("foley/tight_door_lock_gs", 0.335, 0.16, "a heavy door-lock bolt clunking home"),
    "thud": ("impacts/dull_thud", 0.0, 0.30, "a short dull thud"),
    "tack": ("foley/mechanical_tack", 0.106, 0.10, "a mechanical tack with a 4.5 kHz ring"),
    "knob_a": (KNOB, 4.421, 0.14, "a rotary knob's detent click (a rippling metal click)"),
    "knob_b": (KNOB, 6.055, 0.14, "a rotary knob's detent click"),
    "knob_c": (KNOB, 7.644, 0.14, "a rotary knob's detent click, darker"),
    "knob_d": (KNOB, 3.112, 0.12, "a rotary knob's detent click, bright"),
    "knob_lo": (KNOB, 9.279, 0.14, "a rotary knob's low knock"),
    "fence_a": (FENCE, 1.155, 0.22, "a stick striking a wire fence: two knocks and the wire's rattle"),
    "fence_b": (FENCE, 2.865, 0.26, "a stick striking a wire fence twice, a ringing rattle"),
    "fence_c": (FENCE, 9.595, 0.10, "a stick knocking a wire fence once"),
    "fence_d": (FENCE, 1.975, 0.16, "a stick knocking a wire fence"),
    "fence_e": (FENCE, 12.814, 0.14, "a stick knocking a wire fence, duller"),
    "cord": ("foley/ratched_cord_sounds", 10.212, 0.32, "a cord ratcheting through a pawl: a run of soft clicks"),
    "keys_a": (KEYS, 1.831, 0.30, "keys jingling (one shake)"),
    "keys_b": (KEYS, 2.655, 0.30, "keys jingling (one shake)"),
    "keys_c": (KEYS, 0.447, 0.20, "keys jingling"),
    "ratchet": ("foley/tools_ratchet", 0.376, 0.06, "a socket ratchet's pawl click"),
    "ratchet2": ("foley/tools_ratchet", 2.507, 0.06, "a socket ratchet's pawl click"),
    "pole": ("metal/metal_pole_hit_gs", 0.302, 0.20, "a metal pole struck once"),
    "cage": ("metal/hitting_a_wire_cage", 0.825, 0.30, "a wire cage struck: a broad metal ring"),
    "cage2": ("metal/hitting_a_wire_cage", 4.430, 0.25, "a wire cage struck, lower"),
    "piece": ("metal/ringing_light_metal_piece_on_hard_floor", 6.424, 0.30, "a small metal piece hitting a hard floor"),
    "piece2": ("metal/ringing_light_metal_piece_on_hard_floor", 5.122, 0.30, "a small metal piece bouncing on a hard floor"),
    "mdrop": ("metal/metal_drop_thump", 0.384, 0.20, "a metal object dropped: a dull thump"),
}
TEXTURES = {
    "crunch": ("foley/jump_into_snow_gs", 0.13, 0.40, "a crunchy landing in snow (webbing/cloth texture)"),
    "swish": ("foley/sword_swipe_gs", 0.035, 0.20, "a fast swish (a hand or sleeve moving)"),
    "rounds": ("foley/pill_bottle_shake_once_gs", 0.30, 0.30, "small hard objects rattling in a bottle"),
    "snow": ("foley/walking_through_snow", 1.0, 0.40, "a footstep in snow (a cloth/skin crunch)"),
}


def rng_for(name, seed=0):
    """A generator seeded by the event's name: a re-run gives the same file, events differ."""
    return np.random.default_rng(seed * 1000003 + sum((i + 1) * ord(c) for i, c in enumerate(name)))


def _peak1(x):
    return x / (np.max(np.abs(x)) + 1e-12)


def _pct(p):
    return "" if abs(p - 1.0) < 1e-9 else ", pitched %+d %%" % round(100 * (p - 1))


class Kit:
    """Loads and credits lib material for one generator; builds the layers of each event."""

    def __init__(self, generator):
        self.cr = fx.Credits(generator)

    def _src(self, name, start, end, out, use):
        x, sr, _e = self.cr.load(name, output=out, use=use, start=start, end=end, sr=SR, quiet=True)
        return x

    def click(self, out, key, pitch=1.0, t60=None, hp=180.0, hold=0.025, lp=None, length=None, use=""):
        """A recorded transient from CLICKS, cut from its onset and pitched by resampling (the era's
        sampler). The recording's own decay is kept: for `hold` s untouched, then (t60 given) an
        extra exponential decay takes the room and hiss away under it; the last quarter fades to
        -80 dB. Onset at sample 0, peak 1."""
        name, t0, length0, what = CLICKS[key]
        length = length or length0
        a = max(0.0, t0 - 0.02)
        x = self._src(name, a, t0 + length + 0.03, out, "%s%s (cut at %.3f s)" % (use or what, _pct(pitch), t0))
        x = fx.highpass(x, SR, hp, 2)
        if lp:
            x = fx.lowpass(x, SR, lp, 2)
        i0 = int(0.02 * SR) - int(0.012 * SR)
        w = np.abs(x[i0:i0 + int(0.03 * SR)])
        on = i0 + int(np.argmax(w > 0.3 * w.max()))
        while on > i0 and np.abs(x[on - 1]) > 0.02 * w.max():
            on -= 1
        on = max(0, on - int(0.0003 * SR))
        y = x[on:on + int(length * SR)].copy()
        k = int(0.0003 * SR)
        y[:k] *= np.linspace(0, 1, k)
        t = np.arange(len(y)) / SR
        if t60 is not None:
            y *= np.where(t < hold, 1.0, np.exp(-6.9078 * (t - hold) / t60))
        q = int(0.25 * len(y))
        y[-q:] *= np.linspace(1, 0, q) ** 2.5            # to about -80 dB: a natural end, not a chop
        if pitch != 1.0:
            y = fx.pitch(y, pitch)
        return _peak1(y)

    def texture(self, out, key, pitch=1.0, hp=250.0, lp=None, dur=None, use=""):
        """A stretch of a recorded texture (cloth crunch, a swish, rattling rounds)."""
        name, t0, length, what = TEXTURES[key]
        x = self._src(name, t0, t0 + length, out, "%s%s (%.2f-%.2f s)" % (use or what, _pct(pitch), t0, t0 + length))
        x = fx.highpass(x, SR, hp, 2)
        if lp:
            x = fx.lowpass(x, SR, lp, 2)
        if pitch != 1.0:
            x = fx.pitch(x, pitch)
        if dur is not None:
            x = fx.pad(x, int(dur * SR))[:int(dur * SR)]
        t = np.arange(len(x)) / len(x)
        x = x * np.where(t < 0.4, 1.0, np.exp(-9.2 * (t - 0.4) / 0.6))        # a decay to -80 dB, not a chop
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


def _walk(n, rng, fc=25.0):
    """A slow random walk, -1..1 (the wander of a real part's partials)."""
    w = fx.lowpass(np.cumsum(rng.standard_normal(n)), SR, fc, 1)
    w = w - np.linspace(w[0], w[-1], n) * 0.5
    return w / (np.max(np.abs(w)) + 1e-12)


def ring(freqs, t60, rng, dur=None, gains=None, tilt=0.85, shift=1.0, detune=0.01, drift=0.008,
         jitter=0.002, knee=0.018, knee_db=-16.0, exc_hp=500.0):
    """A struck part, meant to sit UNDER a recorded click: inharmonic modes whose pitch falls by
    `drift` over the first 20-30 ms (the strike's tension relaxing) and wanders by a random walk
    (+-jitter), each with a detuned twin on its own walk, and a two-stage decay: the strike's fast
    drop (to about knee_db by `knee` s), then the ring's slower tail (t60: the lowest mode, each
    higher one `tilt` times as long, or a list). shift: the whole set's pitch (events of one gun
    use different shifts so they never share a chord)."""
    t60s = mt(t60, len(freqs), tilt) if np.isscalar(t60) else list(t60)
    gains = gains if gains is not None else [1.0, 0.9, 0.8, 0.7, 0.6, 0.5][:len(freqs)]
    dur = dur if dur is not None else float(np.max(t60s)) * 0.9 + 0.01
    n = int(dur * SR)
    t = np.arange(n) / SR
    b = 10 ** (knee_db / 20)
    y = np.zeros(n)
    for f, T, g in zip(freqs, t60s, gains):
        for tw, gg in ((0.0, 1.0), (rng.uniform(0.003, 0.009) * rng.choice([-1, 1]), 0.5)):
            f0 = f * shift * (1 + rng.uniform(-detune, detune)) * (1 + tw)
            if f0 >= 0.45 * SR:
                continue
            fr = f0 * (1 + drift * rng.uniform(0.6, 1.2) * np.exp(-t / 0.011)) * (1 + jitter * _walk(n, rng))
            ph = 2 * np.pi * np.cumsum(fr) / SR
            e = (1 - b) * np.exp(-6.9078 * t / (knee * 1.5)) + b * np.exp(-6.9078 * t / (T * rng.uniform(0.85, 1.15)))
            y += g * gg * np.sin(ph) * e
    y += 0.25 * fx.pad(burst(0.0012, rng, hp=exc_hp), n)[:n]
    y *= np.clip(t / 0.0002, 0, 1)
    y = fx.fade_out(y, SR, min(10.0, dur * 300))
    return _peak1(y)


def body(f, rng, t60=0.05, dur=None, drop=0.25):
    """The low-mid weight under a contact (100-300 Hz): a damped knock whose pitch falls a little."""
    dur = dur or t60 * 1.2
    n = int(dur * SR)
    t = np.arange(n) / SR
    fr = f * (1 + drop * np.exp(-t / 0.01)) * (1 + 0.01 * _walk(n, rng, 40))
    y = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-6.9 * t / t60)
    y += 0.3 * fx.lowpass(rng.standard_normal(n), SR, f * 3, 2) * np.exp(-6.9 * t / (t60 * 0.4))
    y *= np.clip(t / 0.0008, 0, 1)
    return _peak1(fx.fade_out(y, SR, 4))


def clack(f, rng, t60=0.03, dur=0.08, hp=90.0):
    """A low-mid knock (a body, a pad, the frame): a few damped modes around f."""
    exc = burst(0.002, rng, hp=200.0)
    fs = [f * m * rng.uniform(0.97, 1.03) for m in (1.0, 1.58, 2.31, 3.4)]
    y = fx.modes(exc, SR, fs, [t60, t60 * 0.8, t60 * 0.6, t60 * 0.4], [1.0, 0.7, 0.45, 0.3], dur=dur)
    y = fx.highpass(y, SR, hp, 2)
    return _peak1(fx.fade_out(y, SR, 5))


def scrape(dur, lo, hi, rng, rate=220.0, rough=0.6, rise=0.5, fall=0.2, ribs=None):
    """Metal or polymer sliding: band-passed noise broken into stick-slip grains; it swells over
    `rise` (fraction of dur) and falls over `fall`. ribs: a period (s) of irregular ticks (a ribbed
    magazine dragging past an edge)."""
    n = int(dur * SR)
    x = rng.standard_normal(n)
    x = fx.bandpass(x, SR, lo, hi, 2)
    g = np.zeros(n)
    k = max(1, int(rate * dur))
    for i in rng.integers(0, n, k):
        w = int(SR * rng.uniform(0.0008, 0.004))
        g[i:i + w] += rng.uniform(0.3, 1.0) * np.hanning(min(w, n - i) * 2)[:min(w, n - i)][::-1]
    if ribs:
        tt = rng.uniform(0, ribs)
        while tt < dur:
            i = int(tt * SR)
            w = int(0.0025 * SR)
            g[i:i + w] += rng.uniform(0.9, 1.8) * np.exp(-np.arange(min(w, n - i)) / (w / 4))
            tt += ribs * rng.uniform(0.75, 1.25)
    env = (1 - rough) + rough * fx.lowpass(g, SR, 400, 1) / (np.max(fx.lowpass(g, SR, 400, 1)) + 1e-9)
    shape = np.ones(n)
    a, b = int(rise * n), int(fall * n)
    if a:
        shape[:a] = np.linspace(0.15, 1, a) ** 1.5
    if b:
        shape[n - b:] *= np.exp(-6.9078 * np.linspace(0, 1, b))         # an exponential fall to -60 dB
    y = fx.fade_out(x * env * shape, SR, 3)
    return _peak1(y)


def rustle(dur, rng, lo=500.0, hi=4500.0, rate=90.0, rise=0.15):
    """Cloth and skin: soft band-passed noise with a crackle of fibres in it, its level wandering."""
    n = int(dur * SR)
    x = fx.bandpass(fx.noise(dur, SR, "pink", rng), SR, lo, hi, 2)
    cr = fx.bandpass(fx.crackle(dur, SR, rate, rng, (0.3, 1.5), (-18, 0)), SR, lo * 1.5, hi, 2)
    t = np.arange(n) / SR
    a = rise * dur
    e = np.where(t < a, (t / a) ** 1.5, np.exp(-6.9 * 1.25 * (t - a) / (dur - a)))     # -75 dB at the end
    e *= 10 ** (3 * _walk(n, rng, 30) / 20)                                               # +-3 dB of wander
    y = (0.6 * _peak1(x) + 0.5 * _peak1(cr)) * e
    return _peak1(y)


def spring(f0, dur, rng, t60=0.15, glide=-0.02, flutter=33.0, depth=0.55, bright=1.0):
    """A coil spring set ringing: a few stretched partials that glide down a little and wander,
    knocked by its coils at an irregular rate (each gap +-35 %, each knock its own depth, the
    knocking dying away faster than the ring), plus a little noise."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    fr = f0 * (1 + glide * (1 - np.exp(-t / 0.05))) * (1 + 0.003 * _walk(n, rng))
    y = np.zeros(n)
    for k, (m, a) in enumerate([(1.0, 1.0), (2.76, 0.55 * bright), (5.4, 0.3 * bright), (8.9, 0.15 * bright)]):
        ph = 2 * np.pi * np.cumsum(fr * m * rng.uniform(0.995, 1.005)) / SR + rng.uniform(0, 6.28)
        y += a * np.sin(ph) * np.exp(-6.9 * t / (t60 / (1 + 0.4 * k)))
    dip = np.zeros(n)
    tk = rng.uniform(0, 1.0 / flutter)
    while tk < dur:
        gap = rng.uniform(0.65, 1.35) / flutter
        w = int(gap * SR * rng.uniform(0.4, 0.7))
        i = int(tk * SR)
        m = min(w, n - i)
        if m > 2:
            dip[i:i + m] = np.maximum(dip[i:i + m], rng.uniform(0.4, 1.0) * np.hanning(w)[:m]
                                      * np.exp(-tk / (0.35 * t60)))
        tk += gap
    y = y * (1 - depth * dip) + 0.08 * fx.bandpass(rng.standard_normal(n), SR, f0, min(9000.0, f0 * 6), 2) * np.exp(-6.9 * t / t60)
    return _peak1(fx.fade_out(y, SR, 5))


def rattle(dur, rng, freqs, rate=80.0, t60=0.025, level_db=(-18, 0)):
    """Loose parts: a stream of tiny taps through small rings (each run slightly retuned)."""
    taps = fx.crackle(dur, SR, rate, rng, (0.2, 0.8), level_db)
    taps *= np.exp(-6.9 * np.arange(len(taps)) / len(taps))           # the parts settle
    fs = [f * rng.uniform(0.96, 1.04) for f in freqs]
    y = fx.modes(taps, SR, fs, [t60 * rng.uniform(0.7, 1.3) for _ in fs], [1.0, 0.7, 0.5, 0.35][:len(fs)], dur=dur + t60)
    y = fx.highpass(y, SR, 300, 2)
    return _peak1(fx.fade_out(y, SR, 8))


def build(layers, dur=None):
    """Premix (x, at_s, gain_db) layers."""
    return fx.mix(layers, SR, dur)


STORE = 22050        # reload/* storage rate (brief 1.1)
DRIVE_MAX = 6.0      # dB: the most any event is driven into the clip and limiter


def _crest100(y):
    p, psr = fx.preview(y, SR, store=STORE, exact=False)
    return fx.measure(p, psr)["crest100"]


def _drive(y, crest, drive):
    """Toward crest100 `crest` (on the mastered preview) by at most `drive` dB of tanh soft clip, in
    two stages of 2/3 and 1/3 of the drive, the store's band-limit after each (a clipped peak's
    harmonics above 9.9 kHz would otherwise be removed by the master and the peak rebuild).
    Returns y at peak -1 dBFS."""
    y = fx.normalize(y, -1.0)
    if _crest100(y) <= crest:
        return y

    def stage(d):
        z = fx.era(fx.softclip(fx.gain(y, d * 2 / 3), -1.0), SR, STORE)
        z = fx.era(fx.softclip(fx.gain(fx.normalize(z, -1.0), d / 3), -1.0), SR, STORE)
        return fx.normalize(z, -1.0)
    lo, hi, best = 0.0, drive, None
    for _ in range(7):
        mid = (lo + hi) / 2
        z = stage(mid)
        if _crest100(z) <= crest:
            best, hi = z, mid
        else:
            lo = mid
    return best if best is not None else stage(drive)


BRIGHT = {"mids": 0.0, "top": 4.0}     # the voicing of the loud, dense references (see finish_event)


def finish_event(y, crest=None, lead=0.0, hit=0.0, hp=90.0, end_db=-75.0, drive=DRIVE_MAX, mids=3.0, top=0.0):
    """The common end of every event: a sub cut (the TV-speaker rule: <80 Hz stays small), the hyped
    top of library foley, the store's ceiling, then (crest given) a tanh soft clip driven toward a
    crest100 but never by more than `drive` dB (the era's hot, slightly crunched foley; the density
    of the loud events comes from their recorded layers, not from the clip), peak -1, and a
    natural trimmed end (the head is never trimmed: the impact offsets are built in)."""
    y = fx.highpass(y, SR, hp, 2)
    # the voicing: weight in the low mids (the TV-speaker rule: identity at 1-4 kHz, body at 250 Hz-
    # 2 kHz), the recorded clicks' bright tops left as they are (the store's droop softens them).
    # The loud dense references (BRIGHT) keep the hyped top instead: their level is only reachable
    # with the energy where the loudness weighting counts it (K-weighting: +4 dB above 2 kHz)
    if mids:
        y = fx.peak(y, SR, 900, mids, q=0.6)
    if top:
        y = fx.highshelf(y, SR, 5000, top)
    # the store's ceiling first (ps2.py's own band-limit, baked here too): the clip and limiter then
    # shape the peaks the game plays, not peaks made of content above 9.9 kHz that mastering removes
    y = fx.era(y, SR, STORE)
    y = fx.normalize(y, -1.0)
    if crest is not None and drive > 0:
        y0 = y
        y = _drive(y, crest, drive)
        if hit > 0:
            # the approach before a timed impact keeps its level under the hit (the drive would
            # lift it into a second onset and move the hit off its beat)
            n = int((hit - 0.0002) * SR)
            g = np.max(np.abs(y[n:])) / (np.max(np.abs(y0[n:])) + 1e-12)
            k = int(0.0005 * SR)
            w = np.concatenate([np.ones(n - k), np.linspace(1, 0, k), np.zeros(len(y) - n)])
            y = w * y0 * g + (1 - w) * y
    y = fx.finish(y, SR, end_db=end_db, fade_ms=6, keep_start=True)
    # a layer that ends on its own (a cut click, a damped rattle) can leave the end above -60 dB re
    # peak once mastering's filters and VAG have smeared it: the last 20 ms must sit under -66 dB on
    # the render, else the end gets a short natural decay of its own (30 ms, to -50 dB), not a chop
    k = int(0.02 * SR)
    if 20 * np.log10(np.sqrt(np.mean(y[-k:] ** 2)) / (np.max(np.abs(y)) + 1e-12) + 1e-12) > -66.0:
        m = int(0.03 * SR)
        y = y.copy()
        y[-m:] *= np.exp(-np.arange(m) / m * 50.0 / 8.686)
    # 12 ms of digital silence after the natural end: the master's final 32 kHz Vorbis encode smears
    # the last block, which put the decoded last 10 ms at -45 to -58 dB re peak on short events whose
    # decay ends within 60 ms of their body; with the pad it reads -67 to -80 (trailing silence stays
    # under the 20 ms rule). Events fired at 0 get 1.5 ms of silence first, so the onset detector
    # (brief 6.2) sees their transient start (a sound that starts on its first sample registers no rise)
    y = np.concatenate([y, np.zeros(int(TAIL_PAD * SR))])
    return np.concatenate([np.zeros(int(lead * SR)), y]) if lead else y


LEAD = 0.0015
TAIL_PAD = 0.012
HIT = {}      # filled by each generator: event -> the script's hit_at (s); the rest are fired at 0
PEAK_MAX = -0.3     # dBFS: the brief's generator ceiling (1.1 step 1), on the DECODED Ogg


def _write_exact(path, y, rel):
    """Write the Ogg the game will master, then fix its level on the real thing: decode it, master a
    copy with ps2.master exactly as the integration will, judge the mix rule on that, and re-scale
    (gain only) until the mastered level is within 0.15 dB of the target or the DECODED render's
    peak reaches PEAK_MAX (the brief's generator ceiling; Vorbis overshoot on a dense file can sit
    0.3-0.5 dB over the array's peak, which match_ref's preview does not always see). The file is
    left readable by everyone (0644). Returns (decoded peak dBFS, the mastered verdict)."""
    import tempfile
    import ps2
    best = None
    for _ in range(4):
        fx.write(path, y, SR)
        d, _sr = fx.read(path)
        pk = fx.peak_db(d)
        tmp = tempfile.mkdtemp()
        try:
            m = os.path.join(tmp, "m.ogg")
            ps2.master(path, rel=rel + ".ogg", out=m)
            x32, r32 = fx.read(m)
        finally:
            for f in os.listdir(tmp):
                os.remove(os.path.join(tmp, f))
            os.rmdir(tmp)
        rep = fx.judge_level(x32, rel, r32)
        if pk <= PEAK_MAX + 1e-6 and (best is None or abs(rep["miss_db"]) < abs(best[1]["miss_db"])):
            best = (y, rep, pk)
        step = min(-rep["miss_db"], PEAK_MAX - pk)
        if abs(step) < 0.15 and pk <= PEAK_MAX + 1e-6:
            break
        y = fx.gain(y, step if pk <= PEAK_MAX else min(step, PEAK_MAX - 0.05 - pk))
    if best is not None and best[0] is not y:
        y, rep, pk = best
        fx.write(path, y, SR)
    os.chmod(path, stat.S_IRUSR | stat.S_IWUSR | stat.S_IRGRP | stat.S_IROTH)
    return pk, rep


def main_for(generator, sounds, only=None):
    """Render, level-match (mix rule, on the mastered preview) and write every event; dump credits.
    Returns the match reports."""
    kit = Kit(generator)
    reps = {}
    for name, fn in sounds.items():
        if only and name not in only:
            continue
        out = "audio/reload/%s.ogg" % name
        r = fn(kit, out, rng_for(name))
        y, crest = r[0], r[1]
        opts = r[2] if len(r) > 2 else {}
        y = finish_event(y, crest, lead=0.0 if HIT.get(name) else LEAD, hit=HIT.get(name, 0.0), **opts)
        rel = "reload/" + name
        # the level: gain only (no limiter: the density is in the sound, not added by match_ref)
        with warnings.catch_warnings():         # (match_ref and write warn on the loop's trial steps)
            warnings.simplefilter("ignore")
            y, rep = fx.match_ref(y, SR, rel, ceiling_db=-0.6, limit_ok=False)
            pk, rep = _write_exact(os.path.join(fx.AUDIO, "reload", name + ".ogg"), y, rel)
        reps[name] = rep
        print("wrote audio/reload/%s.ogg  mastered L %.1f (ref %.1f%s) miss %+.1f  peak %.1f %s  render's decoded peak %.2f" % (
            name, rep["L"], rep["L_ref"], ", Lbar %.1f vs %.1f" % (rep["Lbar"], rep["Lbar_ref"]) if rep.get("e1") else "",
            rep["miss_db"], rep["peak"], "ok" if rep["peak_ok"] else "PEAK OUT [%.1f..%.1f]" % (rep["peak_lo"], rep["peak_hi"]), pk))
    if not only:
        kit.cr.dump()
    return reps


# ============================================================ THE P-17

# the voice: a machined steel slide, a light frame, a steel magazine with a polymer pad (mode sets:
# Hz; rings sit 12-20 dB under the recorded clicks and die in 30-80 ms: the click is on top)
SLIDE = [880, 1520, 2650, 4100, 5600]     # the slide's ring
CATCH = [1250, 2050, 3300, 5150]          # small steel parts (the catch, the release, the stop)
MAG = [780, 1350, 1950, 3100, 4450]       # the 17-round steel magazine
POLY = 820                                 # polymer (the frame, the base pad, the pouch)
HIT.update({"pistol_out": 0.05, "pistol_drop": 0.045})


def release(kit, out, rng):
    # a sharp click: the button's lock click, the catch freeing 4 ms later and the magazine's spring
    # ticking it loose at 11 ms, all recorded; the polymer frame under them
    y = build([(kit.click(out, "jo_open", 0.8, t60=0.04, hp=600, lp=7000, use="the release button's click"), 0.0, 0.0),
               (kit.click(out, "knob_d", 1.0, t60=0.03, hp=800, lp=7000, use="the catch letting the magazine go"), 0.004, -3.0),
               (kit.click(out, "legs_f", 0.6, t60=0.03, hp=800, lp=6000, use="the magazine ticking loose"), 0.011, -5.0),
               (kit.click(out, "legs_soft", 0.9, t60=0.025, hp=600, use="the magazine ticking loose"), 0.019, -9.0),
               (ring(CATCH, 0.06, rng, 0.08, tilt=1.0, shift=1.12), 0.0005, -20.0),
               (clack(POLY * 1.2, rng, 0.025, 0.06), 0.0, -6.0),
               (body(230, rng, 0.04), 0.0, -6.0)])
    return y, 14.5


def out_(kit, out, rng):
    # the magazine falling free: steel on polymer (the approach, under the hit), then its base clearing
    # the mouth and the whole magazine rattling out of the well for 40 ms: recorded clicks and knocks
    H = 0.050
    y = build([(scrape(H + 0.004, 1500, 6000, rng, rate=300, rough=0.4, rise=0.85, fall=0.05), 0.0, -16.0),
               (kit.click(out, "legs_tick", 0.9, t60=0.05, hp=700, lp=7000, use="the magazine's base clearing the mouth"), H, 0.0),
               (kit.click(out, "fence_c", 1.4, t60=0.04, hp=500, use="the magazine's steel body knocking the well"), H + 0.001, -2.0),
               (kit.click(out, "knob_a", 0.9, t60=0.03, hp=600, use="the magazine's steel body"), H + 0.003, -3.0),
               (kit.click(out, "legs_cl2", 0.7, t60=0.04, hp=700, lp=6500, use="the magazine's lips rattling clear"), H + 0.007, -2.0),
               (kit.click(out, "legs_f", 0.7, t60=0.03, hp=700, lp=6500, use="the magazine rattling in the well"), H + 0.015, -3.0),
               (kit.click(out, "knob_d", 0.85, t60=0.03, hp=700, use="the magazine rattling in the well"), H + 0.022, -4.0),
               (kit.click(out, "legs_k", 0.75, t60=0.03, hp=700, lp=6500, use="the magazine rattling in the well"), H + 0.029, -6.0),
               (kit.click(out, "legs_soft", 0.8, t60=0.025, hp=700, use="the magazine's last tick"), H + 0.037, -9.0),
               (kit.click(out, "keys_c", 0.5, t60=0.04, hp=900, lp=6000, use="the follower spring jingling"), H + 0.004, -8.0),
               (ring(MAG, 0.05, rng, 0.07, shift=0.95), H + 0.0005, -18.0),
               (clack(POLY, rng, 0.025, 0.05), H, -8.0),
               (body(210, rng, 0.04), H, -4.0),
               (spring(1400, 0.08, rng, 0.06, flutter=45, depth=0.5, bright=2.0), H + 0.004, -18.0)])
    # clear of the well it falls free: the rattle stops before the pouch (0.30 s, 50 ms after the hit)
    t = np.arange(len(y)) / SR
    y = y * np.where(t < H + 0.04, 1.0, np.exp(-6.9078 * (t - H - 0.04) / 0.08))
    return y, 9.0


def pouch(kit, out, rng):
    y = build([(kit.texture(out, "crunch", 1.35, hp=600, dur=0.2), 0.0, -2.0),
               (rustle(0.22, rng, 500, 4000, rate=140, rise=0.2), 0.0, -7.0),
               (kit.click(out, "belt_tab", 0.6, t60=0.04, hp=300, use="the pouch's retention letting go"), 0.012, -1.0),
               (body(190, rng, 0.1), 0.012, -2.0),
               (scrape(0.08, 900, 4500, rng, rate=250, rough=0.6, rise=0.3, fall=0.4), 0.02, -7.0),
               (kit.click(out, "knob_c", 0.85, t60=0.05, hp=300, use="the magazine knocking the pouch's mouth"), 0.095, 0.0),
               (kit.click(out, "legs_d", 0.6, t60=0.04, hp=500, use="the magazine knocking the pouch's mouth"), 0.097, -4.0),
               (ring(MAG, 0.05, rng, 0.07, shift=1.04), 0.0955, -18.0),
               (clack(POLY * 0.9, rng, 0.03, 0.06), 0.095, -6.0)])
    return y, 9.0


def enter(kit, out, rng):
    y = build([(kit.click(out, "legs_one", 0.55, t60=0.05, hp=300, use="the magazine's back edge into the well"), 0.0, -2.0),
               (kit.click(out, "fence_e", 1.6, t60=0.1, hp=700, use="the steel magazine scraping up the polymer well"), 0.004, -2.0),
               (scrape(0.17, 700, 3000, rng, rate=380, rough=0.6, rise=0.1, fall=0.6, ribs=0.011), 0.002, -9.0),
               (kit.click(out, "cord", 1.25, t60=0.12, hp=500, lp=6500, use="the cartridge rims ticking up the well's walls"), 0.008, -3.0),
               (kit.click(out, "legs_cl1", 0.75, t60=0.07, hp=600, use="the cartridge rims ticking the well's walls"), 0.012, -6.0),
               (clack(POLY * 1.1, rng, 0.04, 0.07), 0.006, -7.0),
               (body(200, rng, 0.08), 0.006, -3.0),
               (ring(MAG, 0.05, rng, 0.07, shift=0.9), 0.01, -18.0)])
    return y, 9.0


def seat(kit, out, rng):
    # a sharp click: the palm's polymer thwack, the catch snapping into its notch 6 ms later, its
    # second tick and the magazine settling on it, recorded
    y = build([(clack(POLY * 0.75, rng, 0.03, 0.06), 0.0, -6.0),
               (body(170, rng, 0.05), 0.0, -6.0),
               (burst(0.006, rng, hp=300, lp=3000), 0.0, -8.0),
               (kit.click(out, "belt_click", 0.95, t60=0.04, hp=700, lp=7000, use="the catch snapping into the notch"), 0.006, 0.0),
               (kit.click(out, "knob_b", 1.1, t60=0.03, hp=900, lp=7000, use="the catch's second tick"), 0.0095, -5.0),
               (kit.click(out, "legs_soft", 0.8, t60=0.03, hp=500, use="the magazine settling on the catch"), 0.019, -10.0),
               (ring(CATCH, 0.06, rng, 0.08, tilt=1.0, shift=0.86), 0.0065, -20.0)])
    return y, 14.5


def drop(kit, out, rng):
    H = 0.045
    y = build([(kit.click(out, "legs_lever", 0.8, t60=0.03, hp=500, use="the slide stop pushed down"), 0.0, -14.0),
               (scrape(H - 0.006, 2200, 7000, rng, rate=400, rough=0.5, rise=0.9, fall=0.02), 0.007, -19.0),
               (kit.click(out, "lock_clunk", 1.6, t60=0.1, hp=800, use="the slide slamming home"), H, -2.0),
               (kit.click(out, "legs_tick", 1.0, t60=0.06, hp=1200, use="the barrel lug locking"), H + 0.004, 0.0),
               (kit.click(out, "legs_e", 0.75, t60=0.2, hp=1200, lp=7000, length=0.1, use="the slide's steel ringing"), H + 0.001, -5.0),
               (kit.click(out, "legs_cl2", 0.8, t60=0.1, hp=800, lp=7000, use="the frame and the stop rattling"), H + 0.012, -6.0),
               (kit.click(out, "knob_a", 1.2, t60=0.06, hp=800, lp=7000, use="the slide stop springing back up"), H + 0.007, -6.0),
               (ring(SLIDE[1:], 0.08, rng, 0.11, tilt=1.05), H + 0.0005, -16.0),
               (clack(560, rng, 0.03, 0.06), H, -9.0),
               (body(190, rng, 0.07), H, -4.0),
               (spring(950, 0.25, rng, 0.19, flutter=40, depth=0.5, bright=2.0), H + 0.002, -13.0)])
    return y, 11.0


def grip(kit, out, rng):
    y = build([(burst(0.02, rng, hp=250, lp=3500), 0.0, -4.0),
               (kit.texture(out, "snow", 1.6, hp=600, dur=0.16, use="the palm on the stippled grip"), 0.002, -3.0),
               (body(180, rng, 0.08), 0.004, -1.0),
               (clack(POLY * 0.6, rng, 0.03, 0.06), 0.006, -6.0),
               (rustle(0.18, rng, 500, 3500, rate=140, rise=0.12), 0.0, -4.0),
               (kit.click(out, "legs_soft", 0.5, t60=0.03, hp=300, use="a finger tapping the frame"), 0.07, -16.0)])
    return y, 10.0


def land(kit, out, rng):
    # the empty steel magazine: the thud, its body and lips, its bright ring (a small metal piece on
    # a hard floor), one bounce at 105 ms with its tinkle
    y = build([(kit.click(out, "thud", 1.25, t60=0.06, hp=120, use="the ground under the magazine"), 0.0, 0.0),
               (body(190, rng, 0.08), 0.0, 1.0),
               (kit.click(out, "pole", 1.5, t60=0.1, hp=300, use="the magazine's steel body striking"), 0.0005, -1.0),
               (kit.click(out, "legs_snap", 0.75, t60=0.06, hp=600, lp=6000, use="the magazine's lips striking"), 0.001, -5.0),
               (kit.click(out, "piece", 0.42, t60=0.2, hp=800, use="the magazine's bright ring"), 0.002, -13.0),
               (clack(POLY * 0.85, rng, 0.03, 0.06), 0.0, -8.0),
               (spring(1400, 0.14, rng, 0.09, flutter=40, depth=0.5, bright=2.0), 0.004, -18.0),
               (kit.click(out, "legs_f", 0.5, t60=0.04, hp=800, lp=5000, use="the bounce"), 0.105, -12.0),
               (kit.click(out, "thud", 1.6, t60=0.03, hp=200, use="the bounce"), 0.105, -10.0),
               (body(200, rng, 0.04), 0.105, -6.0),
               (kit.click(out, "piece2", 0.45, t60=0.05, hp=800, use="the bounce's tinkle"), 0.106, -22.0)])
    return y, 10.5


def landfull(kit, out, rng):
    # a part-loaded steel magazine: duller, the rounds shifting inside for 0.2 s, no bounce
    y = build([(kit.click(out, "thud", 1.25, t60=0.08, hp=110, use="the ground under the magazine"), 0.0, 0.0),
               (body(165, rng, 0.08), 0.0, 2.0),
               (kit.click(out, "mdrop", 1.7, t60=0.06, hp=200, use="the loaded magazine's weight"), 0.0005, -4.0),
               (kit.click(out, "knob_c", 1.0, t60=0.05, hp=500, lp=7000, use="the base pad and steel striking"), 0.001, -3.0),
               (kit.click(out, "legs_snap", 0.85, t60=0.05, hp=800, lp=7000, use="the steel lips striking"), 0.002, -7.0),
               (kit.texture(out, "rounds", 0.9, hp=700, lp=5000, dur=0.25, use="the 9 mm cartridges shifting inside"), 0.004, -8.0),
               (clack(POLY * 0.7, rng, 0.03, 0.06), 0.0, -8.0),
               (ring(MAG, 0.05, rng, 0.07, shift=0.74), 0.0005, -20.0)])
    return y, 11.0


SOUNDS = {
    "pistol_release": release, "pistol_out": out_, "pistol_pouch": pouch, "pistol_enter": enter,
    "pistol_seat": seat, "pistol_drop": drop, "pistol_grip": grip, "pistol_land": land,
    "pistol_landfull": landfull,
}


def main():
    only = set(sys.argv[1:]) or None
    main_for("reload_pistol", SOUNDS, only)


if __name__ == "__main__":
    main()
