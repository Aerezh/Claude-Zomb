// Skinned zombie bodies (assets/zombies), PS2-style: a painted albedo (filtered,
// not pixel-crisp) and a normal map for the pores, wrinkles, veins and sores,
// lit properly, with a wet sheen that comes up where the skin is raw and bloody
// (dark, red parts of the paint), the way survival-horror zombies glistened.
// (The old PS1 vertex snapping is still here, off.) `flash` is the hit flash.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_normal = true;
uniform vec4 tint : source_color = vec4(1.0);
uniform float roughness = 0.62;
uniform float specular = 0.35;
uniform float normal_depth = 1.7;
// push the painted detail apart a little (the finer PS2 dither needs less)
uniform float contrast = 1.12;
// how wet the raw, bloody parts look (0 = matte all over)
uniform float wet = 1.0;
uniform vec4 emission : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float snap_res = 0.0;
// first-person (the player's own hands): drawn in front of the world, like the gun
uniform bool viewmodel = false;
instance uniform vec4 flash = vec4(0.0);
// veins that glow (the Shade): a mask on the body's UVs, a colour, and how
// bright they burn right now (per zombie, so its heartbeat drives it)
uniform sampler2D vein_tex : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform bool has_veins = false;
uniform vec4 vein_col : source_color = vec4(0.6, 0.15, 1.0, 1.0);
instance uniform float vein_glow = 0.0;
// drain the colour out of the skin (0 = as painted, 1 = grey)
uniform float desaturate = 0.0;
// a painted balaclava (the CUSTOMISE menu): a recoloured base wool and a design laid
// over the knit across the face (its own texture, covering design_rect in the knit's UVs)
uniform bool has_base = false;
uniform vec4 base_col : source_color = vec4(1.0);
uniform bool has_design = false;
uniform sampler2D design_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 design_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float design_gloss = 0.0;
uniform float design_metal = 0.0;
// blood on the zombies' clothes: the fabric's alpha is an ORDER (tools/zbuild/patterns.py),
// the amount of blood at which each texel is stained; each zombie has its own amount, so
// one has a few drips down the chest and the next is soaked through. Where it's just
// soaked in it's dark red and still wet; where it's been there longest it's dried brown.
uniform bool has_blood = false;
// the teeth, the mouth behind them and the tongue (tools/zbuild/mh_build.py: make_teeth, fit_mouth):
// UV.x runs from a tooth's tip (0) to its gum (1), UV.y is the tooth's own random value
// (0..1), or 2 for the inside of the mouth, 3 for the tongue. Coloured here, not textured.
uniform bool is_teeth = false;
// faces ruined in different ways on one shared mesh (tools/zbuild/face_masks.py): two masks over
// the body's atlas say where each kind of damage goes, and this zombie's amounts (instance
// uniforms) say which it has: face_a = nose, lips, jaw (torn off), scalp; face_b = left eye,
// right eye, left cheek, right ear. The surface caves in there (vertex) and is coloured (fragment).
uniform bool has_face = false;
uniform sampler2D face_a_tex : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D face_b_tex : hint_default_black, filter_linear, repeat_disable;
instance uniform vec4 face_a = vec4(0.0);
instance uniform vec4 face_b = vec4(0.0);
// the head's own sideways axis in this mesh's space (the skinned body is posed before vertex()
// runs, so the ear has to fold in along the head as it turns now, not the model's X); a rigid
// head piece is already in the head's space, so the default
instance uniform vec3 head_x = vec3(1.0, 0.0, 0.0);
// the eyes: UV.x 0.25 the left, 0.75 the right (a gouged one isn't drawn)
uniform bool is_eye = false;
uniform vec4 blood_col : source_color = vec4(0.22, 0.025, 0.02, 1.0);
instance uniform float blood_amt = 0.0;

void vertex() {
	if (has_face && (dot(face_a, vec4(1.0)) + dot(face_b, vec4(1.0)) > 0.0)) {
		// (the one texel under the vertex, unfiltered: face_masks.py writes each vertex's own value
		// there, so its copies either side of a UV seam move alike and the seam stays shut)
		ivec2 ts = textureSize(face_a_tex, 0);
		ivec2 tx = clamp(ivec2(UV * vec2(ts)), ivec2(0), ts - 1);
		vec4 ma = texelFetch(face_a_tex, tx, 0) * face_a;
		vec4 mb = texelFetch(face_b_tex, tx, 0) * face_b;
		// caved in: the nose to its cavity, the lips off the gums, the bone under the scalp,
		// the eye sockets hollow, the cheek torn open; the ear in to a stump on the side of the head
		VERTEX -= NORMAL * (ma.r * 0.02 + ma.g * 0.004 + ma.a * 0.003 + mb.r * 0.007 + mb.g * 0.007 + mb.b * 0.005);
		VERTEX -= head_x * (mb.a * 0.022);
	}
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	if (snap_res > 0.0 && clip.w > 0.0 && !IN_SHADOW_PASS) {
		vec2 grid = vec2(snap_res, snap_res * 0.5625);
		clip.xy = round(clip.xy / clip.w * grid) / grid * clip.w;
	}
	if (viewmodel) {
		clip.z = clip.w * 0.96 + clip.z * 0.04;
	}
	POSITION = clip;
}

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	float border = t.a;
	float tooth_wet = 0.0;
	if (is_eye && ((UV.x < 0.5 && face_b.r > 0.5) || (UV.x >= 0.5 && face_b.g > 0.5))) {
		discard;
	}
	if (is_teeth) {
		// (colours picked in sRGB, as on a palette, and turned linear for the lighting)
		if (UV.y > 2.5) {
			// the tongue: dark, livid
			t.rgb = vec3(0.3, 0.08, 0.09);
			tooth_wet = 0.8;
		} else if (UV.y > 1.5) {
			t.rgb = vec3(0.1, 0.025, 0.025);                 // the dark inside of the mouth
			tooth_wet = 0.5;
		} else if (UV.y < -0.5) {
			t.rgb = mix(vec3(0.86, 0.83, 0.74), vec3(0.7, 0.6, 0.52), smoothstep(0.6, 1.0, UV.x));   // clean teeth (the survivor's)
		} else {
			float r = UV.y;
			float g = clamp(UV.x, 0.0, 1.0);
			// enamel gone yellow and brown, each tooth its own shade; a few rotten through
			vec3 en = mix(vec3(0.72, 0.64, 0.45), vec3(0.52, 0.41, 0.25), fract(r * 7.31));
			en = mix(en, vec3(0.2, 0.13, 0.08), step(0.82, fract(r * 3.17)) * 0.85);
			// darker toward the gum (brown staining at the neck of the tooth), then the receding gum
			en = mix(en, en * vec3(0.62, 0.55, 0.48), smoothstep(0.4, 0.8, g));
			en = mix(en, vec3(0.32, 0.09, 0.07), smoothstep(0.8, 0.96, g));
			// blood: soaked down from the gums and caught on the tips, more the bloodier it is
			float lvl = 0.3 + blood_amt * 0.55 + (fract(r * 13.7) - 0.5) * 0.35;
			float b = smoothstep(1.0 - lvl, 1.05 - lvl, g) + smoothstep(0.22, 0.0, g) * step(0.45, fract(r * 5.9)) * (0.5 + blood_amt);
			b = clamp(b, 0.0, 1.0);
			vec3 bc = mix(vec3(0.42, 0.04, 0.03), vec3(0.26, 0.07, 0.05), fract(r * 2.3));
			t.rgb = mix(en, bc, b * 0.9);
			tooth_wet = b * 0.7;
		}
		t.rgb = pow(t.rgb, vec3(2.2));
	}
	t.rgb = mix(t.rgb, vec3(dot(t.rgb, vec3(0.3, 0.59, 0.11))), desaturate);
	t.rgb = max(mix(vec3(0.32), t.rgb, contrast), vec3(0.0));
	t *= tint;
	float face_wet = 0.0;
	if (has_face && (dot(face_a, vec4(1.0)) + dot(face_b, vec4(1.0)) > 0.0)) {
		vec4 ma = texture(face_a_tex, UV) * face_a;
		vec4 mb = texture(face_b_tex, UV) * face_b;
		// (sRGB picks, made linear)
		vec3 raw = vec3(0.13, 0.008, 0.006);         // raw, wet meat
		vec3 dark = vec3(0.004, 0.001, 0.001);       // a hole
		vec3 crust = vec3(0.045, 0.006, 0.004);      // dried blood
		float n = fract(sin(dot(floor(UV * 900.0), vec2(12.9898, 78.233))) * 43758.5453);
		// no nose: the nasal cavity, black in the middle, a raw rim
		float w = smoothstep(0.02, 0.12, ma.r);
		float hole = smoothstep(0.12, 0.45, ma.r);
		t.rgb = mix(t.rgb, mix(raw, dark, hole), w);
		face_wet = max(face_wet, w * (1.0 - hole));
		// lips torn away: raw gums round the teeth
		w = smoothstep(0.08, 0.4, ma.g);
		t.rgb = mix(t.rgb, mix(crust, raw, smoothstep(0.4, 0.8, ma.g)), w);
		face_wet = max(face_wet, w);
		// the jaw torn off: what's left stretched over the hole is raw, stringy meat
		// (smeared with blood further out, raw only where it was really pulled)
		w = smoothstep(0.06, 0.25, ma.b);
		float meat = smoothstep(0.3, 0.65, ma.b);
		t.rgb = mix(t.rgb, mix(crust, raw * (0.7 + 0.6 * n), meat), w);
		face_wet = max(face_wet, w * (0.3 + 0.6 * meat));
		// scalped: a bloody rim, then the skull, yellowed and cracked
		float rim = smoothstep(0.04, 0.3, ma.a);
		float bone = smoothstep(0.45, 0.8, ma.a);
		t.rgb = mix(t.rgb, crust, rim * (1.0 - bone));
		vec3 skull = vec3(0.33, 0.27, 0.16) * (0.85 + 0.25 * n);
		t.rgb = mix(t.rgb, skull, bone);
		face_wet = max(face_wet, rim * (1.0 - bone));
		// gouged eyes: empty, black sockets with a raw rim
		float sock = max(mb.r, mb.g);
		w = smoothstep(0.08, 0.5, sock);
		hole = smoothstep(0.45, 0.8, sock);
		t.rgb = mix(t.rgb, mix(raw, dark, hole), w);
		face_wet = max(face_wet, w * (1.0 - hole));
		// the cheek torn open from the mouth corner: a dark gash, raw at its lips
		w = smoothstep(0.05, 0.35, mb.b);
		hole = smoothstep(0.45, 0.9, mb.b);
		t.rgb = mix(t.rgb, mix(raw, dark, hole), w);
		face_wet = max(face_wet, w * (1.0 - hole));
		// the ear torn off: a raw stump
		w = smoothstep(0.1, 0.3, mb.a);
		t.rgb = mix(t.rgb, mix(raw, crust, n * 0.6), w);
		face_wet = max(face_wet, w);
	}
	float dmask = 0.0;
	if (has_base || has_design) {
		// the knit's own light and dark (its stitches), kept under any colour or paint
		float knit = clamp(dot(t.rgb, vec3(0.333)) / 0.021, 0.45, 1.6);     // (the knit averages 0.021 in linear light)
		if (has_base) {
			// a lighter wool shows its stitches more: deepen them so white still reads as knit
			float k2 = clamp(pow(knit, 1.0 + 0.8 * dot(base_col.rgb, vec3(0.333))), 0.35, 1.7);
			t.rgb = base_col.rgb * k2;
		}
		if (has_design) {
			vec2 duv = (UV - design_rect.xy) / design_rect.zw;
			if (duv.x >= 0.0 && duv.y >= 0.0 && duv.x <= 1.0 && duv.y <= 1.0) {
				vec4 d = texture(design_tex, duv);
				t.rgb = mix(t.rgb, d.rgb * mix(knit, 1.0, 0.5 * design_gloss), d.a);
				dmask = d.a;
			}
		}
	}
	float fresh = 0.0;
	if (has_blood) {
		float b = smoothstep(border - 0.05, border + 0.01, blood_amt) * step(border, 0.985);
		float age = smoothstep(0.04, 0.45, blood_amt - border);
		vec3 bc = mix(blood_col.rgb, vec3(0.12, 0.065, 0.045), age);
		t.rgb = mix(t.rgb, bc * (0.75 + 0.5 * dot(t.rgb, vec3(0.333))), b * 0.92);
		fresh = b * (1.0 - age);
	}
	float vein = 0.0;
	if (has_veins) {
		vein = texture(vein_tex, UV).r;
		t.rgb = mix(t.rgb, vein_col.rgb * 0.12, vein * 0.7);     // dark violet veins under the skin
	}
	ALBEDO = mix(t.rgb, flash.rgb, clamp(flash.a, 0.0, 1.0));
	if (has_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = normal_depth;
	}
	// raw flesh and blood: red, dark paint is wet (glossy), dry grey skin isn't
	float raw = clamp((t.r - max(t.g, t.b)) * 3.5, 0.0, 1.0) * (1.0 - smoothstep(0.25, 0.6, dot(t.rgb, vec3(0.33))));
	ROUGHNESS = mix(mix(roughness, 0.22, raw * wet), 0.2, dmask * design_gloss);
	SPECULAR = mix(mix(specular, 0.75, raw * wet), 0.8, dmask * design_gloss);
	METALLIC = dmask * design_metal * 0.85;
	if (is_teeth) {
		// (from the material's own values, so a darkened copy with no specular stays without)
		ROUGHNESS = mix(roughness, roughness * 0.58, tooth_wet);
		SPECULAR = specular * mix(1.0, 1.55, tooth_wet);
	}
	ROUGHNESS = mix(ROUGHNESS, 0.25, face_wet);
	SPECULAR = mix(SPECULAR, 0.65, face_wet);
	if (has_face) {
		// (and the holes take no light: matte black)
		vec4 mh = texture(face_b_tex, UV) * face_b;
		float holes = max(smoothstep(0.45, 0.8, max(mh.r, mh.g)), smoothstep(0.12, 0.45, texture(face_a_tex, UV).r * face_a.r));
		ROUGHNESS = mix(ROUGHNESS, 1.0, holes);
		SPECULAR = mix(SPECULAR, 0.0, holes);
	}
	ROUGHNESS = mix(ROUGHNESS, 0.32, fresh * 0.7);
	SPECULAR = mix(SPECULAR, 0.6, fresh * 0.5);
	EMISSION = emission.rgb + flash.rgb * max(flash.a - 0.5, 0.0) + vein_col.rgb * vein * vein * vein_glow;
}
