#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): every audio/reload/* file now comes from ElevenLabs takes, audio/reloads_el.py
(same names, lengths and main-hit offsets). Kept for reference (its event table documents each hit's offset);
running it would overwrite its gun's files with the old library build. (Other scripts may still import its kit.)

The AR-7's reload foley (scripts/reloads/rifle.gd), remade in the PS2 style (brief.md section B):
close-miked library foley, dry, clicky, louder and crisper than life, band-limited by audio/ps2.py
at the end. Built with the foley kit in audio/reload_pistol.py (see its header: recorded transients
carry every event, synthetic rings only under them, at most 6 dB of soft clip, levels set on the
mastered file).

The AR-7 (scripts/guns/rifle.gd) is an M14-pattern rifle: a forged, parkerised steel receiver in
a walnut stock, a ribbed steel 30-round magazine hooked onto a front catch and rocked back onto a
paddle latch, a heavy operating rod running with the bolt. Its README voice: cheap, tinny and
rattling: the lowest metal of the three guns, the ribbed magazine as a stick on a wire fence
(knocks with a tinny rattle), walnut knocks (a rotary knob's low knock), loose jingles.

  event           fired at (design s)  impact in file  what it is
  rifle_cloth     0.00                 0.000           the support hand leaving the handguard: a
                                                       sleeve swish, webbing crunch, a palm scuff, the
                                                       sling swivel's faint jingle. Dense.
  rifle_latch     0.27                 0.000           a sharp click: the paddle (SpaceJoe lock_1_close
                                                       -20 %), its spring (a knob detent, 5 ms), the
                                                       magazine shifting on the catch (14 ms).
  rifle_unhook    0.36                 0.000           rocked off the front catch (a seatbelt-latch
                                                       clack, 8 ms in), stripped down past the well:
                                                       the ribs knocking (fence knocks at 25 / 60 /
                                                       110 ms), a run of loose clicks, a jingle. Dense.
  rifle_pouch     0.66                 0.000           a canvas pouch: webbing, the flap's tab, two
                                                       magazines knocking at 55 / 125 ms (recorded
                                                       knocks, visible as their own events), rattling.
  rifle_hook      1.03 (hit 1.06)      0.030           the lug dragged up the well (a scrape under the
                                                       hit), the front catch's tick at 30 ms, the lug
                                                       seating, the thin magazine ringing on.
  rifle_seat      1.16 (hit 1.22)      0.060           rocked back onto the latch: the grind (under the
                                                       hit), the latch's clack (seatbelt buckle 3.919 s)
                                                       at 60 ms, the walnut, the receiver's knock, the
                                                       magazine and rod rattling.
  rifle_seathard  1.16 (hit 1.22)      0.060           the same onto a closed bolt: a harder palm, the
                                                       top round against the bolt face and rattling.
  rifle_pull      1.53 (hit 1.56)      0.030           empty: the handle hooked (0), drawn back (a
                                                       scrape), the bolt lock dropping at 30 ms (a double
                                                       click, a ratchet pawl) and 35 ms of the rod's
                                                       recorded rattle, damped together so it is done
                                                       before the rod slams home 45 ms later (t20 35 ms,
                                                       about -45 dB re rifle_home's peak at its hit).
  rifle_home      1.58 (hit 1.605)     0.025           the last of the run (under the hit), the bolt's
                                                       face striking (a click) and the door-lock clunk
                                                       3 ms later, the receiver ringing (a struck wire
                                                       cage), the handle, the bolt turning shut 12 ms
                                                       later, the walnut, the rod's spring, a jingle.
  rifle_pat       1.92 / 1.68          0.000           the hand slapped back onto the walnut: a palm, a
                                                       snow crunch as skin, a recorded wooden knock.
  rifle_land      3D (drop + 0.45 s)   0.000           the empty magazine: the thud, the tinny ribbed
                                                       strike (a fence knock), its lips, the follower's
                                                       jingle, one bounce at 95 ms.
  rifle_landfull  3D                   0.000           part-loaded: heavier and darker than the pistol's
                                                       (a dropped-metal thump, the ribbed steel's dull
                                                       clang, the rounds shifting lower); no bounce.

(audio/reloads.py once wrote rifle_release / out / in / rack, and the old set had rifle_drop: no
script plays any of them, so they are not written.)

Sync: rifle.gd fires hook, seat/seathard, pull and home 30 / 60 / 30 / 25 ms before their frames
(_snd's hit_at); each impact is built at exactly that offset (measured on the mastered files: see
the report).

Targets missed on purpose: as in audio/reload_pistol.py's header (band shares weighed on the middle
of the file; recorded clusters read as "echo bumps"; hand events start on a contact). rifle_pull,
rifle_unhook and rifle_seathard use the kit's BRIGHT voicing (their level needs it).

Sources (lib/, credited per output in audio/credits/reload_rifle.json). Usage:
  python3 audio/reload_rifle.py   -> audio/reload/rifle_<event>.ogg (the events above) + credits
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import reload_pistol as K  # noqa: E402  (the foley kit)
from reload_pistol import build, ring, clack, body, burst, scrape, rustle, spring  # noqa: E402

# the voice: forged steel in walnut, a thin ribbed steel magazine, a heavy rod (mode sets, Hz: rings
# sit 14-20 dB under the recorded clicks; each event shifts its set so no two share a chord)
RECV = [820, 1290, 1960, 2900, 4100]      # the receiver and bolt, heard through the stock
MAG = [1150, 1820, 2700, 3900, 5300]      # the ribbed steel magazine (tinny)
LATCH = [1500, 2300, 3600, 5200]          # the latch paddle, the front catch, the bolt lock
WOOD = 260                                 # walnut
K.HIT.update({"rifle_hook": 0.03, "rifle_seat": 0.06, "rifle_seathard": 0.06, "rifle_pull": 0.03,
              "rifle_home": 0.025})


def cloth(kit, out, rng):
    y = build([(kit.texture(out, "swish", 0.75, hp=300, lp=5000, dur=0.24, use="the sleeve moving"), 0.0, -2.0),
               (kit.texture(out, "crunch", 1.1, hp=900, dur=0.3, use="the sling and webbing"), 0.004, -3.0),
               (kit.texture(out, "snow", 1.3, hp=500, dur=0.3, use="the palm scuffing off the handguard"), 0.012, -4.0),
               (rustle(0.32, rng, 600, 6000, rate=160, rise=0.3), 0.0, -4.0),
               (scrape(0.16, 300, 2400, rng, rate=200, rough=0.5, rise=0.3, fall=0.5), 0.01, -6.0),
               (kit.click(out, "keys_b", 0.45, t60=0.08, hp=800, lp=6000, use="the sling swivel jingling"), 0.03, -14.0),
               (body(170, rng, 0.12), 0.006, 0.0)])
    return y, 8.0


def latch(kit, out, rng):
    # a sharp click: the paddle's latch click, its spring snapping 5 ms later and the magazine
    # shifting on the catch, recorded; walnut under it
    y = build([(kit.click(out, "jo_close", 0.8, t60=0.06, hp=700, lp=7000, length=0.12, use="the latch paddle's click"), 0.0, -2.0),
               (kit.click(out, "knob_c", 1.1, t60=0.03, hp=800, lp=7000, use="the paddle's spring snapping"), 0.005, -1.0),
               (kit.click(out, "legs_soft", 0.75, t60=0.025, hp=600, lp=6000, use="the magazine shifting on the catch"), 0.014, -9.0),
               (kit.click(out, "legs_e", 0.6, hp=900, lp=6000, length=0.06, use="the paddle's spring ringing on"), 0.002, -17.0),
               (ring(LATCH, 0.05, rng, 0.07, tilt=1.0, shift=1.0), 0.0005, -20.0),
               (body(240, rng, 0.04), 0.0, -6.0),
               (clack(WOOD * 2.2, rng, 0.025, 0.05), 0.0, -7.0)])
    return y, 14.5


def unhook(kit, out, rng):
    # rocked forward off the front catch (8 ms in), then stripped down past the well: its ribs
    # knocking the edges (a stick on a wire fence, pitched up), the loose magazine rattling
    y = build([(scrape(0.008, 800, 3000, rng, rate=300, rough=0.4, rise=0.5, fall=0.0), 0.0, -14.0),
               (kit.click(out, "belt_latch", 0.6, t60=0.06, hp=400, lp=7000, use="the magazine rocked off its front catch"), 0.008, -1.0),
               (body(200, rng, 0.1), 0.008, -1.0),
               (clack(WOOD, rng, 0.04, 0.08), 0.008, -8.0),
               (ring(MAG, 0.08, rng, 0.1, tilt=1.0, shift=0.97), 0.0085, -16.0),
               (kit.click(out, "fence_a", 1.25, t60=0.12, hp=500, lp=7000, use="the ribbed magazine knocking past the well"), 0.025, 0.0),
               (scrape(0.15, 700, 3500, rng, rate=260, rough=0.6, rise=0.15, fall=0.6, ribs=0.009), 0.025, -6.0),
               (kit.click(out, "fence_b", 1.35, t60=0.1, hp=500, lp=7000, use="the ribs striking the well's edge"), 0.06, -1.0),
               (kit.click(out, "legs_cl3", 0.7, t60=0.12, hp=600, lp=6500, use="the loose magazine rattling down the well"), 0.04, -1.0),
               (kit.click(out, "fence_d", 1.5, t60=0.06, hp=500, lp=7000, use="the magazine's base clearing the well"), 0.11, -3.0),
               (kit.click(out, "keys_a", 0.5, t60=0.12, hp=700, lp=6000, use="the loose magazine rattling"), 0.03, -3.0)])
    return y, 9.0, K.BRIGHT


def pouch(kit, out, rng):
    # a canvas pouch: webbing, the flap, two steel magazines knocking (55 / 125 ms) and rattling
    y = build([(kit.texture(out, "crunch", 0.9, hp=800, dur=0.34, use="the canvas pouch"), 0.0, -2.0),
               (rustle(0.34, rng, 600, 6000, rate=150, rise=0.25), 0.0, -4.0),
               (body(170, rng, 0.12), 0.004, -2.0),
               (kit.click(out, "belt_tab", 0.75, t60=0.04, hp=400, lp=7000, use="the flap's tab"), 0.008, -8.0),
               (kit.click(out, "fence_c", 1.1, t60=0.06, hp=400, lp=7000, use="two magazines knocking"), 0.055, 0.0),
               (kit.click(out, "legs_clack", 0.55, t60=0.06, hp=400, lp=7000, use="two magazines knocking"), 0.056, -4.0),
               (ring(MAG, 0.06, rng, 0.08, tilt=1.0, shift=1.03), 0.0555, -18.0),
               (kit.click(out, "fence_d", 1.2, t60=0.06, hp=400, lp=7000, use="the magazines knocking again"), 0.125, 0.0),
               (kit.click(out, "belt_clack", 0.6, t60=0.05, hp=400, lp=7000, use="the magazines knocking again"), 0.126, -6.0),
               (kit.click(out, "keys_b", 0.55, t60=0.12, hp=700, lp=6000, use="the magazines rattling"), 0.06, -3.0),
               (kit.click(out, "legs_cl4", 0.65, t60=0.12, hp=600, lp=6500, use="the magazines rattling against each other"), 0.07, -3.0)])
    return y, 8.0


def hook(kit, out, rng):
    H = 0.030
    y = build([(scrape(H, 900, 4000, rng, rate=300, rough=0.4, rise=0.8, fall=0.05), 0.0, -19.0),
               (kit.click(out, "legs_tick", 0.8, t60=0.05, hp=600, lp=7000, use="the front catch over the lug"), H, 0.0),
               (kit.click(out, "knob_a", 0.8, t60=0.04, hp=500, lp=7000, use="the magazine's lug seating"), H + 0.003, -4.0),
               (kit.click(out, "legs_soft", 0.7, t60=0.03, hp=500, lp=6000, use="the magazine swinging on the catch"), H + 0.012, -10.0),
               (ring(LATCH, 0.05, rng, 0.07, tilt=1.0, shift=1.08), H + 0.0005, -18.0),
               (ring(MAG, 0.05, rng, 0.07, shift=1.0), H + 0.001, -20.0),
               (kit.click(out, "legs_e", 0.7, hp=900, lp=6000, length=0.09, use="the magazine's thin steel ringing on"), H + 0.002, -15.0),
               (rustle(0.16, rng, 500, 3500, rate=120, rise=0.15), 0.0, -14.0),
               (body(210, rng, 0.06), H, -8.0)])
    return y, 12.0


def _seat(kit, out, rng, hard):
    H = 0.060
    lay = [(scrape(H, 700, 3500, rng, rate=320, rough=0.4, rise=0.7, fall=0.05, ribs=0.012), 0.0, -19.0),
           (kit.click(out, "belt_clack", 0.95, t60=0.06, hp=700, lp=7000, use="the latch's clack"), H, 0.0),
           (kit.click(out, "knob_lo", 1.3, t60=0.05, hp=150, use="the walnut stock taking the knock"), H + 0.0005, -4.0),
           (kit.click(out, "legs_d", 0.7, t60=0.05, hp=500, lp=7000, use="the latch's spring"), H + 0.003, -5.0),
           (kit.click(out, "fence_c", 1.0, t60=0.06, hp=400, lp=7000, use="the receiver taking the knock"), H + 0.001, -3.0),
           (kit.click(out, "legs_cl1", 0.7, t60=0.08, hp=600, lp=6500, length=0.055, use="the magazine and rod rattling"), H + 0.008, -3.0),
           (kit.click(out, "fence_d", 1.1, t60=0.05, hp=500, lp=7000, use="the magazine body knocking the receiver"), H + 0.018, -5.0),
           (ring(RECV[1:], 0.06, rng, 0.08, tilt=1.1, shift=1.0), H + 0.0005, -16.0),
           (clack(WOOD, rng, 0.03, 0.06), H, -6.0),
           (body(180, rng, 0.05), H, -8.0),
           (kit.click(out, "keys_b", 0.45, t60=0.1, hp=700, lp=6000, length=0.045, use="the magazine's loose rattle"), H + 0.01, -6.0)]
    if hard:
        lay += [(burst(0.01, rng, hp=400, lp=3500), H, -4.0),                  # the palm
                (body(150, rng, 0.06), H, -13.0),
                (kit.click(out, "legs_cl2", 0.7, t60=0.06, hp=600, lp=6500, use="the round rattling against the bolt face"), H + 0.012, -1.0),
                (kit.click(out, "legs_one", 0.9, t60=0.04, hp=700, lp=7000, use="the top round against the bolt face"), H + 0.006, -6.0),
                (kit.click(out, "fence_c", 1.5, t60=0.04, hp=600, lp=7000, use="the round and the bolt face"), H + 0.006, -4.0)]
    return build(lay), 10.0


def seat(kit, out, rng):
    return _seat(kit, out, rng, False)


def seathard(kit, out, rng):
    y, crest = _seat(kit, out, rng, True)
    return y, crest, K.BRIGHT


def pull(kit, out, rng):
    # short: the rod flies home 45 ms after the hit, so the pull is over by then (t20 within 40 ms):
    # the handle hooked (0), drawn back (a scrape, under the hit), the bolt lock dropping at 30 ms
    # (a double click) and the rod's 35 ms of rattle against its stop, all recorded clicks
    H = 0.030
    y = build([(clack(WOOD * 3, rng, 0.015, 0.03), 0.0, -14.0),
               (kit.click(out, "legs_lever", 0.9, t60=0.02, hp=500, lp=7000, use="the fingers hooking the handle"), 0.0, -12.0),
               (scrape(H - 0.006, 1000, 4500, rng, rate=350, rough=0.4, rise=0.8, fall=0.05), 0.004, -15.0),
               (kit.click(out, "legs_dbl", 0.85, t60=0.02, hp=600, lp=7000, use="the bolt lock dropping"), H, -2.0),
               (kit.click(out, "fence_c", 1.6, t60=0.02, hp=500, lp=7000, use="the rod knocking its stop"), H + 0.001, -2.0),
               (kit.click(out, "ratchet", 0.45, t60=0.02, hp=600, lp=6500, use="the bolt lock's pawl"), H + 0.003, -3.0),
               (kit.click(out, "legs_cl3", 1.05, t60=0.02, hp=600, lp=6000, use="the rod rattling at the end of its stroke"), H + 0.004, -1.0),
               (kit.click(out, "keys_c", 0.6, t60=0.02, hp=900, lp=6000, use="the rod rattling at the end of its stroke"), H + 0.006, -4.0),
               (kit.click(out, "knob_a", 1.0, t60=0.02, hp=600, lp=7000, use="the rod rattling at the end of its stroke"), H + 0.011, -3.0),
               (kit.click(out, "legs_f", 0.7, t60=0.015, hp=600, lp=6000, use="the rod rattling at the end of its stroke"), H + 0.019, -4.0),
               (kit.click(out, "legs_soft", 0.8, t60=0.015, hp=600, lp=6000, use="the rod rattling at the end of its stroke"), H + 0.026, -6.0),
               (ring(LATCH, 0.025, rng, 0.04, tilt=1.0, shift=0.93), H + 0.0005, -20.0),
               (body(230, rng, 0.03), H, -5.0),
               (clack(WOOD * 2, rng, 0.02, 0.04), H, -6.0)])
    # the rod's rattle stops dead when it is let go: the layers damp together after 35 ms
    t = K.np.arange(len(y)) / K.SR
    y = y * K.np.where(t < H + 0.035, 1.0, K.np.exp(-6.9078 * (t - H - 0.035) / 0.028))
    return y, 9.0, K.BRIGHT


def home(kit, out, rng):
    H = 0.025
    y = build([(scrape(H, 700, 3800, rng, rate=400, rough=0.4, rise=0.9, fall=0.0), 0.0, -22.0),
               (kit.click(out, "legs_one", 0.8, t60=0.06, hp=600, lp=7000, use="the bolt's face striking the barrel"), H, 0.0),
               (kit.click(out, "lock_clunk", 1.0, t60=0.08, hp=400, use="the bolt and rod slamming home"), H + 0.003, -2.0),
               (kit.click(out, "cage2", 1.3, t60=0.1, hp=400, lp=7000, use="the receiver ringing"), H + 0.0005, -8.0),
               (kit.click(out, "legs_e", 0.6, t60=0.08, hp=800, lp=7000, use="the handle against its stop"), H + 0.002, -8.0),
               (kit.click(out, "legs_one", 0.85, t60=0.04, hp=700, lp=7000, use="the bolt turning shut"), H + 0.012, -6.0),
               (ring(RECV[1:], 0.07, rng, 0.09, tilt=1.1, shift=1.04), H + 0.0005, -18.0),
               (clack(WOOD, rng, 0.04, 0.08), H, -5.0),
               (body(170, rng, 0.08), H, -5.0),
               (spring(520, 0.16, rng, 0.1, flutter=28, depth=0.5, bright=2.0), H + 0.002, -16.0),
               (kit.click(out, "keys_b", 0.5, t60=0.06, hp=700, lp=6000, use="the loose rattle of a cheap rifle"), H + 0.01, -14.0)])
    return y, 12.0


def pat(kit, out, rng):
    y = build([(burst(0.012, rng, hp=300, lp=3500), 0.0, -2.0),
               (kit.texture(out, "snow", 1.5, hp=400, dur=0.16, use="the palm on the walnut"), 0.001, -4.0),
               (kit.click(out, "knob_lo", 1.6, t60=0.05, hp=150, use="the walnut handguard knocking"), 0.001, -3.0),
               (clack(WOOD * 1.4, rng, 0.04, 0.08), 0.0, -6.0),
               (body(180, rng, 0.08), 0.002, -6.0),
               (rustle(0.2, rng, 500, 3500, rate=120, rise=0.1), 0.0, -6.0),
               (ring(RECV[1:], 0.04, rng, 0.06, shift=0.92), 0.003, -22.0)])
    return y, 12.0


def land(kit, out, rng):
    # the empty steel magazine: thin ribbed steel, tinny; one bounce at 95 ms
    y = build([(kit.click(out, "thud", 1.1, t60=0.09, hp=120, use="the ground under the magazine"), 0.0, 0.0),
               (body(170, rng, 0.08), 0.0, 0.0),
               (kit.click(out, "fence_c", 1.15, t60=0.14, hp=400, lp=7000, use="the tinny ribbed magazine striking"), 0.0005, -2.0),
               (kit.click(out, "belt_clack", 0.55, t60=0.06, hp=400, lp=7000, use="the magazine's lips striking"), 0.001, -5.0),
               (kit.click(out, "keys_a", 0.45, t60=0.15, hp=700, lp=6000, use="the follower rattling"), 0.006, -10.0),
               (spring(1250, 0.12, rng, 0.07, flutter=40, depth=0.5, bright=1.5), 0.004, -20.0),
               (kit.click(out, "thud", 1.5, t60=0.03, hp=200, use="the bounce"), 0.095, -10.0),
               (kit.click(out, "fence_e", 1.3, t60=0.04, hp=400, lp=6000, use="the bounce"), 0.0955, -12.0),
               (body(190, rng, 0.04), 0.095, -6.0)])
    return y, 10.5


def landfull(kit, out, rng):
    # a part-loaded one: heavier, the rounds shifting for 0.2 s, no bounce
    y = build([(kit.click(out, "thud", 0.95, t60=0.09, hp=110, use="the ground under the magazine"), 0.0, 0.0),
               (body(140, rng, 0.1), 0.0, 3.0),
               (kit.click(out, "mdrop", 1.2, t60=0.08, hp=150, use="the loaded magazine's weight"), 0.0005, -2.0),
               (kit.click(out, "fence_c", 0.8, t60=0.06, hp=300, lp=5000, use="the ribbed steel magazine's dull clang"), 0.002, -6.0),
               (kit.click(out, "legs_clack", 0.5, t60=0.06, hp=400, lp=6000, use="the steel magazine striking"), 0.001, -7.0),
               (kit.texture(out, "rounds", 0.62, hp=400, lp=3000, dur=0.24, use="the cartridges shifting inside"), 0.005, -9.0),
               (kit.click(out, "fence_e", 0.9, t60=0.06, hp=400, lp=5000, use="the ribbed steel rattling"), 0.012, -12.0)])
    return y, 11.0


SOUNDS = {
    "rifle_cloth": cloth, "rifle_latch": latch, "rifle_unhook": unhook, "rifle_pouch": pouch,
    "rifle_hook": hook, "rifle_seat": seat, "rifle_seathard": seathard, "rifle_pull": pull,
    "rifle_home": home, "rifle_pat": pat, "rifle_land": land, "rifle_landfull": landfull,
}


def main():
    only = set(sys.argv[1:]) or None
    K.main_for("reload_rifle", SOUNDS, only)


if __name__ == "__main__":
    main()
