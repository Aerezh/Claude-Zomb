// The Lich's burial linen (robe, mantle, hood, sleeves) and hemp cord.
// Vertex colour: rgb baked occlusion, dirt and mould; alpha = how freely the cloth hangs
// there (0 pinned .. 1 loose). The loose cloth trails behind its motion (drag), ripples
// (flutter) and sags; the mantle's shoulders follow the upper arms (UV2 = weights,
// skin_arms); the skirt's strips flutter each on their own phase (UV2.x, strips).
// collapse 0..1 crumples everything into a heap on the floor (the death).
// reveal: world height below which it has materialised (the entrance), with a burning edge.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_normal = true;
uniform float normal_depth = 0.9;
uniform vec4 tint : source_color = vec4(1.0);
uniform float back_dark = 0.42;          // the inside of the robe
uniform int mode = 0;                    // 0 plain, 1 mantle (follows the arms), 2 skirt strips
uniform vec3 shoulder_r = vec3(0.25, 0.22, 0.02);
uniform vec3 shoulder_l = vec3(-0.25, 0.22, 0.02);
uniform vec3 fire_col : source_color = vec3(0.35, 1.0, 0.35);
uniform float rough = 0.94;
// (FIXER) readable at its 9-16 m hover: a lighter fog of its own (the env's colour, density x ~0.45,
// set by lich_model.gd; volumetric fog skips it) and a faint rim of its own fire on the outline
uniform vec3 fog_col : source_color = vec3(0.0);
uniform float fog_k = 0.0;
uniform float rim_glow = 0.0;

instance uniform vec4 drag = vec4(0.0);          // xyz: world metres the loosest cloth trails by
instance uniform float flutter_t = 0.0;
instance uniform float flutter_amp = 1.0;
instance uniform float sag = 0.0;                // metres loose cloth sags (sleeves)
instance uniform float collapse = 0.0;
instance uniform vec4 heap = vec4(0.0, 0.0, 0.0, 0.6);   // xyz: floor centre of the heap, w: its radius
instance uniform vec4 shq_r = vec4(0.0, 0.0, 0.0, 1.0);  // upper arm rotations (quaternions, chest space)
instance uniform vec4 shq_l = vec4(0.0, 0.0, 0.0, 1.0);
instance uniform vec4 flash = vec4(0.0);
instance uniform float reveal = 100.0;
instance uniform float inner_glow = 0.12;        // the fire inside lighting the robe's inner face

varying vec3 wpos;
varying float loose;

vec3 rotq(vec4 q, vec3 v) {
	return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v);
}

vec4 part_q(vec4 q, float w) {
	vec4 iq = vec4(0.0, 0.0, 0.0, 1.0);
	if (dot(iq, q) < 0.0) q = -q;
	return normalize(mix(iq, q, w));
}

void vertex() {
	float w = COLOR.a;
	loose = w;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	if (mode == 1) {
		if (UV2.x > 0.001) {
			vec4 q = part_q(shq_r, UV2.x);
			v = shoulder_r + rotq(q, v - shoulder_r);
			n = rotq(q, n);
		}
		if (UV2.y > 0.001) {
			vec4 q = part_q(shq_l, UV2.y);
			v = shoulder_l + rotq(q, v - shoulder_l);
			n = rotq(q, n);
		}
	}
	vec3 wp = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	vec3 wn = normalize((MODEL_MATRIX * vec4(n, 0.0)).xyz);
	float ph = (mode == 2) ? UV2.x * 6.2832 : 0.0;
	float dl = length(drag.xyz);
	float t = flutter_t;
	vec3 fl = vec3(sin(t * 3.1 + wp.y * 7.0 + ph) * 0.6 + sin(t * 5.3 + wp.x * 9.0 + ph * 1.7) * 0.4,
		sin(t * 4.1 + wp.z * 6.0 + ph) * 0.25,
		cos(t * 2.7 + wp.y * 6.0 + ph * 1.3) * 0.6 + sin(t * 6.1 + wp.z * 11.0) * 0.4);
	wp += fl * w * 0.022 * flutter_amp * (1.0 + dl * 5.0);
	wp += drag.xyz * w + vec3(0.0, dl * 0.4 * w * w, 0.0);
	wp.y -= sag * w;
	if (collapse > 0.0) {
		vec2 d = (wp.xz - heap.xz) * 1.25;
		float r = length(d);
		float R = heap.w;
		if (r > R) d *= R / r;
		float lump = 0.6 + 0.4 * sin(wp.x * 23.0 + wp.z * 17.0) * sin(wp.y * 19.0);
		float h = heap.y + 0.025 + 0.2 * max(0.0, 1.0 - length(d) / R) * lump + max(wp.y - heap.y, 0.0) * 0.04;
		vec3 tgt = vec3(heap.x + d.x, h, heap.z + d.y);
		float c = smoothstep(0.0, 1.0, collapse);
		wp = mix(wp, tgt, c);
		wn = normalize(mix(wn, vec3(0.0, 1.0, 0.0), c * 0.6));
	}
	wpos = wp;
	mat4 inv = inverse(MODEL_MATRIX);
	VERTEX = (inv * vec4(wp, 1.0)).xyz;
	NORMAL = normalize((inv * vec4(wn, 0.0)).xyz);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	// the entrance: it burns into being from below
	float edge = reveal - wpos.y + (hash(floor(wpos.xz * 40.0)) - 0.5) * 0.08 + sin(wpos.x * 30.0 + TIME * 6.0) * 0.03;
	if (edge < 0.0) {
		discard;
	}
	vec4 t = texture(albedo_tex, UV);
	vec3 a = t.rgb * COLOR.rgb * tint.rgb;
	float inside = FRONT_FACING ? 0.0 : 1.0;
	a *= mix(1.0, back_dark, inside);
	if (use_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = normal_depth;
	}
	ALBEDO = mix(a, flash.rgb, clamp(flash.a, 0.0, 1.0));
	ROUGHNESS = rough;
	SPECULAR = 0.12;
	vec3 em = flash.rgb * max(flash.a - 0.5, 0.0);
	// the grave-fire inside lights the inner face, most toward the loose hem
	em += fire_col * t.rgb * inside * inner_glow * (0.15 + 0.85 * loose) * 0.9;
	// the burning edge while it materialises
	em += fire_col * 3.0 * smoothstep(0.06, 0.0, edge) * step(edge, 0.06) * step(reveal, 50.0);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	em += fire_col * rim * rim_glow * (1.0 - inside) * (0.6 + 0.4 * t.r);
	EMISSION = em;
	FOG = vec4(fog_col, 1.0 - exp(-fog_k * length(VERTEX)));
}
