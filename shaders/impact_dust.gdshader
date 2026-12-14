shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// The mine's impact dust (scripts/impact_dust.gd through scripts/impact_smoke.gd's dust()):
// camera-facing puffs like shaders/impact_smoke.gdshader's, but made for a cloud you stand
// in, in the dark:
// - Per instance: the transform's x scale is the puff's width and its y scale its height (dust
//   sifting from the roof is a tall streak), COLOR its tint and alpha, INSTANCE_CUSTOM = (spin
//   angle, seed, age 0..1, glitter).
// - Lit (lamps, your flashlight), never self-lit beyond a faint floor, so in the pitch dark it only
//   exists where a light finds it. Each light's contribution is compressed (`light_soft`): a cloud
//   a metre in front of your torch is bright, not a white disc.
// - Your own muzzle flash (the gun in hand, the mounted MG you're on) is culled from the dust's layer
//   and added here instead (`flash_*`, set every frame by impact_dust.gd), in the one blended pass:
//   a real light lights a transparent thing in an extra additive pass per light, so forty puffs
//   stacked in front of a muzzle flashing 12 times a second summed to a white blob.
// - Softer, lumpier, clotted edges than the plain smoke, and a puff thins (to `near_floor`) as it
//   reaches the lens (`near_fade` metres): inside the cloud it is a veil, not a flat sprite.
// - Coal dust glitters: a few specks catch the light and wink.
// - The alpha is cut into ordered-dithered steps (PS2 transparency), as the plain smoke's.

uniform float glow = 0.03;
uniform float light_soft = 0.15;
uniform vec3 flash_pos = vec3(0.0);
uniform vec3 flash_col = vec3(0.0);    // colour x energy (0: no flash)
uniform float flash_range = 1.0;
uniform float near_fade = 1.0;
uniform float near_floor = 0.3;
uniform float soft_m = 0.6;           // soft edge where a puff meets the rock (metres of depth)
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

varying float v_seed;
varying float v_age;
varying float v_glit;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	float rot = INSTANCE_CUSTOM.x;
	float c = cos(rot);
	float sn = sin(rot);
	vec2 v = VERTEX.xy;
	VERTEX.xy = vec2(c * v.x - sn * v.y, sn * v.x + c * v.y);
	NORMAL = normalize(vec3(VERTEX.xy * 1.2, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * sy, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(VIEW_MATRIX) * mat3(INV_VIEW_MATRIX);
	v_seed = INSTANCE_CUSTOM.y;
	v_age = INSTANCE_CUSTOM.z;
	v_glit = INSTANCE_CUSTOM.w;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;          // (the outline never reaches the quad's corners: skip them before any work)
	}
	// fade out as it reaches the lens, and soft where it meets the wall, the floor or a post (no hard
	// line where the quad goes into the rock); a fragment these leave nothing of is dropped before the noise
	float depth = -VERTEX.z;
	float zd = texture(depth_tex, SCREEN_UV).r;
	vec4 sv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, zd * 2.0 - 1.0, 1.0);
	float scene = -sv.z / sv.w;
	float al = COLOR.a * mix(near_floor, 1.0, smoothstep(0.25, 0.25 + near_fade, depth)) * clamp((scene - depth) / soft_m, 0.0, 1.0);
	if (al < 0.03) {
		discard;
	}
	float a = atan(p.y, p.x);
	float sd = v_seed * 6.2832;
	// a lumpy, churning outline and a clotted body: two octaves, drifting as it ages
	float lump = 0.74 + 0.14 * sin(a * 3.0 + sd) + 0.09 * sin(a * 5.0 + sd * 2.7 + v_age * 3.0) + 0.05 * sin(a * 9.0 - sd);
	float shape = 1.0 - smoothstep(0.0, lump, r);
	vec2 q = p * (1.0 + 0.35 * v_age);
	float n = 0.6 * vnoise(q * 2.4 + vec2(sd, sd * 0.7) + vec2(0.0, -v_age * 1.2)) + 0.4 * vnoise(q * 6.3 + vec2(sd * 1.3, 4.0));
	// clots: thin where the noise is low, so the edge breaks up into tufts and holes as it thins
	float body = shape * shape * (3.0 - 2.0 * shape);
	al *= smoothstep(0.02, 0.45, body * (0.6 + 0.85 * n));
	ivec2 qq = ivec2(FRAGCOORD.xy) % 4;
	int bi = qq.x + qq.y * 4;
	float bayer[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	float steps = 6.0;
	al = floor(al * steps + bayer[bi] / 16.0) / steps;
	if (al <= 0.001) {
		discard;
	}
	// denser clots a shade darker (they shadow themselves), thin wisps paler
	vec3 col = COLOR.rgb * (0.62 + 0.62 * n) * (1.0 - 0.25 * body);
	if (v_glit > 0.0) {
		vec2 cell = floor(UV * 30.0);
		float h = hash21(cell + vec2(floor(v_seed * 97.0), floor(v_age * 8.0 + v_seed * 5.0)));
		col += vec3(0.5, 0.48, 0.42) * step(0.993, h) * v_glit;
	}
	ALBEDO = col;
	ALPHA = clamp(al, 0.0, 1.0);
	ROUGHNESS = 1.0;
	EMISSION = col * glow;
	if (flash_col.r + flash_col.g + flash_col.b > 0.0) {
		// the muzzle flash: falls off over its range, squeezed hard (it is a flicker on the cloud, not a lamp)
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float f = max(1.0 - distance(wp, flash_pos) / flash_range, 0.0);
		vec3 l = flash_col * f * f * 0.25;
		EMISSION += col * l / (vec3(1.0) + l * 1.2);
	}
}

void light() {
	// wrapped diffuse (dust scatters light all round), each light's share compressed
	float wrap = clamp(dot(NORMAL, LIGHT) * 0.5 + 0.5, 0.0, 1.0);
	vec3 l = LIGHT_COLOR * ATTENUATION * wrap / PI;
	DIFFUSE_LIGHT += l / (vec3(1.0) + l * light_soft);
}
