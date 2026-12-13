#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): the shipped gunshots, explosion, dry-fire click and case tink are now built by
audio/guns_el.py from ElevenLabs takes, through THIS file's war-tapes chain (it imports master_shape,
heavy_parts, match, voice_to, the recipes GUNS/VOICE/ENV/WEIGHT/HTRIM/AGC/BSLAP from here). Running this
file itself would overwrite them with the old library-recording build. Kept as the chain's home.

guns.py: every gunshot in the game, plus the explosion, the dry-fire click, the generic action
cycle and the spent-case tink, remade in the PS2 style (brief.md section A, B and E).

    python3 audio/guns.py [names...]     (no names: everything; names: e.g. "pistol explosion")

Writes UNMASTERED 48 kHz mono renders; audio/ps2.py masters them later (24 kHz store for guns/*,
22.05 kHz for sfx/*: VAG ADPCM, Gaussian droop, 32 kHz Ogg). Seeded: a re-run gives the same files.
Credits: audio/credits/guns.json (every lib recording used, per output file).

OUTPUTS AND WHAT THEY SIGNAL IN THE GAME
  guns/<gun>_0..2.ogg   three takes per gun (the game's AudioStreamRandomizer picks one per shot,
                        random_pitch 1.04, +-1 dB; weapon_rig.gd plays the local player's gun with
                        Sfx.play(snd, 0 or +3 dB, pitch_var 0.07), avatar.gd teammates 3D +2 dB to 90 m,
                        sentry.gd 3D -2 dB pitch_var 0.1 to 70 m, mounted.gd mg 0 dB / gl +2 dB; in the mine
                        sfx.gd re-plays every gun as up to 5 echoes). Each take uses a DIFFERENT recorded
                        shot, so the takes really differ (cross-correlation <= 0.90).
  sfx/explosion.ogg     grenades, gl rounds and the RPG's warhead (fx.gd: +6 dB; the RPG plays it at
                        pitch 0.72 (+9 dB) and 0.5 (+4 dB) together; the forge purchase at -18 dB).
  sfx/empty.ogg         dry-fire click (weapon_rig 0 dB, sentry 3D -4 dB, mounted guns, empty ammo crate).
  (sfx/pump, the generic action cycle, was removed from the game; build_pump is kept for reference
   but is not in EXTRAS, so no run builds it)
  sfx/shell.ogg         a spent case landing, 3D -14 dB pitch_var 0.2 to 15 m, 0.5 s after ejection.

HOW A SHOT IS BUILT (the era: library recordings, edited, layered, driven hot, short and dry)
  1. rec    one or two recorded shots from lib/guns and lib/explosions, cut from their onset,
            pitched by resampling (the sampler way), band-shaped, and given a SHORT natural decay:
            the recording's own first 15-120 ms are kept, then an exponential fade (t60 per gun)
            removes the range's bed and its long outdoor echoes (the game's Spu/Cave bus adds the room);
            where a little of the recording's own tail is kept (floor), it sits 20-28 dB down.
            Every shot is an isolated one, checked by spectrogram for what follows it (SHOTS); rec()
            refuses a shot whose onset it finds more than 20 ms from the listed one.
  2. body   the dense mid "punch": noise through 3-4 resonances in 250 Hz-2.5 kHz (each gun its own
            set: that is most of its identity), 30-150 ms.
  3. crack  a 2-6 ms noise burst at 1.5-6 kHz on top (the supersonic snap).
  4. thump  heavy guns: a falling sine 150 -> 80 Hz, short (the chest hit, kept out of the sub).
  5. mech   mg, sentry, gl: a metal clack through resonant modes (the action / the mount); the
            rifle's rattling ping is a recorded wire-cage strike instead (ping), pitched per take.
  6. tail   big guns: a recorded report's rumble (lib/explosions), low-passed, as the short tail.
  7. slap   one reflection pair inside the brief's slap limits (20-80 ms, -18..-28 dB) on most guns;
            the mounted MG and the M16 are dry (their slap would land on the next shot of the burst).
  8. HEAVY (Nov 2026, the "war tapes" weight; see the HEAVY block below WEIGHT): a saturated sub
            thump, a recoil knock, on the big ones a boomy low bloom, all scaled by the gun's WEIGHT
  then (master_shape):
    eq, asymmetric tanh saturation (the period crunch);
    HEAVY: the weight layers (sub, recoil, boom; step 8) are mixed in only after this voicing, so the
      voicing (whole-file Hanning shares: tail-weighted) cannot take the shot's sub back out;
    HEAVY overload(): the band under 220 Hz hard clipped (fuzzy distorted low end), the whole shot
      flat-topped (the mic and preamp overloading);
    voice_to(): a low shelf, two wide peaks and a high shelf nudged until the five band shares sit
      near the middle of the row's ranges (VOICE; the >6k / 2-6k aims are raised for the mastering's
      droop): this is what keeps each gun's three takes one voice (centroid spread);
    fx.era(): the store's ceiling BEFORE the drive, so the limiting is not undone by the mastering's
      low-pass (clipped edges above 10.8 kHz would vanish and the peaks come back);
    limit_to_crest() (crest100 5-8 on the mastered file);
    sculpt(): up to the designed t20 the 5 ms envelope is pulled toward a curve (ENV, from the
      row's t20 / tail40 / dur): cut where above it (the cliff after the body, so automatics' t20
      stays under their fire interval; the automatics' body tapers -1 -> -6 dB into the cliff
      rather than plateau-and-gate), lifted part-way where below. After t20 only the tail's slow
      course is steered (a 45 ms envelope, 45 % of the excess cut, part of a shortfall lifted), so
      each recording keeps its own flicker and swells; the cut ramps to full only past the
      curve's -40 dB point, so the sound still dies away by itself;
    punch (m16, mg, ak): a transient shaper on the first ~10 ms only, so the crack stands above
      the dense body;
    flicker(): the slow random swell of a real outdoor tail (1.5-8 Hz, slew-limited: rises
      <= 0.09 dB/ms, so it never reads as an echo), from about t20;
    HEAVY agc(): the camcorder AGC pump (the body sinks after its hold, the tail swells back);
    slap (HEAVY: plus a dull second slapback, bslap, on the single-shot big guns); deecho(): after t20 any rise of the 10 ms envelope of more than 3 dB over its minimum of
      the previous 30 ms (a recording's range echo, a stray click) is turned down to 3 dB, as an
      editor would duck each echo by hand: the tails are dry (no 6 dB rise after t20); falls,
      flutter and slow swells are untouched;
    finish() (the only cut: after the drive, at -70 dB re peak, so the limiting cannot lift a
      cut into an audible chop), and match(): the mix rule measured on the REAL
      mastered copy (written as this file writes it, then ps2.master), E1 on every gun but the
      sentry, plain parity for the sentry and sfx/*, and the decoded master's peak held <= -0.15 dBFS
      (inside the brief's peak window). A few passes adjust the crest (peak far under -1 dBFS: less
      drive) or the decay (mastered t20 past the interval: an earlier cliff and a lower tail); the
      best pass is kept (t20 under the interval, then the mix rule, then the row's peak, then the
      smallest level miss). The automatics with the crack above the body (m16, mg, ak) accept a
      level miss up to 0.6 dB (tol): the crack's headroom costs that much Mmax at the same peak.
      HEAVY: the mix rule's target is raised by the gun's LOUD (+0.8..+2.6 dB); preclip() then flat-tops the
      matched shot (1 + 2 x weight dB of hard clip, up to its -20 dB point) and the level is re-judged by gain; on the automatics
      hold_cliff() then keeps the tail under -21.5 dB (falling 40 dB/s) from t20_max - 6 ms on and the
      level is re-matched by gain only, so the louder target never lifts the tail into the next shot.
  The renders are written as Ogg q10 (Q): at q6, Vorbis overshot these dense limited shots by up to
  ~1 dB, which ps2.py's normalise-to-the-pre-master-peak then took off the loudness.

TOOLKIT NOTES (for the toolkit's owner; worked around here, the toolkit is not changed):
  - ps2fx.metrics()/ps2check's envelope_range uses an O(n*w) np.convolve (about 30 s per 1 s file at
    48 kHz). This generator does not call metrics(); the checks ran ps2check through a wrapper with
    an identical cumsum version (work/guns/pc.py, fastfx.py).
  - ps2check's slap rows allow any 2 envelope bumps after t20 (bumps_after), whatever their time: a
    slap is 20-80 ms, before t20 on most guns, so a bump at 300 ms+ is a stray echo it lets pass.
    This generator holds itself to 0 bumps after t20 on every file (deecho).

PER GUN (identity, power order sidearm < rifle < AK/MG < magnum/shotgun < finest < elephant)
  pistol   P-17 9x19: tight crack + a bright, boxy 500-1300 Hz body, a light thump; recorded rifle
           cracks pitched up (+5..+12 %) as the snap.
  rifle    AR-7 (wood-stocked M14-like, "cheap, tinny, rattling"): a thin, ringing 1-3 kHz body, a
           rattling ping (a recorded wire-cage strike pitched up +42..+72 %, high-passed, ~70 ms,
           a different strike or pitch per take) and short decay; t20 under the 97 ms interval.
  m16      M16A1 5.56: the crispest: hard 2-5 kHz crack standing above a tight, tapering body, the
           shortest t20 (<= 55 ms: the burst fires every 63 ms, and the game can play it 11 % slow).
  ak       AK-12 5.45: gritty, lower: a 300-900 Hz body, more drive, a recorded big-rifle report
           pitched down as the snap.
  mg       mounted HMG: chugging: the .50 calibre / M240 recordings pitched down, a low-mid body
           (250-700 Hz), a mount clack; t20 under the 85 ms interval.
  sentry   turret: thinner and more mechanical: high-passed at 180 Hz, a servo/bolt clack, a short
           bright body (plain mix rule: today's sentry has no E1).
  revolver .357 snub: a big ringing crack, a 400-1000 Hz bark, the black-powder report
           (explosion_ls100155) as a short tail.
  shotgun  Pump-12: a wide, dense blast: the camcorder-crushed shotgun recordings (first 90 ms
           only, brief 5), a 250-800 Hz body, a thump and a recorded report as the tail.
  finest   BFR hand cannon: a magnum's sharp bark scaled up: crisp rifle reports pitched -15 % as
           the front, a sniper report under it, the revolver's ringing crack louder, a 300-1400 Hz
           body, the black-powder / outdoor reports as the tail (centroid ~550-700 Hz).
  elephant .577 double rifle: the biggest and darkest: sniper reports pitched -26..-30 % over .50
           calibre shots pitched -38 %, the deepest body (225-870 Hz formants), a salute-cannon /
           black-powder report as the longest tail (centroid ~500 Hz, below the finest's).
  gl       mounted grenade launcher: a hollow wooden "thoomp": the Mk 19 launches pitched down, a
           tube resonance (180/420/900 Hz), almost no crack.
  rpg      RPG-7 launch: the AT4 launch crack and blast (kept short), then the rocket motor as its
           own element: a roaring, hissing whoosh held ~0.35 s with a rough 12-40 Hz flutter, its
           band falling ~2.5 kHz -> 600 Hz (centroid falls 1.3-2 octaves from 0.1 to 0.9 s), calming
           as it recedes; the rocket's flight in game is silent (rocket.gd plays nothing) and its
           warhead is sfx/explosion.
  explosion  a broadband crack-and-crunch (thunderclap, 155 mm howitzer blast only, outdoor
           report recordings), a churning, saturated low-mid body held flat ~350 ms (the brief: a hard-
           limited body is what reaches today's Mmax -5.7), then debris crackle and rumble fading
           out; the most distorted sound in the mix (crest100 ~4); voiced so its 0.5x copy keeps
           mids (brief's pitch test: 250-2k 36 %, <80 31 % at 0.5x).
  empty    a small dry trigger/hammer click: a recorded latch click (SpaceJoe lock, CC0) on top of
           a synthesized metal tick, 40-60 ms.
  (pump     removed from the game; build_pump() is kept for reference and is not built)
  shell    a brass case tinkling on the floor: cuts of ringing_light_metal_piece_on_hard_floor,
           pitched down into 3-6 kHz, two small bounces.

TARGETS OUT OF RANGE (ps2check, Nov 2026 HEAVY rebuild, after the repair that mixes the weight in after
the voicing; the user asked for heavier, louder guns with distorted sub bass, which the brief's caps were
not written for; every other HARD check passes on all 36 gun files, automatics' t20 under their interval,
durations and peaks included):
  HARD <80 Hz share over the row's cap on 32 of 36 (whole-file Hanning shares: elephant 46-60 % vs 30,
      gl 57-61 % vs 28, shotgun 52-54 % vs 22, mg 27-50 % vs 22, pistol 26-33 % vs 15; m16 7-13 % vs 12):
      the distorted sub is the request. HARD mix rule on 16 (the big single shots, rpg): the target is
      raised by LOUD on purpose (Mmax +1..+3.2 dB on the files they replace, at the same peak).
  crest100 2-3.6 on the big guns, 4.8-6.6 on the small ones (the shot clipped flat: on the elephant, BFR,
      shotgun and gl the first 100-150 ms is close to a clipped square wave), attack (flat-topped body),
      centroids far lower (elephant ~100 Hz, mg ~220 Hz, m16 ~1 kHz), low 250-2k / 2-6k shares on the big
      guns: the weight. Peaks -0.1..-2.3 dBFS (finest the lowest).
  (the earlier, pre-HEAVY list of out-of-range targets is in the history of this file's header)

OUTPUT FILES: Ogg Vorbis q10 at 48 kHz, mono (the Ogg serial number is random, so a re-run gives
byte-different files with identical decoded audio).
"""
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import warnings  # noqa: E402

import numpy as np  # noqa: E402

import ps2fx as fx  # noqa: E402

SR = fx.SR
AUDIO = fx.AUDIO
cr = fx.Credits("guns")

# ------------------------------------------------------------ the recordings (lib), by shot
SAL = "salaknib_25_1_21st_infantry_regiment_sniper_live_fire_range_dvids957826"
RM = "rifle_m320_and_sniper_live_fire_exercise_dvids953746"
CAL = "b_roll_soldiers_practice_operating_a_50_caliber_machine_gun_dvids977575"
M240 = "m240_machine_gun_range_dvids955234"
MK19 = "b_roll_soldiers_practice_on_the_mk_19_automatic_grenade_launcher_during_e2b_dvid"
CC = "camp_courtney_security_guard_force_shoots_shotguns"
LS155 = "explosion_ls100155"
LS150 = "explosions_ls100150"
CANNON = "01_salute_cannon_reveille"
AT4 = "3rd_abct_1st_armored_division_conducts_at4_range_dvids955020"
M777 = "m777a2_howitzer_training_dvids1000863"
THUNDER = "nosferatu_thunderclap_richard_humphries"
CAGE = "hitting_a_wire_cage"

# shot name -> (recording, onset s). The onsets were measured (the -20 dB point before each shot's
# peak); rec() refuses a shot whose onset it finds more than 20 ms away, so a louder later event in the
# window (another shot, a voice) can never be taken for it. Each was checked by spectrogram for what
# follows it within the layer's length: only isolated shots (brief 5: no speech, music or radio).
SHOTS = {
    "sal_a": (SAL, 3.835), "sal_b": (SAL, 11.106), "sal_c": (SAL, 23.147), "sal_f": (SAL, 53.109),
    "rm_a": (RM, 9.565), "rm_b": (RM, 14.747), "rm_c": (RM, 7.806), "rm_e": (RM, 3.059), "rm_g": (RM, 6.415),
    "rm_h": (RM, 1.688),
    "cal_a": (CAL, 17.765), "cal_b": (CAL, 31.881), "cal_c": (CAL, 0.638), "cal_d": (CAL, 1.093),
    "m240_a": (M240, 20.353), "m240_b": (M240, 24.984), "m240_c": (M240, 27.905),
    "mk_a": (MK19, 32.275), "mk_b": (MK19, 1.020), "mk_d": (MK19, 9.329),
    "cc_a": (CC, 44.092), "cc_b": (CC, 61.331), "cc_c": (CC, 86.218),
    "ls155": (LS155, 0.608), "ls150_a": (LS150, 0.358), "ls150_b": (LS150, 1.513), "ls150_c": (LS150, 2.256),
    "cannon": (CANNON, 0.448),
    "at4_a": (AT4, 43.943), "at4_b": (AT4, 16.757), "at4_c": (AT4, 23.329),
    "m777": (M777, 51.032, 0.09), "thunder": (THUNDER, 3.379),
    "cage_a": (CAGE, 0.826), "cage_b": (CAGE, 4.432),
}


def out_rel(name):
    return name if "/" in name else "guns/" + name


def out_path(name):
    return os.path.join(AUDIO, out_rel(name) + ".ogg")


def rec(key, dur, output, use, pitch=1.0, search=0.30, tol=0.020):
    """A recorded shot from its onset (SHOTS[key]: found exactly as the -20 dB point before the loudest
    1 ms in the search window, and refused if that lands more than tol s from the listed onset),
    pitched by resampling, dur seconds long (after pitching). Credited to `output`."""
    name, t = SHOTS[key][:2]
    if len(SHOTS[key]) > 2:                        # a shot whose own peak comes before a louder neighbour
        search = SHOTS[key][2]
    t0 = max(0.0, t - 0.05)
    t1 = t0 + search + dur * max(1.0, pitch) + 0.1
    x, _, _ = cr.load(name, output="audio/" + out_rel(output) + ".ogg", use=use, start=t0, end=t1, sr=SR)
    k = max(1, int(.001 * SR))
    e = np.sqrt(np.convolve(x ** 2, np.ones(k) / k, "same")) + 1e-9
    w = int(search * SR)
    ip = int(np.argmax(e[:w]))
    th = e[ip] * 10 ** (-20 / 20)
    j = ip
    while j > 0 and e[j] > th:
        j -= 1
    if abs(t0 + j / SR - t) > tol:
        raise ValueError("rec(%s): onset found at %.3f s, not at %.3f s: a later event in the window" % (key, t0 + j / SR, t))
    x = x[max(0, j - int(.0005 * SR)):]
    x = fx.pitch(x, pitch)
    n = int(dur * SR)
    x = fx.pad(x, n)[:n]
    return fx.fade_in(x, SR, 0.5)


def tame(x, hold, t60, floor_db=None, t60_slow=None):
    """Keep the first `hold` s, then an exponential decay (-60 dB after t60 s): a recording's own
    attack and body, without the range's bed and echoes. With floor_db/t60_slow the fast decay
    hands over to a slower one floor_db below the start: the recording's own short tail, kept low."""
    t = np.maximum(np.arange(len(x)) / SR - hold, 0.0)
    g = np.exp(-6.9078 * t / max(t60, 1e-4))
    if floor_db is not None:
        g = np.maximum(g, 10 ** (floor_db / 20) * np.exp(-6.9078 * t / max(t60_slow, 1e-4)))
    return x * g


def burst(rng, dur, lo, hi, t60):
    """Band-passed noise with a fast decay (the crack)."""
    nz = fx.noise(dur, SR, "white", rng)
    return fx.bandpass(nz, SR, lo, hi) * fx.decay(dur, SR, t60, attack=0.0002)


def body(rng, dur, forms, hold, t60, floor_db=None, t60_slow=None):
    """The dense mid body: noise through resonances, held then decaying."""
    nz = fx.noise(dur, SR, "pink", rng)
    y = fx.formants(nz, SR, forms)
    y = y / (np.max(np.abs(y)) + 1e-12)
    return tame(y, hold, t60, floor_db, t60_slow) * fx.env([(0, 0), (0.0008, 1)], dur, SR)


def thump(f0, f1, dur, t60, drive=2.0):
    """A falling sine (the chest hit), saturated."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t / 0.025)
    y = np.tanh(drive * np.sin(2 * np.pi * np.cumsum(f) / SR)) / np.tanh(drive)
    return y * fx.decay(dur, SR, t60, attack=0.0008)


def mech(rng, freqs, t60, dur, gains=None):
    """A metal clack: a 2 ms noise tick through resonant modes."""
    ex = fx.noise(0.002, SR, "white", rng) * fx.decay(0.002, SR, 0.002)
    y = fx.modes(ex, SR, freqs, t60, gains=gains, dur=dur)
    return y / (np.max(np.abs(y)) + 1e-12)


def norm(x):
    return x / (np.max(np.abs(x)) + 1e-12)


EDGES = [(0, 80), (80, 250), (250, 2000), (2000, 6000), (6000, None)]


def shares(y):
    """Band power shares in % (the brief's five bands, as 6.1 measures them)."""
    S = np.abs(np.fft.rfft(y * np.hanning(len(y)))) ** 2
    f = np.fft.rfftfreq(len(y), 1 / SR)
    tot = S.sum() + 1e-20
    return np.array([100 * S[(f >= lo) & (f < (hi or SR))].sum() / tot for lo, hi in EDGES])


def voice_to(y, target, strength=0.75, iters=5, max_db=14.0):
    """Voicing EQ, the way a sound designer matches a layer to a family: low shelf, two wide peaks
    and a high shelf, nudged (strength x the needed dB per pass) until the five band shares sit
    near the gun's targets (the middle of the brief's ranges). Causal IIR, no pre-ringing."""
    target = np.asarray(target, float)
    total = np.zeros(5)
    x0 = y
    for _ in range(iters):
        sh = shares(y)
        need = 10 * np.log10((target + 0.05) / (sh + 0.05))
        need -= np.average(need, weights=target)          # level is set later: only the balance
        total = np.clip(total + strength * need, -max_db, max_db)
        y = fx.eq(x0, SR, [("ls", 80, total[0]), ("peak", 150, total[1], 0.9), ("peak", 750, total[2], 0.45),
                           ("peak", 3500, total[3], 0.8), ("hs", 7000, total[4])])
    return y


def _envdb(m, ms):
    k = max(1, int(ms / 1000 * SR))
    return 20 * np.log10(np.sqrt(np.convolve(m ** 2, np.ones(k) / k, "same")) + 1e-9)


def sculpt(y, pts, strength=0.9, smooth_ms=4.0, max_boost_db=5.0, boost=0.5, free_ms=12.0, after=0.45,
           after_boost=0.4, slow_ms=45.0, after_at=0.0):
    """Envelope sculpting: pull the sound's envelope toward a designed curve (breakpoints (t s, dB re
    the loudest moment), interpolated in dB).
    Up to the curve's -20 dB point (the designed t20) it works on the 5 ms envelope: where the sound
    is above the curve it is cut by `strength` of the difference (the cliff after the body, so an
    automatic's t20 lands under its fire interval), where below it is lifted by `boost` of the
    difference, at most max_boost_db. Never lifts the attack.
    After t20 it only steers the tail's overall course: the gain follows a slow (slow_ms) envelope,
    cuts only `after` of the excess and lifts only `after_boost` of the shortfall (<= max_boost_db),
    so the recording's own flicker and swells survive (a full-strength fast gain there flattened every tail into a straight dB line). From the
    curve's -40 dB point to its end the cut ramps to full, so the sound still dies away naturally."""
    m = np.asarray(y, float)
    e = _envdb(m, 5.0)
    es = _envdb(m, slow_ms)
    ip = int(np.argmax(e[:int(.1 * SR)]))
    t = (np.arange(len(m)) - ip) / SR
    ts = np.array([q[0] for q in pts])
    ds = np.array([q[1] for q in pts])
    cur = np.interp(np.maximum(t, 0), ts, ds) + e[ip]
    d = cur - e
    g = np.where(d < 0, strength * d, np.minimum(boost * d, max_boost_db))
    g[t < 0] = 0.0
    g[(t >= 0) & (t < free_ms / 1000)] = np.minimum(g[(t >= 0) & (t < free_ms / 1000)], 0.0)
    if after is not None:
        tt = np.linspace(0, ts[-1], 4000)
        cc = np.interp(tt, ts, ds)
        t20 = tt[np.argmax(cc <= -20)]
        t40 = tt[np.argmax(cc <= -40)]
        t_end = ts[-2] if len(ts) > 2 else ts[-1]
        dsl = cur - es                                      # the slow course's distance from the curve
        w = np.clip((t - t20 - after_at) / 0.015, 0, 1)     # hand over within 15 ms after t20 (+ after_at)
        s_after = after + (1.0 - after) * np.clip((t - t40) / max(t_end - t40, 1e-3), 0, 1)
        ga = s_after * np.minimum(dsl, 0.0) + np.minimum(after_boost * np.maximum(dsl, 0.0), max_boost_db)
        g = (1 - w) * g + w * ga
    g = fx.lowpass(g, SR, 1000.0 / smooth_ms / 2, 1, zero_phase=True)
    return m * 10 ** (g / 20)


def deecho(y, max_rise=3.0, win_ms=30, floor_db=-58.0, after_db=-20.0):
    """Take the discrete echoes out of a tail, the way an editor would duck each one by hand: after
    the sound first falls to after_db (its t20, less 10 ms), the 10 ms envelope may rise at most
    max_rise dB above its own minimum over the previous win_ms (the brief's dry rule counts a rise of
    6 dB as an echo); a bigger rise (a recording's own range echo, a stray click) is turned down to
    that. Everything else (falls, flutter, slow swells) is untouched, so the tail keeps its flicker.
    Only above floor_db re peak (below it nothing is audible as an echo)."""
    m = np.asarray(y, float)
    h = int(.001 * SR)
    e5 = _envdb(m, 5.0)[::h]
    e5 = e5 - e5.max()
    e = _envdb(m, 10.0)[::h]
    e = e - e.max()
    ip = int(np.argmax(e5))
    i20 = max(ip, ip + int(np.argmax(e5[ip:] < after_db)) - 10)
    a = e.copy()
    for i in range(i20 + 1, len(e)):
        if e[i] > floor_db:
            a[i] = min(e[i], a[max(i20, i - win_ms):i].min() + max_rise)
    g = np.minimum(a - e, 0.0)
    g = np.interp(np.arange(len(m)), np.arange(len(g)) * h, g)
    g = fx.lowpass(g, SR, 150.0, 1, zero_phase=True)
    return m * 10 ** (np.minimum(g, 0.0) / 20)


def flicker(y, rng, depth_db=2.5, lo=3.0, hi=11.0, start=0.06, ramp=0.04, max_rise=0.09, max_fall=0.15):
    """The slow random swell and flutter of a real outdoor report's tail (terrain, air, ground
    bounce): a random gain, band-limited to lo..hi Hz, +-depth_db (std), faded in from `start` s
    after the peak over `ramp` s. Its rises are slew-limited (max_rise dB/ms: < 3 dB in 30 ms), so it
    reads as a living decay, never as an echo (the brief's dry rule: no 6 dB rise after t20), and so
    are its falls (max_fall dB/ms), so no dip reads as an edit."""
    m = np.asarray(y, float)
    n = len(m)
    ip = int(np.argmax(np.abs(m[:int(.1 * SR)])))
    nz = fx.bandpass(rng.standard_normal(n + SR), SR, lo, hi, 2)[SR // 2: SR // 2 + n]
    nz = np.clip(nz / (np.std(nz[ip:]) + 1e-12) * depth_db, -2.0 * depth_db, 2.0 * depth_db)
    h = int(.001 * SR)
    c = nz[::h].copy()
    for i in range(1, len(c)):                         # slew-limit (1 ms steps)
        c[i] = min(max(c[i], c[i - 1] - max_fall), c[i - 1] + max_rise)
    nz = np.interp(np.arange(n), np.arange(len(c)) * h, c)
    t = (np.arange(n) - ip) / SR
    w = np.clip((t - start) / ramp, 0, 1)
    return m * 10 ** (w * nz / 20)


# ------------------------------------------------------------ HEAVY: the "war tapes" weight (Nov 2026)
# The user: "all the guns sound weak ... more heavy sounding, like they are hard to handle; the bigger
# calibers especially heavy; like war tapes: distorted sub bass." What a helmet-cam / camcorder mic does
# to a shot fired next to it: the capsule and preamp overload, so the low end turns into a fuzzy,
# saturated boom with harmonics; the waveform is flat-topped (hard clipping, a little asymmetric);
# the automatic gain control slams down on the shot and then climbs back, so the tail sinks and
# swells back up (the "pump"); and a short, dull slapback comes off the surroundings. Each gun gets
# that scaled by its WEIGHT (0..1: its calibre and its power in the game, weapon_rig.gd's "power" and
# damage: P-17 0.8, AR-7/M16 1.0, AK 1.2, .357 1.4, Pump-12 1.5, RPG 2.2, Finest 2.6, Elephant 3.2):
#   sub     a saturated falling sine, f0 -> f1 (95 -> 36 Hz on the elephant, 120 -> 52 Hz on the pistol),
#           driven 9-20 dB into tanh so it carries its 2nd-5th harmonics (it is heard on small speakers
#           too), low-passed ~420 Hz: the distorted sub thump
#   recoil  the gun's mass slamming back into the shoulder: a low-mid knock (modes 80-420 Hz) and a
#           short low-passed noise thud, landing with the crack (a helmet mic hears stock and shot as one)
#   boom    (weight >= 0.5) a low, saturated brown-noise bloom, 45-220 Hz, t60 0.3-1.3 s (automatics
#           0.15 s): the boomy overloaded low end that hangs after the big ones
#   overload (master_shape, after the voicing): the band under 220 Hz pushed into an asymmetric hard
#           clip (at 7-15 dB under its own peak: square-ish, fuzzy; its energy kept, +0..1.5 dB), then the
#           whole shot into a flat-topped preamp clip (2-6 dB of it)
#   agc     (after the envelope sculpt) the camcorder's AGC: the gain drops 4-9 dB (automatics 1.5-2)
#           after the body's hold (the shot itself gets through clipped) and climbs back with a
#           0.12-0.45 s time constant (automatics 0.04-0.05): the body sinks and the tail swells back
#           up against its natural decay (slow: never an echo)
#   bslap   (weight >= 0.6, single shots only) a second, dull slapback (low-passed 500 Hz, 85-120 ms,
#           -15..-19 dB): the boom coming back off the nearest wall
#   LOUD    the mix rule's target is raised by +0.8 (sentry) / +1 (small calibres) .. +3 dB (the
#           elephant): the shots are denser and more present at the same peak (the limiting does it:
#           crest100 drops ~1-2 dB); crest and drive are scaled by the weight too
#   HTRIM   (below) the weight layers' level per gun, tuned on the mastered shot's sub (first 300 ms)
#   VOICE   (below) voices the gun's own layers only; the weight layers are mixed in after it
# Automatics keep their t20 under the fire interval (the same t20_max loop as before) and stay dry of
# the second slap; the AGC's swell is slower than any echo (deecho still runs after it).
WEIGHT = {"pistol": 0.35, "rifle": 0.40, "m16": 0.42, "sentry": 0.38, "ak": 0.55, "mg": 0.80, "revolver": 0.70,
          "shotgun": 0.82, "gl": 0.72, "rpg": 0.85, "finest": 0.90, "elephant": 1.0}
# HTRIM (repair, Nov 2026): the weight layers' level per gun (dB), tuned on the mastered files so the shot's own
# sub (25-80 Hz, first 300 ms) follows the calibre: m16 ~-23 dBFS, pistol / AR-7 / sentry ~-21..-22, AK ~-17.5,
# MG ~-14.5, .357 / Pump-12 / gl / rpg ~-12.5..-13.2, finest ~-12, elephant ~-11.5 (and the most 25-150 Hz of
# all, ~-8.5 dBFS, and the darkest attack); its LOUD is lowered so the sub has the headroom
# (the overload and the limiting compress it: about 0.3-0.5 dB of sub per dB of trim)
HTRIM = {"pistol": 0.0, "rifle": -14.0, "m16": 0.0, "sentry": -7.0, "ak": 0.0, "mg": -1.0, "revolver": -4.0,
         "shotgun": 7.0, "gl": -4.0, "rpg": -5.0, "finest": -5.0, "elephant": 7.0}
LOUD = {"pistol": 1.0, "rifle": 1.0, "m16": 1.0, "sentry": 0.8, "ak": 1.2, "mg": 1.6, "revolver": 2.0,
        "shotgun": 1.8, "gl": 2.0, "rpg": 1.5, "finest": 2.6, "elephant": 2.0}


def heavy_parts(gun, h, rng, dur, jit):
    """The weight layers of a gun of weight h (see HEAVY above): sub, recoil, boom; (x, at, gain dB) rows."""
    out = []
    n = len(fx.decay(dur, SR, 1.0))
    t = np.arange(n) / SR
    auto = gun in INTERVAL_MS                         # automatics: every layer short (the next shot comes)
    # sub: falling sine, saturated
    f0 = (120 - 25 * h) * jit
    f1 = (52 - 16 * h) * jit
    tau = 0.018 + 0.030 * h
    f = f1 + (f0 - f1) * np.exp(-t / tau)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR)
    drive = 10 ** ((9 + 11 * h) / 20)
    s = np.tanh(drive * (s + 0.18)) - np.tanh(drive * 0.18)            # asymmetric: even harmonics too
    s = fx.lowpass(s, SR, 420, 2)
    t60 = 0.06 + 0.12 * h if auto else 0.07 + 0.33 * h
    s = s * fx.decay(dur, SR, t60, attack=0.0015)
    out.append((norm(s), 0.0, -15.0 + 7.0 * h - (3.0 if auto else 0.0)))
    # recoil: the gun's mass slamming back (low-mid knock + thud)
    ex = fx.noise(0.004, SR, "white", rng) * fx.decay(0.004, SR, 0.004)
    fr = [f * (1.25 - 0.35 * h) * jit * rng.uniform(0.97, 1.03) for f in (82, 135, 210, 320, 415)]
    k = fx.modes(ex, SR, fr, [0.05 + 0.10 * h, 0.04 + 0.08 * h, 0.035 + 0.06 * h, 0.03 + 0.04 * h, 0.025 + 0.03 * h],
                 gains=[1, .8, .6, .4, .25], dur=dur)
    th = fx.lowpass(fx.noise(dur, SR, "pink", rng), SR, 260, 2) * fx.decay(dur, SR, 0.03 + 0.06 * h, attack=0.0006)
    rec_ = norm(k) + 0.6 * norm(th)
    out.append((norm(np.tanh(2.5 * norm(rec_))), 0.0, -12.0 + 4.0 * h))
    # boom: the overloaded low bloom after the big ones
    if h >= 0.5:
        b = fx.lowpass(fx.noise(dur, SR, "brown", rng), SR, 220, 2)
        b = fx.highpass(b, SR, 45, 2)
        bt60 = 0.15 if auto else 0.3 + 1.0 * (h - 0.5) * 2      # automatics: short (the next shot)
        b = norm(b) * fx.env([(0, 0), (0.006, 1)], dur, SR) * np.exp(-6.9078 * np.maximum(t - 0.02, 0) / bt60)
        b = np.tanh(3.0 * norm(b))
        out.append((norm(b), 0.0, -20.0 + 6.0 * (h - 0.5) * 2))
    return out


def _clip_os(x, lo, hi, os_=4):
    """Hard clip at (lo, hi), 4x oversampled (the harmonics do not alias back)."""
    from scipy.signal import resample_poly
    u = resample_poly(x, os_, 1)
    return fx.pad(resample_poly(np.clip(u, lo, hi), 1, os_), len(x))[:len(x)]


def overload(y, h):
    """The mic/preamp overload: the band under 220 Hz into an asymmetric hard clip (7-15 dB under its own
    peak: square-ish, fuzzy, harmonics into the low mids), then the whole shot into a flat-topped clip
    (2-6 dB of it). Peak kept."""
    pk = np.max(np.abs(y)) + 1e-12
    lb = fx.lowpass(y, SR, 220, 2, zero_phase=True)
    hb = y - lb
    c = (np.max(np.abs(lb)) + 1e-12) * 10 ** (-(7 + 8 * h) / 20)
    lbc = _clip_os(lb, -c * 0.8, c)
    lbc = lbc * (np.sqrt(np.mean(lb ** 2)) / (np.sqrt(np.mean(lbc ** 2)) + 1e-12)) * 10 ** (1.5 * h / 20)   # its energy kept (+0..1.5 dB)
    z = hb + lbc
    z = z * pk / (np.max(np.abs(z)) + 1e-12)
    c2 = pk * 10 ** (-(2 + 4 * h) / 20)
    z = _clip_os(z, -c2 * 1.05, c2 * 0.95)
    return z * pk / (np.max(np.abs(z)) + 1e-12)


def preclip(y, db):
    """A flat-topped hard clip db under the peak (a little asymmetric, 4x oversampled), only up to the shot's -20 dB
    point: the overloaded preamp on the finished shot. The tail is untouched."""
    m = np.asarray(y, float)
    pk = np.max(np.abs(m)) + 1e-12
    c = pk * 10 ** (-db / 20)
    z = _clip_os(m, -c * 1.06, c * 0.94)
    e = _envdb(m, 5.0)
    ip = int(np.argmax(e))
    i20 = ip + int(np.argmax(e[ip:] < e[ip] - 20))
    w = np.clip((i20 - np.arange(len(m))) / (.01 * SR), 0, 1)
    return w * z + (1 - w) * m


def hold_cliff(y, t20_ms, floor_db=-21.5, ramp_ms=14.0, slope_db_s=40.0):
    """Automatics (HEAVY): the louder target is reached partly by limiting the body, which lifts the
    tail against it; from t20_ms on this holds the tail's 10 ms envelope at or under floor_db (re the
    peak), the floor falling slope_db_s dB per second after it: only what rises above the floor is
    turned down (to it), what is under it is untouched, so the shot is gone (t20) before the next one of
    the burst, its tail keeps falling under the following shots and keeps its own course below that."""
    m = np.asarray(y, float)
    e5 = _envdb(m, 5.0)
    ip = int(np.argmax(e5[:int(.1 * SR)]))
    e = _envdb(m, 10.0) - e5[ip]
    i1 = ip + int(t20_ms / 1000 * SR)
    i0 = max(ip, i1 - int(ramp_ms / 1000 * SR))
    fl = floor_db - slope_db_s * np.arange(len(m) - i1) / SR
    a = np.zeros(len(m))
    a[i1:] = np.maximum(e[i1:] - fl, 0.0)
    if a.max() <= 0:
        return m
    a[i0:i1] = a[i1] * 0.5 * (1 - np.cos(np.pi * np.arange(i1 - i0) / max(i1 - i0, 1)))
    a = np.maximum(fx.lowpass(a, SR, 40.0, 1, zero_phase=True), 0.0)
    a[i1:] = np.maximum(a[i1:], np.maximum(e[i1:] - fl, 0.0) * 0.98)
    return m * 10 ** (-a / 20)


def agc(y, depth_db, rec_s, onset_ms=4.0, att_ms=6.0):
    """The camcorder's automatic gain control: from onset_ms after the peak the gain falls depth_db
    within att_ms, then climbs back (time constant rec_s): the body sinks, the tail swells back up."""
    m = np.asarray(y, float)
    ip = int(np.argmax(np.abs(m[:int(.08 * SR)])))
    t = (np.arange(len(m)) - ip) / SR - onset_ms / 1000
    a = np.clip(t / (att_ms / 1000), 0, 1)
    gr = depth_db * a * np.exp(-np.maximum(t - att_ms / 1000, 0) / rec_s)
    return m * 10 ** (-gr / 20)


Q = 10          # Vorbis quality of the unmastered renders: q10 keeps the coding overshoot on these dense,
                # limited shots to ~0.1 dB (q6 added up to ~1 dB, which ps2.py's peak normalisation then
                # took off the loudness)


def mastered(y, rel):
    """What the game will play: y written as this generator writes it (Ogg q10), mastered by
    ps2.master to a scratch copy, decoded -> (x32, 32000)."""
    import tempfile
    import soundfile as sf
    fd, src = tempfile.mkstemp(suffix=".ogg", dir=fx._tmpdir())
    os.close(fd)
    dst = src[:-4] + "_m.ogg"
    try:
        fx.write(src, y, SR, q=Q, check=False)
        fx.master_copy(src, dst, rel=rel)
        x, r = sf.read(dst, always_2d=True, dtype="float64")
    finally:
        for f in (src, dst):
            if os.path.exists(f):
                os.remove(f)
    return x[:, 0], r


def match(y, rel, ceiling_db=-0.6, iters=7, tol_db=0.15, peak_max=-0.15, boost_db=0.0, limit_ok=True):
    """The mix rule on the real mastered copy (as fx.match_ref, but through write(q=Q) + ps2.master):
    gain, and where the gain would push the mastered peak over peak_max (inside the brief's peak
    window, which ends at -0.1 dBFS), a brickwall limiter on the render at the matching ceiling
    (the chain's overshoot over the render's peak is measured each pass). Returns (y, report)."""
    best = None
    x = np.asarray(y, float)
    ceil = ceiling_db
    for _ in range(iters):
        p, r = mastered(x, rel)
        rep = fx.judge_level(p, rel, r)
        if boost_db:                                  # HEAVY: the target raised by boost_db (LOUD)
            rep["miss_db"] -= boost_db
            rep["level_ok"] = abs(rep["miss_db"]) <= 1.5
            rep["boost_db"] = boost_db
        key = (rep["peak"] <= peak_max + 0.03, -abs(rep["miss_db"]))
        if best is None or key > best[0]:
            best = (key, x, rep)
        if abs(rep["miss_db"]) <= tol_db and rep["peak"] <= peak_max + 0.03:
            break
        over = rep["peak"] - fx.peak_db(x)            # what the chain adds to the render's peak
        ceil = min(ceiling_db, peak_max - over)
        x = fx.gain(x, -rep["miss_db"])
        if fx.peak_db(x) > ceil:
            if not limit_ok:                              # gain only: never past the ceiling
                x = fx.gain(x, ceil - fx.peak_db(x))
            else:
                x = fx.limit(x, SR, ceil, release_ms=8.0)     # fast release: the tail after the peaks is not lifted
    return best[1], best[2]


def master_shape(y, p, rel, heavy=None):
    """eq, saturate (the period crunch), voice to the row's band shares, bake the era's ceiling (so
    the drive is not undone by the mastering's low-pass: clipped edges above the store's band would
    vanish and the peaks come back), drive to the crest, one slap, natural end, mix rule."""
    store = fx.store_for(rel)
    y = fx.eq(y, SR, p["eq"])
    y = fx.saturate(norm(y) * 0.9, p.get("drive", 6.0), "asym")
    # (no finish() here: a cut at -80 dB made before the drive was lifted by the limiting to -45..-50 dB
    #  re peak, a visible chop; the only cut is the final finish() below, after the drive)
    if p.get("voice") is not None:
        v = np.array(p["voice"], float) * [1, 1, 1, 1.25, 2.5]     # the mastering's droop takes ~1 dB of 2-6k, ~4 dB above 6k
        y = voice_to(y, v, p.get("voice_strength", 0.9), p.get("voice_iters", 5), p.get("voice_max_db", 14.0))
    if heavy is not None:                            # HEAVY: the weight layers go in AFTER the voicing, so it cannot take
        y = norm(y) + heavy                          # them back out (its whole-file Hanning shares are tail-weighted)
    if p.get("weight") is not None:                  # HEAVY: the mic/preamp overload (after the voicing: it
        y = overload(y, p["weight"])                 # distorts the balance's low end, it does not add to it)
    y0 = fx.era(norm(y) * 0.9, SR, store)
    crest = p.get("crest", 6.5)
    env = p.get("env")
    t20_max = p.get("t20_max")
    best = None
    for _ in range(5):
        y = fx.limit_to_crest(y0, SR, crest, ceiling_db=-1.0, release_ms=p.get("release", 25.0))
        if env:
            y = sculpt(y, env, p.get("env_strength", 0.9), boost=p.get("env_boost", 0.5),
                       max_boost_db=p.get("env_max_boost", 5.0), after=p.get("env_after", 0.45),
                       after_boost=p.get("env_after_boost", 0.4), after_at=p.get("env_after_at", 0.0))
        if p.get("punch"):
            # the crack standing above the body for its first milliseconds (the automatics' flat-limited
            # body otherwise starts at the crack's level)
            # (only on the first few ms: elsewhere the shaper would turn the tail's flicker into bumps)
            ip = int(np.argmax(np.abs(y[:int(.05 * SR)])))
            w = np.clip(1 - (np.arange(len(y)) - ip - int(.006 * SR)) / (.010 * SR), 0, 1)
            y = w * fx.transient(y, SR, attack_db=p["punch"]) + (1 - w) * y
        if p.get("flicker"):
            depth, lo, hi, st = p["flicker"]
            y = flicker(y, np.random.default_rng(p.get("seed", 0) + 77), depth, lo, hi, st)
        if p.get("agc"):                             # HEAVY: the AGC pump
            y = agc(y, *p["agc"])
        if p.get("slap"):
            ms, g = p["slap"]
            y = fx.slap(y, SR, ms=ms, gain_db=g, lp_hz=p.get("slap_lp", 3000))
        if p.get("bslap"):                           # HEAVY: the boom back off the nearest wall
            ms, g = p["bslap"]
            y = fx.early(y, SR, [(ms, g, 500)])
        if p.get("deecho", True):
            y = deecho(y)
        y = fx.limit(y, SR, -1.0)
        if p.get("weight") is not None and p.get("dur"):    # HEAVY: the slapbacks lengthen the file and the boom's tail
            y = y[:int(p["dur"] * SR)].copy()                 # reaches -70 dB later: held to the recipe's dur (inside the
            k = int(.15 * SR)                                   # brief's duration cap), its last 150 ms faded (~-55 dB there)
            y[-k:] *= 0.5 * (1 + np.cos(np.pi * np.arange(k) / k))
        y = fx.finish(y, SR, end_db=-70, fade_ms=10)
        y, rep = match(y, rel, ceiling_db=p.get("ceiling", -0.6), tol_db=p.get("tol", 0.15), boost_db=p.get("loud", 0.0))
        if p.get("weight") is not None:                       # HEAVY: the preamp's last word: the matched shot flat-topped
            y = preclip(y, 1.0 + 2.0 * p["weight"])           # (1-3 dB of hard clip), the level re-judged by gain only
            y, rep = match(y, rel, ceiling_db=0.0, iters=3, tol_db=0.3, boost_db=p.get("loud", 0.0), peak_max=-0.25, limit_ok=False)
        if t20_max and p.get("weight") is not None:           # HEAVY: the tail held under the cliff, then the
            y = hold_cliff(y, t20_max - 6)                    # level re-judged (gain only: no limiting to lift it)
            y, rep = match(y, rel, ceiling_db=0.0, iters=2, tol_db=0.3, boost_db=p.get("loud", 0.0), peak_max=-0.25, limit_ok=False)
        mt = fx.measure(fx._2d(mastered(y, rel)[0]), 32000)["t20_ms"] if (t20_max and env) else 0.0
        score = (mt <= (t20_max or 1e9), rep["level_ok"] and rep["peak_ok"], rep["peak"] >= -1.05, -abs(rep["miss_db"]))
        if best is None or score > best[0]:
            best = (score, y, rep)
        if t20_max and env and mt > t20_max:
            # the level match can lift the tail against a limited body: if the mastered t20 ends up past the
            # fire interval, pull the designed cliff 2 ms earlier and the tail after it 2.5 dB lower, and
            # try again (the best pass is kept)
            t20d = [t for t, d in env if d <= -20][0]
            env = [(t - 0.002 if 0.02 < t <= t20d + 1e-9 else t, d - 2.5 if t > t20d + 1e-9 else d) for t, d in env]
            continue
        # level met with the peak well under the row's -1..-0.1 dBFS: less drive (a livelier crest)
        if rep["level_ok"] and rep["peak"] < -1.2 and crest < 7.0:
            crest += min(0.7, -1.0 - rep["peak"])
            continue
        break
    return best[1], best[2]


def take(gun, k, p):
    """One take of a gun from its recipe p (see GUNS)."""
    rng = np.random.default_rng(1000 * (list(GUNS).index(gun) + 1) + k)
    name = "%s_%d" % (gun, k)
    dur = p["dur"]
    jit = 1.0 + 0.025 * (k - 1)                 # the takes differ a little in tuning too
    layers = []
    for row in p["rec"][k]:
        key, pit, g, hold, t60, eqs = row[:6]
        fl = row[6] if len(row) > 6 else (None, None)
        x = rec(key, dur, name, p["use"].get(key.split("_")[0], "shot layer") +
                ", pitched %+d %%" % round((pit - 1) * 100), pitch=pit)
        x = fx.eq(tame(x, hold, t60, *fl), SR, eqs)
        layers.append((norm(x), 0.0, g))
    if p.get("body"):
        g, forms, hold, t60 = p["body"][:4]
        f2 = [(f * jit * rng.uniform(0.97, 1.03), bw, gg) for f, bw, gg in forms]
        layers.append((body(rng, dur, f2, hold, t60, *p["body"][4:]), 0.0, g))
    if p.get("crack"):
        g, lo, hi, t60 = p["crack"]
        layers.append((norm(burst(rng, 0.03, lo, hi, t60)), 0.0, g))
    if p.get("thump"):
        g, f0, f1, t60 = p["thump"]
        layers.append((thump(f0 * jit, f1 * jit, min(dur, 0.5), t60), 0.0, g))
    if p.get("mech"):
        g, freqs, t60, at = p["mech"]
        fr = [f * jit * rng.uniform(0.98, 1.02) for f in freqs]
        layers.append((mech(rng, fr, t60, 0.4), at, g))
    if p.get("ping"):
        key, pit, g, t60 = p["ping"][k]
        x = rec(key, dur, name, "rattling ping layer (wire cage strike), pitched %+d %%, high-passed" % round((pit - 1) * 100),
                pitch=pit)
        x = fx.eq(tame(x, 0.004, t60), SR, [("hp", 1500, 2)])
        layers.append((norm(x), 0.003, g))
    if p.get("tail"):
        key, pit, g, lp, hold, t60, at = p["tail"][k]
        x = rec(key, dur, name, "tail layer (report rumble), low-passed %d Hz, pitched %+d %%" % (lp, round((pit - 1) * 100)),
                pitch=pit)
        x = fx.eq(tame(x, hold, t60), SR, [("hp", 90, 2), ("lp", lp, 2)])
        layers.append((norm(x), at, g))
    if p.get("extra"):
        layers += p["extra"](rng, k, name, dur)
    y = fx.mix(layers, SR, dur=dur)
    hv = None
    if p.get("weight") is not None:                  # HEAVY: sub, recoil, boom (gains re the shot's peak, plus HTRIM)
        hv = fx.mix(heavy_parts(gun, p["weight"], np.random.default_rng(5000 + 1000 * list(GUNS).index(gun) + k), dur, jit),
                    SR, dur=dur) / (np.max(np.abs(y)) + 1e-12) * 10 ** (HTRIM[gun] / 20)
    return master_shape(y, dict(p, seed=1000 * (list(GUNS).index(gun) + 1) + k), out_rel(name), hv)


def use_map(**kw):
    return kw


# ------------------------------------------------------------ the recipes
# rec rows per take: (shot, pitch, gain dB, hold s, t60 s, eq)
HP = ("hp", 90, 2)
USE = dict(rm="crack and body layer (rifle report)", sal="crack and body layer (sniper rifle report)",
           cal="crack and body layer (.50 calibre MG shot)", m240="body layer (M240 shot)",
           mk="launch thump layer (Mk 19 grenade launcher)", cc="blast layer (shotgun shot, first 90 ms)",
           at4="launch blast layer (AT4)", ls155="report layer (black-powder report)",
           ls150="report layer (outdoor report)", cannon="report layer (salute cannon)")


def R(key, pitch, gain, hold, t60, eqs=None, floor=(None, None)):
    """A recorded layer row: shot, pitch ratio, gain dB, hold s, fast t60 s, eq, (floor dB, slow t60 s)."""
    return (key, pitch, gain, hold, t60, eqs or [HP], floor)


def T(key, pitch, gain, lp, hold, t60, at=0.0):
    """A tail row: recorded report rumble, pitch, gain dB, low-pass Hz, hold s, t60 s, start s."""
    return (key, pitch, gain, lp, hold, t60, at)


PK = ("peak", 2500, 3, 1.0)
GUNS = {
    # P-17 9x19: tight crack, bright boxy body, light thump
    "pistol": dict(
        dur=0.6, use=USE,
        rec=[[R("rm_c", 1.08, 0, 0.012, 0.10, [HP, PK], (-18, 0.75))],
             [R("rm_a", 1.12, 0, 0.010, 0.10, [HP, PK], (-18, 0.75))],
             [R("rm_h", 1.05, 0, 0.012, 0.10, [HP, PK], (-18, 0.75))]],
        body=(-2, [(190, 60, -2), (520, 180, 0), (1050, 300, -2), (1900, 500, -6), (3000, 900, -10)], 0.025, 0.14, -24, 0.5),
        crack=(-2, 1800, 7000, 0.004), thump=(-4, 150, 64, 0.12),
        eq=[("hp", 50, 2), ("peak", 900, 2, 0.8), ("hs", 5000, 4)], drive=7, crest=6.3,
        slap=((34, 57), (-21, -25))),
    # AR-7: cheap, tinny, rattling: thin ringing body, a rattling ping (a recorded wire-cage strike
    # pitched up, different per take); t20 under the 97 ms interval
    "rifle": dict(
        dur=0.5, use=USE,
        rec=[[R("rm_b", 1.18, 0, 0.010, 0.08, [("hp", 120, 2), PK], (-26, 0.5))],
             [R("rm_e", 1.22, 0, 0.010, 0.08, [("hp", 120, 2), PK], (-26, 0.5))],
             [R("rm_g", 1.20, 0, 0.010, 0.08, [("hp", 120, 2), PK], (-28, 0.3))]],
        body=(-2, [(230, 70, -4), (820, 220, 0), (1550, 350, -1), (2700, 600, -4)], 0.012, 0.09, -26, 0.4),
        crack=(-1, 2000, 7500, 0.003), thump=(-8, 140, 66, 0.07),
        ping=[("cage_a", 1.55, -13, 0.07), ("cage_b", 1.42, -13, 0.065), ("cage_a", 1.72, -14, 0.06)],
        eq=[("hp", 55, 2), ("peak", 2200, 3, 1.0), ("hs", 5000, 3)], drive=7, crest=6.3,
        slap=((33, 55), (-24, -28))),
    # M16A1: the crispest: hard crack, tight body, shortest decay (63 ms burst interval)
    "m16": dict(
        dur=0.5, use=USE,
        rec=[[R("sal_b", 1.10, 0, 0.03, 0.06, [("hp", 110, 2), PK], (-24, 0.5))],
             [R("rm_c", 1.12, 0, 0.03, 0.06, [("hp", 110, 2), PK], (-24, 0.5))],
             [R("rm_g", 1.08, 0, 0.03, 0.06, [("hp", 110, 2), PK], (-27, 0.3))]],
        body=(-2, [(220, 70, -5), (700, 200, 0), (1400, 350, -1), (2900, 700, -2)], 0.035, 0.05, -26, 0.45),
        crack=(0, 2200, 8000, 0.003), thump=(-6, 150, 62, 0.05),
        eq=[("hp", 55, 2), ("peak", 3000, 3, 1.0), ("hs", 5000, 3)], drive=7,
        slap=None, crest=5.0,          # dry: a slap at 20-80 ms lands on the next shot of the 63 ms burst
        ),
    # AK-12: gritty, lower: a 300-900 Hz bark, more drive
    "ak": dict(
        dur=0.65, use=USE,
        rec=[[R("sal_a", 0.92, 0, 0.018, 0.10, [HP], (-26, 0.6)), R("rm_a", 0.86, -5, 0.01, 0.08, [HP])],
             [R("sal_b", 0.90, 0, 0.018, 0.10, [HP], (-26, 0.6)), R("rm_b", 0.88, -5, 0.01, 0.08, [HP])],
             [R("sal_f", 0.91, 0, 0.018, 0.10, [HP], (-26, 0.6)), R("rm_e", 0.84, -5, 0.01, 0.08, [HP])]],
        body=(-1, [(170, 50, -1), (420, 130, 0), (850, 250, -2), (1700, 450, -6)], 0.018, 0.10, -27, 0.55),
        crack=(-4, 1800, 6000, 0.004), thump=(-3, 130, 58, 0.10),
        eq=[("hp", 45, 2), ("peak", 600, 2, 0.8)], drive=10, voice_strength=1.0, voice_iters=8, voice_max_db=18.0,
        slap=((36, 61), (-23, -27))),
    # mounted HMG: chugging: .50 cal / M240 pitched down, low-mid body, mount clack; 85 ms interval
    "mg": dict(
        dur=0.65, use=USE,
        rec=[[R("cal_a", 0.82, 0, 0.012, 0.09, [HP]), R("m240_b", 0.9, -4, 0.01, 0.07, [HP])],
             [R("cal_b", 0.80, 0, 0.012, 0.09, [HP]), R("m240_a", 0.9, -4, 0.01, 0.07, [HP])],
             [R("cal_d", 0.74, 0, 0.012, 0.09, [HP]), R("m240_c", 0.86, -4, 0.01, 0.07, [HP])]],
        body=(-1, [(160, 45, -1), (380, 110, 0), (720, 200, -2), (1400, 400, -7)], 0.014, 0.09, -27, 0.55),
        crack=(-5, 1600, 5500, 0.004), thump=(-3, 120, 56, 0.09),
        mech=(-14, [880, 1430, 2280], 0.06, 0.002),
        eq=[("hp", 45, 2), ("peak", 500, 2, 0.8)], drive=10, crest=5.0,
        slap=None),
    # sentry turret: thinner and more mechanical: high-passed, bright short body, a bolt/servo clack
    "sentry": dict(
        dur=0.45, use=USE,
        rec=[[R("cal_b", 1.15, 0, 0.008, 0.07, [("hp", 180, 2)])],
             [R("cal_a", 1.20, 0, 0.008, 0.07, [("hp", 180, 2)])],
             [R("cal_d", 1.10, 0, 0.008, 0.07, [("hp", 180, 2)])]],
        body=(-2, [(260, 80, -6), (480, 140, 0), (1150, 300, -1), (2300, 600, -4)], 0.010, 0.08, -26, 0.4),
        crack=(-1, 2200, 8000, 0.003), thump=(-6, 170, 70, 0.06), crest=3.4, env_boost=0.9, env_max_boost=8.0,
        mech=(-6, [1320, 2140, 3380, 5200], 0.06, 0.0),
        eq=[("hp", 80, 2), ("peak", 1800, 2, 1.0), ("hs", 5000, 3)], drive=7,
        slap=((28, 45), (-23, -27))),
    # .357 snub: big ringing crack, a 400-1000 Hz bark, a black-powder report as the short tail
    "revolver": dict(
        dur=1.06, use=USE,     # (the brief's cap is 1.1 s: the HEAVY boom's tail would pass it)
        rec=[[R("sal_a", 1.00, 0, 0.025, 0.15, [HP, PK], (-25, 0.7))],
             [R("sal_c", 1.02, 0, 0.025, 0.15, [HP, PK], (-25, 0.7))],
             [R("sal_f", 0.98, 0, 0.025, 0.15, [HP, PK], (-25, 0.7))]],
        body=(-2, [(200, 60, -2), (480, 140, 0), (950, 280, -1), (1900, 500, -4), (3000, 900, -7)], 0.03, 0.20, -20, 0.8),
        crack=(1, 1800, 7000, 0.005), thump=(-3, 140, 52, 0.17),
        tail=[T("ls155", 1.05, -4, 2500, 0.08, 0.9, 0.0), T("ls150_a", 1.05, -4, 2500, 0.08, 0.9, 0.0),
              T("ls150_b", 1.05, -4, 2500, 0.08, 0.9, 0.0)],
        eq=[("hp", 45, 2), ("peak", 800, 2, 0.8)], drive=8,
        slap=((38, 63), (-21, -25))),
    # Pump-12: a wide dense blast, chesty body, a thump and a report tail; a rifle crack's first
    # milliseconds on top give the camcorder-softened blast its front
    "shotgun": dict(
        dur=1.16, use=USE,     # (cap 1.2 s)
        rec=[[R("cc_a", 0.95, 0, 0.06, 0.12, [HP]), R("sal_a", 0.85, -4, 0.03, 0.2, [HP], (-25, 0.7)),
              R("rm_e", 0.95, -3, 0.003, 0.025, [("hp", 300, 2)])],
             [R("cc_b", 0.95, 0, 0.06, 0.12, [HP]), R("sal_f", 0.86, -4, 0.03, 0.2, [HP], (-25, 0.7)),
              R("rm_a", 0.95, -3, 0.003, 0.025, [("hp", 300, 2)])],
             [R("cc_c", 0.95, 0, 0.06, 0.12, [HP]), R("sal_b", 0.84, -4, 0.03, 0.2, [HP], (-25, 0.7)),
              R("rm_c", 0.95, -3, 0.003, 0.025, [("hp", 300, 2)])]],
        body=(-1, [(150, 45, -1), (330, 100, 0), (650, 200, -1), (1300, 400, -4), (2600, 800, -7)], 0.05, 0.25, -18, 0.9),
        crack=(1, 1500, 5500, 0.006), thump=(-2, 120, 55, 0.2),
        tail=[T("ls150_a", 0.95, -3, 2000, 0.15, 1.0), T("ls150_b", 0.95, -3, 2000, 0.15, 1.0), T("ls150_c", 0.95, -3, 2000, 0.15, 1.0)],
        eq=[("hp", 58, 2), ("peak", 500, 2, 0.8)], drive=9,
        slap=((42, 70), (-20, -24))),
    # BFR hand cannon: a magnum's sharp bark scaled up: crisp rifle reports pitched down as the
    # front, a sniper report under it, the revolver's ringing crack, a tighter report as the tail
    "finest": dict(
        dur=1.5, use=USE,
        rec=[[R("rm_c", 0.84, 0, 0.03, 0.18, [HP, ("peak", 1800, 3, 1.0)], (-24, 0.9)), R("sal_b", 0.90, -3, 0.04, 0.22, [HP], (-22, 1.2))],
             [R("rm_a", 0.82, 0, 0.03, 0.18, [HP, ("peak", 1800, 3, 1.0)], (-24, 0.9)), R("sal_a", 0.92, -3, 0.04, 0.22, [HP], (-22, 1.2))],
             [R("rm_h", 0.85, 0, 0.03, 0.18, [HP, ("peak", 1800, 3, 1.0)], (-24, 0.9)), R("sal_f", 0.90, -3, 0.04, 0.22, [HP], (-22, 1.2))]],
        body=(-1, [(140, 40, -2), (330, 100, 0), (680, 200, -1), (1400, 400, -3), (2600, 800, -6)], 0.06, 0.28, -18, 1.0),
        crack=(2, 1700, 6500, 0.006), thump=(-1, 115, 52, 0.22),
        tail=[T("ls155", 0.95, -4, 2200, 0.12, 1.6), T("ls150_a", 0.95, -4, 2200, 0.12, 1.6), T("ls150_c", 0.95, -4, 2200, 0.12, 1.6)],
        eq=[("hp", 42, 2), ("peak", 1200, 2, 0.8)], drive=10,
        slap=((45, 74), (-20, -24))),
    # .577 double rifle: the biggest and darkest: sniper reports pitched well down over .50 calibre
    # shots, the deepest body, a salute cannon / big report as the longest tail
    "elephant": dict(
        dur=1.5, use=USE,
        rec=[[R("sal_f", 0.70, 0, 0.05, 0.3, [HP], (-20, 1.5)), R("cal_b", 0.62, -3, 0.02, 0.12, [HP])],
             [R("sal_b", 0.74, 0, 0.05, 0.3, [HP], (-20, 1.5)), R("cal_a", 0.62, -3, 0.02, 0.12, [HP])],
             [R("sal_a", 0.72, 0, 0.05, 0.3, [HP], (-20, 1.5)), R("cal_c", 0.62, -3, 0.02, 0.12, [HP])]],
        body=(-1, [(100, 30, -1), (225, 70, 0), (450, 140, -1), (870, 260, -5), (1900, 700, -9)], 0.08, 0.35, -16, 1.2),
        crack=(-2, 1300, 4500, 0.007), thump=(-2, 115, 55, 0.3),
        tail=[T("cannon", 0.80, -3, 1300, 0.2, 2.0), T("ls155", 0.78, -3, 1300, 0.2, 2.0), T("cannon", 0.74, -3, 1300, 0.2, 2.0)],
        eq=[("hp", 36, 2), ("peak", 260, 2, 0.8), ("hs", 3000, -3)], drive=10,
        slap=((48, 78), (-20, -24))),
    # mounted grenade launcher: a hollow wooden thoomp
    "gl": dict(
        dur=0.76, use=USE,     # (cap 0.8 s)
        rec=[[R("mk_a", 0.80, 0, 0.02, 0.12, [HP], (-26, 0.5))],
             [R("mk_b", 0.82, 0, 0.02, 0.12, [HP], (-26, 0.5))],
             [R("mk_d", 0.78, 0, 0.02, 0.12, [HP], (-26, 0.5))]],
        body=(0, [(180, 40, 0), (420, 90, -2), (900, 200, -5)], 0.03, 0.15, -18, 0.6),
        thump=(-3, 150, 82, 0.12), mech=(-12, [610, 960, 1520], 0.09, 0.0),
        eq=[("hp", 45, 2), ("peak", 400, 2, 0.8), ("lp", 5000, 2)], drive=8, crest=6.0,
        slap=((40, 66), (-21, -25))),
}


# band-share targets per gun (% <80 / 80-250 / 250-2k / 2-6k / >6k): the middle of the brief's row A ranges
# (HEAVY: these voice the gun's own layers only, its identity; the weight layers are added after the voicing.
#  A first HEAVY build raised these low targets instead; measured over the whole file with a Hanning window they
#  are tail-weighted, so the voicing cut the shot's own sub on the big guns by ~10 dB and brightened their attack)
VOICE = {"pistol": [8, 20, 52, 14, 1.2], "rifle": [6, 18, 52, 17, 1.2], "m16": [6, 18, 52, 17, 1.2],
         "sentry": [5, 16, 55, 20, 2.0], "ak": [13, 26, 48, 10, 0.8], "mg": [14, 28, 45, 9, 0.8],
         "revolver": [13, 26, 45, 10, 0.8], "shotgun": [12, 29, 46, 8, 0.7], "finest": [16, 30, 42, 8.5, 0.7],
         "elephant": [20, 40, 35, 4.5, 0.4], "gl": [14, 39, 39, 5.5, 0.5], "rpg": [14, 26, 45, 11, 1.5],
         "explosion": [14, 34, 42, 8, 0.8]}
# the designed envelope per gun (s, dB re the loudest moment), from the row's t20 / tail40 / dur
# (aiming at the middle of each range; automatics' t20 under their fire interval)
def _env(hold, t20, tail40, dur, cliff=-11.0):
    return [(0, 0), (hold, -2.5), ((hold + t20) / 2, cliff), (t20, -20), ((t20 + tail40) / 2, -29), (tail40, -40),
            (dur, -60), (dur + 0.1, -90)]


# (HEAVY: the single-shot guns' body held longer and their low tail longer: pistol was 0.04/0.095/0.33/0.50,
#  revolver 0.05/0.15/0.68/0.95, shotgun 0.07/0.18/0.78/1.05, finest 0.08/0.23/0.98/1.30, elephant
#  0.09/0.24/1.08/1.42, gl 0.04/0.11/0.42/0.62; the automatics' curves are unchanged: their fire interval)
ENV = {"pistol": _env(0.045, 0.10, 0.36, 0.52), "rifle": _env(0.035, 0.072, 0.30, 0.45),
       "m16": [(0, 0), (0.008, -1), (0.034, -5.5), (0.051, -21), (0.07, -25), (0.15, -29), (0.3, -37), (0.42, -55), (0.5, -90)],
       "sentry": _env(0.045, 0.085, 0.25, 0.38), "ak": [(0, 0), (0.010, -1), (0.045, -6), (0.072, -20), (0.23, -29), (0.38, -40), (0.58, -60), (0.68, -90)], "mg": [(0, 0), (0.010, -1), (0.045, -6), (0.066, -20.5), (0.12, -23), (0.25, -30), (0.37, -40), (0.56, -60), (0.66, -90)],
       "revolver": _env(0.06, 0.18, 0.76, 0.98), "shotgun": _env(0.085, 0.22, 0.88, 1.08),
       "finest": _env(0.10, 0.28, 1.08, 1.36), "elephant": _env(0.12, 0.30, 1.14, 1.38), "gl": _env(0.05, 0.13, 0.50, 0.72),
       "rpg": [(0, 0), (0.04, -3), (0.10, -8), (0.34, -11), (0.45, -20), (0.7, -30), (0.95, -40), (1.25, -60), (1.35, -90)],
       "explosion": [(0, 0), (0.36, -1.5), (0.45, -9), (0.53, -20), (0.95, -30), (1.6, -40), (2.1, -60), (2.2, -90)]}
for _g in GUNS:
    GUNS[_g]["voice"] = VOICE[_g]
    GUNS[_g]["env"] = ENV[_g]
    GUNS[_g].setdefault("crest", 5.5)
INTERVAL_MS = {"rifle": 97, "m16": 63, "ak": 100, "mg": 85, "sentry": 120}     # weapon_rig.gd / buildables fire intervals
for _g in INTERVAL_MS:                 # automatics: t20 must stay under the fire interval (and the row's t20 range)
    GUNS[_g]["env_strength"] = 1.0
    GUNS[_g]["env_after_at"] = 0.03            # the cliff is held for 30 ms past the designed t20 (the next shot
    GUNS[_g]["env_after_boost"] = 0.5          # comes at the interval); only then is the tail's course steered
    _t20 = [t for t, d in ENV[_g] if d <= -20][0]
    GUNS[_g]["flicker"] = (4.0, 1.5, 8.0, _t20 * 1.4)
    GUNS[_g]["t20_max"] = min(INTERVAL_MS[_g] - 8, {"rifle": 95, "m16": 60, "ak": 85, "mg": 80, "sentry": 110}[_g])
for _g in ("m16", "mg", "ak"):         # the crack standing above the body (crest100 has room on these three)
    GUNS[_g]["punch"] = 3.0
    GUNS[_g]["tol"] = 0.6
for _g in GUNS:                        # the tail's own slow swell and flutter, from about the designed t20
    _t20 = [t for t, d in ENV[_g] if d <= -20][0]
    GUNS[_g].setdefault("flicker", (4.0, 1.5, 8.0, _t20 * 0.8))
for _g in ("revolver", "shotgun", "finest", "elephant"):   # the big guns' tails: lift their own report more
    GUNS[_g]["env_boost"] = 0.8
    GUNS[_g]["env_max_boost"] = 8.0
    GUNS[_g]["env_after_boost"] = 0.7

# HEAVY (see WEIGHT above): per gun the weight, the louder target, the AGC pump (depth dB, recovery s)
# and, on the single-shot big ones, the dull second slapback (ms, dB); a little more drive and a lower crest
AGC = {"pistol": (4.0, 0.12), "rifle": (2.0, 0.05), "m16": (1.5, 0.04), "sentry": (2.0, 0.05), "ak": (2.0, 0.05),
       "mg": (2.0, 0.05), "revolver": (6.5, 0.30), "shotgun": (7.5, 0.36), "gl": (6.0, 0.28), "rpg": (6.0, 0.40),
       "finest": (8.0, 0.40), "elephant": (9.0, 0.45)}
BSLAP = {"revolver": (88, -18), "shotgun": (96, -17), "gl": (92, -18), "rpg": (104, -17), "finest": (100, -16),
         "elephant": (112, -15)}
for _g in GUNS:
    GUNS[_g]["weight"] = WEIGHT[_g]
    GUNS[_g]["loud"] = LOUD[_g]
    if _g in BSLAP:
        GUNS[_g]["bslap"] = BSLAP[_g]
    GUNS[_g]["drive"] = GUNS[_g].get("drive", 6.0) + 1.0 + 2.0 * WEIGHT[_g]
    GUNS[_g]["crest"] = GUNS[_g]["crest"] - 0.8 - 1.4 * WEIGHT[_g]
    GUNS[_g]["agc"] = AGC[_g] + (1000 * min(ENV[_g][1][0], 0.06), 12.0)      # the AGC grabs after the body's hold
    if GUNS[_g].get("crack") and _g in ("ak", "mg"):      # their crack would drown under the weight
        GUNS[_g]["crack"] = (GUNS[_g]["crack"][0] + 3,) + tuple(GUNS[_g]["crack"][1:])


def build(gun):
    p = GUNS[gun]
    for k in range(3):
        y, rep = take(gun, k, p)
        fx.write(out_path("%s_%d" % (gun, k)), y, SR, q=Q)
        print("%-12s L %.1f Lbar %.1f (ref %.1f) miss %+.1f  peak %.2f %s" % ("%s_%d" % (gun, k), rep["L"], rep["Lbar"],
              rep["Lbar_ref"], rep["miss_db"], rep["peak"], "" if rep["level_ok"] and rep["peak_ok"] else "LEVEL/PEAK FAIL"))


def main(names):
    warnings.simplefilter("ignore")
    every = list(GUNS) + list(EXTRAS)
    names = names or every
    for n in names:
        if n in GUNS:
            build(n)
        elif n in EXTRAS:
            EXTRAS[n]()
        else:
            raise SystemExit("unknown sound %r (one of: %s)" % (n, " ".join(every)))
    # a partial run keeps the other sounds' credits: replace only the rows of the outputs just rebuilt
    path = os.path.join(fx.CREDITS_DIR, "guns.json")
    built = {r["output"] for r in cr.entries}
    if set(names) != set(every) and os.path.exists(path):
        import json
        cr.entries = [r for r in json.load(open(path)) if r["output"] not in built] + cr.entries
    cr.dump()


# ------------------------------------------------------------ the RPG launch
def rpg_take(k):
    """RPG-7: the AT4 launch crack and blast (kept short), then the rocket motor as its own element:
    a roaring, hissing whoosh tearing away. The roar is noise through a narrow band-pass falling about
    2.5 kHz -> 600 Hz over ~0.8 s (the motor receding), with a rough 12-40 Hz flutter (+-5 dB) and a
    slower swirl, both calming to a third as it recedes (distance smooths it); a 3-7 kHz hiss fades before the roar does; a low rumble under it. The motor holds
    ~0.35 s, then fades by ~1.2 s. The rocket's flight in game is silent and its warhead is
    sfx/explosion."""
    name = "rpg_%d" % k
    rng = np.random.default_rng(9100 + k)
    dur = 1.3
    key = ["at4_a", "at4_b", "at4_c"][k]
    blast = rec(key, dur, name, "launch blast layer (AT4), pitched %+d %%" % round((0.9 - 1) * 100), pitch=0.9)
    blast = fx.eq(tame(blast, 0.025, 0.10, -28, 0.35), SR, [HP])
    n = int(dur * SR)
    t = np.arange(n) / SR
    f0, f1, tau = [(2500, 600, 0.38), (2300, 560, 0.42), (2700, 640, 0.34)][k]
    fc = f1 + (f0 - f1) * np.exp(-t / tau)
    wn = fx.noise(dur, SR, "white", rng)
    roar_n, roar_w = norm(fx.sweep(wn, SR, fc, q=2.6, mode="bp")), norm(fx.sweep(wn, SR, fc, q=1.3, mode="bp"))
    roar2 = fx.sweep(fx.noise(dur, SR, "pink", rng), SR, fc * 0.5, q=1.6, mode="bp")      # its lower half
    hiss = fx.bandpass(fx.noise(dur, SR, "white", rng), SR, 3000, 7000) * fx.decay(dur, SR, 0.55, attack=0.02)
    rumble = fx.lowpass(fx.noise(dur, SR, "brown", rng), SR, 300)

    def band_db(lo, hi, depth):
        z = fx.bandpass(rng.standard_normal(n + SR), SR, lo, hi, 2)[SR // 2: SR // 2 + n]
        return np.clip(z / (np.std(z) + 1e-12), -2.2, 2.2) * depth
    hold = [0.36, 0.33, 0.38][k]
    calm = np.interp(t, [0, hold, hold + 0.3], [1.0, 1.0, 0.2])               # smoother as it recedes
    roar = calm * roar_n + (1 - calm) * roar_w                                 # (and a wider, steadier band)
    flut = 10 ** ((band_db(12, 40, 2.6) * calm + band_db(2.5, 6, 1.6) * calm) / 20)   # rough flutter + slow swirl
    e = fx.env([(0, 0), (0.015, 0.4), (0.06, 1.0), (hold, 0.85)], dur, SR) * np.exp(-6.9 * np.maximum(t - hold, 0) / 0.85)
    motor = (norm(roar) + 0.5 * norm(roar2) + 0.3 * norm(hiss) + 0.35 * norm(rumble)) * flut * e
    y = fx.mix([(norm(blast), 0, 0), (norm(motor), 0.008, -6), (norm(burst(rng, 0.03, 1500, 6000, 0.005)), 0, -3),
                (thump(130, 55, 0.5, 0.15), 0, -5)], SR, dur=dur)
    hv = fx.mix(heavy_parts("rpg", WEIGHT["rpg"], np.random.default_rng(9500 + k), dur, 1.0), SR, dur=dur) / (np.max(np.abs(y)) + 1e-12) \
        * 10 ** (HTRIM["rpg"] / 20)
    p = dict(eq=[("hp", 40, 2), ("peak", 900, 2, 0.8)], drive=8, crest=5.0, slap=((44, 72), (-21, -25)),
             voice=VOICE["rpg"], env=ENV["rpg"], env_strength=0.5, env_boost=0.3, env_after=0.35, env_after_boost=0.3,
             flicker=(3.5, 1.5, 6.0, 0.42), seed=9100 + k,
             weight=WEIGHT["rpg"], loud=LOUD["rpg"], agc=AGC["rpg"] + (40.0, 12.0), bslap=BSLAP["rpg"])
    return master_shape(y, p, "guns/" + name, hv)


def build_rpg():
    for k in range(3):
        y, rep = rpg_take(k)
        fx.write(out_path("rpg_%d" % k), y, SR, q=Q)
        print("rpg_%d L %.1f Lbar %.1f (ref %.1f) miss %+.1f peak %.2f" % (k, rep["L"], rep["Lbar"], rep["Lbar_ref"], rep["miss_db"], rep["peak"]))


# ------------------------------------------------------------ the explosion
def build_explosion():
    """A broadband crack-and-crunch (the thunderclap's and the 155 mm howitzer's onsets), a churning,
    saturated low-mid body held ~350 ms (an outdoor report pitched down, plus noise through low-mid
    resonances with a slow random churn), then debris crackle and rumble fading out. The howitzer
    layer is its blast only (no floor: its clip has radio-like speech 0.6 s later)."""
    out = "sfx/explosion"
    rng = np.random.default_rng(4242)
    dur = 2.4
    n = int(dur * SR)
    t = np.arange(n) / SR
    thunder = rec("thunder", dur, out, "crack and rumble layer (thunderclap), pitched -10 %", pitch=0.9)
    thunder = fx.eq(tame(thunder, 0.3, 1.4), SR, [("hp", 60, 2)])
    m777 = rec("m777", dur, out, "blast onset layer (155 mm howitzer), pitched -15 %", pitch=0.85)
    m777 = fx.eq(tame(m777, 0.06, 0.45), SR, [("hp", 70, 2)])
    rep_ = rec("ls150_c", dur, out, "report and rumble layer, pitched -25 %", pitch=0.75)
    rep_ = fx.eq(tame(rep_, 0.2, 1.1), SR, [("hp", 60, 2)])
    churn = body(rng, dur, [(110, 40, -2), (240, 70, 0), (480, 140, -1), (950, 300, -3), (1900, 600, -8)], 0.2, 1.4)
    churn *= np.clip(1 + 0.4 * fx.lowpass(rng.standard_normal(n), SR, 12, 2) / 0.03, 0.4, 1.7)   # it churns
    crack = norm(burst(rng, 0.06, 900, 7000, 0.03))
    deb = fx.crackle(dur, SR, 420, rng=rng, width_ms=(0.3, 3.0), level_db=(-22, -4))
    deb = fx.bandpass(deb, SR, 700, 5000) * fx.env([(0, 0), (0.15, 0), (0.35, 1)], dur, SR) * np.exp(-6.9 * np.maximum(t - 0.35, 0) / 1.0)
    y = fx.mix([(norm(thunder), 0, -3), (norm(m777), 0, -2), (norm(rep_), 0.0, -4), (norm(churn), 0, -1),
                (crack, 0, -2), (norm(deb), 0, -13), (thump(110, 50, 0.6, 0.35), 0, -5)], SR, dur=dur)
    p = dict(eq=[("hp", 50, 2), ("peak", 700, 2, 0.7), ("peak", 2200, 2, 1.0)], drive=14, crest=3.1, ceiling=-0.3,
             voice=VOICE["explosion"], env=ENV["explosion"], env_after_at=0.08)
    y, rep = master_shape(y, p, out)
    fx.write(out_path(out), y, SR, q=Q)
    print("explosion L %.1f (ref %.1f) miss %+.1f peak %.2f" % (rep["L"], rep["L_ref"], rep["miss_db"], rep["peak"]))


# ------------------------------------------------------------ dry-fire click, action cycle, shell
def finish_sfx(y, out, voice, crest):
    """The small foley sounds: voice to the row's band shares, the era's ceiling, drive to the
    crest, natural end, the mix rule on the real mastered copy."""
    y = fx.finish(norm(y) * 0.9, SR, end_db=-80)
    y = voice_to(y, np.array(voice, float) * [1, 1, 1, 1.1, 1.8], 0.9)
    y = fx.era(norm(y) * 0.9, SR, fx.store_for(out))
    y = fx.limit_to_crest(y, SR, crest, ceiling_db=-1.0)
    y = fx.finish(y, SR, end_db=-72, fade_ms=3)
    y, rep = match(y, out, ceiling_db=-0.6)
    fx.write(out_path(out), y, SR, q=Q)
    print("%s L %.1f (ref %.1f) miss %+.1f peak %.2f" % (out, rep["L"], rep["L_ref"], rep["miss_db"], rep["peak"]))


def build_empty():
    """Dry fire: the hammer/striker falling on nothing: a small recorded lock click (CC0) cut to its
    first 40 ms and high-passed, over a synthesized metal tick."""
    out = "sfx/empty"
    rng = np.random.default_rng(77)
    x, _, _ = cr.load("342706_spacejoe_lock_3_open_lock_3", output="audio/" + out + ".ogg",
                      use="click layer, first 45 ms, pitched +12 %, high-passed", sr=SR)
    i = int(np.argmax(np.abs(x)))
    k = max(1, int(.0005 * SR))
    e = np.sqrt(np.convolve(x ** 2, np.ones(k) / k, "same"))
    j = i
    while j > 0 and e[j] > e[i] * 0.05:
        j -= 1
    x = fx.pitch(x[j:], 1.12)[:int(.045 * SR)]
    x = fx.eq(x, SR, [("hp", 600, 2), ("peak", 3200, 4, 1.0)]) * fx.decay(.045, SR, .04, attack=0.0002)
    tick = mech(rng, [2150, 3350, 4700, 6300], 0.03, 0.045, gains=[1, .8, .6, .3])
    body = mech(rng, [620, 1150, 1700], 0.02, 0.045, gains=[1, .7, .4])        # the small part it is set in
    y = fx.mix([(norm(x), 0, 0), (tick, 0.0, -6), (body, 0.0, -8)], SR, dur=0.05)
    finish_sfx(y, out, [0, 1, 30, 60, 9], 12.5)


def build_pump():
    """A generic action cycle: a clack back, a short slide, a clack forward ~0.2 s later (recorded
    toy-gun mechanism clicks, public domain, over synthesized metal modes)."""
    out = "sfx/pump"
    rng = np.random.default_rng(78)
    clicks = []
    for key, (a, b), pit in (("metal_legs_guns_and_gizmos", (34.01, 34.33), 0.9), ("metal_legs_guns_and_gizmos", (41.36, 41.68), 0.85)):
        x, _, _ = cr.load(key, output="audio/" + out + ".ogg", use="mechanism clack layer, pitched %+d %%" % round((pit - 1) * 100),
                          start=a, end=b, sr=SR)
        i = int(np.argmax(np.abs(x[:int(.15 * SR)])))
        x = fx.pitch(x[max(0, i - int(.001 * SR)):], pit)
        x = fx.eq(tame(x, 0.07, 0.3), SR, [("hp", 300, 2), ("peak", 2500, 3, 1.0)])
        clicks.append(norm(x))
    dur = 0.5
    back = fx.mix([(clicks[0], 0, 0), (mech(rng, [1350, 2250, 3600, 5100], 0.05, 0.3), 0.0, -16),
                   (mech(rng, [210, 380, 640], 0.04, 0.2), 0.0, -12)], SR)
    fwd = fx.mix([(clicks[1], 0, 0), (mech(rng, [1500, 2450, 3900, 5600], 0.055, 0.3), 0.0, -15),
                  (mech(rng, [190, 350, 600], 0.045, 0.2), 0.0, -11)], SR)
    # the slide runs from the first clack into the second (no gap between them)
    slide = fx.bandpass(fx.noise(0.19, SR, "white", rng), SR, 1500, 6500) * fx.env([(0, 0), (0.02, 1), (0.12, 0.55), (0.17, 0.9), (0.19, 0.3)], 0.19, SR)
    slide *= 10 ** (fx.lowpass(rng.standard_normal(len(slide)), SR, 60, 2) / 0.05 * 1.5 / 20)       # its scrape
    y = fx.mix([(back, 0.0, 0), (slide, 0.012, -17), (fwd, 0.2, 3)], SR, dur=dur)      # the forward stroke is the louder
    finish_sfx(y, out, [1, 12, 45, 36, 6], 14.5)


def build_shell():
    """A brass case landing: a small metal piece on a hard floor (public domain), pitched down an
    octave so its 7.8/13.8 kHz partials sit at 3.9/6.9 kHz (inside the 22 kHz store's band), first
    hit and two small bounces."""
    out = "sfx/shell"
    x, _, _ = cr.load("ringing_light_metal_piece_on_hard_floor", output="audio/" + out + ".ogg",
                      use="tink and bounce layer, pitched -45 % and -41 %", start=6.40, end=6.80, sr=SR)
    i = int(np.argmax(np.abs(x[:int(.1 * SR)])))
    x = fx.pitch(x[max(0, i - int(.0005 * SR)):], 0.55)
    x = fx.eq(x, SR, [("hp", 1800, 2)])
    x = tame(x, 0.01, 0.16)[:int(.25 * SR)]
    x2 = fx.pitch(x, 1.07)                     # the case's other end touching down, a hair higher
    y = fx.mix([(norm(x), 0, 0), (norm(x2) * fx.decay(len(x2) / SR, SR, 0.08), 0.018, -5),
                (norm(x) * fx.decay(len(x) / SR, SR, 0.05), 0.05, -19)], SR)
    finish_sfx(y, out, [0, 0.3, 12, 68, 16], 13.0)


# (build_pump is kept for reference only: sfx/pump was removed from the game, Nov 2026, and is not built)
EXTRAS = {"rpg": build_rpg, "explosion": build_explosion, "empty": build_empty, "shell": build_shell}


if __name__ == "__main__":
    main(sys.argv[1:])
