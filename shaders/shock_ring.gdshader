shader_type spatial;
// The Shade's blink: a small shockwave. A camera-facing disc where a ring of
// bent air bursts outward from the body. Ahead of the ring the view is pushed
// out, behind it pulled back in (the derivative of a gaussian), so it reads as
// a pressure wave rather than a lens. The colours split along the ring, and it
// is sampled with nearest filtering so it stays in the chunky PS1 pixels.
// t runs 0..1 over the effect.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_mix;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float t = 0.0;
uniform float strength = 0.09;    // peak bend, as a fraction of the disc's size on screen
uniform float split = 0.55;       // chromatic aberration along the ring
uniform float pull = 0.7;         // drawn this far toward the camera (m), so the body bends too
uniform vec3 tint = vec3(0.025, 0.0, 0.045);

void vertex() {
	// always face the camera, keep the node's scale
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sx, INV_VIEW_MATRIX[1] * sy, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX[3].z += pull;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float e = 1.0 - pow(1.0 - clamp(t, 0.0, 1.0), 2.4);       // fast out, slowing
	float radius = mix(0.12, 0.92, e);
	float width = mix(0.07, 0.14, e);
	float x = (d - radius) / width;
	float wave = x * exp(-x * x * 1.6) * 1.6;                 // + ahead of the front, - behind
	float fade = pow(1.0 - clamp(t, 0.0, 1.0), 1.4) * smoothstep(1.0, 0.86, d);
	// bend in proportion to the disc's size on screen, so it looks the same near or far
	float disc = length(dFdx(SCREEN_UV)) / max(length(dFdx(UV)), 1e-6);
	vec2 dir = d > 0.001 ? p / d : vec2(0.0);
	vec2 off = dir * wave * strength * fade * disc;
	vec2 uv = SCREEN_UV - off;
	float r = texture(screen_tex, uv - off * split).r;
	float g = texture(screen_tex, uv).g;
	float b = texture(screen_tex, uv + off * split).b;
	float band = exp(-x * x * 1.2);
	ALBEDO = vec3(r, g, b) + tint * band * fade;
	ALPHA = clamp(abs(wave) * 2.5 + band * 0.3, 0.0, 1.0) * clamp(fade * 3.0, 0.0, 1.0);   // only where the air is bent
}
