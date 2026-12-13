#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): every audio/reload/* file now comes from ElevenLabs takes, audio/reloads_el.py
(same names, lengths and main-hit offsets). Kept for reference (its event table documents each hit's offset);
running it would overwrite its gun's files with the old library build. (Other scripts may still import its kit.)

The SAWBLADE CROSSBOW's sounds, remade in the PS2 style (brief.md sections A, B, C and F): its reload
foley (scripts/reloads/sawbow.gd), its shot (the gun's "snd", scripts/weapon_rig.gd and avatar.gd),
and the flying blade (scripts/sawblade.gd: the whirr loop, the cut, the ricochet clang).
Library recordings (sources below) carry the strikes, rings, the snow, the squeals and the gore,
pitched by varispeed as the era's samplers did; synthesis does the friction, the struck bodies, the
string and the spinning blade. Every file is mono, dry (the game's Spu bus adds the room) and written
UNMASTERED (48 kHz Ogg); audio/ps2.py masters them at the end (22.05 kHz store; sawbow_fire 24 kHz as
a gun). Levels follow the mix rule against the file each replaces (ps2fx.match_ref on the mastered
preview; stirrup, hook, latch and fire are E1: their old files were bass-heavy).

The reload (design seconds of the 1.85 s run-dry reload; `_snd(r, ev, s, s_hit, hit_at, vol)`):
  sawbow_stirrup  0.25, at 0, -2 dB, jolt. The crossbow set down muzzle first: the bent steel stirrup
                  knocking on frozen ground AT the jolt (the main onset, 2.5 ms in) with a grit scuff
                  under it, then the boot stepping into it and pinning it at 55 ms (a snow crunch
                  recording pitched 0.8 over a dull boot thud and a steel tick, 4-5 dB under the knock),
                  the stock's wood creaking under the weight (stick-slip pulses). About -32 dB re its
                  peak by the hook (0.14 s later), fading out by 0.18 s.
  sawbow_hook     0.39, at 0, -6 dB. Both gloved hands taking the string: a short leather grab, and the
                  taut string thrumming under the fingers (a damped 150 Hz string with its harmonics).
                  Front-loaded: the draw starts 40 ms later, so the grab is a dense ~50 ms block easing
                  off by 75 ms (it overlaps the draw's first 20-30 ms) and the thrum dies under the draw
                  (-17 dB re peak at 80 ms, -29 by 100 ms); the hand row's 0.15 s minimum is that quiet
                  tail. A 400 ms
                  Mmax reference (Lbar -16.5) on a ~50 ms event needs the dense block: it cannot be
                  shorter and still reach its level inside the peak window.
  sawbow_draw     0.43, at 0, -4 dB. The 0.59 s deadlift: the steel limbs groaning in their pockets
                  (a door-hinge squeal recording pitched 0.85, a rising stick-slip creak), the string
                  rasping over the stoppers and through the rails, a stutter mid-pull. The loudest
                  reference of all the reload events (Mmax -9.4, brief B: "the hardest"): the groan holds
                  dense for 0.5 s (crest100 at the dense end); it fades into the latch.
  sawbow_latch    1.02, at 0, 0 dB, jolt. The string reaching the latch: the claws snapping up round
                  it (a heavy steel CLACK: a door-lock clunk and a damped anvil strike over a low-mid
                  body), the anti-dry-fire tail ticking at 30 ms, the string settling into its V (a low
                  thrum, 50 ms).
  sawbow_grab     1.18, impact 0.06 s in (lands 1.24), -5 dB. A blade drawn from the thigh sheath:
                  steel sliding out of the kydex (0-55 ms, a rising scrape), then at 60 ms it clears
                  and rings: a struck saw-disc (an anvil strike at its own pitch for the blade's ring, plus
                  disc modes and the hand's leather thud), held ~0.3 s, fading under the lay.
  sawbow_lay      1.47, at 0, -4 dB. The blade laid flat on the deck's brass pads: a small sharp tick
                  and a thin, quick ring. The quiet end of the row (Mmax -21.9, a spike): sharp.
  sawbow_home     1.50, impact 0.12 s in (lands 1.62), -1 dB, jolt. Slid back under the retainer: a
                  bright steel scrape (0-0.11 s) with the roller riding up the edge at 70 ms, then the
                  rim onto the pusher's lip at 120 ms (a heavy clack: door-lock clunk pitched 1.15 plus
                  struck modes), the anti-dry-fire feeler clicking up at 135 ms.
  (sawbow_seat, the old ratchet-and-clunk, is played by nothing since the reload was redone: not
  written; its stale file is removed.)

The weapon and the blade:
  sawbow_fire     the shot (local player Sfx.play 0/+3 dB pitch_var 0.07; teammates play3d +2 dB to
                  90 m). Brief A row: the string slap (a bowstring twang recording pitched x2.2, its
                  transient and the first 0.1 s of the tone), the steel limbs thwacking forward into
                  their stops (a pole strike pitched 0.8 plus the stock's knock), the blade leaving the
                  rail with a whoosh (a sword swipe recording) and a short ring off it. E1 (old: a 70 Hz
                  thump).
  sawbow_whirr    the flying blade, a LOOP (3D -2 dB, 30 m, looped by sawblade.gd while it flies): a
                  1.20 s cyclic render (30 x 40 ms; every partial and modulation has a whole number of
                  cycles in it, the noise is generated cyclically): the teeth chopping the air (24 teeth,
                  a 1180 Hz tooth whine with harmonics and two inharmonic disc partials), the disc's
                  wobble (a steady 2.5 Hz sway and the 49 Hz rotation flutter), air hiss, a little grit
                  for the Vorbis seam (brief F). No decay: the old file decayed 9.5 dB and pulsed.
  sawbow_cut      through a zombie (3D +2 dB, pitch 1 +-0.12, 35 m): a wet impact (watermelon hit), then
                  ~170 ms of sustained tearing (the stab recording's wet rip, the teeth bogging down: a
                  tooth-rate chopped grind falling 230 -> 120 Hz under a falling whine), a bone crack
                  (spaghetti snapping, pitched 0.6) at 40 ms. Brief C: 100-200 ms of tearing to reach
                  the dense reference (Mmax -11.1).
  sawbow_clang    off metal or a ricochet (3D -2 dB at pitch 1.15, 0 dB at 1.0, 40 m): a hard strike
                  (pole strike pitched 1.6) into a ringing steel disc that HOLDS (anvil strike pitched
                  1.45, disc modes from 2.15 kHz and the plate's low mode at 1.21 kHz, t60 1-1.6 s, pairs
                  a few Hz apart beating as the disc wobbles, the hub's low knock),
                  sparks of grit at the strike, faded along its decay to end at 1.1 s. Brief C: the
                  loudest event after the explosion (Mmax -7.9), so dense: crest100 6-9.

Sources (lib/, credited in audio/credits/reload_sawbow.json): "Deep twang of loose bow string" (PD),
Gravity Sound "Metal pole hit" and "Sword swipe", "Jump into snow", "Tight door lock",
"Watermelon hit", "Stab damage monster" (CC BY 4.0), WWS "Blacksmith's anvil" (CC BY 4.0),
"Squeaky door" (PD), "Breaking spaghetti" (PD).

Targets missed on purpose: see REASONS (python3 audio/reload_sawbow.py --why).
Usage: python3 audio/reload_sawbow.py [names...]   (no names: all eleven)
"""
import os
import sys
import warnings

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import numpy as np  # noqa: E402
import ps2fx as fx  # noqa: E402
# the building blocks are this gun-family's own (audio/reload_rpg.py, same owner): src() credits
# every recording to the file it went into
from reload_rpg import SR, src, damp, knock, tick, friction, shape, mix, finalize, era_eq  # noqa: E402

GEN = "reload_sawbow"
OUT = os.path.join(HERE, "reload")
NAMES = ["sawbow_stirrup", "sawbow_hook", "sawbow_draw", "sawbow_latch", "sawbow_grab", "sawbow_lay",
         "sawbow_home", "sawbow_fire", "sawbow_whirr", "sawbow_cut", "sawbow_clang"]
RETIRED = ["sawbow_seat"]                 # nothing plays it any more
HIT = {"sawbow_grab": 0.06, "sawbow_home": 0.12}
LEAD = {"sawbow_latch", "sawbow_fire", "sawbow_cut", "sawbow_clang", "sawbow_lay", "sawbow_stirrup", "sawbow_hook"}
LEAD_S = 0.0025
# where tail_out's exponential end may take over (dB re peak; default -30): rings and long decays fade
# on their own first, so they end without a knee (brief 4.3)
FROM = {"sawbow_clang": -50.0, "sawbow_cut": -42.0, "sawbow_fire": -45.0,
        "sawbow_lay": -45.0, "sawbow_grab": -45.0, "sawbow_home": -42.0, "sawbow_stirrup": -45.0, "sawbow_hook": -45.0}
AIM = {"sawbow_grab": -1.5, "sawbow_fire": 0.8, "sawbow_lay": -1.0}
BODY_DB = -4.0
WHIRR_LEN = 1.2                           # s: 30 x 40 ms, as the old loop

REASONS = {
    "sawbow_draw": "t20/tail40 longer than the hand row: the draw is 0.59 s of continuous strain and the "
                   "reference is the loudest reload event (Mmax -9.4), reachable only dense (brief B).",
    "sawbow_grab": "attack 61 ms (hand row 5-30): the ring's hit is at 60 ms by the script (hit_at 0.06), "
                   "the slide before it is the approach; t20 ~210 ms: the ring held for the dense reference "
                   "(Mmax -14.7); >6k under 1 %: a 0.9-1.3 kHz blade ring.",
    "sawbow_lay": "crest100 ~15 (row 8-13) and t20 ~31 ms (row 40-150): the reference is a spike (Mmax -21.9 at "
                  "peak -1.0), and brief B's quiet end asks for exactly that (crest at the top, t20 15-40 ms); "
                  "250-2k ~67 % (45-65, marginal): the blade's 1.9 kHz ring, left to fade naturally.",
    "sawbow_latch": "attack 5.6 ms at the hit / t20 76 ms: the clunk recording peaks a few ms after its onset.",
    "sawbow_home": "t20 84 ms (row 15-70): the clack's steel ring, kept short of the next beat.",
    "sawbow_hook": "attack ~4.4 ms (5-30): front-loaded so it is gone under the draw 40 ms later (brief B: no "
                   "longer than the gap to the next beat), a dense grab with no swell; >6k ~0.8 % (1-6): gloves on "
                   "a string have no air.",
    "sawbow_stirrup": "attack ~3.4 ms (5-30): the stirrup's steel knock on frozen ground leads, a strike at the "
                      "jolt (the main onset); the boot pinning it 55 ms later is a second, quieter onset; 'dry' "
                      "FAIL: the stock's last creak pulse (~115 ms, -25 dB) reads as an echo bump.",
    "sawbow_fire": "attack 3.6 ms (gun row <= 2): the twang recording's slap peaks 2-3 ms after its onset; "
                   "2-6k ~34 % (row 12-30) and >6k < 1 %: the string's bright slap and the blade's ring "
                   "carry the crossbow's identity at 1-4 kHz, where the brief puts identity.",
    "sawbow_clang": "attack ~4-5 ms (<= 2): the pole strike peaks after its onset; 80-250 ~4.4 % and >6k ~2 %: "
                    "the ring's energy dominates any body or spark layer that keeps crest100 6-9.",
    "sawbow_cut": "80-250 ~8 % (10-25), 250-2k ~61 % (40-60) and crest100 ~7 (8-12): the dense tear needed for "
                  "the reference (Mmax -11.1, brief C) holds the mids and outweighs the meat thump.",
}


def string(f0, dur, t60, rng, harm=(1, .5, .33, .2, .12)):
    """A taut string: decaying harmonics with a little inharmonicity."""
    fr = [f0 * k * (1 + 0.0008 * k * k) for k in range(1, len(harm) + 1)]
    return fx.partials(fr, list(harm), [t60 / (1 + 0.4 * k) for k in range(len(harm))], dur, SR, rng)


def creak(rng, dur, r0, r1, lo=250, hi=2200, res=((420, 6, 4), (980, 7, 3), (1650, 8, 0))):
    """Steel or wood under load: stick-slip pulses at a rising rate (r0 -> r1 per s) through resonances."""
    n = fx.n_(dur, SR)
    ph = np.cumsum(np.geomspace(r0, r1, n)) / SR
    p = np.diff(np.floor(ph), prepend=0) > 0
    pulses = p * rng.uniform(0.4, 1.0, n)
    y = fx.bandpass(pulses, SR, lo, hi, 2)
    y = y + sum(fx.resonator(y, SR, f, q) * fx.undb(g) for f, q, g in res)
    return y / (np.abs(y).max() + 1e-12)


# ------------------------------------------------------------------ the reload

def stirrup(cr, rng):
    o = "sawbow_stirrup"
    scuff = friction(rng, 0.03, 400, 5000, 600, 0.6, 0.5) * shape([(0, 1), (0.03, 0)], 0.03, "exp")
    bt = 0.09                                           # the stirrup's ring (t60 of its lowest mode)
    bar = knock(rng, [520, 1144, 1924, 2912, 4108], [bt, bt * .8, bt * .65, bt * .5, bt * .35], [.7, .8, .8, .6, .4],
                exc_ms=0.4)
    gnd = knock(rng, [140, 260], [0.05, 0.04], [1, .6], exc_ms=3, lp=1200)
    snow = src(cr, "jump_into_snow_gs", o, "the boot in the stirrup, on snow", 0.02, 0.18, 0.8, hp=200)
    snow = damp(snow, 0.12)
    boot = knock(rng, [180, 380, 760], [0.05, 0.04, 0.03], [1, .7, .4], exc_ms=3, lp=2500)
    tk = knock(rng, [1020, 2240], [0.05, 0.04], [1, .5], exc_ms=0.4)
    crk = creak(rng, 0.09, 45, 70, res=((520, 6, 4), (1250, 7, 2))) * shape([(0, 0), (0.02, 1), (0.09, 0)], 0.09)
    y = mix([(bar, 0, 0), (gnd, 0, -16), (scuff, 0, -6), (snow, 0.05, 0), (boot, 0.055, -20),
             (tk, 0.057, -16), (crk, 0.06, -19)])
    return era_eq(y, 80, None, 0)


def hook(cr, rng):
    d = 0.24
    gl = 0.1                                            # the grab: a dense ~50 ms of leather on the string,
    glove = friction(rng, gl, 300, 4000, 300, 0.3, 1.0, res=[(1100, 4, 7), (2400, 5, 0)])    # easing off
    glove = glove * shape([(0, 0.08), (0.009, 1), (0.035, 0.9), (0.05, 0.4), (0.062, 0.12), (0.095, 0.002),
                           (gl, 0)], gl, "exp")
    slap = knock(rng, [520, 1200, 2300], [0.03, 0.025, 0.02], [1, .8, .6], exc_ms=1.2, lp=6000)
    thr = string(150, d, 0.25, rng, (1, .8, .6, .5, .4, .3)) * shape([(0, 0), (0.006, 1), (0.04, 0.35), (0.08, 0.1),
                                                                       (d, 0)], d)
    y = mix([(glove, 0, 0), (slap, 0.012, -8), (thr, 0.012, -12)])
    return era_eq(y, 100, None, 2)


def draw(cr, rng):
    o = "sawbow_draw"
    d = 0.58
    sq = src(cr, "squeaky_door", o, "the limbs groaning in their pockets (hinge squeal)", 5.86, 0.5, 0.85)
    sq = sq[:fx.n_(d, SR)]
    crk = creak(rng, d, 14, 34)
    rasp = friction(rng, d, 900, 5500, 220, 0.6, 1.2, res=[(2400, 5, 3)])
    body = friction(rng, d, 120, 600, 40, 0.6, 5.0)
    stut = knock(rng, [240, 520, 1100], [0.05, 0.04, 0.03], [1, .7, .5], exc_ms=2, lp=3000)
    env = shape([(0, 0.0), (0.01, 1.0), (0.03, 1.0), (0.07, 0.8), (0.3, 0.85), (0.48, 0.85), (d, 0.0)], d)
    y = mix([(sq, 0, -3), (crk, 0, -4), (rasp, 0, -9), (body, 0, -9)], d) * env
    y = mix([(y, 0, 0), (stut, 0.27, -8)])
    y = fx.compress(y, SR, -12, 3, 5, 60)
    return era_eq(y, 80, None, 6)


def latch(cr, rng):
    o = "sawbow_latch"
    clunk = src(cr, "tight_door_lock_gs", o, "the latch claws snapping up (clunk)", 0.3305, 0.3, 1.0, hp=150)
    clunk = damp(clunk, 0.25)
    anv = src(cr, "wws_blacksmith8217sanvil", o, "the claws' steel (damped anvil strike)", 29.6715, 0.5, 0.7, hp=150)
    anv = damp(anv, 0.12)
    body = knock(rng, [190, 380, 700], [0.06, 0.05, 0.04], [1, .8, .6], exc_ms=2, lp=3000)
    snap = tick(rng, 2, 4000, 10000)
    adf = knock(rng, [3100, 4700], [0.03, 0.02], [1, .5], exc_ms=0.3)
    thr = string(150, 0.2, 0.2, rng, (1, .8, .6, .5, .4, .3)) * shape([(0, 0), (0.012, 1), (0.2, 0)], 0.2)
    y = mix([(clunk, 0, 0), (anv, 0, -3), (body, 0, -8), (snap, 0, -4), (adf, 0.03, -14), (thr, 0.05, -22)])
    return era_eq(y, 100, None, 9)


def blade_ring(rng, dur, f0=1180.0, t60=0.9):
    """A saw disc's ring: circular-plate-like modes, pairs a few Hz apart (the wobble beats)."""
    ratios = [1.0, 1.73, 2.33, 2.92, 3.85, 4.6]
    fr, am, tt = [], [], []
    for k, r in enumerate(ratios):
        for dv in (-1.5, 1.5):
            fr.append(f0 * r + dv * (k + 1))
            am.append(0.5 / (1 + 0.5 * k))
            tt.append(t60 / (1 + 0.25 * k))
    return fx.partials(fr, am, tt, dur, SR, rng)


def grab(cr, rng):
    o = "sawbow_grab"
    h = HIT[o]
    slide = friction(rng, h, 1500, 7000, 500, 0.5, 0.6, res=[(3300, 6, 3)])
    slide = slide * shape([(0, 0.2), (0.01, 0.5), (h - 0.012, 1.0), (h - 0.005, 0.0), (h, 0)], h)
    anv = src(cr, "wws_blacksmith8217sanvil", o, "the blade clearing the sheath (ring)", 29.6715, 0.76, 1.0, hp=400)
    ring = blade_ring(rng, 0.6, 900, 0.7)
    clk = tick(rng, 1.5, 2500, 8000)
    thud = knock(rng, [160, 260, 520], [0.1, 0.08, 0.05], [1, .7, .4], exc_ms=2.5, lp=1500)
    y = mix([(slide, 0, -15), (anv, h, 0), (ring, h, -6), (clk, h, 0), (thud, h, 8)])
    y = y * shape([(0, 1), (h + 0.2, 1), (h + 0.38, 0.03), (h + 0.42, 0)], len(y) / SR, "exp")
    return era_eq(y, 80, None, 6)


def lay(cr, rng):
    slide = friction(rng, 0.008, 1500, 6000, 600, 0.5, 0.5) * shape([(0, 0.2), (0.008, 1)], 0.008)
    pad = knock(rng, [2600, 3800, 5200], [0.05, 0.04, 0.03], [1, .7, .5], exc_ms=0.3)
    ring = blade_ring(rng, 0.45, 1900, 0.5)
    bod = knock(rng, [150, 300], [0.06, 0.05], [1, .7], exc_ms=1, lp=1500)
    y = mix([(slide, 0, -14), (pad, 0.008, 5), (ring, 0.009, -22), (bod, 0.008, 2)])
    return era_eq(y, 80, None, 8)


def home(cr, rng):
    o = "sawbow_home"
    h = HIT[o]
    scr = friction(rng, h, 800, 4200, 380, 0.55, 0.8, res=[(2000, 6, 3), (3300, 7, 0)])
    scr = scr * shape([(0, 0.3), (0.01, 0.6), (0.09, 1.0), (h - 0.007, 0.8), (h - 0.002, 0.0), (h, 0)], h)
    roller = knock(rng, [2300, 3600], [0.03, 0.02], [1, .5], exc_ms=0.3)
    clunk = src(cr, "tight_door_lock_gs", o, "the blade's rim onto the pusher's lip (clunk)", 0.3305, 0.3, 1.15, hp=150)
    clunk = damp(clunk, 0.2)
    stl = knock(rng, [980, 1700, 2700], [0.07, 0.05, 0.04], [1, .7, .45], exc_ms=0.4)
    body = knock(rng, [190, 420], [0.06, 0.05], [1, .7], exc_ms=1.5, lp=2500)
    feel = tick(rng, 2, 2500, 6000)
    ring = blade_ring(rng, 0.25, 1320, 0.3)
    y = mix([(scr, 0, -16), (roller, 0.07, -20), (clunk, h, 0), (stl, h, -3), (body, h, -5), (feel, h + 0.015, -12),
             (ring, h, -22)])
    return era_eq(y, 80, None, 3)


# ------------------------------------------------------------------ the shot and the blade

def fire(cr, rng):
    o = "sawbow_fire"
    tw = src(cr, "deep_twang_of_loose_bow_string", o, "the string slap", 0.4515, 0.35, 2.2, hp=150, lp=3500)
    tw = damp(tw, 0.25)
    limb = src(cr, "metal_pole_hit_gs", o, "the steel limbs into their stops", 0.3015, 0.19, 0.8, hp=120)
    limb = damp(limb, 0.25)
    stock = knock(rng, [130, 210, 380], [0.2, 0.16, 0.12], [1, .8, .5], exc_ms=2, lp=2000)
    slapx = tick(rng, 2.0, 3000, 10000)
    wh = src(cr, "sword_swipe_gs", o, "the blade leaving the rail (whoosh)", 0.03, 0.14, 1.0, hp=300, lp=4000)
    ring = blade_ring(rng, 0.8, 1320, 0.9)
    y = mix([(tw, 0, 0), (slapx, 0, -4), (limb, 0, -3), (stock, 0, 6), (wh, 0.004, -8), (ring, 0.006, -18)])
    return era_eq(y, 80, (2500.0, 3.0, 0.8), 6)


def whirr(cr, rng):
    """A seamless loop of WHIRR_LEN s: every partial and modulation has a whole number of cycles."""
    o = "sawbow_whirr"
    L = WHIRR_LEN
    n = fx.n_(L, SR)
    t = np.arange(n) / SR
    q = lambda f: round(f * L) / L                      # quantise a frequency to whole cycles per loop
    fw, frot = q(2.5), q(49.0)
    wob = 1 + 0.12 * np.sin(2 * np.pi * fw * t)
    flut = 1 + 0.25 * np.sin(2 * np.pi * frot * t) + 0.08 * np.sin(2 * np.pi * 2 * frot * t + 1.0)
    ftooth = q(1180.0)
    dev = 30.0                                          # Hz of sway in the tooth whine (FM at fw): +-2.5 %
    F = np.fft.rfftfreq(n, 1 / SR)

    def jitter(lo, hi):
        """Cyclic slow random wander (a band of whole-cycle components, random phases), peak 1."""
        S = np.exp(2j * np.pi * rng.uniform(0, 1, len(F))) * ((F >= lo) & (F <= hi))
        j = np.fft.irfft(S, n)
        return j / (np.abs(j).max() + 1e-12)
    ph = 2 * np.pi * ftooth * t - dev / fw * np.cos(2 * np.pi * fw * t) + 0.8 * jitter(1.5, 9.0)
    whine = sum(a * np.sin(k * ph + rng.uniform(0, 6)) for k, a in [(1, 1.0), (2, 0.45), (3, 0.22), (4, 0.1)])
    disc = sum(a * np.sin(2 * np.pi * q(f) * t + 2.5 * jitter(1.5, 12.0) + rng.uniform(0, 6))
               for f, a in [(2950, 0.35), (4720, 0.18)])
    buzz = sum(a * np.sin(2 * np.pi * q(f) * t + rng.uniform(0, 6)) for f, a in [(196, 0.5), (392, 0.3), (588, 0.15)])
    # cyclic noise: random-phase spectrum, band-shaped (an FFT of length n is periodic in n)
    S = np.exp(2j * np.pi * rng.uniform(0, 1, len(F))) * np.exp(-0.5 * (np.log(np.maximum(F, 1) / 3200) / 0.7) ** 2)
    air = np.fft.irfft(S, n)
    air /= np.abs(air).max()
    S2 = np.exp(2j * np.pi * rng.uniform(0, 1, len(F))) * ((F > 300) & (F < 6000))
    grit = np.fft.irfft(S2, n)
    grit /= np.abs(grit).max()
    y = (whine * 0.55 * wob + disc * 0.5 * wob) * (0.8 + 0.2 * flut) + buzz * 0.25 * flut + air * 0.7 * flut + grit * 0.12
    return y / np.abs(y).max()


def cut(cr, rng):
    o = "sawbow_cut"
    hitx = src(cr, "watermelon_hit_gs", o, "the wet impact", 0.8675, 0.35, 1.0, hp=120)
    stab = src(cr, "stab_damage_monster_gs", o, "the wet tearing", 0.025, 0.45, 1.1, hp=200)
    bone = src(cr, "breaking_spaghetti", o, "a bone cracking (pitched down)", 1.2335, 0.06, 0.6, hp=200)
    d = 0.3
    t = np.arange(fx.n_(d, SR)) / SR
    rate = 230 - 110 * t / d
    chop = (np.sin(2 * np.pi * np.cumsum(rate) / SR) > 0).astype(float)
    grind = fx.bandpass(rng.standard_normal(len(t)), SR, 350, 3000, 2) * (0.35 + 0.65 * fx.lowpass(chop, SR, 900, 1))
    wf = 1500 * np.exp(-t / 0.09) + 650
    whine = np.sin(2 * np.pi * np.cumsum(wf) / SR) * 0.4
    tear = mix([(grind, 0, 0), (whine, 0, -8)], d) * shape([(0, 0.6), (0.01, 1), (0.12, 0.9), (0.17, 0.25), (0.24, 0.04), (d, 0)], d)
    meat = knock(rng, [110, 180, 300], [0.22, 0.18, 0.12], [1, .8, .5], exc_ms=3, lp=1200)
    y = mix([(hitx, 0, 0), (meat, 0, 9), (stab, 0.008, -4), (tear, 0.01, -2), (bone, 0.04, -6)])
    return era_eq(y, 90, None, 3)


def clang(cr, rng):
    o = "sawbow_clang"
    strike = src(cr, "metal_pole_hit_gs", o, "the strike", 0.3015, 0.19, 1.6, hp=300)
    strike = damp(strike, 0.15)
    anv = src(cr, "wws_blacksmith8217sanvil", o, "the steel's ring (anvil strike, pitched up)", 29.6715, 0.76, 1.45, hp=700)
    disc = blade_ring(rng, 1.3, 2150, 1.6)
    body = fx.partials([1210, 1214.5, 1655], [1, 1, .5], [1.4, 1.4, 1.0], 1.3, SR, rng)   # the plate's low mode, beating
    hub = knock(rng, [165, 240, 410], [0.6, 0.5, 0.4], [1, .8, .5], exc_ms=1.5, lp=2000)
    sparks = fx.bandpass(fx.crackle(0.12, SR, 160, rng, (0.2, 0.8), (-18, 0)), SR, 2500, 9000, 2)
    sparks = sparks * shape([(0, 1), (0.12, 0)], 0.12, "exp")
    y = mix([(strike, 0, -8), (anv, 0, 0), (disc, 0, 0), (body, 0, BODY_DB), (hub, 0, 10), (sparks, 0.002, 2)])
    y = y * shape([(0, 1), (0.75, 1), (1.12, 0.0005), (1.3, 0)], len(y) / SR, "exp")
    return era_eq(y, 100, None, 9)


BUILD = {"sawbow_stirrup": stirrup, "sawbow_hook": hook, "sawbow_draw": draw, "sawbow_latch": latch,
         "sawbow_grab": grab, "sawbow_lay": lay, "sawbow_home": home, "sawbow_fire": fire,
         "sawbow_whirr": whirr, "sawbow_cut": cut, "sawbow_clang": clang}
SEEDS = {n: 4410 + i for i, n in enumerate(NAMES)}


def render(name, cr):
    rng = np.random.default_rng(SEEDS[name])
    y = BUILD[name](cr, rng)
    rel = "reload/" + name
    if name == "sawbow_whirr":                       # the loop: no trims, no fades; level only
        y = fx.normalize(y, -1.0)
        y, rep = fx.match_ref(y, SR, rel)
        over = fx.peak_db(fx.roundtrip(y, SR)) + 0.35  # the written file's peak <= -0.3 (Vorbis overshoots)
        if over > 0:                                     # a plain gain: a limiter would differ at the seam
            y = fx.gain(y, -over)
            rep = fx.judge_level(fx.preview(y, SR, rel)[0], rel)
        return y, rep
    h = HIT.get(name, 0.0)
    if h > 0:
        y = fx.align(y, SR, 1000 * h)
    elif name in LEAD:
        y = fx.shift(fx.trim(y, SR, -80, 0.0, trail=False), SR, LEAD_S)
    y = fx.finish(y, SR, end_db=-95, keep_start=h > 0 or name in LEAD)
    return finalize(y, rel, AIM.get(name, 0.0), FROM.get(name, -30.0))


def main(argv):
    if "--why" in argv:
        for k, v in REASONS.items():
            print("%s: %s" % (k, v))
        return
    names = [a for a in argv if not a.startswith("-")] or NAMES
    cr = fx.Credits(GEN)
    os.makedirs(OUT, exist_ok=True)
    for name in NAMES:
        with warnings.catch_warnings():
            warnings.simplefilter("ignore")
            if name not in names:
                BUILD[name](cr, np.random.default_rng(SEEDS[name]))
                continue
            y, rep = render(name, cr)
        fx.write(os.path.join(OUT, name + ".ogg"), y, SR)
        print("wrote audio/reload/%s.ogg  L %.1f (ref %.1f%s)  peak %.1f  end %.0f  ok=%s/%s" % (
            name, rep["L"], rep["L_ref"], ", Lbar %.1f vs %.1f" % (rep["Lbar"], rep["Lbar_ref"]) if rep.get("e1") else "",
            rep["peak"], rep.get("end_db", 0), rep["level_ok"], rep["peak_ok"]))
    for name in RETIRED:                             # stale files of sounds nothing plays
        for ext in (".ogg", ".ogg.import"):
            p = os.path.join(OUT, name + ext)
            if os.path.exists(p):
                os.remove(p)
                print("removed audio/reload/%s%s (played by nothing)" % (name, ext))
    cr.dump()


if __name__ == "__main__":
    main(sys.argv[1:])
