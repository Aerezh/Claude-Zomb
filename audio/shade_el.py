#!/usr/bin/env python3
"""
THE SHADE's sounds (audio/zombie/sblink_*, swhisper_*, shiss_*) from ElevenLabs takes, with the weight the user
approved for it kept (the heavy guns' overload on its body, the AGC pump, its hum through the stitches, the charging
stare's pressure sub). This replaces audio/zombies.py's Shade groups (zombies.py is kept: its thump, hum, sub,
overload and the Shade's mastering, shade_shape, are imported from it unchanged; running zombies.py would overwrite
these files with the old synthesis).

Sources: audio/shade_src/*.mp3, takes generated with ElevenLabs Sound Effects (text-to-sound v3,
eleven_text_to_sound_v3) on the project owner's account (44.1 kHz stereo MP3), named <slot>_<take>.mp3; the prompts
are in audio/shade_src/prompts.json and the credits (audio/credits/shade_el.json). Only the takes used are kept.

    python3 -B audio/shade_el.py [groups...]      groups: sblink swhisper shiss (default: all)
    flock <gp_ps2.lock> python3 -B audio/ps2.py zombie

Writes UNMASTERED 48 kHz mono .ogg renders to audio/zombie/ (ps2.py: store 22050, .wav), the Shade rows of
audio/zombie_levels.json and audio/credits/shade_el.json.

WHERE THEY PLAY (unchanged): sblink at both ends of every blink (two variants at once, 0 dB, 45 m), the eye flash at
pitch 0.45 (+4 dB) and the sacrifice box's swallow at 0.55 (+2 dB); swhisper the idle voice (1.0) and the sacrifice
box (0.6-0.7); shiss the stare charging (+2 dB, from the arrival blink to the eye flash 0.7-1.4 s later; shade.gd
pulls it away when the eyes flash).

  sblink_0..2   takes b / d / a (sblink: an air crack, bones snapping, a body thud, a torn whoosh of cries), from
                their hit (within 10 dB of the 20 ms peak, 4 ms before), 1.20 / 1.32 / 1.12 s (the old lengths'
                designs), high-passed at 120 Hz so the sub band is the thump's alone; under it zombies.body_thump: the
                guns' saturated falling sine 1.75x -> 90 / 86 / 94 Hz (the end pitch differs per variant: two
                blinks heard at once never beat; at 0.45x it ends at 39-42 Hz), held 90 ms, t60 0.32 / 0.36 / 0.30 s,
                at -1 dB; zombies.overload (the band under 220 Hz hard-clipped 9 dB under its peak, the first 0.24 s
                flat-topped 5 dB), the camcorder AGC dip (3.5-4.5 dB at 0.18-0.22 s, swelling back), HP 35 Hz (4th
                order); zombies.shade_shape with the blink's last 2.5 dB flat-top. (c: a plain whoosh, no body.)
  swhisper_0..3 takes a / b / c / d (several ghostly voices whispering), from their first breath, the old lengths
                1.81 / 2.04 / 1.55 / 1.89 s; under them the Shade's hum through the stitches (zombies.closed_hum,
                "mnm", 104-126 Hz, -16 dB, high-passed 95 Hz, lightly driven); EQ hp 90 / +2 dB at 3 kHz / lp 9.5 kHz,
                a 3 dB sag over the file, a swell in from 30 % over 0.1 s, out over 0.25 s and a 0.4 s run-out.
  shiss_0..1    takes b / c (a long hissing breath through stitched lips, building), 1.45 / 1.50 s from 0.15 s in;
                the take's own slow envelope flattened (divided by its 120 ms RMS^0.7) and re-shaped to the stare's
                charge (-4 dB by 50 ms, sagging to -9 at 0.3 s, building to its climax at 0.9 s, held to 1.30 / 1.36 s,
                a 0.12 s release); under it the steady pressure sub 48 -> 54 Hz (zombies.steady_sub, -15 dB) and the
                strained hum rising 100 -> 145 Hz (-12 dB); a 4 dB asymmetric drive (zombies.odrive). (a, d: their
                hiss is mostly above 4 kHz.)
The level: zombies.shade_shape (band windows, crest, the mix rule against zombie/<name>, the .wav peak <= -0.25);
then zombies_el.crush_end (the end where the 10-bit crush leaves its last non-zero sample).
Seeded (numpy default_rng per file): a re-run gives the same files.
"""
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np                            # noqa: E402

import ps2fx as fx                            # noqa: E402
import el_common as E                         # noqa: E402
import zombies_el as ZE                       # noqa: E402

SR = fx.SR
OUT = ZE.OUT
REPORT = {}
T = LV = None


def Z():
    import zombies
    return zombies


def from_hit(y, db=-10.0, pre=0.004):
    e = fx.rms_env(y, SR, 20.0)
    i = int(np.argmax(e >= np.max(e) * fx.undb(db)))
    h = SR // 1000
    k = len(y) // h
    fr = np.abs(y[:k * h]).reshape(k, h).max(1)
    j = max(0, i - int(0.03 * SR)) // h                    # the first sharp frame just before it
    seg = fr[j:i // h + 1]
    if len(seg):
        a = j + int(np.argmax(seg > seg.max() * fx.undb(-12)))
        i = a * h
    return fx.fade_in(y[max(0, i - int(pre * SR)):], SR, 0.5)


BLINK = ["sblink_b", "sblink_d", "sblink_a"]
BLINK_DUR = [1.2, 1.32, 1.12]
BLINK_F = [90.0, 86.0, 94.0]
BLINK_T60 = [0.32, 0.36, 0.30]
AGC = [(0.2, 4.0), (0.22, 4.5), (0.185, 3.5)]


def sblink(i, rng):
    z = Z()
    dur = BLINK_DUR[i]
    n = int(dur * SR)
    y = T.mono(BLINK[i])
    y = from_hit(y - np.mean(y))
    y = fx.highpass(y, SR, 120, 4)
    y = E.norm(fx.saturate(E.norm(y), 4.0, "tanh"))
    y = z.tailoff(fx.pad(y, n), 0.35, 40.0, 1.2)
    sub = z.body_thump(0.6, BLINK_F[i] * 1.75, BLINK_F[i], 0.032, BLINK_T60[i], drive_db=14.0, hold_s=0.09)
    y = fx.mix([(y, 0.0, 0.0), (sub, 0.0, -1.0)], SR, dur=dur)
    y = z.overload(y, low_db=9.0, top_db=5.0, until_s=0.24)
    tt = np.arange(len(y)) / SR
    ta, d = AGC[i]
    y = y * fx.undb(-d * np.clip((tt - ta) / 0.03, 0, 1) * np.exp(-np.maximum(tt - ta - 0.03, 0) / 0.28))
    return fx.highpass(y, SR, 35, 4)


WHISPER = ["swhisper_a", "swhisper_b", "swhisper_c", "swhisper_d"]
HUM_F = [(118.0, 104.0), (108.0, 98.0), (126.0, 110.0), (112.0, 100.0)]


def swhisper(i, rng):
    z = Z()
    dur = LV.target("zombie/swhisper_%d" % i, ZE.game_path("zombie/swhisper_%d" % i))["len_s"]
    y = T.mono(WHISPER[i])
    y = ZE.gate_room(fx.highpass(y - np.mean(y), SR, 60, 2), -40.0, -24.0)
    y = fx.pad(E.lead_trim(y, -34.0, 8.0), int(dur * SR))
    hum = z.closed_hum(dur, HUM_F[i][0], HUM_F[i][1], rng, vowel="mnm", pd=0.45, fry_amp=0.6, skull=(3.1, 0.3), lp=1300.0,
                       amp_keys=[(0.0, 0.0), (0.35, 0.8), (0.8, 1.0), (1.2, 0.5), (dur, 0.4)])
    hum = z.odrive(fx.highpass(hum, SR, 95, 4), 5.0, 0.25)
    y = fx.mix([(E.norm(y), 0, 0), (hum, 0, -16.0)], SR, dur=dur)
    y = fx.eq(y, SR, [("hp", 90, 4), ("peak", 3000, 2, 0.8), ("lp", 9500)])
    y = y * np.linspace(1.0, 0.7, len(y))
    y = z.swell(y, 0.1, 0.25, lo=0.3)
    return z.tailoff(y, 0.4, 36, 1.3)


HISS = ["shiss_b", "shiss_c"]
HISS_DUR = [1.45, 1.5]
HOLD_END = [1.3, 1.36]


def shiss(i, rng):
    z = Z()
    dur = HISS_DUR[i]
    n = int(dur * SR)
    y = T.mono(HISS[i], 0.15, 0.15 + dur + 0.05)
    y = fx.pad(fx.highpass(y - np.mean(y), SR, 60, 2), n)
    env = fx.rms_env(y, SR, 120.0)
    y = y / (env / np.max(env) + 0.05) ** 0.7                     # its own slow swell out ...
    t = np.arange(n) / SR
    he = HOLD_END[i]
    kt = [0.0, 0.05, 0.3, 0.9, he, dur]
    kv = [-14.0, -4.0, -9.0, 0.0, 0.0, -40.0]
    g = np.interp(t, kt, kv)                                      # ... and the stare's charge in
    y = E.norm(y * fx.undb(g))
    rise = np.clip((t - 0.25) / 0.5, 0, 1) ** 1.4
    fall = np.clip((dur - t) / (dur - he), 0, 1) ** 1.5
    sub = z.steady_sub(dur, 48.0, 54.0, (0.15 + 0.85 * rise) * np.clip((t - 0.1) / 0.3, 0, 1) * fall, second_db=-6.0)
    hum = z.closed_hum(dur, [104.0, 96.0][i], [150.0, 140.0][i], rng, vowel="nmnm", pd=0.6, fry_amp=0.9, press=(0.26, 0.08),
                       skull=(2.8, 0.3), lp=1800.0, amp_keys=[(0.0, 0.0), (0.08, 0.7), (0.3, 0.55), (0.8, 1.0), (dur, 0.6)])
    hum = z.odrive(hum * fall, 8.0, 0.3)
    y = fx.mix([(y, 0, 0), (hum, 0, -12.0), (sub, 0, -15.0)], SR, dur=dur)
    y = z.odrive(y, 4.0, 0.2)
    return fx.eq(y, SR, [("hp", 30, 2), ("lp", 9600)])


GROUPS = {"sblink": (3, sblink), "swhisper": (4, swhisper), "shiss": (2, shiss)}
SEED = {"sblink": 7701, "swhisper": 7801, "shiss": 7901}


def build(group, i):
    rel = "zombie/%s_%d" % (group, i)
    tgt = LV.target(rel, ZE.game_path(rel))
    y = GROUPS[group][1](i, np.random.default_rng(SEED[group] + i))
    y, rep = Z().shade_shape(y, rel, group, Z().SHADE_FLAT[group])
    y = ZE.crush_end(y, rel)
    T.done(rel)
    fx.write(os.path.join(OUT, "%s_%d.ogg" % (group, i)), y, SR)
    p, psr = fx.preview(y, SR, rel)
    new_v = E._metric(p, rel, psr)[0]
    REPORT[rel] = {"len_old": tgt["len_s"], "len": round(len(y) / SR, 3), "old": tgt["value"], "metric": tgt["metric"],
                   "new": round(new_v, 2), "miss_vs_old": round(new_v - tgt["value"], 2), "peak": round(rep["peak"], 2)}
    print("%-18s %.2f s (old %.2f)  %s %.2f vs old %.2f (%+.2f)  peak %.2f %s" % (
        rel, len(y) / SR, tgt["len_s"], tgt["metric"], new_v, tgt["value"], new_v - tgt["value"], rep["peak"],
        "" if rep.get("level_ok", True) and rep.get("peak_ok", True) else " <-- LEVEL/PEAK"), flush=True)
    return rep


def main():
    import json
    global T, LV
    E.warnings_off()
    T = E.Takes("shade")
    LV = E.Levels("shade")
    ZE.LV = LV
    want = [a for a in sys.argv[1:] if a in GROUPS] or list(GROUPS)
    levels = json.load(open(ZE.LEVELS)) if os.path.exists(ZE.LEVELS) else {}
    for g in want:
        for i in range(GROUPS[g][0]):
            rep = build(g, i)
            levels["%s_%d" % (g, i)] = {"Mmax": round(rep["L"], 2), "L_ref": round(rep["L_ref"], 2),
                                        "metric": "Mmax (brief section 3, E2%s)" % (", E1 Lbar" if g == "sblink" else ""),
                                        "peak": round(rep["peak"], 2)}
    rp = os.environ.get("GP_EL_REPORT")
    if rp:
        old = json.load(open(rp)) if os.path.exists(rp) else {}
        old.update(REPORT)
        json.dump(old, open(rp, "w"), indent=1, default=lambda v: v.item() if hasattr(v, "item") else str(v))
    if not os.environ.get("GP_EL_OUT"):
        with open(ZE.LEVELS + ".tmp", "w") as f:
            json.dump(dict(sorted(levels.items())), f, indent=1)
        os.replace(ZE.LEVELS + ".tmp", ZE.LEVELS)
        T.credits("shade_el", "Generated with ElevenLabs Sound Effects (text-to-sound v3) on the project owner's account; "
                  "processed in audio/shade_el.py (the Shade's body and mastering chain of audio/zombies.py)")


if __name__ == "__main__":
    main()
