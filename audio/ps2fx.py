#!/usr/bin/env python3
"""
ps2fx: the shared toolkit for remaking Grim Perimeter's sound effects in the PS2 style.
A library: importing it has no side effects (beyond putting audio/ on sys.path to import ps2). The style is defined by the brief (brief.md in the
sound work folder, WORK below); the numbers here follow it. `audio/ps2.py` is the ONE final
mastering step: generators write UNMASTERED files (44.1/48 kHz, peak <= -0.3 dBFS) and never
master their own outputs. To judge what the game will play, master a copy or use preview().

    import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    sys.dont_write_bytecode = True                 # no __pycache__ in audio/ (a Godot resource folder)
    import numpy as np
    import ps2fx as fx
    SR = fx.SR                                     # 48000: the render rate
    rng = np.random.default_rng(1)                 # seeded: a re-run gives the same files
    cr = fx.Credits("guns")                        # -> audio/credits/guns.json
    shot, _, _ = cr.load("salaknib_25_1_21st_infantry_regiment_sniper_live_fire_range__cut02",
                         output="audio/guns/pistol_0.ogg", use="crack and body layer, pitched +6 %", sr=SR)
    body = fx.eq(fx.pitch(shot, 1.06)[:int(.5 * SR)], SR, [("hp", 90), ("peak", 1200, 4, .8), ("lp", 9000)])
    kick = fx.tone(np.linspace(170, 95, int(.09 * SR)), .09, SR) * fx.decay(.09, SR, .07)
    y = fx.mix([(body, 0.0, 0.0), (kick, 0.0, -8.0)], SR)
    y = fx.limit_to_crest(fx.saturate(y, 6, "asym"), SR, 7.0)    # dense and hot: crest100 <= 7 dB
    y = fx.finish(y, SR)                                         # trimmed, natural end
    y, rep = fx.match_ref(y, SR, "guns/pistol_0")                # the mix rule, on the mastered preview
    fx.write(fx.AUDIO + "/guns/pistol_0.ogg", y, SR)             # UNMASTERED; ps2.py masters it later
    cr.dump()
    m = fx.metrics(fx.preview(y, SR, "guns/pistol_0"), store=24000)   # what the game will play
    # or from the shell: python3 audio/ps2check.py guns audio/guns/pistol_0.ogg --png /tmp/x.png

CONVENTIONS
  Signals are float64 numpy arrays: mono (n,) or multichannel (n, ch). Nearly every function takes
  either and works per channel. Times are in seconds unless a name says _ms; levels in dB
  (dBFS for peaks, LUFS for loudness). `rel` names a game file: "<folder>/<name>" with or
  without ".ogg" ("guns/pistol_0", "sfx/hit", "reload/ak_in.ogg"). rng: a numpy Generator
  or an int seed (generators must be seeded so a re-run reproduces the files).

PATHS AND CONSTANTS
  SR = 48000          render rate; BANDS (the five band edges); AUDIO (audio/), PROJECT,
  WORK (the sound work folder; env GP_SFXWORK overrides), LIB (WORK/lib), ORIG (WORK/orig:
  the backup of every current file, runtime sounds as orig/sfx/<name>.wav), CREDITS_DIR, REF_LEVELS.
  db(x) / undb(d) / gain(x, d) / n_(sec, sr) / t_(dur, sr) / silence(dur, sr)

I/O
  read(path, sr=None, mono=False) -> (x, sr)      wav/ogg/flac; resampled when sr is given
  write(path, x, sr, q=6)                          .ogg via ffmpeg (Vorbis q), .wav as float;
                                                   warns if the peak is over -0.3 dBFS
  to_mono(x) / to_stereo(x) / stereo(l, r) / pan(x, pos -1..1)   equal-power pan

OSCILLATORS AND NOISE   (freq may be a number or an array of instantaneous Hz, one per sample)
  tone(freq, dur, sr, phase=0)         sine
  saw / square(freq, dur, sr[, duty]) / tri   PolyBLEP, alias-suppressed (never naive)
  harmonic(freq, dur, sr, amps, ceiling=None) exact band-limited additive stack (amps[k] = partial k+1)
  partials(freqs, amps, t60s, dur, sr, rng=None, detune_cents=0)   inharmonic decaying partials (bells, metal)
  fm(fc, ratio, index, dur, sr)        2-operator FM (index scalar or array)
  chirp(f0, f1, dur, sr, kind="exp")
  noise(dur, sr, color="white"|"pink"|"brown", rng=None)
  crackle(dur, sr, rate, rng=None, width_ms=(0.2, 2.0), level_db=(-24, 0))   sparse clicks/pops
  modes(excite, sr, freqs, t60s, gains=None, dur=None)   excitation through resonant modes (knocks,
                                       rings); runs on for the longest t60 unless dur is given

ENVELOPES
  adsr(dur, sr, a, d, s, r, curve=4.0)       a/d/r in s, s level 0..1; exponential-ish segments
  decay(dur, sr, t60, attack=0.0005)          linear attack then exponential decay (-60 dB at t60)
  env(points, dur, sr, curve="lin"|"exp"|"cos", db=False)   breakpoints [(t, level), ...]
  follow(x, sr, attack_ms, release_ms)        envelope follower (abs)
  rms_env(x, sr, win_ms=5)                    moving RMS (linear)

LAYERING, TIME, PITCH
  mix(layers, sr, dur=None)          layers: arrays or (x, at_s, gain_db); returns the sum
  pad(x, n) / fit(x, n) / shift(x, sr, t) / concat(a, b, sr, xfade_ms=5)
  resample(x, sr_in, sr_out)
  pitch(x, ratio)                    varispeed by a constant ratio (>1 higher AND shorter, like a sampler)
  varispeed(x, ratio)                ratio scalar or array along the input (pitch contours, falling groans)

FILTERS  (zero_phase=True for filtfilt; order is the Butterworth order)
  lowpass / highpass(x, sr, fc, order=2) / bandpass / bandstop(x, sr, lo, hi, order=2)
  peak(x, sr, fc, gain_db, q=1.0) / lowshelf / highshelf(x, sr, fc, gain_db, s=1.0)   RBJ biquads
  resonator(x, sr, fc, q)            2-pole resonance, 0 dB at fc
  formants(x, sr, [(f, bw, gain_db), ...])   parallel resonances (vowels, body modes)
  sweep(x, sr, fc, q=0.707, mode="lp"|"hp"|"bp")   time-varying SVF (fc an array: whooshes, wah)
  comb(x, sr, delay_ms, feedback)    metallic colouring
  eq(x, sr, [("hp", 80), ("peak", 2500, 4, 1.2), ("hs", 6000, -6), ("lp", 9000), ...])

DYNAMICS
  saturate(x, drive_db=6, kind="tanh"|"soft"|"hard"|"asym"|"fold", mix=1, oversample=2, keep_peak=True)
  softclip(x, ceiling_db=-1.0)
  compress(x, sr, threshold_db=-18, ratio=4, attack_ms=5, release_ms=80, knee_db=6, makeup_db=0,
           detector="peak"|"rms", lookahead_ms=0)
  limit(x, sr, ceiling_db=-0.5, release_ms=60, lookahead_ms=1.5)   brickwall on sample peaks, no latency
  limit_to_crest(x, sr, crest_db, ceiling_db=-0.5, mode="both")   drive (tanh clip and/or limiter)
                                     until crest100 <= crest_db (guns: 5-8)
  transient(x, sr, attack_db=6, sustain_db=0, sens_db=6)   transient shaper (punch up, tail down...)
  gate(x, sr, threshold_db=-40, attack_ms=1, hold_ms=30, release_ms=80, floor_db=-80)  (re peak)

SPACE   (gameplay sounds are DRY: the game adds the room live; see the brief before baking any)
  delay(x, sr, ms, gain_db=0, lp_hz=None)
  early(x, sr, taps)                 taps [(ms, gain_db[, lp_hz]), ...] added to the dry sound
  slap(x, sr, ms=(38, 61), gain_db=(-22, -26), lp_hz=3500)   a gun's one slap, inside the brief's limits
  spu_reverb(x, sr, rt60=1.5, predelay_ms=20, wet_db=-6, damp_hz=4000, lp_hz=6000, hp_hz=150,
             early_taps=None, late_db=0, size=1.0, rate=22050, stereo=False, dry=True, tail=True)
             SPU-like: discrete early taps + 4 damped combs + 2 allpasses run at 22.05/24 kHz,
             dark and band-limited; wet_db = wet energy re the dry energy. Output grows by the tail.
  baked(x, sr, space, **over)        presets (SPACES) from the brief's baked spaces, any spu_reverb
                                     setting overridable (baked(x, sr, "cave_far", wet_db=-4)):
             "hall" (distant compound hall), "forest", "cave_near", "cave_far", "distant" (menu screams)
  cyclic(fn, x, sr, pad_s=0.5)       run fn on a loop wrap-padded with its own end/start, cut back
                                     (filters, compressors, reverbs on loops keep the seam)

FADES, TRIMS, LOOPS
  fade_in / fade_out(x, sr, ms, shape="cos"|"lin"|"exp")
  trim(x, sr, floor_db=-80, pre_ms=0.5)       cut leading/trailing silence (re peak)
  finish(x, sr, end_db=-64, fade_ms=8, keep_start=False)   one-shot hard rules: lead <= 10 ms,
                                              trail <= 20 ms, last 10 ms <= -60 dB: cuts where the
                                              natural decay passes end_db and fades the last fade_ms
                                              (keep_start=True after align(): the head stays put)
  check_oneshot(x, sr) -> dict                lead_ms, trail_ms, end_db and their PASS flags
  align(x, sr, at_ms)                         move the main transient (6.2 onset) to at_ms (reload sync);
                                              warns if that leaves > 10 ms of silence before the hit
  loop_len(sec) / loop_ok(n, sr)              nearest multiple of 40 ms / is n a multiple of 40 ms
  loop_xfade(x, sr, xfade_s, n_out=None, power=True)   render longer, crossfade the overhang into
                                              the head: a seamless loop of n_out samples

LEVELS AND THE MIX RULE
  peak_db(x) / rms_db(x) / normalize(x, peak_db=-1.0)
  mmax(x, sr) / integrated(x, sr) / short_term_max(x, sr) / loudness(x, sr, cls) -> (L, D, Lbar)
  ref(rel) -> the snapshot entry of the file it replaces (ps2_ref_levels.json)
  target(rel) -> {cls, metric, e1, L_ref, Lbar_ref, D_ref, peak_ref, tol_db}
  match_ref(x, sr, rel, ceiling_db=-0.3, limit_ok=True, tol_db=0.2, exact=True) -> (y, report)
             gain (and, if needed, limit) x so its MASTERED preview meets the mix rule for rel
             (Mmax for class M, integrated for I/L, E1's Lbar for bass-compensated files); lands
             within ~0.2 dB. report: L, D, Lbar, L_ref/Lbar_ref, miss_db, level_ok, peak, peak_ok,
             chan_db, gain_db, limited, limit_gr_db (warns when the limiter took > 3 dB: finish() again)
  judge_level(x32, rel) -> the same verdict for an already mastered 32 kHz signal. A mono file
             against a stereo reference (or the reverse) is compared as Godot plays it: mono goes to
             both speakers at full level, +3.01 dB (chan_db)

THE ERA
  store_for(rel) / is_loop(rel)        from ps2.py's table (brief 1.1)
  era(x, sr, store_or_rel, back=True)  band-limit at 0.45 x store (ps2.py's filter: >= 60 dB down by
                                       0.5 x store) and resample to store (and back to
                                       sr: the file stays 44.1/48 kHz). Bakes the era's ceiling into a
                                       render, e.g. before saturation or for a reverb tail.
  preview(x, sr, rel=None, store=None, loop=None, exact=True) -> (y, 32000)   what the game will
                                       play. exact=True runs the real path (render -> Ogg q6 as write()
                                       makes it -> ps2.master -> decode), so it equals what ps2.py will
                                       make of the written file, sample for sample. exact=False: the
                                       chain in memory only (no Vorbis; quicker, slightly different)
  roundtrip(x, sr, q=6)                the Vorbis encode/decode write() applies
  master_copy(src, dst, rel=None)      ps2.master to a copy (with the Vorbis encode)

SOURCE RECORDINGS (WORK/lib, sources.json) AND CREDITS
  sources(category=None) -> entries;  source_info(name) -> entry  (name: lib path with or without
         .wav, a basename, or a unique substring)
  load(name, start=None, end=None, sr=None, mono=True) -> (x, sr, entry)
         warns about flagged sources (music beds, clipping); refuses licences outside PD/CC0/CC BY
  Credits(generator): .load(name, output, use, start=None, end=None, sr=None, mono=True) loads AND
         records; .use(output, name, use) records; .dump() writes audio/credits/<generator>.json
         ([{output, source, title, author, licence, page, use[, derived_from, cut_s]}]);
         .entries; title_of(entry)

ANALYSIS
  metrics(src, sr=None, store=None) -> dict   src: path, array or (array, sr). Brief 6.1 fields
         (identical code): dur ch peak Mmax I attack_ms t20_ms tail40_ms end_db lead_ms trail_ms
         crest100 b80 b250 b2k b6k bhi centroid roll95 bw40 hf_excess; plus sr, I_padded (files
         under 0.5 s: integrated loudness measured on the file padded with silence to 0.5 s, the
         brief's rule; Mmax of a file under 0.4 s counts its whole energy over 400 ms),
         short_term_max (= Mmax, the brief's name for it), st3_max (EBU 3 s window), D_M, D_I
         (full-range minus small-TV-speaker loudness), crest (whole file), onsets_ms,
         onset_main_ms, attack_hit_ms (main onset to within 3 dB of the peak), seam_jump,
         seam_level (6.4; meaningful for loops), corr (stereo L/R), env_range (white-noise flag:
         < 4 dB = unshaped noise; judge on the unmastered render)
  measure(path_or_array, sr=None, store=None)  brief 6.1 exactly (Appendix A numbers)
  onsets(m, sr) (6.2) / loop_seam(x, sr) (6.4) / envelope_range(m, sr) / third_octave(m, sr)
  xcorr(a, b)    max normalised cross-correlation over all lags (variants: <= 0.90)
  spectrogram(items, out_png, titles=None, fmax=16000, store=None, groups=None)   stacked panels on
         one frequency scale, 5 ms envelope beside each; one time axis for all (or per `groups`
         label, e.g. each old/new pair). items: paths, arrays with sr=..., or (array, sr) tuples.
         store draws the 0.45 x store ceiling. Fixed colour range -110..-30 dB (brief 4.3).

THINGS TO KNOW (measured while building this toolkit)
  - Measure the MASTERED file (preview(), ps2check). ps2.py normalises each file to its pre-master
    peak, and VAG's coarse steps on a loud transient land on that peak, so the mastered loudness
    of noisy hits moves by up to ~0.4 dB for tiny input changes. exact previews (the default)
    reproduce ps2.py exactly; match_ref keeps the best of a few tries (within ~0.2 dB).
  - Vorbis overshoots sharp transients by up to ~0.5 dB. ps2.py holds every mastered Ogg's decoded
    peak at or below -0.1 dBFS (ps2.write_safe trims the level by the excess when needed); the
    peak window of class-M files is judged on that decoded peak.
  - Vorbis is not cyclic: its first and last blocks carry ~6 dB more coding error than the middle
    (about -35 dB re the RMS at q6). On a nearly pure tone that alone can read seam jump 1-2.5 on
    the mastered loop although the render and the in-memory chain are seamless (preview(...,
    exact=False) shows the chain alone). Give tonal loops some noise or texture (a drone with
    grit, a whine with air) and check the mastered file.
  - attack_ms uses the brief's 5 ms centred RMS envelope: an instantaneous onset after silence
    reads ~2.3-2.5 ms. "attack <= 1 ms" means the file starts ON its transient (lead <= 0.5 ms,
    which finish() gives); a reload hit later in the file is judged by attack_hit_ms instead.
  - Loudness from limiting raises the tail relative to the peak: after a match_ref that limited,
    re-check crest100 and the end rule (finish() again). A denser body beats more limiting.
  - Reload sync: align() then finish(..., keep_start=True), and give the hit an approach that
    starts within 10 ms (or report a new hit_at for the script).
  - Loops: a multiple of 40 ms (loop_len), seamless at the render (loop_xfade, cyclic) and the
    mastering keeps it (ps2.py runs loops cyclically); never fade the ends.
  - Stereo only where the brief's table 1.1 allows; positional sounds are mono.

Nobody in this pipeline can listen: judge by these measurements and by looking at spectrograms.
"""
import json
import math
import os
import sys
import tempfile
import warnings
from fractions import Fraction

import numpy as np
from scipy.signal import butter, sosfilt, sosfiltfilt, lfilter, resample_poly, welch

AUDIO = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(AUDIO)
WORK = os.environ.get("GP_SFXWORK", "/tmp/claude-0/-home-user/ba668a64-b525-56c3-bddc-3bce9e01e081/scratchpad/me/sfx")
LIB = os.path.join(WORK, "lib")
ORIG = os.path.join(WORK, "orig")
CREDITS_DIR = os.path.join(AUDIO, "credits")
REF_LEVELS = os.path.join(AUDIO, "ps2_ref_levels.json")
SR = 48000
OUT_RATE = 32000
BANDS = [(0, 80), (80, 250), (250, 2000), (2000, 6000), (6000, None)]
ALLOWED_LICENCES = ("Public domain", "CC0", "CC BY 4.0", "CC BY 3.0")

if AUDIO not in sys.path:
    sys.path.insert(0, AUDIO)
sys.dont_write_bytecode = True       # keep audio/ free of __pycache__ (it is a Godot resource folder)
import ps2  # noqa: E402  (the mastering chain: vag, store table, master)

store_for = ps2.store_for
is_loop = ps2.is_loop


def _tmpdir():
    """Scratch space for temporary files: WORK/work/.tmp when the work folder exists, else the system's."""
    d = os.path.join(WORK, "work", ".tmp")
    try:
        os.makedirs(d, exist_ok=True)
        return d
    except OSError:
        return None


def _rng(rng):
    if isinstance(rng, np.random.Generator):
        return rng
    return np.random.default_rng(rng)


# ------------------------------------------------------------ units, shapes

def db(x):
    """Amplitude ratio -> dB."""
    return 20 * np.log10(np.maximum(np.abs(x), 1e-20))


def undb(d):
    """dB -> amplitude ratio."""
    return 10 ** (np.asarray(d, float) / 20)


def gain(x, d):
    return np.asarray(x, float) * undb(d)


def n_(sec, sr):
    return max(0, int(round(sec * sr)))


def t_(dur, sr):
    return np.arange(n_(dur, sr)) / sr


def silence(dur, sr, ch=None):
    return np.zeros(n_(dur, sr) if ch is None else (n_(dur, sr), ch))


def _2d(x):
    x = np.asarray(x, float)
    return x[:, None] if x.ndim == 1 else x


def _back(y, like):
    return y[:, 0] if np.asarray(like).ndim == 1 else y


def _per_ch(fn, x, *a, **k):
    X = _2d(x)
    ys = [np.asarray(fn(X[:, c], *a, **k), float) for c in range(X.shape[1])]
    n = min(len(y) for y in ys)
    return _back(np.stack([y[:n] for y in ys], 1), x)


def _mono(x):
    x = np.asarray(x, float)
    return x if x.ndim == 1 else x.mean(1)


def _freq_arr(freq, n):
    f = np.asarray(freq, float)
    if f.ndim == 0:
        return np.full(n, float(f))
    if len(f) != n:
        f = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(f)), f)
    return f


# ------------------------------------------------------------ I/O

def read(path, sr=None, mono=False):
    """Read wav/ogg/flac -> (x, sr). (n,) if mono (or mono=True: channels averaged), else (n, ch).
    Ogg is decoded with soundfile (sample-exact length)."""
    import soundfile as sf
    x, r = sf.read(path, always_2d=True, dtype="float64")
    if mono:
        x = x.mean(1, keepdims=True)
    if sr and sr != r:
        x = resample(x, r, sr)
        r = sr
    return (x[:, 0] if x.shape[1] == 1 else x), r


def write(path, x, sr, q=6, check=True):
    """Write an UNMASTERED render. .ogg: Ogg Vorbis via ffmpeg (-q:a q, the container quality the
    brief uses); .wav: 32-bit float. Creates the folder. Warns when the peak is over -0.3 dBFS
    (brief 1.1 step 1) or the data are not finite."""
    x = np.asarray(x, float)
    if not np.all(np.isfinite(x)):
        raise ValueError("write %s: non-finite samples" % path)
    if check:
        pk = peak_db(x)
        if pk > -0.3 + 0.01:
            warnings.warn("write %s: peak %.2f dBFS is over -0.3 dBFS (brief: renders peak <= -0.3)" % (path, pk))
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    if path.endswith(".ogg"):
        ps2.write_ogg(path, _2d(x), int(sr), quality=q)
    else:
        import soundfile as sf
        sf.write(path, np.clip(_2d(x), -1, 1).astype(np.float32), int(sr), subtype="FLOAT")
    return path


def to_mono(x):
    return _mono(x)


def to_stereo(x):
    x = np.asarray(x, float)
    return np.stack([x, x], 1) if x.ndim == 1 else (x if x.shape[1] == 2 else np.stack([x.mean(1)] * 2, 1))


def stereo(l, r):
    n = min(len(l), len(r))
    return np.stack([np.asarray(l, float)[:n], np.asarray(r, float)[:n]], 1)


def pan(x, pos=0.0):
    """Equal-power pan of a mono signal, pos -1 (left) .. +1 (right) -> (n, 2)."""
    a = (np.clip(pos, -1, 1) + 1) * np.pi / 4
    m = _mono(x)
    return np.stack([m * np.cos(a), m * np.sin(a)], 1)


# ------------------------------------------------------------ oscillators and noise

def _phase(freq, n, sr, phase=0.0):
    f = _freq_arr(freq, n)
    return phase + 2 * np.pi * np.concatenate([[0.0], np.cumsum(f[:-1])]) / sr, f


def tone(freq, dur, sr, phase=0.0):
    n = n_(dur, sr)
    ph, _ = _phase(freq, n, sr, phase)
    return np.sin(ph)


def _polyblep(t, dt):
    y = np.zeros_like(t)
    m = t < dt
    u = t[m] / dt[m]
    y[m] = u + u - u * u - 1.0
    m2 = t > 1.0 - dt
    u = (t[m2] - 1.0) / dt[m2]
    y[m2] = u * u + u + u + 1.0
    return y


def saw(freq, dur, sr, phase=0.0):
    """Band-limited (PolyBLEP) rising sawtooth, -1..1."""
    n = n_(dur, sr)
    f = _freq_arr(freq, n)
    dt = np.clip(np.abs(f) / sr, 1e-9, 0.5)
    t = np.mod(phase / (2 * np.pi) + np.concatenate([[0.0], np.cumsum(f[:-1])]) / sr, 1.0)
    return 2 * t - 1 - _polyblep(t, dt)


def square(freq, dur, sr, duty=0.5, phase=0.0):
    """Band-limited (PolyBLEP) pulse wave, -1..1."""
    n = n_(dur, sr)
    f = _freq_arr(freq, n)
    dt = np.clip(np.abs(f) / sr, 1e-9, 0.5)
    t = np.mod(phase / (2 * np.pi) + np.concatenate([[0.0], np.cumsum(f[:-1])]) / sr, 1.0)
    y = np.where(t < duty, 1.0, -1.0)
    y += _polyblep(t, dt)
    y -= _polyblep(np.mod(t + 1 - duty, 1.0), dt)
    return y - (2 * duty - 1)


def tri(freq, dur, sr):
    """Band-limited triangle (integrated PolyBLEP square)."""
    sq = square(freq, dur, sr)
    f = _freq_arr(freq, len(sq))
    y = lfilter([1.0], [1.0, -0.999], sq * 4 * f / sr)
    return y - np.mean(y)


def harmonic(freq, dur, sr, amps, ceiling=None):
    """Exact band-limited additive stack: partial k+1 has amplitude amps[k]; partials above
    `ceiling` (default 0.45 sr) are faded out per sample, so a rising pitch never aliases."""
    n = n_(dur, sr)
    ph, f = _phase(freq, n, sr)
    top = ceiling or 0.45 * sr
    y = np.zeros(n)
    for k, a in enumerate(amps, 1):
        if a == 0:
            continue
        w = np.clip((top - k * np.abs(f)) / (0.05 * top), 0, 1)
        if not w.any():
            break
        y += a * w * np.sin(k * ph)
    return y


def partials(freqs, amps, t60s, dur, sr, rng=None, detune_cents=0.0, attack=0.0005):
    """Sum of decaying sine partials (bells, gongs, struck metal). t60s: seconds to -60 dB per partial
    (scalar or list). Random phases from rng; detune_cents adds a random detune per partial."""
    g = _rng(rng)
    n = n_(dur, sr)
    t = np.arange(n) / sr
    t60s = np.broadcast_to(np.asarray(t60s, float), (len(freqs),))
    y = np.zeros(n)
    for f, a, T in zip(freqs, amps, t60s):
        if f >= 0.49 * sr:
            continue
        f = f * 2 ** (g.uniform(-1, 1) * detune_cents / 1200) if detune_cents else f
        y += a * np.sin(2 * np.pi * f * t + g.uniform(0, 2 * np.pi)) * np.exp(-6.9078 * t / max(T, 1e-4))
    if attack > 0:
        y *= np.clip(t / attack, 0, 1)
    return y


def fm(fc, ratio, index, dur, sr, phase=0.0):
    """2-operator FM: carrier fc (Hz or array), modulator fc*ratio, index (scalar or array)."""
    n = n_(dur, sr)
    ph, f = _phase(fc, n, sr, phase)
    phm, _ = _phase(f * ratio, n, sr)
    return np.sin(ph + _freq_arr(index, n) * np.sin(phm))


def chirp(f0, f1, dur, sr, kind="exp"):
    n = n_(dur, sr)
    u = np.linspace(0, 1, n, endpoint=False)
    f = f0 * (f1 / f0) ** u if kind == "exp" else f0 + (f1 - f0) * u
    return tone(f, dur, sr)


def noise(dur, sr, color="white", rng=None):
    """White (uniform-power Gaussian), pink (-3 dB/oct) or brown (-6 dB/oct) noise, peak ~1."""
    g = _rng(rng)
    n = n_(dur, sr)
    w = g.standard_normal(n)
    if color == "pink":
        # Paul Kellet's economy filter
        b = [0.049922035, -0.095993537, 0.050612699, -0.004408786]
        a = [1, -2.494956002, 2.017265875, -0.522189400]
        w = lfilter(b, a, w)
    elif color == "brown":
        w = lfilter([1.0], [1.0, -0.995], w)
        w = sosfilt(butter(1, 10, 'highpass', fs=sr, output='sos'), w)
    return w / (np.max(np.abs(w)) + 1e-12)


def crackle(dur, sr, rate, rng=None, width_ms=(0.2, 2.0), level_db=(-24.0, 0.0)):
    """Sparse random clicks/pops (embers, debris, grit): about `rate` per second, each a short
    decaying noise burst of width_ms, level uniform in level_db (dB re 1)."""
    g = _rng(rng)
    n = n_(dur, sr)
    y = np.zeros(n)
    k = g.poisson(rate * dur)
    for _ in range(k):
        i = int(g.integers(0, max(1, n)))
        w = max(2, int(g.uniform(*width_ms) * 1e-3 * sr))
        seg = g.standard_normal(w) * np.exp(-np.arange(w) / (w / 4)) * undb(g.uniform(*level_db))
        y[i:i + w] += seg[:max(0, min(w, n - i))]
    return y


def modes(excite, sr, freqs, t60s, gains=None, dur=None):
    """Drive a bank of resonant modes (2-pole resonators) with an excitation (a click, a noise burst,
    a recorded knock). t60s: decay per mode (s). The output runs for dur seconds (default: the
    excitation plus the longest t60, so the ring is not cut)."""
    x = _mono(excite)
    t60s_ = np.broadcast_to(np.asarray(t60s, float), (len(freqs),))
    n_out = n_(dur, sr) if dur is not None else len(x) + n_(float(np.max(t60s_)), sr)
    x = pad(x, n_out)
    gains = np.ones(len(freqs)) if gains is None else np.asarray(gains, float)
    t60s = np.broadcast_to(np.asarray(t60s, float), (len(freqs),))
    y = np.zeros(len(x))
    for f, T, gn in zip(freqs, t60s, gains):
        if f >= 0.49 * sr:
            continue
        r = math.exp(-6.9078 / (max(T, 1e-4) * sr))
        w = 2 * math.pi * f / sr
        y += gn * lfilter([(1 - r * r) * 0.5], [1, -2 * r * math.cos(w), r * r], x)
    return y


# ------------------------------------------------------------ envelopes

def _seg(n, a, b, curve):
    if n <= 0:
        return np.zeros(0)
    u = np.arange(n) / n
    if curve == 0:
        return a + (b - a) * u
    s = (1 - np.exp(-curve * u)) / (1 - math.exp(-curve))
    return a + (b - a) * s


def adsr(dur, sr, a=0.002, d=0.1, s=0.5, r=0.2, curve=4.0):
    """Attack (linear), decay to sustain level s, hold, release to 0 over the last r seconds."""
    n = n_(dur, sr)
    na, nd, nr = n_(a, sr), n_(d, sr), n_(r, sr)
    ns = max(0, n - na - nd - nr)
    e = np.concatenate([_seg(na, 0, 1, 0), _seg(nd, 1, s, curve), np.full(ns, s), _seg(nr, s, 0, curve)])
    return fit(e, n)


def decay(dur, sr, t60, attack=0.0005):
    t = t_(dur, sr)
    return np.exp(-6.9078 * t / max(t60, 1e-5)) * (np.clip(t / attack, 0, 1) if attack > 0 else 1.0)


def env(points, dur, sr, curve="lin", db=False):
    """Breakpoint envelope. points: [(t, level), ...] (levels in dB if db=True); held after the last.
    curve: "lin", "exp" (interpolates in dB) or "cos" (smooth steps)."""
    n = n_(dur, sr)
    t = np.arange(n) / sr
    ts = np.array([p[0] for p in points], float)
    lv = np.array([p[1] for p in points], float)
    if db:
        lv = undb(lv)
    if curve == "exp":
        return undb(np.interp(t, ts, 20 * np.log10(np.maximum(lv, 1e-6))))
    if curve == "cos":
        i = np.clip(np.searchsorted(ts, t, side="right") - 1, 0, len(ts) - 1)
        j = np.clip(i + 1, 0, len(ts) - 1)
        span = np.where(ts[j] > ts[i], ts[j] - ts[i], 1.0)
        u = np.clip((t - ts[i]) / span, 0, 1)
        w = 0.5 - 0.5 * np.cos(np.pi * u)
        return lv[i] + (lv[j] - lv[i]) * w
    return np.interp(t, ts, lv)


def follow(x, sr, attack_ms=1.0, release_ms=50.0):
    """Envelope follower on |x| (mono sum), one-pole attack/release."""
    s = np.abs(_mono(x)).tolist()
    a = math.exp(-1.0 / max(1e-9, attack_ms * 1e-3 * sr))
    r = math.exp(-1.0 / max(1e-9, release_ms * 1e-3 * sr))
    out = [0.0] * len(s)
    v = 0.0
    for i, u in enumerate(s):
        c = a if u > v else r
        v = c * v + (1 - c) * u
        out[i] = v
    return np.array(out)


def rms_env(x, sr, win_ms=5.0):
    m = _mono(x)
    k = max(1, int(win_ms * 1e-3 * sr))
    return np.sqrt(np.convolve(m ** 2, np.ones(k) / k, "same") + 1e-30)


# ------------------------------------------------------------ layering, time, pitch

def pad(x, n):
    """Zero-pad (or cut) to n samples."""
    x = np.asarray(x, float)
    if len(x) >= n:
        return x[:n]
    return np.concatenate([x, np.zeros((n - len(x),) + x.shape[1:])])


fit = pad


def shift(x, sr, t):
    """Delay by t seconds (negative: advance, dropping the head)."""
    k = n_(abs(t), sr)
    x = np.asarray(x, float)
    if t >= 0:
        return np.concatenate([np.zeros((k,) + x.shape[1:]), x])
    return x[k:]


def mix(layers, sr, dur=None):
    """Sum layers placed in time. Each layer: an array, or (array, at_s), or (array, at_s, gain_db).
    Mono and stereo can be mixed (mono is copied to both channels). dur cuts/pads the result."""
    items = []
    for L in layers:
        if isinstance(L, tuple):
            x, at, g = (list(L) + [0.0, 0.0])[:3]
        else:
            x, at, g = L, 0.0, 0.0
        items.append((np.asarray(x, float), float(at), float(g)))
    ch = max(1 if x.ndim == 1 else x.shape[1] for x, _, _ in items)
    n = max(n_(at, sr) + len(x) for x, at, _ in items)
    if dur is not None:
        n = n_(dur, sr)
    out = np.zeros((n, ch))
    for x, at, g in items:
        X = _2d(x)
        if X.shape[1] != ch:
            X = np.repeat(X[:, :1], ch, 1)
        i = n_(at, sr)
        if i >= n:
            continue
        m = min(len(X), n - i)
        out[i:i + m] += X[:m] * undb(g)
    return out[:, 0] if ch == 1 else out


def concat(a, b, sr, xfade_ms=5.0):
    """Join b after a with an equal-power crossfade of xfade_ms."""
    k = min(n_(xfade_ms / 1000, sr), len(a), len(b))
    a = np.asarray(a, float)
    b = np.asarray(b, float)
    if k == 0:
        return np.concatenate([a, b])
    u = np.linspace(0, np.pi / 2, k)
    fo, fi = np.cos(u), np.sin(u)
    if a.ndim == 2:
        fo, fi = fo[:, None], fi[:, None]
    mid = a[-k:] * fo + b[:k] * fi
    return np.concatenate([a[:-k], mid, b[k:]])


def resample(x, sr_in, sr_out):
    """Polyphase resampling (Kaiser beta 8, as the mastering chain)."""
    sr_in, sr_out = int(sr_in), int(sr_out)
    if sr_in == sr_out:
        return np.asarray(x, float)
    g = math.gcd(sr_in, sr_out)
    return resample_poly(np.asarray(x, float), sr_out // g, sr_in // g, axis=0, window=('kaiser', 8.0))


def pitch(x, ratio):
    """Varispeed by a constant ratio, as a sampler/the SPU played a sample faster or slower:
    ratio 1.2 = 20 % higher and 1/1.2 as long. No time-stretch."""
    fr = Fraction(1 / ratio).limit_denominator(400)
    if fr.numerator == fr.denominator:
        return np.asarray(x, float)
    return resample_poly(np.asarray(x, float), fr.numerator, fr.denominator, axis=0, window=('kaiser', 8.0))


def varispeed(x, ratio):
    """Time-varying varispeed. ratio: scalar or array sampled evenly along the INPUT (e.g. a pitch
    contour 1.0 -> 0.7 for a dying groan). Reads with cubic interpolation from a 2x oversampled copy."""
    X = _2d(x)
    n = len(X)
    r = np.asarray(ratio, float)
    if r.ndim == 0:
        return pitch(x, float(r))
    up = resample_poly(X, 2, 1, axis=0, window=('kaiser', 8.0))
    rr = r.tolist()
    m = len(rr)
    pos = []
    p = 0.0
    while p < n - 1:
        pos.append(p)
        k = p / max(1, n - 1) * (m - 1)
        i = int(k)
        f = k - i
        rv = rr[i] if i + 1 >= m else rr[i] * (1 - f) + rr[i + 1] * f
        p += max(1e-4, rv)
    P = np.array(pos) * 2
    i = np.floor(P).astype(int)
    f = (P - i)[:, None]
    U = np.concatenate([up[:1], up, up[-1:], up[-1:]])
    i = i + 1
    y0, y1, y2, y3 = U[i - 1], U[i], U[i + 1], U[i + 2]
    out = y1 + 0.5 * f * (y2 - y0 + f * (2 * y0 - 5 * y1 + 4 * y2 - y3 + f * (3 * (y1 - y2) + y3 - y0)))
    return _back(out, x)


# ------------------------------------------------------------ filters

def _sos_apply(sos, x, zero_phase):
    f = sosfiltfilt if zero_phase else sosfilt
    return f(sos, np.asarray(x, float), axis=0)


def lowpass(x, sr, fc, order=2, zero_phase=False):
    fc = min(fc, 0.49 * sr)
    return _sos_apply(butter(order, fc, 'lowpass', fs=sr, output='sos'), x, zero_phase)


def highpass(x, sr, fc, order=2, zero_phase=False):
    return _sos_apply(butter(order, fc, 'highpass', fs=sr, output='sos'), x, zero_phase)


def bandpass(x, sr, lo, hi, order=2, zero_phase=False):
    hi = min(hi, 0.49 * sr)
    return _sos_apply(butter(order, [lo, hi], 'bandpass', fs=sr, output='sos'), x, zero_phase)


def bandstop(x, sr, lo, hi, order=2, zero_phase=False):
    return _sos_apply(butter(order, [lo, min(hi, 0.49 * sr)], 'bandstop', fs=sr, output='sos'), x, zero_phase)


def _biquad(b, a, x, zero_phase=False):
    b = np.asarray(b, float) / a[0]
    a = np.asarray(a, float) / a[0]
    sos = np.concatenate([b, a])[None, :]
    return _sos_apply(sos, x, zero_phase)


def peak(x, sr, fc, gain_db, q=1.0, zero_phase=False):
    """RBJ peaking EQ."""
    A = 10 ** (gain_db / 40)
    w = 2 * math.pi * min(fc, 0.49 * sr) / sr
    al = math.sin(w) / (2 * q)
    b = [1 + al * A, -2 * math.cos(w), 1 - al * A]
    a = [1 + al / A, -2 * math.cos(w), 1 - al / A]
    return _biquad(b, a, x, zero_phase)


def _shelf(x, sr, fc, gain_db, s, high, zero_phase):
    A = 10 ** (gain_db / 40)
    w = 2 * math.pi * min(fc, 0.49 * sr) / sr
    al = math.sin(w) / 2 * math.sqrt((A + 1 / A) * (1 / s - 1) + 2)
    c = math.cos(w)
    sq = 2 * math.sqrt(A) * al
    if not high:
        b = [A * ((A + 1) - (A - 1) * c + sq), 2 * A * ((A - 1) - (A + 1) * c), A * ((A + 1) - (A - 1) * c - sq)]
        a = [(A + 1) + (A - 1) * c + sq, -2 * ((A - 1) + (A + 1) * c), (A + 1) + (A - 1) * c - sq]
    else:
        b = [A * ((A + 1) + (A - 1) * c + sq), -2 * A * ((A - 1) + (A + 1) * c), A * ((A + 1) + (A - 1) * c - sq)]
        a = [(A + 1) - (A - 1) * c + sq, 2 * ((A - 1) - (A + 1) * c), (A + 1) - (A - 1) * c - sq]
    return _biquad(b, a, x, zero_phase)


def lowshelf(x, sr, fc, gain_db, s=1.0, zero_phase=False):
    return _shelf(x, sr, fc, gain_db, s, False, zero_phase)


def highshelf(x, sr, fc, gain_db, s=1.0, zero_phase=False):
    return _shelf(x, sr, fc, gain_db, s, True, zero_phase)


def resonator(x, sr, fc, q=10.0, zero_phase=False):
    """2-pole band-pass resonance with 0 dB gain at fc (RBJ constant-peak band-pass)."""
    w = 2 * math.pi * min(fc, 0.49 * sr) / sr
    al = math.sin(w) / (2 * q)
    return _biquad([al, 0, -al], [1 + al, -2 * math.cos(w), 1 - al], x, zero_phase)


def formants(x, sr, forms):
    """Parallel resonances: forms = [(freq, bandwidth_hz, gain_db), ...]. Shapes a buzz/noise into
    vowels (F1 600-800, F2 1100-1300 = 'ah'), body modes, horns."""
    y = 0.0
    for f, bw, g in forms:
        y = y + undb(g) * resonator(x, sr, f, q=max(0.3, f / max(bw, 1.0)))
    return y


def sweep(x, sr, fc, q=0.707, mode="lp"):
    """Time-varying state-variable filter (TPT/SVF). fc: scalar or array (Hz, per sample or
    resampled along x). mode: "lp", "hp" or "bp". For whooshes, swells, wah."""
    def one(m):
        n = len(m)
        f = np.clip(_freq_arr(fc, n), 5.0, 0.48 * sr)
        g = np.tan(np.pi * f / sr).tolist()
        k = 1.0 / q
        xs = m.tolist()
        out = [0.0] * n
        s1 = s2 = 0.0
        md = {"lp": 0, "hp": 1, "bp": 2}[mode]
        for i in range(n):
            gi = g[i]
            hp = (xs[i] - (k + gi) * s1 - s2) / (1 + k * gi + gi * gi)
            bp = gi * hp + s1
            lp = gi * bp + s2
            s1 = gi * hp + bp
            s2 = gi * bp + lp
            out[i] = lp if md == 0 else (hp if md == 1 else bp)
        return np.array(out)
    return _per_ch(one, x)


def comb(x, sr, delay_ms, feedback=0.5):
    """Feedback comb (metallic colouring / flutter): y[n] = x[n] + fb * y[n-M]."""
    M = max(1, int(delay_ms * 1e-3 * sr))
    a = np.zeros(M + 1)
    a[0] = 1.0
    a[M] = -feedback
    return lfilter([1.0], a, np.asarray(x, float), axis=0)


def eq(x, sr, spec, zero_phase=False):
    """Chain of filters: ("hp", fc[, order]), ("lp", fc[, order]), ("bp", lo, hi), ("peak", fc, db[, q]),
    ("ls", fc, db), ("hs", fc, db)."""
    y = np.asarray(x, float)
    for s in spec:
        k = s[0]
        if k == "hp":
            y = highpass(y, sr, s[1], *(s[2:] or [2]), zero_phase=zero_phase)
        elif k == "lp":
            y = lowpass(y, sr, s[1], *(s[2:] or [2]), zero_phase=zero_phase)
        elif k == "bp":
            y = bandpass(y, sr, s[1], s[2], zero_phase=zero_phase)
        elif k == "peak":
            y = peak(y, sr, s[1], s[2], *(s[3:] or [1.0]), zero_phase=zero_phase)
        elif k == "ls":
            y = lowshelf(y, sr, s[1], s[2], zero_phase=zero_phase)
        elif k == "hs":
            y = highshelf(y, sr, s[1], s[2], zero_phase=zero_phase)
        else:
            raise ValueError("eq: unknown stage %r" % (k,))
    return y


# ------------------------------------------------------------ dynamics

def saturate(x, drive_db=6.0, kind="tanh", bias=0.0, mix=1.0, oversample=2, keep_peak=True):
    """Waveshaping distortion. kind: "tanh" (warm), "soft" (cubic knee), "hard" (clip), "asym"
    (tanh with bias: even harmonics, a grittier crunch), "fold" (wavefolder, harsh). oversample
    (2) keeps the harmonics from aliasing; keep_peak rescales to the input's peak."""
    x = np.asarray(x, float)
    pk_in = np.max(np.abs(x)) + 1e-12
    u = resample_poly(x, oversample, 1, axis=0) if oversample > 1 else x
    g = undb(drive_db)
    v = u * g
    if kind == "tanh":
        w = np.tanh(v)
    elif kind == "soft":
        c = np.clip(v, -1.5, 1.5)
        w = c - c ** 3 / 6.75
    elif kind == "hard":
        w = np.clip(v, -1, 1)
    elif kind == "asym":
        b = bias or 0.3
        w = np.tanh(v + b) - math.tanh(b)
    elif kind == "fold":
        w = np.sin(np.clip(v, -50, 50) * np.pi / 2)
    else:
        raise ValueError(kind)
    if bias and kind not in ("asym",):
        w = w - np.mean(w, axis=0)
    y = resample_poly(w, 1, oversample, axis=0)[:len(x)] if oversample > 1 else w
    y = pad(y, len(x))
    if keep_peak:
        y = y * pk_in / (np.max(np.abs(y)) + 1e-12)
    return x * (1 - mix) + y * mix if mix < 1 else y


def softclip(x, ceiling_db=-1.0):
    """tanh soft clip whose output never exceeds the ceiling (linear well below it)."""
    c = undb(ceiling_db)
    return c * np.tanh(np.asarray(x, float) / c)


def _smooth_asym(v, sr, up_ms, down_ms):
    """One-pole smoothing that rises with up_ms and falls with down_ms."""
    a = math.exp(-1.0 / max(1e-9, up_ms * 1e-3 * sr))
    r = math.exp(-1.0 / max(1e-9, down_ms * 1e-3 * sr))
    s = v.tolist()
    out = [0.0] * len(s)
    p = s[0] if s else 0.0
    for i, u in enumerate(s):
        c = a if u > p else r
        p = c * p + (1 - c) * u
        out[i] = p
    return np.array(out)


def compress(x, sr, threshold_db=-18.0, ratio=4.0, attack_ms=5.0, release_ms=80.0, knee_db=6.0,
             makeup_db=0.0, detector="peak", lookahead_ms=0.0, rms_ms=5.0):
    """Feed-forward compressor, channels linked. threshold in dBFS. lookahead_ms reads the gain
    ahead in time (no added latency)."""
    X = _2d(x)
    det = np.max(np.abs(X), 1)
    if detector == "rms":
        c = math.exp(-1.0 / (rms_ms * 1e-3 * sr))
        det = np.sqrt(np.maximum(lfilter([1 - c], [1, -c], det ** 2), 0))
    lvl = 20 * np.log10(det + 1e-12)
    over = lvl - threshold_db
    k = max(knee_db, 1e-6)
    sl = 1 - 1 / ratio
    gr = np.where(over <= -k / 2, 0.0, np.where(over >= k / 2, over * sl, sl * (over + k / 2) ** 2 / (2 * k)))
    gr = _smooth_asym(gr, sr, attack_ms, release_ms)
    L = n_(lookahead_ms / 1000, sr)
    if L:
        gr = np.concatenate([gr[L:], np.full(L, gr[-1])])
    g = undb(-gr + makeup_db)
    return _back(X * g[:, None], x)


def limit(x, sr, ceiling_db=-0.5, release_ms=60.0, lookahead_ms=1.5):
    """Brickwall sample-peak limiter: no sample exceeds the ceiling; the gain dips smoothly over the
    lookahead before each peak and recovers over release_ms. No latency (gain read ahead)."""
    X = _2d(x)
    c = undb(ceiling_db)
    req = np.minimum(1.0, c / (np.max(np.abs(X), 1) + 1e-12))
    L = max(1, n_(lookahead_ms / 1000, sr))
    from numpy.lib.stride_tricks import sliding_window_view
    m = sliding_window_view(np.concatenate([req, np.ones(L - 1)]), L).min(1)
    rel = math.exp(-1.0 / max(1e-9, release_ms * 1e-3 * sr))
    mm = m.tolist()
    r = [1.0] * len(mm)
    p = 1.0
    for i, u in enumerate(mm):
        p = 1.0 - (1.0 - p) * rel
        if u < p:
            p = u
        r[i] = p
    r = np.array(r)
    cs = np.concatenate([[0.0], np.cumsum(np.concatenate([np.ones(L - 1), r]))])
    s = (cs[L:] - cs[:-L]) / L                  # causal box average: s[n] <= req[n] by construction
    y = X * s[:, None]
    return _back(np.clip(y, -c, c), x)


def limit_to_crest(x, sr, crest_db, ceiling_db=-0.5, mode="both", release_ms=25.0, max_drive_db=30.0):
    """Drive x until crest100 (peak over RMS in the first 100 ms after onset: the brief's crest) is
    <= crest_db, peak at the ceiling. mode: "clip" (tanh soft clip: the era's crunch), "limit"
    (brickwall limiter only: transparent, but cannot lower the crest of noisy material much),
    "both" (default: tanh clip into a fast limiter). Returns the driven signal."""
    x = normalize(x, ceiling_db)

    def stage(d):
        y = gain(x, d)
        if mode in ("clip", "both"):
            y = softclip(y, ceiling_db + (3.0 if mode == "both" else 0.0))
        if mode in ("limit", "both"):
            y = limit(y, sr, ceiling_db, release_ms)
        return normalize(y, ceiling_db)

    def crest_of(y):
        return measure(_2d(y), sr)["crest100"]
    if crest_of(x) <= crest_db:
        return x
    lo, hi = 0.0, max_drive_db
    best = None
    for _ in range(10):
        mid = (lo + hi) / 2
        y = stage(mid)
        if crest_of(y) <= crest_db:
            best, hi = y, mid
        else:
            lo = mid
    if best is None:
        warnings.warn("limit_to_crest: %.0f dB of drive leaves crest100 at %.1f dB" % (max_drive_db, crest_of(stage(max_drive_db))))
        return stage(max_drive_db)
    return best


def transient(x, sr, attack_db=6.0, sustain_db=0.0, sens_db=6.0, dead_db=2.0, slow_ms=15.0, release_ms=60.0,
              sus_fast_ms=20.0, sus_slow_ms=200.0):
    """Transient shaper: attack_db boosts (or cuts) the onsets, sustain_db the body/decay after them.
    Level-independent: compares fast and slow followers of a smoothed (0.5 ms) power envelope, with a
    dead_db band so noise's own flicker is not taken for attacks."""
    X = _2d(x)
    det = np.max(np.abs(X), 1)
    c0 = math.exp(-1.0 / (0.5e-3 * sr))
    p = np.sqrt(np.maximum(lfilter([1 - c0], [1, -c0], det ** 2), 0)) + 1e-12
    e1 = follow(p, sr, 0.1, release_ms)
    e2 = follow(p, sr, slow_ms, release_ms)
    e3 = follow(p, sr, 0.1, sus_fast_ms)
    e4 = follow(p, sr, 0.1, sus_slow_ms)
    att = np.clip((db(e1 + 1e-12) - db(e2 + 1e-12) - dead_db) / sens_db, 0, 1)
    sus = np.clip((db(e4 + 1e-12) - db(e3 + 1e-12) - dead_db) / sens_db, 0, 1)
    g = attack_db * att + sustain_db * sus
    if len(g):
        c = math.exp(-1.0 / (0.3e-3 * sr))
        g = lfilter([1 - c], [1, -c], g, zi=[c * g[0]])[0]
    return _back(X * undb(g)[:, None], x)


def gate(x, sr, threshold_db=-40.0, attack_ms=1.0, hold_ms=30.0, release_ms=80.0, floor_db=-80.0, rel_to_peak=True):
    """Noise gate (e.g. to strip a recording's room or bed): opens where the envelope is above
    threshold_db (re the peak unless rel_to_peak=False), holds, then closes to floor_db."""
    X = _2d(x)
    det = np.max(np.abs(X), 1)
    e = follow(det, sr, 0.2, 10.0)
    thr = threshold_db + (db(np.max(det) + 1e-12) if rel_to_peak else 0.0)
    op = (db(e + 1e-12) > thr).astype(float)
    H = n_(hold_ms / 1000, sr)
    if H > 0:                                   # stay open for hold_ms after the envelope drops
        c = np.concatenate([np.zeros(H + 1), np.cumsum(op)])
        op = ((c[H + 1:] - c[:-H - 1]) > 0).astype(float)
    tgt = np.maximum(op, undb(floor_db))
    g = _smooth_asym(tgt, sr, attack_ms, release_ms)
    return _back(X * g[:, None], x)


# ------------------------------------------------------------ space

def delay(x, sr, ms, gain_db=0.0, lp_hz=None):
    y = shift(x, sr, ms / 1000) * undb(gain_db)
    return lowpass(y, sr, lp_hz) if lp_hz else y


def early(x, sr, taps):
    """Dry sound plus discrete reflections: taps [(ms, gain_db[, lp_hz]), ...] (gain re the dry)."""
    out = [np.asarray(x, float)]
    for t in taps:
        out.append(delay(x, sr, t[0], t[1], t[2] if len(t) > 2 else None))
    return mix(out, sr)


def slap(x, sr, ms=(38.0, 61.0), gain_db=(-22.0, -26.0), lp_hz=3500.0):
    """A gun's slap: at most 2 discrete reflections at 20-80 ms, each -18..-28 dB re the direct peak
    (brief 1.1). Delays/gains outside those limits raise. Reflections are darkened (lp_hz)."""
    ms = list(np.atleast_1d(ms))
    gain_db = list(np.atleast_1d(gain_db))
    if len(ms) > 2 or any(not 20 <= m <= 80 for m in ms) or any(not -28 <= g <= -18 for g in gain_db):
        raise ValueError("slap: <= 2 reflections at 20-80 ms, each -18..-28 dB (brief 1.1)")
    return early(x, sr, [(m, g, lp_hz) for m, g in zip(ms, gain_db)])


def _comb_fv(s, M, g, d):
    """Freeverb damped comb: y[n] = s[n-M] + g * lp(y)[n-M], lp one-pole with coefficient d.
    Block-recursive (blocks of M samples), exact."""
    n = len(s)
    y = np.zeros(n)
    fs = np.zeros(n)
    zi = 0.0
    for b0 in range(0, n, M):
        b1 = min(n, b0 + M)
        src = b0 - M
        if src >= 0:
            y[b0:b1] = s[src:src + (b1 - b0)] + g * fs[src:src + (b1 - b0)]
        f, zf = lfilter([1 - d], [1, -d], y[b0:b1], zi=[zi])
        fs[b0:b1] = f
        zi = zf[0]
    return y


def _allpass_fv(s, M, g):
    """Freeverb allpass: b[n] = s[n] + g b[n-M]; y[n] = -s[n] + b[n-M]."""
    n = len(s)
    b = np.zeros(n)
    for b0 in range(0, n, M):
        b1 = min(n, b0 + M)
        prev = np.zeros(b1 - b0) if b0 - M < 0 else b[b0 - M:b1 - M]
        b[b0:b1] = s[b0:b1] + g * prev
    return -s + np.concatenate([np.zeros(M), b[:-M]]) if n > M else -s


def spu_reverb(x, sr, rt60=1.5, predelay_ms=20.0, wet_db=-6.0, damp_hz=4000.0, lp_hz=6000.0, hp_hz=150.0,
               early_taps=None, late_db=0.0, size=1.0, rate=22050, stereo=False, dry=True, tail=True):
    """SPU2-like reverb (brief 2.I): discrete early taps + 4 damped combs + 2 allpasses, run at `rate`
    (22050 or 24000, like the SPU2's half-rate reverb) so the tail is band-limited and dark (lp_hz,
    never above 0.45 x rate). The wet signal is scaled so its energy is wet_db re the dry's energy.
    early_taps: [(ms, gain_db), ...] (default: 4 taps between predelay and 2.5x predelay).
    late_db: late energy re the early taps' energy. size scales the comb lengths (1.0 ~ 30-44 ms).
    stereo=True returns (n, 2) with decorrelated L/R tails. tail=True extends the output by the
    reverb time; dry=False returns the wet signal only."""
    X = _2d(x)
    send = X.mean(1)
    s = resample(send, sr, rate)
    s = lowpass(s, rate, min(lp_hz, 0.45 * rate), order=4)
    if hp_hz:
        s = highpass(s, rate, hp_hz)
    pre = max(1, int(predelay_ms * 1e-3 * rate))
    n_t = int((rt60 + predelay_ms / 1000 + 0.05) * rate) if tail else 0
    s = np.concatenate([s, np.zeros(n_t + pre)])
    if early_taps is None:
        early_taps = [(predelay_ms * k, -3.0 * i) for i, k in enumerate([1.0, 1.37, 1.83, 2.41])]
    er = np.zeros(len(s))
    for ms, gdb in early_taps:
        k = int(ms * 1e-3 * rate)
        if k < len(s):
            er[k:] += s[:len(s) - k] * undb(gdb)
    sp = np.concatenate([np.zeros(pre), s[:-pre]])
    d = math.exp(-2 * math.pi * min(damp_hz, 0.45 * rate) / rate)
    base_ms = [29.7, 35.3, 40.9, 44.3]
    chans = []
    for ci in range(2 if stereo else 1):
        late = np.zeros(len(s))
        for bm in base_ms:
            M = max(2, int((bm * size + 0.53 * ci) * 1e-3 * rate))
            g = 10 ** (-3 * M / (rate * rt60))
            late += _comb_fv(sp, M, g, d)
        for am, ag in [(5.0, 0.6), (1.7, 0.6)]:
            M = max(2, int((am + 0.23 * ci) * 1e-3 * rate))
            late = _allpass_fv(late, M, ag)
        e_er = np.sum(er ** 2) + 1e-20
        late *= math.sqrt(e_er * 10 ** (late_db / 10) / (np.sum(late ** 2) + 1e-20))
        w = er + late
        w = lowpass(w, rate, min(lp_hz, 0.45 * rate), order=4)
        chans.append(resample(w, rate, sr))
    n_out = len(X) + (int((rt60 + predelay_ms / 1000 + 0.05) * sr) if tail else 0)
    W = np.stack([pad(c, n_out) for c in chans], 1)
    e_dry = np.sum(X ** 2) / X.shape[1] + 1e-20
    W *= math.sqrt(e_dry * 10 ** (wet_db / 10) / (np.sum(W ** 2) / W.shape[1] + 1e-20))
    if not dry:
        return W if stereo else W[:, 0]
    D = np.concatenate([X, np.zeros((n_out - len(X), X.shape[1]))])
    if stereo:
        return to_stereo(D[:, 0] if D.shape[1] == 1 else D) + W
    return _back(D + W[:, :1], x)


# The brief's baked spaces (section 2.I / 2.H), as spu_reverb settings (pick wet_db inside the range).
SPACES = {
    "hall": dict(rt60=1.5, predelay_ms=40.0, wet_db=-6.0, damp_hz=3500.0, lp_hz=6000.0,
                 early_taps=[(40, 0), (58, -2), (83, -4), (117, -6)], size=1.3),       # distant compound hall: ER 40-120 ms, RT60 1-2 s, -4..-8 dB
    "forest": dict(rt60=1.1, predelay_ms=35.0, wet_db=-11.0, damp_hz=2800.0, lp_hz=5000.0,
                   early_taps=[(35, -2), (71, -6), (113, -9)], size=1.1, late_db=-2.0),  # sparse reflections, RT60 0.8-1.5 s, -8..-14 dB
    "cave_near": dict(rt60=1.6, predelay_ms=15.0, wet_db=-11.0, damp_hz=3000.0, lp_hz=6000.0,
                      early_taps=[(15, 0), (22, -1), (31, -2), (43, -3), (57, -4)], size=1.0),  # dense ER 15-60 ms, RT60 1.2-2.5, -8..-14 dB
    "cave_far": dict(rt60=2.0, predelay_ms=18.0, wet_db=-5.0, damp_hz=2200.0, lp_hz=4500.0,
                     early_taps=[(18, 0), (26, -1), (37, -2), (49, -3), (60, -4)], size=1.2),   # far sounds: -3..-8 dB
    "distant": dict(rt60=1.8, predelay_ms=30.0, wet_db=-8.0, damp_hz=2500.0, lp_hz=5500.0,
                    early_taps=[(30, 0), (52, -2), (79, -4), (118, -6)], size=1.2),        # menu screams: ER 30-120 ms, dark 1-2.5 s tail, -6..-10 dB
}


def baked(x, sr, space, **over):
    """Bake one of the brief's spaces (SPACES) into a sound: baked(x, sr, "cave_far", wet_db=-4)."""
    kw = dict(SPACES[space])
    kw.update(over)
    return spu_reverb(x, sr, **kw)


def cyclic(fn, x, sr, pad_s=0.5):
    """Apply fn (array -> array of the same length) to a loop without breaking its seam: the loop is
    wrap-padded with pad_s of its own end/start, processed, and the middle cut back out. pad_s must
    exceed fn's memory (a reverb needs about its RT60)."""
    X = np.asarray(x, float)
    n = len(X)
    P = n_(pad_s, sr)
    if P <= 0:
        return np.asarray(fn(X), float)
    reps = int(math.ceil(P / n))
    big = np.concatenate([X] * (2 * reps + 1)) if reps > 1 else np.concatenate([X[-P:], X, X[:P]])
    off = n * reps if reps > 1 else P
    y = np.asarray(fn(big), float)
    return y[off:off + n]


# ------------------------------------------------------------ fades, trims, loops

def _shape(k, shape):
    u = np.linspace(0, 1, k, endpoint=False) + 0.5 / max(k, 1)
    if shape == "lin":
        return u
    if shape == "exp":
        return (np.exp(5 * u) - 1) / (math.exp(5) - 1)
    return 0.5 - 0.5 * np.cos(np.pi * u)


def fade_in(x, sr, ms, shape="cos"):
    y = np.array(x, float)
    k = min(len(y), n_(ms / 1000, sr))
    if k:
        w = _shape(k, shape)
        y[:k] *= w if y.ndim == 1 else w[:, None]
    return y


def fade_out(x, sr, ms, shape="cos"):
    y = np.array(x, float)
    k = min(len(y), n_(ms / 1000, sr))
    if k:
        w = _shape(k, shape)[::-1]
        y[-k:] *= w if y.ndim == 1 else w[:, None]
    return y


def trim(x, sr, floor_db=-80.0, pre_ms=0.5, lead=True, trail=True):
    """Cut leading and/or trailing samples below floor_db re the peak (keeping pre_ms before the
    first loud sample)."""
    X = _2d(x)
    a = np.max(np.abs(X), 1)
    pk = a.max() + 1e-12
    loud = np.where(a > pk * undb(floor_db))[0]
    if not len(loud):
        return np.asarray(x, float)
    i0 = max(0, loud[0] - n_(pre_ms / 1000, sr)) if lead else 0
    i1 = loud[-1] + 1 if trail else len(X)
    return _back(X[i0:i1], x)


def finish(x, sr, end_db=-64.0, fade_ms=8.0, lead_db=-80.0, pre_ms=0.5, keep_start=False):
    """Make a one-shot pass the brief's trimming rules without chopping it: cut the leading silence
    (below lead_db re peak), find where the 5 ms RMS envelope last exceeds end_db re the peak, and
    end there with a fade_ms cosine fade. Result: lead <= pre_ms, trail ~ 1 ms, end <= -60 dB.
    If the sound never decays to end_db it is faded over its last 30 ms (and you should give it a
    longer natural decay instead: check_oneshot will tell). keep_start=True leaves the start alone
    (after align(): trimming the head would move the hit off its beat)."""
    y = trim(x, sr, lead_db, pre_ms, lead=not keep_start, trail=False)
    Y = _2d(y)
    m = Y.mean(1) if Y.shape[1] > 1 else Y[:, 0]
    pk = np.max(np.abs(Y)) + 1e-12
    e = 20 * np.log10(rms_env(m, sr, 5.0) / pk + 1e-20)
    ip = int(np.argmax(e))
    above = np.where(e[ip:] > end_db)[0]
    k = n_(fade_ms / 1000, sr)
    if len(above) and ip + above[-1] + 1 + k <= len(Y):
        cut = ip + above[-1] + 1 + k
        Y = Y[:cut]
        w = _shape(min(k, len(Y)), "cos")[::-1]
        Y[-len(w):] *= w[:, None]
        return _back(Y, y)
    lvl = e[-1]
    warnings.warn("finish: the sound is still at %.0f dB re peak at its end (it never decays to %g dB): "
                  "faded over its last 60 ms, which is a chop; render a longer natural decay" % (lvl, end_db))
    k = min(len(Y), n_(0.06, sr))
    u = np.linspace(0, 1, k)
    w = 10 ** ((end_db - 16 - lvl) / 20 * u)          # falls in dB from its level to end_db - 16
    w *= 0.5 + 0.5 * np.cos(np.pi * np.clip((u - 0.9) / 0.1, 0, 1))
    Y[-k:] *= w[:, None]
    return _back(Y, y)


def check_oneshot(x, sr):
    """The one-shot hard rules (brief 2.0) on x as given: lead_ms (<= 10), trail_ms (<= 20), end_db
    (last 10 ms RMS re peak, <= -60). Measure the mastered copy for the real check."""
    r = measure(_2d(x), sr)
    return {"lead_ms": r["lead_ms"], "trail_ms": r["trail_ms"], "end_db": r["end_db"],
            "lead_ok": r["lead_ms"] <= 10, "trail_ok": r["trail_ms"] <= 20, "end_ok": r["end_db"] <= -60}


def align(x, sr, at_ms, onset_ms=None):
    """Move the main transient (6.2 onsets()' main onset, or onset_ms) to at_ms by padding or
    cutting the start. For reload sync: align(y, sr, 170) puts the hit 170 ms into the file."""
    if onset_ms is None:
        onset_ms = onsets(_mono(x), sr)[1]
    d = (at_ms - onset_ms) / 1000
    y = shift(x, sr, d)
    lead = measure(_2d(y), sr)["lead_ms"]
    if lead > 10:
        warnings.warn("align: %.0f ms of leading silence before the hit: give the sound an approach "
                      "(motion, scrape) that starts within 10 ms, or change the script's hit_at" % lead)
    return y


def loop_len(sec):
    """Nearest loop length that is a multiple of 40 ms (an integer number of samples at every rate)."""
    return max(1, round(sec / 0.04)) * 0.04


def loop_ok(n, sr):
    k = n * 25 / sr
    return abs(k - round(k)) < 1e-9


def loop_xfade(x, sr, xfade_s, n_out=None, power=True):
    """Seamless loop from a longer render: the result is the first n_out samples (default
    len(x) - xfade), with the overhang x[n_out:n_out+X] crossfaded into the head (as sfx.gd's _wind).
    power=True: equal-power (uncorrelated material: noise, wind); False: equal-gain (tonal)."""
    X = np.asarray(x, float)
    k = n_(xfade_s, sr)
    n_out = n_out or len(X) - k
    if n_out + k > len(X):
        raise ValueError("loop_xfade: need len(x) >= n_out + xfade")
    y = X[:n_out].copy()
    u = (np.arange(k) + 0.5) / k
    a, b = (np.sin(np.pi / 2 * u), np.cos(np.pi / 2 * u)) if power else (u, 1 - u)
    if X.ndim == 2:
        a, b = a[:, None], b[:, None]
    y[:k] = X[:k] * a + X[n_out:n_out + k] * b
    return y


# ------------------------------------------------------------ levels (brief 6.1, exact)

def peak_db(x):
    return float(20 * np.log10(np.max(np.abs(np.asarray(x, float))) + 1e-12))


def rms_db(x):
    return float(10 * np.log10(np.mean(np.asarray(x, float) ** 2) + 1e-20))


def normalize(x, peak_db=-1.0):
    x = np.asarray(x, float)
    return x * undb(peak_db) / (np.max(np.abs(x)) + 1e-12)


def _k(x, sr):                                     # BS.1770 K-weighting, per channel
    import pyloudnorm as pyln
    for f in pyln.Meter(sr)._filters.values():
        x = np.stack([f.apply_filter(x[:, c]) for c in range(x.shape[1])], 1)
    return x


def _win_max(x, sr, win_s, hop_s):
    ms = (_k(_2d(x).copy(), sr) ** 2).sum(1)
    w = int(win_s * sr)
    if len(ms) <= w:
        return -0.691 + 10 * np.log10(ms.sum() / w + 1e-20)
    cs = np.concatenate([[0], np.cumsum(ms)])
    i = np.arange(0, len(ms) - w + 1, int(hop_s * sr))
    return -0.691 + 10 * np.log10(((cs[i + w] - cs[i]) / w).max() + 1e-20)


def mmax(x, sr):
    """Max momentary loudness (LUFS): K-weighted, 400 ms window, 10 ms hop. A file under 400 ms
    counts its whole energy over 400 ms. (The brief's 'short-term max' and class-M metric.)"""
    return _win_max(x, sr, .4, .01)


short_term_max = mmax


def st3_max(x, sr):
    """EBU short-term (3 s window, 100 ms hop) maximum; files under 3 s count their energy over 3 s."""
    return _win_max(x, sr, 3.0, .1)


def integrated(x, sr):
    """BS.1770-4 gated integrated loudness; files under 0.5 s padded with silence to 0.5 s."""
    import pyloudnorm as pyln
    x = _2d(x)
    if len(x) < int(.5 * sr):
        x = np.vstack([x, np.zeros((int(.5 * sr) - len(x), x.shape[1]))])
    with warnings.catch_warnings():
        warnings.simplefilter("ignore")
        return pyln.Meter(sr).integrated_loudness(x if x.shape[1] > 1 else x[:, 0])


def tv(x, sr):
    """A small TV/laptop speaker: 2nd-order Butterworth high-pass at 150 Hz."""
    x = _2d(x)
    sos = butter(2, 150, 'highpass', fs=sr, output='sos')
    return np.stack([sosfilt(sos, x[:, c]) for c in range(x.shape[1])], 1)


def loudness(x, sr, cls="M"):
    """(L, D, Lbar): L = Mmax (class M) or integrated (I/L); D = L - L on a small TV; Lbar = L - D/2."""
    f = mmax if cls == "M" else integrated
    x = _2d(x)
    L = f(x, sr)
    D = L - f(tv(x, sr), sr)
    return L, D, L - D / 2


def third_octave(m, sr):
    f, P = welch(m, sr, nperseg=min(len(m), 4096))
    cs = 1000 * 2 ** (np.arange(-17, 13) / 3)
    return cs, np.array([10 * np.log10(P[(f >= c / 2**(1/6)) & (f < c * 2**(1/6))].mean() + 1e-30)
                         if ((f >= c / 2**(1/6)) & (f < c * 2**(1/6))).any() else -300.0 for c in cs])


def _src(src, sr=None):
    """path | array | (array, sr) -> ((n, ch) float64, sr)."""
    if isinstance(src, str):
        import soundfile as sf
        x, r = sf.read(src, always_2d=True, dtype="float64")
        return x, r
    if isinstance(src, tuple):
        return _2d(src[0]), src[1]
    if sr is None:
        raise ValueError("an array needs sr=")
    return _2d(src), sr


def measure(p, sr=None, store=None):
    """Brief 6.1, exactly (the code that produced Appendix A). p: path or array (with sr)."""
    x, sr = _src(p, sr)
    m = x.mean(1); n = len(m); pk = np.max(np.abs(x)) + 1e-12
    k5 = max(1, int(.005 * sr)); e = 20 * np.log10(np.sqrt(np.convolve(m**2, np.ones(k5) / k5, 'same') + 1e-20) + 1e-12)
    ip = int(np.argmax(e)); ab = np.where(e > e[ip] - 40)[0]; st = ab[0]
    a3 = np.where(e[st:] > e[ip] - 3)[0]; af = np.where(e[ip:] < e[ip] - 20)[0]
    S = np.abs(np.fft.rfft(m * np.hanning(n)))**2; fr = np.fft.rfftfreq(n, 1 / sr); tot = S.sum() + 1e-20
    bands = [100 * S[(fr >= lo) & (fr < hi)].sum() / tot for lo, hi in [(0, 80), (80, 250), (250, 2000), (2000, 6000), (6000, sr)]]
    wb = m[st:st + int(.1 * sr)]; k10 = max(1, int(.01 * sr))
    loud = np.where(np.abs(m) > pk * 10**(-80/20))[0]          # leading/trailing silence: below -80 dB re peak
    cs, t = third_octave(m, sr); top = t.max()
    hi = cs >= 0.6 * store if store else None           # no band that high (store 32000 on a 44.1/48 kHz render): None
    return dict(dur=n / sr, ch=x.shape[1], peak=20 * np.log10(pk), Mmax=mmax(x, sr), I=integrated(x, sr),
        attack_ms=1000 * a3[0] / sr, t20_ms=1000 * (af[0] if len(af) else n - ip) / sr,
        tail40_ms=1000 * (ab[-1] - ip) / sr, end_db=20 * np.log10(np.sqrt(np.mean(m[-k10:]**2)) / pk + 1e-12),
        lead_ms=1000 * loud[0] / sr if len(loud) else 0.0, trail_ms=1000 * (n - 1 - loud[-1]) / sr if len(loud) else 0.0,
        crest100=20 * np.log10(np.max(np.abs(wb)) / (np.sqrt(np.mean(wb**2)) + 1e-12)),
        b80=bands[0], b250=bands[1], b2k=bands[2], b6k=bands[3], bhi=bands[4],
        centroid=(fr * S).sum() / tot, roll95=fr[min(len(fr) - 1, np.searchsorted(np.cumsum(S) / tot, .95))],
        bw40=cs[np.where(t > top - 40)[0][-1]],
        hf_excess=(t[hi].max() - top) if store and store < 0.9 * sr and hi.any() else None)


def envelope_range(m, sr, lo=1000, hi=8000):
    """White-noise flag (brief 4.4): spread of 1/3-octave levels 1-8 kHz over the loudest 300 ms.
    < 4 dB = unshaped noise. Judge on the unmastered render."""
    # loudest 300 ms window by a cumsum sliding sum (same result as np.convolve(m**2, ones(w), 'valid'),
    # but O(n) instead of O(n*w), which took minutes on 3 s files on a loaded machine)
    w = int(.3 * sr); ww = min(w, len(m)); c2 = np.concatenate([[0.0], np.cumsum(np.asarray(m, float) ** 2)])
    i = int(np.argmax(c2[ww:] - c2[:-ww])); seg = m[i:i + w]
    f, P = welch(seg, sr, nperseg=min(1024, len(seg))); cs = 1000 * 2 ** (np.arange(0, 13) / 3)
    lv = [10 * np.log10(P[(f >= c / 2**(1/6)) & (f < c * 2**(1/6))].mean() + 1e-20) for c in cs
          if c <= hi and ((f >= c / 2**(1/6)) & (f < c * 2**(1/6))).any()]
    return max(lv) - min(lv) if lv else float("nan")


def onsets(m, sr, rise_db=10.0, within_db=20.0):
    """Onsets (brief 6.2): the 2 ms RMS envelope rises >= rise_db within 5 ms, ending within
    within_db of the peak. Returns (all onset times ms, main onset ms = the onset leading into the
    envelope peak). (The rise must END near the peak: the first version only looked 5 ms ahead,
    so on a mastered file a wiggle of the -90 dB floor up to 10 ms before a hit that follows
    silence fired first and the onset read 4-9 ms early.)"""
    m = _mono(m)
    n = max(1, int(.002 * sr)); e = 10 * np.log10(np.convolve(m**2, np.ones(n) / n, 'same') + 1e-20)
    pk = e.max(); lag = int(.005 * sr); out = []; i = lag
    while i < len(e):
        if e[i] >= pk - within_db and e[i] - e[i - lag] >= rise_db:
            out.append(i - lag + int(np.argmax(np.diff(e[i - lag:i + 1])))); i += int(.02 * sr); continue
        i += 1
    ip = int(np.argmax(e)); prior = [o for o in out if o <= ip]
    return [1000 * o / sr for o in out], 1000 * (prior[-1] if prior else (out[0] if out else 0)) / sr


def loop_seam(x, sr):
    """Loop seam (brief 6.4) -> (jump, level). Pass: jump <= 1.0 and level <= 1.0 dB."""
    X = x if np.asarray(x).ndim == 2 else np.asarray(x)[:, None]; worst = (0.0, -99.0)
    for c in range(X.shape[1]):
        m = X[:, c]; ref = np.percentile(np.abs(np.diff(m, 2)), 99.9) + 1e-12
        jump = np.abs(np.diff(np.concatenate([m[-2:], m[:2]]), 2)).max() / ref
        n = int(.05 * sr); k = len(m) // n; lv = 10 * np.log10(np.mean(m[:k*n].reshape(k, n)**2, 1) + 1e-12)
        step = abs(10 * np.log10((np.mean(m[-n:]**2) + 1e-12) / (np.mean(m[:n]**2) + 1e-12)))
        worst = (max(worst[0], jump), max(worst[1], step - np.percentile(np.abs(np.diff(lv)), 99)))
    return float(worst[0]), float(worst[1])


def xcorr(a, b):
    """Max of the normalised cross-correlation over all lags (variants must be <= 0.90; >= 0.98
    means one file reused)."""
    a = _mono(a); b = _mono(b)
    a = a - a.mean(); b = b - b.mean()
    n = len(a) + len(b) - 1
    N = 1 << (n - 1).bit_length()
    c = np.fft.irfft(np.fft.rfft(a, N) * np.conj(np.fft.rfft(b, N)), N)
    return float(np.max(np.abs(c)) / (np.sqrt(np.sum(a * a) * np.sum(b * b)) + 1e-20))


def metrics(src, sr=None, store=None):
    """Everything the brief measures, for a path, an array (with sr) or (array, sr).
    The 6.1 keys are computed by measure() exactly; see the module doc for the extras."""
    x, sr = _src(src, sr)
    r = measure(x, sr, store)
    m = x.mean(1)
    r["sr"] = sr
    r["I_padded"] = len(x) < int(.5 * sr)
    r["short_term_max"] = r["Mmax"]
    r["st3_max"] = st3_max(x, sr)
    xt = tv(x, sr)
    r["D_M"] = r["Mmax"] - mmax(xt, sr)
    r["D_I"] = r["I"] - integrated(xt, sr)
    r["crest"] = float(20 * np.log10((np.max(np.abs(m)) + 1e-12) / (np.sqrt(np.mean(m ** 2)) + 1e-12)))
    on, main = onsets(m, sr)
    r["onsets_ms"] = on
    r["onset_main_ms"] = main
    k5 = max(1, int(.005 * sr))
    e = 20 * np.log10(np.sqrt(np.convolve(m ** 2, np.ones(k5) / k5, 'same') + 1e-20) + 1e-12)
    ip = int(np.argmax(e))
    i0 = int(main * sr / 1000)
    a3 = np.where(e[i0:ip + 1] > e[ip] - 3)[0] if i0 <= ip else []
    r["attack_hit_ms"] = 1000 * a3[0] / sr if len(a3) else r["attack_ms"]    # no onset before the peak: plain attack
    r["seam_jump"], r["seam_level"] = loop_seam(x, sr) if len(x) > int(.2 * sr) else (float("nan"), float("nan"))
    r["corr"] = float(np.corrcoef(x[:, 0], x[:, 1])[0, 1]) if x.shape[1] == 2 else None
    r["env_range"] = envelope_range(m, sr) if len(m) > 256 else float("nan")
    return r


# ------------------------------------------------------------ the mix rule

_REF = None


def _refs():
    global _REF
    if _REF is None:
        _REF = json.load(open(REF_LEVELS)) if os.path.exists(REF_LEVELS) else {}
    return _REF


REF_ALIAS = {"sfx/step": "sfx/hit"}      # a new sound inherits the reference of the call it takes over
# --- slaughter: the slaughterhouse's sounds (audio/slaughterhouse_el.py) are new; each takes its level from the
# closest existing file (the relative mix is then set by sfx.gd's SLAUGHTER_GROUPS volumes)
for _i in range(6):
    REF_ALIAS["slaughter/squeal_far_%d" % _i] = "mine/howl_%d" % (_i % 4)
for _i in range(4):
    REF_ALIAS.update({"slaughter/grunt_%d" % _i: "zombie/zmoan_%d" % _i, "slaughter/chain_%d" % _i: "mine/creak_%d" % _i,
                      "slaughter/creak_%d" % _i: "mine/creak_%d" % _i, "slaughter/drip_%d" % _i: "mine/drip_%d" % _i,
                      "slaughter/step_tile_%d" % _i: "sfx/hit", "slaughter/step_grate_%d" % _i: "sfx/hit"})
for _i in range(3):
    REF_ALIAS.update({"slaughter/squeal_near_%d" % _i: "zombie/zshriek_%d" % _i,      # (one reference per group where
                      "slaughter/machine_%d" % _i: "ambience/clank_0",                 # the references span > 2 dB)
                      "slaughter/ice_%d" % _i: "mine/pebble_2"})
REF_ALIAS.update({"slaughter/bed_loop": "mine/wind_loop", "slaughter/flies_swarm_loop": "sfx/flies",
                  "slaughter/lamp_buzz_loop": "sfx/flies", "slaughter/flies_loop": "sfx/flies"})   # (flies_loop: the carcass flies, slaughterhouse_el.py)
# --- /slaughter


def _relkey(rel):
    rel = rel.replace("\\", "/")
    return (rel[:-4] if rel.endswith((".ogg", ".wav")) else rel) + ".ogg"


def ref(rel):
    """The snapshot entry (ps2_ref_levels.json) of the file `rel` replaces, or None. Randomizer
    variants ("sfx/hit_1") fall back to their base sound; REF_ALIAS maps new names."""
    R = _refs()
    k = _relkey(rel)
    if k in R:
        return R[k]
    base = k[:-4]
    if base in REF_ALIAS:
        return R.get(REF_ALIAS[base] + ".ogg")
    import re
    mm = re.match(r"^(sfx/[a-z]+)_\d+$", base)
    if mm and mm.group(1) + ".ogg" in R:
        return R[mm.group(1) + ".ogg"]
    return None


def target(rel):
    """The mix-rule target for rel (brief 3): {cls, metric ('Mmax' or 'I'), e1, L_ref, D_ref,
    Lbar_ref, peak_ref, tol_db (1.5)}."""
    r = ref(rel)
    if r is None:
        raise KeyError("no reference level for %s" % rel)
    cls = r["cls"]
    return {"cls": cls, "metric": "Mmax" if cls == "M" else "I", "e1": bool(r["e1"]), "L_ref": r["L"],
            "D_ref": r["D"], "Lbar_ref": r["Lbar"], "peak_ref": r["peak"], "ch_ref": int(r.get("ch", 1)), "tol_db": 1.5}


MONO_DB = 10 * math.log10(2)       # Godot plays a mono stream at full level on BOTH channels (Ogg and WAV)


def judge_level(x32, rel, sr=OUT_RATE):
    """Mix-rule verdict for a MASTERED signal (brief 3): dict with L, D, Lbar, the target, the miss (dB)
    and pass flags: level_ok (|miss| <= 1.5) and peak_ok (peak <= -0.1 dBFS and, class M, inside the
    peak window [peak_ref - 1.5 - E1drop, peak_ref + 1.5]).
    Channels: Godot plays a mono file on both speakers at full level, so a mono file measures 3.01 dB
    under a stereo file that plays exactly as loud; when the new file and its reference differ in
    channel count, the mono side is credited +3.01 dB (chan_db)."""
    t = target(rel)
    X = _2d(x32)
    L, D, Lbar = loudness(X, sr, t["cls"])
    ch = X.shape[1]
    chan_db = MONO_DB if (ch == 1 and t["ch_ref"] == 2) else (-MONO_DB if (ch == 2 and t["ch_ref"] == 1) else 0.0)
    miss = (Lbar + chan_db - t["Lbar_ref"]) if t["e1"] else (L + chan_db - t["L_ref"])
    pk = peak_db(X)
    out = dict(t, L=L, D=D, Lbar=Lbar, ch=ch, chan_db=chan_db, miss_db=miss, level_ok=abs(miss) <= 1.5, peak=pk)
    if t["cls"] == "M":
        e1drop = max(0.0, (t["D_ref"] - D) / 2) if t["e1"] else 0.0
        lo, hi = t["peak_ref"] - 1.5 - e1drop, min(-0.1, t["peak_ref"] + 1.5)
        out.update(peak_lo=lo, peak_hi=hi, peak_ok=(pk <= -0.1) and (lo <= pk <= t["peak_ref"] + 1.5))
    else:
        out.update(peak_ok=pk <= -0.1)
    return out


def match_ref(x, sr, rel, ceiling_db=-0.3, limit_ok=True, iters=6, tol_db=0.2, store=None, loop=None, exact=True):
    """Scale x (and limit it if the gain would push the peak over ceiling_db) so that its MASTERED
    preview meets the mix rule for rel: Mmax (class M) or integrated loudness (I/L) equal to the
    reference's, or for E1 files Lbar equal to Lbar_ref. Returns (y, report): the best iteration,
    report = judge_level() of its preview plus 'gain_db' and 'limited'. Write y with write(..., q=6)
    (the default) so the exact preview matches what ps2.py will master. The peak window (class M)
    is reported, not enforced: if it fails, change the sound's crest, not the level."""
    target(rel)
    y = np.asarray(x, float)
    x0 = y
    total = 0.0
    limited = False
    best = None
    for _ in range(iters):
        p, psr = preview(y, sr, rel, store=store, loop=loop, exact=exact)
        rep = judge_level(p, rel, psr)
        rep.update(gain_db=total, limited=limited)
        if best is None or abs(rep["miss_db"]) < abs(best[1]["miss_db"]):
            best = (y, rep)
        if abs(rep["miss_db"]) <= tol_db:
            break
        step = -rep["miss_db"]
        y = gain(y, step)
        total += step
        if peak_db(y) > ceiling_db + 1e-6:
            if not limit_ok:
                warnings.warn("match_ref %s: needs %.1f dB more than the ceiling allows" % (rel, peak_db(y) - ceiling_db))
                y = normalize(y, ceiling_db)
            else:
                y = limit(y, sr, ceiling_db)
                limited = True
    y, rep = best
    if rep["limited"]:
        # how much the limiter took off the peaks, re plain gain
        gr = peak_db(x0) + rep["gain_db"] - peak_db(y)
        rep["limit_gr_db"] = gr
        if gr > 3:
            warnings.warn("match_ref %s: the limiter took %.1f dB off the peaks to reach the level: the crest "
                          "changed and the tail rose by as much re the peak; re-check crest100 and end (finish() "
                          "again), or give the sound a denser body instead" % (rel, gr))
    return y, rep


# ------------------------------------------------------------ the era

def _store(store_or_rel):
    if isinstance(store_or_rel, (int, float, np.integer)):
        return int(store_or_rel)
    s = ps2.store_for(store_or_rel)
    if s is None:
        raise ValueError("%s is never mastered" % store_or_rel)
    return s


def era(x, sr, store_or_rel, back=True):
    """The era's sample-rate ceiling, baked into a render before the final VAG mastering: low-pass at
    0.45 x store (8th-order Butterworth, zero phase, as ps2.py) and resample to store; back=True
    resamples back to sr (same length), so the generator still writes a 44.1/48 kHz file."""
    st = _store(store_or_rel)
    X = _2d(x)
    X = np.stack([ps2._bandlimit(X[:, c], sr, st) for c in range(X.shape[1])], 1)
    Y = resample(X, sr, st)
    if back:
        Y = pad(resample(Y, st, sr), len(X))
        Y = np.stack([ps2._bandlimit(Y[:, c], sr, st) for c in range(Y.shape[1])], 1)   # no resampling images
        return _back(Y, x)
    return _back(Y, x), st                      # back=False: (y at store, store)


def roundtrip(x, sr, q=6):
    """x through the Ogg Vorbis encode/decode that write() applies to a render (q as write())."""
    import soundfile as sf
    fd, tmp = tempfile.mkstemp(suffix=".ogg", dir=_tmpdir())
    os.close(fd)
    try:
        ps2.write_ogg(tmp, _2d(x), int(sr), quality=q)
        y, _ = sf.read(tmp, always_2d=True, dtype="float64")
    finally:
        os.remove(tmp)
    return _back(y, x)


def preview(x, sr, rel=None, store=None, loop=None, exact=True):
    """What the game will play. exact=True (default) runs the real path: the render encoded as
    write() does (Ogg q6), mastered by ps2.master (store-rate band-limit, VAG at store, Gaussian
    droop, 32 kHz, normalised to the pre-master peak, final Ogg with its decoded peak held at or
    below -0.1 dBFS), decoded: what ps2.py will make of the written file, sample for sample.
    (ps2.py normalises to the peak, and VAG noise on a transient's peak moves the mastered
    loudness by up to ~0.4 dB for tiny input changes; exact previews make that predictable.)
    exact=False: the chain in memory only, no Vorbis (faster, for quick looks). -> (y, 32000)."""
    x = np.asarray(x, float)
    if not exact:
        return ps2.master_array(x, sr, rel=rel, store=store, loop=loop)
    import soundfile as sf
    d = tempfile.mkdtemp(dir=_tmpdir())
    try:
        a, b = os.path.join(d, "render.ogg"), os.path.join(d, "mastered.ogg")
        ps2.write_ogg(a, _2d(x), int(sr), quality=6)
        ps2.master(a, rel=rel or "x/preview.ogg", out=b, store=store if store is not None else (None if rel else ps2.RATE),
                   loop=loop)
        y, r = sf.read(b, always_2d=True, dtype="float64")
    finally:
        for f in os.listdir(d):
            os.remove(os.path.join(d, f))
        os.rmdir(d)
    return _back(y, x), r


def master_copy(src, dst, rel=None):
    """ps2.master() to a copy (the real thing, with Vorbis): master_copy(new_render, scratch_copy)."""
    os.makedirs(os.path.dirname(os.path.abspath(dst)), exist_ok=True)
    return ps2.master(src, rel=rel, out=dst)


# ------------------------------------------------------------ sources and credits

_SOURCES = None


def sources(category=None):
    """All entries of lib/sources.json (125 recordings + 270 auto-cuts), or one category's."""
    global _SOURCES
    if _SOURCES is None:
        _SOURCES = json.load(open(os.path.join(LIB, "sources.json")))
    return [e for e in _SOURCES if category is None or e.get("category") == category]


def source_info(name):
    """Find a source entry: exact lib path ("guns/cuts/x_cut02.wav", .wav optional), a basename, or a
    unique substring. Raises with the candidates when ambiguous."""
    S = sources()
    nm = name[:-4] if name.endswith(".wav") else name
    for e in S:
        if e["file"][:-4] == nm:
            return e
    base = [e for e in S if os.path.basename(e["file"])[:-4] == os.path.basename(nm)]
    if len(base) == 1:
        return base[0]
    sub = [e for e in S if nm in e["file"]]
    if len(sub) == 1:
        return sub[0]
    if not sub and not base:
        raise KeyError("no source matches %r" % name)
    raise KeyError("%r is ambiguous: %s" % (name, ", ".join(e["file"] for e in (base or sub)[:12])))


def _flags(e):
    notes = " ".join(str(e.get(k, "")) for k in ("quality_note", "source_note", "description")).lower()
    out = []
    if "music" in notes or " bed" in notes or "bed " in notes:
        out.append("music/bed under parts of it: use only isolated stretches where nothing else sounds (brief 5)")
    if (e.get("clip_frac") or 0) > 0.001 or "clip" in (e.get("quality_note") or "").lower():
        out.append("clipped peaks (clip_frac %.4f): avoid for clean layers" % (e.get("clip_frac") or 0))
    return out


def load(name, start=None, end=None, sr=None, mono=True, quiet=False):
    """Load a lib recording (or a stretch of it, start/end in s) -> (x, sr, entry). Resampled to sr if
    given. Refuses licences outside PD/CC0/CC BY; warns about flagged sources."""
    e = source_info(name)
    if e["licence"] not in ALLOWED_LICENCES:
        raise ValueError("%s: licence %r is not allowed" % (e["file"], e["licence"]))
    if not quiet:
        for f in _flags(e):
            warnings.warn("%s: %s" % (e["file"], f))
    x, r = read(os.path.join(LIB, e["file"]), mono=mono)
    if start is not None or end is not None:
        i0 = n_(start or 0.0, r)
        i1 = n_(end, r) if end is not None else len(x)
        x = x[i0:i1]
    if sr and sr != r:
        x = resample(x, r, sr)
        r = sr
    return x, r, e


def title_of(e):
    """The Commons file title from an entry's page URL ("File:American_Crow.ogg" -> "American Crow.ogg")."""
    from urllib.parse import unquote
    p = e.get("page", "")
    t = unquote(p.rsplit("/", 1)[-1])
    if t.startswith("File:"):
        t = t[5:]
    return t.replace("_", " ")


class Credits:
    """Every lib source a generator uses, written to audio/credits/<generator>.json (brief 5).

        cr = Credits("sfx_world")
        x, sr, e = cr.load("impacts/watermelon_smash", output="audio/sfx/hit.ogg", use="squelch layer")
        cr.use("audio/sfx/hit_1.ogg", "impacts/watermelon_smash", "squelch layer, pitched -10 %")
        cr.dump()
    """

    def __init__(self, generator):
        self.generator = generator
        self.entries = []

    def use(self, output, name, use):
        e = source_info(name)
        if e["licence"] not in ALLOWED_LICENCES:
            raise ValueError("%s: licence %r is not allowed" % (e["file"], e["licence"]))
        out = os.path.abspath(output) if os.path.isabs(output) else output
        if os.path.isabs(out) and out.startswith(PROJECT + os.sep):
            out = os.path.relpath(out, PROJECT)
        rec = {"output": out.replace(os.sep, "/"), "source": e["file"], "title": title_of(e),
               "author": e.get("author", ""), "licence": e["licence"], "page": e.get("page", ""), "use": use}
        if e.get("derived_from"):
            rec["derived_from"] = e["derived_from"]
            rec["cut_s"] = [e.get("cut_start_s"), e.get("cut_end_s")]
        if rec not in self.entries:
            self.entries.append(rec)
        return e

    def load(self, name, output, use, start=None, end=None, sr=None, mono=True, quiet=False):
        x, r, e = load(name, start, end, sr, mono, quiet)
        self.use(output, name, use + ("" if start is None and end is None else
                                      " (%.3f-%s s of the file)" % (start or 0.0, "%.3f" % end if end is not None else "end")))
        return x, r, e

    def dump(self, path=None):
        path = path or os.path.join(CREDITS_DIR, self.generator + ".json")
        os.makedirs(os.path.dirname(path), exist_ok=True)
        rows = sorted(self.entries, key=lambda r: (r["output"], r["source"], r["use"]))
        with open(path, "w") as f:
            json.dump(rows, f, indent=1)
        return path


# ------------------------------------------------------------ spectrograms

def spectrogram(items, out_png, titles=None, sr=None, fmax=16000, store=None, envelope=True, dpi=80,
                vmin=-110, vmax=-30, groups=None):
    """Render stacked spectrograms (one row per item) with ONE time axis (the longest item) and ONE
    frequency scale (0..fmax), each with its 5 ms RMS envelope (dBFS) beside it, for old-vs-new
    comparisons. items: paths, arrays (with sr=), or (array, sr) tuples. store: a storage rate (or a
    list, one per item) to draw the 0.45 x store ceiling as a dashed line. groups: one label per item;
    items with the same label share a time axis (e.g. each old/new pair), default: all share one.
    Frames ~16 ms (512 points at 32 kHz), 7/8 overlap; colour range vmin..vmax dB (brief 4.3)."""
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    from scipy.signal import spectrogram as _spg
    if not isinstance(items, (list, tuple)) or (isinstance(items, tuple) and len(items) == 2 and np.ndim(items[1]) == 0
                                                and not isinstance(items[0], str)):
        items = [items]
    data = []
    for i, it in enumerate(items):
        x, r = _src(it, sr)
        data.append((x.mean(1), r))
    if titles is None:
        titles = [(it if isinstance(it, str) else "item %d" % i) for i, it in enumerate(items)]
        titles = [("/".join(t.split("/")[-2:]) if "/" in t else t) for t in titles]
    stores = store if isinstance(store, (list, tuple)) else [store] * len(data)
    groups = groups or [0] * len(data)
    Tg = {}
    for (m, r), gid in zip(data, groups):
        Tg[gid] = max(Tg.get(gid, 0.0), len(m) / r)
    rows = len(data)
    fig, axs = plt.subplots(rows, 2 if envelope else 1, figsize=(14, 2.2 * rows + 0.4), squeeze=False,
                            gridspec_kw={'width_ratios': [3.2, 1]} if envelope else None)
    for k, ((m, r), ttl) in enumerate(zip(data, titles)):
        T = Tg[groups[k]]
        nps = int(round(0.016 * r))
        h = nps // 2                                   # centre the frames: the image spans 0..duration
        f, t, S = _spg(np.concatenate([np.zeros(h), m, np.zeros(h)]), r, nperseg=nps, noverlap=nps * 7 // 8)
        t = t - h / r
        ax = axs[k][0]
        ax.pcolormesh(t, f, 10 * np.log10(S + 1e-15), vmin=vmin, vmax=vmax, shading="auto", cmap="magma")
        ax.set_ylim(0, fmax)
        ax.set_xlim(0, T)
        if stores[k]:
            ax.axhline(0.45 * stores[k], color="c", ls="--", lw=0.7)
        ax.set_title("%s   (%d Hz, %.2f s)" % (ttl, r, len(m) / r), fontsize=8, loc="left")
        ax.set_ylabel("Hz", fontsize=7)
        ax.tick_params(labelsize=7)
        if k == rows - 1:
            ax.set_xlabel("s", fontsize=7)
        if envelope:
            k5 = max(1, int(.005 * r))
            e = 20 * np.log10(np.sqrt(np.convolve(m ** 2, np.ones(k5) / k5, "same")) + 1e-9)
            ax2 = axs[k][1]
            ax2.plot(np.arange(len(e)) / r, e, lw=0.6)
            ax2.set_ylim(-90, 0)
            ax2.set_xlim(0, T)
            ax2.grid(alpha=0.3)
            ax2.tick_params(labelsize=7)
            ax2.set_title("5 ms RMS, dBFS", fontsize=8)
    plt.tight_layout()
    os.makedirs(os.path.dirname(os.path.abspath(out_png)), exist_ok=True)
    plt.savefig(out_png, dpi=dpi)
    plt.close(fig)
    return out_png
