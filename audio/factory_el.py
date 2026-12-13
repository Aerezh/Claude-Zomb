#!/usr/bin/env python3
"""
The foundry's machine sounds (audio/factory/: factory_loop, blast_hum, crucible, steam_0..2) from ElevenLabs takes, in
the PS2 style. This replaces audio/factory.py (the library/synthesis build, kept for reference: running it would
overwrite these files with the old design).

Sources: audio/factory_src/*.mp3, takes generated with ElevenLabs Sound Effects (text-to-sound v3,
eleven_text_to_sound_v3) on the project owner's account (44.1 kHz stereo MP3), named <slot>_<take>.mp3; the prompts
are in audio/factory_src/prompts.json and the credits (audio/credits/factory_el.json). Only the takes used are kept
(the folder has a .gdignore). Nothing here calls ElevenLabs.

    python3 -B audio/factory_el.py [names...]      names: factory_loop blast_hum crucible steam (default: all)
    flock <gp_ps2.lock> python3 -B audio/ps2.py audio/factory/<loop>.wav ... audio/factory/steam_<k>.ogg ...

Writes UNMASTERED 48 kHz renders: loops as float audio/factory/<name>.wav (ps2.py writes the .ogg cyclically; store
22.05 kHz for factory_loop, 16 kHz for blast_hum and crucible), steam one-shots as .ogg (mastered to 16-bit .wav,
store 22.05 kHz). Names, lengths and channels as before (no game code changes).

  factory_loop  16.00 s seamless STEREO bed (store 22.05 kHz; sfx.gd plays it non-positional at -15 dB), 90 BPM,
                6 bars of 4, built as factory.py built it, from takes: factory_bed_b (machine hall: hum, rattle,
                chains, hiss; the steadiest of the four), its two channels FFT-fitted to 16.8 s and crossfaded 0.8 s
                into their heads, is the BED, 6 dB under the events' RMS (FL_BED_DB; factory.py's -10 dB left the takes' long press
                decays standing in holes); the PRESSES are factory_press
                takes a and b (a deep stamping slam with a clank) on beats 1 and 4 of every bar (as foundry_fx.gd's
                presses), from their onset, varispeeded 0.84-0.92 (seeded), beat 1 left and beat 4 right (pan
                0.45-0.6, -2.5 dB on beat 4), reaching the far side 14-22 ms later; the off-beat CLANKS are takes c and
                d varispeeded 0.62-0.75, high-passed 150 Hz, on 3 in 4 off-beats, panned anywhere, -10..-7 dB. Events
                wrap round the circle; the dark hall (RT60 2.2 s, wet -6 dB) is baked cyclically, HP 45 Hz, high shelf
                2 kHz -4 and LP 4.5 kHz (the takes' presses ring brighter than the old ones), a cyclic limiter for the press tips. Beat 1 lands 55 ms into the file (the seam falls on the bed just before a
                press, as before); no further rotation (the presses keep their phase).
  blast_hum     8.00 s seamless mono loop (store 16 kHz; 3D at -2 dB): blast_hum_a (low electrical hum and roar),
                FFT-fitted to 8.8 s (x0.91: 1.6 semitones deeper) and crossfaded 0.8 s into its head; a 50 Hz
                mains family (harmonics 2-6, 100-300 Hz, exactly periodic in 8 s) at -14 dB re the roar; a slow 4 s
                breath (+-1.5 dB, two whole cycles); LP 3 kHz.
  crucible      6.00 s seamless mono loop (store 16 kHz; 3D at -4 dB): crucible_d (thick blubs and pops over a low
                roar: the heaviest of the four), loud pops tamed (+7 dB over the 3 s median), FFT-fitted to 6.6 s and
                crossfaded 0.6 s into its head; low shelf 200 Hz +2, LP 5 kHz.
  steam_0..2    1.37 / 1.60 / 1.20 s mono one-shots (store 22.05 kHz; foundry_fx.gd on the Spu bus: DRY): steam takes a
                and b (a pipe vent bursting, the hiss fading; b from 0.15 s, its burst). Only two takes exist (the third generation of the node
                was refused by the server, uncharged), so steam_2 is take a again, varispeeded x1.17 (a smaller,
                higher vent; xcorr with steam_0 checked) and started 40 ms later. HP 300, peak 8 kHz +3 (the top
                survives the 22 kHz store), tanh 6 dB (mix 0.7), the room gated, a dB-linear tail-off over the last 0.5 s; dense: matched to
                the old very hot -7.7 LUFS (Mmax) with match_dense's limiter.

Rejected takes: factory_bed a/c/d (a and c carry loud one-off events, d a swelling drone), blast_hum b-d (b swells,
c and d thinner), crucible a-c (lighter, brighter). Seeded (np.random.default_rng(11) for the event layout).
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
FL_BED_DB = -6.0


def factory_loop():
    rng = np.random.default_rng(11)
    beat = 60.0 / 90.0
    N = 16 * SR
    st = np.zeros((N, 2))

    def place(sig, t, pan=0.0, g_db=0.0, haas_ms=0.0):
        g = fx.undb(g_db)
        for c, w in enumerate((np.sqrt((1 - pan) / 2), np.sqrt((1 + pan) / 2))):
            far = (c == 0 and pan > 0) or (c == 1 and pan < 0)
            E.place_wrap(st[:, c], sig * g * w * np.sqrt(2), t + (haas_ms / 1000 if far else 0.0))

    press = []
    for tk in ("factory_press_a", "factory_press_b"):
        p = E.lead_trim(T.mono(tk), -36.0, 1.5)
        press.append(E.norm(fx.highpass(fx.fade_out(p, SR, 150), SR, 40, 2)))
    clank = []
    for tk in ("factory_press_c", "factory_press_d"):
        c = E.lead_trim(T.mono(tk), -36.0, 1.0)
        clank.append(E.norm(fx.fade_out(c, SR, 150)))
    for b in range(24):
        if b % 4 not in (0, 3):
            continue
        k = int(rng.integers(0, 2))
        hit = E.norm(fx.pitch(press[k], rng.uniform(0.84, 0.92)))
        pan = rng.uniform(0.45, 0.6) * (-1 if b % 4 == 0 else 1)
        place(hit, b * beat, pan, 0.0 if b % 4 == 0 else -2.5, haas_ms=rng.uniform(14, 22))
    for b in range(24):
        if b % 2 != 1 or rng.random() < 0.25:
            continue
        c = clank[int(rng.integers(0, 2))]
        c = fx.highpass(fx.pitch(c, rng.uniform(0.62, 0.75)), SR, 150, 2)
        c = c * fx.decay(len(c) / SR, SR, 0.5)
        place(E.norm(c), b * beat + rng.uniform(0, 0.03), rng.uniform(-0.8, 0.8), rng.uniform(-10, -7))
    lvl = E.rms(st)
    bed = E.take2(T, "factory_bed_b")
    bed = bed - bed.mean(0)
    bed = E.loop_one(bed, N, 0.8)
    bed = E.cyc_eq(bed, [("hp", 60)])
    bed = bed / (np.std(bed) + 1e-12)
    st = st + bed * lvl * fx.undb(FL_BED_DB)
    import ambience as A
    st = A.stereo_hall_loop(st, sr=SR, rt60=2.2, wet_db=-6.0, predelay_ms=35.0, damp_hz=3000.0, lp_hz=5500.0)
    st = E.cyc_eq(st, [("hp", 45), ("hs", 2000, -4.0), ("lp", 4500)])
    st = E.cyc(lambda z: fx.limit(fx.normalize(z, -1.0), SR, -4.0, release_ms=60), st)
    return np.roll(st, int(0.055 * SR), axis=0)                 # beat 1 lands 55 ms in


def blast_hum():
    N = 8 * SR
    m = T.mono("blast_hum_a")
    m = m - m.mean()
    y = E.loop_one(m, N, 0.8) if len(m) >= int(8.8 * SR) else E.loop_one(E.fft_len(m, int(8.8 * SR)), N, 0.8)
    t = np.arange(N) / SR
    hum = sum(a * np.sin(2 * np.pi * 50.0 * k * t + 0.7 * k) for k, a in zip(range(2, 7), [1.0, 0.8, 0.6, 0.45, 0.3]))
    hum = np.tanh(1.3 * hum / np.std(hum))
    y = y + hum * (E.rms(y) * fx.undb(-14.0) / E.rms(hum))
    y = y * fx.undb(1.5 * np.sin(2 * np.pi * t / 4.0))
    return E.cyc_eq(y, [("hp", 40), ("lp", 3000)])


def crucible():
    import slaughterhouse_el as sl
    N = 6 * SR
    m = T.load("crucible_d").mean(1)
    m = m - m.mean()
    m, g = sl.tame(m, E.SRC_SR, 7.0, loop=False)
    print("  crucible_d: pops tamed down to %.1f dB" % g)
    m = fx.resample(m, E.SRC_SR, SR)
    y = E.loop_one(E.fft_len(m, int(6.6 * SR)), N, 0.6)
    return E.cyc_eq(y, [("hp", 30), ("ls", 200, 2.0), ("lp", 5000)])


STEAM = [("steam_a", 0.0, 1.0), ("steam_b", 0.15, 1.0), ("steam_a", 0.04, 1.17)]


def steam(i, L):
    tk, a, vs = STEAM[i]
    y = T.mono(tk, a)
    y = y - np.mean(y)
    y = E.lead_trim(y, -36.0, 1.0)
    y = fx.fade_in(y, SR, 2.0)
    y = E.gate_room(y, -44.0, -30.0)
    if vs != 1.0:
        y = fx.pitch(y, vs)
    y = fx.eq(fx.highpass(y, SR, 300, 4), SR, [("peak", 8000, 3.0, 0.8)])
    y = fx.saturate(E.norm(y) * 0.9, 6.0, "tanh", mix=0.7)       # dense (the old hiss was limited hot)
    n = int(L * SR)
    return E.end_fade(fx.pad(y, n), n, 500.0, -45.0)


def main():
    global T, O
    E.warnings_off()
    T = E.Takes("factory")
    O = E.Out("factory", T)
    names = ["factory_loop", "blast_hum", "crucible", "steam"]
    want = [a for a in sys.argv[1:] if a in names] or names
    for n in want:
        if n == "factory_loop":
            O.loop("factory/factory_loop", factory_loop(), rotate=False)
        elif n == "blast_hum":
            O.loop("factory/blast_hum", blast_hum())
        elif n == "crucible":
            O.loop("factory/crucible", crucible())
        else:
            for i in range(3):
                rel = "factory/steam_%d" % i
                O.oneshot(rel, steam(i, O.target(rel)["len_s"]), dense=True)
    O.dump()
    if not os.environ.get("GP_EL_OUT"):
        T.credits("factory_el", "Generated with ElevenLabs Sound Effects (text-to-sound v3) on the project owner's "
                  "account; processed in audio/factory_el.py",
                  out_ext=lambda r: ".wav" if "steam" in r else ".ogg")


if __name__ == "__main__":
    main()
