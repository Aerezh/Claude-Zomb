// Full-screen PS1 post: a slight fisheye and chromatic aberration (player
// view only), 12-bit colour, ordered dithering, gloomy vignette.
shader_type canvas_item;

uniform float levels = 15.0;     // colour levels per channel (Game.DITHER_LEVELS sets it)
uniform float dither = 1.0;
uniform float vignette = 0.55;
uniform float hurt = 0.0;
uniform float fisheye = 0.0;      // barrel distortion strength (0.1 = slight)
uniform float aberration = 0.0;   // red/blue split at the edges, in UV units
uniform float psy_tint = 0.0;     // a Shade's stare: purple over everything (fades in 3 s)
uniform float psy_veins = 0.0;    // ...and dark purple bloodshot veins from the edges (10 s)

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
	// chromatic aberration: red pushed out, blue pulled in, growing with distance from centre
	vec2 ca = (q / asp) * aberration * (r2 / rc2) * 2.0;
	vec3 c = vec3(texture(TEXTURE, uv + ca).r, texture(TEXTURE, uv).g, texture(TEXTURE, uv - ca).b);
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
	c = floor(c * levels + 0.5 + b) / levels;
	float d = length((UV - 0.5) * vec2(1.25, 1.0));
	c *= 1.0 - vignette * d * d * 1.6;
	c = mix(c, c * vec3(1.0, 0.25, 0.2) + vec3(0.12, 0.0, 0.0) * d, hurt);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
