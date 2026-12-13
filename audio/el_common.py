#!/usr/bin/env python3
"""
Shared helpers of the ElevenLabs remakes (audio/<category>_el.py: guns_el, reloads_el, flamer_el, helios_el, ...),
the toolkit of audio/slaughterhouse_el.py made common: decoding the takes, trimming, the MP3 pre-echo cut,
natural ends, onset alignment, the level match to the file a sound replaces, and the credits.

Nothing here calls ElevenLabs: the takes are MP3 files in audio/<category>_src/ (44.1 kHz stereo, 128 kb/s, named
<slot>_<take>.mp3, with their prompts in prompts.json); the scripts only process them.

LEVELS: each remade file is matched to the level of the file it replaces (the version the user signed off on, so the
mix stays as it was), not to the original snapshot (ps2_ref_levels.json): the guns, for example, were raised 1-3 dB
over the snapshot on purpose (guns.py LOUD). The metric is the mix rule's (ps2fx.judge_level: Mmax, or integrated
loudness for loops, E1's Lbar where the snapshot asks for it), measured on the mastered preview; a file with no
snapshot entry (helios/*) is matched on Mmax (one-shots) or integrated loudness (loops), on the TV-speaker curve
where asked (sub-heavy files). The old file's figure is measured ONCE and kept in audio/<category>_src/levels.json,
so a re-run matches the same target (and does not chase its own output).
"""
import json
import os
import subprocess
import sys
import warnings

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import numpy as np                            # noqa: E402
from scipy import ndimage                     # noqa: E402
import ps2fx as fx                            # noqa: E402

SR = fx.SR                                    # 48000
SRC_SR = 44100
AUDIO = fx.AUDIO
ELEVEN_TITLE = "ElevenLabs Sound Effects (text-to-sound v3)"
ELEVEN_LIC = "Generated (ElevenLabs Sound Effects, project owner's account)"


class Takes:
    """The takes of one category: Takes("guns") reads audio/guns_src/<take>.mp3; records which takes each output used."""

    def __init__(self, category):
        self.category = category
        self.dir = os.path.join(AUDIO, category + "_src")
        self.cache = {}
        self.pending = []
        self.used = {}                         # output rel -> takes
        p = os.path.join(self.dir, "prompts.json")
        self.prompts = json.load(open(p)) if os.path.exists(p) else {}

    def load(self, take):
        """(n, 2) float at 44.1 kHz, decoded by ffmpeg (gapless)."""
        if take not in self.pending:
            self.pending.append(take)
        if take not in self.cache:
            b = subprocess.run(["ffmpeg", "-v", "quiet", "-i", os.path.join(self.dir, take + ".mp3"), "-f", "f32le",
                                "-ac", "2", "-ar", str(SRC_SR), "-"], capture_output=True, check=True).stdout
            self.cache[take] = np.frombuffer(b, np.float32).reshape(-1, 2).astype(np.float64)
        return self.cache[take].copy()

    def mono(self, take, a=None, b=None):
        """The mid (L+R)/2 of take[a:b] (seconds), resampled to 48 kHz."""
        x = self.load(take)
        i0 = 0 if a is None else int(round(a * SRC_SR))
        i1 = len(x) if b is None else min(len(x), int(round(b * SRC_SR)))
        return fx.resample(x[i0:i1].mean(1), SRC_SR, SR)

    def done(self, rel):
        self.used[rel] = list(self.pending)
        del self.pending[:]

    def credits(self, generator, note, out_ext=None):
        """audio/credits/<generator>.json: one row per output and take, with the take's prompt. All rows share the
        source "elevenlabs/sound-effects-v3/<category>", so CREDITS.md lists one ElevenLabs credit per category."""
        rows = []
        for rel in sorted(self.used):
            for take in self.used[rel]:
                slot = take.rsplit("_", 1)[0]
                pr = self.prompts.get(slot, {})
                text = pr.get("prompt", "") if isinstance(pr, dict) else str(pr)
                if isinstance(pr, dict) and text:
                    text += " (%.1f s%s, influence %.2f)" % (pr.get("duration_seconds", 0), ", loop" if pr.get("loop") else "",
                                                            pr.get("prompt_influence", 0))
                rows.append({"output": "audio/%s%s" % (rel, out_ext(rel) if callable(out_ext) else (out_ext or ".ogg")),
                             "source": "elevenlabs/sound-effects-v3/" + self.category,
                             "title": ELEVEN_TITLE + ": " + self.category,
                             "author": "the project owner (generated on their ElevenLabs account)", "note": note,
                             "generator": generator, "licence": ELEVEN_LIC, "page": "https://elevenlabs.io/sound-effects",
                             "use": "take audio/%s_src/%s.mp3" % (self.category, take), "prompt": text})
        path = os.path.join(fx.CREDITS_DIR, generator + ".json")
        if os.path.exists(path):                 # a partial run keeps the other outputs' rows
            built = {r["output"] for r in rows}
            rows = [r for r in json.load(open(path)) if r["output"] not in built] + rows
        rows.sort(key=lambda r: (r["output"], r["use"]))
        with open(path + ".tmp", "w") as f:
            json.dump(rows, f, indent=1)
        os.replace(path + ".tmp", path)
        print("credits ->", path, len(rows), "rows")


# ------------------------------------------------------------ envelopes, trims, ends

def rms(x):
    return float(np.sqrt(np.mean(np.asarray(x, float) ** 2)) + 1e-12)


def norm(x):
    return np.asarray(x, float) / (np.max(np.abs(x)) + 1e-12)


def env_db(y, win_ms=5.0, hop_ms=1.0, sr=SR):
    """RMS envelope in dB re its max, one value per hop."""
    m = fx._2d(y).mean(1)
    w, h = max(1, int(win_ms / 1000 * sr)), max(1, int(hop_ms / 1000 * sr))
    e = 10 * np.log10(np.convolve(m ** 2, np.ones(w) / w, "same")[::h] + 1e-20)
    return e - e.max(), h


def lead_trim(y, rel_db=-40.0, pre_ms=2.0, sr=SR):
    """Cut to the first 1 ms frame whose peak is above (peak + rel_db), minus pre_ms: removes leading silence and the
    MP3 pre-echo (the smear an MP3 frame puts ahead of a sharp attack)."""
    h = sr // 1000
    k = len(y) // h
    fr = np.abs(y[:k * h]).reshape(k, h).max(1)
    on = np.where(fr > (np.max(np.abs(y)) + 1e-12) * fx.undb(rel_db))[0]
    i = 0 if not len(on) else max(0, on[0] * h - int(pre_ms / 1000 * sr))
    return y[i:]


def preecho_cut(y, at, ms=1.5, sr=SR):
    """Silence everything before sample `at` - ms (the MP3 pre-echo ahead of a hit), with a 0.3 ms ramp into it."""
    y = np.array(y, float)
    i = max(0, at - int(ms / 1000 * sr))
    y[:i] = 0.0
    r = max(1, int(0.0003 * sr))
    y[i:i + r] *= np.linspace(0, 1, min(r, len(y) - i))
    return y


def main_onset(y, sr=SR):
    """The main onset (brief 6.2, ps2fx.onsets: the onset leading into the envelope peak), seconds."""
    return fx.onsets(fx._2d(y).mean(1), sr)[1] / 1000.0


def onsets(y, sr=SR, rise_db=10.0, within_db=20.0):
    return [t / 1000.0 for t in fx.onsets(fx._2d(y).mean(1), sr, rise_db, within_db)[0]]


def place_at(y, hit_s, at_s, n_out, fade_in_ms=2.0, sr=SR):
    """Shift y so its sample at hit_s lands at at_s, in an output of n_out samples (zeros where the take has nothing;
    a short fade-in where the take is cut)."""
    sh = int(round((at_s - hit_s) * sr))
    out = np.zeros(n_out)
    src0 = max(0, -sh)
    dst0 = max(0, sh)
    k = min(len(y) - src0, n_out - dst0)
    if k > 0:
        seg = np.array(y[src0:src0 + k], float)
        if src0 > 0:
            seg = fx.fade_in(seg, sr, fade_in_ms)
        out[dst0:dst0 + k] = seg
    return out


def end_fade(y, n_end, fade_ms, depth_db=-60.0, sr=SR):
    """Cut at n_end with a dB-linear fade over the last fade_ms (an exponential decay, not a chop)."""
    y = np.array(y[:n_end], float)
    k = min(len(y), int(fade_ms / 1000 * sr))
    if k > 1:
        g = fx.undb(np.linspace(0.0, depth_db, k))
        k3 = min(k, int(0.003 * sr))
        g[-k3:] *= np.linspace(1, 0, k3)
        y[-k:] *= g if y.ndim == 1 else g[:, None]           # (mono or (n, ch))
    return y


def natural_end(y, cap_s, **kw):
    """slaughterhouse_el.natural_end (the room-like end inside a duration cap)."""
    import slaughterhouse_el as sl
    return sl.natural_end(y, cap_s, **kw)


def ep_ramp(k):
    u = (np.arange(k) + 0.5) / k * (np.pi / 2)
    return np.sin(u), np.cos(u)


# ------------------------------------------------------------ levels: match the file it replaces

def _metric(x32, rel, sr=32000, tv=False, loop=False):
    """The mix rule's figure for a mastered signal: (value dB, label). With a snapshot entry: judge_level's
    (Lbar if E1 else L) + chan_db, i.e. ref + miss. Without one: Mmax (one-shot) / integrated (loop), on the
    TV-speaker curve if tv."""
    X = fx._2d(x32)
    if not tv and fx.ref(rel) is not None:
        j = fx.judge_level(X, rel, sr)
        base = j["Lbar_ref"] if j["e1"] else j["L_ref"]
        return float(base + j["miss_db"]), ("Lbar" if j["e1"] else ("Mmax" if j["cls"] == "M" else "I"))
    if tv:
        X = fx.tv(X, sr)
    f = fx.integrated if loop else fx.mmax
    return float(f(X, sr)), ("tv-" if tv else "") + ("I" if loop else "Mmax")


class Levels:
    """audio/<category>_src/levels.json: the old (signed-off) file's figure per output, measured once."""

    def __init__(self, category):
        self.path = os.path.join(AUDIO, category + "_src", "levels.json")
        self.d = json.load(open(self.path)) if os.path.exists(self.path) else {}

    def target(self, rel, game_path, tv=False, loop=False):
        key = rel + (" tv" if tv else "")
        if key not in self.d:
            import soundfile as sf
            x, r = sf.read(game_path, always_2d=True, dtype="float64")
            v, lab = _metric(x, rel, r, tv, loop)
            self.d[key] = {"value": round(v, 3), "metric": lab, "peak": round(fx.peak_db(x), 2),
                           "len_s": round(len(x) / r, 3), "file": os.path.relpath(game_path, AUDIO)}
            self.save()
        return self.d[key]

    def save(self):
        with open(self.path + ".tmp", "w") as f:
            json.dump(self.d, f, indent=1, sort_keys=True)
        os.replace(self.path + ".tmp", self.path)


def match_level(y, rel, target, q=6, tv=False, loop=False, ceiling_db=-0.6, peak_max=-0.15, iters=7, tol_db=0.15,
                limit_ok=True, sr=SR):
    """Gain (and a fast limiter when the gain would push the mastered peak over peak_max) so the MASTERED preview
    (the render written as Ogg q `q`, then ps2.master, decoded) meets target["value"] on the same metric.
    Returns (y, report)."""
    from guns import mastered as _m10            # (q10 preview: write(q=10) + ps2.master)
    x = np.asarray(y, float)
    best = None
    ceil = ceiling_db
    for _ in range(iters):
        if q == 10:
            p, r = _m10(x, rel)
        else:
            p, r = fx.preview(x, sr, rel, loop=loop if loop else None)
        v, lab = _metric(p, rel, r, tv, loop)
        miss = v - target["value"]
        pk = fx.peak_db(p)
        key = (pk <= peak_max + 0.03, -abs(miss))
        if best is None or key > best[0]:
            best = (key, x, dict(value=round(v, 2), target=target["value"], metric=lab, miss_db=round(miss, 2),
                                 peak=round(pk, 2)))
        if abs(miss) <= tol_db and pk <= peak_max + 0.03:
            break
        over = pk - fx.peak_db(x)
        ceil = min(ceiling_db, peak_max - over)
        x = fx.gain(x, -miss)
        if fx.peak_db(x) > ceil:
            if limit_ok:
                x = fx.limit(x, sr, ceil, release_ms=8.0)
            else:
                x = fx.gain(x, ceil - fx.peak_db(x))
    return best[1], best[2]


def warnings_off():
    warnings.simplefilter("ignore")


def md5_edit(path, old, new):
    """Shared text files (README.md, credits_md.py, ...): read fresh, the old string must occur exactly once,
    write a temp copy with the original's mode and os.replace it (another workflow may edit the same file)."""
    import shutil
    import tempfile
    s = open(path, encoding="utf-8").read()
    n = s.count(old)
    if n != 1:
        raise RuntimeError("%s: the old text occurs %d times (expected 1)" % (path, n))
    s2 = s.replace(old, new)
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path), prefix=".tmp_")
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        f.write(s2)
    shutil.copystat(path, tmp)
    if open(path, encoding="utf-8").read() != s:          # changed under us: refuse
        os.remove(tmp)
        raise RuntimeError("%s changed while editing" % path)
    os.replace(tmp, path)


def match_dense(y, rel, target, q=6, tv=False, loop=False, ceiling_db=-0.6, peak_max=-0.3, passes=6, release_ms=25.0,
                sr=SR, protect=None):
    """match_level, and where the sound is too peaky to reach the old level under the peak cap (the takes are
    peakier than the old, denser builds), a limiter driven by the shortfall (cyclic on loops, so the seam holds),
    re-matched by gain only, until within 0.5 dB. protect=(i0, i1, ok): ok(y) tells whether the main onset is still on
    the hit; if a pass moved it, keep_main() makes the hit at samples [i0, i1) the loudest again. Returns (y, rep)."""
    y, rep = match_level(y, rel, target, q=q, tv=tv, loop=loop, ceiling_db=ceiling_db, peak_max=peak_max,
                         limit_ok=not loop, sr=sr)
    drive = 0.0
    for _ in range(passes):
        if rep["miss_db"] >= -0.5:
            break
        g = float(np.clip(-1.4 * rep["miss_db"] + 0.4, 0.5, 12.0))
        drive += g

        def lim(b):
            return fx.limit(b * fx.undb(g), sr, ceiling_db, release_ms=release_ms)
        y = fx.cyclic(lim, y, sr, pad_s=0.5) if loop else lim(y)
        if loop:
            y = y - np.mean(y)
        if protect is not None and not protect[2](y):       # only when the main onset moved off the hit
            y = keep_main(y, protect[0], protect[1], sr=sr)
        y, rep = match_level(y, rel, target, q=q, tv=tv, loop=loop, ceiling_db=ceiling_db, peak_max=peak_max,
                             limit_ok=False, sr=sr)
    if drive:
        rep["drive_db"] = round(drive, 1)
    return y, rep


def keep_main(y, i0, i1, margin_db=2.0, sr=SR):
    """Turn down (smoothly) whatever outside samples [i0, i1) rises within margin_db of the loudest 2 ms there (the
    envelope ps2fx.onsets uses): keeps the main hit the envelope's peak, so the main onset stays on it (reload sync)."""
    e, h = env_db(y, 2.0, 1.0, sr)
    a, b = i0 // h, max(i0 // h + 1, i1 // h)
    hit = e[a:b].max()
    over = np.maximum(e - (hit - margin_db), 0.0)
    over[max(0, a - 2):b] = 0.0
    if over.max() <= 0:
        return y
    over = ndimage.uniform_filter1d(ndimage.maximum_filter1d(over, 7), 7)
    over[max(0, a - 2):b] = 0.0
    g = np.repeat(over, h)
    g = fx.pad(g, len(y))[:len(y)]
    return y * fx.undb(-g)


# ------------------------------------------------------------ batch C (UI, world, ambience, foundry, forest, mine)

def game_path(rel, loop=False):
    """The game file a remake replaces (loops: .ogg; one-shots: .wav), never a render lying next to it."""
    for ext in ((".ogg", ".wav") if loop else (".wav", ".ogg")):
        p = os.path.join(AUDIO, rel + ext)
        if os.path.exists(p):
            return p
    raise FileNotFoundError(rel)


def take2(T, take, a=None, b=None):
    """take[a:b] (seconds) as (n, 2) at 48 kHz (the stereo takes: beds, gusts, stingers)."""
    x = T.load(take)
    i0 = 0 if a is None else int(round(a * SRC_SR))
    i1 = len(x) if b is None else min(len(x), int(round(b * SRC_SR)))
    return fx.resample(x[i0:i1], SRC_SR, SR)


def fft_len(x, n_out):
    """Resample a whole stretch to exactly n_out samples (FFT: a periodic cycle keeps its seam)."""
    from scipy import signal as _sg
    return _sg.resample(np.asarray(x, float), int(n_out), axis=0)


def loop_one(x, n_out, xf_s, sr=SR):
    """A seamless cycle of n_out samples from one take (n, ch): the take is varispeeded (FFT resampling, a
    sampler-style rate change) to n_out + xf if it is shorter or more than 15 % longer, then its overhang is
    equal-power crossfaded into its head (fx.loop_xfade)."""
    X = np.asarray(x, float)
    k = int(xf_s * sr)
    need = n_out + k
    if len(X) < need or len(X) > 1.15 * need:
        X = fft_len(X, need)
    return fx.loop_xfade(X, sr, xf_s, n_out=n_out, power=True)


def loop_two(a, b, N, sr=SR):
    """slaughterhouse_el.bed_loop's join: two takes, each FFT-resampled to M = N/2 + X (X = the overhang),
    laid [a][b] on the circle with equal-power crossfades at both joins. a, b: (n, ch) arrays of similar length.
    Returns the N-sample cycle."""
    M = max(len(a), len(b))
    M = max(M, N // 2 + int(0.5 * sr))
    X = M - N // 2
    if X > N // 2:                                   # takes much longer than half the cycle: shorten them first
        M = N // 2 + N // 6
        X = M - N // 2
    A = fft_len(a, M)
    B = fft_len(b, M)
    fi, fo = ep_ramp(X)
    w = np.ones(M)
    w[:X] = fi
    w[-X:] = fo
    W = w[:, None] if A.ndim == 2 else w
    y = np.zeros((N,) + A.shape[1:])
    y[:M] += A * W
    ib = (M - X + np.arange(M)) % N
    y[ib] += B * W
    return y


def cyc(fn, y, pad_s=1.0, sr=SR):
    return fx.cyclic(fn, y, sr, pad_s=pad_s)


def cyc_eq(y, spec, pad_s=1.0, sr=SR):
    return fx.cyclic(lambda b: fx.eq(b, sr, spec), y, sr, pad_s=pad_s)


def place_wrap(base, x, t, gain=1.0, sr=SR):
    """Add x into a loop at t seconds, wrapping round the circle."""
    n = len(base)
    i = (int(round(t * sr)) + np.arange(len(x))) % n
    np.add.at(base, i, np.asarray(x, float) * gain)
    return base


def gate_room(y, thr=-40.0, floor=-30.0, hold_ms=60.0, release_ms=150.0, sr=SR):
    """The take's room tone gated down (the game's Spu / Cave bus adds the room live)."""
    return fx.gate(y, sr, threshold_db=thr, hold_ms=hold_ms, release_ms=release_ms, floor_db=floor)


def warp_peak(y, at_frac, sr=SR):
    """Time-warp a swell so its 200 ms RMS peak lands at at_frac of its length, length kept: the part before the
    peak and the part after are each varispeeded (FFT) to their new lengths (a gust that swells to a set point)."""
    Y = np.asarray(y, float)
    n = len(Y)
    m = fx._2d(Y).mean(1)
    e = np.convolve(m ** 2, np.ones(int(0.2 * sr)) / int(0.2 * sr), "same")
    p = int(np.argmax(e))
    q = int(at_frac * n)
    if p < int(0.05 * n) or p > int(0.95 * n) or abs(p - q) < int(0.01 * sr):
        return Y
    a = fft_len(Y[:p], q)
    b = fft_len(Y[p:], n - q)
    k = int(0.01 * sr)
    out = np.concatenate([a, b])
    return out


def vs_to(y, f_now, f_want):
    """Varispeed so a note at f_now lands on f_want (the sampler way: pitch and length change together)."""
    return fx.pitch(y, f_want / f_now)


def peak_freq(y, lo=200.0, hi=8000.0, sr=SR, t0=0.0, t1=None):
    """The strongest spectral line between lo and hi Hz in y[t0:t1] (Hann-windowed FFT, parabolic peak)."""
    m = fx._2d(y).mean(1)[int(t0 * sr):(None if t1 is None else int(t1 * sr))]
    N = 1 << int(np.ceil(np.log2(max(len(m), 4096)))) + 1
    S = np.abs(np.fft.rfft(m * np.hanning(len(m)), N))
    f = np.fft.rfftfreq(N, 1 / sr)
    sel = np.where((f >= lo) & (f <= hi))[0]
    i = sel[np.argmax(S[sel])]
    if 0 < i < len(S) - 1:
        a, b, c = np.log(S[i - 1] + 1e-20), np.log(S[i] + 1e-20), np.log(S[i + 1] + 1e-20)
        d = 0.5 * (a - c) / (a - 2 * b + c + 1e-20)
        return float((i + d) * sr / N)
    return float(f[i])


def onset_time(y, rel_db=-30.0, sr=SR):
    """First 5 ms frame whose peak is above (peak + rel_db), seconds (analyze.py's onset)."""
    m = fx._2d(y).mean(1)
    h = int(0.005 * sr)
    k = max(1, len(m) // h)
    fr = np.abs(m[:k * h]).reshape(k, h).max(1)
    return float(np.argmax(fr > fr.max() * fx.undb(rel_db)) * 0.005)


class Out:
    """Writing one category's renders: level-matched to the file each replaces (Levels, measured once), one-shots
    as 48 kHz .ogg renders (ps2.py masters them to the game's 16-bit .wav), loops as float .wav renders started at
    their cleanest decoded seam (slaughterhouse_el.best_rotation; ps2.py writes the .ogg cyclically). Records a
    report row per output (level vs the old file, length, peak, seam). Where levels.json also holds "<rel> mmax" (the
    old file's momentary max), the remake's is held within its cap_db over it (cap_mmax: the verification found distant
    rock falls, grinds, strains, a creak, the mine wind and the embers matched on the rule's figure yet 2-7 dB hotter
    at their loudest moment)."""

    def __init__(self, category, T, out_root=None):
        self.T = T
        self.LV = Levels(category)
        self.root = out_root or os.environ.get("GP_EL_OUT") or AUDIO
        self.report = {}

    def target(self, rel, loop=False):
        return self.LV.target(rel, game_path(rel, loop), loop=loop)

    def oneshot(self, rel, y, dense=False, crush=True, exact_len=False, tv=False):
        tgt = self.target(rel)
        y = np.asarray(y, float)
        y = y * fx.undb(-1.0 - fx.peak_db(y))
        f = match_dense if dense else match_level
        y, rep = f(y, rel, tgt, tv=tv)
        y = self.cap_mmax(y, rel, tgt, tv=tv)
        if crush:
            import zombies_el as ZE
            y = ZE.crush_end(y, rel, max_cut_s=0.015 if exact_len else None)
        self.T.done(rel)
        path = os.path.join(self.root, rel + ".ogg")
        os.makedirs(os.path.dirname(path), exist_ok=True)
        fx.write(path, y, SR)
        p, psr = fx.preview(y, SR, rel)
        v = _metric(p, rel, psr, tv)[0]
        self.report[rel] = {"len_old": tgt["len_s"], "len": round(len(y) / SR, 3), "metric": tgt["metric"],
                            "old": tgt["value"], "new": round(v, 2), "miss_vs_old": round(v - tgt["value"], 2),
                            "peak": round(fx.peak_db(p), 2), "ch": int(fx._2d(y).shape[1])}
        if rep.get("drive_db"):
            self.report[rel]["drive_db"] = rep["drive_db"]
        print("%-26s %.3f s (old %.3f)  %s %.2f vs old %.2f (%+.2f)  peak %.2f" % (
            rel, len(y) / SR, tgt["len_s"], tgt["metric"], v, tgt["value"], v - tgt["value"], fx.peak_db(p)), flush=True)
        return y

    def loop(self, rel, y, dense=True, tv=False, rotate=True):
        tgt = self.target(rel, loop=True)
        y = np.asarray(y, float)
        y = y - np.mean(y, axis=0)
        y = y * fx.undb(-1.5 - fx.peak_db(y))
        f = match_dense if dense else match_level
        y, rep = f(y, rel, tgt, loop=True, tv=tv)
        y = self.cap_mmax(y, rel, tgt, loop=True, tv=tv)
        import slaughterhouse_el as sl
        if rotate:
            y = sl.best_rotation(y, rel)
        self.T.done(rel)
        path = os.path.join(self.root, rel + ".wav")
        os.makedirs(os.path.dirname(path), exist_ok=True)
        fx.write(path, y, SR)
        p, psr = fx.preview(y, SR, rel, loop=True)
        v = _metric(p, rel, psr, tv, True)[0]
        seam = fx.loop_seam(p, psr)
        self.report[rel] = {"len_old": tgt["len_s"], "len": round(len(y) / SR, 3), "metric": tgt["metric"],
                            "old": tgt["value"], "new": round(v, 2), "miss_vs_old": round(v - tgt["value"], 2),
                            "peak": round(fx.peak_db(p), 2), "seam_jump": round(seam[0], 2),
                            "seam_level": round(seam[1], 2), "ch": int(fx._2d(y).shape[1]),
                            "start_s": sl.STATS.get("_rotation", {}).get(rel, {}).get("start_s")}
        print("%-26s LOOP %.3f s (old %.3f)  %s %.2f vs old %.2f (%+.2f)  peak %.2f  seam %.2f/%.2f" % (
            rel, len(y) / SR, tgt["len_s"], tgt["metric"], v, tgt["value"], v - tgt["value"], fx.peak_db(p),
            seam[0], seam[1]), flush=True)
        return y

    def cap_mmax(self, y, rel, tgt, loop=False, tv=False):
        """Where levels.json holds the old file's momentary max ("<rel> mmax": value, cap_db), a remake matched on the
        rule's figure (Lbar / integrated) must not also stand out of the bed by more than cap_db over the old file's
        momentary max: its loudest 400 ms ridden down (ride_mmax), the rule's figure matched again (gain), repeated."""
        row = self.LV.d.get(rel + " mmax")
        if not row:
            return y
        cap = row["value"] + row.get("cap_db", 2.0)
        for _ in range(8):
            p, psr = fx.preview(y, SR, rel, loop=True if loop else None)
            m = fx.mmax(p, psr)
            self.report.setdefault("_mmax", {})[rel] = {"old": row["value"], "new": round(float(m), 2)}
            if m <= cap + 0.15:
                break
            y = ride_mmax(y, 1.5 * (m - cap) + 0.4, loop)
            y, _ = match_level(y, rel, tgt, loop=loop, tv=tv, limit_ok=not loop)
        return y

    def dump(self):
        rp = os.environ.get("GP_EL_REPORT")
        if rp:
            old = json.load(open(rp)) if os.path.exists(rp) else {}
            old.update(self.report)
            with open(rp, "w") as f:
                json.dump(old, f, indent=1, default=lambda v: v.item() if hasattr(v, "item") else str(v))


def ride_mmax(y, over_db, loop=False, sr=SR):
    """A slow downward leveller on the loudest moments: the 400 ms RMS envelope (dB) over (its max - over_db) taken
    down by the excess, the gain smoothed over 120 ms (cyclic on loops, so the seam holds)."""
    from scipy import ndimage
    x = np.asarray(y, float)
    m = fx._2d(x).mean(1)
    w = int(0.4 * sr)
    mode = "wrap" if loop else "nearest"
    e = 10 * np.log10(ndimage.uniform_filter1d(m ** 2, w, mode=mode) + 1e-20)
    over = np.maximum(e - (e.max() - over_db), 0.0)
    over = ndimage.maximum_filter1d(over, int(0.1 * sr), mode=mode)
    over = ndimage.uniform_filter1d(over, int(0.12 * sr), mode=mode)
    g = fx.undb(-over)
    return x * (g if x.ndim == 1 else g[:, None])


def lead_cut(y, rel_db=-40.0, pre_ms=2.0, sr=SR):
    """lead_trim for mono or (n, ch): the cut is found on the loudest channel at each sample."""
    Y = np.asarray(y, float)
    if Y.ndim == 1:
        return lead_trim(Y, rel_db, pre_ms, sr)
    m = np.abs(Y).max(1)
    k = len(m) - len(lead_trim(m, rel_db, pre_ms, sr))
    return Y[k:]
