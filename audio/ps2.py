#!/usr/bin/env python3
"""
PS2 mastering: puts every sound file in the game through what a PS2 would have
done to it. This is the ONE final mastering step: generators write unmastered
files (44.1 or 48 kHz float renders, encoded as .ogg) and this script turns
each into what the game plays. (The SPU2's hardware reverb is done live, per
map, in sfx.gd; the Helios firing sound, audio/laser/*, is never touched.)

The chain, per file and per channel (brief.md 1.1 / 6.3):
  1. anti-alias: 8th-order Butterworth low-pass at 0.45 x store (zero phase,
     the brief's 6.3 code) plus a linear-phase FIR so the band is >= 60 dB
     down by 0.5 x store, as the brief's spec asks (6.3 alone: ~21 dB)
  2. resample to the file's STORAGE RATE `store` (the rate the SPU2 sample
     would have been stored at: 11025..32000 Hz, table STORE below)
  3. VAG round trip at `store`: the SPU2's 4-bit ADPCM (blocks of 28 samples,
     five predictor filters and a shift per block), vag() below
  4. the SPU's 4-point Gaussian interpolation droop: FIR GAUSS at `store`
  5. resample to the 32 kHz container (the same FIR removes the resampler's
     images above 0.5 x store: with a plain 2x upsample, 16 kHz -> 32 kHz,
     resample_poly's short filter leaves them at only -45..-50 dB), normalise
     to the pre-master peak, and write the file the game loads (game_ext):
       - one-shots: 16-bit PCM .wav (write_wav), imported uncompressed. Godot
         sets up a Vorbis decoder (its codebooks) on the main thread for every
         play of an Ogg, ~0.35-0.5 ms each, and a shotgun frame plays ~28
         sounds; a PCM play costs ~0.3 us. (Godot's other WAV modes were
         measured too: QOA and IMA-ADPCM are as cheap to start but add their
         own coding noise on top of the VAG grit, 21-36 dB SNR on the guns
         and hits, so they are not used.) RAM: ~64 kB per second of mono.
       - loops, and the files other scripts load by an .ogg path (OGG below):
         Ogg Vorbis q6; if the decoded Ogg would peak above -0.1 dBFS (Vorbis
         overshoots sharp transients by up to ~0.5 dB) the level is trimmed
         by the excess and it is re-encoded (write_safe)
     Either way the file never peaks above -0.1 dBFS. When the container
     changes (a render's name.ogg mastered to name.wav), the source and its
     .import are removed, so each sound is imported once.
  Loop files (LOOPS) are processed cyclically (wrap-padded with their own end
  and start, VAG pre-rolled with the loop's end) so the seam stays seamless;
  their length should be a multiple of 40 ms (an integer number of samples at
  every rate in the chain).

API (other scripts import these):
  vag(x)                        4-bit ADPCM round trip, float in/out (-1..1)
  store_for(rel)                storage rate for "<folder>/<name>[.ogg]" (None for laser/*)
  is_loop(rel)                  True for the loop files
  game_ext(rel)                 ".wav" or ".ogg": the container the game loads that file as
  rel_of(path)                  "<folder>/<name>.ogg" for a path (parent folder + file name)
  ps2_chain(x, sr, store, loop=False, out=32000)   one channel, in memory -> 32 kHz array
  master_array(x, sr, rel=None, store=None, loop=None) -> (y (n,) or (n,ch), 32000)
  master(path, rel=None, out=None, store=None, loop=None)
                                master one file: in place (default: written as
                                <name><game_ext>, the source removed if that is
                                another file) or to `out` (a copy to judge:
                                master(src, out=copy); its extension picks the
                                container). `rel` names the game file it is
                                (needed when the path is not
                                audio/<folder>/<name>.ogg, e.g. a scratch copy).
                                Returns a dict (rel, store, loop, sr_in, ch,
                                peak_trim_db, path).
  write_safe(path, y, sr)       Ogg q6 whose decoded peak is <= PEAK_MAX (-0.1 dBFS)
  write_wav(path, y, sr)        16-bit PCM .wav whose peak is <= PEAK_MAX, and its .import
  python3 ps2.py [dirs or files...] [--dry]
                                master every .ogg/.wav under the given audio
                                folders (default: all of DIRS). A manifest
                                (ps2_manifest.json) remembers what has been
                                mastered (size and mtime after mastering, and
                                the store rate used), so a file is only mastered
                                once; re-run after regenerating anything. A file
                                mastered before in the other container (the
                                one-shots were 32 kHz Ogg until Nov 2026) is not
                                mastered again: its decoded samples are rewritten
                                in the container game_ext names (convert).
                                --dry lists what would be mastered and how.
"""
import fnmatch
import json
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np
from scipy.signal import resample_poly, lfilter, butter, sosfiltfilt

HERE = os.path.dirname(os.path.abspath(__file__))
MANIFEST = os.path.join(HERE, "ps2_manifest.json")
DIRS = ["guns", "reload", "zombie", "screams", "ambience", "forest", "factory", "mine", "sfx", "flamer", "lich", "helios", "slaughter"]  # --- lich; helios: the Helios's sub layer (helios_sub.py); slaughter: the slaughterhouse (slaughterhouse_el.py)
NEVER = ["laser/*"]          # the Helios firing sound (and radiation.gd's hum): never re-mastered
RATE = 32000                 # the container rate of every mastered file
CHAIN_VERSION = 2            # 1: VAG at 32 kHz (before the remake); 2: storage-rate chain

# Storage rate per file (brief.md table 1.1). First match wins; patterns are
# fnmatch globs on "<folder>/<name>" (no extension).
STORE = [
    ("laser/*", None),
    ("guns/*", 24000),
    ("reload/sawbow_fire", 24000),
    ("reload/*", 22050),                 # every other reload event, incl. sawbow_whirr/cut/clang
    ("sfx/explosion", 22050),
    ("sfx/click", 32000), ("sfx/good", 32000), ("sfx/perfect", 32000), ("sfx/buy", 32000),
    ("sfx/click_*", 32000), ("sfx/good_*", 32000), ("sfx/perfect_*", 32000), ("sfx/buy_*", 32000),
    ("sfx/wave", 32000), ("sfx/clear", 32000),
    ("sfx/flies", 16000),
    ("sfx/*", 22050),                    # empty pump shell reload hit headshot swipe hurt build break door bad wind embers step
    ("zombie/*", 22050),
    ("screams/*", 16000),
    ("ambience/furnace_loop", 16000),
    ("ambience/strain_*", 16000),
    ("ambience/*", 22050),               # grind_*, clank_*
    ("factory/blast_hum", 16000),
    ("factory/crucible", 16000),
    ("factory/*", 22050),                # factory_loop, steam_*
    ("forest/forest_wind", 32000),
    ("forest/creak_*", 16000),
    ("forest/*", 22050),                 # gust_*, crow_*
    ("mine/rockfall_far_*", 11025),
    ("mine/howl_*", 16000), ("mine/creak_*", 16000), ("mine/whisper_*", 16000),
    ("mine/*", 22050),                   # wind_loop, drip_*, pebble_*, rockfall_near_*
    ("helios/*", 16000),                # the Helios's sub roar layer (audio/helios_sub.py): all under ~900 Hz
    ("flamer/flamer_ignite", 32000),     # the Brazier's start-up: a hero exception (its metal sizzle reaches 13 kHz as the
                                         # reference start-up's; flamer.py REASONS["flamer_ignite store"])
    ("flamer/*", 24000),                 # THE BRAZIER flamethrower (audio/flamer.py): hero sounds, like the guns
    ("slaughter/squeal_near_*", 22050),  # the slaughterhouse (audio/slaughterhouse_el.py): the near squeal keeps its edge
    ("slaughter/squeal_*", 16000), ("slaughter/grunt_*", 16000), ("slaughter/creak_*", 16000),
    ("slaughter/flies_swarm_loop", 16000), ("slaughter/flies_loop", 16000), ("slaughter/lamp_buzz_loop", 16000),
    ("slaughter/*", 22050),              # bed_loop, chain_*, drip_*, machine_*, ice_*, step_tile_*, step_grate_*
    ("*", 32000),                        # anything else: the old behaviour (32 kHz)
]

# Files Godot loops (loop = true): processed cyclically.
LOOPS = {"sfx/wind", "sfx/embers", "sfx/flies", "ambience/furnace_loop", "factory/factory_loop",
         "factory/blast_hum", "factory/crucible", "forest/forest_wind", "mine/wind_loop", "reload/sawbow_whirr",
         "flamer/flamer_loop", "flamer/flamer_ghosts", "helios/helios_sub_loop",
         "slaughter/bed_loop", "slaughter/flies_swarm_loop", "slaughter/flies_loop", "slaughter/lamp_buzz_loop"}   # (flamer_ghosts: the Brazier's 28 s ghost layer, stereo)

# The container the game loads (game_ext): one-shots are 16-bit PCM .wav (no decoder to set up when
# they play: see the chain, step 5). Ogg stays for the loops (long, and each started once) and for the
# files their own scripts load by an .ogg path: the Helios's (sfx.gd; never mastered anyway). The menu
# screams (menu_scene.gd), the Brazier's one-shots (flamer.py, its reload; flamer_loop is a loop) and
# the Lich's (lich_sfx.gd) load .wav first since Nov 2026. fnmatch globs on "<folder>/<name>".
OGG = ["laser/*"]

GAUSS = [0.1467, 0.7008, 0.1487]       # SPU Gaussian interpolation, phase-0 taps

# VAG predictor filters (the SPU2's five)
FILT = [(0.0, 0.0), (60 / 64, 0.0), (115 / 64, -52 / 64), (98 / 64, -55 / 64), (122 / 64, -60 / 64)]


def vag(x):
    """4-bit ADPCM round trip, VAG-style: per 28-sample block choose the filter
    whose prediction error is smallest, a shift that fits it in 4 bits, then
    decode (closed loop, as the encoder tracks the decoder)."""
    x = np.clip(x, -1.0, 1.0) * 32767.0
    n = len(x)
    out = np.zeros(n)
    h1 = h2 = 0.0
    for b0 in range(0, n, 28):
        blk = x[b0:b0 + 28]
        # pick the filter (open loop, on the source: cheap and close enough)
        prev = np.concatenate([[x[b0 - 2] if b0 >= 2 else 0.0, x[b0 - 1] if b0 >= 1 else 0.0], blk])
        best = 0
        best_e = 1e18
        for f, (c1, c2) in enumerate(FILT):
            e = blk - c1 * prev[1:-1] - c2 * prev[:-2]
            m = np.max(np.abs(e)) if len(e) else 0.0
            if m < best_e:
                best_e = m
                best = f
        c1, c2 = FILT[best]
        # shift so the largest residual fits a signed nibble (-8..7)
        shift = 0
        while shift < 12 and best_e > 7 * (1 << shift):
            shift += 1
        step = float(1 << shift)
        for i in range(len(blk)):
            pred = c1 * h1 + c2 * h2
            q = int(round((blk[i] - pred) / step))
            q = -8 if q < -8 else (7 if q > 7 else q)
            y = pred + q * step
            y = -32768.0 if y < -32768.0 else (32767.0 if y > 32767.0 else y)
            out[b0 + i] = y
            h2 = h1
            h1 = y
    return out / 32767.0


# ------------------------------------------------------------ the per-file table

def _key(rel):
    rel = rel.replace("\\", "/")
    return rel[:-4] if rel.endswith((".ogg", ".wav")) else rel


def store_for(rel):
    """Storage rate (Hz) for a game file "<folder>/<name>[.ogg]"; None = never master (laser/*)."""
    k = _key(rel)
    for pat, st in STORE:
        if fnmatch.fnmatchcase(k, pat):
            return st
    return RATE


def is_loop(rel):
    return _key(rel) in LOOPS


def is_never(rel):
    k = _key(rel)
    return any(fnmatch.fnmatchcase(k, p) for p in NEVER)


def game_ext(rel):
    """".ogg" for the loops and the OGG files, ".wav" (16-bit PCM) for every other one-shot."""
    k = _key(rel)
    if k in LOOPS or any(fnmatch.fnmatchcase(k, p) for p in OGG):
        return ".ogg"
    return ".wav"


def rel_of(path):
    """The game file a path stands for: "<parent folder>/<file stem>.ogg"."""
    p = os.path.abspath(path)
    stem = os.path.splitext(os.path.basename(p))[0]
    return os.path.basename(os.path.dirname(p)) + "/" + stem + ".ogg"


# ------------------------------------------------------------ the chain (brief 6.3)

def _rs(x, a, b):
    if a == b:
        return np.asarray(x, float)
    g = np.gcd(int(a), int(b))
    return resample_poly(x, int(b) // g, int(a) // g, window=('kaiser', 8.0))


def _fir_stop(x, sr, store):
    """Linear-phase Kaiser FIR at rate sr: flat (< 0.01 dB) to 0.45 x store, >= 65 dB down from
    0.5 x store. No-op when 0.5 x store is at or above sr/2. Zero phase (centred), no delay."""
    if 0.5 * store >= sr / 2:
        return np.asarray(x, float)
    from scipy.signal import firwin, kaiserord, oaconvolve
    n, beta = kaiserord(65.0, 0.05 * store / (0.5 * sr))
    n |= 1
    h = firwin(n, 0.475 * store, window=('kaiser', beta), fs=sr)
    return oaconvolve(np.asarray(x, float), h, mode='same')


def _bandlimit(x, sr, store):
    """Step 2's anti-alias filter: the brief's 6.3 code (8th-order Butterworth at 0.45 x store, zero
    phase) is only ~21 dB down at 0.5 x store, short of the brief's own spec (>= 60 dB down by
    0.5 x store), so the linear-phase FIR _fir_stop follows it."""
    if 0.45 * store >= sr / 2:
        return np.asarray(x, float)
    x = sosfiltfilt(butter(8, 0.45 * store, 'lowpass', fs=sr, output='sos'), x)
    return _fir_stop(x, sr, store)


def ps2_chain(x, sr, store, loop=False, out=RATE):
    """One channel through the chain; returns the 32 kHz (out) array, normalised to the input peak."""
    x = np.asarray(x, float)
    pk = np.max(np.abs(x)) + 1e-12
    P = round(.2 * sr)                                # 200 ms wrap-pad for loops
    if loop:
        x = np.concatenate([x[-P:], x, x[:P]])
    x = _bandlimit(x, sr, store)
    y = _rs(x, sr, store)
    if not loop:
        y = _fir_stop(_rs(lfilter(GAUSS, [1.0], vag(y)), store, out), out, store)
    else:                                             # cyclic: cut the core, VAG with pre-roll, cyclic FIR, wrap-pad again
        q = round(.2 * store)
        n = round((len(x) - 2 * P) * store / sr)
        c = y[q:q + n]
        v = vag(np.concatenate([c[-q:], c]))[q:]      # predictor history at the start = the loop's own end
        v = lfilter(GAUSS, [1.0], np.concatenate([v[-2:], v]))[2:]
        z = _fir_stop(_rs(np.concatenate([v[-q:], v, v[:q]]), store, out), out, store)
        q2 = round(.2 * out)
        y = z[q2:q2 + round(n * out / store)]
    return y * pk / (np.max(np.abs(y)) + 1e-12)


def master_array(x, sr, rel=None, store=None, loop=None):
    """In-memory master: x (n,) or (n, ch) at sr -> (y, 32000), same shape kind."""
    if store is None:
        store = store_for(rel) if rel else RATE
    if store is None:
        raise ValueError("%s is never mastered (laser/*)" % rel)
    if loop is None:
        loop = is_loop(rel) if rel else False
    x = np.asarray(x, float)
    if x.ndim == 1:
        return ps2_chain(x, sr, store, loop), RATE
    chans = [ps2_chain(x[:, c], sr, store, loop) for c in range(x.shape[1])]
    n = min(len(c) for c in chans)
    return np.stack([c[:n] for c in chans], 1), RATE


# ------------------------------------------------------------ file I/O

def _read(path):
    """(n, ch) float64 and sr. soundfile decodes Ogg Vorbis sample-exactly (ffmpeg's decoder drops
    128 samples at the end), which matters for loops."""
    import soundfile as sf
    x, sr = sf.read(path, always_2d=True, dtype="float64")
    return x, sr


def read_ogg(path):
    """Mono mix of a file and its rate (kept for old callers)."""
    x, sr = _read(path)
    return x.mean(1), sr


def channels(path):
    r = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "a:0", "-show_entries", "stream=channels",
                        "-of", "csv=p=0", path], capture_output=True, text=True)
    try:
        return int(r.stdout.strip() or "1")
    except ValueError:
        return 1


def write_ogg(path, chans, sr, quality=6):
    """chans: list of float arrays (1 = mono, 2 = stereo), or an (n, ch) array. Ogg Vorbis via ffmpeg."""
    import soundfile as sf
    if isinstance(chans, (list, tuple)):
        n = min(len(c) for c in chans)
        data = np.stack([np.asarray(c, float)[:n] for c in chans], 1)
    else:
        data = np.asarray(chans, float)
        if data.ndim == 1:
            data = data[:, None]
    d = os.path.dirname(os.path.abspath(path))
    # temporaries never end in .ogg/.wav, so nothing (Godot's importer) mistakes them for game files
    fd, tmp = tempfile.mkstemp(suffix=".wav.part", dir=d)
    os.close(fd)
    fd2, tmp_ogg = tempfile.mkstemp(suffix=".ogg.part", dir=d)
    os.close(fd2)
    try:
        sf.write(tmp, np.clip(data, -1, 1).astype(np.float32), sr, format="WAV", subtype="FLOAT")
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "wav", "-i", tmp, "-c:a", "libvorbis",
                        "-q:a", str(quality), "-f", "ogg", tmp_ogg], check=True)
        os.replace(tmp_ogg, path)
    finally:
        for t in (tmp, tmp_ogg):
            if os.path.exists(t):
                os.remove(t)


def _warn_loop_len(rel, n, sr):
    k = n * 25 / sr                       # length in units of 40 ms
    if abs(k - round(k)) > 1e-6:
        print("ps2: warning: loop %s is %.4f s, not a multiple of 40 ms: its seam may drift by a sample" % (rel, n / sr),
              file=sys.stderr)


PEAK_MAX = -0.1     # dBFS: a mastered file (an Ogg as decoded) never peaks above this (brief 3, rule 5)


def write_safe(path, y, sr, quality=6, peak_max=PEAK_MAX):
    """Encode and check the DECODED peak: Vorbis overshoots sharp transients by up to ~0.5 dB, so if
    the decoded file peaks above peak_max the data are scaled down by the excess and re-encoded
    (up to 3 times). Returns the trim applied (dB, <= 0)."""
    import soundfile as sf
    y = np.asarray(y, float)
    trim = 0.0
    for _ in range(4):
        write_ogg(path, y * 10 ** (trim / 20), sr, quality)
        z, _ = sf.read(path, always_2d=True, dtype="float64")
        pk = 20 * np.log10(np.max(np.abs(z)) + 1e-12)
        if pk <= peak_max:
            break
        trim -= (pk - peak_max) + 0.02
    return trim


# Godot's import options for the .wav one-shots, pinned in each <name>.wav.import (ps2.py writes it
# when there is none): the 16-bit PCM exactly as written (Godot's default, compress/mode=2, is QOA),
# never trimmed, normalised, mixed down, resampled or looped
WAV_PARAMS = {"force/8_bit": "false", "force/mono": "false", "force/max_rate": "false", "edit/trim": "false",
              "edit/normalize": "false", "edit/loop_mode": "0", "compress/mode": "0"}


def _wav_import(path):
    imp = path + ".import"
    if not os.path.exists(imp):
        with open(imp, "w") as f:
            f.write('[remap]\n\nimporter="wav"\n\n[params]\n\n' + "".join("%s=%s\n" % kv for kv in WAV_PARAMS.items()))
        return
    lines = open(imp).read().split("\n")
    new = [(ln.split("=", 1)[0] + "=" + WAV_PARAMS[ln.split("=", 1)[0]]) if ln.split("=", 1)[0] in WAV_PARAMS else ln
           for ln in lines]
    if new != lines:
        with open(imp, "w") as f:
            f.write("\n".join(new))


def write_wav(path, y, sr, peak_max=PEAK_MAX):
    """16-bit PCM .wav (scaled by 32768, as Godot reads it back) plus its .import (WAV_PARAMS). If the
    data peak above peak_max they are scaled down to it (rounding can add half a step, ~0.0003 dB).
    Returns the trim applied (dB, <= 0)."""
    import soundfile as sf
    y = np.asarray(y, float)
    if y.ndim == 1:
        y = y[:, None]
    pk = 20 * np.log10(np.max(np.abs(y)) + 1e-12)
    trim = min(0.0, peak_max - pk)
    q = np.clip(np.round(y * 10 ** (trim / 20) * 32768.0), -32768, 32767).astype(np.int16)
    d = os.path.dirname(os.path.abspath(path))
    fd, tmp = tempfile.mkstemp(suffix=".wav.part", dir=d)     # (not a .wav: Godot's importer ignores it)
    os.close(fd)
    try:
        sf.write(tmp, q, sr, format="WAV", subtype="PCM_16")
        os.replace(tmp, path)
    finally:
        if os.path.exists(tmp):
            os.remove(tmp)
    _wav_import(path)
    return trim


def _write(path, y, sr):
    """The container the path's extension names: .wav (16-bit PCM) or else Ogg q6. Returns the trim (dB)."""
    return write_wav(path, y, sr) if path.endswith(".wav") else write_safe(path, y, sr)


def _remove(path):
    """A sound file and its .import (so Godot drops it: one imported file per sound)."""
    for p in (path, path + ".import"):
        if os.path.exists(p):
            os.remove(p)


def convert(path, rel=None):
    """Rewrite an already mastered file in the container game_ext names, without mastering it again:
    its decoded samples as they are (a mastered .ogg one-shot -> the same samples, as Godot's Vorbis
    decoder played them, in 16-bit PCM). The old file and its .import are removed. Returns
    (new path, trim dB), or None when it already is in that container."""
    rel = rel or rel_of(path)
    dst = os.path.splitext(path)[0] + game_ext(rel)
    if os.path.abspath(dst) == os.path.abspath(path):
        return None
    x, sr = _read(path)
    trim = _write(dst, x, sr)
    _remove(path)
    return dst, trim


def master(path, rel=None, out=None, store=None, loop=None):
    """Master one file (any format soundfile reads: .ogg, .wav, .flac) to 32 kHz.
    In place by default, as <name><game_ext(rel)> (a one-shot render name.ogg becomes name.wav, and
    name.ogg and its .import are removed); `out` writes a copy instead, in the container its extension
    names (.wav: 16-bit PCM, anything else: Ogg). `rel` = the game file it is ("guns/pistol_0.ogg"),
    inferred from the path's folder and name when omitted. The result never peaks above PEAK_MAX
    (write_wav / write_safe); when that trims the level, the returned dict says by how much."""
    rel = rel or rel_of(path)
    if is_never(rel):
        print("ps2: %s is never mastered (the Helios firing sound): skipped" % rel, file=sys.stderr)
        return None
    st = store if store is not None else store_for(rel)
    lp = is_loop(rel) if loop is None else loop
    x, sr0 = _read(path)
    if lp:
        _warn_loop_len(rel, len(x), sr0)
    y, sr = master_array(x, sr0, store=st, loop=lp)
    dst = out or os.path.splitext(path)[0] + game_ext(rel)
    trim = _write(dst, y, sr)
    if out is None and os.path.abspath(dst) != os.path.abspath(path):
        _remove(path)                         # the render it came from: one file per sound
    return {"rel": _key(rel) + (".wav" if dst.endswith(".wav") else ".ogg"), "store": st, "loop": bool(lp),
            "sr_in": sr0, "ch": x.shape[1], "peak_trim_db": round(trim, 3), "path": dst}


def _sig(p):
    st = os.stat(p)
    return "%d:%d" % (st.st_size, int(st.st_mtime))


def _done(entry, sig):
    if isinstance(entry, dict):
        return entry.get("sig") == sig
    return entry == sig                      # old manifest: "size:mtime"


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    dry = "--dry" in sys.argv
    man = json.load(open(MANIFEST)) if os.path.exists(MANIFEST) else {}
    man = {k: v for k, v in man.items() if os.path.exists(os.path.join(HERE, k))}   # forget deleted files
    todo = []
    for d in (args or DIRS):
        full = d if os.path.isabs(d) else os.path.join(HERE, d)
        if os.path.isfile(full):
            todo.append(full)
            continue
        if not os.path.isdir(full):
            continue
        todo += [os.path.join(full, f) for f in sorted(os.listdir(full))
                 if f.endswith((".ogg", ".wav")) and not f.startswith("_tmp_")]   # (reloads.py renders through _tmp_*.wav)
    done = conv = 0
    for p in todo:
        if not os.path.exists(p):
            continue                          # removed earlier in this run
        rel = os.path.relpath(p, HERE).replace(os.sep, "/")
        if is_never(rel):
            continue
        want = game_ext(rel)
        if _done(man.get(rel), _sig(p)):
            if p.endswith(want):
                continue
            # mastered before, in the other container: the same samples in the right one, not mastered twice
            if dry:
                print("would convert %-39s -> %s" % (rel, want))
                continue
            dst, _ = convert(p, rel)
            e = man.pop(rel)
            e = dict(e) if isinstance(e, dict) else {"store": store_for(rel), "loop": is_loop(rel), "chain": CHAIN_VERSION}
            e["sig"] = _sig(dst)
            e["via"] = rel[-3:]               # it went through that container first ("ogg": Vorbis q6)
            man[_key(rel) + want] = e
            conv += 1
            continue
        if dry:
            print("would master %-40s store %5d Hz%s -> %s" % (rel, store_for(rel), "  (loop, cyclic)" if is_loop(rel) else "", want))
            continue
        info = master(p, rel=rel)
        man.pop(rel, None)
        man[info["rel"]] = {"sig": _sig(info["path"]), "store": info["store"], "loop": info["loop"], "chain": CHAIN_VERSION}
        done += 1
        if done % 20 == 0:
            print("mastered", done, "...", flush=True)
            json.dump(man, open(MANIFEST, "w"), indent=0)
    if not dry:
        json.dump(man, open(MANIFEST, "w"), indent=0)
        print("mastered %d files to PS2 (storage-rate VAG ADPCM, Gaussian droop, 32 kHz: one-shots 16-bit PCM .wav,"
              " loops Ogg); %d mastered files rewritten in their game container" % (done, conv))


if __name__ == "__main__":
    main()
