shader_type spatial;
// A bubble of bent air: samples the screen behind it, pushed outward along the
// surface normal, strongest at the rim. Used for the shade's teleport.
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled, blend_mix;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float strength = 0.11;
uniform float fade = 1.0;
uniform vec4 tint : source_color = vec4(0.62, 0.3, 1.0, 1.0);

void fragment() {
	float facing = abs(dot(NORMAL, VIEW));
	float rim = pow(1.0 - facing, 1.6);
	vec2 off = NORMAL.xy * strength * rim * fade;
	vec3 bent = texture(screen_tex, SCREEN_UV - off).rgb;
	ALBEDO = bent * (1.0 + rim * 0.25 * fade) + tint.rgb * rim * rim * rim * 0.12 * fade;
	ALPHA = clamp(rim * 2.2, 0.0, 1.0) * fade;
}
