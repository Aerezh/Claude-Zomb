#!/usr/bin/env python3
"""
The world sounds (audio/sfx/: hit, headshot, swipe, hurt, build, break, door, step and the loops wind, embers, flies)
from ElevenLabs takes, in the PS2 style. This replaces audio/sfx_world.py (the library build, kept for reference:
running it would overwrite these files with the old design).

Sources: audio/sfx_world_src/*.mp3, takes generated with ElevenLabs Sound Effects (text-to-sound v3,
eleven_text_to_sound_v3) on the project owner's account (44.1 kHz stereo MP3), named <slot>_<take>.mp3; the prompts
are in audio/sfx_world_src/prompts.json and the credits (audio/credits/sfx_world_el.json). Only the takes used are
kept (the folder has a .gdignore). Nothing here calls ElevenLabs: the script only processes the files.

    python3 -B audio/sfx_world_el.py [names...]      (default: all)
    flock <gp_ps2.lock> python3 -B audio/ps2.py audio/sfx/<name>.ogg ... audio/sfx/wind.wav ...

Writes UNMASTERED 48 kHz renders: one-shots as audio/sfx/<name>.ogg (ps2.py masters them into the 16-bit .wav the
game loads, store 22.05 kHz), loops as float audio/sfx/<name>.wav (ps2.py writes the .ogg cyclically; flies stored
at 16 kHz). File names, lengths and channel counts are the old ones, so no game code changes.

WHERE THEY PLAY (unchanged): every one-shot through Sfx.play / play3d on the Spu bus, which adds the room live, so the
one-shots are DRY (the takes' room tone gated down 30 dB); wind, embers and flies loop on the dry SFX bus (SFX_LOOPS).

THE CHAIN (one-shots, sfx_world.py's rules on a performance instead of library layers): the take's mid at 48 kHz, DC
out; cut at its onset (lead_trim: leading silence and the MP3 pre-echo off, 1.5 ms ahead of the hit); the room tone
gated; high-passed (4th order) so < 80 Hz stays under the row's cap; per-slot EQ; a touch of tanh; cut on its own
decay at the old length (a dB-linear tail-off over the last part: never a chop); level matched to the old file on the
mix rule's metric, measured on the exact mastered preview (el_common.Out); the render ends where its mastered copy's
last non-zero sample is (crush_end).

SLOTS (take = sfx_world_src/<slot>_<take>.mp3; vs = varispeed)
  hit       hit_d (the deepest punch: the first 30 ms are the dull thud, the wet smack after it), HP 90, low shelf
            160 Hz +3, high shelf 2.2 kHz -7, LP 6 kHz (the take was a bright slap: centroid 2.2 kHz, old 0.7), tanh 4 dB, 0.19 s (old 0.187). It is also the footstep's level reference (REF_ALIAS).
  headshot  headshot_b (bone snap, wet pop, a short splatter), HP 100, high shelf 4 kHz -3, tanh 3 dB, 0.24 s.
  swipe     swipe_d x1.25 (the whoosh's peak moves from 135 to ~110 ms, as the old one's 115 ms), HP 150, high shelf
            2.5 kHz -6, peak 3.5 kHz +2 (the scratch), 0.24 s with a 90 ms tail-off.
  hurt      hurt_a (the grunt, from its onset), x0.95, HP 90, low shelf 250 Hz +2, high shelf 2.5 kHz -4, 0.43 s.
  build     build_d (hammer on plank and nail) from its onset, low shelf 200 Hz +4, high shelf 1.5 kHz -8, LP 5 kHz (the old
            knock's centroid was 450 Hz, the take's 1.1 kHz), 0.25 s.
  break     break_a (barricade smashing, debris), HP 80, high shelf 3 kHz -2.5, tanh 3 dB, 1.44 s with a 0.35 s tail-off.
  door      two layers: the creak of door_a (0-0.43 s, -1 dB) and the latch thump of door_d from its hit, laid so the
            thump lands on the old file's loudest moment (0.445 s), the creak crossfaded out into it; HP 70, 1.16 s.
  step      step_a (boot on snow and frozen dirt: the crunch) from its onset, x0.95, HP 90, high shelf 5 kHz -3,
            0.20 s.
  wind      11.60 s seamless STEREO loop (store 22.05 kHz): wind_b (the most even of the four 12 s takes), FFT
            varispeeded to 12.60 s and its last 1.0 s equal-power crossfaded into its head; two slow gust swells
            (whole cycles: 11.6 s / 2 and / 3, +-3 and +-1.5 dB) on the 300-4000 Hz band so the compound's wind still
            breathes like the old bed; HP 60 Hz, high shelf 1.2 kHz +4 (the take is darker than the old bed), LP 7 kHz
            (cyclic).
  embers    5.20 s seamless mono loop: embers_b (soft crackle), de-clicked of MP3 birdies, loud pops tamed
            (+6 dB over the 3 s median), FFT-fitted to 6.0 s and crossfaded 0.8 s into its head; laid twice, the
            second copy 0.41 of a cycle on (-3 dB each), the pops held within 7 dB of the 1 s median (pop_tame), its
            momentary max held within 2 dB of the old file's; HP 300, high shelf
            2.5 kHz +5 (the old crackle's 2 kHz brightness), LP 7 kHz.
            Quiet: matched to the old -35 LUFS.
  flies     6.00 s seamless mono loop (store 16 kHz): flies_a (a steady drone, then fly-bys), de-clicked, fly-bys
            tamed (+2 dB over the 3 s median, slaughterhouse_el.tame; a close buzz-by held within 6 dB of the 1 s
            median, pop_tame), a smooth whole-cycle swell (+-1.5 / 0.8 dB), crossfaded 0.48 s into its head; LP 4 kHz,
            low shelf 250 Hz +2.

Rejected takes: hit a (late onset), b/c (thinner); headshot a/c/d (longer splatters); swipe a-c; hurt b-d (late,
with room tone); build a-c; break b-d; door b/c; step b-d; wind a/c/d (one big swell each: it would mark the cycle);
embers a/c/d (c bright, d a loud pop); flies b-d (louder fly-bys). Seeded/deterministic: no random numbers.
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


def shot(take, L, a=None, b=None, vs=1.0, hp=90, spec=(), drive=3.0, tail=0.08, gate=True, on_db=-36.0):
    """The one-shot chain: onset cut, gated room, varispeed, HP, EQ, tanh, cut at L s with a dB-linear tail."""
    y = T.mono(take, a, b)
    y = y - np.mean(y)
    y = E.lead_trim(y, on_db, 1.5)
    y = fx.fade_in(y, SR, 0.5)
    if gate:
        y = E.gate_room(y, -42.0, -30.0)
    if vs != 1.0:
        y = fx.pitch(y, vs)
    y = fx.highpass(y, SR, hp, 4)
    if spec:
        y = fx.eq(y, SR, list(spec))
    if drive:
        y = fx.saturate(E.norm(y) * 0.9, drive, "tanh", mix=0.7)
    return E.end_fade(fx.pad(y, int(L * SR)), int(L * SR), tail * 1000, -50.0)


def hit():
    return shot("hit_d", 0.19, hp=90, spec=[("ls", 160, 3.0), ("hs", 2200, -7.0), ("lp", 6000)], drive=4.0, tail=0.09)


def headshot():
    return shot("headshot_b", 0.24, hp=100, spec=[("hs", 4000, -3.0)], drive=3.0, tail=0.10)


def swipe():
    return shot("swipe_d", 0.24, vs=1.25, hp=150, spec=[("hs", 2500, -6.0), ("peak", 3500, 2.0, 0.9)], drive=2.0, tail=0.09, gate=False)


def hurt():
    return shot("hurt_a", 0.43, vs=0.95, hp=90, spec=[("hs", 2500, -4.0), ("ls", 250, 2.0)], drive=3.0, tail=0.14)


def build():
    return shot("build_d", 0.25, hp=80, spec=[("ls", 200, 4.0), ("hs", 1500, -8.0), ("lp", 5000)], drive=3.0, tail=0.12)


def brk():
    return shot("break_a", 1.44, hp=80, spec=[("hs", 3000, -2.5)], drive=3.0, tail=0.35)


def door():
    L = 1.16
    creak = E.lead_trim(T.mono("door_a", 0.0, 0.47), -40.0, 1.5)
    creak = fx.fade_out(creak[:int(0.445 * SR)], SR, 30) * fx.undb(-1.0)
    th = T.mono("door_d")
    th = th - np.mean(th)
    i = int(0.221 * SR)                                     # door_d's latch thump (its main onset)
    th = E.preecho_cut(th, i, 1.5)
    hit_s = 0.221
    th = E.place_at(th, hit_s, 0.445, int(L * SR) + SR)
    y = fx.pad(creak, len(th)) + th
    y = E.gate_room(y, -44.0, -30.0)
    y = fx.highpass(y, SR, 70, 4)
    y = fx.saturate(E.norm(y) * 0.9, 2.0, "tanh", mix=0.6)
    return E.end_fade(y, int(L * SR), 250.0, -50.0)


def step():
    return shot("step_a", 0.20, vs=0.95, hp=90, spec=[("hs", 5000, -3.0)], drive=3.0, tail=0.09)


# ------------------------------------------------------------ loops

def wind():
    N = int(11.6 * SR)
    x = E.take2(T, "wind_b")
    x = x - x.mean(0)
    y = E.loop_one(x, N, 1.0)
    t = np.arange(N) / SR
    lfo = 3.0 * np.sin(2 * np.pi * t / 5.8) + 1.5 * np.sin(2 * np.pi * t / (11.6 / 3) + 1.1)
    band = E.cyc_eq(y, [("hp", 300), ("lp", 4000)])
    y = y + band * (fx.undb(lfo) - 1.0)[:, None]
    return E.cyc_eq(y, [("hp", 60), ("hp", 60), ("hs", 1200, 4.0), ("lp", 7000)])


def _tamed(take, K, over_db=14.0):
    import slaughterhouse_el as sl
    m = T.load(take).mean(1)
    m = m - m.mean()
    m, nclick = sl.declick(m, E.SRC_SR, over_db)
    m, gmin = sl.tame(m, E.SRC_SR, K, loop=False)
    print("  %s: %d clicks repaired, taming down to %.1f dB" % (take, nclick, gmin))
    return fx.resample(m, E.SRC_SR, SR)


def pop_tame(y, over_db, att_ms=0.7, rel_ms=30.0, sr=SR):
    """A fast cyclic limiter for the loudest pops of a loop: gain = min(0, median(1 s) + over_db - env), env = 4 ms
    RMS (dB, on the circle), attack att_ms, release rel_ms; the loop run three times round so the gain at the seam is
    the steady one."""
    from scipy import ndimage
    m = np.asarray(y, float)
    h = sr // 1000
    w = int(0.004 * sr)
    p = np.concatenate([m[-w:], m, m[:w]]) ** 2
    e = np.convolve(p, np.ones(w) / w, "same")[w:w + len(m)]
    fr = 10 * np.log10(e[::h] + 1e-20)
    med = ndimage.median_filter(fr, size=1001, mode="wrap")
    tgt = np.minimum(0.0, med + over_db - fr)
    a, r = np.exp(-1.0 / att_ms), np.exp(-1.0 / rel_ms)
    seq = np.concatenate([tgt, tgt, tgt])
    g = np.empty(len(seq))
    v = 0.0
    for i, t in enumerate(seq):
        c = a if t < v else r
        v = c * v + (1 - c) * t
        g[i] = v
    g = g[len(tgt):2 * len(tgt)]
    gs = np.interp(np.arange(len(m)), np.arange(len(g)) * h, g, period=len(m))
    return m * fx.undb(gs)


def embers():
    """(The verification heard 2 big pops and a few small ones repeat every 5.2 s cycle, and a pop just before the
    wrap: so the loop is laid twice, the second copy 0.41 of a cycle on (twice the events, each half as prominent, the
    same seam), the pops then held within 7 dB of the crackle's 1 s median (pop_tame), and its momentary max capped
    2 dB over the old file's (Out.cap_mmax).)"""
    N = int(5.2 * SR)
    m = _tamed("embers_b", 6.0)
    y = E.loop_one(m, N, 0.8)
    y = (y + np.roll(y, int(0.41 * N))) * fx.undb(-3.0)
    y = pop_tame(y, 7.0)
    return E.cyc_eq(y, [("hp", 300), ("hs", 2500, 5.0), ("lp", 7000)])


def flies():
    """(The verification heard two loud fly-pass swells repeat every cycle, peak -6 dBFS against the old -11: so the
    take's swells are tamed to 2 dB over its 3 s median (4 before), a close buzz-by held within 6 dB of the 1 s
    median (pop_tame), and the cycle given the old bed's smooth swell
    instead: +-1.5 dB on whole-cycle LFOs (1 and 3 per cycle).)"""
    N = int(6.0 * SR)
    m = _tamed("flies_a", 2.0)
    y = E.loop_one(m, N, 0.48)
    t = np.arange(N) / SR
    y = pop_tame(y, 6.0, att_ms=3.0, rel_ms=80.0)    # (a fly's close buzz-by: held within 6 dB of the 1 s median)
    y = y * fx.undb(1.5 * np.sin(2 * np.pi * t / 6.0) + 0.8 * np.sin(2 * np.pi * 3 * t / 6.0 + 1.3))
    return E.cyc_eq(y, [("lp", 4000), ("ls", 250, 2.0)])


ONESHOTS = {"hit": hit, "headshot": headshot, "swipe": swipe, "hurt": hurt, "build": build, "break": brk,
            "door": door, "step": step}
LOOPS = {"wind": wind, "embers": embers, "flies": flies}


def main():
    global T, O
    E.warnings_off()
    T = E.Takes("sfx_world")
    O = E.Out("sfx_world", T)
    want = [a for a in sys.argv[1:] if a in ONESHOTS or a in LOOPS] or list(ONESHOTS) + list(LOOPS)
    for n in want:
        if n in ONESHOTS:
            O.oneshot("sfx/" + n, ONESHOTS[n]())
        else:
            O.loop("sfx/" + n, LOOPS[n]())
    O.dump()
    if not os.environ.get("GP_EL_OUT"):
        T.credits("sfx_world_el", "Generated with ElevenLabs Sound Effects (text-to-sound v3) on the project owner's "
                  "account; processed in audio/sfx_world_el.py", out_ext=lambda r: ".ogg" if r.split("/")[-1] in LOOPS else ".wav")


if __name__ == "__main__":
    main()
