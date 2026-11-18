shader_type spatial;
// Heat haze off a hot barrel: a small camera-facing patch where the view
// behind ripples upward, strongest in the middle, fading at the edges.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_mix;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float heat = 0.0;

void vertex() {
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sx, INV_VIEW_MATRIX[1] * sy, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float mask = clamp(1.0 - dot(p * vec2(1.0, 0.75), p * vec2(1.0, 0.75)), 0.0, 1.0);
	mask *= smoothstep(1.0, 0.3, UV.y) * 0.5 + 0.5;          // a little stronger low down, near the steel
	// rising wobble: two sine waves drifting up at different speeds
	float w = sin(UV.y * 22.0 + TIME * 9.0 + UV.x * 5.0) * 0.6 + sin(UV.y * 37.0 + TIME * 13.0 - UV.x * 8.0) * 0.4;
	vec2 off = vec2(w, w * 0.4) * 0.0035 * heat * mask;
	ALBEDO = texture(screen_tex, SCREEN_UV + off).rgb;
	ALPHA = clamp(mask * heat * 3.0, 0.0, 1.0);
}
