shader_type spatial;
// The Shade's teleport ripple: a thin shell of its own body that bends the
// view behind it a little, strongest along the silhouette, with the colours
// split apart at the edges. t runs 0..1 over the effect.
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled, blend_mix;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float t = 0.0;
uniform float grow = 0.035;       // how far the shell swells off the body (object units)
uniform float strength = 0.018;   // how much it bends the view
uniform float split = 0.6;        // chromatic aberration: how far the colours separate (x strength)

void vertex() {
	VERTEX += NORMAL * grow * (0.2 + 1.2 * t);
}

void fragment() {
	float fade = sin(clamp(t, 0.0, 1.0) * PI);
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.4);
	vec2 off = NORMAL.xy * strength * (0.25 + rim) * fade;
	vec2 uv = SCREEN_UV - off;
	float r = texture(screen_tex, uv - off * split).r;
	float g = texture(screen_tex, uv).g;
	float b = texture(screen_tex, uv + off * split).b;
	ALBEDO = vec3(r, g, b) + vec3(0.06, 0.0, 0.1) * rim * fade;
	ALPHA = clamp(0.25 + rim * 1.4, 0.0, 1.0) * fade;
}
