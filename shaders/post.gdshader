// Full-screen PS1 post: a slight fisheye and chromatic aberration (player
// view only), 12-bit colour, ordered dithering, gloomy vignette; a Shade's
// psychic hit adds a purple tint, bloodshot veins and a violent 0.5 s screen warp.
shader_type canvas_item;

uniform float levels = 15.0;     // colour levels per channel (Game.DITHER_LEVELS sets it)
uniform float dither = 1.0;
uniform float vignette = 0.55;
uniform float hurt = 0.0;
uniform float fisheye = 0.0;      // barrel distortion strength (0.1 = slight)
uniform float aberration = 0.0;   // red/blue split at the edges, in UV units
uniform float psy_tint = 0.0;     // a Shade's stare: purple over everything (fades in 3 s)
uniform float psy_veins = 0.0;    // ...and dark purple bloodshot veins from the edges (10 s)
uniform float psy_warp = 0.0;     // ...and the screen warps for 0.5 s (1 at the hit -> 0; hud.gd)
uniform float psy_flash = 1.0;   // 0: this hit gets no negative flashes (hud.gd: one hit's flashes per second at most)
uniform float psy_warp_t = 0.0;   // seconds since the hit (drives the ripple and the pulse)

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
// branching vein lines: thin ridges of warped noise at three scales.
// x = the vein itself (narrow ridge), y = a wider halo around it for the glow
vec2 veins(vec2 p) {
	float v = 0.0;
	float h = 0.0;
	float a = 1.0;
	for (int k = 0; k < 3; k++) {
		vec2 w = p + vec2(vnoise(p * 1.7 + 3.1), vnoise(p * 1.7 - 5.3)) * 0.9;
		float n = abs(vnoise(w) * 2.0 - 1.0);
		v += a * smoothstep(0.075, 0.02, n);
		h += a * smoothstep(0.22, 0.0, n);
		p *= 2.1;
		a *= 0.55;
	}
	return clamp(vec2(v, h), 0.0, 1.0);
}

const float BAYER[16] = float[](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0);

void fragment() {
	vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);     // the dither stays locked to the screen
	// barrel distortion, normalised so the corners still land on the corners
	vec2 asp = vec2(TEXTURE_PIXEL_SIZE.y / TEXTURE_PIXEL_SIZE.x, 1.0);
	vec2 p = (UV - 0.5) * asp;
	float r2 = dot(p, p);
	float rc2 = dot(0.5 * asp, 0.5 * asp);
	vec2 q = p * (1.0 + fisheye * r2) / (1.0 + fisheye * rc2);
	vec2 uv = q / asp + 0.5;
	// psychic warp: a violent shock, worst in the first quarter second (wsh), then easing off with
	// psy_warp to exactly 0 at 0.5 s. The lens sucks in and blows out, hard-edged rings race out from
	// the centre, the view twists one way then the other, rows tear sideways, columns slip, whole
	// blocks jump, and the colours split into violet ghosts. The tears and jumps run on a stuttering
	// 15/s clock; it is all worked out per 2x2 block of view pixels and sampled nearest, so it moves
	// in chunky steps, and is dithered and quantised below like everything else.
	vec2 wsplit = vec2(0.0);
	float we = psy_warp;
	float wsh = 0.0;
	float wt = psy_warp_t;
	if (psy_warp > 0.0) {
		wsh = we * (0.3 + (1.0 - 0.3) * exp(-wt * 9.0));   // the shock: front-loaded
		float wst = floor(wt * 15.0);                                    // the stuttering clock
		vec2 wp = ((floor(px / 2.0) * 2.0 + 1.0) * TEXTURE_PIXEL_SIZE - 0.5) * asp;
		float wr = length(wp);
		vec2 dir = wp / max(wr, 1e-4);
		float zoom = 0.42 * wsh * cos(wt * 47.0) * (1.0 - 0.5 * wr);            // suck in / blow out (7.5 Hz)
		float ring = clamp(sin(wr * 22.0 - wt * 60.0) * 3.0, -1.0, 1.0) * 0.07 * wsh;   // hard rings racing out
		float tw = 0.7 * wsh * sin(wt * 28.0 + 0.6) * max(1.0 - 0.8 * wr, 0.0);   // twist, flipping direction
		vec2 wq = mat2(vec2(cos(tw), sin(tw)), vec2(-sin(tw), cos(tw))) * wp;
		vec2 d = (wq - wp) - wp * zoom + dir * ring;
		float row = floor(px.y / 8.0);                                                // torn rows
		d.x += step(1.0 - 0.55, hash(vec2(row, wst))) * (hash(vec2(row * 1.7, wst + 9.0)) - 0.5) * 0.26 * wsh;
		float col = floor(px.x / 10.0);                                                // slipping columns
		d.y += step(1.0 - 0.3, hash(vec2(col + 41.0, wst))) * (hash(vec2(col * 2.3, wst + 5.0)) - 0.5) * 0.16 * wsh;
		vec2 blk = floor(px / 12.0);                                                   // whole blocks jumping
		d += step(1.0 - 0.22 * wsh, hash(blk + wst * 3.7)) * (vec2(hash(blk * 1.3 + wst), hash(blk * 2.1 - wst)) - 0.5) * 0.2;
		uv = clamp(uv + d / asp, vec2(0.0), vec2(1.0));
		wsplit = (dir * (0.02 + 0.045 * wr) + vec2(0.01 * sin(wt * 60.0), 0.0)) * wsh / asp;
	}
	// chromatic aberration: red pushed out, blue pulled in, growing with distance from centre
	vec2 ca = (q / asp) * aberration * (r2 / rc2) * 2.0;
	// (wsplit: the warp's violet split, red and blue one way, green the other; 0 otherwise)
	vec3 c = vec3(texture(TEXTURE, uv + ca + wsplit).r, texture(TEXTURE, uv - wsplit * 0.7).g, texture(TEXTURE, uv - ca + wsplit).b);
	if (psy_warp > 0.0) {   // a swollen violet ghost of the view, shoved sideways
		vec2 gu = clamp(0.5 + (uv - 0.5) * (1.0 - 0.14 * wsh) + vec2(0.03 * sin(wt * 40.0), 0.0) * wsh, vec2(0.0), vec2(1.0));
		vec3 g = texture(TEXTURE, gu).rgb;
		c = mix(c, max(c, g * vec3(1.1, 0.6, 1.4)), 0.45 * wsh);
	}
	int x = int(mod(px.x, 4.0));
	int y = int(mod(px.y, 4.0));
	float bt = BAYER[y * 4 + x] / 16.0;            // 0..1 ordered-dither threshold
	float b = (bt - 0.5) * dither;
	if (psy_veins > 0.0 || psy_tint > 0.0) {
		// sampled on a chunky grid so the veins are drawn in the same fat
		// pixels as everything else, not as smooth vector lines
		vec2 blk = floor(px / 3.0) * 3.0 + 1.5;
		vec2 cp = (blk * TEXTURE_PIXEL_SIZE - 0.5) * asp;
		float edge = smoothstep(0.15, 0.8, length(cp * vec2(0.85, 1.1)));
		// a slow double heartbeat: the veins swell and their glow throbs with it
		float ph = fract(TIME * 0.95);
		float beat = exp(-ph * 14.0) + 0.6 * exp(-max(ph - 0.2, 0.0) * 14.0) * step(0.2, ph);
		// the veins reach in from the edges and pull back as they fade
		float reach = edge * psy_veins * (1.55 + 0.18 * beat) - (1.0 - psy_veins) * 0.3;
		float grow = smoothstep(0.0, 0.35, reach);
		vec2 vh = veins(cp * 7.0) * grow;
		// hard, dithered edges: each chunky pixel is either vein or not, the
		// Bayer threshold deciding the ones in between (PS1-style, no soft blend)
		float core = step(bt, vh.x * 1.2);
		// the glow hugs the veins (nothing out in the open), stepped in 3 dithered levels
		float hv = clamp((vh.y - 0.45) / 0.55 * (0.8 + 0.4 * beat), 0.0, 1.0);
		float halo = floor(hv * 3.0 + bt * step(0.001, hv)) / 3.0;
		float glow = (0.55 + 0.45 * beat) * psy_veins;
		c += vec3(0.2, 0.02, 0.27) * halo * (1.0 - core) * glow;             // a slight purple glow round each vein
		c = mix(c, vec3(0.045, 0.0, 0.055) + vec3(0.05, 0.0, 0.07) * beat * psy_veins, core * 0.95);   // the vein: almost black purple
		c = mix(c, c * vec3(0.7, 0.45, 0.75) + vec3(0.05, 0.0, 0.06), edge * psy_veins * 0.65);  // dark purple bruise round the edges
		c = mix(c, c * vec3(0.95, 0.7, 1.15) + vec3(0.06, 0.0, 0.1), psy_tint * 0.6);          // slight purple over everything
	}
	if (psy_warp > 0.0) {
		// a violet negative flashes on the hit's first frame or two, and once more a beat later
		float inv = (step(wt, 0.05) + step(0.115, wt) * step(wt, 0.15)) * we * psy_flash;
		c = mix(c, (vec3(1.0) - c) * vec3(0.8, 0.45, 1.0), clamp(inv, 0.0, 1.0));
		c = mix(c, c * vec3(1.15, 0.55, 1.4) + vec3(0.12, 0.0, 0.2), min(0.9 * wsh + 0.25 * we, 1.0));   // harsh violet wash
	}
	c = floor(c * levels + 0.5 + b) / levels;
	float d = length((UV - 0.5) * vec2(1.25, 1.0));
	c *= 1.0 - vignette * d * d * 1.6;
	c = mix(c, c * vec3(1.0, 0.25, 0.2) + vec3(0.12, 0.0, 0.0) * d, hurt);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
