// The pig carcasses (scripts/maps/pig_carcass.gd), shared by pig.gdshader (lying,
// hanging) and pig_pile.gdshader (the corpse pit's MultiMeshes, #define PILE).
// One material for every carcass: each one's STATE lives in a row of a float data
// texture (reg_tex, PigCarcass's registry), found by `pig_row` (an instance uniform),
// or by INSTANCE_CUSTOM.a in the pile, or by UV2.x on a baked legacy mesh. Row texels:
//   t0 rot, blood, blood_age, frost     t1 bloat, collapse, scald, hidden-part mask
//   t2 tint.rgb, number of spots       t3 coat, build, -, flags (1 lying, 2 hanging)
//   t4.. wound spots: (x, y, z in the pose mesh's space, kind + radius)
// The mesh (tools/pigs/build_pigs.py) carries per vertex: COLOR = painted feature colour
// x AO (sRGB) and a = hide; UV = (wet, opening); CUSTOM0 = (part, cap_of, blood order,
// soft weight); CUSTOM1 = (feature u, v, feature id). Hidden parts (missing legs / head,
// the other ears, a docked tail, teats, entrails) collapse to the origin, so their
// triangles vanish; a stump cap shows only while its part is hidden.
// Colours are worked in sRGB and converted at the end. PS2 look: painted, filtered,
// wet gloss on blood and raw meat only. No discard (early-z stays).
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D reg_tex : filter_nearest, repeat_disable;
uniform sampler2D detail_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D ramp_tex : filter_linear, repeat_disable;
// LOD0: the full spot loop, painted features, maggots and the detail texture's bump
uniform bool detail = true;
uniform float contrast = 1.12;
uniform float detail_scale = 5.0;
// the wound spots drawn (LOD2 / the far pile: the first 2)
uniform int max_spots = 12;
#ifndef PILE
instance uniform int pig_row = -1;
#define MAX_SPOTS 12
#else
#define MAX_SPOTS 6
#endif

varying flat int v_row;
varying vec3 v_obj;
varying vec3 v_nobj;
varying flat vec3 v_down;
varying vec4 v_cus;
varying vec4 v_feat;
varying vec2 v_wo;
varying flat vec4 v_t0;
varying flat vec4 v_t1;
varying flat vec4 v_t2;
varying flat vec4 v_t3;

float hash3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

void vertex() {
#ifdef PILE
	int row = int(INSTANCE_CUSTOM.b + 0.5) * 64 + int(INSTANCE_CUSTOM.a + 0.5);
#else
	int row = pig_row >= 0 ? pig_row : int(UV2.x + 0.5);
#endif
	v_row = row;
	vec4 t0 = texelFetch(reg_tex, ivec2(0, row), 0);
	vec4 t1 = texelFetch(reg_tex, ivec2(1, row), 0);
	vec4 t2 = texelFetch(reg_tex, ivec2(2, row), 0);
	vec4 t3 = texelFetch(reg_tex, ivec2(3, row), 0);
	v_t0 = t0; v_t1 = t1; v_t2 = t2; v_t3 = t3;
	int part = int(CUSTOM0.r * 255.0 / 16.0 + 0.5);
	int capof = int(CUSTOM0.g * 255.0 / 16.0 + 0.5);
	int mask = int(t1.w + 0.5);
	bool hid = ((mask >> part) & 1) == 1 || (capof > 0 && ((mask >> capof) & 1) == 0);
	v_obj = VERTEX;
	v_nobj = NORMAL;
	if (hid) {
		VERTEX = vec3(0.0);
	} else {
		float soft = CUSTOM0.a;
		// gas bloat (more on the belly), a fat or lean build, the hide sinking onto the bones
		float bl = t1.x * 0.045 * (1.0 + 0.4 * soft);
		VERTEX += NORMAL * soft * (bl + t3.y * 0.018 - t1.y * 0.06);
		if ((int(t3.w + 0.5) & 1) == 1) {
			VERTEX.y *= mix(1.0, 0.78, t1.y);
		}
	}
	v_cus = CUSTOM0;
	v_feat = CUSTOM1;
	v_wo = UV;
	v_down = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(0.0, -1.0, 0.0));
}

// a wound spot's look; adds into col / wet / meat. d = fragment - spot (object space),
// n = the surface normal there, r = radius, fresh = how fresh the blood is
void spot(int kind0, vec3 d, float r, vec3 n, float blood0, float fresh0, vec3 obj, inout vec3 col, inout float wet, inout float gloss_raw, float frost, float rot) {
	// kind 17: a bullet hole from a runtime hit (PigCarcass.on_shot): a bullet whose own blood is
	// fresh and modest whatever the carcass's age, so a shot leaves a hole and a local run of blood
	int kind = kind0;
	float blood = blood0;
	float fresh = fresh0;
	if (kind == 17) {
		kind = 4;
		fresh = 1.0;
		blood = 0.3;
	}
	float dist = length(d);
	// how far off the surface the spot lies along this fragment's normal: the flat (2D) kinds
	// fade out with it, so a slit or a bruise stays a local mark instead of projecting through
	// the body as a band round it
	float dn = max(abs(dot(d, n)) - r * 0.5, 0.0) / max(r * 0.6, 1e-4);
	vec3 t = cross(n, v_down);
	t = length(t) < 0.2 ? normalize(cross(n, vec3(0.0, 0.0, 1.0))) : normalize(t);
	vec3 b = cross(n, t);
	float dx = dot(d, t);
	float dy = dot(d, b);
	vec3 bfresh = mix(vec3(0.16, 0.07, 0.045), vec3(0.42, 0.035, 0.03), fresh);
	vec3 raw = vec3(0.50, 0.11, 0.09);
	vec3 hole = vec3(0.05, 0.01, 0.01);
	float bleeds = 0.0;
	if (kind == 1 || kind == 3 || kind == 5) {
		// slits: the throat stick across, a stab along the body; a gash is a ragged tear
		float L = kind == 1 ? r * 1.9 : (kind == 3 ? r * 1.5 : r);
		float W = kind == 1 ? r * 0.45 : (kind == 3 ? r * 0.35 : r * 0.8);
		float e = kind == 5 ? length(vec2(dx, dy)) / r + (vnoise(obj * 90.0) - 0.5) * 0.35 : length(vec2(dx / L, dy / W));
		e += dn;
		float lips = smoothstep(1.9, 1.2, e);
		float core = smoothstep(1.0, 0.55, e);
		col = mix(col, raw * (0.8 + 0.4 * vnoise(obj * 140.0)), lips);
		if (kind == 5) {
			col = mix(col, vec3(0.92, 0.86, 0.72), smoothstep(1.35, 1.15, e) * (1.0 - core) * 0.7);
		}
		col = mix(col, hole, core);
		wet = max(wet, lips);
		bleeds = kind == 1 ? 2.2 : 1.0;
	} else if (kind == 2 || kind == 4) {
		// a round hole: the captive bolt (crushed rim, a bruise ring) or a bullet
		float e = dist / r;
		if (kind == 2) {
			col = mix(col, vec3(0.38, 0.17, 0.28), smoothstep(3.2, 1.5, e) * 0.75);
		} else {
			col = mix(col, vec3(0.28, 0.08, 0.07), smoothstep(2.2, 1.2, e) * 0.8);
		}
		col = mix(col, raw * 0.8, smoothstep(1.6, 1.1, e));
		col = mix(col, hole, smoothstep(1.05, 0.75, e));
		wet = max(wet, smoothstep(1.8, 1.0, e));
		bleeds = 1.0;
	} else if (kind == 11) {
		// flayed: the hide gone, glossy striped muscle with a white fat border
		float e = dist / r + (vnoise(obj * 22.0) - 0.5) * 0.45;
		float m = smoothstep(1.0, 0.92, e);
		float fat = smoothstep(1.06, 0.98, e) * (1.0 - smoothstep(0.98, 0.88, e));
		float fib = texture(detail_tex, vec2(dot(obj, t), dot(obj, b)) * 7.0).g;
		col = mix(col, raw * (0.55 + 0.7 * fib), m);
		col = mix(col, vec3(0.93, 0.87, 0.74), fat * 0.85);
		wet = max(wet, m);
		bleeds = 0.4;
	} else if (kind == 12) {
		// a scald: pale waxy patch, peeling grey rims, blisters
		float e = dist / r + (vnoise(obj * 16.0) - 0.5) * 0.5;
		float m = smoothstep(1.0, 0.8, e);
		col = mix(col, vec3(0.97, 0.90, 0.80), m * 0.85);
		col = mix(col, vec3(0.6, 0.56, 0.52), smoothstep(1.08, 1.0, e) * (1.0 - m) * 0.8);
		float bl = step(0.86, hash3(floor(obj * 55.0))) * m;
		col = mix(col, vec3(1.0, 0.97, 0.9), bl);
		gloss_raw = max(gloss_raw, m * 0.5);
	} else if (kind == 13) {
		// a bruise: soft purple, yellowing at the edge
		float e = length(vec2(dx, dy * 1.4)) / r + dn * 0.5;
		col = mix(col, vec3(0.62, 0.58, 0.32), smoothstep(1.2, 0.8, e) * 0.35);
		col = mix(col, vec3(0.36, 0.16, 0.3), smoothstep(0.9, 0.2, e) * 0.75);
	} else if (kind == 14) {
		// bites: crescent notches of torn meat round the spot
		float m = 0.0;
		for (int i = 0; i < 5; i++) {
			float a = float(i) * 1.257 + float(int(r * 1000.0) % 7);
			vec3 c = (t * cos(a) + b * sin(a)) * r * 0.75;
			m = max(m, smoothstep(r * 0.42, r * 0.3, length(d - c) + (vnoise(obj * 120.0) - 0.5) * r * 0.25));
		}
		m = max(m, smoothstep(r * 0.55, r * 0.35, dist));
		col = mix(col, mix(vec3(0.12, 0.04, 0.04), raw * 0.75, smoothstep(0.3, 1.0, m)), smoothstep(0.0, 0.3, m));
		wet = max(wet, m * 0.8);
		bleeds = 0.6;
	} else if (kind == 15) {
		// a maggot mass (drawn below with the others)
	} else if (kind == 16) {
		// burnt: charred crust, an orange-brown rim
		float e = dist / r + (vnoise(obj * 40.0) - 0.5) * 0.5;
		col = mix(col, vec3(0.55, 0.3, 0.14), smoothstep(1.4, 1.0, e) * 0.8);
		col = mix(col, vec3(0.06, 0.05, 0.04), smoothstep(1.0, 0.6, e));
		wet = min(wet, 1.0 - smoothstep(1.0, 0.6, e));
	}
	if (bleeds > 0.0) {
		// a wet halo round it and a drip running down (gravity in object space)
		float halo = smoothstep(r * (1.0 + (0.6 + 2.5 * blood) * bleeds), r * 0.9, dist + max(abs(dot(d, n)) - r, 0.0) * 2.0);
		float along = clamp(dot(d, v_down), 0.0, r * (4.0 + 10.0 * blood) * bleeds);
		vec3 off = d - v_down * along;
		float wob = (vnoise(obj * 60.0) - 0.5) * r * 0.5;
		float drip = smoothstep(r * (0.27 + 0.3 * bleeds), r * 0.25, length(off) + wob) * step(0.0, dot(d, v_down));
		drip *= 1.0 - smoothstep(0.6, 1.0, along / max(r * (4.0 + 10.0 * blood) * bleeds, 1e-4));
		float bm = max(halo * 0.85, drip) * (1.0 - smoothstep(1.2, 0.9, dist / r) * 0.0);
		vec3 bc = mix(bfresh, vec3(0.22, 0.18, 0.2), frost * 0.6);
		col = mix(col, bc * (0.85 + 0.3 * vnoise(obj * 70.0)), bm * step(1.2, dist / r + 0.2));
		wet = max(wet, bm * fresh * (1.0 - frost));
	}
}

float maggots(vec3 obj, float amount) {
	// rice grains on a jittered grid, crawling slowly (TIME)
	vec3 q = obj * 46.0;
	vec3 c = floor(q);
	float m = 0.0;
	for (int i = 0; i < 2; i++) {
		vec3 cc = c + vec3(float(i) * 0.5);
		float h = hash3(cc);
		vec3 o = vec3(hash3(cc + 1.7), hash3(cc + 3.1), hash3(cc + 5.3)) * 0.6 + 0.2;
		o += vec3(sin(TIME * 0.6 + h * 30.0), cos(TIME * 0.5 + h * 20.0), 0.0) * 0.08;
		vec3 dd = q - cc - o;
		dd.x *= 0.55;
		m = max(m, smoothstep(0.36, 0.2, length(dd)) * step(1.0 - amount, h));
	}
	return m;
}

void fragment() {
	vec4 t0 = v_t0;
	vec4 t1 = v_t1;
	vec4 t2 = v_t2;
	vec4 t3 = v_t3;
	float rot = t0.x;
	float blood = t0.y;
	float age = t0.z;
	float frost = t0.w;
	float scald = t1.z;
	int coat = int(t3.x + 0.5);
	bool lying = (int(t3.w + 0.5) & 1) == 1;
	vec3 obj = v_obj;
	vec3 n = normalize(v_nobj);
	float soft = v_cus.a;
	float order = v_cus.b;
	float hide = COLOR.a;
	float rowh = float(v_row) * 7.13;

	// the painted detail, triplanar in the carcass's own space
	vec3 bw = pow(abs(n), vec3(4.0));
	bw /= (bw.x + bw.y + bw.z);
	vec4 dt;
	if (detail) {
		dt = texture(detail_tex, obj.zy * detail_scale) * bw.x + texture(detail_tex, obj.xz * detail_scale) * bw.y + texture(detail_tex, obj.xy * detail_scale) * bw.z;
	} else {
		dt = texture(detail_tex, (obj.xz + obj.y * 0.7) * detail_scale);
	}
	float blot = dt.a;

	vec3 feat = COLOR.rgb / vec3(1.0, 0.92, 0.88);
	vec3 col;
	float wet = 0.0;
	float gloss_raw = 0.0;
	float spec = 0.3;
	float rough = 0.55;
	if (hide > 0.5) {
		// the hide: rot colour from the ramp, mottled, with the coat
		float rl = clamp(rot + (blot - 0.5) * 0.3 * (0.3 + rot) + (vnoise(obj * 3.0 + rowh) - 0.5) * 0.12 * rot, 0.0, 1.0);
#ifdef PILE
		rl = clamp(max(rl + 0.12, 0.56), 0.0, 1.0);    // (the heap's dead are further gone: no pale hide down there)
#endif
		vec3 hc = texture(ramp_tex, vec2(rl, 0.5)).rgb;
		float fade = 1.0 - smoothstep(0.3, 0.8, rot);
		if (coat == 1) {
			float sp = smoothstep(0.56, 0.6, vnoise(obj * 3.2 + rowh) * 0.75 + blot * 0.25);
			hc = mix(hc, vec3(0.28, 0.25, 0.25), sp * fade * 0.85);
		} else if (coat == 2) {
			hc *= mix(vec3(1.0), vec3(1.06, 0.9, 0.76), fade);
		} else if (coat == 3) {
			hc = mix(hc, vec3(0.95, 0.88, 0.84), fade * 0.5);
		}
		hc *= t2.rgb;
		hc *= 0.86 + 0.28 * dt.r;
		// marbling veins while it bloats and discolours
		float vein = dt.b * smoothstep(0.28, 0.42, rot) * (1.0 - smoothstep(0.78, 0.93, rot)) * smoothstep(0.5, 0.72, vnoise(obj * 3.1 + rowh + 3.0));
		hc = mix(hc, vec3(0.36, 0.22, 0.28), vein * 0.4);
		// green: in blotches on the belly and flanks only, so the hide still reads as a pig's
		float gb = smoothstep(0.3, 0.45, rot) * (1.0 - smoothstep(0.8, 0.92, rot)) * smoothstep(0.4, 0.8, vnoise(obj * 3.6 + rowh + 5.0) * 0.7 + blot * 0.3) * mix(0.35, 1.0, soft);
#ifdef PILE
		gb = min(gb * 1.6, 1.0);
#endif
		hc = mix(hc, vec3(0.46, 0.50, 0.34) * (0.85 + 0.3 * dt.r), gb * 0.42);
		// lividity: the blood settled to the lowest side
		if (lying) {
			hc = mix(hc, vec3(0.45, 0.28, 0.40), (1.0 - smoothstep(0.02, 0.16, obj.y)) * 0.45 * (1.0 - scald * 0.6) * (1.0 - smoothstep(0.6, 0.9, rot)));
		}
		// scalded and dehaired: waxy pale (in patches when partly)
		float sc = scald >= 0.5 ? scald : scald * 2.0 * smoothstep(0.45, 0.55, vnoise(obj * 4.0 + rowh));
		hc = mix(hc, vec3(0.97, 0.9, 0.84) * (0.9 + 0.2 * dt.r), sc * 0.6 * fade);
		col = hc * feat;
		// skin slip: the hide sloughs off in raw patches once it discolours
		float slip = smoothstep(0.55, 0.75, rot) * smoothstep(0.66, 0.7, vnoise(obj * 4.5 + rowh + 11.0) + (rot - 0.55) * 0.18);
		col = mix(col, vec3(0.36, 0.12, 0.10) * (0.7 + 0.6 * dt.g), slip * (1.0 - smoothstep(0.88, 0.97, rot)) * 0.9);
		wet = max(wet, slip * 0.6);
		// skeletal: dried black leather tight over the bones, bone showing through
		float bone = smoothstep(0.86, 0.96, rot) * (1.0 - smoothstep(0.08, 0.2, soft)) * smoothstep(0.45, 0.55, vnoise(obj * 7.0 + rowh));
		col = mix(col, vec3(0.78, 0.72, 0.58) * (0.8 + 0.3 * dt.r), bone);
		spec = mix(0.3, 0.55, sc) * (1.0 - 0.5 * smoothstep(0.85, 1.0, rot));
		rough = mix(0.55, 0.35, sc) + 0.2 * smoothstep(0.8, 1.0, rot);
		// bloated: taut, a little shinier
		rough -= t1.x * 0.12;
	} else {
		// raw: meat, fat, bone, cavity, hooves, offal (as painted), darkening as it rots
		col = COLOR.rgb;
		float meatish = clamp((col.r - col.g) * 2.5, 0.0, 1.0);
		col *= mix(1.0, 0.75 + 0.5 * dt.g, meatish);
		col = mix(col, col * vec3(0.45, 0.38, 0.3), smoothstep(0.3, 1.0, rot) * 0.8);
		gloss_raw = v_wo.x * (1.0 - smoothstep(0.6, 0.95, rot) * 0.7);
	}

	// painted features (LOD0): the snout disc's nostrils and rim, the closed eyes
	int fid = int(v_feat.b * 255.0 / 16.0 + 0.5);
	float fw = smoothstep(0.92, 1.0, v_feat.a);
	if (detail && fid == 1 && fw > 0.0) {
		vec2 uv = v_feat.xy;
		vec2 a = (uv - vec2(0.31, 0.47)) / vec2(0.085, 0.14);
		vec2 c = (uv - vec2(0.69, 0.47)) / vec2(0.085, 0.14);
		float nos = smoothstep(1.0, 0.7, min(length(a), length(c))) * fw;
		float rr = length((uv - 0.5) * 2.0);
		col = mix(col, col * vec3(0.78, 0.62, 0.62), smoothstep(0.78, 0.95, rr));
		col = mix(col, vec3(0.08, 0.04, 0.04), nos);
		wet = max(wet, nos * 0.5);
	} else if (detail && fid == 2 && fw > 0.0) {
		vec2 uv = v_feat.xy - 0.5;
		// a closed (dead) eye: a dark curved slit between puffy lids
		float slit = smoothstep(0.022, 0.008, abs(uv.y - uv.x * uv.x * 1.5)) * smoothstep(0.15, 0.12, abs(uv.x)) * fw;
		float lid = smoothstep(0.16, 0.08, length(uv * vec2(0.9, 1.7)));
		col = mix(col, col * vec3(0.82, 0.66, 0.66), lid * 0.5);
		col = mix(col, vec3(0.07, 0.04, 0.04), slit * 0.9);
		col = mix(col, col * 0.5, smoothstep(0.2, 0.6, rot) * lid);
	}

	// blood: spreading from the throat and stumps by the baked order, pooled underneath
	float fresh = 1.0 - age;
	if (blood > 0.0) {
		// streaky: the edge is broken by noise stretched along gravity (runs), and even soaked
		// it covers the lower, earlier-reached two thirds, not the whole hide
		vec3 pp = obj - v_down * dot(obj, v_down);
		float streak = vnoise(pp * 28.0 + rowh) * 0.6 + vnoise(obj * 9.0) * 0.4;
		float lvl = blood * 0.62;
		float oe = order + (streak - 0.5) * 0.34;
		float b = smoothstep(oe - 0.03, oe + 0.005, lvl) * (0.7 + 0.3 * vnoise(obj * 18.0));
		vec3 bc = mix(vec3(0.36, 0.035, 0.03), vec3(0.17, 0.075, 0.05), age);
		bc = mix(bc, vec3(0.3, 0.12, 0.14), frost * 0.5);
		col = mix(col, bc * (0.85 + 0.3 * dt.r), b * 0.88);
		wet = max(wet, b * fresh * (1.0 - frost) * 0.75);
	}

	// wound spots
	int ns = min(int(t2.w + 0.5), min(max_spots, MAX_SPOTS));
	float mag = 0.0;
	for (int k = 0; k < MAX_SPOTS; k++) {
		if (k >= ns) {
			break;
		}
		vec4 s = texelFetch(reg_tex, ivec2(4 + k, v_row), 0);
		int kind = int(floor(s.w));
		float r = fract(s.w);
		vec3 d = obj - s.xyz;
		if (dot(d, d) > r * r * 400.0) {
			continue;
		}
		spot(kind, d, r, n, blood, fresh, obj, col, wet, gloss_raw, frost, rot);
		if (kind == 15) {
			mag = max(mag, smoothstep(r, r * 0.6, length(d) + (vnoise(obj * 25.0) - 0.5) * r * 0.5));
		} else if (rot >= 0.55 && kind != 17) {
			mag = max(mag, smoothstep(r * 2.6, r * 1.2, length(d)) * smoothstep(0.55, 0.7, rot));
		}
	}
	// maggots: in the openings, the eyes, the snout and the wounds once it is rotting
	if (detail && frost < 0.1) {
		float m = max(mag, v_wo.y * smoothstep(0.55, 0.75, rot) * smoothstep(0.4, 0.7, vnoise(obj * 9.0 + rowh)));
		if (m > 0.01) {
			float g = maggots(obj, clamp(m * 1.6, 0.0, 1.0));
			// a wet red-brown mass seething with cream rice-grains
			vec3 mass = mix(col * 0.6, vec3(0.34, 0.17, 0.11), 0.7);
			col = mix(col, mix(mass, vec3(0.90, 0.85, 0.68), g), smoothstep(0.0, 0.3, m));
			wet = max(wet, smoothstep(0.0, 0.3, m) * 0.4);
			gloss_raw = max(gloss_raw, g * 0.4);
		}
	}

	// frost: a blue-white bloom, rough, glittering
	if (frost > 0.0) {
		float fb = frost * (0.55 + 0.3 * blot) * (hide > 0.5 ? 1.0 : 0.35);
		col = mix(col, vec3(0.80, 0.84, 0.90), fb * 0.42);
		float sp = step(0.985, hash3(floor(obj * 220.0))) * frost;
		col += vec3(sp * 0.5);
		wet *= 1.0 - frost;
		gloss_raw *= 1.0 - frost;
		rough = mix(rough, 0.85, frost);
	}

#ifdef PILE
	// the pile: each body shades down into the heap (dark crevices between them, so outlines
	// separate from the walkway) and the hides' colours are pulled together a little
	col = mix(col, vec3(dot(col, vec3(0.3, 0.5, 0.2))) * vec3(1.05, 0.95, 0.9), 0.1);
	col *= mix(0.38, 1.0, smoothstep(0.0, 0.3, obj.y));
#endif
	col = max(mix(vec3(0.45), col, contrast), vec3(0.0));
	ALBEDO = pow(col, vec3(2.2));
	float w = max(wet * mix(1.0, 0.35, age), gloss_raw);
	ROUGHNESS = mix(rough, 0.26, w);
	SPECULAR = mix(spec, 0.62, w);
}
