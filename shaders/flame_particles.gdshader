shader_type particles;
render_mode disable_velocity;
// THE BRAZIER's jet (scripts/flame_fx.gd): every particle leaves the nozzle at
// 16-19 m/s along the aim plus the shooter's velocity, in world space (sweep the gun
// and the stream bends like a hose), slows with drag, lifts a little, boils with
// turbulence and grows as it goes. Where the jet is clipped by a surface, a particle
// that reaches the plane is pushed back onto it and its velocity turned along it,
// spreading out from the hit point: no fire behind walls. `intensity` and `width`
// come from the sound's own envelope (the roar's surges lengthen and fatten it).
// CUSTOM: x = spin angle, y = age 0..1, z = age (s), w = seed. COLOR.a drops to 0.6 once a
// particle has hit the surface: spread out along it, it burns thinner and grows less (the
// fire splashed on a wall right in front of you is not a wall of fire in your face).

uniform vec3 origin = vec3(0.0);
uniform vec3 dir = vec3(0.0, 0.0, -1.0);
uniform vec3 base_vel = vec3(0.0);
uniform float speed_min = 16.0;
uniform float speed_max = 19.0;
uniform float spread = 0.07;            // radians (4 deg)
uniform float intensity = 1.0;          // x speed: the jet's length pulses with it
uniform float width = 1.0;              // x size
uniform float drag = 1.0;              // 1/s
uniform float lift = 0.7;               // m/s^2 up
uniform float droop = 0.0;              // m/s^2 down (the guttering fuel drools)
uniform float turb_strength = 1.4;
uniform float turb_scale = 2.5;
uniform float size0 = 0.22;
uniform float size1 = 1.2;
uniform float size_len = 9.0;           // m over which it grows from size0 to size1
uniform float now = 0.0;                // the owner's clock (s), set every frame: ages are measured on it
uniform float life_s = 0.72;            // the particles' lifetime (s): the node's lifetime
uniform float frame_dt = 0.016;         // spreads a frame's new particles along their first step
uniform vec3 origin_prev = vec3(0.0);   // last frame's nozzle: new particles are strung between the two
uniform float max_dist = 99.0;          // m: particles past this along the jet die (the clipped front)
uniform vec4 clip_plane = vec4(0.0, 1.0, 0.0, -9999.0);   // xyz normal, w = n.point
uniform vec3 clip_point = vec3(0.0);
uniform float clip_on = 0.0;

float rand_from_seed(inout uint seed) {
	int k;
	int s = int(seed);
	if (s == 0) {
		s = 305420679;
	}
	k = s / 127773;
	s = 16807 * (s - k * 127773) - 2836 * k;
	if (s < 0) {
		s += 2147483647;
	}
	seed = uint(s);
	return float(seed % uint(65536)) / 65535.0;
}

uint hash(uint x) {
	x = ((x >> uint(16)) ^ x) * uint(73244475);
	x = ((x >> uint(16)) ^ x) * uint(73244475);
	x = (x >> uint(16)) ^ x;
	return x;
}

vec3 boil(vec3 p, float t) {
	return vec3(
		sin(p.y * 1.7 + sin(p.z * 1.3 + t * 2.1) * 1.4 + t * 3.0),
		sin(p.z * 1.9 + sin(p.x * 1.1 + t * 1.7) * 1.4 + t * 2.6),
		sin(p.x * 1.5 + sin(p.y * 1.6 + t * 2.4) * 1.4 + t * 3.3));
}

void start() {
	uint seed = hash(NUMBER + uint(1) + RANDOM_SEED);
	float r_sp = rand_from_seed(seed);
	float r_a = rand_from_seed(seed) * 6.2831853;
	float r_r = sqrt(rand_from_seed(seed)) * spread * width;
	float r_age = rand_from_seed(seed);
	float r_spin = rand_from_seed(seed);
	float r_off = rand_from_seed(seed);
	vec3 d = normalize(dir);
	vec3 up = abs(d.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
	vec3 bx = normalize(cross(d, up));
	vec3 by = cross(bx, d);
	vec3 v = normalize(d + (bx * cos(r_a) + by * sin(r_a)) * tan(r_r));
	float sp = mix(speed_min, speed_max, r_sp) * intensity;
	VELOCITY = v * sp + base_vel;
	vec3 o = mix(origin_prev, origin, r_age);
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = o + VELOCITY * r_age * frame_dt + (bx * cos(r_a * 1.7) + by * sin(r_a * 1.7)) * 0.03 * r_off;
	CUSTOM = vec4(r_spin * 6.2831853, 0.0, 0.0, rand_from_seed(seed));
	COLOR = vec4(1.0);
}

void process() {
	CUSTOM.y += DELTA / life_s;
	CUSTOM.z += DELTA;
	if (CUSTOM.y > 1.0) {
		ACTIVE = false;
	}
	float age = CUSTOM.y;
	vec3 p = TRANSFORM[3].xyz;
	// drag, lift and the boil (stronger as it slows and spreads out)
	VELOCITY *= exp(-drag * DELTA);
	VELOCITY.y += (lift - droop) * DELTA;
	float far = clamp(age * 1.25, 0.0, 1.0);
	VELOCITY += boil(p / turb_scale + vec3(CUSTOM.w * 7.0), TIME) * turb_strength * (0.3 + 1.4 * far) * DELTA * 6.0;
	CUSTOM.x += DELTA * (CUSTOM.w - 0.5) * 3.0;
	// the surface the jet hits: never through it, spread out along it
	if (clip_on > 0.5) {
		vec3 n = clip_plane.xyz;
		float dd = dot(n, p + VELOCITY * DELTA) - clip_plane.w;
		if (dd < 0.1) {
			p += n * (0.1 - dd);
			COLOR.a = 0.6;
			float vn = dot(VELOCITY, n);
			if (vn < 0.0) {
				VELOCITY -= n * vn;
				vec3 radial = p - clip_point;
				radial -= n * dot(radial, n);
				vec3 t1 = normalize(cross(n, abs(n.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
				vec3 t2 = cross(n, t1);
				float ang = CUSTOM.w * 6.2831853;
				vec3 rnd = t1 * cos(ang) + t2 * sin(ang);
				vec3 out_dir = normalize(radial * 2.0 + rnd * 0.6 + vec3(0.0001));
				VELOCITY = VELOCITY * 0.45 + out_dir * (-vn) * 0.55 + n * (-vn) * 0.06;
			}
			TRANSFORM[3].xyz = p - VELOCITY * DELTA;
		}
	}
	// beyond the jet's front (clipped or still reaching out): gone
	if (dot(p - origin, normalize(dir)) > max_dist + 0.6 && clip_on < 0.5) {
		ACTIVE = false;
	}
	TRANSFORM[3].xyz += VELOCITY * DELTA;
	float sz = mix(size0, size1, sqrt(far)) * width * (0.85 + 0.3 * CUSTOM.w);
	sz *= smoothstep(0.0, 0.04, age) * 0.7 + 0.3;
	sz *= COLOR.a < 0.99 ? 0.6 : 1.0;
	float spd = length(VELOCITY);
	float st = 1.0 + clamp(spd * 0.09, 0.0, 1.6) * (1.0 - far);     // streaked along its flight while it's fast
	TRANSFORM[0].xyz = (spd > 0.01 ? VELOCITY / spd : vec3(1.0, 0.0, 0.0)) * sz * st;
	TRANSFORM[1].xyz = vec3(0.0, sz, 0.0);
	TRANSFORM[2].xyz = vec3(0.0, 0.0, sz);
}
