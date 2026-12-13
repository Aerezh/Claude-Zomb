#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): every audio/reload/* file now comes from ElevenLabs takes, audio/reloads_el.py
(same names, lengths and main-hit offsets). Kept for reference (its event table documents each hit's offset);
running it would overwrite its gun's files with the old library build. (Other scripts may still import its kit.)

The M16A1's reload foley (scripts/reloads/m16.gd), remade in the PS2 style (brief.md section B):
close-miked library foley, dry, clicky, louder and crisper than life, band-limited by audio/ps2.py
at the end. Built with the foley kit in audio/reload_pistol.py (see its header: recorded transients
carry every event, synthetic rings only under them, at most 6 dB of soft clip, levels set on the
mastered file).

The M16A1 (scripts/guns/m16.gd): an aluminium upper and lower, a steel bolt carrier, the USGI
30-round aluminium magazine, plastic furniture, a buffer and its long spring in the stock. Its
voice: hollow, bright aluminium (fence knocks pitched up, a struck pole as the hollow body), the
steel carrier's slam, and the buffer spring's short, irregular twang.

  event          fired at (design s)  impact in file  what it is
  m16_release    0.18                 0.000           a sharp click: a karabiner-gate click, the catch
                                                      letting go 3.5 ms later, its spring (8 ms), the
                                                      magazine dropping off it (13 ms), the plastic.
  m16_out        0.2385 (hit 0.315)   0.0765          the magazine falling down the well (a scrape under
                                                      the hit), its lips clearing the mouth, then 120 ms
                                                      of the hollow magazine rattling and knocking out
                                                      (recorded click runs, buckle clatter, fence knocks,
                                                      the struck pole, a jingle), damped from 194 ms so
                                                      it is gone (about -70 dB re the pouch's peak)
                                                      before the pouch at 0.46 s. Dense (reference
                                                      Mmax -13.1 at a +0.4 dBFS peak).
  m16_pouch      0.46                 0.000           an M1967 nylon pouch: the snap tab (SpaceJoe
                                                      lock_3_open -30 %), webbing, two aluminium
                                                      magazines knocking at 90 / 150 ms, rattling.
  m16_in         1.088 (hit 1.16)     0.072           driven up the well (a scrape under the hit), the
                                                      catch snapping into its notch at 72 ms (karabiner
                                                      click) with the palm and the magazine knocking
                                                      home, the rounds settling, and the tug 120 ms later
                                                      (0.192 s: m16.gd's S_TUG).
  m16_slap       1.60                 0.000           empty: the heel of the palm on the bolt catch at 0
                                                      (the main onset, fired at 0), the carrier's last
                                                      few cm, the carrier slamming home at 30 ms (S_HOME)
                                                      as its own impact: it rises about 17 dB out of the
                                                      bridge to 1.6 dB under the palm; then the bolt
                                                      rotating shut, the cam pin, the buffer spring.
  m16_pat        end - 0.12 / 0.08    0.000           the hand onto the ribbed plastic handguard: a palm,
                                                      the plastic, the heat shields' faint jingle.
  m16_land       3D (out + 0.42 s)    0.000           the empty aluminium magazine: the thud, the hollow
                                                      body (struck pole +100 %), its lips, a clatter,
                                                      one bounce at 110 ms.
  m16_landfull   3D                   0.000           part-loaded: the thud, a dropped-metal thump, the
                                                      aluminium's knock, the rounds shifting; no bounce.

(The old set's m16_drop, and the rack audio/reloads.py once wrote, are played by no script: not
written.)

Sync: m16.gd fires out and in 76.5 / 72 ms before their frames (_snd's hit_at); the impacts are built
at exactly those offsets (and the tug 120 ms after the seat), measured on the mastered files.

Targets missed on purpose: as in audio/reload_pistol.py's header. m16_out, m16_pouch, m16_in,
m16_slap and m16_land use the kit's BRIGHT voicing (their level needs it); m16_out's t20 (about
105 ms) is over the row because its reference is dense (the brief's loud references).

Sources (lib/, credited per output in audio/credits/reload_m16.json). Usage:
  python3 audio/reload_m16.py   -> audio/reload/m16_<event>.ogg (the events above) + credits
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import reload_pistol as K  # noqa: E402  (the foley kit)
from reload_pistol import build, ring, clack, body, burst, scrape, rustle, spring  # noqa: E402

# the voice: thin aluminium, a steel carrier, plastic furniture, the buffer spring (mode sets, Hz:
# rings sit 14-20 dB under the recorded clicks; each event shifts its set so no two share a chord)
MAG = [700, 1650, 2600, 3900, 5400]        # the aluminium magazine: hollow, thin-walled
RECV = [1100, 1750, 2900, 4300]            # the aluminium receiver
CATCH = [2000, 3100, 4700]                 # the magazine catch, the bolt catch
CARRIER = [1450, 2400, 3600, 5000]         # the steel bolt carrier
PLASTIC = 700
BUFFER = 1180                              # the buffer spring's twang
K.HIT.update({"m16_out": 0.0765, "m16_in": 0.072})


def release(kit, out, rng):
    # a sharp click: the button's karabiner-gate click, the catch freeing 3.5 ms later and the
    # magazine dropping off it, recorded; plastic under it
    y = build([(kit.click(out, "kara", 0.95, t60=0.06, hp=700, lp=7000, length=0.13, use="the release button's click"), 0.0, -3.0),
               (kit.click(out, "legs_k", 1.15, t60=0.03, hp=800, lp=7000, use="the catch letting go"), 0.0035, 0.0),
               (kit.click(out, "knob_d", 1.2, t60=0.025, hp=800, lp=7000, use="the catch's spring"), 0.008, -5.0),
               (kit.click(out, "legs_soft", 0.9, t60=0.025, hp=600, lp=6500, use="the magazine dropping off the catch"), 0.013, -5.0),
               (kit.click(out, "legs_e", 0.75, hp=900, lp=6000, length=0.07, use="the catch's spring ringing on"), 0.002, -17.0),
               (ring([1300] + CATCH, 0.045, rng, 0.07, tilt=1.0, shift=1.0), 0.0005, -20.0),
               (body(240, rng, 0.04), 0.0, -2.0),
               (clack(PLASTIC * 1.5, rng, 0.03, 0.06), 0.0, 0.0)])
    return y, 14.5


def out_(kit, out, rng):
    # the empty magazine falling straight down the well: aluminium on aluminium (the approach), then
    # its feed lips clearing the mouth and the hollow magazine rattling and knocking out of the well
    # for 120 ms (recorded clicks, knocks and a jingle), damped before the pouch at 0.46 s
    H = 0.0765
    y = build([(scrape(H + 0.002, 1400, 6000, rng, rate=350, rough=0.4, rise=0.7, fall=0.05), 0.0, -11.0),
               (kit.click(out, "legs_tick", 0.85, t60=0.06, hp=600, lp=7000, use="the feed lips clearing the well"), H, -3.0),
               (kit.click(out, "fence_c", 1.6, t60=0.06, hp=500, lp=7000, use="the hollow aluminium magazine knocking the well"), H + 0.001, -4.0),
               (kit.click(out, "pole", 1.3, t60=0.15, hp=250, lp=7000, use="the hollow magazine body striking the mouth"), H + 0.014, -4.0),
               (kit.click(out, "cage", 1.2, t60=0.12, hp=300, lp=7000, use="the aluminium receiver ringing"), H + 0.026, -6.0),
               (kit.click(out, "keys_a", 0.6, t60=0.25, hp=700, lp=6500, use="the follower and spring rattling"), H + 0.005, 0.0),
               (kit.click(out, "legs_cl3", 0.8, t60=0.3, hp=600, lp=6500, use="the magazine rattling out of the well"), H + 0.008, 2.0),
               (kit.click(out, "belt_rat", 0.8, t60=0.15, hp=500, lp=6500, use="the magazine clattering down the well"), H + 0.018, 0.0),
               (kit.click(out, "fence_b", 1.4, t60=0.08, hp=500, lp=7000, use="the magazine's body knocking the mouth"), H + 0.03, 0.0),
               (kit.click(out, "legs_cl4", 0.9, t60=0.1, hp=600, lp=6500, use="the magazine rattling clear"), H + 0.045, -1.0),
               (kit.click(out, "fence_a", 1.5, t60=0.07, hp=500, lp=7000, use="the magazine's base knocking the mouth"), H + 0.07, 0.0),
               (kit.click(out, "fence_d", 1.7, t60=0.05, hp=500, lp=7000, use="the magazine's base clearing the mouth"), H + 0.1, 0.0),
               (kit.click(out, "keys_b", 0.6, t60=0.1, hp=700, lp=6500, use="the follower rattling as it falls clear"), H + 0.078, -1.0),
               (kit.click(out, "legs_cl2", 0.8, t60=0.06, hp=600, lp=6500, use="the magazine rattling clear"), H + 0.09, -2.0),
               (ring(MAG[1:], 0.1, rng, 0.12, tilt=1.0, shift=1.0), H + 0.0005, -16.0),
               (body(200, rng, 0.05), H, -8.0),
               (spring(1100, 0.12, rng, 0.08, flutter=42, depth=0.5, bright=2.0), H + 0.004, -16.0)])
    t = K.np.arange(len(y)) / K.SR
    y = y * K.np.where(t < H + 0.118, 1.0, K.np.exp(-6.9078 * (t - H - 0.118) / 0.045))
    return y, 9.0, K.BRIGHT


def pouch(kit, out, rng):
    # an M1967 nylon pouch: the snap tab off its stud, nylon webbing, two aluminium magazines
    # knocking (90 / 150 ms) and rattling
    y = build([(kit.click(out, "jo_open", 0.7, t60=0.04, hp=700, lp=7000, use="the flap's snap tab pulled off its stud"), 0.006, -2.0),
               (kit.texture(out, "crunch", 1.0, hp=800, dur=0.34, use="nylon webbing"), 0.0, -1.0),
               (rustle(0.36, rng, 600, 6000, rate=150, rise=0.25), 0.0, -3.0),
               (body(180, rng, 0.1), 0.006, -1.0),
               (kit.click(out, "fence_c", 1.5, t60=0.07, hp=500, lp=7000, use="two aluminium magazines knocking"), 0.09, 0.0),
               (kit.click(out, "legs_clack", 0.6, t60=0.06, hp=500, lp=7000, use="two aluminium magazines knocking"), 0.091, -4.0),
               (ring(MAG, 0.07, rng, 0.09, tilt=1.0, shift=1.06), 0.0905, -18.0),
               (kit.click(out, "fence_d", 1.6, t60=0.06, hp=500, lp=7000, use="the magazines knocking again"), 0.15, 0.0),
               (kit.click(out, "legs_d", 0.7, t60=0.05, hp=500, lp=7000, use="the magazines knocking again"), 0.151, -6.0),
               (kit.click(out, "keys_b", 0.6, t60=0.12, hp=700, lp=6500, use="the magazines rattling"), 0.095, -2.0),
               (kit.click(out, "legs_cl4", 0.7, t60=0.1, hp=600, lp=6500, use="the magazines rattling against each other"), 0.1, -3.0)])
    return y, 8.0, K.BRIGHT


def in_(kit, out, rng):
    # the fresh magazine driven up the well (the approach), the catch snapping into its notch at
    # 72 ms with the palm and the receiver, and the tug against the catch 120 ms later
    H = 0.072
    T = H + 0.12                                       # the tug (m16.gd S_TUG - S_SEAT)
    y = build([(scrape(H, 1200, 5000, rng, rate=350, rough=0.4, rise=0.8, fall=0.03), 0.0, -12.0),
               (kit.click(out, "kara2", 0.9, t60=0.06, hp=700, lp=7000, use="the catch snapping into the notch"), H, 0.0),
               (kit.click(out, "fence_c", 1.7, t60=0.05, hp=500, lp=7000, use="the magazine knocking home in the well"), H + 0.001, -3.0),
               (burst(0.008, rng, hp=300, lp=3000), H, -6.0),                  # the palm
               (kit.click(out, "knob_b", 1.0, t60=0.05, hp=600, lp=7000, use="the magazine's body against the well"), H + 0.003, -3.0),
               (kit.click(out, "legs_d", 0.8, t60=0.05, hp=600, lp=7000, use="the catch's spring"), H + 0.007, -3.0),
               (kit.click(out, "legs_cl2", 0.8, t60=0.06, hp=600, lp=6500, use="the magazine rocking in the well"), H + 0.012, -3.0),
               (kit.click(out, "fence_d", 1.6, t60=0.05, hp=500, lp=7000, use="the magazine rocking in the well"), H + 0.03, -5.0),
               (kit.click(out, "keys_c", 0.55, t60=0.12, hp=700, lp=6500, use="the rounds settling in the magazine"), H + 0.008, -5.0),
               (kit.texture(out, "rounds", 0.7, hp=600, lp=4000, dur=0.14, use="the cartridges settling"), H + 0.03, -20.0),
               (body(190, rng, 0.06), H, -6.0),
               (ring(RECV, 0.06, rng, 0.08, tilt=1.05, shift=1.0), H + 0.0005, -16.0),
               (ring(CATCH, 0.05, rng, 0.06, tilt=1.05, shift=0.94), H + 0.001, -18.0),
               (kit.click(out, "legs_soft", 0.7, t60=0.05, hp=500, lp=6500, use="the tug against the catch"), T, -5.0),
               (kit.click(out, "knob_c", 1.1, t60=0.04, hp=500, lp=7000, use="the tug against the catch"), T + 0.002, -7.0),
               (kit.click(out, "fence_e", 1.5, t60=0.04, hp=500, lp=7000, use="the magazine against the catch"), T + 0.001, -8.0),
               (body(200, rng, 0.05), T, -12.0)])
    return y, 10.0, K.BRIGHT


def slap(kit, out, rng):
    # the heel of the palm on the bolt catch (0), the carrier's last few cm, the carrier slamming into
    # battery at 30 ms (m16.gd's S_HOME) as its own impact, the bolt rotating shut, the buffer
    # spring's short irregular twang. The palm at 0 is the main onset (fired at 0); the slam rises
    # >= 8 dB out of the bridge and lands within about 1-2 dB of it.
    S = 0.030
    y = build([(burst(0.01, rng, hp=250, lp=3000), 0.0, 0.0),                    # the heel of the palm
               (kit.texture(out, "snow", 1.6, hp=400, dur=0.03, use="the palm's skin"), 0.0, -8.0),
               (body(170, rng, 0.05), 0.0, -4.0),
               (kit.click(out, "legs_snap", 0.8, t60=0.03, hp=700, lp=7000, use="the bolt catch tripping"), 0.001, 0.0),
               (scrape(S - 0.004, 1500, 6000, rng, rate=450, rough=0.4, rise=0.6, fall=0.0), 0.004, -16.0),
               (kit.click(out, "legs_one", 0.8, t60=0.06, hp=600, lp=7000, use="the carrier striking the barrel extension"), S, -7.5),
               (kit.click(out, "lock_clunk", 1.15, t60=0.08, hp=400, use="the carrier slamming into battery"), S + 0.002, -8.0),
               (kit.click(out, "fence_c", 1.3, t60=0.06, hp=500, lp=7000, use="the aluminium receiver ringing"), S + 0.0005, -7.0),
               (kit.click(out, "knob_a", 0.9, t60=0.04, hp=600, lp=7000, use="the bolt rotating shut"), S + 0.008, -6.0),
               (kit.click(out, "legs_k", 0.8, t60=0.03, hp=600, lp=6500, use="the cam pin"), S + 0.015, -9.0),
               (ring(CARRIER, 0.06, rng, 0.08, tilt=1.0, shift=1.0), S + 0.0005, -16.0),
               (body(160, rng, 0.06), S, -7.0),
               (kit.click(out, "legs_cl2", 0.75, t60=0.06, hp=600, lp=6500, use="the carrier and buffer rattling"), S + 0.022, -4.0),
               (spring(BUFFER, 0.25, rng, 0.13, flutter=36, depth=0.6, bright=2.0), S + 0.002, -7.0)])
    return y, 10.0, K.BRIGHT


def pat(kit, out, rng):
    y = build([(burst(0.012, rng, hp=300, lp=3500), 0.0, -2.0),
               (kit.texture(out, "snow", 1.7, hp=500, dur=0.14, use="the palm on the ribbed handguard"), 0.001, -5.0),
               (clack(PLASTIC, rng, 0.03, 0.07), 0.0, -3.0),
               (body(190, rng, 0.07), 0.002, -3.0),
               (rustle(0.18, rng, 500, 4500, rate=120, rise=0.1), 0.0, -5.0),
               (kit.click(out, "keys_c", 0.4, t60=0.06, hp=900, lp=6000, use="the heat shields' faint rattle"), 0.003, -16.0)])
    return y, 11.5


def land(kit, out, rng):
    # the empty aluminium magazine: hollow and bright, a clatter, one bounce at 110 ms
    y = build([(kit.click(out, "thud", 1.2, t60=0.08, hp=120, use="the ground under the magazine"), 0.0, -2.0),
               (body(190, rng, 0.07), 0.0, -2.0),
               (kit.click(out, "pole", 2.0, t60=0.16, hp=400, lp=7000, use="the hollow aluminium body"), 0.0005, 0.0),
               (kit.click(out, "legs_snap", 0.75, t60=0.06, hp=600, lp=6500, use="the magazine's lips striking"), 0.001, -4.0),
               (kit.click(out, "fence_d", 1.5, t60=0.08, hp=500, lp=6500, use="the hollow magazine clattering"), 0.012, -3.0),
               (kit.click(out, "keys_a", 0.55, t60=0.16, hp=700, lp=6500, use="the follower and spring clattering"), 0.004, -1.0),
               (kit.click(out, "legs_cl2", 0.75, t60=0.08, hp=600, lp=6500, use="the hollow magazine clattering"), 0.03, -3.0),
               (spring(1100, 0.12, rng, 0.07, flutter=40, depth=0.5, bright=1.5), 0.004, -20.0),
               (kit.click(out, "thud", 1.6, t60=0.03, hp=200, use="the bounce"), 0.11, -10.0),
               (kit.click(out, "fence_c", 1.7, t60=0.05, hp=500, lp=6500, use="the bounce"), 0.1105, -7.0),
               (body(200, rng, 0.04), 0.11, -8.0)])
    return y, 10.0, K.BRIGHT


def landfull(kit, out, rng):
    # a part-loaded one: duller and heavier, the rounds shifting for 0.2 s, hardly a bounce
    y = build([(kit.click(out, "thud", 1.0, t60=0.09, hp=110, use="the ground under the magazine"), 0.0, 0.0),
               (body(160, rng, 0.09), 0.0, 1.0),
               (kit.click(out, "mdrop", 2.0, t60=0.06, hp=200, use="the loaded magazine's weight"), 0.0005, -4.0),
               (kit.click(out, "fence_e", 1.2, t60=0.06, hp=400, lp=6000, use="the aluminium magazine striking"), 0.001, -6.0),
               (kit.texture(out, "rounds", 0.78, hp=500, lp=3500, dur=0.24, use="the cartridges shifting inside"), 0.004, -9.0),
               (clack(PLASTIC * 1.4, rng, 0.03, 0.06), 0.0, -8.0)])
    return y, 11.5


SOUNDS = {
    "m16_release": release, "m16_out": out_, "m16_pouch": pouch, "m16_in": in_, "m16_slap": slap,
    "m16_pat": pat, "m16_land": land, "m16_landfull": landfull,
}


def main():
    only = set(sys.argv[1:]) or None
    K.main_for("reload_m16", SOUNDS, only)


if __name__ == "__main__":
    main()
