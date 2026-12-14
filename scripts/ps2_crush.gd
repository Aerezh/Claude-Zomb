extends RefCounted
## The PS2 bit-crush for sounds the game BUILDS at runtime (user request, Dec 2026: "the bit crush should
## apply to every sound in the game"). The sound files get it in audio/ps2.py (crush(), step 6; the
## Helios firing sound and the music by `ps2.py --crush-migrate`); this is the same crush for PCM made in
## GDScript: sfx.gd's procedural sounds (_wav() runs every one through it), so a fallback that is heard
## (sfx.gd "pump", the old zombie groans if audio/zombie is missing, any name without a file) is crushed too.
##
## The same two steps as ps2.py, with the same settings (keep them equal to CRUSH_BITS / CRUSH_HOLD_HZ):
##   1. sample-and-hold at min(HOLD_HZ, rate), in the stream's own rate: output sample k holds input
##      sample floor(floor(k * h / rate) * rate / h) (exact integer arithmetic, the grid starts at 0)
##   2. quantise to BITS bits, round(x * 2^(BITS-1)) / 2^(BITS-1), no dither, relative to full scale,
##      the codes limited to the largest at or below PEAK_MAX_DB (506/512 at 10 bits)
## Loop-safe: the grid starts at sample 0, so a loop whose length is a whole number of hold ticks (at
## 32 kHz and 16 kHz: any even length; every procedural loop is) keeps the grid running across the wrap.
## Any other loop gets a warning (its last tick is then held for a single sample at the seam).

const BITS := 10
const HOLD_HZ := 16000
const PEAK_MAX_DB := -0.1


## s: mono samples (-1..1) at `rate`; `gain` is applied after the input is clamped to -1..1 (sfx.gd's
## _wav() writes 32000 / 32768 of full scale, so the level stays what it was). Returns the crushed
## samples, each an exact multiple of 1 / 2^(BITS-1) (in 16-bit PCM: a multiple of 2^(16-BITS)).
@warning_ignore("integer_division")
static func crush(s: PackedFloat32Array, rate: int, loop: bool = false, gain: float = 1.0) -> PackedFloat32Array:
	var n := s.size()
	var out := PackedFloat32Array()
	out.resize(n)
	var q := float(1 << (BITS - 1))
	var lim := floorf(db_to_linear(PEAK_MAX_DB) * q)
	var h := mini(HOLD_HZ, rate)
	var hold := h > 0 and h < rate
	if loop and hold and (n * h) % rate != 0:
		push_warning("ps2_crush: loop of %d samples is not a whole number of %d Hz hold ticks: its seam may show a short hold" % [n, h])
	for k in n:
		var src := k
		if hold:
			src = mini(((k * h) / rate) * rate / h, n - 1)
		out[k] = clampf(roundf(clampf(s[src], -1.0, 1.0) * gain * q), -lim, lim) / q
	return out
