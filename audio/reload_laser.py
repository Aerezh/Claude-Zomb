#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): every audio/reload/* file now comes from ElevenLabs takes, audio/reloads_el.py
(same names, lengths and main-hit offsets). Kept for reference (its event table documents each hit's offset);
running it would overwrite its gun's files with the old library build. (Other scripts may still import its kit.)

The HELIOS laser rifle's reload foley (scripts/reloads/laser.gd), remade in the PS2 style (brief.md
section B): close-miked library foley, dry and clicky, "louder and crisper than life", short rings,
band-limited by audio/ps2.py at the end. Only the RELOAD: the Helios's firing sound (audio/laser/*,
audio/laser.py) is not touched and nothing here reads it (the old laser_release/out/in/rack were
built from the firing recording; these are built from the library and synthesis instead).

The Helios: a capacitor cell held like a cordless-tool battery pack (a polymer can with anodized
caps, terminal blades in a block), an anodized-aluminium cradle with a spring latch at its front, a
steel charging lever on the right, and a capacitor bank that whines up when the lever charges it.
Its voice (README: cell, latch, lever): light, high alloy clicks (rings 2.1-7 kHz, the highest of
the three guns in audio/reload_ak.py's family), polymer clacks at 700-900 Hz, and electricity: a
coil hum that sinks, sputters and catches, arcing crackle and hiss, and the bank's rising whine.

  event         fired at (design s, laser.gd)    impact in file  what it is (and how it is built)
  laser_release 0.27 (-6 dB)                     0.000   the thumb presses the latch paddle: a crisp
                                                         small lock click (lock_3_open, +10 %) on the
                                                         alloy paddle's ring, its pad's clack, the
                                                         coil hum sinking 190 -> 70 Hz, lingering about
                                                         0.11 s under the click, then dying (synth
                                                         harmonic stack, crackling), 0.25 s (the detent
                                                         comes 0.04 s later: they overlap).
  laser_detent  0.31 (-5 dB)                     0.000   the cradle's rear plungers popping out of the
                                                         cell's dimples: two ball clicks 7 ms apart
                                                         (metal_legs ticks, +25/+30 %), the polymer
                                                         cap dragging (scrape), and the blades leaving
                                                         the terminal block: a spit of arcing (crackle
                                                         and the hiss of water on hot stones, cut and
                                                         gated), the cradle's alloy ringing on.
                                                         0.15 s (out comes at +0.09: they overlap).
  laser_out     0.40 (-3 dB)                     0.000   the cell pulled clear: the cap passing the
                                                         tooth (a karabiner gate click, -10 %), the
                                                         blades scraping out of their clips (ribbed
                                                         scrape), the can sliding, and the spent cell
                                                         discharging: crackle, hiss and a sputtering,
                                                         falling buzz that keeps its fundamental, with
                                                         the polymer can's 185 Hz body under the pull
                                                         (12 ms on, under the click). A loud reference
                                                         (Mmax -14.4): dense, the discharge holds about
                                                         0.25 s.
  laser_latch   0.40 (-6) and 1.365 (-9 dB)      0.000   the latch paddle snapping shut on its spring:
                                                         a light latch click (lock_1_close, +15 %), the
                                                         alloy's short ring, the spring, the tooth's
                                                         tick 9 ms later. Sharp, 0.08 s.
  laser_drop    0.95 (-9 dB)                     0.000   the spent cell at your feet: a dull polymer
                                                         can on the ground (hollow log knock, -30 %, a
                                                         seatbelt-buckle clack, -35 %, a 190 Hz body),
                                                         a cap clinking (a small metal piece on a hard
                                                         floor, -45 %), its blades rattling on through
                                                         the gap, one bounce at 120 ms (about 10 dB
                                                         under), a tap at 190 ms, a last faint fizz.
  laser_in      1.30 (hit 1.36, -1 dB)           0.060   the fresh cell pushed the last 12 mm: its cap
                                                         camming the latch open (a quiet scrape and the
                                                         latch's tick, under the hit), then the SEAT at
                                                         60 ms: a polymer clack (seatbelt clack, -15 %),
                                                         the tooth snapping in (lock_1_close, 3 ms
                                                         later), the cradle's ring, and the blades
                                                         meeting the terminals: the hum catching (a
                                                         buzz rising 95 -> 120 Hz, crackling, well
                                                         under the seat) for 0.15 s. Seat thickened
                                                         with the tanh clip (fit clip=True): the seat
                                                         stays the file's loudest moment.
  laser_lever   1.86 (-3 dB)                     0.000   the charging lever (one file, its beats built in
                                                         at laser.gd's frames): the knob taken and the
                                                         lever snapping out of its front detent (a broad
                                                         metal_legs clack: the loudest transient, 0 s),
                                                         drawn back over its spring (ribbed steel scrape
                                                         and the spring stretching, 0-0.22), the rear
                                                         stop (a metal pole hit, +20 %, 0.22 = design
                                                         2.08), let go (a soft click, 0.29 = 2.15), and
                                                         flying home onto the front stop (door-lock
                                                         clunk, +5 %, on the steel's modes: 0.42 = 2.28).
                                                         0.49 s, inside the row's 0.5 s cap.
  laser_rack    hit 2.58 (fired 1.96, -3 dB)     0.620   the capacitor bank charging (with the lever):
                                                         the charge relay closing (a soft mechanical
                                                         tack, 0 s, -18 dB: it lands mid-pull), the
                                                         bank's whine rising (a hand-cranked siren's
                                                         tone varispeeded 0.8 -> 3x, so about 700 Hz ->
                                                         2.7 kHz with its harmonics, plus a thin
                                                         capacitor squeal 2 -> 6.5 kHz that wanders
                                                         about 20 cents, slow random plus 5 Hz, never a
                                                         ruler line), rippling at 14 Hz with the coils'
                                                         light (laser.gd: sin(s * 90)); the regulator
                                                         ducks it 12 dB over the 33 ms before the READY
                                                         relay at 0.62 s (lock_1_close, -10 %, with a
                                                         karabiner click for its armature, the alloy's
                                                         ring, a body), the click 6 dB or more over the
                                                         whine, landing on the coils' flare peak (design
                                                         2.58). 0.66 s (the slide/rack row's cap is 0.7).

Sync: laser.gd's _snd fires `in` 0.06 s before the seat frame (hit_at); the seat is built at exactly
0.06 s. The rack is fired so its ready click (0.62 s into the file) lands on 2.58, the coils' flare
peak (laser.gd: `_snd(r, "rack", s, 2.58, 0.62, -3.0)`, fired at 1.96; the old file's click was at
0.72 s of a file fired at 1.86, which the slide/rack row's 0.7 s cap no longer allows). Every other
event is fired at 0 and starts on its transient (1.5 ms of lead, as the AK's). The lever's rear stop
(0.22) and front stop (0.42) match the frames laser.gd animates (design 2.08 and 2.28 after the pull
at 1.86).

Levels: each file meets the mix rule against the file it replaces (Mmax; E1's Lbar for release,
drop, in, rack), and the peak window (audio/reload_ak.py's fit()). Files are written UNMASTERED at
48 kHz; audio/ps2.py masters them (store 22050). Seeded: a re-run gives the same files.

Targets missed on purpose (brief 2.0; the measured numbers are in the reload-b report):
  >6 kHz share under 2 %: the 22.05 kHz store, the SPU droop and the 0.45 x store ceiling leave
      little there.
  t20 / tail40 beyond the row on laser_out and laser_lever: the discharge holds, and the lever
      carries later beats (timed to laser.gd's frames) after its first transient.
  laser_rack: t20 about 10 ms, tail40 about 20 ms, crest100 about 20: its loudest moment is the
      ready click, the file's last 40 ms (the whine is cut by it); crest100 is counted from the
      file's start, where the whine begins 30 dB down.
  80-250 Hz under 5 % on laser_detent, laser_lever, laser_rack, laser_out (row 5-22): sharp alloy
      and steel clicks; a body loud enough to fill the band pushes the peak out of the peak window
      (tried: +4 dB of body gave laser_detent a 3.3 ms attack and lifted its 55 ms beat to -4 dB,
      and broke laser_lever's end rule after limiting), the rack is a
      whine, and laser_out's discharge wash is far denser than any body under it.
  2-6 kHz above 45 % on laser_latch and laser_detent: small anodized-alloy parts (rings 2.1-6.4 kHz).
  laser_in: 250-2k about 62 %, 2-6k about 15 %: the seat is the polymer cell's clack (760 Hz),
      thickened by the clip; laser_release: 250-2k about 62 %, t20 about 14 ms: the sinking hum
      (190 -> 70 Hz, heard through its harmonics) holds 4-6 dB under the click, so the click's own
      decay to -20 dB is quick; that hum is what meets the E1 level (the click alone missed by
      1.4 dB). laser_out attack at the hit 2.0 ms: the 5 ms window's floor for an instantaneous
      onset is 2.3-2.5 ms from silence (brief 2.0); it reads at the row's edge.
  crest100 above 15 on laser_release, laser_detent, laser_latch, laser_lever, laser_in: sharp clicks
      at the quiet end (brief B: crest at the top of the row); more density lifts their later beats.
  "reverb: dry" flagged where a later beat comes after t20 (the lever's stops, the drop's bounce):
      those are the events' own beats, not echoes.

Sources (lib/, credited per output in audio/credits/reload_laser.json): metal_legs_guns_and_gizmos
(PD, stephan), 342706/342618 spacejoe locks (CC0), 457456 karabiner click (CC0, Rudmer Rotteveel),
buckling_on_seatbelt_clattering (PD), tight_door_lock (CC BY 4.0, Gravity Sound), metal_pole_hit
(CC BY 4.0, Gravity Sound), hollow_log_knocking (CC BY 4.0, Gravity Sound), mechanical_tack (PD),
ringing_light_metal_piece_on_hard_floor (PD), water_vaporizing_on_hot_stones (PD),
wws_handcranksiren (CC BY 4.0).

Usage:  python3 audio/reload_laser.py [event ...]   -> audio/reload/laser_<event>.ogg (all, or the named)
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True       # no __pycache__ in audio/ (a Godot resource folder)
import numpy as np  # noqa: E402
import ps2fx as fx  # noqa: E402
import reload_ak as K  # noqa: E402   (the foley kit, same owner)
from reload_ak import (SR, build, burst, ring, body, clack, scrape, spring, rattle, pre_event,  # noqa: E402
                       ladder, main_for, _peak1)

K.CLICKS.update({
    "tinkle": ("metal/ringing_light_metal_piece_on_hard_floor", 6.426, 0.12, "a small metal piece hitting a hard floor"),
})

ALLOY = [2150, 3350, 4700, 6400]          # the anodized cradle, latch paddle and cell caps
STEEL = [1250, 2050, 3100, 4400]          # the charging lever's slide and stops
CELL = 760                                # the cell's polymer can


# ------------------------------------------------------------ electricity

def buzz(dur, f0, f1, rng, gate=0.0, crack=0.5, lo=300.0, hi=6000.0, rise=0.0, hold=0.0):
    """A coil's hum: a band-limited buzzy stack (odd-heavy, a little jitter) gliding f0 -> f1,
    high-passed so its harmonics carry it (the TV-speaker rule), with arcing crackle riding on it.
    gate: the share of 6 ms frames dropped out (a sputter). It swells over `rise` (fraction of dur)
    and dies away to -80 dB by its end (a natural decay, never a chop); hold: seconds it stays
    near full after the swell before the decay starts (a hum that lingers, sinking)."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = np.geomspace(f0, f1, n) * (1 + 0.01 * fx.lowpass(rng.standard_normal(n), SR, 30, 1) * 8)
    amps = [1.0 / k ** (0.6 if k % 2 else 1.1) for k in range(1, 40)]
    y = fx.harmonic(f, dur, SR, amps, ceiling=9000)
    y = fx.bandpass(y, SR, lo, hi, 2)
    cr = fx.bandpass(fx.crackle(dur, SR, 260, rng, (0.1, 0.8), (-20, 0)), SR, 1500, 8000, 2)
    y = _peak1(y) + crack * _peak1(cr)
    if gate > 0:
        k = int(0.006 * SR)
        g = np.repeat((rng.random(n // k + 1) > gate).astype(float), k)[:n]
        y *= fx.lowpass(g, SR, 300, 1)
    a = max(1, int(rise * n))
    shape = np.ones(n)
    shape[:a] = np.linspace(0.2, 1, a) ** 2 if rise > 0 else 1.0
    h = min(n - 1, a + int(hold * SR))
    if h > a:
        shape[a:h] = np.linspace(1.0, 0.5, h - a)
    shape[h:] = shape[h - 1] * np.exp(-9.2 * (t[h:] - t[h - 1]) / max(1e-3, dur - t[h - 1]))
    return _peak1(fx.fade_out(fx.fade_in(y * shape, SR, 1.0), SR, 3))


def arc(kit, out, dur, rng, use, start=0.62, rate=180.0):
    """The cell's charge spitting: sparse arcing clicks over a cut of water hissing on hot stones,
    gated by the clicks (a hiss that only lives inside the sparks)."""
    hiss = kit._src("fire/water_vaporizing_on_hot_stones", start, start + dur + 0.02, out, use)[:int(dur * SR)]
    hiss = fx.bandpass(fx.pad(hiss, int(dur * SR)), SR, 1200, 7500, 2)
    cr = fx.crackle(dur, SR, rate, rng, (0.1, 1.2), (-22, 0))
    env = fx.lowpass(np.abs(cr), SR, 60, 1)
    env = env / (env.max() + 1e-12)
    y = 0.8 * _peak1(fx.bandpass(cr, SR, 1500, 8000, 2)) + _peak1(hiss * (0.25 + env))
    t = np.arange(len(y)) / len(y)
    return _peak1(fx.fade_out(fx.fade_in(y * np.exp(-9.2 * t), SR, 0.5), SR, 3))


def whine(kit, out, dur, rng):
    """The capacitor bank charging: a hand-cranked siren's steady tone read faster and faster
    (0.8 -> 3x: ~700 Hz -> 2.7 kHz with its harmonics), plus a thin squeal 2 -> 6.5 kHz, both
    rippling at 14 Hz (the coils' light in laser.gd) and swelling as the charge builds."""
    src = kit._src("misc/wws_handcranksiren", 3.0, 5.2, out,
                   "the capacitor bank's whine: the siren's steady tone varispeeded 0.8 -> 3x")
    src = fx.highpass(src, SR, 200, 2)
    v = fx.varispeed(src, np.geomspace(0.8, 3.0, 400))
    n = int(dur * SR)
    v = fx.pad(v, n)[:n]
    t = np.arange(n) / SR
    wob = fx.lowpass(rng.standard_normal(n), SR, 8, 1)
    wob = wob / (np.max(np.abs(wob)) + 1e-12)
    sq = fx.tone(np.geomspace(2000, 6500, n) * (1 + 0.012 * wob + 0.008 * np.sin(2 * np.pi * 5.3 * t)), dur, SR)
    rip = 1 - 0.3 * (0.5 + 0.5 * np.sin(2 * np.pi * 14.3 * t))
    swell = (0.12 + 0.88 * (t / dur) ** 1.6)
    y = (_peak1(fx.highshelf(v, SR, 2500, 6.0)) + 0.3 * sq) * rip * swell
    return _peak1(fx.fade_in(y, SR, 3))


# ------------------------------------------------------------ the events

def release(kit, out, rng):
    y = build([(kit.click(out, "jo_open", 1.1, t60=0.04, hp=400, use="the latch paddle pressed"), 0.0, 0.0),
               (ring(ALLOY, 0.05, rng, 0.07), 0.0005, -10.0),
               (clack(950, rng, 0.02, 0.05), 0.0, -12.0),
               (body(230, rng, 0.05), 0.0, -7.0),
               (buzz(0.30, 190, 70, rng, gate=0.12, crack=0.7, lo=600.0, hold=0.11), 0.004, -5.0),
               (spring(1750, 0.06, rng, 0.05, flutter=60, depth=0.5), 0.003, -21.0)])
    return pre_event(y, hp=120, shelf_db=6.0), ladder(10.0), 0.0, dict(macro_ms=5.0)


def detent(kit, out, rng):
    y = build([(kit.click(out, "legs_tick", 1.25, t60=0.03, hp=600, use="the first rear plunger popping out"), 0.0, 0.0),
               (kit.click(out, "legs_one", 1.3, t60=0.03, hp=600, use="the second rear plunger popping out"), 0.007, -2.0),
               (ring(ALLOY[1:], 0.035, rng, 0.05), 0.0005, -14.0),
               (clack(CELL * 0.9, rng, 0.03, 0.06), 0.002, -8.0),
               (body(230, rng, 0.05), 0.002, -6.0),
               (scrape(0.08, 800, 3200, rng, rate=300, rough=0.5, rise=0.2, fall=0.5), 0.003, -15.0),
               (arc(kit, out, 0.16, rng, "the blades leaving the terminals: arcing hiss", start=0.62, rate=220), 0.014, -14.0),
               (ring(ALLOY[:3], 0.13, rng, 0.17, tilt=0.9), 0.008, -19.0)])
    return pre_event(y, hp=120, shelf_db=6.0), ladder(10.0), 0.0


def out_(kit, out, rng):
    y = build([(kit.click(out, "kara", 0.9, t60=0.05, hp=300, use="the cell's cap passing the latch tooth"), 0.0, 0.0),
               (ring(ALLOY, 0.07, rng, 0.09), 0.0005, -11.0),
               (clack(CELL, rng, 0.03, 0.07), 0.0, -8.0),
               (body(210, rng, 0.08), 0.0, 0.0),
               (body(185, rng, 0.2, drop=0.1), 0.012, -9.0),
               (scrape(0.15, 1200, 5000, rng, rate=600, rough=0.85, rise=0.15, fall=0.35, ribs=0.012), 0.003, -5.0),
               (scrape(0.22, 500, 2200, rng, rate=200, rough=0.5, rise=0.2, fall=0.5), 0.005, -10.0),
               (arc(kit, out, 0.30, rng, "the spent cell discharging: arcing hiss", start=0.9, rate=140), 0.012, -7.0),
               (buzz(0.26, 220, 85, rng, gate=0.4, crack=0.7, lo=150.0), 0.02, -7.0)])
    return pre_event(y, hp=120), ladder(7.0), 0.0


def latch(kit, out, rng):
    y = build([(kit.click(out, "jo_close", 1.15, t60=0.04, hp=400, use="the latch paddle snapping shut"), 0.0, 0.0),
               (ring(ALLOY, 0.10, rng, 0.12), 0.0005, -6.0),
               (clack(1050, rng, 0.03, 0.06), 0.0, -9.0),
               (body(250, rng, 0.06), 0.0, -9.0),
               (spring(1900, 0.11, rng, 0.09, flutter=70, depth=0.5), 0.002, -14.0),
               (kit.click(out, "legs_tick", 1.4, t60=0.03, hp=800, use="the latch tooth ticking on the cradle"), 0.009, -4.0)])
    return pre_event(y, hp=120, shelf_db=6.0), ladder(10.0), 0.0


def drop(kit, out, rng):
    y = build([(kit.click(out, "log", 0.8, t60=0.07, hp=150, use="the ground under the spent cell"), 0.0, 0.0),
               (kit.click(out, "belt_clack", 0.65, t60=0.05, hp=200, use="the polymer cell striking the ground"), 0.0, -1.0),
               (body(185, rng, 0.08), 0.0, -11.0),
               (rattle(0.12, rng, [900, 1400, 2100], rate=80, t60=0.025), 0.006, -12.0),
               (clack(CELL * 1.3, rng, 0.08, 0.12), 0.0, -6.0),
               (clack(CELL * 0.85, rng, 0.07, 0.1), 0.001, -4.0),
               (kit.click(out, "tinkle", 0.45, t60=0.05, hp=500, use="an alloy cap clinking"), 0.003, -18.0),
               (kit.click(out, "belt_clack", 0.66, t60=0.04, hp=250, use="the bounce"), 0.12, -19.0),
               (clack(CELL * 0.9, rng, 0.02, 0.05), 0.12, -19.0),
               (body(200, rng, 0.04), 0.12, -22.0),
               (kit.click(out, "tinkle", 0.5, t60=0.03, hp=600, use="the cap clinking on the bounce"), 0.123, -25.0),
               (clack(CELL, rng, 0.02, 0.04), 0.19, -28.0),
               (arc(kit, out, 0.12, rng, "the last fizz from the spent cell's blades", start=2.0, rate=90), 0.03, -28.0)])
    return pre_event(fx.lowpass(y, SR, 5000, 2), hp=110, shelf_db=0.0), ladder(9.5), 0.0, dict(macro_ms=5.0)


def in_(kit, out, rng):
    H = 0.060
    y = build([(scrape(H - 0.004, 800, 3500, rng, rate=260, rough=0.4, rise=0.8, fall=0.05), 0.002, -26.0),
               (kit.click(out, "legs_soft", 1.3, t60=0.02, hp=600, use="the latch riding up the cap"), 0.032, -27.0),
               (kit.click(out, "belt_clack", 0.85, t60=0.05, hp=250, use="the fresh cell seating"), H, 0.0),
               (clack(CELL * 1.05, rng, 0.06, 0.1), H, -5.0),
               (body(180, rng, 0.05), H, -9.0),
               (kit.click(out, "jo_close", 1.0, t60=0.04, hp=400, use="the latch tooth snapping in"), H + 0.003, -3.0),
               (ring(ALLOY, 0.06, rng, 0.09), H + 0.001, -14.0),
               (buzz(0.20, 95, 120, rng, gate=0.0, crack=0.5, lo=500.0, hold=0.03), H + 0.006, -18.0),
               (rattle(0.05, rng, [2300, 3400], rate=90, t60=0.015), H + 0.006, -25.0)])
    return pre_event(y, hp=150, shelf_db=6.0), ladder(9.0), H, dict(macro_ms=5.0, lift_db=2.0, clip=True)


def lever(kit, out, rng):
    S, L, F = 0.22, 0.29, 0.42
    y = build([(kit.click(out, "legs_clack", 0.85, t60=0.04, hp=400, use="the lever snapping out of its front detent"), 0.0, 0.0),
               (kit.click(out, "legs_dbl", 0.8, t60=0.03, hp=400, use="the lever's detent letting go"), 0.001, -3.0),
               (clack(1300, rng, 0.03, 0.06), 0.0, -5.0),
               (ring(STEEL[1:], 0.05, rng, 0.07), 0.0005, -9.0),
               (body(220, rng, 0.04), 0.0, -5.0),
               (scrape(S - 0.006, 700, 4000, rng, rate=420, rough=0.75, rise=0.3, fall=0.06, ribs=0.016), 0.005, -21.0),
               (spring(520, S, rng, 0.3, glide=0.1, flutter=24, depth=0.6), 0.006, -24.0),
               (kit.click(out, "pole", 1.2, t60=0.05, hp=300, use="the lever on its rear stop"), S, -16.0),
               (ring(STEEL, 0.06, rng, 0.08), S + 0.0008, -18.0),
               (kit.click(out, "legs_soft", 1.2, t60=0.02, hp=500, use="the lever let go"), L, -20.0),
               (scrape(F - L - 0.004, 900, 4500, rng, rate=700, rough=0.8, rise=0.25, fall=0.03, ribs=0.010), L + 0.002, -21.0),
               (kit.click(out, "lock_clunk", 1.05, t60=0.03, hp=300, use="the lever slamming its front stop"), F, -11.0),
               (ring(STEEL, 0.035, rng, 0.05), F + 0.0005, -15.0),
               (body(170, rng, 0.03), F, -13.0),
               (rattle(0.03, rng, [1900, 2800], rate=110, t60=0.01), F + 0.003, -20.0)], dur=0.5)
    return pre_event(y, hp=150), ladder(10.0), 0.0


def rack(kit, out, rng):
    R = 0.62
    w = whine(kit, out, R, rng)
    t = np.arange(len(w)) / SR
    w = w * np.interp(t, [0.0, R - 0.045, R - 0.012, R], [1.0, 1.0, 0.25, 0.25])   # the regulator cuts in: -12 dB
    w[-int(0.004 * SR):] *= np.linspace(1, 0, int(0.004 * SR))
    y = build([(kit.click(out, "tack", 1.0, t60=0.03, hp=400, use="the charge relay closing"), 0.0, -18.0),
               (arc(kit, out, 0.05, rng, "a spark as the charge relay closes", start=1.5, rate=200), 0.002, -24.0),
               (w, 0.004, -11.5),
               (kit.click(out, "jo_close", 0.9, t60=0.04, hp=400, use="the ready relay"), R, 0.0),
               (kit.click(out, "kara2", 1.1, t60=0.03, hp=500, use="the ready relay's armature"), R + 0.002, -4.0),
               (ring(ALLOY, 0.04, rng, 0.05), R + 0.0005, -8.0),
               (body(240, rng, 0.03), R, -10.0)], dur=0.68)
    return pre_event(y, hp=160), ladder(10.0), R


SOUNDS = {
    "laser_release": release, "laser_detent": detent, "laser_out": out_, "laser_latch": latch,
    "laser_drop": drop, "laser_in": in_, "laser_lever": lever, "laser_rack": rack,
}


def main():
    only = set(sys.argv[1:]) or None
    main_for("reload_laser", SOUNDS, only)


if __name__ == "__main__":
    main()
