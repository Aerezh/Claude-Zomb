// Foliage cards (pine boughs): an alpha-cut texture, both sides drawn, and a
// gentle sway that grows toward the tips (vertex colour red = how free it is).
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float sway = 0.05;
instance uniform vec4 flash = vec4(0.0);

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = COLOR.r;
	float t = TIME;
	VERTEX.x += sin(t * 1.3 + wp.x * 0.31 + wp.z * 0.17) * sway * w;
	VERTEX.z += cos(t * 1.1 + wp.z * 0.29 + wp.x * 0.13) * sway * w;
	VERTEX.y += sin(t * 1.7 + wp.x * 0.5) * sway * 0.4 * w;
}

void fragment() {
	vec4 c = texture(albedo_tex, UV) * tint;
	if (c.a < 0.5) {
		discard;
	}
	ALBEDO = c.rgb;
	// the back of a card faces away from the light: keep it from going black
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
