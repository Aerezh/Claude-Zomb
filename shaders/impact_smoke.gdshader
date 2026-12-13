shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;
// Bullet-impact smoke (scripts/impact_smoke.gd): one MultiMesh of camera-facing puffs.
// Per instance: the transform's scale is the puff's size, COLOR its surface tint and
// alpha, INSTANCE_CUSTOM = (spin angle, seed, age 0..1, -). Lit, so in the dark maps it
// only shows where a lamp, a flashlight or the muzzle flash reaches it, with a faint
// self-glow floor (`glow`) so a puff in your own torch beam never reads as a hole.
// The edge is lumpy and the alpha is cut into a few dithered steps (PS2 transparency,
// not a smooth modern gradient).

uniform float glow = 0.06;

varying float v_seed;
varying float v_age;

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
	float rot = INSTANCE_CUSTOM.x;
	float c = cos(rot);
	float sn = sin(rot);
	vec2 v = VERTEX.xy;
	VERTEX.xy = vec2(c * v.x - sn * v.y, sn * v.x + c * v.y);
	// round-ish normals: a side light (a lamp beside the hole) shades one flank of the puff
	NORMAL = normalize(vec3(VERTEX.xy * 1.4, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(VIEW_MATRIX) * mat3(INV_VIEW_MATRIX);
	v_seed = INSTANCE_CUSTOM.y;
	v_age = INSTANCE_CUSTOM.z;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float sd = v_seed * 6.2832;
	// a lumpy outline that slowly churns as it ages
	float lump = 0.78 + 0.13 * sin(a * 3.0 + sd) + 0.08 * sin(a * 5.0 + sd * 2.7 + v_age * 3.0);
	float shape = 1.0 - smoothstep(lump * 0.15, lump * 0.97, r);
	float n = vnoise(p * 2.6 + vec2(sd, sd * 0.7) + vec2(0.0, -v_age * 1.5));
	n = 0.6 * n + 0.4 * vnoise(p * 5.3 + vec2(sd * 1.3, 4.0));
	float al = COLOR.a * pow(shape, 0.6) * (0.7 + 0.5 * n);
	// a few hard alpha steps, ordered-dithered (4x4 Bayer on the screen pixel)
	ivec2 q = ivec2(FRAGCOORD.xy) % 4;
	int bi = q.x + q.y * 4;
	float bayer[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	float steps = 6.0;
	al = floor(al * steps + bayer[bi] / 16.0) / steps;
	if (al <= 0.001) {
		discard;
	}
	vec3 col = COLOR.rgb * (0.8 + 0.4 * n);
	ALBEDO = col;
	ALPHA = clamp(al, 0.0, 1.0);
	ROUGHNESS = 1.0;
	EMISSION = col * glow;
}
