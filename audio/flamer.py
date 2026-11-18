#!/usr/bin/env python3
"""
THE BRAZIER's firing sounds (the heavy flamethrower; spec section 7.2), in the PS2 style (brief.md:
mono, dry, voiced for a TV, band-limited by the 24 kHz store). Seven files in audio/flamer/:

  flamer_ignite   3.36 s. The 3.0 s charge, built round a rising SCREECH. The rig plays it from position 0
                  when the trigger is held (and resumes it at charge x 3.0 s after a vent), pitch 1.0
                  exactly: it is timed.
                  0.000 the ignition lever and the gas valve crack open (a heavy iron clack, a valve tsss);
                  0.03-0.60 the flame bed fades in (turbulent 1-11 kHz noise that roils at 1-12 Hz, a
                  sparse crackle quickening), the primer pump's low thrum (30 -> 55 Hz, pulsing 4 -> 9 Hz)
                  under it, and a SUB ROAR (the fuel line's pressure: a turbulent, saturated 36 -> 56 Hz
                  band heaving at 3-14 Hz, its own saturation's 75-230 Hz harmonics ~4 dB under it, so a
                  TV plays it) climbing with the charge; 0.35-1.25 a
                  faint whistle emerges, sliding 3.1 -> 3.73 kHz, a metal GRIND rising under it
                  (stick-slip scrape through nine inharmonic iron modes 430 Hz-9.1 kHz, its own chatter,
                  driven) and the iron singing under it (three steady sharp lines, 2067, 2939 and 6195 Hz,
                  that do not glide); 1.25-2.00 the whistle wavers at about -12 dB, with dips and a gap, already
                  rasping; 2.000 THE SCREECH CATCHES (+14 dB in ~30 ms at 67 % charge): a noisy whistle
                  of 2-3 wobbling sub-lines 80-150 Hz apart, DRIVEN (a waveshaper whose drive climbs
                  9 -> 20 dB: an 8 kHz 2nd harmonic ~-13 dB and the lines' intermodulation fuzz) and
                  CHATTERING (a stick-slip pulse train 70 -> 135 Hz and a 40-280 Hz flutter tear at its
                  amplitude), a period-doubled under-tone at half its pitch (~1.9-2.1 kHz, -13 dB), the
                  grind jumping +7 dB with it; 2.2-3.0 it glides up 3.78 -> 4.2 kHz while it, the grind
                  and the sub roar climb (+5.5 dB; the last 0.35 s the steepest; from 2.58 s its line frays
                  into a fuzz ~+-500 Hz wide, 40 % of it a wide noise band round the centre), the whole build
                  squeezed through one density stage (tanh at 1.9 sigma of its own 50 ms RMS: crest
                  ~9-11 dB), its pitch apex on the ignition; 2.70-2.985 the low in-drawn suck of the fuel
                  valve; 3.000 THE WHOOMPH: a fuel-air ball catching (a broadband crack, a 60-300 Hz
                  fireball body, a sub boom falling 66 -> 38 Hz with its saturated harmonics, the roar
                  blooming out of it); the build
                  ducks into it (the screech dies by 3.24 s), the whoomph's tail decays under the loop
                  that starts on the same frame. Any position can be a start (the rig
                  fades it in over 15 ms when it resumes mid-charge).
  flamer_loop     4.00 s, seamless by construction (every part is made circularly; Godot loops it;
                  ps2.py masters it cyclically). The burning jet: a bright, scooped broadband roar: a
                  heavy wandering sub (three partials 32-67 Hz beating, heaving at 0.5-6 Hz and churning
                  at 6-16 Hz, 2 dB under the reference roar's), its own saturation's 80-240 Hz harmonics
                  (the roar on a small speaker), a 400-800 Hz scoop,
                  a broad bump at 1.6 kHz and flat air to 8 kHz; it surges +-1 dB at 0.75-4 Hz with an
                  80-160 Hz flicker grain above 700 Hz, and soft fuel pops (~24/s).
  flamer_stop     0.627 s. THE SLAP: the fuel gate, a flat iron plate, slapping shut on its seat on release
                  from firing. A 0.45 ms contact crack and an air "smack" (0.7-6 kHz, 6 ms), a dense,
                  clamped modal plate (f11 196 Hz, every mode to 8 kHz), the gun's mass thump (68 -> 46 Hz)
                  and the cut jet's pressure slamming back through the manifold (a saturated sub boom
                  54 -> 36 Hz),
                  two bounces (21 and 34 ms: "ka-THAK"), the cut jet collapsing in ~0.1 s, and the
                  manifold's dark iron ring (220/321/536/858 Hz), -60 dB by 0.50 s; the file is cut
                  at -72 dB (0.627 s) so the mastered tail trails <= 20 ms.
  flamer_rumble   2.51 s (silent from 2.500). THE LOW ROAR after the slap: the residual fire in the nozzle
                  and manifold, its envelope baked to the charge meter (rig: HOT holds flame_charge at 1.0
                  for FLAME_HOT_T 1.0 s, then VENTING drains it to 0 in FLAME_VENT_T 1.5 s): full through
                  HOT, then amplitude ~ meter ** 0.45 (-2.7 dB at half a bar, -5.4 at a quarter, -9 at a
                  tenth: heard over the ambience to the end), closing over 60 ms into exactly 0 at
                  2.500 s. The loop's spectrum below ~800 Hz (more chest at 100-300 Hz, where a TV
                  plays it; the sub 3 dB down), its three heaving sub partials (their saturation's 75-240 Hz
                  harmonics 6 dB under them), the flame gasping (5.5 -> 2.2 Hz)
                  and four soft gulps of fuel vapour; its low-pass darkens 800 -> 380 Hz and the sub
                  sags 15 % as the meter empties. Never above 1.1 kHz. Played on release from firing only (the rig cuts
                  it with a short fade on a relight, a recharge or an abort).
  flamer_relight  0.50 s. Re-pressing while hot: an igniter tick and a quick whoomph at 0.030 s (its sub
                  boom and the roar's sub flutter under it).
  flamer_vent     0.80 s. A charge let go: the relief valve's thunk, its low whump (55 -> 34 Hz) and
                  the pressure bleeding off (a 2-6 kHz hiss falling in pitch and level, a 28-110 Hz
                  rumble under it). The rig plays it scaled by the charge.
  flamer_dry      1.10 s. The canister runs dry mid-burn: three stuttering, weakening whoomphs (each
                  with its sub boom), a gurgle and a spit of the last fuel, a dry hiss.

The start-up's screech and flame bed, the firing loop, the slap and the rumble are ORIGINAL SYNTHESES,
modelled on MEASUREMENTS of reference clips (pitch contour, level envelope, sub-line statistics and
spectral profile of the screech; long-term 1/3-octave spectrum, modulation depths and rates, crackle
rates and the sub's partials of a flame roar). Only those numbers are in this file (the tables below):
no reference audio, STFT frame or mask is read or shipped, and the renders do not correlate with the
clips (checked: waveform and band-limited cross-correlation, GCC-PHAT, STFT frame matching, against
null and planted-copy controls).

Plus audio/flamer/flamer_env.json (spec section 14, "Ferocity envelope"), written from the MASTERED
files by `--env`: per sound, the 50 ms K-weighted level every 20 ms mapped -45..-5 dB -> 0..1, which
the rig and the avatars read at the playing sound's position to drive the gun's shudder, the jet and
the light. The loop's values wrap (values[200] == values[0]). The jet's burnout follows flamer_stop's
(the slap's short envelope), never flamer_rumble's.

Recordings (lib/, credited in audio/credits/flamer.json): WWS "Tapping of a blast furnace" (CC BY 4.0;
the whoomphs' roar texture), "Pressurized fire" (public domain; the whoomph's fireball body), WWS
"Bonfire burning" (CC BY 4.0; the whoomphs' crackle), Gravity Sound "Metal pole hit" (CC BY 4.0; the
valves' iron and the slap's metal grain), "Water vaporizing on hot stones" (public domain; the vent's
steam), Gravity Sound "Tight door lock" (CC BY 4.0; the lever clack). Synthesis does the rest.

Nobody can listen in this pipeline: every judgement is from measurements and spectrograms.

Usage (from the project root):
  python3 audio/flamer.py [names...]                       render the UNMASTERED files (all seven)
  flock /tmp/gp_ps2.lock python3 audio/ps2.py flamer        master them (24 kHz store, loop cyclic)
  python3 audio/flamer.py --env                             write flamer_env.json from the mastered files
  python3 audio/flamer.py --check                           print the spec 7.2 metrics of the mastered files

Targets missed on purpose: see REASONS (printed by --why).
"""
import json
import os
import sys
import warnings

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True                  # no __pycache__ in audio/ (a Godot resource folder)
import numpy as np  # noqa: E402
import ps2  # noqa: E402
import ps2fx as fx  # noqa: E402

SR = fx.SR
GEN = "flamer"
OUT = os.path.join(HERE, "flamer")
NAMES = ["flamer_ignite", "flamer_loop", "flamer_stop", "flamer_relight", "flamer_vent", "flamer_dry",
         "flamer_rumble"]
SEEDS = {n: 6600 + 17 * i for i, n in enumerate(NAMES)}

IGNITE_AT = 3.000            # the whoomph's main transient (spec: 3.000 +- 0.005 s): the end of the charge
IGNITE_LEN = 3.36            # spec 3.30-3.40
LOOP_LEN = 4.00              # spec: exactly 4.00 s (a multiple of 40 ms)
RELIGHT_AT = 0.030
STOP_LEN = 0.80              # the slap's render (cut at -72 dB: ~0.627 s)
RUMBLE_LEN = 2.60            # the rumble's render (silent from ZERO_AT, trimmed to ~2.51 s)
HOT_T = 1.0                  # weapon_rig.gd FLAME_HOT_T: the meter held full after a release
VENT_T = 1.5                 # weapon_rig.gd FLAME_VENT_T: then it drains to 0
ZERO_AT = HOT_T + VENT_T     # 2.5 s: the meter reaches zero and the rumble stops

# levels on the MASTERED file (spec 7.2): Mmax for the one-shots, integrated for the loop
TARGET = {"flamer_ignite": ("M", -9.4), "flamer_loop": ("I", -13.6), "flamer_stop": ("M", -13.5),
          "flamer_relight": ("M", -9.2), "flamer_vent": ("M", -16.6), "flamer_dry": ("M", -11.3),
          "flamer_rumble": ("M", -17.9)}
# the ignite's build, momentary loudness (400 ms window centred on t) on the mastered file
BUILD_AIM = {1.0: -21.0, 2.5: -14.5}

REASONS = {
    "flamer_ignite": "build at 1.0 s aimed at -21 and at 2.5 s at -14.5 (spec about -26 +-3 and -18.5; "
                     "were -24 / -18.5): the request was a start-up 'filled with ferocity', a screeching "
                     "grind, so the build is 3-4 dB louder all the way, only ~3-4 dB under the whoomph in "
                     "its last 0.3 s. Mmax -9.4 (spec -10): the loudest 400 ms straddles the build's end and "
                     "the whoomph, so at -10 the louder build pulled the whoomph down; -9.4 keeps the whoomph "
                     "at least as loud as before the sub harmonics and the iron rings were added. Its "
                     "ferocity jumps at 2.0-2.1 s on purpose: the jet and light flare with the screech's catch.",
    "flamer_loop": "integrated -13.6 (spec -15): the sub is ~6 dB up (the request: sub bass, especially "
                   "on the firing), which alone pulled the roar's mids and highs down ~1.2 dB at the same "
                   "loudness; -13.6 keeps them where they were (K-weighted >200 Hz -16.8 before and after).",
    "flamer_stop/relight/vent/dry": "Mmax aims up (-13.5, -9.2, -16.6, -11.3; were -14, -11, -18, -13) to "
                   "pay for their new sub booms and the booms' 75-230 Hz harmonics (the relight's aim lands "
                   "~0.8 dB under it on the mastered file, at Mmax -10.0): the mids and highs within ~0.4 dB "
                   "of before.",
    "flamer_rumble": "Mmax -17.9 (was -24.5, then -19.5 before its sub was raised 6 dB and -18.4 before the sub's harmonics), ~4.5 dB under the loop while HOT, and its decay is meter ** 0.45 "
                     "(was linear): at -24.5 with half its energy below 80 Hz it sank under the ambience by "
                     "half a bar, though the request is that it lasts until the bar is empty. Now its "
                     "150-400 Hz band (what a TV plays) is still ~2-3 dB over the furnace ambience at a "
                     "tenth of a bar, and it closes over 60 ms at the bar's zero.",
}

# the natural end of each one-shot: from the last point above (dB re peak), an exponential decay (t60 s)
# (flamer_stop ends on its own cosine and flamer_rumble on the meter's zero: no tail for them)
TAIL = {"flamer_relight": (-50.0, 0.2), "flamer_vent": (-50.0, 0.12), "flamer_dry": (-54.0, 0.12)}

ENV_HOP, ENV_WIN, ENV_FLOOR, ENV_CEIL = 0.02, 0.05, -45.0, -5.0


# ------------------------------------------------------------------ building blocks

def n_(t):
    return int(round(t * SR))


def lfo(dur, lo, hi, rng):
    """Smooth random motion with its energy between lo and hi Hz, unit standard deviation."""
    n = n_(dur)
    w = rng.standard_normal(n + SR)
    w = fx.lowpass(w, SR, hi, 2, zero_phase=True)
    if lo > 0:
        w = fx.highpass(w, SR, lo, 1, zero_phase=True)
    w = w[SR // 2:SR // 2 + n]
    return w / (np.std(w) + 1e-12)


def shape(points, dur, curve="lin"):
    return fx.env(points, dur, SR, curve=curve)


def norm(x):
    return x / (np.abs(x).max() + 1e-12)


def knock(rng, freqs, t60s, gains=None, exc_ms=0.8, lp=9000.0, dur=None):
    """A struck body: a short noise burst through resonant modes (iron, brass, a valve)."""
    n = max(4, n_(exc_ms / 1000))
    e = rng.standard_normal(n) * np.exp(-np.arange(n) / (n / 3.0))
    e = fx.lowpass(e, SR, lp, 2)
    y = fx.modes(e, SR, freqs, t60s, gains, dur if dur is not None else 1.3 * float(np.max(t60s)))
    return norm(y)


def tick(rng, ms, lo, hi):
    """A tiny band-passed click (a spark, a detent)."""
    n = max(4, n_(ms / 1000))
    y = fx.bandpass(rng.standard_normal(n), SR, lo, hi, 2) * np.exp(-np.arange(n) / (n / 4.0))
    return norm(y)


def friction(rng, dur, lo, hi, grain_hz, depth=0.8, smooth_ms=2.0, res=()):
    """Rubbing, scraping, grinding: band-passed noise whose level jumps grain by grain (stick-slip),
    optionally through resonances res = [(f, q, gain_db), ...]."""
    n = n_(dur)
    nz = fx.bandpass(rng.standard_normal(n), SR, lo, hi, 2)
    k = max(2, int(n * grain_hz / SR))
    g = rng.uniform(1 - depth, 1, k) ** 2
    pos = np.sort(rng.uniform(0, n, k)).astype(int)
    env = np.interp(np.arange(n), pos, g)
    env = fx.lowpass(env, SR, 1000.0 / smooth_ms, 1)
    y = nz * np.abs(env)
    if res:
        y = y + sum(fx.resonator(y, SR, f, q) * fx.undb(gd) for f, q, gd in res)
    return norm(y)


def damp(x, t60):
    t = np.arange(len(x)) / SR
    return x * np.exp(-6.9078 * t / t60)


_cache = {}


def src(cr, out, name, use, start, length, ratio=1.0, hp=None, lp=None, fade_ms=3.0):
    """A stretch of a library recording (start, length in s of the file), pitched by ratio (varispeed),
    filtered, faded at both ends, peak 1; credited to audio/<out>."""
    key = (name, start, length)
    if key not in _cache:
        x, _, _ = fx.load(name, start, start + length, sr=SR, quiet=True)
        _cache[key] = x
    cr.use(out, name, "%s (%.3f-%.3f s of the file%s)" % (
        use, start, start + length, "" if ratio == 1.0 else ", pitched x%.2f" % ratio))
    x = _cache[key].copy()
    if ratio != 1.0:
        x = fx.pitch(x, ratio)
    if hp:
        x = fx.highpass(x, SR, hp, 2)
    if lp:
        x = fx.lowpass(x, SR, lp, 2)
    x = fx.fade_in(x, SR, 0.5)
    x = fx.fade_out(x, SR, fade_ms)
    return norm(x)


def fit(x, n):
    x = np.asarray(x, float)
    return x[:n] if len(x) >= n else np.concatenate([x, np.zeros(n - len(x))])


def at(x, t, n):
    """x placed t s into a buffer of n samples."""
    y = np.zeros(n)
    i = n_(t)
    if i >= n:
        return y
    k = min(len(x), n - i)
    y[i:i + k] = x[:k]
    return y


# ------------------------------------------------------------------ the roar (the whoomphs' bloom, the relight)

LOW_GAIN = 0.9
ROAR_SUB = 0.95             # the roar's sub flutter (35-95 Hz; was 0.55)


def roar(cr, out, dur, rng, rec_start=41.0, swell_db=2.4, bright=1.0):
    """The burning jet, dur s: dense turbulent combustion noise in the low mids that roils (its
    brightness and level wander at 2-12 Hz), the pressurised jet's hiss, fuel crackle, a low flutter
    and the furnace recording's real texture. Returns (mix, stems) at roughly unit RMS."""
    n = n_(dur)
    # body: turbulence centred in the low mids, a moving low-pass (the flame front's roll)
    w = rng.standard_normal(n)
    body = fx.bandpass(w, SR, 100, 2200, 2)
    body = fx.peak(body, SR, 190, 5.0, 0.9)
    body = fx.peak(body, SR, 480, 3.0, 1.0)
    body = fx.peak(body, SR, 900, 1.5, 1.2)
    fc = 1400 * bright * 2 ** (0.75 * np.clip(lfo(dur, 1.5, 9, rng), -2.5, 2.5))
    body = fx.sweep(body, SR, fc, 0.8, "lp")
    body = body / (np.std(body) + 1e-12)
    # the furnace recording: real combustion, the sub and its tonal whine taken out
    rec = src(cr, out, "wws_tappingofablastfurnace", "roar texture (the furnace's burner)", rec_start, dur + 0.05,
              ratio=1.0, hp=110, lp=6000, fade_ms=1.0)[:n]
    rec = fx.bandstop(fx.bandstop(rec, SR, 6300, 7200, 2), SR, 3700, 4300, 1)
    rec = fx.lowshelf(rec, SR, 200, -3.0)
    rec = fit(rec, n) / (np.std(rec) + 1e-12)
    # jet hiss: the pressurised fuel leaving the nozzle (2-6 kHz), flickering faster
    hiss = fx.bandpass(rng.standard_normal(n), SR, 2200, 6000, 2)
    hiss = hiss * fx.undb(1.8 * np.clip(lfo(dur, 4, 20, rng), -2.5, 2.5))
    hiss = hiss / (np.std(hiss) + 1e-12)
    # fuel crackle: synthetic pops + the bonfire's
    crk = fx.crackle(dur, SR, 26, rng, (0.3, 2.5), (-22, 0))
    crk = fx.bandpass(crk, SR, 700, 5500, 2)
    bon = src(cr, out, "wws_bonfireburning", "fuel crackle (high-passed)", 2.0 + (rec_start % 7), dur + 0.05,
              hp=900, lp=7000, fade_ms=1.0)
    bon = fit(bon, n)
    crk = crk / (np.std(crk) + 1e-12) + 0.7 * bon / (np.std(bon) + 1e-12)
    crk = crk / (np.std(crk) + 1e-12)
    # sub flutter: the jet's low pulsing, kept low
    sub = fx.lowpass(fx.noise(dur, SR, "brown", rng), SR, 95, 2)
    sub = fx.highpass(sub, SR, 35, 2)
    sub = sub * (1 + 0.6 * np.clip(lfo(dur, 5, 11, rng), -1.6, 1.6))
    sub = sub / (np.std(sub) + 1e-12)
    # low body: the fireball's chest (80-250 Hz), heaving with the slow surges
    low = fx.bandpass(rng.standard_normal(n), SR, 75, 260, 2)
    low = fx.peak(low, SR, 150, 4.0, 1.0)
    low = low * fx.undb(2.0 * np.clip(lfo(dur, 1.5, 7, rng), -2, 2))
    low = low / (np.std(low) + 1e-12)
    y = (0.9 * body + 0.7 * rec + 0.40 * hiss + 0.22 * crk + ROAR_SUB * sub + LOW_GAIN * low)
    # the swell: the whole roar surges +-3 dB at 2-12 Hz (slower surges carry more of it)
    sw = 0.65 * lfo(dur, 2, 5, rng) + 0.45 * lfo(dur, 5, 12, rng)
    sw = sw / (np.std(sw) + 1e-12)
    y = y * fx.undb(swell_db * np.clip(sw, -1.3, 1.3))
    y = fx.saturate(y / (np.std(y) * 4.0), 7.0, "tanh", mix=0.55)       # grit in the loud surges
    y = fx.highpass(y, SR, 45, 2)
    return y / (np.std(y) + 1e-12)


WH_SUB_F = (66.0, 38.0)     # Hz: the whoomph's sub boom, start -> end
WH_SUB_TAU = 0.15
WH_SUB_DB = -6.0
WH_HARM_DB = -10.0          # the boom's 75-230 Hz saturation products re the boom (its weight on a TV)


def whoomph(cr, out, rng, size=1.0, t20=0.12, dur=0.42, bloom=True, crest=7.5):
    """A fuel-air ball catching: a broadband crack (attack < 1 ms), a 60-300 Hz fireball body (the
    pressurized-fire recording pitched down plus a falling thump), the roar blooming out of it.
    Returns a signal whose transient is at sample 0."""
    n = n_(dur)
    t = np.arange(n) / SR
    tau = t20 / np.log(10)                              # -20 dB at t20
    crack = fx.bandpass(rng.standard_normal(n), SR, 300, 8000, 2) * np.exp(-t / 0.006)
    crack[:n_(0.0004)] *= np.linspace(0, 1, n_(0.0004))
    f = 55 + 120 * np.exp(-t / 0.05)
    thump = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (0.9 * tau))
    thump = thump * (1 - np.exp(-t / 0.0015))
    ball = src(cr, out, "pressurized_fire", "fireball body (pitched down)", 0.35, dur * 0.85 + 0.05, ratio=0.85,
               hp=55, lp=3000, fade_ms=2.0)
    ball = fx.peak(fx.highpass(fit(ball, n), SR, 60, 2), SR, 160, 4.0, 0.9)
    ball = norm(ball) * np.exp(-t / tau) * (1 - np.exp(-t / 0.002))
    body = fx.bandpass(rng.standard_normal(n), SR, 60, 320, 2)
    body = norm(body) * np.exp(-t / tau) * (1 - np.exp(-t / 0.0012))
    burst = fx.bandpass(rng.standard_normal(n), SR, 250, 5000, 2)
    burst = fx.peak(burst, SR, 700, 4.0, 0.8)
    burst = norm(burst) * np.exp(-t / (0.55 * tau)) * (1 - np.exp(-t / 0.0008))
    # the fireball's pressure wave: a sub boom falling 64 -> 33 Hz, longer than the body, heaving
    fs = WH_SUB_F[1] + (WH_SUB_F[0] - WH_SUB_F[1]) * np.exp(-t / 0.07)
    boom = np.sin(2 * np.pi * np.cumsum(fs) / SR) * (1 - np.exp(-t / 0.003)) * np.exp(-t / (WH_SUB_TAU * size))
    boom = boom * np.exp(0.25 * np.clip(lfo(dur, 6.0, 22.0, rng), -2.5, 2.5))
    boom = norm(boom)
    bh = norm(sub_harm(boom / (np.std(boom) + 1e-12), 12.0, 0.4)) * np.abs(boom).max()
    layers = [(crack, 0, -1), (thump, 0, -2), (ball, 0, -3), (body, 0, -4), (burst, 0, -2), (boom, 0, WH_SUB_DB),
              (bh, 0, WH_SUB_DB + WH_HARM_DB)]
    if bloom:
        r = roar(cr, out, dur, rng, rec_start=52.0, swell_db=1.5, bright=1.3)
        bl = r * (1 - np.exp(-t / 0.012)) * np.exp(-t / (1.4 * tau))
        layers.append((norm(bl), 0, -6))
    y = fx.mix(layers, SR, dur)
    y = fx.saturate(norm(y), 6.0 * size, "asym", mix=0.7)
    y = fx.limit_to_crest(norm(y), SR, crest, release_ms=40.0)       # dense: its loudest 400 ms near its peak
    return norm(y)



# ------------------------------------------------------------------ the start-up's screech (measured numbers)
#
# The screech is synthesised from MEASUREMENTS of a reference clip's isolated screech (numbers only:
# no file of the clip is read). Measured: the 120 ms-smoothed centre frequency (CONTOUR), the whistle
# band's 25 ms level re its body (LEVEL), the energy around the slow centre (PROFILE), the sub-line
# statistics (fragments of median ~85 ms, ~3.3 alive at once, the strongest two 80-150 Hz apart, the 2nd
# 5 dB and the 3rd 9.5 dB under the strongest, each wandering +-18 Hz with ~4 Hz fast jitter, the
# strongest line's offset +-61 Hz at 2-20 Hz: their beating gives the measured AM, 3 dB std, 57 % at
# 40-160 Hz), the 2nd harmonic (absent in the lead-in, -16 dB over the body), the attack (+14 dB in
# ~30 ms) and the flame bed's 1/3-octave envelope early and late (BED_*) and its roil (2.6 dB, 1-12 Hz).
# Ignite time = clip time + SCREECH_MAP: the clip's attack lands at 2.018 s (67 % charge).

SCREECH_TAKE = 7127          # the screech's seed (of 7101-7140 the closest to the clip in AM and envelope)
SCREECH_MAP = 0.20
# the screech's centre (Hz), 120 ms-smoothed, clip time 0.90 .. 3.35 s step 0.05
CONTOUR_T0, CONTOUR_DT = 0.90, 0.05
CONTOUR = [3537, 3647, 3703, 3731, 3748, 3758, 3763, 3766, 3769, 3774, 3779, 3783, 3784, 3783, 3780, 3775,
           3768, 3759, 3752, 3749, 3752, 3763, 3781, 3805, 3835, 3868, 3903, 3939, 3975, 4009, 4039, 4064,
           4086, 4107, 4127, 4146, 4162, 4173, 4177, 4178, 4177, 4174, 4168, 4155, 4128, 4086, 4026, 3951,
           3862, 3748]
# the whistle band's (2.8-5.2 kHz) 25 ms RMS in dB re its body (1.9-3.35 s), clip time 0.85 .. 3.475 step 0.025
LEVEL_T0, LEVEL_DT = 0.85, 0.025
LEVEL = [-43.4, -25.4, -15.4, -13.6, -18.7, -19.7, -14.2, -12.9, -9.2, -8.2, -7.5, -11.1, -9.6, -4.6, -4.4, -6.8,
         -12.8, -14.4, -15.4, -15.8, -13.1, -7.9, -9.7, -9.5, -8.9, -8.7, -12.2, -6.9, -6.6, -9.7, -12.6, -27.5,
         -17.5, -10.9, -9.5, -9.4, -23.8, -30.0, -11.7, 0.1, 3.0, 2.7, 3.0, 3.4, -1.8, 1.2, 2.1, 3.3, 3.0, 1.7,
         1.5, 3.0, 1.9, 1.2, 0.0, -0.3, 2.3, 1.1, 0.0, 1.2, 0.3, 0.0, -0.7, -0.9, -0.8, -2.5, -2.4, -3.2, -3.3,
         0.4, 0.7, -0.9, -1.5, -0.3, -0.6, -0.4, -1.1, -2.1, 0.8, -0.1, 0.8, -1.8, -4.3, -1.7, -3.3, -1.3,
         -0.7, -1.5, -2.1, -4.1, -0.6, -1.3, -2.0, -0.1, -0.2, -1.7, -1.5, -0.1, 0.3, -2.0, -0.7, -0.1, -6.9,
         -22.0, -41.3, -78.5]
# the energy around the slow centre (dB re max, offset Hz), over the body
PROFILE_OFF = [-450, -400, -350, -300, -250, -200, -150, -100, -50, 0, 50, 100, 150, 200, 250, 300, 350, 400, 450]
PROFILE_DB = [-44.8, -32.5, -21.3, -17.9, -16.7, -15.0, -10.5, -3.9, -1.6, -1.5, -1.5, -2.9, -7.8, -13.7, -17.8,
              -29.3, -39.3, -49.8, -62.2]
# the flame bed's 1/3-octave envelope (dB), early and late, the screech bands interpolated over (the lows
# under 250 Hz left to the pump)
BED_F = [150, 250, 315, 500, 800, 1000, 1250, 1600, 2000, 2500, 3150, 4000, 5000, 6300, 8000, 10000, 12500]
BED_EARLY = [-34, -26, -22, -22, -24, -22, -21, -15, -6, 0, -4, -3, -1, -7, -14, -35, -42]
BED_LATE = [-16, -8, -4, -3, -12, -7, -9, -4, -9, -9, -8, -5, -3, -6, -10, -15, -15]
# the start-up's mix (re the whoomph, before the level is set)
W_SCREECH, W_BED, W_THRUM, W_SUCK = 0.045, 0.030, 0.050, 0.04


def _c_at(ts):
    return np.interp(ts, CONTOUR_T0 + CONTOUR_DT * np.arange(len(CONTOUR)), CONTOUR)


def _l_at(ts):
    return np.interp(ts, LEVEL_T0 + LEVEL_DT * np.arange(len(LEVEL)), LEVEL)


def _smooth(x, k):
    if k <= 1:
        return x
    w = np.hanning(k + 2)[1:-1]
    return np.convolve(np.pad(x, (k, k), mode="edge"), w / w.sum(), mode="same")[k:-k]


def screech_tracks(t):
    """The screech's centre frequency (Hz) and level (dB re its body) along the ignite, per sample."""
    MAP = SCREECH_MAP
    ts = t - MAP
    fc = _c_at(np.clip(ts, 1.05, 2.90))
    # 0.35-1.25: the whistle emerging, sliding up into the clip's lead-in (an extension of the clip)
    u = np.clip((t - 0.35) / (1.25 - 0.35), 0, 1)
    pre = 3100 + (_c_at(1.05) - 3100) * (1 - (1 - u) ** 2)
    fc = np.where(t < 1.25, pre, fc)
    # the last push: +40 Hz over 2.70-3.00 on top of the clip's plateau, so the apex lands on the
    # ignition; then it droops as it dies
    up = np.clip((t - 2.70) / 0.30, 0, 1)
    fc = fc + 40 * up * up * (3 - 2 * up) * (t <= 3.0) + 40 * (t > 3.0)
    fc = fc - 110 * np.clip((t - 3.0) / 0.22, 0, 1) ** 1.2
    # level: the clip's lead-in and body (lightly smoothed, the attack kept raw)
    hop = n_(0.005)
    tg = t[::hop]
    lv = _l_at(np.clip(tg - MAP, LEVEL_T0, 3.30))
    lv_s = _smooth(lv, 9)                                    # ~45 ms: the dips kept, the 25 ms grain off
    lv = lv_s + 3.5 * (tg - MAP < 1.78)                      # (the lead-in matched to the clip: -11.7 dB re body)
    # the attack from the clip's 2 ms envelope: the dip, then +14 dB in ~30 ms (clip time)
    ta = tg - MAP
    atk = np.interp(ta, [1.755, 1.770, 1.786, 1.792, 1.800, 1.808, 1.816, 1.826, 1.845],
                    [-20.0, -27.0, -29.0, -17.0, -13.5, -8.0, -4.0, 1.5, 3.0])
    lv = np.where((ta > 1.755) & (ta < 1.845), atk, lv)
    # after the catch: the fine level motion kept, its slow sag taken out (the climb below replaces it),
    # the bark of the catch: +2.5 dB decaying over ~0.15 s
    bd = ta >= 1.845
    trend = _smooth(np.where(bd, lv, np.nan)[bd], 80)
    lv[bd] = lv[bd] - trend + 2.5 * np.exp(-(ta[bd] - 1.845) / 0.15)
    # the faint extension before the clip's lead-in
    ue = np.clip((tg - 0.35) / (1.0 - 0.35), 0, 1)
    ext = -40 + 28 * ue ** 0.7                               # -40 -> -12 dB by 1.0 s, held to the lead-in
    lv = np.where(tg < 1.15, ext, np.where(tg < 1.25, ext + (lv - ext) * (tg - 1.15) / 0.10, lv))
    # screaming up: +1.5 dB over 2.2-2.6, +4 dB more over 2.6-2.95
    lv = lv + 1.5 * np.clip((tg - 2.2) / 0.4, 0, 1) + 4.0 * np.clip((tg - 2.6) / 0.35, 0, 1) ** 1.5
    # into the whoomph: a 6 dB duck over 2.984-3.000, held under the fireball, then the death
    duck = -6.0 * np.clip((tg - 2.984) / 0.016, 0, 1)
    die = np.where(tg > 3.04, -(tg - 3.04) / 0.20 * 55.0, 0.0)          # ~-55 dB by 3.24 s
    lv = lv + duck + die
    lv = np.where(tg < 0.35, -120.0, lv)
    return fc, np.interp(t, tg, lv)


def screech_grains(t, fc, rng, h2_db):
    """The sub-line cluster: short sinusoidal fragments (Poisson onsets, lognormal lengths, each with
    its own glide, wobble, jitter, swell and level) around a wandering centre, on the measured profile;
    the 2nd harmonic is each fragment doubled."""
    N = len(t)
    off_grid = np.arange(-450, 451, 5.0)
    p = 10 ** (np.interp(off_grid, PROFILE_OFF, PROFILE_DB) / 10)
    cdf = np.cumsum(p) / p.sum()
    y1 = np.zeros(N)
    y2 = np.zeros(N)
    conc, med, sig = 3.0, 0.15, 0.50
    rate = conc / (med * np.exp(sig * sig / 2))
    # the cluster's centre wanders (the strongest line: +-61 Hz, mostly 2-20 Hz)
    wan = 0.8 * lfo(IGNITE_LEN, 2.0, 5.0, rng) + 0.45 * lfo(IGNITE_LEN, 5.0, 12.0, rng)
    wan = 45.0 * wan / (np.std(wan) + 1e-12)
    onsets = []
    tt = 0.30
    while tt < 3.32:
        onsets.append((tt, float(np.clip(med * np.exp(sig * rng.standard_normal()), 0.05, 0.36)), None))
        tt += rng.exponential(1.0 / rate)
    # the catch: three fresh lines strike up together on the attack
    for k in range(3):
        onsets.append((1.797 + SCREECH_MAP + 0.004 * k, rng.uniform(0.14, 0.22), 0.012 / 0.18))
    for tt, d, ka_force in onsets:
        a0, a1 = n_(tt), min(N, n_(tt + d))
        if a1 - a0 <= 16:
            continue
        n = a1 - a0
        tl = np.arange(n) / SR
        # where it sits re the wandering centre: drawn from the measured profile, shrunk 0.8 (0.62 in the
        # narrower lead-in; the profile also holds the centre's wander and the analysis window's smear)
        off = (0.62 if tt < 1.99 else 0.80) * np.interp(rng.uniform(), cdf, off_grid)
        slope = rng.normal(0, 900.0)                          # Hz/s: its own glide
        wob_f = rng.uniform(5, 15)
        wob = rng.normal(0, 22.0) * np.sin(2 * np.pi * wob_f * tl + rng.uniform(0, 6.28))
        jit = fx.lowpass(rng.standard_normal(n + 400), SR, 45, 4)[400:]
        jit = 4.0 * jit / (np.std(jit) + 1e-12)
        f = fc[a0:a1] + wan[a0:a1] + off + slope * (tl - d / 2) + wob + jit
        ph = 2 * np.pi * np.cumsum(f) / SR + rng.uniform(0, 2 * np.pi)
        # its swell: a skewed plateau (cosine tapers, 25-50 % of it each), a little level flutter
        ka, kr = rng.uniform(0.25, 0.5), rng.uniform(0.25, 0.5)
        if ka_force is not None:
            ka = ka_force
        u = tl / d
        w = np.minimum(np.minimum(u / ka, (1 - u) / kr), 1.0)
        w = np.sin(0.5 * np.pi * np.clip(w, 0, 1)) ** 2
        fl = fx.lowpass(rng.standard_normal(n + 400), SR, 25, 4)[400:]
        w = w * fx.undb(1.2 * fl / (np.std(fl) + 1e-12))
        g = fx.undb(rng.normal(0, 5.0))
        y1[a0:a1] += g * w * np.sin(ph)
        h = fx.undb(np.interp(tt + d / 2, t[::480], h2_db[::480]) + rng.normal(0, 3.0))
        if (2 * f).max() < 11000:
            y2[a0:a1] += g * h * w * np.sin(2 * ph + rng.uniform(0, 6.28))
    return y1, y2


def screech_noise(t, fc, rng, bw=190.0):
    """The noisy part of the whistle: complex white noise low-passed to +-bw, moved up to the centre
    (and its 2nd harmonic), plus a wider, weaker skirt band leaning low."""
    N = len(t)

    def lp(cut, order):
        return fx.lowpass(rng.standard_normal(N + 2000), SR, cut, order)[2000:]
    z = rng.standard_normal(N + 2000) + 1j * rng.standard_normal(N + 2000)
    zr = fx.lowpass(z.real, SR, bw, 8)[2000:]
    zi = fx.lowpass(z.imag, SR, bw, 8)[2000:]
    ph = 2 * np.pi * np.cumsum(fc) / SR
    y1 = zr * np.cos(ph) - zi * np.sin(ph)
    zr2, zi2 = lp(1.6 * bw, 4), lp(1.6 * bw, 4)
    y2 = zr2 * np.cos(2 * ph) - zi2 * np.sin(2 * ph)
    zr3, zi3 = lp(1.45 * bw, 8), lp(1.45 * bw, 8)
    ph3 = ph - 2 * np.pi * 50.0 * np.arange(N) / SR
    y3 = zr3 * np.cos(ph3) - zi3 * np.sin(ph3)
    return y1 / (np.std(y1) + 1e-12), y2 / (np.std(y2) + 1e-12), y3 / (np.std(y3) + 1e-12)


def screech(rng, noise_share=0.22):
    """The start-up's screech, IGNITE_LEN s (above 2 kHz)."""
    from scipy.ndimage import uniform_filter1d
    N = n_(IGNITE_LEN)
    t = np.arange(N) / SR
    fc, lvl = screech_tracks(t)
    # the 2nd harmonic's level re the fundamental (dB), along the ignite
    h2 = np.interp(t, [0, 1.95, 2.03, 2.4, 2.6, 2.95, 3.1, 3.4], [-56, -56, -17.5, -16, -13.5, -14.5, -16.5, -17.5])
    g1, g2 = screech_grains(t, fc, rng, h2)
    n1, n2, n3 = screech_noise(t, fc, rng)
    n1 = np.sqrt(0.8) * n1 + np.sqrt(0.2) * n3
    body = (t > 2.1) & (t < 2.9)
    sd = np.std(g1[body]) + 1e-12
    g1, g2 = g1 / sd, g2 / sd
    fund = np.sqrt(1 - noise_share) * g1 + np.sqrt(noise_share) * n1
    harm = np.sqrt(1 - noise_share) * g2 + np.sqrt(noise_share) * n2 * fx.undb(h2)
    # the fragments' own slow power wander (> 0.25 s) taken out, so the level follows the envelope; the
    # fast motion (the beating, the fragments coming and going) stays
    # the last 0.5 s: the line widens into a fuzz (its own rng: the takes above stay as they were)
    krng = np.random.default_rng(SCREECH_TAKE + 3000)
    z = krng.standard_normal(N + 2000) + 1j * krng.standard_normal(N + 2000)
    zr = fx.lowpass(z.real, SR, SKIRT_BW, 4)[2000:]
    zi = fx.lowpass(z.imag, SR, SKIRT_BW, 4)[2000:]
    ph = 2 * np.pi * np.cumsum(fc) / SR
    sk = zr * np.cos(ph) - zi * np.sin(ph)
    sk = sk / (np.std(sk) + 1e-12) * (np.std(fund[body]) + 1e-12)
    ks = np.interp(t, SKIRT_T, SKIRT_SHARE)
    fund = np.sqrt(1 - ks) * fund + np.sqrt(ks) * sk
    pw = np.sqrt(uniform_filter1d(fund ** 2, n_(0.25)) + 1e-6)
    core = harsh((fund + harm) / pw, t, fc, np.random.default_rng(SCREECH_TAKE + 1000))
    y = core * fx.undb(lvl)
    return fx.highpass(y, SR, 1500, 2)


# ------------------------------------------------------------------ the start-up's ferocity
#
# The reference clip's screech (measured on its isolated stem and on the mix around it) is not a clean
# whistle: its 2.5-6 kHz envelope is modulated right up to 400 Hz (the modulation spectrum 50-400 Hz only
# ~10 dB under its 2-50 Hz part; the clean fragments' fell ~20-25 dB by 150 Hz), the line sits in a fuzz
# +-200-300 Hz wide, the mix round it is dense and broadband (0.8-2 kHz and 5-11 kHz each only 5-8 dB
# under 2-5 kHz; crest 9-10 dB against the old render's 13), and its lower lines (1.9-2.1 kHz) and a
# 2.9 kHz line run under it. So the screech is driven: a stick-slip CHATTER (a jittered pulse train,
# 70 -> 135 Hz as the pressure climbs) and a rough 40-280 Hz flutter amplitude-modulate it, a saturating
# waveshaper (asymmetric: the 8 kHz 2nd harmonic and the sub-lines' intermodulation fuzz) whose drive
# rises with the charge, and a period-doubled under-tone at half the screech's pitch; under it all a
# GRIND: metal-on-metal scrape (stick-slip noise through a set of inharmonic iron modes, its own chatter),
# and a SUB ROAR (the fuel line's pressure, 30 -> 52 Hz, turbulent, saturated so its harmonics reach a
# small speaker) that climbs with the charge.
HARSH_T = [0.35, 1.25, 1.95, 2.03, 2.60, 2.95, 3.40]
HARSH_DEPTH = [0.30, 0.70, 0.75, 0.75, 0.80, 0.90, 0.90]      # the chatter's and flutter's AM depth
HARSH_DRIVE = [4.0, 8.0, 9.0, 15.0, 16.0, 20.0, 20.0]          # dB into the waveshaper
CHATTER_HZ = (70.0, 135.0)
SUBH_DB = (-24.0, -13.0)     # the under-tone (half the pitch) re the screech: lead-in, body
GRIND_RES = [(430, 9, -2.0), (690, 12, 0.0), (1170, 26, 6.0), (1890, 30, 8.0), (2940, 36, 9.0),
             (4630, 40, 7.0), (6210, 44, 5.0), (7440, 46, 3.0), (9120, 50, 1.0)]    # (Hz, Q, dB): the iron's modes
GRIND_T = [0.20, 0.70, 1.25, 1.95, 2.00, 2.05, 2.60, 2.95, 2.985, 3.000, 3.12]
GRIND_DB = [-60.0, -26.0, -16.0, -11.0, -11.0, -4.0, -4.5, 1.0, 0.0, -9.0, -70.0]
BSUB_F = (36.0, 56.0)        # the sub roar's fundamental over the charge
BSUB_T = [0.04, 0.45, 1.25, 1.95, 2.05, 2.60, 2.95, 2.985, 3.000, 3.06]
BSUB_DB = [-60.0, -16.0, -9.0, -5.5, -2.5, -2.5, 1.0, 1.0, -6.0, -60.0]
W_GRIND, W_BSUB = 0.060, 0.075
DENSE_K = 1.9
BSUB_HARM = 0.45             # the sub roar's own saturation products (75-230 Hz) re its unit RMS (a TV's share)
# the iron singing under the grind: fixed sharp lines (measured on the clip: 2067, 2939 and ~6.2 kHz, steady
# while the screech glides; the 2939 line within ~1-3 dB of the screech's peak), (Hz, dB re the strongest)
RINGS = [(2067.0, -4.0), (2939.0, 0.0), (6195.0, -7.0)]
RING_BW = 9.0                # Hz: each line's half-width (its slow wander)
RING_T = [0.40, 1.25, 1.95, 2.05, 2.95, 2.985, 3.000, 3.12]      # their level: steady from the catch on
RING_DB = [-60.0, -12.0, -6.0, 0.0, 0.5, 0.0, -9.0, -70.0]
W_RING = 0.016
# the screech's skirt in its last 0.5 s (the clip's line sits in a fuzz ~+-500 Hz wide there: -20 dB width
# 1071 Hz, flatness 0.30 at 3-5 kHz): a wide noise band round the centre, driven with it
SKIRT_T = [2.58, 2.80, 3.40]
SKIRT_SHARE = [0.0, 0.40, 0.40]
SKIRT_BW = 520.0


def _drive(x, drive_db, bias=0.25, over=4):
    """Asymmetric tanh with a per-sample drive (dB), 4x oversampled; output re-levelled to the input's
    slow (0.2 s) RMS so the level envelope stays the caller's."""
    from scipy.ndimage import uniform_filter1d
    from scipy.signal import resample_poly
    g = fx.undb(np.asarray(drive_db, float) * np.ones(len(x)))
    u = resample_poly(x * g, over, 1)
    w = np.tanh(u + bias) - np.tanh(bias)
    w = resample_poly(w, 1, over)[:len(x)]
    w = w - fx.lowpass(w, SR, 20.0, 2, zero_phase=True)         # (the asymmetry's DC drift out)
    k = n_(0.2)
    a = np.sqrt(uniform_filter1d(x ** 2, k) + 1e-9)
    b = np.sqrt(uniform_filter1d(w ** 2, k) + 1e-9)
    return w * a / b


def dense(x, k=2.0, win=0.05):
    """PS2 density, the envelope kept: x over its own 50 ms RMS through a tanh knee at k sigma (the
    spikes of the chatter and the crackle squashed into the body: the crest down ~2-3 dB)."""
    from scipy.ndimage import uniform_filter1d
    r = np.sqrt(uniform_filter1d(x ** 2, n_(win)) + 1e-12)
    rr = np.maximum(r, r.max() * 1e-3)
    return np.tanh(x / (k * rr)) * k * rr


def chatter(t, rng, lo, hi, sharp=3.0):
    """Stick-slip: a jittered pulse train, its rate rising lo -> hi over the charge, each slip's
    strength different; zero mean, unit std."""
    dur = len(t) / SR
    u = np.clip((t - 0.35) / 2.65, 0, 1)
    rate = (lo + (hi - lo) * u ** 1.2) * (1 + 0.12 * np.clip(lfo(dur, 1.0, 8.0, rng), -2, 2))
    ph = 2 * np.pi * np.cumsum(rate) / SR + 0.35 * np.clip(lfo(dur, 20.0, 90.0, rng), -2.5, 2.5)
    p = (0.5 + 0.5 * np.cos(ph)) ** sharp
    p = p * (1 + 0.45 * np.clip(lfo(dur, 15.0, 70.0, rng), -2, 2))
    p = p - fx.lowpass(p, SR, 25.0, 2, zero_phase=True)
    return p / (np.std(p) + 1e-12)


def harsh(core, t, fc, rng):
    """The screech driven (see above): chatter and flutter AM, the rising waveshaper, the under-tone."""
    N = len(t)
    dur = N / SR
    depth = np.interp(t, HARSH_T, HARSH_DEPTH)
    ch = chatter(t, rng, *CHATTER_HZ)
    fl = np.clip(lfo(dur, 40.0, 280.0, rng), -2.5, 2.5)
    am = np.maximum(1 + depth * (0.55 * np.clip(ch, -1.5, 3.0) + 0.45 * fl), 0.04)
    y = _drive(core, np.interp(t, HARSH_T, HARSH_DRIVE)) * am         # (driven first: a waveshaper would iron the AM out)
    # the under-tone: a narrow noise band (+-70 Hz) at half the screech's pitch, riding the chatter
    z = rng.standard_normal(N + 2000) + 1j * rng.standard_normal(N + 2000)
    zr = fx.lowpass(z.real, SR, 70.0, 6)[2000:]
    zi = fx.lowpass(z.imag, SR, 70.0, 6)[2000:]
    ph = np.pi * np.cumsum(fc) / SR
    sub = zr * np.cos(ph) - zi * np.sin(ph)
    sub = sub / (np.std(sub) + 1e-12) * np.maximum(1 + 0.8 * np.clip(ch, -1.2, 3.0), 0.0)
    sdb = np.interp(t, [0.35, 1.25, 1.95, 2.05, 3.4], [-60.0, SUBH_DB[0], SUBH_DB[0], SUBH_DB[1], SUBH_DB[1]])
    sub = fx.bandpass(sub, SR, 1500, 2600, 2) * fx.undb(sdb)
    return y + sub


def grind(rng):
    """The metal grind under the screech: stick-slip scrape noise through the iron's modes, its own
    chatter, driven hard; unit RMS over the body, its level envelope GRIND_T/GRIND_DB."""
    N = n_(IGNITE_LEN)
    t = np.arange(N) / SR
    x = friction(rng, IGNITE_LEN, 300, 9800, 240.0, depth=0.92, smooth_ms=0.6, res=GRIND_RES)
    ch = chatter(t, rng, CHATTER_HZ[0] * 0.8, CHATTER_HZ[1] * 1.15, sharp=2.0)
    x = x * np.maximum(1 + 0.6 * np.clip(ch, -1.5, 3.0), 0.05)
    x = x / (np.std(x) + 1e-12)
    x = _drive(x, 10.0, bias=0.35)
    x = fx.lowpass(fx.highpass(x, SR, 250, 2), SR, 10500, 4)
    x = x / (np.std(x[n_(2.05):n_(2.95)]) + 1e-12)
    return x * fx.undb(np.interp(t, GRIND_T, GRIND_DB))


def build_sub(rng):
    """The sub roar under the build: the fuel line's pressure, 30 -> 52 Hz, a turbulent narrow band round
    a wandering fundamental, heaving at 3-14 Hz, saturated (its 2nd-4th harmonics at 60-200 Hz carry it
    on a small speaker); unit RMS at its loudest, envelope BSUB_T/BSUB_DB."""
    N = n_(IGNITE_LEN)
    t = np.arange(N) / SR
    u = np.clip((t - 0.05) / 2.95, 0, 1)
    f0 = BSUB_F[0] + (BSUB_F[1] - BSUB_F[0]) * u ** 1.3 + 2.5 * np.clip(lfo(IGNITE_LEN, 0.4, 3.0, rng), -2, 2)
    ph = 2 * np.pi * np.cumsum(f0) / SR
    z = rng.standard_normal(N + 4000) + 1j * rng.standard_normal(N + 4000)
    zr = fx.lowpass(z.real, SR, 9.0, 4)[4000:]
    zi = fx.lowpass(z.imag, SR, 9.0, 4)[4000:]
    nb = zr * np.cos(ph) - zi * np.sin(ph)
    nb = nb / (np.std(nb) + 1e-12)
    y = 0.75 * np.sqrt(2) * np.sin(ph) + 0.65 * nb + 0.3 * np.sqrt(2) * np.sin(2 * ph + 1.1)
    y = y * np.exp(0.32 * np.clip(lfo(IGNITE_LEN, 3.0, 14.0, rng), -2.5, 2.5))
    y = y / (np.std(y) + 1e-12)
    y = _drive(y / 1.6, 9.0, bias=0.3)
    y = fx.lowpass(fx.highpass(y, SR, 24, 2), SR, 240, 4)
    y = y / (np.std(y[n_(2.6):n_(2.95)]) + 1e-12)
    y = y + BSUB_HARM * sub_harm(y / (np.std(y) + 1e-12)) * np.std(y)     # its roar on a small speaker
    return y * fx.undb(np.interp(t, BSUB_T, BSUB_DB))


def sub_harm(x, drive_db=14.0, bias=0.45, lo=75.0, hi=230.0):
    """A sub's own saturation products: x (a sub band, unit RMS) through an asymmetric tanh, only its
    2nd-4th harmonics kept (lo-hi Hz), following x's level; unit RMS."""
    h = _drive(x, drive_db, bias=bias)
    h = fx.bandpass(fx.bandpass(h, SR, lo, hi, 2), SR, lo, hi, 2)
    return h / (np.std(h) + 1e-12)


def rings(rng):
    """The iron singing under the grind (RINGS): narrow noise lines (a slowly wandering partial each),
    wavering slowly (+-2 dB), their level RING_T/RING_DB; unit RMS over the body."""
    N = n_(IGNITE_LEN)
    t = np.arange(N) / SR
    y = np.zeros(N)
    for f0, db in RINGS:
        z = rng.standard_normal(N + 4000) + 1j * rng.standard_normal(N + 4000)
        zr = fx.lowpass(z.real, SR, RING_BW, 4)[4000:]
        zi = fx.lowpass(z.imag, SR, RING_BW, 4)[4000:]
        ph = 2 * np.pi * f0 * t + rng.uniform(0, 2 * np.pi)
        ln = zr * np.cos(ph) - zi * np.sin(ph)
        y += fx.undb(db) * ln / (np.std(ln) + 1e-12)
    y = y * fx.undb(2.0 * np.clip(lfo(IGNITE_LEN, 2.0, 10.0, rng), -2.5, 2.5))     # (steady lines: a slow waver only)
    y = y / (np.std(y[n_(2.05):n_(2.95)]) + 1e-12)
    return y * fx.undb(np.interp(t, RING_T, RING_DB))


def flame_bed(rng):
    """The start-up's flame bed: turbulent broadband noise on the measured bed spectrum (morphing early
    -> late), its roil, a sparse crackle quickening; a 0.6 s fade-in, then a swell to the ignition."""
    N = n_(IGNITE_LEN)
    t = np.arange(N) / SR
    nfft, hop = 2048, 512
    w = np.sin(np.pi * (np.arange(nfft) + 0.5) / nfft)               # sine window: perfect overlap-add at 4x
    x = rng.standard_normal(N + nfft)
    fr = np.fft.rfftfreq(nfft, 1 / SR)
    lf = np.log(np.maximum(fr, 20))
    eA = np.interp(lf, np.log(BED_F), BED_EARLY)
    eB = np.interp(lf, np.log(BED_F), BED_LATE)
    y = np.zeros(N + nfft)
    for a in range(0, N, hop):
        m = np.clip(((a + nfft / 2) / SR - 0.3) / 2.6, 0, 1)
        m = m * m * (3 - 2 * m)
        g = fx.undb((1 - m) * eA + m * eB)
        g[fr < 90] = 0
        g *= np.clip((11000 - fr) / 1500, 0, 1)                  # inside the 24 kHz store (its low-pass: 10.8 kHz)
        y[a:a + nfft] += np.fft.irfft(np.fft.rfft(x[a:a + nfft] * w) * g, nfft) * w
    y = y[:N]
    y = y / (np.std(y[n_(1.0):n_(2.9)]) + 1e-12)
    # roil (measured: 2.75 dB std; 52 % at 1-2 Hz, 20 % 2-5, 20 % 5-12, 6 % 12-25)
    r = 0.72 * lfo(IGNITE_LEN, 1.0, 2, rng) + 0.45 * lfo(IGNITE_LEN, 2, 5, rng) + \
        0.45 * lfo(IGNITE_LEN, 5, 12, rng) + 0.25 * lfo(IGNITE_LEN, 12, 25, rng)
    y = y * fx.undb(2.6 * np.clip(r / (np.std(r) + 1e-12), -2.5, 2.5))
    crk = fx.crackle(IGNITE_LEN, SR, 14, rng, (0.3, 2.0), (-20, 0))
    crk = fx.bandpass(crk, SR, 900, 6000, 2)
    y = y + 0.30 * crk / (np.std(crk) + 1e-12) * np.clip((t - 0.5) / 2.4, 0, 1) ** 1.5
    # level: the 0.6 s fade-in (to -5 dB), creeping up to -2 dB by 2.0, then the swell into the catch
    lv = np.interp(t, [0.03, 0.6, 1.0, 1.6, 2.0, 2.5, 2.75, 2.95, 3.4], [-60, -5, -3.5, -2.5, -2, -2.5, -1.2, 0, 0])
    fade = np.clip((t - 0.03) / 0.57, 0, 1)
    fade = 0.5 - 0.5 * np.cos(np.pi * fade)
    lv = np.where(t < 0.6, -5 + 20 * np.log10(np.maximum(fade, 1e-3)), lv)
    return y * fx.undb(lv)


def pump(rng):
    """The primer pump's thrum (f0 30 -> 55 Hz, harmonics in 80-250 Hz, pulsing 4 -> 9 Hz) and the fuel
    valve's low in-drawn suck at 2.70-2.985."""
    N = n_(IGNITE_LEN)
    t = np.arange(N) / SR
    u = np.clip((t - 0.05) / 2.85, 0, 1)
    ph0 = 2 * np.pi * np.cumsum(30 + 25 * u ** 1.2) / SR
    thr = sum(a * np.sin(k * ph0 + rng.uniform(0, 6.28)) for k, a in
              [(1, .25), (2, .5), (3, 1.0), (4, .9), (5, .7), (6, .5), (7, .3), (8, .2)])
    thr = norm(thr) + 0.2 * norm(fx.bandpass(rng.standard_normal(N), SR, 70, 260, 2))
    pulse = 0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(4 + 5 * u) / SR)
    thr = thr * (0.25 + 0.75 * pulse ** 2.0)
    thr = fx.saturate(norm(thr), 6, "asym", mix=0.5)
    thr = thr / (np.std(thr) + 1e-12) * fx.undb(-10 + 10 * u) * \
        shape([(0, 0), (0.05, 0), (0.25, 1), (IGNITE_LEN, 1)], IGNITE_LEN)
    sd = 0.30
    lo = fx.lowpass(rng.standard_normal(n_(sd)), SR, 300, 2)
    lo = lo / (np.std(lo) + 1e-12) * shape([(0, 0), (0.2, 0.4), (0.27, 1), (0.285, 0), (sd, 0)], sd, "cos")
    return thr, at(lo, 2.70, N)


# ------------------------------------------------------------------ the firing roar's measurements
#
# The loop is synthesised from MEASUREMENTS of a reference flame roar (numbers only: its 28-point
# long-term 1/3-octave spectrum, per-band modulation depths and rates, crackle rates, the sub's
# partials). Measured: -41.5 dBFS RMS, stationary (50 ms levels within +-1.5 dB); a heavy sub rumble
# (31-62 Hz, 68 % of the energy) that is not noise (kurtosis 2.05, envelope cv 0.36: a few wandering
# partials beating at 16-32 Hz) under a bright, scooped roar (400-800 Hz -17..-19 dB re max, a bump at
# 1.6 kHz, flat 2-8 kHz); roil in excess of same-spectrum noise 0.16-0.21 (250-700 Hz fast, 4-32 Hz;
# above 700 Hz slow, 0.5-4 Hz, moving together, plus a 10-160 Hz flicker grain); soft crackle (2 kHz+
# events 3/4/5/6 dB over the 50 ms median at 59/25/6.5/1.6 per s). No music lines.
# The remaster to fit the flamethrower: the sub LOOP_SUB_CUT dB under the clip's (was 8 dB: now a
# felt roar, made turbulent, a third partial, its harmonics added for a TV), a little chest at 140 Hz, 2.2 kHz eased for the zombies' voices, PS2
# density from a cyclic tanh, and EQ_TRIM (calibrated so the MASTERED file lands on the target).

CENTRES = 1000.0 * 2.0 ** (np.arange(-16, 12) / 3.0)          # 25 Hz .. 12.7 kHz
SRC2_LTAS = np.array([-12.6, -5.4, 0.0, -2.0, -3.0, -7.0, -9.8, -10.9, -14.7, -12.1, -14.7, -12.1, -16.7,
                      -16.4, -18.7, -15.8, -13.9, -11.3, -10.3, -11.1, -12.0, -12.4, -13.2, -13.2, -13.1,
                      -12.9, -15.4, -19.1])                     # the reference roar, dB re its max, at CENTRES
LOOP_SUB_CUT = 2.0           # dB: the sub rumble under the reference's (was 8: now the felt roar)
LOOP_CHEST = 1.5             # dB at 140 Hz
ZOMBIE_ROOM = 1.5            # dB eased at 2.2 kHz
LOOP_DRIVE = 4.0             # dB into the tanh
# per-band roil: (lo, hi, slow common, slow own, fast own, fast range) as linear std of the band's gain
ROIL = [(80, 250, 0.0, 0.06, 0.12, (8.0, 32.0)),
        (250, 700, 0.07, 0.05, 0.28, (4.0, 30.0)),
        (700, 2000, 0.13, 0.09, 0.17, (14.0, 32.0)),
        (2000, 5000, 0.12, 0.08, 0.10, (14.0, 32.0)),
        (5000, 12000, 0.13, 0.10, 0.11, (10.0, 32.0))]
GRAIN = {250: 0.0, 700: 0.20, 2000: 0.19, 5000: 0.21}         # the flicker grain's depth per band
GRAIN_SHAPE = [(10, 20, 0.6), (20, 40, 0.8), (40, 80, 0.6), (80, 160, 1.6), (160, 240, 0.6)]
SLOW = (0.75, 4.0)           # Hz: the slow surges (nothing slower: a 0.25-0.5 Hz swell would mark the 4 s loop)
SLOW_TILT = 0.3
SLOW_SOFT = 1.5              # the common surge soft-limited at +-1.5 std (no single deep trough)
SUB_VS_ROIL = -0.35          # the sub's level against the common surge (measured r -0.25)
SUB_PARTIALS = [(38.0, 6.0, 1.0), (49.0, 5.0, 0.6), (60.0, 7.0, 0.45)]    # (Hz, wander Hz, amplitude), wandering at 0.3-2.5 Hz
SUB_TURB = (0.30, 0.22)      # the sub's turbulent AM: 0.5-6 Hz heave, 6-16 Hz churn (log-amplitude std)
SUB_HARM = 0.55             # the sub's own saturation products (80-240 Hz) re the bed's power there
SUB_BED_CUT = 16.0           # dB: the bed's own noise under the sub partials below 50 Hz
SUB_NOISE = 0.05
POP_RATE = 24.0              # fuel pops per s
POP_DB = (-14.0, -2.0)
POP_GAIN = 3.0
POP_ATT = (0.8, 2.5)         # ms
POP_DEC = (2.5, 8.0)         # ms
EQ_TRIM = np.array([-12.00, -0.63, -5.41, -1.12, 3.18, -2.09, 0.63, -0.06, -2.08, 1.04, -4.08, 2.05, -1.84, 0.96,
                    -3.24, -0.80, -0.16, 0.45, 0.78, -2.40, 0.40, 0.15, 1.02, -0.93, 3.14, 5.57, 5.57, 5.57])


def target_ltas():
    """The loop's aim: the reference spectrum with the remaster's changes (dB re max, at CENTRES)."""
    t = SRC2_LTAS.copy()
    lf = np.log2(CENTRES)
    t -= LOOP_SUB_CUT * np.clip((np.log2(90.0) - lf) / (np.log2(90.0) - np.log2(50.0)), 0, 1)
    t += LOOP_CHEST * np.exp(-0.5 * ((lf - np.log2(140.0)) / 0.55) ** 2)
    t -= ZOMBIE_ROOM * np.exp(-0.5 * ((lf - np.log2(2200.0)) / 0.5) ** 2)
    return t


# circular building blocks (the loop's seam is seamless by construction: everything is made on its own
# FFT grid, over exactly N samples)

def _grid(n):
    return np.fft.rfftfreq(n, 1.0 / SR)


def _curve(f, centres, db_per_third):
    """A PSD gain |H(f)| from 1/3-octave band levels (band power / bandwidth), interpolated in log f."""
    lf = np.log2(np.maximum(f, 1.0))
    L = np.interp(lf, np.log2(centres), db_per_third)
    return 10 ** ((L - 10 * np.log10(np.maximum(f, 1.0))) / 20.0)


def cyc_noise(n, rng, gain_f):
    """Gaussian noise, circular over n samples, with amplitude spectrum gain_f (rfftfreq grid), unit std."""
    Z = (rng.standard_normal(len(gain_f)) + 1j * rng.standard_normal(len(gain_f))) * gain_f
    Z[0] = 0
    y = np.fft.irfft(Z, n)
    return y / (np.std(y) + 1e-12)


def cyc_lfo(n, lo, hi, rng, tilt=0.0):
    """Smooth random motion, circular over n samples, energy between lo and hi Hz, unit std."""
    f = _grid(n)
    g = ((f >= lo) & (f <= hi)) * np.maximum(f, 1e-6) ** (-tilt / 2.0)
    return cyc_noise(n, rng, g)


def cyc_grain(n, rng):
    f = _grid(n)
    g = np.zeros(len(f))
    for lo, hi, a in GRAIN_SHAPE:
        g[(f >= lo) & (f < hi)] = a
    return cyc_noise(n, rng, g)


def band_masks(f, edges, width_oct=0.33):
    """Power-complementary band masks (sum of squares = 1), cosine crossovers in log f."""
    lf = np.log2(np.maximum(f, 1.0))
    cuts = [np.clip(0.5 + (lf - np.log2(e)) / width_oct, 0, 1) for e in edges]
    s = [np.sin(np.pi / 2 * c) for c in cuts]
    co = [np.cos(np.pi / 2 * c) for c in cuts]
    masks = []
    for i in range(len(edges) + 1):
        m = np.ones_like(f)
        if i > 0:
            m = m * s[i - 1]
        if i < len(edges):
            m = m * co[i]
        masks.append(m)
    return masks


def cyc_tanh(x, drive_db, over=4):
    """tanh saturation with FFT oversampling: circular, so the loop's seam is untouched."""
    n = len(x)
    X = np.fft.rfft(x)
    U = np.zeros(n * over // 2 + 1, complex)
    U[:len(X)] = X * over
    u = np.fft.irfft(U, n * over)
    g = 10 ** (drive_db / 20.0)
    W = np.fft.rfft(np.tanh(u * g) / g)[:len(X)] / over
    W[-1] = W[-1].real
    return np.fft.irfft(W, n)


def band_power(x):
    X = np.abs(np.fft.rfft(x)) ** 2
    f = _grid(len(x))
    return np.array([X[(f >= c / 2 ** (1 / 6)) & (f < c * 2 ** (1 / 6))].sum() for c in CENTRES])


def sub_rumble(n, rng, common):
    """The sub: SUB_PARTIALS wandering (an integer number of cycles each, so circular), beating, a
    little narrowband noise; its level leans against the common surge."""
    y = np.zeros(n)
    for f0, dev, a in SUB_PARTIALS:
        inst = f0 + dev * np.clip(cyc_lfo(n, 0.3, 2.5, rng), -1.6, 1.6)
        inst = inst * np.round(np.sum(inst) / SR) / (np.sum(inst) / SR)
        ph = 2 * np.pi * np.cumsum(inst) / SR + rng.uniform(0, 2 * np.pi)
        y += a * np.sin(ph) * np.exp(SUB_TURB[0] * np.clip(cyc_lfo(n, 0.5, 6.0, rng), -2.5, 2.5) +
                                     SUB_TURB[1] * np.clip(cyc_lfo(n, 6.0, 16.0, rng), -2.5, 2.5))
    y /= np.std(y) + 1e-12
    f = _grid(n)
    y = y + SUB_NOISE * cyc_noise(n, rng, np.exp(-0.5 * ((np.log2(np.maximum(f, 1)) - np.log2(45)) / 0.35) ** 2))
    y = y * np.exp(SUB_VS_ROIL * 0.12 * common)
    return y / (np.std(y) + 1e-12)


def pops(n, rng):
    """Soft fuel pops, circular: band-passed noise bursts (centre 1.8-8 kHz), Poisson, wrapped round the seam."""
    y = np.zeros(n)
    L = int(0.03 * SR)
    f = _grid(L)
    tt = np.arange(L) / SR
    for _ in range(rng.poisson(POP_RATE * n / SR)):
        i = int(rng.integers(0, n))
        ta = rng.uniform(*POP_ATT) * 1e-3
        td = rng.uniform(*POP_DEC) * 1e-3
        env = (1 - np.exp(-tt / ta)) * np.exp(-tt / td)
        fc = 2 ** rng.uniform(np.log2(1800), np.log2(8000))
        g = np.exp(-0.5 * ((np.log2(np.maximum(f, 1)) - np.log2(fc)) / 0.7) ** 2)
        b = np.fft.irfft((rng.standard_normal(len(f)) + 1j * rng.standard_normal(len(f))) * g, L)
        b = b / (np.abs(b).max() + 1e-12) * env
        b = b / (np.abs(b).max() + 1e-12) * 10 ** (rng.uniform(*POP_DB) / 20.0)
        np.add.at(y, (i + np.arange(L)) % n, b)
    return y


# ------------------------------------------------------------------ the seven sounds

def ignite(cr, rng):
    """The start-up's stems, each IGNITE_LEN s: the clack, the build (flame bed, pump, suck: gone at
    3.000), the screech and the whoomph. render_ignite() sets their balance and level."""
    out = "audio/flamer/flamer_ignite.ogg"
    N = n_(IGNITE_LEN)
    T = IGNITE_AT
    t = np.arange(N) / SR
    # 0.000: the ignition lever and the gas valve crack open
    lever = src(cr, out, "tight_door_lock_gs", "the ignition lever's clack", 0.3305, 0.12, 0.62, hp=150, lp=8000)
    lever = damp(lever, 0.08)
    iron = knock(rng, [310, 690, 1240, 2070, 3300], [0.11, 0.09, 0.07, 0.05, 0.04], [1, .8, .6, .45, .3], exc_ms=0.7)
    valve = src(cr, out, "metal_pole_hit_gs", "the gas valve's iron body", 0.302, 0.18, 0.7, hp=120)
    valve = damp(valve, 0.09)
    tsss = fx.bandpass(rng.standard_normal(n_(0.3)), SR, 2500, 7500, 2)
    tsss = norm(tsss) * shape([(0, 0), (0.01, 1), (0.06, 0.55), (0.3, 0.0)], 0.3)
    clack = fx.mix([(lever, 0.0005, 0), (iron, 0.0005, -3), (valve, 0.0005, -5), (tsss, 0.01, -15)], SR, 0.35)
    # 3.000: the whoomph
    wh = whoomph(cr, out, rng, size=1.0, t20=0.13, dur=IGNITE_LEN - T, crest=6.0)
    wh = wh * shape([(0, 1), (IGNITE_LEN - T - 0.12, 1), (IGNITE_LEN - T, 0.0)], IGNITE_LEN - T, "cos")
    # the screech, the flame bed and the pump (pure synthesis, their own take)
    srng = np.random.default_rng(SCREECH_TAKE)
    sc = screech(srng)
    bd = flame_bed(srng)
    th, suck = pump(srng)
    hrng = np.random.default_rng(SCREECH_TAKE + 2000)
    gr = grind(hrng)
    bs = build_sub(hrng)
    # the build ducks into the catch and is gone at 3.000 (the screech dies on its own, by 3.24 s)
    duck = np.ones(N)
    d0, d1 = n_(T - 0.016), n_(T)
    duck[d0:d1] = np.cos(np.linspace(0, np.pi / 2, d1 - d0)) ** 2 * 0.97 + 0.03
    duck[d1:] = 0.03 * np.exp(-(t[d1:] - T) / 0.05)
    build = (W_BED * bd + W_THRUM * th + W_SUCK * suck + W_BSUB * bs) * duck * (t < T)
    # all of it through one density stage (the screech, the grind and the roar squeezed into each other)
    rg = rings(np.random.default_rng(SCREECH_TAKE + 4000))
    fer = dense(build + W_SCREECH * sc + (W_GRIND * gr + W_RING * rg) * (t < T + 0.15), DENSE_K)
    return dict(clack=fit(clack, N) * 0.55, build=np.zeros(N), screech=fer, whoomph=at(wh, T, N))


def loop(cr, rng):
    """The 4.00 s firing roar, circular (peak -1 dBFS)."""
    n = n_(LOOP_LEN)
    f = _grid(n)
    tgt = target_ltas()
    lf = np.log2(CENTRES)
    # the bed: Gaussian turbulence with the target spectrum above the sub (the sub's own share comes
    # from sub_rumble; below 80 Hz the bed is SUB_BED_CUT under it)
    bed_db = tgt - SUB_BED_CUT * np.clip((np.log2(80.0) - lf) / (np.log2(80.0) - np.log2(50.0)), 0, 1)
    bed = cyc_noise(n, rng, _curve(f, CENTRES, bed_db))
    # roil, band-wise: split the bed, scale each band by exp(modulation)
    common = cyc_lfo(n, SLOW[0], SLOW[1], rng, tilt=SLOW_TILT)
    common = np.tanh(common / SLOW_SOFT) * SLOW_SOFT
    common = (common - common.mean()) / (np.std(common) + 1e-12)
    masks = band_masks(f, [80, 250, 700, 2000, 5000])
    B = np.fft.rfft(bed)
    bed_m = np.zeros(n)
    for lo, m in zip([0, 80, 250, 700, 2000, 5000], masks):
        b = np.fft.irfft(B * m, n)
        mod = np.zeros(n)
        for rlo, rhi, ac, ao, af, (flo, fhi) in ROIL:
            if rlo == lo:
                mod = ac * common + ao * cyc_lfo(n, *SLOW, rng, tilt=SLOW_TILT) + af * cyc_lfo(n, flo, fhi, rng)
        if GRAIN.get(lo, 0.0) > 0:
            mod = mod + GRAIN[lo] * cyc_grain(n, rng)
        bed_m += b * np.exp(mod - 0.5 * np.var(mod))              # unit mean power gain
    # the sub: its share of the target below 90 Hz
    sub = sub_rumble(n, rng, common)
    P_bed, P_tgt = band_power(bed_m), 10 ** (tgt / 10)
    sel, hi = CENTRES < 90, (CENTRES >= 90) & (CENTRES < 11000)
    want = P_tgt[sel].sum() / P_tgt[hi].sum() * P_bed[hi].sum()
    sub = sub * np.sqrt(max(want - P_bed[sel].sum(), 0.0) / (band_power(sub)[sel].sum() + 1e-20))
    crk = pops(n, rng) * POP_GAIN * np.std(bed_m)
    # PS2 density: a cyclic tanh on the roar's loud surges (the sub added after it: through the roar's
    # tanh its partials would intermodulate down to ~11-22 Hz; its harmonics come from its own tanh,
    # band-passed 80-240 Hz), then a 22 Hz high-pass and the EQ trim
    y = bed_m + crk
    k = np.std(y) * 3.2
    # the sub's roar on a small speaker: its own saturation products (asymmetric, circular), 80-240 Hz only
    sh = cyc_tanh(sub / np.std(sub) * 0.7 + 0.35, 9.0)
    sh = np.fft.irfft(np.fft.rfft(sh) * band_masks(f, [80, 240], 0.5)[1], n)
    hb = (CENTRES >= 80) & (CENTRES < 250)
    sh = sh * np.sqrt(SUB_HARM * band_power(bed_m)[hb].sum() / (band_power(sh)[hb].sum() + 1e-20))
    y = cyc_tanh(y / k, LOOP_DRIVE) * k + sub + sh
    hp = 1.0 / np.sqrt(1 + (22.0 / np.maximum(f, 1e-3)) ** 8)
    hp[0] = 0
    trim = 10 ** (np.interp(np.log2(np.maximum(f, 1.0)), np.log2(CENTRES), EQ_TRIM) / 20.0)
    y = np.fft.irfft(np.fft.rfft(y) * hp * trim, n)
    return y / (np.abs(y).max() + 1e-12) * fx.undb(-1.0)


# the slap: the fuel gate, a heavy flat iron plate, slapping shut on its seat
PLATE_F11 = 196.0            # Hz: the gate plate's first mode
PLATE_ASPECT = 1.35
PLATE_STRIKE = (0.37, 0.41)  # where the seat meets it first (fractions of the sides)
PLATE_FMAX = 8000.0
PLATE_TILT = 1.1             # modal gain slope (radiation efficiency rising with f)
PLATE_T60 = 0.18             # s, f11's decay: the seat clamps it (higher modes ~ f^-0.5, >= 30 ms)
SLAP_MIX = dict(plate=0.0, smack=-3.0, crack=-9.0, thump=-9.0, ring=-13.0, grain=-7.0, jet=-6.0, boom=-7.0)  # dB energy, first 0.4 s
SMACK_TAU = 0.006
JET_TAU = 0.07
BODY_CREST = 4.5             # dB: the slap's body driven to this crest100
TRANS_OVER = 2.0             # dB: the crack and smack's peak over the body's
BOUNCES = [(0.0, 0.0), (0.021, -10.0), (0.034, -21.0)]      # (s, dB): "ka-THAK"
# the manifold's ring: the Metal pole hit recording's four strongest modes, scaled down (a fatter pipe)
POLE_MODES = [(525.0, -8.8), (765.0, 0.0), (1276.0, -16.3), (2043.0, -12.5)]
RING_SCALE = 0.42
RING_T60 = [0.60, 0.48, 0.36, 0.30]
# the rumble: the loop's low band, timed to the meter
RUMBLE_CHEST = 5.0           # dB more chest at 160 Hz than the loop (what a TV can play of a rumble)
RUMBLE_SUB_DB = -3.0         # the 38/49/60 Hz partials (felt; was -9)
RUMBLE_HARM_DB = -6.0        # their own saturation products (75-240 Hz) re the partials
LP_HOT, LP_END = 800.0, 380.0
GASP_HZ = (5.5, 2.2)         # the flame's gasping, full -> empty
GASP_DEPTH = (0.30, 0.60)
GULPS = [(0.32, -4.0), (0.71, -6.0), (1.18, -7.0), (1.62, -10.0)]     # (s, dB): fuel vapour catching
DRAIN_POW = 0.45             # amplitude ~ meter ** DRAIN_POW: still heard at the end of the bar
END_FADE = 0.06              # s: the close into exactly 0 at ZERO_AT (the bar's zero)
BULGE_DB = 3.0               # the roar collapsing into the rumble (0-0.25 s)
GULP_GAIN = 14.0


def meter(t):
    """The HUD's charge meter t s after a release from firing (HOT holds it full, VENTING drains it)."""
    return np.clip(1.0 - (np.asarray(t, float) - HOT_T) / VENT_T, 0.0, 1.0)


def plate_modes():
    """(freq, gain, t60) of the gate plate: simply supported 1 x PLATE_ASPECT, struck at PLATE_STRIKE."""
    a, b = 1.0, PLATE_ASPECT
    x0, y0 = PLATE_STRIKE
    base = 1 / a ** 2 + 1 / b ** 2
    out = []
    for m in range(1, 12):
        for k in range(1, 12):
            f = PLATE_F11 * (m * m / a ** 2 + k * k / b ** 2) / base
            if f > PLATE_FMAX:
                continue
            g = abs(np.sin(m * np.pi * x0) * np.sin(k * np.pi * y0)) * (f / PLATE_F11) ** PLATE_TILT / (1 + (f / 2500.0) ** 2)
            out.append((f, g, float(np.clip(PLATE_T60 * (f / PLATE_F11) ** -0.5, 0.03, PLATE_T60))))
    return sorted(out)


def stop(cr, rng):
    """THE SLAP (peak -1 dBFS): the contact crack and smack riding over a dense body (plate, thump, ring,
    the real metal grain, the cut jet)."""
    out = "audio/flamer/flamer_stop.ogg"
    N = n_(STOP_LEN)
    t = np.arange(N) / SR
    # the excitation: the contact and the bounces (sub-ms raised-cosine force pulses)
    exc = np.zeros(N)
    pl = max(4, n_(0.00045))
    pulse = np.sin(np.pi * np.arange(pl) / pl) ** 2
    for tb, gdb in BOUNCES:
        exc[n_(tb):n_(tb) + pl] += pulse * fx.undb(gdb)
    # the gate plate's modes, detuned a little (a casting, not a textbook plate)
    pm = plate_modes()
    fr = np.array([f for f, _, _ in pm]) * (1 + 0.012 * rng.standard_normal(len(pm)))
    gn = np.array([g for _, g, _ in pm]) * fx.undb(rng.uniform(-3, 3, len(pm)))
    plate = fx.modes(exc, SR, fr, np.array([d for _, _, d in pm]), gn, dur=STOP_LEN)
    plate = norm(fx.highpass(plate, SR, 120, 2))
    # the contact crack (the force pulse's own click) and the smack (the air squeezed out)
    crack = norm(fx.highpass(exc, SR, 250, 2))
    sm = np.zeros(N)
    L = n_(0.03)
    u = np.arange(L) / SR
    for tb, gdb in BOUNCES:
        b = fx.bandpass(rng.standard_normal(L), SR, 700, 6000, 2)
        b = fx.peak(fx.peak(b, SR, 1450, 5.0, 1.4), SR, 2700, 3.0, 1.2)
        b = norm(b) * (1 - np.exp(-u / 0.0002)) * np.exp(-u / SMACK_TAU)
        i = n_(tb)
        sm[i:i + L] += b[:N - i] * fx.undb(gdb)
    # the gun's mass: a falling thump 68 -> 46 Hz and the tank shell's 118 Hz
    th = np.sin(2 * np.pi * np.cumsum(46 + 22 * np.exp(-t / 0.03)) / SR) * np.exp(-t / 0.045) * (1 - np.exp(-t / 0.0008))
    th2 = np.sin(2 * np.pi * np.cumsum(118 + 20 * np.exp(-t / 0.02)) / SR) * np.exp(-t / 0.03) * (1 - np.exp(-t / 0.0005))
    thump = norm(th + 0.45 * th2)
    # the boom: the cut jet's pressure slamming back through the manifold (52 -> 31 Hz, saturated)
    bm = np.sin(2 * np.pi * np.cumsum(36 + 18 * np.exp(-t / 0.05)) / SR) * (1 - np.exp(-t / 0.002)) * np.exp(-t / 0.065)
    boom = norm(np.tanh(2.5 * norm(bm) + 0.3) - np.tanh(0.3))
    # the manifold's dark ring, struck by the same force train
    ring = fx.modes(fx.lowpass(exc, SR, 3000, 2), SR, [f0 * RING_SCALE for f0, _ in POLE_MODES], RING_T60,
                    [fx.undb(g) for _, g in POLE_MODES], dur=STOP_LEN)
    ring = norm(ring) * (1 + 0.04 * cyc_lfo(N, 3, 8, rng))         # (a slow shimmer: two pipes beating)
    # the real metal grain: the Metal pole hit, pitched x0.5, clamped
    grain = src(cr, out, "metal_pole_hit_gs", "the gate slap's metal grain (clamped)", 0.302, 0.3, 0.5, hp=140)
    grain = norm(fit(grain, N) * np.exp(-6.9078 * t / 0.10))
    # the jet collapsing: the cut flame's roar (the reference roar's spectrum, above 220 Hz) under a falling low-pass
    jet = cyc_noise(N, rng, _curve(_grid(N), CENTRES, SRC2_LTAS))
    jet = fx.highpass(jet, SR, 220, 2)
    jet = fx.sweep(jet, SR, np.maximum(7000 * np.exp(-t / 0.03) + 300 * np.exp(-t / 0.4), 120.0), 0.75, "lp")
    jet = norm(jet) * (1 - np.exp(-t / 0.0015)) * np.exp(-t / JET_TAU)
    n4 = n_(0.4)
    lay = {k: v / (np.sqrt(np.sum(v[:n4] ** 2)) + 1e-12) * fx.undb(SLAP_MIX[k]) for k, v in
           dict(plate=plate, crack=crack, smack=sm, thump=thump, ring=ring, grain=grain, jet=jet, boom=boom).items()}
    # PS2 density with the punch kept: the body driven dense (tanh clip + fast limiter to BODY_CREST), the
    # contact crack and smack riding TRANS_OVER dB over it, uncompressed
    body = sum(lay[k] for k in ("plate", "thump", "ring", "grain", "jet", "boom"))
    tran = lay["crack"] + lay["smack"]
    body = fx.limit_to_crest(norm(body), SR, BODY_CREST, ceiling_db=-6.0, mode="both", release_ms=20.0)
    tran = tran / (np.abs(tran).max() + 1e-12) * fx.undb(-6.0 + TRANS_OVER)
    y = fx.softclip(norm(body + tran) * fx.undb(1.0), -0.5)
    y = fx.highpass(y, SR, 24, 2)
    y = y * np.where(t > 0.70, 0.5 + 0.5 * np.cos(np.pi * np.clip((t - 0.70) / 0.10, 0, 1)), 1.0)
    return norm(y) * fx.undb(-1.0)


def rumble_target():
    """The rumble bed's 1/3-octave levels: the loop's (without its 2.2 kHz ease) with more chest."""
    t = SRC2_LTAS.copy()
    lf = np.log2(CENTRES)
    t -= LOOP_SUB_CUT * np.clip((np.log2(90.0) - lf) / (np.log2(90.0) - np.log2(50.0)), 0, 1)
    t += LOOP_CHEST * np.exp(-0.5 * ((lf - np.log2(140.0)) / 0.55) ** 2)
    t += RUMBLE_CHEST * np.exp(-0.5 * ((lf - np.log2(160.0)) / 0.5) ** 2)
    return t


def rumble_envelope(t):
    """The rumble's amplitude law: a 6 ms rise, +BULGE_DB settling (tau 80 ms), full while HOT (a 1 dB
    sag), then ~ meter(t) ** DRAIN_POW, an END_FADE raised cosine into exactly 0 at ZERO_AT."""
    t = np.asarray(t, float)
    e = (1 - np.exp(-t / 0.006)) * (1 + (fx.undb(BULGE_DB) - 1) * np.exp(-t / 0.08))
    e = e * fx.undb(-1.0 * np.clip(t / HOT_T, 0, 1)) * meter(t) ** DRAIN_POW
    e = e * (0.5 - 0.5 * np.cos(np.pi * np.clip((ZERO_AT - t) / END_FADE, 0, 1)))
    return np.where(t >= ZERO_AT, 0.0, e)


def rumble(cr, rng):
    """THE LOW ROAR after the slap (peak -1 dBFS), dying with the meter, exactly 0 from ZERO_AT."""
    N = n_(RUMBLE_LEN)
    t = np.arange(N) / SR
    c = meter(t)
    n1 = n_(1.0)
    # the bed: the loop's spectrum (more chest) under a low-pass that darkens with the meter
    bed = cyc_noise(N, rng, _curve(_grid(N), CENTRES, rumble_target()))
    bed = fx.highpass(bed, SR, 28, 2)
    fc = LP_END + (LP_HOT - LP_END) * c ** 0.8 + 500 * np.exp(-t / 0.06)     # (0-0.15 s: still bright from the jet)
    bed = fx.lowpass(fx.sweep(bed, SR, fc, 0.9, "lp"), SR, 900, 2)
    bed = bed / (np.std(bed[:n1]) + 1e-12)
    # the sub: the loop's two wandering partials, sagging 15 % in pitch as it dies
    sub = np.zeros(N)
    for f0, dev, a in SUB_PARTIALS:
        inst = (f0 + dev * np.clip(cyc_lfo(N, 0.3, 2.5, rng), -1.6, 1.6)) * (0.85 + 0.15 * c)
        ph = 2 * np.pi * np.cumsum(inst) / SR + rng.uniform(0, 2 * np.pi)
        sub += a * np.sin(ph) * np.exp(SUB_TURB[0] * np.clip(cyc_lfo(N, 0.5, 6.0, rng), -2.5, 2.5) +
                                       SUB_TURB[1] * np.clip(cyc_lfo(N, 6.0, 16.0, rng), -2.5, 2.5))
    sub = sub / (np.std(sub[:n1]) + 1e-12)
    sub = sub + fx.undb(RUMBLE_HARM_DB) * sub_harm(sub, 12.0, 0.4, 75.0, 240.0)     # the sub on a TV
    # the gasping: the dying flame's pulse, slowing and deepening (jittered phase: not a tremolo)
    rate = (GASP_HZ[1] + (GASP_HZ[0] - GASP_HZ[1]) * c) * (1 + 0.18 * np.clip(cyc_lfo(N, 0.5, 3.0, rng), -2, 2))
    gph = 2 * np.pi * np.cumsum(rate) / SR
    depth = GASP_DEPTH[1] + (GASP_DEPTH[0] - GASP_DEPTH[1]) * c
    gasp = np.exp(depth * (0.6 * np.sin(gph) + 0.4 * np.sin(2 * gph + 1.3)))
    gasp = gasp / np.mean(gasp)
    roil = fx.undb(1.5 * np.clip(cyc_lfo(N, 0.75, 4.0, rng), -2, 2))
    # the gulps: fuel vapour catching in the manifold (soft 60-300 Hz whumps)
    gul = np.zeros(N)
    L = n_(0.25)
    u = np.arange(L) / SR
    for tg, gdb in GULPS:
        b = fx.bandpass(rng.standard_normal(L), SR, 55, 320, 2)
        b = fx.peak(b, SR, rng.uniform(110, 160), 5.0, 1.0)
        b = norm(b) * (1 - np.exp(-u / 0.018)) * np.exp(-u / 0.06)
        i = n_(tg)
        gul[i:i + L] += b[:max(0, N - i)] * fx.undb(gdb)
    body = (bed * gasp + fx.undb(RUMBLE_SUB_DB) * sub * (0.6 + 0.4 * gasp)) * roil + GULP_GAIN * gul
    # grit: a gentle tanh on the surges, then a 1.1 kHz low-pass (the clip's harmonics stay low)
    k = np.std(body[:n1]) * 3.0
    body = np.tanh(body / k * fx.undb(3.0)) / fx.undb(3.0) * k
    body = fx.lowpass(body, SR, 1100, 4, zero_phase=True)
    y = fx.highpass(body * rumble_envelope(t), SR, 24, 2) * (t < ZERO_AT)
    return norm(y) * fx.undb(-1.0)


def relight(cr, rng):
    out = "audio/flamer/flamer_relight.ogg"
    D = 0.50
    N = n_(D)
    tk = fit(tick(rng, 2.5, 2500, 9000), n_(0.004)) + 0.4 * fit(tick(rng, 2.0, 700, 2500), n_(0.004))
    wh = whoomph(cr, out, rng, size=0.85, t20=0.11, dur=D - RELIGHT_AT, crest=6.0)
    wh = wh * shape([(0, 1), (D - RELIGHT_AT - 0.1, 1), (D - RELIGHT_AT, 0)], D - RELIGHT_AT, "cos")
    dd = D - RELIGHT_AT
    tt = np.arange(n_(dd)) / SR
    rr = roar(cr, out, dd, rng, rec_start=70.0, swell_db=1.5)                 # the jet taking over
    rr = norm(rr) * (1 - np.exp(-tt / 0.02)) * np.exp(-tt / 0.12)
    y = at(norm(tk) * fx.undb(-14), 0.002, N) + at(wh, RELIGHT_AT, N) + at(rr, RELIGHT_AT, N) * fx.undb(-9)
    return y


def vent(cr, rng):
    out = "audio/flamer/flamer_vent.ogg"
    D = 0.80
    N = n_(D)
    t = np.arange(N) / SR
    thunk = knock(rng, [150, 340, 620, 1150], [0.12, 0.1, 0.08, 0.05], [1, .8, .6, .35], exc_ms=2.0, lp=4000)
    clk = src(cr, out, "metal_pole_hit_gs", "the relief valve's iron", 0.302, 0.12, 0.9, hp=200)
    clk = damp(clk, 0.06)
    steam = src(cr, out, "water_vaporizing_on_hot_stones", "pressure bleeding off (steam hiss)", 0.6, D,
                hp=1500, lp=9000)
    steam = fit(steam, N)
    fc = 5500 * (2200 / 5500) ** (t / D)
    hiss = fx.sweep(rng.standard_normal(N), SR, fc, 1.1, "bp")
    hiss = norm(hiss) + 0.6 * norm(fx.sweep(steam, SR, fc, 0.9, "bp"))
    hiss = norm(hiss) * (1 - np.exp(-t / 0.012)) * np.exp(-t / 0.3) * \
        (1 + 0.25 * np.clip(lfo(D, 8, 30, rng), -2, 2))
    # the pressure dump: the relief valve's low whump (55 -> 34 Hz) and the line's bleed rumbling off
    whump = np.sin(2 * np.pi * np.cumsum(34 + 21 * np.exp(-t / 0.04)) / SR) * (1 - np.exp(-t / 0.002)) * np.exp(-t / 0.07)
    whump = np.tanh(2.0 * norm(whump) + 0.3) - np.tanh(0.3)
    bleed = fx.lowpass(fx.highpass(rng.standard_normal(N), SR, 28, 2), SR, 110, 4)
    bleed = norm(bleed) * (1 - np.exp(-t / 0.02)) * np.exp(-t / 0.15) * np.exp(0.3 * np.clip(lfo(D, 4, 14, rng), -2, 2))
    y = fx.mix([(thunk, 0.0005, 0), (clk, 0.0005, -4), (hiss, 0.006, -11), (norm(whump), 0.0005, -11),
                (norm(bleed), 0.004, -15)], SR, D)[:N]
    return y


def dry(cr, rng):
    out = "audio/flamer/flamer_dry.ogg"
    D = 1.10
    N = n_(D)
    t = np.arange(N) / SR
    y = np.zeros(N)
    for ts, g, t20, sz in [(0.0, 0.0, 0.10, 1.0), (0.21, -6.0, 0.08, 0.85), (0.43, -12.0, 0.06, 0.7)]:
        w = whoomph(cr, out, rng, size=sz, t20=t20, dur=0.26)
        w = w * shape([(0, 1), (0.18, 1), (0.26, 0)], 0.26, "cos")
        y += at(w, ts + 0.0005, N) * fx.undb(g)
    # the gurgle: fuel slugs through the line (short resonant blips 200-600 Hz)
    gur = np.zeros(N)
    tg = 0.55
    while tg < 0.80:
        nn = n_(0.03)
        f = rng.uniform(220, 600)
        b = np.sin(2 * np.pi * np.cumsum(np.linspace(f, f * 1.5, nn)) / SR) * np.exp(-np.arange(nn) / SR / 0.008)
        gur += at(b, tg, N) * rng.uniform(0.4, 1.0)
        tg += rng.uniform(0.018, 0.04)
    gur = fx.bandpass(gur, SR, 150, 2000, 2)
    # the spit: the last fuel crackling out
    spit = fx.bandpass(fx.crackle(0.12, SR, 260, rng, (0.2, 1.2), (-10, 0)), SR, 1000, 7000, 2)
    # a dry hiss
    hs = fx.bandpass(rng.standard_normal(N), SR, 2200, 6500, 2)
    hs = norm(hs) * np.clip((t - 0.55) / 0.08, 0, 1) * np.exp(-np.clip(t - 0.63, 0, None) / 0.13)
    y = norm(y) + at(norm(gur), 0.0, N) * fx.undb(-15) + at(norm(spit), 0.66, N) * fx.undb(-17) + hs * fx.undb(-21)
    return y


# ------------------------------------------------------------------ level, trimming, checks

def mastered(y, name):
    return fx.preview(y, SR, "flamer/" + name)[0]


def shipped(name):
    """The file to read for a sound: an unmastered render (<name>.ogg, 48 kHz) while one waits for ps2.py,
    else the file the game plays: <name>.wav for the one-shots (ps2.py ships them as 16-bit PCM and
    removes the render), flamer_loop.ogg for the loop (ps2.game_ext)."""
    p = os.path.join(OUT, name + ".ogg")
    return p if os.path.exists(p) else os.path.join(OUT, name + ps2.game_ext("flamer/%s.ogg" % name))


def momentary_at(x, sr, tc, w=0.4):
    """Momentary loudness (K-weighted, 400 ms) of the window centred on tc."""
    k = fx._k(x[:, None] if x.ndim == 1 else x.copy(), sr)
    ms = (k ** 2).sum(1)
    a, b = max(0, int((tc - w / 2) * sr)), min(len(ms), int((tc + w / 2) * sr))
    return -0.691 + 10 * np.log10(ms[a:b].sum() / (w * sr) + 1e-20)


def level_of(p, cls):
    return fx.mmax(p[:, None] if p.ndim == 1 else p, fx.OUT_RATE) if cls == "M" else \
        fx.integrated(p[:, None] if p.ndim == 1 else p, fx.OUT_RATE)


def peak_cap(y, ceil=-0.3, margin=0.05):
    """Brief 1.1 step 1 on the file as WRITTEN (the Vorbis round trip overshoots a limited peak)."""
    for _ in range(6):
        over = fx.peak_db(fx.roundtrip(y, SR)) - (ceil - margin)
        if over <= 0:
            break
        y = fx.limit(y, SR, fx.peak_db(y) - over - margin, release_ms=8.0)
    return y


def set_level(y, name, loop=False):
    """Gain (and if needed limit) y so its mastered preview lands on TARGET within 0.25 dB, with the
    render's peak <= -0.3 dBFS. Loops are limited cyclically (fx.cyclic) so the seam holds."""
    cls, aim = TARGET[name]
    y = fx.normalize(y, -1.0)
    for _ in range(8):
        p = mastered(y, name)
        miss = level_of(p, cls) - aim
        if abs(miss) <= 0.25:
            break
        y = fx.gain(y, -miss)
        if fx.peak_db(y) > -0.4:
            if loop:
                y = fx.cyclic(lambda z: fx.limit(z, SR, -0.5, release_ms=40.0), y, SR)
            else:
                y = fx.limit(y, SR, -0.5, release_ms=25.0)
        if not loop:
            y = peak_cap(y)
    return y


def tail_end(y, from_db=-30.0, t60=0.12):
    """A natural end: from the last point the 5 ms envelope is above from_db re the peak, an
    exponential decay instead of a stop (so the mastered last 10 ms are quiet too)."""
    y = np.concatenate([np.asarray(y, float), np.zeros(n_(1.3 * t60))])
    e = 20 * np.log10(fx.rms_env(y, SR, 5.0) / (np.abs(y).max() + 1e-12) + 1e-12)
    i = int(np.where(e > from_db)[0][-1])
    g = np.ones(len(y))
    g[i:] = np.exp(-6.9078 * np.arange(len(y) - i) / (t60 * SR))
    return y * g



BUILDERS = {"flamer_ignite": ignite, "flamer_loop": loop, "flamer_stop": stop, "flamer_relight": relight,
            "flamer_vent": vent, "flamer_dry": dry, "flamer_rumble": rumble}


def render(name, cr):
    rng = np.random.default_rng(SEEDS[name])
    if name == "flamer_loop":
        return set_level(loop(cr, rng), name, loop=True)
    if name == "flamer_ignite":
        return render_ignite(cr)
    y = BUILDERS[name](cr, rng)
    if name in ("flamer_stop", "flamer_rumble"):
        # the slap's hit is at sample 0 and it ends on its own cosine (cut at -72 dB so the mastered file
        # trails <= 20 ms); the rumble ends on the meter's zero
        y = set_level(y, name)
        return peak_cap(fx.finish(y, SR, end_db=-90 if name == "flamer_rumble" else -72, keep_start=True))
    keep = name == "flamer_relight"
    if keep:
        y = fx.align(y, SR, 1000 * RELIGHT_AT)
    fd, t60 = TAIL[name]
    y = fx.finish(tail_end(y, fd, t60), SR, end_db=-90, keep_start=keep)
    y = set_level(y, name)
    y = fx.finish(tail_end(y, fd, t60), SR, end_db=-90, keep_start=True)
    return peak_cap(y)


def render_ignite(cr):
    """The ignite's level is set in three parts: the whoomph's Mmax (-10), and the build's momentary
    loudness at 1.0 s and 2.5 s (BUILD_AIM) through a gain and a tilt on the build and the screech.
    The mastering chain is chaotic (ps2.py normalises to the peak, and the VAG noise on the whoomph's
    peak moves the whole file by up to ~0.5 dB for a tiny change), so the build is aimed RELATIVE to the
    Mmax, and of a few tiny final gain nudges the one landing nearest all three aims is kept."""
    name = "flamer_ignite"
    aim = TARGET[name][1]
    s = ignite(cr, np.random.default_rng(SEEDS[name]))
    t = np.arange(n_(IGNITE_LEN)) / SR

    def assemble(gb, tilt):
        g = fx.undb(gb + tilt * (np.minimum(t, IGNITE_AT) - 1.75))
        y = s["clack"] + (s["build"] + s["screech"]) * g + s["whoomph"]
        y = fx.gain(y, -fx.peak_db(s["whoomph"]) - 0.5)                  # the whoomph's peak at -0.5
        return fx.finish(y, SR, end_db=-90, keep_start=True)

    def f32(z):                                                          # (as the .wav is written)
        return z.astype(np.float32).astype(np.float64)

    def levels(z):
        q = mastered(z, name)
        return level_of(q, "M"), momentary_at(q, fx.OUT_RATE, 1.0), momentary_at(q, fx.OUT_RATE, 2.5)
    gb, tilt = 0.0, 0.0
    for it in range(12):
        y = f32(set_level(assemble(gb, tilt), name))                    # the whoomph's Mmax: -10
        L, m1, m25 = levels(y)
        e1, e25 = (m1 - L) - (BUILD_AIM[1.0] - aim), (m25 - L) - (BUILD_AIM[2.5] - aim)
        print("  ignite pass %d: Mmax %.1f  m(1.0) %.1f  m(2.5) %.1f  (gb %.1f tilt %.2f)" % (it, L, m1, m25, gb, tilt))
        if abs(e1) < 0.35 and abs(e25) < 0.35:
            break
        # the build's momentary at 1.0 s moves with gb - 0.75 tilt, at 2.5 s with gb + 0.75 tilt
        gb += -(e1 + e25) / 2
        tilt += -(e25 - e1) / 1.5

    def err(z):
        L, m1, m25 = levels(z)
        return abs(L - aim) + 0.5 * abs(m1 - BUILD_AIM[1.0]) + 0.5 * abs(m25 - BUILD_AIM[2.5])

    def take(g):
        return f32(peak_cap(f32(fx.gain(y, g))))
    z0 = take(0.0)
    best = (err(z0), 0.0, z0)
    for g in (-0.5, -0.4, -0.3, -0.2, -0.1, -0.05, 0.05, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6):
        if fx.peak_db(y) + g > -0.4 or best[0] <= 0.3:
            continue
        z = take(g)
        ez = err(z)
        if ez < best[0]:
            best = (ez, g, z)
    print("  ignite nudge %+.2f dB: level error %.2f dB" % (best[1], best[0]))
    return best[2]


# ------------------------------------------------------------------ the ferocity envelope (spec 14)

def env_values(x, sr, loop=False):
    """values[i] = 50 ms K-weighted level centred on i * 20 ms, -45..-5 dB -> 0..1, 3 decimals.
    i = 0 .. ceil(length / hop); a loop is measured cyclically, a one-shot sees silence outside."""
    n = len(x)
    pad = int(1.0 * sr)
    xx = np.concatenate([x[-pad:], x, x[:pad]]) if loop else np.concatenate([np.zeros(pad), x, np.zeros(pad)])
    k = fx._k(xx[:, None], sr)[:, 0]
    ms = k ** 2
    cs = np.concatenate([[0.0], np.cumsum(ms)])
    w = int(round(ENV_WIN * sr))
    count = int(np.ceil(n / sr / ENV_HOP - 1e-9))
    vals = []
    for i in range(count + 1):
        c = pad + int(round(i * ENV_HOP * sr))
        if loop:
            c = pad + int(round(i * ENV_HOP * sr)) % n
        a, b = c - w // 2, c - w // 2 + w
        L = -0.691 + 10 * np.log10((cs[b] - cs[a]) / w + 1e-20)
        vals.append(round(float(np.clip((L - ENV_FLOOR) / (ENV_CEIL - ENV_FLOOR), 0, 1)), 3))
    if loop:
        vals[-1] = vals[0]
    return vals


def write_env():
    sounds = {}
    for name in NAMES:
        p = shipped(name)
        if not os.path.exists(p):
            continue
        x, sr = fx.read(p, mono=True)
        if sr != fx.OUT_RATE:
            sys.exit("flamer --env: %s is not mastered yet (%d Hz): run ps2.py flamer first" % (p, sr))
        x = np.asarray(x, float).reshape(-1)
        sounds[name] = {"sample_rate": int(sr), "length": round(len(x) / sr, 4),
                        "values": env_values(x, sr, loop=name == "flamer_loop")}
    doc = {"version": 1, "hop": ENV_HOP, "window": ENV_WIN, "floor_db": ENV_FLOOR, "ceil_db": ENV_CEIL,
           "source": "audio/flamer.py --env: measured on the mastered files", "sounds": sounds}
    path = os.path.join(OUT, "flamer_env.json")
    with open(path, "w") as f:
        json.dump(doc, f, separators=(",", ":"))
        f.write("\n")
    for k, v in sounds.items():
        a = np.array(v["values"])
        print("env %-15s %4d values  min %.2f  mean %.2f  max %.2f" % (k, len(a), a.min(), a.mean(), a.max()))
    print("wrote", os.path.relpath(path, os.path.dirname(HERE)))



def check():
    for name in NAMES:
        p = shipped(name)
        if not os.path.exists(p):
            print(name, "missing")
            continue
        x, sr = fx.read(p, mono=True)
        m = fx.metrics(p, store=24000)
        cls, aim = TARGET[name]
        L = m["Mmax"] if cls == "M" else m["I"]
        print("%-15s %s dur %.3f  %s %.1f (aim %.1f)  peak %.2f  b %s  cent %d  attack %.1f  t20 %.0f  lead %.1f "
              "trail %.1f end %.0f  onset %.1f ms  seam %s" % (
                  name, "%d Hz" % sr, m["dur"], "Mmax" if cls == "M" else "I", L, aim, m["peak"],
                  [round(m[k], 1) for k in ("b80", "b250", "b2k", "b6k", "bhi")], m["centroid"], m["attack_ms"],
                  m["t20_ms"], m["lead_ms"], m["trail_ms"], m["end_db"], m["onset_main_ms"],
                  "%.2f/%.2f" % (m["seam_jump"], m["seam_level"]) if name == "flamer_loop" else "-"))
        if name == "flamer_ignite":
            print("   build m(1.0) %.1f  m(2.5) %.1f" % (momentary_at(x, sr, 1.0), momentary_at(x, sr, 2.5)))
        if name == "flamer_rumble":
            x = np.asarray(x, float).reshape(-1)
            e = fx.rms_env(x, sr, 5.0)
            last = np.where(20 * np.log10(e / (e.max() + 1e-12) + 1e-12) > -60)[0]
            print("   momentary (meter): %s   -60 dB end %.3f s (meter zero %.3f)" % (
                "  ".join("%.2f(%.2f) %.1f" % (tt, float(meter(tt)), momentary_at(x, sr, tt))
                          for tt in (0.5, 1.0, 1.375, 1.75, 2.125, 2.35)),
                (last[-1] + 1) / sr if len(last) else 0.0, ZERO_AT))


def main(argv):
    if "--why" in argv:
        for k, v in REASONS.items():
            print("%s: %s" % (k, v))
        return
    if "--env" in argv:
        write_env()
        return
    if "--check" in argv:
        check()
        return
    names = [a for a in argv if not a.startswith("-")] or NAMES
    cr = fx.Credits(GEN)
    os.makedirs(OUT, exist_ok=True)
    for name in NAMES:                                  # the credits always cover all seven
        with warnings.catch_warnings():
            warnings.simplefilter("ignore")
            if name not in names:
                BUILDERS[name](cr, np.random.default_rng(SEEDS[name]))
                continue
            y = render(name, cr)
        fx.write(os.path.join(OUT, name + ".ogg"), y, SR)
        print("wrote audio/flamer/%s.ogg  %.3f s  peak %.2f dBFS (unmastered)" % (name, len(y) / SR, fx.peak_db(y)))
    cr.dump()


if __name__ == "__main__":
    main(sys.argv[1:])
