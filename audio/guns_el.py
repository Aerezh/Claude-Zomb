#!/usr/bin/env python3
"""
Every gunshot in the game, the explosion, the dry-fire click and the spent case's tink, from ElevenLabs takes, through
the same "war tapes" chain the user signed off on (audio/guns.py). This replaces audio/guns.py's recorded-shot layers
(guns.py is kept: its weight layers, voicing, envelopes, AGC, slaps and level fitting are imported from it; running
guns.py itself would overwrite these files with the old library build).

Sources: audio/guns_src/*.mp3, takes generated with ElevenLabs Sound Effects (text-to-sound v3, eleven_text_to_sound_v3)
on the project owner's account (44.1 kHz stereo MP3), named <slot>_<take>.mp3; the prompts are in
audio/guns_src/prompts.json and the credits (audio/credits/guns_el.json). Only the takes used are kept (.gdignore).

    python3 -B audio/guns_el.py [names...]     names: pistol rifle m16 ak mg sentry shotgun revolver finest elephant
                                               rpg gl explosion empty shell (default: all)
    flock /tmp/claude-0/.../gp_ps2.lock python3 -B audio/ps2.py guns sfx/explosion.ogg sfx/empty.ogg sfx/shell.ogg

Writes UNMASTERED 48 kHz mono Ogg q10 renders (guns/<gun>_<k>.ogg, sfx/<name>.ogg); ps2.py masters them into the
game's .wav files (24 kHz store for guns/*, 22.05 kHz for sfx/*).

HOW A SHOT IS BUILT (per take k = 0..2 of a gun: a DIFFERENT ElevenLabs take each, so the takes really differ)
  1. the take: mid of the MP3, 48 kHz, cut from the onset of its loudest shot (ps2fx.onsets' main onset: some takes
     hold a short burst, the loudest shot is used) with the MP3 pre-echo before it silenced (1 ms ahead of the
     first frame within 20 dB of the peak), a 0.5 ms ramp, so the shot starts at sample 0; on the automatics a later
     shot of the take's burst (an onset >= 45 ms in, within 20 dB of the peak) is ducked 26 dB over 6 ms and falls on
     under the tail; padded/cut to the recipe's length (guns.py GUNS[gun]["dur"]). PITCH: a sampler-style rate change
     on the elephant (x0.92), finest (x0.95) and gl (x0.94).
  2. the recorded layer's short natural decay, as guns.py's rec rows gave each library shot (guns.tame with the gun's
     row: hold, t60, floor; and the row's eq); the automatics (rifle, m16, sentry, mg, ak_1, ak_2) get a dark short tail
     of their own first 60 ms (spu_reverb, rt60 0.55 s, -16 dB, 45 ms predelay: the old shots' recorded tails, which
     made them 0.4-0.6 s long); peak normalised to 1, as guns.py's layer mix.
  3. guns.py's war-tapes chain, unchanged (master_shape with the gun's recipe: eq, asymmetric saturation, voice_to
     the gun's band shares, then the weight layers mixed in AFTER the voicing (heavy_parts: the distorted falling-sine
     sub thump, the recoil knock, the overloaded low bloom on the big ones, scaled by WEIGHT / HTRIM), overload()
     (the band under 220 Hz hard clipped, the shot flat-topped), the era's ceiling, limit_to_crest, sculpt() to the
     gun's designed envelope (the take's own room and echo cut down to a short natural decay; the automatics' tail
     under -20 dB before the next round), punch, flicker, the AGC pump, the slap and on the big single-shot guns the
     dull second slapback, deecho, finish, then preclip (the preamp's flat-top) and on the automatics hold_cliff).
  4. the heaviness: with_sub() trims the weight layers (re HTRIM) until the mastered shot's own sub (25-80 Hz RMS,
     its first 300 ms, the figure guns.py tuned HTRIM on) is within 0.8 dB of the shot it replaces (the takes carry low
     end of their own; where the take alone is over, a 90 Hz low shelf takes it down). The figures are in
     audio/guns_src/levels.json ("<rel> sub").
  4b. the crack (CRACK: the .357, shotgun, BFR, elephant gun and grenade launcher; the verification found the takes'
     attacks 6-8 dB darker than the old shots at the shot, the elephant no longer the darkest): crack_layer(), the
     take's own first 60 ms band-passed 1.8-9 kHz on a 45 ms decay and tanh-saturated, goes in with the weight layers
     (after the voicing); with_sub() steers its gain and the weight trim in turn until the mastered shot's 2-8 kHz
     share of its first 250 ms (crack_db) is within 1 dB of the old file's ("<rel> crack" in levels.json) and its sub
     within 0.8 dB; where the weight layers are at their most and the sub still short, a 90 Hz shelf lifts the take's
     own low end (<= +6 dB). Where a shot comes out short of the old level, its peaks are squashed (8 dB, the M16 12).
  5. the level: guns.py's match() on the real mastered copy, its target the level of the file this one replaces
     (the old shot's miss over the snapshot, i.e. its LOUD; measured once into audio/guns_src/levels.json). Where a
     shot came out short (> 0.6 dB) the take's peaks are squashed before the chain (a limiter, up to 8 dB) and, on the
     automatics, the body brickwall-limited and the tail held under the cliff again, as long as the mastered t20 stays
     under the fire interval; finally a gain-only match where the peak has headroom.
  The rpg uses guns.py's rpg recipe (its motor roar receding ~1 s comes from the take, not tamed), the explosion its
  explosion recipe (take tamed 0.3 s / 1.4 s, heavy layers at the rpg's weight 0.9, dur 2.25 s), empty and shell
  guns.py's finish_sfx chain (voice, era, crest), level-matched.

TAKES USED (gun: takes for _0, _1, _2; the 4th take rejected and why)
  pistol   d a c    (b: a long reverberant ring, t20 265 ms)
  rifle    b c d    (a: four onsets, a rattle of separate hits)
  m16      a b d    (c: a burst of four)
  ak       c a b    (d: 1.4-3.4 dB short of the old level under the t20 rule in every slot; _0 without the dark tail)
  mg       b d a    (c: three onsets in its first 220 ms; all three with the dark tail, chosen by the same search)
  sentry   a b c    (d: a long burst, its first shot buried)       first shot of each take's burst
  shotgun  a d b    (c: a rolling echo with three later onsets)
  revolver d a c    (b: a double report, 0.17 s apart)
  finest   c b a    (d: five onsets, an echoing rattle)
  elephant c a b    (d: its loudest shot 0.44 s in, a second shot)
  rpg      a b d    (c: a second blast at 0.37 s)
  gl       a c b    (d: a sustained hum after the thoomp)
  explosion  b      (debris and a second crunch at 0.18 s; a/c/d decay plain)
  empty      b      (one clean hammer click at the head; old file 40 ms)
  shell      c      (one tink and its first bounce, pitched down; old 0.15 s)
"""
import json
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np                            # noqa: E402

import ps2fx as fx                            # noqa: E402
import guns as G                              # noqa: E402
import el_common as E                         # noqa: E402

SR = fx.SR
T = E.Takes("guns")
LV = E.Levels("guns")
REPORT = {}

TAKES = {"pistol": "dac", "rifle": "bcd", "m16": "abd", "ak": "cab", "mg": "bda", "sentry": "abc", "shotgun": "adb",
         "revolver": "dac", "finest": "cba", "elephant": "cab", "rpg": "abd", "gl": "acb"}
PITCH = {"elephant": 0.92, "finest": 0.95, "gl": 0.94}      # (sampler-style: the biggest a little lower and longer)
AUTO = set(G.INTERVAL_MS)
AUTO_TAIL = (0.55, -16.0)    # (rt60 s, wet dB re the shot's first 60 ms: the old shots' recorded tails, 0.4-0.58 s)
TAIL = {("ak", 0): False}    # (gun, k) -> the dark tail off: ak_0's take c reaches the old level only without it (a search
NO_TAIL = set()              #  over the 4 takes x tail on/off per slot picked the AK's and MG's takes and tails)
# THE CRACK (the heavy single shots' 2-8 kHz identity: "the .357's ringing magnum crack", "the shotgun a wide, dense
# blast", "the elephant gun the biggest and darkest"): the takes' attacks are darker than the old recorded layers', so
# a presence layer goes in AFTER the voicing with the weight layers: the take's own first ~60 ms, band-passed
# 1.8-9 kHz (its crack), on a 45 ms decay, saturated (tanh), its gain steered (with the weight trim, step 4) until the mastered shot's 2-8 kHz share of its first
# 250 ms (crack_db) sits within 1 dB of the old file's ("<rel> crack" in levels.json, measured once from the old
# files); the elephant thereby stays the darkest of the four.
CRACK = {"revolver", "shotgun", "finest", "elephant", "gl"}
TAME_X = 1.0                 # (the takes' decay: guns.py's per-row hold / t60, as the recorded shots had)                                    # rifle m16 ak mg sentry


def game_path(rel):
    for ext in (".wav", ".ogg"):
        p = os.path.join(fx.AUDIO, rel + ext)
        if os.path.exists(p):
            return p
    raise FileNotFoundError(rel)


def shot(take, dur, auto=False, pitch=1.0, start_main=True):
    """The take's (loudest) shot from its onset, the MP3 pre-echo cut, dur seconds."""
    y = T.mono(take)
    y = y - np.mean(y)
    if start_main:
        t0 = E.main_onset(y)
        y = y[max(0, int((t0 - 0.004) * SR)):]
    pk = np.max(np.abs(y))
    h = SR // 1000
    k = len(y) // h
    fr = np.abs(y[:k * h]).reshape(k, h).max(1)
    a = int(np.argmax(fr > pk * fx.undb(-20))) * h            # the attack's first frame within 20 dB of the peak
    y = y[max(0, a - int(0.001 * SR)):]
    y = fx.fade_in(y, SR, 0.5)
    if pitch != 1.0:
        y = fx.pitch(y, pitch)
    if auto:            # a later shot of the take's burst: ducked 26 dB over 6 ms, falling on (t60 0.4 s) under the tail
        later = [t for t in E.onsets(y, within_db=20.0) if t >= 0.045]
        if later:
            i = int(later[0] * SR)
            f = int(0.006 * SR)
            g = np.ones(len(y))
            g[i - f:i] = fx.undb(np.linspace(0, -26, f))
            g[i:] = fx.undb(-26 - 60 * np.arange(len(y) - i) / SR / 0.4)
            y = np.asarray(y) * g
    return fx.pad(y, int(dur * SR))[:int(dur * SR)]


def gun_take(gun, k):
    rel = "guns/%s_%d" % (gun, k)
    p = dict(G.GUNS[gun]) if gun != "rpg" else None
    tk = "gun_%s_%s" % (gun, TAKES[gun][k])
    tgt = LV.target(rel, game_path(rel))
    cur_loud = tgt["value"] - _ref_figure(rel)             # the old file's miss over the snapshot (its LOUD)
    if gun == "rpg":
        dur = 1.3
        p = dict(eq=[("hp", 40, 2), ("peak", 900, 2, 0.8)], drive=8, crest=5.0, slap=((44, 72), (-21, -25)),
                 voice=G.VOICE["rpg"], env=G.ENV["rpg"], env_strength=0.5, env_boost=0.3, env_after=0.35,
                 env_after_boost=0.3, flicker=(3.5, 1.5, 6.0, 0.42), seed=9100 + k, weight=G.WEIGHT["rpg"],
                 agc=G.AGC["rpg"] + (40.0, 12.0), bslap=G.BSLAP["rpg"], dur=dur)
        seed = 9500 + k
    else:
        dur = p["dur"]
        p["seed"] = 1000 * (list(G.GUNS).index(gun) + 1) + k
        seed = 5000 + 1000 * list(G.GUNS).index(gun) + k
    p["loud"] = cur_loud
    y0 = shot(tk, dur, auto=gun in AUTO, pitch=PITCH.get(gun, 1.0))
    if gun != "rpg":                       # the recorded layer's short natural decay (guns.py rec rows: hold, t60, floor)
        row = G.GUNS[gun]["rec"][k][0]
        hold, t60, eqs = row[3], row[4], row[5]
        fl = row[6] if len(row) > 6 else (None, None)
        y0 = fx.eq(G.tame(y0, hold * TAME_X, t60 * TAME_X, *fl), SR, eqs)
    if gun in AUTO and TAIL.get((gun, k), gun not in NO_TAIL):   # the automatics: a dark short tail of the shot
        wet = fx.spu_reverb(y0[:int(0.06 * SR)], SR, rt60=AUTO_TAIL[0], predelay_ms=45, wet_db=AUTO_TAIL[1],
                            damp_hz=2200, lp_hz=2800, hp_hz=150, dry=False, tail=True)
        y0 = y0 + fx.pad(wet, len(y0))[:len(y0)]
    y0 = E.norm(y0)                        # (peak 1, as guns.py's layer mix: the weight layers are set re it)
    jit = 1.0 + 0.025 * (k - 1)
    hv0 = fx.pad(fx.mix(G.heavy_parts(gun, G.WEIGHT[gun], np.random.default_rng(seed), dur, jit), SR, dur=dur),
                 len(y0))[:len(y0)] * 10 ** (G.HTRIM[gun] / 20)
    cl = crack_layer(y0) if gun in CRACK else None
    y, rep, trim, sub = with_sub(y0, p, rel, hv0, old_sub(rel), cl=cl, crack_t=old_crack(rel) if cl is not None else None)
    STATS[rel] = {"take": tk, "weight_trim_db": round(trim, 1), "sub_db": round(sub, 1), "sub_old_db": round(old_sub(rel), 1)}
    if cl is not None:
        STATS[rel].update(crack_db=CRK.get(rel, (None, None))[1], crack_gain_db=CRK.get(rel, (None, None))[0],
                          crack_old_db=old_crack(rel))
    T.done(rel)
    return rel, y, rep, tgt


STATS = {}


def sub_db(x32, sr=32000):
    """The shot's own sub: RMS of 25-80 Hz over its first 300 ms (dBFS), as guns.py tuned HTRIM on."""
    m = fx._2d(x32).mean(1)[:int(0.3 * sr)]
    return 20 * np.log10(E.rms(fx.bandpass(m, sr, 25, 80)))


def old_sub(rel):
    key = rel + " sub"
    if key not in LV.d:
        import soundfile as sf
        x, r = sf.read(game_path(rel), always_2d=True, dtype="float64")
        LV.d[key] = {"value": round(sub_db(x, r), 2), "metric": "sub 25-80 Hz, first 300 ms, dBFS"}
        LV.save()
    return LV.d[key]["value"]


CRK = {}
SQUASH_MAX = {"m16": 12.0}   # (the take's peaks squashed at most this much (dB; default 8) before the chain where a
                             #  shot comes out short: the M16's take b needs 11 dB to sit at its light old sub and level)


def crack_db(x32, sr=32000):
    """The shot's crack: the 2-8 kHz share (dB re all) of its first 250 ms from its attack (first sample > 3 % of the
    peak), Welch 2048 (as the verification's gun-identity measure)."""
    from scipy import signal
    m = fx._2d(x32).mean(1)
    i = int(np.argmax(np.abs(m) > np.abs(m).max() * 0.03))
    f, P = signal.welch(m[i:i + int(0.25 * sr)], sr, nperseg=2048)
    return float(10 * np.log10(P[(f > 2000) & (f < 8000)].sum() / P.sum()))


def old_crack(rel):
    return LV.d[rel + " crack"]["value"]


def crack_layer(y0):
    """The take's own crack: its first ~60 ms band-passed 1.8-9 kHz on a 45 ms decay, tanh-saturated, peak 1."""
    n = len(y0)
    c = fx.lowpass(fx.highpass(y0, SR, 1800, 4), SR, 9000, 2)
    t = np.arange(n) / SR
    return E.norm(np.tanh(3.0 * E.norm(c * np.exp(-t / 0.045) * (t < 0.12))))   # (saturated: a dense crack, not a
                                                                                # spike the crest limiting would take)


def with_sub(y0, p, rel, hv0, target, tol=0.8, iters=8, cl=None, crack_t=None, c_tol=1.0):
    """master_shape, the weight layers' level (re guns.py's HTRIM) trimmed until the mastered shot's own sub sits at
    the old file's (the calibre's heaviness the user signed off on: the takes carry their own low end, unlike the
    recorded layers HTRIM was tuned on; about 0.3-0.5 dB of sub per dB of trim). Where the take's own low end alone is
    over the target (the weight layers already 30 dB down), a low shelf (90 Hz) takes the take's own sub down; where
    the weight layers are at their most (+12 dB: overload() clips them) and the sub still short, the shelf lifts the
    take's own low end (up to +6 dB). With a crack layer (cl, CRACK above) its gain is steered too, the two in turn
    (a dB of crack costs ~0.5 dB of sub at the matched level). Returns (y, rep, trim dB, sub dB)."""
    trim, own, best, squash = 0.0, 0.0, None, 0.0
    cg = -6.0                                        # the crack layer's gain (dB re the voiced take's peak)
    p = dict(p)
    if cl is not None:
        iters += 10
    for it in range(iters):
        y_in = fx.lowshelf(y0, SR, 90, own) if own != 0 else y0
        if squash:            # the take's peaks squashed before the chain (a denser shot: see SQUASH)
            y_in = E.norm(fx.limit(y_in, SR, -squash, release_ms=30.0))
        hv = hv0 * fx.undb(trim) + (cl * fx.undb(cg) if cl is not None else 0.0)
        y, rep = G.master_shape(y_in, p, rel, hv)
        xm = G.mastered(y, rel)[0]
        s = sub_db(xm)
        cr = crack_db(xm) if cl is not None else None
        c_ok = cl is None or abs(cr - crack_t) <= c_tol
        lv = abs(rep["miss_db"]) <= 0.6
        if os.environ.get("GP_GUN_DEBUG"):
            print("   [%s] trim %+.1f own %+.1f squash %.1f cg %s -> sub %.2f/%.2f crack %s/%s miss %+.2f" % (
                rel, trim, own, squash, cg if cl is not None else "-", s, target, cr, crack_t, rep["miss_db"]))
        s_ok = abs(s - target) <= tol
        key = (lv, s_ok and c_ok, s_ok or c_ok, -abs(s - target) - (abs(cr - crack_t) if cl is not None else 0.0))
        if best is None or key > best[4]:
            best = (y, rep, trim, s, key, cg, cr)
        if abs(s - target) <= tol and lv and c_ok:
            break
        if cl is not None and not c_ok and (it % 2 == 0 or abs(s - target) <= tol):
            cg = float(np.clip(cg + np.clip(1.0 * (crack_t - cr), -6, 6), -40, 18))
            continue                                  # (the crack's turn; the weight's on the next pass)
        smax = SQUASH_MAX.get(rel.split("/")[-1].rsplit("_", 1)[0], 8.0)
        if rep["miss_db"] < -0.6 and squash < smax:
            squash = min(smax, squash + float(np.clip(-2.5 * rep["miss_db"], 2.0, 6.0)))
            STATS.setdefault("_squash_db", {})[rel] = squash
        step = float(np.clip((target - s) / 0.45, -12, 12))
        if abs(s - target) <= tol:
            step = 0.0
        if trim + step < -30 and s > target:
            own = max(-18.0, own - 1.2 * (s - target))
            trim = -30.0
        elif trim + step > 12 and s < target and trim >= 12:
            own = min(6.0, own + 1.0 * (target - s))
        else:
            trim = float(np.clip(trim + step, -30, 12))
    STATS.setdefault("_own_shelf", {})[rel] = own
    y, rep, trim, s, _, cg, cr = best
    if cl is not None:
        CRK[rel] = (round(cg, 1), round(cr, 2))
    if rep["miss_db"] < -0.6 and p.get("t20_max"):
        # automatics short of the old level: hold_cliff (the tail under -21.5 dB from t20_max - 6 ms) took the take's
        # dense body after the cliff; brickwall-limit the body up to the level, the tail held again, re-matched by gain,
        # as long as the mastered t20 stays under the fire interval
        for _ in range(4):
            y2, r2 = G.match(y, rel, ceiling_db=-0.3, iters=4, tol_db=0.2, boost_db=p["loud"], peak_max=-0.25,
                             limit_ok=True)
            y2 = G.hold_cliff(y2, p["t20_max"] - 6)
            y2, r2 = G.match(y2, rel, ceiling_db=0.0, iters=2, tol_db=0.3, boost_db=p["loud"], peak_max=-0.25,
                             limit_ok=False)
            t20 = fx.measure(fx._2d(G.mastered(y2, rel)[0]), 32000)["t20_ms"]
            if t20 > p["t20_max"] or r2["miss_db"] <= rep["miss_db"] + 0.05:
                break
            y, rep = y2, r2
            STATS.setdefault("_body_limit_passes", {})[rel] = STATS.get("_body_limit_passes", {}).get(rel, 0) + 1
    if rep["miss_db"] < -0.3 and rep["peak"] < -0.35:      # headroom left under the peak cap: gain only
        y2, rep2 = G.match(y, rel, ceiling_db=0.0, iters=3, tol_db=0.2, boost_db=p["loud"], peak_max=-0.2, limit_ok=False)
        if abs(rep2["miss_db"]) < abs(rep["miss_db"]):
            y, rep = y2, rep2
    return y, rep, trim, s


def _ref_figure(rel):
    t = fx.target(rel)
    return t["Lbar_ref"] if t["e1"] else t["L_ref"]


OUT = os.environ.get("GP_EL_OUT") or fx.AUDIO        # (a scratch folder, for auditions)


def write(rel, y, rep, tgt):
    """The render (Ogg q10, as guns.py). rep["miss_db"] is already re the old file (match()'s boost_db = its LOUD)."""
    fx.write(os.path.join(OUT, rel + ".ogg"), y, SR, q=G.Q)
    REPORT[rel] = {"old": tgt["value"], "metric": tgt["metric"], "miss_vs_old": round(rep["miss_db"], 2),
                   "peak": round(rep["peak"], 2), "len_s": round(len(y) / SR, 3)}
    print("%-16s old %s %.2f  miss vs old %+.2f  peak %.2f  %.2f s  %s" % (rel, tgt["metric"], tgt["value"],
          REPORT[rel]["miss_vs_old"], rep["peak"], len(y) / SR, STATS.get(rel, "")), flush=True)


def build(gun):
    for k in range(3):
        write(*gun_take(gun, k))


# ------------------------------------------------------------ the explosion, dry fire, shell

def build_explosion():
    rel = "sfx/explosion"
    tgt = LV.target(rel, game_path(rel))
    dur = 2.4
    y = shot("explosion_b", dur, start_main=False)
    y = E.norm(fx.eq(G.tame(y, 0.3, 1.4), SR, [("hp", 60, 2)]))
    y = fx.fade_out(y, SR, 300)
    hv = fx.pad(fx.mix(G.heavy_parts("rpg", 0.9, np.random.default_rng(4243), dur, 0.92), SR, dur=dur), len(y))[:len(y)] \
        * fx.undb(-2.0)
    p = dict(eq=[("hp", 50, 2), ("peak", 700, 2, 0.7), ("peak", 2200, 2, 1.0)], drive=14, crest=3.1, ceiling=-0.3,
             voice=G.VOICE["explosion"], env=G.ENV["explosion"], env_after_at=0.08, weight=0.7, dur=2.25,
             agc=(5.0, 0.5, 60.0, 12.0), loud=tgt["value"] - _ref_figure(rel))
    y, rep, trim, sub = with_sub(y, p, rel, hv, old_sub(rel))
    STATS[rel] = {"take": "explosion_b", "weight_trim_db": round(trim, 1), "sub_db": round(sub, 1), "sub_old_db": old_sub(rel)}
    T.done(rel)
    write(rel, y, rep, tgt)


def small(rel, take, voice, crest, a=0.0, b=None, pitch=1.0, hp=None, cut_s=None, fade_ms=20.0, pre="main"):
    """guns.py's finish_sfx chain on a cut of the take, level-matched to the old file."""
    tgt = LV.target(rel, game_path(rel))
    y = T.mono(take, a, b)
    y = y - np.mean(y)
    t0 = E.main_onset(y) if pre == "main" else 0.0
    y = y[max(0, int((t0 - 0.003) * SR)):]
    pk = np.max(np.abs(y))
    h = SR // 1000
    k = len(y) // h
    fr = np.abs(y[:k * h]).reshape(k, h).max(1)
    i = int(np.argmax(fr > pk * fx.undb(-24))) * h
    y = fx.fade_in(y[max(0, i - int(0.0005 * SR)):], SR, 0.3)
    if pitch != 1.0:
        y = fx.pitch(y, pitch)
    if hp:
        y = fx.highpass(y, SR, hp, 2)
    if cut_s:
        y = E.end_fade(y, int(cut_s * SR), fade_ms)
    y = fx.finish(G.norm(y) * 0.9, SR, end_db=-80)
    y = G.voice_to(y, np.array(voice, float) * [1, 1, 1, 1.1, 1.8], 0.9)
    y = fx.era(G.norm(y) * 0.9, SR, fx.store_for(rel))
    y = fx.limit_to_crest(y, SR, crest, ceiling_db=-1.0)
    y = fx.finish(y, SR, end_db=-72, fade_ms=3)
    y, rep = G.match(y, rel, ceiling_db=-0.6, boost_db=tgt["value"] - _ref_figure(rel))
    T.done(rel)
    write(rel, y, rep, tgt)


def build_empty():
    # one hammer click, ~45 ms (old 40 ms): the click's own ring, high-passed (a small part, no body)
    small("sfx/empty", "dry_fire_b", [0, 1, 30, 60, 9], 12.5, hp=500, cut_s=0.045, fade_ms=25)


def build_shell():
    # the tink and its first bounce, an octave-ish down (the take rings at ~10 kHz: into 4-6 kHz, as the old case)
    small("sfx/shell", "casing_c", [0, 0.3, 12, 68, 16], 13.0, pitch=0.6, hp=1500, cut_s=0.16, fade_ms=60)


EXTRAS = {"explosion": build_explosion, "empty": build_empty, "shell": build_shell}
ORDER = list(G.GUNS) + ["rpg"] + list(EXTRAS)


def main():
    E.warnings_off()
    want = [a for a in sys.argv[1:] if not a.startswith("-")] or ORDER
    for w in want:
        if w in EXTRAS:
            EXTRAS[w]()
        else:
            build(w)
    rp = os.environ.get("GP_EL_REPORT")
    if rp:
        old = json.load(open(rp)) if os.path.exists(rp) else {}
        old.update({k: dict(v, **STATS.get(k, {})) for k, v in REPORT.items()})
        json.dump(old, open(rp, "w"), indent=1)
    if not os.environ.get("GP_EL_OUT"):
        T.credits("guns_el", "Generated with ElevenLabs Sound Effects (text-to-sound v3) on the project owner's account; "
                  "processed in audio/guns_el.py (the war-tapes chain of audio/guns.py)")
        old = os.path.join(fx.CREDITS_DIR, "guns.json")        # the library recordings no longer ship
        if os.path.exists(old) and set(want) == set(ORDER):
            os.remove(old)


if __name__ == "__main__":
    main()
