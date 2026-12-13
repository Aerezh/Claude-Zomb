#!/usr/bin/env python3
"""
SUPERSEDED (Dec 2026): the shipped interface sounds (click, good, perfect, bad, buy, reload, wave, clear) are now built by
audio/sfx_ui_el.py from ElevenLabs takes (audio/sfx_ui_src/). Running this file would overwrite them with the old
library/additive build. Kept for reference.

sfx_ui.py: the interface sounds, remade in the PS2 style (brief.md section D).

    python3 audio/sfx_ui.py [names...]      (no names: all eight; e.g. "good perfect")

Writes UNMASTERED 48 kHz renders to audio/sfx/<name>.ogg (sfx.gd loads a file of a runtime sound's
name instead of its procedural version); audio/ps2.py masters them later (store 32 kHz for click,
good, perfect, buy, wave, clear; 22.05 kHz for bad and reload: VAG ADPCM, Gaussian droop, 32 kHz
Ogg). Seeded: a re-run gives the same files. Credits: audio/credits/sfx_ui.json (a run with names
replaces only those outputs' rows). Nobody can listen here: every choice below was judged from
measurements (ps2check on mastered copies) and old-vs-new spectrograms.

THE SET: ONE INSTRUMENT, ONE KEY (A)
  The era's UI was sampled, tonal, short and clean, one family of timbres. Here the "instrument" is
  a real 15 cm bell (lib misc/striking_a_bell_15cm_large, its cleanest single strike at 46.36 s)
  played the sampler way, by varispeed, with its 1110 Hz partial as the note, high-passed above its
  381 Hz hum (in good/perfect 6 dB under the partials, so its strike and texture show); with it additive partials at the bell's own ratios (1, 1.98/2.02 beating, 3.18,
  4.28) so the pitch reads at once and holds like a sampler's sustain, and a 3 ms mallet tick. Positive sounds rise in A (the old blips were A5/E6/E5 too); negative ones are low,
  dull and falling. The same bell, pitched down and damped, is the muted clunk under "bad", and,
  pitched down further, the metal shimmer on the wave bell; the A5 bell note crowns "clear".

OUTPUTS, WHAT THEY SIGNAL, HOW THEY PLAY (all Sfx.play: non-positional, Spu bus = live room, so
the blips are dry; wave and clear are stingers and carry a baked hall)
  click    menu buttons -6 dB, hover -18 dB (pitch_var 0.2), the HIT MARKER (hud.gd: -14 dB per hit,
           -8 per kill, pitch_var 0.1, many per second), weapon switch -6, flashlight -8, emplacement
           0, minigame -6/-4, shop -14/-8, debug -8, fallback reload -4.
           A tiny pitched relay tick, ~50 ms to -64 dB (t20 17 ms): an A6 (1760 Hz) pip with the
           bell's 1.98x and 3.18x partials, a recorded mechanical tack (lib foley/mechanical_tack,
           its first click) high-passed 500 Hz / low-passed 6 kHz as the edge. Must stay a very short tick (hit marker).
  good     minigame/repair hit -4 dB, revive 0 dB (pitch_var 0). Two bell notes rising a 5th,
           A5 -> E6 (880 -> 1319 Hz), 65 ms apart, the first choked by the second, ~0.25 s.
  perfect  minigame -4, repair -2, shop confirm -2 (pitch_var 0). Rising arpeggio A5-E6-A6
           (root, 5th, octave), 55 ms apart, the last note ringing: ~0.45 s.
  bad      can't build -6, minigame jam -4, repair miss -6. A falling tritone, Eb3 -> A2
           (156 -> 110 Hz), in a dull band-limited buzz (odd harmonics to ~2 kHz, never a naive
           square), each note on a muted clunk (the UI bell varispeeded to 3x the note, 0.3-0.42x,
           low-passed 1.5 kHz, t60 0.08 s).
  buy      every purchase 0 dB, layered with reload -4 or explosion -18. A till "ka-ching": four
           coin tinkles (lib foley/keys_shaking_gs transients pitched down 0.55-0.7x) and the antique
           register's bell (lib foley/wws_cashregisteratwolkoffhousemuseum at 9.04 s, pitched 0.5x,
           its ring held ~0.2 s) as the ring, with the UI bell's A6 under it for the family, ~0.39 s.
  reload   generic ammo refill: ammo crate -2, minigame full -2, shop -4, upgrade bench -4. An ammo
           box: latch clack (lib foley/342706 spacejoe lock open, pitched 0.8x, with a synthesized
           steel-box body), rounds rattling in (lib foley/pill_bottle_shake_once_gs pitched 0.65x,
           low-passed 3.5 kHz), a second, sharper clack shutting it (lib foley/342618 spacejoe lock
           close, 0.9x). Each clack starts on its recording's main contact (the weak pre-contacts
           are cut). Clacks at 0 and 0.25 s (the old one had three at 0, 0.22, 0.30), ~0.32 s.
  wave     wave start, +2 dB, pitch 0. One heavy toll, ~3 s: a recorded gong strike (lib
           misc/gong_or_bell_vibrant at 30.08 s) pitched up 1.25x (its 94 Hz hum to 118 Hz, strike
           partials 243-1180 Hz) and high-passed at 130 Hz (the old one was a 55 Hz sine bell, 83 %
           below 80 Hz), the 15 cm bell pitched to 0.42x and 0.6x as the metal of the strike, a
           synthesized ring of inharmonic upper partials (2.2-5 kHz, t60 0.8-2 s), the strike's
           first ms limited (crest100), then a baked SPU hall (rt60 2.2 s, stereo tail). Stereo
           (allowed for stingers).
  clear    wave cleared, 0 dB, pitch 0. A minor-plagal cadence resolving to major, Dm -> A
           (iv -> I, lowest notes D3 147 Hz and A3 220 Hz), in a sampled-ensemble timbre (three
           detuned band-limited saw stacks per note, each copy at its own start phase, a 40 ms
           swell, a brass-like filter sweep, late vibrato and a slow +-0.5 dB level drift per voice),
           a fixed brass/strings formant (+3 dB at 1.25 kHz, -2 dB at 1.8 kHz, +2 dB at 2.8 kHz), the
           UI bell's A5 on the resolution, +5 dB at 250 Hz and +5 dB above 2.5 kHz, a baked hall.
           ~3.1 s. Stereo. Still synthesis at heart: the library has no sampled strings or brass.

LEVELS (the mix rule, brief section 3; measured on the real mastered copy)
  click, good, perfect, buy, reload: plain Mmax parity. bad, wave, clear: E1 (Lbar parity): their
  references were bass (a 110 Hz square, a 55 Hz bell, a 110 Hz chord), so the remakes, voiced
  for a TV, sit lower in full-range loudness by (D_ref - D_new)/2. wave and clear are stereo
  against mono references: compared as Godot plays them (+3.01 dB credit to the mono side).
  Offsets inside the +-1.5 dB rule (LEVEL_DB): clear +1.0 dB (its reference's loudest moment was
  a tremolo swell 4.4 dB over its integrated level; the new steady chord's is ~2 dB over, so at
  plain E1 parity the cadence's loudest moment fell ~4.6 dB on full-range speakers); bad -0.6 dB
  (so build()'s limiter takes less off the buzz under the -7.8 dBFS peak ceiling: crest100 6.7).

TARGETS OUTSIDE THE ROW (ps2check on the mastered copies; every HARD check passes for all eight)
  reload  "dry" check: 3 envelope bumps after t20 (~154, 184, 241 ms) are the two rattle shakes and
          the lid clack, events of the sound itself, not echoes; nothing is baked.
  reload  the peak window (>= -5.7 dBFS at Mmax -21.7) needs the old file's spiky peak-to-loudness
          ratio (17.5 dB): hence a sparse sound with short clacks, the rattle 5 dB down and low-
          passed (keeps 250-2k <= 60 %), and the latch carrying a 0.12 s steel-box body (keeps
          crest100 <= 15).

SOURCES (all from lib/, credited per output in audio/credits/sfx_ui.json)
  misc/striking_a_bell_15cm_large (PD, stephan), misc/gong_or_bell_vibrant (PD, stephan),
  foley/mechanical_tack (PD, stephan), foley/keys_shaking_gs (CC BY 4.0, Gravity Sound),
  foley/wws_cashregisteratwolkoffhousemuseum (CC BY 4.0, Work With Sounds / Werstas),
  foley/342706_spacejoe_lock_3_open_lock_3 and 342618_spacejoe_lock_1_close_lock_3 (CC0, SpaceJoe),
  foley/pill_bottle_shake_once_gs (CC BY 4.0, Gravity Sound).
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import numpy as np  # noqa: E402

import ps2fx as fx  # noqa: E402

SR = fx.SR
GEN = "sfx_ui"
NAMES = ["click", "good", "perfect", "bad", "buy", "reload", "wave", "clear"]
cr = fx.Credits(GEN)


def out(name):
    return os.path.join(fx.AUDIO, "sfx", name + ".ogg")


def rel_out(name):
    return "audio/sfx/%s.ogg" % name


# note names (equal temperament, A4 = 440)
def hz(semis_from_a4):
    return 440.0 * 2 ** (semis_from_a4 / 12.0)


A2, Eb3, D3, F3, A3, Cs4, D4, E4, F4, A4, Cs5, E5, A5, E6, A6 = (
    hz(-24), hz(-18), hz(-19), hz(-16), hz(-12), hz(-8), hz(-7), hz(-5), hz(-4), hz(0),
    hz(4), hz(7), hz(12), hz(19), hz(24))


def norm(x):
    return x / (np.max(np.abs(x)) + 1e-12)


# ------------------------------------------------------------ the instrument

BELL_NOTE = 1110.0          # the 15 cm bell's lowest strong partial, used as "the note"
BELL_RATIOS = [1.0, 1.981, 2.021, 3.178, 4.284]   # its partials re the note (2199/2244 beat; 3528; 4755 Hz)
_bell = {}


def bell_src(output):
    """The 15 cm bell's clean single strike (46.32 s), the 381 Hz hum removed, peak 1 (cached;
    credited per output)."""
    cr.use(output, "misc/striking_a_bell_15cm_large",
           "the UI bell instrument: one strike (46.355-48.9 s of the file), varispeed per note")
    if "x" not in _bell:
        x, _, _ = fx.load("misc/striking_a_bell_15cm_large", 46.355, 48.9, sr=SR, quiet=True)
        x = fx.highpass(x, SR, 650, order=4)
        x = fx.fade_in(x, SR, 1.0)
        _bell["x"] = norm(x)
    return _bell["x"]


def flatten(x, keep_ms=6.0, win_ms=25.0):
    """A sampler's sustain: divide a struck sound by its own smoothed envelope after the first
    keep_ms, so the ring holds at the strike's level (its partials, beating and texture stay) and
    an amp envelope can shape it."""
    e = fx.rms_env(x, SR, win_ms)
    k = fx.n_(keep_ms / 1000, SR)
    ref = e[k] if k < len(e) else e.max()
    g = np.ones(len(x))
    g[k:] = ref / np.maximum(e[k:], ref * 1e-3)
    return x * g


def note_env(dur, hold, sus=0.55, d1=0.05, t60=1.2, att=0.0012, rel_db=-80.0):
    """The sampler's amp envelope: a fast attack, a quick drop to `sus` over d1, a slow decay
    (t60) while the key is held, then a cosine-shaped exponential release from `hold` to dur
    (-80 dB at the end; finish() cuts it where it passes -64 dB: a natural decay, not a chop)."""
    n = fx.n_(dur, SR)
    t = np.arange(n) / SR
    a = np.clip(t / att, 0, 1)
    body = sus + (1 - sus) * np.exp(-t / max(d1, 1e-4) * 3)
    body *= np.exp(-6.9078 * t / t60)
    rel = np.ones(n)
    k = t > hold
    if k.any():
        u = (t[k] - hold) / max(dur - hold, 1e-4)
        rel[k] = 10 ** (rel_db / 20 * u ** 1.15)
    return a * body * rel


def ui_note(f0, dur, hold, output, bright=1.0, sample_db=-9.0, mallet_db=-22.0, rng=1, sus=0.8, t60=1.5,
            env_kw=None):
    """One note of the UI bell. Layers: additive partials at the 15 cm bell's own ratios (the
    2.0x doublet beats like the real bell; the upper partials die faster), the recorded strike
    varispeeded to f0 (its attack and texture), and a 3 ms mallet tick. `bright` scales the upper
    partials."""
    g = fx._rng(rng)
    n = fx.n_(dur, SR)
    e = note_env(dur, hold, sus=sus, t60=t60, **(env_kw or {}))
    amps = [1.0, 0.42 * bright, 0.30 * bright, 0.30 * bright ** 1.5, 0.15 * bright ** 2]
    t60s = [9.0, 2.0, 1.6, 0.9, 0.6]
    syn = min((fx.partials([f0 * r for r in BELL_RATIOS], amps, t60s, dur, SR, rng=rng * 100 + k, attack=0.0)
               for k in range(24)), key=lambda z: np.max(np.abs(z[:fx.n_(0.03, SR)])))   # the start phases
    syn = norm(syn) * e                                                     # that give the lowest crest
    s = fx.pitch(bell_src(output), f0 / BELL_NOTE)
    s = norm(fx.fit(s, n)) * e / (e.max() + 1e-12)
    m = fx.bandpass(fx.noise(0.004, SR, rng=g), SR, 1800, 6500) * fx.decay(0.004, SR, 0.004, attack=0.0002)
    return fx.mix([(syn, 0, 0.0), (s, 0, sample_db), (norm(m), 0, mallet_db)], SR, dur=dur)


# ------------------------------------------------------------ the sounds

def make_click():
    """A tiny pitched relay tick: A6 bell partials + a recorded tack edge, 2 ms hold, decays to
    -64 dB by ~52 ms."""
    o = rel_out("click")
    g = np.random.default_rng(11)
    dur = 0.036
    tack, _, _ = cr.load("foley/mechanical_tack", o, "relay edge: its first click, band-passed 500-6000 Hz",
                         start=0.034, end=0.070, sr=SR, quiet=True)
    tack = fx.eq(tack, SR, [("hp", 500, 2), ("lp", 6000, 4)])
    tack = norm(fx.fit(tack, fx.n_(dur, SR)) * fx.decay(dur, SR, 0.025, attack=0.0))
    e = note_env(dur, 0.014, sus=0.8, d1=0.004, t60=1.0, att=0.0003, rel_db=-95.0)
    pip = fx.partials([A6, A6 * 1.981, A6 * 3.178], [1.0, 0.9, 0.25], [1.0, 1.0, 0.5], dur, SR, rng=g, attack=0.0)
    pip = norm(pip) * e
    return fx.mix([(pip, 0, 0.0), (tack, 0, -6.0)], SR, dur=dur + 0.01)     # room for finish() to cut


SAMPLE_DB = -6.0     # the recorded strike under good/perfect's partials (was -9: the partials read too ruler-straight)


def make_good():
    """Two bell notes rising a 5th, A5 -> E6; the first choked when the second sounds (one sampler
    voice), the second held ~0.12 s then released: ~0.25 s."""
    o = rel_out("good")
    a = ui_note(A5, 0.08, 0.06, o, bright=1.5, rng=21, sample_db=SAMPLE_DB)
    b = ui_note(E6, 0.21, 0.13, o, bright=1.4, rng=22, sample_db=SAMPLE_DB)
    return fx.mix([(a, 0.0, 0.0), (b, 0.065, -1.0)], SR)


def make_perfect():
    """Rising arpeggio A5-E6-A6 (root, 5th, octave), 55 ms apart, the last note held and ringing:
    ~0.45 s."""
    o = rel_out("perfect")
    a = ui_note(A5, 0.07, 0.05, o, bright=1.8, rng=31, sample_db=SAMPLE_DB)
    b = ui_note(E6, 0.07, 0.05, o, bright=1.8, rng=32, sample_db=SAMPLE_DB)
    c = ui_note(A6, 0.42, 0.25, o, bright=1.8, rng=33, sample_db=SAMPLE_DB + 2.0)
    return fx.mix([(a, 0.0, 0.0), (b, 0.055, -0.5), (c, 0.11, -1.0)], SR)


BAD_DRIVE = 2.0      # tanh drive of the buzz (dB; 4 made it denser: crest100 5.96)
BAD_CLUNK = -9.5     # the muted clunk under each note (dB re the buzz; carries more of the peak)


def make_bad():
    """A falling tritone, Eb3 -> A2, in a dull band-limited buzz (odd harmonics, a nasal 500-900 Hz
    hump, nothing above ~2 kHz), each note on a muted clunk (the UI bell pitched down and damped)."""
    o = rel_out("bad")

    def buzz(f0, dur, hold, droop=0.0):
        """Additive, band-limited: odd harmonics strong, evens weak, a nasal hump at ~650 Hz, rolled
        off over ~1.5 kHz. Schroeder phases spread each cycle's energy, so the wave is as dense as
        the square buzz it replaces (crest ~3 dB) without its aliasing."""
        n = fx.n_(dur, SR)
        f = f0 * (1 - droop * np.linspace(0, 1, n))
        ph = 2 * np.pi * np.cumsum(f) / SR
        N = int(2400 // f0)
        y = np.zeros(n)
        for k in range(1, N + 1):
            fk = k * f0
            a = (1.0 if k % 2 else 0.3) / k ** 0.6
            a *= 1.25 if k == 1 else 1.0
            a *= 1 + 1.2 * np.exp(-0.5 * (np.log2(fk / 650) / 0.6) ** 2)      # nasal hump
            a /= 1 + (fk / 1500) ** 3                                       # dull top
            y += a * np.sin(k * ph + np.pi * k * (k - 1) / N)
        y = fx.saturate(norm(y), BAD_DRIVE, "tanh")
        return y * note_env(dur, hold, sus=0.85, d1=0.03, t60=3.0, att=0.003)

    def clunk(f0, dur):
        s = fx.pitch(bell_src(o), f0 * 3 / BELL_NOTE)
        s = fx.fit(s, fx.n_(dur, SR)) * fx.decay(dur, SR, 0.08, attack=0.0)
        return norm(fx.lowpass(s, SR, 1500, order=2))

    n1 = fx.mix([(buzz(Eb3, 0.16, 0.12), 0, 0), (clunk(Eb3, 0.16), 0, BAD_CLUNK)], SR)
    n2 = fx.mix([(buzz(A2, 0.30, 0.15, droop=0.03), 0, 0), (clunk(A2, 0.30), 0, BAD_CLUNK)], SR)
    y = fx.highpass(fx.mix([(n1, 0.0, 0.0), (n2, 0.11, 0.0)], SR), SR, 80, order=2)
    return fx.lowpass(y, SR, 3000, order=2)


def make_buy():
    """A till "ka-ching": a first coin on the beat, the register's bell (pitched 0.5x so its ring
    sits at 2.2-6 kHz) as the ring, the UI bell's A6 under it for the family, three more coin
    tinkles (key-jingle transients pitched 0.55-0.7x), all low-passed at ~6.5 kHz."""
    o = rel_out("buy")
    keys, _, _ = cr.load("foley/keys_shaking_gs", o,
                         "coin tinkles: four single key-jingle transients, pitched 0.55-0.7x", sr=SR, quiet=True)
    coins = []
    for t, r in [(0.446, 0.62), (0.550, 0.70), (1.339, 0.55), (0.796, 0.66)]:
        a = int((t - 0.002) * SR)
        c = fx.pitch(keys[a:a + int(0.09 * SR)], r)
        c = fx.fade_in(c, SR, 0.5) * fx.decay(len(c) / SR, SR, 0.07, attack=0.0)
        coins.append(norm(fx.eq(c, SR, [("hp", 600, 2), ("lp", 8000, 4)])))
    reg, _, _ = cr.load("foley/wws_cashregisteratwolkoffhousemuseum", o,
                        "the till bell (the ring), pitched 0.5x", start=9.036, end=10.5, sr=SR, quiet=True)
    reg = fx.pitch(fx.fade_in(reg, SR, 1.0), 0.5)
    reg = fx.eq(reg, SR, [("hp", 900, 4), ("lp", 7500, 4)])
    reg = flatten(norm(reg[fx.n_(0.034, SR):fx.n_(0.6, SR)]), keep_ms=12)   # start on the strike; hold the ring
    reg = norm(reg * note_env(len(reg) / SR, 0.20, sus=0.75, d1=0.03, t60=1.5, att=0.0005))
    ding = ui_note(A6, 0.55, 0.20, o, bright=0.8, rng=52, mallet_db=-30)
    y = fx.mix([(reg, 0.0, 0), (ding, 0.0, -3), (coins[0], 0.0, -3), (coins[1], 0.05, -7),
                (coins[2], 0.10, -8), (coins[3], 0.16, -10)], SR)
    return fx.eq(y, SR, [("hp", 300, 2)])


PRE_MS = 0.1         # pre-roll before a clack's main contact (ms)


def make_reload():
    """An ammo box: latch clack (first, the loudest), rounds rattling in, the lid shut (last, a
    sharp clack 1.5 dB under), all short and dry."""
    o = rel_out("reload")
    op, _, _ = cr.load("foley/342706_spacejoe_lock_3_open_lock_3", o, "box latch clack (first), pitched 0.8x",
                       start=0.119, end=0.29, sr=SR, quiet=True)
    cl, _, _ = cr.load("foley/342618_spacejoe_lock_1_close_lock_3", o, "box lid clack (last), pitched 0.9x",
                       start=0.443, end=0.65, sr=SR, quiet=True)
    rat, _, _ = cr.load("foley/pill_bottle_shake_once_gs", o, "rounds rattling into the ammo box, pitched 0.65x",
                        start=0.315, end=0.56, sr=SR, quiet=True)

    def clack(x, r, body_f, t60=0.04, body_db=-6.0, dec=0.09):
        x = norm(fx.pitch(x, r))
        # start on the main contact: the strongest hit in the first 25 ms, backed up to where that
        # contact begins (the first sample within 2 ms before it at >= half its peak). The weak
        # pre-contacts before it are dropped (with them in, the 5 ms envelope kept rising for
        # ~5 ms: attack 3.1 ms).
        a = np.abs(x[:fx.n_(0.025, SR)])
        ip = int(np.argmax(a))
        j0 = max(ip - fx.n_(0.002, SR), 0)
        i = max(j0 + int(np.argmax(a[j0:ip + 1] >= 0.5 * a[ip])) - fx.n_(PRE_MS / 1000, SR), 0)
        x = fx.fade_in(x[i:], SR, 0.1)                   # start on the strike: no soft pre-click
        x = x * fx.decay(len(x) / SR, SR, dec, attack=0.0)
        dur = max(len(x) / SR, t60 * 1.1)
        body = fx.modes(x[:int(0.004 * SR)], SR, body_f, [t60, t60 * 0.8, t60 * 0.6], gains=[1.0, 0.7, 0.5], dur=dur)
        y = fx.mix([(x, 0, 0), (norm(body), 0, body_db)], SR)
        return norm(fx.eq(y, SR, [("hp", 300, 2), ("peak", 1200, 2, 1.0), ("lp", 5000, 2)]))

    # the latch: the loudest hit, with a steel-box body that holds ~0.1 s (keeps crest100 <= 15)
    c1 = clack(op, 0.8, [820, 1370, 2210], t60=0.12, body_db=-1.0, dec=0.1)
    # the lid: a sharp short clack (no ring), 1.5 dB under the latch: the sparse, spiky end that
    # gives the file the old one's peak-to-loudness ratio (peak window, brief 3 rule 5)
    c2 = clack(cl, 0.9, [760, 1290, 2050], t60=0.05, body_db=-4.0, dec=0.06)
    r = fx.pitch(fx.fade_in(rat, SR, 2), 0.65)
    r = fx.eq(r, SR, [("hp", 300, 2), ("lp", 3500, 2)]) * fx.env([(0, 1), (0.2, 1), (0.3, 0)], len(r) / SR, SR, "cos")
    return fx.mix([(c1, 0.0, 0.0), (norm(r), 0.008, -5.0), (c2, 0.25, -1.5)], SR)


def make_wave():
    """One heavy toll: a recorded gong strike pitched up 1.25x (hum 94 -> 118 Hz, strike partials
    243-1180 Hz) and high-passed at 130 Hz, its low partials cut and its 1 kHz strike lifted; the
    15 cm bell pitched to 0.42x and 0.6x as the bright metal of the strike (466-2900 Hz); a ring of
    inharmonic upper partials (2.2-5 kHz, t60 0.8-2 s: the shimmer a struck bell has, which the
    pitched-up gong recording lacks); a mallet thump; the strike's first ~10 ms limited
    (crest100 <= 8.5 dB before the room); then a baked SPU hall (stereo tail). ~3 s to a natural end."""
    o = rel_out("wave")
    g = np.random.default_rng(81)
    dur = 4.2
    gong, _, _ = cr.load("misc/gong_or_bell_vibrant", o, "the toll: one gong strike, pitched 1.25x (hum 94 -> 118 Hz)",
                         start=30.076, end=36.5, sr=SR, quiet=True)
    gong = fx.pitch(fx.fade_in(gong, SR, 1.0), 1.25)
    gong = norm(fx.eq(gong, SR, [("hp", 130, 4), ("peak", 240, -6, 1.0), ("peak", 1000, 4, 0.7), ("hs", 2000, 6)]))
    edge = norm(fx.lowpass(fx.pitch(bell_src(o), 0.42), SR, 5000, order=2))
    shim = norm(fx.lowpass(fx.pitch(bell_src(o), 0.6), SR, 6000, order=2))
    ring = norm(fx.partials([2150, 2690, 3310, 4120, 5030], [1, .8, .7, .5, .3], [2.0, 1.7, 1.4, 1.1, 0.8], dur, SR,
                            rng=83, detune_cents=4))
    strike = fx.bandpass(fx.noise(0.03, SR, rng=g), SR, 800, 5000) * fx.decay(0.03, SR, 0.03, attack=0.0003)
    y = fx.mix([(gong, 0, 0), (edge, 0, -5), (shim, 0, -8), (ring, 0, 0), (norm(strike), 0, -14)], SR, dur=dur)
    y = y * note_env(dur, 2.4, sus=1.0, d1=0.01, t60=9.0, att=0.0005)
    y = fx.limit_to_crest(y, SR, 8.5, mode="limit")
    return fx.baked(y, SR, "hall", rt60=2.2, wet_db=-8.0, stereo=True, lp_hz=6000, hp_hz=120)


CLEAR_FORMANT = True     # a fixed brass/strings formant (1.25 kHz and 2.8 kHz humps, a 1.8 kHz dip)


def make_clear():
    """A minor-plagal cadence resolving to major, Dm -> A (iv -> I; lowest notes D3 147 Hz and A3
    220 Hz), in a sampled-ensemble timbre (three detuned band-limited saw stacks per note, a
    brass-like filter swell, late vibrato), the UI bell's A5 on the resolution, a baked hall."""
    o = rel_out("clear")
    g = np.random.default_rng(71)
    gj = np.random.default_rng(73)          # the voices' level drift (its own stream: g's draws stay put)

    def voice(f0, dur, rel, att=0.03, bright=1.0):
        n = fx.n_(dur, SR)
        t = np.arange(n) / SR
        vib = 1 + 0.004 * np.sin(2 * np.pi * 5.2 * t + g.uniform(0, 6)) * np.clip((t - 0.35) / 0.4, 0, 1)
        k = np.arange(1, 40)
        y = np.zeros(n)
        for c in (-7, 0, 6):                  # each copy starts at its own phase: in-phase stacks
            off = int(g.integers(0, int(SR / f0)))  # spike at the onset (crest100 13.7 -> 11.6 dB)
            fr = f0 * 2 ** (c / 1200) * np.concatenate([np.full(off, vib[0]), vib])
            y += fx.harmonic(fr, dur + off / SR, SR, 1.0 / k, ceiling=8000)[off:off + n]
        fc = 1400 + 3200 * bright * np.exp(-t / 0.3) + 1200 * bright
        y = fx.sweep(y, SR, np.minimum(fc, 9000), q=0.8, mode="lp")
        e = fx.env([(0, 0), (att, 1), (att + 0.12, 0.8), (dur - rel, 0.65), (dur, 0)], dur, SR, "cos")
        # a player's bow/breath: slow per-voice level drift, +-0.5 dB at ~6 Hz (no two voices alike)
        pts = gj.normal(0, 0.25, int(dur * 6) + 3)
        e = e * 10 ** (np.interp(t, np.arange(len(pts)) / 6.0, pts) / 20)
        return norm(y) * e

    def chord(notes, gains, dur, rel):
        return fx.mix([(voice(f, dur, rel, att=0.04), 0, gd) for f, gd in zip(notes, gains)], SR)

    c1 = chord([D3, A3, D4, F4], [0, -3, -4, -5], 0.62, 0.12)
    c2 = chord([A3, E4, A4, Cs5], [0, -3, -4, -5], 2.0, 1.2)
    ding = ui_note(A5, 1.4, 0.5, o, bright=1.0, rng=72, t60=2.0)
    y = fx.mix([(c1, 0.0, 0.0), (c2, 0.55, 0.0), (ding, 0.55, -8.0)], SR)
    # weight at 80-250 (the roots D3/A3) and some brass edge at 2-6 kHz: the sweep alone left the
    # chord 80 % in 250-2k
    y = fx.eq(y, SR, [("hp", 120, 2), ("ls", 250, 3.0), ("hs", 2500, 5.0)])
    if CLEAR_FORMANT:
        y = fx.eq(y, SR, [("peak", 1250, 3.0, 1.0), ("peak", 1800, -2.0, 1.5), ("peak", 2800, 2.0, 1.2), ("ls", 250, 2.0)])
    return fx.baked(y, SR, "hall", rt60=1.8, wet_db=-8.0, stereo=True, lp_hz=7000, hp_hz=150)


MAKERS = {"click": make_click, "good": make_good, "perfect": make_perfect, "bad": make_bad, "buy": make_buy,
          "reload": make_reload, "wave": make_wave, "clear": make_clear}


# Level offsets from plain parity, inside the mix rule's +-1.5 dB (dB, applied on the mastered preview):
#   clear +1.0: its reference's loudest moment was a +-10 dB tremolo swell (Mmax-I 4.4 dB); the new
#     chord is steady (Mmax-I ~2 dB), so at integrated parity its loudest moment fell ~4.6 dB on full-
#     range speakers. +1.0 dB puts back part of that (integrated miss ~+0.9).
#   bad -0.6: less level under the peak ceiling (-7.8 dBFS), so the limiter takes ~2.5 dB off the
#     buzz instead of ~3.3 and crest100 reaches ~6.7 (row 6-10).
LEVEL_DB = {"clear": 1.0, "bad": -0.6}


def fit_level(y, name):
    """The mix rule (brief 3) on the mastered preview: match_ref's level, then the class-M peak
    window: if the peak sits over the window, a gentle limiter takes the excess off the transient
    and the level is matched again (reported as limit_db)."""
    rel = "sfx/" + name
    y = fx.normalize(y, -1.0)
    lim = 0.0
    for _ in range(6):
        z, rep = fx.match_ref(y, SR, rel)
        off = LEVEL_DB.get(name, 0.0)
        if off:
            z = z * 10 ** (off / 20)
            rep["L"] += off
            rep["miss_db"] += off
            rep["gain_db"] += off
            rep["peak"] += off
            if "peak_lo" in rep:
                rep["peak_ok"] = rep["peak_lo"] <= rep["peak"] <= rep["peak_hi"]
        if rep["cls"] != "M" or rep["peak_ok"] or rep["peak"] < rep["peak_lo"]:
            break
        over = rep["peak"] - (rep["peak_hi"] - 0.4)
        y = fx.limit(z, SR, fx.peak_db(z) - over, release_ms=40.0)
        y = fx.era(y, SR, rel)        # band-limit as ps2.py will, so the mastering adds no overshoot
        lim += over
    rep["limit_db"] = lim
    return z, rep


END_DB = {"click": -76.0}      # finish()'s cut level: the 50 ms tick decays so fast that its last 10 ms
                               # only average <= -60 dB re peak if it is cut lower than the default -64


def build(name, verbose=True):
    y = fx.finish(MAKERS[name](), SR, end_db=END_DB.get(name, -64.0))
    for _ in range(3):
        y, rep = fit_level(y, name)
        if fx.check_oneshot(y, SR)["end_db"] <= -61:
            break
        y = fx.finish(y, SR, end_db=END_DB.get(name, -64.0) - 2)        # the limiter lifted the tail re the peak: re-cut it
    if y.ndim == 1:
        # Vorbis spreads its coding noise over a whole block (up to 64 ms at 32 kHz): on a 50 ms
        # tick that lifts the last 10 ms to about -49 dB re peak. A little digital silence after the
        # natural decay (the rules allow 20 ms) keeps that noise out of the ending.
        for pad_ms in (0, 10, 13, 16, 19):
            z = np.concatenate([y, np.zeros(fx.n_(pad_ms / 1000, SR))])
            p, psr = fx.preview(z, SR, "sfx/" + name)
            if fx.check_oneshot(p, psr)["end_db"] <= -62:
                break
        y = z
    fx.write(out(name), y, SR)
    if verbose:
        print("%-8s L %.1f (ref %.1f) miss %+.2f  peak %.2f [%s..%s] ok=%s/%s  gain %+.1f  limited %s  peak-limit %.1f dB" % (
            name, rep["L"], rep.get("L_ref", float("nan")), rep["miss_db"], rep["peak"],
            "%.1f" % rep["peak_lo"] if "peak_lo" in rep else "-", "%.1f" % rep["peak_hi"] if "peak_hi" in rep else "-",
            rep["level_ok"], rep["peak_ok"], rep["gain_db"], rep["limited"], rep["limit_db"]))
    return y, rep


def dump_credits(names):
    """Write audio/credits/sfx_ui.json, keeping rows of outputs not rebuilt in this run."""
    path = os.path.join(fx.CREDITS_DIR, GEN + ".json")
    keep = []
    if os.path.exists(path) and set(names) != set(NAMES):
        built = {rel_out(n) for n in names}
        with open(path) as f:
            keep = [r for r in json.load(f) if r["output"] not in built]
    rows = keep + [r for r in cr.entries if r not in keep]
    rows.sort(key=lambda r: (r["output"], r["source"], r["use"]))
    os.makedirs(fx.CREDITS_DIR, exist_ok=True)
    with open(path, "w") as f:
        json.dump(rows, f, indent=1)
    return path


def main(argv):
    names = argv or NAMES
    for n in names:
        if n not in MAKERS:
            raise SystemExit("unknown sound %r (one of %s)" % (n, " ".join(NAMES)))
    for n in names:
        build(n)
    print("credits:", dump_credits(names))


if __name__ == "__main__":
    main(sys.argv[1:])
