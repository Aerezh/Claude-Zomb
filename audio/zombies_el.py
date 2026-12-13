#!/usr/bin/env python3
"""
The zombies' voices (audio/zombie/z*.wav: moans, snarls, shrieks, roars, pain barks, deaths) from ElevenLabs takes,
made creepy and voiced for a TV in the PS2 style. This replaces audio/zombies.py's zombie groups (zombies.py is kept:
its voicing, edge, band fit, crest and mix-rule chain, master_shape, are imported from it and run unchanged here;
running zombies.py itself would overwrite these files with the old library build). The Shade's three groups (sblink,
swhisper, shiss) are audio/shade_el.py's.

Sources: audio/zombies_src/*.mp3, takes generated with ElevenLabs Sound Effects (text-to-sound v3,
eleven_text_to_sound_v3) on the project owner's account (44.1 kHz stereo MP3), named <slot>_<take>.mp3; the prompts
are in audio/zombies_src/prompts.json and the credits (audio/credits/zombies_el.json). Only the takes used are kept
(the folder has a .gdignore). Nothing here calls ElevenLabs.

    python3 -B audio/zombies_el.py [groups...]     groups: zmoan zsnarl zshriek zroar zpain zdeath (default: all)
    flock <gp_ps2.lock> python3 -B audio/ps2.py zombie

Writes UNMASTERED 48 kHz mono .ogg renders to audio/zombie/ (ps2.py masters them at store 22050 into the .wav files
the game loads), audio/credits/zombies_el.json and the zombie rows of audio/zombie_levels.json.

WHERE THEY PLAY (scripts/enemy.gd _vocal, unchanged): walkers pitch 1.0, runners 1.08, brutes 0.85; Sfx.pick never
repeats a variant twice in a row; the 3D distance low-pass dulls far voices, so the identity lives at 300 Hz-4 kHz.

THE CHAIN (zvoice(), every file; the old design's rules, on a performance instead of library growls):
  1. the take's mid at 48 kHz, DC out, high-passed at 50 Hz; the take's room tone gated (fx.gate, -32 dB re peak,
     floor -28 dB: the game's Spu/Cave bus adds the room; nothing baked);
  2. a sampler-style varispeed DOWN (fx.pitch: pitch and formants drop together, so the throat sounds bigger and
     less human; ratio per slot below);
  3. inhuman: a period-doubling rasp (pdouble(): the voice multiplied by 1 + k x a flip-flop that changes sign on
     every rising zero crossing of its own 70-350 Hz band, i.e. every other glottal cycle louder / softer: a whole
     subharmonic series under the voice's formants, what a torn throat does) and, on the deep ones, a sub-voice an
     octave down (subvoice(): that band multiplied by the flip-flop: f0/2, low-passed at 500 Hz);
  4. zombies.voice() (chest 170 Hz, presence 2.4 kHz, low-pass, tanh drive) and zombies.edge() (the 1.4-6 kHz bite
     made from the voice's own overdriven harmonics, never noise) mixed in under it;
  5. the cut: from where the take is loud (front-loaded groups from their hit), the old file's length, a dB-linear
     tail-off (a voice running out of breath, never a cosine cliff);
  6. zombies.master_shape (unchanged): the band windows (at most 6 dB tilt), crest, trimming and the mix rule on the
     exact mastered preview, match_ref against zombie/<name> (the same reference the old files met, so the mix stays
     balanced). The level each new file lands at vs the old file is reported (miss_vs_old);
  7. crush_end(): the render ends where its mastered copy's last non-zero sample is (ps2.py's 10-bit crush turns a
     decay's last few ms below -60 dBFS into digital silence: trailing dead air otherwise).

SLOTS (take: zombies_src/<slot>_<take>.mp3; a..b: the part of the take used, seconds; vs: varispeed)
  zmoan_0..2   zmoan_a takes b / d / c (0.10-2.10, 0.55-2.02, 0.30-2.25 s), vs 0.92 / 0.90 / 0.94; a slow swell in,
               a 0.4 s tail-off; rasp k 0.35, sub-voice -14 dB. (zmoan_a_a: the least voiced of the four, a held
               hum.)
  zmoan_3..5   zmoan_b takes a / b / c (the breath, then the creaky moan), vs 0.93 / 0.90 / 0.95, rasp 0.3; zmoan_5
               broken into a stuttering "uh-uh-uh-uhh" (stutter(): -20 dB dips at 0.42/0.78/1.08/1.30 s).
               (zmoan_b_d: the brightest, its moan breaks into a whine.)
  zsnarl_0..3  zsnarl takes a / c / b / d from their loudest moment (b and d build up: cut from their first moment
               within 9 dB of the top, so every snarl is front-loaded), vs 0.9, tilted -22 dB to the end
               (zombies.tilt: the old snarls fall 13-17 dB; the crest fit takes some back), rasp 0.4.
  zshriek_0..2 zshriek takes a / c / d from their onset, vs 0.97 (they play at 1.08 on runners), rasp 0.25.
               (b: the plainest of the four.)
  zroar_0..1   zroar takes c / d (they open at once; a and b swell in over 0.3-0.5 s), vs 0.9, held up by
               zombies.hold(), a 0.5 s natural release; rasp 0.35, sub-voice -10 dB.
  zpain_0..3   zpain takes a / b / c / d: the bark and its exhale (the clicks after it cut), vs 0.85 (b 0.78: its bark
               is the shortest), front-loaded,
               rasp 0.3.
  zdeath_0..2  zdeath takes a / c / d, a varispeed GLIDE 0.95 -> 0.72 (the pitch falls by a fourth) and the second
               half (the rattle) cross-faded into a 2.5 kHz low-pass after the drive, rasp 0.4, sub-voice -12 dB,
               tilted -12 dB (front-loaded, as the old deaths).
               (b: it starts late, 0.14 s of breath.)
Rejected takes are listed with each slot. Variants differ: every output is a different take (xcorr checked).

Seeded/deterministic (no random numbers are used).
"""
import json
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np                            # noqa: E402

import ps2fx as fx                            # noqa: E402
import el_common as E                         # noqa: E402

SR = fx.SR
OUT = os.environ.get("GP_EL_OUT") or os.path.join(fx.AUDIO, "zombie")
LEVELS = os.path.join(fx.AUDIO, "zombie_levels.json")
REPORT = {}


def Z():
    import zombies
    return zombies


# ------------------------------------------------------------ the inhuman throat

def flipflop(x, lo=70.0, hi=350.0):
    """+-1, changing sign on every rising zero crossing of x's lo-hi band (an analog octave divider): a square at
    half the voice's fundamental, locked to its glottal cycles. Edges softened over 0.3 ms."""
    b = fx.bandpass(x, SR, lo, hi, order=2, zero_phase=True)
    s = b > 0
    rise = np.where(~s[:-1] & s[1:])[0] + 1
    ff = np.ones(len(x))
    st = 1.0
    prev = 0
    for r in rise:
        ff[prev:r] = st
        st = -st
        prev = r
    ff[prev:] = st
    k = max(1, int(0.0003 * SR))
    return np.convolve(ff, np.ones(k) / k, "same")


def pdouble(x, k=0.3, lo=70.0, hi=350.0):
    """Period doubling: every other glottal cycle louder by (1 + k), the next softer by (1 - k)."""
    return x * (1.0 + k * flipflop(x, lo, hi))


def subvoice(x, db=-12.0, lo=70.0, hi=350.0, lp=500.0):
    """A sub-voice an octave down: the voice's own fundamental band times the flip-flop (f0/2 and its odd
    multiples), low-passed, db re the voice's RMS."""
    b = fx.bandpass(x, SR, lo, hi, order=2)
    s = fx.lowpass(b * flipflop(x, lo, hi), SR, lp, order=4)
    s = fx.highpass(s, SR, 35, 2)
    return x + s * (E.rms(x) * fx.undb(db) / (E.rms(s) + 1e-12))


def gate_room(y, thr=-32.0, floor=-28.0):
    return fx.gate(y, SR, threshold_db=thr, hold_ms=60, release_ms=120, floor_db=floor)


def zvoice(y, vs=1.0, pd=0.3, sub=None, chest=(170, 2.0), presence=(2400, 2.0), lp=7500, drive=5.0, edge_db=-12.0,
           gate=True):
    """Steps 1-4 of THE CHAIN on a mono 48 kHz cut."""
    z = Z()
    y = fx.highpass(y - np.mean(y), SR, 50, 2)
    if gate:
        y = gate_room(y)
    if np.ndim(vs) == 0:
        if vs != 1.0:
            y = fx.pitch(y, vs)
    else:
        y = fx.varispeed(y, vs)
    if pd:
        y = pdouble(y, pd)
    if sub is not None:
        y = subvoice(y, sub)
    y = z.voice(y, hp=70, chest=chest, presence=presence, lp=lp, drive=drive)
    if edge_db is not None:
        e = z.edge(y)
        y = E.norm(y) + e * fx.undb(edge_db) * (E.rms(E.norm(y)) / (E.rms(e) + 1e-12))
    return E.norm(y)


def loud_start(y, db=-6.0, pre=0.012):
    """From just before the first moment within db of the take's 20 ms RMS peak."""
    e = fx.rms_env(y, SR, 20.0)
    i = int(np.argmax(e >= np.max(e) * fx.undb(db)))
    return fx.fade_in(y[max(0, i - int(pre * SR)):], SR, 4)


def onset_start(y, db=-30.0, pre=0.004):
    return fx.fade_in(E.lead_trim(y, db, pre * 1000), SR, 3)


def cut(y, dur, tail, depth=40.0, curve=1.1):
    y = fx.pad(np.asarray(y, float), int(dur * SR))[:int(dur * SR)]
    return Z().tailoff(y, tail, depth, curve)


# ------------------------------------------------------------ the groups

T = None
LV = None


def take(name, a=None, b=None):
    return T.mono(name, a, b)


OLD_LEN = {}


def old_len(rel):
    return LV.target(rel, game_path(rel))["len_s"]


def game_path(rel):
    for ext in (".wav", ".ogg"):
        p = os.path.join(fx.AUDIO, rel + ext)
        if os.path.exists(p) and not (ext == ".ogg" and os.path.exists(os.path.join(fx.AUDIO, rel + ".wav"))):
            return p
    raise FileNotFoundError(rel)


MOAN = [("zmoan_a_b", 0.10, 2.10, 0.92), ("zmoan_a_d", 0.55, 2.02, 0.90), ("zmoan_a_c", 0.30, 2.25, 0.94),
        ("zmoan_b_a", 0.00, 2.25, 0.93), ("zmoan_b_b", 0.05, 2.00, 0.90), ("zmoan_b_c", 0.00, 2.15, 0.95)]


def zmoan(i, L):
    tk, a, b, vs = MOAN[i]
    y = zvoice(take(tk, a, b), vs=vs, pd=0.35 if i < 3 else 0.3, sub=-14.0 if i < 3 else None, drive=6.0)
    y = onset_start(y, -36.0, 0.01)
    y = Z().swell(y, 0.08 if i >= 3 else 0.15)
    if i == 5:
        y = stutter(y, STUTTER)
    return cut(y, L, 0.4, 36.0, 1.3)


STUTTER = [0.42, 0.78, 1.08, 1.30]      # zmoan_5's syllable breaks (s): a stuttering "uh-uh-uh-uhh"


def stutter(y, at, depth=-20.0, w=0.07):
    """Break a held moan into syllables: a smooth gain dip of depth dB, w s wide, at each time in `at`."""
    t = np.arange(len(y)) / SR
    g = np.zeros(len(y))
    for a in at:
        g = np.minimum(g, depth * np.exp(-0.5 * ((t - a) / (w / 2.4)) ** 2))
    return y * fx.undb(g)


SNARL = ["zsnarl_a", "zsnarl_c", "zsnarl_b", "zsnarl_d"]


def zsnarl(i, L):
    y = zvoice(take(SNARL[i]), vs=0.9, pd=0.4, drive=7.0, edge_db=-10.0)
    y = loud_start(y, -9.0 if i >= 2 else -5.0)          # (b and d build up: from their first loud moment)
    y = Z().tilt(fx.pad(y, int(L * SR))[:int(L * SR)], -22.0, 0.08)
    return cut(y, L, 0.25, 30.0)


SHRIEK = ["zshriek_a", "zshriek_c", "zshriek_d"]


def zshriek(i, L):
    y = zvoice(take(SHRIEK[i]), vs=0.97, pd=0.25, chest=(220, 2.0), presence=(2800, 2.0), lp=8500, drive=6.0,
               edge_db=-14.0)
    y = onset_start(y, -24.0)
    return cut(y, L, 0.3, 40.0)


ROAR = ["zroar_c", "zroar_d"]


def zroar(i, L):
    z = Z()
    y = zvoice(take(ROAR[i]), vs=0.9, pd=0.35, sub=-10.0, drive=7.0, edge_db=-11.0)
    y = onset_start(y, -26.0)
    y = z.hold(fx.pad(y, int(L * SR))[:int(L * SR)], -14.0, 3.0, 300.0)
    return cut(y, L, 0.5, 45.0, 1.2)


PAIN = [("zpain_a", 0.0, 0.62), ("zpain_b", 0.0, 0.55), ("zpain_c", 0.0, 0.62), ("zpain_d", 0.0, 0.70)]


def zpain(i, L):
    tk, a, b = PAIN[i]
    y = zvoice(take(tk, a, b), vs=0.78 if i == 1 else 0.85, pd=0.3, drive=5.0, edge_db=-12.0)
    y = Z().from_hit(y, -14.0)
    return cut(y, L, 0.22, 40.0)


DEATH = ["zdeath_a", "zdeath_c", "zdeath_d"]


def zdeath(i, L):
    raw = take(DEATH[i])
    raw = onset_start(raw, -30.0)
    n = len(raw)
    glide = np.geomspace(0.95, 0.72, 200)                 # the pitch falls a fourth over the take
    y = zvoice(raw, vs=glide, pd=0.4, sub=-12.0, drive=6.0, edge_db=-12.0)
    y = fx.pad(y, int(L * SR))[:int(L * SR)]
    lp = fx.lowpass(y, SR, 2500, order=4)
    t = np.arange(len(y)) / len(y)
    w = np.clip((t - 0.45) / 0.2, 0, 1)                   # the rattle: low-passed after the drive
    y = y * (1 - w) + lp * w
    y = Z().tilt(y, -12.0, 0.15)                          # front-loaded: the groan falls into the rattle
    return cut(y, L, 0.35, 42.0, 1.2)


def mastered_wav(y, rel):
    """y as the game will load it: written as the generators write it (Ogg q6), ps2.master to a 16-bit .wav."""
    import shutil
    import tempfile
    import soundfile as sf
    d = tempfile.mkdtemp(dir=fx._tmpdir())
    try:
        a, b = os.path.join(d, "render.ogg"), os.path.join(d, "mastered.wav")
        fx.write(a, y, SR, check=False)
        fx.ps2.master(a, rel=rel + ".ogg", out=b)
        x, r = sf.read(b, always_2d=True)
        return x, r
    finally:
        shutil.rmtree(d, ignore_errors=True)


def crush_end(y, rel, max_ms=15.0, max_cut_s=None):
    """ps2.py's 10-bit crush turns the last few ms of a natural decay (below -60 dBFS) into digital silence, which
    the checks count as trailing dead air (> 20 ms): end the render where the mastered .wav's last non-zero sample
    is (+3 ms, a 3 ms fade); max_cut_s caps the cut (exact-length files). Only the inaudible tail moves."""
    p, psr = mastered_wav(y, rel)
    m = np.abs(p).max(1)
    nz = np.where(m > 0)[0]
    if not len(nz) or (len(m) - 1 - nz[-1]) / psr * 1000 <= max_ms:
        return y
    k = min(len(y), int((nz[-1] / psr + 0.003) * SR))
    if max_cut_s is not None:
        k = max(k, len(y) - int(max_cut_s * SR))
    return fx.fade_out(y[:k], SR, 3)


GROUPS = {"zmoan": (6, zmoan), "zsnarl": (4, zsnarl), "zshriek": (3, zshriek), "zroar": (2, zroar),
          "zpain": (4, zpain), "zdeath": (3, zdeath)}


def build(group, i):
    rel = "zombie/%s_%d" % (group, i)
    tgt = LV.target(rel, game_path(rel))
    y = GROUPS[group][1](i, tgt["len_s"])
    y, rep = Z().master_shape(y, rel, group)
    y = crush_end(y, rel)
    T.done(rel)
    fx.write(os.path.join(OUT, "%s_%d.ogg" % (group, i)), y, SR)
    p, psr = fx.preview(y, SR, rel)
    new_v = E._metric(p, rel, psr)[0]
    REPORT[rel] = {"len_old": tgt["len_s"], "len": round(len(y) / SR, 3), "old": tgt["value"], "metric": tgt["metric"],
                   "new": round(new_v, 2), "miss_vs_old": round(new_v - tgt["value"], 2), "peak": round(rep["peak"], 2),
                   "L": rep["L"], "L_ref": rep["L_ref"], "level_ok": rep.get("level_ok"), "peak_ok": rep.get("peak_ok")}
    print("%-18s %.2f s (old %.2f)  %s %.2f vs old %.2f (%+.2f)  peak %.2f %s" % (
        rel, len(y) / SR, tgt["len_s"], tgt["metric"], new_v, tgt["value"], new_v - tgt["value"], rep["peak"],
        "" if rep.get("level_ok", True) and rep.get("peak_ok", True) else " <-- LEVEL/PEAK"), flush=True)
    return rep


def main():
    global T, LV
    E.warnings_off()
    T = E.Takes("zombies")
    LV = E.Levels("zombies")
    want = [a for a in sys.argv[1:] if a in GROUPS] or list(GROUPS)
    levels = json.load(open(LEVELS)) if os.path.exists(LEVELS) else {}
    for g in want:
        for i in range(GROUPS[g][0]):
            rep = build(g, i)
            levels["%s_%d" % (g, i)] = {"Mmax": round(rep["L"], 2), "L_ref": round(rep["L_ref"], 2),
                                        "metric": "Mmax (brief section 3, E2)", "peak": round(rep["peak"], 2)}
    rp = os.environ.get("GP_EL_REPORT")
    if rp:
        old = json.load(open(rp)) if os.path.exists(rp) else {}
        old.update(REPORT)
        json.dump(old, open(rp, "w"), indent=1, default=lambda v: v.item() if hasattr(v, "item") else str(v))
    if not os.environ.get("GP_EL_OUT"):
        with open(LEVELS + ".tmp", "w") as f:
            json.dump(dict(sorted(levels.items())), f, indent=1)
        os.replace(LEVELS + ".tmp", LEVELS)
        T.credits("zombies_el", "Generated with ElevenLabs Sound Effects (text-to-sound v3) on the project owner's "
                  "account; processed in audio/zombies_el.py (the voicing and mix chain of audio/zombies.py)")


if __name__ == "__main__":
    main()
