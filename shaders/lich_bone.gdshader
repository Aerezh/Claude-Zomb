// The Lich's bones: the baked atlas (lich_bone.png: aged bone, grime and occlusion in rgb, the
// mask of the green fire seeping from the skull's crack and its sockets in alpha).
// crack: how strongly that fire burns (it gutters out in the death); reveal: the entrance
// (it burns into being from below), flash: the hit flash, like a zombie's.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec3 fire_col : source_color = vec3(0.35, 1.0, 0.35);
uniform float rough = 0.78;
uniform float spec = 0.25;
// (FIXER) see lich_robe.gdshader: its own lighter fog
uniform vec3 fog_col : source_color = vec3(0.0);
uniform float fog_k = 0.0;

instance uniform vec4 flash = vec4(0.0);
instance uniform float reveal = 100.0;
instance uniform float crack = 1.0;
instance uniform float fire_lit = 0.0;   // green light on the bone from its own fire (rim)

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float edge = reveal - wpos.y + (hash(floor(wpos.xz * 50.0)) - 0.5) * 0.06 + sin(wpos.z * 40.0 + TIME * 7.0) * 0.025;
	if (edge < 0.0) {
		discard;
	}
	vec4 t = texture(albedo_tex, UV);
	vec3 a = t.rgb * tint.rgb;
	ALBEDO = mix(a, flash.rgb, clamp(flash.a, 0.0, 1.0));
	ROUGHNESS = rough;
	SPECULAR = spec;
	float pulse = 0.75 + 0.25 * sin(TIME * 9.0 + wpos.y * 30.0) * sin(TIME * 5.3);
	vec3 em = fire_col * t.a * t.a * crack * pulse * 2.6;
	// a faint rim of its own fire on the edges
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	em += fire_col * rim * fire_lit * a * 0.8;
	em += fire_col * 3.0 * smoothstep(0.05, 0.0, edge) * step(reveal, 50.0);
	em += flash.rgb * max(flash.a - 0.5, 0.0);
	EMISSION = em;
	FOG = vec4(fog_col, 1.0 - exp(-fog_k * length(VERTEX)));
}
