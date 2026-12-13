#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): the shipped world sounds (hit, headshot, swipe, hurt, build, break, door, step and the wind, embers
and flies loops) are now built by audio/sfx_world_el.py from ElevenLabs takes (audio/sfx_world_src/). Running this
file would overwrite them with the old library build. Kept for reference.

sfx_world.py: the world sounds (gore, melee, hurt, building, breaking, doors and three loops),
remade in the PS2 style (brief.md sections C, E and F).

    python3 audio/sfx_world.py [names...]      (no names: all; e.g. "hit headshot")

Writes UNMASTERED 48 kHz renders (mono; wind stereo) to audio/sfx/<name>.ogg (sfx.gd loads a file of a runtime
sound's name instead of its procedural version; wind, embers and flies are set to loop there by
SFX_LOOPS). audio/ps2.py masters them later (store 22.05 kHz, flies 16 kHz: VAG ADPCM, Gaussian
droop, 32 kHz Ogg; the loops cyclically). Seeded: a re-run gives the same files. Credits:
audio/credits/sfx_world.json (a run with names replaces only those outputs' rows).

Nobody can listen here: every choice below was judged from measurements (ps2check on mastered
copies) and old-vs-new spectrograms, never by ear.

HOW THE ERA IS MADE HERE
  Library recordings first (the era built its effects from sound libraries and field recordings,
  edited, pitched by playback rate and premixed into one short mono file): every one-shot below is
  2-4 recorded layers, onset-trimmed, high-passed so <80 Hz stays under its row's cap, pitched by
  varispeed only, premixed, given a little tanh crunch, cut on its own natural decay (finish()),
  and kept DRY: these all play through Sfx.play/play3d on the Spu bus, which adds the room live.
  The loops are beds made from long recordings, crossfaded into themselves (loop_xfade) and
  processed cyclically so the seam holds; they play on the dry SFX bus and are the space.

THE SOUNDS, WHAT THEY SIGNAL, WHERE THEY PLAY (grep scripts/ for each name)
  hit       bullet into a zombie: enemy.gd play3d -2 dB pitch_var 0.15 to 35 m (body shot), ragdoll.gd
            +2 dB pitch_var 0.2; ALSO the player's footstep today (player.gd:297, Sfx.play -26 dB,
            pitch_var 0.3, every 2.1 m). A punchy thud with a wet smack on it: the first 30 ms are
            the dull punch (so it still works as a step until step.ogg takes over), the squelch
            follows. Layers: hard_punch_flesh (the thud, high-passed 90 Hz), punch_gut pitched up
            3x (its 35 Hz boom moved to 100-200 Hz: the body), watermelon_smack (the wet crack,
            pitched 0.85x, short), stab_damage_monster's squish (the squelch). Both recordings ring
            at one hollow pitch (~400 Hz); those rings are cut (the squish's -14 dB, the smack's
            -8 dB, the smack shortened), so the squelch does not end on a fixed note.
  step      NEW (brief C): a boot on snow/dirt for the footstep, meant to take over hit's -26 dB
            footstep call (one-line change in player.gd, reported; until then nothing plays it).
            Layers: a snow footfall (walking_through_snow), punch_gut pitched 3x as the heel's
            weight, and the crunch of jump_into_snow; pitched 0.9x, high-passed 80 Hz. Level: hit's
            reference (the call it takes over; the toolkit's REF_ALIAS).
  headshot  the satisfying pop + splatter: enemy.gd play3d -2/0/+2 dB (pitch_var 0.1-0.15),
            ragdoll.gd +4 dB. A bone snap (breaking_spaghetti's single snap) on a hollow pop
            (watermelon_hit) and a wet crack (watermelon_smack, its 401 Hz ring cut and shortened),
            then a short splatter: six DIFFERENT wet drops (slime_wet_smacking clicks) at irregular,
            widening gaps (8-40 ms) from 30 ms, levels falling with +-3 dB scatter, each re-pitched
            0.9-1.2x and low-passed 5 kHz down to 3 kHz (wet plips, not a tick train), and the squish
            of stab_damage_monster pitched 1.2x with its ring cut (its leftover sits near 490 Hz,
            apart from hit's). A brighter second snap gives the crack its 2-6 kHz edge.
  swipe     zombie claws at the player (enemy.gd play3d -4 dB) and the repair hammer's whiff
            (repair_tool.gd Sfx.play -10 dB, pitch_var 0.15). A fwoosh: sword_swipe pitched 0.6x
            (a heavier arm), its quiet first 40 ms cut so the swell takes ~50 ms, a flat top, and
            a ~60 ms release past the point where the recording stops dead (its last
            60 ms mirrored and decayed); swipe_gs's swoosh (0.7x) on the swell
            for the air. Compressed and limited to a dense top (the old one held 0.3 s at full).
  hurt      the player hit (player.gd 0 dB pitch_var 0.1), the Shade's psychic hit (-4 dB), going
            down (+4 dB). A short male pain grunt ("uh!", male_pain_grunts' first grunt, pitched
            0.94x, its late breath eased into one decay) on a short body thud (hard_punch_flesh,
            high-passed 120 Hz). E1: the old hurt
            was a 70 Hz thump (98 % below 80 Hz) that a TV barely played, so the remake sits lower
            in full-range loudness (Lbar parity, brief 3).
  build     the multipurpose dry knock: placing a structure (net.gd / buildable.gd 3D 0 dB), a
            zombie hitting a structure (buildable.gd 3D -8 dB pitch_var 0.25 30 m), a zombie
            falling (enemy.gd _thud 3D -3 dB), the player landing (player.gd -14 dB pitch_var 0.2),
            the repair hammer (repair_tool.gd 3D 0/-4 dB), the foundry presses (foundry_fx.gd 3D
            -10 dB on beats 1 and 4). ONE knock (the hammer, the presses and the landing each
            fire it once per event, so a multi-knock file would double them): a hollow wooden
            knock (hollow_log_knocking, pitched 0.7x) also driven through four low modes
            (112-310 Hz, t60 0.07-0.2 s: the struck structure's body, the thud), a lower log knock
            pitched 1.7x, an anvil strike pitched 0.5x and damped as the metal edge, and a short
            rattle of loose steel scrap after it. Wood and metal together, so it is not a
            recognisably wood-only hammer blow (brief E).
  break     a structure destroyed (buildable.gd 3D +2 dB pitch_var 0.15; build-mode dismantle
            build_system.gd -4 dB). Crash, splinters, debris: a door slam pitched 0.75x and a
            felling-tree crack as the crash, bright splinter snaps (breaking_spaghetti) in the
            first 300 ms, and steel scrap tumbling (emptying steel scrap from a truck) decaying
            over ~1.3 s, with a low rumble following the debris (brown noise below 140 Hz,
            synthesized: no clean low debris in the library) and a synthesized floor thump (three
            low modes 62-120 Hz) under the crash, for the 3-12 % below 80 Hz.
  door      map doors (net.gd 3D -2 dB, on open and on close) and the weapon crate lid
            (weapon_crate.gd 3D 0 dB pitch_var 0.1). A wooden creak (squeaky_door's dense
            stick-slip stretch, pitched 0.88x, gently compressed: ratio 2, attack 10 ms, so the
            stick-slip pulses survive) swelling in over 18 ms, ending on the door's own thump AT
            0.42 s: door.gd swings the panel 1.75 rad at 4 rad/s (stops at 0.44 s) and the crate lid
            is 95 % shut by 0.43 s, so the thump lands as the motion stops. On it: a closet-door
            slam (pitched 0.85x, its settle decaying out naturally) and a latch click
            (tight_door_lock). 1.16 s.
  wind      the default bed (sfx.gd _ambient, non-positional, SFX bus: compound -9 dB, foundry
            -20 dB; the forest and the mine swap in their own beds). STEREO (allowed for this bed),
            11.6 s (old 8 s). Darker and colder than the forest wind: the howling-wind recording's
            moan (two different stretches, one per side, so L/R decorrelate), its whistle lines
            (900-940 and 690-750 Hz, 2 Hz wide, +16-19 dB in every second) clamped to the moan's
            own level by detone() (an STFT clamp to 5 dB over the 300 Hz running median) plus two
            broad -5/-6 dB cuts, and swelling with the gusts (swell^1.5); a gusting body (windy_day,
            high-passed 140 Hz) and a cold hiss (wind_in_forest, 1-7 kHz, its 5.1-5.5 kHz hump
            pulled down by a narrow -8 dB cut, the top open so it fades into the chain's ceiling)
            that rises with the slow common gusts. The old file's 41 Hz drone (59 % below 80 Hz) is
            gone, and no line stands more than 8 dB over its +-150 Hz neighbourhood in any second.
  embers    3D loop: the hearths (map.gd/forest.gd -8 dB), the camp fire (-4 dB), the foundry's
            ladle leaks (foundry.gd -14 dB, "a thin, steady hiss"); 40 m. Mono, 5.2 s (old 4 s).
            A soft 2-8 kHz hiss with sparse crackles and pops: a bonfire recording (wws
            bonfire) high-passed 850 Hz (its crackles and hiss, without the roar), and the dry
            grass fire's hiss high-passed 2 kHz.
  flies     3D loop: the corpse house (map.gd -4 dB, unit 14). Mono, 6.0 s (old 6 s, store 16 kHz).
            A buzz cloud: four voices cut from a bumblebee recording (f0 ~167 Hz) pitched
            1.1-1.4x to fly f0 185-235 Hz, each with its own slow pitch wander (circling: a
            Doppler-like +-4 %) and loudness wander (flies coming and going), the recording's
            bumps against the mic ducked out (declick), summed and crossfaded into a seamless loop.

LEVELS (the mix rule, brief section 3; measured on the real mastered copy)
  Every file matches the file it replaces (orig/sfx/<name>.wav): Mmax for the events (hit,
  headshot, swipe, build, break, door; step against hit's reference), integrated loudness for the
  loops; hurt by E1 (Lbar parity), see above. The wind is stereo against a mono reference and is
  compared as Godot plays it (+3.01 dB credit to the mono side).

TARGETS OUTSIDE THE ROW (reasons; ps2check on the mastered copies, last run 2026-11-17; every HARD
check passes for all eleven files)
  hit       attack 3.2 ms (<= 3), t20 17 ms (25-70), crest100 11.5 (7-11): the mix rule's peak
            window (today's -3.9 dBFS spike at Mmax -22.8) needs a sharp, light-saturated front;
            every denser variant tried (more drive, sustain kept up) put t20 in range but the peak
            under the window's floor (-5.4).
  headshot  attack 4.8 ms (<= 2): the pop and the snap peak a few ms after the first edge.
  swipe     tail40 105 ms (120-300): the release is fast by design (claws, a whiff); >6k 0.6 %
            (1-8): store 22.05 kHz plus the SPU droop leave little above 6 kHz; crest100 11.4 (6-10):
            the recording's flat top, limited to sit 0.3 dB inside the peak window's top.
  hurt      attack 4.5 ms (5-30): the body thud starts it; t20 116 ms (120-300); 250-2k 76 % (55-75);
            "dry" flags 2 envelope bumps at 178/347 ms: the grunt's own syllable and breath, not
            reflections.
  build     attack 3.4 ms (<= 2); t20 85 ms (20-60): ONE knock has to carry the old three-knock
            file's Mmax (-18.2) at a peak within 1.5 dB of its -4.4 dBFS, which only a held body
            (the modal ring and the rattle) does.
  break     "dry" flags 1 bump at 1011 ms: a late piece of debris landing.
  door      attack 421 ms (5-60), t20 142 ms (150-500), tail40 412 ms (500-1400): the file's peak is
            the door's stop thump at 0.42 s (synced to the panel), so all three are measured from
            the thump, not the creak (the creak itself swells in over 18 ms); a thump quieter than
            the creak would need the creak squashed again, losing its stick-slip pulses. "dry" flags
            2 bumps at 281/397 ms: the creak's stick-slip swells.
  (step, wind, embers, flies: every target in range. embers' 80-250 Hz 0.1 % is no row target: the
  bed is meant to be hiss and crackle, the old file's rumble gone.)

SOURCES (all from lib/, credited per output in audio/credits/sfx_world.json)
  impacts/hard_punch_flesh_gs, punch_gut_gs, watermelon_hit_gs, watermelon_smack_gs,
  stab_damage_monster_gs (CC BY 4.0, Gravity Sound); impacts/slime_wet_smacking (PD);
  wood/breaking_spaghetti, squeaky_door (PD); wood/hollow_log_knocking_gs, slam_closet_door_gs
  (CC BY 4.0, Gravity Sound); wood/wws_fellingachristmastree (CC BY 4.0, Work With Sounds);
  metal/wws_blacksmith8217sanvil, wws_emptyingsteelscrapfromatruck (CC BY 4.0, Work With
  Sounds); foley/sword_swipe_gs, swipe_gs, tight_door_lock_gs, jump_into_snow_gs (CC BY 4.0,
  Gravity Sound), foley/walking_through_snow (CC BY 4.0); voice/male_pain_grunts (PD);
  wind/howling_wind (CC0); wind/windy_day_gs, wind_in_forest_gs (CC BY 4.0, Gravity Sound);
  fire/wws_bonfireburning (CC BY 4.0), fire/dry_grass_burning_in_
  open_fireplace (PD); insects/hummel_bee (PD). Exact stretches: the credits file.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import warnings  # noqa: E402

import numpy as np  # noqa: E402

import ps2fx as fx  # noqa: E402

SR = fx.SR
GEN = "sfx_world"
NAMES = ["hit", "step", "headshot", "swipe", "hurt", "build", "break", "door", "wind", "embers", "flies"]
LOOPS = ("wind", "embers", "flies")
cr = fx.Credits(GEN)


def out(name):
    return os.path.join(fx.AUDIO, "sfx", name + ".ogg")


def rel_out(name):
    return "audio/sfx/%s.ogg" % name


def norm(x):
    return x / (np.max(np.abs(x)) + 1e-12)


def src(name, output, use, t0, t1):
    """A stretch of a lib recording at SR, credited to output."""
    x, _, _ = cr.load(name, output, use, start=t0, end=t1, sr=SR, quiet=True)
    return np.asarray(x, float)


def hit_at(x, floor_db=-30.0, pre_ms=1.0, fade_ms=1.0):
    """Start x at its first transient: cut everything before the first sample within floor_db of
    the peak (keeping pre_ms), with a fade_ms fade-in."""
    a = np.abs(x)
    i = int(np.argmax(a > a.max() * fx.undb(floor_db)))
    y = x[max(0, i - fx.n_(pre_ms / 1000, SR)):]
    return fx.fade_in(y, SR, fade_ms)


def tail(x, t60, hold=0.0, curve=1.0):
    """Impose a natural exponential decay after `hold` s (cuts a recording's room and noise floor)."""
    t = np.arange(len(x)) / SR
    g = np.ones(len(x))
    k = t > hold
    g[k] = 10 ** (-3 * ((t[k] - hold) / t60) ** curve)
    return x * g


def declick(x, fast_ms=1.5, slow_ms=40.0, over_db=3.0):
    """Duck short transients that stand more than over_db above the local (slow RMS) level: takes a
    recording's knocks and bumps out of a steady texture."""
    f = fx.rms_env(x, SR, fast_ms)
    s = fx.rms_env(x, SR, slow_ms)
    lim = s * fx.undb(over_db)
    g = np.minimum(1.0, lim / np.maximum(f, 1e-9))
    g = np.convolve(g, np.ones(fx.n_(0.003, SR)) / fx.n_(0.003, SR), "same")
    return x * g


def detone(x, lo, hi, over_db=5.0, nper=8192, smooth_hz=300.0):
    """Take narrow steady lines (whistles) out of a noisy texture: in each STFT frame (8192 points,
    5.9 Hz bins at 48 kHz) clamp every bin in lo-hi Hz to at most over_db above the spectrum's
    running median over smooth_hz. Broad resonances (a moan's hump) pass; 2-Hz-wide tones don't."""
    from scipy.ndimage import median_filter
    from scipy.signal import istft, stft
    f, _, Z = stft(x, SR, nperseg=nper, noverlap=nper * 3 // 4)
    mag = np.abs(Z)
    w = max(3, int(smooth_hz / (f[1] - f[0])) | 1)
    ref = median_filter(mag, size=(w, 1), mode="nearest") * fx.undb(over_db)
    band = ((f >= lo) & (f <= hi))[:, None]
    g = np.where(band & (mag > ref), ref / np.maximum(mag, 1e-12), 1.0)
    _, y = istft(Z * g, SR, nperseg=nper, noverlap=nper * 3 // 4)
    return fx.fit(y, len(x))


def lay(n_sec, layers):
    """Premix: layers of (x, at_s, gain_db)."""
    return fx.mix(layers, SR, dur=n_sec)


# ------------------------------------------------------------ gore and melee

def make_hit():
    o = rel_out("hit")
    punch = src("impacts/hard_punch_flesh_gs", o, "the thud (first 30 ms): the punch, high-passed 90 Hz", 0.05, 0.40)
    punch = tail(hit_at(punch), 0.07, hold=0.008)
    punch = fx.eq(punch, SR, [("hp", 90, 2), ("peak", 180, 5, 1.0), ("lp", 6000, 2)])
    gut = src("impacts/punch_gut_gs", o, "the body under the thud: a gut punch pitched up 3x (its 35 Hz boom to ~100-200 Hz)", 0.05, 0.40)
    gut = tail(hit_at(fx.pitch(gut, 3.0)), 0.05, hold=0.004)
    gut = fx.eq(gut, SR, [("hp", 80, 2), ("lp", 1200, 2)])
    smack = src("impacts/watermelon_smack_gs", o, "the wet crack: the smack, pitched 0.85x", 0.78, 1.10)
    smack = tail(hit_at(fx.pitch(smack, 0.85)), 0.06, hold=0.012)       # its hollow ring (401 Hz in the
    smack = fx.eq(smack, SR, [("hp", 120, 2), ("peak", 341, -8, 4), ("peak", 1100, 3, 1.0), ("hs", 2500, 9)])  # recording, 341 here) cut
    sq = src("impacts/stab_damage_monster_gs", o, "the squelch tail: its wet squish", 0.36, 0.60)
    sq = tail(fx.fade_in(sq, SR, 8), 0.12, hold=0.02)
    # the squish rings at one pitch (378-407 Hz, the smack's too): cut, so the squelch does not end
    # on one fixed hollow note; the mids come from the smack and the open final EQ instead
    sq = fx.eq(sq, SR, [("hp", 200, 2), ("peak", 395, -14, 2.5), ("lp", 5000, 2)])
    y = lay(0.22, [(norm(punch), 0.0, 0.0), (norm(gut), 0.0, -2.0), (norm(smack), 0.006, -4.0), (norm(sq), 0.028, -11.0)])
    y = fx.eq(y, SR, [("hp", 75, 2), ("ls", 260, 7), ("peak", 700, 3, 0.8), ("hs", 2200, 3)])     # weight at 100-250 Hz,
    y = fx.saturate(y, 2, "tanh")                                                                     # the smack's mids, a little edge
    return fx.transient(y, SR, attack_db=3, sustain_db=0)      # the sharp front the peak window needs


def make_step():
    o = rel_out("step")
    st = src("foley/walking_through_snow", o, "the footfall: one snow step, pitched 0.9x, high-passed 90 Hz", 8.03, 8.30)
    st = tail(hit_at(fx.pitch(st, 0.9), -24), 0.26, hold=0.03)
    st = fx.eq(st, SR, [("hp", 90, 2), ("peak", 250, 3, 1.0), ("lp", 4500, 2)])
    gut = src("impacts/punch_gut_gs", o, "the heel's weight: a gut punch pitched up 3x", 0.05, 0.40)
    gut = tail(hit_at(fx.pitch(gut, 3.0)), 0.05, hold=0.004)
    gut = fx.eq(gut, SR, [("hp", 80, 2), ("lp", 1000, 2)])
    cr_ = src("foley/jump_into_snow_gs", o, "the snow crunch on the step, pitched 0.9x", 0.07, 0.24)
    cr_ = tail(hit_at(fx.pitch(cr_, 0.9), -24), 0.08, hold=0.01)
    cr_ = fx.eq(cr_, SR, [("hp", 150, 2), ("lp", 5000, 2)])
    y = lay(0.20, [(norm(st), 0.0, 0.0), (norm(gut), 0.0, -8.0), (norm(cr_), 0.004, -7.0)])
    y = fx.eq(y, SR, [("hp", 80, 2), ("ls", 260, 2), ("peak", 1500, 3, 0.8), ("hs", 2200, 14)])
    return fx.saturate(y, 3, "tanh")         # light: the heel's front keeps the peak in its window


def make_headshot():
    o = rel_out("headshot")
    g = np.random.default_rng(3)
    snap = src("wood/breaking_spaghetti", o, "the bone snap: one dry snap", 3.49, 3.58)
    snap = tail(hit_at(snap, -24), 0.05, hold=0.003)
    snap = fx.eq(snap, SR, [("hp", 300, 2), ("peak", 2500, 5, 1.0)])
    crk = src("wood/breaking_spaghetti", o, "the bright edge of the crack: a second, brighter snap", 2.13, 2.20)
    crk = tail(hit_at(crk, -24), 0.03, hold=0.002)
    crk = fx.eq(crk, SR, [("hp", 1500, 2), ("lp", 9000, 2)])
    pop = src("impacts/watermelon_hit_gs", o, "the hollow pop: the hit, high-passed 100 Hz", 0.85, 1.10)
    pop = tail(hit_at(pop), 0.10, hold=0.01)
    pop = fx.eq(pop, SR, [("hp", 100, 2), ("peak", 200, 3, 1.0)])
    smack = src("impacts/watermelon_smack_gs", o, "the wet crack under the pop", 0.78, 1.10)
    smack = tail(hit_at(smack), 0.09, hold=0.02)          # shorter: its hollow 401 Hz ring is cut, not left to sing
    smack = fx.eq(smack, SR, [("hp", 150, 2), ("peak", 401, -8, 4), ("peak", 2200, 4, 1.0)])
    sq = src("impacts/stab_damage_monster_gs", o, "the splatter's squish, pitched 1.2x", 0.36, 0.66)
    sq = tail(fx.fade_in(fx.pitch(sq, 1.2), SR, 6), 0.15, hold=0.03)    # its one-pitch ring (378-407 Hz, ~475 Hz
    sq = fx.eq(sq, SR, [("hp", 250, 2), ("peak", 475, -16, 2.5), ("peak", 2500, 4, 1.0), ("lp", 8000, 2)])  # here) cut
    wet = src("impacts/slime_wet_smacking", o, "splatter drops: six different wet clicks scattered over 30-180 ms", 1.50, 2.52)
    layers = [(norm(pop), 0.0, -3.0), (norm(smack), 0.001, -3.0), (norm(snap), 0.0, 0.0), (norm(crk), 0.001, -3.0),
              (norm(sq), 0.030, -6.0)]
    # six different drops at irregular, widening gaps (not a tick train), levels falling with +-3 dB scatter,
    # low-passed 5 kHz down to 3 kHz so they read as wet plips rather than clicks
    at, gaps = 0.030, np.sort(g.uniform(0.008, 0.040, 6))
    for k, c in enumerate((0.043, 0.171, 0.479, 0.594, 0.807, 0.979)):  # clicks inside that stretch (s from its start)
        d = wet[fx.n_(c - 0.004, SR): fx.n_(c + 0.05, SR)]
        d = tail(fx.fade_in(d, SR, 2.0), 0.02 + 0.006 * k, hold=0.002)
        d = fx.eq(fx.pitch(d, g.uniform(0.9, 1.2)), SR, [("hp", 400, 2), ("lp", 5000 - 400 * k, 2)])
        layers.append((norm(d), at, -9.0 - 2.2 * k + g.uniform(-3, 3)))
        at += gaps[k]
    y = lay(0.42, layers)
    y = fx.eq(y, SR, [("hp", 75, 2), ("ls", 260, 6), ("peak", 900, 2, 0.8), ("hs", 5000, 5)])     # the pop's body, the crack's edge
    y = fx.saturate(y, 4, "tanh")
    return fx.limit_to_crest(fx.transient(y, SR, attack_db=2, sustain_db=-1), SR, 10.0, mode="limit")


def make_swipe():
    o = rel_out("swipe")
    sw = src("foley/sword_swipe_gs", o, "the fwoosh: pitched 0.6x (a heavier arm), its quiet first 40 ms cut", 0.0, 0.31)
    sw = fx.pitch(sw, 0.6)
    sw = fx.eq(sw, SR, [("hp", 110, 2), ("ls", 350, 9), ("peak", 1200, 2, 1.0), ("peak", 3000, 2, 1.0), ("hs", 6500, -4)])
    sw = hit_at(sw, -22, pre_ms=0, fade_ms=3)      # the swell starts audible: ~45 ms to the top, not 95
    e = fx.rms_env(sw, SR, 5)
    end = int(np.where(e > e.max() * fx.undb(-14))[0][-1])          # where the recording stops dead
    rel = sw[end - fx.n_(0.06, SR):end][::-1]     # mirror 60 ms past the dead stop and decay it to -90 dB:
    rel = rel * 10 ** (-4.5 * np.linspace(0, 1, len(rel)) ** 0.8)
    sw = np.concatenate([sw[:end], rel])           # a fast (~60 ms) release, not a chop
    air = src("foley/swipe_gs", o, "the air edge on the swell: its swoosh pitched 0.7x", 0.05, 0.22)
    air = fx.pitch(air, 0.7)
    air = fx.eq(air, SR, [("hp", 500, 2), ("lp", 8000, 2)])
    air = fx.fade_out(tail(air, 0.10, hold=0.10), SR, 30)       # no chopped end on the air layer
    k = int(np.argmax(fx.rms_env(sw, SR, 10))) - int(np.argmax(fx.rms_env(air, SR, 10)))
    y = lay(0.40, [(norm(sw), 0.0, 0.0), (norm(air), max(0, k) / SR, -6.0)])
    y = fx.eq(y, SR, [("ls", 300, 4), ("hs", 2200, 7)])          # the air's edge, so it survives the SPU droop (brief: 2-6 kHz 15-35 %)
    y = fx.compress(y, SR, threshold_db=-14, ratio=4, attack_ms=3, release_ms=40, knee_db=6)
    y = fx.limit_to_crest(y, SR, 7.5, mode="limit")
    return y * fx.env([(0, -20.0), (0.08, 0.0)], len(y) / SR, SR, curve="cos", db=True)    # the swell (brief: 40-120 ms)


def make_hurt():
    o = rel_out("hurt")
    gr = src("voice/male_pain_grunts", o, "the pain grunt (\"uh!\", the file's first grunt), pitched 0.94x", 0.50, 0.95)
    gr = fx.pitch(hit_at(gr, -30, pre_ms=3, fade_ms=3), 0.94)
    gr = tail(gr, 0.45, hold=0.17)                 # ease the grunt's late breath bumps into one decay
    gr = fx.eq(gr, SR, [("hp", 100, 2), ("ls", 250, 3), ("peak", 900, -3, 0.8), ("hs", 1800, 10), ("peak", 3200, 8, 1.0), ("lp", 6500, 2)])
    th = src("impacts/hard_punch_flesh_gs", o, "the body thud: the punch, high-passed 120 Hz", 0.05, 0.30)
    th = tail(hit_at(th), 0.08, hold=0.01)
    th = fx.eq(th, SR, [("hp", 120, 4), ("peak", 250, 3, 1.0), ("lp", 4000, 2)])
    y = lay(0.55, [(norm(th), 0.0, 0.0), (norm(gr), 0.008, -1.0)])
    return fx.saturate(y, 4, "tanh")


# ------------------------------------------------------------ building and breaking

def make_build():
    o = rel_out("build")
    kn = src("wood/hollow_log_knocking_gs", o, "the knock: one hollow wooden knock, pitched 0.7x", 3.18, 3.32)
    kn = tail(hit_at(fx.pitch(kn, 0.7)), 0.12, hold=0.006)
    kn = fx.eq(kn, SR, [("hp", 120, 2), ("peak", 400, 3, 1.0), ("lp", 3000, 2)])
    boom = src("wood/hollow_log_knocking_gs", o, "the thud: a low log knock's boom pitched up 1.7x", 2.70, 2.86)
    boom = tail(hit_at(fx.pitch(boom, 1.7)), 0.16, hold=0.005)
    boom = fx.eq(boom, SR, [("hp", 60, 2), ("lp", 1000, 2)])
    anv = src("metal/wws_blacksmith8217sanvil", o, "the metal edge: an anvil strike pitched 0.5x, damped", 16.50, 16.80)
    anv = tail(hit_at(fx.pitch(anv, 0.5)), 0.06, hold=0.004)
    anv = fx.eq(anv, SR, [("hp", 200, 2), ("lp", 3500, 2)])
    rat = src("metal/wws_emptyingsteelscrapfromatruck", o, "the rattle after the knock: loose steel scrap", 39.53, 39.80)
    rat = tail(fx.fade_in(rat, SR, 15), 0.16, hold=0.04)
    rat = fx.eq(rat, SR, [("hp", 300, 2), ("lp", 4000, 2)])
    body = fx.modes(kn, SR, [112, 168, 236, 310], [0.20, 0.14, 0.10, 0.07], gains=[1.0, 0.8, 0.6, 0.4])   # the structure's
    body = fx.saturate(norm(body), 4, "tanh")                                                            # body, rung by the knock
    y = lay(0.40, [(norm(kn), 0.0, 0.0), (norm(body), 0.0, -6.0), (norm(boom), 0.0, -8.0), (norm(anv), 0.001, -12.0),
                   (norm(rat), 0.02, -10.0)])
    y = fx.eq(y, SR, [("hp", 70, 2), ("hs", 3000, -4)])
    return fx.limit_to_crest(fx.saturate(y, 6, "tanh"), SR, 8.2)


def make_break():
    o = rel_out("break")
    g = np.random.default_rng(7)
    slam = src("wood/slam_closet_door_gs", o, "the crash: the slam, pitched 0.75x", 0.68, 1.30)
    slam = tail(hit_at(fx.pitch(slam, 0.75)), 0.35, hold=0.02)
    slam = fx.eq(slam, SR, [("hp", 70, 2), ("peak", 300, 3, 1.0)])
    crack = src("wood/wws_fellingachristmastree", o, "the wood crack: the trunk giving way", 33.98, 34.40)
    crack = tail(hit_at(crack, -20), 0.25, hold=0.03)
    crack = fx.eq(crack, SR, [("hp", 150, 2), ("peak", 1500, 3, 1.0)])
    scrap = src("metal/wws_emptyingsteelscrapfromatruck", o, "the debris: steel scrap tumbling, fading over 1.2 s", 31.00, 32.40)
    scrap = fx.fade_in(scrap, SR, 20) * fx.env([(0, 1.0), (0.3, 0.8), (0.9, 0.25), (1.4, 0.003)], len(scrap) / SR, SR, curve="exp")
    scrap = fx.eq(scrap, SR, [("hp", 150, 2), ("hs", 4500, 6), ("lp", 9000, 2)])
    # the heavy pieces landing under the scrap: a low rumble following the debris (synthesized; the
    # library has no clean low debris; the brief wants 3-12 % below 80 Hz across the whole crash)
    rum = fx.eq(fx.noise(len(scrap) / SR, SR, "brown", rng=g), SR, [("hp", 35, 2), ("lp", 140, 4)])
    rum = norm(rum) * fx.follow(scrap, SR, 5, 120) / (np.max(np.abs(scrap)) + 1e-12)
    sp = src("wood/breaking_spaghetti", o, "splinters: three bright snaps", 1.90, 2.50)
    snaps = []
    for c in (0.07, 0.25, 0.52):
        d = sp[fx.n_(c - 0.005, SR): fx.n_(c + 0.06, SR)]
        snaps.append(fx.eq(tail(fx.fade_in(d, SR, 0.5), 0.04, hold=0.005), SR, [("hp", 800, 2)]))
    boom = src("wood/hollow_log_knocking_gs", o, "the low boom under the crash", 2.70, 2.95)
    boom = tail(hit_at(boom), 0.25, hold=0.01)
    boom = fx.eq(boom, SR, [("hp", 30, 2), ("lp", 400, 2)])
    kick = fx.lowpass(fx.noise(0.02, SR, rng=g), SR, 250, 2) * fx.decay(0.02, SR, 0.02)
    sub = fx.modes(kick, SR, [62, 88, 120], [0.45, 0.35, 0.25])      # the floor taking the weight (synthesized)
    layers = [(norm(slam), 0.0, 0.0), (norm(crack), 0.004, -4.0), (norm(boom), 0.0, -6.0), (norm(sub), 0.0, -3.0),
              (norm(scrap), 0.03, -10.0), (norm(rum), 0.03, -25.0)]
    for k, d in enumerate(snaps):
        layers.append((norm(d), 0.05 + 0.09 * k + 0.02 * g.random(), -10.0 - 2 * k))
    y = lay(1.5, layers)
    return fx.saturate(y, 5, "tanh")


def make_door():
    o = rel_out("door")
    c0 = 6.61                                      # the thump (6.98 s in the recording) lands at 0.42 s: the door panel
    cre = src("wood/squeaky_door", o, "the creak and the door's own thump: its dense stick-slip stretch, pitched 0.88x", c0, 7.30)
    cre = fx.pitch(cre, 0.88)
    cre = fx.fade_in(cre, SR, 18)
    cre = fx.eq(cre, SR, [("hp", 120, 2), ("ls", 350, 8), ("peak", 1000, -2, 0.7), ("peak", 2800, 1, 1.0), ("lp", 4500, 2)])
    # (door.gd: 1.75 rad at 4 rad/s) stops at 0.44 s, the crate lid is 95 % shut by 0.43 s
    cre = fx.compress(norm(cre), SR, threshold_db=-20, ratio=2, attack_ms=10, release_ms=60, knee_db=6)  # evened, the
    t_thump = (6.98 - c0) / 0.88                                                   # stick-slip pulses kept
    slam = src("wood/slam_closet_door_gs", o, "the wooden body of the thump: the slam, pitched 0.85x", 0.68, 1.40)
    slam = tail(hit_at(fx.pitch(slam, 0.85)), 1.2, hold=0.03)       # its settle decays out, no chop at the end
    slam = fx.eq(slam, SR, [("hp", 100, 2), ("lp", 5000, 2)])
    lat = src("foley/tight_door_lock_gs", o, "the latch catching on the thump", 0.30, 0.60)
    lat = tail(hit_at(lat), 0.10, hold=0.005)
    lat = fx.eq(lat, SR, [("hp", 400, 2), ("lp", 6000, 2)])
    n = len(cre) / SR
    cre = cre * fx.env([(0, 1.0), (t_thump + 0.03, 1.0), (n, 0.0)], n, SR, curve="exp")
    y = lay(n + 0.6, [(norm(cre), 0.0, 0.0), (norm(slam), t_thump, -3.0), (norm(lat), t_thump + 0.004, -12.0)])
    return fx.limit_to_crest(fx.saturate(y, 3, "tanh"), SR, 10.0, mode="limit")


# ------------------------------------------------------------ loops

def make_wind():
    o = rel_out("wind")
    dur, xf = 11.6, 1.5
    tot = dur + xf
    hl = src("wind/howling_wind", o, "the moan, left side (a 13 s stretch)", 44.0, 44.0 + tot)
    hr = src("wind/howling_wind", o, "the moan, right side (another 13 s stretch)", 92.0, 92.0 + tot)
    al = src("wind/windy_day_gs", o, "gusting body, left (high-passed 140 Hz)", 1.0, 1.0 + tot)
    ar = src("wind/windy_day_gs", o, "gusting body, right (another stretch)", 8.5, 8.5 + tot)
    sl = src("wind/wind_in_forest_gs", o, "the cold hiss, left (high-passed 1 kHz, low-passed 6 kHz)", 14.0, 14.0 + tot)
    sr_ = src("wind/wind_in_forest_gs", o, "the cold hiss, right (another stretch)", 30.0, 30.0 + tot)

    def side(h, a):
        # the recording's whistle sits on narrow lines that wander only a little (900-940 and
        # 690-750 Hz): detone() clamps those lines to the moan's own level, and two broad cuts
        # take the rest of the whistle region down, so it moans rather than whistles one pitch
        h = fx.eq(detone(h, 500, 1300), SR, [("hp", 130, 2), ("peak", 920, -6, 3), ("peak", 725, -5, 3), ("lp", 4000, 2)])
        a = fx.eq(a, SR, [("hp", 140, 2), ("ls", 250, -2), ("peak", 3000, 6, 0.7), ("lp", 7500, 2)])
        return fx.rms_db(a) - fx.rms_db(h), h / (np.sqrt(np.mean(h ** 2)) + 1e-12), a / (np.sqrt(np.mean(a ** 2)) + 1e-12)
    t = np.arange(fx.n_(tot, SR)) / SR
    swell = 0.62 + 0.38 * np.sin(2 * np.pi * t / dur * 2 + 0.7) * np.sin(2 * np.pi * t / dur * 3 + 2.0)  # slow gusting
    def hiss(x):
        # the recording's 5.1-5.5 kHz hump pulled down with a narrow cut (not a 1 kHz-wide bandstop: that
        # left a static hole), and the top left open to 7 kHz so it fades into the chain's ceiling
        x = fx.eq(x, SR, [("hp", 1000, 2), ("peak", 5280, -8, 6), ("lp", 7000, 2)])
        return x / (np.sqrt(np.mean(x ** 2)) + 1e-12)
    _, h1, a1 = side(hl, al)
    _, h2, a2 = side(hr, ar)
    # the moan and the hiss rise with the gusts (the moan swells, never a steady whistle)
    L = 0.8 * h1 * swell ** 1.5 + 0.7 * a1 * swell + 0.75 * hiss(sl) * swell ** 2
    R = 0.8 * h2 * swell ** 1.5 + 0.7 * a2 * swell + 0.75 * hiss(sr_) * swell ** 2
    y = fx.stereo(L, R)
    return fx.loop_xfade(y, SR, xf, n_out=fx.n_(dur, SR), power=True)


def make_embers():
    o = rel_out("embers")
    dur, xf = 5.2, 0.6
    tot = dur + xf
    b = src("fire/wws_bonfireburning", o, "crackles and pops (high-passed 1.5 kHz: no roar)", 12.0, 12.0 + tot)
    b = fx.eq(b, SR, [("hp", 850, 2), ("peak", 3000, 2, 0.8), ("lp", 8000, 2)])
    h = src("fire/dry_grass_burning_in_open_fireplace", o, "the soft hiss (high-passed 2 kHz)", 4.0, 4.0 + tot)
    h = fx.eq(h, SR, [("hp", 2000, 4), ("lp", 8000, 2)])
    y = norm(b) + 0.25 * norm(h)
    return fx.loop_xfade(y, SR, xf, n_out=fx.n_(dur, SR), power=True)


def make_flies():
    o = rel_out("flies")
    dur, xf = 6.0, 1.0
    tot = dur + xf
    g = np.random.default_rng(5)
    n = fx.n_(tot, SR)
    t = np.arange(n) / SR
    y = np.zeros(n)
    voices = [(16.2, 1.12), (19.0, 1.25), (30.5, 1.33), (2.2, 1.40)]     # (start s in the file, pitch)
    for k, (t0, r) in enumerate(voices):
        # read enough of the bee for the varispeed (pitch up eats the file faster)
        x = src("insects/hummel_bee", o, "fly voice %d: the bee's buzz pitched %.2fx with a slow wander" % (k + 1, r), t0, t0 + tot * r * 1.1 + 0.2)
        wob = 1 + 0.04 * np.sin(2 * np.pi * (0.13 + 0.07 * k) * np.linspace(0, len(x) / SR, len(x)) + g.random() * 6.28)
        v = fx.fit(fx.varispeed(x, r * wob), n)
        amp = 0.55 + 0.45 * np.sin(2 * np.pi * (0.21 + 0.09 * k) * t + g.random() * 6.28) ** 2
        v = declick(v)                                            # the bee's bumps against the mic out
        y += norm(fx.eq(v, SR, [("hp", 120, 2), ("ls", 260, 6), ("hs", 1800, 11), ("lp", 6000, 2)])) * amp
    return fx.loop_xfade(y, SR, xf, n_out=fx.n_(dur, SR), power=True)


MAKERS = {"hit": make_hit, "step": make_step, "headshot": make_headshot, "swipe": make_swipe, "hurt": make_hurt,
          "build": make_build, "break": make_break, "door": make_door, "wind": make_wind, "embers": make_embers,
          "flies": make_flies}


# ------------------------------------------------------------ levels and writing

def fit_level(y, name):
    """The mix rule (brief 3) on the mastered preview: match_ref's level; for class M, if the peak
    sits over its window (or within 0.3 dB of its top, so the final chain can't flip it), a gentle
    limiter takes the excess off the transient and the level is matched again (reported as
    limit_db). A limiting pass that does not lower the mastered peak by 0.1 dB is undone when the
    result before it was already inside the window (the mastered peak is then set by the chain,
    not by the sample peak, and more limiting would only flatten the transient)."""
    rel = "sfx/" + name
    y = fx.normalize(y, -1.0)
    lim, prev = 0.0, None
    for _ in range(6):
        z, rep = fx.match_ref(y, SR, rel)
        if prev is not None and prev[1]["peak_ok"] and rep["peak"] > prev[1]["peak"] - 0.1:
            z, rep = prev[0], prev[1]
            lim -= prev[2]
            break
        if rep["cls"] != "M" or rep["peak"] < rep["peak_lo"] or (rep["peak_ok"] and rep["peak"] <= rep["peak_hi"] - 0.3):
            break
        over = rep["peak"] - (rep["peak_hi"] - 0.4)
        prev = (z, rep, over)
        y = fx.limit(z, SR, fx.peak_db(z) - over, release_ms=40.0)
        y = fx.era(y, SR, rel)
        lim += over
    rep["limit_db"] = lim
    return z, rep


def refinish(y):
    """finish() again after the level fit, with a guard: when finish() finds no point to cut at, its
    fallback multiplies the last 60 ms by 10 ** ((end_db - 16 - lvl) / 20 * u), which is a BOOST of
    up to tens of dB when the file already ends below end_db - 16 (ps2fx bug, reported; the old door
    hit it: -38 dB at its end). Here that case gets a plain falling fade over the last 30 ms instead."""
    with warnings.catch_warnings(record=True) as w:
        warnings.simplefilter("always")
        z = fx.finish(y, SR, end_db=-66.0)
    if not any("never decays" in str(m.message) for m in w):
        return z
    k = min(len(y), fx.n_(0.03, SR))
    u = np.linspace(0, 1, k)
    g = 10 ** (-1.5 * u) * (0.5 + 0.5 * np.cos(np.pi * u))     # -30 dB and a cosine to zero
    y = np.array(y, float)
    y[-k:] *= g if y.ndim == 1 else g[:, None]
    return y


def build(name, verbose=True):
    y = MAKERS[name]()
    if name in LOOPS:
        y, rep = fit_level(y, name)        # ps2.py band-limits loops itself, cyclically
        rep["limit_db"] = 0.0
    else:
        y = fx.finish(y, SR, end_db=-72.0)      # cut low: era() takes the HF spikes off the peak, which lifts
                                                # the tail re the peak by up to ~7 dB (door)
        for _ in range(3):
            y, rep = fit_level(y, name)
            if fx.check_oneshot(y, SR)["end_db"] <= -61:
                break
            y = refinish(y)
    fx.write(out(name), y, SR)
    if verbose:
        print("%-8s L %.1f (ref %.1f) miss %+.2f  peak %.2f [%s..%s] ok=%s/%s  gain %+.1f  limited %s  peak-limit %.1f dB" % (
            name, rep["L"], rep.get("L_ref", float("nan")), rep["miss_db"], rep["peak"],
            "%.1f" % rep["peak_lo"] if "peak_lo" in rep else "-", "%.1f" % rep["peak_hi"] if "peak_hi" in rep else "-",
            rep["level_ok"], rep["peak_ok"], rep["gain_db"], rep["limited"], rep["limit_db"]), flush=True)
    return y, rep


def dump_credits(names):
    """Write audio/credits/sfx_world.json, keeping rows of outputs not rebuilt in this run."""
    path = os.path.join(fx.CREDITS_DIR, GEN + ".json")
    keep = []
    if os.path.exists(path) and set(names) != set(NAMES):
        built = {rel_out(n) for n in names}
        with open(path) as f:
            keep = [r for r in json.load(f) if r["output"] not in built]
    rows = keep + [r for r in cr.entries if r not in keep]
    rows.sort(key=lambda r: (r["output"], r["source"], r["use"]))
    os.makedirs(fx.CREDITS_DIR, exist_ok=True)
    with open(path, "w") as f:
        json.dump(rows, f, indent=1)
    return path


def main(argv):
    names = argv or NAMES
    for n in names:
        if n not in MAKERS:
            raise SystemExit("unknown sound %r (one of %s)" % (n, " ".join(NAMES)))
    for n in names:
        build(n)
    print("credits:", dump_credits(names))


if __name__ == "__main__":
    main(sys.argv[1:])
