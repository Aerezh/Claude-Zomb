// Grave-fire on a mesh (the lantern-fire in the Lich's ribcage, the fire under its skirt,
// the entrance pillar): tongues of flame scrolling up a UV (v = 0 at the base .. 1 at the
// tips), from noise, coloured from deep green through green to a pale yellow-green core.
// Additive, unshaded, both faces.
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, fog_disabled;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 col_dark : source_color = vec3(0.02, 0.25, 0.06);
uniform vec3 col_mid : source_color = vec3(0.35, 1.0, 0.35);
uniform vec3 col_core : source_color = vec3(0.78, 1.0, 0.5);
uniform float speed = 1.6;
uniform float scale_u = 2.0;
uniform float taper = 1.0;        // 1: flames die toward v = 1; -1: toward v = 0
uniform float energy = 2.2;
uniform float rim_fade = 1.0;     // fade where the surface is seen edge-on (soft volumes)

instance uniform float power = 1.0;

void fragment() {
	vec2 uv = UV;
	float v = taper > 0.0 ? uv.y : 1.0 - uv.y;
	float t = TIME * speed;
	float n1 = texture(noise_tex, vec2(uv.x * scale_u, v * 0.9 - t * 0.55)).r;
	float n2 = texture(noise_tex, vec2(uv.x * scale_u * 2.1 + 0.37, v * 1.7 - t * 1.1)).g;
	float n3 = texture(noise_tex, vec2(uv.x * scale_u * 4.0 + 0.71, v * 3.0 - t * 2.0)).b;
	float n = n1 * 0.55 + n2 * 0.3 + n3 * 0.15;
	// tongues: the higher, the more the noise has to give to burn
	float body = smoothstep(0.36 + v * 0.42, 0.58 + v * 0.42, n);
	body *= 0.55 + 0.45 * n2;
	body *= smoothstep(0.0, 0.08, v) * smoothstep(1.0, 0.75, v);
	float face = abs(dot(NORMAL, VIEW));
	body *= mix(1.0, smoothstep(0.0, 0.6, face), rim_fade);
	float hot = clamp(body * 1.4 - v * 0.6, 0.0, 1.0);
	vec3 c = mix(col_dark, col_mid, smoothstep(0.0, 0.5, body));
	c = mix(c, col_core, smoothstep(0.55, 1.0, hot));
	ALBEDO = c * body * energy * power;
}
