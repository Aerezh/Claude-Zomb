#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): every audio/reload/* file now comes from ElevenLabs takes, audio/reloads_el.py
(same names, lengths and main-hit offsets). Kept for reference (its event table documents each hit's offset);
running it would overwrite its gun's files with the old library build. (Other scripts may still import its kit.)

The PUMP-12's reload and handling foley (scripts/reloads/shotgun.gd and the rig's own pump after
every shot, scripts/weapon_rig.gd), remade in the PS2 style (brief.md section B): close-miked
library foley, dry and clicky, "louder and crisper than life", short rings, band-limited by
audio/ps2.py at the end. This file writes ALL of the gun's audio/reload/shotgun_*.ogg, including
shotgun_shell and shotgun_pump, which audio/reloads.py used to write.

The Pump-12: a Remington 870-class 12 gauge: a machined steel receiver (rings 800-5000 Hz, between
the AK's pressed steel and the Helios's alloy), twin steel action bars running the bolt, a grooved
WOODEN fore-end (the pump) on the bars, a hinged steel carrier in the loading port, two spring shell
latches, a small action release lever ahead of the guard, plastic-hulled shells with brass heads.
Its voice (README: wood fore-end, chk-chunk): every stroke is a recorded steel clack (toy-gun
mechanism clicks from the library pitched down 35-45 %: bigger parts) on the receiver's modes,
with the hollow knock of the wooden fore-end under it (a hollow log, pitched up) and the bars
grinding in their rails between the two ends of the stroke.

  event            fired at (shotgun.gd / rig)          impact in file  what it is (and how it is built)
  shotgun_shell    each shell, rig _load_shells (-3)    0.060   the thumb driving a shell into the tube:
                   at u = 0.7 - 0.06/PER of its cycle           the brass head under the thumb (a faint
                                                                tick, -27), the plastic hull sliding up the
                                                                tube (a smooth scrape), the rim pushing the
                                                                latches aside (a tick, 26 ms, -25), all 10
                                                                dB or more under the snap; then the latches
                                                                SNAPPING back behind it at 60 ms (a small
                                                                lock closing, metal_legs spring catch),
                                                                the hull's knock on the shell ahead, the
                                                                follower spring, thickened with the tanh
                                                                clip (fit clip=True) and decaying fast: 80
                                                                ms -9 dB, 90 ms -16 dB, where the carrier
                                                                comes (81 ms after the start). 0.14 s.
  shotgun_carrier  u 0.75 of each shell (-9, no jolt)   0.000   the carrier springing back down into the
                                                                loading port: a light steel click, the
                                                                stamped plate's ring (1.9-4.2 kHz), the
                                                                spring, a bounce tick; the decay flutters
                                                                (wobble(): never one straight line). Sharp
                                                                (ref Mmax -21.6, near-full-scale peak).
  shotgun_release  run dry: back_t (-6)                 0.000   the action release pushed up: a small lever
                                                                click on its pin (karabiner gate, -10 %),
                                                                the action bar lock letting go 9 ms later
                                                                (a tick, well under the lever click), the
                                                                fore-end shifting on the bars (a faint
                                                                wooden tap), the decay fluttering (wobble()).
                                                                Sharp.
  shotgun_back     run dry: back_t + 0.12 (-2)          0.085   the rear stroke: the bars unlocking (a
                                                                soft click under the hand's slap on the
                                                                wood, 6 dB or more under the rear stop),
                                                                the slide running back over the rails
                                                                (ribbed steel scrape, rising), the REAR STOP
                                                                at 85 ms (a recorded clack, -40 %, the
                                                                receiver ringing, the fore-end's hollow
                                                                knock), then the feed latch flicking and
                                                                the first shell dropping onto the carrier
                                                                (a tick and a hull knock, 100-115 ms). Ends
                                                                by 0.25 s (close is fired 0.12 s after it).
  shotgun_close    run dry: back_t + 0.23 (-1)          0.075   the forward stroke: the slide driven home
                                                                (steel scrape) with the hull scraping up the
                                                                carrier into the chamber, the carrier
                                                                dropping (a tick, 50 ms), then the LOCK at
                                                                75 ms ("chak": a door-lock bolt clunking
                                                                home, +10 %, on a recorded clack, the
                                                                receiver's ring, the fore-end's knock), the
                                                                bolt locking into the extension (a tick 5 ms
                                                                later) and the fore-end rattling on the bars.
                                                                The loudest beat of the reload.
  shotgun_pump     the rig, 0.32 s after each shot (-1) 0.000   the whole stroke after a shot ("chk-chunk"),
                                                                timed to the rig's bolt spring (back at
                                                                ~0.05 s, home at ~0.18 s): the hand yanking
                                                                the pump, the bars' lugs unlocking (two
                                                                clicks: the loudest transient, 0 s), the
                                                                rear stop (0.05) with the hull flicked out (a
                                                                brass tick), the forward run, the carrier
                                                                dropping, the LOCK (0.175, built 7 dB under
                                                                the yank), the fore-end rattling. A loud
                                                                reference (Mmax -12.9): dense, the scrape
                                                                holds between the two ends of the stroke.

Sync: shotgun.gd's _at fires `back` BACK_HIT = 0.085 s and `close` CLOSE_HIT = 0.075 s before their
frames; the rig counts a shell in (and plays `shell`) 0.06 s before its rim snaps past the latches
(shotgun.gd anim: `u >= 0.7 - 0.06 / PER`). The impacts are built at exactly those offsets; every
other event starts on its transient (1.5 ms of lead, as the AK's). NOTE for the checker:
audio/ps2check.py parses the rig's `_rsnd("shell")` as fired at 0; its real offset is 0.06 (check
with --hit-at shotgun_shell=0.06).

Levels: each file meets the mix rule against the file it replaces (ps2fx.match_ref on the mastered
preview: Mmax, or E1's Lbar for back and close), and the peak window (audio/reload_ak.py's fit()).
Files are written UNMASTERED at 48 kHz; audio/ps2.py masters them (store 22050). Seeded: a re-run
gives the same files.

Targets missed on purpose (brief 2.0; the measured numbers are in the reload-b report):
  >6 kHz share under 2 %: the 22.05 kHz store, the SPU droop and the 0.45 x store ceiling leave
      little there.
  shotgun_carrier and shotgun_release: 80-250 Hz under 3 % and 250-2k 65-75 % (row 5-22 / 35-60),
      crest100 16-18: sharp small-steel clicks at the quiet end (ref Mmax -21.6 / -19.9 with
      near-full-scale peaks: brief B wants them sharp); a body under them fails the peak window.
  shotgun_shell tail40 about 48 ms, shotgun_back about 55 ms (row 60-250): each must be over
      before the next beat (the carrier 81 ms after the shell starts; close 0.12 s after back).
  80-250 Hz 22-25 % on shotgun_back and shotgun_pump (row 5-22): the wooden fore-end's knock (the
      Pump-12's voice); 250-2k about 62 % on shotgun_close: the door-lock clunk of the lock.
  shotgun_pump: the lock (0.175) reads about 2 dB under the opening yank on the mastered 2 ms
      envelope, not more: it is built 7 dB under, but the dense end the loud reference needs is
      reached by limiting, which brings every beat of the stroke up near the ceiling. The main
      onset is the yank (0 s); the reload-b report gives the margin.
  t20 / tail40 beyond the row on shotgun_pump: a loud reference (brief B), the stroke's scrape and
      its second end (the lock at 0.175 s, timed to the rig's bolt) hold after the first transient.
  "reverb: dry" flagged where a later beat comes after t20 (the pump's lock, the back's shell drop,
      the shell's latch tick): those are the events' own beats, not echoes.

Sources (lib/, credited per output in audio/credits/reload_shotgun.json): metal_legs_guns_and_gizmos
(PD, stephan), 342618 spacejoe lock close (CC0), 457456 karabiner click (CC0, Rudmer Rotteveel),
tight_door_lock (CC BY 4.0, Gravity Sound), metal_pole_hit
(CC BY 4.0, Gravity Sound), hollow_log_knocking (CC BY 4.0, Gravity Sound), ringing_light_metal_
piece_on_hard_floor (PD). (The camp_courtney shotgun video has real pump racks, but at a distance in
the shots' tails, 10-15 dB over the noise: not usable as close foley.)

Usage:  python3 audio/reload_shotgun.py [event ...]  -> audio/reload/shotgun_<event>.ogg (all, or the named)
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
                       ladder, main_for)

LEGS = K.LEGS
K.CLICKS.update({
    "legs_chk": (LEGS, 25.658, 0.10, "a toy-gun slide clacking back"),
    "legs_chunk": (LEGS, 25.748, 0.14, "a toy-gun slide clacking home, with a 2 kHz ring"),
    "legs_k2": (LEGS, 33.955, 0.10, "a broad mechanism clack"),
    "legs_41": (LEGS, 41.284, 0.10, "a mechanism clack"),
    "tinkle": ("metal/ringing_light_metal_piece_on_hard_floor", 6.426, 0.12, "a small metal piece hitting a hard floor"),
})

RECV = [880, 1480, 2350, 3500, 4900]      # the machined steel receiver
BARS = [1150, 1900, 2950, 4300]           # the action bars, slide and bolt
LATCH = [2700, 3900, 5400]                # the shell latches, the release lever (small steel)
CARR = [1700, 2600, 3800]                 # the carrier (a stamped steel plate)
HULL = 620                                # a plastic shell hull
WOOD = 1.25                               # the fore-end: the hollow-log knock pitched up (a small wooden sleeve)


def tail(y, at, t60):
    """Let the whole premix die away naturally from `at` s (t60 s): no layer is left to end on its
    own length (a chop the hard 'end' rule would catch after mastering)."""
    t = np.arange(len(y)) / SR
    return y * np.where(t < at, 1.0, np.exp(-6.9078 * (t - at) / t60))


def wobble(y, rng, depth_db=2.5, rate=40.0, start=0.015):
    """A real part never decays as one straight line: a slow random flutter in level (the ring's
    modes trading energy, the part shifting on its pin) from `start` s on."""
    n = len(y)
    g = fx.lowpass(rng.standard_normal(n), SR, rate, 1)
    g = g / (np.max(np.abs(g)) + 1e-12)
    t = np.arange(n) / SR
    return y * 10 ** (depth_db * g * np.clip((t - start) / 0.01, 0, 1) / 20)


def wood(kit, out, rng, use, key="log", p=WOOD, t60=0.05):
    """The wooden fore-end's knock (a hollow log, pitched up) with its low-mid body."""
    return build([(kit.click(out, key, p, t60=t60, hp=180, use=use), 0.0, 0.0),
                  (body(210, rng, t60 * 0.8), 0.0, -8.0)])


def shell(kit, out, rng):
    H = 0.060
    y = build([(kit.click(out, "legs_soft", 0.8, t60=0.02, hp=400, use="the brass head under the thumb"), 0.0, -27.0),
               (clack(HULL * 1.2, rng, 0.02, 0.04), 0.0, -29.0),
               (scrape(H - 0.006, 700, 3200, rng, rate=300, rough=0.3, rise=0.35, fall=0.08), 0.003, -15.0),
               (kit.click(out, "legs_tick", 1.15, t60=0.015, hp=700, use="the rim pushing the latches aside"), 0.026, -25.0),
               (kit.click(out, "jo_close", 0.95, t60=0.04, hp=400, use="the shell latches snapping back behind the rim"), H, 0.0),
               (kit.click(out, "legs_snap", 0.8, t60=0.03, hp=500, use="the second latch's spring catch"), H + 0.002, -5.0),
               (ring(LATCH, 0.10, rng, 0.13), H + 0.0005, -7.0),
               (ring(RECV[:3], 0.08, rng, 0.10), H + 0.001, -7.0),
               (clack(HULL, rng, 0.05, 0.08), H, -5.0),
               (body(230, rng, 0.05), H, -8.0),
               (spring(760, 0.09, rng, 0.06, glide=0.04, flutter=36, depth=0.6), H + 0.003, -18.0),
               (kit.click(out, "tinkle", 0.55, t60=0.03, hp=600, use="the brass rim tapping the latch"), H + 0.004, -16.0)])
    y = tail(y, 0.10, 0.08)
    return pre_event(y, hp=150, shelf_db=3.0), ladder(9.0), H, dict(macro_ms=5.0, lift_db=2.0, clip=True)


def carrier(kit, out, rng):
    y = build([(kit.click(out, "legs_one", 1.0, t60=0.04, hp=500, use="the carrier springing down into the port"), 0.0, 0.0),
               (ring([v * 1.1 for v in CARR], 0.12, rng, 0.15), 0.0005, -3.0),
               (clack(1600, rng, 0.02, 0.045), 0.0, -12.0),
               (body(240, rng, 0.04), 0.0, -11.0),
               (spring(1300, 0.12, rng, 0.09, flutter=60, depth=0.5), 0.002, -17.0),
               (kit.click(out, "legs_tick", 1.2, t60=0.015, hp=700, use="the carrier's bounce on its stop"), 0.022, -16.0),
               (ring(CARR, 0.04, rng, 0.06), 0.0225, -22.0)])
    return pre_event(wobble(y, rng), hp=200, shelf_db=4.0), ladder(12.0), 0.0, dict(macro_ms=5.0)


def release(kit, out, rng):
    y = build([(kit.click(out, "kara", 0.9, t60=0.03, hp=500, use="the action release lever pushed up on its pin"), 0.0, 0.0),
               (ring(LATCH, 0.11, rng, 0.14), 0.0005, -13.0),
               (kit.click(out, "legs_tick", 0.9, t60=0.03, hp=600, use="the action bar lock letting go"), 0.009, -13.0),
               (ring(BARS[1:3], 0.1, rng, 0.12), 0.0095, -14.0),
               (body(250, rng, 0.04), 0.0, -10.0),
               (wood(kit, out, rng, "the fore-end shifting on the bars", key="log2", p=1.4, t60=0.04), 0.011, -14.0),
               (spring(2100, 0.12, rng, 0.09, flutter=70, depth=0.5), 0.002, -16.0)])
    return pre_event(wobble(y, rng, 3.0), hp=200, shelf_db=3.0), ladder(12.0), 0.0


def back(kit, out, rng):
    H = 0.085
    y = build([(kit.click(out, "legs_tick", 0.75, t60=0.02, hp=500, use="the action bars unlocking"), 0.0, -19.0),
               (burst(0.01, rng, hp=300, lp=2500), 0.0, -23.0),
               (wood(kit, out, rng, "the hand yanking the wooden fore-end", p=1.35, t60=0.03), 0.001, -25.0),
               (scrape(H - 0.006, 700, 3400, rng, rate=480, rough=0.8, rise=0.7, fall=0.04, ribs=0.011), 0.006, -19.0),
               (scrape(H - 0.01, 300, 1400, rng, rate=150, rough=0.5, rise=0.6, fall=0.05), 0.008, -20.0),
               (kit.click(out, "legs_chk", 0.6, t60=0.05, hp=300, use="the slide on its rear stop"), H, 0.0),
               (kit.click(out, "pole", 1.35, t60=0.04, hp=400, use="the receiver struck by the slide"), H + 0.001, -9.0),
               (ring(RECV, 0.09, rng, 0.12), H + 0.0008, -10.0),
               (wood(kit, out, rng, "the fore-end's knock at the rear stop"), H, -6.0),
               (body(190, rng, 0.07), H, -10.0),
               (kit.click(out, "legs_tick", 1.1, t60=0.015, hp=700, use="the feed latch flicking in"), H + 0.017, -15.0),
               (clack(HULL, rng, 0.025, 0.05), H + 0.022, -14.0),
               (kit.click(out, "legs_one", 0.8, t60=0.02, hp=600, use="the carrier rising with the shell"), H + 0.032, -17.0),
               (ring(CARR, 0.03, rng, 0.04), H + 0.033, -24.0)], dur=0.25)
    return pre_event(y, hp=130, shelf_db=2.0, drive_db=2.0), ladder(9.5), H


def close(kit, out, rng):
    H = 0.075
    y = build([(scrape(H - 0.004, 800, 4500, rng, rate=520, rough=0.8, rise=0.6, fall=0.04, ribs=0.010), 0.002, -15.0),
               (scrape(H - 0.02, 500, 2500, rng, rate=200, rough=0.5, rise=0.5, fall=0.1), 0.012, -20.0),
               (kit.click(out, "legs_tick", 0.95, t60=0.015, hp=600, use="the carrier dropping"), 0.05, -19.0),
               (kit.click(out, "lock_clunk", 1.1, t60=0.07, hp=250, use="the bolt slamming home"), H, 0.0),
               (kit.click(out, "legs_chunk", 0.6, t60=0.06, hp=300, use="the slide locking forward"), H, -3.0),
               (ring(RECV, 0.16, rng, 0.2), H + 0.0005, -6.0),
               (body(165, rng, 0.06), H, -11.0),
               (wood(kit, out, rng, "the fore-end's knock as the action locks", p=1.15, t60=0.06), H, -7.0),
               (kit.click(out, "legs_tick", 0.8, t60=0.03, hp=500, use="the bolt locking into the barrel extension"), H + 0.005, -6.0),
               (rattle(0.10, rng, [1300, 2000, 2900], rate=90, t60=0.02), H + 0.008, -17.0)])
    return pre_event(y, hp=130, shelf_db=3.0, drive_db=3.0), ladder(9.0), H


def pump(kit, out, rng):
    S, F = 0.050, 0.175
    # the lock ("chunk"), kept under the yank ("chk") that leads the stroke, so the yank stays the
    # file's loudest moment (the rig fires the pump at 0; brief B: main transient at 0)
    lock = build([(kit.click(out, "lock_clunk", 1.1, t60=0.07, hp=250, use="the bolt slamming home"), 0.0, -10.0),
                  (kit.click(out, "legs_chunk", 0.6, t60=0.06, hp=300, use="the slide locking forward"), 0.0, -13.5),
                  (ring(RECV, 0.2, rng, 0.24), 0.0005, -14.0),
                  (body(165, rng, 0.07), 0.0, -11.0),
                  (wood(kit, out, rng, "the fore-end's knock as the action locks", p=1.15, t60=0.06), 0.0, -11.5),
                  (kit.click(out, "legs_tick", 0.8, t60=0.03, hp=500, use="the bolt locking into the barrel extension"), 0.005, -14.0),
                  (rattle(0.12, rng, [1300, 2000, 2900], rate=90, t60=0.02), 0.008, -16.0)])
    y = build([(kit.click(out, "legs_k2", 0.62, t60=0.05, hp=300, use="the pump yanked, the action unlocking"), 0.0, 0.0),
               (wood(kit, out, rng, "the hand slapping the wooden fore-end back", p=1.3, t60=0.05), 0.0, -2.0),
               (kit.click(out, "legs_41", 0.7, t60=0.03, hp=400, use="the action bars' lugs unlocking"), 0.0005, -2.0),
               (ring(BARS, 0.07, rng, 0.09), 0.0005, -10.0),
               (scrape(S - 0.004, 800, 4200, rng, rate=520, rough=0.8, rise=0.2, fall=0.05, ribs=0.010), 0.004, -11.0),
               (kit.click(out, "legs_chk", 0.6, t60=0.05, hp=300, use="the slide on its rear stop"), S, -6.0),
               (ring(RECV, 0.14, rng, 0.13), S + 0.0008, -10.0),
               (wood(kit, out, rng, "the fore-end's knock at the rear stop", p=1.2, t60=0.04), S, -9.0),
               (kit.click(out, "tinkle", 0.5, t60=0.03, hp=500, use="the empty hull's brass head flicked out"), S + 0.008, -16.0),
               (scrape(F - S - 0.012, 750, 4000, rng, rate=480, rough=0.8, rise=0.5, fall=0.05, ribs=0.011), S + 0.01, -20.0),
               (scrape(F - S - 0.03, 400, 2000, rng, rate=200, rough=0.5, rise=0.5, fall=0.1), S + 0.02, -25.0),
               (kit.click(out, "legs_tick", 0.95, t60=0.015, hp=600, use="the carrier dropping"), F - 0.03, -20.0),
               (lock, F, -2.0)])
    return pre_event(y, hp=110, shelf_db=3.0, drive_db=3.0), ladder(8.0), 0.0


SOUNDS = {
    "shotgun_shell": shell, "shotgun_carrier": carrier, "shotgun_release": release,
    "shotgun_back": back, "shotgun_close": close, "shotgun_pump": pump,
}


def main():
    only = set(sys.argv[1:]) or None
    main_for("reload_shotgun", SOUNDS, only)


if __name__ == "__main__":
    main()
