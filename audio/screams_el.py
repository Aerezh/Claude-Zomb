#!/usr/bin/env python3
"""
The distant screams behind the main menu (audio/screams/scream_*.wav, played only by scripts/menu_scene.gd: men
screaming somewhere out in the dark, 26-48 m away on the dry SFX bus) from ElevenLabs takes. This replaces
audio/screams.py's formant performances (screams.py is kept: its distance chain, band fit, crest fit and level
offsets are imported from it and run unchanged; music/samples.py still imports its voice model; running screams.py
itself would overwrite these files with the old synthesis).

Sources: audio/screams_src/*.mp3, takes generated with ElevenLabs Sound Effects (text-to-sound v3,
eleven_text_to_sound_v3) on the project owner's account (44.1 kHz stereo MP3), named <slot>_<take>.mp3; the prompts
are in audio/screams_src/prompts.json and the credits (audio/credits/screams_el.json). Only the takes used are kept.

    python3 -B audio/screams_el.py [names...]    names: aaah agony cries help no_no nooo why (default: all)
    flock <gp_ps2.lock> python3 -B audio/ps2.py screams

Writes UNMASTERED 48 kHz mono .ogg renders to audio/screams/ (ps2.py masters them at store 16000 into the .wav files
the menu loads).

THE CHAIN (every file): the take's mid at 48 kHz, DC out, high-passed 90 Hz, from its first sound (-36 dB onset,
10 ms before); the dry part ended inside its cap by slaughterhouse_el.natural_end (the takes stop at their requested
length, some mid-cry); then screams.distance_ps2 (high-pass 130 Hz, chest +3 dB at 220 Hz, a touch of tanh, air
absorption: low-pass 4.2 kHz 24 dB/oct, presence +2 dB at 1.1 kHz, and the baked 'distant' SPU space, rt60 2.2 s) at
wet -10 dB re dry: the takes were asked for "far away in the dark" and already carry some distance, so the old files'
-8 dB would smear the words (the longer rt60 gives back the old files' 1-1.5 s dying tail); screams.fit_bands (the brief's band windows, at most 10 dB), fx.finish, screams.fit_crest
(the mix rule's peak window), fx.match_ref against screams/<name> (Mmax parity with the file replaced) plus
screams.OFFSET (aaah +0.15, why -0.15 dB: the seven files' spread under 2 dB). Longer than the old length + 0.3 s:
faded. Last, zombies_el.crush_end (the end where ps2.py's 10-bit crush leaves the last non-zero sample).

  scream_aaah   take c (a long desperate "aaah", sustained), cap 3.2 s dry.
  scream_agony  take a (a raw anguished wail falling away), cap 3.0 s dry.
  scream_cries  take b (sobbing cries; its first three "ah"s kept, faded out over 0.25 s at 3.45 s, before the
                fourth), cap 3.6 s.
  scream_help   take a ("help... HELP"), cap 3.5 s.          scream_no_no  take a ("NO!"), cap 3.55 s.
  scream_nooo   take a (a long despairing "nooo"), cap 3.0 s.  scream_why   take c ("why"), cap 2.8 s.
The spoken takes were picked by a local speech recogniser (faster-whisper base.en on this machine; no ElevenLabs
transcription, no credits): each was heard as its word ("Help!", "No!", "No!", "Why?", 0.53-0.61 confidence; the old
formant screams were heard as "and", "ma, ma", "mwah", "I"), and the mastered files are checked the same way.
Note: the no_no takes all say one "NO!", not "no, no, NO" (the take with the clearest word is used).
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

PLAN = {   # name: (take, start s, end s or None, dry cap s, wet dB)
    "aaah": ("scream_aaah_c", 0.0, None, 3.2, -10.0),
    "agony": ("scream_agony_a", 0.0, None, 3.0, -10.0),
    "cries": ("scream_cries_b", 0.0, 3.45, 3.6, -10.0),
    "help": ("scream_help_a", 0.0, None, 3.5, -10.0),
    "no_no": ("scream_no_no_a", 0.0, None, 3.55, -10.0),
    "nooo": ("scream_nooo_a", 0.0, None, 3.0, -10.0),
    "why": ("scream_why_c", 0.0, None, 2.8, -10.0),
}
RT60 = 2.2

def build(name):
    rel = "screams/scream_%s" % name
    tgt = LV.target(rel, os.path.join(fx.AUDIO, rel + ".wav"))
    tk, a, b, cap, wet = PLAN[name]
    y = T.mono(tk, a, b)
    y = fx.highpass(y - np.mean(y), SR, 90, 2)
    y = fx.fade_in(E.lead_trim(y, -36.0, 10.0), SR, 8)
    if b is not None:
        y = fx.fade_out(y, SR, 250)
    y = E.natural_end(y, cap, fade_s=0.6, tail_s=0.3, rt60=1.2, wet_db=-14.0, lp_hz=1800.0)
    y = S.distance_ps2(fx, y, wet, RT60)
    y, tilt = S.fit_bands(fx, y, rel)
    y = fx.finish(y, SR, end_db=-64.0, fade_ms=10)
    y, gap, acts = S.fit_crest(fx, y, rel)
    y = fx.finish(fx.pad(fx.normalize(y, -1.0), len(y) + fx.n_(0.05, SR)), SR, end_db=-64.0, fade_ms=10)
    mx = tgt["len_s"] + 0.3
    if len(y) > int(mx * SR):
        y = E.end_fade(y, int(mx * SR), 400.0)
    y, rep = fx.match_ref(y, SR, rel)
    if S.OFFSET.get(name):
        y = fx.gain(y, S.OFFSET[name])
    y = ZE.crush_end(y, rel)
    T.done(rel)
    fx.write(os.path.join(OUT, "scream_%s.ogg" % name), y, SR)
    p, psr = fx.preview(y, SR, rel)
    new_v = E._metric(p, rel, psr)[0]
    REPORT[rel] = {"len_old": tgt["len_s"], "len": round(len(y) / SR, 3), "old": tgt["value"], "metric": tgt["metric"],
                   "new": round(new_v, 2), "miss_vs_old": round(new_v - tgt["value"], 2), "peak": round(fx.peak_db(p), 2),
                   "crest": acts, "tilt_db": [round(float(v), 1) for v in tilt]}
    print("%-20s %.2f s (old %.2f)  %s %.2f vs old %.2f (%+.2f)  peak %.2f  %s" % (
        rel, len(y) / SR, tgt["len_s"], tgt["metric"], new_v, tgt["value"], new_v - tgt["value"], fx.peak_db(p), acts),
        flush=True)


def main():
    global T, LV
    E.warnings_off()
    T = E.Takes("screams")
    LV = E.Levels("screams")
    want = [a for a in sys.argv[1:] if a in PLAN] or list(PLAN)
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


if __name__ == "__main__":
    main()
