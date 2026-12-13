#!/usr/bin/env python3
"""
Every reload foley sound (audio/reload/*: 102 files, the events scripts/reloads/*.gd fire on each animation beat), from
ElevenLabs takes. This replaces the per-gun library builds audio/reload_<model>.py (kept for reference: running one
of them would overwrite its gun's files) and, before them, audio/reloads.py.

Sources: audio/reloads_src/r_<event>_<take>.mp3, takes generated with ElevenLabs Sound Effects (text-to-sound v3,
eleven_text_to_sound_v3) on the project owner's account (44.1 kHz stereo MP3), one prompt per event (4 takes each),
prompts in audio/reloads_src/prompts.json and the credits (audio/credits/reloads_el.json). Only the takes used are
kept (.gdignore). The pick per event is in audio/reloads_src/picks.json (chosen by pick() on the first run, from all
four takes; kept so a re-run with only the used takes rebuilds the same files).

    python3 -B audio/reloads_el.py [events...]     (default: all 102; an event is the file name, e.g. ak_in)
    flock .../gp_ps2.lock python3 -B audio/ps2.py reload

SYNC. The reload scripts fire each file at an animation event and expect the event's main hit at a fixed offset in
the file (the reload_<model>.py tables' "impact in file" column). So every new file keeps the old file's length
(within ~10 %) and its MAIN ONSET (brief 6.2, ps2fx.onsets: the onset leading into the envelope peak) lands on the
old file's main onset, measured on the mastered files: |new - old| <= 5 ms by construction (checked <= 10 ms after
mastering). laser_rack's main hit is its ready click at the END (0.62 s): there the last strong onset is used on both.

PROCESSING (README "Reload sounds": close-mic, dry, clicky, louder and crisper than life, mono):
  1. pick(): of the 4 takes and each strong onset in them (the take's loudest hit may sit too late for the old file's
     length to fit after it), the one whose transient is cleanest: a sharp attack (the 2 ms envelope's rise into it),
     among the take's loud ones, nothing as loud before it inside the window the old file shows, no second hit as
     loud after it (unless the event is multi-hit by design: detents, ratchets, three-click lock, rack...), the take
     not ending inside the window, a quiet end at the old file's length, the centroid and the crest (peak/RMS) near
     the old file's (a dense rustle stays a rustle, a click a click); scored, best wins. FORCE overrides two picks.
  2. mid, 48 kHz, DC out, high-pass 70 Hz (4th order; 45 Hz on drops and lands, which carry a thud); the take's room
     tone gated (fx.gate: -38 dB re peak, floor -26 dB, 25 ms hold, 70 ms release);
  3. the hit placed at the old file's main onset (place_at), the take's material before it kept as far as the old
     file has lead: where the old hit is at the head, everything before the hit - 1 ms (the MP3 pre-echo) silenced and
     the file starting from >= 1.7 ms of silence with a 0.3 ms ramp onto the hit; with a longer lead the approach held
     >= 6 dB under the hit, 13 dB in the 8 ms before it, and with a lead under 60 ms 21 dB throughout (shape_lead: so
     the 6.2 onset reads on the hit, not on the window's start);
     LEAD_FILL: where the picked take starts on its hit but the old file had an approach (ak_in: the mag ground in for
     0.17 s before the seat), another take's approach up to its own hit fills the lead, 8 dB under the hit;
  4. crisper than life: transient shaper (+3 dB attack), a tilt toward the old file's centroid (high shelf 2.5 kHz,
     +-6 dB at most), a touch of tanh (2 dB); the length cut to the old file's with a dB-linear fade over its last
     30 % (to -60 dB; never over the hit);
  5. the level of the file it replaces (el_common.match_dense on the mastered preview: gain, and where the take is too
     peaky to reach it, a limiter driven by the shortfall, re-matched; the old figure measured once into
     audio/reloads_src/levels.json); keep_main() makes the hit the loudest event again wherever a pass handed the main
     onset to another one; the approach shaped again after the drive;
  6. the sync verified on the mastered preview: a main onset more than 4 ms off is shifted onto the old one (the same
     hit read early through a soft pre-attack) or, if another event took it, the hit made the loudest by 3-6 dB.
  7. THE BEATS (the verification found 45 files had lost beats the old ones had built in at animation frames: the
     shotgun pump's lock, the laser lever's stops, the elephant's barrel stop and case landings, ratchet clicks...):
     every old beat (old_beats(): a 3 ms energy peak rising >= 12 dB over the 8 ms before it, within 22 dB of the
     file's top, after the first 28 ms; measured once from the old files into levels.json "<rel> beats", with the
     beat's level re the top and its centroid) is put back on its time (add_beats, picks in picks.json "beats"):
     where the remake has a sound there of about that level, its rise is given back (the 8 ms before it dipped 14 dB
     under it, what follows within 25 ms held 3 dB under it); otherwise a transient cut from one of the event's four
     takes (pick_beats: the sharpest, its spectrum nearest the old beat's; the takes padded 10 ms so a take's head hit
     counts) is laid with its energy peak on the frame, at the old beat's level (at most BEAT_MAX_DB = 3.5 dB under
     the main hit, its 2 ms peak too, so the main onset and keep_main stay on the main hit), the bed under it ducked;
     a hit the old file did not have that would swallow the beat (under 28 ms before it) is turned down under it.
     The beats are laid before the level match and again after it (the limiter can take a rise), and checked on the
     mastered preview (14 dB rise there: a 2 dB margin); a beat still missing is raised 3 dB and the file rebuilt
     (process(), up to 3 times, the best pass kept: in sync, within 1 dB, fewest beats missing).
  sawbow_fire (the crossbow's SHOT, played as its gun sound): the same, plus a light war-tapes weight (a saturated
  falling-sine sub thump and recoil knock from guns.heavy_parts at the pistol's weight, -10 dB) and 24 kHz store.
  sawbow_whirr (the flying blade's 1.20 s loop): the steadiest 1.2 s of take a/b/c/d (least level spread over 50 ms
  windows), resampled whole to 57600 samples (scipy.signal.resample: periodic), filters cyclic, a 60 ms equal-power
  crossfade of the take's own continuation over the seam; float .wav render (ps2.py writes the .ogg cyclically).
"""
import json
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np                            # noqa: E402
from scipy import signal                      # noqa: E402

import ps2fx as fx                            # noqa: E402
import el_common as E                         # noqa: E402

SR = fx.SR
T = E.Takes("reloads")
LV = E.Levels("reloads")
OUT = os.environ.get("GP_EL_OUT") or fx.AUDIO
PICKS_PATH = os.path.join(T.dir, "picks.json")
PICKS = json.load(open(PICKS_PATH)) if os.path.exists(PICKS_PATH) else {}
REPORT = {}
MULTI = {"laser_detent", "flamer_lock", "laser_rack", "laser_lever", "finest_turn", "flamer_clamp", "flamer_prime",
         "finest_case", "revolver_case", "elephant_extract", "rpg_insert", "sawbow_draw", "sawbow_clang", "ak_pull",
         "shotgun_pump", "flamer_land", "pistol_land", "revolver_drop", "laser_drop", "rpg_capland", "flamer_pilot"}
LAST = {"laser_rack"}                          # main hit = the last strong onset (the ready click at the end)
FORCE = {"laser_rack": "a",   # (take c scored best, but its ready click is the take's last 5 ms: cut off mid-ring)
         "elephant_load2": "b",  # (take c: its pick onset lost the main to a later click, 14 ms off, and 1.8 dB short)
         # (the best-scored take came out 1.0-1.8 dB short of the old level: the next take that reaches it, by trial)
         "finest_case": "a", "m16_out": "a", "rifle_unhook": "c", "sawbow_draw": "b", "shotgun_pump": "b"}
THUD = ("land", "drop", "landfull", "capland", "stirrup", "pat")
LEAD_FILL = {"ak_in": "d"}  # event -> a take whose approach fills the old file's lead (ak_in: the picked take a starts on the
                            # seat, the old file grinds the mag in for 0.17 s before it; take d grinds up to its seat)
BEAT_PRE_MS = 8.0          # the 3 ms energy before a beat must dip >= 12 dB inside this window (the beat's rise)
BEAT_MAX_DB = -3.5         # a placed beat stays this far under the main hit (keep_main's margin: the sync holds)


# ------------------------------------------------------------ the beats (every old beat at its animation frame)

def ev3(y, sr=SR, rise=12.0):
    """The beats a listener (and the check) hears: 3 ms energy frames, 1 ms hop; a beat is a local peak (+-3 ms)
    rising >= 12 dB over the 8 ms before it, within 22 dB of the file's top; beats closer than 25 ms merge (the louder
    kept). -> (beats [(t s, dB re top)], e (dB, absolute), top dB)."""
    m = fx._2d(y).mean(1)
    h, w = int(0.001 * sr), int(0.003 * sr)
    cs = np.concatenate([[0], np.cumsum(m ** 2)])
    idx = np.arange(0, max(1, len(m) - w), h)
    e = 10 * np.log10((cs[np.minimum(idx + w, len(m))] - cs[idx]) / w + 1e-14)
    top = e.max()
    out = []
    for i in range(8, len(e)):
        if e[i] - e[i - 8:i].min() >= rise and e[i] > top - 22 and e[i] == e[max(0, i - 3):i + 4].max():
            if not out or i - out[-1][0] > 25:
                out.append((i, e[i] - top))
            elif e[i] - top > out[-1][1]:
                out[-1] = (i, e[i] - top)
    return [(i / 1000.0, float(l)) for i, l in out], e, top


def old_beats(name):
    """The old file's beats after its first 28 ms (its animation frames: lock, stops, case landings, ratchet clicks),
    measured once from the old files into levels.json ("reload/<name> beats")."""
    return [tuple(b[:2]) for b in LV.d["reload/%s beats" % name]["beats"] if b[0] > 0.028]


def missing(y, name, sr=SR, tol=0.010, rise=12.0):
    have = [t for t, _ in ev3(y, sr, rise)[0]]
    return [b for b in old_beats(name) if not any(abs(b[0] - u) <= tol for u in have)]


def has_beat(y, tb, lb, sr=SR, tol=0.006):
    """A beat within tol of tb, no more than 8 dB under the level it should have (a faint wiggle does not count)."""
    bb = ev3(y, sr)[0]                 # (nor one under 28 ms after the beat before it: mastering moves a peak a ms or
    return any(abs(tb - t) <= tol and l >= min(lb, BEAT_MAX_DB) - 8.0 and  # two, and the check merges beats <= 25 ms
               (k == 0 or t - bb[k - 1][0] > 0.028) for k, (t, l) in enumerate(bb))   # apart)


PAD = 0.010                # (a take padded with 10 ms of silence, so a hit at its very head reads as a beat too)


def prep_pad(take, name):
    return np.concatenate([np.zeros(int(PAD * SR)), prep(take, name)])


def click_cands(name):
    """Every sharp transient in the event's four takes: (take, peak t s, rise dB, level dB re the take's top,
    centroid Hz of its first 25 ms)."""
    keep = list(T.pending)
    out = []
    for tk in "abcd":
        take = "r_%s_%s" % (name, tk)
        if not os.path.exists(os.path.join(T.dir, take + ".mp3")):
            continue
        x = prep_pad(take, name)
        _, e, top = ev3(x)
        for i in range(8, len(e) - 30):
            rise = e[i] - e[i - 8:i].min()
            if rise >= 12 and e[i] > top - 30 and e[i] == e[max(0, i - 4):i + 5].max():
                a = i * SR // 1000
                out.append((take, i / 1000.0, float(rise), float(e[i] - top),
                            centroid(x[a:a + int(0.025 * SR)])))
    T.pending[:] = keep
    return out


def old_centroid(name, t):
    for b in LV.d["reload/%s beats" % name]["beats"]:
        if abs(b[0] - t) < 1e-6:
            return b[2]
    return None


def pick_beats(name, main_take, main_t):
    """For each old beat the remake lacks: the cleanest transient of the event's takes (sharpest rise, a spectrum near
    the old beat's, not the main hit itself; a different one per beat where possible) -> [{t, db, take, at}]."""
    cands = click_cands(name)
    rows, used = [], set()
    L = old_info(name)["len_s"]
    obs = old_beats(name)
    for j, (tb, lb) in enumerate(obs):
        nxt = obs[j + 1][0] if j + 1 < len(obs) else L
        room = nxt - tb
        c_old = old_centroid(name, tb)
        best = None
        for c in cands:
            take, t, rise, lev, cen = c
            sc = min(rise, 30) + 0.3 * lev - (8.0 if take == main_take and abs(t - PAD - main_t) < 0.02 else 0.0) - (abs(np.log2(max(cen, 50) / c_old)) * 4 if c_old else 0.0) \
                - (6.0 if (take, t) in used else 0.0)
            if best is None or sc > best[0]:
                best = (sc, c)
        if best is None:                              # (no transient anywhere: the main hit's own attack)
            best = (0.0, (main_take, main_t + PAD, 0.0, 0.0, 0.0))
        take, t, rise, lev, cen = best[1]
        used.add((take, t))
        rows.append({"t": tb, "db": lb, "take": take[-1], "at": round(t, 4), "room_s": round(room, 4)})
    return rows


def _e2max(x, sr=SR):
    """The loudest 2 ms (RMS, dB) of x: the envelope keep_main and the 6.2 onsets work on."""
    k = max(1, int(0.002 * sr))
    return float(10 * np.log10(np.max(np.convolve(np.asarray(x, float) ** 2, np.ones(k) / k, "same")) + 1e-20))


def _ms_gain(n, sr, frames_db, start_ms):
    """A gain curve (dB, per sample) from per-ms cuts (frame j = the 3 ms window from start_ms + j), smoothed."""
    from scipy import ndimage
    g = np.zeros(n)
    if not len(frames_db) or max(frames_db) <= 0:
        return g
    c = ndimage.uniform_filter1d(ndimage.maximum_filter1d(np.asarray(frames_db, float), 3), 3)
    t = np.arange(len(c) + 3) + start_ms
    cc = np.concatenate([[0], c, [0, 0]])
    k = np.arange(n) / sr * 1000.0
    return -np.interp(k, t, cc, left=0.0, right=0.0)


def add_beats(y, name, rows, boost=None, sr=SR, main_s=None):
    """Every old beat the remake lacks, put back on its frame (the old beat's 3 ms energy peak, its level re the main
    hit, at most BEAT_MAX_DB):
      - where the remake has a sound there of about that level whose peak sits a few ms off (a softer attack), the
        sound is reshaped: its frames after the beat's time held 3 dB under it (so its peak is ON the frame);
      - otherwise the row's transient, cut from its take (from 1 ms before its attack, the MP3 pre-echo out, up to the
        next beat or 60 ms, a dB-linear fade over its last 40 %), is laid with its energy peak on the frame, at least
        13 dB over what sounds before it, the bed under its body ducked where louder than 10 dB under it, and what
        follows within 25 ms held 3 dB under it;
      - in both, the 8 ms before the frame dip 14 dB under it (the beat's rise, as the old beat had).
    boost: extra dB per beat (str(t)) from a pass whose mastered file still lacked it (the limiter or the crush took
    the rise): the beat louder and its dip deeper."""
    boost = boost or {}
    y = np.array(y, float)
    for r in rows:
        tb, lb = r["t"], r["db"]
        if has_beat(y, tb, lb, sr):
            continue
        if main_s is not None and lb > -1.5 and 0.0075 < tb - main_s < 0.02:
            continue                                  # (the main hit's own peak, so late after its onset that the dip
                                                      #  before it would cut into the attack: the onset is the sync
                                                      #  point, step 3)
        bst = boost.get(str(tb), 0.0)
        bb, e, top = ev3(y, sr)
        ib = int(round(tb * 1000))
        olds = [o for o, _ in old_beats(name)]
        for t, l in bb:                               # a hit the old file did not have, just before (it would swallow
            if tb - 0.028 < t < tb - 0.004 and not any(abs(t - o) < 0.010 for o in olds):   # the beat): turned
                d = (top + l) - (top + min(lb, BEAT_MAX_DB) - 2.0)                         # down under it
                if d > 0:
                    g = np.zeros(len(y))
                    i0, i1 = int((t - 0.004) * sr), int((tb - 0.009) * sr)
                    r1 = int(0.002 * sr)
                    g[i0:i1] = -d
                    g[max(0, i0 - r1):i0] = np.linspace(0, -d, len(g[max(0, i0 - r1):i0]))
                    g[i1:i1 + r1] = np.linspace(-d, 0, len(g[i1:i1 + r1]))
                    y = y * fx.undb(g)
        bb, e, top = ev3(y, sr)
        prev = [int(round(t * 1000)) for t, l in bb if 0 < ib - t * 1000 <= 28.5]
        if prev and prev[-1] + 29 <= ib + 6:         # (a louder beat under 29 ms before would swallow it, as the ear
            ib = max(ib, prev[-1] + 29)              #  does: its frame moved just past that, at most 6 ms late)
        lo, hi = max(8, ib - 12), min(len(e) - 1, ib + 25)
        ip = lo + int(np.argmax(e[lo:hi + 1]))
        at_tb = float(e[ib:ib + 3].max())
        want = min(top + lb, top + BEAT_MAX_DB)
        if e[ip] >= want - 4.0 and at_tb >= e[ip] - 6.0 and not r.get("force_click"):
            lvl = at_tb                                # reshape the sound that is there
            seg = None
        else:
            x = prep_pad("r_%s_%s" % (name, r["take"]), name)
            ex = ev3(x)[1]
            ka = int(round(r["at"] * 1000))
            a0 = ka
            while a0 > ka - 8 and a0 > 0 and ex[a0] > ex[ka] - 15:
                a0 -= 1
            dur_s = max(0.012, min(0.06, r["room_s"] - 0.004))
            s0 = max(0, a0 * sr // 1000 - int(0.001 * sr))
            seg = np.array(x[s0:s0 + int(dur_s * sr)], float)
            seg = E.preecho_cut(seg, int(0.001 * sr), ms=1.0)
            seg = E.end_fade(seg, len(seg), 0.4 * dur_s * 1000, depth_db=-40.0)
            _, es, _ = ev3(seg, sr)
            op = int(np.argmax(es[:12]))
            pre = e[max(0, ib - 10):max(1, ib - 2)]
            bed = float(np.max(pre)) if len(pre) else -120.0
            lvl = float(np.clip(want + bst, bed + 13.0 + bst, top + BEAT_MAX_DB))
            seg = seg * fx.undb(lvl - es[op])
            ia = max(0, (ib - op) * sr // 1000)
            if main_s is not None:                     # (its 2 ms peak, too, held 3.5 dB under the main hit's: keep_main
                im = int(main_s * sr)                  #  would otherwise duck it and take its rise)
                hit = _e2max(y[max(0, im - int(0.002 * sr)):im + int(0.03 * sr)], sr)
                ez = _e2max(seg, sr)
                if ez > hit - 3.5:
                    seg = seg * fx.undb(hit - 3.5 - ez)
                    lvl += hit - 3.5 - ez
            c = 0.9 * np.max(np.abs(y))                # (its sample peak kept under the file's: a limiter would take
            if np.max(np.abs(seg)) > c > 0:            #  the click's rise again)
                seg = c * np.tanh(seg / c)
            under = float(e[ib:ib + int(0.6 * dur_s * 1000)].max()) - (lvl - 10.0)
            if under > 0:                              # the bed under the transient's body
                g = np.zeros(len(y))
                i1 = ia + int(0.6 * len(seg))
                r1 = int(0.0015 * sr)
                g[ia:i1] = -under
                g[max(0, ia - r1):ia] = np.linspace(0, -under, len(g[max(0, ia - r1):ia]))
                g[i1:i1 + int(0.012 * sr)] = np.linspace(-under, 0, len(g[i1:i1 + int(0.012 * sr)]))
                y = y * fx.undb(g)
            k = min(len(seg), len(y) - ia)
            if k > 0:
                y[ia:ia + k] += seg[:k]
        # what follows within 25 ms held 3 dB under the beat (its peak on the frame; no later peak merges it away)
        for _ in range(2):
            _, e, _ = ev3(y, sr)
            j0, j1 = ib + 3, min(len(e), ib + 26)
            if j1 > j0:
                y = y * fx.undb(_ms_gain(len(y), sr, np.maximum(e[j0:j1] - (lvl - 3.0), 0.0), j0 + 1.5))
        # the rise: the 3 ms frames starting 8 and 7 ms before the beat 14 dB under it
        _, e, _ = ev3(y, sr)
        a = max(0, ib - int(BEAT_PRE_MS))
        d = float(min(36.0, max(0.0, e[a:a + 2].max() - (lvl - 14.0 - bst))))
        if d > 0:
            g = np.zeros(len(y))
            i0, i1 = a * sr // 1000, int((ib - 3.5) * sr / 1000)
            r1 = int(0.0015 * sr)
            g[i0:i1] = -d
            g[max(0, i0 - r1):i0] = np.linspace(0, -d, len(g[max(0, i0 - r1):i0]))
            g[i1:i1 + r1] = np.linspace(-d, 0, len(g[i1:i1 + r1]))
            y = y * fx.undb(g)
    return y

def events():
    return sorted(s[2:] for s in T.prompts)


def game_path(name):
    for ext in (".wav", ".ogg"):
        p = os.path.join(fx.AUDIO, "reload", name + ext)
        if os.path.exists(p):
            return p
    raise FileNotFoundError(name)


def main_t(y, name, sr=SR):
    if name in LAST:
        on = E.onsets(y, sr, within_db=20.0)
        return on[-1] if on else E.main_onset(y, sr)
    return E.main_onset(y, sr)


def old_info(name):
    key = "reload/%s timing" % name
    if key not in LV.d:
        import soundfile as sf
        x, r = sf.read(game_path(name), always_2d=True, dtype="float64")
        m = x.mean(1)
        f, P = signal.welch(m, r, nperseg=min(1024, len(m)))
        LV.d[key] = {"len_s": round(len(m) / r, 4), "onset_s": round(main_t(m, name, r), 4),
                     "centroid_hz": round(float((f * P).sum() / P.sum()), 1),
                     "crest_db": round(float(20 * np.log10(np.max(np.abs(m)) / E.rms(m))), 2)}
        LV.save()
    return LV.d[key]


def centroid(y, sr=SR):
    f, P = signal.welch(y, sr, nperseg=min(1024, len(y)))
    return float((f * P).sum() / (P.sum() + 1e-20))


def prep(take, name):
    y = T.mono(take)
    y = y - np.mean(y)
    y = fx.highpass(y, SR, 45 if name.endswith(THUD) else 70, 4)
    return E.norm(y)


def score(y, name, oi, t=None):
    """Higher is cleaner (see the docstring, step 1) for the hit at t (default: the main onset). Returns (score, details)."""
    t = main_t(y, name) if t is None else t
    i = int(t * SR)
    L = int(oi["len_s"] * SR)
    lead = int(oi["onset_s"] * SR)
    e, h = E.env_db(y, 2.0, 1.0)                      # 2 ms RMS, 1 ms hop, dB re max
    ip = i // h
    pk = e[ip:ip + 15].max() if ip < len(e) else -60
    rise = pk - e[max(0, ip - 5):ip + 1].min() if ip > 0 else 30.0
    pre = e[max(0, ip - lead // h):max(0, ip - 2)]
    pre_pen = max(0.0, (pre.max() if len(pre) else -60) - (pk - 10)) if lead > int(0.004 * SR) else 0.0
    post = [o for o in E.onsets(y, within_db=6.0) if o > t + 0.04 and o < t + (L - lead) / SR]
    post_pen = 0.0 if name in MULTI else 6.0 * len(post)
    tail = e[ip + int((L - lead) * 0.85) // h: ip + (L - lead) // h]
    tail_db = float(tail.mean()) if len(tail) else -60.0
    c_pen = abs(np.log2(max(centroid(y[max(0, i - lead):i + L - lead]), 50) / oi["centroid_hz"])) * 4
    room = float(np.percentile(e, 20))                # the take's floor (room tone, noise)
    w = y[max(0, i - lead):i + L - lead]
    crest = 20 * np.log10(np.max(np.abs(w)) / E.rms(w)) if len(w) else 20.0
    cr_pen = max(0.0, abs(crest - oi["crest_db"]) - 3.0) * 0.8   # (a dense rustle stays a rustle, a click a click)
    short = max(0, (i + L - lead) - len(y)) / max(1, L - lead)  # the take ends inside the window: cut off
    loud_pen = max(0.0, -6.0 - pk) * 0.7              # (a hit that is not among the take's loud ones)
    sc = min(rise, 30) - pre_pen - post_pen - max(0.0, tail_db + 30) * 0.4 - c_pen - max(0.0, room + 50) * 0.15 \
        - cr_pen - 40.0 * short - loud_pen
    return sc, dict(t=round(t, 4), rise=round(rise, 1), pre=round(pre_pen, 1), post=len(post), tail=round(tail_db, 1),
                    c=round(c_pen, 2), room=round(room, 1), crest=round(crest, 1), short=round(short, 2),
                    pk=round(float(pk), 1))


def pick(name, oi):
    best = None
    det = {}
    for tk in "abcd":
        take = "r_%s_%s" % (name, tk)
        if not os.path.exists(os.path.join(T.dir, take + ".mp3")):
            continue
        y = prep(take, name)
        cands = [None] if name in LAST else [None] + E.onsets(y, within_db=20.0)
        for tc in cands:                              # the main onset, or any strong onset (the take's loudest hit
            sc, d = score(y, name, oi, tc)            # may sit too late to fit the old file's length after it)
            if tk not in det or sc > det[tk]["score"]:
                det[tk] = dict(d, score=round(sc, 2))
            if best is None or sc > best[0]:
                best = (sc, tk, d["t"])
    del T.pending[:]
    return best[1], best[2], det


def hold_under(y, i, db, win_s=None):
    """Before sample i (the main hit; only the last win_s seconds before it if given), turn down whatever rises above
    (the hit's 2 ms peak level - db): 2 ms RMS envelope, the gain smoothed (8 ms), a 2 ms release into the hit."""
    e, h = E.env_db(y, 2.0, 1.0)
    ih = i // h
    hit = e[ih:ih + 12].max()
    over = np.maximum(e[:ih] - (hit - db), 0.0)
    if win_s is not None:
        over[:max(0, ih - int(win_s * 1000))] = 0.0
    if over.max() <= 0:
        return y
    from scipy import ndimage
    over = ndimage.maximum_filter1d(over, 9)
    over = ndimage.uniform_filter1d(over, 9)
    g = np.zeros(len(y))
    g[:ih * h] = np.repeat(over, h)[:ih * h]
    r = int(0.002 * SR)
    g[max(0, ih * h - r):ih * h] *= np.linspace(1, 0, min(r, ih * h))
    return y * fx.undb(-g)


def shape_lead(y, lead):
    """The approach before a hit that is not at the head: held >= 6 dB under the hit (a slow gain ride), 13 dB under
    in the 8 ms before it (a clear rise: the 6.2 onset lands on the hit), and with a short lead (< 60 ms) 21 dB under
    throughout (its start from silence must not read as an onset within 20 dB of the peak)."""
    if lead < 0.015:
        return y
    i = int(lead * SR)
    y = hold_under(y, i, 6.0)
    y = hold_under(y, i, 13.0, win_s=0.008)
    if lead < 0.06:
        y = hold_under(y, i, 21.0)
    return y


def _dbg(y, name, what):
    if os.environ.get("GP_REL_DEBUG"):
        print("   [%s] %s missing %s beats %s" % (name, what, missing(y, name), [(round(t, 3), round(l, 1)) for t, l in ev3(y)[0]]))


def build(name, boost):
    """One pass of the chain (steps 2-6, and 7: the beats, boost = extra dB per beat time from earlier passes)."""
    rel = "reload/" + name
    oi = old_info(name)
    tgt = LV.target(rel, game_path(name))
    if name not in PICKS:
        tk, t_hit, det = pick(name, oi)
        if name in FORCE:
            tk, t_hit = FORCE[name], det[FORCE[name]]["t"]
        PICKS[name] = {"take": tk, "t": t_hit, "scores": det}
        json.dump(PICKS, open(PICKS_PATH, "w"), indent=1, sort_keys=True)
    take = "r_%s_%s" % (name, PICKS[name]["take"])
    y = prep(take, name)
    y = fx.gate(y, SR, threshold_db=-38, hold_ms=25, release_ms=70, floor_db=-26)
    L = int(round(oi["len_s"] * SR))
    lead = oi["onset_s"]
    t = PICKS[name]["t"]
    i = int(t * SR)
    if lead < 0.015:                                  # the hit at the head: the MP3 pre-echo (and all before) out
        y = E.preecho_cut(y, i, ms=1.0)
    else:                                             # a longer lead: the take's own approach kept; its smear ducked
        e, h = E.env_db(y, 2.0, 1.0)
        k = int(0.006 * SR)
        if i > k and e[max(0, (i - k) // h):i // h].max() < e[i // h:i // h + 10].max() - 20:
            g = np.ones(len(y))
            g[i - k:i] = fx.undb(-9.0 * np.sin(np.linspace(0, np.pi, k)) ** 0.5)
            y = y * g
    y = E.place_at(y, t, lead, L + int(0.05 * SR))
    if name in LEAD_FILL:                             # the approach from another take, up to 2 ms before the hit
        x2 = prep("r_%s_%s" % (name, LEAD_FILL[name]), name)
        x2 = fx.gate(x2, SR, threshold_db=-38, hold_ms=25, release_ms=70, floor_db=-26)
        t2 = E.main_onset(x2)
        a2 = int(max(0.0, t2 - lead) * SR)
        seg = np.array(x2[a2:int((t2 - 0.002) * SR)], float)
        seg = fx.fade_in(seg, SR, 20.0)
        k = min(len(seg), int(0.004 * SR))
        seg[-k:] *= np.linspace(1, 0, k)
        i1 = int((lead - 0.002) * SR)
        hit = _e2max(y[i1:i1 + int(0.03 * SR)])
        seg = seg * fx.undb(hit - 8.0 - _e2max(seg))   # (8 dB under the hit; shape_lead holds it there)
        y[i1 - len(seg):i1] += seg
    y = shape_lead(y, lead)
    y = fx.transient(y, SR, attack_db=3.0)
    c_new = centroid(y[:L])
    tilt = float(np.clip(6.0 * np.log2(oi["centroid_hz"] / max(c_new, 50)), -6, 6))
    y = fx.highshelf(y, SR, 2500, tilt)
    y = fx.saturate(E.norm(y) * 0.9, 2.0, "tanh")
    if name == "sawbow_fire":                         # the crossbow's shot: a light war-tapes weight
        import guns as G
        hv = G.heavy_parts("pistol", 0.35, np.random.default_rng(777), len(y) / SR, 1.0)
        y = E.norm(y) + fx.pad(fx.mix(hv, SR, dur=len(y) / SR), len(y))[:len(y)] * fx.undb(-10.0)
        y = fx.saturate(E.norm(y) * 0.9, 3.0, "asym")
    # residual alignment after the shaping (the onset can move by a ms or two)
    t2 = main_t(y[:L], name)
    if 0.0015 < abs(t2 - lead) < 0.008:
        y = E.place_at(y, t2, lead, len(y), fade_in_ms=0.5)
    fade = min(max(15.0, 0.3 * L / SR * 1000), 0.7 * (L / SR - lead) * 1000)   # (never over the hit)
    obs = old_beats(name)
    if obs:                                           # (nor over the last beat: it starts 20 ms after it at the latest)
        fade = max(8.0, min(fade, (L / SR - obs[-1][0] - 0.02) * 1000))
    y = E.end_fade(y, L, fade)
    if obs:                                           # 7. every old beat at its frame
        if "beats" not in PICKS[name]:
            PICKS[name]["beats"] = pick_beats(name, take, PICKS[name]["t"])
            json.dump(PICKS, open(PICKS_PATH, "w"), indent=1, sort_keys=True)
        rows = PICKS[name]["beats"]
        y = add_beats(y, name, rows, boost, main_s=lead)   # (a take a beat is cut from is loaded, so credited, there)
        _dbg(y, name, "beats added %s" % boost)
    if lead < 0.015:          # a hit at the head starts from silence (>= 1.7 ms of it: the 6.2 onset needs a clear rise
        k0 = int((max(lead, 0.002) - 0.0003) * SR)   # inside its first 5 ms), a 0.3 ms ramp onto it
        if lead < 0.002:
            y = np.concatenate([np.zeros(int((0.002 - lead) * SR)), y])[:len(y)]
        y = np.array(y)
        y[:k0] = 0.0
        r = int(0.0003 * SR)
        y[k0:k0 + r] *= np.linspace(0, 1, r)
    i0 = int((lead - 0.002) * SR)
    ok = (lambda z: abs(main_t(z[:L], name) - lead) <= 0.004)
    prot = (max(0, i0), i0 + int(0.03 * SR), ok)
    if not ok(y):                                     # another event took the main onset: the hit made the loudest
        y = E.keep_main(y, prot[0], prot[1])
    _dbg(y, name, "pre-match")
    y, rep = E.match_dense(y, rel, tgt, ceiling_db=-0.6, peak_max=-0.3, protect=prot)
    _dbg(y, name, "post-match %s" % rep.get("drive_db"))
    if lead >= 0.015 or not ok(y):                    # (the drive lifts the approach again: shaped once more,
        for lim in (True, False):                     #  re-matched with the fast limiter, shaped, by gain only)
            y = shape_lead(y, lead)
            if not ok(y):
                y = E.keep_main(y, prot[0], prot[1])
            y, rep = E.match_level(y, rel, tgt, ceiling_db=-0.6, peak_max=-0.3, limit_ok=lim)
    if obs:                                           # (the limiter can take a beat's rise: laid again, gain only;
        for k in range(3):                            #  where that leaves the level short, the limiter again, ...)
            y2 = add_beats(y, name, rows, boost, main_s=lead)
            if not np.array_equal(y2, y):
                y, rep = E.match_level(y2, rel, tgt, ceiling_db=-0.6, peak_max=-0.3, limit_ok=False)
            _dbg(y, name, "beats again %+.2f" % rep["miss_db"])
            if rep["miss_db"] >= -0.5 or k == 2:
                break
            y, rep = E.match_dense(y, rel, tgt, ceiling_db=-0.6, peak_max=-0.3, protect=prot)
    # the sync checked on the MASTERED preview (the chain can move a near tie between two events): where the main onset
    # is off by more than 4 ms, the hit is made the loudest by a wider margin and the level re-matched
    for margin in (3.0, 4.5, 6.0):
        pm, psr = fx.preview(y, SR, rel)
        on_m = main_t(pm[:, 0] if pm.ndim == 2 else pm, name, psr)
        if abs(on_m - lead) <= 0.004:
            break
        if abs(on_m - lead) <= 0.015:                 # the same hit, read a few ms off (a soft pre-attack): shifted
            sh = int(round((lead - on_m) * SR))
            y = np.concatenate([np.zeros(sh), y])[:len(y)] if sh > 0 else np.concatenate([y[-sh:], np.zeros(-sh)])
            rep["shift_ms"] = round(1000 * sh / SR, 1)
            continue
        y = E.keep_main(y, prot[0], prot[1], margin_db=margin)
        y, rep = E.match_level(y, rel, tgt, ceiling_db=-0.6, peak_max=-0.3, limit_ok=False)
        rep["keep_main_db"] = margin
    rep["onset_mastered_s"] = round(on_m, 4)
    pm, psr = fx.preview(y, SR, rel)
    return y, rep, on_m, pm, psr, oi, tilt, take


def real_master(y, rel):
    """y written as this script writes it (Ogg q6) and mastered by ps2.master, as ps2.py will -> (mono, 32000)."""
    import tempfile
    import soundfile as sf
    d = tempfile.mkdtemp(dir=fx._tmpdir())
    try:
        a, b = os.path.join(d, "r.ogg"), os.path.join(d, "m.wav")
        fx.write(a, y, SR, check=False)
        fx.master_copy(a, b, rel=rel)
        x, r = sf.read(b, always_2d=True, dtype="float64")
    finally:
        import shutil
        shutil.rmtree(d, ignore_errors=True)
    return x.mean(1), r


def process(name):
    """build(), and where the mastered file still lacks an old beat (a limiter or the crush took its rise) the beat
    raised 3 dB (its duck deepened as much) and rebuilt, up to 3 times; the best pass kept (fewest beats missing,
    the main onset in sync)."""
    rel = "reload/" + name
    boost, best = {}, None
    for _ in range(4):
        pend = list(T.pending)
        y, rep, on_m, pm, psr, oi, tilt, take = build(name, boost)
        # (judged with a 2 dB margin on the rise, 14 dB: the shipped file is mastered from the written Ogg, a hair
        #  off the in-memory preview, and a beat on the edge of the check must not depend on that)
        miss = missing(pm[:, 0] if pm.ndim == 2 else pm, name, psr, rise=14.0)
        lead = oi["onset_s"]
        key = (abs(on_m - lead) <= 0.004, abs(rep["miss_db"]) <= 1.0, -len(miss), -abs(rep["miss_db"]))
        if best is None or key > best[0]:
            best = (key, y, rep, on_m, oi, tilt, take, list(T.pending), miss)
        if not miss and key[0] and key[1]:
            break
        for b in miss:
            boost[str(b[0])] = boost.get(str(b[0]), 0.0) + 3.0
        T.pending[:] = pend
    _, y, rep, on_m, oi, tilt, take, pending, miss = best
    T.pending[:] = pending
    # the last word on the REAL path (the render written as Ogg and mastered by ps2.master, as ps2.py will: a hair off
    # the in-memory preview, enough to flip a near tie between the main hit and a beat): where the main onset is off
    # there, the hit made the loudest by a wider margin (keep_main) and the level re-matched by gain
    lead = oi["onset_s"]
    i0 = int((lead - 0.002) * SR)
    for margin in (3.0, 4.5, 6.0, 8.0):
        pm, psr = real_master(y, rel)
        on_m = main_t(pm, name, psr)
        miss = missing(pm, name, psr)
        if abs(on_m - lead) <= 0.004:
            break
        y2 = E.keep_main(y, max(0, i0), i0 + int(0.03 * SR), margin_db=margin)
        y2, rep2 = E.match_level(y2, rel, LV.target(rel, game_path(name)), ceiling_db=-0.6, peak_max=-0.3,
                                 limit_ok=False)
        p2, s2 = real_master(y2, rel)
        if len(missing(p2, name, s2)) > len(miss) or abs(rep2["miss_db"]) > 1.0:   # (not at the cost of a beat or
            continue                                                             #  of the level)
        y, rep = y2, dict(rep2, keep_main_db=margin)
    rep["onset_mastered_s"] = round(on_m, 4)
    rep["beats_missing"] = [list(b) for b in miss]
    rep["beats_old"] = [list(b) for b in old_beats(name)]
    T.done(rel)
    fx.write(os.path.join(OUT, rel + ".ogg"), y, SR)
    rep.update(take=take, len_s=round(len(y) / SR, 3), old_len_s=oi["len_s"], onset_render_s=round(main_t(y, name), 4),
               old_onset_s=oi["onset_s"], tilt_db=round(tilt, 1))
    REPORT[rel] = rep
    print("%-26s %s  miss %+.2f  peak %.1f  len %.3f/%.3f  on %.1f/%.1f ms  tilt %+.1f  beats %d/%d" % (
        rel, take, rep["miss_db"], rep["peak"], rep["len_s"], oi["len_s"], 1000 * rep["onset_render_s"],
        1000 * oi["onset_s"], tilt, len(rep["beats_old"]) - len(miss), len(rep["beats_old"])), flush=True)


def whirr():
    """sawbow_whirr: 1.20 s seamless loop (the blade spinning in flight)."""
    name = "sawbow_whirr"
    rel = "reload/" + name
    tgt = LV.target(rel, game_path(name), loop=True)
    N = int(round(1.2 * SR))
    if name not in PICKS:
        best = None
        for tk in "abcd":
            take = "r_%s_%s" % (name, tk)
            if not os.path.exists(os.path.join(T.dir, take + ".mp3")):
                continue
            m = T.mono(take)
            w = int(0.05 * SR)
            for a in np.arange(0.3, len(m) / SR - 1.35, 0.1):
                seg = m[int(a * SR):int(a * SR) + N + int(0.06 * SR)]
                k = len(seg) // w
                lv = 10 * np.log10(np.mean(seg[:k * w].reshape(k, w) ** 2, 1) + 1e-12)
                sc = float(np.std(lv))
                if best is None or sc < best[0]:
                    best = (sc, tk, round(float(a), 2))
        del T.pending[:]
        PICKS[name] = {"take": best[1], "start_s": best[2], "level_spread_db": round(best[0], 2)}
        json.dump(PICKS, open(PICKS_PATH, "w"), indent=1, sort_keys=True)
    take = "r_%s_%s" % (name, PICKS[name]["take"])
    a = PICKS[name]["start_s"]
    xf = int(0.06 * SR)
    m = T.mono(take)
    m = m - m.mean()
    seg = m[int(a * SR):int(a * SR) + N + xf]
    fi, fo = E.ep_ramp(xf)
    y = seg[:N].copy()
    y[:xf] = seg[:xf] * fi + seg[N:N + xf] * fo           # the continuation past the end fades out over the head
    y = fx.cyclic(lambda b: fx.eq(b, SR, [("hp", 70), ("hp", 70), ("hs", 6000, -2.0)]), y, SR, pad_s=0.3)
    y = y - y.mean()
    y = y * fx.undb(-1 - fx.peak_db(y))
    y, rep = E.match_dense(y, rel, tgt, loop=True, ceiling_db=-1.0, peak_max=-0.3, release_ms=60.0)
    T.done(rel)
    fx.write(os.path.join(OUT, rel + ".wav"), y, SR)
    rep.update(take=take, len_s=round(len(y) / SR, 3), seam=round(fx.loop_seam(y, SR)[0], 3))
    REPORT[rel] = rep
    print("%-26s %s  miss %+.2f  peak %.1f  len %.3f  seam %.2f" % (rel, take, rep["miss_db"], rep["peak"], rep["len_s"],
                                                                   rep["seam"]), flush=True)


def main():
    E.warnings_off()
    want = [a for a in sys.argv[1:] if not a.startswith("-")] or events()
    for w in want:
        whirr() if w == "sawbow_whirr" else process(w)
    rp = os.environ.get("GP_EL_REPORT")
    if rp:
        old = json.load(open(rp)) if os.path.exists(rp) else {}
        old.update(REPORT)
        json.dump(old, open(rp, "w"), indent=1, default=float)
    if not os.environ.get("GP_EL_OUT"):
        T.credits("reloads_el", "Generated with ElevenLabs Sound Effects (text-to-sound v3) on the project owner's "
                  "account; processed in audio/reloads_el.py")
        if set(want) == set(events()):                    # the library recordings of the old builds no longer ship
            for g in ("ak", "elephant", "finest", "flamer", "laser", "m16", "pistol", "revolver", "rifle", "rpg",
                      "sawbow", "shotgun"):
                p = os.path.join(fx.CREDITS_DIR, "reload_%s.json" % g)
                if os.path.exists(p):
                    os.remove(p)


if __name__ == "__main__":
    main()
