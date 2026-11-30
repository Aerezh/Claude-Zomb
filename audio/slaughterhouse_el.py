#!/usr/bin/env python3
"""
The slaughterhouse's sound (THE SLAUGHTERHOUSE map, scripts/maps/slaughterhouse.gd), from ElevenLabs takes,
made oppressive and dread-inducing, in the PS2 style. This replaces audio/slaughterhouse.py (the old
all-synthesis build, kept for reference: running it would overwrite these files).

Sources: audio/slaughter_src/*.mp3, takes generated with ElevenLabs Sound Effects (text-to-sound v3,
eleven_text_to_sound_v3) on the project owner's account, 44.1 kHz stereo MP3 128 kb/s, named
<slot>_<take>.mp3; the exact prompts are in audio/slaughter_src/prompts.json (and the credits). Only the
takes used are kept (the folder has a .gdignore so Godot does not import them). Nothing here calls
ElevenLabs: the script only processes the files.

How the game plays these (scripts/autoload/sfx.gd, unchanged except flies_loop): bed_loop is the map's
bed, non-positional on the dry SFX bus at -8 dB. The one-shots are fired by _slaughter_tick() at random
intervals (SLAUGHTER_GROUPS) and placed in 3D at the map's anchors with area_mask 0. ice_* only in the
freezer. flies_swarm_loop is the voice of the "big" fly spots over the pit; flies_loop (new) the voice of
the other fly spots (carcasses), on this map only; lamp_buzz_loop the pens' failing lamps. step_tile_* /
step_grate_* replace the player's "step" here. Every gameplay sound goes through the "Cave" bus, whose
reverb follows the room the listener is in.

Common processing: ffmpeg decode (gapless) -> mid (L+R)/2 except the bed -> resample to 48 kHz ->
varispeed down (fx.pitch, a sampler/SPU-style rate change: pitch and formants drop together, so a pig
sounds bigger) -> dark EQ (4-8 kHz rolled off before the PS2 band limit) -> per-slot weight (sub,
saturation, a dark baked tail where the take has none) -> trims and natural ends (natural_end(): the
takes stop at their requested length, often mid-event, so a one-shot's dry part dies away exponentially
at its quietest point near the end and a dark SPU tail carries the last 0.25-0.4 s, inside the duration
cap) -> level matched to the old file's reference (ps2fx.match_ref, REF_ALIAS) -> unmastered 48 kHz
renders in audio/slaughter/ (one-shots as .ogg, loops as float .wav); then python3 -B audio/ps2.py
masters each (storage-rate band limit, 4-bit VAG ADPCM, Gaussian droop, 32 kHz;
one-shots become 16-bit .wav, loops stay Ogg and are mastered cyclically). Loops are built periodic: FFT
resampling of whole cycles (scipy.signal.resample) and every filter run under fx.cyclic, lengths a
multiple of 40 ms.

  bed_loop          60.00 s seamless STEREO (store 22050, ref mine/wind_loop). Takes d and c (30 s loops),
                    each varispeeded x0.8909 (-2 st) to 33.674 s, joined [d][c] with 3.674 s equal-power
                    crossfades at both joins (built on the circle). c's broadband impact (out ~36.6 s) ducked
                    6 dB (an identical hit every 60 s would mark the repeat). Take a's groan (15.2-17.4 s),
                    x0.84, LP 1.5 kHz, a dark SPU tail, panned right, laid at 47 s. The low band (< 220 Hz,
                    LR4) breathes: 1.8 dB at 15 s + 1.2 dB at 8.57 s. A beating sub (41.0 + 41.167 Hz, 6 s
                    beat, and 27.5 Hz) at -17 dB re the bed. HP 25 Hz (4th order), LP 3.5 kHz, high shelf
                    1.5 kHz -3, tanh glue. (The plan's -14 dB sub and +2 dB low shelf put 50 % under 80 Hz,
                    over the brief's 40 % cap.) The band under 120 Hz (zero-phase split) is made mostly mono
                    (side x 0.38: L/R corr ~0.7 at 20-60 Hz instead of -0.06, so it no longer loses 3 dB
                    folded to mono; the whole bed's corr stays ~0.4, under the 0.5 cap).
  flies_swarm_loop  22.44 s seamless mono (store 16000, ref sfx/flies). Take b: de-clicked, fly-bys tamed
                    (slow limiter, +6 dB over the 3 s median), x0.8913 (-2 st), plus a copy shifted half a
                    cycle (band 140-1400 Hz, -8 dB) to thicken it, a 1.5 dB swell over 11.22 s, LP 3.5 kHz,
                    low shelf 200 Hz +2.
  flies_loop        12.72 s seamless mono (store 16000, ref sfx/flies; NEW): a few flies on a carcass.
                    Take c, de-clicked, tamed (+5 dB), x0.9434 (-1 st), LP 4 kHz, high shelf 2 kHz -3, low
                    shelf 250 Hz +2.
  lamp_buzz_loop    16.00 s seamless mono (store 16000, ref sfx/flies). Take a (50/100/250 Hz mains family,
                    1.6-2 kHz ballast band): cycle A with its zap ducked 6 dB, cycle B with 4.30-5.70 s
                    replaced by its own 0.50-1.90 s (190 periods of 50 Hz earlier: the hum stays in phase);
                    take d's zap (HP 300 Hz) at 12.35 s; a cut-out at 13.62-13.74 s (-18 dB) with a crackle
                    tick. LP 4.5 kHz, peak 1.8 kHz -2, low shelf 100 Hz +3.
  squeal_far_0..5   ~3.9-4.3 s (store 16000, ref mine/howl_*): far pig squeals. The takes carry their own big
                    hall, so no second reverb (slot 5 only gets a faint dark late tail). Mid, HP 120, dark
                    EQ, LP 3.5 kHz, tanh 3 dB, natural end (0.8 s decay, faint wet -15 dB). 0: b_a x0.944;
                    1: b_c x0.917; 2: a_b x0.891; 3: a_c x0.78 (22 % slower: the uncanny one); 4: b_d x0.96;
                    5: a_b from 0.6 s, x0.75 (25 % slower; b_a's sustained shriek slowed was 1 % voiced,
                    mostly noise: this is the most pitched of the candidates) + a dark late tail. Slots 1 and 2 dip 520 Hz 8 / 5 dB
                    (their low line was the strongest: it read as a wail, not a squeal).
  squeal_near_0..2  ~2.6 s (store 22050, ref zombie/zshriek_*): the rare close shriek. Takes a, b, d (to
                    their end), x0.917 (-1.5 st), HP 150, high shelf 5 kHz -3, tanh 5 dB (mix 0.7), the
                    take's tile room, 3 ms fade-in, natural end (0.7 s decay + a 0.35 s dark tail).
  grunt_0..3        ~1.9-2.2 s (store 16000, ref zombie/zmoan_*): two grunts each (takes a-d, to their end).
                    Gated (the room floor between grunts down 34 dB), x0.84 (-3 st), low shelf 150 Hz +3,
                    peak 1.1 kHz -2, LP 3.5 kHz, tanh 4 dB, 30 ms fade-in, natural end (0.5 s + 0.3 s tail).
  chain_0..3        ~3-3.3 s (store 22050, ref mine/creak_*): a hook trolley rolling along a rail, chains
                    rattling, hall. Takes a, b, c x0.89; slot 3 is take a from its first jolt, x0.75. Low
                    shelf 120 Hz +3, high shelf 4 kHz -4, LP 6 kHz, tanh 3 dB, natural end (0.7 + 0.4 s).
  creak_0..3        ~1.8-2.6 s (store 16000, ref mine/creak_*): a gambrel hook creaking under a carcass.
                    Takes a-d (to their end) x0.72 (-5.7 st: the stick-slip moves down to 1.4-2.9 kHz, the
                    sway slows), gated (room floor -30 dB), high shelf 2.2 kHz -7, peak 600 Hz +2, LP
                    3.8 kHz, 30 ms fade-in, natural end (0.6 + 0.35 s).
  drip_0..3         ~1.5-1.7 s (store 22050, ref mine/drip_*): blood dripping. Takes a, b, d (a string of
                    three) and c, x0.63 (-8 st: water plinks become thick drops), low shelf 300 Hz +6, high
                    shelf 1.5 kHz -5, peak 2.8 kHz -8 (the plink: 2-4 kHz now 5-15 %, centroid ~1-1.4 kHz,
                    was 2.1-2.5), LP 5 kHz, attack +2 dB, a 150-600 Hz "thup" under each hit, a big dark
                    room (RT60 1.4 s, -15 dB), natural end.
  machine_0..2      ~4.6-5.2 s (store 22050, ref ambience/clank_0): dead machinery. Takes a (lurches on,
                    runs, dies), c (a dying compressor), d (comes on, grinds, winds down), x0.84 (-3 st),
                    a sub sine an octave under the hum following the take's envelope (-9 dB), low shelf
                    100 Hz +3, LP 3.5 kHz, tanh 5 dB, a far hall tail (RT60 2.6 s).
  ice_0..2          ~1.3-1.5 s (store 22050, ref mine/pebble_2): freezer ice ticks and cracks. Takes a, c, d,
                    x0.89, high shelf 5 kHz -3, LP 8 kHz, a small dead room, natural end.
  step_tile_0..3    ~0.35-0.42 s (store 22050, ref sfx/hit): a heavy boot on wet tile and its squelch.
                    Takes a-d x0.917, low shelf 120 Hz +3, peak 3.5 kHz -2, high shelf 7 kHz -4, attack
                    +3 dB. DRY. Slot 3 (take d, a bright scuff) from its heel, high shelf 1.3 kHz -10, LP
                    4 kHz, low shelf 220 Hz +3: centroid ~1.1 kHz like tiles 0-2 (was 2.8 kHz).
  step_grate_0..3   ~0.28-0.32 s (store 22050, ref sfx/hit): a boot on steel grating. The takes are mostly
                    thud, so each gets a modal steel layer (430-3310 Hz, t60 x2) struck by its own impact
                    (2nd difference of its first 20 ms), -1 dB re its RMS, detuned per slot; HP 120 Hz,
                    peak 170 Hz +3. Attack +2 dB. DRY.

Rejected takes: bed_loop_b (seam, anti-phase), bed_loop_a as a base (only its groan is used), swarm a/c/d,
flies a/b/d (loud fly-bys, seam steps), lamp b/c (lamp d only for its zap), squeal_far a_a and b_b (b_b
reads as a human wail), squeal_near_c (late), machine_b (a copy of a), ice_b (anti-phase, glassy).
(Full audition notes: the plan this was built from.)

Levels: ps2fx.match_ref against each file's reference (REF_ALIAS as before, plus slaughter/flies_loop <->
sfx/flies); the relative mix is set by sfx.gd's SLAUGHTER_GROUPS volumes (unchanged).
Seeded/deterministic: no randomness is used except the fixed-seed crackle tick (np.random.default_rng).

Checks: python3 -B audio/ps2check.py slaughter audio/slaughter/*  (its "--- slaughter" rows describe the
old synthesised design). Out-of-range lines and why: see OUT_OF_RANGE at the end of this docstring.

Usage:  python3 -B audio/slaughterhouse_el.py [names...]   names: bed swarm flies lamp squeal_far
        squeal_near grunt chain creak drip machine ice step_tile step_grate (default: all)
        Then: flock /tmp/gp_ps2.lock python3 -B audio/ps2.py slaughter
        (the whole folder: one-shot renders are .ogg, loop renders float .wav; ps2.py masters every
        render newer than its manifest entry and leaves the game files: one-shots .wav, loops .ogg)

Loops start where ps2.py's final Ogg leaves the cleanest seam (best_rotation(): Vorbis is not cyclic;
the chosen start is printed and kept in the render report; times above are in the built cycle). Lengths
capped to the old rows: squeal_far 4.45 s, squeal_near / chain / creak 2.97 s, grunt 2.45 s, drip
1.9 s, ice 1.46 s, machine 4.95 s, step_tile 0.295 s (natural_end ends each inside its cap). Steps, chains and drips high-passed (4th order, after the varispeed) at
80-120 Hz: the brief caps < 80 Hz at 8 % (15 % drips). Matching ceiling -1 dBFS (limiter), class-M
peak windows enforced as slaughterhouse.py did.

Checks after rendering (mastered files): 0 HARD failures in ps2check (43 files); every file unique
(md5); squeals, grunts, chains, creaks and ice at or below -25 dB re their max 0.25 s before the end
(50 ms RMS); the bed has no repeat inside its 60 s (5 s windows of its log spectrum, mean removed,
>= 5 s apart). Figures of the last full render: see the end of this docstring (LAST_RENDER).

OUT_OF_RANGE (ps2check.py slaughter, TARGET lines only; the rows describe the old synthesised design):
  - chain_*: attack 0.4-1.2 s, 80-250 Hz 60-69 %, centroid 390-690 Hz (row: a hard jolt, 800-2200 Hz):
    the takes roll in and carry a hall; pitched 2-5 st down and darkened on purpose (heavier).
  - creak_*: 2-6 kHz up to ~25 %, centroid ~1.0-1.6 kHz (row: 350-900 Hz), attack up to 1.3 s: stick-slip
    of real hook creaks, already 5.7 st down and shelved 7 dB; lower again and they stop reading as metal.
  - drip_*: 80-250 Hz (the thick "thup" body) over the row, centroid ~1-1.4 kHz, crest100 over 14 dB, drip_2
    attack ~340 ms (a string of three drops): blood drops, not a synthetic bubble.
  - grunt_*: attack 90-160 ms (row <= 30): real grunts swell in.
  - ice_*: attack 19-308 ms (row <= 3): ticks build to the crack.
  - squeal_far_4: attack 1.09 s (row <= 1 s); squeal_far_5: 80-250 Hz 12.5 % (the slowed one's body).
  - squeal_near_*: attack 0.2-0.6 s (the shriek rises), squeal_near_0/2 2-6 kHz 56-71 % (the shriek's
    harmonics; already shelved 3 dB at 5 kHz), squeal_near_2 centroid 2618 Hz (row <= 2600).
  - step_grate_*: 80-250 Hz 62-79 %, centroid 270-420 Hz (row: a bright clank): the takes are heavy
    boots on a deck; the modal steel layer gives the ring without turning them into a synth clank.
    Short "echo bumps" are the grating's second rattle hits, not reverb.
  - step_tile_*: tail40 0.27-0.28 s (the squelch), 80-250 Hz up to 60 %, crest100 15-16 dB; the "echo
    bumps" are the squelch's pops.
  - bed_loop: 250-2k Hz 9 % (row >= 12): a low pressure drone by design (the groans sit in it).
  - lamp_buzz_loop: 80-250 Hz 68 %, centroid 259 Hz (row: a 100 Hz-family buzz voiced 600-1600 Hz):
    the take's 50/100/250 Hz mains hum dominates; its ballast band is 1.6-2 kHz.

LAST_RENDER (mastered files): ps2check 0 HARD failures (43 files); all md5s unique; DC <= 2.4e-5 on the
far squeals; loop seams (decoded) bed 0.30, swarm 0.09, flies 0.07, lamp 0.05; loop starts bed 5.5 s,
swarm 21.5 s, flies 12 s, lamp 3.5 s; bed L/R corr 0.41 overall, 0.70 at 20-60 Hz (mono fold -0.7 dB).
Level 0.25 s before the end (50 ms RMS re max): squeals -37..-52, grunts -38..-47, chains -37..-44,
creaks -34..-40, ice -37..-40 dB (they were -6..-25); drips -8..-29 (match_ref's peak-window limiter takes
13-18 dB off three of them, which lifts their dark room tail re the hit). Drips' 2-4 kHz share 7-13 %
(was 24-55 %); step_tile_3 centroid 1058 Hz (was 2756).
"""
import json
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True                 # no __pycache__ in audio/ (a Godot resource folder)
import numpy as np                            # noqa: E402
from scipy import ndimage, signal              # noqa: E402
import ps2fx as fx                            # noqa: E402

SR = fx.SR                                    # 48000
SRC_SR = 44100
SRC = os.path.join(fx.AUDIO, "slaughter_src")
OUT = os.environ.get("GP_SLEL_OUT") or os.path.join(fx.AUDIO, "slaughter")   # (a scratch folder, for checks)
REPORT = {}
STATS = {}


# ------------------------------------------------------------ helpers

_CACHE = {}
_PENDING = []                 # takes loaded since the last finalize() (for the credits)
USED = {}                     # output name -> takes it uses


def load(take):
    """A take, decoded by ffmpeg (gapless), (n, 2) float at 44.1 kHz."""
    if take not in _PENDING:
        _PENDING.append(take)
    if take not in _CACHE:
        b = subprocess.run(["ffmpeg", "-v", "quiet", "-i", os.path.join(SRC, take + ".mp3"), "-f", "f32le",
                            "-ac", "2", "-ar", str(SRC_SR), "-"], capture_output=True, check=True).stdout
        _CACHE[take] = np.frombuffer(b, np.float32).reshape(-1, 2).astype(np.float64)
    return _CACHE[take].copy()


def mono_seg(take, a=None, b=None):
    """The mid (L+R)/2 of take[a:b] (seconds in the take), resampled to 48 kHz."""
    x = load(take)
    i0 = 0 if a is None else int(round(a * SRC_SR))
    i1 = len(x) if b is None else min(len(x), int(round(b * SRC_SR)))
    m = x[i0:i1].mean(1)
    return fx.resample(m, SRC_SR, SR)


def vs(x, ratio):
    """Varispeed (sampler-style rate change): ratio < 1 is lower and longer."""
    return fx.pitch(x, ratio)


def dark(y):
    """The dark voice EQ: 4-8 kHz rolled off before the PS2 band limit."""
    return fx.eq(y, SR, [("hs", 4500, -4.0), ("peak", 6000, -3.0, 0.8)])


def rms(x):
    return float(np.sqrt(np.mean(np.asarray(x, float) ** 2)) + 1e-12)


def lead_trim(y, rel_db=-40.0, pre_ms=2.0):
    """Cut to the first 1 ms frame whose peak is above (file peak + rel_db), minus pre_ms (removes MP3
    pre-echo and leading silence)."""
    h = SR // 1000
    k = len(y) // h
    fr = np.abs(y[:k * h]).reshape(k, h).max(1)
    pk = np.max(np.abs(y)) + 1e-12
    on = np.where(fr > pk * fx.undb(rel_db))[0]
    i = 0 if not len(on) else max(0, on[0] * h - fx.n_(pre_ms / 1000, SR))
    return y[i:]


def prepend(y, ms=3.0, ramp_ms=0.3):
    """A take that starts mid-hit: a little silence before it and a raised-cosine ramp on the hit."""
    y = fx.fade_in(y, SR, ramp_ms)
    return np.concatenate([np.zeros(fx.n_(ms / 1000, SR)), y])


def hard_onset(y, ms=0.5):
    return fx.fade_in(y, SR, ms)


def env_db(y, win_ms=50.0, hop_ms=10.0):
    """50 ms RMS envelope (dB re its max), one value per 10 ms."""
    m = fx._2d(y).mean(1)
    w, h = fx.n_(win_ms / 1000, SR), fx.n_(hop_ms / 1000, SR)
    e = 10 * np.log10(np.convolve(m ** 2, np.ones(w) / w, "same")[::h] + 1e-20)
    return e - e.max(), h


def natural_end(y, cap_s, fade_s=0.6, tail_s=0.32, rt60=0.9, wet_db=-9.0, lp_hz=1800.0, depth_db=-50.0,
                quiet_db=-40.0, target_db=-36.0):
    """End a one-shot the way a sound dies in a room, inside the duration cap (the takes stop at their
    requested length, often mid-event). If the take already decays (50 ms RMS 0.25 s before its natural
    end below target_db re max) it is only cut there. Otherwise the dry ends at D, the quietest point
    (between bursts) in the 0.4 s before the latest allowed end, with an exponential (dB-linear) decay
    over fade_s to depth_db (deep: match_ref's limiter later lifts tails re the peak by what it takes off), and a dark SPU tail (wet only, rt60, lp_hz) of the decaying dry carries the
    last tail_s; the wet is only let in over the fade, so the body keeps the take's own space."""
    e, h = env_db(y)
    loud = np.where(e > quiet_db)[0]
    e_nat = (loud[-1] * h + fx.n_(0.30, SR)) if len(loud) else len(y)
    cap = fx.n_(cap_s, SR)
    end = min(len(y), e_nat, cap)
    i25 = max(0, (end - fx.n_(0.25, SR)) // h)
    if e[min(i25, len(e) - 1)] < target_db and end == min(len(y), e_nat):
        return fx.fade_out(y[:end], SR, min(150.0, 1000 * end / SR / 4))       # it decays by itself
    d_max = min(end, cap - fx.n_(tail_s, SR))
    lo = max(fx.n_(fade_s, SR), d_max - fx.n_(0.4, SR))
    sm = ndimage.uniform_filter1d(e, 5)
    ks = np.arange(lo // h, max(lo // h + 1, d_max // h))
    D = int(ks[np.argmin(sm[np.clip(ks, 0, len(sm) - 1)])] * h) if len(ks) else d_max
    F = fx.n_(fade_s, SR)
    yd = np.array(y[:D], float)
    g = np.ones(D)
    g[D - F:] = fx.undb(np.linspace(0.0, depth_db, F))
    yd *= g if yd.ndim == 1 else g[:, None]
    wet = fx.spu_reverb(yd, SR, rt60=rt60, predelay_ms=30, wet_db=wet_db, damp_hz=lp_hz, lp_hz=lp_hz,
                        hp_hz=120, dry=False, tail=True)
    n = D + fx.n_(tail_s, SR)
    wet = fx.pad(wet, n)
    w = np.ones(n)
    w[:D - F] = 0.0
    w[D - F:D] = 0.5 - 0.5 * np.cos(np.pi * np.arange(F) / F)
    out = fx.pad(yd, n) + wet * w
    gt = np.ones(n)
    gt[D:] = fx.undb(np.linspace(0.0, -40.0, n - D))
    return fx.fade_out(out * gt, SR, 30)


def best_rotation(y, rel, k=8):
    """Vorbis is not cyclic: the game's Ogg (ps2.py's final write) can put a small step at a loop's
    seam. A seamless loop can start anywhere, so try the k starts (every 0.5 s) with the least energy
    above 1.5 kHz, master each exactly as ps2.py will (the float .wav render, ps2.master: cyclic chain +
    the final Ogg, decoded) and keep the one whose decoded seam jump is smallest (0 is always a
    candidate). Run on the level-matched loop: Vorbis's edge error depends on the level. Deterministic."""
    import ps2
    import tempfile
    hp = fx.highpass(fx._2d(y).mean(1), SR, 1500, 4)
    w = fx.n_(0.025, SR)
    cands = np.arange(0, len(y), SR // 2)
    sc = np.array([rms(np.take(hp, np.arange(c - w, c + w), mode="wrap")) for c in cands])
    tries = [0] + [int(c) for c in cands[np.argsort(sc)[:k]] if c != 0]
    best = None
    d = tempfile.mkdtemp(dir=fx._tmpdir())
    try:
        for c in tries:
            a, b = os.path.join(d, "r.wav"), os.path.join(d, "m.ogg")
            fx.write(a, np.roll(y, -c, 0), SR, check=False)
            ps2.master(a, rel=rel + ".ogg", out=b)
            m, sr = fx.read(b)
            j = fx.loop_seam(m, sr)[0]
            if best is None or j < best[1]:
                best = (c, j)
    finally:
        for f in os.listdir(d):
            os.remove(os.path.join(d, f))
        os.rmdir(d)
    STATS.setdefault("_rotation", {})[rel] = {"start_s": round(best[0] / SR, 2), "seam_jump": round(best[1], 3)}
    print("  %s: loop starts %.2f s on (decoded seam jump %.2f)" % (rel, best[0] / SR, best[1]))
    return np.roll(y, -best[0], 0)


def finalize(name, y, loop=False, end_db=-72.0, max_s=None, max_fade_ms=250.0):
    """As slaughterhouse.py: trim (one-shot rules), match the mix rule on the mastered preview, write
    UNMASTERED (.ogg). Class-M references also set a peak window: a file whose peak sits over it gets
    its peaks limited by the excess (and is matched again)."""
    rel = "slaughter/" + name
    USED[name] = list(_PENDING)
    del _PENDING[:]
    y = np.asarray(y, float)
    y = y - np.mean(y, axis=0) if loop else y                    # (loops: exact DC removal over the cycle)
    if max_s and len(y) > fx.n_(max_s, SR):                     # (the length the old design's rows allow)
        y = fx.fade_out(y[:fx.n_(max_s - 0.02, SR)], SR, max_fade_ms)
    if not loop:
        y = np.concatenate([y, np.zeros(fx.n_(0.03, SR))])     # (room for finish()'s own end fade)
        y = fx.finish(y, SR, end_db=end_db)
    y = y * fx.undb(-1.0 - fx.peak_db(y))                        # peak -1 dBFS before match_ref
    STATS[name] = {"dc": float(np.max(np.abs(np.mean(fx._2d(y), 0)))), "len_s": round(len(y) / SR, 3),
                   "ch": int(fx._2d(y).shape[1])}
    y, rep = fx.match_ref(y, SR, rel, ceiling_db=-1.0)
    for _ in range(6):
        hi = rep.get("peak_hi")
        if hi is None or rep["peak"] <= hi - 0.4:
            break
        y = fx.limit(y, SR, fx.peak_db(y) - (rep["peak"] - (hi - 1.2)), release_ms=40.0)
        y, rep = fx.match_ref(y, SR, rel, ceiling_db=-1.0)
    if not loop and (rep.get("limited") or rep.get("peak_hi") is not None):
        y = fx.finish(np.concatenate([y, np.zeros(fx.n_(0.03, SR))]), SR, end_db=end_db)
    if loop:
        y = best_rotation(y, rel)
    # one-shots: an .ogg render as the other generators write; loops: a float .wav render, so only the
    # game file's own Vorbis pass touches the seam (ps2.py writes <name>.ogg and removes the .wav)
    fx.write(os.path.join(OUT, name + (".wav" if loop else ".ogg")), y, SR)
    REPORT[name] = {k: (round(v, 2) if isinstance(v, float) else v) for k, v in rep.items()
                    if k in ("L", "L_ref", "Lbar", "Lbar_ref", "miss_db", "level_ok", "peak", "peak_ok",
                             "gain_db", "limited", "limit_gr_db")}
    print("%-18s %5.2f s %s" % (name, len(y) / SR, REPORT[name]), flush=True)
    return y


# ------------------------------------------------------------ loop tools

def fft_len(x, n_out):
    """Resample a whole periodic cycle to n_out samples (FFT: the seam survives)."""
    return signal.resample(np.asarray(x, float), n_out, axis=0)


def cyc_eq(y, spec, pad_s=1.0):
    return fx.cyclic(lambda b: fx.eq(b, SR, spec), y, SR, pad_s=pad_s)


def tame(m, sr, K, loop=True):
    """Slow limiter for close fly-bys / zaps: gain (dB) = min(0, median3s(env) + K - env), env = 30 ms RMS
    in dB, attack 40 ms, release 400 ms. Cyclic for loops."""
    h = sr // 1000
    p = m ** 2
    w = fx.n_(0.030, sr)
    if loop:
        pp = np.concatenate([p[-w:], p, p[:w]])
        e = np.convolve(pp, np.ones(w) / w, "same")[w:w + len(p)]
    else:
        e = np.convolve(p, np.ones(w) / w, "same")
    fr = 10 * np.log10(e[::h] + 1e-20)
    med = ndimage.median_filter(fr, size=3001, mode="wrap" if loop else "nearest")
    tgt = np.minimum(0.0, med + K - fr)
    a = np.exp(-1.0 / 40.0)       # per 1 ms frame
    r = np.exp(-1.0 / 400.0)
    seq = np.concatenate([tgt, tgt, tgt]) if loop else tgt
    g = np.empty(len(seq))
    v = 0.0
    for i, t in enumerate(seq):
        c = a if t < v else r
        v = c * v + (1 - c) * t
        g[i] = v
    if loop:
        g = g[len(tgt):2 * len(tgt)]
    pos = np.arange(len(g)) * h
    gs = np.interp(np.arange(len(m)), pos, g, period=len(m) if loop else None)
    return m * fx.undb(gs), float(g.min())


def declick(m, sr, over_db=14.0):
    """Clicks (fly wing ticks and MP3 birdies) on a loop: where the 4 kHz high-passed copy's 1 ms
    envelope is over_db above its 20 ms running median, replace 2 ms of the full-band signal by a
    cubic interpolation, crossfaded over 0.5 ms. Cyclic. Returns (y, number of repairs)."""
    n = len(m)
    h = sr // 1000
    big = np.concatenate([m[-sr:], m, m[:sr]])
    hp = fx.highpass(big, sr, 4000, 4)[sr:sr + n]
    k = n // h
    e = 10 * np.log10(np.mean(hp[:k * h].reshape(k, h) ** 2, 1) + 1e-20)
    med = ndimage.median_filter(e, size=21, mode="wrap")
    hits = np.where(e > med + over_db)[0]
    y = m.copy()
    half = fx.n_(0.001, sr)
    xf = fx.n_(0.0005, sr)
    done = 0
    last = -10 ** 9
    for f in hits:
        c = f * h + h // 2
        if c - last < 2 * half:
            continue
        last = c
        a, b = c - half, c + half
        idx_l = np.arange(a - 4, a) % n
        idx_r = np.arange(b, b + 4) % n
        xs = np.concatenate([np.arange(a - 4, a), np.arange(b, b + 4)])
        cs = np.polyfit(xs - c, np.concatenate([y[idx_l], y[idx_r]]), 3)
        xr = np.arange(a - xf, b + xf)
        fill = np.polyval(cs, xr - c)
        wv = np.ones(len(xr))
        ramp = 0.5 - 0.5 * np.cos(np.pi * np.arange(xf) / xf)
        wv[:xf] = ramp
        wv[-xf:] = ramp[::-1]
        ii = xr % n
        y[ii] = y[ii] * (1 - wv) + fill * wv
        done += 1
    return y, done


def ep_ramp(k):
    """Equal-power fade-in and fade-out curves of k samples."""
    u = (np.arange(k) + 0.5) / k * (np.pi / 2)
    return np.sin(u), np.cos(u)


def duck(y, t0, t1, gain_db, ramp_ms):
    """A gain dip over [t0, t1] (seconds, wraps on loops) with cosine ramps."""
    n = len(y)
    g = np.zeros(n)
    r = fx.n_(ramp_ms / 1000, SR)
    a, b = fx.n_(t0, SR), fx.n_(t1, SR)
    idx = np.arange(a - r, b + r)
    w = np.ones(len(idx))
    rr = 0.5 - 0.5 * np.cos(np.pi * np.arange(r) / r)
    w[:r] = rr
    w[-r:] = rr[::-1]
    g[idx % n] = w * gain_db
    gl = fx.undb(g)
    return y * (gl[:, None] if np.ndim(y) == 2 else gl)


def place(base, x, t, gain=1.0):
    """Add x into the loop base at t seconds, wrapping."""
    n = len(base)
    i = (fx.n_(t, SR) + np.arange(len(x))) % n
    np.add.at(base, i, x * gain)
    return base


# ------------------------------------------------------------ the bed

def bed_loop():
    name = "bed_loop"
    r = 0.8909                                       # -2 st
    M = int(round(30.0 / r * SR))                    # 1616352: 33.674 s
    N = 60 * SR                                      # the cycle: 60.000 s
    X = M - N // 2                                   # each join's crossfade: 3.674 s
    d = fft_len(load("bed_loop_d"), M)
    c = fft_len(load("bed_loop_c"), M)
    fi, fo = ep_ramp(X)
    w = np.ones(M)
    w[:X] = fi
    w[-X:] = fo
    y = np.zeros((N, 2))
    y[:M] += d * w[:, None]
    ic = (M - X + np.arange(M)) % N
    y[ic] += c * w[:, None]
    # c's broadband impact at 5.9 s of the take: out (M - X)/SR + 5.9/r ~ 36.6 s
    t_imp = (M - X) / SR + 5.9 / r
    y = duck(y, t_imp - 0.1, t_imp + 0.15, -6.0, 40.0)
    # take a's groan, lower and far: an event of its own
    g = mono_seg("bed_loop_a", 15.2, 17.4)
    g = fx.fade_out(fx.fade_in(vs(g, 0.84), SR, 20), SR, 200)
    g = fx.lowpass(g, SR, 1500)
    g = fx.spu_reverb(g, SR, rt60=3.0, predelay_ms=90, wet_db=-6, damp_hz=2500, lp_hz=2500)
    g = fx.pan(g, 0.4)
    t_g = 47.0
    seg = y[fx.n_(t_g, SR):fx.n_(t_g, SR) + len(g)]
    act = np.abs(g).max(1) > np.abs(g).max() * fx.undb(-30)
    g = g * (rms(seg) * fx.undb(-3.0) / rms(g[act]))
    y = place(y, g, t_g)
    # the low band breathes (LR4 at 220 Hz); both periods divide 60 s
    t = np.arange(N) / SR
    lfo = 1.8 * np.sin(2 * np.pi * t / 15.0) + 1.2 * np.sin(2 * np.pi * t / (60.0 / 7) + 1.3)
    lo = cyc_eq(y, [("lp", 220), ("lp", 220)], 1.0)
    hi = cyc_eq(y, [("hp", 220), ("hp", 220)], 1.0)
    y = lo * fx.undb(lfo)[:, None] + hi
    # the low end (< 120 Hz) made mostly mono: the takes' low band was decorrelated L/R (corr -0.06), so it lost
    # 3 dB folded to mono and the sub only beat when summed. Halfway power compensation (+1.5 dB max).
    lo = fx.cyclic(lambda v: fx.lowpass(v, SR, 120, order=4, zero_phase=True), y, SR, pad_s=1.0)   # (zero
    mid, side = lo.mean(1), 0.5 * (lo[:, 0] - lo[:, 1])                    #  phase: y - lo is its exact complement)
    lo2 = np.stack([mid + 0.38 * side, mid - 0.38 * side], 1)              # (side x 0.38: L/R corr ~0.75 down there,
    lo2 *= min(fx.undb(1.5), rms(lo) / rms(lo2))                            #  the whole bed stays under the 0.5 cap)
    y = y - lo + lo2
    # the sub: 41.0 + 41.1667 Hz beating every 6 s, 27.5 Hz under them (whole cycles in 60 s)
    sub = np.sin(2 * np.pi * 41.0 * t) + np.sin(2 * np.pi * (41.0 + 1 / 6) * t + 0.7) \
        + fx.undb(-6) * np.sin(2 * np.pi * 27.5 * t + 2.1)
    sub *= fx.undb(lfo / 1.8)                        # ~1 dB of the breathing on it
    sub *= rms(y) * fx.undb(-17.0) / rms(sub)
    y = y + sub[:, None]
    y = cyc_eq(y, [("hp", 25), ("hp", 25), ("lp", 3500), ("hs", 1500, -3.0)], 1.0)
    y = fx.cyclic(lambda b: fx.saturate(b * fx.undb(-1 - fx.peak_db(y)), 2.0, "tanh", mix=0.5), y, SR, 0.2)
    return finalize(name, y, loop=True)


# ------------------------------------------------------------ flies

def _fly_loop(take, K, n_out, extra):
    m = load(take).mean(1)
    m = m - m.mean()
    m, nclick = declick(m, SRC_SR)
    m, gmin = tame(m, SRC_SR, K)
    y = fft_len(m, n_out)
    print("  %s: %d clicks repaired, taming down to %.1f dB" % (take, nclick, gmin))
    return extra(y)


def swarm_loop():
    name = "flies_swarm_loop"
    N = int(round(22.44 * SR))

    def extra(y):
        sh = np.roll(cyc_eq(y, [("bp", 140, 1400)]), fx.n_(11.20, SR))
        y = y + sh * fx.undb(-8)
        t = np.arange(len(y)) / SR
        y = y * fx.undb(1.5 * np.sin(2 * np.pi * t / 11.22))
        return cyc_eq(y, [("hp", 20), ("lp", 3500), ("ls", 200, 2.0)])
    return finalize(name, _fly_loop("flies_swarm_loop_b", 6.0, N, extra), loop=True)


def flies_loop():
    name = "flies_loop"
    N = int(round(12.72 * SR))
    return finalize(name, _fly_loop("flies_loop_c", 5.0, N,
                                    lambda y: cyc_eq(y, [("hp", 20), ("lp", 4000), ("hs", 2000, -3.0),
                                                         ("ls", 250, 2.0)])), loop=True)


# ------------------------------------------------------------ the failing lamp

def lamp_loop():
    name = "lamp_buzz_loop"
    n8 = 8 * SR
    a = fft_len(load("lamp_buzz_loop_a").mean(1), n8)
    a = a - a.mean()
    zap_rms = rms(a[fx.n_(4.40, SR):fx.n_(4.75, SR)])
    A = duck(a, 4.40, 4.75, -6.0, 60.0)
    B = a.copy()
    s0, s1, back = fx.n_(4.30, SR), fx.n_(5.70, SR), fx.n_(3.80, SR)     # 3.80 s = 190 periods of 50 Hz
    xf = fx.n_(0.030, SR)
    fi, fo = ep_ramp(xf)
    rep = a[s0 - back - xf:s1 - back + xf].copy()
    # equal-power fades of xf centred on s0 and s1
    wv = np.zeros(len(rep))
    wv[xf // 2:xf // 2 + xf] = fi
    wv[xf // 2 + xf:len(rep) - xf // 2 - xf] = 1
    wv[len(rep) - xf // 2 - xf:len(rep) - xf // 2] = fo
    seg = slice(s0 - xf, s1 + xf)
    B[seg] = B[seg] * np.sqrt(np.clip(1 - wv ** 2, 0, 1)) + rep * wv
    y = np.concatenate([A, B])
    # take d's zap, crackle only
    z = mono_seg("lamp_buzz_loop_d", 2.10, 2.40)
    z = fx.fade_out(fx.fade_in(fx.highpass(z, SR, 300, 2), SR, 5), SR, 20)
    y = place(y, z * (zap_rms * fx.undb(-4.0) / rms(z)), 12.35)
    # a cut-out with an arcing tick
    y = duck(y, 13.62, 13.74, -18.0, 8.0)
    rng = np.random.default_rng(6663)
    tk = fx.bandpass(rng.standard_normal(fx.n_(0.025, SR)), SR, 1500, 6000) * fx.decay(0.025, SR, 0.012)
    y = place(y, tk * (zap_rms * fx.undb(-10.0) / rms(tk)), 13.735)
    y = cyc_eq(y, [("hp", 20), ("lp", 4500), ("peak", 1800, -2.0, 1.0), ("ls", 100, 3.0)])
    return finalize(name, y, loop=True)


# ------------------------------------------------------------ squeals

SQ_FAR = [("squeal_far_b_a", 0.07, 4.40, 0.944), ("squeal_far_b_c", 0.01, 4.20, 0.917),
          ("squeal_far_a_b", 0.00, 3.70, 0.891), ("squeal_far_a_c", 0.01, 3.70, 0.78),
          ("squeal_far_b_d", 0.18, 4.20, 0.96), ("squeal_far_a_b", 0.60, 3.70, 0.75)]
SQ_FAR_LOWCUT = {1: -8.0, 2: -5.0}    # (slots whose strongest line sits under 650 Hz: the low line pulled
                                      #  down so the squeal's upper partials lead, not a wail's fundamental)


def squeal_far(i):
    name = "squeal_far_%d" % i
    take, a, b, r = SQ_FAR[i]
    y = vs(fx.highpass(mono_seg(take, a, b), SR, 120), r)
    if i in SQ_FAR_LOWCUT:
        y = fx.peak(y, SR, 520, SQ_FAR_LOWCUT[i], 1.0)
    y = dark(y)
    y = fx.lowpass(y, SR, 3500)
    y = fx.saturate(y, 3.0, "tanh")
    y = lead_trim(y)
    y = fx.fade_in(y, SR, 10)
    if i == 5:   # a faint dark late tail on the slowest one (the take's own hall stays the main space)
        n0 = len(y)
        y = fx.spu_reverb(y, SR, rt60=3.2, predelay_ms=90, wet_db=-14, damp_hz=1200, lp_hz=1500, hp_hz=150)
        y = y[:n0 + fx.n_(0.8, SR)]
    y = natural_end(y, 4.42, fade_s=0.8, tail_s=0.40, rt60=1.4, wet_db=-15.0, lp_hz=1500.0)   # (the take's own hall:
    return finalize(name, y, max_s=4.45, max_fade_ms=400.0)                                   #  only a faint extra tail)


SQ_NEAR = [("squeal_near_a", 0.00, None), ("squeal_near_b", 0.04, None), ("squeal_near_d", 0.00, None)]


def squeal_near(i):
    name = "squeal_near_%d" % i
    take, a, b = SQ_NEAR[i]
    y = vs(fx.highpass(mono_seg(take, a, b), SR, 150), 0.917)
    y = fx.highshelf(y, SR, 5000, -3.0)
    y = fx.saturate(y, 5.0, "tanh", mix=0.7)
    y = lead_trim(y)
    y = fx.fade_in(y, SR, 3)
    y = natural_end(y, 2.94, fade_s=0.7, tail_s=0.35, rt60=1.0, wet_db=-9.0, lp_hz=2000.0)
    return finalize(name, y, max_s=2.97, max_fade_ms=250.0)


# ------------------------------------------------------------ grunts

GRUNT = [("grunt_a", 0.15), ("grunt_b", 0.00), ("grunt_c", 0.35), ("grunt_d", 0.17)]   # (take, start: to its end)


def grunt(i):
    name = "grunt_%d" % i
    take, a = GRUNT[i]
    y = fx.highpass(mono_seg(take, a), SR, 40)
    # the take's room tone between the grunts down 34 dB (was 18: a patch of background came with each)
    y = fx.gate(y, SR, threshold_db=-27, hold_ms=80, release_ms=140, floor_db=-34)
    y = vs(y, 0.84)
    y = fx.eq(y, SR, [("ls", 150, 3.0), ("peak", 1100, -2.0, 1.0), ("lp", 3500)])
    y = fx.saturate(y, 4.0, "tanh")
    y = lead_trim(y, rel_db=-30.0, pre_ms=30.0)
    y = fx.fade_in(y, SR, 30)
    y = natural_end(y, 2.42, fade_s=0.5, tail_s=0.30, rt60=0.8, wet_db=-10.0, lp_hz=1500.0)
    return finalize(name, y)


# ------------------------------------------------------------ chains and creaks

CHAIN = [("chain_a", 0.10, 3.00, 0.89), ("chain_b", 0.08, 3.00, 0.89), ("chain_c", 0.10, 3.00, 0.89),
         ("chain_a", 0.70, 3.00, 0.75)]


def chain(i):
    name = "chain_%d" % i
    take, a, b, r = CHAIN[i]
    y = fx.highpass(vs(mono_seg(take, a, b), r), SR, 80, 4)
    y = fx.eq(y, SR, [("ls", 120, 3.0), ("hs", 4000, -4.0), ("lp", 6000)])
    y = fx.saturate(y, 3.0, "tanh")
    if i == 3:                     # starts on the 0.85 s jolt
        y = y[max(0, fx.n_((0.85 - a) / r - 0.015, SR)):]
        y = fx.fade_in(y, SR, 15)
    else:                          # these swell in
        y = lead_trim(y, rel_db=-30.0, pre_ms=200.0)
        y = fx.fade_in(y, SR, 60)
    y = natural_end(y, 2.94, fade_s=0.7, tail_s=0.40, rt60=1.2, wet_db=-12.0, lp_hz=1800.0)
    return finalize(name, y, max_s=2.97, max_fade_ms=350.0)


CREAK = [("creak_a", 1.10), ("creak_b", 0.40), ("creak_c", 0.70), ("creak_d", 0.25)]     # (take, start: to its end)


def creak(i):
    name = "creak_%d" % i
    take, a = CREAK[i]
    y = vs(fx.highpass(mono_seg(take, a), SR, 80), 0.72)
    y = fx.gate(y, SR, threshold_db=-28, hold_ms=80, release_ms=200, floor_db=-30)   # (the take's room floor down)
    y = fx.eq(y, SR, [("hs", 2200, -7.0), ("peak", 600, 2.0, 0.9), ("lp", 3800)])
    y = lead_trim(y, rel_db=-30.0, pre_ms=20.0)
    y = fx.fade_in(y, SR, 30)
    y = natural_end(y, 2.94, fade_s=0.6, tail_s=0.35, rt60=1.0, wet_db=-10.0, lp_hz=1500.0)
    return finalize(name, y)


# ------------------------------------------------------------ drips

DRIP = [("drip_a", 0.27, 1.00, [0.273, 0.359]), ("drip_b", 0.15, 0.75, [0.154, 0.22]),
        ("drip_d", 0.14, 0.75, [0.143, 0.36, 0.43]), ("drip_c", 0.26, 1.10, [0.266, 0.34])]


def drip(i):
    name = "drip_%d" % i
    take, a, b, hits = DRIP[i]
    r = 0.63
    a0 = max(0.0, a - 0.004)                          # keep a few ms ahead of the first hit
    y = vs(mono_seg(take, a0, b), r)
    y = fx.eq(y, SR, [("ls", 300, 6.0), ("hs", 1500, -5.0), ("peak", 2800, -8.0, 0.9), ("lp", 5000),
                      ("hp", 110, 4)])    # (the plink darkened: 2-4 kHz under ~25 %, the 150-600 Hz body leads)
    y = fx.transient(y, SR, attack_db=2.0)
    body = fx.bandpass(y, SR, 150, 600)
    k = fx.n_(0.040, SR)
    wv = np.hanning(2 * k)[k:] ** 0.5
    for h in hits[:2]:
        p = fx.n_((h - a0) / r, SR)
        if p + k <= len(y):
            y[p:p + k] += body[p:p + k] * wv * (fx.undb(4.0) - 1)
    y = fx.spu_reverb(y, SR, rt60=1.4, predelay_ms=25, wet_db=-15, damp_hz=2500, lp_hz=3500)
    p0 = max(0, fx.n_((hits[0] - a0) / r - 0.002, SR))
    y = fx.fade_in(y[p0:], SR, 0.5)
    y = natural_end(y, 1.88, fade_s=0.5, tail_s=0.25, rt60=0.8, wet_db=-16.0, lp_hz=1500.0)
    return finalize(name, y)


# ------------------------------------------------------------ machines

MACHINE = [("machine_a", 0.14, 3.90), ("machine_c", 0.08, 3.40), ("machine_d", 0.36, 3.60)]


def machine(i):
    name = "machine_%d" % i
    take, a, b = MACHINE[i]
    y = vs(fx.highpass(mono_seg(take, a, b), SR, 30), 0.84)
    # the hum's lowest strong line (after varispeed) -> a sub an octave under it, following the take
    f, P = signal.welch(y, SR, nperseg=16384)
    band = (f >= 60) & (f <= 300)
    fb, pb = f[band], P[band]
    pk = signal.find_peaks(pb)[0]
    strong = [k for k in pk if pb[k] > pb.max() * fx.undb(-10)]          # (power: within 10 dB of the strongest)
    fh = float(fb[min(strong)] if strong else fb[np.argmax(pb)])
    fs = fh / 2
    while fs > 62.0:                                  # keep it a sub: octaves down to 31-62 Hz
        fs /= 2
    env = fx.rms_env(y, SR, 50.0)
    t = np.arange(len(y)) / SR
    sub = np.sin(2 * np.pi * fs * t) * env
    sub *= rms(y) * fx.undb(-9.0) / rms(sub)
    y = y + sub
    y = fx.eq(y, SR, [("ls", 100, 3.0), ("lp", 3500)])
    y = fx.saturate(y, 5.0, "tanh")
    y = lead_trim(y)
    y = hard_onset(y)
    y = fx.fade_out(y, SR, 300)
    y = fx.spu_reverb(y, SR, rt60=2.6, predelay_ms=70, wet_db=-10, damp_hz=1500, lp_hz=2500)
    y = fx.fade_out(y[:fx.n_(4.93, SR)], SR, 500) if len(y) > fx.n_(4.95, SR) else y
    STATS.setdefault("_machine_sub_hz", {})[name] = round(fs, 1)
    print("  %s: hum %.1f Hz -> sub %.1f Hz" % (name, fh, fs))
    return finalize(name, y)


# ------------------------------------------------------------ ice

ICE = [("ice_a", 0.08, 1.40), ("ice_c", 0.20, 1.40), ("ice_d", 0.22, 1.45)]


def ice(i):
    name = "ice_%d" % i
    take, a, b = ICE[i]
    y = vs(fx.highpass(mono_seg(take, a, b), SR, 100), 0.89)
    y = fx.eq(y, SR, [("hs", 5000, -3.0), ("lp", 8000)])
    y = fx.transient(y, SR, attack_db=3.0)
    y = lead_trim(y)
    y = fx.fade_in(y, SR, 0.5)
    y = fx.spu_reverb(y, SR, rt60=0.5, predelay_ms=5, wet_db=-16, damp_hz=2000)
    y = natural_end(y, 1.46, fade_s=0.4, tail_s=0.25, rt60=0.6, wet_db=-14.0, lp_hz=2000.0)
    return finalize(name, y)


# ------------------------------------------------------------ footsteps

TILE = [("step_tile_a", 0.075, 0.40, False), ("step_tile_b", 0.055, 0.40, False),
        ("step_tile_c", 0.00, 0.34, True), ("step_tile_d", 0.035, 0.42, False)]


def step_tile(i):
    name = "step_tile_%d" % i
    take, a, b, pre = TILE[i]
    y = vs(mono_seg(take, a, b), 0.917)
    y = fx.eq(y, SR, [("ls", 150, 3.0), ("peak", 3500, -2.0, 1.0), ("hs", 7000, -4.0), ("lp", 9000), ("hp", 95, 4)])
    if i == 3:     # take d is a bright scuff (centroid 2.8 kHz): darkened to sit with tiles 0-2
        y = fx.eq(y, SR, [("hs", 1300, -10.0), ("lp", 4000), ("ls", 220, 3.0)])
    y = fx.transient(y, SR, attack_db=3.0)
    if pre:
        y = prepend(y)
    else:
        y = hard_onset(lead_trim(y, rel_db=-18.0 if i == 3 else -40.0), 0.3)   # (tile_3: from the heel, not its pre-scuff)
    y = y[:fx.n_(0.295, SR)]
    y = fx.fade_out(y, SR, 70)
    return finalize(name, y)


GRATE = [("step_grate_a", 0.038, 0.36, False, 0.97), ("step_grate_b", 0.017, 0.30, False, 1.0),
         ("step_grate_c", 0.00, 0.30, True, 1.03), ("step_grate_d", 0.10, 0.42, False, 0.94)]
GRATE_MODES = [430.0, 785.0, 1240.0, 1820.0, 2560.0, 3310.0]
GRATE_T60 = [0.12, 0.10, 0.08, 0.06, 0.05, 0.04]
GRATE_T60_X = 2.0           # (the plan's t60s x 2 and -1 dB re the take's RMS: at x 1 / -8 dB re peak the clank was
GRATE_RING_DB = -1.0        #  inaudible next to the thud: 2-6 kHz 0 %, centroid 110-250 Hz)


def step_grate(i):
    name = "step_grate_%d" % i
    take, a, b, pre, det = GRATE[i]
    y = mono_seg(take, a, b)
    # the takes are mostly a 40-60 Hz thud: keep the weight above 100 Hz (the brief caps < 80 Hz at 8 %)
    y = fx.eq(y, SR, [("hp", 120, 4), ("peak", 170, 3.0, 1.0)])
    if not pre:
        y = lead_trim(y)
    # a steel deck layer struck by the take's own impact (what makes it read as grating)
    exc = fx.highpass(np.diff(y[:fx.n_(0.020, SR)], 2), SR, 400)     # (2nd difference: +12 dB/oct, so the thud's
                                                                        #  own impact strikes the upper modes too)
    ring = fx.modes(exc, SR, [f * det for f in GRATE_MODES], [t * GRATE_T60_X for t in GRATE_T60],
                    [np.sin(2 * np.pi * f / SR) / np.sin(2 * np.pi * 1000 / SR) for f in GRATE_MODES],   # (level the modes)
                    dur=len(y) / SR)
    ring = fx.pad(ring, len(y))
    ring *= rms(y) * fx.undb(GRATE_RING_DB) / rms(ring)
    y = y + ring
    y = fx.transient(y, SR, attack_db=2.0)
    y = fx.eq(y, SR, [("hs", 6000, -3.0), ("lp", 9000)])
    y = prepend(y) if pre else hard_onset(y, 0.3)
    y = fx.fade_out(y, SR, 60)
    return finalize(name, y)


BUILD = {
    "bed": lambda: [bed_loop()],
    "swarm": lambda: [swarm_loop()],
    "flies": lambda: [flies_loop()],
    "lamp": lambda: [lamp_loop()],
    "squeal_far": lambda: [squeal_far(i) for i in range(6)],
    "squeal_near": lambda: [squeal_near(i) for i in range(3)],
    "grunt": lambda: [grunt(i) for i in range(4)],
    "chain": lambda: [chain(i) for i in range(4)],
    "creak": lambda: [creak(i) for i in range(4)],
    "drip": lambda: [drip(i) for i in range(4)],
    "machine": lambda: [machine(i) for i in range(3)],
    "ice": lambda: [ice(i) for i in range(3)],
    "step_tile": lambda: [step_tile(i) for i in range(4)],
    "step_grate": lambda: [step_grate(i) for i in range(4)],
}


ELEVEN = ("Generated with ElevenLabs Sound Effects (text-to-sound v3) on the project owner's account; "
          "processed in audio/slaughterhouse_el.py")


def write_credits():
    """audio/credits/slaughterhouse.json: one record per output file, naming the takes and prompts it
    came from (audio/credits_md.py -> CREDITS.md). The old synthesis's lib recordings are no longer used."""
    prompts = json.load(open(os.path.join(SRC, "prompts.json")))
    rows = []
    for name in sorted(USED):
        for take in USED[name]:
            slot = take.rsplit("_", 1)[0]                      # squeal_far_a_b -> squeal_far_a
            rows.append({"output": "audio/slaughter/%s.ogg" % name, "source": "elevenlabs/sound-effects-v3",
                         "title": "ElevenLabs Sound Effects (text-to-sound v3)",
                         "author": "the project owner (generated on their ElevenLabs account)", "note": ELEVEN,
                         "generator": "slaughterhouse_el",
                         "licence": "Generated (ElevenLabs Sound Effects, project owner's account)",
                         "page": "https://elevenlabs.io/sound-effects",
                         "use": "take audio/slaughter_src/%s.mp3" % take, "prompt": prompts[slot]})
    path = os.path.join(fx.CREDITS_DIR, "slaughterhouse.json")
    with open(path + ".tmp", "w") as f:
        json.dump(rows, f, indent=1)
    os.replace(path + ".tmp", path)
    print("credits ->", path)


def main():
    want = [a for a in sys.argv[1:] if not a.startswith("-")] or list(BUILD)
    os.makedirs(OUT, exist_ok=True)
    for w in want:
        BUILD[w]()
    if set(want) == set(BUILD) and not os.environ.get("GP_SLEL_OUT"):
        write_credits()
    else:
        print("(partial or scratch run: credits not written)")
    rep = os.environ.get("GP_SLEL_REPORT")
    if rep:
        json.dump({"levels": REPORT, "stats": STATS, "used": USED}, open(rep, "w"), indent=1, default=float)


if __name__ == "__main__":
    main()
