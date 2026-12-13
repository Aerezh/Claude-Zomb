#!/usr/bin/env python3
"""
PARTLY SUPERSEDED (Dec 2026): flamer_dry and flamer_vent now come from ElevenLabs takes
(audio/flamer_el.py). This file still owns the firing sequence (ignite, loop, ghosts, rumble, stop,
relight, flamer_env.json); do not run it for dry/vent (it would overwrite them with the old synthesis).

THE BRAZIER's firing sounds (the heavy flamethrower; spec section 7.2), in the PS2 style (brief.md:
mono, dry, voiced for a TV, band-limited by the 24 kHz store; the start-up by a 32 kHz one). Seven files in
audio/flamer/, and an eighth under the firing: the ghost layer (flamer_ghosts, stereo, on its own player):

  flamer_ignite   3.36 s. The 3.0 s charge: a monstrous metal start-up, DESIGNED in layers and matched to
                  the reference start-up by measurement (ignite t = clip t + 0.20). The rig plays it from
                  position 0 when the trigger is held (and resumes it at charge x 3.0 s after a vent), pitch
                  1.0 exactly: it is timed.
                  0.000 the ignition lever and the gas valve crack open (a heavy iron clack, a valve tsss);
                  0.08 THE BITE: an angle-grinder slams onto iron (a struck-and-scraped plate rings ~30
                  modes 1-11 kHz out over ~1 s, a sub drop 78 -> 42 Hz) and from 0.13 s the whole thing is at full
                  ferocity, stationary like the clip (+-0.8 dB): the GRINDER (dense friction noise, the
                  wheel's grit AM at 260-400 impacts/s, a swept feedback comb), the IRON's ~30 sharp
                  lines on their measured tracks (the struck plate's modes as it opens, then the locked
                  squeal 2936 Hz with its 5873 Hz 2nd, 2065 with its 6194, 1180, 1713, 2009, 2239, 2323,
                  2695, 2910 Hz, the screech's own partials; each at the clip's prominence over the rest,
                  40 ms at a time), two rough stick-slip SQUEALS at 4031 and 4474 Hz, the gliding SCREECH (the clip's contour 3.5 -> 3.78 kHz, catching at 2.02 s and
                  gliding 3.78 -> 4.2 kHz: three wobbling sub-lines ring-modulated by a 70 -> 125 Hz
                  carrier, rough FM, driven through an asymmetric waveshaper; sample-and-hold + 6-bit
                  grit under it; the clip's lead-in strands flare and wobble, its sub-lines near equal and
                  flickering until the catch; from the catch its OCTAVE 7.5 -> 8.5 kHz, each strand's phase
                  doubled, at the clip's measured prominence), a feral GROWL in the chest (a jittery, period-doubling glottal pulse
                  train through a huge throat's formants, breath noise, and the chamber resonance itself:
                  137 -> 87 -> 83 Hz, then a broad ~60 Hz roar after the catch, its 43/130/174 Hz
                  period-doubled partials as in the clip), a second sub drop at the catch (92 -> 52 Hz)
                  over a held 50-58 Hz pressure; all of it saturated, matched to the clip's 1/3-octave
                  band envelope (100 ms, every 50 ms) by a slow time-varying EQ, squeezed to its density
                  (crest ~10 dB, nothing past ~3.3 sigma), its low end (25-200 Hz) set to the clip's long-term
                  balance before and after the catch; stored at 32 kHz, its sizzle reaching 13 kHz as the clip's;
                  2.984-3.000 the build ducks into THE WHOOMPH at 3.000: a fuel-air ball catching (a
                  broadband crack, a 60-300 Hz fireball body, a sub boom falling 66 -> 38 Hz with its
                  saturated harmonics, the roar blooming out of it); its tail decays under the loop that
                  starts on the same frame. Any position can be a start (the rig fades it in over 15 ms
                  when it resumes mid-charge).
  flamer_loop     4.00 s, seamless by construction (every part is made circularly; Godot loops it;
                  ps2.py masters it cyclically). The burning jet held like a DRAGON: a bright, scooped
                  broadband roar (a 400-800 Hz scoop, a broad bump at 1.6 kHz, flat air to 8 kHz, surging
                  +-1 dB at 0.75-4 Hz with an 80-160 Hz flicker grain above 700 Hz, fuel pops ~24/s) over
                  a far heavier low end: ONE steady sub (38.5 Hz with its 2nd at 77 Hz, locked in sine
                  phase: no beating partials, no sub-harmonic, no lopsided wave; it surges a fifth of a
                  semitone and ~1 dB with a slow BREATH at 0.5-1.25 Hz) and its steady 115/154/193 Hz
                  harmonics for a TV; above it the dragon's SNARL: irregular glottal pulses at ~77 Hz (each
                  period its own, missed and split pulses, each its own strength: a rasp, not a flutter)
                  and the breath noise they chop, through jaws whose formants open and close with the
                  breath (F1 270 -> 590 Hz, F2 780 -> 1400 Hz, a chest at 140 Hz; +-6.5 dB per breath std
                  over 260 Hz, 30 % of that under it), their crests driven (grit to 2.6 kHz); a BARK where
                  each breath surge starts (~4 a loop: the snarl +9 dB, the jaws flung open, harder drive,
                  the pulses tearing, a cough through the open jaws). The roar's
                  low end under 400 Hz driven once more (asymmetric tanh), then 16 dB of its own noise
                  taken out around 200 Hz (the snarl owns the throat's band); the long-term spectrum set
                  to the plain roar's lifted by DRAGON_LIFT (+4 dB 25-63 Hz as one gain, +5 dB 100-160 Hz,
                  +2.5 at 315, 0 from 630 Hz), with density between the passes (a lower knee: the loop
                  reaches its loudness with no limiter, whose gain riding the snarl's pulses would pump the
                  sub). It starts low in its breath, rising (the jet blooms out of the whoomph), its sub
                  meeting the whoomph's tail out of phase.
                  WHAT CHANGED (Nov 2026, the de-warbled loop): the user liked the dragon but "the warbling
                  doesn't sound ferocious. It sounds like a broken sub woofer". It was the low end: three
                  wandering sub partials (32-67 Hz) beating against each other and heaving 5.5 dB per std
                  with the breath, under a throat buzzing at 44 Hz, period-doubled so a sub-harmonic warbled
                  at ~22 Hz, all of it driven through one tanh together (the throat's pulses pumped the
                  partials). Measured on the mastered loop: the 20-60 Hz band's AM at 4-30 Hz was 41 % (now
                  ~4 %), at 0.5-4 Hz 50 % (now ~12 %); 7.6 % of the low end's energy sat at 15-35 Hz (now
                  0.05 %); its 20-80 Hz 50 ms level moved 4.3 dB std (now 0.8). A woofer flapping on a beat
                  is what that sounds like. So the WEIGHT is now one steady partial: 38.5 Hz (154 whole cycles
                  in the 4.00 s loop, so it is seamless without a phase jump; its 77/115/154 Hz harmonics clear
                  of the 50/60 Hz mains family a TV hums at; under the 45 Hz the old throat sat at, inside
                  the 32-67 Hz the reference's partials span), its 2nd locked to it in sine phase (a
                  symmetric wave: nothing lopsided to flap), level all but still (1.2 dB per breath std), kept
                  out of every tanh. The partials are still MEASURED (P0: the spectrum DRAGON_LIFT lifts) but
                  never played. The FEROCITY moved up to 80-2600 Hz, where a TV plays it and a growl lives:
                  the snarl and its barks (rough 150-800 Hz 42 -> 45.5 %, its modulation spectrum flat
                  instead of one 47 Hz buzz line). Loudness, the band balance (within ~0.4 dB at 80 Hz-8 kHz;
                  20-40 Hz +4.5 dB, 40-80 Hz -3.4 dB: the one partial sits at 38.5) and flamer_env.json's loop
                  values (min 0.73, mean 0.80, max 0.88) moved little.
  flamer_stop     0.81 s. THE SLAP: the fuel gate, a massive iron plate, dropping shut on its seat on
                  release from firing. A 0.45 ms contact crack (under 3.5 kHz) and an air "smack"
                  (250 Hz-2.6 kHz, 8 ms), a dense, clamped modal plate (f11 84 Hz, was 196; modes to 4 kHz,
                  rolled off over 900 Hz: little high grain; f11 t60 0.34 s), the gate's mass: a deep
                  body thump falling 92 -> 42 Hz in ~20 ms with the tank shell's 84 -> 66 Hz, saturated,
                  and the cut jet's pressure slamming back through the manifold (a saturated sub boom
                  48 -> 29 Hz), the body driven (asymmetric tanh); two bounces (21 and 34 ms: "ka-THAK"),
                  the cut jet collapsing in ~0.1 s, and the manifold's dark iron ring (100/145/242/388 Hz,
                  was 220/321/536/858; t60 0.6-0.32 s), -40 dB by ~0.43 s; the file is cut at -72 dB
                  so the mastered tail trails <= 20 ms.
  flamer_rumble   2.51 s (silent from 2.500). THE LOW ROAR after the slap: the residual fire in the nozzle
                  and manifold, its envelope baked to the charge meter (rig: HOT holds flame_charge at 1.0
                  for FLAME_HOT_T 1.0 s, then VENTING drains it to 0 in FLAME_VENT_T 1.5 s): full through
                  HOT, then amplitude ~ meter ** 0.45 (-2.7 dB at half a bar, -5.4 at a quarter, -9 at a
                  tenth: heard over the ambience to the end), closing over 60 ms into exactly 0 at
                  2.500 s. The loop's spectrum below ~800 Hz (more chest at 100-300 Hz, where a TV
                  plays it; the sub 1 dB down: the heavier loop's weight carried on), its three heaving sub
                  partials (their saturation's 75-240 Hz harmonics 4 dB under them), the flame gasping (5.5 -> 2.2 Hz)
                  and four soft gulps of fuel vapour; its low-pass darkens 800 -> 380 Hz and the sub
                  sags 15 % as the meter empties. Never above 1.1 kHz. Played on release from firing only (the rig cuts
                  it with a short fade on a relight, a recharge or an abort).
  flamer_relight  0.50 s. Re-pressing while hot: an igniter tick and a quick whoomph at 0.030 s (its sub
                  boom and the roar's sub flutter under it).
  flamer_vent     0.80 s. A charge let go: the relief valve's heavy iron thunk (modes 66/148/262/470 Hz,
                  was 150/340/620/1150; a body thump 88 -> 40 Hz; driven), its low whump (46 -> 27 Hz)
                  and the pressure bleeding off (a 2-6 kHz hiss falling in pitch and level, a 28-110 Hz
                  rumble under it). The rig plays it scaled by the charge.
  flamer_dry      1.10 s. The canister runs dry mid-burn: three stuttering, weakening whoomphs (each
                  with its sub boom), a gurgle and a spit of the last fuel, a dry hiss.
  flamer_ghosts   28.00 s STEREO (7 x the loop, seamless by construction; ps2.py LOOPS: mastered cyclically).
                  THE DAMNED AND THE PHANTOMS: the voices of the burned under the roar (the user: "phantom-like
                  and ghostly noises layered under the main sound to make it sound like a true warcrime of a
                  weapon"). Its own loop on its own player, never mixed into flamer_loop (a 4 s loop would
                  repeat them every 4 s, and the jet's flamer_env.json would follow them). Everything is
                  formant voice synthesis (gvoice: a glottal pulse with jitter, shimmer, period doubling,
                  cracks, aspiration and fry through five moving vowel resonators):
                    WAILS    13 drawn-out wails (280-620 Hz: a scoop up, a held cry, a glide down 0.6-1.4
                             octaves through oo-oh-aw-uh), men's and women's/children's throats, each doubled
                             by itself detuned and late plus a faint sub-1.2 Hz frequency-shifted copy (not
                             quite harmonic), rising out of its own reversed reverb from the other side,
                             darkening as it sinks, riding a slow tide of agony (4 swells a loop).
                    SHRIEKS  3 on the tide's crests (950-1300 Hz, pressed, cracking) falling to about half
                             and DISSOLVING (magnitudes smeared, phases scattered, the top closing 8 -> 1.5 kHz,
                             a quickening flutter), each crossing the field.
                    HOWLS    2 "theremin" phantoms (560, 640 Hz) in the roar's scoop, each beating with a twin.
                    MOANS    9 low men's moans (80-165 Hz), fry and period doubling, falling.
                    SCREAMS  6 distant agonised screams, dark and almost all reverb, wide.
                    CHOIR    38 long breathy voices on a dark D Eb F Ab A cluster, swelling in the tide's lulls,
                             flanged with L and R swept apart.
                    WHISPERS 6 clusters of 3-5 garbled whisperers (half REVERSED) in the lulls, wide.
                    SIGHS    8 whispered exhales.
                  Bus: a long dark stereo reverb (rt60 3.6 s, cyclic), 170 Hz high-pass (the sub and the
                  snarl's chest stay the dragon's) and 7.5 kHz low-pass, a light tanh; the mid's long-term
                  spectrum fitted to the MASTERED loop's plus GHOST_ROOM (the most in its 400-800 Hz scoop,
                  -6 dB re the roar there at GHOST_LEVEL), then a per-half-octave ceiling on the louder ear
                  (at most GHOST_CEIL 2 dB over the roar's mean in a band: it never covers the roar, the
                  crackle or the sub). LEVEL: the file at the fitted level the user heard in the auditions
                  (about -22.9 LUFS integrated in stereo, -26.9 as a mono sum, peak -12.6 dBFS; the loop
                  -12.9), PLAYED at GHOST_PLAY_DB = +0.34 dB (x 0.8 x 1.3: the user, "lower by 20%", then "raise by 30%"),
                  so in game it sits at about -22.6 LUFS re the loop's -12.9. PLAYBACK: GHOST_PLAYBACK (a walking random start;
                  -40 dB up to +0.34 over 0.6 s on ignition, 0.3 s on a relight; on the slap 10 dB down in 40 ms, then
                  -40 by 0.8 s; ran dry 0.3 s; an abort or a pause stops it at once). Rendered from the
                  mastered loop (`flamer.py flamer_ghosts` after ps2.py), so it follows the loop's spectrum.
                  No recordings, no reference clips, no library sources: nothing of it to credit.

HARD RULE: no audio of the reference clips ships, directly or disguised. Every sound here is our own
synthesis (plus the credited CC0 / public-domain / CC BY library sources below). The reference start-up
(3.89 s) and firing clip (2.09 s) were only MEASURED, and only coarse numbers measured on them are kept
in this file; nothing reads the clips (no path to them, no audio file of them, no convolution with them,
no STFT magnitudes or phases copied frame by frame, no granular reuse, no learned model of them):
  start-up (time map: ignite t = clip t + 0.20 s; the clip's first 2.8 s are matched over ign 0.20-3.00 s,
  its catch at clip 1.82 s landing at ign 2.02 s; the whoomph at 3.000 s is our own)
    CONTOUR / LEVEL  the screech's centre (120 ms smoothed, every 50 ms) and its band level (every 25 ms)
    PR_ENV           1/3-octave band levels, 100 ms Hann every 50 ms, ign 0.20-3.00 s
    PR_LINES         the metal lines' prominence over the local bed, per 0.3 s window
    PR_LOW_T/F/W     the low resonance's centre and -6 dB width (137 -> 87 -> 83 -> 60 Hz)
    SU_LINES         ~30 partials' frequency and prominence tracks, a frame every 40 ms, smoothed 120 ms
    SU_LINES_X       15 weaker partials (8-15 dB) the same way, mostly in the first 2 s
    SU_OCT_T/P       the screech's octave: its prominence over the 6.8-9.2 kHz median, per 100 ms
    PR_LOW_LTAS      the 25-200 Hz 1/3-octave balance (256 ms frames) before and after the catch
    and scalars: the screech band's 40-300 Hz AM, its width and flatness, onset times, the crest (~10 dB)
  firing (the loop): its long-term 28-point 1/3-octave spectrum (SRC2_LTAS), per-band modulation depths
    and rates (ROIL, GRAIN, SLOW), the crackle rates (POP_*) and the sub's partials (SUB_PARTIALS); the
    dragon's lift, breath and throat on top are design, not measurement.
Checked on every take: waveform and band-limited cross-correlation with the clips and STFT fine-structure
correlation (aligned and shifted) are at the level of independent noise (full-band xcorr ~0.17, fine-
structure ~0.06), against null and planted-copy controls.

Plus audio/flamer/flamer_env.json (spec section 14, "Ferocity envelope"), written from the MASTERED
files by `--env`: per sound, the 50 ms K-weighted level every 20 ms mapped -45..-5 dB -> 0..1, which
the rig and the avatars read at the playing sound's position to drive the gun's shudder, the jet and
the light. The loop's values wrap (values[200] == values[0]). The jet's burnout follows flamer_stop's
(the slap's short envelope), never flamer_rumble's.

Recordings (lib/, credited in audio/credits/flamer.json): WWS "Tapping of a blast furnace" (CC BY 4.0;
the whoomphs' roar texture), "Pressurized fire" (public domain; the whoomph's fireball body), WWS
"Bonfire burning" (CC BY 4.0; the whoomphs' crackle), Gravity Sound "Metal pole hit" (CC BY 4.0; the
valves' iron and the slap's metal grain), "Water vaporizing on hot stones" (public domain; the vent's
steam), Gravity Sound "Tight door lock" (CC BY 4.0; the lever clack). Synthesis does the rest.

Nobody can listen in this pipeline: every judgement is from measurements and spectrograms.

Usage (from the project root):
  python3 -B audio/flamer.py [names...]                     render the UNMASTERED files (all seven)
  flock /tmp/gp_ps2.lock python3 -B audio/ps2.py flamer      master them (24 kHz store, the ignite's 32; loop cyclic)
  python3 -B audio/flamer.py flamer_ghosts                  then the ghost layer, fitted under the MASTERED loop
  flock /tmp/gp_ps2.lock python3 -B audio/ps2.py flamer      and master it (24 kHz store, cyclic, stereo)
  python3 -B audio/flamer.py --env                          write flamer_env.json from the mastered files
  python3 -B audio/flamer.py --check                        print the spec 7.2 metrics of the mastered files

Targets missed on purpose: see REASONS (printed by --why).
"""
import json
import os
import sys
import warnings

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True                  # no __pycache__ in audio/ (a Godot resource folder)
import numpy as np  # noqa: E402
import ps2  # noqa: E402
import ps2fx as fx  # noqa: E402

SR = fx.SR
GEN = "flamer"
OUT = os.path.join(HERE, "flamer")
NAMES = ["flamer_ignite", "flamer_loop", "flamer_stop", "flamer_relight", "flamer_vent", "flamer_dry",
         "flamer_rumble"]
SEEDS = {n: 6600 + 17 * i for i, n in enumerate(NAMES)}

IGNITE_AT = 3.000            # the whoomph's main transient (spec: 3.000 +- 0.005 s): the end of the charge
IGNITE_LEN = 3.36            # spec 3.30-3.40
LOOP_LEN = 4.00              # spec: exactly 4.00 s (a multiple of 40 ms)
RELIGHT_AT = 0.030
STOP_LEN = 1.10              # the slap's render (cut at -72 dB)
RUMBLE_LEN = 2.60            # the rumble's render (silent from ZERO_AT, trimmed to ~2.51 s)
HOT_T = 1.0                  # weapon_rig.gd FLAME_HOT_T: the meter held full after a release
VENT_T = 1.5                 # weapon_rig.gd FLAME_VENT_T: then it drains to 0
ZERO_AT = HOT_T + VENT_T     # 2.5 s: the meter reaches zero and the rumble stops

# levels on the MASTERED file (spec 7.2): Mmax for the one-shots, integrated for the loop
TARGET = {"flamer_ignite": ("M", -10.4), "flamer_loop": ("I", -12.8), "flamer_stop": ("M", -13.5),
          "flamer_relight": ("M", -9.2), "flamer_vent": ("M", -16.6), "flamer_dry": ("M", -11.3),
          "flamer_rumble": ("M", -16.4)}
# the ignite's build, momentary loudness (400 ms window centred on t) on the mastered file
BUILD_AIM = {1.0: -14.0, 2.5: -14.5}    # the clip is stationary (+-0.8 dB) from its first frame

REASONS = {
    "flamer_ignite": "Mmax aimed at -10.4 (was -9.4, which the whoomph's peak cap never let it reach: -9.9); "
                     "build at 1.0 s aimed at -14.0 and at 2.5 s at -14.5 (spec about -26 +-3 and -18.5; "
                     "were -21 / -14.5): the request is a near-perfect replication of the reference start-up, "
                     "which is at full ferocity and stationary (+-0.8 dB) from its first frame, so the grind "
                     "bites at 0.08 s and holds; the whoomph (peak -0.5 dBFS, Mmax ~-10.6, spec -10) stays ~3.5 dB "
                     "over it. Its ferocity envelope is therefore high (~0.75) through the whole charge.",
    "flamer_ignite store": "32 kHz (the brief's table 1.1 puts the Brazier, a hero sound like the guns, at 24 kHz): "
                           "the request is a near-perfect replication of the reference start-up, whose metal "
                           "sizzle runs to ~13 kHz; at 24 kHz the store's ceiling cut it at ~11 kHz (its 12.7 kHz "
                           "band 23 dB under the clip's). A 3.4 s one-shot played once per charge, like the "
                           "brief's 32 kHz stingers; the other flamer files stay at 24 kHz.",
    "flamer_loop": "integrated -12.8 (spec -15; was -13.6, then -12.0): the request was a firing 'even heavier: like "
                   "holding the power of an ancient dragon', so its low end is lifted ~4-5 dB over the jet "
                   "(DRAGON_LIFT) and a growling throat added. At -13.6 that lift alone pulled the jet (500 Hz-"
                   "8 kHz) down ~3 dB; -12.0 left it ~1.1 dB under where it was but sat the held flame at gunshot "
                   "Mmax, and the game's master limiter took ~3 dB off the whoomph the loop starts under. At -12.8 "
                   "(Mmax ~-10.2) the 20-200 Hz bands are still +1.6..+2.7 dB over the pre-dragon roar's and "
                   "+3.7..+4.8 dB re its jet (the jet ~2 dB under where it was), its crest ~10 dB (the snarl's "
                   "pulses; the breath swells the snarl, no longer the sub), and it starts "
                   "low in its breath, rising back to its mean by 0.3 s (LOOP_TROUGH, LOOP_BLOOM): in game the "
                   "master limiter takes ~1.2 dB off the whoomph's first 0.2 s (was ~2.5; peak 2.0, was 3.4).",
    "flamer_stop/relight/vent/dry": "Mmax aims up (-13.5, -9.2, -16.6, -11.3; were -14, -11, -18, -13) to "
                   "pay for their new sub booms and the booms' 75-230 Hz harmonics (the relight's aim lands "
                   "~0.8 dB under it on the mastered file, at Mmax -10.0): the mids and highs within ~0.4 dB "
                   "of before.",
    "flamer_rumble": "Mmax -16.4 (was -24.5, then -19.5 before its sub was raised 6 dB, -18.4 before the sub's harmonics, -17.9 before the dragon loop: its sub and harmonics +2 dB with it, so its low end still sits ~6 dB under the loop's after a release), and its decay is meter ** 0.45 "
                     "(was linear): at -24.5 with half its energy below 80 Hz it sank under the ambience by "
                     "half a bar, though the request is that it lasts until the bar is empty. Now its "
                     "150-400 Hz band (what a TV plays) is still ~2-3 dB over the furnace ambience at a "
                     "tenth of a bar, and it closes over 60 ms at the bar's zero.",
    "flamer_loop sub": "the sub no longer matches the reference's SUB_PARTIALS (three partials at 32-67 Hz, beating): "
                       "one steady 38.5 Hz partial with its 2nd carries their power (+DRAGON_SUB_DB, the 25-63 Hz "
                       "bands lifted as one gain). The user heard the beating partials and the 22 Hz sub-harmonic "
                       "of the old throat as 'a broken sub woofer'; the reference's beating is what made it. The "
                       "20-40 Hz band is +4.5 dB over the old loop and 40-80 Hz -3.4 dB (20-80 Hz -0.3 dB).",
    "flamer_ghosts": "not in the spec (a request): no TARGET; its level is set by the fit under the mastered loop "
                     "(GHOST_ROOM, GHOST_LEVEL +3 dB, GHOST_CEIL 2 dB; -22.9 LUFS stereo), played at GHOST_PLAY_DB "
                     "+0.34 dB (x 0.8 x 1.3: the user, 'lower by 20%' then 'raise by 30%'; not baked, see GHOST_PLAY_DB): about "
                     "-22.6 LUFS in game against the loop's -12.9. STEREO, unlike "
                     "the Brazier's mono files: brief 1.1 allows it for a non-positional bed (the shooter's own "
                     "player); its mono sum is ~1 dB under the channel mean (L/R correlation ~0.6), still heard "
                     "90-93 % of the time on a TV. Its seam (0.44 / -1.56) passes, looser than the loop's.",
}

# the natural end of each one-shot: from the last point above (dB re peak), an exponential decay (t60 s)
# (flamer_stop ends on its own cosine and flamer_rumble on the meter's zero: no tail for them)
TAIL = {"flamer_relight": (-50.0, 0.2), "flamer_vent": (-50.0, 0.12), "flamer_dry": (-54.0, 0.12)}

ENV_HOP, ENV_WIN, ENV_FLOOR, ENV_CEIL = 0.02, 0.05, -45.0, -5.0


# ------------------------------------------------------------------ building blocks

def n_(t):
    return int(round(t * SR))


def lfo(dur, lo, hi, rng):
    """Smooth random motion with its energy between lo and hi Hz, unit standard deviation."""
    n = n_(dur)
    w = rng.standard_normal(n + SR)
    w = fx.lowpass(w, SR, hi, 2, zero_phase=True)
    if lo > 0:
        w = fx.highpass(w, SR, lo, 1, zero_phase=True)
    w = w[SR // 2:SR // 2 + n]
    return w / (np.std(w) + 1e-12)


def shape(points, dur, curve="lin"):
    return fx.env(points, dur, SR, curve=curve)


def norm(x):
    return x / (np.abs(x).max() + 1e-12)


def knock(rng, freqs, t60s, gains=None, exc_ms=0.8, lp=9000.0, dur=None):
    """A struck body: a short noise burst through resonant modes (iron, brass, a valve)."""
    n = max(4, n_(exc_ms / 1000))
    e = rng.standard_normal(n) * np.exp(-np.arange(n) / (n / 3.0))
    e = fx.lowpass(e, SR, lp, 2)
    y = fx.modes(e, SR, freqs, t60s, gains, dur if dur is not None else 1.3 * float(np.max(t60s)))
    return norm(y)


def tick(rng, ms, lo, hi):
    """A tiny band-passed click (a spark, a detent)."""
    n = max(4, n_(ms / 1000))
    y = fx.bandpass(rng.standard_normal(n), SR, lo, hi, 2) * np.exp(-np.arange(n) / (n / 4.0))
    return norm(y)


def damp(x, t60):
    t = np.arange(len(x)) / SR
    return x * np.exp(-6.9078 * t / t60)


_cache = {}


def src(cr, out, name, use, start, length, ratio=1.0, hp=None, lp=None, fade_ms=3.0):
    """A stretch of a library recording (start, length in s of the file), pitched by ratio (varispeed),
    filtered, faded at both ends, peak 1; credited to audio/<out>."""
    key = (name, start, length)
    if key not in _cache:
        x, _, _ = fx.load(name, start, start + length, sr=SR, quiet=True)
        _cache[key] = x
    cr.use(out, name, "%s (%.3f-%.3f s of the file%s)" % (
        use, start, start + length, "" if ratio == 1.0 else ", pitched x%.2f" % ratio))
    x = _cache[key].copy()
    if ratio != 1.0:
        x = fx.pitch(x, ratio)
    if hp:
        x = fx.highpass(x, SR, hp, 2)
    if lp:
        x = fx.lowpass(x, SR, lp, 2)
    x = fx.fade_in(x, SR, 0.5)
    x = fx.fade_out(x, SR, fade_ms)
    return norm(x)


def fit(x, n):
    x = np.asarray(x, float)
    return x[:n] if len(x) >= n else np.concatenate([x, np.zeros(n - len(x))])


def at(x, t, n):
    """x placed t s into a buffer of n samples."""
    y = np.zeros(n)
    i = n_(t)
    if i >= n:
        return y
    k = min(len(x), n - i)
    y[i:i + k] = x[:k]
    return y


# ------------------------------------------------------------------ the roar (the whoomphs' bloom, the relight)

LOW_GAIN = 0.9
ROAR_SUB = 0.95             # the roar's sub flutter (35-95 Hz; was 0.55)


def roar(cr, out, dur, rng, rec_start=41.0, swell_db=2.4, bright=1.0):
    """The burning jet, dur s: dense turbulent combustion noise in the low mids that roils (its
    brightness and level wander at 2-12 Hz), the pressurised jet's hiss, fuel crackle, a low flutter
    and the furnace recording's real texture. Returns (mix, stems) at roughly unit RMS."""
    n = n_(dur)
    # body: turbulence centred in the low mids, a moving low-pass (the flame front's roll)
    w = rng.standard_normal(n)
    body = fx.bandpass(w, SR, 100, 2200, 2)
    body = fx.peak(body, SR, 190, 5.0, 0.9)
    body = fx.peak(body, SR, 480, 3.0, 1.0)
    body = fx.peak(body, SR, 900, 1.5, 1.2)
    fc = 1400 * bright * 2 ** (0.75 * np.clip(lfo(dur, 1.5, 9, rng), -2.5, 2.5))
    body = fx.sweep(body, SR, fc, 0.8, "lp")
    body = body / (np.std(body) + 1e-12)
    # the furnace recording: real combustion, the sub and its tonal whine taken out
    rec = src(cr, out, "wws_tappingofablastfurnace", "roar texture (the furnace's burner)", rec_start, dur + 0.05,
              ratio=1.0, hp=110, lp=6000, fade_ms=1.0)[:n]
    rec = fx.bandstop(fx.bandstop(rec, SR, 6300, 7200, 2), SR, 3700, 4300, 1)
    rec = fx.lowshelf(rec, SR, 200, -3.0)
    rec = fit(rec, n) / (np.std(rec) + 1e-12)
    # jet hiss: the pressurised fuel leaving the nozzle (2-6 kHz), flickering faster
    hiss = fx.bandpass(rng.standard_normal(n), SR, 2200, 6000, 2)
    hiss = hiss * fx.undb(1.8 * np.clip(lfo(dur, 4, 20, rng), -2.5, 2.5))
    hiss = hiss / (np.std(hiss) + 1e-12)
    # fuel crackle: synthetic pops + the bonfire's
    crk = fx.crackle(dur, SR, 26, rng, (0.3, 2.5), (-22, 0))
    crk = fx.bandpass(crk, SR, 700, 5500, 2)
    bon = src(cr, out, "wws_bonfireburning", "fuel crackle (high-passed)", 2.0 + (rec_start % 7), dur + 0.05,
              hp=900, lp=7000, fade_ms=1.0)
    bon = fit(bon, n)
    crk = crk / (np.std(crk) + 1e-12) + 0.7 * bon / (np.std(bon) + 1e-12)
    crk = crk / (np.std(crk) + 1e-12)
    # sub flutter: the jet's low pulsing, kept low
    sub = fx.lowpass(fx.noise(dur, SR, "brown", rng), SR, 95, 2)
    sub = fx.highpass(sub, SR, 35, 2)
    sub = sub * (1 + 0.6 * np.clip(lfo(dur, 5, 11, rng), -1.6, 1.6))
    sub = sub / (np.std(sub) + 1e-12)
    # low body: the fireball's chest (80-250 Hz), heaving with the slow surges
    low = fx.bandpass(rng.standard_normal(n), SR, 75, 260, 2)
    low = fx.peak(low, SR, 150, 4.0, 1.0)
    low = low * fx.undb(2.0 * np.clip(lfo(dur, 1.5, 7, rng), -2, 2))
    low = low / (np.std(low) + 1e-12)
    y = (0.9 * body + 0.7 * rec + 0.40 * hiss + 0.22 * crk + ROAR_SUB * sub + LOW_GAIN * low)
    # the swell: the whole roar surges +-3 dB at 2-12 Hz (slower surges carry more of it)
    sw = 0.65 * lfo(dur, 2, 5, rng) + 0.45 * lfo(dur, 5, 12, rng)
    sw = sw / (np.std(sw) + 1e-12)
    y = y * fx.undb(swell_db * np.clip(sw, -1.3, 1.3))
    y = fx.saturate(y / (np.std(y) * 4.0), 7.0, "tanh", mix=0.55)       # grit in the loud surges
    y = fx.highpass(y, SR, 45, 2)
    return y / (np.std(y) + 1e-12)


WH_SUB_F = (66.0, 38.0)     # Hz: the whoomph's sub boom, start -> end
WH_SUB_TAU = 0.15
WH_SUB_DB = -6.0
WH_HARM_DB = -10.0          # the boom's 75-230 Hz saturation products re the boom (its weight on a TV)


def whoomph(cr, out, rng, size=1.0, t20=0.12, dur=0.42, bloom=True, crest=7.5):
    """A fuel-air ball catching: a broadband crack (attack < 1 ms), a 60-300 Hz fireball body (the
    pressurized-fire recording pitched down plus a falling thump), the roar blooming out of it.
    Returns a signal whose transient is at sample 0."""
    n = n_(dur)
    t = np.arange(n) / SR
    tau = t20 / np.log(10)                              # -20 dB at t20
    crack = fx.bandpass(rng.standard_normal(n), SR, 300, 8000, 2) * np.exp(-t / 0.006)
    crack[:n_(0.0004)] *= np.linspace(0, 1, n_(0.0004))
    f = 55 + 120 * np.exp(-t / 0.05)
    thump = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (0.9 * tau))
    thump = thump * (1 - np.exp(-t / 0.0015))
    ball = src(cr, out, "pressurized_fire", "fireball body (pitched down)", 0.35, dur * 0.85 + 0.05, ratio=0.85,
               hp=55, lp=3000, fade_ms=2.0)
    ball = fx.peak(fx.highpass(fit(ball, n), SR, 60, 2), SR, 160, 4.0, 0.9)
    ball = norm(ball) * np.exp(-t / tau) * (1 - np.exp(-t / 0.002))
    body = fx.bandpass(rng.standard_normal(n), SR, 60, 320, 2)
    body = norm(body) * np.exp(-t / tau) * (1 - np.exp(-t / 0.0012))
    burst = fx.bandpass(rng.standard_normal(n), SR, 250, 5000, 2)
    burst = fx.peak(burst, SR, 700, 4.0, 0.8)
    burst = norm(burst) * np.exp(-t / (0.55 * tau)) * (1 - np.exp(-t / 0.0008))
    # the fireball's pressure wave: a sub boom falling 64 -> 33 Hz, longer than the body, heaving
    fs = WH_SUB_F[1] + (WH_SUB_F[0] - WH_SUB_F[1]) * np.exp(-t / 0.07)
    boom = np.sin(2 * np.pi * np.cumsum(fs) / SR) * (1 - np.exp(-t / 0.003)) * np.exp(-t / (WH_SUB_TAU * size))
    boom = boom * np.exp(0.25 * np.clip(lfo(dur, 6.0, 22.0, rng), -2.5, 2.5))
    boom = norm(boom)
    bh = norm(sub_harm(boom / (np.std(boom) + 1e-12), 12.0, 0.4)) * np.abs(boom).max()
    layers = [(crack, 0, -1), (thump, 0, -2), (ball, 0, -3), (body, 0, -4), (burst, 0, -2), (boom, 0, WH_SUB_DB),
              (bh, 0, WH_SUB_DB + WH_HARM_DB)]
    if bloom:
        r = roar(cr, out, dur, rng, rec_start=52.0, swell_db=1.5, bright=1.3)
        bl = r * (1 - np.exp(-t / 0.012)) * np.exp(-t / (1.4 * tau))
        layers.append((norm(bl), 0, -6))
    y = fx.mix(layers, SR, dur)
    y = fx.saturate(norm(y), 6.0 * size, "asym", mix=0.7)
    y = fx.limit_to_crest(norm(y), SR, crest, release_ms=40.0)       # dense: its loudest 400 ms near its peak
    return norm(y)



# ------------------------------------------------------------------ the start-up's screech (measured numbers)
#
# The screech's path is MEASURED on the reference start-up (numbers only: no file of the clip is read):
# its 120 ms-smoothed centre frequency (CONTOUR) and the whistle band's 25 ms level re its body (LEVEL).
# screech_tracks() turns them into a per-sample centre and level on the ignite timeline, which
# pr_screech() (the designed start-up, below) follows.
# Ignite time = clip time + SCREECH_MAP: the clip's attack (the catch) lands at 2.018 s (67 % charge).

SCREECH_MAP = 0.20
# the screech's centre (Hz), 120 ms-smoothed, clip time 0.90 .. 3.35 s step 0.05
CONTOUR_T0, CONTOUR_DT = 0.90, 0.05
CONTOUR = [3537, 3647, 3703, 3731, 3748, 3758, 3763, 3766, 3769, 3774, 3779, 3783, 3784, 3783, 3780, 3775,
           3768, 3759, 3752, 3749, 3752, 3763, 3781, 3805, 3835, 3868, 3903, 3939, 3975, 4009, 4039, 4064,
           4086, 4107, 4127, 4146, 4162, 4173, 4177, 4178, 4177, 4174, 4168, 4155, 4128, 4086, 4026, 3951,
           3862, 3748]
# the whistle band's (2.8-5.2 kHz) 25 ms RMS in dB re its body (1.9-3.35 s), clip time 0.85 .. 3.475 step 0.025
LEVEL_T0, LEVEL_DT = 0.85, 0.025
LEVEL = [-43.4, -25.4, -15.4, -13.6, -18.7, -19.7, -14.2, -12.9, -9.2, -8.2, -7.5, -11.1, -9.6, -4.6, -4.4, -6.8,
         -12.8, -14.4, -15.4, -15.8, -13.1, -7.9, -9.7, -9.5, -8.9, -8.7, -12.2, -6.9, -6.6, -9.7, -12.6, -27.5,
         -17.5, -10.9, -9.5, -9.4, -23.8, -30.0, -11.7, 0.1, 3.0, 2.7, 3.0, 3.4, -1.8, 1.2, 2.1, 3.3, 3.0, 1.7,
         1.5, 3.0, 1.9, 1.2, 0.0, -0.3, 2.3, 1.1, 0.0, 1.2, 0.3, 0.0, -0.7, -0.9, -0.8, -2.5, -2.4, -3.2, -3.3,
         0.4, 0.7, -0.9, -1.5, -0.3, -0.6, -0.4, -1.1, -2.1, 0.8, -0.1, 0.8, -1.8, -4.3, -1.7, -3.3, -1.3,
         -0.7, -1.5, -2.1, -4.1, -0.6, -1.3, -2.0, -0.1, -0.2, -1.7, -1.5, -0.1, 0.3, -2.0, -0.7, -0.1, -6.9,
         -22.0, -41.3, -78.5]


def _c_at(ts):
    return np.interp(ts, CONTOUR_T0 + CONTOUR_DT * np.arange(len(CONTOUR)), CONTOUR)


def _l_at(ts):
    return np.interp(ts, LEVEL_T0 + LEVEL_DT * np.arange(len(LEVEL)), LEVEL)


def _smooth(x, k):
    if k <= 1:
        return x
    w = np.hanning(k + 2)[1:-1]
    return np.convolve(np.pad(x, (k, k), mode="edge"), w / w.sum(), mode="same")[k:-k]


def screech_tracks(t):
    """The screech's centre frequency (Hz) and level (dB re its body) along the ignite, per sample."""
    MAP = SCREECH_MAP
    ts = t - MAP
    fc = _c_at(np.clip(ts, 1.05, 2.90))
    # 0.35-1.25: the whistle emerging, sliding up into the clip's lead-in (an extension of the clip)
    u = np.clip((t - 0.35) / (1.25 - 0.35), 0, 1)
    pre = 3100 + (_c_at(1.05) - 3100) * (1 - (1 - u) ** 2)
    fc = np.where(t < 1.25, pre, fc)
    # the last push: +40 Hz over 2.70-3.00 on top of the clip's plateau, so the apex lands on the
    # ignition; then it droops as it dies
    up = np.clip((t - 2.70) / 0.30, 0, 1)
    fc = fc + 40 * up * up * (3 - 2 * up) * (t <= 3.0) + 40 * (t > 3.0)
    fc = fc - 110 * np.clip((t - 3.0) / 0.22, 0, 1) ** 1.2
    # level: the clip's lead-in and body (lightly smoothed, the attack kept raw)
    hop = n_(0.005)
    tg = t[::hop]
    lv = _l_at(np.clip(tg - MAP, LEVEL_T0, 3.30))
    lv_s = _smooth(lv, 9)                                    # ~45 ms: the dips kept, the 25 ms grain off
    lv = lv_s + SCR_LEAD_LIFT * (tg - MAP < 1.78)            # (the lead-in matched to the clip: -11.7 dB re body)
    # the attack from the clip's 2 ms envelope: the dip, then +14 dB in ~30 ms (clip time)
    ta = tg - MAP
    atk = np.interp(ta, [1.755, 1.770, 1.786, 1.792, 1.800, 1.808, 1.816, 1.826, 1.845],
                    [-20.0, -27.0, -29.0, -17.0, -13.5, -8.0, -4.0, 1.5, 3.0])
    lv = np.where((ta > 1.755) & (ta < 1.845), atk, lv)
    # after the catch: the fine level motion kept, its slow sag taken out (the climb below replaces it),
    # the bark of the catch: +2.5 dB decaying over ~0.15 s
    bd = ta >= 1.845
    trend = _smooth(np.where(bd, lv, np.nan)[bd], 80)
    lv[bd] = lv[bd] - trend + 2.5 * np.exp(-(ta[bd] - 1.845) / 0.15)
    # the faint extension before the clip's lead-in
    ue = np.clip((tg - 0.35) / (1.0 - 0.35), 0, 1)
    ext = -40 + 28 * ue ** 0.7                               # -40 -> -12 dB by 1.0 s, held to the lead-in
    lv = np.where(tg < 1.15, ext, np.where(tg < 1.25, ext + (lv - ext) * (tg - 1.15) / 0.10, lv))
    # screaming up: +1.5 dB over 2.2-2.6, +4 dB more over 2.6-2.95
    lv = lv + 1.5 * np.clip((tg - 2.2) / 0.4, 0, 1) + 4.0 * np.clip((tg - 2.6) / 0.35, 0, 1) ** 1.5
    # into the whoomph: a 6 dB duck over 2.984-3.000, held under the fireball, then the death
    duck = -6.0 * np.clip((tg - 2.984) / 0.016, 0, 1)
    die = np.where(tg > 3.04, -(tg - 3.04) / 0.20 * 55.0, 0.0)          # ~-55 dB by 3.24 s
    lv = lv + duck + die
    lv = np.where(tg < 0.35, -120.0, lv)
    return fc, np.interp(t, tg, lv)


# ------------------------------------------------------------------ drive and density (the start-up's build)

def _drive(x, drive_db, bias=0.25, over=4):
    """Asymmetric tanh with a per-sample drive (dB), 4x oversampled; output re-levelled to the input's
    slow (0.2 s) RMS so the level envelope stays the caller's."""
    from scipy.ndimage import uniform_filter1d
    from scipy.signal import resample_poly
    g = fx.undb(np.asarray(drive_db, float) * np.ones(len(x)))
    u = resample_poly(x * g, over, 1)
    w = np.tanh(u + bias) - np.tanh(bias)
    w = resample_poly(w, 1, over)[:len(x)]
    w = w - fx.lowpass(w, SR, 20.0, 2, zero_phase=True)         # (the asymmetry's DC drift out)
    k = n_(0.2)
    a = np.sqrt(uniform_filter1d(x ** 2, k) + 1e-9)
    b = np.sqrt(uniform_filter1d(w ** 2, k) + 1e-9)
    return w * a / b


def dense(x, k=2.0, win=0.05):
    """PS2 density, the envelope kept: x over its own 50 ms RMS through a tanh knee at k sigma (the
    spikes of the chatter and the crackle squashed into the body: the crest down ~2-3 dB)."""
    from scipy.ndimage import uniform_filter1d
    r = np.sqrt(uniform_filter1d(x ** 2, n_(win)) + 1e-12)
    rr = np.maximum(r, r.max() * 1e-3)
    return np.tanh(x / (k * rr)) * k * rr


def sub_harm(x, drive_db=14.0, bias=0.45, lo=75.0, hi=230.0):
    """A sub's own saturation products: x (a sub band, unit RMS) through an asymmetric tanh, only its
    2nd-4th harmonics kept (lo-hi Hz), following x's level; unit RMS."""
    h = _drive(x, drive_db, bias=bias)
    h = fx.bandpass(fx.bandpass(h, SR, lo, hi, 2), SR, lo, hi, 2)
    return h / (np.std(h) + 1e-12)


# ------------------------------------------------------------------ the firing roar's measurements
#
# The loop is synthesised from MEASUREMENTS of a reference flame roar (numbers only: its 28-point
# long-term 1/3-octave spectrum, per-band modulation depths and rates, crackle rates, the sub's
# partials). Measured: -41.5 dBFS RMS, stationary (50 ms levels within +-1.5 dB); a heavy sub rumble
# (31-62 Hz, 68 % of the energy) that is not noise (kurtosis 2.05, envelope cv 0.36: a few wandering
# partials beating at 16-32 Hz) under a bright, scooped roar (400-800 Hz -17..-19 dB re max, a bump at
# 1.6 kHz, flat 2-8 kHz); roil in excess of same-spectrum noise 0.16-0.21 (250-700 Hz fast, 4-32 Hz;
# above 700 Hz slow, 0.5-4 Hz, moving together, plus a 10-160 Hz flicker grain); soft crackle (2 kHz+
# events 3/4/5/6 dB over the 50 ms median at 59/25/6.5/1.6 per s). No music lines.
# The remaster to fit the flamethrower: the sub LOOP_SUB_CUT dB under the clip's (was 8 dB: now a
# felt roar, made turbulent, a third partial, its harmonics added for a TV), a little chest at 140 Hz, 2.2 kHz eased for the zombies' voices, PS2
# density from a cyclic tanh, and EQ_TRIM (calibrated so the MASTERED file lands on the target).

CENTRES = 1000.0 * 2.0 ** (np.arange(-16, 12) / 3.0)          # 25 Hz .. 12.7 kHz
SRC2_LTAS = np.array([-12.6, -5.4, 0.0, -2.0, -3.0, -7.0, -9.8, -10.9, -14.7, -12.1, -14.7, -12.1, -16.7,
                      -16.4, -18.7, -15.8, -13.9, -11.3, -10.3, -11.1, -12.0, -12.4, -13.2, -13.2, -13.1,
                      -12.9, -15.4, -19.1])                     # the reference roar, dB re its max, at CENTRES
LOOP_SUB_CUT = 2.0           # dB: the sub rumble under the reference's (was 8: now the felt roar)
LOOP_CHEST = 1.5             # dB at 140 Hz
ZOMBIE_ROOM = 1.5            # dB eased at 2.2 kHz
LOOP_DRIVE = 4.0             # dB into the tanh
# per-band roil: (lo, hi, slow common, slow own, fast own, fast range) as linear std of the band's gain
ROIL = [(80, 250, 0.0, 0.06, 0.12, (8.0, 32.0)),
        (250, 700, 0.07, 0.05, 0.28, (4.0, 30.0)),
        (700, 2000, 0.13, 0.09, 0.17, (14.0, 32.0)),
        (2000, 5000, 0.12, 0.08, 0.10, (14.0, 32.0)),
        (5000, 12000, 0.13, 0.10, 0.11, (10.0, 32.0))]
GRAIN = {250: 0.0, 700: 0.20, 2000: 0.19, 5000: 0.21}         # the flicker grain's depth per band
GRAIN_SHAPE = [(10, 20, 0.6), (20, 40, 0.8), (40, 80, 0.6), (80, 160, 1.6), (160, 240, 0.6)]
SLOW = (0.75, 4.0)           # Hz: the slow surges (nothing slower: a 0.25-0.5 Hz swell would mark the 4 s loop)
SLOW_TILT = 0.3
SLOW_SOFT = 1.5              # the common surge soft-limited at +-1.5 std (no single deep trough)
SUB_VS_ROIL = -0.35          # the sub's level against the common surge (measured r -0.25)
SUB_PARTIALS = [(38.0, 6.0, 1.0), (49.0, 5.0, 0.6), (60.0, 7.0, 0.45)]    # (Hz, wander Hz, amplitude), wandering at 0.3-2.5 Hz
SUB_TURB = (0.30, 0.22)      # the sub's turbulent AM: 0.5-6 Hz heave, 6-16 Hz churn (log-amplitude std)
SUB_HARM = 0.55             # the sub's own saturation products (80-240 Hz) re the bed's power there
SUB_BED_CUT = 16.0           # dB: the bed's own noise under the sub partials below 50 Hz
SUB_NOISE = 0.05
POP_RATE = 24.0              # fuel pops per s
POP_DB = (-14.0, -2.0)
POP_GAIN = 4.0
POP_ATT = (0.8, 2.5)         # ms
POP_DEC = (2.5, 8.0)         # ms
# the dragon: the firing made heavier than the reference roar (the request: "like you're holding the
# power of an ancient dragon in your hands"); chosen numbers, not measured
DRAGON_SUB_DB = 4.0          # the sub partials up over their share of the reference
BREATH = (0.5, 1.25)         # Hz: the slow breathing surge of the low end
# the low end, rebuilt (the user on the three wandering partials and the throat's buzz: "the warbling doesn't
# sound ferocious. It sounds like a broken sub woofer"): ONE steady sub (no beating partials, no sub-harmonic,
# its level all but still) for the weight, and the ferocity moved up into a SNARL at 80-2600 Hz
DSUB_F0 = 38.5               # Hz: the one sub fundamental (154 cycles in the loop; 77/115/154 Hz clear of mains hum)
DSUB_SURGE_ST = 0.22         # semitones per breath std: its slow surge with the breath (within +-0.45 st)
DSUB_BREATH_DB = 1.2         # dB per std: its level with the breath (the partials heaved 5.5)
DSUB_H = [0.0, -2.0, -9.0, -13.0, -18.0]    # dB: its harmonics 1-5, locked to it in sine phase (a steady,
                             # symmetric wave: no beating, no lopsided "flapping"); the 2nd carries it to 40-80 Hz
DSUB_HARM_DB = -6.0          # the 3rd-5th's 80-250 Hz power re the snarl's there (its voice on a TV)
DSUB_LOW_CUT = 14.0          # dB: the roar's own noise under 60 Hz (its random AM would ride on the sub)
ROAR_MID_CUT = 16.0          # dB: the roar's own noise taken off around ROAR_MID_CUT_F (a bell) under the snarl
ROAR_MID_CUT_F, ROAR_MID_CUT_W = 200.0, 1.3     # (Hz, octaves std)
SNARL_SEED = 6600 + 17 * 1 + 500
SNARL_RATE = 2.0             # its mean pulse rate x the sub's f0 (77 Hz: its harmonics are the sub's own)
SNARL_JIT = 0.14             # log std of each period on its own (white: a rasp, not a vibrato)
SNARL_SKIP = 0.15            # a pulse missed (a 38.5 Hz gap: the sub's own period) ...
SNARL_DOUBLET = 0.08         # ... or a pulse split in two (a crack): the irregular fry of a throat torn open
SNARL_SHIMMER = 0.60         # log std of each pulse's strength
SNARL_OPEN = 0.50            # the opening phase (fraction of the period) ...
SNARL_CLOSE = (0.05, 0.14)   # ... and the closing one, drawn per pulse: a sharp closure, harmonics to 2 kHz+
SNARL_NOISE = 0.25           # the breath noise the pulses chop (vs their own tone)
SNARL_F1 = [270.0, 350.0, 450.0, 590.0]       # F1 as the jaws open (Hz), width SNARL_F1_W octaves
SNARL_F1_W = 0.55
SNARL_F2 = [780.0, 950.0, 1150.0, 1400.0]     # F2 with it, SNARL_F2_DB under
SNARL_F2_W, SNARL_F2_DB = 0.40, -4.0
SNARL_F3 = (2300.0, 0.30, -13.0)  # (Hz, width oct, dB)
SNARL_CHEST = (140.0, 0.60, 0.0)  # the body under it (Hz, width oct, dB)
SNARL_POS = (0.85, 0.45)     # formant position per breath std, and its own 0.6-3 Hz motion
SNARL_CHOP = (0.08, 2.0)     # the breath noise's floor and how sharply each closure bursts it (env ** p)
SNARL_DRIVE = 10.0           # dB into a tanh after the jaws, re their 99.5th-percentile peak (grit on the
                             # pulses' crests, grittier as the jaws open; the gaps between them kept)
SNARL_KEEP_ENV = 0.8         # how much of the pulses' pre-tanh contrast is given back after it (2 ms envelope)
SNARL_BIAS = 0.10            # (a little: even harmonics, no lopsided "flapping" wave)
SNARL_BAND = (80.0, 2600.0)  # Hz: nothing of it under ~73 Hz (the sub owns that, steady)
SNARL_BREATH_DB = 6.5        # dB per std: its level over SNARL_BREATH_SPLIT with the breath (the jaws opening) ...
SNARL_BREATH_SPLIT = 260.0   # Hz
SNARL_BREATH_LOW = 0.3       # ... and its chest's, as a fraction of that (0.3, was 0.6: the 120-250 Hz band no
                             # longer heaves with the breath, +7.4 -> +3.6 dB over noise at 0.5-4 Hz)
SNARL_DB = 16.0              # its power in SNARL_REF re the roar's there
SNARL_REF = (150.0, 800.0)
# the BARK (taken from a second design, the "one roar"): a guttural attack where each breath surge starts (the
# breath rising through its mean: ~4 a loop, irregularly spaced). On it the snarl swells, the jaws fly open,
# its crests are driven harder, its pulses tear (more jitter, more splits) and a cough of noise goes through
# the opened jaws. The sub never takes it
BARK = (0.010, 0.20, 0.06)   # s: its attack and decay, the cough's decay
SNARL_BARK_DB = 9.0          # dB on the snarl at a bark's crest (over SNARL_BREATH_SPLIT; SNARL_BREATH_LOW of it under)
SNARL_BARK_POS = 1.2         # F1 steps the jaws open further at a bark's crest
SNARL_BARK_DRIVE = 4.0       # dB more into the snarl's tanh at a bark's crest (grit, not level)
SNARL_BARK_CHAOS = 1.0       # the pulses' jitter and splits x (1 + this x bark): the throat tears
SNARL_COUGH = 0.75           # the cough (noise through the opened jaws) re the voiced source, at its crest
BARK_SEED = SNARL_SEED + 1
LOOP_WHOOMPH_PHASE = True    # the loop's start moved by up to half a sub cycle so the sub meets the whoomph's tail
                             # out of phase (the whoomph + loop overlap peaks lower)
STEMS = {}                   # (the low end's parts of the last loop(), for measuring)
DRAGON_LIFT_F = [25, 31.5, 40, 50, 63, 80, 100, 125, 160, 200, 250, 315, 400, 500, 630]
DRAGON_LIFT = [2.5, 3.5, 3.5, 3.5, 3.5, 5.5, 6.5, 6.5, 6.5, 5.5, 3.0, 2.0, 1.5, 0.5, 0.0]   # dB over the plain roar
# (80-200 Hz +1..1.5 dB over the three-partial loop's: the 80 Hz band now holds the sub's steady 2nd at 77 Hz,
# so the snarl's chest and the sub's voice keep 80-200 Hz at least as strong as before)
LOOP_TROUGH = 0.15           # s: the loop starts where it is quietest over this long (under the whoomph) ...
LOOP_BLOOM = (0.3, 1.0)      # s: ... with this window back at its mean (within 1 dB)
DENSE_PASSES = 1
DENSE_KNEE, DENSE_DB = 2.7, 2.0      # the density stage between the lift's passes (2.7, was 3.0: the snarl's barks
                                     # and pulses held there, so set_level needs no limiter)
DRAGON_SPLIT = 400.0         # Hz: the low end the final tanh drives
DRAGON_KNEE = 3.0            # the final tanh's knee (x std of the low end; was 2.2: it flattened the surge)
DRAGON_DRIVE = 6.0           # dB
DRAGON_BIAS = 0.15
EQ_TRIM = np.array([-12.00, -0.63, -5.41, -1.12, 3.18, -2.09, 0.63, -0.06, -2.08, 1.04, -4.08, 2.05, -1.84, 0.96,
                    -3.24, -0.80, -0.16, 0.45, 0.78, -2.40, 0.40, 0.15, 1.02, -0.93, 3.14, 5.57, 5.57, 5.57])


def target_ltas():
    """The loop's aim: the reference spectrum with the remaster's changes (dB re max, at CENTRES)."""
    t = SRC2_LTAS.copy()
    lf = np.log2(CENTRES)
    t -= LOOP_SUB_CUT * np.clip((np.log2(90.0) - lf) / (np.log2(90.0) - np.log2(50.0)), 0, 1)
    t += LOOP_CHEST * np.exp(-0.5 * ((lf - np.log2(140.0)) / 0.55) ** 2)
    t -= ZOMBIE_ROOM * np.exp(-0.5 * ((lf - np.log2(2200.0)) / 0.5) ** 2)
    return t


# circular building blocks (the loop's seam is seamless by construction: everything is made on its own
# FFT grid, over exactly N samples)

def _grid(n):
    return np.fft.rfftfreq(n, 1.0 / SR)


def _curve(f, centres, db_per_third):
    """A PSD gain |H(f)| from 1/3-octave band levels (band power / bandwidth), interpolated in log f."""
    lf = np.log2(np.maximum(f, 1.0))
    L = np.interp(lf, np.log2(centres), db_per_third)
    return 10 ** ((L - 10 * np.log10(np.maximum(f, 1.0))) / 20.0)


def cyc_noise(n, rng, gain_f):
    """Gaussian noise, circular over n samples, with amplitude spectrum gain_f (rfftfreq grid), unit std."""
    Z = (rng.standard_normal(len(gain_f)) + 1j * rng.standard_normal(len(gain_f))) * gain_f
    Z[0] = 0
    y = np.fft.irfft(Z, n)
    return y / (np.std(y) + 1e-12)


def cyc_lfo(n, lo, hi, rng, tilt=0.0):
    """Smooth random motion, circular over n samples, energy between lo and hi Hz, unit std."""
    f = _grid(n)
    g = ((f >= lo) & (f <= hi)) * np.maximum(f, 1e-6) ** (-tilt / 2.0)
    return cyc_noise(n, rng, g)


def cyc_grain(n, rng):
    f = _grid(n)
    g = np.zeros(len(f))
    for lo, hi, a in GRAIN_SHAPE:
        g[(f >= lo) & (f < hi)] = a
    return cyc_noise(n, rng, g)


def band_masks(f, edges, width_oct=0.33):
    """Power-complementary band masks (sum of squares = 1), cosine crossovers in log f."""
    lf = np.log2(np.maximum(f, 1.0))
    cuts = [np.clip(0.5 + (lf - np.log2(e)) / width_oct, 0, 1) for e in edges]
    s = [np.sin(np.pi / 2 * c) for c in cuts]
    co = [np.cos(np.pi / 2 * c) for c in cuts]
    masks = []
    for i in range(len(edges) + 1):
        m = np.ones_like(f)
        if i > 0:
            m = m * s[i - 1]
        if i < len(edges):
            m = m * co[i]
        masks.append(m)
    return masks


def cyc_tanh(x, drive_db, over=4):
    """tanh saturation with FFT oversampling: circular, so the loop's seam is untouched."""
    n = len(x)
    X = np.fft.rfft(x)
    U = np.zeros(n * over // 2 + 1, complex)
    U[:len(X)] = X * over
    u = np.fft.irfft(U, n * over)
    g = 10 ** (drive_db / 20.0)
    W = np.fft.rfft(np.tanh(u * g) / g)[:len(X)] / over
    W[-1] = W[-1].real
    return np.fft.irfft(W, n)


def band_power(x):
    X = np.abs(np.fft.rfft(x)) ** 2
    f = _grid(len(x))
    return np.array([X[(f >= c / 2 ** (1 / 6)) & (f < c * 2 ** (1 / 6))].sum() for c in CENTRES])


def sub_rumble(n, rng, common):
    """The sub: SUB_PARTIALS wandering (an integer number of cycles each, so circular), beating, a
    little narrowband noise; its level leans against the common surge."""
    y = np.zeros(n)
    for f0, dev, a in SUB_PARTIALS:
        inst = f0 + dev * np.clip(cyc_lfo(n, 0.3, 2.5, rng), -1.6, 1.6)
        inst = inst * np.round(np.sum(inst) / SR) / (np.sum(inst) / SR)
        ph = 2 * np.pi * np.cumsum(inst) / SR + rng.uniform(0, 2 * np.pi)
        y += a * np.sin(ph) * np.exp(SUB_TURB[0] * np.clip(cyc_lfo(n, 0.5, 6.0, rng), -2.5, 2.5) +
                                     SUB_TURB[1] * np.clip(cyc_lfo(n, 6.0, 16.0, rng), -2.5, 2.5))
    y /= np.std(y) + 1e-12
    f = _grid(n)
    y = y + SUB_NOISE * cyc_noise(n, rng, np.exp(-0.5 * ((np.log2(np.maximum(f, 1)) - np.log2(45)) / 0.35) ** 2))
    y = y * np.exp(SUB_VS_ROIL * 0.12 * common)
    return y / (np.std(y) + 1e-12)


def pops(n, rng):
    """Soft fuel pops, circular: band-passed noise bursts (centre 1.8-8 kHz), Poisson, wrapped round the seam."""
    y = np.zeros(n)
    L = int(0.03 * SR)
    f = _grid(L)
    tt = np.arange(L) / SR
    for _ in range(rng.poisson(POP_RATE * n / SR)):
        i = int(rng.integers(0, n))
        ta = rng.uniform(*POP_ATT) * 1e-3
        td = rng.uniform(*POP_DEC) * 1e-3
        env = (1 - np.exp(-tt / ta)) * np.exp(-tt / td)
        fc = 2 ** rng.uniform(np.log2(1800), np.log2(8000))
        g = np.exp(-0.5 * ((np.log2(np.maximum(f, 1)) - np.log2(fc)) / 0.7) ** 2)
        b = np.fft.irfft((rng.standard_normal(len(f)) + 1j * rng.standard_normal(len(f))) * g, L)
        b = b / (np.abs(b).max() + 1e-12) * env
        b = b / (np.abs(b).max() + 1e-12) * 10 ** (rng.uniform(*POP_DB) / 20.0)
        np.add.at(y, (i + np.arange(L)) % n, b)
    return y


# ------------------------------------------------------------------ the start-up, designed (the "producer" build)
#
# A film sound designer's monstrous metal start-up, matched to the reference clip by measurement. All of
# it is synthesis of our own (plus the credited lever / valve / whoomph sources above); the clip is only
# MEASURED, and only coarse numbers are kept here:
#   PR_ENV   its 1/3-octave band levels, 100 ms Hann every 50 ms (ign time 0.20-3.00 s), dB re max
#   PR_LINES the metal lines' frequencies and their prominence (dB over the local bed), per 0.3 s
#   PR_LOW   the low resonance's centre (Hz) and -6 dB width over the charge
#   flamer's CONTOUR / LEVEL tables (the screech's 120 ms centre and 25 ms band level, above)
# The layers (each a sound-design move, not a recording):
#   GRINDER  an angle-grinder on iron: dense friction noise, grit-impact AM at a few hundred per second,
#            a slowly swept feedback comb (the wheel's metallic flange) (its bank of fixed iron modes is
#            off: PR_TUNE sing 0)
#   SPRAY    the first contact (ign 0.08): a struck-and-scraped plate, ~30 modes 1.0-11 kHz ringing out
#            (t60 0.7-1.3 s: still ringing through the clip's first 0.35 s)
#   SQUEALS  locked stick-slip squeals at 4031 and 4474 Hz: Helmholtz-style oscillators with cycle jitter
#            and a rough contact AM (in the screech's band: its rasp)
#   LINES    the iron's other ~30 lines on their measured tracks (su_lines, SU_LINES: the struck plate's
#            modes at the opening, the 2936 Hz squeal with its 5873 Hz 2nd, 2065 with its 6194, 1180,
#            1713, 2009, 2239, 2323, 2695, 2910 Hz, the screech's partials), each at the clip's prominence
#   SCREECH  the gliding whistle (flamer's measured contour and level): narrow noise ring-modulated by a
#            jittered 55-140 Hz carrier (its sub-lines), an FM'd sine core, driven through an asymmetric
#            waveshaper (its 2nd harmonic, the fuzz), sample-and-hold decimation + bit grit mixed under it
#   GROWL    the feral throat: a jittery, period-doubling glottal pulse train at the measured low
#            resonance (137 -> 87 -> 83 Hz, then a broad ~60 Hz roar after the catch) through beast
#            formants, with formant-filtered breath noise
#   SUB      sub drops at the first contact (0.08 s, 78 -> 42 Hz) and at the catch (92 -> 52 Hz), saturated
# then the whole mix is saturated, matched to PR_ENV by a slow time-varying 1/3-octave EQ, squeezed
# through a density stage (the clip's ~10 dB crest) and matched again.

PR_SEED = 9311
PR_T0, PR_DT = 0.20, 0.05
PR_CF = 1000.0 * 2.0 ** (np.arange(-16, 12) / 3.0)        # 25 Hz .. 12.7 kHz
PR_ENV = [
    [-39.4, -34.7, -37.3, -24.6, -19.4, -25.6, -18.5, -11.1, -11.4, -5.2, -12.2, -20.1, -17.9, -13.5, -21.3, -20.6, -18.9, -13.7, -18.6, -12.8, -14.8, -15.6, -15.8, -19.8, -21.3, -23.2, -25.7, -31.9],
    [-39.4, -34.7, -37.3, -24.6, -19.4, -25.6, -18.5, -11.1, -11.4, -5.2, -12.2, -20.1, -17.9, -13.5, -21.3, -20.6, -18.9, -13.7, -18.6, -12.8, -14.8, -15.6, -15.8, -19.8, -21.3, -23.2, -25.7, -31.9],
    [-32.3, -27.5, -20.4, -19.9, -17.3, -18.7, -13.0, -5.3, -15.7, -10.1, -13.5, -16.3, -16.0, -13.6, -17.4, -16.4, -16.8, -14.8, -16.5, -9.8, -13.2, -14.2, -14.8, -20.3, -21.2, -22.0, -24.4, -32.3],
    [-29.4, -24.5, -19.7, -23.5, -25.4, -27.9, -21.6, -8.3, -15.4, -9.9, -12.0, -19.4, -18.7, -13.5, -22.2, -18.8, -18.6, -18.8, -18.5, -10.4, -16.2, -16.7, -15.8, -19.8, -21.4, -22.2, -26.3, -31.7],
    [-32.8, -28.6, -36.5, -22.7, -23.4, -24.5, -24.7, -8.4, -13.3, -5.4, -17.1, -20.9, -17.8, -17.3, -24.2, -19.1, -16.9, -20.2, -20.1, -13.9, -15.8, -18.8, -16.1, -19.5, -20.0, -21.9, -24.2, -29.6],
    [-33.2, -29.0, -27.4, -23.5, -17.2, -23.5, -24.0, -7.1, -14.0, -6.5, -14.7, -16.4, -14.0, -16.5, -21.6, -18.5, -16.1, -17.8, -18.8, -11.2, -14.7, -17.1, -13.5, -18.9, -20.3, -21.1, -24.7, -30.9],
    [-31.1, -26.1, -23.4, -12.7, -5.6, -5.4, -7.6, -7.6, -11.5, -11.9, -12.1, -13.3, -11.5, -14.6, -17.8, -17.8, -16.5, -15.4, -14.6, -11.1, -12.4, -15.1, -15.5, -17.8, -18.1, -20.4, -24.2, -29.3],
    [-30.4, -25.6, -18.5, -21.1, -10.6, -14.9, 0.0, -3.5, -12.5, -16.1, -14.6, -15.7, -14.4, -15.1, -17.8, -21.4, -18.9, -17.9, -16.1, -14.8, -15.5, -17.0, -16.0, -21.6, -22.5, -23.8, -26.7, -31.4],
    [-25.9, -21.9, -23.5, -16.5, -4.6, -13.8, -4.7, -2.6, -11.1, -6.8, -13.4, -17.3, -15.4, -13.1, -17.4, -15.0, -16.2, -15.0, -11.0, -9.2, -11.8, -15.2, -15.7, -19.9, -22.5, -25.2, -28.8, -35.5],
    [-28.8, -25.2, -16.8, -15.1, -7.9, -7.2, -2.6, -3.7, -8.0, -8.3, -14.1, -12.3, -18.4, -15.7, -17.9, -16.4, -15.7, -17.1, -16.2, -11.9, -16.0, -17.5, -15.1, -19.9, -21.8, -22.9, -28.2, -32.6],
    [-28.9, -23.5, -14.4, -14.5, -4.9, -4.9, -3.6, -7.6, -14.9, -6.2, -9.9, -16.4, -17.0, -18.1, -15.7, -16.1, -14.7, -15.8, -15.8, -13.0, -15.0, -16.5, -15.4, -18.4, -21.7, -23.1, -28.8, -35.3],
    [-27.9, -24.7, -25.2, -20.0, -8.4, -4.9, -2.3, -12.2, -15.5, -11.0, -13.6, -14.8, -20.0, -18.5, -16.5, -17.0, -16.8, -14.7, -17.6, -13.9, -12.9, -17.8, -14.7, -17.6, -20.5, -23.3, -27.7, -36.9],
    [-32.6, -27.0, -21.9, -16.5, -6.3, -2.9, -4.7, -6.9, -13.0, -7.8, -17.8, -15.7, -18.2, -20.4, -22.6, -16.4, -16.8, -18.3, -17.1, -12.1, -10.5, -15.9, -12.9, -17.6, -20.5, -24.0, -29.5, -37.6],
    [-31.7, -26.1, -20.7, -22.2, -15.2, -4.1, -1.1, -6.8, -10.8, -7.2, -13.6, -19.0, -25.2, -24.6, -20.6, -20.5, -19.1, -17.9, -18.9, -14.0, -8.5, -16.0, -14.6, -18.1, -21.4, -25.8, -29.4, -39.5],
    [-30.7, -33.5, -33.2, -17.1, -9.0, -3.5, -1.1, -8.2, -15.1, -9.1, -17.7, -19.9, -22.6, -22.5, -21.9, -20.2, -20.7, -16.3, -15.2, -10.4, -7.8, -12.5, -12.5, -15.5, -18.9, -23.4, -28.7, -36.2],
    [-31.0, -25.6, -19.3, -21.4, -7.3, -4.0, -3.9, -7.3, -10.6, -7.8, -17.0, -21.0, -23.1, -19.2, -18.1, -20.2, -18.0, -16.5, -14.4, -14.0, -8.7, -12.2, -12.9, -16.6, -19.1, -21.7, -27.1, -35.0],
    [-22.6, -17.9, -13.3, -13.6, -4.9, -2.2, -5.3, -7.0, -18.7, -9.5, -15.1, -18.7, -20.5, -20.7, -20.5, -21.3, -19.3, -20.3, -16.6, -14.4, -8.4, -12.8, -14.5, -16.5, -19.2, -22.6, -27.4, -35.4],
    [-26.1, -21.4, -17.8, -12.6, -10.5, -5.8, -6.4, -6.9, -12.6, -5.0, -16.6, -15.6, -26.5, -17.2, -21.9, -16.7, -17.0, -19.8, -15.4, -11.4, -8.5, -12.6, -12.0, -16.9, -18.6, -20.1, -27.0, -34.6],
    [-24.4, -19.4, -14.4, -12.7, -12.6, -8.3, -8.3, -13.4, -12.2, -15.2, -13.6, -24.5, -21.1, -16.8, -19.1, -16.8, -18.9, -20.7, -16.5, -15.0, -9.8, -11.5, -11.2, -13.4, -16.2, -20.8, -26.5, -31.5],
    [-17.7, -12.2, -10.2, -13.3, -14.6, -6.0, -5.1, -9.1, -11.3, -7.7, -14.7, -19.5, -19.9, -16.0, -22.3, -21.7, -18.2, -18.5, -16.2, -13.9, -10.8, -11.9, -11.5, -15.3, -19.1, -21.8, -27.2, -32.8],
    [-24.4, -19.2, -15.1, -14.5, -5.1, -2.3, -4.3, -4.2, -13.9, -11.6, -22.1, -23.1, -21.9, -20.2, -23.4, -20.7, -20.3, -19.7, -17.5, -13.3, -13.4, -12.6, -12.5, -17.6, -19.2, -22.9, -27.8, -35.3],
    [-31.4, -26.8, -23.1, -25.8, -6.3, -1.8, -1.9, -7.8, -14.8, -8.6, -22.2, -25.2, -20.5, -19.6, -21.9, -23.1, -19.8, -19.7, -16.4, -16.0, -12.0, -10.9, -10.4, -15.9, -16.9, -21.9, -26.9, -33.7],
    [-32.3, -27.6, -31.8, -16.4, -9.9, -5.7, -3.3, -6.0, -9.8, -7.4, -15.6, -23.2, -20.7, -24.2, -19.2, -20.7, -20.4, -17.0, -16.1, -13.2, -11.4, -10.6, -9.4, -13.5, -15.3, -20.8, -27.4, -32.3],
    [-34.3, -30.1, -20.4, -21.3, -9.9, -4.6, -6.6, -8.9, -9.7, -8.9, -22.8, -20.0, -21.7, -23.5, -22.6, -21.8, -20.1, -18.6, -19.0, -14.1, -9.1, -9.5, -9.0, -15.4, -16.9, -20.6, -27.0, -33.0],
    [-23.7, -18.3, -16.5, -16.0, -11.8, -6.0, -6.6, -7.1, -14.0, -9.3, -16.1, -21.3, -18.6, -18.9, -19.5, -18.9, -20.8, -19.6, -17.1, -14.3, -12.3, -11.0, -7.7, -14.1, -15.0, -19.3, -26.0, -32.4],
    [-26.4, -20.9, -17.0, -16.2, -11.7, -4.2, -5.9, -7.0, -12.6, -11.8, -20.0, -18.3, -19.9, -19.0, -19.6, -19.9, -18.5, -19.8, -14.1, -12.8, -8.0, -8.6, -11.7, -14.8, -17.0, -20.4, -25.9, -32.0],
    [-30.2, -24.7, -20.1, -19.0, -7.2, -4.6, -3.8, -8.4, -14.2, -14.8, -14.3, -24.9, -24.3, -19.0, -18.6, -23.6, -20.5, -20.0, -14.9, -14.1, -9.2, -10.5, -13.1, -14.1, -17.1, -20.5, -25.6, -32.3],
    [-23.6, -18.4, -15.7, -26.3, -6.9, -4.6, -3.6, -8.6, -10.4, -10.0, -13.1, -25.5, -24.7, -19.2, -22.5, -23.1, -22.3, -20.4, -16.6, -11.6, -9.6, -12.3, -12.1, -14.9, -15.9, -21.6, -25.5, -29.9],
    [-24.8, -19.9, -23.2, -19.3, -11.2, -6.5, -5.5, -8.3, -10.3, -13.5, -15.5, -24.3, -24.0, -19.6, -20.5, -19.3, -22.3, -19.6, -16.3, -12.5, -10.5, -11.7, -10.5, -15.2, -15.5, -20.6, -25.4, -30.1],
    [-40.9, -35.3, -14.5, -8.7, -8.4, -7.2, -8.1, -8.2, -11.2, -12.7, -16.5, -25.2, -25.5, -24.9, -26.5, -23.2, -24.5, -20.1, -15.1, -13.4, -10.4, -13.0, -10.5, -15.8, -18.3, -20.2, -26.0, -31.8],
    [-30.3, -24.7, -18.5, -15.9, -16.7, -9.4, -10.6, -10.6, -13.0, -12.4, -14.4, -24.3, -23.5, -21.9, -24.9, -22.4, -23.0, -19.8, -15.3, -12.4, -11.2, -10.6, -10.6, -13.8, -15.0, -19.3, -25.0, -30.2],
    [-29.2, -24.1, -22.4, -26.1, -18.8, -9.1, -8.5, -16.9, -16.2, -9.8, -16.4, -23.5, -22.3, -21.8, -25.3, -25.3, -21.5, -21.8, -16.0, -13.7, -8.2, -11.2, -9.4, -14.2, -15.4, -20.8, -25.4, -29.7],
    [-24.7, -19.2, -14.6, -20.4, -11.1, -12.2, -8.5, -5.8, -14.3, -9.2, -17.8, -20.3, -23.9, -21.2, -24.8, -25.0, -22.5, -19.7, -15.3, -8.1, -9.4, -12.3, -12.0, -14.2, -16.9, -20.9, -25.7, -30.8],
    [-30.3, -29.7, -15.4, -15.2, -13.1, -8.0, -8.2, -11.4, -13.0, -11.8, -20.0, -19.2, -22.0, -22.8, -22.5, -23.5, -19.0, -21.8, -15.4, -6.7, -11.9, -11.9, -12.5, -15.6, -14.2, -20.4, -25.1, -30.6],
    [-23.0, -17.5, -15.3, -11.9, -5.9, -12.0, -8.3, -7.5, -17.5, -13.0, -16.4, -18.4, -25.7, -21.1, -22.8, -23.4, -20.9, -21.4, -13.0, -11.5, -10.7, -12.0, -10.7, -14.6, -14.6, -18.9, -26.0, -31.7],
    [-37.2, -31.6, -15.3, -12.6, -8.7, -8.9, -10.2, -19.4, -11.0, -11.1, -15.8, -21.7, -22.7, -24.9, -22.8, -24.4, -22.5, -21.6, -14.9, -9.9, -11.2, -9.2, -13.1, -13.1, -15.8, -20.1, -24.6, -31.5],
    [-34.5, -30.9, -15.4, -12.5, -10.1, -10.5, -10.7, -14.5, -16.9, -15.5, -18.4, -22.6, -24.6, -20.5, -23.3, -21.1, -24.2, -22.9, -15.0, -11.0, -11.3, -8.9, -10.7, -14.1, -14.0, -20.3, -24.9, -31.1],
    [-25.7, -20.2, -15.6, -21.1, -20.1, -11.4, -11.3, -7.5, -14.2, -12.6, -14.1, -21.9, -23.9, -23.8, -28.1, -27.8, -23.8, -24.3, -14.8, -16.2, -17.2, -13.1, -3.9, -17.6, -18.3, -20.5, -25.6, -33.4],
    [-33.7, -28.7, -17.8, -14.7, -10.5, -11.1, -10.5, -10.8, -14.7, -12.8, -15.3, -18.9, -24.0, -23.1, -26.3, -23.1, -23.2, -21.9, -11.4, -16.3, -17.3, -12.6, -3.7, -16.5, -18.1, -21.3, -26.4, -33.1],
    [-28.5, -23.3, -22.4, -17.2, -12.0, -17.5, -13.1, -11.7, -15.3, -14.4, -17.1, -22.0, -26.2, -27.2, -27.4, -21.7, -21.7, -24.4, -11.6, -11.1, -17.1, -9.6, -5.8, -17.1, -15.1, -19.2, -26.8, -32.7],
    [-30.4, -25.5, -18.7, -16.0, -10.2, -20.3, -16.4, -15.8, -10.9, -9.5, -20.1, -18.5, -23.8, -21.7, -26.2, -24.6, -22.2, -22.9, -14.9, -14.5, -17.3, -13.1, -3.8, -20.6, -18.7, -20.4, -26.9, -33.8],
    [-36.1, -32.9, -16.1, -14.9, -18.4, -15.3, -10.2, -9.7, -15.7, -10.8, -13.9, -23.0, -23.2, -22.2, -21.9, -22.7, -17.9, -18.8, -14.3, -12.3, -16.8, -13.0, -3.7, -17.9, -17.9, -17.4, -27.2, -31.4],
    [-27.4, -21.9, -12.7, -12.0, -16.1, -11.8, -10.5, -6.5, -12.8, -14.0, -17.4, -20.3, -24.4, -21.9, -23.5, -25.2, -21.0, -21.2, -13.1, -13.0, -17.5, -12.6, -4.3, -19.3, -16.5, -17.2, -27.8, -32.5],
    [-25.9, -20.3, -14.7, -11.8, -4.6, -10.0, -12.5, -8.8, -11.0, -13.7, -17.2, -16.3, -24.3, -22.2, -24.8, -23.5, -22.1, -19.8, -14.9, -14.9, -19.3, -13.4, -4.2, -21.0, -18.4, -18.0, -27.3, -33.2],
    [-30.4, -26.4, -26.2, -32.8, -6.3, -12.4, -11.2, -15.2, -14.3, -15.5, -17.4, -14.5, -20.3, -21.1, -22.4, -21.7, -21.5, -19.4, -14.8, -12.7, -17.9, -10.8, -5.6, -20.6, -17.1, -16.0, -25.9, -32.9],
    [-28.0, -23.0, -24.7, -19.9, -4.7, -9.9, -13.8, -14.5, -18.0, -13.0, -16.8, -23.3, -21.8, -23.0, -24.5, -23.8, -23.2, -19.6, -13.8, -13.2, -16.0, -12.0, -4.5, -19.1, -18.2, -17.0, -28.7, -32.9],
    [-41.2, -38.3, -23.1, -16.5, -10.3, -30.0, -15.0, -6.3, -17.8, -11.6, -14.9, -21.1, -22.2, -20.5, -24.3, -25.1, -22.6, -19.7, -13.7, -14.5, -19.7, -11.8, -5.4, -17.3, -17.4, -18.3, -26.4, -31.5],
    [-31.9, -26.6, -20.7, -28.7, -14.8, -10.0, -12.4, -10.8, -12.1, -15.6, -15.2, -23.6, -23.3, -21.1, -23.2, -22.4, -18.8, -18.3, -13.6, -13.0, -18.0, -12.5, -5.4, -17.5, -16.3, -19.6, -27.9, -30.9],
    [-34.4, -28.9, -28.6, -11.2, -6.5, -12.2, -13.5, -11.8, -19.2, -13.1, -20.1, -20.8, -23.5, -20.9, -19.8, -20.8, -18.8, -21.2, -15.0, -12.8, -16.8, -12.3, -6.3, -17.9, -17.1, -19.7, -28.3, -30.8],
    [-24.7, -19.2, -16.0, -10.6, -5.2, -15.9, -18.2, -10.9, -14.8, -14.0, -15.8, -21.9, -19.1, -23.8, -25.1, -21.5, -22.2, -21.2, -18.2, -11.7, -17.5, -12.7, -6.8, -16.9, -16.6, -18.4, -27.7, -31.1],
    [-28.1, -22.5, -14.6, -15.1, -9.3, -18.7, -13.8, -13.0, -17.8, -14.6, -15.1, -19.5, -21.0, -17.2, -21.5, -23.3, -21.7, -18.5, -17.4, -12.8, -18.5, -11.8, -8.0, -16.5, -15.1, -17.6, -26.5, -29.0],
    [-28.4, -23.0, -16.8, -15.1, -4.6, -11.7, -9.8, -9.0, -19.5, -13.9, -19.4, -17.7, -23.8, -15.7, -19.8, -25.0, -21.2, -19.4, -16.0, -12.9, -17.7, -11.1, -8.3, -16.6, -14.8, -19.0, -25.5, -30.0],
    [-24.5, -18.9, -13.6, -14.7, -13.7, -16.1, -11.2, -19.2, -19.5, -16.2, -17.3, -23.9, -24.3, -16.4, -17.1, -21.0, -22.1, -21.0, -14.6, -11.1, -17.0, -11.5, -5.4, -15.9, -15.6, -17.5, -26.4, -29.8],
    [-28.5, -23.5, -13.7, -7.1, -6.6, -18.9, -12.8, -16.3, -19.9, -15.1, -13.4, -21.0, -20.2, -15.6, -15.1, -24.2, -19.7, -18.8, -15.8, -12.2, -18.3, -11.3, -7.0, -16.1, -14.7, -18.2, -26.1, -28.5],
    [-34.8, -30.5, -16.4, -9.3, -7.6, -14.2, -18.3, -16.2, -23.6, -13.6, -15.9, -19.7, -21.5, -18.0, -16.7, -20.8, -19.9, -19.8, -12.6, -12.6, -18.2, -11.9, -6.9, -15.5, -15.7, -18.3, -25.4, -27.0],
    [-27.5, -22.2, -14.5, -8.7, -9.2, -10.9, -9.6, -15.7, -11.5, -15.2, -14.5, -18.3, -21.6, -17.0, -16.8, -21.9, -16.1, -19.5, -16.8, -11.2, -17.7, -11.5, -7.7, -15.0, -14.3, -17.5, -25.0, -27.4],
    [-34.1, -28.7, -20.4, -13.6, -9.8, -20.7, -18.1, -13.1, -23.8, -10.0, -13.0, -20.9, -17.2, -16.1, -14.6, -18.4, -16.8, -17.1, -12.5, -13.0, -17.5, -11.0, -6.2, -13.9, -14.5, -18.4, -24.7, -25.4],
]

# the metal lines (Hz) and the clip's prominence (dB over a 41-bin median of a 8192-point Welch at 32 kHz)
# in 0.3 s windows centred on PR_LT
PR_LT = [0.35, 0.65, 0.95, 1.25, 1.55, 1.85, 2.15, 2.45, 2.75, 3.05]
# the clip's metal lines: prominence (dB) per PR_LT window, values under 8 dB (a noise bed's own
# random peaks) zeroed: there the line is absent
PR_LINES = {
    2934: [0, 0, 15, 20, 12, 20, 19, 24, 26, 22],
    5868: [0, 0, 0, 15, 12, 15, 19, 15, 18, 17],
    8802: [11, 0, 0, 9, 0, 0, 10, 11, 9, 11],
    2063: [0, 0, 8, 0, 0, 8, 13, 15, 14, 13],
    6189: [0, 8, 0, 0, 8, 14, 14, 13, 20, 19],
    2335: [10, 8, 9, 9, 18, 13, 10, 0, 8, 0],
    1703: [9, 8, 0, 0, 0, 0, 14, 13, 11, 12],
    4032: [0, 13, 12, 10, 0, 0, 8, 10, 8, 8],
    4474: [0, 0, 8, 9, 0, 13, 0, 12, 12, 0],
    2217: [21, 13, 8, 0, 8, 14, 9, 9, 10, 9],
    2191: [17, 0, 0, 0, 8, 14, 0, 9, 0, 0],
}
# the squeal voices: (fundamental Hz, [(harmonic, PR_LINES key)]): the 2937 Hz squeal carries its own
# phase-locked 2nd and 3rd
PR_VOICES = [(2937.0, [(1, 2934), (2, 5868), (3, 8802)]), (2062.0, [(1, 2063)]), (6199.0, [(1, 6189)]),
             (2340.0, [(1, 2335)]), (1707.0, [(1, 1703)]), (4031.0, [(1, 4032)]), (4473.0, [(1, 4474)]),
             (2223.0, [(1, 2217)]), (2199.0, [(1, 2191)])]
PR_LOW_T = [0.20, 0.30, 0.45, 0.60, 0.80, 1.30, 1.60, 1.80, 1.95, 2.10, 2.40, 2.60, 2.80, 3.00]
PR_LOW_F = [140.0, 137.0, 112.0, 90.0, 87.0, 85.0, 86.0, 83.0, 83.0, 80.0, 67.0, 60.0, 62.0, 55.0]
PR_LOW_W = [14.0, 13.0, 20.0, 18.0, 7.0, 7.0, 7.0, 9.0, 14.0, 30.0, 33.0, 30.0, 18.0, 20.0]
PR_TUNE = dict(grinder=1.0, growl=1.0, sub=0.8, spray=3.0, screech=1.0, sing=0.0, grit=0.5, chamber=0.9, drive=6.0, scr_noise=0.45, scr_am=3.0, buck_db=1.6)
# (sing 0: the grinder's 39 fixed iron modes are off: held for the whole charge they read as lines the clip
# does not have; the clip's lines are the tracked ones, su_lines)
PR_LINE_TRIM = {1703: -2.5, 2063: -1.0, 2335: -2.5, 2934: -1.5, 4032: -2.0, 4474: 1.0, 5868: -1.5, 6189: -1.5, 8802: 2.0}
SCR_CORE_LEAD = [1.0, 0.9, 0.8]   # its three sub-lines' gains before the catch (after: 1.0, 0.55, 0.35): near equal,
                             # so the peak jumps between strands as in the clip
SCR_LEAD_LIFT = 6.5          # dB: the screech's lead-in over the measured contour level
SCR_FLICK_LEAD = 9.0         # dB (per std, 3-14 Hz): each sub-line's flicker before the catch (3 after it): the
                             # clip's lead-in strands flare and drop out every 40-80 ms
SCR_WOB_LEAD = 45.0          # Hz: the screech core's wobble before the catch (22 after it): the clip's lead-in
                             # screech is a jagged, wobbling band (its peak spreads ~110 Hz within 100 ms)
# the low end's long-term balance (pr_lowfix): 1/3-octave band levels 25-200 Hz re the 125 Hz-4 kHz bands, 256 ms
# frames, measured on the clip before the catch (ign 0.25-2.00 s) and after it (2.05-2.95 s)
# (exact base-2 centres 24.8 .. 198 Hz: the clip's narrow low lines sit near the nominal bands' edges)
PR_LOW_CF = list(1000.0 * 2.0 ** (np.arange(-16, -6) / 3.0))
PR_LOW_WIN = [(0.25, 2.00), (2.05, 2.95)]
PR_LOW_LTAS = {"pre": [-28.2, -23.9, -15.9, -14.4, -9.7, -2.2, -7.9, -6.4, -9.1, -8.7],
               "post": [-32.1, -27.5, -14.8, -11.7, -7.3, -9.5, -14.4, -9.3, -12.0, -12.2]}
SU_OCT_ITER = 4              # the octave's level read back through the chain and corrected this many times
PR_CEIL = 3.25               # the ceiling (x RMS)
PR_CREST_K = 2.8             # the density stage: tanh knee at k sigma of the 50 ms RMS (the clip: crest ~10 dB)


def _nb(rng, N, fc, bw, order=4):
    """Narrow noise: complex white low-passed to +-bw, moved up to fc (scalar or per sample); unit RMS."""
    z = rng.standard_normal(N + 4000) + 1j * rng.standard_normal(N + 4000)
    zr = fx.lowpass(z.real, SR, bw, order)[4000:]
    zi = fx.lowpass(z.imag, SR, bw, order)[4000:]
    ph = 2 * np.pi * np.cumsum(np.broadcast_to(fc, (N,))) / SR
    y = zr * np.cos(ph) - zi * np.sin(ph)
    return y / (np.std(y) + 1e-12)


def _band_rms(x, f, win=0.05):
    """x's 1/3-octave RMS around f, 50 ms smoothed."""
    from scipy.ndimage import uniform_filter1d
    b = fx.bandpass(x, SR, f * 2 ** (-1 / 6), f * 2 ** (1 / 6), 2, zero_phase=True)
    return np.sqrt(uniform_filter1d(b ** 2, n_(win)) + 1e-14)


def pr_grinder(rng, N, t):
    """The angle-grinder on iron: dense friction noise with the wheel's grit AM and a swept comb, plus
    the iron modes it makes sing."""
    dur = N / SR
    w = rng.standard_normal(N)
    w = fx.highpass(w, SR, 180.0, 2)
    # grit: the wheel's abrasive hitting the work, a few hundred tiny impacts per second (log-normal sizes)
    rate = 260.0 + 140.0 * np.clip((t - 0.2) / 2.8, 0, 1)
    ph = np.cumsum(rate * (1 + 0.25 * np.clip(lfo(dur, 3.0, 30.0, rng), -2, 2))) / SR
    k = np.floor(ph)
    hit = np.diff(k, prepend=k[0]) > 0
    imp = np.zeros(N)
    imp[hit] = np.exp(0.8 * rng.standard_normal(int(hit.sum())))
    grit = fx.lowpass(imp, SR, 900.0, 2)
    grit = grit / (np.std(grit) + 1e-12)
    am = 1.0 + 0.55 * np.clip(grit, -1.5, 3.0)
    y = w * am
    # the wheel's metallic flange: a feedback comb whose delay drifts (0.9-1.6 ms), mixed in parallel
    d_ms = 1.25 + 0.35 * np.clip(lfo(dur, 0.3, 2.0, rng), -1, 1)
    dd = d_ms * 1e-3 * SR
    idx = np.arange(N) - dd
    i0 = np.clip(np.floor(idx).astype(int), 0, N - 1)
    fr = idx - np.floor(idx)
    dl = (1 - fr) * y[i0] + fr * y[np.clip(i0 + 1, 0, N - 1)]
    y = y + 0.45 * dl
    # the iron sings: modes excited by the grind (long t60: lines a few Hz wide)
    modes = [1044, 1108, 1324, 1399, 1577, 2007, 2104, 2191, 2217, 2244, 2400, 2487, 2605, 2627, 2772, 2793,
             3138, 3418, 3504, 3714, 3870, 4204, 4231, 4715, 4839, 5119, 5286, 5490, 5706, 6653, 6712, 7046,
             7439, 7934, 7994, 8424, 9426, 9614, 10341]
    t60 = [rng.uniform(0.5, 1.1) for _ in modes]
    gains = [fx.undb(rng.uniform(-6, 0)) for _ in modes]
    sing = fx.modes(fx.bandpass(y, SR, 900, 11000, 2), SR, modes, t60, gains, dur)[:N]
    sing = sing / (np.std(sing) + 1e-12)
    y = y / (np.std(y) + 1e-12)
    y = y + PR_TUNE["sing"] * sing
    # the wheel bucking on the work: the grind above 800 Hz flutters at 10-30 Hz (the clip's high bands
    # carry ~5-7 dB more 10-30 Hz modulation than a steady noise would)
    hi = fx.highpass(y, SR, 800.0, 2, zero_phase=True)
    buck = PR_TUNE["buck_db"] * np.clip(lfo(dur, 8.0, 45.0, rng), -2.5, 2.5)
    return (y - hi) + hi * fx.undb(buck)


def pr_spray(rng, N, t):
    """The first contact: a struck-and-scraped plate at 0.08 s, its modes ringing out by ~0.7 s."""
    t0 = 0.08
    modes = [1044, 1082, 1108, 1324, 1399, 2104, 2217, 2519, 2610, 2772, 2793, 3138, 3714, 3881, 4204, 4231,
             4839, 5119, 5141, 5286, 5490, 5706, 6653, 7046, 7439, 7466, 7908, 7934, 8177, 8371, 9426, 10971]
    n = N - n_(t0)
    tl = np.arange(n) / SR
    ex = rng.standard_normal(n) * (np.exp(-tl / 0.004) + 0.12 * np.exp(-tl / 0.18))   # the hit, then the scrape
    ex = fx.highpass(ex, SR, 800, 2)
    t60 = [rng.uniform(0.7, 1.3) for _ in modes]      # (the clip's spray is still ringing at its start, 0.20-0.55 s)
    gains = [fx.undb(rng.uniform(-5, 0)) for _ in modes]
    y = fx.modes(ex, SR, modes, t60, gains, n / SR)[:n]
    return at(y / (np.abs(y).max() + 1e-12), t0, N)


def _helm(rng, N, f0, harms, jit=0.0006, wan=0.0012):
    """A locked stick-slip squeal: harmonics phase-locked to one jittery fundamental. harms: [(k, dB)]."""
    dur = N / SR
    f = f0 * (1 + wan * np.clip(lfo(dur, 0.5, 4.0, rng), -2.5, 2.5) + jit * np.clip(lfo(dur, 8.0, 60.0, rng), -2.5, 2.5))
    ph = 2 * np.pi * np.cumsum(f) / SR
    out = {}
    for k, gd in harms:
        out[k] = fx.undb(gd) * np.sin(k * ph + rng.uniform(0, 6.28))
    return out


PR_SQUEALS_KEPT = [4031.0, 4473.0]   # the voices still played as locked squeals (in the screech's band:
                                     # their rough contact AM is the screech band's 40-300 Hz rasp); the
                                     # other lines are the tracked lines (su_lines)


def pr_squeals(rng, N, t, bed):
    """The locked squeals, each component levelled to its prominence over the bed (PR_LINES)."""
    y = np.zeros(N)
    dur = N / SR
    fam = {}
    for f0, harms in PR_VOICES:
        if f0 not in PR_SQUEALS_KEPT:
            continue
        comps = _helm(rng, N, f0, [(k, 0.0) for k, _ in harms])
        # the contact's roughness: each squeal's level flutters fast (35-160 Hz) and slowly (1-8 Hz)
        rough = fx.undb(2.5 * np.clip(lfo(dur, 35.0, 160.0, rng), -2.5, 2.5) + 2.0 * np.clip(lfo(dur, 1.0, 8.0, rng), -2.5, 2.5))
        for k, line in harms:
            fam[line] = (comps[k] * rough, f0 * k)
    for line, row in PR_LINES.items():
        if line not in fam:
            continue
        comp, f = fam[line]
        P = np.interp(t, PR_LT, np.asarray(row, float) + PR_LINE_TRIM.get(line, 0.0))
        # prominence -> line power re its 1/3-octave bed (41-bin median, 3.9 Hz bins, Hann ENBW 1.5 bins)
        rel = 10 * np.log10(np.maximum(10 ** (P / 10) - 1, 1e-4) * 1.5 * 3.9 / (0.2316 * f))
        a = fx.undb(rel) * _band_rms(bed, f) * np.sqrt(2)
        y += a * comp
    return y


_PR_OCT = {}                 # the screech core's octave (pr_screech -> pr_build), its level as the core's in the mix


def pr_screech(rng, N, t):
    """The gliding whistle: ring-modulated narrow noise + an FM'd core on flamer's measured contour and
    level, driven; its decimated grit under it."""
    dur = N / SR
    fc, lvl = screech_tracks(t)
    fc = fc + 18.0 * np.clip(lfo(dur, 2.0, 12.0, rng), -2.5, 2.5)            # the centre's wander
    # the core: a whistle of three wobbling sub-lines (the centre and two 80-150 Hz either side, each its
    # own slow wobble and a rough fast FM), plus a little narrow noise
    core = np.zeros(N)
    core2 = np.zeros(N)                         # (its octave: each sub-line's phase doubled, for su_octave)
    for (off, g), gl in zip([(0.0, 1.0), (-1.0, 0.55), (1.0, 0.35)], SCR_CORE_LEAD):
        g = np.interp(t, [0.0, 1.95, 2.10, 9.0], [gl, gl, g, g])
        sp = (80.0 + 70.0 * np.clip(lfo(dur, 0.3, 2.0, rng) * 0.5 + 0.5, 0, 1)) * off
        wob = np.interp(t, [0.0, 1.95, 2.10, 9.0], [SCR_WOB_LEAD, SCR_WOB_LEAD, 22.0, 22.0]) * \
            np.clip(lfo(dur, 4.0, 15.0, rng), -2.5, 2.5)
        dev = 14.0 * np.clip(lfo(dur, 20.0, 240.0, rng), -3, 3) * (0.7 + 0.6 * (t > 2.0))
        fl = np.interp(t, [0.0, 1.95, 2.10, 9.0], [SCR_FLICK_LEAD, SCR_FLICK_LEAD, 3.0, 3.0])
        lv = fx.undb(fl * np.clip(lfo(dur, 3.0, 14.0, rng), -2.5, 2.5) +
                     PR_TUNE["scr_am"] * np.clip(lfo(dur, 40.0, 200.0, rng), -2.5, 2.5))
        ph = 2 * np.pi * np.cumsum(fc + sp + wob + dev) / SR + rng.uniform(0, 6.28)
        core += g * lv * np.sin(ph)
        core2 += g * lv * np.sin(2 * ph)
    sd = np.std(core) + 1e-12
    core, core2 = core / sd, core2 / sd
    nz = _nb(rng, N, fc, 70.0)
    # ring modulation by a jittered 55-140 Hz carrier (shallow): more sub-lines, beating
    fm = 70.0 + 55.0 * np.clip((t - 1.2) / 1.8, 0, 1) + 12.0 * np.clip(lfo(dur, 1.0, 10.0, rng), -2, 2)
    car = np.cos(2 * np.pi * np.cumsum(fm) / SR)
    rm = np.interp(t, [0, 1.9, 2.05, 3.4], [0.55, 0.55, 0.45, 0.45])
    ring = (core + PR_TUNE["scr_noise"] * nz) * (1.0 + rm * car)
    # the fraying: from 2.58 s a wider fuzz band (+-450 Hz) takes a share
    fz = _nb(rng, N, fc, 450.0)
    ks = np.interp(t, [0.0, 1.9, 2.05, 2.58, 2.85, 3.4], [0.35, 0.35, 0.08, 0.08, 0.05, 0.05])
    x = np.sqrt(1 - ks) * ring / (np.std(ring) + 1e-12) + np.sqrt(ks) * fz
    x = x * fx.undb(lvl)
    _PR_OCT["screech"] = np.sqrt(1 - ks) * core2 / (np.std(ring) + 1e-12) * fx.undb(lvl) / (np.std(x[(t > 2.1) & (t < 2.9)]) + 1e-12)
    # driven: asymmetric waveshaper, drive rising with the charge (the 2nd harmonic and the fuzz)
    drv = np.interp(t, [0.0, 1.5, 2.0, 2.05, 2.95, 3.4], [6.0, 8.0, 9.0, 13.0, 16.0, 16.0])
    sc = _drive(x / (np.std(x[(t > 2.1) & (t < 2.9)]) + 1e-12), drv, bias=0.3)
    # grit: sample-and-hold at a jittering 7-9 kHz and 6-bit steps, band-passed, mixed under it
    hold = 8000.0 * (1 + 0.08 * np.clip(lfo(dur, 2.0, 20.0, rng), -2, 2))
    hp = np.cumsum(hold) / SR
    kk = np.floor(hp).astype(int)
    first = np.r_[0, np.where(np.diff(kk) > 0)[0] + 1]
    held = sc[first][np.searchsorted(first, np.arange(N), side="right") - 1]
    q = 2.0 ** -5
    pk = np.abs(held).max() + 1e-12
    held = np.round(held / pk / q) * q * pk
    grit = fx.bandpass(held - sc, SR, 1500, 11000, 2)
    y = sc + PR_TUNE["grit"] * grit
    return fx.highpass(y, SR, 1400, 2)


def pr_growl(rng, N, t):
    """The feral throat at the measured low resonance: a jittery, period-doubling glottal pulse train
    through beast formants, breath noise, and the narrow resonance itself."""
    dur = N / SR
    f0 = np.interp(t, PR_LOW_T, PR_LOW_F)
    wid = np.interp(t, PR_LOW_T, PR_LOW_W)
    # the pulse train: cycle jitter (vocal fry), shimmer, period doubling (alternate pulses weaker)
    fj = f0 * (1 + 0.012 * np.clip(lfo(dur, 10.0, 60.0, rng), -2.5, 2.5) + 0.02 * np.clip(lfo(dur, 0.5, 6.0, rng), -2, 2))
    ph = np.cumsum(fj) / SR
    k = np.floor(ph)
    cyc = np.diff(k, prepend=k[0]) > 0
    ci = np.cumsum(cyc)
    nc = int(ci[-1]) + 2
    amp = np.exp(0.35 * rng.standard_normal(nc)) * np.where(np.arange(nc) % 2 == 0, 1.0, 0.55)
    frac = ph - k
    pulse = (np.exp(-frac / 0.10) - np.exp(-frac / 0.025)) * amp[ci]        # a skewed glottal pulse per cycle
    pulse = pulse - fx.lowpass(pulse, SR, 20.0, 2, zero_phase=True)
    pulse = pulse / (np.std(pulse) + 1e-12)
    # beast formants (a huge throat: low, wide), then the narrow chamber resonance riding f0 itself
    voiced = fx.formants(pulse, SR, [(f0.mean() * 1.0, 25.0, 0.0), (190.0, 70.0, -2.0), (420.0, 140.0, -6.0),
                                     (780.0, 220.0, -10.0)])
    breath = fx.formants(rng.standard_normal(N), SR, [(190.0, 90.0, -2.0), (420.0, 160.0, -4.0), (850.0, 260.0, -8.0)])
    breath = breath * fx.undb(3.0 * np.clip(lfo(dur, 12.0, 60.0, rng), -2.5, 2.5))
    # its width follows the measured -6 dB width: a narrow and a wide take crossfaded
    u = np.clip((wid - 7.0) / (33.0 - 7.0), 0, 1)
    chamber = np.sqrt(1 - u) * _nb(rng, N, f0, 3.5, order=2) + np.sqrt(u) * _nb(rng, N, f0, 16.0, order=2)
    chamber = chamber * fx.undb(2.5 * np.clip(lfo(dur, 12.0, 40.0, rng), -2.5, 2.5))
    y = (0.8 * voiced / (np.std(voiced) + 1e-12) + 0.5 * breath / (np.std(breath) + 1e-12) +
         PR_TUNE["chamber"] * chamber)
    y = _drive(y / (np.std(y) + 1e-12), 8.0, bias=0.35)                       # a snarl: its own harmonics
    return y / (np.std(y) + 1e-12)


def pr_sub(rng, N, t):
    """Sub drops at the first contact and at the catch, saturated (their harmonics reach a TV)."""
    y = np.zeros(N)
    for t0, fa, fb, tau, g in [(0.08, 78.0, 42.0, 0.45, 1.0), (2.02, 92.0, 52.0, 0.55, 1.0)]:
        n = N - n_(t0)
        tl = np.arange(n) / SR
        f = fb + (fa - fb) * np.exp(-tl / 0.18)
        s = np.sin(2 * np.pi * np.cumsum(f) / SR) * (1 - np.exp(-tl / 0.006)) * np.exp(-tl / tau)
        y += g * at(s, t0, N)
    # the held pressure under it all: a turbulent 40-70 Hz band, heavier after the catch
    hold = _nb(rng, N, np.interp(t, [0, 2.0, 2.1, 3.4], [52.0, 50.0, 58.0, 58.0]), 12.0, order=2)
    hold = hold * np.interp(t, [0, 0.1, 2.0, 2.1, 3.4], [0.0, 0.35, 0.35, 0.6, 0.6])
    y = y + hold
    h = sub_harm(y / (np.std(y) + 1e-12), 12.0, 0.4)
    return y / (np.std(y) + 1e-12) + 0.35 * h


def _pr_levels(y, tg):
    """y's 1/3-octave band levels (dB) at the times tg, measured as PR_ENV was: 100 ms Hann frames,
    rectangular bands (a band narrower than a bin reads the PSD at its centre)."""
    nf = n_(0.1)
    w = np.hanning(nf)
    fr = np.fft.rfftfreq(nf, 1 / SR)
    lo, hi = PR_CF * 2 ** (-1 / 6), PR_CF * 2 ** (1 / 6)
    out = np.zeros((len(tg), len(PR_CF)))
    yp = np.concatenate([np.zeros(nf), y, np.zeros(nf)])
    for i, tc in enumerate(tg):
        a = n_(tc) - nf // 2 + nf
        P = np.abs(np.fft.rfft(yp[a:a + nf] * w)) ** 2
        for j in range(len(PR_CF)):
            m = (fr >= lo[j]) & (fr < hi[j])
            out[i, j] = 10 * np.log10((P[m].sum() if m.any() else np.interp(PR_CF[j], fr, P) * 0.2316 * PR_CF[j] / fr[1]) + 1e-20)
    return out


_PR_CHAIN = []


def _pr_chain():
    """The mastering chain's own response per PR_CF band (dB): ps2.py's store for the ignite (32 kHz) (its anti-alias
    filter, the VAG grit, the SPU's Gaussian droop) measured on 3 s of noise; capped at +-8 dB (the
    bands above the store are left alone)."""
    if not _PR_CHAIN:
        x = np.random.default_rng(1).standard_normal(n_(3.0)) * 0.1
        y, sr = ps2.master_array(x, SR, rel="flamer/flamer_ignite.ogg")
        out = []
        for c in PR_CF:
            def bpow(z, r):
                f = np.fft.rfftfreq(len(z), 1 / r)
                P = np.abs(np.fft.rfft(z)) ** 2 / r
                m = (f >= c * 2 ** (-1 / 6)) & (f < c * 2 ** (1 / 6))
                return P[m].sum() / max(m.sum(), 1) / len(z) * r
            out.append(10 * np.log10(bpow(y, sr) * sr / (bpow(x, SR) * SR) + 1e-20))
        out = np.array(out)
        out = out - np.median(out[6:24])
        out[PR_CF >= 0.45 * ps2.store_for("flamer/flamer_ignite")] = 0.0
        _PR_CHAIN.append(np.clip(out, -8.0, 8.0))
    return _PR_CHAIN[0]


def pr_match(x, t0=0.20, t1=3.00, lim=18.0, passes=2):
    """A slow time-varying 1/3-octave EQ toward PR_ENV (only its shape: the overall level is free): the
    STFT is scaled by a gain smooth in log-frequency (between band centres) and in time (the 50 ms grid,
    linearly between). Before t0 the gain is held at t0's, after t1 at t1's."""
    from scipy.signal import stft, istft
    N = len(x)
    nper, hop = 4096, 512
    y = x.copy()
    tg = PR_T0 + PR_DT * np.arange(len(PR_ENV))
    E = np.asarray(PR_ENV, float) - _pr_chain()[None, :]          # what lands on the clip once mastered
    lf = None
    for _ in range(passes):
        D = E - _pr_levels(y, tg)
        D = D - np.median(D[:, 6:24])
        D = np.clip(D, -lim, lim)
        f, tt, Z = stft(y, SR, nperseg=nper, noverlap=nper - hop, boundary="even")
        Dt = np.stack([np.interp(np.clip(tt, t0, t1), tg, D[:, j]) for j in range(D.shape[1])], 1)   # (frames, bands)
        if lf is None:
            lf = np.log2(np.maximum(f, 1.0))
        G = np.stack([np.interp(lf, np.log2(PR_CF), Dt[i]) for i in range(len(tt))], 1)          # (freqs, frames)
        Z = Z * 10 ** (G / 20)
        _, y = istft(Z, SR, nperseg=nper, noverlap=nper - hop, boundary=True)
        y = fit(y, N)
    return y


def pr_ceiling(y, t, k):
    """A soft knee into a ceiling at k x the build's RMS (0.3-2.95 s): linear to 0.75 of it, then a tanh
    knee (the reference's mix never passes ~3.3 sigma, though its bands stay Gaussian)."""
    c = k * np.sqrt(np.mean(y[(t > 0.3) & (t < 2.95)] ** 2))
    k0 = 0.75 * c
    a = np.abs(y)
    over = a > k0
    a2 = a.copy()
    a2[over] = k0 + (c - k0) * np.tanh((a[over] - k0) / (c - k0))
    return np.sign(y) * a2


# ------------------------------------------------------------------ the iron's tracked lines (grafted)
#
# The clip's metal is ~34 very narrow sustained lines, each with its own time course: the struck plate's
# modes as the valve opens (1400, 2102, 2220, 2772, 3148, 3718, 4189, 4226 Hz, gone by ~0.9 s), then the
# locked squeals (2936 Hz with its 2nd harmonic 5873, 2065 with its 3rd 6194, 1713, 2009, 2239, 2323,
# 2695, 2910, 4037, 1180 Hz ...) and the screech's own partials (3.7-4.3 kHz, from the catch). Each is a sine
# of ours on its measured frequency track (40 ms frames, 120 ms smoothed, plus a drift and its own fast
# wander), at its measured prominence over OUR mix round it (the clip's prominence over its own bed).
# Only those coarse tracks are stored (SU_LINES); no audio of the clip.
SU_T0, SU_DT = 0.20, 0.04            # the tracks' frames: ignite time 0.20 .. 2.96 s, every 40 ms
SU_LAST = 2.96                       # the tracks' last frame (the clip's end on the ignite timeline)
SU_PROM_FIX = 1.6                    # dB: a tracker reads a noise bin's median (1.6 dB under its mean)
# the iron's sustained lines (tracked partials, 40 ms frames, 120 ms smoothed): (median Hz, first frame s, Hz track,
# prominence track dB over the bed as read in an n-point Hann STFT at 32 kHz, n, its fast wander Hz)
SU_LINES = [
    (1180.5, 2.36, [1179.5, 1178.8, 1181.7, 1183.9, 1186.7, 1185.0, 1182.7, 1180.9, 1181.1, 1183.1, 1184.0, 1183.2,
       1180.6, 1179.0, 1177.8, 1177.0, 1176.4],
     [6.6, 6.6, 9.0, 10.7, 12.5, 11.2, 9.9, 9.0, 8.0, 6.2, 5.2, 5.7, 7.3, 8.0, 7.3, 5.6,
       4.4], 8192, 2.5),
    (1399.5, 0.20, [1403.1, 1402.1, 1400.9, 1399.9, 1398.8, 1398.0, 1397.3, 1397.0, 1397.0, 1397.4, 1401.8, 1405.7,
       1409.7, 1409.8],
     [8.6, 9.7, 10.9, 11.8, 12.8, 13.0, 11.5, 9.0, 6.4, 4.1, 2.7, 2.8, 3.2, 3.3], 8192, 2.5),
    (1713.3, 1.92, [1714.6, 1715.3, 1716.1, 1717.3, 1718.9, 1716.5, 1714.4, 1713.2, 1713.0, 1712.3, 1711.1, 1712.9,
       1714.0, 1714.4, 1715.3, 1717.1, 1719.2, 1720.2, 1720.0, 1716.8, 1710.6, 1704.8, 1700.4, 1702.5,
       1703.7, 1705.8, 1705.2, 1705.0, 1704.2, 1705.5, 1706.6, 1708.3],
     [4.5, 5.4, 6.4, 6.9, 7.4, 8.6, 9.3, 8.6, 6.9, 6.4, 7.5, 9.2, 10.6, 12.1, 12.0, 10.8,
       8.8, 7.3, 6.0, 5.9, 7.6, 8.7, 8.6, 8.4, 9.9, 12.6, 13.2, 11.2, 7.9, 5.2, 5.1, 5.8], 8192, 3.1),
    (2008.7, 0.64, [2011.8, 2010.7, 2009.0, 2007.8, 2008.0, 2008.6, 2009.0, 2009.2, 2010.1, 2010.7, 2009.7, 2008.5,
       2008.4, 2009.6, 2010.4, 2010.5, 2011.3, 2009.9, 2007.9, 2004.9, 2004.0, 2002.5, 2000.9, 1996.5,
       1992.7, 1989.3],
     [9.4, 10.8, 12.5, 12.9, 12.8, 12.7, 12.4, 12.2, 11.3, 10.1, 9.3, 8.7, 8.1, 7.7, 7.8, 8.0,
       7.3, 6.1, 6.2, 7.0, 8.2, 8.0, 6.7, 5.4, 5.1, 5.3], 8192, 3.0),
    (2065.1, 1.48, [2043.3, 2050.8, 2057.8, 2061.0, 2059.8, 2061.0, 2062.6, 2064.2, 2063.0, 2061.6, 2060.8, 2060.2,
       2059.2, 2058.5, 2058.6, 2062.5, 2065.9, 2068.9, 2068.2, 2065.7, 2063.7, 2062.1, 2062.0, 2062.0,
       2062.7, 2064.3, 2067.1, 2070.2, 2073.5, 2075.8, 2077.1, 2077.6, 2077.3, 2077.4, 2077.7, 2077.0,
       2076.3, 2075.8, 2076.6, 2077.4, 2078.3, 2078.5, 2078.4],
     [5.2, 7.1, 9.5, 11.6, 10.3, 8.0, 6.6, 6.9, 8.5, 9.8, 11.2, 12.3, 13.1, 12.9, 12.1, 11.0,
       11.7, 12.5, 12.6, 11.3, 11.3, 12.7, 14.3, 14.8, 14.5, 13.5, 13.4, 12.7, 12.9, 12.5, 13.1, 14.2,
       14.4, 13.7, 11.7, 10.6, 10.8, 12.1, 13.1, 13.0, 11.5, 10.6, 10.4], 8192, 4.4),
    (2101.7, 0.20, [2103.6, 2105.4, 2107.2, 2107.6, 2105.5, 2103.6, 2100.0, 2098.0, 2095.5, 2094.3, 2093.7],
     [11.5, 13.8, 16.4, 17.0, 17.0, 15.9, 14.6, 13.2, 12.7, 11.1, 9.5], 8192, 2.7),
    (2219.8, 0.20, [2218.0, 2218.0, 2218.1, 2218.0, 2217.8, 2218.1, 2218.8, 2220.1, 2221.5, 2222.8, 2223.5, 2223.5,
       2223.3, 2219.1, 2216.1, 2213.5, 2219.1, 2223.3, 2227.7, 2224.9, 2222.4, 2219.5, 2219.1, 2218.4,
       2217.5, 2216.4, 2217.5, 2220.6, 2224.5, 2226.8, 2227.8, 2228.9, 2229.6],
     [12.9, 13.7, 14.9, 16.2, 17.2, 16.8, 14.9, 13.1, 12.6, 12.1, 12.1, 12.0, 11.2, 8.5, 5.9, 5.2,
       5.5, 5.7, 4.8, 4.3, 4.5, 5.9, 7.0, 7.1, 6.0, 5.2, 4.3, 5.4, 6.7, 7.8, 6.6, 5.1,
       4.2], 8192, 2.5),
    (2238.8, 1.68, [2236.4, 2237.3, 2239.0, 2240.8, 2242.0, 2243.0, 2242.7, 2242.5, 2240.7, 2236.4, 2230.9, 2226.1,
       2224.0, 2222.8, 2222.0, 2222.3, 2222.8, 2222.8, 2224.0, 2229.4, 2236.1, 2241.6, 2243.6, 2244.8,
       2243.9, 2242.8, 2243.7, 2246.4, 2248.7, 2246.5, 2243.4, 2240.1, 2238.8, 2237.8, 2235.9, 2236.1,
       2236.5, 2238.0, 2237.8],
     [5.3, 5.8, 5.9, 6.1, 5.5, 5.7, 6.2, 7.6, 7.4, 7.5, 8.1, 9.2, 9.4, 9.5, 10.9, 12.2,
       12.2, 10.1, 7.3, 7.2, 8.8, 10.9, 11.1, 10.6, 10.8, 11.3, 12.6, 13.1, 12.7, 10.7, 9.4, 9.2,
       9.7, 9.3, 7.2, 6.5, 7.3, 9.2, 10.0], 8192, 4.1),
    (2322.6, 1.24, [2318.1, 2317.8, 2317.1, 2316.4, 2320.3, 2325.1, 2330.1, 2330.5, 2330.0, 2329.0, 2328.7, 2328.9,
       2329.5, 2331.1, 2332.1, 2335.6, 2337.7, 2335.9, 2327.7, 2320.3, 2315.9, 2312.9, 2309.1, 2306.9,
       2307.0, 2307.2, 2307.3, 2307.3],
     [7.0, 9.2, 11.5, 11.9, 12.1, 13.3, 15.9, 16.7, 16.0, 14.8, 14.4, 13.4, 11.3, 9.9, 10.2, 10.7,
       9.9, 9.2, 10.6, 12.5, 11.6, 8.5, 5.8, 5.9, 6.9, 8.0, 7.1, 6.1], 8192, 5.2),
    (2695.4, 0.76, [2673.1, 2675.2, 2677.1, 2679.0, 2683.8, 2689.1, 2694.3, 2696.2, 2699.1, 2703.6, 2706.3, 2707.2,
       2706.1, 2704.3, 2701.6, 2698.6, 2696.7, 2695.7, 2694.6, 2693.6, 2692.9],
     [4.0, 4.1, 4.3, 5.1, 8.2, 11.3, 12.8, 10.7, 7.5, 5.7, 5.5, 6.0, 6.0, 6.8, 8.6, 11.0,
       12.6, 12.6, 11.1, 8.3, 6.2], 8192, 5.3),
    (2772.0, 0.20, [2771.9, 2772.1, 2772.4, 2772.5, 2772.3, 2772.0, 2771.8, 2771.7, 2771.8, 2772.3, 2772.4, 2771.3,
       2769.7],
     [12.8, 12.9, 13.0, 13.3, 14.6, 15.6, 15.8, 15.3, 14.7, 13.4, 9.9, 7.0, 5.0], 8192, 2.5),
    (2909.7, 1.64, [2908.9, 2909.7, 2911.8, 2914.0, 2918.4, 2920.5, 2918.1, 2912.5, 2907.7, 2907.2, 2906.4, 2906.2,
       2907.4, 2914.8, 2921.0, 2926.1],
     [6.6, 6.7, 7.4, 7.8, 8.3, 8.7, 11.2, 14.6, 18.5, 20.0, 18.3, 14.4, 10.4, 9.4, 8.9, 9.1], 8192, 3.6),
    (2936.3, 0.68, [2934.4, 2932.9, 2932.5, 2938.1, 2943.0, 2946.5, 2945.0, 2943.1, 2942.0, 2941.8, 2940.2, 2937.9,
       2935.7, 2935.7, 2936.0, 2936.2, 2936.6, 2939.5, 2943.1, 2946.3, 2943.2, 2939.4, 2935.9, 2936.8,
       2938.1, 2939.4, 2939.9, 2939.3, 2938.2, 2937.3, 2937.0, 2937.2, 2937.3, 2937.1, 2936.5, 2936.2,
       2936.1, 2936.3, 2936.5, 2936.6, 2936.5, 2936.5, 2936.4, 2936.1, 2935.7, 2935.3, 2935.3, 2935.2,
       2935.0, 2935.0, 2935.1, 2935.1, 2934.8, 2934.5, 2934.5, 2934.8, 2935.0, 2935.1, 2935.0, 2934.8,
       2934.8, 2935.6, 2937.0, 2938.2],
     [3.8, 3.9, 4.6, 7.2, 10.4, 13.1, 13.1, 12.8, 12.7, 13.5, 14.3, 15.6, 16.3, 17.0, 16.5, 16.0,
       14.9, 14.2, 13.7, 12.4, 12.3, 13.0, 15.1, 16.7, 17.8, 19.2, 19.4, 19.2, 18.2, 17.7, 17.6, 18.0,
       18.8, 19.5, 19.4, 19.2, 19.1, 19.7, 20.5, 21.3, 22.1, 22.6, 22.7, 22.1, 21.8, 21.9, 22.8, 23.6,
       24.6, 24.6, 24.2, 23.5, 23.5, 23.5, 23.1, 22.3, 21.6, 21.8, 22.0, 22.0, 20.9, 20.7, 21.1, 22.0], 8192, 2.5),
    (3148.2, 0.20, [3139.0, 3138.9, 3139.1, 3139.9, 3140.7, 3142.5, 3144.4, 3146.5, 3147.8, 3148.5, 3149.1, 3149.6,
       3153.7, 3157.3, 3160.4, 3159.0, 3157.2, 3155.7],
     [13.1, 13.3, 13.1, 12.2, 11.2, 10.1, 8.7, 6.9, 5.5, 4.6, 4.7, 4.7, 5.7, 6.9, 7.7, 7.1,
       5.9, 5.3], 8192, 3.8),
    (3718.0, 0.20, [3723.9, 3723.7, 3723.6, 3720.7, 3718.7, 3717.2, 3719.4, 3721.2, 3722.1, 3721.2, 3713.0, 3705.6,
       3698.9, 3698.9, 3699.1, 3701.5, 3704.2, 3706.2],
     [12.1, 12.2, 11.7, 11.9, 13.4, 14.8, 14.3, 13.9, 13.6, 12.5, 10.3, 9.6, 10.7, 11.8, 11.3, 10.1,
       9.2, 8.8], 8192, 5.1),
    (3718.3, 1.72, [3667.8, 3672.7, 3680.0, 3686.6, 3689.6, 3696.9, 3700.8, 3711.5, 3717.9, 3723.2, 3724.0, 3723.5,
       3721.3, 3719.3, 3717.9, 3724.4, 3728.1, 3731.9, 3731.5, 3733.8],
     [11.9, 12.1, 12.3, 13.1, 12.8, 16.9, 17.8, 18.4, 15.3, 14.9, 16.0, 17.7, 17.2, 15.9, 14.9, 15.7,
       16.4, 17.4, 18.0, 19.0], 4096, 10.5),
    (3753.9, 1.84, [3759.4, 3755.0, 3743.7, 3737.7, 3735.3, 3744.3, 3749.3, 3758.5, 3762.7, 3766.5],
     [9.4, 9.4, 11.4, 15.3, 17.0, 18.0, 14.7, 12.2, 9.7, 9.8], 4096, 6.2),
    (3784.7, 1.44, [3809.8, 3809.2, 3801.3, 3791.2, 3786.3, 3786.7, 3787.6, 3784.7, 3783.6, 3781.5, 3777.9, 3776.8,
       3779.9, 3782.2, 3783.3, 3780.8, 3784.6, 3793.3, 3801.3, 3805.5],
     [11.6, 10.6, 11.6, 12.5, 15.2, 15.5, 16.4, 15.3, 16.2, 16.2, 14.9, 14.1, 14.9, 15.3, 15.1, 12.5,
       11.7, 10.8, 11.3, 11.5], 4096, 5.8),
    (3875.3, 1.24, [3871.7, 3869.8, 3871.6, 3876.6, 3878.4, 3878.0, 3870.8, 3870.2, 3870.9, 3876.6, 3883.8, 3883.4,
       3880.9, 3875.6],
     [13.9, 13.4, 12.0, 10.3, 9.5, 9.9, 9.6, 9.8, 10.9, 11.3, 11.4, 11.5, 11.1, 11.4], 4096, 3.5),
    (3937.6, 2.20, [3974.6, 3967.6, 3957.5, 3946.0, 3935.2, 3927.4, 3924.6, 3927.2, 3923.0, 3914.3],
     [16.2, 16.4, 18.8, 21.0, 24.2, 25.1, 24.9, 21.6, 17.8, 15.1], 4096, 10.8),
    (4008.7, 2.32, [4006.9, 4007.7, 4009.8, 4011.4, 4008.1, 4003.5],
     [14.3, 13.7, 15.9, 19.4, 20.1, 17.9], 4096, 2.5),
    (4036.9, 0.48, [4042.1, 4041.2, 4040.4, 4040.5, 4040.8, 4041.4, 4038.5, 4036.2, 4034.0, 4035.0, 4035.0, 4034.4,
       4033.1, 4032.2, 4031.8, 4032.3, 4031.8, 4030.2, 4028.1, 4026.6, 4030.0, 4034.5, 4040.8, 4043.0,
       4043.4, 4042.1, 4044.6, 4048.1],
     [6.3, 6.8, 8.3, 10.5, 12.1, 11.2, 11.3, 11.8, 14.1, 14.2, 14.1, 13.2, 12.3, 12.4, 13.0, 13.9,
       13.6, 12.8, 11.0, 8.8, 7.9, 7.3, 7.9, 7.7, 8.0, 7.9, 7.1, 6.5], 8192, 3.0),
    (4069.5, 2.60, [4084.2, 4079.9, 4070.7, 4064.9, 4061.1, 4057.9, 4050.9, 4044.4, 4050.1, 4061.0, 4072.7, 4082.0,
       4093.8, 4103.2],
     [12.2, 14.5, 16.6, 17.3, 16.1, 15.6, 14.8, 12.7, 11.4, 10.4, 10.8, 9.4, 9.8, 10.1], 4096, 9.2),
    (4123.0, 1.48, [4122.0, 4119.3, 4117.1, 4113.9, 4116.9, 4117.4, 4115.3, 4119.1, 4131.2, 4152.3, 4165.3, 4173.4,
       4174.8, 4176.2],
     [10.9, 10.2, 11.3, 12.7, 12.4, 12.2, 11.3, 12.3, 10.3, 10.4, 10.4, 10.1, 8.8, 7.4], 4096, 12.9),
    (4123.8, 1.88, [4067.3, 4065.3, 4070.5, 4077.8, 4087.3, 4085.1, 4083.7, 4078.5, 4082.8, 4090.1, 4102.0, 4105.7,
       4111.5, 4116.7, 4125.7, 4132.0, 4132.2, 4135.6, 4133.9, 4137.0, 4135.3, 4133.8, 4132.5, 4131.9,
       4135.7, 4143.6, 4151.4, 4156.3],
     [9.8, 9.8, 10.5, 10.4, 10.7, 10.6, 11.2, 11.8, 12.5, 13.1, 12.7, 14.3, 15.1, 16.5, 14.1, 12.7,
       12.6, 13.4, 14.2, 12.8, 12.4, 12.6, 16.0, 18.9, 18.0, 18.0, 17.0, 18.9], 4096, 14.0),
    (4136.3, 2.24, [4145.8, 4143.6, 4140.6, 4135.5, 4130.7, 4131.3, 4131.8, 4133.5, 4137.3, 4141.5],
     [3.2, 5.1, 6.5, 5.1, 3.1, 4.2, 7.6, 9.0, 7.1, 4.2], 4096, 4.0),
    (4189.3, 0.20, [4186.6, 4187.0, 4187.7, 4190.8, 4193.1, 4194.7, 4193.5, 4191.9, 4186.4, 4181.2],
     [13.3, 14.2, 14.9, 15.2, 15.6, 16.0, 15.1, 12.1, 8.9, 6.7], 8192, 2.6),
    (4226.2, 0.20, [4218.6, 4222.2, 4227.8, 4229.9, 4233.0, 4234.1, 4236.9, 4233.7, 4231.8, 4224.7, 4222.4, 4218.5,
       4217.7],
     [12.9, 14.3, 15.8, 15.3, 14.8, 13.7, 12.2, 11.0, 8.7, 8.2, 7.1, 7.4, 7.3], 8192, 3.8),
    (4229.1, 2.68, [4203.9, 4204.2, 4206.7, 4215.6, 4223.6, 4230.9, 4236.1, 4238.1, 4232.9, 4227.5, 4225.7, 4229.8,
       4232.0, 4233.3],
     [9.0, 10.8, 13.3, 15.7, 17.2, 17.9, 16.1, 13.2, 13.1, 16.5, 20.9, 21.2, 20.3, 19.2], 4096, 6.3),
    (4261.1, 2.76, [4241.0, 4238.2, 4235.6, 4240.6, 4251.5, 4258.7, 4262.9, 4270.0, 4287.5, 4299.9, 4311.2, 4315.5],
     [7.2, 6.6, 9.9, 11.9, 14.1, 12.2, 13.1, 12.7, 11.5, 8.4, 7.0, 6.5], 4096, 14.0),
    (4472.0, 2.20, [4468.7, 4472.3, 4475.2, 4471.1, 4470.9, 4470.6, 4471.2, 4473.3, 4472.9, 4477.1, 4476.7, 4477.7,
       4475.6, 4471.8, 4472.4, 4470.6],
     [5.9, 6.9, 7.8, 8.6, 7.8, 6.8, 5.2, 4.1, 4.0, 5.1, 7.8, 7.3, 6.1, 3.6, 3.6, 3.4], 4096, 2.9),
    (5872.9, 0.36, [5931.8, 5927.1, 5922.4, 5922.6, 5919.4, 5916.3, 5913.7, 5915.2, 5916.4, 5917.0, 5917.2, 5917.8,
       5916.5, 5907.4, 5897.8, 5888.2, 5880.6, 5873.5, 5868.7, 5870.1, 5872.2, 5873.6, 5873.3, 5871.4,
       5869.6, 5868.7, 5869.1, 5869.8, 5870.8, 5872.8, 5875.3, 5877.9, 5879.0, 5878.9, 5877.5, 5875.3,
       5873.8, 5874.1, 5874.8, 5874.5, 5873.0, 5872.0, 5872.0, 5872.5, 5873.1, 5873.4, 5873.3, 5873.0,
       5872.8, 5872.2, 5871.3, 5870.6, 5870.3, 5870.1, 5869.9, 5870.0, 5870.6, 5870.8, 5869.9, 5868.7,
       5868.6, 5869.3, 5869.9, 5869.9, 5869.7, 5869.7, 5870.0, 5871.4, 5873.6, 5875.5],
     [5.8, 6.1, 6.2, 6.0, 5.9, 6.9, 7.7, 7.5, 6.4, 6.0, 6.6, 7.2, 6.9, 6.5, 6.9, 7.0,
       9.3, 11.4, 13.4, 12.7, 12.2, 12.5, 13.4, 13.2, 13.2, 13.0, 13.5, 13.8, 13.8, 13.9, 14.0, 14.2,
       14.0, 13.5, 13.3, 13.0, 12.4, 12.1, 13.0, 15.1, 17.6, 19.4, 19.7, 18.4, 17.1, 16.5, 17.0, 17.1,
       17.2, 17.7, 19.1, 20.5, 21.2, 20.8, 19.8, 18.8, 17.6, 16.2, 14.9, 14.0, 14.1, 14.3, 14.7, 15.1,
       15.6, 15.3, 14.5, 13.1, 12.4, 12.3], 8192, 9.6),
    (6193.8, 1.12, [6270.0, 6263.8, 6257.1, 6248.0, 6244.4, 6233.8, 6226.1, 6213.6, 6199.6, 6184.4, 6174.5, 6173.0,
       6171.7, 6169.0, 6166.8, 6164.6, 6157.4, 6150.2, 6143.4, 6153.7, 6164.6, 6176.4, 6179.3, 6183.0,
       6186.0, 6188.4, 6189.6, 6191.1, 6189.4, 6188.0, 6185.6, 6186.2, 6186.1, 6186.0, 6188.7, 6190.8,
       6194.7, 6195.9, 6198.3, 6199.2, 6199.6, 6199.2, 6197.6, 6195.8, 6195.0, 6195.4, 6196.7, 6197.9,
       6199.8, 6201.0, 6201.9, 6202.9, 6203.7, 6204.3],
     [8.7, 8.9, 9.4, 9.5, 9.4, 8.9, 8.8, 8.8, 9.5, 10.4, 12.1, 13.3, 14.0, 14.5, 14.2, 12.8,
       11.7, 10.9, 10.7, 12.0, 13.6, 16.2, 16.5, 17.5, 18.1, 18.5, 17.9, 16.8, 14.4, 13.2, 12.3, 12.8,
       11.2, 11.1, 13.1, 16.5, 19.1, 21.5, 23.5, 24.9, 24.6, 23.4, 22.5, 21.6, 21.1, 20.9, 21.8, 22.9,
       22.8, 21.5, 19.2, 17.6, 16.8, 16.8], 8192, 13.3),
    (6696.7, 2.28, [6697.2, 6696.5, 6689.3, 6682.7, 6677.2, 6690.3, 6703.3, 6715.3, 6714.7, 6713.7, 6713.0, 6712.8,
       6712.6, 6712.3, 6705.8, 6697.5, 6689.8, 6689.5, 6692.1, 6694.7, 6696.2],
     [6.8, 7.0, 6.9, 6.5, 6.5, 8.3, 10.7, 13.2, 14.5, 14.7, 14.5, 13.7, 12.3, 10.0, 7.7, 7.0,
       7.7, 9.0, 10.1, 10.2, 9.8], 8192, 6.7),
]
# the clip's weaker lines (prominence 8-15 dB) that the table above leaves out, mostly in the first 2 s (with
# them the start-up has the clip's ~5 lines a frame over 0.5-9 kHz, not ~3): the same tracker, 120 ms smoothed
SU_LINES_X = [
    (1044.4, 0.32, [1042.2, 1043.4, 1045.3, 1045.3, 1045.0, 1045.5, 1047.5],
     [12.0, 13.3, 15.3, 14.7, 12.7, 9.4, 7.6], 4096, 2.5),
    (1319.7, 0.20, [1319.9, 1320.1, 1319.6, 1319.9, 1320.4, 1320.1, 1319.5],
     [14.9, 14.6, 13.3, 12.1, 10.8, 10.6, 9.2], 4096, 2.5),
    (1494.3, 1.48, [1496.8, 1496.4, 1498.7, 1503.0, 1507.2, 1508.1, 1506.9, 1503.1, 1499.2, 1495.7, 1491.3, 1488.1, 1486.3, 1488.5, 1491.2, 1494.8, 1498.3, 1498.0, 1496.2, 1493.7, 1493.2, 1491.3, 1489.9, 1489.2, 1492.1, 1494.3, 1495.9, 1494.2, 1492.3, 1491.1],
     [7.1, 8.3, 9.6, 10.4, 11.1, 10.9, 9.5, 8.7, 9.5, 10.1, 10.1, 9.6, 10.2, 10.3, 9.6, 8.1, 7.0, 6.5, 6.2, 6.4, 7.2, 8.7, 9.8, 9.6, 10.3, 11.6, 13.2, 12.7, 10.5, 8.7], 8192, 3.1),
    (2028.4, 0.20, [2033.8, 2033.0, 2032.2, 2031.9, 2031.4, 2030.4, 2029.8, 2029.4, 2028.9, 2028.5, 2027.3, 2025.4, 2024.2, 2024.4, 2025.4, 2025.6, 2024.6, 2023.3, 2023.4, 2023.5, 2023.7, 2022.9, 2021.9, 2023.6, 2026.1, 2029.7, 2030.4, 2030.3, 2029.0, 2027.1, 2026.2, 2026.5, 2026.8, 2027.1, 2027.4, 2029.0, 2030.7, 2032.0, 2031.8, 2030.8],
     [7.7, 7.5, 7.2, 7.2, 7.5, 7.4, 7.8, 8.2, 8.5, 8.9, 11.1, 13.3, 13.6, 11.8, 9.0, 7.1, 6.9, 7.3, 7.7, 8.2, 8.6, 9.4, 9.2, 8.5, 8.4, 9.1, 8.6, 8.5, 9.4, 10.7, 10.1, 9.0, 9.3, 9.5, 9.8, 11.3, 12.3, 11.1, 9.1, 7.3], 8192, 2.5),
    (2119.7, 0.20, [2118.0, 2118.6, 2119.1, 2119.5, 2120.5, 2119.9, 2119.4, 2120.2, 2121.3, 2118.3, 2117.1, 2115.9, 2114.7],
     [15.0, 14.8, 15.1, 15.3, 15.2, 16.3, 15.7, 13.8, 11.2, 8.9, 8.4, 7.9, 7.4], 8192, 2.5),
    (2338.2, 0.24, [2339.0, 2337.5, 2335.3, 2331.6, 2328.7, 2327.1, 2327.7, 2332.6, 2335.5, 2334.9, 2334.3, 2329.3, 2326.4, 2328.7, 2332.7, 2336.8, 2339.3, 2339.3, 2342.1, 2344.2, 2347.2, 2346.8, 2347.0, 2346.7, 2346.2, 2345.5, 2345.0],
     [8.2, 7.8, 7.5, 7.7, 8.3, 9.5, 9.7, 9.4, 7.9, 7.6, 7.3, 7.3, 8.7, 9.4, 9.8, 10.5, 12.5, 14.0, 12.9, 10.5, 8.9, 9.8, 12.2, 14.1, 13.6, 10.9, 8.4], 8192, 3.8),
    (2483.2, 0.24, [2466.2, 2468.2, 2469.0, 2469.8, 2470.7, 2478.9, 2486.5, 2493.8, 2495.2, 2493.6, 2491.9, 2490.2, 2488.4, 2486.6, 2484.9, 2483.4, 2484.5, 2485.5],
     [7.6, 8.4, 8.3, 8.2, 8.1, 8.8, 9.5, 10.7, 10.4, 9.8, 9.1, 8.4, 8.5, 8.6, 8.6, 10.2, 11.1, 10.3], 4096, 5.2),
    (2796.0, 1.52, [2797.2, 2796.3, 2792.5, 2792.2, 2791.9, 2791.6, 2791.9, 2796.6, 2799.0],
     [9.2, 9.8, 10.3, 10.7, 11.1, 11.6, 14.2, 14.9, 12.8], 4096, 2.5),
    (2796.9, 0.20, [2796.7, 2796.7, 2797.7, 2796.1, 2795.8, 2794.9, 2797.0, 2797.7, 2798.1, 2798.2],
     [17.6, 16.2, 13.9, 12.1, 13.1, 14.8, 15.7, 15.0, 13.3, 12.0], 8192, 2.5),
    (3673.3, 0.20, [3665.0, 3664.4, 3663.5, 3661.4, 3659.4, 3657.7, 3660.6, 3663.9, 3667.3, 3664.5, 3663.6, 3662.6, 3661.6, 3664.3, 3670.2, 3676.4, 3680.4, 3684.6, 3681.8, 3680.6, 3679.4, 3675.7, 3677.8, 3675.8, 3674.9, 3679.5, 3684.2, 3688.1, 3682.2, 3680.8, 3679.3, 3677.9, 3674.9, 3675.3, 3674.0, 3677.5, 3683.1],
     [9.3, 9.1, 8.7, 8.9, 10.0, 10.5, 10.0, 9.4, 8.9, 8.6, 8.2, 7.8, 7.3, 7.0, 6.8, 7.0, 6.9, 6.7, 7.7, 7.8, 7.9, 8.5, 8.8, 9.6, 9.0, 9.7, 10.2, 10.4, 8.7, 8.3, 8.0, 7.7, 7.9, 7.5, 6.8, 7.2, 8.3], 8192, 5.0),
    (3805.2, 0.92, [3787.8, 3787.6, 3786.3, 3785.5, 3784.7, 3783.2, 3783.0, 3784.3, 3786.1, 3787.7, 3794.3, 3797.6, 3800.9, 3808.2, 3809.0, 3809.0, 3808.5, 3808.6, 3810.3, 3812.1, 3813.3, 3813.2, 3811.7, 3805.2, 3803.6, 3801.9, 3800.3, 3796.9, 3797.6, 3796.9, 3799.4, 3802.1, 3804.2, 3807.3, 3811.4, 3815.2, 3813.0, 3809.6, 3806.6, 3804.9],
     [8.7, 8.1, 7.5, 7.5, 7.6, 8.4, 8.5, 9.0, 9.5, 9.2, 8.4, 8.2, 8.0, 9.1, 8.8, 8.8, 10.0, 12.4, 14.3, 13.9, 12.4, 10.7, 8.8, 8.8, 8.5, 8.2, 8.0, 8.6, 8.2, 8.9, 9.6, 9.6, 8.7, 7.1, 7.3, 8.0, 8.9, 8.6, 8.0, 7.1], 8192, 5.4),
    (4206.0, 1.88, [4216.0, 4214.8, 4213.6, 4212.4, 4209.0, 4208.1, 4210.4, 4212.8, 4216.7, 4211.6, 4210.1, 4208.6, 4207.1, 4203.2, 4207.9, 4211.0, 4213.1, 4209.2, 4208.3, 4207.4, 4206.5, 4203.8, 4203.8, 4204.2, 4206.2, 4209.1, 4211.5, 4208.9, 4199.5, 4191.3, 4188.9, 4186.6, 4193.0, 4195.5, 4197.9],
     [6.4, 6.4, 6.5, 6.5, 6.6, 6.7, 6.6, 6.4, 6.2, 6.3, 6.8, 7.2, 7.7, 8.9, 10.0, 9.1, 8.1, 7.7, 7.9, 8.0, 8.2, 9.2, 10.5, 11.6, 12.4, 12.0, 10.0, 8.8, 7.2, 7.0, 6.7, 6.4, 6.5, 6.5, 6.5], 8192, 4.4),
    (4845.8, 0.20, [4841.1, 4840.7, 4839.8, 4839.4, 4839.4, 4838.7, 4837.0, 4834.1, 4831.1, 4828.7, 4827.4, 4827.5, 4833.1, 4835.8, 4838.5, 4850.1, 4859.3, 4867.9, 4870.2, 4864.8, 4864.1, 4863.5, 4862.9, 4860.8, 4869.1, 4874.5, 4881.5, 4878.9, 4875.6, 4872.2, 4868.9, 4857.5, 4849.3, 4847.8, 4846.5, 4845.8],
     [14.3, 14.9, 15.3, 15.1, 15.3, 15.4, 14.8, 12.6, 10.5, 8.7, 8.2, 7.2, 6.8, 6.7, 6.6, 6.6, 7.2, 7.4, 7.5, 6.8, 6.7, 6.6, 6.5, 6.8, 8.0, 8.3, 7.9, 6.7, 6.8, 7.0, 7.1, 8.2, 9.7, 10.0, 9.0, 7.7], 8192, 8.4),
    (5120.1, 0.20, [5131.7, 5127.1, 5121.1, 5119.3, 5115.6, 5114.2, 5113.0, 5117.8, 5121.1, 5123.8],
     [11.4, 11.5, 11.9, 10.6, 9.7, 8.5, 7.7, 8.9, 9.4, 10.4], 4096, 3.4),
    (5279.1, 0.20, [5290.1, 5286.7, 5279.8, 5278.8, 5278.6, 5280.6, 5276.5, 5272.1, 5264.9, 5259.7],
     [8.6, 11.3, 14.0, 15.2, 17.1, 16.8, 14.4, 10.8, 8.7, 7.9], 4096, 5.0),
    (5584.3, 0.44, [5557.8, 5553.3, 5551.9, 5550.5, 5549.1, 5544.7, 5556.0, 5566.5, 5576.5, 5578.5, 5580.0, 5581.5, 5587.8, 5591.8, 5596.8, 5601.6, 5605.6, 5609.3, 5610.8, 5612.8, 5613.0, 5610.8, 5607.7, 5604.8, 5600.7, 5597.1, 5587.4, 5581.0, 5567.0, 5560.5, 5555.3, 5557.4, 5567.7, 5576.2, 5583.8, 5581.5, 5579.8],
     [6.9, 7.3, 7.7, 8.0, 8.4, 9.2, 8.9, 8.5, 7.9, 7.9, 7.9, 7.8, 8.6, 9.2, 8.4, 7.4, 7.0, 7.6, 7.9, 7.9, 7.4, 8.5, 9.8, 10.4, 10.4, 9.4, 8.8, 7.7, 7.5, 7.9, 8.2, 7.9, 7.9, 7.7, 8.3, 8.2, 8.1], 8192, 10.8),
]
# dB per SU_LINES_X line: its calibration (the mastered file's prominence along its track on the clip's)
SU_X_FIX = {1044.4: 0.4, 1319.7: -1.7, 1494.3: -2.3, 2028.4: -1.7, 2119.7: -2.9, 2338.2: -1.8, 2483.2: -3.3,
            2796.0: -3.7, 2796.9: -2.2, 3673.3: -3.1, 3805.2: -4.3, 4206.0: -4.3, 4845.8: -0.5, 5120.1: 0.8,
            5279.1: -2.3, 5584.3: -0.8}
SU_SKIP = [4036.9]           # (played by the 4031 Hz squeal voice instead: its rough contact AM)
SU_SCR_TRIM = -9.0           # dB: the screech's own partials (4096-point tracks, 3.3-4.5 kHz) from the catch on:
                             # its noise band and sub-lines carry the rest (at 0 dB the screech reads ~2x too narrow)
SU_SCR_TRIM_LATE = -5.0      # dB: those starting from 2.5 s (the last glide 4.05 -> 4.23 kHz, the clip's most
                             # prominent: ~14 dB over the bed at 2.5-2.95 s)
SU_SCR_TRIM_LEAD = -6.0      # dB: its partials in the lead-in (tracks ending by 2.2 s): the screech's own core
                             # carries the line there too (at 0 dB the pair read ~4 dB too tonal)
# THE SCREECH'S OCTAVE: the clip's screech carries its 2nd harmonic from the catch on (a broad, wobbling line
# 7.5 -> 8.5 kHz, the brightest metal in it). Ours: the screech's own strands (its core's three sub-lines and
# its tracked partials) each with its phase doubled, so the octave rides every wobble of its fundamental, at the
# clip's measured prominence (read back through the chain and the mastering, and corrected, SU_OCT_ITER times):
# the power within +-60 Hz of twice the screech's peak over the 6.8-9.2 kHz median (2048-point frames,
# averaged over 100 ms), ignite time
SU_OCT_T = [1.96, 2.05, 2.15, 2.25, 2.35, 2.45, 2.55, 2.65, 2.75, 2.85, 2.95]
SU_OCT_P = [0.0, 6.9, 8.5, 9.1, 5.7, 4.7, 5.7, 10.7, 11.5, 8.8, 12.7]
SU_OCT_FIX = 0.0             # dB: its calibration (what the mastered file reads against the aim)


def su_psd(x, f0, t):
    """x's PSD (power per Hz) round f0 (20-120 Hz either side) along t, from 85 ms frames every 20 ms."""
    nfft = 4096
    w = np.hanning(nfft)
    fr = np.fft.rfftfreq(nfft, 1 / SR)
    m = (np.abs(fr - f0) < 120) & (np.abs(fr - f0) > 20)
    tc, val = [], []
    for a in range(0, len(x) - nfft, n_(0.02)):
        val.append(np.mean(np.abs(np.fft.rfft(x[a:a + nfft] * w))[m] ** 2) / (SR * np.sum(w ** 2)) * 2)
        tc.append((a + nfft / 2) / SR)
    val = np.convolve(np.pad(val, 3, mode="edge"), np.ones(5) / 5, "same")[3:-3]
    return np.interp(t, tc, val)


def su_lines(rng, t, bedx):
    """The iron's lines (SU_LINES): a sine per line on its frequency track (+ a few Hz of drift), its level
    from the measured prominence over OUR mix (A^2 = 2 S ENBW (10^(p/10) - 1)), a slow waver (+-1.5 dB at
    1-12 Hz), its own fast wander (the squeal's harmonics wander with their tracks)."""
    from scipy.ndimage import uniform_filter1d
    N = len(t)
    y = np.zeros(N)
    psd = {}
    ys2 = np.zeros(N)
    for f0, t0, fs, ps, nfft, jit in SU_LINES + SU_LINES_X:
        if any(abs(f0 - e) < 1.0 for e in SU_SKIP):
            continue
        tt = t0 + SU_DT * np.arange(len(fs))
        on = (t >= tt[0] - 0.04) & (t <= tt[-1] + 0.04)
        if tt[0] <= SU_T0 + 0.03:
            on |= t < tt[0]                     # sounding from the clip's start: from the valve's opening
        if tt[-1] >= SU_LAST - 0.35:
            on |= t > tt[-1]                    # sounding to the clip's end: on into the whoomph
        f = np.interp(t, tt, fs) + 2.5 * np.clip(lfo(IGNITE_LEN, 0.5, 6.0, rng), -2.5, 2.5)
        if jit > 2.5:                           # its own fast wander (the tracks' 40 ms frames miss it)
            f = f + (jit - 2.5) * np.clip(lfo(IGNITE_LEN, 3.0, 16.0, rng), -2.5, 2.5)
        p = np.interp(t, tt, ps) + SU_PROM_FIX + SU_X_FIX.get(f0, 0.0)
        scr = 3300 < f0 < 4500
        if nfft == 4096 and scr:                # the screech's own partials
            p = p + (SU_SCR_TRIM_LEAD if tt[-1] <= 2.2 else SU_SCR_TRIM_LATE if tt[0] >= 2.5 else SU_SCR_TRIM)
        k = int(round(f0 / 20))
        if k not in psd:
            psd[k] = su_psd(bedx, f0, t)
        A = np.sqrt(2 * psd[k] * 1.5 * 32000 / nfft * np.maximum(10 ** (p / 10) - 1, 0))
        A = A * fx.undb(1.5 * np.clip(lfo(IGNITE_LEN, 1.0, 12.0, rng), -2.5, 2.5))
        e = uniform_filter1d(on.astype(float), n_(0.06))                  # 60 ms fades at its ends
        ph = 2 * np.pi * np.cumsum(f) / SR + rng.uniform(0, 2 * np.pi)
        y += A * e * np.sin(ph)
        if scr:                                 # (its octave, phase doubled, for su_octave)
            ys2 += A * e * np.sin(2 * ph)
    return y, ys2


def su_oct_read(y, t):
    """y's octave prominence as SU_OCT_P was measured: per 10 ms frame (64 ms Hann), the power within +-60 Hz
    of twice the 3.55-4.45 kHz peak over the 6.8-9.2 kHz median (dB), averaged over 100 ms round SU_OCT_T."""
    from scipy.signal import stft
    nper, hop = n_(0.064), n_(0.01)
    f, tt, Y = stft(y, SR, nperseg=nper, noverlap=nper - hop)
    Y = np.abs(Y) ** 2
    s = (f >= 3550) & (f < 4450)
    pk = f[s][np.argmax(Y[s], 0)]
    med = np.median(Y[(f >= 6800) & (f < 9200)], 0)
    h = np.array([10 * np.log10(Y[(f >= 2 * pk[j] - 60) & (f < 2 * pk[j] + 60), j].mean() / (med[j] + 1e-30) + 1e-12)
                  for j in range(len(tt))])
    return np.array([h[(tt >= c - 0.05) & (tt < c + 0.05)].mean() for c in SU_OCT_T])


def su_octave(src, mix, t, fix=0.0):
    """The screech's octave (SU_OCT_*): src is the screech's strands with their phases doubled (its core's three
    wobbling sub-lines and its tracked partials, each at its fundamental's level: the octave follows every
    wobble), kept to 6-10 kHz, its level set per 10 ms frame so that its power within +-60 Hz of its peak stands at the aim's
    prominence over mix's 6.8-9.2 kHz median (the bed's mean in that window taken as 1.44 x the median)."""
    from scipy.signal import stft
    o = fx.bandpass(src, SR, 6000, 10000, 4)
    nper, hop = n_(2048 / 32000), n_(320 / 32000)
    f, tt, O = stft(o, SR, nperseg=nper, noverlap=nper - hop)
    _, _, Y = stft(mix, SR, nperseg=nper, noverlap=nper - hop)
    O, Y = np.abs(O) ** 2, np.abs(Y) ** 2
    band = (f >= 6800) & (f < 9200)
    S = np.median(Y[band], 0)
    fb = f[band]
    k = np.argmax(O[band], 0)
    Po = np.array([O[(f >= fb[k[j]] - 60) & (f < fb[k[j]] + 60), j].mean() for j in range(len(tt))])
    p = np.interp(tt, SU_OCT_T, np.asarray(SU_OCT_P) + fix) + SU_OCT_FIX
    p = np.where(tt < SU_OCT_T[0], 0.0, p)
    g = np.sqrt(np.maximum(10 ** (p / 10) - 1.44, 0.0) * S / (Po + 1e-30))
    g = np.convolve(np.pad(g, 2, mode="edge"), np.ones(5) / 5, "valid")      # 50 ms
    return o * np.interp(t, tt, g)



def pr_build(rng, N, t):
    """The designed build (before the whoomph), and its stems."""
    gr = pr_grinder(np.random.default_rng(PR_SEED + 1), N, t)
    sp = pr_spray(np.random.default_rng(PR_SEED + 2), N, t)
    scr = pr_screech(np.random.default_rng(PR_SEED + 3), N, t)
    gw = pr_growl(np.random.default_rng(PR_SEED + 4), N, t)
    sb = pr_sub(np.random.default_rng(PR_SEED + 5), N, t)
    on = np.clip((t - 0.07) / 0.06, 0, 1) ** 2                         # the grinder bites at 0.07-0.13 s
    bed = (gr * PR_TUNE["grinder"] + gw * PR_TUNE["growl"] + sb * PR_TUNE["sub"]) * on
    sq = pr_squeals(np.random.default_rng(PR_SEED + 6), N, t, bed + PR_TUNE["screech"] * scr)
    y = bed + PR_TUNE["spray"] * sp + PR_TUNE["screech"] * scr + sq * on
    # the iron's tracked lines (su_lines), each at its measured prominence over the rest of the mix
    ln, ln_scr = su_lines(np.random.default_rng(PR_SEED + 11), t, y)
    y = y + ln * on
    # the screech's octave (su_octave), from everything sounding in its band; its level read back through
    # the rest of the chain and corrected (the saturation and the density stage move the bed under it)
    src = PR_TUNE["screech"] * _PR_OCT["screech"] + ln_scr * on
    aim = np.asarray(SU_OCT_P, float)
    fix = np.zeros(len(aim))
    for it in range(SU_OCT_ITER + 1):
        z = pr_finish(y + su_octave(src, y, t, fix), t)
        if it < SU_OCT_ITER:                # (read as the mastered file will read)
            fix = fix + np.clip(aim - su_oct_read(_as_mastered(z), t), -6.0, 6.0) * (aim > 0)
    return z, dict(grinder=gr, spray=sp, screech=scr, growl=gw, sub=sb, squeals=sq)


def _as_mastered(y):
    """y through ps2.py's chain (the ignite's store), back at SR and the same length."""
    from scipy.signal import resample_poly
    z, sr = ps2.master_array(y / (np.abs(y).max() + 1e-12) * 0.5, SR, rel="flamer/flamer_ignite.ogg")
    return fit(resample_poly(z, SR // 1000, sr // 1000), len(y))


def pr_finish(y, t):
    """The build's chain: saturated, matched to PR_ENV, squeezed to the clip's density, matched again, its
    low end set to PR_LOW_LTAS, under the clip's ceiling."""
    y = fx.saturate(y / (4.0 * np.std(y)), PR_TUNE["drive"], "asym", mix=0.5, keep_peak=False)   # aggression
    y = pr_match(y)
    y = dense(y, PR_CREST_K)                                            # the clip's density (~10 dB crest)
    y = pr_match(y, passes=1)
    y = pr_lowfix(y, t)
    y = pr_ceiling(y, t, PR_CEIL)                                       # the clip's own ceiling: nothing past ~3.3 sigma
    return y * np.clip((t - 0.055) / 0.03, 0, 1)                         # (no pre-bite hiss from the EQ)


def _lt_bands(y, a, b, cf):
    from scipy.signal import welch
    f, P = welch(y[n_(a):n_(b)], SR, nperseg=n_(0.256))
    return np.array([P[(f >= c * 2 ** (-1 / 6)) & (f < c * 2 ** (1 / 6))].sum() for c in cf])


def pr_lowfix(y, t, passes=4):
    """The low end's long-term balance (PR_LOW_LTAS: 1/3-octave bands 25-200 Hz re the 125 Hz-4 kHz bands, read
    with 256 ms frames, before and after the catch). PR_ENV's 100 ms frames resolve the low bands too coarsely
    (10 Hz bins: the chamber's 86 Hz resonance leaks into the 100 Hz band there), so the match leaves them off
    by up to 4 dB; this pulls them in: a static gain per band before the catch and another after it (crossfaded
    over 1.95-2.10 s), smooth in log-frequency, nothing above 250 Hz."""
    from scipy.signal import stft, istft
    cf = np.asarray(PR_LOW_CF, float)
    cr = 1000.0 * 2.0 ** (np.arange(-9, 7) / 3.0)
    # (read as the mastered file will: the store's droop on the 125 Hz-4 kHz reference)
    ch = lambda c: 10 ** (np.interp(np.log2(c), np.log2(PR_CF), _pr_chain()) / 10)
    nper = n_(0.256)
    for _ in range(passes):
        G = []
        for (a, b), tg in zip(PR_LOW_WIN, (PR_LOW_LTAS["pre"], PR_LOW_LTAS["post"])):
            ours = 10 * np.log10(_lt_bands(y, a, b, cf) * ch(cf) / (_lt_bands(y, a, b, cr) * ch(cr)).sum() + 1e-30)
            G.append(np.clip(np.asarray(tg) - ours, -6.0, 6.0))
        f, tt, Z = stft(y, SR, nperseg=nper, noverlap=nper * 7 // 8, boundary="even")
        # a gain per band (flat across it; under 25 Hz the 25 Hz band's), nothing above 224 Hz
        bi = np.clip(np.round(3 * np.log2(np.maximum(f, 1.0) / 1000.0)) - np.round(3 * np.log2(cf[0] / 1000.0)), 0, 99).astype(int)
        gs = [np.convolve(np.where(f < cf[-1] * 2 ** (1 / 6), np.r_[g, np.zeros(100)][bi], 0.0), np.ones(3) / 3, "same") for g in G]
        u = np.clip((tt - 1.95) / 0.15, 0, 1)[None, :]
        Z = Z * 10 ** (((1 - u) * gs[0][:, None] + u * gs[1][:, None]) / 20)
        _, y2 = istft(Z, SR, nperseg=nper, noverlap=nper * 7 // 8, boundary=True)
        y = fit(y2, len(y))
    return y


def ignite_producer(cr, rng):
    """The start-up's stems, each IGNITE_LEN s: the clack, the designed build (gone at 3.000) and the
    whoomph. render_ignite() sets their balance and level."""
    out = "audio/flamer/flamer_ignite.ogg"
    N = n_(IGNITE_LEN)
    T = IGNITE_AT
    t = np.arange(N) / SR
    lever = src(cr, out, "tight_door_lock_gs", "the ignition lever's clack", 0.3305, 0.12, 0.62, hp=150, lp=8000)
    lever = damp(lever, 0.08)
    iron = knock(rng, [310, 690, 1240, 2070, 3300], [0.11, 0.09, 0.07, 0.05, 0.04], [1, .8, .6, .45, .3], exc_ms=0.7)
    valve = src(cr, out, "metal_pole_hit_gs", "the gas valve's iron body", 0.302, 0.18, 0.7, hp=120)
    valve = damp(valve, 0.09)
    tsss = fx.bandpass(rng.standard_normal(n_(0.3)), SR, 2500, 7500, 2)
    tsss = norm(tsss) * shape([(0, 0), (0.01, 1), (0.06, 0.55), (0.3, 0.0)], 0.3)
    clack = fx.mix([(lever, 0.0005, 0), (iron, 0.0005, -3), (valve, 0.0005, -5), (tsss, 0.01, -15)], SR, 0.35)
    wh = whoomph(cr, out, rng, size=1.0, t20=0.13, dur=IGNITE_LEN - T, crest=6.0)
    wh = wh * shape([(0, 1), (IGNITE_LEN - T - 0.12, 1), (IGNITE_LEN - T, 0.0)], IGNITE_LEN - T, "cos")
    y, _ = pr_build(rng, N, t)
    duck = np.ones(N)
    d0, d1 = n_(T - 0.016), n_(T)
    duck[d0:d1] = np.cos(np.linspace(0, np.pi / 2, d1 - d0)) ** 2 * 0.97 + 0.03
    duck[d1:] = 0.03 * np.exp(-(t[d1:] - T) / 0.05)
    return dict(clack=fit(clack, N) * 0.55, build=np.zeros(N), screech=y * duck, whoomph=at(wh, T, N))


def dragon_sub(n, breath):
    """The dragon's weight: ONE fundamental at DSUB_F0 with its harmonics locked to it in sine phase
    (DSUB_H), surging DSUB_SURGE_ST semitones and DSUB_BREATH_DB with the breath (an integer number of
    cycles: circular). Returns (sub: harmonics 1-2, voice: harmonics 3-5, f0 track), unit std each."""
    b = np.clip(breath, -2, 2)
    f0 = DSUB_F0 * 2.0 ** (DSUB_SURGE_ST * b / 12.0)
    cyc = np.sum(f0) / SR
    f0 = f0 * np.round(cyc) / cyc
    ph = 2 * np.pi * np.cumsum(f0) / SR
    lev = fx.undb(DSUB_BREATH_DB * b)
    s = sum(fx.undb(d) * np.sin(k * ph) for k, d in enumerate(DSUB_H[:2], 1)) * lev
    h = sum(fx.undb(d) * np.sin(k * ph) for k, d in enumerate(DSUB_H[2:], 3)) * lev
    return s / np.std(s), h / np.std(h), f0


def bark_env(n, breath, rng):
    """The bark: an event where each breath surge starts (the breath rising through its mean, circular), a
    fast attack and a short decay, bigger before a bigger surge; and the cough's envelope (shorter). Both
    peak <= 1."""
    t = np.arange(n) / SR
    up = np.where((breath < 0) & (np.roll(breath, -1) >= 0))[0]
    e, c = np.zeros(n), np.zeros(n)
    att, dec, cdec = BARK
    for i in up:
        nxt = np.roll(breath, -int(i))[:n_(0.8)]                # how big this surge gets
        a = float(np.clip(0.55 + 0.3 * nxt.max(), 0.55, 1.0)) * rng.uniform(0.85, 1.0)
        dt = (t - t[i]) % (n / SR)
        e += a * (1 - np.exp(-dt / att)) * np.exp(-dt / dec)
        c += a * (1 - np.exp(-dt / (0.5 * att))) * np.exp(-dt / cdec)
    return np.minimum(e, 1.0), np.minimum(c, 1.0), up


def snarl_pulses(n, rng, f0, bark=None):
    """The snarl's glottal excitation, circular over n samples: flow-derivative pulses (an opening, a sharp
    closure), each period drawn on its own around SNARL_RATE x f0 (SNARL_JIT), some missed, some split,
    each its own strength and closure. Circular, zero mean."""
    rate = SNARL_RATE * f0
    T, t = [], 0.0
    while t < n:
        c = 1.0 if bark is None else 1.0 + SNARL_BARK_CHAOS * bark[int(t) % n]
        p = SR / rate[int(t) % n] * np.exp(np.clip(SNARL_JIT * c * rng.standard_normal(), -0.4 * c, 0.4 * c))
        T.append(p)
        t += p
    T = np.array(T)
    k = int(np.argmin(np.abs(np.cumsum(T) - n)))
    T = T[:k + 1] * n / np.sum(T[:k + 1])                     # the periods close the loop exactly
    t0 = rng.uniform(0, T[0])
    times = (t0 + np.r_[0.0, np.cumsum(T[:-1])]) % n
    e = np.zeros(n)
    for tk, Tk in zip(times, T):
        u = rng.uniform()
        if u < SNARL_SKIP:
            continue
        sub = [(tk, Tk)]
        c = 1.0 if bark is None else 1.0 + SNARL_BARK_CHAOS * bark[int(tk) % n]
        if u > 1 - SNARL_DOUBLET * c:                         # split: two weaker pulses ~40 % apart
            sub = [(tk, 0.45 * Tk), (tk + rng.uniform(0.3, 0.5) * Tk, 0.5 * Tk)]
        for tj, Tj in sub:
            a = np.exp(SNARL_SHIMMER * np.clip(rng.standard_normal(), -2.5, 2.5)) * (0.7 if len(sub) > 1 else 1.0)
            To, Tc = SNARL_OPEN * Tj, rng.uniform(*SNARL_CLOSE) * Tj
            i0 = int(np.floor(tj))
            m = np.arange(i0, i0 + int(np.ceil(To + Tc)) + 2)
            tau = m - tj
            d = np.zeros(len(m))
            o = (tau >= 0) & (tau < To)
            d[o] = np.pi / (2 * To) * np.sin(np.pi * tau[o] / To)
            c = (tau >= To) & (tau < To + Tc)
            d[c] = -np.pi / (2 * Tc) * np.sin(np.pi / 2 * (tau[c] - To) / Tc)
            np.add.at(e, m % n, a * d * Tj / SR * 1000.0)
    return e - e.mean()


def _env_ms(x, ms):
    """|x| smoothed over ms (circular, a Hann kernel)."""
    k = max(3, int(ms * 1e-3 * SR) | 1)
    w = np.hanning(k + 2)[1:-1]
    K = np.zeros(len(x))
    K[:k] = w / w.sum()
    K = np.roll(K, -(k // 2))
    return np.fft.irfft(np.fft.rfft(np.abs(x)) * np.fft.rfft(K), len(x))


def snarl(n, rng, breath, f0, bark=None, cough=None, rng_b=None):
    """The dragon's SNARL: the ferocity above the sub. Irregular glottal pulses at ~2 x the sub's f0 (rough:
    each period its own, missed and split pulses) and the breath noise they chop (a burst at each closure),
    through jaws whose formants open and close with the breath (F1 270 -> 590 Hz, F2 780 -> 1400 Hz, a chest
    at 140 Hz), its peaks driven into a near-symmetric tanh (grittier as the jaws open; the pulses stay
    apart), kept to SNARL_BAND; on each BARK (bark, cough: bark_env's) it swells, opens, tears and coughs.
    Circular, unit std."""
    f = _grid(n)
    lf = np.log2(np.maximum(f, 1.0))
    b = np.clip(breath, -2, 2)
    bk = np.zeros(n) if bark is None else bark
    e = snarl_pulses(n, rng, f0, bark)
    e = e / np.std(e)
    env = np.fft.irfft(np.fft.rfft(np.abs(e)) * (f < 300.0), n)
    env = np.maximum(env, 0) / (np.max(env) + 1e-12)
    nz = cyc_noise(n, rng, ((f > 200) & (f < 4500)) * 1.0) * (SNARL_CHOP[0] + env ** SNARL_CHOP[1])
    nz = nz / np.std(nz)
    src = (1 - SNARL_NOISE) * e + SNARL_NOISE * nz
    if cough is not None and SNARL_COUGH > 0:                 # the cough: unvoiced, through the same jaws
        cg = cyc_noise(n, rng_b, ((f > 200) & (f < 4500)) * 1.0)
        src = src + SNARL_COUGH * cough * cg / (np.std(cg) + 1e-12)
    E = np.fft.rfft(src)
    # the jaws: F1/F2 positions crossfaded by the breath (and a little motion of their own)
    pos = 1.5 + SNARL_POS[0] * b + SNARL_POS[1] * np.clip(cyc_lfo(n, 0.6, 3.0, rng), -2, 2)
    pos = np.clip(pos + SNARL_BARK_POS * bk, 0.0, len(SNARL_F1) - 1.0)
    w = [np.exp(-0.5 * ((pos - i) / 0.6) ** 2) for i in range(len(SNARL_F1))]
    ws = sum(w) + 1e-9
    y = np.zeros(n)
    for f1, f2, v in zip(SNARL_F1, SNARL_F2, w):
        g = np.exp(-0.5 * ((lf - np.log2(f1)) / SNARL_F1_W) ** 2) + \
            fx.undb(SNARL_F2_DB) * np.exp(-0.5 * ((lf - np.log2(f2)) / SNARL_F2_W) ** 2)
        y += np.fft.irfft(E * g, n) * v / ws
    for fc, bw, db in (SNARL_F3, SNARL_CHEST):
        y += fx.undb(db) * np.fft.irfft(E * np.exp(-0.5 * ((lf - np.log2(fc)) / bw) ** 2), n)
    g_in = fx.undb(0.5 * SNARL_BREATH_DB * b + SNARL_BARK_DRIVE * bk)
    y = y / np.percentile(np.abs(y), 99.5) * g_in
    e0 = _env_ms(y, 2.0)
    y = cyc_tanh(y + SNARL_BIAS, SNARL_DRIVE)
    y = y * (e0 / (_env_ms(y, 2.0) + 1e-9)) ** SNARL_KEEP_ENV      # the grit kept, its pulses' contrast restored
    y = y / g_in
    # the breath: the jaws' band (over SNARL_BREATH_SPLIT) swells SNARL_BREATH_DB per std, the chest under it
    # SNARL_BREATH_LOW of that (no slow pumping of the low end)
    keep = band_masks(f, [SNARL_BAND[0]], 0.25)[1] * band_masks(f, [SNARL_BAND[1]], 0.8)[0]
    lo_m, hi_m = band_masks(f, [SNARL_BREATH_SPLIT], 0.6)
    Y = np.fft.rfft(y) * keep
    lev = SNARL_BREATH_DB * b + SNARL_BARK_DB * bk
    y = np.fft.irfft(Y * lo_m ** 2, n) * fx.undb(SNARL_BREATH_LOW * lev) + np.fft.irfft(Y * hi_m ** 2, n) * fx.undb(lev)
    return y / (np.std(y) + 1e-12)


def loop(cr, rng):
    """The 4.00 s firing roar, circular (peak -1 dBFS)."""
    n = n_(LOOP_LEN)
    f = _grid(n)
    tgt = target_ltas()
    lf = np.log2(CENTRES)
    # the bed: Gaussian turbulence with the target spectrum above the sub (the sub's own share comes
    # from sub_rumble; below 80 Hz the bed is SUB_BED_CUT under it)
    bed_db = tgt - SUB_BED_CUT * np.clip((np.log2(80.0) - lf) / (np.log2(80.0) - np.log2(50.0)), 0, 1)
    bed = cyc_noise(n, rng, _curve(f, CENTRES, bed_db))
    # roil, band-wise: split the bed, scale each band by exp(modulation)
    common = cyc_lfo(n, SLOW[0], SLOW[1], rng, tilt=SLOW_TILT)
    common = np.tanh(common / SLOW_SOFT) * SLOW_SOFT
    common = (common - common.mean()) / (np.std(common) + 1e-12)
    masks = band_masks(f, [80, 250, 700, 2000, 5000])
    B = np.fft.rfft(bed)
    bed_m = np.zeros(n)
    for lo, m in zip([0, 80, 250, 700, 2000, 5000], masks):
        b = np.fft.irfft(B * m, n)
        mod = np.zeros(n)
        for rlo, rhi, ac, ao, af, (flo, fhi) in ROIL:
            if rlo == lo:
                mod = ac * common + ao * cyc_lfo(n, *SLOW, rng, tilt=SLOW_TILT) + af * cyc_lfo(n, flo, fhi, rng)
        if GRAIN.get(lo, 0.0) > 0:
            mod = mod + GRAIN[lo] * cyc_grain(n, rng)
        bed_m += b * np.exp(mod - 0.5 * np.var(mod))              # unit mean power gain
    # the sub: its share of the target below 90 Hz
    sub = sub_rumble(n, rng, common)
    P_bed, P_tgt = band_power(bed_m), 10 ** (tgt / 10)
    sel, hi = CENTRES < 90, (CENTRES >= 90) & (CENTRES < 11000)
    want = P_tgt[sel].sum() / P_tgt[hi].sum() * P_bed[hi].sum()
    sub = sub * np.sqrt(max(want - P_bed[sel].sum(), 0.0) / (band_power(sub)[sel].sum() + 1e-20))
    crk = pops(n, rng) * POP_GAIN * np.std(bed_m)
    # PS2 density: a cyclic tanh on the roar's loud surges (the sub added after it: through the roar's
    # tanh its partials would intermodulate down to ~11-22 Hz; its harmonics come from its own tanh,
    # band-passed 80-240 Hz), then a 22 Hz high-pass and the EQ trim
    y = bed_m + crk
    k = np.std(y) * 3.2
    # the sub's roar on a small speaker: its own saturation products (asymmetric, circular), 80-240 Hz only
    sh = cyc_tanh(sub / np.std(sub) * 0.7 + 0.35, 9.0)
    sh = np.fft.irfft(np.fft.rfft(sh) * band_masks(f, [80, 240], 0.5)[1], n)
    hb = (CENTRES >= 80) & (CENTRES < 250)
    sh = sh * np.sqrt(SUB_HARM * band_power(bed_m)[hb].sum() / (band_power(sh)[hb].sum() + 1e-20))
    # (the breath: drawn as before, the same numbers; it now moves the snarl's jaws, not the sub's level)
    breath = cyc_lfo(n, BREATH[0], BREATH[1], rng)
    breath = np.tanh(breath / 1.6) * 1.6
    breath = (breath - breath.mean()) / (np.std(breath) + 1e-12)
    roar_t = cyc_tanh(y / k, LOOP_DRIVE) * k
    hp = 1.0 / np.sqrt(1 + (22.0 / np.maximum(f, 1e-3)) ** 8)
    hp[0] = 0
    trim = 10 ** (np.interp(np.log2(np.maximum(f, 1.0)), np.log2(CENTRES), EQ_TRIM) / 20.0)
    # (the plain roar, as before the dragon, with the reference's wandering partials: its spectrum is what
    # DRAGON_LIFT lifts. They are measured here, never played)
    P0 = band_power(np.fft.irfft(np.fft.rfft(roar_t + sub + sh) * trim * hp, n))
    # the dragon's weight: one steady sub at the partials' power (DRAGON_SUB_DB up), its harmonics steady
    ds, dh, f0 = dragon_sub(n, breath)
    s90 = CENTRES < 90
    ds = ds * np.sqrt(fx.undb(2 * DRAGON_SUB_DB) * band_power(sub)[s90].sum() / (band_power(ds)[s90].sum() + 1e-20))
    # the roar (the jet, its own roil and crackle), its random noise under 60 Hz cut away from the sub
    lowcut = 1.0 - (1.0 - fx.undb(-DSUB_LOW_CUT)) * band_masks(f, [60.0], 0.4)[0]
    yr = np.fft.irfft(np.fft.rfft(roar_t) * trim * lowcut, n)
    # the snarl (its own seed: the roar's numbers stay the roar's), at SNARL_DB re the roar in SNARL_REF
    rb = np.random.default_rng(BARK_SEED)
    bark, cough, _ = bark_env(n, breath, rb)
    sn = snarl(n, np.random.default_rng(SNARL_SEED), breath, f0, bark, cough, rb)
    lb = (CENTRES >= SNARL_REF[0]) & (CENTRES < SNARL_REF[1])
    sn = sn * np.sqrt(fx.undb(SNARL_DB) * band_power(yr)[lb].sum() / (band_power(sn)[lb].sum() + 1e-20))
    hb = (CENTRES >= 80) & (CENTRES < 250)
    dh = dh * np.sqrt(fx.undb(DSUB_HARM_DB) * band_power(sn)[hb].sum() / (band_power(dh)[hb].sum() + 1e-20))
    # held barely: the roar's low end (under DRAGON_SPLIT) into one more asymmetric cyclic tanh (the jet
    # above it keeps its own grain). The sub and the snarl stay out of it: through it the snarl's pulses
    # would pump the sub and their products beat under 60 Hz
    lo_m, hi_m = band_masks(f, [DRAGON_SPLIT], 0.5)
    Y = np.fft.rfft(yr)
    low = np.fft.irfft(Y * lo_m ** 2, n)
    k = np.std(low) * DRAGON_KNEE
    y = cyc_tanh(low / k + DRAGON_BIAS, DRAGON_DRIVE) * k + np.fft.irfft(Y * hi_m ** 2, n)
    # then ROAR_MID_CUT dB taken off its noise around ROAR_MID_CUT_F (a bell, ROAR_MID_CUT_W octaves std, and
    # under 60 Hz again): the snarl owns the throat's band, the jet keeps its own above it
    lfq = np.log2(np.maximum(f, 1.0))
    mid = fx.undb(-ROAR_MID_CUT * np.exp(-0.5 * ((lfq - np.log2(ROAR_MID_CUT_F)) / ROAR_MID_CUT_W) ** 2))
    y = np.fft.irfft(np.fft.rfft(y) * mid * lowcut, n)
    y = np.fft.irfft(np.fft.rfft(y + sn + dh + ds) * hp, n)
    STEMS.update(roar=y - sn - dh - ds, snarl=sn, voice=dh, sub=ds)
    # its long-term spectrum set to the plain roar's, lifted by DRAGON_LIFT (1/3-octave gains, the jet
    # above 630 Hz where it was), four times: the textures stay, the balance is the lift's. Under 80 Hz one
    # gain for the whole sub (25-63 Hz bands together): its power is the lifted partials', in one steady line
    lift = np.interp(np.log2(CENTRES), np.log2(DRAGON_LIFT_F), DRAGON_LIFT)
    up = CENTRES >= 630
    lo80 = CENTRES < 80
    G = np.ones(len(f))
    for it in range(4):
        P = band_power(y)
        want = P0 * fx.undb(2 * lift)
        g_db = 10 * np.log10((want + 1e-30) / (P + 1e-30))
        g_db[lo80] = 10 * np.log10(want[lo80].sum() / (P[lo80].sum() + 1e-30))
        g_db -= np.mean(g_db[up & (CENTRES < 8000)])
        g_db = np.clip(g_db, -12.0, 12.0)
        g = 10 ** (np.interp(np.log2(np.maximum(f, 1.0)), np.log2(CENTRES), g_db) / 20.0)
        y = np.fft.irfft(np.fft.rfft(y) * g * hp, n)
        G = G * g * hp
        if it < DENSE_PASSES:           # PS2 density between the passes: the peaks held in (no limiter pumping)
            k = np.std(y) * DENSE_KNEE
            y = cyc_tanh(y / k, DENSE_DB) * k
    STEMS["eq"] = G
    # it starts low in its breath, rising: the rig starts it on the whoomph's frame, so the jet blooms out of
    # the whoomph and the game's master limiter (-0.5 dBFS) has ~1 dB less to take off the whoomph. Of the
    # starts (every 10 ms) whose LOOP_BLOOM window is back at the loop's mean (within 1 dB), the one quietest
    # over its first LOOP_TROUGH s (a rotation: the loop stays seamless)
    def win(a, b):
        w = n_(b - a)
        cs = np.concatenate([[0.0], np.cumsum(np.r_[y, y] ** 2)])     # (a running sum: the convolution's numbers, O(n))
        i = np.arange(n) + n_(a)
        return (cs[i + w] - cs[i]) / w
    q, bl = win(0.0, LOOP_TROUGH), win(*LOOP_BLOOM)
    cand = np.arange(0, n, n_(0.01))
    ok = cand[bl[cand] >= np.mean(y ** 2) * fx.undb(-2.0)]
    r0 = int(ok[np.argmin(q[ok])])
    STEMS["roll"] = r0 + (whoomph_phase(y, r0) if LOOP_WHOOMPH_PHASE else 0)
    y = np.roll(y, -STEMS["roll"])
    return y / (np.abs(y).max() + 1e-12) * fx.undb(-1.0)


def whoomph_phase(y, r0):
    """The loop's start, fine (within half a cycle of DSUB_F0 either way of r0): the offset whose first 0.3 s,
    at the loop's level (TARGET) and summed with the whoomph's tail (flamer_ignite from IGNITE_AT, as rendered
    or shipped), peaks lowest; 0 when there is no ignite yet."""
    p = shipped("flamer_ignite")
    if not os.path.exists(p):
        return 0
    x, sr = fx.read(p, mono=True)
    x = np.asarray(x, float).reshape(-1)
    if sr != SR:
        from scipy.signal import resample_poly
        k = int(np.gcd(SR, int(sr)))
        x = resample_poly(x, SR // k, int(sr) // k)
    m = n_(0.3)
    tail = x[n_(IGNITE_AT):n_(IGNITE_AT) + m]
    if len(tail) < m:
        return 0
    g = fx.undb(TARGET["flamer_loop"][1] - fx.integrated(y[:, None], SR))
    half = int(SR / DSUB_F0 / 2)
    return min((float(np.abs(tail + g * np.roll(y, -(r0 + d))[:m]).max()), d) for d in range(-half, half + 1, 8))[1]


# the slap: the fuel gate, a heavy flat iron plate, slapping shut on its seat
PLATE_F11 = 84.0             # Hz: the gate plate's first mode (was 196: a thick, massive iron gate)
PLATE_ASPECT = 1.35
PLATE_STRIKE = (0.37, 0.41)  # where the seat meets it first (fractions of the sides)
PLATE_FMAX = 4000.0
PLATE_TILT = 0.55            # modal gain slope (radiation efficiency rising with f)
PLATE_ROLL = 900.0           # Hz: the modal gains roll off over it (the grain kept dark)
PLATE_T60 = 0.34             # s, f11's decay: the seat clamps it (higher modes ~ f^-0.5, >= 30 ms)
SLAP_MIX = dict(plate=0.0, smack=-7.0, crack=-12.0, thump=-1.0, ring=-6.0, grain=-13.0, jet=-6.0, boom=-3.0)  # dB energy, first 0.4 s
SLAP_DRIVE = 7.0             # dB: the body's asymmetric saturation (the iron's mass overdriving it)
SMACK_TAU = 0.008
SMACK_BAND = (250.0, 2600.0)
THUMP_F = (92.0, 42.0, 0.022, 0.085)    # the gate's mass: Hz start -> end, glide tau, decay tau
SHELL_F = (84.0, 66.0, 0.02, 0.05)      # the tank shell under it
SBOOM_F = (48.0, 29.0, 0.06, 0.09)      # the cut jet's pressure slamming back (sub boom)
JET_TAU = 0.07
BODY_CREST = 4.5             # dB: the slap's body driven to this crest100
TRANS_OVER = 2.0             # dB: the crack and smack's peak over the body's
BOUNCES = [(0.0, 0.0), (0.021, -10.0), (0.034, -21.0)]      # (s, dB): "ka-THAK"
# the manifold's ring: the Metal pole hit recording's four strongest modes, scaled down (a fatter pipe)
POLE_MODES = [(525.0, -8.8), (765.0, 0.0), (1276.0, -16.3), (2043.0, -12.5)]
RING_SCALE = 0.19            # (was 0.42: 100/145/242/388 Hz now, an octave and more down)
RING_T60 = [0.60, 0.50, 0.40, 0.32]
GRAIN_RATIO = 0.30           # the Metal pole hit's pitch (was 0.5)
GRAIN_LP = 2400.0
# the vent's thunk (the relief valve's poppet), an octave and more under the old 150/340/620/1150 Hz
VENT_MODES = [(66.0, 0.28, 1.0), (148.0, 0.24, 1.0), (262.0, 0.18, 0.7), (470.0, 0.11, 0.35)]   # (Hz, t60 s, gain)
VENT_THUMP = (88.0, 40.0, 0.02, 0.07)    # Hz start -> end, glide tau, decay tau
VENT_THUMP_W = 0.35         # the body thump re the modes
VENT_WHUMP = (46.0, 27.0, 0.05, 0.11)
VENT_IRON_RATIO = 0.42       # the Metal pole hit's pitch (was 0.9)
# the rumble: the loop's low band, timed to the meter
RUMBLE_CHEST = 5.0           # dB more chest at 160 Hz than the loop (what a TV can play of a rumble)
RUMBLE_SUB_DB = -1.0         # the 38/49/60 Hz partials (felt; was -9, then -3 before the dragon loop)
RUMBLE_HARM_DB = -4.0        # their own saturation products (75-240 Hz) re the partials (was -6)
LP_HOT, LP_END = 800.0, 380.0
GASP_HZ = (5.5, 2.2)         # the flame's gasping, full -> empty
GASP_DEPTH = (0.30, 0.60)
GULPS = [(0.32, -4.0), (0.71, -6.0), (1.18, -7.0), (1.62, -10.0)]     # (s, dB): fuel vapour catching
DRAIN_POW = 0.45             # amplitude ~ meter ** DRAIN_POW: still heard at the end of the bar
END_FADE = 0.06              # s: the close into exactly 0 at ZERO_AT (the bar's zero)
BULGE_DB = 3.0               # the roar collapsing into the rumble (0-0.25 s)
GULP_GAIN = 14.0


def meter(t):
    """The HUD's charge meter t s after a release from firing (HOT holds it full, VENTING drains it)."""
    return np.clip(1.0 - (np.asarray(t, float) - HOT_T) / VENT_T, 0.0, 1.0)


def plate_modes():
    """(freq, gain, t60) of the gate plate: simply supported 1 x PLATE_ASPECT, struck at PLATE_STRIKE."""
    a, b = 1.0, PLATE_ASPECT
    x0, y0 = PLATE_STRIKE
    base = 1 / a ** 2 + 1 / b ** 2
    out = []
    for m in range(1, 12):
        for k in range(1, 12):
            f = PLATE_F11 * (m * m / a ** 2 + k * k / b ** 2) / base
            if f > PLATE_FMAX:
                continue
            g = abs(np.sin(m * np.pi * x0) * np.sin(k * np.pi * y0)) * (f / PLATE_F11) ** PLATE_TILT / (1 + (f / PLATE_ROLL) ** 2)
            out.append((f, g, float(np.clip(PLATE_T60 * (f / PLATE_F11) ** -0.5, 0.03, PLATE_T60))))
    return sorted(out)


def stop(cr, rng):
    """THE SLAP (peak -1 dBFS): the contact crack and smack riding over a dense body (plate, thump, ring,
    the real metal grain, the cut jet)."""
    out = "audio/flamer/flamer_stop.ogg"
    N = n_(STOP_LEN)
    t = np.arange(N) / SR
    # the excitation: the contact and the bounces (sub-ms raised-cosine force pulses)
    exc = np.zeros(N)
    pl = max(4, n_(0.00045))
    pulse = np.sin(np.pi * np.arange(pl) / pl) ** 2
    for tb, gdb in BOUNCES:
        exc[n_(tb):n_(tb) + pl] += pulse * fx.undb(gdb)
    # the gate plate's modes, detuned a little (a casting, not a textbook plate)
    pm = plate_modes()
    fr = np.array([f for f, _, _ in pm]) * (1 + 0.012 * rng.standard_normal(len(pm)))
    gn = np.array([g for _, g, _ in pm]) * fx.undb(rng.uniform(-3, 3, len(pm)))
    plate = fx.modes(exc, SR, fr, np.array([d for _, _, d in pm]), gn, dur=STOP_LEN)
    plate = norm(fx.highpass(plate, SR, 55, 2))
    # the contact crack (the force pulse's own click) and the smack (the air squeezed out)
    crack = norm(fx.lowpass(fx.highpass(exc, SR, 150, 2), SR, 3500, 2))
    sm = np.zeros(N)
    L = n_(0.03)
    u = np.arange(L) / SR
    for tb, gdb in BOUNCES:
        b = fx.bandpass(rng.standard_normal(L), SR, SMACK_BAND[0], SMACK_BAND[1], 2)
        b = fx.peak(fx.peak(b, SR, 520, 5.0, 1.4), SR, 1150, 3.0, 1.2)
        b = norm(b) * (1 - np.exp(-u / 0.0002)) * np.exp(-u / SMACK_TAU)
        i = n_(tb)
        sm[i:i + L] += b[:N - i] * fx.undb(gdb)
    # the gate's mass: a deep body thump falling THUMP_F, and the tank shell's (SHELL_F) under it
    def glide(fa, fb, tg, td, att):
        return (np.sin(2 * np.pi * np.cumsum(fb + (fa - fb) * np.exp(-t / tg)) / SR) * np.exp(-t / td) *
                (1 - np.exp(-t / att)))
    thump = norm(glide(*THUMP_F, 0.0008) + 0.45 * glide(*SHELL_F, 0.0006))
    thump = norm(np.tanh(2.0 * thump + 0.25) - np.tanh(0.25))
    # the boom: the cut jet's pressure slamming back through the manifold (SBOOM_F, saturated)
    bm = glide(*SBOOM_F, 0.002)
    boom = norm(np.tanh(2.5 * norm(bm) + 0.3) - np.tanh(0.3))
    # the manifold's dark ring, struck by the same force train
    ring = fx.modes(fx.lowpass(exc, SR, 3000, 2), SR, [f0 * RING_SCALE for f0, _ in POLE_MODES], RING_T60,
                    [fx.undb(g) for _, g in POLE_MODES], dur=STOP_LEN)
    ring = norm(ring) * (1 + 0.04 * cyc_lfo(N, 3, 8, rng))         # (a slow shimmer: two pipes beating)
    # the real metal grain: the Metal pole hit, pitched x0.5, clamped
    grain = src(cr, out, "metal_pole_hit_gs", "the gate slap's metal grain (clamped)", 0.302, 0.3, GRAIN_RATIO, hp=70,
                lp=GRAIN_LP)
    grain = norm(fit(grain, N) * np.exp(-6.9078 * t / 0.10))
    # the jet collapsing: the cut flame's roar (the reference roar's spectrum, above 220 Hz) under a falling low-pass
    jet = cyc_noise(N, rng, _curve(_grid(N), CENTRES, SRC2_LTAS))
    jet = fx.highpass(jet, SR, 220, 2)
    jet = fx.sweep(jet, SR, np.maximum(7000 * np.exp(-t / 0.03) + 300 * np.exp(-t / 0.4), 120.0), 0.75, "lp")
    jet = norm(jet) * (1 - np.exp(-t / 0.0015)) * np.exp(-t / JET_TAU)
    n4 = n_(0.4)
    lay = {k: v / (np.sqrt(np.sum(v[:n4] ** 2)) + 1e-12) * fx.undb(SLAP_MIX[k]) for k, v in
           dict(plate=plate, crack=crack, smack=sm, thump=thump, ring=ring, grain=grain, jet=jet, boom=boom).items()}
    # PS2 density with the punch kept: the body driven dense (tanh clip + fast limiter to BODY_CREST), the
    # contact crack and smack riding TRANS_OVER dB over it, uncompressed
    body = sum(lay[k] for k in ("plate", "thump", "ring", "grain", "jet", "boom"))
    tran = lay["crack"] + lay["smack"]
    body = fx.saturate(norm(body), SLAP_DRIVE, "asym", bias=0.25, mix=0.8)
    body = fx.limit_to_crest(norm(body), SR, BODY_CREST, ceiling_db=-6.0, mode="both", release_ms=20.0)
    tran = tran / (np.abs(tran).max() + 1e-12) * fx.undb(-6.0 + TRANS_OVER)
    y = fx.softclip(norm(body + tran) * fx.undb(1.0), -0.5)
    y = fx.highpass(y, SR, 24, 2)
    y = y * np.where(t > STOP_LEN - 0.12, 0.5 + 0.5 * np.cos(np.pi * np.clip((t - STOP_LEN + 0.12) / 0.10, 0, 1)), 1.0)
    return norm(y) * fx.undb(-1.0)


def rumble_target():
    """The rumble bed's 1/3-octave levels: the loop's (without its 2.2 kHz ease) with more chest."""
    t = SRC2_LTAS.copy()
    lf = np.log2(CENTRES)
    t -= LOOP_SUB_CUT * np.clip((np.log2(90.0) - lf) / (np.log2(90.0) - np.log2(50.0)), 0, 1)
    t += LOOP_CHEST * np.exp(-0.5 * ((lf - np.log2(140.0)) / 0.55) ** 2)
    t += RUMBLE_CHEST * np.exp(-0.5 * ((lf - np.log2(160.0)) / 0.5) ** 2)
    return t


def rumble_envelope(t):
    """The rumble's amplitude law: a 6 ms rise, +BULGE_DB settling (tau 80 ms), full while HOT (a 1 dB
    sag), then ~ meter(t) ** DRAIN_POW, an END_FADE raised cosine into exactly 0 at ZERO_AT."""
    t = np.asarray(t, float)
    e = (1 - np.exp(-t / 0.006)) * (1 + (fx.undb(BULGE_DB) - 1) * np.exp(-t / 0.08))
    e = e * fx.undb(-1.0 * np.clip(t / HOT_T, 0, 1)) * meter(t) ** DRAIN_POW
    e = e * (0.5 - 0.5 * np.cos(np.pi * np.clip((ZERO_AT - t) / END_FADE, 0, 1)))
    return np.where(t >= ZERO_AT, 0.0, e)


def rumble(cr, rng):
    """THE LOW ROAR after the slap (peak -1 dBFS), dying with the meter, exactly 0 from ZERO_AT."""
    N = n_(RUMBLE_LEN)
    t = np.arange(N) / SR
    c = meter(t)
    n1 = n_(1.0)
    # the bed: the loop's spectrum (more chest) under a low-pass that darkens with the meter
    bed = cyc_noise(N, rng, _curve(_grid(N), CENTRES, rumble_target()))
    bed = fx.highpass(bed, SR, 28, 2)
    fc = LP_END + (LP_HOT - LP_END) * c ** 0.8 + 500 * np.exp(-t / 0.06)     # (0-0.15 s: still bright from the jet)
    bed = fx.lowpass(fx.sweep(bed, SR, fc, 0.9, "lp"), SR, 900, 2)
    bed = bed / (np.std(bed[:n1]) + 1e-12)
    # the sub: the loop's two wandering partials, sagging 15 % in pitch as it dies
    sub = np.zeros(N)
    for f0, dev, a in SUB_PARTIALS:
        inst = (f0 + dev * np.clip(cyc_lfo(N, 0.3, 2.5, rng), -1.6, 1.6)) * (0.85 + 0.15 * c)
        ph = 2 * np.pi * np.cumsum(inst) / SR + rng.uniform(0, 2 * np.pi)
        sub += a * np.sin(ph) * np.exp(SUB_TURB[0] * np.clip(cyc_lfo(N, 0.5, 6.0, rng), -2.5, 2.5) +
                                       SUB_TURB[1] * np.clip(cyc_lfo(N, 6.0, 16.0, rng), -2.5, 2.5))
    sub = sub / (np.std(sub[:n1]) + 1e-12)
    sub = sub + fx.undb(RUMBLE_HARM_DB) * sub_harm(sub, 12.0, 0.4, 75.0, 240.0)     # the sub on a TV
    # the gasping: the dying flame's pulse, slowing and deepening (jittered phase: not a tremolo)
    rate = (GASP_HZ[1] + (GASP_HZ[0] - GASP_HZ[1]) * c) * (1 + 0.18 * np.clip(cyc_lfo(N, 0.5, 3.0, rng), -2, 2))
    gph = 2 * np.pi * np.cumsum(rate) / SR
    depth = GASP_DEPTH[1] + (GASP_DEPTH[0] - GASP_DEPTH[1]) * c
    gasp = np.exp(depth * (0.6 * np.sin(gph) + 0.4 * np.sin(2 * gph + 1.3)))
    gasp = gasp / np.mean(gasp)
    roil = fx.undb(1.5 * np.clip(cyc_lfo(N, 0.75, 4.0, rng), -2, 2))
    # the gulps: fuel vapour catching in the manifold (soft 60-300 Hz whumps)
    gul = np.zeros(N)
    L = n_(0.25)
    u = np.arange(L) / SR
    for tg, gdb in GULPS:
        b = fx.bandpass(rng.standard_normal(L), SR, 55, 320, 2)
        b = fx.peak(b, SR, rng.uniform(110, 160), 5.0, 1.0)
        b = norm(b) * (1 - np.exp(-u / 0.018)) * np.exp(-u / 0.06)
        i = n_(tg)
        gul[i:i + L] += b[:max(0, N - i)] * fx.undb(gdb)
    body = (bed * gasp + fx.undb(RUMBLE_SUB_DB) * sub * (0.6 + 0.4 * gasp)) * roil + GULP_GAIN * gul
    # grit: a gentle tanh on the surges, then a 1.1 kHz low-pass (the clip's harmonics stay low)
    k = np.std(body[:n1]) * 3.0
    body = np.tanh(body / k * fx.undb(3.0)) / fx.undb(3.0) * k
    body = fx.lowpass(body, SR, 1100, 4, zero_phase=True)
    y = fx.highpass(body * rumble_envelope(t), SR, 24, 2) * (t < ZERO_AT)
    return norm(y) * fx.undb(-1.0)


def relight(cr, rng):
    out = "audio/flamer/flamer_relight.ogg"
    D = 0.50
    N = n_(D)
    tk = fit(tick(rng, 2.5, 2500, 9000), n_(0.004)) + 0.4 * fit(tick(rng, 2.0, 700, 2500), n_(0.004))
    wh = whoomph(cr, out, rng, size=0.85, t20=0.11, dur=D - RELIGHT_AT, crest=6.0)
    wh = wh * shape([(0, 1), (D - RELIGHT_AT - 0.1, 1), (D - RELIGHT_AT, 0)], D - RELIGHT_AT, "cos")
    dd = D - RELIGHT_AT
    tt = np.arange(n_(dd)) / SR
    rr = roar(cr, out, dd, rng, rec_start=70.0, swell_db=1.5)                 # the jet taking over
    rr = norm(rr) * (1 - np.exp(-tt / 0.02)) * np.exp(-tt / 0.12)
    y = at(norm(tk) * fx.undb(-14), 0.002, N) + at(wh, RELIGHT_AT, N) + at(rr, RELIGHT_AT, N) * fx.undb(-9)
    return y


def vent(cr, rng):
    out = "audio/flamer/flamer_vent.ogg"
    D = 0.80
    N = n_(D)
    t = np.arange(N) / SR
    # the relief valve's heavy iron poppet slamming open: its modes (VENT_MODES), a falling body thump
    thunk = knock(rng, [f for f, _, _ in VENT_MODES], [d for _, d, _ in VENT_MODES], [g for _, _, g in VENT_MODES],
                  exc_ms=2.5, lp=2500)
    vb = np.sin(2 * np.pi * np.cumsum(VENT_THUMP[1] + (VENT_THUMP[0] - VENT_THUMP[1]) * np.exp(-t / VENT_THUMP[2])) / SR)
    vb = vb * np.exp(-t / VENT_THUMP[3]) * (1 - np.exp(-t / 0.0008))
    thunk = norm(fx.saturate(norm(fit(thunk, N)) + VENT_THUMP_W * norm(vb), 6.0, "asym", bias=0.25, mix=0.8))
    clk = src(cr, out, "metal_pole_hit_gs", "the relief valve's iron", 0.302, 0.16, VENT_IRON_RATIO, hp=90, lp=2400)
    clk = damp(clk, 0.10)
    steam = src(cr, out, "water_vaporizing_on_hot_stones", "pressure bleeding off (steam hiss)", 0.6, D,
                hp=1500, lp=9000)
    steam = fit(steam, N)
    fc = 5500 * (2200 / 5500) ** (t / D)
    hiss = fx.sweep(rng.standard_normal(N), SR, fc, 1.1, "bp")
    hiss = norm(hiss) + 0.6 * norm(fx.sweep(steam, SR, fc, 0.9, "bp"))
    hiss = norm(hiss) * (1 - np.exp(-t / 0.012)) * np.exp(-t / 0.3) * \
        (1 + 0.25 * np.clip(lfo(D, 8, 30, rng), -2, 2))
    # the pressure dump: the relief valve's low whump (VENT_WHUMP) and the line's bleed rumbling off
    whump = np.sin(2 * np.pi * np.cumsum(VENT_WHUMP[1] + (VENT_WHUMP[0] - VENT_WHUMP[1]) * np.exp(-t / VENT_WHUMP[2])) / SR)
    whump = whump * (1 - np.exp(-t / 0.002)) * np.exp(-t / VENT_WHUMP[3])
    whump = np.tanh(2.0 * norm(whump) + 0.3) - np.tanh(0.3)
    bleed = fx.lowpass(fx.highpass(rng.standard_normal(N), SR, 28, 2), SR, 110, 4)
    bleed = norm(bleed) * (1 - np.exp(-t / 0.02)) * np.exp(-t / 0.15) * np.exp(0.3 * np.clip(lfo(D, 4, 14, rng), -2, 2))
    y = fx.mix([(thunk, 0.0005, 0), (clk, 0.0005, -6), (hiss, 0.006, -12), (norm(whump), 0.0005, -10),
                (norm(bleed), 0.004, -15)], SR, D)[:N]
    return y


def dry(cr, rng):
    out = "audio/flamer/flamer_dry.ogg"
    D = 1.10
    N = n_(D)
    t = np.arange(N) / SR
    y = np.zeros(N)
    for ts, g, t20, sz in [(0.0, 0.0, 0.10, 1.0), (0.21, -6.0, 0.08, 0.85), (0.43, -12.0, 0.06, 0.7)]:
        w = whoomph(cr, out, rng, size=sz, t20=t20, dur=0.26)
        w = w * shape([(0, 1), (0.18, 1), (0.26, 0)], 0.26, "cos")
        y += at(w, ts + 0.0005, N) * fx.undb(g)
    # the gurgle: fuel slugs through the line (short resonant blips 200-600 Hz)
    gur = np.zeros(N)
    tg = 0.55
    while tg < 0.80:
        nn = n_(0.03)
        f = rng.uniform(220, 600)
        b = np.sin(2 * np.pi * np.cumsum(np.linspace(f, f * 1.5, nn)) / SR) * np.exp(-np.arange(nn) / SR / 0.008)
        gur += at(b, tg, N) * rng.uniform(0.4, 1.0)
        tg += rng.uniform(0.018, 0.04)
    gur = fx.bandpass(gur, SR, 150, 2000, 2)
    # the spit: the last fuel crackling out
    spit = fx.bandpass(fx.crackle(0.12, SR, 260, rng, (0.2, 1.2), (-10, 0)), SR, 1000, 7000, 2)
    # a dry hiss
    hs = fx.bandpass(rng.standard_normal(N), SR, 2200, 6500, 2)
    hs = norm(hs) * np.clip((t - 0.55) / 0.08, 0, 1) * np.exp(-np.clip(t - 0.63, 0, None) / 0.13)
    y = norm(y) + at(norm(gur), 0.0, N) * fx.undb(-15) + at(norm(spit), 0.66, N) * fx.undb(-17) + hs * fx.undb(-21)
    return y


# ------------------------------------------------------------------ level, trimming, checks

def mastered(y, name):
    return fx.preview(y, SR, "flamer/" + name)[0]


def shipped(name):
    """The file to read for a sound: an unmastered render (<name>.ogg, 48 kHz) while one waits for ps2.py,
    else the file the game plays: <name>.wav for the one-shots (ps2.py ships them as 16-bit PCM and
    removes the render), flamer_loop.ogg for the loop (ps2.game_ext)."""
    p = os.path.join(OUT, name + ".ogg")
    return p if os.path.exists(p) else os.path.join(OUT, name + ps2.game_ext("flamer/%s.ogg" % name))


def momentary_at(x, sr, tc, w=0.4):
    """Momentary loudness (K-weighted, 400 ms) of the window centred on tc."""
    k = fx._k(x[:, None] if x.ndim == 1 else x.copy(), sr)
    ms = (k ** 2).sum(1)
    a, b = max(0, int((tc - w / 2) * sr)), min(len(ms), int((tc + w / 2) * sr))
    return -0.691 + 10 * np.log10(ms[a:b].sum() / (w * sr) + 1e-20)


def level_of(p, cls):
    return fx.mmax(p[:, None] if p.ndim == 1 else p, fx.OUT_RATE) if cls == "M" else \
        fx.integrated(p[:, None] if p.ndim == 1 else p, fx.OUT_RATE)


def peak_cap(y, ceil=-0.3, margin=0.05):
    """Brief 1.1 step 1 on the file as WRITTEN (the Vorbis round trip overshoots a limited peak)."""
    for _ in range(6):
        over = fx.peak_db(fx.roundtrip(y, SR)) - (ceil - margin)
        if over <= 0:
            break
        y = fx.limit(y, SR, fx.peak_db(y) - over - margin, release_ms=8.0)
    return y


def set_level(y, name, loop=False):
    """Gain (and if needed limit) y so its mastered preview lands on TARGET within 0.25 dB, with the
    render's peak <= -0.3 dBFS. Loops are limited cyclically (fx.cyclic) so the seam holds."""
    cls, aim = TARGET[name]
    y = fx.normalize(y, -1.0)
    for _ in range(8):
        p = mastered(y, name)
        miss = level_of(p, cls) - aim
        if abs(miss) <= 0.25:
            break
        y = fx.gain(y, -miss)
        if fx.peak_db(y) > -0.4:
            if loop:
                y = fx.cyclic(lambda z: fx.limit(z, SR, -0.5, release_ms=40.0), y, SR)
            else:
                y = fx.limit(y, SR, -0.5, release_ms=25.0)
        if not loop:
            y = peak_cap(y)
    return y


def tail_end(y, from_db=-30.0, t60=0.12):
    """A natural end: from the last point the 5 ms envelope is above from_db re the peak, an
    exponential decay instead of a stop (so the mastered last 10 ms are quiet too)."""
    y = np.concatenate([np.asarray(y, float), np.zeros(n_(1.3 * t60))])
    e = 20 * np.log10(fx.rms_env(y, SR, 5.0) / (np.abs(y).max() + 1e-12) + 1e-12)
    i = int(np.where(e > from_db)[0][-1])
    g = np.ones(len(y))
    g[i:] = np.exp(-6.9078 * np.arange(len(y) - i) / (t60 * SR))
    return y * g



# ------------------------------------------------------------------ the ghost layer (flamer_ghosts)
# THE DAMNED AND THE PHANTOMS under the firing roar (the header's flamer_ghosts). The user: "I also want the brazier
# firing sound to have phantom-like and ghostly noises layered under the main sound to make it sound like a true
# warcrime of a weapon." Two designs were judged under the roar: the base is "the damned" (many formant voices of
# the burned, fitted to the roar's spectrum, with a ceiling per band); grafted on from "the phantoms": shrieks that
# fall in pitch and DISSOLVE, garbled WHISPER clusters, two "theremin" HOWLS with a beating twin, and a stereo field
# in which every event drifts. Not taken: its wind-of-souls noise bed (not heard: 2-9 % of frames, and it spends the
# scoop's budget on more noise) and its 4 s lock to the roar (no gain in audibility; it gives the layer a 4 s
# pattern). All of it this file's own formant voice synthesis (the model of screams.py, zombies.py and lich.py): no
# recordings, no reference clips, no library sources. It is rendered from the MASTERED loop (its spectrum is what
# the layer is fitted under), so: render and master the loop, then `flamer.py flamer_ghosts`, then ps2.py again.
# It never feeds flamer_env.json (not in NAMES: the jet, the shudder and the light follow the roar alone).
from scipy.signal import hilbert, istft, lfilter, stft  # noqa: E402

GHOST_NAME = "flamer_ghosts"
GHOST_LEN = 28.00            # s: 7 x 4.00 (the roar), a multiple of 40 ms
GHOST_SEED = 6600 + 17 * 7
GHOST_ROOM_F = [125, 160, 200, 250, 315, 400, 500, 630, 800, 1000, 1250, 1600, 2000, 2500, 3150, 4000, 5000,
                6300, 8000]
GHOST_ROOM = [-34, -28, -22, -17.0, -10.5, -6.5, -6.0, -6.0, -6.5, -8.0, -9.0, -10.0, -10.5, -10.0, -10.0, -11.0,
              -13.0, -16.0, -23]
GHOST_LEVEL = 3.0            # dB: the whole layer re GHOST_ROOM (on the mid, (L + R) / 2)
GHOST_CEIL = 2.0             # dB: per half-octave band, the louder ear at most this over the roar's mean there
GHOST_CEIL_EDGES = [250, 354, 500, 707, 1000, 1414, 2000, 2828, 4000, 5657]
GHOST_HP = 170.0
GHOST_LP = 7500.0
GHOST_VERB = dict(rt60=3.6, predelay_ms=45.0, damp_hz=2400.0, lp_hz=5200.0, hp_hz=260.0, size=1.7,
                  early_taps=[(45, 0), (71, -1.5), (104, -3), (149, -4.5), (211, -6)], rate=24000)
GHOST_TIDE = 4               # swells of agony per loop (7 s each); the choir and the whispers fill the lulls
WAIL_DB = (-3.0, 0.0, 5.0)   # each wail: uniform(lo, hi) dB, +- tide dB
CHOIR_DB = (-21.0, 11.0)     # each choir voice: lo + lull x span dB (+-2 dB at random)
SHRIEK_DB = -1.0
HOWL_DB = -6.0
WHISPER_DB = (-4.0, 0.0)
COUNTS = dict(wail=13, moan=9, scream=6, sigh=8, choir=38, shriek=3, howl=2, whisper=6)

GV = {  # vowel formants (Hz) and bandwidths, an ordinary adult male; fs scales them
    "u": ([330, 760, 2300, 3200, 4100], [60, 90, 150, 220, 300]),
    "o": ([470, 840, 2450, 3300, 4200], [70, 100, 160, 230, 300]),
    "O": ([600, 930, 2500, 3300, 4200], [80, 110, 160, 240, 300]),
    "a": ([730, 1150, 2550, 3400, 4300], [90, 120, 170, 250, 320]),
    "@": ([540, 1300, 2450, 3350, 4250], [80, 120, 170, 250, 320]),
    "e": ([520, 1750, 2550, 3450, 4350], [80, 120, 170, 250, 320]),
    "i": ([310, 2200, 2950, 3600, 4500], [60, 120, 170, 250, 320]),
}
WV = {  # the whisperers' vowels (screams.py's VOWELS table)
    "a": ([880, 1280, 2700, 3500], [110, 120, 170, 250]),
    "o": ([570, 920, 2550, 3400], [90, 100, 160, 240]),
    "u": ([390, 880, 2350, 3300], [80, 100, 160, 240]),
    "e": ([640, 1760, 2620, 3500], [90, 110, 160, 240]),
    "i": ([340, 2250, 2950, 3600], [70, 120, 170, 250]),
}
CHORD = [73.42, 77.78, 87.31, 103.83, 110.0]          # D2 Eb2 F2 Ab2 A2 (x2, x4, x8: the choir's notes)
GHOST_PLAY_DB = 0.34         # the user, after hearing the auditions: "lower the ghosts by 20%" (x 0.8), then after
                             # the v3 video "raise the volume of the ghosts by 30%" (x 1.3): x 1.04 = +0.34 dB. Played, NOT baked: the file stays the approved one (sample
                             # for sample) and both players run at this volume (weapon_rig.gd / avatar.gd
                             # FLAME_GHOST_DB). Baked (the render x 0.8) it came out 2.19 dB down, not 1.94: ps2.py
                             # normalises each channel's output peak to the render's, and a new VAG draw moves
                             # that peak by ~0.25 dB (the residual between the two ~-15 dB: the 4-bit noise redrawn)
GHOST_PLAYBACK = """flamer_ghosts.ogg on its own non-positional AudioStreamPlayer (weapon_rig.gd ghost_player,
the loop's bus: Sfx.fx_bus(); loop = true, set by sfx.gd), never mixed into flamer_loop; volume GHOST_PLAY_DB
(+0.34 dB) re the loop, the file at its fitted level. Ignite or relight: play from a walking cursor (first a
random point in 0..28 s, then the last stop position + 2..7 s, wrapped), fading -40 dB -> GHOST_PLAY_DB over 0.6
s (0.3 s on a relight; a relight while it still fades out fades back up from where it is, no seek). Release (the
slap): volume_db down 10 dB in 40 ms (off the slap's peak) then -> -40 by 0.8 s, then stop and keep the position
(the voices sink back under the slap's ring and the rumble). Ran dry: 0.3 s to -40 dB (the reload that follows
lets it finish). Abort (reload, switch, lowering, going down, a menu) or pause: stop at once. Never outside
FIRING but for those fades. Teammates
(avatar.gd): the same on an AudioStreamPlayer3D (_fl_ghost) beside _fl_loop, at its volume, unit size and range;
their abort (state 2 -> 0) stops it at once, the avatar freed takes it."""
PARTS = {}                   # diagnostics: the dry bus of each kind (mid)
WAILS = []                   # diagnostics: (dur, voice, f0) of each wail


# ------------------------------------------------------------------ the voice

def _sn(n, rate, rng):
    """Slowly wandering noise in [-1, 1] (jitter, drift, shimmer, pan wobble)."""
    k = max(2, int(n / SR * rate) + 2)
    return np.interp(np.linspace(0, k - 1, n), np.arange(k), rng.uniform(-1, 1, k))


def _keys(t, kt, kv, log=False):
    """Smoothstep interpolation of key values kv at key times kt."""
    v = np.log(np.asarray(kv, float)) if log else np.asarray(kv, float)
    j = np.clip(np.searchsorted(kt, t, side="right") - 1, 0, len(kt) - 2)
    u = np.clip((t - kt[j]) / np.maximum(kt[j + 1] - kt[j], 1e-9), 0, 1)
    s = u * u * (3 - 2 * u)
    y = v[j] + (v[j + 1] - v[j]) * s
    return np.exp(y) if log else y


def _reson(x, Ft, Bt, B=64):
    """A two-pole resonator whose centre Ft and bandwidth Bt (per block of B samples) move."""
    out = np.zeros(len(x))
    z = np.zeros(2)
    for j, i in enumerate(range(0, len(x), B)):
        Fq = min(Ft[j], 0.45 * SR)
        r = np.exp(-np.pi * Bt[j] / SR)
        b1 = 2 * r * np.cos(2 * np.pi * Fq / SR)
        b2 = -r * r
        o, z = lfilter([1 - b1 - b2], [1, -b1, -b2], x[i:i + B], zi=z)
        out[i:i + B] = o
    return out


def gvoice(keys, rng, fs=1.0, bws=1.0, tp=0.42, tn=0.16, jit=0.012, vib=(5.2, 0.02), pd=0.0, fry=None,
           cracks=(), sob=None, tail=0.35):
    """One voice. keys: [(t, f0, amp, vowel, breath)] (smoothstep between them). fs scales the formants
    (1.0 a man, ~1.2 a woman or a child), bws their bandwidths. tp/tn: the glottal pulse's open and
    closing phase (large = soft, breathy). pd: period doubling (alternate cycles weaker and uneven).
    fry: [(t0, t1, amp)] vocal-fry pulses (35-70 /s, irregular). cracks: [(t, dur, ratio)] voice breaks.
    sob: (rate Hz, depth, t0) amplitude sobbing from t0. Returns the voice (unit peak)."""
    kt = np.array([k[0] for k in keys], float)
    n = n_(kt[-1] + tail)
    t = np.arange(n) / SR
    f0 = _keys(t, kt, [k[1] for k in keys], log=True)
    amp = np.clip(_keys(t, kt, [k[2] for k in keys]), 0, None)
    br = np.clip(_keys(t, kt, [k[4] for k in keys]), 0, None)
    vr, vd = vib
    rate = vr * (1 + 0.15 * _sn(n, 1.3, rng))
    depth = vd * (0.4 + 1.1 * 0.5 * (1 + _sn(n, 1.7, rng)))
    d0 = rng.uniform(0.1, 0.5)
    vibr = 1 + depth * np.sin(2 * np.pi * np.cumsum(rate) / SR + rng.uniform(0, 6.3)) * np.clip((t - d0) / 0.5, 0, 1)
    f0 = f0 * vibr * (1 + 0.02 * _sn(n, 2.5, rng)) * (1 + jit * _sn(n, 170.0, rng))
    for c0, cl, ratio in cracks:
        w = np.clip(np.minimum((t - c0) / 0.012, (c0 + cl - t) / 0.012), 0, 1)
        f0 = f0 * ratio ** w
    ph = np.cumsum(f0 / SR)
    if pd > 0:
        q = ph / 2.0
        u = q % 1.0
        d = pd * 0.08 * (0.5 + 0.5 * _sn(n, 2.0, rng)) * np.clip(amp, 0, 1)
        h1 = (1 + d) / 2
        ph = 2 * np.floor(q) + np.where(u < h1, u / h1, 1 + (u - h1) / (1 - h1))
    p = ph % 1.0
    cyc = np.floor(ph).astype(np.int64)
    g = np.where(p < tp, 0.5 * (1 - np.cos(np.pi * p / tp)), np.where(p < tp + tn, np.cos(np.pi * (p - tp) / (2 * tn)), 0.0))
    src = np.diff(g, prepend=0.0) * SR / np.maximum(f0, 40.0) * 0.08
    shim = 1 + 0.14 * _sn(n, 70.0, rng)
    rough = 1 - pd * 0.6 * (cyc % 2) * np.clip(amp, 0, 1) * (0.5 + 0.5 * _sn(n, 1.5, rng))
    env = amp.copy()
    if sob is not None:
        sr_, sd, s0 = sob
        env = env * (1 - sd * np.clip((t - s0) / 0.4, 0, 1) * (0.5 + 0.5 * np.cos(2 * np.pi * np.cumsum(sr_ * (1 + 0.2 * _sn(n, 1.0, rng))) / SR)))
    exc = src * shim * rough * env
    asp = fx.bandpass(rng.standard_normal(n), SR, 450, 7000, 2) * (0.3 + 0.7 * g)
    exc = exc + asp * br * 0.45
    if fry:
        imp = np.zeros(n)
        for a0, a1, fa in fry:
            tt = a0
            while tt < a1:
                tt += rng.uniform(1 / 70, 1 / 35)
                i = n_(tt)
                if i < n:
                    w = min(1.0, (tt - a0) / 0.3, (a1 - tt) / 0.3)
                    imp[i] += fa * max(w, 0) * rng.uniform(0.5, 1.0)
        exc = exc + np.convolve(imp, np.hanning(9), "same") * 0.9
    fk = np.array([GV[k[3]][0] for k in keys], float) * fs
    bk = np.array([GV[k[3]][1] for k in keys], float) * bws
    y = exc
    for i_f in range(5):                                  # five formants in cascade
        y = _reson(y, _keys(t[::64], kt, fk[:, i_f]), _keys(t[::64], kt, bk[:, i_f]))
    y = np.diff(y, prepend=0.0)                           # lip radiation
    y = fx.highpass(y, SR, 90.0, 2)
    fade = np.clip((n - np.arange(n)) / n_(0.05), 0, 1)
    return norm(y * fade)


def fshift(y, hz):
    """Frequency shift (single-sideband): every partial moved by hz (inharmonic: the ghost's beating)."""
    a = hilbert(np.concatenate([y, np.zeros(n_(0.2))]))[:len(y)]
    t = np.arange(len(y)) / SR
    return np.real(a * np.exp(2j * np.pi * hz * t))


def spectral(y, rng, cents=(6.0, 16.0), dbl=-4.0, shift=(0.3, 1.2), sdb=-11.0, bright=5200.0, dark=1100.0):
    """A voice made a ghost: doubled by itself detuned a few cents and 12-35 ms late (a chorus of the
    same soul), a faint copy frequency-shifted under 1.2 Hz (not quite harmonic), dark when quiet and
    bright at its crest (it surfaces and sinks)."""
    c = rng.uniform(*cents) * rng.choice([-1, 1])
    d = fx.pitch(y, 2 ** (c / 1200.0))
    k = n_(rng.uniform(0.012, 0.035))
    d = np.r_[np.zeros(k), d, np.zeros(len(y))][:len(y)]
    y = y + fx.undb(dbl) * d + fx.undb(sdb) * fshift(y, rng.uniform(*shift) * rng.choice([-1, 1]))
    e = fx.rms_env(y, SR, 60.0)
    w = np.clip(e / (e.max() + 1e-12), 0, 1) ** 0.8
    return w * fx.lowpass(y, SR, bright, 2) + (1 - w) * fx.lowpass(y, SR, dark, 2)


def preverb(y, db=-7.0, rt60=1.3):
    """The voice arriving before it is sung: its reverb, reversed (wet only); returns (swell, lead s)."""
    r = fx.spu_reverb(y[::-1], SR, rt60=rt60, predelay_ms=20.0, wet_db=0.0, damp_hz=2500.0, lp_hz=5000.0,
                      hp_hz=250.0, dry=False)
    return fx.undb(db) * r[::-1], (len(r) - len(y)) / SR


def _vowels(rng, k, pool="uuooOOa@"):
    return [pool[int(rng.integers(0, len(pool)))] for _ in range(k)]


def env_ar(n, att, rel, curve=1.5):
    """Attack/release envelope (sine rise, cosine fall) over n samples."""
    t = np.arange(n) / SR
    a = np.clip(t / max(att, 1e-3), 0, 1)
    r = np.clip((n / SR - t) / max(rel, 1e-3), 0, 1)
    return (np.sin(0.5 * np.pi * a) * np.sin(0.5 * np.pi * r)) ** curve


# ------------------------------------------------------------------ the damned

def wail(rng):
    dur = rng.uniform(1.9, 4.3)
    woman = rng.uniform() < 0.5
    fa = 2 ** rng.uniform(np.log2(300 if woman else 260), np.log2(640 if woman else 470))
    WAILS.append((round(dur, 2), "w" if woman else "m", round(fa)))
    fs = rng.uniform(1.13, 1.27) if woman else rng.uniform(0.97, 1.06)
    fall = 2 ** -rng.uniform(0.6, 1.4)
    tu = rng.uniform(0.18, 0.5)
    tm = max(tu + 0.15, rng.uniform(0.2, 0.4) * dur)
    v = _vowels(rng, 5)
    v[0] = rng.choice(["u", "o"])
    v[-1] = rng.choice(["u", "@", "o"])
    br = rng.uniform(0.18, 0.5)
    keys = [(0.0, fa * rng.uniform(0.7, 0.88), 0.0, v[0], br * 1.4),
            (tu, fa, 1.0, v[1], br),
            (tm, fa * rng.uniform(0.9, 1.06), rng.uniform(0.8, 1.0), v[2], br),
            (dur * rng.uniform(0.82, 0.9), fa * fall * rng.uniform(1.05, 1.15), rng.uniform(0.35, 0.6), v[3], br * 1.3),
            (dur, fa * fall, 0.0, v[4], 0.25)]
    cracks = []
    if rng.uniform() < 0.4:
        cracks = [(rng.uniform(0.3, 0.6) * dur, rng.uniform(0.09, 0.22), 2 ** (rng.uniform(3, 6) / 12))]
    fry = [(dur * 0.7, dur + 0.1, rng.uniform(0.3, 0.8))] if rng.uniform() < 0.55 else None
    sob = (rng.uniform(3.5, 6.0), rng.uniform(0.3, 0.6), dur * rng.uniform(0.4, 0.6)) if rng.uniform() < 0.45 else None
    y = gvoice(keys, rng, fs=fs, bws=rng.uniform(0.8, 1.2), tp=rng.uniform(0.38, 0.52), tn=rng.uniform(0.12, 0.2),
               jit=rng.uniform(0.008, 0.02), vib=(rng.uniform(4.2, 6.6), rng.uniform(0.012, 0.035)),
               pd=rng.uniform(0.0, 0.35), fry=fry, cracks=cracks, sob=sob)
    return spectral(y, rng)


def moan(rng):
    dur = rng.uniform(2.0, 4.5)
    fa = 2 ** rng.uniform(np.log2(80), np.log2(165))
    v = _vowels(rng, 4, "uuoo@@O")
    br = rng.uniform(0.12, 0.35)
    keys = [(0.0, fa * 0.92, 0.0, v[0], br), (rng.uniform(0.3, 0.8), fa, 1.0, v[1], br),
            (dur * rng.uniform(0.45, 0.65), fa * rng.uniform(0.85, 0.97), rng.uniform(0.7, 1.0), v[2], br),
            (dur, fa * rng.uniform(0.7, 0.85), 0.0, v[3], br * 0.6)]
    fry = [(rng.uniform(0, 0.4) * dur, dur, rng.uniform(0.4, 1.0))]
    y = gvoice(keys, rng, fs=rng.uniform(0.88, 1.0), bws=rng.uniform(1.0, 1.4), tp=rng.uniform(0.35, 0.45),
               tn=0.14, jit=rng.uniform(0.015, 0.03), vib=(rng.uniform(3.5, 5.5), rng.uniform(0.005, 0.015)),
               pd=rng.uniform(0.3, 0.7), fry=fry)
    return spectral(y, rng, bright=4200.0, dark=900.0)


def scream(rng):
    dur = rng.uniform(0.6, 1.6)
    fa = 2 ** rng.uniform(np.log2(470), np.log2(880))
    v = _vowels(rng, 4, "aaeOO")
    keys = [(0.0, fa * 0.8, 0.0, v[0], 0.6), (rng.uniform(0.05, 0.12), fa, 1.0, v[1], 0.15),
            (dur * rng.uniform(0.5, 0.7), fa * rng.uniform(0.95, 1.08), 0.95, v[2], 0.15),
            (dur, fa * rng.uniform(0.55, 0.75), 0.0, v[3], 0.4)]
    cracks = [(rng.uniform(0.3, 0.7) * dur, rng.uniform(0.06, 0.15), 2 ** (rng.uniform(2, 5) / 12))] if rng.uniform() < 0.6 else []
    y = gvoice(keys, rng, fs=rng.uniform(1.05, 1.25), tp=0.3, tn=0.1, jit=0.02, vib=(rng.uniform(5, 7), 0.03),
               pd=rng.uniform(0.4, 0.8), cracks=cracks)
    return norm(fx.lowpass(fx.highpass(y, SR, 300, 2), SR, rng.uniform(2400, 3600), 4))   # far away


def choir_voice(rng, f0):
    dur = rng.uniform(5.0, 9.0)
    att, rel = rng.uniform(1.5, 3.0), rng.uniform(2.0, 3.5)
    f0 = f0 * 2 ** (rng.uniform(-22, 22) / 1200)
    sink = 2 ** (-rng.uniform(0.3, 1.5) / 12)
    v = _vowels(rng, 4, "uuoooOa")
    br = rng.uniform(0.25, 0.5)
    keys = [(0.0, f0, 0.0, v[0], br * 0.5), (att, f0, 1.0, v[1], br), (dur - rel, f0 * (1 + (sink - 1) * 0.3), 0.9, v[2], br),
            (dur, f0 * sink, 0.0, v[3], br * 0.6)]
    y = gvoice(keys, rng, fs=1.0 if f0 < 200 else rng.uniform(1.12, 1.22), bws=rng.uniform(0.9, 1.2),
               tp=rng.uniform(0.48, 0.58), tn=0.2, jit=0.006, vib=(rng.uniform(4.3, 5.6), rng.uniform(0.004, 0.01)),
               tail=0.2)
    return fx.lowpass(y, SR, 3800.0, 2)


def sigh(rng):
    dur = rng.uniform(1.0, 2.2)
    v = _vowels(rng, 3, "aO@o")
    keys = [(0.0, 120, 0.0, v[0], 0.0), (rng.uniform(0.15, 0.4), 120, 0.0, v[1], 1.0), (dur, 110, 0.0, v[2], 0.0)]
    return fx.highpass(gvoice(keys, rng, fs=rng.uniform(0.95, 1.2), bws=1.3), SR, 400, 2)


# ------------------------------------------------------------------ the phantoms (grafted from cand_spectral)

def dissolve(x, t_start, rng, fc_end=1500.0):
    """From t_start the sound comes apart: its magnitudes smear over time, its phases scatter, its top
    closes and it flutters faster and faster (9 -> 23 Hz): a soul torn into the wash."""
    nper, hop = 2048, 256
    f, tt, X = stft(x, SR, nperseg=nper, noverlap=nper - hop)
    M, P = np.abs(X), np.angle(X)
    p = np.clip((tt - t_start) / max(tt[-1] - t_start, 1e-3), 0, 1)
    Ms = M.copy()
    for j in range(1, len(tt)):
        a = 0.93 * p[j]
        Ms[:, j] = (1 - a) * M[:, j] + a * Ms[:, j - 1]
    scatter = rng.uniform(size=M.shape) < p[None, :] ** 0.7
    P2 = np.where(scatter, rng.uniform(-np.pi, np.pi, M.shape), P)
    fc = 8000.0 * (fc_end / 8000.0) ** p
    Ms = Ms / np.sqrt(1 + (f[:, None] / fc[None, :]) ** 4)
    _, y = istft(Ms * np.exp(1j * P2), SR, nperseg=nper, noverlap=nper - hop)
    y = fx.pad(y, len(x))
    t = np.arange(len(y)) / SR
    q = np.clip((t - t_start) / max(len(y) / SR - t_start, 1e-3), 0, 1)
    fl = 1 - 0.45 * q * (0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(9 + 14 * q) / SR))
    return y * fl * (1 - q) ** 1.2


def shriek(rng):
    """A pressed, cracking shriek (950-1300 Hz) whose pitch falls away to ~0.5x as it DISSOLVES."""
    d = rng.uniform(1.0, 1.4)
    f0 = 2 ** rng.uniform(np.log2(950), np.log2(1300))
    v1, v2 = [("a", "e"), ("e", "a"), ("a", "i")][int(rng.integers(3))]
    keys = [(0.0, f0 * 0.8, 0.0, v1, 0.3), (0.12, f0 * 1.05, 1.0, v1, 0.15), (0.12 + d * 0.35, f0 * 1.12, 1.0, v2, 0.15),
            (d * 0.85, f0 * 0.92, 0.8, v2, 0.2), (d, f0 * 0.8, 0.3, v2, 0.3)]
    cracks = [(rng.uniform(0.3, 0.6) * d, rng.uniform(0.06, 0.14), 2 ** (rng.uniform(3, 6) / 12))]
    y = gvoice(keys, rng, fs=rng.uniform(1.15, 1.3), tp=0.3, tn=0.1, jit=0.02, vib=(rng.uniform(5.0, 7.0), 0.035),
               pd=rng.uniform(0.3, 0.6), cracks=cracks, tail=0.15)
    y = fx.highpass(y, SR, 300, 4)
    r = np.concatenate([np.ones(30), np.linspace(1.0, rng.uniform(0.45, 0.6), 70) ** 1.3])
    y = fx.varispeed(y, r)
    y = np.concatenate([y, np.zeros(n_(0.6))])
    y = dissolve(y, d * 0.35, rng)
    return norm(y * env_ar(len(y), 0.03, 0.8, 1.0))


def howl(rng, f0, d):
    """A 'theremin' ghost: a sine with two soft partials and its twin 1.5-4 Hz away (they beat), a
    slow deep vibrato, a slow moan of a contour, a breath of noise around it."""
    n = n_(d)
    t = np.arange(n) / SR
    fr = np.interp(t / d, [0, 0.25, 0.6, 1.0], [0.86, 1.08, 1.0, 0.70])
    vr = rng.uniform(3.6, 5.2)
    vd = rng.uniform(0.02, 0.035) * np.clip(t / 0.6, 0, 1)
    f = f0 * fr * (1 + vd * np.sin(2 * np.pi * vr * t + rng.uniform(0, 6.3)))
    y = np.zeros(n)
    for beat in (0.0, rng.uniform(1.5, 4.0)):
        ph = 2 * np.pi * np.cumsum(f + beat) / SR
        y += np.sin(ph) + fx.undb(-11) * np.sin(2 * ph + 0.7) + fx.undb(-20) * np.sin(3 * ph + 1.9)
    br = fx.bandpass(rng.standard_normal(n), SR, f0 * 0.8, f0 * 1.6, 2)
    y = y / np.std(y) + 0.18 * br / (np.std(br) + 1e-12)
    return norm(y * env_ar(n, rng.uniform(0.4, 0.9), rng.uniform(0.6, 1.2), 1.3))


def whisperer(dur, rng, f_shift=1.0, rate=(4.5, 7.5)):
    """Garbled half-speech (after zombies.py's whisperers): noise through moving vowel formants in
    syllable bursts, with sibilants and plosives. Peak 1."""
    n = n_(dur)
    nz = rng.standard_normal(n)
    vow = list(WV)
    plan, tt = [], 0.0
    while tt < dur - 0.12:
        ln = 1.0 / rng.uniform(*rate) * rng.uniform(0.6, 1.0)
        plan.append((tt, ln, vow[int(rng.integers(5))], ["s", "sh", "t", "k", "h", "f", "", "s"][int(rng.integers(8))]))
        tt += ln + rng.uniform(0.01, 0.07)
    Fm = np.zeros((4, n))
    Bm = np.zeros((4, n))
    amp = np.zeros(n)
    for (s0, ln, v, c) in plan:
        i0, i1 = n_(s0), min(n, n_(s0 + ln))
        fv, bv = WV[v]
        for k in range(4):
            Fm[k, i0:i1] = fv[k] * f_shift
            Bm[k, i0:i1] = bv[k] * 2.2
        k = i1 - i0
        if k > 4:
            amp[i0:i1] = np.sin(np.pi * np.arange(k) / k) ** 1.4 * rng.uniform(0.5, 1.0)
    y = np.zeros(n)
    for k, g in enumerate([1.0, 0.8, 0.45, 0.3]):
        Ft = np.maximum(fx.lowpass(Fm[k], SR, 25, zero_phase=True), 200)
        Bt = np.maximum(fx.lowpass(Bm[k], SR, 25, zero_phase=True), 120)
        y += _reson(nz, Ft[::64], Bt[::64]) * g
    y = y * fx.lowpass(amp, SR, 40, zero_phase=True)
    pk = np.max(np.abs(y)) + 1e-12
    for (s0, ln, v, c) in plan:
        if not c:
            continue
        cd = {"s": 0.10, "sh": 0.11, "t": 0.025, "k": 0.03, "h": 0.06, "f": 0.07}[c]
        band = {"s": (5000, 9500), "sh": (2200, 6000), "t": (2500, 7000), "k": (1500, 4000), "h": (700, 3500),
                "f": (3000, 9000)}[c]
        b = fx.bandpass(rng.standard_normal(n_(cd)), SR, band[0], band[1], 2)
        b = b * (fx.decay(cd, SR, cd * 1.2, attack=0.004)[:len(b)] if c in "tk" else np.sin(np.pi * np.arange(len(b)) / len(b)))
        lvl = {"s": 1.1, "sh": 0.9, "t": 0.8, "k": 0.7, "h": 0.4, "f": 0.6}[c] * pk / (np.max(np.abs(b)) + 1e-12)
        i0 = n_(max(0.0, s0 - cd * 0.7))
        m = min(len(b), n - i0)
        y[i0:i0 + m] += b[:m] * lvl * 0.6
    return norm(y)


# ------------------------------------------------------------------ the circle (stereo)

def _pan(p):
    a = (np.clip(p, -1, 1) + 1) * np.pi / 4                # constant power
    return np.cos(a), np.sin(a)


def _drift(n, rng, p0, p1, wob=0.12):
    """A slow stereo path p0 -> p1 with a wobble (0.05-0.25 Hz)."""
    return np.clip(np.linspace(p0, p1, n) + wob * _sn(n, 0.25, rng), -0.95, 0.95)


def _place(bus, y, t0, pan=None):
    """Add y on the circle (wrapping round the seam); bus (N,) or (N, 2) with pan (scalar or per sample)."""
    N = len(bus)
    if bus.ndim == 2:
        gl, gr = _pan(0.0 if pan is None else pan)
        y = np.stack([y * gl, y * gr], 1)
    i0 = n_(t0) % N
    k = 0
    while k < len(y):
        m = min(len(y) - k, N - i0)
        bus[i0:i0 + m] += y[k:k + m]
        k += m
        i0 = 0


def _starts(rng, count, gap, L):
    """count start times on the circle, spaced by gap=(lo, hi) s, from a random origin."""
    t = rng.uniform(0, L)
    out = []
    for _ in range(count):
        out.append(t % L)
        t += rng.uniform(*gap)
    return out


def ghost_events(rng):
    """(dry (N, 2), reverb send (N,), choir (N, 2)), all circular over GHOST_LEN."""
    N = n_(GHOST_LEN)
    L = GHOST_LEN
    dry, send, choir = np.zeros((N, 2)), np.zeros(N), np.zeros((N, 2))
    PARTS.clear()
    WAILS.clear()
    for k in ("wail", "shriek", "howl", "moan", "scream", "whisper", "sigh"):
        PARTS[k] = np.zeros(N)
    ph0 = rng.uniform(0, 2 * np.pi)

    def tide(t):          # 0..1: the swells of agony (GHOST_TIDE per loop)
        return 0.5 + 0.5 * np.cos(2 * np.pi * GHOST_TIDE * t / L + ph0)

    def put(kind, y, t0, d_db, s_db, pan):
        _place(dry, y * fx.undb(d_db), t0, pan)
        _place(send, y * fx.undb(s_db), t0)
        _place(PARTS[kind], y * fx.undb(d_db), t0)
    gap = L / COUNTS["wail"]
    for t0 in _starts(rng, COUNTS["wail"], (0.75 * gap, 1.25 * gap), L):
        y = wail(rng)
        y = y * fx.undb(rng.uniform(*WAIL_DB[:2]) + WAIL_DB[2] * (tide(t0 + len(y) / SR / 3) - 0.5) * 2)
        pv, lead = preverb(y)
        p0 = rng.uniform(-0.55, 0.55)
        put("wail", y, t0, 0.0, rng.uniform(-3, 1), _drift(len(y), rng, p0, np.clip(p0 + rng.uniform(-0.4, 0.4), -0.6, 0.6)))
        _place(dry, pv, t0 - lead, -p0)                   # the swell comes from the other side
        _place(PARTS["wail"], pv, t0 - lead)
    # shrieks on the tide's crests (the agony at its height), each crossing the field as it dissolves
    crests = [((k - ph0 / (2 * np.pi)) / GHOST_TIDE * L) % L for k in range(GHOST_TIDE)]
    for t0 in rng.choice(crests, COUNTS["shriek"], replace=False):
        y = shriek(rng)
        p0 = rng.choice([-1, 1]) * rng.uniform(0.35, 0.6)
        put("shriek", y, t0 + rng.uniform(-0.8, 0.3), SHRIEK_DB, SHRIEK_DB + 1.0, _drift(len(y), rng, p0, -0.7 * p0, 0.05))
    for t0, f0 in zip(_starts(rng, COUNTS["howl"], (L * 0.35, L * 0.65), L), (560.0, 640.0)):
        d = rng.uniform(3.5, 4.5)
        y = howl(rng, f0, d)
        p0 = rng.uniform(-0.5, 0.5)
        put("howl", y, t0, HOWL_DB, HOWL_DB - 2.0, _drift(len(y), rng, p0, -p0, 0.1))
    for t0 in _starts(rng, COUNTS["moan"], (0.8 * L / COUNTS["moan"], 1.2 * L / COUNTS["moan"]), L):
        y = moan(rng) * fx.undb(rng.uniform(-6.0, -3.0))
        put("moan", y, t0, 0.0, -4.0, rng.uniform(-0.3, 0.3))
    for t0 in _starts(rng, COUNTS["scream"], (0.8 * L / COUNTS["scream"], 1.2 * L / COUNTS["scream"]), L):
        y = scream(rng) * fx.undb(rng.uniform(-6.0, -2.0))
        put("scream", y, t0, -9.0, 3.0, rng.choice([-1, 1]) * rng.uniform(0.4, 0.85))   # far: almost all reverb
    for t0 in _starts(rng, COUNTS["sigh"], (0.8 * L / COUNTS["sigh"], 1.2 * L / COUNTS["sigh"]), L):
        y = sigh(rng) * fx.undb(rng.uniform(-13.0, -9.0))
        put("sigh", y, t0, 0.0, -6.0, rng.uniform(-0.6, 0.6))
    # whisper clusters in the lulls, wide: 3-5 garbled voices each, half of them reversed
    lulls = [((k + 0.5 - ph0 / (2 * np.pi)) / GHOST_TIDE * L) % L for k in range(GHOST_TIDE)]
    wt = list(lulls) + list(rng.uniform(0, L, max(0, COUNTS["whisper"] - len(lulls))))
    for t0 in wt[:COUNTS["whisper"]]:
        dc = rng.uniform(2.0, 3.0)
        for j in range(int(rng.integers(3, 6))):
            dj = dc * rng.uniform(0.6, 1.0)
            y = whisperer(dj, rng, rng.uniform(0.88, 1.25))
            if rng.uniform() < 0.5:
                y = y[::-1]
            y = fx.eq(y, SR, [("hp", 900, 4), ("peak", 2400, -4.0, 0.8), ("hs", 6000, 6.0), ("lp", 8800, 4)])
            y = norm(y * env_ar(len(y), rng.uniform(0.4, 0.8), rng.uniform(0.5, 0.9), 1.0))
            side = -1 if j % 2 == 0 else 1
            p0 = side * rng.uniform(0.45, 0.9)
            put("whisper", y * fx.undb(rng.uniform(*WHISPER_DB)), t0 - dc / 2 + rng.uniform(0, dc - dj + 0.01), 0.0, -8.0,
                _drift(len(y), rng, p0, p0 - side * rng.uniform(0.1, 0.5), 0.1))
    # the choir: it swells in the lulls, spread across the field
    for i in range(COUNTS["choir"]):
        t0 = rng.uniform(0, L)
        f0 = CHORD[int(rng.integers(0, len(CHORD)))] * rng.choice([2, 2, 4, 4, 4, 8])
        y = choir_voice(rng, f0)
        lull = 1.0 - tide(t0 + len(y) / SR / 2)
        _place(choir, y * fx.undb(CHOIR_DB[0] + CHOIR_DB[1] * lull + rng.uniform(-2, 2)), t0, rng.uniform(-0.7, 0.7))
    PARTS["choir"] = choir.mean(1)
    return dry, send, choir


def cyc_flange(x, rng, d=(0.0015, 0.0065), cycles=3):
    """A slow circular flanger per channel (L and R swept apart), `cycles` sweeps per loop."""
    N = len(x)
    t = np.arange(N)
    out = np.empty_like(x)
    ph = rng.uniform(0, 6.3)
    for c in range(x.shape[1]):
        dl = (d[0] + (d[1] - d[0]) * (0.5 + 0.5 * np.sin(2 * np.pi * cycles * t / N + ph + c * np.pi * 0.6))) * SR
        xx = np.concatenate([x[:, c], x[:, c]])
        out[:, c] = 0.6 * x[:, c] + 0.6 * np.interp((t - dl) % N + N, np.arange(2 * N), xx)
    return out


# ------------------------------------------------------------------ fitting under the roar

def _bands(X, f):
    return np.array([X[(f >= c / 2 ** (1 / 6)) & (f < c * 2 ** (1 / 6))].sum() for c in CENTRES])


def roar_bands(roar_mastered):
    """The loop's mean 1/3-octave band powers (CENTRES) from the mastered loop (at its own rate)."""
    x, sr = roar_mastered
    return _bands(np.abs(np.fft.rfft(x)) ** 2 * 2 / len(x) ** 2, np.fft.rfftfreq(len(x), 1 / sr))


def _bp(y):
    return _bands(np.abs(np.fft.rfft(y)) ** 2 * 2 / len(y) ** 2, _grid(len(y)))


def ceiling(y, Rb, ceil_db=GHOST_CEIL):
    """Per half-octave band (GHOST_CEIL_EDGES), the LOUDER EAR's 50 ms level held at or under the roar's
    mean level in that band + ceil_db: one smooth circular gain for both channels (a ~30 ms hold of the
    dips, 120 ms smoothing). The bands are amplitude-complementary (they sum back to the input)."""
    from scipy.ndimage import minimum_filter1d, uniform_filter1d
    N = len(y)
    f = _grid(N)
    masks = [m ** 2 for m in band_masks(f, GHOST_CEIL_EDGES, 0.5)]
    Y = np.fft.rfft(y, axis=0)
    R = np.where(CENTRES >= 160, Rb, 0.0)
    out = np.zeros_like(y)
    w, k = n_(0.05), n_(0.03)
    for m in masks:
        b = np.fft.irfft(Y * m[:, None], N, axis=0)
        wj = np.array([np.mean(m[(f >= c / 2 ** (1 / 6)) & (f < c * 2 ** (1 / 6))] ** 2) for c in CENTRES])
        lim = (R * wj).sum() * 10 ** (ceil_db / 10.0) + 1e-20
        e = np.max([np.convolve(np.r_[b[-w:, c], b[:, c], b[:w, c]] ** 2, np.ones(w) / w, "same")[w:w + N]
                    for c in range(b.shape[1])], 0)
        g = np.minimum(1.0, np.sqrt(lim / (e + 1e-20)))
        gg = minimum_filter1d(np.r_[g[-k:], g, g[:k]], 2 * k + 1)
        gg = uniform_filter1d(gg, n_(0.12), mode="wrap")
        out += b * gg[k:k + N, None]
    return out


def ghosts(roar_mastered, level_db=None, seed=GHOST_SEED, ceil_db=GHOST_CEIL, return_parts=False):
    """The ghost layer, (N, 2) at SR, circular, at its level under the roar (the mastered loop as
    (x, sr)). level_db moves the whole layer re GHOST_ROOM."""
    level_db = GHOST_LEVEL if level_db is None else level_db
    rng = np.random.default_rng(seed)
    N = n_(GHOST_LEN)
    dry, send, choir = ghost_events(rng)
    choir = cyc_flange(choir, rng)
    wet = fx.cyclic(lambda s: fx.spu_reverb(s, SR, wet_db=0.0, dry=False, tail=False, stereo=True, **GHOST_VERB),
                    send + 0.6 * choir.mean(1), SR, pad_s=5.0)
    wet = wet * np.sqrt(np.sum(send ** 2) / (np.sum(wet ** 2) / 2 + 1e-20)) * fx.undb(-1.0)
    y = dry + choir + wet
    f = _grid(N)
    hp = 1.0 / np.sqrt(1 + (GHOST_HP / np.maximum(f, 1e-3)) ** 8)
    lp = 1.0 / np.sqrt(1 + (f / GHOST_LP) ** 8)
    y = np.fft.irfft(np.fft.rfft(y, axis=0) * (hp * lp)[:, None], N, axis=0)
    k = np.std(y) * 3.0                                    # a touch of PS2 density (circular)
    y = np.stack([cyc_tanh(y[:, c] / k, 4.0) * k for c in range(2)], 1)
    Rb = roar_bands(roar_mastered)
    room = np.interp(np.log2(CENTRES), np.log2(GHOST_ROOM_F), GHOST_ROOM, left=-40, right=-34) + level_db
    want = Rb * 10 ** (room / 10.0)
    sel = (CENTRES >= 160) & (CENTRES <= 7000)
    for it in range(3):                                    # the mid's LTAS onto roar + GHOST_ROOM, then the ceiling
        P = _bp(y.mean(1))
        g_db = np.clip(10 * np.log10((want + 1e-30) / (P + 1e-30)), -24, 18)
        g_db[~sel] = np.minimum(g_db[~sel], 0)
        g = 10 ** (np.interp(np.log2(np.maximum(f, 1.0)), np.log2(CENTRES), g_db) / 20.0)
        y = np.fft.irfft(np.fft.rfft(y, axis=0) * (g * hp)[:, None], N, axis=0)
        y = ceiling(y, Rb, ceil_db)
    if return_parts:
        return y, dict(dry=dry, send=send, choir=choir, wet=wet)
    return y


def render_ghosts():
    """flamer_ghosts as the game gets it before ps2.py: the layer fitted under the SHIPPED (mastered) loop, at its
    fitted level (the players add GHOST_PLAY_DB). Exits when the loop has not been mastered yet."""
    p = shipped("flamer_loop")
    x, sr = fx.read(p, mono=True)
    if sr != fx.OUT_RATE:
        sys.exit("flamer: %s is not mastered yet (%d Hz): the ghosts are fitted under the mastered loop; run "
                 "ps2.py flamer first, then flamer.py flamer_ghosts" % (os.path.relpath(p, os.path.dirname(HERE)), sr))
    return ghosts((np.asarray(x, float).reshape(-1), sr))



BUILDERS = {"flamer_ignite": ignite_producer, "flamer_loop": loop, "flamer_stop": stop, "flamer_relight": relight,
            "flamer_vent": vent, "flamer_dry": dry, "flamer_rumble": rumble}


def render(name, cr):
    rng = np.random.default_rng(SEEDS[name])
    if name == "flamer_loop":
        return set_level(loop(cr, rng), name, loop=True)
    if name == "flamer_ignite":
        return render_ignite(cr)
    y = BUILDERS[name](cr, rng)
    if name in ("flamer_stop", "flamer_rumble"):
        # the slap's hit is at sample 0 and it ends on its own cosine (cut at -72 dB so the mastered file
        # trails <= 20 ms); the rumble ends on the meter's zero
        y = set_level(y, name)
        return peak_cap(fx.finish(y, SR, end_db=-90 if name == "flamer_rumble" else -72, keep_start=True))
    keep = name == "flamer_relight"
    if keep:
        y = fx.align(y, SR, 1000 * RELIGHT_AT)
    fd, t60 = TAIL[name]
    y = fx.finish(tail_end(y, fd, t60), SR, end_db=-90, keep_start=keep)
    y = set_level(y, name)
    y = fx.finish(tail_end(y, fd, t60), SR, end_db=-90, keep_start=True)
    return peak_cap(y)


def render_ignite(cr):
    """The ignite's level is set in three parts: the whoomph's Mmax (-10), and the build's momentary
    loudness at 1.0 s and 2.5 s (BUILD_AIM) through a gain and a tilt on the build and the screech.
    The mastering chain is chaotic (ps2.py normalises to the peak, and the VAG noise on the whoomph's
    peak moves the whole file by up to ~0.5 dB for a tiny change), so the build is aimed RELATIVE to the
    Mmax, and of a few tiny final gain nudges the one landing nearest all three aims is kept."""
    name = "flamer_ignite"
    aim = TARGET[name][1]
    s = ignite_producer(cr, np.random.default_rng(SEEDS[name]))
    t = np.arange(n_(IGNITE_LEN)) / SR

    def assemble(gb, tilt):
        g = fx.undb(gb + tilt * (np.minimum(t, IGNITE_AT) - 1.75))
        y = s["clack"] + (s["build"] + s["screech"]) * g + s["whoomph"]
        y = fx.gain(y, -fx.peak_db(s["whoomph"]) - 0.5)                  # the whoomph's peak at -0.5
        return fx.finish(y, SR, end_db=-90, keep_start=True)

    def f32(z):                                                          # (as the .wav is written)
        return z.astype(np.float32).astype(np.float64)

    def levels(z):
        q = mastered(z, name)
        return level_of(q, "M"), momentary_at(q, fx.OUT_RATE, 1.0), momentary_at(q, fx.OUT_RATE, 2.5)
    gb, tilt = 0.0, 0.0
    for it in range(12):
        y = f32(set_level(assemble(gb, tilt), name))                    # the whoomph's Mmax: -10
        L, m1, m25 = levels(y)
        e1, e25 = (m1 - L) - (BUILD_AIM[1.0] - aim), (m25 - L) - (BUILD_AIM[2.5] - aim)
        print("  ignite pass %d: Mmax %.1f  m(1.0) %.1f  m(2.5) %.1f  (gb %.1f tilt %.2f)" % (it, L, m1, m25, gb, tilt))
        if abs(e1) < 0.35 and abs(e25) < 0.35:
            break
        # the build's momentary at 1.0 s moves with gb - 0.75 tilt, at 2.5 s with gb + 0.75 tilt
        gb += -(e1 + e25) / 2
        tilt += -(e25 - e1) / 1.5

    def err(z):
        L, m1, m25 = levels(z)
        return abs(L - aim) + 0.5 * abs(m1 - BUILD_AIM[1.0]) + 0.5 * abs(m25 - BUILD_AIM[2.5])

    def take(g):
        return f32(peak_cap(f32(fx.gain(y, g))))
    z0 = take(0.0)
    best = (err(z0), 0.0, z0)
    for g in (-0.5, -0.4, -0.3, -0.2, -0.1, -0.05, 0.05, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6):
        if fx.peak_db(y) + g > -0.4 or best[0] <= 0.3:
            continue
        z = take(g)
        ez = err(z)
        if ez < best[0]:
            best = (ez, g, z)
    print("  ignite nudge %+.2f dB: level error %.2f dB" % (best[1], best[0]))
    return best[2]


# ------------------------------------------------------------------ the ferocity envelope (spec 14)

def env_values(x, sr, loop=False):
    """values[i] = 50 ms K-weighted level centred on i * 20 ms, -45..-5 dB -> 0..1, 3 decimals.
    i = 0 .. ceil(length / hop); a loop is measured cyclically, a one-shot sees silence outside."""
    n = len(x)
    pad = int(1.0 * sr)
    xx = np.concatenate([x[-pad:], x, x[:pad]]) if loop else np.concatenate([np.zeros(pad), x, np.zeros(pad)])
    k = fx._k(xx[:, None], sr)[:, 0]
    ms = k ** 2
    cs = np.concatenate([[0.0], np.cumsum(ms)])
    w = int(round(ENV_WIN * sr))
    count = int(np.ceil(n / sr / ENV_HOP - 1e-9))
    vals = []
    for i in range(count + 1):
        c = pad + int(round(i * ENV_HOP * sr))
        if loop:
            c = pad + int(round(i * ENV_HOP * sr)) % n
        a, b = c - w // 2, c - w // 2 + w
        L = -0.691 + 10 * np.log10((cs[b] - cs[a]) / w + 1e-20)
        vals.append(round(float(np.clip((L - ENV_FLOOR) / (ENV_CEIL - ENV_FLOOR), 0, 1)), 3))
    if loop:
        vals[-1] = vals[0]
    return vals


def write_env():
    sounds = {}
    for name in NAMES:
        p = shipped(name)
        if not os.path.exists(p):
            continue
        x, sr = fx.read(p, mono=True)
        if sr != fx.OUT_RATE:
            sys.exit("flamer --env: %s is not mastered yet (%d Hz): run ps2.py flamer first" % (p, sr))
        x = np.asarray(x, float).reshape(-1)
        sounds[name] = {"sample_rate": int(sr), "length": round(len(x) / sr, 4),
                        "values": env_values(x, sr, loop=name == "flamer_loop")}
    doc = {"version": 1, "hop": ENV_HOP, "window": ENV_WIN, "floor_db": ENV_FLOOR, "ceil_db": ENV_CEIL,
           "source": "audio/flamer.py --env: measured on the mastered files", "sounds": sounds}
    path = os.path.join(OUT, "flamer_env.json")
    with open(path, "w") as f:
        json.dump(doc, f, separators=(",", ":"))
        f.write("\n")
    for k, v in sounds.items():
        a = np.array(v["values"])
        print("env %-15s %4d values  min %.2f  mean %.2f  max %.2f" % (k, len(a), a.min(), a.mean(), a.max()))
    print("wrote", os.path.relpath(path, os.path.dirname(HERE)))



def check():
    p = shipped(GHOST_NAME)
    if os.path.exists(p):
        x, sr = fx.read(p)
        x = np.asarray(x, float)
        x = x[:, None] if x.ndim == 1 else x
        lp = shipped("flamer_loop")
        il = fx.integrated(np.asarray(fx.read(lp, mono=True)[0], float).reshape(-1, 1), sr) if os.path.exists(lp) else 0.0
        a = np.abs(x[:16] - x[-16:]).max() / (np.abs(x).max() + 1e-12)
        print("%-15s %d Hz dur %.3f  %d ch  I %.1f stereo, %.1f mono sum (the loop %.1f)  peak %.2f  seam step %.3f" % (
            GHOST_NAME, sr, len(x) / sr, x.shape[1], fx.integrated(x, sr), fx.integrated(x.mean(1)[:, None], sr), il,
            fx.peak_db(x), a))
    for name in NAMES:
        p = shipped(name)
        if not os.path.exists(p):
            print(name, "missing")
            continue
        x, sr = fx.read(p, mono=True)
        m = fx.metrics(p, store=24000)
        cls, aim = TARGET[name]
        L = m["Mmax"] if cls == "M" else m["I"]
        print("%-15s %s dur %.3f  %s %.1f (aim %.1f)  peak %.2f  b %s  cent %d  attack %.1f  t20 %.0f  lead %.1f "
              "trail %.1f end %.0f  onset %.1f ms  seam %s" % (
                  name, "%d Hz" % sr, m["dur"], "Mmax" if cls == "M" else "I", L, aim, m["peak"],
                  [round(m[k], 1) for k in ("b80", "b250", "b2k", "b6k", "bhi")], m["centroid"], m["attack_ms"],
                  m["t20_ms"], m["lead_ms"], m["trail_ms"], m["end_db"], m["onset_main_ms"],
                  "%.2f/%.2f" % (m["seam_jump"], m["seam_level"]) if name == "flamer_loop" else "-"))
        if name == "flamer_ignite":
            print("   build m(1.0) %.1f  m(2.5) %.1f" % (momentary_at(x, sr, 1.0), momentary_at(x, sr, 2.5)))
        if name == "flamer_rumble":
            x = np.asarray(x, float).reshape(-1)
            e = fx.rms_env(x, sr, 5.0)
            last = np.where(20 * np.log10(e / (e.max() + 1e-12) + 1e-12) > -60)[0]
            print("   momentary (meter): %s   -60 dB end %.3f s (meter zero %.3f)" % (
                "  ".join("%.2f(%.2f) %.1f" % (tt, float(meter(tt)), momentary_at(x, sr, tt))
                          for tt in (0.5, 1.0, 1.375, 1.75, 2.125, 2.35)),
                (last[-1] + 1) / sr if len(last) else 0.0, ZERO_AT))


def main(argv):
    if "--why" in argv:
        for k, v in REASONS.items():
            print("%s: %s" % (k, v))
        return
    if "--env" in argv:
        write_env()
        return
    if "--check" in argv:
        check()
        return
    names = [a for a in argv if not a.startswith("-")] or NAMES
    bad = [a for a in names if a not in NAMES and a != GHOST_NAME]
    if bad:
        sys.exit("flamer: unknown sound(s) %s (the seven: %s; and %s)" % (bad, NAMES, GHOST_NAME))
    cr = fx.Credits(GEN)
    os.makedirs(OUT, exist_ok=True)
    for name in NAMES:                                  # the credits always cover all seven
        with warnings.catch_warnings():
            warnings.simplefilter("ignore")
            if name not in names:
                BUILDERS[name](cr, np.random.default_rng(SEEDS[name]))
                continue
            y = render(name, cr)
        fx.write(os.path.join(OUT, name + ".ogg"), y, SR)
        print("wrote audio/flamer/%s.ogg  %.3f s  peak %.2f dBFS (unmastered)" % (name, len(y) / SR, fx.peak_db(y)))
    cr.dump()
    if GHOST_NAME in names:                             # (no library sources: nothing for the credits)
        with warnings.catch_warnings():
            warnings.simplefilter("ignore")
            y = render_ghosts()
        fx.write(os.path.join(OUT, GHOST_NAME + ".ogg"), y, SR)
        print("wrote audio/flamer/%s.ogg  %.3f s  %d ch  peak %.2f dBFS (unmastered; played at %.2f dB)" % (
            GHOST_NAME, len(y) / SR, y.shape[1], fx.peak_db(y), GHOST_PLAY_DB))
    else:
        print("(the ghost layer: once ps2.py has mastered the loop, python3 -B audio/flamer.py %s)" % GHOST_NAME)


if __name__ == "__main__":
    main(sys.argv[1:])
