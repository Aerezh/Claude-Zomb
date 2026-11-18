// PS1-style surface for gun metal: the same vertex snapping and affine warp as
// ps1.gdshader, plus a soft specular highlight (so steel catches the muzzle
// flash and the fill light) and a faint sphere-mapped sheen, the old console
// trick for chrome, so the shapes still read in the dark.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float bump = 0.0;      // relief (m) the texture's alpha stands for (Blender-made textures)
// 0 = mesh UV, 1 = world-space box mapping, 2 = object-space box mapping
uniform int uv_mode = 1;
uniform float uv_scale = 1.0;
uniform float snap_res = 0.0;       // PS2: no vertex snapping (0 = off)
uniform float affine = 0.0;         // PS2: perspective-correct textures (kept for the old look)
uniform vec4 emission : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 1.0;
instance uniform vec4 flash = vec4(0.0);
// First-person viewmodel: squeeze its depth into the slice right in front of
// the near plane (reverse-Z: 1.0 = near) so the gun never clips into walls.
uniform bool viewmodel = false;
uniform float shine = 0.5;        // specular strength
uniform float rough = 0.38;
uniform float sheen = 0.14;       // sphere-map sheen strength
// models built in Blender (tools/blender): a baked normal map, on the mesh's own UVs
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool use_normal = false;

// Barrel heat (first-person guns only; purely cosmetic): the muzzle's world
// position and the heat (w), and the barrel's direction (xyz) and glow length (w).
uniform vec4 heat_pt = vec4(0.0);
uniform vec4 heat_axis = vec4(0.0, 0.0, -1.0, 0.1);
varying vec3 wpos;
varying vec3 aff;
varying vec2 puv;

vec2 box_uv(vec3 p, vec3 n) {
	vec3 a = abs(n);
	if (a.y >= a.x && a.y >= a.z) return p.xz;
	if (a.x >= a.z) return vec2(p.z, -p.y);
	return vec2(p.x, -p.y);
}

void vertex() {
	vec2 uv = UV;
	if (uv_mode == 1) {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
		uv = box_uv(wp, wn);
	} else if (uv_mode == 2) {
		uv = box_uv(VERTEX, NORMAL) * 4.0;
	}
	uv *= uv_scale;
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	// (not when drawing shadows: snapped shadow casters don't line up with the
	// surface they shade, and big surfaces flicker as they shadow themselves)
	if (snap_res > 0.0 && clip.w > 0.0 && !IN_SHADOW_PASS) {
		vec2 grid = vec2(snap_res, snap_res * 0.5625);
		clip.xy = round(clip.xy / clip.w * grid) / grid * clip.w;
	}
	if (viewmodel) {
		clip.z = clip.w * 0.96 + clip.z * 0.04;
	}
	POSITION = clip;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	puv = uv;
	aff = vec3(uv * clip.w, clip.w);
}

void fragment() {
	// the PS1 affine wobble: full strength on the gun in your hands, but on the
	// world only a touch, and none up close, where big floors and walls would
	// otherwise swim and warp as you move
	float aff_k = viewmodel ? affine : affine * 0.25 * smoothstep(2.0, 12.0, aff.z);
	vec2 uv = mix(puv, aff.xy / max(aff.z, 0.0001), aff_k);
	vec4 t = texture(albedo_tex, uv) * tint;
	if (bump > 0.0) {
		// relief from the texture's height (alpha), from screen-space derivatives
		// (Mikkelsen's bump mapping): works with any mapping, the world box-mapping too
		float hb = t.a * bump;
		vec3 dpdx = dFdx(VERTEX);
		vec3 dpdy = dFdy(VERTEX);
		vec3 r1 = cross(dpdy, NORMAL);
		vec3 r2 = cross(NORMAL, dpdx);
		float det = dot(dpdx, r1);
		vec3 grad = sign(det) * (dFdx(hb) * r1 + dFdy(hb) * r2);
		NORMAL = normalize(abs(det) * NORMAL - grad);
	}
	ALBEDO = mix(t.rgb, flash.rgb, clamp(flash.a, 0.0, 1.0));
	if (use_normal) {
		NORMAL_MAP = texture(normal_tex, uv).rgb;
	}
	SPECULAR = shine;
	ROUGHNESS = rough;
	METALLIC = 0.25;
	// sphere map: a soft band of light from the upper left, quantised to a few steps
	float band = clamp(dot(NORMAL, normalize(vec3(-0.45, 0.75, 0.5))), 0.0, 1.0);
	band = floor(pow(band, 6.0) * 4.0) / 4.0;
	EMISSION = emission.rgb * emission_energy + flash.rgb * max(flash.a - 0.5, 0.0) + t.rgb * band * sheen;
	if (heat_pt.w > 0.002) {
		// hottest at the muzzle, cooling toward the back of the barrel, only near its line
		vec3 d = heat_pt.xyz - wpos;
		float along = dot(d, heat_axis.xyz);
		float off = length(d - heat_axis.xyz * along);
		float g = heat_pt.w * exp(-max(along, 0.0) / heat_axis.w) * smoothstep(0.05, 0.018, off) * step(-0.03, along);
		g = floor(g * 6.0 + 0.35) / 6.0;          // in a few hard steps, like the rest of the look
		vec3 hot = mix(vec3(0.45, 0.03, 0.0), vec3(1.6, 0.45, 0.08), clamp(g * 1.5, 0.0, 1.0));
		hot = mix(hot, vec3(2.0, 1.25, 0.55), clamp(g * 2.2 - 1.3, 0.0, 1.0));
		ALBEDO *= 1.0 - g * 0.5;
		EMISSION += hot * g * 1.7;
	}
}
