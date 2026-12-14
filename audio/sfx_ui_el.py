#!/usr/bin/env python3
"""
The interface sounds (audio/sfx/: click, good, perfect, bad, buy, reload and the stingers wave, clear) from
ElevenLabs takes, in the PS2 style. This replaces audio/sfx_ui.py (the library/additive build, kept for reference:
running it would overwrite these files with the old design).

Sources: audio/sfx_ui_src/*.mp3, takes generated with ElevenLabs Sound Effects (text-to-sound v3,
eleven_text_to_sound_v3) on the project owner's account (44.1 kHz stereo MP3), named <slot>_<take>.mp3; the prompts
are in audio/sfx_ui_src/prompts.json and the credits (audio/credits/sfx_ui_el.json). Only the takes used are kept
(the folder has a .gdignore). Nothing here calls ElevenLabs.

    python3 -B audio/sfx_ui_el.py [names...]      names: click good perfect bad buy reload wave clear (default: all)
    flock <gp_ps2.lock> python3 -B audio/ps2.py audio/sfx/<name>.ogg ...

Writes UNMASTERED 48 kHz .ogg renders to audio/sfx/ (ps2.py masters them into the 16-bit .wav files the game loads:
store 32 kHz for click, good, perfect, buy, wave, clear; 22.05 kHz for bad and reload). Names, lengths and channel
counts (wave and clear STEREO, the rest mono) are the old ones, so no game code changes (but clear is 5.0 s since
2026-12-14, was 3.14 s: it plays at a wave's end, 30 s before the next wave's toll; a wave started early with [G]
fades it out first, Sfx.cut_clear in waves.gd).

HOW THEY PLAY (unchanged): Sfx.play, non-positional, on the Spu bus (the live room), so the blips are DRY; wave and
clear are stingers and carry their own hall. click is also the HIT MARKER (hud.gd: many per second), so it stays a
~50 ms tick.

ONE INSTRUMENT FAMILY, ONE KEY (A), as sfx_ui.py's set: every tonal take is varispeeded (fx.pitch, the sampler way:
pitch and length change together) so its strongest line lands on a note of A major (A, C#, E): the ratio is printed
per take below (E.peak_freq on the first 150 ms after the onset). Then: onset cut (lead_trim, the MP3 pre-echo off),
the room tone gated (blips), HP, per-slot EQ, cut at the old length with a dB-linear tail-off, level matched to the old
file on the mix rule's metric on the exact mastered preview (el_common.Out), crush_end.

SLOTS (take = sfx_ui_src/<slot>_<take>.mp3)
  (click, buy and wave also ring their tone through resonators excited by the take: ring(), TONE.)
  click    click_d (a relay tick; its 2015 Hz line -> A6 1760 Hz, x0.874), HP 400, high shelf 3 kHz -6,
           LP 6 kHz (the take's top was 3 kHz brighter than the old pip's), 50 ms (to -50 dB over
           the last 30 ms).
  good     good_b (two small bell notes; their 3164 Hz line -> A6 1760 Hz, x0.556: an octave and a bit lower,
           near the old A5/E6 blips), HP 300, high shelf 4 kHz -6, LP 8 kHz,
           0.25 s with a 0.12 s tail-off.
  perfect  perfect_a (three bright notes rising; the first at 2091 Hz -> A6 1760 Hz, x0.842), HP 300, high shelf
           4.5 kHz -4, 0.45 s with a 0.18 s tail-off.
  bad      bad_a (a dull falling buzz on a clunk; its 140 Hz body -> A2 110 Hz, x0.786: lower and duller), HP 60,
           LP 2.5 kHz, tanh 3 dB, 0.37 s with a 0.14 s tail-off.
  buy      buy_c (coins and the register bell; the bell's 4661 Hz -> C#8 4435 Hz, x0.951), HP 250, high shelf
           4 kHz -6, 0.39 s with a 0.12 s tail-off.
  reload   reload_refill_c (an ammo box latch, then the rounds rattling: two bursts ~0.2 s apart, as the old file's
           two hits), HP 150, high shelf 6 kHz -3, 0.32 s with a 0.08 s tail-off. Not tuned (a rattle).
  wave     wave_a, STEREO (one heavy gong toll in a hall: its 321 Hz line -> E4 330 Hz, x1.027), HP 40, high shelf
           2 kHz +3 (the old toll's metal shimmer: centroid 2 kHz, the take's 0.7 kHz), 2.99 s with a 0.9 s tail-off (to -24 dB:
           the hall rings to the end).
  clear    clear_throat_a, STEREO (2026-12-14: one breath of a deep male throat singer, kargyraa style: a growled
           70 Hz drone whose waveform alternates big and small cycles (the period-doubled rattle), the formant whistle
           gliding 1.6 -> 1.05 kHz at ~1.5 s, swelling ~8 dB to the end of the breath; the take is a near-mono voice):
           70.0 Hz -> C#2 69.3 Hz, x0.990; 0.29 s of its steady middle spliced out (2.95 s, correlation-aligned
           150 ms linear crossfade) so the breath dies away at ~4.8 s; HP 45, high shelf 3.5 kHz -4 (breath hiss);
           the "hall" space baked in (dark: damp 2.5 kHz, LP 5 kHz, wet -11 dB, decorrelated L/R tail: the stereo);
           5.0 s exactly, a 0.5 s tail-off to -18 dB (deep enough to be a decay, shallow enough that the 10-bit
           crush leaves no dead air at the end). Level matched to the old brass stinger's Lbar (levels.json).

Rejected takes: click a-c (their first line sits at 5-6 kHz: a click, not a pip), good a/c (same as b, b the
cleanest), good d (4.1 kHz: off the A family by a quarter tone), perfect b-d, bad b-d, buy a/b/d (b and d brighter
still), reload a/b/d (one burst), wave b-d (late onsets), clear_throat b/c (b: a weak whistle, 16 dB under a's; c: darker, a real
subharmonic growl, but its whistle 24 dB under the drone: a and its gliding whistle read as throat singing at once),
and the two other prompts' six takes (see prompts.json: smoother chest drones without the rattle, or synth-steady
harmonics decaying from the onset like a pad).
Seeded/deterministic (no random numbers).
"""
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np                            # noqa: E402

import ps2fx as fx                            # noqa: E402
import el_common as E                         # noqa: E402

SR = fx.SR
T = None
O = None

A_MAJOR = [440.0 * 2 ** (k / 12.0) for k in (0, 4, 7)]       # A, C#, E (any octave)


def a_note(f):
    """The nearest note of A major (A, C#, E, any octave) to f Hz."""
    cands = [b * 2 ** o for b in A_MAJOR for o in range(-5, 5)]
    return min(cands, key=lambda c: abs(np.log2(c / f)))


def tuned(y, f_now, f_want=None, label=""):
    f_want = f_want or a_note(f_now)
    r = f_want / f_now
    print("  %-14s %7.1f Hz -> %7.1f Hz  x%.3f" % (label, f_now, f_want, r))
    return fx.pitch(y, r)


def blip(take, L, lo, hi, want=None, hp=300, spec=(), tail=0.1, drive=0.0, gate=True, stereo=False, fixed=None,
         depth=-50.0):
    if stereo:
        y = E.take2(T, take)
    else:
        y = T.mono(take)
    y = y - np.mean(y, axis=0)
    y = E.lead_cut(y, -40.0, 1.0)
    y = fx.fade_in(y, SR, 0.5)
    if gate:
        y = E.gate_room(y, -46.0, -36.0)
    if lo is not None:
        f = fixed or E.peak_freq(y, lo, hi, t0=0.0, t1=0.15)
        y = tuned(y, f, want, take)
    y = fx.highpass(y, SR, hp, 4)
    if spec:
        y = fx.eq(y, SR, list(spec))
    if drive:
        y = fx.saturate(E.norm(y) * 0.9, drive, "tanh", mix=0.7)
    n = int(L * SR)
    return E.end_fade(fx.pad(y, n), n, tail * 1000, depth)


def ring(y, freqs, t60s, gains, sr=SR):
    """A bank of two-pole resonators (one per partial: its t60, its gain) EXCITED BY THE TAKE ITSELF: the take's own
    strike rings at the partials (the take's tone, made clear), normalised to the take's RMS. Mono or stereo."""
    from scipy import signal as sg
    x = np.asarray(y, float)
    out = np.zeros_like(x)
    for f, t60, g in zip(freqs, t60s, gains):
        r = np.exp(-6.91 / (t60 * sr))
        w = 2 * np.pi * f / sr
        out += g * sg.lfilter([1 - r], [1, -2 * r * np.cos(w), r * r], x, axis=0)
    return out * (E.rms(x) / (E.rms(out) + 1e-12))


def take_peaks(y, n, lo, hi, t1=1.0, sr=SR):
    """The take's n strongest spectral lines between lo and hi Hz (its first t1 s), at least a 6th of an octave apart."""
    from scipy import signal as sg
    m = fx._2d(y).mean(1)[:int(t1 * sr)]
    f, P = sg.welch(m, sr, nperseg=8192)
    k = np.where((f > lo) & (f < hi))[0]
    out = []
    for i in k[np.argsort(-P[k])]:
        if all(abs(np.log2(f[i] / o)) > 1 / 6 for o in out):
            out.append(float(f[i]))
        if len(out) == n:
            break
    return out


TONE = {"click": 12.0, "buy": 6.0, "wave": 6.0}   # the tonal ring's level re the take (dB): the old blips were pitched


def click():
    """(The verification found click, buy and wave much noisier than the old pitched blips, spectral flatness
    0.27 / 0.55 / 0.11 against 0.006 / 0.13 / 0.014: each now rings its tone, excited by its take, ring() above.)
    click: the take's tick through the old pip's partials, A6 x 1 / 1.981 / 3.178 (t60 50 / 40 / 25 ms), +12 dB."""
    y = blip("click_d", 0.05, 500, 6000, 1760.0, hp=400, spec=[("hs", 3000, -6.0), ("lp", 6000)], tail=0.03)
    y = y + ring(y, [1760.0, 1760.0 * 1.981, 1760.0 * 3.178], [0.05, 0.04, 0.025], [1.0, 0.7, 0.2]) * fx.undb(TONE["click"])
    n = len(y)
    return E.end_fade(y, n, 30.0, -50.0)


def good():
    return blip("good_b", 0.25, 400, 5000, 1760.0, spec=[("hs", 4000, -6.0), ("lp", 8000)], tail=0.12)


def perfect():
    return blip("perfect_a", 0.45, 400, 5000, 1760.0, spec=[("hs", 4500, -4.0)], tail=0.18)


def _bad():
    y = T.mono("bad_a")
    y = E.lead_trim(y - np.mean(y), -40.0, 1.0)
    y = E.gate_room(fx.fade_in(y, SR, 0.5), -46.0, -36.0)
    f = E.peak_freq(y, 60, 600, t0=0.1, t1=0.25)                 # the buzz's body after the clunk
    y = tuned(y, f, 110.0, "bad_a")
    y = fx.eq(fx.highpass(y, SR, 60, 4), SR, [("lp", 2500)])
    y = fx.saturate(E.norm(y) * 0.9, 3.0, "tanh", mix=0.7)
    n = int(0.37 * SR)
    return E.end_fade(fx.pad(y, n), n, 140.0, -50.0)


def buy():
    """buy: the till bell's own C#8 (4435 Hz) and the take's next two lines rung (t60 0.5 s), with the UI bell's A6
    under it as the old ka-ching had (1760 Hz x 1 / 1.981, t60 0.4 s), +6 dB."""
    y = blip("buy_c", 0.39, 3000, 6000, 4434.9, hp=250, spec=[("hs", 4000, -6.0)], tail=0.12)
    fr = [4434.9] + [f for f in take_peaks(y, 4, 2000, 7000, 0.3) if abs(np.log2(f / 4434.9)) > 1 / 6][:2]
    y = y + ring(y, fr + [1760.0, 1760.0 * 1.981], [0.5] * len(fr) + [0.4, 0.3],
                 [1.0] + [0.5] * (len(fr) - 1) + [0.8, 0.4]) * fx.undb(TONE["buy"])
    n = len(y)
    return E.end_fade(y, n, 120.0, -50.0)


def reload():
    return blip("reload_refill_c", 0.32, None, None, hp=150, spec=[("hs", 6000, -3.0)], tail=0.08)


def wave():
    """wave: the gong's own six strongest lines (120 Hz-3 kHz, after the tuning to E4) rung long (t60 2.5 s down to
    1.2 s up the series), +6 dB: the toll's hum and partials stand out of its wash as the old toll's did."""
    y = blip("wave_a", 2.99, 200, 400, 329.63, hp=40, spec=[("hs", 2000, 3.0)], tail=0.9, gate=False, stereo=True,
             depth=-24.0)
    fr = sorted(take_peaks(y, 6, 120, 3000, 1.0))
    y = y + ring(y, fr, list(np.linspace(2.5, 1.2, len(fr))), [1.0] * len(fr)) * fx.undb(TONE["wave"])
    return E.end_fade(y, len(y), 900.0, -24.0)


def splice(y, a, b, xf=0.15, search=0.02, sr=SR):
    """y with [a, b) seconds taken out: the join point after b moved (within +-search s) to where the waveform best
    matches the one after a (cross-correlation of the mid over xf), then a linear crossfade of xf (the two sides are
    the same steady drone, so linear keeps the level flat)."""
    i, k, n = int(a * sr), int(xf * sr), int(search * sr)
    m = y.mean(1)
    ref = m[i:i + k]
    j0 = int(b * sr)
    best = max(range(j0 - n, j0 + n + 1), key=lambda j: float(np.dot(ref, m[j:j + k])) /
               (np.sqrt(np.dot(m[j:j + k], m[j:j + k])) + 1e-12))
    w = np.linspace(0.0, 1.0, k)[:, None]
    return np.concatenate([y[:i], y[i:i + k] * (1 - w) + y[best:best + k] * w, y[best + k:]]), best / sr


def clear():
    """clear: one breath of kargyraa-style throat singing (the growled drone at 70 Hz with its period-doubled
    rattle, the formant whistle gliding 1.6 -> 1.05 kHz at ~1.5 s, swelling ~8 dB to the end), tuned to C#2, 0.29 s
    of its steady middle spliced out so the breath ends at ~4.8 s, a dark SPU hall baked in (stereo tail), 5.0 s."""
    y = E.take2(T, "clear_throat_a")
    y = y - y.mean(0)
    y = fx.fade_in(E.lead_cut(y, -40.0, 1.0), SR, 15.0)
    f = E.peak_freq(y, 50, 100, t0=0.5, t1=3.0)                   # the drone's fundamental (~70 Hz)
    y = tuned(y, f, a_note(f), "clear_throat_a")                  # -> C#2 69.3 Hz
    y, b = splice(y, 2.95, 3.25)
    print("  splice         2.95 s -> %.3f s (%.2f s out)" % (b, b - 2.95))
    y = fx.highpass(y, SR, 45, 4)
    y = fx.eq(y, SR, [("hs", 3500, -4.0)])                       # the breath hiss down, the whistle kept
    y = fx.baked(y, SR, "hall", wet_db=-11.0, damp_hz=2500.0, lp_hz=5000.0, hp_hz=120.0, stereo=True)
    n = int(5.0 * SR)
    return E.end_fade(fx.pad(y, n), n, 500.0, -18.0)


SLOTS = {"click": click, "good": good, "perfect": perfect, "bad": _bad, "buy": buy, "reload": reload,
         "wave": wave, "clear": clear}


def main():
    global T, O
    E.warnings_off()
    T = E.Takes("sfx_ui")
    O = E.Out("sfx_ui", T)
    want = [a for a in sys.argv[1:] if a in SLOTS] or list(SLOTS)
    for n in want:
        O.oneshot("sfx/" + n, SLOTS[n](), exact_len=n in ("click", "clear"))
    O.dump()
    if not os.environ.get("GP_EL_OUT"):
        T.credits("sfx_ui_el", "Generated with ElevenLabs Sound Effects (text-to-sound v3) on the project owner's "
                  "account; processed in audio/sfx_ui_el.py", out_ext=".wav")


if __name__ == "__main__":
    main()
