extends Node3D
## THE MAN PIG's body (MODEL). The brain (scripts/manpig.gd) drives it on the host and on puppets alike; the
## model never decides anything about the fight. It owns: the skinned mesh and its LODs, the material and the
## hit flash, the clips (one AnimationPlayer, one library), the eased cross-fades, the additive overlays (hits,
## twitches), the head aim, the charge bank, the clip events (sounds, dust, camera shake) and the animation LOD.
##
## Asset: assets/enemies/manpig/manpig.glb (tools/manpig/build_manpig.py): Armature/Skeleton3D (78 bones) with
## three skinned meshes: manpig_lod0 (8,000 tris, drawn within MC.LOD_FAR = 30 m), manpig_far (2,200 tris,
## past it) and manpig_shadow (700 tris, the only shadow caster). 1.0 u tall crouched, drawn x2.0, facing -Z.
## Clips: assets/enemies/manpig/manpig_anims.res (tools/manpig/build_anims.gd), 21 clips (17 played, 4
## additive overlays on the neck and head; walk_back is retired with the rage back-off), events in MC.EV; the brain owns all gameplay timing (MC.EV / MC.FRAMES), the model
## only follows.
##
## API:
##   build()                          once, after add_child (or before: it builds itself on _ready)
##   play(clip_or_state, from_t := -1.0, speed := 1.0)
##       clip id (MC.FRAMES) or brain state (MC.STATE_CLIP). Blend time from MC.BLEND (eased; at least
##       MC.REAR_BLEND out of a reared pose). A loop that is already playing just keeps going. charge_windup
##       starts at frame 8 when it follows a clip that ends on all fours (rage_scream) unless
##       from_t says otherwise. from_t (s) seeks (co-op puppets: the host's lag). One-shots play at speed 1.
##   set_locomotion(speed_m_s, yaw_rate_deg_s)   every frame while moving: walk / charge_run
##       playback follows the ground speed (clamped as the bible says); the yaw rate drives the charge bank
##   set_aim(world_pos, wide := false) / clear_aim() head aim (+-35 deg yaw, +-15 deg pitch, 240 deg/s; weight
##                                    per clip). wide: +-80 deg yaw over Spine02 / the neck / the head, weight 1
##                                    on the gallop too (the look back as he flees, the stare in as he circles)
##   hurt(source_pos, damage)         flash 30 % + add_hit_front/back overlay (weight damage/120, 0.35..1,
##                                    at most every 0.15 s) + the scared squeal (hurt_squeal, at most every
##                                    1.3-1.9 s, never over or just after a scream)
##   vocal(slot) -> bool              a voice sound from his head, following the body, under the priority lock
##   squeal()                         the angry squeal (charge_squeal), at most every 0.6 s
##   set_mood(m)                      "calm" / "prowl" / "stalk" / "flee" / "fight" / "circle" / "return": the
##                                    faint oinks (calm, prowl, stalk only) and the charge bed (never in stalk,
##                                    -6 dB in flee)
##   trample_jolt()                   add_hit_front at 0.4 (a player trampled in the charge path)
##   flash()                          the hit flash alone
##   die()                            play("death"); held on its last frame; overlays and aim off
##   clip, clip_time(), clip_length(c), event_time(c, ev), is_playing(c)
##   bone_world(name), snout_world(), chest_world()
##   sfx_enabled                      false: no sounds from this model (a silent preview)
## Signals:
##   anim_event(clip, ev)             every event of MC.EV as the clip passes it
##   footfall(limb, world_pos)        walk / charge_run / turn contacts, the windup slap, the rage
##                                    slam, skid plant, stun land, stun_stagger steps and palm slap, death body
##                                    (the floor impact, frame 24): dust and camera shake
##   strike(clip, ev)                 hit / hit1 / hit2 (swipes), snap (bite): FX only, damage is the brain's
##   scream_peak()                    rage_scream frame 40
##   clip_finished(clip)              a one-shot reached its end
## Sounds (audio/manpig/, Sfx names manpig_<slot>_<i>, MC.SND_COUNT), on the Cave bus (Sfx.fx_bus()):
##   voice (vocal(): its own AudioStreamPlayer3D at head height that follows him; a vocal of a lower priority
##   is skipped while a higher one sounds; SND below): oink (faint snorts on a mood timer, calm 3.5-8 s,
##   prowl 5-10 s, stalk 4-10 s, and 40 % of idle's "sniff"; never while fighting; local to each peer), grunt
##   (idle_sniff/idle_stare/spawn_emerge "grunt"), hurt_squeal (hurt()), pain (stun impact), charge_squeal
##   (the angry squeal: every windup's snort1, the return, a circling cut-in), stagger (a hurt_squeal take at
##   priority 5 on stun_stagger "squeal": the pained squeal of the post-charge stagger), stalk_scream / retreat_scream /
##   circle_scream (the brain's stalk scream, flee and circle events), rage_scream (scream: its roar-to-squeal
##   break lands on "squeal"), death (from frame 0; its body-fall thud is mixed in on "body", frame 24, the floor impact).
##   Not voice: swipe (whoosh*; each take trimmed so its peak lands on the hit frame), charge (a bed from
##   charge_run's start, following the body, faded out when the run ends; by mood), bite (snap).
## Debug: env GP_MANPIGMODEL=1 prints clip changes and events ("MPMODEL ..."); voice_log (--manpigvoice)
## prints every vocal request ("MPVOICE ...").

signal anim_event(clip: String, ev: String)
signal footfall(limb: String, world_pos: Vector3)
signal strike(clip: String, ev: String)
signal scream_peak
signal clip_finished(clip: String)

const MC = preload("res://scripts/manpig_const.gd")
const GLB := "res://assets/enemies/manpig/manpig.glb"
const LIB := "res://assets/enemies/manpig/manpig_anims.res"
const TEX := "res://assets/enemies/manpig/manpig_albedo.png"
const SHADER := "res://shaders/manpig.gdshader"
const VIS_LAYER := 4            # the zombies' layer: no decals land on it
const SKEL := "Armature/Skeleton3D"
# the snout tip and the chest, in skeleton rest space (unscaled; build_report.json landmarks)
const SNOUT_REST := Vector3(0.268, 0.7375, -0.499)
const LIMB_BONE := {"foot_l": "L_ToeBase", "foot_r": "R_ToeBase", "hand_l": "L_Hand", "hand_r": "R_Hand",
	"hind_l": "L_ToeBase", "hind_r": "R_ToeBase", "fore_l": "L_Hand", "fore_r": "R_Hand", "hand_in": "L_Hand",
	"hand_out": "R_Hand", "foot_in": "L_ToeBase", "foot_out": "R_ToeBase", "hands": "R_Hand", "feet": "R_ToeBase",
	"slap": "R_Hand", "slam": "R_Hand", "plant": "L_Hand", "land": "Pelvis", "body": "Spine01", "knees": "L_Calf",
	"palm": "R_Hand", "scrape1": "R_ToeBase", "scrape2": "R_ToeBase"}
# per-clip overrides of LIMB_BONE (stun_stagger's steps R, L, R, L, R and its left palm slap)
const CLIP_LIMB := {"stun_stagger": {"step1": "R_ToeBase", "step2": "L_ToeBase", "step3": "R_ToeBase",
	"step4": "L_ToeBase", "step5": "R_ToeBase", "slap": "L_Hand"}, "death": {"body": "Spine01"}}
const FOOTFALLS := {"walk": ["foot_l", "hand_r", "foot_r", "hand_l"],
	"charge_run": ["hind_l", "hind_r", "fore_l", "fore_r"], "turn_left": ["hand_in", "foot_out", "foot_in", "hand_out"],
	"turn_right": ["hand_in", "foot_out", "foot_in", "hand_out"], "charge_windup": ["slap", "scrape1", "scrape2"],
	"rage_scream": ["slam"], "skid": ["plant"], "stun": ["land"], "death": ["body"],
	"stun_stagger": ["step1", "step2", "step3", "step4", "step5", "slap"]}
# head-aim weight per clip (bible 3.4); swipes aim only until frame 12
const AIM_W := {"idle": 1.0, "idle_sniff": 1.0, "walk": 1.0, "turn_left": 1.0, "turn_right": 1.0,
	"charge_windup": 1.0, "charge_run": 0.5, "swipe_a": 1.0, "swipe_b": 1.0}
const TWITCH_CLIPS := ["idle", "walk", "charge_windup"]
# sounds: slot -> [volume dB, max distance m, pitch variation, unit size, voice priority (0: not a voice)]
const SND := {"swipe": [0.0, 40.0, 0.05, 6.0, 0], "charge": [-1.0, 60.0, 0.03, 6.0, 0],
	"bite": [2.0, 50.0, 0.04, 6.0, 0],
	"oink": [0.0, 40.0, 0.07, 10.0, 1], "grunt": [-1.0, 45.0, 0.04, 6.0, 2],
	"hurt_squeal": [0.0, 55.0, 0.06, 6.0, 3], "pain": [-1.0, 50.0, 0.05, 6.0, 3],
	"charge_squeal": [2.0, 70.0, 0.05, 8.0, 4], "stalk_scream": [2.0, 95.0, 0.03, 12.0, 4],
	"retreat_scream": [3.0, 85.0, 0.03, 8.0, 5], "circle_scream": [4.0, 90.0, 0.02, 8.0, 5],
	"rage_scream": [4.0, 90.0, 0.0, 6.0, 6], "death": [3.0, 80.0, 0.0, 6.0, 7],
	"stagger": [3.0, 70.0, 0.04, 8.0, 5]}
# a slot that plays another slot's files (the stagger's pained squeal is a hurt_squeal take, louder and above the lock)
const SND_FILES := {"stagger": "hurt_squeal"}
const OINK_EVERY := {"calm": Vector2(3.5, 8.0), "prowl": Vector2(5.0, 10.0), "stalk": Vector2(3.0, 7.0)}
const OINK_GAP := 1.5           # s after any vocal
const HURT_SQUEAL_CD := Vector2(1.3, 1.9)
const HURT_AFTER_SCREAM := 0.8  # s: no hurt squeal this soon after a priority >= 4 vocal ended
const SQUEAL_CD := 0.6          # charge_squeal

static var _scene: PackedScene = null
static var _lib: AnimationLibrary = null
static var _tex: Texture2D = null
static var _shader: Shader = null
static var _log := -1
static var voice_log := false

var clip := ""
var sfx_enabled := true
var skel: Skeleton3D
var player: AnimationPlayer
var mesh_lod0: MeshInstance3D
var mesh_far: MeshInstance3D
var mesh_shadow: MeshInstance3D
var mat: ShaderMaterial
var _root: Node3D
var _mod: ManPigMod
var _notifier: VisibleOnScreenNotifier3D
var _built := false
var _acc := 0.0
var _frame_n := 0
var _prev_pos := 0.0
var _speed := 0.0
var _yaw_rate := 0.0
var _flash_t := 0.0
var _hit_cd := 0.0
var _pain_cd := 0.0
var _twitch_t := 2.5
var _dead := false
var _charge_snd: AudioStreamPlayer3D = null
var _charge_fade := 0.0
var _last_pick := {}
var mood := "calm"
var _oink_t := 3.0
var _voice_until := 0.0        # the sounding vocal's end (s, _now()) and its priority
var _voice_pri := 0
var _hi_until := -10.0         # the last priority >= 4 vocal's end
var _last_vocal := -10.0
var _squeal_t := -10.0
var _clock := 0.0             # game time (s): _process deltas, so pause / --speed / movie mode keep it in step
var _voice_player: AudioStreamPlayer3D = null   # the sounding vocal (cut off by a louder cry)
var _bone_idx := {}


static func prewarm() -> void:
	if _scene == null:
		_scene = load(GLB)
		_lib = load(LIB)
		_tex = load(TEX)
		_shader = load(SHADER)


static func clip_length(c: String) -> float:
	return float(MC.FRAMES.get(c, 0)) / MC.FPS


static func event_time(c: String, ev: String) -> float:
	return float(MC.EV.get(c, {}).get(ev, 0)) / MC.FPS


func _ready() -> void:
	if not _built:
		build()


func build() -> void:
	if _built:
		return
	_built = true
	if _log < 0:
		_log = 1 if OS.get_environment("GP_MANPIGMODEL") != "" else 0
	prewarm()
	_root = _scene.instantiate()
	_root.scale = Vector3.ONE * MC.SCALE
	add_child(_root)
	skel = _root.get_node(SKEL)
	for i in skel.get_bone_count():
		_bone_idx[skel.get_bone_name(i)] = i
	mat = ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("albedo_tex", _tex)
	for mi in skel.find_children("*", "MeshInstance3D", false, false):
		var m := mi as MeshInstance3D
		m.material_override = mat
		m.layers = VIS_LAYER
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		match String(m.name):
			"manpig_lod0":
				mesh_lod0 = m
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				m.visibility_range_end = MC.LOD_FAR
				m.visibility_range_end_margin = 1.0
			"manpig_far":
				mesh_far = m
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				m.visibility_range_begin = MC.LOD_FAR
				m.visibility_range_begin_margin = 1.0
			"manpig_shadow":
				mesh_shadow = m
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				m.visibility_range_end = 45.0
	player = AnimationPlayer.new()
	player.name = "ManPigPlayer"
	_root.add_child(player)
	player.root_node = player.get_path_to(_root)
	player.add_animation_library("", _lib)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.animation_finished.connect(_on_finished)
	_mod = ManPigMod.new()
	_mod.name = "ManPigMod"
	_mod.setup(self, skel, _lib)
	_mod.aim_tab = AIM_W
	skel.add_child(_mod)
	_notifier = VisibleOnScreenNotifier3D.new()
	_notifier.aabb = AABB(Vector3(-1.4, 0.0, -1.4), Vector3(2.8, 2.6, 2.8))
	add_child(_notifier)
	play("idle")
	player.advance(0.0)


# ------------------------------------------------------------ clips

func play(name_: String, from_t := -1.0, speed := 1.0) -> void:
	if not _built:
		build()
	var c: String = MC.STATE_CLIP.get(name_, name_)
	if not player.has_animation(c) or c in MC.ADDITIVE:
		push_warning("manpig_model: no clip %s" % name_)
		return
	if _dead and c != "death":
		return
	if c == clip and c in MC.LOOPS and from_t < 0.0:
		return
	var prev := clip
	var prev_t := clip_time()
	if c == "charge_windup" and from_t < 0.0 and prev == "rage_scream":
		from_t = MC.WINDUP_FOURS_FROM / MC.FPS
	var blend := _blend_time(prev, c, prev_t)
	if prev != "":
		_mod.begin_blend(blend)
	clip = c
	# every clip at custom speed 1: the playback rate is speed_scale alone (the loops' ground-speed match; 1.0 for
	# a one-shot, so a swipe/bite/scream never inherits the last loop's rate and its frames stay on the brain's times)
	player.play(c, 0.0, 1.0)
	player.speed_scale = _loco_scale(c, _speed) if c in MC.LOOPS else 1.0
	if c == prev:
		player.seek(0.0, true)                    # a one-shot again (a chained turn): from the start
	if from_t > 0.0:
		player.seek(minf(from_t, player.current_animation_length), true)
	player.advance(0.0)
	_prev_pos = clip_time()
	if from_t <= 0.0:
		_prev_pos = -0.0001                       # frame-0 events fire on the first tick
	elif c == "stun_stagger" and from_t * MC.FPS > MC.EV["stun_stagger"]["squeal"]:
		vocal("stagger")                          # a short stagger (little room behind him) starts past its squeal: the tell still plays
	if prev == "charge_run" and c != "charge_run":
		_charge_fade = 0.25
	if _log > 0:
		print("MPMODEL t=%.2f play %s (from %s at %.2f) blend %.3f from_t %.3f" % [_now(), c, prev, prev_t, blend, from_t])


func _blend_time(from: String, to: String, from_t: float) -> float:
	if from == "":
		return 0.0
	var b := 0.25
	for row in MC.BLEND:
		if (row[0] == "*" or row[0] == from) and (row[1] == "*" or row[1] == to):
			b = row[2]
			break
	if MC.REARED.has(from):
		var w: Array = MC.REARED[from]
		var f := from_t * MC.FPS
		if f >= w[0] and f <= w[1]:
			b = maxf(b, MC.REAR_BLEND)
	return b


func set_locomotion(speed_m_s: float, yaw_rate_deg_s: float = 0.0) -> void:
	_speed = speed_m_s
	_yaw_rate = yaw_rate_deg_s
	if _built and clip in MC.LOOPS:
		player.speed_scale = _loco_scale(clip, speed_m_s)


func _loco_scale(c: String, v: float) -> float:
	match c:
		"walk":
			return clampf(v / MC.WALK_REF, 0.55, 1.35)
		"charge_run":
			return clampf(v / MC.RUN_REF, 0.5, 1.15)     # (the run starts at 5.5 m/s)
	return 1.0


func clip_time() -> float:
	if not _built or clip == "":
		return 0.0
	if not player.is_playing():                   # a one-shot that has finished holds its last frame
		return clip_length(clip)
	return player.current_animation_position


func is_playing(c: String) -> bool:
	return clip == c


func die() -> void:
	play("death")
	_dead = true
	clear_aim()


func _on_finished(anim: StringName) -> void:
	clip_finished.emit(String(anim))


# ------------------------------------------------------------ hits, aim

func hurt(source_pos: Vector3, damage: float) -> void:
	flash()
	if _dead:
		return
	if _hit_cd <= 0.0:
		_hit_cd = 0.15
		var to := source_pos - global_position
		to.y = 0.0
		var fwd := -global_transform.basis.z
		var front := to.dot(fwd) >= 0.0
		_mod.overlay(0, "add_hit_front" if front else "add_hit_back", clampf(damage / 120.0, 0.35, 1.0))
	if _pain_cd <= 0.0 and _now() >= _hi_until + HURT_AFTER_SCREAM:
		if vocal("hurt_squeal"):
			_pain_cd = randf_range(HURT_SQUEAL_CD.x, HURT_SQUEAL_CD.y)


func trample_jolt() -> void:
	_mod.overlay(0, "add_hit_front", 0.4)


func flash() -> void:
	_flash_t = MC.FLASH_TIME
	if mat:
		mat.set_shader_parameter("flash", Color(MC.FLASH_COL.r, MC.FLASH_COL.g, MC.FLASH_COL.b, MC.FLASH))


func set_aim(world_pos: Vector3, wide := false) -> void:
	if _mod:
		_mod.aim_on = true
		_mod.aim_target = world_pos
		_mod.aim_wide = wide


## The brain's mood (every peer): the oinks and the charge bed follow it.
func set_mood(m: String) -> void:
	if m == mood:
		return
	mood = m
	if OINK_EVERY.has(m):
		_oink_t = minf(_oink_t, randf_range(OINK_EVERY[m].x, OINK_EVERY[m].y))
	if _charge_snd != null and _charge_fade <= 0.0:
		_charge_snd.volume_db = _bed_db()


func clear_aim() -> void:
	if _mod:
		_mod.aim_on = false


# ------------------------------------------------------------ positions

func bone_world(bone: String) -> Vector3:
	var i: int = _bone_idx.get(bone, -1)
	if i < 0:
		return global_position
	return skel.global_transform * skel.get_bone_global_pose(i).origin


func snout_world() -> Vector3:
	var i: int = _bone_idx.get("Head", -1)
	var rest_local := skel.get_bone_global_rest(i).affine_inverse() * SNOUT_REST
	return skel.global_transform * (skel.get_bone_global_pose(i) * rest_local)


func chest_world() -> Vector3:
	return bone_world("Spine02")


# ------------------------------------------------------------ per frame

func _process(delta: float) -> void:
	_clock += delta
	if not _built:
		return
	_hit_cd -= delta
	_pain_cd -= delta
	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0:
			mat.set_shader_parameter("flash", Color(0, 0, 0, 0))
	_charge_tick(delta)
	if not _dead and OINK_EVERY.has(mood):
		_oink_t -= delta
		if _oink_t <= 0.0:
			_oink_t = randf_range(OINK_EVERY[mood].x, OINK_EVERY[mood].y)
			_oink()
	# the animation LOD: every frame near, every 2nd frame to 30 m, 10 Hz beyond or off screen
	var cam := get_viewport().get_camera_3d()
	var dist := 0.0 if cam == null else cam.global_position.distance_to(global_position)
	var on_screen := cam != null and (_notifier.is_on_screen() or dist < 4.0)
	_frame_n += 1
	_acc += delta
	var due := true
	if not on_screen or dist > MC.ANIM_MID:
		due = _acc >= 1.0 / MC.ANIM_FAR_HZ
	elif dist > MC.ANIM_NEAR:
		due = (_frame_n % 2) == 0
	_mod.active = on_screen and dist < MC.LOD_FAR
	if not due:
		return
	var dt := _acc
	_acc = 0.0
	if not _dead and clip in TWITCH_CLIPS:
		_twitch_t -= dt
		if _twitch_t <= 0.0:
			_twitch_t = randf_range(1.5, 4.0)
			_mod.overlay(1, "add_twitch_snort" if randf() < 0.55 else "add_twitch_hackles", 1.0)
	_mod.tick(dt, clip, clip_time(), _yaw_rate if clip == "charge_run" else 0.0)
	player.advance(dt)
	_events()


func _events() -> void:
	var a: Animation = player.get_animation(clip)
	if a == null:
		return
	var p1 := clip_time()
	var p0 := _prev_pos
	_prev_pos = p1
	var ev: Dictionary = MC.EV.get(clip, {})
	if ev.is_empty():
		return
	var wrapped := a.loop_mode != Animation.LOOP_NONE and p1 < p0
	for e in ev:
		var t := float(ev[e]) / MC.FPS
		var hit := (t > p0 and t <= p1) if not wrapped else (t > p0 or t <= p1)
		if hit:
			_fire(clip, e)


func _fire(c: String, e: String) -> void:
	if _log > 0:
		print("MPMODEL t=%.2f event %s.%s" % [_now(), c, e])
	anim_event.emit(c, e)
	if FOOTFALLS.has(c) and e in FOOTFALLS[c]:
		footfall.emit(e, bone_world(CLIP_LIMB.get(c, {}).get(e, LIMB_BONE.get(e, "Hip"))))
	if e in ["hit", "hit1", "hit2", "snap"]:
		strike.emit(c, e)
	if c == "rage_scream" and e == "peak":
		scream_peak.emit()
	# sounds
	match c:
		"idle_sniff", "idle_stare", "spawn_emerge":
			if e == "grunt":
				vocal("grunt")
		"idle":
			if e == "sniff" and randf() < 0.4:
				_oink()
		"charge_windup":
			if e == "snort1":
				squeal()
		"swipe_a", "swipe_b":
			if e.begins_with("whoosh"):
				_sound("swipe")
		"bite":
			if e == "snap":
				_sound("bite")
		"stun":
			if e == "impact":
				vocal("pain")
		"stun_stagger":
			if e == "squeal":
				vocal("stagger")
		"rage_scream":
			if e == "scream":
				vocal("rage_scream")
		"death":
			if e == "hit":
				vocal("death")
		"charge_run":
			if e == "hind_l" and _charge_snd == null and mood != "stalk":
				_start_charge()


func _now() -> float:
	return _clock


# ------------------------------------------------------------ sounds

## The Sfx autoload, looked up at run time (this script also loads in tools and previews without it).
func _sfx() -> Node:
	return get_node_or_null("/root/Sfx")


func _pick(slot0: String) -> String:
	var sx := _sfx()
	if sx == null:
		return ""
	var slot: String = SND_FILES.get(slot0, slot0)
	var n: int = MC.SND_COUNT.get(slot, 0)
	var have: Array = []
	for i in n:
		if sx.sounds.has("manpig_%s_%d" % [slot, i]):
			have.append(i)
	if have.is_empty():
		return ""
	if have.size() > 1 and _last_pick.has(slot):
		have.erase(_last_pick[slot])
	var i: int = have[randi() % have.size()]
	_last_pick[slot] = i
	return "manpig_%s_%d" % [slot, i]


func _sound(slot: String) -> void:
	if not sfx_enabled:
		return
	var nm := _pick(slot)
	if nm == "":
		return
	var sx := _sfx()
	var s: Array = SND[slot]
	var p = sx.play3d_pitched(nm, chest_world(), s[0], 1.0, s[2], s[1])
	if p == null and slot in ["rage_scream", "death"]:          # the players' cues: past the voice cap too
		var q := AudioStreamPlayer3D.new()
		q.stream = sx.sounds[nm]
		q.bus = sx.fx_bus()
		q.volume_db = s[0]
		q.max_distance = s[1]
		q.unit_size = 6.0
		add_child(q)
		q.position = Vector3(0, 1.2, 0)
		q.play()
		q.finished.connect(q.queue_free)


## A voice sound at his head (following him), under the priority lock: skipped while a vocal of a higher
## priority is sounding; the low ones (oink, grunt, hurt) also when the game's voice count is high. True if played.
func vocal(slot: String) -> bool:
	if not sfx_enabled or (_dead and slot != "death"):
		return false
	var s: Array = SND[slot]
	var pri: int = s[4]
	var t := _now()
	var why := ""
	var sx := _sfx()
	if sx == null:
		return false
	if t < _voice_until and pri < _voice_pri:
		why = "lock"
	elif pri <= 3 and int(sx.get("_voices")) > 40:
		why = "voices"
	var nm := _pick(slot) if why == "" else ""
	if why == "" and nm == "":
		why = "missing"
	if voice_log:
		print("MPVOICE t=%.2f f=%d slot=%s name=%s mood=%s vol=%.1f unit=%.0f pri=%d%s" % [t, Engine.get_process_frames(), slot, nm, mood, s[0], s[3], pri, (" skipped=" + why) if why != "" else ""])
	if why != "":
		return false
	if t < _voice_until and pri > _voice_pri and is_instance_valid(_voice_player) and _voice_player.playing:
		_cut(_voice_player)          # one throat: a louder cry cuts off the quieter one still sounding
	var q := AudioStreamPlayer3D.new()
	q.stream = sx.sounds[nm]
	q.bus = sx.fx_bus()
	q.volume_db = s[0]
	q.max_distance = s[1]
	q.unit_size = s[3]
	q.pitch_scale = 1.0 + randf_range(-s[2], s[2])
	add_child(q)
	q.position = Vector3(0, 1.2, 0)
	q.play()
	q.finished.connect(q.queue_free)
	var length: float = q.stream.get_length() / q.pitch_scale if q.stream != null else 1.0
	if t >= _voice_until or pri >= _voice_pri:
		_voice_player = q
		_voice_until = maxf(_voice_until, t + length) if pri == _voice_pri and t < _voice_until else t + length
		_voice_pri = pri
	if pri >= 4:
		_hi_until = maxf(_hi_until, t + length)
	_last_vocal = t
	return true


## A quick fade (60 ms) and free: the cut-off vocal.
func _cut(p: AudioStreamPlayer3D) -> void:
	if voice_log:
		print("MPVOICE t=%.2f cut" % _now())
	var tw := p.create_tween()
	tw.tween_property(p, "volume_db", p.volume_db - 40.0, 0.06)
	tw.tween_callback(p.queue_free)


## The angry squeal (a charge's windup, the return, a cut-in), at most every SQUEAL_CD.
func squeal() -> void:
	if _now() - _squeal_t < SQUEAL_CD:
		return
	if vocal("charge_squeal"):
		_squeal_t = _now()


func _oink() -> void:
	if OINK_EVERY.has(mood) and _now() - _last_vocal >= OINK_GAP and _now() >= _voice_until:
		vocal("oink")


func _bed_db() -> float:
	return SND["charge"][0] - (6.0 if mood == "flee" else 0.0)


func _start_charge() -> void:
	if not sfx_enabled:
		return
	var nm := _pick("charge")
	if nm == "":
		return
	var sx := _sfx()
	var s: Array = SND["charge"]
	_charge_snd = AudioStreamPlayer3D.new()
	_charge_snd.stream = sx.sounds[nm]
	_charge_snd.bus = sx.fx_bus()
	_charge_snd.volume_db = _bed_db()
	_charge_snd.max_distance = s[1]
	_charge_snd.unit_size = 6.0
	add_child(_charge_snd)
	_charge_snd.position = Vector3(0, 1.0, 0)
	_charge_snd.play()
	_charge_snd.finished.connect(func() -> void:
		if is_instance_valid(_charge_snd):
			_charge_snd.queue_free()
		_charge_snd = null)
	_charge_fade = 0.0


func _charge_tick(delta: float) -> void:
	if _charge_snd == null or _charge_fade <= 0.0:
		return
	_charge_fade -= delta
	_charge_snd.volume_db -= delta * 80.0               # ~20 dB over the 0.25 s fade
	if _charge_fade <= 0.0:
		_charge_snd.queue_free()
		_charge_snd = null


# ------------------------------------------------------------ the skeleton modifier
## Runs after the AnimationPlayer every frame (Skeleton3D restores the player's pose afterwards, so nothing
## accumulates): the eased cross-fade from a captured pose, the additive overlays, the head aim, the bank.
class ManPigMod extends SkeletonModifier3D:
	var model: Node3D
	var sk: Skeleton3D
	var lib: AnimationLibrary
	var bones: PackedInt32Array = []           # every bone some clip animates
	var hip := -1
	var snap_rot: Array = []                   # captured pose (per entry of bones)
	var snap_hip := Vector3.ZERO
	var blend_t := 0.0
	var blend_len := 0.0
	# overlays: slot 0 = hit, 1 = twitch: [clip, time, weight]
	var ov: Array = [null, null]
	var add_tracks := {}                      # clip -> [[bone index, track index, rest quat], ...]
	var aim_tab := {}
	var aim_on := false
	var aim_wide := false
	var aim_target := Vector3.ZERO
	var aim_w := 0.0
	var aim_yaw := 0.0
	var aim_pitch := 0.0
	var bank := 0.0
	var bank_target := 0.0
	var clip := ""
	var clip_t := 0.0
	var neck2 := -1
	var head := -1
	var spine2 := -1

	func setup(m: Node3D, s: Skeleton3D, l: AnimationLibrary) -> void:
		model = m
		sk = s
		lib = l
		hip = s.find_bone("Hip")
		neck2 = s.find_bone("NeckTwist02")
		head = s.find_bone("Head")
		spine2 = s.find_bone("Spine02")
		var seen := {}
		for nm in l.get_animation_list():
			var a := l.get_animation(nm)
			var add := String(nm).begins_with("add_")
			var rows := []
			for t in a.get_track_count():
				var b := s.find_bone(String(a.track_get_path(t).get_concatenated_subnames()))
				if b < 0:
					continue
				if add:
					if a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
						rows.append([b, t, s.get_bone_rest(b).basis.get_rotation_quaternion()])
				else:
					seen[b] = true
			if add:
				add_tracks[String(nm)] = rows
		for b in seen:
			bones.append(b)
		bones.sort()
		snap_rot.resize(bones.size())

	func begin_blend(dur: float) -> void:
		# capture what is on screen now (the player's pose, or the blend in progress), then fade from it
		var w := _ease(blend_t / blend_len) if blend_len > 0.0 and blend_t < blend_len else 1.0
		for k in bones.size():
			var q := sk.get_bone_pose_rotation(bones[k])
			if w < 1.0 and snap_rot[k] != null:
				q = (snap_rot[k] as Quaternion).slerp(q, w)
			snap_rot[k] = q
		var hp := sk.get_bone_pose_position(hip)
		snap_hip = snap_hip.lerp(hp, w) if w < 1.0 else hp
		blend_len = dur
		blend_t = 0.0

	func overlay(slot: int, c: String, weight: float) -> void:
		if add_tracks.has(c):
			ov[slot] = [c, 0.0, weight]

	func tick(dt: float, c: String, t: float, yaw_rate: float) -> void:
		blend_t += dt
		clip = c
		clip_t = t
		for s in 2:
			if ov[s] != null:
				ov[s][1] += dt
				if ov[s][1] >= lib.get_animation(ov[s][0]).length:
					ov[s] = null
		var target_w: float = aim_tab.get(c, 0.0) if aim_on else 0.0
		if aim_on and aim_wide and c == "charge_run":
			target_w = 1.0
		if (c == "swipe_a" or c == "swipe_b") and t * 30.0 > 12.0:
			target_w = 0.0
		aim_w = move_toward(aim_w, target_w, dt * 4.0)
		bank_target = clampf(yaw_rate * 0.08, -12.0, 12.0) if c == "charge_run" else 0.0
		bank = lerpf(bank, bank_target, 1.0 - exp(-dt * 8.0))
		if aim_w > 0.0:
			var to := sk.global_transform.affine_inverse() * aim_target
			var hp := sk.get_bone_global_pose(head).origin
			var d := to - hp
			# yaw about +Y (positive = to his left), pitch about +X (positive = up), relative to the body's -Z
			var lim := 80.0 if aim_wide else 35.0
			var yaw := clampf(rad_to_deg(atan2(-d.x, -d.z)), -lim, lim)
			var pitch := clampf(rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length())), -15.0, 15.0)
			aim_yaw = move_toward(aim_yaw, yaw, 240.0 * dt)
			aim_pitch = move_toward(aim_pitch, pitch, 240.0 * dt)

	func _ease(x: float) -> float:
		x = clampf(x, 0.0, 1.0)
		return x * x * (3.0 - 2.0 * x)

	func _process_modification_with_delta(_delta: float) -> void:
		if sk == null:
			return
		# 1. the eased cross-fade
		if blend_len > 0.0 and blend_t < blend_len:
			var w := _ease(blend_t / blend_len)
			for k in bones.size():
				if snap_rot[k] == null:
					continue
				var b := bones[k]
				sk.set_bone_pose_rotation(b, (snap_rot[k] as Quaternion).slerp(sk.get_bone_pose_rotation(b), w))
			sk.set_bone_pose_position(hip, snap_hip.lerp(sk.get_bone_pose_position(hip), w))
		# 2. additive overlays: pose = pose * (rest^-1 * sample)^weight
		for s in 2:
			var o = ov[s]
			if o == null:
				continue
			var a: Animation = lib.get_animation(o[0])
			for row in add_tracks[o[0]]:
				var smp := a.rotation_track_interpolate(row[1], o[1])
				var dq: Quaternion = (row[2] as Quaternion).inverse() * smp
				dq = Quaternion.IDENTITY.slerp(dq, o[2])
				sk.set_bone_pose_rotation(row[0], sk.get_bone_pose_rotation(row[0]) * dq)
		# 3. the bank (charge_run): Hip roll into the turn, Spine02 counter-roll 40 %
		if absf(bank) > 0.05:
			_rotate_global(hip, Vector3(0, 0, 1), deg_to_rad(bank))
			_rotate_global(spine2, Vector3(0, 0, 1), deg_to_rad(-0.4 * bank))
		# 4. head aim: NeckTwist02 40 %, Head 60 %
		if aim_w > 0.001 and (absf(aim_yaw) > 0.05 or absf(aim_pitch) > 0.05):
			var spread: Array = [[spine2, 0.3], [neck2, 0.3], [head, 0.4]] if aim_wide else [[neck2, 0.4], [head, 0.6]]
			for pair in spread:
				var amt: float = pair[1] * aim_w
				_rotate_global(pair[0], Vector3.UP, deg_to_rad(aim_yaw * amt))
				_rotate_global(pair[0], Vector3.RIGHT, deg_to_rad(aim_pitch * amt))

	## Rotate bone b about a skeleton-space axis through its own origin.
	func _rotate_global(b: int, axis: Vector3, ang: float) -> void:
		var p := sk.get_bone_parent(b)
		var pg := sk.get_bone_global_pose(p).basis.orthonormalized() if p >= 0 else Basis()
		var g := sk.get_bone_global_pose(b).basis.orthonormalized()
		var ng := Basis(axis, ang) * g
		sk.set_bone_pose_rotation(b, (pg.inverse() * ng).get_rotation_quaternion())
