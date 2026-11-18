shader_type spatial;
// One billow of fire (THE BRAZIER's jet, its burst, splash, patches and burning
// bodies): a camera-facing quad, turned by the particle's spin (INSTANCE_CUSTOM.x),
// its shape eaten by scrolling noise so the flame boils and tears at the edges, its
// colour running down the palette with the particle's age (INSTANCE_CUSTOM.y):
// yellow-white core -> orange -> deep red -> gone. COLOR (the particle's) scales it.
// The jet's particles (flame_particles.gdshader) carry their velocity in their
// transform's x axis, longer than the others: the billow is drawn stretched along
// its flight as the screen sees it (long streaks from the side, round from behind).
// A billow is fully there from its first frames (the jet shows right from the nozzle),
// burns hotter while it's young, and fades out as it fills the view (a billow nearly as
// big as its distance from the eye: the fire splashed on a wall in your face doesn't
// flood the screen).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 core = vec3(3.0, 2.3, 1.2);      // the palette (flame_fx.gd FLAME_PALETTES), linear HDR
uniform vec3 mid = vec3(2.4, 0.9, 0.2);
uniform vec3 outer = vec3(0.9, 0.25, 0.05);
uniform float bright = 1.0;
uniform float gain = 0.036;
uniform float sat = 1.8;               // the game grades its picture down (0.75 saturation, filmic): fire is pushed back up
uniform float tear = 0.9;              // how much the noise eats the edges
uniform float col_life = 1.0;          // < 1: the colour ages slower than the billow (the jet's hot core)
uniform sampler2D noise_tex : filter_linear, repeat_enable;
varying vec4 pcustom;
varying float nearf;

void vertex() {
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	float sz = length(MODEL_MATRIX[2].xyz);
	vec3 cx = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 cy = normalize(INV_VIEW_MATRIX[1].xyz);
	vec3 cz = normalize(INV_VIEW_MATRIX[2].xyz);
	float a = INSTANCE_CUSTOM.x;
	float stretch = sx / max(sy, 0.0001);
	vec3 ax = cx;
	vec3 ay = cy;
	float len_x = sy;
	if (stretch > 1.01) {
		// along its flight, as projected on the screen
		vec3 v = MODEL_MATRIX[0].xyz / sx;
		vec2 sv = vec2(dot(v, cx), dot(v, cy));
		float pl = length(sv);
		if (pl > 0.05) {
			sv /= pl;
			ax = cx * sv.x + cy * sv.y;
			ay = cross(cz, ax);
			len_x = sy * (1.0 + (stretch - 1.0) * pl);
			a = 0.0;
		}
	}
	vec3 rx = ax * cos(a) - ay * sin(a);
	vec3 ry = ax * sin(a) + ay * cos(a);
	mat4 mat_world = mat4(vec4(rx * len_x, 0.0), vec4(ry * sy, 0.0), vec4(cz * sz, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat_world;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	pcustom = INSTANCE_CUSTOM;
	// how much of the view it fills (the quad's corners are all as far from its centre)
	float depth = -(VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).z;
	float extent = 2.0 * max(abs(VERTEX.x) * len_x, abs(VERTEX.y) * sy);
	nearf = smoothstep(0.8, 2.2, depth / max(extent, 0.001)) * smoothstep(0.2, 0.45, depth);
}

void fragment() {
	float life = clamp(pcustom.y, 0.0, 1.0);
	float clife = life * col_life;
	float seed = fract(pcustom.w * 13.37 + pcustom.x * 0.17);
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec2 q = UV * 0.55 + vec2(seed * 3.1, seed * 1.7 - TIME * 0.9 - life * 0.6);
	float n = texture(noise_tex, q).r * 0.65 + texture(noise_tex, q * 2.3 + vec2(TIME * 0.4, -TIME * 1.3)).r * 0.35;
	float shape = (1.0 - smoothstep(0.15, 1.0, r + (n - 0.5) * tear * (0.6 + life))) * (1.0 - smoothstep(0.75, 1.0, r));
	float hot = smoothstep(0.35, 0.95, shape * (0.6 + n * 0.8));
	vec3 col;
	if (clife < 0.1) {
		col = mix(core, mid, clife / 0.1);
	} else if (clife < 0.45) {
		col = mid;
	} else if (clife < 0.75) {
		col = mix(mid, outer, (clife - 0.45) / 0.3);
	} else {
		col = mix(outer, outer * 0.15, (clife - 0.75) / 0.25);
	}
	col = mix(col, core, hot * (1.0 - clife) * 0.3);
	float lum = dot(col, vec3(0.3, 0.55, 0.15));
	col = max(mix(vec3(lum), col, sat), vec3(0.0));
	float fade = (1.0 - smoothstep(0.7, 1.0, life)) * smoothstep(0.0, 0.025, life) * nearf;
	float young = mix(1.3, 1.0, smoothstep(0.0, 0.35, life));
	ALBEDO = col * shape * fade * young * bright * gain * COLOR.rgb * COLOR.a;
}
