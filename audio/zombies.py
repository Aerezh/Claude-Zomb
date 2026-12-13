#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): the game's zombie and Shade voices are now ElevenLabs takes processed by audio/zombies_el.py
(zmoan, zsnarl, zshriek, zroar, zpain, zdeath) and audio/shade_el.py (sblink, swhisper, shiss), which import this
file's voicing, edge, band fit, Shade layers and mastering (master_shape, shade_shape) unchanged. Running this file
would overwrite those files with the old library build below (and write audio/credits/zombies.json, whose recordings
no longer ship). Kept for reference and as their toolkit.

Zombie and Shade vocals, remade in the PS2 style (brief section 2.G): processed human performances
at the core (recorded growls, groans and grunts, pitched by playback rate, layered two or three deep,
saturated, voiced for a TV with chest at 80-250 Hz and an edge at 1-4 kHz), short barks instead of
5 s drones, dry (the game's Spu/Cave room is added live), mono. Synthesis only where the library has
nothing: the Shade (its thump, grunt, hum, stare and the minds it carries: the ghost toolkit of
flamer.py, the heavy guns' overload, lich.py's sub-voice and skull), the whisperers' vowel formants (excited by a recorded breath), the throat fry layers and a
few bubbles.

Writes UNMASTERED 48 kHz mono .ogg files to audio/zombie/ (ps2.py masters them later at store 22050:
this generator never masters its own outputs), audio/credits/zombies.json and audio/zombie_levels.json.
Seeded: a re-run gives the same files.

    python3 audio/zombies.py [group ...]       e.g. python3 audio/zombies.py zmoan sblink

WHERE THEY PLAY (scripts/enemy.gd _vocal: play3d_pitched(Sfx.pick(group), head, vol, pitch, 0.08, dist);
Sfx.pick never repeats a variant twice in a row; the 3D distance low-pass dulls far voices, so the
identity lives at 300 Hz-4 kHz)
  walkers pitch 1.0, runners 1.08, brutes 0.85; Shade (etype "shade") idles on swhisper at 1.0.

THE EDGE (every creature voice): the 1.4-6 kHz bite is the recording's own harmonics (edge(): its clean
200-1200 Hz band overdriven, only what the drive makes above 1.4 kHz kept, two throat formant peaks),
not band noise. An earlier white-noise "rasp" layer, lifted up to 14 dB by the band fit, made the
identity band read as flat noise (1-4 kHz spectral flatness -3.2 to -4.5 dB, white noise -2.6); it is
gone, and fit_bands may now tilt a band by at most 6 dB (a voicing touch, not a lift of a noise floor).

THE SOUNDS (group, count, who plays it -> what it is now)
  zmoan_0..5    idle moan of walkers (-3 dB, 45 m) and brutes (+1 dB, pitch 0.85), on rising (-1 dB).
                1.55-2.3 s swells of 1-3 syllables, f0 70-130 Hz, an "uh/oh/aa" throat, fry, an in-drawn
                breath before one. Each variant a different performance and source:
                0 gregoryweir's zombie moan pitched -15 % over a fry undertone; 1 two syllables of a dense
                stilgar growl (monster_growls_2 cut05), the first rising, the second sagging, over an "a"
                fry; 2 a long stilgar growl as a slow "ooh" swell after a drawn-in breath; 3 a stilgar
                growl pitched -18 % with a synthetic "uh-aah" fry voice under it (-7 dB); 4 a stilgar
                growl (monster_growls_2 cut01) carved into three syllables "uh-oh-aa", the synthetic fry
                voice under it at -7 dB for the vowel shapes; 5 stilgar's beast laughter slowed to
                0.75x: a stuttering, syllabic "uh-uh-uhh".
  zsnarl_0..3   runners'/walkers' lunge snarl (+1 dB) and attack snarl (-1 dB). 0.85-1.05 s stilgar monster
                growls (pitched -4..-10 %) over a bear growl (pitched -20 %), their overdriven edge, a low
                teeth/hiss edge cut from the alligator hiss at 3-6.5 kHz (-22 dB) following the growl;
                front-loaded (falls 13-17 dB).
  zshriek_0..2  runners (pitch 1.08: idle, lunge, attack). 0.9-1.2 s harsh shrieks: 0 nick121087's CC0
                scream (0.55-1.85 s) held, a piercing-shriek whistle pitched down under it; 1 a rising
                squeal: stilgar's pig squeals pitched +35/+50 % open it and the scream's last, breaking
                0.85 s (1.9-2.75 s, no overlap with 0) rises -6 % -> +14 % out of them, whistle under it;
                2 UncleSigmund's CC0 yell pitched +40 % with the whistle. A fry layer for chest.
  zroar_0..1    brutes (pitch 0.85: idle +1 dB, attack -1 dB). 1.7-1.8 s open-vowel roars: stilgar
                growls pitched -12/-15 % over a bear growl pitched -28 %, a fry, saturated, the growl's
                overdriven edge, held up by slow compression, then a natural 0.45-0.6 s release.
  zpain_0..3    hit reactions (-3..+1 dB, 35 m; can repeat every hit). 0.45-0.65 s barks (incl. the
                exhale): stilgar's male pain grunts (cuts 01/05/03/08) pitched -21..-26 %, a fry layer
                following them, a light tanh drive on the bark, its overdriven edge added after the
                voicing, the ragged exhale after the bark; front-loaded. (A hard drive on the whole mix
                intermodulated into a noise wash at 1-4 kHz: removed.)
  zdeath_0..2   70 % of deaths (-3 dB, 40 m). 1.15-1.55 s: a creaky dying groan whose pitch falls by a
                third or more (held up by slow compression), driven and given its edge on its own,
                running into a death rattle (stilgar's pig snorts slowed to 0.5x: 15-25 Hz throat
                pulses) with a gurgle (stephan's wet slime smacks pitched -40 %, band-passed, their
                onsets softened, plus a few synthetic bubbles); the rattle is low-passed at 2.5 kHz AFTER
                the groan's drive, so no smack reaches 4-10 kHz.
  THE SHADE (Nov 22 remake, body and mind: the new PS2 style of flamer.py / lich.py / the heavy guns; synthesis
  and four credited PD recordings, the alligator hiss used twice; see THE SHADE section in the code).
  Why: the Nov 18 files were thin next to
  that style (sblink 25-80 Hz -31..-38 dBFS and D_tv 0.2-0.4: on a TV the blink and the eye flash were a pop
  and a hum; shiss a front-loaded hiss gone before the flash). Now: the blink is a creature's body (the guns'
  weight and overload) with the psychic tear grafted in (the 500-4k band +1.9..3.9 dB at 0.1-0.3 s, the flash
  12-19 % at 250-2k), the whisper the minds it has taken (it stays a whisper at the box's 0.6-0.7x), the stare
  a charge held to the flash with an alligator's top. The other zombie groups are untouched (bit-identical).
  sblink_0..2   the Shade's blink (0 dB, 45 m, both ends of every blink: two variants at once), its eye flash
                at pitch 0.45 (+4 dB), the sacrifice box's swallow at 0.55 (+2 dB). 0.95-1.3 s: a body torn
                out of space and shoved back in. An air crack (0.7 ms) and a pressure shove (150-900 Hz);
                thick bone snapping (stilgar's snapping spaghetti pitched to 0.55-0.8x, three snaps in 40 ms)
                and a rattle of bony clicks while the x-ray skeleton shows (to 0.17 s); the deep body thud: a
                saturated falling sine (1.75x -> 86-94 Hz, held 90 ms, t60 0.3-0.36 s, 14 dB into an
                asymmetric tanh: its harmonics reach a TV) under a low-mid flesh knock (gregoryweir's dull
                thud pitched to 0.56-0.66x and high-passed at 100 Hz, plus body modes at 118-430 Hz, all
                above the thump's end so nothing beats against it: the recording's own 41-51 Hz boom would
                land at 25-30 Hz, a rumble no TV plays and the same waveform in every variant, so the two
                blinks heard at once beat); space torn and the minds torn through it from 60-85 ms (its
                place, its level and the AGC dip's time differ per variant): three short cries (a
                man's, a woman's, a child's formant voice, period-doubled) dissolving inside a burst whose
                spectrum is pulled apart by a growing +-300-450 Hz frequency shift, a zipper comb and a
                crackle of rips, given a throat's bite and driven dense; the creature itself, a grunt through
                its sewn lips ("mmph": a nasal formant voice at 84-98 Hz falling, period-doubled with fry, a
                sub-voice an octave down, a hollow skull comb, the lips' antiresonance, its overdriven
                harmonics as the 1.2-5 kHz edge; high-passed at 125 Hz so the sub band is the thump's alone);
                one muffled heartbeat (lub-dub 0.22 s apart, 80-600 Hz, at 0.31-0.36 s); a dragged-air tail
                (noise sinking 3 kHz -> 420 Hz, swelling once at 0.3-0.4 s, an irregular 15 -> 7 Hz flutter).
                The held body: the low band hard-clipped 9 dB under its peak and the first 0.24 s flat-topped
                5 dB (the guns' overload), the camcorder AGC pump (3.5-4.5 dB: the tail swells back), and after
                the mix rule a last 2.5 dB flat-top (shade_shape). High-passed at 35 Hz (4th order): under
                0.2 % of the power is below 30 Hz, so the weight is the thump and its harmonics (25-80 Hz
                -26.6..-29.6 dBFS and 80-250 Hz -15.5..-17.7 in the loudest 400 ms, D_tv 1.9-2.5), and at
                0.45x / 0.55x at most 4 % lands under 30 Hz. The end pitch is chosen for the pitched
                uses: at 0.45x the thump ends at 39-42 Hz (the flamer's 38.5 Hz), the snaps become heavy
                cracks, the tear a 0.2-3.4 kHz rip with low moaning in it and the heartbeat a slow 0.49 s
                double beat; at 0.55x the thump ends at 47-52 Hz.
  swhisper_0..3 the Shade's idle voice (1.0, -2/-3 dB, 40-45 m) and the sacrifice box (0.6-0.7, -8/-2 dB).
                1.55-2.05 s: the minds it has taken speaking inside your head. 3-5 whisperers per file
                (ezwa's recorded breath through moving vowel formants; formant shifts 0.95-1.28: men,
                women, children), half of them reversed, each made a ghost (doubled 6-16 cents off and
                12-35 ms late, a <1.2 Hz frequency-shifted copy, dark when quiet and bright at its
                crests); "close" ones dry and bright with a mouth's proximity at 420 Hz and quicker
                syllables, "far" ones dull and thin arriving out of their own reversed reverb (the swell
                stops 25 ms into the voice: no tail); "pressed" ones with narrower formants and a strained
                half-voice under the breath. One mind surfaces: a breathy voiced "ah-oh" rising 2-4
                semitones and dissolving. One or two wet clicks of lips at your ear. Under it all, at
                -15..-17 dB, its own hum through the stitches: a tuneless "mm - mmm - mm" phrase at
                98-126 Hz (60-88 Hz in the box), high-passed at 95 Hz, lightly driven. The breath's air
                (5.5-9 kHz) is the cluster's own sibilance through an exciter. Dry, mono.
  shiss_0..1    the stare charging (+2 dB, 30 m; it starts on the arrival blink's frame, the eyes flash
                0.7-1.4 s later). 1.4-1.45 s: a strained breath forced out through the nose and the stitched
                lips (a nasal fricative "hnnn" whose formants rise with the strain, the threads fluttering
                at 17 -> 30 Hz, air whistling through two or three stitch gaps, clenched teeth behind them,
                the alligator hiss as texture through a moving formant and its 6-9.5 kHz top as air
                whistling out between the stitches), within 4-6 dB of its climax by 50 ms, sagging as the
                breath runs out (-7..-8 dB at 0.3 s), then the pressure building: the breath surging with
                each beat of a quickening heartbeat (1.4 -> 4 beats/s), a steady sub rising 48 -> 54 Hz (one
                partial and its locked 2nd, out of every drive), 3-4 whisperers pouring in (half reversed)
                and two voices rising a fifth out of their own reversed reverb with a crack, an ear-ring
                climbing 3.4 -> 4.7 kHz, a strained hum through the stitches rising 100 -> 145 Hz; the
                climax from ~0.9 s held to 1.3-1.36 s, then a 0.12 s release. Rounded by a 4 dB asymmetric
                drive. shade.gd keeps the player and pulls it away (-30 dB in 80 ms) when the eyes flash or the
                stare is called off (_cut_stare_snd), so the flash lands on its own: the charge holds high up to
                it, and in Godot the stare (+2) and the flash (+4) both hit the +3 dB max_db clamp close up.

THE CHAIN (master_shape, every file): band fit to the brief's windows (a smooth zero-phase EQ, flat
per band with soft steps at the edges, at most 6 dB, judged on the chain's in-memory preview), trim
and a natural end (finish), the peak-to-loudness ratio the mix rule needs (fit_crest: plain files aim
their peak near the top of the reference's window; E1 files 1.2 dB above its floor, and at most 2
light transient passes, so the body after a pop is never carved out), the first-100 ms peaks of
swells limited to the row's crest100 (tame_onset), a second band fit of at most 2 dB, then the mix
rule on the exact mastered preview (fx.match_ref; the peak window and the end rule re-checked: a peak
over the window is limited, one under it gets one light onset sharpening).

TARGETS MISSED ON PURPOSE (ps2check on mastered copies; every HARD check passes on all 31 files but the
<80 Hz cap of the Shade's shiss, missed on purpose: see THE SHADE (Nov 22) below):
  - reverb "dry" (most files flagged): the check counts any >= 6 dB rise of the 10 ms envelope after
    t20 as an echo bump; here they are syllables, glottal-fry, growl and rattle pulses and the Shade's
    throb pulse. No file carries a baked room or a discrete echo.
  - zdeath_0/1/2 t20 (300-900): creaky voice: the fry's glottal pulses swing the 5 ms envelope
    10-15 dB, so the first trough after the peak reads as the -20 dB point (on 20/50 ms envelopes the
    groan holds 0.4-1.3 s).
  - band shares the sources cannot reach without lifting a noise floor more than 6 dB (the old fit
    reached them by +13..+24 dB lifts of noise): zshriek_0/2 80-250 Hz 0.3-0.4 % (3-12; the scream and
    yell recordings have no chest, the old shrieks had 0.0 %); zshriek_1 >6k under 1 % (1-6; the pig
    squeals and the scream's end are dark); zroar_0 2-6k 4-5 % (5-15); zdeath_1 2-6k about 3 % (3-12);
    zsnarl_1 80-250 28 % and 2-6k 7 % (10-28 / 8-20; monster_growls cut06 is the darkest growl);
    swhisper_2 >6k 3 % (5-15; the recorded breath has little above 6 kHz, more air turned it to hiss).
  - edge misses of a few ms or tenths of a dB, left as they are: zshriek_0 t20 about 920 ms (900),
    attack of a snarl/pain bark a few ms under 10 / 5 ms where the recording hits at once, zdeath_1
    crest100 about 13 (9-13).
  - THE SHADE (Nov 22) breaks its brief rows on purpose, to the new style the user approved (the 2026-11-22
    study, section 4: weight, overload, a held body, a voice made of layers), as the heavy guns did:
    sblink (its <80 Hz share 4.4-4.6 %, inside the HARD cap of 15 %: the weight is the 86-94 Hz thump,
    80-250 Hz 39-42 %) crest100 7.4-8.2 (8-13: the held, flat-topped body, within 6 dB for 117-136 ms),
    and at 0.45x the eye flash is a strike with a 39-42 Hz floor (<80 26-31 %, 80-250 52-55 %, 250-2k
    12-19 %), not the old 80-160 Hz hum; its kurtosis (4.6-4.7 in the loudest 400 ms; the heavy guns
    2.0-2.7) is that of a 1 s pop whose held body is 0.12-0.14 s (2.6-2.7 at 0.45x); shiss <80 Hz 5-6 %
    (HARD cap 0.5 %: the steady
    pressure sub and the heartbeat), 80-250 13 % (3), 250-2k 36 % (10-30), >6k 4.5-5.8 % (15-35), centroid
    2.0-2.1 kHz (3-6 k), attack 160-180 ms and t20/tail40 short (the stare CHARGES: its climax is 0.9-1.36 s
    in, where the eyes flash, then a 0.12 s release); swhisper 80-250 6-7.4 % (<= 5: its hum through the
    stitches) and >6k 3.1-5.9 % (5-15: the ghost voices are dark when quiet). "dry": the heartbeats, the
    throb, the rips and the AGC swell read as echo bumps; no Shade file carries a room.
  - 1-4 kHz spectral flatness (not a brief target, an independent check's tell): most creature files
    now -5 to -12 dB (old remake -3.2 to -4.5); zshriek_0, zroar_1, the snarls and zmoan_0 sit at -4.5
    to -5.7 because the brief's 2-6 kHz windows tilt the spectrum: the source recordings alone, EQ'd
    into the same windows, measure -4.0 to -6.3 (growls cut01/02, the moan, pain cut01). The Shade's
    hiss, whispers and blink air are noise by design (the recorded alligator hiss and breath measure
    -4.7 to -4.9).

SOURCES (lib/; every use is listed per output in audio/credits/zombies.json)
  stilgar (PD): monster_growls, monster_growls_2, male_pain_grunts, man_grunts_like_pig, beast_laughter
  gregoryweir (PD): zombie_moan;  U.S. Fish and Wildlife Service (PD): alligatorhiss (the Shade's stare)
  Shizhao (CC BY 3.0): bear_growl;  stephan (PD): piercing_shriek, slime_wet_smacking
  ezwa (PD): heavy_breathing_2 (the whisperers' breath, the Shade's taken minds)
  stilgar (PD): breaking_spaghetti (the Shade's bone snaps);  gregoryweir (PD): dull_thud (its flesh thud)
  U.S. Fish and Wildlife Service (PD): alligatorhiss also gives the stare's forced breath its texture and top
  nick121087 (CC0): demonic woman scream;  UncleSigmund (CC0): "ahhh" yell (both wordless)
The synthetic fry voice is the formant model of screams.py's render_voice, copied below (_render_voice)
so this generator does not depend on a module it does not own. The Shade's voices use flamer.py's ghost
voice (gvoice, fshift, spectral, preverb, dissolve), copied below for the same reason, with closed-mouth
(nasal) vowels added; its thump, overload and preclip follow guns.py, its sub-voice and skull lich.py.

LEVELS: each file meets the brief's mix rule against the file it replaces (E2: Mmax; sblink E1 on Lbar:
with its weight back, D 2.4-2.8, its full-range Mmax is -15.5 / -14.1 / -14.0, 0.0-0.3 dB from the Nov
18 remake's). The Shade's files go through shade_shape: master_shape, the blink's last flat-top, and
their peak as the game loads it (.wav) kept at or under -0.25 dBFS (ps2.py would trim it to -0.10, the
edge of the peak window; the stare at parity lands there). OFFSET holds deliberate settings (dB re
parity) for swhisper: the old files span 2.8 dB (Mmax -12.9 .. -15.7), more than the brief's 2 dB group
spread allows; the settings pull the group in (the measured result is in zombie_levels.json); and
sblink_0 +0.6 dB (E1 on the remade blinks' own D spreads the three by 2.2 dB; pulled in to 1.5).
zombie_levels.json (the old integrated-loudness targets) is superseded by the mix rule and is rewritten
here as a record of the new levels.
"""
import json
import os
import sys
import warnings

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True

import numpy as np

import ps2fx as fx

SR = fx.SR
OUT = os.path.join(fx.AUDIO, "zombie")
GROUPS = {"zmoan": 6, "zsnarl": 4, "zshriek": 3, "zroar": 2, "zpain": 4, "zdeath": 3,
          "sblink": 3, "swhisper": 4, "shiss": 2}
LEVELS = os.path.join(fx.AUDIO, "zombie_levels.json")
cr = fx.Credits("zombies")


# ------------------------------------------------------------------ sources

def src(name, out, use, start=None, end=None):
    """A lib recording at SR, mono, peak 1, recorded in the credits for `out`."""
    x, _, _ = cr.load(name, output="audio/zombie/%s.ogg" % out, use=use, start=start, end=end, sr=SR, quiet=True)
    x = x - np.mean(x)
    return x / (np.max(np.abs(x)) + 1e-12)


# ------------------------------------------------------------------ the formant voice model
# A copy of render_voice / seg / VOWELS from screams.py (owned by the screams generator; copied so
# this generator does not depend on it): a glottal pulse train with jitter, shimmer, vibrato, pressed
# phonation and an optional sub-octave fry pulse, through five moving formant resonators, at 44.1 kHz.

VSR = 44100
VOWELS = {
    "a": ([880, 1280, 2700, 3500, 4500], [110, 120, 170, 250, 320]),
    "o": ([570, 920, 2550, 3400, 4300], [90, 100, 160, 240, 320]),
    "u": ([390, 880, 2350, 3300, 4200], [80, 100, 160, 240, 320]),
    "e": ([640, 1760, 2620, 3500, 4400], [90, 110, 160, 240, 320]),
    "i": ([340, 2250, 2950, 3600, 4500], [70, 120, 170, 250, 320]),
    "n": ([290, 1100, 2300, 3300, 4300], [60, 350, 350, 350, 420]),
    "l": ([380, 1050, 2650, 3400, 4300], [80, 140, 200, 260, 320]),
}


def _vseg(dur, ph, f0, amp, breath=0.08):
    return {"dur": dur, "ph": ph, "f0": f0, "amp": amp, "breath": breath}


def _smooth_noise(n, rate, rng):
    k = max(2, int(n / VSR * rate) + 2)
    pts = rng.uniform(-1, 1, k)
    return np.interp(np.linspace(0, k - 1, n), np.arange(k), pts)


def _render_voice(segments, rng, crack_prob=0.25, rough_amt=0.22, jitter_amt=0.012, vib_amt=0.028, vib_rate=None,
                  tp=0.32, tn=0.12, subharm=0.0):
    """segments: dicts {dur, ph, f0, amp, breath}; values are targets reached at the END of each
    segment (linear glide). Same rng draws in the same order as screams.render_voice."""
    from scipy.signal import butter, lfilter, sosfilt
    times = [0.0]
    for s in segments:
        times.append(times[-1] + s["dur"])
    n = int(times[-1] * VSR)
    t = np.arange(n) / VSR
    tracks = {}
    for k in ["f0", "amp", "breath"]:
        tracks[k] = np.interp(t, times, [segments[0][k]] + [s[k] for s in segments])

    def shape(i):
        ph = segments[i]["ph"]
        if ph in VOWELS:
            return VOWELS[ph]
        for j in range(i + 1, len(segments)):
            if segments[j]["ph"] in VOWELS:
                return VOWELS[segments[j]["ph"]]
        return VOWELS["a"]
    fmt_f = np.zeros((5, n))
    fmt_b = np.zeros((5, n))
    s0 = shape(0)
    for f in range(5):
        fmt_f[f] = np.interp(t, times, [s0[0][f]] + [shape(i)[0][f] for i in range(len(segments))])
        fmt_b[f] = np.interp(t, times, [s0[1][f]] + [shape(i)[1][f] for i in range(len(segments))])
    f0 = tracks["f0"]
    vr = vib_rate if vib_rate else rng.uniform(5.0, 6.5)
    vib = 1 + vib_amt * np.sin(2 * np.pi * vr * t) * np.clip(t / 0.4, 0, 1)
    drift = 1 + 0.035 * _smooth_noise(n, 3.0, rng)
    jit = 1 + jitter_amt * _smooth_noise(n, 180.0, rng)
    f0 = f0 * vib * drift * jit
    if rng.uniform() < crack_prob * 4:
        for _ in range(rng.integers(1, 3)):
            if rng.uniform() < crack_prob * 2:
                c0 = rng.uniform(0.25, 0.8) * times[-1]
                cl = rng.uniform(0.06, 0.16)
                m = (t > c0) & (t < c0 + cl)
                f0[m] *= rng.uniform(1.18, 1.35)
    ph = np.cumsum(f0 / VSR)
    p = ph % 1.0
    cyc = np.floor(ph).astype(int)
    g = np.where(p < tp, 0.5 * (1 - np.cos(np.pi * p / tp)),
                 np.where(p < tp + tn, np.cos(np.pi * (p - tp) / (2 * tn)), 0.0))
    src_ = np.diff(g, prepend=0.0) * VSR / np.maximum(f0, 50.0) * 0.08
    shimmer = 1 + 0.12 * _smooth_noise(n, 90.0, rng)
    rough = 1 - rough_amt * (cyc % 2) * np.clip(tracks["amp"], 0, 1)
    voiced = src_ * shimmer * rough * tracks["amp"]
    if subharm > 0.0:
        sub_p = (ph * 0.5) % 1.0
        voiced += np.where(sub_p < 0.12, np.sin(np.pi * sub_p / 0.12), 0.0) * subharm * tracks["amp"] * 0.6
    asp = sosfilt(butter(2, [700 / (VSR / 2), 7000 / (VSR / 2)], btype="band", output="sos"),
                  rng.standard_normal(n)) * (0.35 + 0.65 * g)
    y = voiced + asp * tracks["breath"] * 0.5
    for f in range(5):
        out = np.zeros(n)
        z = np.zeros(2)
        for i in range(0, n, 64):
            r = np.exp(-np.pi * fmt_b[f, i] / VSR)
            b1 = 2 * r * np.cos(2 * np.pi * fmt_f[f, i] / VSR)
            b2 = -r * r
            o, z = lfilter([1 - b1 - b2], [1, -b1, -b2], y[i:i + 64], zi=z)
            out[i:i + 64] = o
        y = out
    return np.diff(y, prepend=0.0), n


def synth_voice(segs, rng, **kw):
    """The formant voice at SR, peak 1."""
    segs = list(segs[:-1]) + [tuple(segs[-1][:4]) + (0.0,)]      # no breath left hanging at the end
    y, _ = _render_voice([_vseg(*s) for s in segs], rng, **kw)
    y = fx.resample(y, VSR, SR)
    return y / (np.max(np.abs(y)) + 1e-12)


# ------------------------------------------------------------------ processing

def voice(x, hp=70, chest=(170, 3.0), presence=(2400, 3.0), lp=8500, drive=6.0, kind="tanh", wet=1.0, post_hp=None):
    """The era's voicing for a creature voice: high-pass the rumble, chest at 150-200 Hz, presence
    at 2-3 kHz, a low-pass, then tanh saturation (keeps the peak); post_hp high-passes again after
    the saturation (asymmetric drive leaves an envelope-following offset: low-frequency thump)."""
    y = fx.highpass(x, SR, hp, order=2)
    if chest:
        y = fx.peak(y, SR, chest[0], chest[1], q=0.8)
    if presence:
        y = fx.peak(y, SR, presence[0], presence[1], q=0.9)
    if lp:
        y = fx.lowpass(y, SR, lp, order=2)
    if drive:
        y = fx.saturate(y, drive, kind, mix=wet)
    if post_hp:
        y = fx.highpass(y, SR, post_hp, order=2)
    return y


def env_follow(x, ms=25.0):
    e = fx.follow(x, SR, 3.0, ms)
    return e / (np.max(e) + 1e-12)


def fry(dur, f0, vowel, rng, follow=None, sub=0.8):
    """A synthetic vocal-fry layer: an irregular low pulse voice with a vowel throat; optionally
    following another sound's envelope."""
    segs = [(0.03, vowel, f0 * 0.9, 0.0, 0.2), (0.08, vowel, f0, 1.0, 0.25), (dur - 0.16, vowel, f0 * 0.92, 1.0, 0.3),
            (0.05, vowel, f0 * 0.8, 0.0, 0.3)]
    y = synth_voice(segs, rng, crack_prob=0.0, rough_amt=0.6, jitter_amt=0.06, vib_amt=0.02, vib_rate=4.0,
                    tp=0.18, tn=0.06, subharm=sub)
    y = fx.pad(y, fx.n_(dur, SR))
    if follow is not None:
        y = y * fx.pad(env_follow(follow), len(y))
    return y


def bubbles(dur, rate, rng, f=(300, 1100), t=(0.008, 0.025)):
    """Wet gurgle: random bubbles, each a decaying sine whose pitch rises (how a real bubble rings)."""
    n = fx.n_(dur, SR)
    y = np.zeros(n)
    tt = 0.0
    while True:
        tt += rng.exponential(1.0 / rate)
        i = fx.n_(tt, SR)
        if i >= n:
            break
        d = rng.uniform(*t)
        k = fx.n_(d * 4, SR)
        f0 = rng.uniform(*f)
        fr = f0 * (1 + 1.5 * np.linspace(0, 1, k) ** 1.3)
        b = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-np.arange(k) / (d * SR))
        m = min(k, n - i)
        y[i:i + m] += b[:m] * rng.uniform(0.3, 1.0)
    return y / (np.max(np.abs(y)) + 1e-12)


def breath_out(dur, rng, lo=400, hi=3500):
    """The ragged exhale after a bark: throat-coloured noise, quick onset, decaying."""
    nz = fx.formants(fx.bandpass(fx.noise(dur, SR, "pink", rng), SR, lo, hi), SR,
                     [(700, 300, 6), (1300, 400, 4), (2600, 600, 3)])
    t = np.arange(len(nz)) / SR
    y = nz * np.clip(t / 0.02, 0, 1) * np.exp(-t / (dur / 4.5)) * (0.7 + 0.3 * np.sin(2 * np.pi * rng.uniform(18, 26) * t))
    return y / (np.max(np.abs(y)) + 1e-12)


def edge(x, drive=18.0, src_band=(200, 1200), lo=1400, hi=6000, f=(1250, 2600), kind="asym"):
    """The throat's 1-4 kHz edge made from the voice itself, not from noise (an exciter, as the era's
    outboard did it): the recording's clean low-mid band (its strongest harmonics, 200-1200 Hz) is
    overdriven, and only the harmonics the drive makes above 1.4 kHz are kept, with two throat
    formant peaks. They stay locked to the voice's own glottal pulses, so the band reads as a voice
    (1-4 kHz flatness of the recordings, -6 to -26 dB) where the old white rasp layer read as a
    synth's flat noise (-3 to -4.5 dB)."""
    y = fx.bandpass(x, SR, src_band[0], src_band[1], order=2)
    y = fx.saturate(y, drive, kind)
    y = fx.bandpass(y, SR, lo, hi, order=2)
    y = fx.peak(fx.peak(y, SR, f[0], 4.0, q=1.2), SR, f[1], 5.0, q=1.4)
    y = fx.lowpass(y, SR, hi, order=4)
    return y / (np.max(np.abs(y)) + 1e-12)


def from_hit(x, db=-14.0, pre=0.006):
    """Start a recording just before it gets loud (within db of its 5 ms RMS peak), so a bark starts
    on its attack instead of on a slow lead-in."""
    e = fx.rms_env(x, SR, 5.0)
    i = int(np.argmax(e >= np.max(e) * 10 ** (db / 20)))
    y = x[max(0, i - fx.n_(pre, SR)):]
    return fx.fade_in(y, SR, 3)


def hold(x, thr=-14.0, ratio=4.0, rel_ms=250.0):
    """Hold a bark's level up after its peak (slow-release compression): a groan that sustains."""
    return fx.compress(x, SR, threshold_db=fx.peak_db(x) + thr, ratio=ratio, attack_ms=10, release_ms=rel_ms, knee_db=6)


def tilt(x, db=-8.0, hold_s=0.12):
    """Front-load a sustained bark: flat for hold_s, then a dB-linear fall of `db` to the end (the
    loudest moment comes first, as in a performed snarl or roar, not at the end of a crescendo)."""
    t = np.arange(len(x)) / SR
    T = max(len(x) / SR - hold_s, 1e-3)
    return x * 10 ** (db * np.clip((t - hold_s) / T, 0, 1) / 20)


def swell(x, a, r=None, lo=0.0):
    """Fade x in over a seconds (cos) and optionally out over its last r seconds."""
    n = len(x)
    w = np.ones(n)
    k = min(n, fx.n_(a, SR))
    w[:k] = lo + (1 - lo) * (0.5 - 0.5 * np.cos(np.pi * np.arange(k) / k))
    if r:
        k = min(n, fx.n_(r, SR))
        w[-k:] *= 0.5 + 0.5 * np.cos(np.pi * np.arange(k) / k)
    return x * w


# The brief's band targets per group (2.G): % of power <80 / 80-250 / 250-2k / 2-6k / >6k.
BANDS = {
    "zmoan": [(0, 5), (15, 35), (50, 75), (3, 12), (0, 2)],
    "zsnarl": [(0, 4), (10, 28), (50, 70), (8, 20), (0, 3)],
    "zshriek": [(0, 2), (3, 12), (35, 55), (25, 45), (1, 6)],
    "zroar": [(0, 6), (18, 35), (50, 70), (5, 15), (0, 3)],
    "zpain": [(0, 4), (12, 30), (55, 75), (5, 15), (0, 2)],
    "zdeath": [(0, 5), (15, 32), (55, 75), (3, 12), (0, 2)],
    "sblink": [(0, 15), (25, 45), (35, 55), (4, 12), (0, 2)],
    "swhisper": [(0, 0.5), (0, 5), (30, 55), (30, 50), (5, 15)],
    "shiss": [(0, 0.5), (0, 3), (10, 30), (40, 60), (15, 35)],
}
MAX_EQ = {}      # per-group cap of fit_bands' first pass (dB), default 6
EDGES = [0, 80, 250, 2000, 6000, 24000]


def _shares(y, sr=SR):
    S = np.abs(np.fft.rfft(y * np.hanning(len(y)))) ** 2
    f = np.fft.rfftfreq(len(y), 1 / sr)
    tot = S.sum() + 1e-20
    return np.array([100 * S[(f >= EDGES[k]) & (f < EDGES[k + 1])].sum() / tot for k in range(5)])


def _band_curve(f, g, width_oct=0.12):
    """A zero-phase EQ curve (dB) that is g[k] inside band k, with smooth steps (logistic in
    log-frequency, about width_oct wide) at the band edges, so energy sitting near an edge moves
    with its own band."""
    lf = np.log2(np.maximum(f, 10.0))
    curve = np.full(len(f), g[0], dtype=float)
    for k in range(1, 5):
        step = 1.0 / (1.0 + np.exp(-(lf - np.log2(EDGES[k])) / width_oct))
        curve += (g[k] - g[k - 1]) * step
    return curve


def fit_bands(y, group, rel, margin=0.35, iters=8, max_db=6.0):
    """Tilt the spectrum just enough that each band's share of the power lands inside the brief's
    window (`margin` of the way in from the nearer edge): a smooth, zero-phase EQ, flat inside each
    band with soft steps at the band edges, at most max_db per band (6 dB: a voicing touch, never a
    lift that turns a quiet noise layer into the band's content; a band the sources cannot reach is
    left short and its reason written in the header). Judged on the chain's in-memory
    preview (the mastering's droop and ceiling included)."""
    win = BANDS[group]
    P = fx.n_(0.25, SR)                      # zero padding both sides: the FFT EQ is circular
    n0 = len(y)
    y = np.concatenate([np.zeros(P), y, np.zeros(P)])
    f = np.fft.rfftfreq(len(y), 1 / SR)
    total_db = np.zeros(5)
    for _ in range(iters):
        # measured on the sound as it will be cut (the brief's shares use one Hann window over the
        # whole file, so padding would change which part of the sound they weight)
        p, psr = fx.preview(y[P:P + n0], SR, rel, exact=False)
        sh = _shares(p, psr)
        want = np.array([np.clip(sh[k], lo + margin * (hi - lo), hi - margin * (hi - lo)) for k, (lo, hi) in enumerate(win)])
        if np.all(np.abs(want - sh) < 0.5):
            break
        g = 10 * np.log10((want + 1e-3) / (sh + 1e-3))
        g = np.clip(g, -max_db - total_db, max_db - total_db)
        total_db += g
        y = np.fft.irfft(np.fft.rfft(y) * 10 ** (_band_curve(f, g) / 20), len(y))
    return y[P:P + n0]


def fit_crest(y, rel, slack=0.3):
    """Give the render the peak-to-loudness ratio the mix rule needs: after match_ref sets the level,
    the peak must land in the reference's window (brief 3, rule 5). Limits the peaks if the render is
    too peaky; sharpens the onsets a little (at most 3 transient passes, 2 for E1) if it is too dense,
    and reports the gap it could not close (returns it).
    The aim: plain files near the top of their window (peak_ref - slack); E1 files (sblink) 1.2 dB
    above the window's floor (peak_ref - 1.5 - E1drop): their full-range level drops by E1, and
    aiming them at the old peak would demand a peak-to-loudness ratio that only repeated transient
    shaping reaches, which carves the body after the pop into a hole."""
    t = fx.target(rel)
    y = fx.normalize(y, 0.0)
    passes = 0
    for _ in range(10):
        L = fx.mmax(y, SR)
        if t["e1"]:
            _, D, _ = fx.loudness(y, SR, "M")
            L_new = t["Lbar_ref"] + D / 2
            peak_aim = min(t["peak_ref"] - slack, t["peak_ref"] - 1.5 - max(0.0, (t["D_ref"] - D) / 2) + 1.2)
        else:
            L_new = t["L_ref"]
            peak_aim = t["peak_ref"] - slack
        L_new += OFFSET.get(rel, 0.0)
        pm_want = peak_aim - L_new
        pm = fx.peak_db(y) - L
        if pm < pm_want - 0.4:
            if passes >= (2 if t["e1"] else 3):
                return y, pm - pm_want
            # too dense for the reference's peak window: sharpen the onsets (syllable and bark
            # attacks) until the peak sits where the mix rule needs it
            y = fx.normalize(fx.transient(y, SR, attack_db=3.0, sens_db=3.0), 0.0)
            passes += 1
            continue
        if pm <= pm_want + 0.3:
            return y, pm - pm_want
        y = fx.normalize(fx.limit(y, SR, -(pm - pm_want) * 1.1, release_ms=40, lookahead_ms=1.5), 0.0)
    return y, pm - pm_want


def tailoff(x, sec, depth_db=48.0, curve=1.0):
    """A natural release over the last `sec`: a dB-linear (exponential) fall of depth_db, like a
    voice running out of breath, instead of a cosine fade that drops off a cliff at its end."""
    n = min(len(x), fx.n_(sec, SR))
    y = x.copy()
    y[-n:] *= 10 ** (-depth_db * np.linspace(0, 1, n) ** curve / 20)
    return y


def release(y, sec=0.25, depth_db=50.0):
    """If the render still sounds at its end (the last 30 ms above -55 dB re peak), let it die away:
    an exponential decay over its last `sec` (a dB-linear fall of depth_db, like a voice running out
    of breath), so finish() never has to chop it."""
    k = fx.n_(0.03, SR)          # the last 30 ms (a natural run-down that is already low is left alone)
    if 20 * np.log10(np.sqrt(np.mean(y[-k:] ** 2)) / (np.max(np.abs(y)) + 1e-12) + 1e-12) <= -55:
        return y
    n = min(len(y), fx.n_(sec, SR))
    y = y.copy()
    y[-n:] *= 10 ** (-depth_db * np.linspace(0, 1, n) ** 1.2 / 20)
    return y


# Deliberate offsets from exact parity (settings, dB, inside the +-1.5 dB window; the mastered result
# lands within about 0.3 dB of them): the old swhisper files span 2.8 dB (Mmax -12.9 .. -15.7), more
# than the brief's 2 dB group spread allows; these pull them in.
OFFSET = {"zombie/swhisper_0": 0.2, "zombie/swhisper_1": 1.0, "zombie/swhisper_2": -0.5, "zombie/swhisper_3": -0.6,
          "zombie/sblink_0": 0.6}   # the remade blink: E1 on the new D spreads the three by 2.2 dB; pulled in


CREST_MAX = {"zmoan": 14, "zsnarl": 13, "zshriek": 12, "zroar": 12, "zpain": 12, "zdeath": 13, "sblink": 13,
             "swhisper": 15, "shiss": 12}


def _crest100(y):
    """The brief's crest100 (peak over RMS in the first 100 ms after the -40 dB onset)."""
    e = fx.rms_env(y, SR, 5.0)
    st = int(np.argmax(e > np.max(e) * 10 ** (-40 / 20)))
    w = y[st:st + fx.n_(0.1, SR)]
    return 20 * np.log10(np.max(np.abs(w)) / (np.sqrt(np.mean(w ** 2)) + 1e-12)), st


def tame_onset(y, group, margin=None):
    """A swell's first 100 ms (the brief's crest100 window) carries stray spikes (a glottal pulse or
    a breath crackle on a quiet rising ramp): limit only that window's peaks to the row's crest100
    ceiling minus `margin`, fading the limiter in and out over 20 ms. The loud body is untouched."""
    c, st = _crest100(y)
    want = CREST_MAX[group] - (margin if margin is not None else {"shiss": 3.0, "zmoan": 2.5, "zdeath": 2.5}.get(group, 1.5))
    if c <= want:
        return y
    w0, w1 = st, st + fx.n_(0.1, SR)
    rms = np.sqrt(np.mean(y[w0:w1] ** 2))
    ceil = rms * 10 ** (want / 20)
    lim = fx.limit(y / ceil, SR, 0.0, release_ms=20, lookahead_ms=1.0) * ceil
    k = fx.n_(0.02, SR)
    m = np.zeros(len(y))
    m[max(0, w0 - k):w1 + 2 * k] = 1.0
    m = fx.lowpass(m, SR, 25, zero_phase=True)
    m = np.clip(m, 0, 1)
    return y * (1 - m) + lim * m


def _settle(y, rel):
    """match_ref plus this file's OFFSET, judged on the exact mastered preview."""
    y, rep = fx.match_ref(y, SR, rel)
    off = OFFSET.get(rel, 0.0)
    if off:
        # the mastered loudness does not follow a gain change exactly (VAG's coarse steps land on
        # the loud transients): step towards L_ref + offset on the exact preview, keep the best
        best = (abs(rep["miss_db"] - off), y, dict(rep))
        g = off
        for _ in range(4):
            y2 = fx.gain(best[1], g)
            p, psr = fx.preview(y2, SR, rel)
            r2 = dict(rep)
            r2.update(fx.judge_level(p, rel, psr))
            err = r2["miss_db"] - off
            if abs(err) < best[0]:
                best = (abs(err), y2, r2)
            if best[0] <= 0.2:
                break
            g = -(best[2]["miss_db"] - off)
        y, rep = best[1], best[2]
    return y, rep


def master_shape(y, rel, group, end_db=-64.0):
    """Common end of every chain: the band windows, the peak-to-loudness ratio, the one-shot
    trimming rules, the mix rule (with the peak window: if VAG and Vorbis push the mastered peak
    over the window, the peaks are limited by the excess and the level matched again)."""
    y = fit_bands(fx.pad(release(y), len(y) + fx.n_(0.1, SR)), group, rel, max_db=MAX_EQ.get(group, 6.0))
    y = fx.finish(y, SR, end_db=end_db, fade_ms=10)
    y, gap = fit_crest(release(y), rel)
    y = tame_onset(y, group)
    y = fx.finish(fx.pad(fx.normalize(y, -1.0), len(y) + fx.n_(0.05, SR)), SR, end_db=end_db, fade_ms=10)
    # second, lighter band pass: trimming and the crest shaping move the shares a little
    y = fit_bands(fx.pad(y, len(y) + fx.n_(0.05, SR)), group, rel, margin=0.3, iters=4, max_db=2.0)
    y = fx.finish(fx.normalize(y, -1.0), SR, end_db=end_db, fade_ms=10)
    y, rep = _settle(y, rel)
    for _ in range(3):
        p, psr = fx.preview(y, SR, rel)
        if fx.check_oneshot(p, psr)["end_db"] > -61:
            # limiting raised the tail re the peak: let the last 150 ms run down further
            y = tailoff(y, 0.15, 24, 1.0)
            y = fx.finish(fx.pad(y, len(y) + fx.n_(0.02, SR)), SR, end_db=end_db, fade_ms=10)
            y, rep = _settle(y, rel)
            continue
        if rep.get("peak_ok", True):
            break
        if rep["peak"] < rep.get("peak_lo", -99.0):
            # too dense for the window's floor: one light onset sharpening, then the level again
            y = fx.normalize(fx.transient(fx.normalize(y, -1.0), SR, attack_db=2.0, sens_db=3.0), -1.0)
        else:
            over = rep["peak"] - rep["peak_hi"] + 0.25
            y = fx.limit(fx.normalize(y, -1.0), SR, -1.0 - max(over, 0.2), release_ms=40, lookahead_ms=1.5)
        y = fx.finish(y, SR, end_db=end_db, fade_ms=10)
        y, rep = _settle(y, rel)
    rep["crest_gap"] = gap
    return y, rep


# ------------------------------------------------------------------ the groups

def zmoan(i, rng):
    out = "zmoan_%d" % i
    if i == 0:
        m = src("voice/zombie_moan", out, "the moan, pitched -15 % (and its overdriven harmonics: the edge)")
        m = fx.pitch(m[fx.n_(0.08, SR):], 0.85)
        f = fry(len(m) / SR, 82, "o", rng, follow=m)
        y = fx.mix([(m, 0, 0), (f, 0, -5), (edge(m), 0, -18)], SR)
        y = voice(y, chest=(150, 3.0), presence=(2200, 3.0), drive=0)
        y = fx.transient(swell(y, 0.2, 0.35), SR, attack_db=6, sens_db=4)
    elif i == 1:
        # a different throat from zmoan_0: two syllables of a dense stilgar growl, the first rising,
        # the second sagging, over an "a" fry
        m = src("voice/cuts/monster_growls_2_cut05", out, "two syllables, the first rising (-20..-13 %), the second falling (-18..-34 %)", 0.95, 2.35)
        a = m[:fx.n_(0.70, SR)]
        b = m[fx.n_(0.74, SR):]
        a = fx.varispeed(swell(a, 0.2, 0.14, lo=0.3), np.linspace(0.80, 0.87, 200))
        b = fx.varispeed(swell(b, 0.06, 0.4), np.linspace(0.82, 0.66, 200))
        y = fx.mix([(a, 0, 0), (b, len(a) / SR - 0.1, -1)], SR)
        f = fry(len(y) / SR, 74, "a", rng, follow=y)
        y = voice(fx.mix([(y, 0, 0), (f, 0, -6), (edge(y), 0, -9)], SR), chest=(160, 2.0), presence=(2200, 2.0), drive=3)
    elif i == 2:
        g = src("voice/cuts/monster_growls_cut08", out, "a slow 'ooh' swell, pitched -6..-14 % (and its overdriven harmonics: the edge)", 0.2, 2.0)
        g = fx.varispeed(g, np.linspace(0.94, 0.86, 200))
        g = swell(g, 0.1, 0.5, lo=0.2)
        bx, spans = breath_bursts(out, "the in-drawn breath before the swell")
        br = breath_bed(0.24, rng, bx, spans)
        br = fx.bandpass(br, SR, 500, 4500) * np.sin(np.pi * np.arange(len(br)) / len(br)) ** 0.8
        y = fx.mix([(br, 0, -20), (g, 0.18, 0), (edge(g), 0.18, -14)], SR)
        y = voice(y, chest=(140, 3.0), presence=(2000, 3.0), drive=0)
        y = fx.transient(y, SR, attack_db=3, sens_db=3)
    elif i == 3:
        g = src("voice/cuts/monster_growls_2_cut03", out, "growl body, pitched -18 % (and its overdriven harmonics: the edge)", 0.05, 1.95)
        g = fx.pitch(g, 0.82)
        segs = [(0.05, "u", 70, 0.0, 0.3), (0.25, "u", 95, 1.0, 0.2), (0.7, "a", 105, 1.0, 0.25),
                (0.8, "a", 80, 0.8, 0.3), (0.3, "a", 65, 0.0, 0.4)]
        s = synth_voice(segs, rng, crack_prob=0.0, rough_amt=0.5, jitter_amt=0.05, vib_amt=0.03, tp=0.22,
                        tn=0.08, subharm=0.7)
        y = fx.mix([(swell(g, 0.2, 0.45, lo=0.2), 0, 0), (s, 0, -7), (edge(g), 0, -12)], SR)
        y = voice(y, chest=(150, 4.0), presence=(2000, 2.0), drive=5)
    elif i == 4:
        # three syllables "uh-oh-aa": a recorded growl leads, carved into the syllables of a
        # synthetic fry voice that sits under it (-7 dB) for the vowel shapes
        segs = [(0.04, "a", 80, 0.0, 0.3), (0.2, "a", 115, 1.0, 0.2), (0.22, "a", 100, 0.25, 0.3),
                (0.18, "o", 120, 0.8, 0.2), (0.25, "o", 105, 0.7, 0.2), (0.12, "o", 95, 0.2, 0.4),
                (0.25, "u", 100, 0.75, 0.25), (0.55, "u", 82, 0.6, 0.3), (0.4, "u", 68, 0.0, 0.5)]
        s = synth_voice(segs, rng, crack_prob=0.0, rough_amt=0.55, jitter_amt=0.05, vib_amt=0.025, tp=0.2,
                        tn=0.07, subharm=0.8)
        g = src("voice/cuts/monster_growls_2_cut01", out, "the lead growl, pitched -6..-14 %, carved into three syllables", 0.0, 1.15)
        g2 = src("voice/cuts/monster_growls_2_cut01", out, "the lead growl's last syllable, pitched -16 %", 1.5, 2.0)
        g = fx.varispeed(g, np.linspace(0.94, 0.88, 200))
        g = fx.concat(g, fx.pitch(g2, 0.84), SR, xfade_ms=40)
        g = fx.pad(g, len(s)) * (0.2 + 0.8 * env_follow(s, 40))
        y = fx.mix([(g, 0, 0), (s, 0, -7), (edge(g), 0, -6)], SR)
        y = voice(y, chest=(160, 3.0), presence=(2200, 3.0), drive=5)
        y = swell(y, 0.15, lo=0.25)
    else:
        b = src("voice/cuts/beast_laughter_cut01", out, "syllabic 'uh-uh-uhh', slowed to 0.75x (and its overdriven harmonics: the edge)", 0.0, 1.75)
        b = fx.pitch(b, 0.75)
        f = fry(len(b) / SR, 80, "o", rng, follow=b)
        y = fx.mix([(b, 0, 0), (f, 0, -10), (edge(b), 0, -10)], SR)
        y = voice(y, hp=110, chest=(170, 1.0), presence=(2000, 4.0), drive=3)
        y = swell(y, 0.25, 0.3, lo=0.1)
    return y


def zsnarl(i, rng):
    out = "zsnarl_%d" % i
    cuts = [("voice/cuts/monster_growls_cut02", 0.0, 0.92, 0.96),
            ("voice/cuts/monster_growls_cut06", 0.0, 0.83, 0.96),
            ("voice/cuts/monster_growls_cut05", 0.0, 1.05, 0.94),
            ("voice/cuts/monster_growls_cut10", 0.0, 0.92, 0.9)][i]
    name, a, b, p = cuts
    g = src(name, out, "the snarl, pitched %+d %% (and its overdriven harmonics: the edge)" % round((p - 1) * 100), a, b)
    g = from_hit(fx.pitch(g, p))
    bear_at = [0.05, 1.85, 3.45, 5.45][i]
    br = src("voice/bear_growl", out, "animal growl layer, pitched -20 %", bear_at, bear_at + 0.9)
    br = fx.pitch(br, 0.8)
    br = fx.pad(br, len(g)) * env_follow(g, 60)
    hs = src("voice/alligatorhiss", out, "a low teeth/hiss edge, band-passed 3-6 kHz", 5.0 + i * 0.8, 6.4 + i * 0.8)
    hs = fx.bandpass(hs, SR, 3000, 6500, order=2)
    hs = fx.pad(hs, len(g)) * env_follow(g, 30) ** 1.5
    y = fx.mix([(g, 0, 0), (br, 0, -9), (hs / (np.max(np.abs(hs)) + 1e-12), 0, -22)], SR)
    y = voice(y, chest=(180, 2.0), presence=(2800, 3.0), drive=8, kind="asym", wet=0.3)
    # the snarl's 1.4-6 kHz bite: the growl's own overdriven harmonics (edge) leading, the recorded
    # hiss only a low teeth edge under it (louder, it made the identity band a noise wash)
    y = fx.mix([(y, 0, 0), (edge(g), 0, [2, 5, 2, 3][i])], SR)
    y = swell(tilt(y, [-16, -13, -13, -17][i]), [0.05, 0.05, 0.03, 0.03][i])
    return y


def zshriek(i, rng):
    out = "zshriek_%d" % i
    if i == 0:
        s = src("voice/nick121087_demonic_woman_scream_cc0_freesound", out, "shriek, pitched +6 %", 0.55, 1.85)
        s = hold(from_hit(fx.pitch(s, 1.06)), -12, 3.0)
        w = src("voice/piercing_shriek", out, "whistle layer, pitched to 0.45x", 1.0, 2.0)
        w = fx.pitch(w, 0.45)
        y = fx.mix([(s, 0, 0), (fx.pad(w, len(s)) * env_follow(s), 0, -12)], SR)
    elif i == 1:
        # a rising squeal, not zshriek_0's held shriek: stilgar's pig squeals pitched up open it, the
        # scream's last, breaking 0.75 s (none of it shared with zshriek_0) rises out of them
        q1 = src("voice/cuts/man_grunts_like_pig_cut12", out, "squeal onset, pitched +35 %")
        q2 = src("voice/cuts/man_grunts_like_pig_cut08", out, "second squeal, pitched +50 %")
        q = fx.mix([(fx.pitch(q1, 1.35), 0, 0), (fx.pitch(q2, 1.5), 0.13, -3)], SR)
        s = src("voice/nick121087_demonic_woman_scream_cc0_freesound", out, "the rising shriek, pitched -6 % rising to +14 %", 1.9, 2.75)
        s = fx.varispeed(s, np.linspace(0.94, 1.14, 200))
        s = swell(s, 0.12, lo=0.15)
        w = src("voice/piercing_shriek", out, "whistle layer, pitched to 0.55x", 0.3, 1.3)
        w = fx.pitch(w, 0.55)
        y = fx.mix([(q, 0, 0), (s, 0.16, -1), (fx.pad(w, len(s)) * env_follow(s), 0.16, -14)], SR)
    else:
        s = src("voice/unclesigmund_ahhh_cc0_freesound", out, "yell, pitched +40 % into a shriek", 0.05, 1.75)
        s = fx.pitch(s, 1.4)
        w = src("voice/piercing_shriek", out, "whistle layer, pitched to 0.5x", 1.6, 2.6)
        w = fx.pitch(w, 0.5)
        y = fx.mix([(s, 0, 0), (fx.pad(w, len(s)) * env_follow(s), 0, -10)], SR)
    y = fx.mix([(y, 0, 0), (fry(len(y) / SR, [150, 140, 160][i], "a", rng, follow=y, sub=0.4), 0, -12)], SR)
    y = voice(y, hp=120, chest=(220, 3.0), presence=(2600, 4.0), lp=9000, drive=[5, 8, 8][i], kind="asym", wet=0.3)
    y = swell(tilt(y, [-24, -15, -12][i], 0.2), [0.045, 0.03, 0.03][i])
    return y


def zroar(i, rng):
    out = "zroar_%d" % i
    if i == 0:
        g = src("voice/cuts/monster_growls_cut01", out, "the roar, pitched -12 % (and its overdriven harmonics: the edge)", 0.0, 1.6)
        g = fx.pitch(g, 0.88)
        bear_at = 0.0
    else:
        g = src("voice/cuts/monster_growls_cut07", out, "the roar, pitched -15 % (and its overdriven harmonics: the edge)", 0.0, 1.45)
        g = fx.pitch(g, 0.85)
        bear_at = 8.85
    br = src("voice/bear_growl", out, "animal roar layer, pitched -28 %", bear_at, bear_at + 1.3)
    br = fx.pitch(br, 0.72)
    br = fx.pad(br, len(g)) * env_follow(g, 80)
    g = from_hit(g, -10, 0.03)
    br = fx.pad(br, len(g))
    f = fry(len(g) / SR, 62, "a", rng, follow=g)
    y = fx.mix([(g, 0, 0), (br, 0, -7), (f, 0, -10)], SR)
    y = voice(y, chest=(150, 4.0), presence=(1800, 3.0), lp=8000, drive=8, kind="asym", wet=0.25, post_hp=90)
    # the 1.4-6 kHz edge: the growl's own overdriven harmonics (the recordings, pitched down, carry
    # little above 2 kHz), not band noise
    y = fx.mix([(y, 0, 0), (edge(g), 0, [0, -3][i])], SR)
    y = hold(y, -16, 3.0, 300)                    # the roar holds its breath: no dips mid-roar
    y = tailoff(swell(tilt(y, [-9, -11][i], 0.3), 0.07), [0.6, 0.45][i], [36, 45][i], [1.6, 1.3][i])
    return y


def zpain(i, rng):
    out = "zpain_%d" % i
    name, p = [("voice/cuts/male_pain_grunts_cut01", 0.84), ("voice/cuts/male_pain_grunts_cut05", 0.86),
               ("voice/cuts/male_pain_grunts_cut03", 0.8), ("voice/cuts/male_pain_grunts_cut08", 0.8)][i]
    g = src(name, out, "the pained bark, pitched %+d %%; its overdriven harmonics are the 1.4-6 kHz edge" % round((p * 0.92 - 1) * 100))
    g = from_hit(fx.pitch(g, p * 0.92), -6, 0.008)
    f = fry(len(g) / SR, [70, 64, 76, 60][i], ["a", "u", "a", "o"][i], rng, follow=g)
    # the recordings carry almost nothing above 2 kHz (0-1 % of their power): the bark's edge is the
    # bark's own overdriven harmonics (edge), added after the voicing; the drive on the bark itself
    # stays light (a hard drive on the whole mix intermodulated into a noise wash at 1-4 kHz)
    core = fx.mix([(g, 0, 0), (f, 0, -8), (breath_out(0.28, rng), len(g) / SR - 0.1, -26)], SR)
    core = voice(core, hp=110, chest=(200, 1.0), presence=(2600, 3.0), drive=4, kind="tanh", wet=0.5, post_hp=140)
    y = fx.mix([(core, 0, 0), (edge(g), 0, [-5, -3, -5, -5][i])], SR)
    y = swell(tilt(y, -8, 0.08), 0.016)          # front-loaded: the bark, then its exhale
    return y


def zdeath(i, rng):
    out = "zdeath_%d" % i
    name, a, b, p0, p1 = [("voice/cuts/male_pain_grunts_cut10", 0.0, 0.88, 0.86, 0.6),
                          ("voice/cuts/male_pain_grunts_cut06", 0.08, 0.71, 0.84, 0.58),
                          ("voice/cuts/male_pain_grunts_cut02", 0.0, 0.66, 0.82, 0.62)][i]
    # 1. the dying groan: pitch falling by a third or more, held up (slow-release compression) so it
    #    sustains for 0.5-0.8 s instead of spiking and dropping away
    g = src(name, out, "the dying groan, pitch falling from %.2fx to %.2fx (and its overdriven harmonics: the edge)" % (p0 * 0.92, p1 * 0.85), a, b)
    g = fx.varispeed(from_hit(g, -10, 0.03), np.linspace(p0 * 0.92, p1 * 0.85, 300))
    g = hold(hold(g, -24, 6.0, 500), -14, 3.0, 300)
    g = tailoff(tilt(g, -3, 0.15), 0.25, 30, 1.5)
    f = fry(len(g) / SR, [66, 60, 72][i], ["a", "o", "u"][i], rng, follow=g)
    # creaky voice: the fry's sharp glottal pulses give the groan its peaks while its level holds
    groan = fx.mix([(g, 0, 0), (f, 0, -6)], SR)
    # the drive goes on the groan alone (on the mix it regrew the gurgle's smacks into 3-10 kHz
    # blocks); its 1.4-6 kHz edge is the groan's own overdriven harmonics
    groan = voice(groan, hp=80, chest=(160, 2.0), presence=(2000, 2.0), drive=4, kind="asym", wet=0.3, post_hp=90)
    groan = fx.mix([(groan, 0, 0), (edge(g), 0, [0, 10, 6][i])], SR)
    # 2. the death rattle: stilgar's pig snorts slowed to 0.5x become 15-25 Hz throat pulses,
    #    overlapping the end of the groan and running down
    rt = src("voice/cuts/man_grunts_like_pig_cut0%d" % [2, 4, 9][i], out, "death rattle: snorts slowed to 0.5x")
    rt = fx.lowpass(fx.pitch(rt, 0.5), SR, 2600)
    rl = [0.75, 0.8, 0.7][i]
    rt = from_hit(fx.pad(rt, fx.n_(rl, SR)), -12, 0.01)[:fx.n_(rl, SR)]
    rt = tailoff(hold(rt, -18, 3.0, 200), rl * 0.8, 40, 1.2)
    rl = len(rt) / SR
    # 3. the gurgle: wet smacks (stephan's slime recording) pitched down an octave into throat
    #    bubbling, plus a few synthetic bubbles, following the rattle
    sl = src("impacts/slime_wet_smacking", out, "throat gurgle, pitched -40 %, band-passed 200-2200 Hz",
             [2.45, 2.7, 2.95][i], [2.45, 2.7, 2.95][i] + 0.6)
    sl = fx.bandpass(fx.pitch(sl, 0.6), SR, 200, 2200, order=2)
    # each smack softened (a 3-5 ms rise instead of a one-sample click: transient cut on its onsets)
    sl = fx.transient(sl, SR, attack_db=-9.0, sens_db=3.0)
    sl = fx.pad(sl, len(rt)) * env_follow(rt, 60)
    bub = fx.bandpass(bubbles(rl, 14, rng, f=(250, 700), t=(0.006, 0.014)), SR, 200, 1800) * env_follow(rt, 60)
    rattle = fx.mix([(rt, 0, 0), (sl / (np.max(np.abs(sl)) + 1e-12), 0, -8), (bub, 0, -20)], SR)
    rattle = fx.highpass(fx.lowpass(rattle, SR, 2500, order=4), SR, 90, order=2)   # wet and dark: nothing reaches 4-10 kHz
    t_r = len(g) / SR - [0.3, 0.25, 0.3][i]
    y = fx.mix([(groan, 0, 0), (rattle, t_r, -7)], SR)
    y = tailoff(swell(y, 0.035), 0.3, 40, 1.2)
    return y


_BREATH = {}


def breath_bursts(out, use):
    """ezwa's heavy breathing (PD), high-passed at 300 Hz, and the spans (s) of its breath bursts
    (50 ms RMS within 10 dB of its loud end, at least 0.45 s long). Credited for `out`."""
    x = src("voice/heavy_breathing_2", out, use)
    if "spans" not in _BREATH:
        h = fx.highpass(x, SR, 300, order=4)
        e = fx.rms_env(h, SR, 50)
        on = (20 * np.log10(e / np.percentile(e, 99) + 1e-12) > -10).astype(int)
        d = np.diff(on)
        st, en = np.where(d == 1)[0], np.where(d == -1)[0]
        en = en[en > st[0]]
        _BREATH["spans"] = [(a / SR, b / SR) for a, b in zip(st, en) if (b - a) / SR > 0.45]
    return fx.highpass(x, SR, 300, order=4), _BREATH["spans"]


def breath_bed(dur, rng, x, spans):
    """A continuous recorded-breath excitation `dur` long: the middles of randomly picked breath
    bursts, each level-flattened, joined with 30 ms crossfades."""
    y = np.zeros(0)
    while len(y) < fx.n_(dur, SR) + fx.n_(0.05, SR):
        a, b = spans[rng.integers(len(spans))]
        seg = x[fx.n_(a + 0.1 * (b - a), SR):fx.n_(b - 0.1 * (b - a), SR)]
        ge = fx.follow(seg, SR, 5.0, 80.0)
        seg = seg / np.maximum(ge, 0.3 * np.max(ge))
        y = seg if not len(y) else fx.concat(y, seg, SR, xfade_ms=30)
    y = y[:fx.n_(dur, SR)]
    return y / (np.max(np.abs(y)) + 1e-12)


def _whisperer(dur, rng, f_shift=1.0, exc=None):
    """Garbled half-speech: a breath (exc; white noise if None) through moving vowel formants, with
    sibilants and plosives."""
    n = fx.n_(dur, SR)
    nz = fx.noise(dur, SR, "white", rng) if exc is None else fx.pad(exc, n)
    vow = ["a", "o", "u", "e", "i"]
    # a syllable plan: (start, length, vowel, consonant)
    plan, tt = [], 0.0
    while tt < dur - 0.12:
        ln = rng.uniform(0.09, 0.22)
        plan.append((tt, ln, vow[rng.integers(len(vow))], ["s", "sh", "t", "k", "h", "f", "", ""][rng.integers(8)]))
        tt += ln + rng.uniform(0.01, 0.08)
    # formant tracks, block-wise
    F = np.zeros((4, n))
    B = np.zeros((4, n))
    amp = np.zeros(n)
    for (s0, ln, v, c) in plan:
        i0, i1 = fx.n_(s0, SR), min(n, fx.n_(s0 + ln, SR))
        fv, bv = VOWELS[v]
        for k in range(4):
            F[k, i0:i1] = fv[k] * f_shift
            B[k, i0:i1] = bv[k] * 2.2
        k = i1 - i0
        if k > 4:
            amp[i0:i1] = np.sin(np.pi * np.arange(k) / k) ** 1.4
    for k in range(4):        # glide between syllables
        F[k] = fx.lowpass(np.where(F[k] > 0, F[k], np.nan_to_num(F[k])), SR, 25, zero_phase=True)
        F[k] = np.maximum(F[k], 200)
        B[k] = np.maximum(fx.lowpass(B[k], SR, 25, zero_phase=True), 120)
    y = np.zeros(n)
    from scipy.signal import lfilter
    for k, g in enumerate([1.0, 0.8, 0.45, 0.3]):
        out = np.zeros(n)
        z = np.zeros(2)
        for j in range(0, n, 64):
            r = np.exp(-np.pi * B[k, j] / SR)
            b1, b2 = 2 * r * np.cos(2 * np.pi * F[k, j] / SR), -r * r
            o, z = lfilter([1 - b1 - b2], [1, -b1, -b2], nz[j:j + 64], zi=z)
            out[j:j + 64] = o
        y += out * g
    y = y * fx.lowpass(amp, SR, 40, zero_phase=True)
    # consonants: plosives band-limited to 1.5-6 kHz and kept near the voiced level (louder and
    # full-band they drew vertical stripes up to the ceiling)
    for (s0, ln, v, c) in plan:
        if not c:
            continue
        cd = {"s": 0.09, "sh": 0.1, "t": 0.025, "k": 0.03, "h": 0.06, "f": 0.07}[c]
        band = {"s": (4500, 9500), "sh": (1800, 5000), "t": (2000, 6000), "k": (1500, 4000), "h": (700, 3500), "f": (2500, 9000)}[c]
        b = fx.bandpass(fx.noise(cd, SR, "white", rng), SR, band[0], band[1], order=2)
        if c in "tk":
            b = fx.lowpass(fx.highpass(b, SR, 1500, order=2), SR, 6000, order=2)
        b = b * (fx.decay(cd, SR, cd * 1.2, attack=0.004) if c in "tk" else np.sin(np.pi * np.arange(len(b)) / len(b)))
        lvl = {"s": 1.2, "sh": 1.0, "t": 1.0, "k": 0.9, "h": 0.4, "f": 0.6}[c] * np.max(np.abs(y)) / (np.max(np.abs(b)) + 1e-12)
        i0 = fx.n_(max(0.0, s0 - cd * 0.7), SR)
        m = min(len(b), n - i0)
        y[i0:i0 + m] += b[:m] * lvl * 0.6
    return y / (np.max(np.abs(y)) + 1e-12)


# ------------------------------------------------------------------ THE SHADE (body and mind)
# The Shade is a telepath with its mouth sewn shut. Its three sounds are built from that:
#   sblink   the blink as a body torn out of space and shoved back in: an air crack and a shove, its bones
#            snapping (the x-ray skeleton shows), a saturated body thud, the place ripping apart with the
#            minds it carries torn through it (short voices that dissolve), its grunt through the
#            stitches, one heartbeat and dragged air; overloaded like the heavy guns.
#   swhisper the minds it has taken, speaking inside your head: 3-5 doubled whisperers (men, women,
#            children), close and far, pressed and breathy, half reversed, one voice surfacing and
#            dissolving, over its own hum through the stitches.
#   shiss    the stare charging: a strained breath forced through clenched, sewn lips (a nasal
#            fricative, the threads fluttering, air whistling through the stitch gaps), a strained hum,
#            then the pressure building to the flash: a quickening heartbeat, a rising steady sub,
#            voices pouring in and an ear-ring climbing.
# The ghost toolkit (gvoice, fshift, spectral, preverb, dissolve) is copied from flamer.py (the
# Brazier's ghost layer, which the user approved), as this file copies screams.render_voice: this
# generator does not import modules it does not own. Nothing here is shared with the zombie groups.

from scipy.signal import hilbert as _hilbert, istft as _istft, lfilter as _lfilter, stft as _stft  # noqa: E402


def _n(t):
    return int(round(t * SR))


def _norm(x):
    return x / (np.max(np.abs(x)) + 1e-12)


def _gsn(n, rate, rng):
    """Slowly wandering noise in [-1, 1] (jitter, drift, shimmer)."""
    k = max(2, int(n / SR * rate) + 2)
    return np.interp(np.linspace(0, k - 1, n), np.arange(k), rng.uniform(-1, 1, k))


def _gkeys(t, kt, kv, log=False):
    """Smoothstep interpolation of key values kv at key times kt."""
    v = np.log(np.asarray(kv, float)) if log else np.asarray(kv, float)
    j = np.clip(np.searchsorted(kt, t, side="right") - 1, 0, len(kt) - 2)
    u = np.clip((t - kt[j]) / np.maximum(kt[j + 1] - kt[j], 1e-9), 0, 1)
    s = u * u * (3 - 2 * u)
    y = v[j] + (v[j + 1] - v[j]) * s
    return np.exp(y) if log else y


def _greson(x, Ft, Bt, B=64):
    """A two-pole resonator whose centre Ft and bandwidth Bt (per block of B samples) move."""
    out = np.zeros(len(x))
    z = np.zeros(2)
    for j, i in enumerate(range(0, len(x), B)):
        Fq = min(Ft[min(j, len(Ft) - 1)], 0.45 * SR)
        r = np.exp(-np.pi * Bt[min(j, len(Bt) - 1)] / SR)
        b1 = 2 * r * np.cos(2 * np.pi * Fq / SR)
        b2 = -r * r
        o, z = _lfilter([1 - b1 - b2], [1, -b1, -b2], x[i:i + B], zi=z)
        out[i:i + B] = o
    return out


# vowel formants (Hz) and bandwidths (flamer.py's GV) plus the closed mouth: "m" and "n" are a nasal
# murmur (a strong low resonance, the upper formants weak and wide: the sound leaves through the nose)
SGV = {
    "u": ([330, 760, 2300, 3200, 4100], [60, 90, 150, 220, 300]),
    "o": ([470, 840, 2450, 3300, 4200], [70, 100, 160, 230, 300]),
    "O": ([600, 930, 2500, 3300, 4200], [80, 110, 160, 240, 300]),
    "a": ([730, 1150, 2550, 3400, 4300], [90, 120, 170, 250, 320]),
    "@": ([540, 1300, 2450, 3350, 4250], [80, 120, 170, 250, 320]),
    "e": ([520, 1750, 2550, 3450, 4350], [80, 120, 170, 250, 320]),
    "i": ([310, 2200, 2950, 3600, 4500], [60, 120, 170, 250, 320]),
    "m": ([250, 1050, 2200, 3200, 4200], [110, 380, 420, 480, 520]),
    "n": ([280, 1250, 2350, 3300, 4300], [120, 360, 400, 460, 520]),
}


def gvoice(keys, rng, fs=1.0, bws=1.0, tp=0.42, tn=0.16, jit=0.012, vib=(5.2, 0.02), pd=0.0, fry=None,
           cracks=(), sob=None, tail=0.35, hp=90.0, vt=None):
    """One formant voice (flamer.py's gvoice). keys: [(t, f0, amp, vowel, breath)] (smoothstep between
    them). fs scales the formants (1.0 a man, ~1.2 a woman or a child), bws their bandwidths. tp/tn:
    the glottal pulse's open and closing phase (small = pressed). pd: period doubling. fry: [(t0, t1,
    amp)] vocal-fry pulses. cracks: [(t, dur, ratio)]. sob: (rate, depth, t0). vt: the vowel table
    (SGV; the blink's grunt uses BODY_GV). Unit peak."""
    kt = np.array([k[0] for k in keys], float)
    n = _n(kt[-1] + tail)
    t = np.arange(n) / SR
    f0 = _gkeys(t, kt, [k[1] for k in keys], log=True)
    amp = np.clip(_gkeys(t, kt, [k[2] for k in keys]), 0, None)
    br = np.clip(_gkeys(t, kt, [k[4] for k in keys]), 0, None)
    vr, vd = vib
    rate = vr * (1 + 0.15 * _gsn(n, 1.3, rng))
    depth = vd * (0.4 + 1.1 * 0.5 * (1 + _gsn(n, 1.7, rng)))
    d0 = rng.uniform(0.1, 0.5)
    vibr = 1 + depth * np.sin(2 * np.pi * np.cumsum(rate) / SR + rng.uniform(0, 6.3)) * np.clip((t - d0) / 0.5, 0, 1)
    f0 = f0 * vibr * (1 + 0.02 * _gsn(n, 2.5, rng)) * (1 + jit * _gsn(n, 170.0, rng))
    for c0, cl, ratio in cracks:
        w = np.clip(np.minimum((t - c0) / 0.012, (c0 + cl - t) / 0.012), 0, 1)
        f0 = f0 * ratio ** w
    ph = np.cumsum(f0 / SR)
    if pd > 0:
        q = ph / 2.0
        u = q % 1.0
        d = pd * 0.08 * (0.5 + 0.5 * _gsn(n, 2.0, rng)) * np.clip(amp, 0, 1)
        h1 = (1 + d) / 2
        ph = 2 * np.floor(q) + np.where(u < h1, u / h1, 1 + (u - h1) / (1 - h1))
    p = ph % 1.0
    cyc = np.floor(ph).astype(np.int64)
    g = np.where(p < tp, 0.5 * (1 - np.cos(np.pi * p / tp)), np.where(p < tp + tn, np.cos(np.pi * (p - tp) / (2 * tn)), 0.0))
    src_ = np.diff(g, prepend=0.0) * SR / np.maximum(f0, 40.0) * 0.08
    shim = 1 + 0.14 * _gsn(n, 70.0, rng)
    rough = 1 - pd * 0.6 * (cyc % 2) * np.clip(amp, 0, 1) * (0.5 + 0.5 * _gsn(n, 1.5, rng))
    env = amp.copy()
    if sob is not None:
        sr_, sd, s0 = sob
        env = env * (1 - sd * np.clip((t - s0) / 0.4, 0, 1) * (0.5 + 0.5 * np.cos(2 * np.pi * np.cumsum(sr_ * (1 + 0.2 * _gsn(n, 1.0, rng))) / SR)))
    exc = src_ * shim * rough * env
    asp = fx.bandpass(rng.standard_normal(n), SR, 450, 7000, 2) * (0.3 + 0.7 * g)
    exc = exc + asp * br * 0.45
    if fry:
        imp = np.zeros(n)
        for a0, a1, fa in fry:
            tt = a0
            while tt < a1:
                tt += rng.uniform(1 / 70, 1 / 35)
                i = _n(tt)
                if i < n:
                    w = min(1.0, (tt - a0) / 0.3, (a1 - tt) / 0.3)
                    imp[i] += fa * max(w, 0) * rng.uniform(0.5, 1.0)
        exc = exc + np.convolve(imp, np.hanning(9), "same") * 0.9
    vt = SGV if vt is None else vt
    fk = np.array([vt[k[3]][0] for k in keys], float) * fs
    bk = np.array([vt[k[3]][1] for k in keys], float) * bws
    y = exc
    for i_f in range(5):                                  # five formants in cascade
        y = _greson(y, _gkeys(t[::64], kt, fk[:, i_f]), _gkeys(t[::64], kt, bk[:, i_f]))
    y = np.diff(y, prepend=0.0)                           # lip radiation
    if hp:
        y = fx.highpass(y, SR, hp, 2)
    fade = np.clip((n - np.arange(n)) / _n(0.05), 0, 1)
    return _norm(y * fade)


def fshift(y, hz):
    """Frequency shift (single-sideband): every partial moved by hz; hz may be an array (a moving shift)."""
    a = _hilbert(np.concatenate([y, np.zeros(_n(0.2))]))[:len(y)]
    hz = np.broadcast_to(np.asarray(hz, float), (len(y),))
    return np.real(a * np.exp(2j * np.pi * np.cumsum(hz) / SR))


def spectral(y, rng, cents=(6.0, 16.0), dbl=-4.0, shift=(0.3, 1.2), sdb=-11.0, bright=5200.0, dark=1100.0):
    """A voice made a ghost (flamer.py): doubled by itself a few cents off and 12-35 ms late, a faint
    copy frequency-shifted under 1.2 Hz, dark when quiet and bright at its crest."""
    c = rng.uniform(*cents) * rng.choice([-1, 1])
    d = fx.pitch(y, 2 ** (c / 1200.0))
    k = _n(rng.uniform(0.012, 0.035))
    d = np.r_[np.zeros(k), d, np.zeros(len(y))][:len(y)]
    y = y + fx.undb(dbl) * d + fx.undb(sdb) * fshift(y, rng.uniform(*shift) * rng.choice([-1, 1]))
    e = fx.rms_env(y, SR, 60.0)
    w = np.clip(e / (e.max() + 1e-12), 0, 1) ** 0.8
    return w * fx.lowpass(y, SR, bright, 2) + (1 - w) * fx.lowpass(y, SR, dark, 2)


def preverb(y, db=-7.0, rt60=1.3):
    """The voice arriving out of its own reverb, reversed (wet only, all of it BEFORE the onset);
    returns (swell, lead s)."""
    r = fx.spu_reverb(y[::-1], SR, rt60=rt60, predelay_ms=20.0, wet_db=0.0, damp_hz=2500.0, lp_hz=5000.0,
                      hp_hz=250.0, dry=False)
    r = r[::-1]
    k = len(r) - len(y)                           # the swell is cut 25 ms into the voice: no wet tail on it
    r = r[:k + _n(0.025)]
    r[k:] *= np.cos(0.5 * np.pi * np.arange(len(r) - k) / max(1, len(r) - k))
    return fx.undb(db) * r, k / SR


def dissolve(x, t_start, rng, fc_end=1500.0):
    """From t_start the sound comes apart (flamer.py): magnitudes smear, phases scatter, the top closes,
    a flutter quickens 9 -> 23 Hz."""
    nper, hop = 2048, 256
    f, tt, X = _stft(x, SR, nperseg=nper, noverlap=nper - hop)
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
    _, y = _istft(Ms * np.exp(1j * P2), SR, nperseg=nper, noverlap=nper - hop)
    y = fx.pad(y, len(x))
    t = np.arange(len(y)) / SR
    q = np.clip((t - t_start) / max(len(y) / SR - t_start, 1e-3), 0, 1)
    fl = 1 - 0.45 * q * (0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(9 + 14 * q) / SR))
    return y * fl * (1 - q) ** 1.2


def odrive(x, drive_db, bias=0.3, over=4):
    """The era's overload: asymmetric tanh, 4x oversampled, the asymmetry's DC drift taken out
    (high-pass 22 Hz), peak kept."""
    from scipy.signal import resample_poly
    pk = np.max(np.abs(x)) + 1e-12
    u = resample_poly(x / pk * fx.undb(drive_db), over, 1)
    w = np.tanh(u + bias) - np.tanh(bias)
    w = fx.pad(resample_poly(w, 1, over), len(x))
    w = fx.highpass(w, SR, 22.0, 2)
    return w * pk / (np.max(np.abs(w)) + 1e-12)


def steady_sub(dur, f_a, f_b, env, second_db=-7.0):
    """The held pressure (flamer's lesson): ONE steady partial gliding slowly f_a -> f_b with its 2nd
    locked to it in phase, no modulation, never driven. env: the level curve (len n)."""
    n = _n(dur)
    t = np.arange(n) / SR
    f = f_a * (f_b / f_a) ** np.clip(t / dur, 0, 1)
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = np.sin(ph) + fx.undb(second_db) * np.sin(2 * ph)
    return y * fx.pad(env, n)


def heartbeat(n, times, rng, f=(105.0, 62.0), lub_db=0.0, dub_db=-3.0, gap=0.2, tick_db=-8.0):
    """Muffled heartbeat double-thumps ("lub-dub") at the given times: a falling sine 105 -> 62 Hz
    with a 60 ms decay, band-limited to 60-600 Hz (the chest, not the sub), and a short driven tick."""
    y = np.zeros(n)
    for k, t0 in enumerate(times):
        g = gap[k] if hasattr(gap, "__len__") else gap
        for dt, db_ in ((0.0, lub_db), (g, dub_db)):
            d = 0.14
            m = _n(d)
            tt = np.arange(m) / SR
            fr = f[1] + (f[0] - f[1]) * np.exp(-tt / 0.03)
            th = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.clip(tt / 0.004, 0, 1) * np.exp(-tt / 0.045)
            th = odrive(th, 9.0, 0.3)
            tk = fx.bandpass(rng.standard_normal(_n(0.02)), SR, 180, 900, 2) * np.exp(-np.arange(_n(0.02)) / (0.004 * SR))
            th = th + fx.undb(tick_db) * fx.pad(_norm(tk), m)
            i = _n(t0 + dt)
            if i >= n:
                continue
            q = min(m, n - i)
            y[i:i + q] += th[:q] * fx.undb(db_) * rng.uniform(0.85, 1.0)
    return fx.lowpass(fx.highpass(y, SR, 55, 2), SR, 650, 2)


def ear_ring(dur, f_a, f_b, rng, beat=(4.0, 7.0), jit=0.004):
    """A psychic ringing in the ears: a narrow tone bending f_a -> f_b, jittered (never ruler-straight),
    with a twin a few Hz away so it throbs, wrapped in a thread of band noise."""
    n = _n(dur)
    t = np.arange(n) / SR
    f = f_a * (f_b / f_a) ** (t / dur) * (1 + jit * _gsn(n, 23.0, rng)) * (1 + 0.006 * _gsn(n, 3.0, rng))
    b = rng.uniform(*beat)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.8 * np.sin(2 * np.pi * np.cumsum(f + b) / SR + rng.uniform(0, 6))
    nz = _greson(rng.standard_normal(n), f[::64], np.full(len(f[::64]), 60.0))
    return _norm(y / 2 + 0.35 * _norm(nz))


def skull_comb(x, ms, fb, rng, wander=0.12, rate=2.0):
    """A hollow skull: a feedback comb (ms, fb) whose delay wanders +-wander (the resonance never sits
    still, so it draws no straight line), fractional delay by linear interpolation."""
    n = len(x)
    d = ms * 1e-3 * SR * (1 + wander * _gsn(n, rate, rng))
    y = np.zeros(n + 1)
    xs = np.asarray(x, float)
    for k in range(n):
        p = k - d[k]
        j = int(p)
        v = 0.0
        if j >= 0:
            f = p - j
            v = y[j] * (1 - f) + y[j + 1] * f
        y[k] = xs[k] + fb * v
    return y[:n]


def lip_click(rng, f=(1800.0, 3400.0, 5200.0)):
    """A wet click of lips (or of stitches pulling) right at your ear: a tick through three short
    resonances."""
    fr = [q * rng.uniform(0.85, 1.15) for q in f]
    ex = np.zeros(_n(0.012))
    ex[0], ex[1], ex[2] = 1.0, -0.4, 0.2
    y = fx.modes(ex, SR, fr, [0.004, 0.003, 0.002], gains=[rng.uniform(0.5, 1.0) for _ in fr])
    return _norm(y)


def closed_hum(dur, f_a, f_b, rng, vowel="m", pd=0.5, fry_amp=0.7, press=(0.3, 0.1), skull=(3.0, 0.4), lp=1400.0,
               amp_keys=None, f_mul=None, vib=0.008):
    """The Shade's own voice: a hum through a mouth sewn shut (a nasal murmur, pressed, period-doubled,
    with fry), in a hollow skull (a comb at skull[0] ms, feedback skull[1]); the upper formants muffled."""
    if amp_keys is None:
        amp_keys = [(0.0, 0.0), (0.06, 1.0), (dur * 0.7, 0.85), (dur, 0.0)]
    kt = [a for a, _ in amp_keys]
    f_mul = f_mul or [1.0] * len(amp_keys)
    # the murmur shifts between "m" and "n" (the tongue moving behind the stitches) and the skull's
    # size wobbles a little, so no resonance sits still
    vw = [vowel[k % len(vowel)] for k in range(len(amp_keys))]
    keys = [(a, f_a * (f_b / f_a) ** (a / dur) * fm, v, w, 0.12) for ((a, v), fm), w in zip(zip(amp_keys, f_mul), vw)]
    y = gvoice(keys, rng, fs=rng.uniform(0.94, 1.06), bws=1.5, tp=press[0], tn=press[1], jit=0.022, vib=(rng.uniform(4.0, 5.5), vib),
               pd=pd, fry=[(0.0, kt[-1], fry_amp)] if fry_amp else None, tail=0.05, hp=60.0)
    y = fx.lowpass(y, SR, lp, 2)
    if skull:
        y = skull_comb(y, skull[0], skull[1], rng)
    return _norm(fx.pad(y, _n(dur)))


def mind_whisperer(dur, rng, f_shift=1.0, exc=None, bw=2.2, rate=(5.0, 8.0), pressed=0.0):
    """One of the taken minds whispering (zombies.py's _whisperer, with the formant bandwidth and the
    syllable rate set per voice): a breath through moving vowel formants, sibilants and plosives.
    pressed > 0 narrows the formants and adds a faint strained voicing under the breath."""
    n = _n(dur)
    nz = fx.noise(dur, SR, "white", rng) if exc is None else fx.pad(exc, n)
    vow = ["a", "o", "u", "e", "i"]
    plan, tt = [], rng.uniform(0.0, 0.05)
    while tt < dur - 0.12:
        ln = 1.0 / rng.uniform(*rate) * rng.uniform(0.7, 1.2)
        plan.append((tt, ln, vow[rng.integers(len(vow))], ["s", "sh", "t", "k", "h", "f", "", ""][rng.integers(8)]))
        tt += ln + rng.uniform(0.01, 0.07)
    F = np.zeros((4, n))
    B = np.zeros((4, n))
    amp = np.zeros(n)
    for (s0, ln, v, c) in plan:
        i0, i1 = _n(s0), min(n, _n(s0 + ln))
        fv, bv = VOWELS[v]
        for k in range(4):
            F[k, i0:i1] = fv[k] * f_shift
            B[k, i0:i1] = bv[k] * bw
        k = i1 - i0
        if k > 4:
            amp[i0:i1] = np.sin(np.pi * np.arange(k) / k) ** 1.4 * rng.uniform(0.55, 1.0)
    y = np.zeros(n)
    for k, g in enumerate([1.0, 0.8, 0.45, 0.3]):
        Ft = np.maximum(fx.lowpass(F[k], SR, 25, zero_phase=True), 200)
        Bt = np.maximum(fx.lowpass(B[k], SR, 25, zero_phase=True), 90)
        y += _greson(nz, Ft[::64], Bt[::64]) * g
    if pressed > 0:
        # a strained half-voice under the breath (the whisper of someone forcing words out)
        f0 = (110.0 if f_shift < 1.08 else 190.0) * rng.uniform(0.9, 1.1)
        pk = np.zeros(n)
        tt = 0.0
        while tt < dur:
            tt += 1.0 / (f0 * (1 + 0.08 * rng.standard_normal()))
            i = _n(tt)
            if i < n:
                pk[i] = rng.uniform(0.4, 1.0)
        vz = np.zeros(n)
        for k, g in enumerate([1.0, 0.7, 0.35]):
            Ft = np.maximum(fx.lowpass(F[k], SR, 25, zero_phase=True), 200)
            vz += _greson(pk, Ft[::64], np.full(len(Ft[::64]), 120.0)) * g
        y = y / (np.std(y) + 1e-12) + pressed * vz / (np.std(vz) + 1e-12)
    y = y * fx.lowpass(amp, SR, 40, zero_phase=True)
    pkv = np.max(np.abs(y)) + 1e-12
    for (s0, ln, v, c) in plan:
        if not c:
            continue
        cd = {"s": 0.09, "sh": 0.1, "t": 0.025, "k": 0.03, "h": 0.06, "f": 0.07}[c]
        band = {"s": (4500, 9500), "sh": (1800, 5000), "t": (2000, 6000), "k": (1500, 4000), "h": (700, 3500), "f": (2500, 9000)}[c]
        b = fx.bandpass(fx.noise(cd, SR, "white", rng), SR, band[0], band[1], order=2)
        if c in "tk":
            b = fx.lowpass(fx.highpass(b, SR, 1500, order=2), SR, 6000, order=2)
        b = b * (fx.decay(cd, SR, cd * 1.2, attack=0.004)[:len(b)] if c in "tk" else np.sin(np.pi * np.arange(len(b)) / len(b)))
        lvl = {"s": 1.1, "sh": 0.9, "t": 0.9, "k": 0.8, "h": 0.4, "f": 0.6}[c] * pkv / (np.max(np.abs(b)) + 1e-12)
        i0 = _n(max(0.0, s0 - cd * 0.7))
        m = min(len(b), n - i0)
        y[i0:i0 + m] += b[:m] * lvl * 0.55
    return _norm(y)


def spectral_tear(dur, rng, split_hz=380.0, zip_ms=(0.25, 5.0), rip_rate=(180.0, 1100.0), voices=None):
    """Space ripping open: a burst whose spectrum is torn in two (one copy frequency-shifted up, one
    down, the split growing to split_hz: the colours of the shockwave pulled apart), dragged through a
    zipper comb whose delay sweeps zip_ms, and a crackle of tiny rips quickening then thinning out."""
    n = _n(dur)
    t = np.arange(n) / SR
    base = fx.bandpass(rng.standard_normal(n), SR, 500, 7500, 2)
    if voices is not None:
        base = _norm(base) + 0.9 * _norm(fx.pad(voices, n))
    k = split_hz * (1 - np.exp(-t / (dur * 0.35)))
    torn = fshift(base, k) + fshift(base, -k)
    d_ms = zip_ms[0] * (zip_ms[1] / zip_ms[0]) ** np.clip(t / dur, 0, 1)
    idx = np.arange(n) - d_ms * 1e-3 * SR
    zipped = torn + 0.85 * np.interp(idx, np.arange(n), torn, left=0.0)
    rips = np.zeros(n)
    tt = 0.0
    while tt < dur:
        u = tt / dur
        r = rip_rate[0] + (rip_rate[1] - rip_rate[0]) * np.sin(np.pi * min(u * 1.6, 1.0)) ** 0.7
        tt += rng.exponential(1.0 / max(r, 1.0))
        i = _n(tt)
        if i < n - 40:
            rips[i] += rng.uniform(-1, 1) * (1 - u) ** 0.6
    rips = fx.bandpass(np.convolve(rips, np.hanning(5), "same"), SR, 1200, 8000, 2)
    y = _norm(zipped) + 0.7 * _norm(rips)
    e = np.clip(t / 0.003, 0, 1) * np.exp(-t / (dur * 0.28))
    return _norm(y * e)


# ---- the body (the blink's parts: its flesh, bones and throat; guns.py's overload)

# the closed mouth for the blink's grunt: the nasal murmur with a strong, narrow first resonance (the
# upper ones broad and weak; the lips' antiresonance is added by sewn()) and "N", the throat pressed
BODY_GV = dict(SGV)
BODY_GV.update({
    "m": ([260, 1000, 2200, 3100, 4000], [70, 320, 380, 420, 480]),
    "n": ([280, 1250, 2350, 3250, 4150], [75, 300, 360, 400, 460]),
    "N": ([320, 1450, 2450, 3350, 4250], [90, 260, 330, 380, 440]),
})


def sewn(y, anti=(900.0, 1.6), lp=1900.0, gap=None):
    """A voice through a mouth sewn shut: the lips' antiresonance (a deep notch, the nasal 'm'), the
    muffling of closed flesh (low-pass), and optionally the stitches' gaps (narrow resonances where
    the air and a little brightness escape: [(Hz, Q, dB)])."""
    z = fx.peak(y, SR, anti[0], -14.0, q=anti[1])
    z = fx.lowpass(z, SR, lp, 2)
    if gap:
        for f, q, g in gap:
            z = z + fx.undb(g) * fx.resonator(y, SR, f, q=q)
    return z


def skull(y, ms=3.0, fb=0.4, wet=0.4):
    """lich.py's hollow skull: a short feedback comb (2.6-3.4 ms) added under the voice."""
    return y + wet * fx.comb(y, SR, ms, fb)


def subvoice(keys, rng, ratio=0.5, **kw):
    """lich.py's sub-voice: the same performance an octave down, darker vowel, rougher."""
    dark = {"a": "O", "o": "u", "@": "o", "e": "@", "i": "e", "N": "n"}
    k2 = [(t, f0 * ratio, a, dark.get(v, v), b * 0.5) for (t, f0, a, v, b) in keys]
    return gvoice(k2, rng, **kw)


def body_thump(dur, f0, f1, tau, t60, drive_db=14.0, bias=0.18, lp=420.0, hold_s=0.0):
    """The guns' saturated falling sine (heavy_parts' sub): f0 -> f1 Hz, driven into an asymmetric tanh
    so its 2nd-5th harmonics reach a TV, low-passed at ~420 Hz; held flat for hold_s, then decaying.
    SHORT on purpose: two blinks play at once at different pitches and a long sub tail would beat."""
    n = _n(dur)
    t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t / tau)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR)
    g = fx.undb(drive_db)
    s = np.tanh(g * (s + bias)) - np.tanh(g * bias)
    s = s - fx.lowpass(s, SR, 18.0, 2)                    # the bias's DC step out
    s = fx.lowpass(s, SR, lp, 2)
    e = np.exp(-6.9078 * np.maximum(t - hold_s, 0) / t60) * np.clip(t / 0.0015, 0, 1)
    return _norm(s * e)


def lub_dub(rng, f0=1.0, level=(0.0, -3.0), gap=0.22):
    """One heartbeat: two muffled chest knocks 80-600 Hz (modes of a body cavity, a short thud), `gap`
    s apart, the second weaker and a little higher. Not on the sub."""
    out = np.zeros(_n(gap + 0.35))
    for k, (lv, fm) in enumerate(zip(level, (1.0, 1.12))):
        ex = fx.lowpass(fx.noise(0.006, SR, "white", rng), SR, 900, 2) * fx.decay(0.006, SR, 0.006)
        fr = [f * f0 * fm * rng.uniform(0.96, 1.04) for f in (92, 148, 225, 330, 470)]
        m = fx.modes(ex, SR, fr, [0.09, 0.07, 0.05, 0.035, 0.025], gains=[1, .8, .55, .35, .2], dur=0.3)
        th = fx.lowpass(fx.noise(0.3, SR, "pink", rng), SR, 300, 2) * fx.decay(0.3, SR, 0.06, attack=0.001)
        y = np.tanh(2.2 * _norm(_norm(m) + 0.5 * _norm(th)))
        y = fx.highpass(fx.lowpass(y, SR, 600, 2), SR, 80, 2)
        i = _n(k * gap)
        out[i:i + len(y)] += fx.undb(lv) * _norm(y)[:len(out) - i]
    return out


def bone_click(rng, lo=900.0, hi=4400.0, t60=(0.03, 0.018, 0.01)):
    """lich.py's bony click: a 1-sample tick through three short, slightly random resonances."""
    fr = sorted(rng.uniform(lo, hi, 3))
    ex = np.zeros(_n(max(t60) * 1.3) + 8)
    ex[0], ex[1] = 1.0, -0.6
    return _norm(fx.modes(ex, SR, fr, [t * rng.uniform(0.8, 1.25) for t in t60], gains=list(rng.uniform(0.6, 1.0, 3))))


def _hit(x, at, length, pre=0.003):
    """`length` s of recording x starting just before its strongest sample within 15 ms of `at`."""
    a, b = _n(max(0.0, at - 0.015)), _n(at + 0.015)
    i = a + int(np.argmax(np.abs(x[a:b])))
    y = x[max(0, i - _n(pre)):max(0, i - _n(pre)) + _n(length)]
    return fx.fade_out(fx.fade_in(y, SR, 0.4), SR, min(30.0, length * 300))


SNAPS = [1.176, 1.243, 1.977, 2.158, 2.219, 2.281, 2.398, 2.462, 2.527, 3.512]   # breaking_spaghetti's snaps (s)


def _clip_os(x, lo, hi, os_=4):
    """Hard clip at (lo, hi), 4x oversampled (guns.py)."""
    from scipy.signal import resample_poly
    u = resample_poly(x, os_, 1)
    return fx.pad(resample_poly(np.clip(u, lo, hi), 1, os_), len(x))[:len(x)]


def overload(y, low_db=9.0, top_db=3.0, until_s=0.16, split=220.0):
    """The heavy guns' mic/preamp overload, on the held body only (to until_s, faded out over 40 ms):
    the band under `split` into an asymmetric hard clip low_db under its own peak (square-ish, fuzzy,
    its energy kept), then everything into a flat-topped clip top_db under the peak. Peak kept."""
    pk = np.max(np.abs(y)) + 1e-12
    lb = fx.lowpass(y, SR, split, 2, zero_phase=True)
    hb = y - lb
    c = (np.max(np.abs(lb)) + 1e-12) * fx.undb(-low_db)
    lbc = _clip_os(lb, -c * 0.8, c)
    lbc = lbc * np.sqrt(np.mean(lb ** 2) / (np.mean(lbc ** 2) + 1e-20))
    z = hb + lbc
    z = z * pk / (np.max(np.abs(z)) + 1e-12)
    c2 = pk * fx.undb(-top_db)
    z = _clip_os(z, -c2 * 1.05, c2 * 0.95)
    z = z * pk / (np.max(np.abs(z)) + 1e-12)
    w = np.clip((_n(until_s + 0.04) - np.arange(len(y))) / _n(0.04), 0, 1)
    return w * z + (1 - w) * y


def preclip(y, db):
    """guns.py's preamp: a flat-topped hard clip db under the peak (a little asymmetric, 4x
    oversampled), only up to the sound's -20 dB point (the tail is untouched)."""
    m = np.asarray(y, float)
    pk = np.max(np.abs(m)) + 1e-12
    c = pk * fx.undb(-db)
    z = _clip_os(m, -c * 1.06, c * 0.94)
    e = 20 * np.log10(fx.rms_env(m, SR, 5.0) + 1e-12)
    ip = int(np.argmax(e))
    i20 = ip + int(np.argmax(e[ip:] < e[ip] - 20))
    w = np.clip((i20 - np.arange(len(m))) / (.01 * SR), 0, 1)
    return w * z + (1 - w) * m


def _wav_peak(y, rel):
    """The peak (dBFS) of y as the game will load it: written as build() writes it, mastered by
    ps2.master to the 16-bit .wav the game loads (master_shape judges an Ogg preview, whose
    decoded peak can sit 0.1-0.3 dB under the .wav's)."""
    import shutil
    import tempfile
    import soundfile as sf
    d = tempfile.mkdtemp(dir=fx._tmpdir())
    try:
        a, b = os.path.join(d, "render.ogg"), os.path.join(d, "mastered.wav")
        fx.write(a, y, SR, check=False)
        fx.ps2.master(a, rel=rel + ".ogg", out=b)
        x, _ = sf.read(b, always_2d=True)
        return 20 * np.log10(np.max(np.abs(x)) + 1e-12)
    finally:
        shutil.rmtree(d, ignore_errors=True)


def shade_shape(y, rel, group, flat_db=0.0):
    """master_shape (the band windows, crest, trimming and the mix rule), then for the blink the
    preamp's last word as on the heavy guns: the matched sound flat-topped flat_db (to its -20 dB
    point) and its level re-judged (gain only, on the exact mastered preview). Last, the peak as the
    game loads it (.wav) kept at or under -0.25 dBFS (ps2.py would otherwise trim it to -0.1 exactly,
    the edge of the brief's window): the peaks limited by the excess and the level matched again."""
    y, rep = master_shape(y, rel, group)
    gap = rep.get("crest_gap", 0.0)
    if flat_db:
        y = preclip(fx.normalize(y, -1.0), flat_db)
        y, rep = _settle(y, rel)
    for _ in range(3):
        over = _wav_peak(y, rel) + 0.25
        if over <= 0:
            break
        y = fx.limit(y, SR, fx.peak_db(y) - over - 0.05, release_ms=40, lookahead_ms=1.5)
        y, rep = _settle(y, rel)
    rep["crest_gap"] = gap
    return y, rep


# The Shade's band windows (% of power <80 / 80-250 / 250-2k / 2-6k / >6k), the new style (the
# 2026-11-22 study, section 4) in place of the brief's 2.G rows; the misses of the brief's rows are
# written in TARGETS MISSED ON PURPOSE. The blink's <80 window only bounds the 35-80 Hz skirt (its thump
# ends at 86-94 Hz, above the band): a wider window had the fit lift a sub-30 Hz rumble into the weight.
SHADE_BANDS = {
    "sblink": [(0, 6), (25, 45), (20, 45), (2, 8), (0, 1.5)],
    "swhisper": [(0, 0.5), (3, 8), (35, 50), (30, 45), (4, 12)],
    "shiss": [(1.5, 6), (5, 15), (25, 40), (30, 45), (5, 15)],
}
BANDS.update(SHADE_BANDS)


def sblink(i, rng):
    """The blink: a body torn out of space and shoved back in (see THE SHADE above)."""
    out = "sblink_%d" % i
    dur = [1.2, 1.32, 1.12][i]
    n = _n(dur)
    f_end = [90.0, 86.0, 94.0][i]                 # the thump's end pitch: 0.45x -> 39-42 Hz, 0.55x -> 47-52 Hz
    # 1. the air crack (a 0.7 ms full-band click) and the pressure shove (a low-passed noise slam)
    crack = fx.highpass(fx.noise(0.0007, SR, "white", rng), SR, 1200, 2)
    crack = fx.pad(crack * np.hanning(len(crack) + 2)[1:-1], _n(0.004))
    shove = fx.bandpass(fx.noise(0.012, SR, "pink", rng), SR, 150, 900, 2) * fx.decay(0.012, SR, 0.009, attack=0.0004)
    # 2. bones: stilgar's snapping spaghetti (PD) pitched down into thick bone, three snaps in the first
    #    40 ms, and a quick rattle of bony clicks while the x-ray skeleton flashes (0.02-0.17 s)
    sp = src("wood/breaking_spaghetti", out, "bone snaps: single snaps pitched to 0.55-0.8x, band-passed 500-7000 Hz")
    snaps = np.zeros(_n(0.3))
    picks = rng.choice(len(SNAPS), 3, replace=False)
    for k, (at, g, p) in enumerate(zip([0.0, rng.uniform(0.012, 0.02), rng.uniform(0.026, 0.04)], [0, -5, -8],
                                       [rng.uniform(0.55, 0.65), rng.uniform(0.65, 0.8), rng.uniform(0.6, 0.75)])):
        s = fx.pitch(_hit(sp, SNAPS[picks[k]], 0.07), p)
        s = fx.bandpass(s, SR, 500, 7000, 2)
        place_at = _n(at)
        snaps[place_at:place_at + len(s)] += fx.undb(g) * _norm(s)[:len(snaps) - place_at]
    rattle = np.zeros(_n(0.3))
    tt = rng.uniform(0.018, 0.03)
    while tt < 0.17:
        c = bone_click(rng)
        j = _n(tt)
        rattle[j:j + len(c)] += c[:len(rattle) - j] * fx.undb(rng.uniform(-9, 0))
        tt += rng.uniform(0.014, 0.032)
    # 3. the deep body thud: the saturated sub thump (falling to f_end, held 90 ms, t60 0.3-0.36 s) under
    #    the flesh's low-mid knock (gregoryweir's dull thud (PD) pitched down and high-passed at 100 Hz,
    #    body modes 118-430 Hz, all over the thump's end pitch so nothing beats against it)
    sub = body_thump(0.6, f_end * 1.75, f_end, 0.032, [0.32, 0.36, 0.30][i], drive_db=14.0, hold_s=0.09)
    dt = src("impacts/dull_thud", out, "the flesh's thud: pitched to 0.56-0.66x, band-passed 100-700 Hz")
    # the recording's own 41-51 Hz boom lands at 25-30 Hz once pitched down: a rumble a TV cannot play,
    # the same waveform in every variant (two variants play at once, so it beat): cut under 100 Hz
    dth = fx.lowpass(fx.highpass(fx.pitch(_hit(dt, 0.051, 0.3), FLESH_PITCH[i]), SR, 100, 4), SR, 700, 2)
    ex = fx.lowpass(fx.noise(0.005, SR, "white", rng), SR, 1200, 2) * fx.decay(0.005, SR, 0.005)
    fr = [f * rng.uniform(0.95, 1.05) for f in (118, 165, 232, 320, 430)]
    knock = fx.modes(ex, SR, fr, [0.16, 0.12, 0.08, 0.05, 0.035], gains=[1, .85, .6, .4, .25], dur=0.5)
    flesh = np.tanh(2.5 * _norm(_norm(knock) + 0.7 * fx.pad(_norm(dth), len(knock))))
    # 4. the creature itself: a grunt through the sewn lips ("mmph"), f0 falling 95 -> 74 Hz, period
    #    doubled with fry, its sub-voice an octave down, a hollow skull, muffled by the closed flesh
    h0 = [92.0, 84.0, 98.0][i]
    hk = [(0.0, h0 * 0.9, 0.0, "m", 0.15), (0.03, h0 * 1.05, 1.0, "N", 0.1), (0.24, h0, 0.95, "N", 0.08),
          (0.5, h0 * 0.86, 0.45, "n", 0.1), (dur - 0.25, h0 * 0.8, 0.0, "m", 0.05)]
    hv = gvoice(hk, rng, fs=0.95, bws=1.3, tp=0.34, tn=0.1, jit=0.035, vib=(4.0, 0.01), pd=0.7,
                fry=[(0.2, dur - 0.25, 0.8)], tail=0.25, vt=BODY_GV)
    hs = subvoice(hk, rng, 0.5, fs=0.9, bws=1.2, tp=0.24, tn=0.08, jit=0.05, vib=(3.0, 0.0), pd=0.4, tail=0.25, hp=45.0,
                  vt=BODY_GV)
    grunt = skull(_norm(hv) + fx.undb(-8) * _norm(hs), [3.0, 2.7, 3.3][i], 0.4)
    grunt = sewn(grunt, anti=(950, 1.4), lp=3000, gap=[(2700, 8, -20)])
    grunt = fx.saturate(_norm(grunt), 8.0, "asym")
    # its 1.4-6 kHz bite is its own overdriven harmonics (edge()), as on every creature voice here
    grunt = _norm(grunt) + fx.undb(-1.0) * edge(hv, drive=20.0, src_band=(150, 900), lo=1200, hi=5000, f=(1400, 2600))
    # the sub band is the thump's alone (the flamer's lesson): the grunt's fundamental and its jittery,
    # period-doubled sub-voice would beat against the thump's 86-94 Hz end (a "broken woofer")
    grunt = fx.highpass(grunt, SR, 125, 4)
    # 5. the dragged-air tail: air dragged after the body through the hole it tore, a band of noise
    #    sinking 3 kHz -> 420 Hz, swelling once (0.3-0.4 s) and tearing (an irregular 15 -> 7 Hz flutter)
    dl = dur - 0.04
    nz = fx.noise(dl, SR, "pink", rng)
    fc = np.geomspace(3000, 420, _n(dl)) * (1 + 0.12 * _gsn(_n(dl), 6.0, rng))
    drag = fx.sweep(nz, SR, fc, q=1.6, mode="bp")
    td = np.arange(len(drag)) / SR
    fl = 1 - 0.4 * (0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(np.interp(td, [0, dl], [15, 7])) / SR + _gsn(len(td), 9.0, rng)))
    swl = rng.uniform(0.3, 0.4)
    denv = np.clip(td / 0.05, 0, 1) * (0.35 + 0.65 * np.exp(-((td - swl) / 0.1) ** 2)) * np.exp(-td / 0.5)
    drag = drag * fl * denv
    # 6. one heartbeat (lub-dub, 80-600 Hz, 0.22 s apart), not on the sub
    hb = lub_dub(rng, [1.0, 0.93, 1.06][i], gap=0.22)
    # 7. space torn and the minds torn through it (the psychic candidate's tear): three short voices
    #    (a man's, a woman's, a child's) crying out and dissolving, shredded inside a burst whose spectrum
    #    is pulled apart by a growing +-300-450 Hz frequency shift (the colours of the shockwave), a
    #    zipper comb and a crackle of rips; its rip given a throat's bite (edge())
    vs = np.zeros(_n(0.7))
    for k, (fs, f0) in enumerate([(1.0, 210.0), (1.18, 380.0), (1.27, 520.0)]):
        f0 = f0 * rng.uniform(0.9, 1.12)
        v1 = ["a", "e", "O"][(i + k) % 3]
        keys = [(0.0, f0 * 0.85, 0.0, v1, 0.4), (0.03, f0 * 1.06, 1.0, v1, 0.2), (0.22, f0 * 0.8, 0.7, "@", 0.3),
                (0.45, f0 * 0.55, 0.0, "u", 0.4)]
        v = gvoice(keys, rng, fs=fs, tp=0.3, tn=0.1, jit=0.03, vib=(6.0, 0.03), pd=0.5, tail=0.1)
        v = dissolve(fx.pad(v, _n(0.7)), 0.1, rng, fc_end=1200.0)
        vs += fx.pad(_norm(v), len(vs)) * fx.undb([0, -3, -5][k])
    tear = spectral_tear([0.55, 0.6, 0.5][i], rng, split_hz=[380, 300, 450][i], voices=vs)
    tear = _norm(tear + 0.6 * edge(tear, drive=14.0))
    tear = odrive(tear, 8.0, 0.2)                 # driven dense, so its rips thicken the held body, not its peak
    # the mix (dB re each layer's peak)
    t_hb = [0.33, 0.36, 0.31][i]
    y = fx.mix([(sub, 0.0, 0.0), (flesh, 0.0, -3.0), (shove, 0.0, -4.0), (crack, 0.0, -6.0), (snaps, 0.001, -4.0),
                (tear, TEAR_AT[i], TEAR_DB[i]), (rattle, 0.0, -11.0), (grunt, 0.02, -3.0), (_norm(drag), 0.03, -9.0),
                (hb, t_hb, -6.0)], SR, dur=dur)
    # the held body: the low band hard-clipped 9 dB under its peak and the first 0.24 s flat-topped 5 dB
    y = overload(y, low_db=9.0, top_db=5.0, until_s=0.24)
    # the camcorder AGC (guns.py): the gain sinks after the held body and climbs back, so the tail
    # swells back against its decay instead of falling along a straight line
    tt = np.arange(len(y)) / SR
    ta = 0.2 + AGC_SHIFT[i]
    y = y * fx.undb(-[4.0, 4.5, 3.5][i] * np.clip((tt - ta) / 0.03, 0, 1) * np.exp(-np.maximum(tt - ta - 0.03, 0) / 0.28))
    y = fx.highpass(y, SR, 35, 4)
    return y


TEAR_DB = [-2.5, -3.2, -1.8]          # the tear's level and place, the AGC dip's time and the flesh's
TEAR_AT = [0.07, 0.085, 0.06]         # pitch per variant: the two blinks heard at once never share
AGC_SHIFT = [0.0, 0.02, -0.015]       # one envelope
FLESH_PITCH = [0.6, 0.56, 0.66]


def swhisper(i, rng):
    """The minds it has taken (see THE SHADE above)."""
    out = "swhisper_%d" % i
    dur = [1.9, 2.15, 1.65, 2.0][i]
    n = _n(dur)
    bx, spans = breath_bursts(out, "the taken minds' breath (the excitation of their whispers through moving vowel formants)")
    # the voices: (formant shift, start s, length s, reversed, gain dB, close?, pressed)
    plans = [
        [(1.0, 0.0, 1.5, False, 0, True, 0.0), (1.2, 0.2, 1.6, True, -3, False, 0.0), (0.95, 0.6, 1.3, False, -4, False, 0.5),
         (1.28, 0.05, 1.0, True, -6, False, 0.0), (1.1, 0.95, 0.95, True, -5, True, 0.0)],
        [(1.15, 0.0, 1.2, False, 0, True, 0.4), (1.0, 0.35, 1.5, True, -3, False, 0.0), (1.27, 0.9, 1.1, False, -6, True, 0.0),
         (0.96, 0.1, 0.9, True, -7, False, 0.0), (1.1, 1.1, 0.95, True, -8, False, 0.0)],
        [(0.97, 0.0, 1.3, True, -1, True, 0.0), (1.22, 0.1, 1.5, False, 0, False, 0.3), (1.08, 0.5, 1.15, True, -4, False, 0.0),
         (1.27, 0.85, 0.8, False, -6, True, 0.0)],
        [(1.25, 0.0, 1.3, False, -1, True, 0.0), (1.0, 0.2, 1.5, False, 0, False, 0.5), (1.15, 0.55, 1.2, True, -5, False, 0.0),
         (0.95, 1.0, 0.9, True, -7, False, 0.0)],
    ][i]
    bus = np.zeros(n)
    for fs, st, ln, rev, g, close, prs in plans:
        ln = min(ln, dur - st)
        w = mind_whisperer(ln, rng, fs, exc=breath_bed(ln, rng, bx, spans), bw=1.6 if prs else 2.2,
                           rate=(5.5, 8.5) if close else (4.0, 6.5), pressed=prs)
        if rev:
            w = w[::-1]
        w = spectral(w, rng, bright=7000.0 if close else 4200.0, dark=1800.0 if close else 1100.0)
        if close:
            # in your ear: the proximity of a mouth at the ear (low-mids up), the breath's air up
            w = fx.eq(w, SR, [("hp", 260, 2), ("peak", 420, 3, 0.8), ("peak", 3200, 3, 0.9)])
        else:
            # further off, deeper in the head: dull, thinner, arriving out of its own reversed reverb
            w = fx.eq(w, SR, [("hp", 450, 2), ("lp", 3600, 2)])
            sw, lead = preverb(w, db=-10.0, rt60=0.9)
            k0 = _n(st) - _n(lead)                       # the swell ends where the voice begins
            sw = sw[max(0, -k0):] / (np.max(np.abs(w)) + 1e-12)
            pos = max(0, k0)
            m = min(len(sw), n - pos)
            bus[pos:pos + m] += sw[:m] * fx.undb(g)
        a = _n(st)
        m = min(len(w), n - a)
        bus[a:a + m] += _norm(w)[:m] * fx.undb(g)
    # one mind surfacing: a breathy voiced "ah/oh" rising 2-4 semitones, then dissolving
    f0 = [140.0, 245.0, 300.0, 175.0][i]
    t0 = [0.75, 0.55, 0.4, 0.9][i]
    sd = 0.75
    keys = [(0.0, f0, 0.0, "a", 0.8), (0.12, f0 * 1.02, 0.7, "a", 0.6), (0.45, f0 * 2 ** ([3, 2, 4, 3][i] / 12), 1.0, "o", 0.6),
            (sd, f0 * 2 ** ([3, 2, 4, 3][i] / 12) * 0.94, 0.3, "u", 0.7)]
    sv = gvoice(keys, rng, fs=[1.0, 1.18, 1.26, 1.05][i], tp=0.5, tn=0.18, jit=0.02, vib=(5.0, 0.02), pd=0.2, tail=0.25)
    sv = spectral(dissolve(fx.pad(sv, _n(sd + 0.3)), 0.35, rng, fc_end=1800.0), rng)
    sv = fx.highpass(sv, SR, 200, 2)
    # its own hum through the stitches, 100-130 Hz (the box's 0.6-0.7x keeps it at 60-90 Hz), far under
    # (a tuneless phrase hummed behind the stitches: "mm - mmm - mm", sagging and lifting)
    ph = [[(0.0, 0.0, 1.0), (0.3, 0.9, 1.0), (0.55, 0.35, 0.94), (0.8, 1.0, 1.06), (1.25, 0.8, 0.97), (1.45, 0.3, 0.9), (dur, 0.6, 0.92)],
          [(0.0, 0.0, 1.0), (0.4, 1.0, 1.05), (0.9, 0.7, 0.95), (1.1, 0.25, 0.9), (1.45, 1.0, 1.08), (dur, 0.3, 0.94)],
          [(0.0, 0.0, 0.95), (0.25, 0.8, 1.0), (0.6, 1.0, 1.06), (0.85, 0.3, 0.97), (1.15, 0.9, 1.02), (dur, 0.4, 0.9)],
          [(0.0, 0.0, 1.0), (0.35, 0.7, 0.97), (0.7, 1.0, 1.05), (1.0, 0.4, 0.95), (1.4, 0.9, 1.0), (dur, 0.3, 0.92)]][i]
    hum = closed_hum(dur, [118.0, 108.0, 126.0, 112.0][i], [104.0, 98.0, 110.0, 100.0][i], rng, vowel="mnm", pd=0.45,
                     fry_amp=0.6, skull=(3.1, 0.3), lp=1300.0, amp_keys=[(a, v) for a, v, _ in ph],
                     f_mul=[m for _, _, m in ph], vib=0.015)
    hum = fx.highpass(hum, SR, 95, 4)
    hum = odrive(hum, 5.0, 0.25)
    voiced = fx.mix([(sv, t0, -7)], SR, dur=dur)
    voiced = odrive(voiced + 1e-9, 4.0, 0.25)
    # the breath's air: the whispers' own 5-9 kHz (their sibilance, an exciter off the cluster)
    air = fx.highpass(odrive(fx.highpass(bus, SR, 2500, 2), 12.0, 0.0), SR, 5500, 4)
    # one or two wet clicks of lips at your ear (the closest mind): the accents the peak window wants
    clicks = fx.mix([(lip_click(rng), tc, gc) for tc, gc in [[(0.42, 0), (1.18, -3)], [(0.7, -2)], [(0.33, 0), (0.98, -4)],
                                                               [(0.6, -1), (1.45, -4)]][i]], SR, dur=dur)
    y = fx.mix([(_norm(bus), 0, 0), (_norm(air), 0, -2), (voiced, 0, 0), (hum, 0, [-16, -17, -15, -16][i]),
                (clicks, 0, 7)], SR, dur=dur)
    y = fx.eq(y, SR, [("hp", 90, 4), ("peak", 3000, 2, 0.8), ("lp", 9500)])
    y = y * np.linspace(1.0, 0.7, len(y))
    y = swell(y, 0.1, 0.25, lo=0.3)
    return y


def shiss(i, rng):
    """The stare charging (see THE SHADE above): it starts under the arrival pop, is high by ~0.7 s and
    holds to ~1.1 s, so the eye flash (0.7-1.4 s after it) lands on its peak."""
    out = "shiss_%d" % i
    dur = [1.45, 1.5][i]
    n = _n(dur)
    t = np.arange(n) / SR
    rise = np.clip((t - 0.25) / 0.5, 0, 1) ** 1.4                         # the charge: 0 at 0.25 s, 1 at 0.75 s
    hold_end = [1.3, 1.36][i]
    fall = np.clip((dur - t) / (dur - hold_end), 0, 1) ** 1.5
    # the heartbeat's times first: the pressure behind the lips surges with each beat
    beats, tb = [], [0.2, 0.17][i]
    while tb < hold_end:
        beats.append(tb)
        tb += 1.0 / (1.4 + 2.6 * np.clip((tb - 0.15) / 0.8, 0, 1))
    surge = np.ones(n)
    for b in beats:
        k = _n(b)
        m = n - k
        tt_ = np.arange(m) / SR
        surge[k:] += 0.35 * np.clip(tt_ / 0.03, 0, 1) * np.exp(-tt_ / 0.12)
    # 1. the strained breath forced through the nose and the stitched lips: a nasal fricative ("hnnn"),
    #    formants rising with the strain, the threads fluttering (irregular 17 -> 30 Hz), air whistling
    #    through the gaps between the stitches
    nz = rng.standard_normal(n)
    F1 = 300 * (1 + 0.45 * rise) * (1 + 0.08 * _gsn(n, 4.0, rng))
    F2 = 1250 * (1 + 0.35 * rise) * (1 + 0.06 * _gsn(n, 3.0, rng))
    F3 = 2600 * (1 + 0.2 * rise) * (1 + 0.04 * _gsn(n, 2.0, rng))
    nas = (_greson(nz, F1[::64], np.full(len(F1[::64]), 340.0)) * 0.8 + _greson(nz, F2[::64], np.full(len(F2[::64]), 520.0)) * 0.9
           + _greson(nz, F3[::64], np.full(len(F3[::64]), 700.0)) * 0.6)
    hi = fx.bandpass(rng.standard_normal(n), SR, 2500, 7500, 2)           # clenched teeth: the hiss behind the lips
    flut = np.zeros(n)
    tt = 0.0
    while tt < dur:
        r = (17.0 + 13.0 * rise[min(_n(tt), n - 1)]) * (1 + 0.25 * rng.standard_normal())
        tt += 1.0 / max(r, 8.0)
        i0 = _n(tt)
        if i0 < n:
            flut[i0] = rng.uniform(0.5, 1.0)
    flut = np.convolve(flut, np.hanning(_n(0.022)), "same")
    flut = 0.5 + 0.5 * flut / (np.max(flut) + 1e-12)
    leaks = np.zeros(n)
    for f_l in [2450.0, 3300.0, 4150.0][: 2 + i]:
        fl = f_l * (1 + 0.035 * _gsn(n, 4.0, rng)) * (1 + 0.08 * rise)
        gate_ = np.clip(0.5 + 1.5 * _gsn(n, 3.0, rng), 0, 1)
        leaks += _greson(rng.standard_normal(n), fl[::64], np.full(len(fl[::64]), 45.0)) * gate_
    al = src("voice/alligatorhiss", out, "breath texture through the stitched lips, band-limited, a moving formant",
             [9.2, 5.6][i], [9.2, 5.6][i] + dur)
    al = fx.bandpass(fx.pad(al, n), SR, 1200, 6000, 2)
    al = _greson(al, (2000 * (1.6 ** (t / dur)))[::64], np.full(len(t[::64]), 900.0))
    # (from the body candidate) its sibilant top, 6-9.5 kHz: the air whistling out between the stitches,
    # opening with the strain and fluttering with the threads
    al_hi = fx.bandpass(src("voice/alligatorhiss", out, "the sibilant top of the forced breath: band-passed 6-9.5 kHz",
                            [7.4, 11.0][i], [7.4, 11.0][i] + dur), SR, 6000, 9500, 2)
    al_hi = fx.pad(al_hi, n) * (0.4 + 0.6 * rise) * flut
    # forced out at once (within 3 dB of the climax by ~70 ms), sagging as the breath runs out
    # (-5 dB by 0.35 s), then driven back up by the charge
    ident_env = np.clip((t - 0.02) / 0.05, 0, 1) ** 1.5 * (0.5 + 1.5 * np.exp(-np.maximum(t - 0.1, 0) / 0.15))
    ident_env = ident_env * (1 + 0.9 * rise) * fall
    breath = (_norm(nas) + 0.55 * _norm(hi) * (0.4 + 0.6 * rise) + 0.35 * _norm(leaks) + 0.45 * _norm(al)) * flut * ident_env * surge
    # the strained hum through the stitches: rising with the strain, pressed, period-doubled
    hum = closed_hum(dur, [104.0, 96.0][i], [150.0, 140.0][i], rng, vowel="nmnm", pd=0.6, fry_amp=0.9, press=(0.26, 0.08),
                     skull=(2.8, 0.3), lp=1800.0, amp_keys=[(0.0, 0.0), (0.08, 0.7), (0.3, 0.55), (0.8, 1.0), (dur, 0.6)])
    hum = odrive(hum * fall, 8.0, 0.3)
    # 2. the charge: a quickening heartbeat (1.4 -> 4 beats/s), the steady sub rising (48 -> 54 Hz),
    #    voices pouring in (a whisper cluster, half reversed, and two voices rising out of their own
    #    reversed reverb), an ear-ring climbing 3.4 -> 4.4 kHz
    hb = heartbeat(n, beats, rng, gap=[0.42 / (1.4 + 2.6 * np.clip((b - 0.15) / 0.8, 0, 1)) for b in beats], dub_db=-4.0)
    hb = hb * (0.35 + 0.65 * rise) * fall
    sub_e = (0.15 + 0.85 * rise) * np.clip((t - 0.1) / 0.3, 0, 1) * fall
    sub = steady_sub(dur, 48.0, 54.0, sub_e, second_db=-6.0)
    bx, spans = breath_bursts(out, "the voices pouring in (the excitation of their whispers)")
    clus = np.zeros(n)
    for k, (fs, st, rev) in enumerate([(1.0, 0.25, False), (1.2, 0.35, True), (1.27, 0.5, False), (0.95, 0.45, True)][:3 + i]):
        ln = dur - st
        w = mind_whisperer(ln, rng, fs, exc=breath_bed(ln, rng, bx, spans), rate=(7.0, 11.0), pressed=0.4 if k % 2 else 0.0)
        w = w[::-1] if rev else w
        w = spectral(w, rng, bright=6500.0, dark=1200.0)
        clus[_n(st):_n(st) + len(w)] += _norm(w)[:n - _n(st)] * fx.undb(-2.0 * k)
    clus = fx.highpass(clus, SR, 400, 2) * rise * fall
    vv = np.zeros(n)
    for k, (fs, f0) in enumerate([(1.0, 165.0), (1.2, 290.0)]):
        f0 = f0 * rng.uniform(0.94, 1.06)
        keys = [(0.0, f0, 0.0, "u", 0.5), (0.35, f0 * 1.06, 0.7, "o", 0.35), (0.7, f0 * 2 ** (5 / 12), 1.0, "a", 0.3),
                (0.9, f0 * 2 ** (7 / 12), 1.0, "a", 0.25)]
        v = gvoice(keys, rng, fs=fs, tp=0.3, tn=0.1, jit=0.025, vib=(5.6, 0.03), pd=0.5, tail=0.1,
                   cracks=[(rng.uniform(0.55, 0.8), rng.uniform(0.06, 0.12), 2 ** (rng.uniform(2, 4) / 12))])
        v = spectral(v, rng)
        sw, lead = preverb(v, db=-8.0, rt60=1.0)
        st = 0.3 + 0.08 * k
        vfull = fx.mix([(sw, max(0.0, st - lead)), (v, st)], SR, dur=dur)
        vv += _norm(vfull) * fx.undb(-3 * k)
    vv = fx.highpass(vv, SR, 250, 2) * fall
    ring = ear_ring(dur, [3400, 3600][i], [4400, 4700][i], rng) * (rise ** 1.5) * fall
    al_hi = _norm(al_hi) * ident_env / (np.max(ident_env) + 1e-12)
    y = fx.mix([(breath, 0, 0), (hum, 0, -12), (hb, 0, -7), (sub, 0, -15), (clus, 0, -4), (vv, 0, -3), (ring, 0, -16),
                (al_hi, 0, HISS_AIR_DB[i])], SR, dur=dur)
    y = odrive(y, 4.0, 0.2)
    y = fx.eq(y, SR, [("hp", 30, 2), ("lp", 9600)])
    return y


SHADE_FLAT = {"sblink": 2.5, "swhisper": 0.0, "shiss": 0.0}   # the Shade: shade_shape (dB of the blink's last
                                                               # flat-top; every Shade file's .wav peak kept
                                                               # <= -0.25 dBFS); the other groups: master_shape


HISS_AIR_DB = [-9.0, -5.0]


BUILDERS = {"zmoan": zmoan, "zsnarl": zsnarl, "zshriek": zshriek, "zroar": zroar, "zpain": zpain,
            "zdeath": zdeath, "sblink": sblink, "swhisper": swhisper, "shiss": shiss}

def build(group, i):
    rng = np.random.default_rng(1000 + 37 * list(GROUPS).index(group) + i)
    y = BUILDERS[group](i, rng)
    if group in ("zmoan", "swhisper"):
        # sustained voices run out of breath over their last 0.4 s (a dB-linear fall), not a cliff
        y = tailoff(y, 0.4, 36, 1.3)
    rel = "zombie/%s_%d" % (group, i)
    if group in SHADE_FLAT:
        y, rep = shade_shape(y, rel, group, SHADE_FLAT[group])
    else:
        y, rep = master_shape(y, rel, group)
    fx.write(os.path.join(OUT, "%s_%d.ogg" % (group, i)), y, SR)
    return rep


def main(argv):
    groups = [g for g in argv if g in GROUPS] or list(GROUPS)
    os.makedirs(OUT, exist_ok=True)
    levels = {}
    if os.path.exists(LEVELS):
        try:
            levels = json.load(open(LEVELS))
        except ValueError:
            levels = {}
    # the credits file keeps the other groups' rows when only some groups are rebuilt
    old = []
    cpath = os.path.join(fx.CREDITS_DIR, "zombies.json")
    if os.path.exists(cpath) and len(groups) < len(GROUPS):
        old = [r for r in json.load(open(cpath)) if not any("/%s_" % g in r["output"] for g in groups)]
    for g in groups:
        for i in range(GROUPS[g]):
            rep = build(g, i)
            levels["%s_%d" % (g, i)] = {"Mmax": round(rep["L"], 2), "L_ref": round(rep["L_ref"], 2),
                                        "metric": "Mmax (brief section 3, E2%s)" % (", E1 Lbar" if g == "sblink" else ""),
                                        "peak": round(rep["peak"], 2)}
            print("%-11s L %6.1f (ref %6.1f, miss %+.1f)  peak %5.1f  crest gap %+.1f %s" % (
                "%s_%d" % (g, i), rep["L"], rep["L_ref"], rep["miss_db"], rep["peak"], rep["crest_gap"],
                "" if rep.get("level_ok", True) and rep.get("peak_ok", True) else "  <-- LEVEL/PEAK"))
    cr.entries = old + cr.entries
    cr.dump()
    with open(LEVELS, "w") as f:
        json.dump(dict(sorted(levels.items())), f, indent=1)


if __name__ == "__main__":
    with warnings.catch_warnings():
        warnings.simplefilter("ignore", RuntimeWarning)
        main(sys.argv[1:])
