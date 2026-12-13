#!/usr/bin/env python3
"""
THE LICH's sounds (audio/lich/lich_*.wav) from ElevenLabs takes, made inhuman (a grave-fire sorcerer: no
recognisable laugh or voice) in the PS2 style. This replaces audio/lich.py's builds (lich.py is kept: its era
ceiling, band windows, natural ends, level setting (shape), the syllable measure that drives the jaw and its --check
are imported from it and run unchanged; running lich.py itself would overwrite these files with the old synthesis).

Sources: audio/lich_src/*.mp3, takes generated with ElevenLabs Sound Effects (text-to-sound v3, eleven_text_to_sound_v3)
on the project owner's account (44.1 kHz stereo MP3), named <slot>_<take>.mp3; the prompts are in
audio/lich_src/prompts.json and the credits (audio/credits/lich_el.json). Only the takes used are kept.

    python3 -B audio/lich_el.py [groups...]   groups: laugh summon rise crackle whoosh hurt death bones enter unbind
    flock <gp_ps2.lock> python3 -B audio/ps2.py lich
    python3 -B audio/lich_el.py --gd          re-measure the mastered laughs' syllables -> scripts/lich_sfx.gd
    python3 -B audio/lich.py --check          the spec's checks on the mastered files

Writes UNMASTERED 48 kHz mono .ogg renders to audio/lich/ (ps2.py ships them as .wav). Every render goes through
lich.shape(): the era ceiling (band-limited at 9.9 kHz, fx.era), lich.fit_bands onto the spec's band windows, a natural
end (exact-length files: a run-out over their last part; the others fx.finish to -66 dB), and the level on the exact
mastered preview: the spec table's Mmax / integrated target (lich.TABLE), the target the old files were set to (the
new file's level vs the old file is reported).

THE INHUMAN THROAT (the voices: laugh, summon, death): zombies_el.pdouble (every other glottal cycle louder / softer:
period doubling, a subharmonic series under the formants) and zombies_el.subvoice (an octave-divider sub-voice, f0/2,
from the voice's own fundamental band), then lich-style skull resonance (zombies.skull: a 3 ms comb) and, on the
laugh, lich.chatter (teeth clicking 10-14 per s, peaks 12 dB under the voice's). The fire, earth and bone sounds keep the takes' own sound.

  lich_laugh_0..3   takes b / c / d / a (an evil skeletal cackle) from their first syllable (-30 dB onset), EXACTLY
                    1.050 / 1.350 / 1.650 / 1.950 s (LC.LAUGH_LEN; cut, then lich.runout_to over the last 0.1 s:
                    never padded), varispeed 0.94, rasp 0.45, sub-voice -8 dB, skull comb, chatter. The
                    syllable onsets are re-measured on the mastered files (lich.syllables) and written to
                    scripts/lich_sfx.gd LAUGH_SYLL / LAUGH_LEN (--gd; the jaw chatters on them).
  lich_summon_0..1  takes a / b (chanting voices over a ground rumble), EXACTLY 2.00 s from 0.25 s in; the take's
                    rumble high-passed at 90 Hz, its own slow envelope flattened (divided by the 150 ms RMS of its
                    250-4000 Hz band) and re-shaped: a build of +9 dB to 1.5 s, a +7 dB swell (95 ms wide) on each
                    PUMP_PEAKS accent 0.38 / 0.83 / 1.28 / 1.73 s, and the release hit on 1.73 s: the opening 0.35 s of
                    a lich_rise take (stone crack, thump, fire fwoomp: rise c / d), its peak on the accent, -2 dB;
                    rasp 0.3 on the chant. Then a run-out over the last 0.12 s.
  lich_rise_0..3    takes a / b / c / d (a skeleton bursting out of frozen earth) from their crack, varispeed 0.92,
                    a pitched-down sine thump under the crack (lich.thump 110 -> 42 Hz, -8 dB), the old lengths
                    exactly (the take's decay run out over the last 0.1 s).
  lich_crackle_0..3 takes a / b / c / d (soft eerie magic fire) from 0.3 s in, EXACTLY 1.60 s, high-passed at 110 Hz
                    (the takes' roar is mostly under 150 Hz), their crackles held within 11 dB of the RMS (the grains
                    overlap every ~1 s: no transient may mark the grid), a 60 ms swell in, a 0.3 s run-out; set on
                    the table's integrated level, then, where the old file's Mmax is over 1 dB away, met halfway.
  lich_whoosh_0..2  takes d / a / b (a cloak snap and a swept fire whoosh), from their onset (b from 0.06 s: its
                    sweep peaks at 0.175 s, the old file's at 0.155), the old lengths.
  lich_hurt_0..3    takes a / b / c / d (a hissing rasp with a bone rattle), from their onset, varispeed 0.8 (the hiss
                    moves down to the old files' 1.2-1.6 kHz centroid band), high shelf 3 kHz -4 dB, the old lengths.
  lich_death_0      take a (a long falling wail splitting, the fire sucked in and blown out, a garbled whisper),
                    varispeed 0.9, its envelope flattened (^0.7) and re-shaped: falling, sucked in to -12 dB at
                    0.74 s, back on the whoomp, crumbling to -24 dB at the end; rasp 0.4, sub-voice -8 dB, skull comb;
                    the whoomp at 0.8 s: lich_unbind take b's
                    puff, varispeed 0.7 (deeper), its peak on 0.80 s at -2 dB; 2.80 s, run out over its last 0.6 s.
  lich_bones_0..2   takes b / d / a (dry bones clattering on stone) from the first bone landing (at 0), a second
                    take's clatter bouncing on after it (c at 0.32 s -5 dB / c at 0.40 s -7 dB / d at 0.36 s -5 dB:
                    one take's clatter is only 0.4-0.6 s), cut at the old lengths with a 0.1 s tail-off.
  lich_enter_0      take a (a roaring swell of magic fire, a chant under it), EXACTLY 2.00 s, its envelope flattened
                    and re-shaped to build to the end (-12 dB at 0, 0 dB at 1.59 s, the old peak), then a run-out
                    over the last 0.12 s.
  lich_unbind_0..2  takes b / c / d (a magic flame snuffed: a puff, a fizzle, a sigh) from their puff, high-passed
                    at 120 Hz (their low rumble), the old lengths.
ENDS: ps2.py's 10-bit crush turns any decay below -60 dBFS into digital silence, which lich.py --check counts as
trailing dead air (trail > 20 ms): every file but the crackles ends where the mastered .wav's last non-zero sample is
(zombies_el.crush_end; the exact-length laugh, summon and enter run out over a short last 0.1-0.12 s and are cut by at
most 15 ms, inside the check's 0.02 s); the crackles keep the spec's exact 1.60 s and 0.3 s die-out and, like the old
crackles since the crush, show 80-140 ms of trail.
Rejected takes: laugh none (all four used), summon c / d (their chant sits under the rumble), whoosh c (its sweep
peaks 0.4 s in), bones c (its clatter starts at 0.67 s), enter b-d, death b-d, unbind a (a slow swell, peak at
0.285 s). Seeded (numpy default_rng per file).
"""
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np                            # noqa: E402

import ps2fx as fx                            # noqa: E402
import el_common as E                         # noqa: E402
import zombies_el as ZE                       # noqa: E402
import lich as L                              # noqa: E402

SR = fx.SR
OUT = os.environ.get("GP_EL_OUT") or os.path.join(fx.AUDIO, "lich")
REPORT = {}
T = LV = None


def Z():
    import zombies
    return zombies


def mono(tk, a=None, b=None, hp=40.0):
    y = T.mono(tk, a, b)
    return fx.highpass(y - np.mean(y), SR, hp, 2)


def onset(y, db=-30.0, pre_ms=1.0):
    return fx.fade_in(E.lead_trim(y, db, pre_ms), SR, 0.5)


def throat(y, pd=0.4, sub=-8.0, skull=True, lo=70.0, hi=400.0):
    y = ZE.pdouble(y, pd, lo, hi)
    if sub is not None:
        y = ZE.subvoice(y, sub, lo, hi)
    if skull:
        y = Z().skull(E.norm(y), 3.0, 0.4, 0.35)
    return E.norm(y)


def flatten(y, ms=150.0, k=0.8, band=(250.0, 4000.0)):
    """Divide out the take's own slow envelope (of its 250-4000 Hz band, where the chant and the fire's body are;
    a rumble under it would hide the decay) to the power k, so a designed envelope can be laid on."""
    e = fx.rms_env(fx.bandpass(y, SR, band[0], band[1], order=2, zero_phase=True), SR, ms)
    return E.norm(y / (e / np.max(e) + 0.02) ** k)


def fit(y, n):
    return fx.pad(np.asarray(y, float), n)[:n]


def cut_old(y, rel, tail=0.12):
    n = int(LV.target(rel, game(rel))["len_s"] * SR)
    y = fit(y, n)
    return Z().tailoff(y, tail, 40.0, 1.2)


def game(rel):
    return os.path.join(fx.AUDIO, rel + ".wav")


# ------------------------------------------------------------ the groups

LAUGH = ["lich_laugh_b", "lich_laugh_c", "lich_laugh_d", "lich_laugh_a"]


def laugh(i, rng):
    D = L.LAUGH_LEN[i]
    y = onset(mono(LAUGH[i]), -30.0, 2.0)
    y = fx.pitch(y, 0.94)
    y = throat(y, 0.45, -8.0)
    n = int(D * SR)
    y = fit(y, n)
    ch = L.chatter(n, rng, rate=(10, 14), start=0.02, end=D - 0.25, level=(-8, 0))
    y = E.norm(y) + E.norm(ch) * fx.undb(-12.0)            # (the clicks' peaks 12 dB under the voice's)
    return y, dict(exact=D, tail=0.1)


SUMMON = ["lich_summon_a", "lich_summon_b"]
SUMMON_HIT = ["lich_rise_c", "lich_rise_d"]


def summon(i, rng):
    n = int(2.0 * SR)
    y = mono(SUMMON[i], 0.25, 2.35, hp=35.0)
    y = fx.highpass(y, SR, 90, 2)
    y = ZE.pdouble(fit(flatten(y, k=1.0), n), 0.3, 70.0, 400.0)
    t = np.arange(n) / SR
    g = np.interp(t, [0.0, 1.5, 1.73, 2.0], [-12.0, -3.0, -3.0, -9.0])
    for pk in L.PUMP_PEAKS:
        g = g + 7.0 * np.exp(-0.5 * ((t - pk) / 0.04) ** 2)
    y = E.norm(y * fx.undb(g))
    hit = onset(mono(SUMMON_HIT[i], 0.0, 0.5), -24.0, 1.0)[:int(0.35 * SR)]
    hit = fx.fade_out(hit, SR, 120)
    ip = int(np.argmax(fx.rms_env(hit, SR, 5.0)))
    y = fx.mix([(y, 0.0, 0.0), (E.norm(hit), max(0.0, L.PUMP_PEAKS[3] - ip / SR), -2.0)], SR, dur=2.0)
    return y, dict(exact=2.0, tail=0.12)


RISE = ["lich_rise_a", "lich_rise_b", "lich_rise_c", "lich_rise_d"]


def rise(i, rng):
    rel = "lich/lich_rise_%d" % i
    y = fx.pitch(onset(mono(RISE[i]), -30.0, 1.0), 0.92)
    th = L.thump(0.45, 110.0, 42.0, 0.3)
    y = fx.mix([(E.norm(y), 0, 0), (E.norm(th), 0, -8.0)], SR, dur=len(y) / SR)
    D = LV.target(rel, game(rel))["len_s"]
    return y, dict(exact=D, tail=0.1)                    # (the old length: the take's decay runs out over 0.1 s)


CRACKLE = ["lich_crackle_a", "lich_crackle_b", "lich_crackle_c", "lich_crackle_d"]


def crackle(i, rng):
    n = int(1.6 * SR)
    y = fit(mono(CRACKLE[i], 0.3, 2.0, hp=110.0), n)
    y = fx.highpass(y, SR, 110, 4)
    for _ in range(2):
        y = fx.limit(E.norm(y), SR, fx.rms_db(E.norm(y)) + 11.0, release_ms=60.0, lookahead_ms=2.0)
    y = fx.fade_in(E.norm(y), SR, 60)
    return y, dict(exact=1.6, tail=0.3)


WHOOSH = [("lich_whoosh_d", 0.0), ("lich_whoosh_a", 0.0), ("lich_whoosh_b", 0.06)]


def whoosh(i, rng):
    tk, a = WHOOSH[i]
    y = mono(tk, a)
    y = onset(y, -34.0, 1.0) if a == 0.0 else fx.fade_in(y, SR, 4)
    return cut_old(y, "lich/lich_whoosh_%d" % i, 0.1), {}


HURT = ["lich_hurt_a", "lich_hurt_b", "lich_hurt_c", "lich_hurt_d"]


def hurt(i, rng):
    y = fx.pitch(onset(mono(HURT[i]), -30.0, 1.0), 0.8)
    y = fx.highshelf(y, SR, 3000, -4.0)
    return cut_old(y, "lich/lich_hurt_%d" % i, 0.12), {}


def death(i, rng):
    n = int(2.8 * SR)
    y = fx.pitch(onset(mono("lich_death_a"), -30.0, 1.0), 0.9)
    y = fit(throat(flatten(y, 120.0, 0.7), 0.4, -8.0), n)
    t = np.arange(n) / SR                                 # falling, sucked in before the whoomp, crumbling after
    y = y * fx.undb(np.interp(t, [0.0, 0.55, 0.74, 0.80, 1.1, 1.9, 2.8], [0.0, -2.0, -12.0, -3.0, -4.0, -11.0, -24.0]))
    puff = fx.pitch(onset(mono("lich_unbind_b", 0.0, 0.6, hp=30.0), -24.0, 1.0), 0.7)
    ip = int(np.argmax(fx.rms_env(puff, SR, 5.0)))
    y = fx.mix([(y, 0.0, 0.0), (E.norm(puff), 0.80 - ip / SR, -2.0)], SR, dur=2.8)
    return y, dict(exact=2.8, tail=0.6)


BONES = [("lich_bones_b", "lich_bones_c", 0.32, -5.0), ("lich_bones_d", "lich_bones_c", 0.40, -7.0),
         ("lich_bones_a", "lich_bones_d", 0.36, -5.0)]


def bones(i, rng):
    a, b, at, g = BONES[i]
    y = onset(mono(a, hp=60.0), -30.0, 0.5)
    y2 = onset(mono(b, hp=60.0), -30.0, 0.5)              # a second clatter bouncing on (the takes' are 0.4-0.6 s)
    rel = "lich/lich_bones_%d" % i
    D = LV.target(rel, game(rel))["len_s"]
    y = fx.mix([(E.norm(y), 0.0, 0.0), (E.norm(y2), at, g)], SR, dur=max(D, at + len(y2) / SR))
    return cut_old(y, rel, 0.1), {}


def enter(i, rng):
    n = int(2.0 * SR)
    y = fit(flatten(mono("lich_enter_a", 0.02, 2.1, hp=35.0)), n)
    t = np.arange(n) / SR
    y = E.norm(y * fx.undb(np.interp(t, [0.0, 0.3, 1.59, 1.72, 2.0], [-12.0, -9.0, 0.0, -1.5, -20.0])))
    return y, dict(exact=2.0, tail=0.12)


UNBIND = ["lich_unbind_b", "lich_unbind_c", "lich_unbind_d"]


def unbind(i, rng):
    y = onset(mono(UNBIND[i], hp=120.0), -30.0, 1.0)
    y = fx.highpass(y, SR, 120, 4)
    return cut_old(y, "lich/lich_unbind_%d" % i, 0.15), {}


GROUPS = {"laugh": laugh, "summon": summon, "rise": rise, "crackle": crackle, "whoosh": whoosh, "hurt": hurt,
          "death": death, "bones": bones, "enter": enter, "unbind": unbind}


def build(group, i):
    nm = "lich_%s_%d" % (group, i)
    rel = "lich/" + nm
    tgt = LV.target(rel, game(rel))
    y, kw = GROUPS[group](i, np.random.default_rng(L.SEEDS[group] + i))
    y, rep = L.shape(y, group, nm, **kw)
    if group == "crackle":
        # the table sets the grains on integrated loudness; the old files' Mmax can sit 1-1.6 dB away from the new
        # ones' at the same integrated level: meet them halfway when the Mmax miss is over 1 dB (both stay in 1 dB)
        p, psr = fx.preview(y, SR, rel)
        miss = E._metric(p, rel, psr)[0] - tgt["value"]
        if abs(miss) > 1.0:
            y = fx.gain(y, -0.5 * miss)
    if group in ("laugh", "summon", "enter"):       # (exact lengths: lich.py --check allows 0.02 s)
        y = ZE.crush_end(y, rel, max_cut_s=0.015)
    elif group != "crackle":                          # (the grains keep their 1.60 s and their 0.3 s die-out)
        y = ZE.crush_end(y, rel)
    T.done(rel)
    fx.write(os.path.join(OUT, nm + ".ogg"), y, SR)
    p, psr = fx.preview(y, SR, rel)
    new_v = E._metric(p, rel, psr)[0]
    REPORT[rel] = {"len_old": tgt["len_s"], "len": round(len(y) / SR, 3), "old": tgt["value"], "metric": tgt["metric"],
                   "new": round(new_v, 2), "miss_vs_old": round(new_v - tgt["value"], 2), "L": round(rep["L"], 2),
                   "L_table": L.TABLE[group]["L"], "peak": round(rep["peak"], 2)}
    print("%-20s %.3f s (old %.3f)  %s %.2f vs old %.2f (%+.2f)  table %.1f  peak %.2f  limited %.1f" % (
        rel, len(y) / SR, tgt["len_s"], tgt["metric"], new_v, tgt["value"], new_v - tgt["value"], L.TABLE[group]["L"],
        rep["peak"], rep["limit_db"]), flush=True)


def update_gd():
    """LAUGH_SYLL / LAUGH_LEN in scripts/lich_sfx.gd from the mastered laughs (lich.gd_lines), md5-guarded edits."""
    a, b, syl, ln = L.gd_lines()
    print(a)
    print(b)
    s = open(L.SFX_GD).read().split("\n")
    for want in (a, b):
        key = want.split(":=")[0]
        old = [x for x in s if x.startswith(key)]
        assert len(old) == 1, key
        if old[0] != want:
            E.md5_edit(L.SFX_GD, old[0] + "\n", want + "\n")
            print("updated", key.strip())


def main():
    import json
    global T, LV
    E.warnings_off()
    if "--gd" in sys.argv:
        update_gd()
        return
    T = E.Takes("lich")
    LV = E.Levels("lich")
    want = [a for a in sys.argv[1:] if a in GROUPS] or list(GROUPS)
    for g in want:
        for i in range(L.TABLE[g]["n"]):
            build(g, i)
    rp = os.environ.get("GP_EL_REPORT")
    if rp:
        old = json.load(open(rp)) if os.path.exists(rp) else {}
        old.update(REPORT)
        json.dump(old, open(rp, "w"), indent=1, default=lambda v: v.item() if hasattr(v, "item") else str(v))
    if not os.environ.get("GP_EL_OUT"):
        T.credits("lich_el", "Generated with ElevenLabs Sound Effects (text-to-sound v3) on the project owner's account; "
                  "processed in audio/lich_el.py (the era, band and level chain of audio/lich.py)")


if __name__ == "__main__":
    main()
