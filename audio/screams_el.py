#!/usr/bin/env python3
"""
The distant screams behind the main menu (audio/screams/scream_*.wav, played only by scripts/menu_scene.gd: men
screaming somewhere out in the dark, 26-48 m away on the dry SFX bus) from ElevenLabs takes. This replaces
audio/screams.py's formant performances (screams.py is kept: its band fit, crest fit, level offsets and, for
scream_cries, its distance chain are imported from it and run unchanged; music/samples.py still imports its voice
model; running screams.py itself would overwrite these files with the old synthesis).

Sources: audio/screams_src/*.mp3, named <slot>_<take>.mp3, generated on the project owner's ElevenLabs account; the
prompts, voice and generation ids are in audio/screams_src/prompts.json and the credits (audio/credits/screams_el.json).
Only the takes used are kept.
  - scream_cries: take b, ElevenLabs Sound Effects (text-to-sound v3), Dec 2026 (unchanged since: the user liked it).
  - the other six (remade Dec 2026, user request: "they need to be terrified and haunting"):
      nooo, why, aaah: ElevenLabs Text to Speech, eleven_v3 with audio tags ([terrified] [screaming]
        [sobbing] [voice breaking] [gasps]), spoken by the ElevenLabs voice-library voice "James P - Scared
        Australian" (dOdGri2hgsKdUEaU09Ct: "an adult male scared for his life"), 3 takes per line;
      agony: ElevenLabs Sound Effects (text-to-sound v3), 4 takes (a second man: a ragged, breaking wail). The aaah
        and agony slots were also tried both ways (4 SFX takes of aaah, 3 TTS takes of agony).
  - help and no_no (remade again Dec 2026, user request: "they sound silly and not scared": the first takes were a
    clean, high (f0 ~400-530 Hz, HNR 10-17 dB) shouted "HELP!" / "NO!" with an accent, read as theatrical): ElevenLabs
    Text to Speech, eleven_v3, spoken by "Terrified Man (menu screams)" (37D69Uz3E3TIfscfHKoF), a voice designed for
    them with ElevenLabs Voice Design (eleven_ttv_v3: "a hoarse, breathless adult man in mortal terror, voice cracking,
    screaming and pleading ...", the third of three previews), lowercase prompts with ellipses and few capitals
    ([terrified] [out of breath] [panicked] [crying] [screaming]). 20 takes were auditioned through this chain: the
    designed voice at stability 0.5 and 0 (stuttered prompts), the library voice "Jerry B." (NPVegEkwslClHaSZqnyS) and
    ElevenLabs Sound Effects (a distant man screaming the words). The picks are hoarse, low-to-mid (f0 ~170-190 Hz)
    voices that crack upward (27-38 semitones of range), rough (jitter 3-4 %, shimmer 11-14 %, HNR 8-9 dB) and
    breathy (gasps between the words).
    Picked on spectrograms (the pitch breaking upward, gasps between screams, roughness: HNR / jitter / shimmer) and a
    local speech recogniser (faster-whisper base.en on this machine; no ElevenLabs transcription, no credits).

    python3 -B audio/screams_el.py [names...]    names: aaah agony cries help no_no nooo why (default: all)
    flock <gp_ps2.lock> python3 -B audio/ps2.py screams

Writes UNMASTERED 48 kHz mono .ogg renders to audio/screams/ (ps2.py masters them at store 16000, with the 10-bit /
16 kHz crush, into the .wav files the menu loads). Give the names: running it for cries rewrites that file (the same
chain as before, so the same sound, but the menu's scream_cries.wav is the signed-off master: leave it alone).

THE COMMON START (every file): the take's mid at 48 kHz, DC out, high-passed 90 Hz, from its first sound (-36 dB onset,
10 ms before).

scream_cries (unchanged): the dry part ended inside its cap by slaughterhouse_el.natural_end, then
screams.distance_ps2 (high-pass 130 Hz, chest +3 dB at 220 Hz, a touch of tanh, air absorption: low-pass 4.2 kHz
24 dB/oct, presence +2 dB at 1.1 kHz, and the baked 'distant' SPU space, rt60 2.2 s) at wet -10 dB re dry, then the
mix chain below, faded if longer than the old length + 0.3 s. Take b, its first three "ah"s (faded out over 0.25 s at
3.45 s, before the fourth), cap 3.6 s.

THE HAUNTED CHAIN (the other six), haunt(): a man far off in the night, his voice rolling back off the tree line and
hanging in the air after he stops.
  1. the voice across a compound: high-pass 130 Hz, chest +3 dB at 220 Hz, a touch of tanh (the strained throat);
  2. air absorption that DRIFTS: a 12 dB/oct low-pass whose cutoff wanders 2.9-4.3 kHz on a slow 3.1 s sine (the
     night air and the wind between him and you), under a fixed 4.6 kHz 24 dB/oct ceiling, and a slow +-0.8 dB
     waver (1.7 s period); presence +2 dB at 1.1 kHz keeps the words;
  3. the slap-back off the tree line: the voice band-limited to 320-1700 Hz, SLAP ms later (180-290 ms, per
     file), -5 dB (help and no_no: -9 dB, so a pleading word is not answered by an obvious echo), smeared over three taps 20 ms wide (a wall of trunks, not a flat wall), and a fainter second
     reflection at 2.2 x SLAP (-18 dB, low-passed 1.1 kHz) off something further away;
  4. the long dark tail: voice + slap through the baked 'distant' SPU space (rt60 setting 5.0 s, size 1.5, damped at
     3.5 kHz, nothing above 4 kHz, send 300-2200 Hz: about 20 dB a second heard), ducked 6 dB under the loudest of
     the voice (a 30/450 ms follower) so the words stay clear and the tail blooms when he stops, at -6 dB energy re
     the dry: it hangs 2-3 s after the last cry and dies into the night (the recogniser hears every word in the
     mastered files).
  The dry part is ended inside its cap by slaughterhouse_el.natural_end, except aaah, which is CUT OFF: the take
  stops dead at the top of the second scream (a 12 ms fade) and only the echo and the tail go on.
Then the MIX CHAIN (every file): screams.fit_bands (the brief's band windows, at most 10 dB), fx.finish,
screams.fit_crest (the mix rule's peak window; the haunted files aim 1.0 dB under the reference peak, cries 0.8),
normalise, the length cap (cries: the old length + 0.3 s, a 0.4 s fade; the haunted files: their dry length + 3.4 s
and at most 5.9 s, the brief's 2.5-6 s, a 1.2 s fade to -80 dB), fx.match_ref against screams/<name> (Mmax parity
with the file replaced) plus OFFSET (aaah +0.4, why -0.15 dB: the seven files' spread 1.5 dB, under 2),
zombies_el.crush_end (the end where ps2.py's 10-bit crush leaves the last non-zero sample) and, for the haunted
files, quiet_end (the mastered file's last 10 ms under -60 dB re its peak, below the crush's last step).

  scream_aaah   TTS take c: a shriek, a gasp, then a long scream that cuts off. Whole take (2.5 s), slap 240 ms.
  scream_agony  SFX take b: a ragged wail whose voice cracks upward, falling away. From 0.2 s, cap 3.5 s, slap 270 ms.
  scream_help   TTS take db (designed voice, take b): a breathless "help... somebody help me", a gasp, then a
                screamed, cracking "help me! please!". From 1.0 s (the first whispered "help" is too quiet to carry),
                the 0.45 s silence before the scream taken out (2.85-3.30 s), slap 210 ms at -9 dB.
  scream_no_no  TTS take db (designed voice, take b): a trembling "no, no, no, no" between gasps, then a screamed
                "no, NO!" whose voice breaks upward. From 1.3 s (after a whispered first "no"), the sobbed "please"
                and the pause around it taken out (3.00-5.45 s), slap 180 ms at -9 dB.
  scream_nooo   TTS take a: a shriek, a gasp, then a long breaking "NOOOO". Whole take (3.1 s), slap 290 ms.
  scream_why    TTS take b: sobbing breaths, "WHY?!", then "WHYYY?!" with the voice cracking high. From 0.6 s,
                slap 230 ms.
Mastered: 4.7-5.5 s long (cries 3.8 s), Mmax -10.8..-12.4 (the old files' -10.9..-12.5), peaks -1.4..-2.4 dBFS.
Deterministic (no random numbers).
"""
import json
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np                            # noqa: E402

import ps2fx as fx                            # noqa: E402
import el_common as E                         # noqa: E402
import screams as S                           # noqa: E402
import zombies_el as ZE                       # noqa: E402

SR = fx.SR
OUT = os.environ.get("GP_EL_OUT") or os.path.join(fx.AUDIO, "screams")
REPORT = {}
T = LV = None

# scream_cries: the original distance chain (unchanged). name: (take, start s, end s or None, dry cap s, wet dB)
PLAN = {
    "cries": ("scream_cries_b", 0.0, 3.45, 3.6, -10.0),
}
RT60 = 2.2

# the haunted six. name: (take, start s, end s or None, dry cap s, slap ms, phase rad, cut off, splices[, slap dB])
# splices: (t0, t1) take seconds taken out (quiet panting between two cries, 30 ms crossfades); slap dB: SLAP_DB
# unless given
HAUNT = {
    "aaah": ("scream_aaah_tc", 0.0, None, 2.6, 240.0, 0.3, True, ()),
    "agony": ("scream_agony_sb", 0.2, None, 3.5, 270.0, 2.1, False, ()),
    "help": ("scream_help_db", 1.0, None, 4.1, 210.0, 4.0, False, ((2.85, 3.30),), -9.0),
    "no_no": ("scream_no_no_db", 1.3, None, 3.9, 180.0, 1.2, False, ((3.00, 5.45),), -9.0),
    "nooo": ("scream_nooo_ta", 0.0, None, 3.2, 290.0, 5.2, False, ()),
    "why": ("scream_why_tb", 0.6, None, 3.1, 230.0, 3.1, False, ()),
}
HAUNT_RT60 = 5.0                 # the SPU reverb's rt60 setting (its damping and the dark send shorten the decay heard)
HAUNT_WET = -6.0                 # tail energy re the dry
HAUNT_DAMP = 3500.0
HAUNT_SIZE = 1.5
HAUNT_DUCK = 6.0                 # dB the tail is held down under the loudest of the voice
SLAP_DB = -5.0
CREST_SLACK = 1.0                # fit_crest aims the peak 1.0 dB under the reference's (0.8 for cries; inside the
                                 # +-1.5 dB window): the tail makes the file denser and why would need a +10 dB accent
TAIL_S = 3.4                     # the haunted files end at most this long after the dry (a 1.2 s fade to -80 dB)
MAX_S = 5.9                      # and at most this long (the brief's 2.5-6 s for a distant scream)
OFFSET = dict(S.OFFSET, aaah=0.4)   # why -0.15 (screams.py); aaah +0.4 (was +0.15): the seven files' spread
                                    # stays under 2 dB (1.7 dB) with the haunted aaah's long, cut-off tail
NAMES = ["aaah", "agony", "cries", "help", "no_no", "nooo", "why"]

# the TTS takes (credited as ElevenLabs Text to Speech, not Sound Effects); each take's voice is in prompts.json
TTS_VOICE = "James P - Scared Australian"          # aaah, nooo, why (ElevenLabs voice library)
TTS_VOICE_ID = "dOdGri2hgsKdUEaU09Ct"
TTS_VOICE2 = "Terrified Man (menu screams)"        # help, no_no (designed with ElevenLabs Voice Design)
TTS_VOICE2_ID = "37D69Uz3E3TIfscfHKoF"
SFX_NOTE = ("Generated with ElevenLabs Sound Effects (text-to-sound v3) on the project owner's account; processed in "
            "audio/screams_el.py (scream_cries: the distance and mix chain of audio/screams.py; scream_agony: its "
            "haunted distance chain)")


def haunt(y, slap_ms, phase, wet_db=None, rt60=None, slap_db=None):
    """The haunted distance (see the docstring): drifting air absorption, a smeared slap-back off the tree line and a
    fainter second reflection, and a long dark tail."""
    R = SR
    wet_db = HAUNT_WET if wet_db is None else wet_db
    rt60 = HAUNT_RT60 if rt60 is None else rt60
    y = fx.highpass(y, R, 130, order=2)
    y = fx.peak(y, R, 220, 3.0, q=0.9)
    y = fx.saturate(y, 1.5, "tanh")
    t = np.arange(len(y)) / R
    u = 0.5 + 0.5 * np.sin(2 * np.pi * t / 3.1 + phase)
    y = fx.sweep(y, R, 2900.0 * (4300.0 / 2900.0) ** u, q=0.6, mode="lp")
    y = fx.lowpass(y, R, 4600, order=4)
    y = y * fx.undb(0.8 * np.sin(2 * np.pi * t / 1.7 + 2.0 * phase))
    y = fx.peak(y, R, 1100, 2.0, q=0.8)
    band = fx.highpass(fx.lowpass(y, R, 1700, order=2), R, 320, order=2)
    s1 = fx.mix([(band, (slap_ms + d) / 1000.0, g) for d, g in ((-9.0, -6.0), (0.0, 0.0), (11.0, -4.5))], R)
    s1 *= fx.undb(SLAP_DB if slap_db is None else slap_db) / (1 + fx.undb(-6.0) + fx.undb(-4.5))
    s2 = fx.shift(fx.lowpass(band, R, 1100, order=2), R, 2.2 * slap_ms / 1000.0) * fx.undb(-18.0)
    n = max(len(s1), len(s2))
    voice = fx.pad(y, n) + fx.pad(s1, n) + fx.pad(s2, n)
    send = fx.highpass(fx.lowpass(voice, R, 2200, order=2), R, 300, order=2)
    w = fx.baked(send, R, "distant", dry=False, rt60=rt60, damp_hz=HAUNT_DAMP, lp_hz=4000.0, size=HAUNT_SIZE)
    env = fx.follow(fx.pad(y, len(w)), R, attack_ms=30.0, release_ms=450.0)
    w *= fx.undb(-HAUNT_DUCK * env / (env.max() + 1e-12))      # held down under the voice, blooming after it
    w *= np.sqrt(np.sum(y ** 2) * 10 ** (wet_db / 10) / (np.sum(w ** 2) + 1e-20))
    N = max(n, len(w))
    return fx.pad(voice, N) + fx.pad(w, N)


def mix_chain(name, rel, y, tgt, mx, slack=0.8):
    y, tilt = S.fit_bands(fx, y, rel)
    y = fx.finish(y, SR, end_db=-64.0, fade_ms=10)
    y, gap, acts = S.fit_crest(fx, y, rel, slack)
    y = fx.finish(fx.pad(fx.normalize(y, -1.0), len(y) + fx.n_(0.05, SR)), SR, end_db=-64.0, fade_ms=10)
    if len(y) > int(mx[0] * SR):
        y = E.end_fade(y, int(mx[0] * SR), *mx[1:])
    y, rep = fx.match_ref(y, SR, rel)
    if OFFSET.get(name):
        y = fx.gain(y, OFFSET[name])
    y = ZE.crush_end(y, rel)
    if name in HAUNT:
        y = quiet_end(y, rel)
    T.done(rel)
    fx.write(os.path.join(OUT, "scream_%s.ogg" % name), y, SR)
    p, psr = fx.preview(y, SR, rel)
    new_v = E._metric(p, rel, psr)[0]
    REPORT[rel] = {"len_old": tgt["len_s"], "len": round(len(y) / SR, 3), "old": tgt["value"], "metric": tgt["metric"],
                   "new": round(new_v, 2), "miss_vs_old": round(new_v - tgt["value"], 2), "peak": round(fx.peak_db(p), 2),
                   "crest": acts, "tilt_db": [round(float(v), 1) for v in tilt]}
    print("%-20s %.2f s (old %.2f)  %s %.2f vs old %.2f (%+.2f)  peak %.2f  %s  tilt %s" % (
        rel, len(y) / SR, tgt["len_s"], tgt["metric"], new_v, tgt["value"], new_v - tgt["value"], fx.peak_db(p), acts,
        REPORT[rel]["tilt_db"]), flush=True)


def quiet_end(y, rel, want_db=-61.5, tries=4):
    """The haunted tails die below the 10-bit crush's last step (~-54 dBFS), where the mastered file is a sparse
    toggle of +-1 step: end the render where the mastered file's last 10 ms are under want_db re its peak (the
    brief's end rule: the last 10 ms <= -60 dB), at the latest such point, then crush_end again."""
    for _ in range(tries):
        p, psr = ZE.mastered_wav(y, rel)
        m = p.mean(1)
        k10 = int(0.010 * psr)
        pk = np.max(np.abs(m)) + 1e-12
        if 20 * np.log10(np.sqrt(np.mean(m[-k10:] ** 2)) / pk + 1e-12) <= -60.5:
            break
        r = 20 * np.log10(np.sqrt(np.convolve(m ** 2, np.ones(k10) / k10, "valid")) / pk + 1e-12)
        ok = np.where(r[: len(r) - k10] <= want_db)[0]          # window m[i:i+k10]
        if not len(ok):
            break
        y = fx.fade_out(y[:min(len(y), int((ok[-1] + k10) / psr * SR))], SR, 3)
        y = ZE.crush_end(y, rel)
    return y


def start(tk, a, b):
    y = T.mono(tk, a, b)
    y = fx.highpass(y - np.mean(y), SR, 90, 2)
    return fx.fade_in(E.lead_trim(y, -36.0, 10.0), SR, 8)


def build(name):
    rel = "screams/scream_%s" % name
    tgt = LV.target(rel, os.path.join(fx.AUDIO, rel + ".wav"))
    if name in PLAN:                                   # cries: the original chain
        tk, a, b, cap, wet = PLAN[name]
        y = start(tk, a, b)
        if b is not None:
            y = fx.fade_out(y, SR, 250)
        y = E.natural_end(y, cap, fade_s=0.6, tail_s=0.3, rt60=1.2, wet_db=-14.0, lp_hz=1800.0)
        y = S.distance_ps2(fx, y, wet, RT60)
        return mix_chain(name, rel, y, tgt, (tgt["len_s"] + 0.3, 400.0))
    tk, a, b, cap, slap, phase, cut, splices = HAUNT[name][:8]
    slap_db = HAUNT[name][8] if len(HAUNT[name]) > 8 else None
    if splices:
        bounds = [a] + [t for sp in splices for t in sp] + [b]
        parts = [T.mono(tk, bounds[i], bounds[i + 1]) for i in range(0, len(bounds), 2)]
        y = parts[0]
        for q in parts[1:]:
            y = fx.concat(y, q, SR, 30.0)
        y = fx.highpass(y - np.mean(y), SR, 90, 2)
        y = fx.fade_in(E.lead_trim(y, -36.0, 10.0), SR, 8)
    else:
        y = start(tk, a, b)
    if cut:
        y = fx.fade_out(y[:fx.n_(cap, SR)], SR, 12)
    else:
        y = E.natural_end(y, cap, fade_s=0.6, tail_s=0.3, rt60=1.2, wet_db=-14.0, lp_hz=1800.0)
    dry_s = len(y) / SR
    y = haunt(y, slap, phase, slap_db=slap_db)
    mix_chain(name, rel, y, tgt, (min(dry_s + TAIL_S, MAX_S), 1200.0, -80.0), CREST_SLACK)


def tts_credits(path):
    """Re-label the credit rows of the TTS takes (Takes.credits writes every row as Sound Effects); the SFX rows
    (cries, agony) share SFX_NOTE."""
    rows = json.load(open(path))
    for r in rows:
        take = r["use"].rsplit("/", 1)[-1][:-4]
        pr = T.prompts.get(take.rsplit("_", 1)[0], {})
        if pr.get("model") != "eleven_v3":
            r["note"] = SFX_NOTE                # one note for the category's SFX rows (CREDITS.md shows one)
            continue
        r["source"] = "elevenlabs/text-to-speech-v3/screams"
        r["title"] = "ElevenLabs Text to Speech (eleven_v3): screams"
        r["licence"] = "Generated (ElevenLabs Text to Speech, project owner's account)"
        r["page"] = "https://elevenlabs.io/text-to-speech"
        r["note"] = ("Generated with ElevenLabs Text to Speech (eleven_v3, audio tags) on the project owner's account, "
                     "voices '%s' (%s, ElevenLabs voice library: aaah, nooo, why) and '%s' (%s, designed for help "
                     "and no_no with ElevenLabs Voice Design, eleven_ttv_v3, on the project owner's account); "
                     "processed in audio/screams_el.py (its haunted distance chain and the mix chain of "
                     "audio/screams.py)" % (TTS_VOICE, TTS_VOICE_ID, TTS_VOICE2, TTS_VOICE2_ID))
        r["prompt"] = "%s (spoken by '%s')" % (pr["prompt"], pr.get("voice", TTS_VOICE))
    with open(path + ".tmp", "w") as f:
        json.dump(rows, f, indent=1)
    os.replace(path + ".tmp", path)


def main():
    global T, LV
    E.warnings_off()
    T = E.Takes("screams")
    LV = E.Levels("screams")
    want = [a for a in sys.argv[1:] if a in NAMES] or list(NAMES)
    for n in want:
        build(n)
    rp = os.environ.get("GP_EL_REPORT")
    if rp:
        old = json.load(open(rp)) if os.path.exists(rp) else {}
        old.update(REPORT)
        json.dump(old, open(rp, "w"), indent=1, default=lambda v: v.item() if hasattr(v, "item") else str(v))
    if not os.environ.get("GP_EL_OUT"):
        T.credits("screams_el", "Generated with ElevenLabs Sound Effects (text-to-sound v3) on the project owner's "
                  "account; processed in audio/screams_el.py (the distance and mix chain of audio/screams.py)")
        tts_credits(os.path.join(fx.CREDITS_DIR, "screams_el.json"))


if __name__ == "__main__":
    main()
