shader_type spatial;
// The Shade's blink: a shockwave that follows the outline of its body. The
// body is described as a handful of rounded capsules (torso, head, arms,
// legs) projected onto this camera-facing quad and blended into one smooth
// silhouette (a signed distance field). A thin band of bent air starts on
// that outline and swells outward from it: the view is pushed out ahead of the
// band and pulled in behind, the colours split along it, and everything off
// the band is left untouched - only an outline, no blocks.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_mix;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float t = 0.0;
uniform float strength = 0.05;      // how far the view bends, in metres at the body
uniform float split = 0.6;          // chromatic aberration along the band
uniform float pull = 0.6;           // drawn this far toward the camera so the outline isn't hidden by the body
uniform float half_size = 1.7;      // the quad's half-size in metres
uniform float reach = 0.5;          // how far out from the body the band travels
uniform int nseg = 0;
uniform vec4 segs[12];              // capsule end points (a.xy, b.xy) in the quad's plane, metres, y up
uniform float radii[12];
uniform vec3 tint = vec3(0.025, 0.0, 0.045);

float sd_seg(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
	return length(pa - ba * h) - r;
}

float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

float body(vec2 p) {
	float d = 1e3;
	for (int i = 0; i < 12; i++) {
		if (i >= nseg) {
			break;
		}
		d = smin(d, sd_seg(p, segs[i].xy, segs[i].zw, radii[i]), 0.07);
	}
	return d;
}

void vertex() {
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sx, INV_VIEW_MATRIX[1] * sy, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX[3].z += pull;
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0) * half_size;
	float d = body(p);
	float e = 1.0 - pow(1.0 - clamp(t, 0.0, 1.0), 2.2);
	float radius = reach * e;
	float width = mix(0.035, 0.09, e);
	float x = (d - radius) / width;
	if (abs(x) > 3.2) {
		discard;                               // off the band: nothing at all
	}
	float wave = x * exp(-x * x * 1.6) * 1.6;
	float fade = pow(1.0 - clamp(t, 0.0, 1.0), 1.3);
	// which way is "out" from the body here
	vec2 g = vec2(body(p + vec2(0.01, 0.0)) - d, body(p + vec2(0.0, 0.01)) - d);
	g = g / max(length(g), 1e-6);
	vec2 dir = vec2(g.x, -g.y);                  // screen v runs down
	float disc = length(dFdx(SCREEN_UV)) / max(length(dFdx(UV)), 1e-6);   // screen UV per quad UV
	vec2 off = dir * wave * strength * fade * disc / (2.0 * half_size);
	vec2 uv = SCREEN_UV - off;
	float r = texture(screen_tex, uv - off * split).r;
	float gg = texture(screen_tex, uv).g;
	float b = texture(screen_tex, uv + off * split).b;
	float band = exp(-x * x * 1.4);
	ALBEDO = vec3(r, gg, b) + tint * band * fade;
	ALPHA = clamp(abs(wave) * 3.0 + band * 0.25, 0.0, 1.0) * clamp(fade * 3.0, 0.0, 1.0);
}
