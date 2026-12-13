extends Node3D
## First-person weapons. The viewmodel hangs on under-damped springs: mouse
## movement makes it lag and sway, movement makes it bob and swing, and every
## shot kicks it so it bounces around. Bullets leave along the *actual* barrel
## direction (partly), so the wobble matters and the crosshair follows it.
## Also owns the arsenal (what you've bought) and per-weapon upgrades.

const Models = preload("res://scripts/weapon_models.gd")
const Rocket = preload("res://scripts/rocket.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")
const FlameEnv = preload("res://scripts/flame_env.gd")
const Ragdoll = preload("res://scripts/ragdoll.gd")
const SawGun = preload("res://scripts/guns/sawbow.gd")

var player: Node
var camera: Camera3D

const VM_SCALE := 0.72
const VM_LAYER := 2

## Bullet tiers. dmg multiplier, casing/tracer colour, glow.
const TIERS := [
	{"name": "LEAD", "mult": 1.0, "col": Color(0.42, 0.42, 0.45), "glow": Color(0, 0, 0), "cost": 0},
	{"name": "COPPER", "mult": 1.15, "col": Color(0.85, 0.45, 0.22), "glow": Color(0, 0, 0), "cost": 500},
	{"name": "STEEL", "mult": 1.32, "col": Color(0.62, 0.66, 0.72), "glow": Color(0, 0, 0), "cost": 900},
	{"name": "SILVER", "mult": 1.52, "col": Color(0.9, 0.92, 0.96), "glow": Color(0.1, 0.1, 0.12), "cost": 1500},
	{"name": "GOLD", "mult": 1.78, "col": Color(1.0, 0.76, 0.18), "glow": Color(0.25, 0.15, 0.0), "cost": 2400},
	{"name": "DIAMOND", "mult": 2.1, "col": Color(0.75, 0.97, 1.0), "glow": Color(0.25, 0.45, 0.55), "cost": 3600},
	{"name": "URANIUM", "mult": 2.5, "col": Color(0.04, 0.05, 0.04), "glow": Color(0.25, 1.4, 0.3), "cost": 5200},
]
const GRIP_COST := [400, 850, 1500]
const STOCK_COST := [300, 700, 1250]
const GRIP_NAMES := ["NONE", "POLYMER GRIP", "ANGLED GRIP", "STEEL BIPOD GRIP"]
const STOCK_NAMES := ["NONE", "SKELETON STOCK", "PADDED STOCK", "MATCH STOCK"]
const GRIP_RECOIL := 0.17   # recoil reduction per level
const STOCK_ADS := 0.45     # ADS speed increase per level

var DEFS: Array = []


func _base(o: Dictionary) -> Dictionary:
	var d := {"mode": "semi", "rpm": 400.0, "dmg": 30.0, "pellets": 1, "spread": 1.0, "mag": 10,
		"reserve_max": 100, "reload": 2.0, "recoil": Vector3(2, 1, 1), "cam": 1.0, "force": 4.0,
		"pos": Vector3(0.14, -0.13, -0.3), "rot": Vector3.ZERO, "ads": Vector3(0, -0.06, -0.22), "snd": "rifle",
		"ammo_cost": 1, "tracer": 0, "flash": 0.18, "power": 1.0, "knockback": 0.0, "pierce": 0,
		"eject": "brass", "price": 0, "desc": "", "burst": 3,
		# hit after-effects by caliber: chance to stagger / knock down a zombie per shot,
		# [with one pellet, with every pellet] for shotguns (single-shot guns use the second)
		"stagger": [0.1, 0.1], "knockdown": [0.0, 0.0], "all_pellets_floor": false}
	d.merge(o, true)
	return d


const IMPACT := {
	"pistol": [[0.1, 0.1], [0.0, 0.0]],          # 9 mm: an occasional stagger, never a knockdown
	"rifle": [[0.14, 0.14], [0.0, 0.0]],
	"m16": [[0.16, 0.16], [0.0, 0.0]],
	"ak": [[0.32, 0.32], [0.05, 0.05]],          # 7.62: a real shove, and once in a while they go down
	"revolver": [[0.34, 0.34], [0.05, 0.05]],    # .357: about the same as the AK
	"finest": [[0.9, 0.9], [0.4, 0.4]],          # the hand cannon
	"shotgun": [[0.25, 1.0], [0.0, 0.3]],        # 12 gauge: more pellets in, more likely
	"elephant": [[1.0, 1.0], [0.3, 1.0]],        # .577: always staggers; every pellet in = always down
	"laser": [[0.03, 0.03], [0.0, 0.0]],         # per 0.1 s tick
	"rpg": [[1.0, 1.0], [0.7, 0.7]],
	"sawbow": [[0.85, 0.85], [0.45, 0.45]],
	"flamer": [[0.05, 0.05], [0.0, 0.0]],        # per 0.1 s tick of fire: never a knockdown from the stream
}


func _init() -> void:
	_init_defs()
	for d in DEFS:
		var im: Array = IMPACT.get(d["model"], [[0.1, 0.1], [0.0, 0.0]])
		d["stagger"] = im[0]
		d["knockdown"] = im[1]
		d["all_pellets_floor"] = d["model"] == "elephant"


func _init_defs() -> void:
	DEFS = [
		_base({"name": "P-17 PISTOL", "model": "pistol", "rpm": 400.0, "dmg": 36.0, "spread": 0.7, "mag": 12, "reserve_max": 120,
			"reload": 1.35, "recoil": Vector3(2.4, 0.9, 1.4), "cam": 1.3, "pos": Vector3(0.108, -0.106, -0.30),
			"rot": Vector3(0.02, 0.16, 0.06),   # turned in a little, so you see the side of the slide
			"ads": Vector3(0.0, -0.053, -0.27), "snd": "pistol", "flash": 0.12, "power": 0.8, "desc": "Standard sidearm. Reliable."}),
		_base({"name": "AR-7 RIFLE", "model": "rifle", "mode": "auto", "rpm": 620.0, "dmg": 30.0, "spread": 1.1, "mag": 30,
			"reserve_max": 300, "reload": 2.1, "recoil": Vector3(1.4, 0.8, 1.1), "cam": 0.85, "force": 5.0,
			"ads": Vector3(0.0, -0.06, -0.2), "tracer": 3, "price": 1000, "desc": "Full-auto service rifle. Cheap, steady, 30 rounds."}),
		_base({"name": "PUMP-12", "model": "shotgun", "rpm": 70.0, "dmg": 19.0, "pellets": 9, "spread": 5.0, "mag": 6,
			"reserve_max": 48, "reload": 2.5, "recoil": Vector3(6.0, 1.6, 3.0), "cam": 4.5, "force": 3.6,
			"pos": Vector3(0.14, -0.135, -0.3), "ads": Vector3(0.0, -0.04, -0.22), "snd": "shotgun", "ammo_cost": 4,
			"flash": 0.26, "power": 1.5, "eject": "pump", "price": 900, "desc": "Nine pellets. Clears doorways."}),
		_base({"name": "M16A1", "model": "m16", "mode": "burst", "rpm": 950.0, "dmg": 36.0, "spread": 0.55, "mag": 30,
			"reserve_max": 300, "reload": 2.2, "recoil": Vector3(0.9, 0.375, 0.6), "cam": 0.6, "force": 5.0,
			"ads": Vector3(0.0, -0.08, -0.2), "snd": "m16", "tracer": 3, "price": 1400, "desc": "3-round burst. Accurate at range."}),
		_base({"name": "AK-12", "model": "ak", "mode": "auto", "rpm": 600.0, "dmg": 44.0, "spread": 1.5, "mag": 30,
			"reserve_max": 300, "reload": 2.4, "recoil": Vector3(2.0, 1.3, 1.5), "cam": 1.3, "force": 6.5,
			"ads": Vector3(0.0, -0.05, -0.2), "snd": "ak", "tracer": 3, "pierce": 1, "flash": 0.22, "power": 1.2,
			"price": 1800, "desc": "Hits hard, kicks hard. Punches through one body."}),
		_base({"name": ".357 REVOLVER", "model": "revolver", "rpm": 150.0, "dmg": 90.0, "spread": 0.5, "mag": 6,
			"reserve_max": 60, "reload": 2.4, "recoil": Vector3(4.5, 1.0, 2.2), "cam": 3.2, "force": 9.0,
			"pos": Vector3(0.105, -0.09, -0.27), "ads": Vector3(0.0, -0.05, -0.27), "snd": "revolver", "ammo_cost": 2,
			"flash": 0.2, "power": 1.4, "eject": "reload", "price": 800, "desc": "Six heavy rounds. Headshot machine."}),
		_base({"name": "THE FINEST", "model": "finest", "rpm": 126.0, "dmg": 337.5, "spread": 0.4, "mag": 5,
			"reserve_max": 30, "reload": 3.3, "recoil": Vector3(11.0, 2.5, 5.0), "cam": 9.0, "force": 26.0,
			"pos": Vector3(0.12, -0.13, -0.36), "ads": Vector3(0.0, -0.068, -0.31), "snd": "finest", "ammo_cost": 6,
			"flash": 0.55, "power": 2.6, "knockback": 0.0, "shake": 1.8, "pierce": 4, "eject": "reload", "price": 3800,
			"desc": "The biggest, finest revolver ever made. .600 Nitro. Goes through four of them."}),
		_base({"name": "ELEPHANT GUN", "model": "elephant", "rpm": 200.0, "dmg": 48.0, "pellets": 11, "spread": 3.6, "mag": 2,
			"reserve_max": 24, "reload": 2.9, "recoil": Vector3(13.0, 3.0, 6.0), "cam": 12.0, "force": 9.0,
			"pos": Vector3(0.14, -0.14, -0.3), "ads": Vector3(0.0, -0.044, -0.24), "snd": "elephant", "ammo_cost": 8,
			"flash": 0.7, "power": 3.2, "knockback": 3.2, "pierce": 1, "eject": "reload", "price": 3200,
			"desc": "Double-barrel .577. Ruinous recoil. It will shove you backwards."}),
		_base({"name": "RPG-7", "model": "rpg", "rpm": 60.0, "dmg": 650.0, "spread": 0.3, "mag": 1, "reserve_max": 8,
			"reload": 3.0, "recoil": Vector3(3.5, 1.0, 1.0), "cam": 3.0, "force": 0.0,
			"pos": Vector3(0.20, -0.20, -0.42), "ads": Vector3(0.0, -0.1, -0.22), "snd": "rpg", "ammo_cost": 25,
			"flash": 0.4, "power": 2.2, "knockback": 0.8, "eject": "none", "price": 4500,
			"desc": "Rocket-propelled grenade. Big radius. Don't fire it at your feet."}),
		_base({"name": "HELIOS LASER", "model": "laser", "mode": "beam", "rpm": 600.0, "dmg": 12.0, "spread": 0.0,
			"mag": 100, "reserve_max": 400, "reload": 2.6, "recoil": Vector3(0.05, 0.05, 0.05), "cam": 0.0, "force": 0.8,
			"ads": Vector3(0.0, -0.07, -0.22), "snd": "", "ammo_cost": 1, "flash": 0.12, "power": 0.0, "eject": "none",
			"price": 5500, "desc": "Continuous beam. Damage every 0.1 s. One cell lasts 10 seconds."}),
		_base({"name": "SAWBLADE CROSSBOW", "model": "sawbow", "rpm": 40.0, "dmg": 420.0, "spread": 0.15, "mag": 1,
			"reserve_max": 16, "reload": 1.5, "recoil": Vector3(4.0, 1.0, 1.5), "cam": 3.0, "force": 16.0,
			"pos": Vector3(0.15, -0.13, -0.28), "ads": Vector3(0.0, -0.085, -0.2), "snd": "r_sawbow_fire", "ammo_cost": 15,
			"flash": 0.05, "power": 1.6, "eject": "none", "price": 0, "hidden": true, "heatless": true,
			"desc": "A big sawblade, spinning flat. Goes through every one of them and ricochets three times. Only the sacrifice box gives it."}),
		_base({"name": "THE BRAZIER", "model": "flamer", "mode": "flame", "rpm": 600.0, "dmg": 75.0, "spread": 0.0,
			"mag": 80, "reserve_max": 320, "reload": 3.2, "recoil": Vector3(0.08, 0.06, 0.06), "cam": 0.08, "force": 1.2,
			"pos": Vector3(0.19, -0.19, -0.44), "rot": Vector3(0.0, 0.12, -0.18), "ads": Vector3(0.0, -0.09, -0.30), "snd": "",
			"ammo_cost": 2, "flash": 0.5, "power": 0.0, "eject": "none", "price": 7500,
			"desc": "A war-relic flamethrower. Three seconds to wake its heart, then it drowns them in fire. Heavy: it slows you while it burns."}),
	]


var mags: Array = []
var reserves: Array = []
var owned: Array = []          # indices into DEFS, in purchase order
var upgrades: Array = []       # per weapon {"grip", "stock", "ammo"}
var cur := 0
var models: Array = []         # per weapon: its viewmodel, or null until it's first needed (see _model)
var _unbuilt := 0              # how many are still null
var sway: Node3D

# springs
var p := Vector3.ZERO
var pv := Vector3.ZERO
var r := Vector3.ZERO
var rv := Vector3.ZERO
var bolt := 0.0
var bolt_v := 0.0
var anchor_r := Vector3.ZERO

var ads := 0.0
var cooldown := 0.0
var reloading := 0.0
var reload_total := 1.0
var reload_slam := false
var reload_style := "mag"
var reload_empty := false     # the gun was run dry: rack the bolt / drop the slide at the end
var reload_ev := {}           # one-shot events already fired in this reload
var shell_plan := 0           # shotgun: shells to load this reload
var shell_done := 0
var _pose_r := Vector3.ZERO   # the gun's reload pose rotation; the left forearm is counter-rotated by it
var bolt_hold := -1.0         # >= 0 forces the bolt/slide to this offset (held back by hand or slide lock)
const SHELL_LEAD := 0.3
const SHELL_PER := 0.42
const SHELL_TAIL := 0.3
const POUCH := Vector3(-0.06, -0.36, 0.1)   # where the left hand goes for fresh ammo (root space, off screen)
var switching := 0.0
const SWITCH_T := 0.46
## The shared carry poses: camera-space offsets added to the gun's anchor (position, m; rotation, euler
## rad), the lowered one (building, a menu, a minigame, mounted), the sprint carry, and the switch's
## holster (the gun going) and draw (the next one coming up). Each turns the gun only as far as the
## forearms, rigid from the hold, can follow: a gun pitched muzzle-down lifts both elbows (they run
## back from the hands), a roll to the left lifts the right one and to the right the left one, so the
## pitch stays small, a roll balances the elbows, and the rest of "lowered" / "drawn from below" is
## carried by the position; whatever an elbow still rises the hang (_hang, HANG_Y) takes at the wrist.
## A gun may give its own as root metas of the same name ("lowered_p", "sprint_r", "draw_p", ...).
## Long guns: lowered at the hip, muzzle down and in across the body, rolled right (the support
## elbow, which can't take a turn at its wrist, down); sprinting swung across the chest; drawn up from
## below the right hip, holstered rolling away to the right.
const POSE := {
	"lowered_p": Vector3(0.02, -0.27, 0.08), "lowered_r": Vector3(-0.2, 0.3, 0.2),
	"sprint_p": Vector3(-0.045, -0.055, 0.035), "sprint_r": Vector3(-0.1, 0.5, 0.12),
	"holster_p": Vector3(0.06, -0.36, 0.1), "holster_r": Vector3(-0.12, -0.2, -0.25),
	"draw_p": Vector3(-0.03, -0.36, 0.12), "draw_r": Vector3(-0.15, 0.25, 0.2),
}
## Handguns (root meta "pistol"): both hands on one short grip whose shooting forearm runs back level
## from it (nothing to spare at that wrist: bent further, the heel of the hand goes into the magazine's
## base): held low, canted in and rolled left (the shooting elbow down) with hardly any pitch; the
## sprint carry turned in, not down; drawn up from low, holstered dropping away rolled to the left.
const POSE_HG := {
	"lowered_p": Vector3(0.0, -0.26, 0.06), "lowered_r": Vector3(-0.1, 0.2, -0.25),
	"sprint_p": Vector3(-0.05, -0.07, 0.03), "sprint_r": Vector3(0.0, 0.45, -0.12),
	"holster_p": Vector3(0.06, -0.36, 0.1), "holster_r": Vector3(0.0, -0.1, -0.3),
	"draw_p": Vector3(-0.03, -0.36, 0.12), "draw_r": Vector3(-0.05, 0.2, -0.25),
}
var _was_floor := true
var _fall_v := 0.0
var _strafe := 0.0
var _surge := 0.0
var _breath_t := 0.0
var _sprint_k := 0.0
var switch_to := -1
var lowered := false
var bob_t := 0.0
var shots := 0
var pump_t := -1.0
var burst_left := 0
var spin_target := 0.0
var fov_kick := 0.0
var muzzle_light: OmniLight3D
var flash_t := 0.0
var flash_total := 0.06
var flash_energy := 0.0
var prev_vel := Vector3.ZERO
var aim_dev := Vector3.ZERO
var shell_mesh: BoxMesh
var shotshell_mesh: BoxMesh      # (made once: it was a new mesh for every shell ejected)
var fill_light: OmniLight3D
var tier_mats := {}
var _shot_hits := {}   # zombie -> pellets of this shot that hit it
var _shot_mark := 0    # this shot's hit marker: 1 hit, 2 a kill, 4 a headshot (one marker and one click per shot, not per pellet)
var _vm_mats := {}
# ---- barrel heat (purely cosmetic): every shot warms the gun, it cools on its own
var heat: Array = []                 # per weapon, 0..1
var heat_smoke: GPUParticles3D
var heat_haze: MeshInstance3D
var _heat_sent := -1.0
# how far back the glow may creep, per gun (short handgun barrels only glow at the muzzle)
const HEAT_LEN := {"pistol": 0.35, "revolver": 0.5, "finest": 0.7, "laser": 0.6, "flamer": 0.9}
var vm_laser_glow: ShaderMaterial
var vm_laser_cell: ShaderMaterial     # the battery's charge window
# laser
var beam_on := false
var beam_tick := 0.0
var beam_mesh: MeshInstance3D
var beam_core: MeshInstance3D
var beam_light: OmniLight3D
var beam_hum: AudioStreamPlayer
var beam_sub: AudioStreamPlayer       # the sub roar layer under the hum (audio/helios_sub.py)
var _beam_sub_tw: Tween = null
# the beam's levels (dB), 50 % louder since Nov 2026 (they were 1.74, 3.74, 1.8): the gains are set so the
# loudness, after the beam's limiters (sfx.gd _beam_bus), is up ~3.5 dB on the hum (+5.76 dB of gain) and the
# stop (+4.0); the start's deep hit is too peaky for that without crushing it: +4.5 dB of gain, ~+2.6 dB louder.
# The hum plays on "Beam" (dry), start and stop on "BeamFx" (the map's reverb), the sub layer on SFX.
const BEAM_HUM_DB := 7.5
const BEAM_START_DB := 8.24
const BEAM_STOP_DB := 5.8
const BEAM_SUB_DB := -3.0            # the sub loop (it fades in over 0.45 s under the start)
const BEAM_SUB_START_DB := -2.0
const BEAM_SUB_STOP_DB := -1.0
var beam_glow := 0.0
var beam_end := Vector3.ZERO
# flamer (THE BRAZIER; the rest of it is in its section below)
const FLAME_CHARGE_T := 3.0      # s of ignition before the flame
const FLAME_VENT_T := 1.5        # s for a full charge to vent away after a release
const FLAME_HOT_T := 1.0         # s after a release from firing in which a re-press relights at once
const FLAME_TICK := 0.1          # damage and fuel tick
const FLAME_REACH := 9.0         # m, the jet's full length
const FLAME_FRONT := 18.0        # m/s: how fast the jet's front reaches out after ignition (0.5 s to full)
const FLAME_R0 := 0.25           # cone radius at the nozzle (m) ...
const FLAME_RK := 0.14           # ... growing this much per m (1.51 m at 9 m)
const FLAME_BODY := 0.35         # a zombie's body radius added to the cone test
const FLAME_FULL := 6.0          # full damage out to here, falling linearly to FLAME_FAR_K at the reach
const FLAME_FAR_K := 0.6
const FLAME_SPLASH_R := 1.6      # where the jet hits a surface: zombies this close to the hit point burn too
const FLAME_SPLASH_K := 0.7      #   at this share of the damage
const FLAME_SLOW := 0.5          # player speed while the flame is out
const FLAME_PUSH := 0.05         # x WALK: the push back when standing still while firing (0.23 m/s)
enum {FL_IDLE, FL_CHARGING, FL_FIRING, FL_HOT, FL_VENTING}
var flame_state := FL_IDLE
var flame_charge := 0.0          # 0..1


func _ready() -> void:
	camera = get_parent()
	sway = Node3D.new()
	add_child(sway)
	sway.scale = Vector3.ONE * VM_SCALE
	fill_light = OmniLight3D.new()
	fill_light.light_color = Color(0.8, 0.75, 0.7)
	fill_light.light_energy = 0.9
	fill_light.omni_range = 1.2
	fill_light.light_cull_mask = VM_LAYER
	fill_light.light_volumetric_fog_energy = 0.0
	add_child(fill_light)
	fill_light.position = Vector3(0.05, 0.25, 0.05)
	shell_mesh = BoxMesh.new()
	shell_mesh.size = Vector3(0.012, 0.012, 0.03)
	shotshell_mesh = BoxMesh.new()
	shotshell_mesh.size = Vector3(0.022, 0.022, 0.06)
	for i in DEFS.size():
		mags.append(DEFS[i]["mag"])
		reserves.append(0)
		upgrades.append({"grip": 0, "stock": 0, "ammo": 0})
		models.append(null)
	_unbuilt = DEFS.size()
	owned = [0]          # you start with the pistol; everything else comes out of the crate
	reserves[0] = 60
	# only the gun in hand is built now (this runs behind the menu): the other eleven cost most of a
	# second of the level's load, and most games never hold most of them (_model, _prebuild_step)
	(_model(cur)["root"] as Node3D).visible = true
	muzzle_light = OmniLight3D.new()
	muzzle_light.light_color = Color(1.0, 0.68, 0.36)
	muzzle_light.omni_range = 22.0
	muzzle_light.omni_attenuation = 0.8
	muzzle_light.shadow_enabled = true
	# the zombies (and teammates) don't cast its shadows: with a crowd in range they were most of the
	# shadow pass, redrawn on every shot (the walls, props and fences still throw theirs)
	muzzle_light.shadow_caster_mask = 0xFFFFF & ~preload("res://scripts/enemy.gd").VIS_LAYER
	muzzle_light.light_volumetric_fog_energy = 0.45
	muzzle_light.visible = false
	add_child(muzzle_light)
	_build_beam()
	_build_flame()
	p = DEFS[cur]["pos"]


func _build_beam() -> void:
	beam_mesh = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1, 1, 1)
	beam_mesh.mesh = bm
	beam_mesh.material_override = Art.beam_mat
	beam_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam_mesh.top_level = true
	beam_mesh.visible = false
	add_child(beam_mesh)
	beam_core = MeshInstance3D.new()
	beam_core.mesh = bm
	beam_core.material_override = Art.beam_core_mat
	beam_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam_core.top_level = true
	beam_core.visible = false
	add_child(beam_core)
	beam_light = OmniLight3D.new()
	beam_light.light_color = Color(0.12, 0.28, 1.0)
	beam_light.omni_range = 5.0
	beam_light.light_energy = 2.5
	beam_light.top_level = true
	beam_light.visible = false
	add_child(beam_light)
	beam_hum = AudioStreamPlayer.new()
	beam_hum.bus = "Beam"
	beam_hum.stream = Sfx.sounds["laser"]
	beam_hum.volume_db = BEAM_HUM_DB     # (+25%, +30%, +50%, then x1.5 again, Nov 2026)
	add_child(beam_hum)
	beam_sub = AudioStreamPlayer.new()
	beam_sub.bus = "SFX"                 # (not through the Beam limiter: it would duck the hum)
	beam_sub.stream = Sfx.sounds.get("helios_sub_loop")
	beam_sub.volume_db = BEAM_SUB_DB
	add_child(beam_sub)


## Swap every material under `n` for a viewmodel variant that always draws in
## front of the world (no more gun barrels poking through walls).
func _vmify(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			_vmify_mesh(c)
		_vmify(c)


func _vmify_mesh(mi: MeshInstance3D) -> void:
	var src: Material = mi.material_override
	if src != null:
		if not _vm_mats.has(src):
			var dup: Material = src.duplicate()
			if dup is ShaderMaterial:
				(dup as ShaderMaterial).set_shader_parameter("viewmodel", true)
				if src == Art.laser_glow_mat:
					vm_laser_glow = dup
				elif src == Art.laser_cell_mat:
					vm_laser_cell = dup
			elif dup is BaseMaterial3D:
				(dup as BaseMaterial3D).no_depth_test = true
				dup.render_priority = 10
			_vm_mats[src] = dup
		mi.material_override = _vm_mats[src]


## Weapon i's first-person model, built the first time anything needs it: hidden, its rest poses
## noted, in viewmodel materials, wearing its upgrades. Guns come into your hands through
## _force_switch, which asks for it first, so models[cur] is always built.
func _model(i: int) -> Dictionary:
	if models[i] != null:
		return models[i]
	var t0 := Time.get_ticks_usec()
	var n0 := sway.get_child_count()
	var m := Models.build(DEFS[i]["model"], sway, true, DEFS[i]["flash"])
	(m["root"] as Node3D).visible = false
	if m["lh"] != null:
		m["lh_rest"] = (m["lh"] as Node3D).transform
	if m["mag"] != null:
		m["mag_rest"] = (m["mag"] as Node3D).transform
	var rh: Node3D = (m["root"] as Node3D).get_meta("rh_node", null)
	m["rh"] = rh
	if rh != null:
		m["rh_rest"] = rh.transform
	# only what this build added (the guns already there wear viewmodel copies: done again, they'd be copied twice)
	for k in range(n0, sway.get_child_count()):
		var c := sway.get_child(k)
		if c is MeshInstance3D:
			_vmify_mesh(c)
		_vmify(c)
	models[i] = m
	_unbuilt -= 1
	var u: Dictionary = upgrades[i]
	if int(u["grip"]) > 0 or int(u["stock"]) > 0:
		refresh_attachments(i)
	else:
		_start_grids(m)
	if m["mag"] != null and mags[i] == 0 and (DEFS[i]["model"] == "rpg" or DEFS[i]["model"] == "sawbow"):
		(m["mag"] as Node3D).visible = false          # (as _restore_mag leaves an unloaded launcher)
	if OS.has_environment("GP_BUILDTIME"):
		print("VIEWMODEL %s built in %.1f ms" % [DEFS[i]["model"], (Time.get_ticks_usec() - t0) / 1000.0])
	return m


## Builds at most one missing viewmodel a frame, before it's needed: the guns you own (the
## --cycle stress test hands them all out at once), the gun picked in an open weapon crate (it
## comes out of the crate 0.9 s after you buy it) and, at the sacrifice box, its crossbow.
## Anything still missing is built on the spot by _force_switch.
func _prebuild_step() -> void:
	if _unbuilt <= 0:
		return
	for i in owned:
		if models[i] == null:
			_model(i)
			return
	var hud = Game.hud
	if hud == null or not is_instance_valid(hud) or not hud.has_method("menu_open") or not hud.menu_open():
		return
	var shop = hud.shop
	var want := -1
	if shop.kind == "weapons":
		want = int(shop.selected)
	elif shop.kind == "sacrifice":
		want = _index_of("sawbow")
	if want >= 0 and want < models.size() and models[want] == null:
		_model(want)


## The contact grids gun m's reload will want for _clear_hand, started on worker threads (the
## reload script's optional `static func clear_parts() -> Array`: part names as _clear_hand takes
## them, "body" for the gun minus its moving items). Called as the gun is built and when its
## attachments change; a part no list names gets its grid on its first _clear_hand instead.
func _start_grids(m: Dictionary) -> void:
	var rs = _reload_script(String((m["root"] as Node3D).get_meta("model", "")))
	var want: Array = rs.clear_parts() if rs != null and rs.has_method("clear_parts") else []
	var nodes := []
	for p in want:
		if String(p) != "body" and m.get(String(p)) is Node3D:
			nodes.append(m[String(p)])
	for p in want:
		if String(p) == "body":
			_body_grid(m, nodes, true)
		elif m.get(String(p)) is Node3D:
			Models.part_grid_start(m[String(p)])


func _index_of(model: String) -> int:
	for i in DEFS.size():
		if DEFS[i]["model"] == model:
			return i
	return -1


# ------------------------------------------------------------ barrel heat

func _build_heat_fx() -> void:
	heat.resize(DEFS.size())
	heat.fill(0.0)
	# faint smoke curling up off a hot muzzle
	heat_smoke = GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 18.0
	pm.initial_velocity_min = 0.12
	pm.initial_velocity_max = 0.3
	pm.gravity = Vector3(0, 0.25, 0)
	pm.damping_min = 0.3
	pm.damping_max = 0.6
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	pm.turbulence_noise_scale = 3.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.35))
	curve.add_point(Vector2(1, 1.6))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	var grad := Gradient.new()
	grad.set_color(0, Color(0.7, 0.7, 0.72, 0.16))
	grad.set_color(grad.get_point_count() - 1, Color(0.6, 0.6, 0.62, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	heat_smoke.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.vertex_color_use_as_albedo = true
	sm.albedo_texture = Art.tex["soft"]
	sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	q.material = sm
	heat_smoke.draw_pass_1 = q
	if OS.has_environment("GP_FXLOG"):
		grad.set_color(0, Color(3, 0, 0, 1))
		q.size = Vector2(0.4, 0.4)
	heat_smoke.amount = 28
	heat_smoke.lifetime = 1.6
	heat_smoke.local_coords = false
	heat_smoke.emitting = false
	heat_smoke.visibility_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
	add_child(heat_smoke)
	heat_smoke.top_level = true
	# and the air above it shimmering
	heat_haze = MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(1, 1)
	heat_haze.mesh = hq
	var hm := ShaderMaterial.new()
	hm.shader = load("res://shaders/heat_haze.gdshader")
	heat_haze.material_override = hm
	heat_haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	heat_haze.visible = false
	add_child(heat_haze)
	heat_haze.top_level = true


## The first-person materials that can glow: bare metal only. Wood, polymer,
## gloves, skin and cloth near the muzzle stay as they are.
var _heat_list: Array = []
var _heat_count := -1


func _heat_mats() -> Array:
	if _heat_count != _vm_mats.size():
		_heat_count = _vm_mats.size()
		_heat_list.clear()
		var metal_tex := []
		for k in ["blued", "parkerized", "stainless", "chrome", "metal", "gunmetal"]:
			if Art.tex.has(k):
				metal_tex.append(Art.tex[k])
		for mat in _vm_mats.values():
			if mat is ShaderMaterial and metal_tex.has((mat as ShaderMaterial).get_shader_parameter("albedo_tex")):
				_heat_list.append(mat)
	return _heat_list


func _heat_tick(delta: float) -> void:
	if heat.is_empty():
		_build_heat_fx()
	for i in heat.size():
		var h: float = heat[i]
		if h > 0.0:
			heat[i] = maxf(h - delta * (0.05 + 0.1 * h), 0.0)    # cools in about 8 s from glowing hot
	var hc: float = heat[cur] if switching <= 0.0 else 0.0
	var m: Dictionary = models[cur]
	var mz: Node3D = m["muzzle"]
	var fwd: Vector3 = (-mz.global_basis.z).normalized()
	var mp: Vector3 = mz.global_position
	# the glow, on the first-person gun's materials (only one gun is ever in hand)
	if hc > 0.002 or _heat_sent != 0.0:
		var hp := Vector4(mp.x, mp.y, mp.z, hc)
		var gl: float = HEAT_LEN.get(DEFS[cur]["model"], 1.0)
		var ha := Vector4(fwd.x, fwd.y, fwd.z, (0.04 + 0.09 * hc) * gl)     # hotter: the glow creeps further back
		for mat in _heat_mats():
			(mat as ShaderMaterial).set_shader_parameter("heat_pt", hp)
			(mat as ShaderMaterial).set_shader_parameter("heat_axis", ha)
		_heat_sent = hc
	# smoke from the muzzle once it's warm
	heat_smoke.global_position = mp
	var _was := heat_smoke.emitting
	heat_smoke.emitting = hc > 0.18 and not DEFS[cur]["model"] == "laser"
	if OS.has_environment("GP_FXLOG") and _was != heat_smoke.emitting:
		print("HEATSMOKE emitting=%s at %s" % [heat_smoke.emitting, str(mp.snapped(Vector3.ONE*0.01))])
	heat_smoke.amount_ratio = clampf((hc - 0.1) * 1.3, 0.05, 1.0)
	# haze just above the muzzle
	heat_haze.visible = hc > 0.15 and DEFS[cur]["mode"] != "flame"     # (it reads the screen: it would blot out the fire)
	if heat_haze.visible:
		heat_haze.global_position = mp - fwd * 0.03 + Vector3.UP * 0.07
		heat_haze.scale = Vector3(0.11, 0.16, 1.0) * (0.8 + 0.4 * hc)
		(heat_haze.material_override as ShaderMaterial).set_shader_parameter("heat", clampf((hc - 0.1) * 1.4, 0.0, 1.0))


# ------------------------------------------------------------ arsenal / upgrades

const MAX_WEAPONS := 3          # you can only carry three guns (the pistol counts)
# what's been given to the sacrifice box toward its gift (two guns worth 10,000 or more each)
var offered_count := 0
var offered_value := 0


func is_owned(i: int) -> bool:
	return owned.has(i)


func hands_full() -> bool:
	return owned.size() >= MAX_WEAPONS


## What a gun has cost you: its price plus every grip, stock and bullet upgrade.
func total_value(i: int) -> int:
	var v := int(DEFS[i]["price"])
	var u: Dictionary = upgrades[i]
	for k in int(u["grip"]):
		v += int(GRIP_COST[k])
	for k in int(u["stock"]):
		v += int(STOCK_COST[k])
	for k in range(1, int(u["ammo"]) + 1):
		v += int(TIERS[k]["cost"])
	return v


## Give up a gun for good (the sacrifice box): it and its upgrades are gone.
func sacrifice(i: int) -> void:
	if not owned.has(i) or owned.size() <= 1:
		return
	owned.erase(i)
	upgrades[i] = {"grip": 0, "stock": 0, "ammo": 0}
	refresh_attachments(i)
	mags[i] = 0
	reserves[i] = 0
	if cur == i:
		_beam_stop()
		_flame_abort()
		reloading = 0.0
		_force_switch(owned[0])


func tier(i: int = -1) -> Dictionary:
	return TIERS[upgrades[cur if i < 0 else i]["ammo"]]


func dmg_mult(i: int) -> float:
	return float(TIERS[upgrades[i]["ammo"]]["mult"])


func recoil_mult(i: int) -> float:
	return 1.0 - GRIP_RECOIL * int(upgrades[i]["grip"])


func ads_speed(i: int) -> float:
	return 5.5 * (1.0 + STOCK_ADS * int(upgrades[i]["stock"]))


func give(i: int) -> void:
	if not owned.has(i):
		owned.append(i)
	reserves[i] = DEFS[i]["reserve_max"]
	mags[i] = DEFS[i]["mag"]
	_reload_script(DEFS[i]["model"])    # load its reload now, not mid-fight on the first one (~60 ms here)
	_force_switch(i)


func refill(i: int) -> void:
	reserves[i] = DEFS[i]["reserve_max"]


func upgrade(i: int, kind: String) -> void:
	upgrades[i][kind] = int(upgrades[i][kind]) + 1
	refresh_attachments(i)


## Rebuilds the visible grip / stock attachment meshes on weapon i (Models.ATTACH: how each gun
## takes them), and fits the support hand to them: on a vertical foregrip it holds the grip (its
## baked "vfg<level>" hold becomes the hand's hold and m["lh_rest"] its rest; m["lh_main"] keeps
## the hold without one); a hand stop or an unheld post leaves the hold as it is.
func refresh_attachments(i: int, m: Dictionary = {}) -> void:
	if m.is_empty():
		if models[i] == null:
			return          # not built yet: _model() puts them on when it is
		m = models[i]
	var spec: Dictionary = Models.attach_spec(DEFS[i]["model"])
	var gm: Node3D = m["grip_mount"]
	var sm: Node3D = m["stock_mount"]
	# a hand stop rides on its part (a pump gun's pump, a double rifle's fore-end)
	if spec["grip"] == "stop" and spec.has("on") and m.get(spec["on"]) is Node3D and gm.get_parent() != m[spec["on"]]:
		gm.get_parent().remove_child(gm)
		(m[spec["on"]] as Node3D).add_child(gm)
		gm.transform = Transform3D(Basis(), spec["at"])
	for c in gm.get_children() + sm.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	var g := int(upgrades[i]["grip"])
	var s := int(upgrades[i]["stock"])
	Models.grip_parts(gm, g, spec["grip"])
	Models.stock_parts(sm, s, spec["stock"])
	if m == models[i]:
		_vmify(gm)
		_vmify(sm)
	_fit_support(m, g, spec)
	# (the grids of the parts they hang on are stale now)
	Models.part_grid_drop(gm, m["root"])
	Models.part_grid_drop(sm, m["root"])
	_start_grids(m)


## The support hand on its hold for the grip fitted (see refresh_attachments).
func _fit_support(m: Dictionary, g: int, spec: Dictionary) -> void:
	var lh: Node3D = m.get("lh")
	var sk := _skel(lh)
	if sk == null or not m.has("lh_rest"):
		return
	if not m.has("lh_main"):
		m["lh_main"] = m["lh_rest"]
	var name := "vfg%d" % g if spec["grip"] == "vfg" and g > 0 else ""
	if name != "" and not Models.has_hold(sk, name):
		name = ""
	if String(sk.get_meta("hold_name", "")) == name and m.has("lh_fit"):
		return
	m["lh_fit"] = true
	Models.use_hold(sk, name)
	sk.set_meta("wrist_turn", Quaternion.IDENTITY)
	lh.set_meta("open_w", 0.0)
	if name == "":
		m["lh_rest"] = m["lh_main"]
	else:
		var gm: Node3D = m["grip_mount"]
		var gx := gm.transform
		var n: Node = gm.get_parent()
		while n != null and n != m["root"]:
			gx = (n as Node3D).transform * gx
			n = n.get_parent()
		m["lh_rest"] = Models.hold_node_xf(lh, gx, name)
	lh.transform = m["lh_rest"]
	for k in ["fl_frame"]:
		if lh.has_meta(k):
			lh.remove_meta(k)


func _tier_tracer(t: Dictionary) -> Material:
	var key: String = t["name"]
	if tier_mats.has(key):
		return tier_mats[key]
	var c: Color = t["col"]
	var g: Color = t["glow"]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true
	m.albedo_color = Color(1.25, 0.95, 0.5) if key == "LEAD" else (g * 1.6 if key == "URANIUM" else c * 1.1)
	if key == "GOLD":
		m.albedo_color = Color(1.9, 1.3, 0.3)          # gilded rounds: a warm golden streak
	elif key == "DIAMOND":
		m.albedo_color = Color(2.0, 2.05, 2.2)         # diamond rounds: a white-hot line that glitters
	tier_mats[key] = m
	return m


# ------------------------------------------------------------ external kicks

func add_sway(rel: Vector2) -> void:
	var m := lerpf(1.0, 0.3, ads) * (1.0 - 0.12 * int(upgrades[cur]["stock"]))
	rv += Vector3(rel.y * 0.006, rel.x * 0.006, -rel.x * 0.004) * m
	pv += Vector3(-rel.x * 0.00025, rel.y * 0.00025, 0) * m


func add_land(v: float) -> void:
	pv.y -= v * 0.06
	rv.x -= v * 0.25


func add_jump() -> void:
	pv.y -= 0.25
	rv.x += 0.6


## One of the shared carry poses (POSE), or the gun's own (its root meta of that name).
func _pose(m: Dictionary, k: String) -> Vector3:
	var root: Node3D = m.get("root")
	if root == null:
		return POSE[k]
	return root.get_meta(k, POSE_HG[k] if root.get_meta("pistol", false) else POSE[k])


func set_lowered(b: bool) -> void:
	lowered = b
	if b:
		reloading = 0.0
		_reset_reload_parts(models[cur])
		_restore_mag()
		_beam_stop()
		_flame_abort()


func busy() -> bool:
	return reloading > 0.0 or switching > 0.0


# ------------------------------------------------------------ main loop

func _process(delta: float) -> void:
	if not Game.hitch_on:
		_timed_process(delta)
		return
	var t0 := Time.get_ticks_usec()
	_timed_process(delta)
	Game.pa("rig", Time.get_ticks_usec() - t0)


func _timed_process(delta: float) -> void:
	_heat_tick(delta)
	if get_tree().paused:
		_beam_stop()
		_flame_abort(true)
		return
	_prebuild_step()
	var d: Dictionary = DEFS[cur]
	var m: Dictionary = models[cur]
	cooldown -= delta
	_update_flash(delta, m)
	if d["model"] == "sawbow":
		SawGun.wear_tier(m, int(upgrades[cur]["ammo"]))    # the blade on it (and its reload's) in its rounds' finish

	var can: bool = player.can_shoot()
	ads = 0.0  # no aim-down-sights in this game: you hip-fire and fight the wobble
	fov_kick = move_toward(fov_kick, 0.0, delta * 30.0)
	camera.fov = lerpf(75.0, 56.0, ads) + fov_kick

	# ---- spring anchors
	var ads_p: Vector3 = d["ads"]
	ads_p.y *= VM_SCALE
	var anchor_p: Vector3 = (d["pos"] as Vector3).lerp(ads_p, ads)
	var ar: Vector3 = d["rot"]
	var hv: Vector3 = player.velocity * Vector3(1, 0, 1)
	var spd := hv.length()
	var grounded: bool = player.is_on_floor()
	if grounded:
		bob_t += delta * spd * 1.55
	# landing: the gun drops with the body and springs back (harder the faster you fell)
	if grounded and not _was_floor:
		pv += Vector3(0.0, -clampf(-_fall_v * 0.09, 0.15, 1.1), 0.05)
		rv += Vector3(-clampf(-_fall_v * 0.06, 0.1, 0.6), 0.0, 0.0)
	elif not grounded and _was_floor and player.velocity.y > 1.0:
		pv += Vector3(0.0, 0.25, 0.0)              # a jump lifts it a touch
	_was_floor = grounded
	_fall_v = player.velocity.y
	var bob := clampf(spd / 5.0, 0.0, 1.5) * (1.0 - ads * 0.85)
	# the walk: a figure of eight, the gun dipping on each footfall, rolling with the stride
	var step := sin(bob_t)
	var fall := -absf(cos(bob_t))
	anchor_p += Vector3(step * 0.011, fall * 0.015 + sin(bob_t * 2.0) * 0.002, 0.0) * bob
	ar += Vector3(-fall * 0.014, step * 0.014, step * 0.026) * bob
	# leaning into a strafe, and back a little when backing up
	var vl_cam: Vector3 = camera.global_basis.inverse() * player.velocity
	_strafe = lerpf(_strafe, clampf(vl_cam.x / 5.0, -1.0, 1.0), 1.0 - exp(-6.0 * delta))
	_surge = lerpf(_surge, clampf(-vl_cam.z / 5.0, -1.0, 1.0), 1.0 - exp(-6.0 * delta))
	ar += Vector3(0.0, 0.0, -_strafe * 0.08)
	anchor_p += Vector3(-_strafe * 0.008, 0.0, -_surge * 0.006)
	# standing still: slow breathing, a faint drift
	_breath_t += delta
	var still := 1.0 - clampf(bob * 1.5, 0.0, 1.0)
	anchor_p += Vector3(sin(_breath_t * 0.9) * 0.0016, sin(_breath_t * 1.7) * 0.0018, 0.0) * still
	ar += Vector3(sin(_breath_t * 1.7 + 0.6) * 0.006, sin(_breath_t * 0.9) * 0.004, 0.0) * still
	# sprinting: blended in and out, and the gun runs with you (swung low across the body, pumping with the stride)
	_sprint_k = move_toward(_sprint_k, 1.0 if player.sprinting else 0.0, delta * 5.0)
	if _sprint_k > 0.0:
		var sk := _sprint_k * _sprint_k * (3.0 - 2.0 * _sprint_k)
		var run := sin(bob_t)
		# (a gun may give its own sprint carry, root metas "sprint_p" / "sprint_r")
		var s_p := _pose(m, "sprint_p")
		var s_r := _pose(m, "sprint_r")
		anchor_p += (s_p + Vector3(run * 0.022, -absf(cos(bob_t)) * 0.03, 0.0)) * sk
		ar += (s_r + Vector3(absf(cos(bob_t)) * 0.06, run * 0.07, run * 0.1)) * sk
	anchor_p += _fl_push_p          # the flamer's roar shoves the gun back into you
	bolt_hold = -1.0
	if reloading > 0.0:
		var pose: Array = _reload_anim(m, d, delta)
		anchor_p += pose[0]
		ar += pose[1]
	if switching > 0.0:
		# holster then draw: the gun drops away rolling out to the right, the next one
		# swings up from below with its muzzle low and settles with a small overshoot
		if switching > SWITCH_T * 0.5:
			var u := 1.0 - (switching - SWITCH_T * 0.5) / (SWITCH_T * 0.5)
			var e := u * u
			anchor_p += _pose(m, "holster_p") * e
			ar += _pose(m, "holster_r") * e
		else:
			var u := 1.0 - switching / (SWITCH_T * 0.5)
			var c1 := 1.7
			var e := 1.0 + (c1 + 1.0) * pow(u - 1.0, 3.0) + c1 * pow(u - 1.0, 2.0)   # ease out with an overshoot
			anchor_p += _pose(m, "draw_p") * (1.0 - e)
			ar += _pose(m, "draw_r") * (1.0 - e)
	elif lowered or player.mounted != null or player.in_minigame or player.in_menu:
		anchor_p += _pose(m, "lowered_p")
		ar += _pose(m, "lowered_r")
	anchor_r = ar

	# ---- inertia from body acceleration (in camera space)
	if OS.has_environment("GP_DETDBG") and absf(camera.global_basis.determinant()) < 1e-6:
		var chain := ""
		var n: Node = camera
		while n != null and n is Node3D:
			chain += "%s s=%s det=%.3f | " % [n.name, str((n as Node3D).scale), (n as Node3D).basis.determinant()]
			n = n.get_parent()
		print("DETDBG ", chain, " dead=", player.get("dead"), " downed=", player.get("downed"))
	var vl: Vector3 = camera.global_basis.inverse() * player.velocity
	var acc := ((vl - prev_vel) / maxf(delta, 0.001)).clamp(Vector3(-40, -40, -40), Vector3(40, 40, 40))
	prev_vel = vl
	pv -= acc * 0.0012
	rv += Vector3(acc.y * 0.002, -acc.x * 0.002, acc.x * 0.004)

	# ---- integrate springs
	var kp := lerpf(150.0, 260.0, ads)
	var cp := lerpf(12.0, 22.0, ads)
	var steady := 1.0 + 0.18 * int(upgrades[cur]["stock"])  # stock upgrade: faster recoil recovery
	var kr := 130.0 * steady
	var cr := 8.5 * sqrt(steady)
	var h := delta / 3.0
	for i in 3:
		pv += (-(p - anchor_p) * kp - pv * cp) * h
		p += pv * h
		rv += (-(r - anchor_r) * kr - rv * cr) * h
		r += rv * h
	r = r.clamp(Vector3(-1.6, -1.6, -1.6), Vector3(1.6, 1.6, 1.6))
	sway.position = p
	sway.rotation = r
	aim_dev = r - anchor_r
	if reloading <= 0.0:
		_hold_hang(m, delta)
	bolt_v += (-bolt * 500.0 - bolt_v * 28.0) * delta
	bolt = clampf(bolt + bolt_v * delta, 0.0, 0.07)
	var bn: Node3D = m["bolt"]
	if m["slide_lock"] and mags[cur] == 0 and reloading <= 0.0 and switching <= 0.0:
		bolt_hold = 0.055   # slide locks back on an empty mag
	if reloading <= 0.0:
		# a gun with a visible bolt-lock lever / top round shows them as the mag stands
		if m.get("bolt_lock") != null and m.get("lock_up") != null:
			(m["bolt_lock"] as Node3D).rotation.x = float(m["lock_up"]) if (m["slide_lock"] and mags[cur] == 0) else 0.0
		if m.get("mag_round") != null:
			(m["mag_round"] as Node3D).visible = mags[cur] > 0
	if bolt_hold >= 0.0:
		bolt = bolt_hold
		bolt_v = 0.0
	if m["break"]:
		if reloading <= 0.0:
			bn.rotation.x = lerpf(bn.rotation.x, 0.0, 1.0 - exp(-14.0 * delta))
	else:
		bn.position = (m["bolt_rest"] as Vector3) + Vector3(0, 0, bolt)
	if m["spin"] != null:
		var sp: Node3D = m["spin"]
		sp.rotation.z = lerp_angle(sp.rotation.z, spin_target, 1.0 - exp(-20.0 * delta))
	if m["glow"].size() > 0:
		beam_glow = move_toward(beam_glow, 1.0 if beam_on else 0.0, delta * 6.0)
		if DEFS[cur]["model"] == "laser":
			_beam_palette()
		if vm_laser_cell and DEFS[cur]["model"] == "laser":
			# the battery glows with its charge: bright when full, dimming as it drains
			# (a fresh one coming in during the reload is full)
			var charge := 1.0 if reloading > 0.0 else float(mags[cur]) / float(DEFS[cur]["mag"])
			vm_laser_cell.set_shader_parameter("emission_energy", 0.04 + 1.4 * charge * charge)
		if vm_laser_glow:
			vm_laser_glow.set_shader_parameter("emission_energy", 1.0 + beam_glow * 3.0 + sin(Time.get_ticks_msec() * 0.02) * 0.3 * beam_glow)

	# ---- timers
	if switching > 0.0:
		var prev_s := switching
		switching -= delta
		if prev_s > SWITCH_T * 0.5 and switching <= SWITCH_T * 0.5:
			(models[cur]["root"] as Node3D).visible = false
			(models[cur]["flash"] as Node3D).visible = false
			cur = switch_to
			(models[cur]["root"] as Node3D).visible = true
			_hold_hang(models[cur], 0.0)       # (its forearms as the rule has them from its first frame in view)
			Sfx.play("click", -6.0)
	if reloading > 0.0:
		reloading -= delta
		if reloading <= 0.0:
			_finish_reload()
	if pump_t > 0.0:
		pump_t -= delta
		if pump_t <= 0.0:
			bolt_v += 3.5
			rv += Vector3(0.6, 0.2, 0.5)
			if d["model"] == "shotgun":
				_rsnd("pump", -1.0)
			else:
				Sfx.play("pump", -3.0)
			if not reload_empty:
				_eject_shell(m)
			reload_empty = false

	# ---- input
	var mode: String = d["mode"]
	var firing := false
	if can and not lowered:
		match mode:
			"auto":
				if Input.is_action_pressed("fire"):
					try_fire()
			"burst":
				if Input.is_action_just_pressed("fire") and burst_left <= 0 and cooldown <= 0.0:
					burst_left = int(d["burst"])
				if burst_left > 0:
					try_fire()
			"beam", "flame":
				firing = Input.is_action_pressed("fire") and not busy() and not player.sprinting
			_:
				if Input.is_action_just_pressed("fire"):
					try_fire()
		if Input.is_action_just_pressed("reload"):
			start_reload()
	_beam_update(delta, firing and mode == "beam")
	_flame_update(delta, firing and mode == "flame", can and not lowered)
	if _fl_log and flame_fx != null and ((loop_player.playing and flame_state != FL_FIRING) or (ign_player.playing and not _fl_ign_out and flame_state != FL_CHARGING and flame_state != FL_FIRING) \
			or (rumble_player.playing and not _fl_rumble_out and flame_state != FL_HOT and flame_state != FL_VENTING)):
		print("FLAME STUCK loop=%s ign=%s roar=%s state=%s gun=%s" % [loop_player.playing, ign_player.playing, rumble_player.playing, FL_NAMES[flame_state], DEFS[cur]["model"]])     # debug: a sound left playing
	_update_hud()


func aim_basis() -> Basis:
	return camera.global_basis * Basis.from_euler(Vector3(aim_dev.x, aim_dev.y, 0.0) * 0.8)


func _update_hud() -> void:
	if Game.hud == null:
		return
	var d: Dictionary = DEFS[cur]
	var cam_pos := camera.global_position
	var aim_pt := cam_pos + aim_basis() * Vector3.FORWARD * 25.0
	var sp := Vector2(-1, -1)
	if not camera.is_position_behind(aim_pt):
		sp = camera.unproject_position(aim_pt) * Game.VIEW_SHRINK
	var spread_px: float = float(d["spread"]) * lerpf(1.0, 0.35, ads) * (1.0 + clampf(player.velocity.length() / 5.0, 0.0, 1.0)) * 7.0 + 4.0
	Game.hud.set_crosshair(sp, spread_px, ads > 0.7 or player.sprinting or lowered or busy())
	var mt = player.mounted
	if mt != null and is_instance_valid(mt):
		Game.hud.set_ammo(mt.display_name.to_upper(), mt.ammo, mt.ammo_max, false)
	else:
		var tn: String = tier()["name"]
		var label: String = d["name"] + ("" if tn == "LEAD" else "  [" + tn + "]")
		Game.hud.set_ammo(label, mags[cur], reserves[cur], reloading > 0.0)
	if not is_flamer() and _fl_charge_sent != 0.0 and Game.hud.has_method("set_charge"):
		_fl_charge_sent = 0.0
		Game.hud.set_charge(0.0, 0)


# ------------------------------------------------------------ firing

func try_fire() -> void:
	if reloading > 0.0 and reload_style == "shell" and mags[cur] > 0 and switching <= 0.0:
		_end_reload()   # stop loading and fire on the same press (unless it has to rack first)
		cooldown = minf(cooldown, 0.0)
	if cooldown > 0.0 or busy() or player.sprinting or pump_t > 0.0:
		return
	var d: Dictionary = DEFS[cur]
	if mags[cur] <= 0:
		burst_left = 0
		cooldown = 0.25
		Sfx.play("empty")
		if reserves[cur] > 0:
			start_reload()
		return
	mags[cur] -= 1
	cooldown = 60.0 / float(d["rpm"])
	if d["mode"] == "burst":
		burst_left -= 1
		if burst_left <= 0:
			cooldown = 0.3
	shots += 1
	_fire_shot(d, models[cur])


## How much one shot warms a gun: slow, heavy guns a lot per shot, fast ones a little.
func _heat_gain(d: Dictionary) -> float:
	if d.get("heatless", false):
		return 0.0
	return clampf(60.0 / float(d["rpm"]) * 0.25 + 0.015 * float(d.get("power", 1.0)), 0.03, 0.3)


func _fire_shot(d: Dictionary, m: Dictionary) -> void:
	heat[cur] = minf(float(heat[cur]) + _heat_gain(d), 1.0)
	var base_b := aim_basis()
	var moving := clampf(Vector2(player.velocity.x, player.velocity.z).length() / 5.0, 0.0, 1.0)
	var spread := deg_to_rad(float(d["spread"])) * lerpf(1.0, 0.35, ads) * (1.0 + moving * 0.8) * (1.0 if player.is_on_floor() else 1.8)
	if int(d["pellets"]) > 1:
		spread = deg_to_rad(float(d["spread"])) * lerpf(1.0, 0.75, ads)
	var from := camera.global_position
	var muzzle_pos: Vector3 = (m["muzzle"] as Node3D).global_position
	var t := tier()
	var uranium: bool = t["name"] == "URANIUM"
	var fancy: bool = t["name"] == "GOLD" or t["name"] == "DIAMOND"     # every round shows its colour
	var dmg := float(d["dmg"]) * dmg_mult(cur)
	var ends: Array = []
	if d["model"] == "sawbow":
		var sdir := (base_b * Vector3(0, 0, -1)).normalized()
		Net.spawn_projectile("sawbow", muzzle_pos, sdir * 42.0 + player.velocity * 0.4, dmg, int(upgrades[cur]["ammo"]))
		(m["mag"] as Node3D).visible = false
	elif d["model"] == "rpg":
		var dir := (base_b * Vector3(0, 0, -1)).normalized()
		Net.spawn_projectile("rpg", muzzle_pos, dir * 38.0 + player.velocity * 0.5, dmg, int(upgrades[cur]["ammo"]))
		(m["mag"] as Node3D).visible = false
		if m.get("hammer") != null:
			(m["hammer"] as Node3D).rotation.x = 0.0      # the hammer falls (the reload cocks it again)
		var bb: Node3D = m["backblast"]
		Fx.particles(bb.global_position, camera.global_basis.z, Color(0.5, 0.48, 0.45, 0.6), 16, 6.0, 30.0, 1.4, 0.35, 0.2)
		Fx.particles(bb.global_position, camera.global_basis.z, Color(2.0, 1.0, 0.3), 14, 9.0, 25.0, 0.25, 0.18, 0.0, true)
	else:
		_shot_hits = {}
		_shot_mark = 0
		for i in int(d["pellets"]):
			var a := randf() * TAU
			var rr := sqrt(randf()) * spread
			var dir := (base_b * Vector3(cos(a) * rr, sin(a) * rr, -1.0)).normalized()
			var end := _hitscan(from, dir, dmg, float(d["force"]), int(d["pierce"]), t)
			if ends.size() < 6:
				ends.append(end)
			var tr := int(d["tracer"])
			if uranium or fancy or (tr > 0 and shots % tr == 0) or (int(d["pellets"]) > 1 and i % 3 == 0):
				Fx.tracer(muzzle_pos, end, 0.02 if (uranium or fancy) else 0.015, _tier_tracer(t))
				if t["name"] == "DIAMOND":
					Fx.glitter(muzzle_pos, end)
		if _shot_mark != 0 and Game.hud:
			Game.hud.hitmarker((_shot_mark & 2) != 0, (_shot_mark & 4) != 0)
	_resolve_impacts(d, (base_b * Vector3(0, 0, -1)).normalized())
	# --- recoil: kick the spring (bouncy) and the camera
	var rc: Vector3 = d["recoil"]
	var km := lerpf(1.0, 0.55, ads) * recoil_mult(cur)
	rv += Vector3(rc.x * randf_range(0.8, 1.2), randf_range(-1.0, 1.0) * rc.y, randf_range(-1.0, 1.0) * rc.z) * km
	pv += Vector3(randf_range(-0.06, 0.06), 0.1, rc.x * 0.4) * km
	var cam_k := km * (1.0 - 0.1 * int(upgrades[cur]["stock"]))
	player.add_recoil(float(d["cam"]) * cam_k, randf_range(-0.5, 0.5) * float(d["cam"]) * cam_k)
	if Game.hud:
		Game.hud.gun_kick(float(d["cam"]) * cam_k * 0.45 + rc.x * 0.12)
	var kb := float(d["knockback"])
	if kb > 0.0:
		var back := camera.global_basis.z
		back.y = maxf(back.y, 0.0) * 0.3
		player.add_knockback(back.normalized() * kb + Vector3.UP * kb * 0.12)
	var power := float(d["power"])
	# every shot jolts the view a little, more for bigger calibres; each grip and
	# stock upgrade level softens it a bit (about 8% less tilt per level)
	var steady_k := (1.0 - 0.04 * int(upgrades[cur]["grip"])) * (1.0 - 0.04 * int(upgrades[cur]["stock"]))
	player.shot_shake((0.16 + 0.17 * power) * steady_k * float(d.get("shake", 1.0)))
	match d["eject"]:
		"brass":
			bolt_v += 4.0
			_eject_shell(m)
		"pump":
			pump_t = 0.32
		_:
			bolt_v += 3.0
	if m["spin"] != null:
		spin_target += TAU / float(d["mag"])
	if d["model"] != "sawbow":
		_muzzle_flash(d, m, muzzle_pos)
	if d["model"] != "rpg" and d["model"] != "sawbow":
		Net.fire_fx(d["snd"], muzzle_pos, ends, int(upgrades[cur]["ammo"]))
		if not Net.is_client():
			Net.shots_at_shades(from, ends)
	if d["snd"] != "":
		Sfx.play(d["snd"], 0.0 if power < 2.0 else 3.0, 0.07)


## The visceral part: a randomized flash shape that decays over two frames,
## sparks, a smoke wisp, a light placed just ahead of the barrel so it lights
## the room (not your eyeballs), and a small FOV punch.
func _muzzle_flash(d: Dictionary, m: Dictionary, muzzle_pos: Vector3) -> void:
	var power := float(d["power"])
	if power <= 0.0:
		return
	var f: Node3D = m["flash"]
	f.visible = true
	f.rotation.z = randf() * TAU
	f.scale = Vector3.ONE * randf_range(0.95, 1.5)
	for c in f.get_children():
		var mi: MeshInstance3D = c
		if mi.name.begins_with("petal"):
			mi.visible = randf() < 0.85
			mi.scale = Vector3(randf_range(0.7, 1.2), randf_range(0.6, 1.5), 1.0)
		else:
			mi.rotation.z = randf() * TAU
			mi.material_override = Art.flash_mats.pick_random()
	flash_total = 0.035 + 0.012 * power
	flash_t = flash_total
	flash_energy = randf_range(4.2, 5.6) * sqrt(power)
	var fwd := -camera.global_basis.z
	# place the light just ahead of the barrel, but always on our side of any wall
	var cam_pos := camera.global_position
	var want_pos := muzzle_pos + fwd * 0.7
	var lpos := want_pos
	var wall := Game.raycast(cam_pos, want_pos + fwd * 0.2, Game.L_WORLD | Game.L_BUILD, [player.get_rid()])
	if not wall.is_empty():
		var dirw := (want_pos - cam_pos).normalized()
		lpos = cam_pos + dirw * maxf(cam_pos.distance_to(wall.position) - 0.2, 0.05)
	muzzle_light.global_position = lpos
	muzzle_light.omni_range = 18.0 + power * 5.0      # it lights up the room around you
	muzzle_light.light_energy = flash_energy
	muzzle_light.visible = true
	fov_kick = minf(fov_kick + 0.6 * power, 6.0)
	# sparks & embers
	var spark_n := int(3 + power * 3)
	Fx.particles(muzzle_pos, fwd + Vector3(randf_range(-0.2, 0.2), randf_range(-0.1, 0.25), 0), Color(2.0, 1.3, 0.5), spark_n, 7.0 + power * 2.0, 22.0, 0.14, 0.02, -6.0, true)
	if power >= 1.4:
		Fx.particles(muzzle_pos + fwd * 0.15, fwd, Color(1.0, 0.5, 0.15), int(power * 5), 4.0 + power, 40.0, 0.12 + power * 0.03, 0.09 * power, 0.0, true)
		Fx.particles(muzzle_pos, fwd + Vector3.UP * 0.3, Color(1.5, 0.5, 0.1), int(power * 2), 2.0, 60.0, 0.9, 0.02, -2.5, true)
	# smoke wisp
	Fx.particles(muzzle_pos + fwd * 0.05, fwd * 0.3 + Vector3.UP, Color(0.18, 0.17, 0.16, 0.22 + 0.05 * power), int(1 + power), 0.5 + power * 0.3, 35.0, 0.9 + power * 0.3, 0.05 + 0.05 * power, 0.25)


func _update_flash(delta: float, m: Dictionary) -> void:
	if flash_t <= 0.0:
		return
	flash_t -= delta
	var f: Node3D = m["flash"]
	var k := flash_t / flash_total
	if flash_t <= 0.0:
		muzzle_light.visible = false
		f.visible = false
		return
	# second half: the flash collapses and the light gutters
	if k < 0.5:
		f.scale = f.scale * 0.8
		muzzle_light.light_energy = flash_energy * 0.35
	else:
		muzzle_light.light_energy = flash_energy


func _hitscan(from: Vector3, dir: Vector3, dmg: float, force: float, pierce: int, t: Dictionary) -> Vector3:
	var to := from + dir * 150.0
	var exclude: Array = [player.get_rid()]
	var pos := to
	var uranium: bool = t["name"] == "URANIUM"
	var gun: String = DEFS[cur]["model"]     # its impact smoke's calibre (Fx.SMOKE_CAL)
	for n in pierce + 1:
		var hit := Game.raycast(from, to, Game.L_WORLD | Game.L_ENEMY | Game.L_BUILD | Game.L_DEBRIS, exclude)
		if hit.is_empty():
			return pos if n > 0 else to
		var c = hit.collider
		pos = hit.position
		if uranium:
			Fx.particles(pos, hit.normal, Color(0.3, 1.6, 0.35), 5, 3.0, 50.0, 0.4, 0.04, -3.0, true)
			Fx.flash_light(pos + hit.normal * 0.1, Color(0.3, 1.0, 0.35), 1.2, 3.0, 0.12)
		elif t["name"] != "LEAD":
			Fx.particles(pos, hit.normal, (t["col"] as Color) * 1.5, 3, 3.0, 50.0, 0.25, 0.03, -6.0, true)
		if c.is_in_group("enemy"):
			_shot_hits[c] = int(_shot_hits.get(c, 0)) + 1
			var res: Dictionary = Net.shoot_enemy(c, dmg, pos, dir, force)
			if not res.is_empty():
				_shot_mark |= 1 | (2 if res.get("killed", false) else 0) | (4 if res.get("head", false) else 0)
			if n < pierce:
				exclude.append(c.get_rid())
				dmg *= 0.8
				continue
		elif c is RigidBody3D:
			c.apply_impulse(dir * force * 1.2, pos - c.global_position)
			if c.is_in_group("gore"):
				Fx.blood(pos, dir, 5)
			else:
				Fx.impact(pos, hit.normal, "metal")
				Fx.impact_smoke(pos, hit.normal, c, gun)
		elif c.is_in_group("buildable"):
			Fx.impact(pos, hit.normal, c.mat_kind)
			Fx.impact_smoke(pos, hit.normal, c, gun)
		elif c.has_meta("pig") or c.has_meta("pigs") or c.has_meta("pig_pile"):
			# a pig carcass (the slaughterhouse): a bullet wound and fresh blood where it hit
			# (PigCarcass caps the wounds per carcass; cosmetic, this peer only)
			if PigCarcass.on_shot(c, pos, hit.normal, dir, force):
				# a spray, and a small splat on the floor under it (not Fx.blood: its splatter
				# ray stops on the carcass's own collider and laid a metre-wide decal over the body)
				Fx.particles(pos, -dir + Vector3.UP * 0.2, Color(0.45, 0.02, 0.02), 4, 3.0, 35.0, 0.6, 0.06)
				Fx.particles(pos, dir, Color(0.4, 0.02, 0.02), 3, 4.0, 25.0, 0.7, 0.07)
				var fl := Game.raycast(pos, pos + Vector3.DOWN * 2.5, Game.L_WORLD, [c.get_rid()])
				if not fl.is_empty() and fl.normal.y > 0.7 and not (fl.collider.has_meta("pig") or fl.collider.has_meta("pigs") or fl.collider.has_meta("pig_pile")):
					Fx.decal(fl.position, fl.normal, "blood", randf_range(0.3, 0.55))
			else:
				Fx.impact(pos, hit.normal, "dirt")     # (the collider's empty corner: no hole in the air)
		else:
			Fx.impact(pos, hit.normal, "dirt")
			Fx.impact_smoke(pos, hit.normal, c, gun)
			Fx.decal(pos, hit.normal, "hole", 0.1 if force < 15.0 else 0.25)
		return pos
	return pos


## After a shot: each zombie it hit rolls for a stagger / knockdown. Bigger
## calibers roll better; for shotguns it scales with how many pellets landed,
## and the elephant gun puts down anything that takes every pellet.
func _resolve_impacts(d: Dictionary, dir: Vector3) -> void:
	var pellets := int(d["pellets"])
	var boost := 1.0 + 0.05 * int(upgrades[cur]["ammo"])   # better bullets hit harder
	for e in _shot_hits:
		if not is_instance_valid(e) or e.dead:
			continue
		var hits: int = _shot_hits[e]
		var u := 1.0 if pellets <= 1 else clampf(float(hits - 1) / float(pellets - 1), 0.0, 1.0)
		var st: Array = d["stagger"]
		var kd: Array = d["knockdown"]
		var stag_p := lerpf(st[0], st[1], u) * boost
		var kd_p := lerpf(kd[0], kd[1], pow(u, 1.5)) * boost
		var certain: bool = d["all_pellets_floor"] and hits >= pellets
		if OS.has_environment("GP_IMPACT"):
			print("PELLETS %d/%d" % [hits, pellets])
		Net.enemy_impact(e, minf(stag_p, 1.0), minf(kd_p, 1.0), dir, certain)
	_shot_hits = {}


func _casing_mat() -> Material:
	var t := tier()
	if t["name"] == "LEAD":
		return Art.mat("white", Color(0.8, 0.6, 0.25), 2)
	return Art.mat("white", t["col"], 2, 1.0, (t["glow"] as Color) * 0.3)


func _eject_shell(m: Dictionary, count: int = 1) -> void:
	var e: Node3D = m["eject"]
	var b := camera.global_basis
	var d: Dictionary = DEFS[cur]
	var shotshell: bool = d["eject"] == "pump" or d["model"] == "elephant"
	var mesh := shotshell_mesh if (shotshell or d["model"] == "finest") else shell_mesh
	var mat: Material = Art.mat("white", Color(0.7, 0.12, 0.1), 2) if shotshell else _casing_mat()
	for k in count:
		var vel: Vector3 = player.velocity + b.x * randf_range(1.6, 2.6) + b.y * randf_range(1.2, 2.2) + b.z * randf_range(-0.3, 0.3)
		if count > 1:
			vel = player.velocity + b.y * randf_range(-0.5, 0.3) + b.x * randf_range(-0.4, 0.4) + b.z * 0.3
		var rb := Fx.debris(mesh, mat, e.global_transform, mesh.size, vel, Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-20, 20)), 5.0, 0.02)
		if rb and k == 0:
			Fx.call_later(0.5, self, "_shell_tink", [rb])


func _shell_tink(rb: Node3D) -> void:
	if is_instance_valid(rb):
		Sfx.play3d("shell", rb.global_position, -14.0, 0.2, 15.0)


# ------------------------------------------------------------ laser beam

## The Helios's colours by its cell tier: its deep blue; at DIAMOND the same
## blue, brighter; at URANIUM a green-leaning turquoise. (Gold leaves it as it is.)
const BEAM_PALETTES := {
	"": {"outer": Color(0.06, 0.16, 0.95, 0.6), "core": Color(0.55, 0.75, 2.2), "light": Color(0.12, 0.28, 1.0), "energy": 2.5,
		"spark": Color(0.3, 0.55, 2.0), "glow": Color(0.08, 0.25, 1.3)},
	"DIAMOND": {"outer": Color(0.16, 0.36, 1.5, 0.7), "core": Color(1.1, 1.4, 3.0), "light": Color(0.3, 0.5, 1.0), "energy": 3.6,
		"spark": Color(0.7, 1.0, 2.8), "glow": Color(0.25, 0.5, 2.2)},
	"URANIUM": {"outer": Color(0.05, 0.9, 0.5, 0.65), "core": Color(0.75, 2.5, 1.55), "light": Color(0.2, 1.0, 0.6), "energy": 3.0,
		"spark": Color(0.4, 2.0, 1.1), "glow": Color(0.12, 1.3, 0.7)},
}
var beam_pal: Dictionary = BEAM_PALETTES[""]
var _beam_pal_key := "?"
var _beam_mats := {}


func _beam_palette() -> void:
	var tn: String = tier()["name"]
	var key := tn if BEAM_PALETTES.has(tn) else ""
	if key == _beam_pal_key:
		return
	_beam_pal_key = key
	beam_pal = BEAM_PALETTES[key]
	if not _beam_mats.has(key):
		var o: StandardMaterial3D = Art.beam_mat.duplicate()
		o.albedo_color = beam_pal["outer"]
		var c: StandardMaterial3D = Art.beam_core_mat.duplicate()
		c.albedo_color = beam_pal["core"]
		_beam_mats[key] = [o, c]
	beam_mesh.material_override = _beam_mats[key][0]
	beam_core.material_override = _beam_mats[key][1]
	beam_light.light_color = beam_pal["light"]
	beam_light.light_energy = beam_pal["energy"]
	# the gun's glowing coils and charge window take the colour too
	for vm in [vm_laser_glow, vm_laser_cell]:
		if vm:
			(vm as ShaderMaterial).set_shader_parameter("emission", beam_pal["glow"])

func _beam_update(delta: float, want: bool) -> void:
	if want:
		heat[cur] = minf(float(heat[cur]) + delta * 0.2, 1.0)     # the laser's emitter heats while it runs
	if want and mags[cur] <= 0:
		want = false
		if Input.is_action_just_pressed("fire"):
			Sfx.play("empty")
		if reserves[cur] > 0:
			start_reload()
	if not want:
		_beam_stop()
		return
	_beam_palette()
	if not beam_on:
		beam_on = true
		beam_hum.play()
		var bp := 1.0 + randf_range(-0.05, 0.05)    # one pitch for the start and its sub layer (the hit lines up)
		_beam_snd("laser_start", BEAM_START_DB, bp)
		_beam_snd("helios_sub_start", BEAM_SUB_START_DB, bp)
		if beam_sub.stream != null:
			if _beam_sub_tw:
				_beam_sub_tw.kill()
			beam_sub.volume_db = -40.0
			beam_sub.play()
			_beam_sub_tw = create_tween()
			_beam_sub_tw.tween_property(beam_sub, "volume_db", BEAM_SUB_DB, 0.45)
		beam_tick = 0.0
	var m: Dictionary = models[cur]
	var from := camera.global_position
	var dir := (aim_basis() * Vector3(randf_range(-0.002, 0.002), randf_range(-0.002, 0.002), -1.0)).normalized()
	var hit := Game.raycast(from, from + dir * 80.0, Game.L_WORLD | Game.L_ENEMY | Game.L_BUILD | Game.L_DEBRIS, [player.get_rid()])
	var end := from + dir * 80.0
	if not hit.is_empty():
		end = hit.position
	beam_end = end
	beam_tick -= delta
	if beam_tick <= 0.0:
		beam_tick += 0.1
		if Game.hud:
			Game.hud.gun_kick(0.18)        # the beam thrums: a constant small shudder
		mags[cur] -= 1
		if not hit.is_empty():
			var c = hit.collider
			if c.is_in_group("enemy"):
				var res: Dictionary = Net.shoot_enemy(c, float(DEFS[cur]["dmg"]) * dmg_mult(cur), end, dir, float(DEFS[cur]["force"]))
				if not c.dead:
					Net.enemy_impact(c, 0.03, 0.0, dir, false)
				if not res.is_empty() and res.get("killed", false):
					Game.hud.hitmarker(true, res.get("head", false))
			elif c is RigidBody3D:
				c.apply_impulse(dir * 0.6, end - c.global_position)
			elif (c.has_meta("pig") or c.has_meta("pigs")) and PigCarcass.on_beam(c, end, hit.normal):
				pass                                   # (a burn on the carcass itself)
			else:
				Fx.decal(end, hit.normal, "scorch", 0.12)
		# sparks spitting off where it burns: a tight spray that arcs straight back down onto the spot
		var bounce: Vector3 = (hit.normal if not hit.is_empty() else -dir) + Vector3.UP * 0.4
		Fx.particles(end, bounce, beam_pal["spark"], 9, 1.8, 35.0, 0.22, 0.022, -9.0, true)
	# draw beam from muzzle to the hit point, jittering
	var muzzle_pos: Vector3 = (m["muzzle"] as Node3D).global_position
	var length := muzzle_pos.distance_to(end)
	var up := Vector3.UP if absf((end - muzzle_pos).normalized().y) < 0.95 else Vector3.RIGHT
	var w := randf_range(0.018, 0.03)
	for bm in [beam_mesh, beam_core]:
		var mi: MeshInstance3D = bm
		mi.visible = true
		mi.global_transform = Transform3D(Basis.IDENTITY, (muzzle_pos + end) * 0.5)
		mi.look_at(end, up)
		mi.scale = Vector3(w if mi == beam_mesh else w * 0.35, w if mi == beam_mesh else w * 0.35, length)
	beam_light.visible = true
	beam_light.global_position = end - dir * 0.2
	beam_light.light_energy = randf_range(2.0, 3.0)
	muzzle_light.light_color = Color(0.15, 0.3, 1.0)
	muzzle_light.global_position = muzzle_pos + dir * 0.3
	muzzle_light.light_energy = 1.5
	muzzle_light.visible = true
	rv += Vector3(randf_range(-0.05, 0.08), randf_range(-0.05, 0.05), 0) * recoil_mult(cur)


func _beam_stop() -> void:
	if not beam_on:
		return
	beam_on = false
	beam_hum.stop()
	if _beam_sub_tw:
		_beam_sub_tw.kill()
	beam_sub.stop()
	var bp := 1.0 + randf_range(-0.05, 0.05)
	_beam_snd("laser_stop", BEAM_STOP_DB, bp)
	_beam_snd("helios_sub_stop", BEAM_SUB_STOP_DB, bp)
	beam_mesh.visible = false
	beam_core.visible = false
	beam_light.visible = false
	muzzle_light.visible = false
	muzzle_light.light_color = Color(1.0, 0.68, 0.36)


## A one-shot of the beam as Sfx.play would play it (the same SND log line and per-frame voice cap), at a
## given pitch: laser_start/_stop on "BeamFx" (its limiter, then the map's reverb), helios_sub_* on SFX.
func _beam_snd(nm: String, vol: float, pitch: float) -> void:
	var capped := Sfx.sounds.has(nm) and Sfx._capped(Sfx._plays_2d, nm)
	if Sfx._snd_log:
		print("SND %.2f %s%s" % [Time.get_ticks_msec() / 1000.0, nm, (" (capped)" if capped else "") if Sfx.sounds.has(nm) else " (MISSING)"])
	if capped or not Sfx.sounds.has(nm):
		return
	var ap := AudioStreamPlayer.new()
	ap.stream = Sfx.sounds[nm]
	ap.bus = "SFX" if nm.begins_with("helios_sub") else Sfx.beam_fx_bus()
	ap.volume_db = vol
	ap.pitch_scale = pitch
	add_child(ap)
	ap.play()
	ap.finished.connect(ap.queue_free)


# ------------------------------------------------------------ THE BRAZIER (flamer)
# Hold fire 3 s to wake it (the ignite sound's whoomph lands on the ignition), then a
# 9 m roiling jet burns every zombie in its cone. Let go while charging: the charge vents
# (twice as fast as it builds; a re-press resumes from what's left). Let go while firing:
# it stays hot for 1 s, and a re-press inside that relights at once. Any reload, switch,
# pause or menu resets it. Everything it does to the gun, the view and the flame is
# driven by its sound's own loudness (scripts/flame_env.gd), read at the playing sound's
# playback position every frame. The fire itself: scripts/flame_fx.gd.

## Five states: IDLE, CHARGING, FIRING, HOT (just let go: relights at once), VENTING.
const FL_NAMES := ["IDLE", "CHARGING", "FIRING", "HOT", "VENTING"]
var flame_fx: Node3D
var ign_player: AudioStreamPlayer
var loop_player: AudioStreamPlayer
var stop_player: AudioStreamPlayer
var rumble_player: AudioStreamPlayer   # the low roar after a release (flamer_rumble: its level baked to the meter)
var _fl_rumble_tw: Tween
var _fl_rumble_out := false       # the roar is fading out (cut): not "on" any more
var _fl_rumble_sync := 0.0        # the roar is checked against the meter (s until the next check)
var _fl_rumble_drift := 0.0
var _fl_rumble_in := -1.0        # the roar is fading back in after a resync seek: s into the fade, < 0: none
var _fl_ign_tw: Tween
var _fl_ign_out := false          # the start-up is fading out (let go mid-charge): not "on" any more
var _fl_ign_in := -1.0            # the start-up is fading in (resumed mid-charge): s into the fade, < 0: none
var _fl_hot_t := 0.0
var _fl_tick := 0.0
var _fl_front := 0.0
var _fl_t := 0.0                  # seconds in the current state
var _fl_charging_for := 0.0       # time spent charging since it was last idle (the log)
var _fl_v := 0.0                  # the sound's loudness now (0..1)
var _fl_mean := 0.0
var _fl_surge := 0.0              # how far the roar swells above its last 0.3 s
var _fl_k := 0.0                  # firing: the roar's loudness over its own range (FlameEnv.norm(), 0..1)
var _fl_kmean := 0.0
var _fl_ksurge := 0.0             # firing: k's swell above its last 0.3 s (about -0.5..0.5)
var _fl_stop_t := -1.0            # seconds since the flame was cut (the guttering), < 0: none
var _fl_kick_t := 0.0
var _fl_glow := 0.0               # the chamber's glow energy, smoothed
var _fl_valve := 0.0
var _fl_push_p := Vector3.ZERO    # the gun shoved back while it burns (the anchors, next frame)
var _fl_shade_t := 0.0
var _fl_dps := {}                 # debug: zombie -> damage this second (the shooter's log)
var _fl_dps_t := 0.0
var _fl_hits := 0
var _fl_splash := 0
var _fl_reach := 0.0
var _fl_from := Vector3.ZERO
var _fl_dir := Vector3.FORWARD
var _fl_charge_sent := -1.0
var _fl_vent_t := 0.0             # the relief valves blow (seconds left)
var _fl_vents: Array = []
var _fl_dry_net := 0.0            # ran dry: teammates are told VENTING for a moment (the dry cough, not the stop)
var _fl_beam_hit := false         # the jet lands on a surface (teammates: splash, patches, scorch)
var _fl_sync_t := 0.0             # the start-up sound is checked against the charge (s until the next check)
var _fl_drift := 0.0
var _fl_log := OS.has_environment("GP_FLAME") or "--flamelog" in OS.get_cmdline_user_args()
var _fl_snd_log := OS.has_environment("GP_SNDLOG")
var _fl_env_log := OS.has_environment("GP_FLENV")
# the ghost layer under the roar (flamer_ghosts: audio/flamer.py GHOST_PLAYBACK): its own 28 s loop on its own player
const FLAME_GHOST_DB := 0.34      # re the loop: x 0.8 x 1.3 = x 1.04, the user's "lower the ghosts by 20%" then "raise by 30%" (flamer.py GHOST_PLAY_DB)
const FLAME_GHOST_LEN := 28.0
var ghost_player: AudioStreamPlayer
var _fl_ghost_tw: Tween
var _fl_ghost_out := false        # the ghosts are fading out (a release, running dry): not "on" any more
var _fl_ghost_pos := -1.0         # where they last stopped (the walking cursor), < 0: never played


func _build_flame() -> void:
	flame_fx = FlameFX.new()
	add_child(flame_fx)
	flame_fx.setup(false)
	ign_player = AudioStreamPlayer.new()
	loop_player = AudioStreamPlayer.new()
	stop_player = AudioStreamPlayer.new()
	rumble_player = AudioStreamPlayer.new()
	for ap in [ign_player, loop_player, stop_player, rumble_player]:
		(ap as AudioStreamPlayer).bus = "SFX"
		add_child(ap)
	ghost_player = AudioStreamPlayer.new()
	ghost_player.bus = "SFX"
	add_child(ghost_player)
	if _fl_log:
		rumble_player.finished.connect(func() -> void: print("FLAME roar end t=%.3f c=%.3f state=%s" % [_fl_now(), flame_charge, FL_NAMES[flame_state]]))
	# the relief vents either side of the ignition chamber: jets of steam and gas while it builds
	for k in 2:
		var v := GPUParticles3D.new()
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, 0.2, -1)
		pm.spread = 14.0
		pm.initial_velocity_min = 1.6
		pm.initial_velocity_max = 2.6
		pm.gravity = Vector3(0, 0.5, 0)
		pm.damping_min = 6.0
		pm.damping_max = 8.0
		pm.angle_min = 0.0
		pm.angle_max = 360.0
		pm.scale_curve = FlameFX._curve_tex([Vector2(0, 0.5), Vector2(0.3, 1.6), Vector2(1, 3.2)])
		var g := Gradient.new()
		g.set_color(0, Color(0.85, 0.85, 0.88, 0.0))
		g.add_point(0.1, Color(0.85, 0.85, 0.88, 0.09))
		g.set_color(g.get_point_count() - 1, Color(0.7, 0.7, 0.72, 0.0))
		var gt := GradientTexture1D.new()
		gt.gradient = g
		pm.color_ramp = gt
		v.process_material = pm
		v.amount = 48                     # (many faint, overlapping puffs: one soft plume, not a row of dots)
		v.lifetime = 0.3
		v.local_coords = false
		v.emitting = false
		v.visibility_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
		v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var q := QuadMesh.new()
		q.size = Vector2(0.04, 0.04)
		q.material = flame_fx._alpha_mat()
		var vm: StandardMaterial3D = q.material
		vm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # (thins out right in front of the eye)
		vm.distance_fade_min_distance = 0.2
		vm.distance_fade_max_distance = 0.6
		v.draw_pass_1 = q
		v.top_level = true
		add_child(v)
		_fl_vents.append(v)
	call_deferred("_flame_prewarm")


## Draw the fire once while the level loads (invisibly), so the first ignition doesn't hitch.
func _flame_prewarm() -> void:
	if not is_inside_tree() or Game.world == null:
		return
	var fwd := -camera.global_basis.z
	flame_fx.prewarm(camera.global_position + fwd * 1.5, fwd)
	get_tree().create_timer(0.15).timeout.connect(flame_fx.end_prewarm)


func is_flamer() -> bool:
	return DEFS[cur]["mode"] == "flame"


## Charging or burning: no sprinting.
func flame_busy() -> bool:
	return is_flamer() and (flame_state == FL_CHARGING or flame_state == FL_FIRING)


## Burning: half speed (player.gd), and pushed back when standing still.
func flame_slowing() -> bool:
	return is_flamer() and flame_state == FL_FIRING


func flame_firing() -> bool:
	return flame_state == FL_FIRING


## The flame for teammates: bits 0-2 the state, 3-5 the tier, 6-12 the charge (%), 13 the
## jet lands on a surface (not just its front reaching out). The sawblade crossbow sends its
## bits 3-5 too (its blade's tier, avatar.gd) and 14 with no blade on it (state bits 0).
func flame_net() -> int:
	if not is_flamer():
		if DEFS[cur]["model"] == "sawbow":
			return ((int(upgrades[cur]["ammo"]) & 7) << 3) | ((1 if int(mags[cur]) <= 0 else 0) << 14)
		return 0
	var st: int = FL_VENTING if _fl_dry_net > 0.0 and flame_state == FL_IDLE else flame_state
	return (st & 7) | ((int(upgrades[cur]["ammo"]) & 7) << 3) | ((int(round(flame_charge * 100.0)) & 127) << 6) \
		| ((1 if _fl_beam_hit and flame_state == FL_FIRING else 0) << 13)


func _fl_now() -> float:
	var sc := get_tree().current_scene
	if sc != null and sc.get("_dbg_t") != null:
		return float(sc.get("_dbg_t"))
	return Time.get_ticks_msec() / 1000.0


func _fl_set(st: int) -> void:
	if st == flame_state:
		return
	if _fl_log:
		print("FLAME state %s->%s t=%.3f c=%.3f fuel=%d" % [FL_NAMES[flame_state], FL_NAMES[st], _fl_now(), flame_charge, mags[cur]])
	if st == FL_IDLE:
		_fl_charging_for = 0.0
	if st == FL_CHARGING:
		_fl_sync_t = 0.3
		_fl_drift = 0.0
	flame_state = st
	_fl_t = 0.0


## Play one of the flamer's own sounds on its own player (pitch 1.0: they're timed).
func _fl_play(ap: AudioStreamPlayer, nm: String, from: float = 0.0, vol: float = 0.0) -> void:
	if _fl_snd_log:
		print("SND %.2f %s%s from=%.2f" % [Time.get_ticks_msec() / 1000.0, nm, "" if Sfx.sounds.has(nm) else " (MISSING)", from])
	if not Sfx.sounds.has(nm):
		ap.stop()
		ap.stream = null
		return
	if ap.stream != Sfx.sounds[nm]:
		ap.stream = Sfx.sounds[nm]
	ap.bus = Sfx.fx_bus()
	ap.volume_db = vol
	ap.pitch_scale = 1.0
	ap.play(from)


## The ghost layer (flamer_ghosts) on its own player, the loop's bus, FLAME_GHOST_DB under the loop. It
## starts with the fire (an ignition, a relight) from a walking cursor (random the first time, then 2-7 s
## on from where it last stopped), fading up from -40 dB over 0.6 s (0.3 s on a relight; a relight while
## it still fades out fades back up from where it is, no seek).
func _fl_ghost_start(relight: bool) -> void:
	if ghost_player == null:
		return
	if _fl_ghost_tw != null and _fl_ghost_tw.is_valid():
		_fl_ghost_tw.kill()
	_fl_ghost_out = false
	var from_db := -40.0
	if ghost_player.playing:
		from_db = ghost_player.volume_db
	else:
		var pos := randf() * FLAME_GHOST_LEN if _fl_ghost_pos < 0.0 else fposmod(_fl_ghost_pos + randf_range(2.0, 7.0), FLAME_GHOST_LEN)
		_fl_play(ghost_player, "flamer_ghosts", pos, -40.0)
		if not ghost_player.playing:
			return
	_fl_ghost_tw = create_tween()
	_fl_ghost_tw.tween_method(_fl_ghost_vol, db_to_linear(from_db), db_to_linear(FLAME_GHOST_DB), 0.3 if relight else 0.6) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _fl_ghost_vol(a: float) -> void:
	ghost_player.volume_db = linear_to_db(maxf(a, 0.0001))


## The ghosts sink away: released (the slap, t 0.8) 10 dB down in 40 ms (off the slap's peak), then 30 dB
## more by 0.8 s; run dry (t 0.3) 40 dB down in 0.3 s; then they stop and keep their place.
func _fl_ghost_release(t: float) -> void:
	if ghost_player == null or not ghost_player.playing or _fl_ghost_out:
		return
	if _fl_ghost_tw != null and _fl_ghost_tw.is_valid():
		_fl_ghost_tw.kill()
	if get_tree().paused:
		_fl_ghost_end()
		return
	_fl_ghost_out = true
	var v := ghost_player.volume_db
	_fl_ghost_tw = create_tween()
	if t > 0.5:
		_fl_ghost_tw.tween_property(ghost_player, "volume_db", v - 10.0, 0.04)
		_fl_ghost_tw.tween_property(ghost_player, "volume_db", v - 40.0, t - 0.04)
	else:
		_fl_ghost_tw.tween_property(ghost_player, "volume_db", v - 40.0, t)
	_fl_ghost_tw.tween_callback(_fl_ghost_end)


## An abort or a pause: the ghosts stop at once (keeping their place).
func _fl_ghost_stop() -> void:
	if _fl_ghost_tw != null and _fl_ghost_tw.is_valid():
		_fl_ghost_tw.kill()
	_fl_ghost_end()


func _fl_ghost_end() -> void:
	_fl_ghost_out = false
	if ghost_player != null and ghost_player.playing:
		_fl_ghost_pos = ghost_player.get_playback_position()
		ghost_player.stop()


## The start-up on its own player. Resumed mid-charge (after a vent) it fades in over 15 ms and
## let go it fades out over 12 ms: a hard start or stop in the middle of the screech would tick.
## The fade-in starts at -40 dB and is stepped from the NEXT frame on (_fl_ign_fade_in): a tween
## made now would take this whole frame's delta at once and be done before the first mix.
func _fl_ign_start(from: float) -> void:
	if _fl_ign_tw != null and _fl_ign_tw.is_valid():
		_fl_ign_tw.kill()
	_fl_ign_out = false
	var fade := from > 0.0 and not get_tree().paused
	_fl_play(ign_player, "flamer_ignite", from, -40.0 if fade else 0.0)
	_fl_ign_in = 0.0 if fade and ign_player.playing else -1.0


## One frame of the start-up's fade-in (Godot ramps each volume change over a mix buffer).
func _fl_ign_fade_in(delta: float) -> void:
	if not ign_player.playing or _fl_ign_out:
		_fl_ign_in = -1.0
		return
	_fl_ign_in += delta
	var a := clampf(_fl_ign_in / 0.015, 0.0, 1.0)
	_fl_ign_vol(a)
	if a >= 1.0:
		_fl_ign_in = -1.0


func _fl_ign_vol(a: float) -> void:
	ign_player.volume_db = linear_to_db(maxf(a, 0.0001))


func _fl_ign_stop(fade: float = 0.012) -> void:
	_fl_ign_in = -1.0
	if not ign_player.playing:
		return
	if _fl_ign_out and fade > 0.0 and not get_tree().paused:
		return                                # (already fading out)
	if _fl_ign_tw != null and _fl_ign_tw.is_valid():
		_fl_ign_tw.kill()
	if fade <= 0.0 or get_tree().paused:
		_fl_ign_end()
		return
	_fl_ign_out = true
	_fl_ign_tw = create_tween()
	_fl_ign_tw.tween_method(_fl_ign_vol, db_to_linear(ign_player.volume_db), 0.0, fade)
	_fl_ign_tw.tween_callback(_fl_ign_end)


func _fl_ign_end() -> void:
	ign_player.stop()
	_fl_ign_out = false


## The low roar after a release from firing (flamer_rumble). Its level is baked to the charge
## meter: full through HOT (FLAME_HOT_T), dying with the meter through VENTING (FLAME_VENT_T),
## silent from 2.500 s, when the meter is empty. So it starts on the release frame and is only
## cut (a short fade) on a relight, a recharge or an abort, and kept on the meter if the audio
## clock drifts (as the start-up is kept on the charge).
func _fl_rumble_start() -> void:
	if _fl_rumble_tw != null and _fl_rumble_tw.is_valid():
		_fl_rumble_tw.kill()
	_fl_rumble_out = false
	_fl_rumble_sync = 0.25
	_fl_rumble_drift = 0.0
	_fl_rumble_in = -1.0
	_fl_play(rumble_player, "flamer_rumble")
	if _fl_log:
		print("FLAME roar start t=%.3f c=%.3f" % [_fl_now(), flame_charge])


func _fl_rumble_vol(a: float) -> void:
	rumble_player.volume_db = linear_to_db(maxf(a, 0.0001))


func _fl_rumble_cut(fade: float = 0.04) -> void:
	if rumble_player == null or not rumble_player.playing:
		return
	if _fl_rumble_out and fade > 0.0 and not get_tree().paused:
		return                                # (already fading out)
	_fl_rumble_in = -1.0
	if _fl_rumble_tw != null and _fl_rumble_tw.is_valid():
		_fl_rumble_tw.kill()
	if _fl_log:
		print("FLAME roar stop t=%.3f pos=%.3f c=%.3f state=%s fade=%.0fms" % [_fl_now(), rumble_player.get_playback_position(), flame_charge, FL_NAMES[flame_state], fade * 1000.0])
	if fade <= 0.0 or get_tree().paused:
		_fl_rumble_end()
		return
	_fl_rumble_out = true
	_fl_rumble_tw = create_tween()
	_fl_rumble_tw.tween_method(_fl_rumble_vol, db_to_linear(rumble_player.volume_db), 0.0, fade)
	_fl_rumble_tw.tween_callback(_fl_rumble_end)


func _fl_rumble_end() -> void:
	rumble_player.stop()
	_fl_rumble_out = false


## One frame of the roar's fade back in after a resync seek (20 ms; stepped from the frame after
## the seek, as the start-up's fade-in is: Godot ramps each volume change over a mix buffer).
func _fl_rumble_fade_in(delta: float) -> void:
	if not rumble_player.playing or _fl_rumble_out:
		_fl_rumble_in = -1.0
		return
	_fl_rumble_in += delta
	var a := clampf(_fl_rumble_in / 0.02, 0.0, 1.0)
	_fl_rumble_vol(a)
	if a >= 1.0:
		_fl_rumble_in = -1.0


## Every 0.25 s while it plays: where the roar should be by the meter (HOT: the time since the
## release; VENTING: 1.0 s plus how far the meter has drained). Twice running off by more than
## 60 ms the same way (a hitch, a debug time scale): pulled back, dipped to -40 dB for the seek and
## faded back in over 20 ms (a hard jump in the noise would click).
func _fl_rumble_resync(delta: float) -> void:
	_fl_rumble_sync -= delta
	if _fl_rumble_sync > 0.0:
		return
	_fl_rumble_sync = 0.25
	var want := FLAME_HOT_T - _fl_hot_t if flame_state == FL_HOT else FLAME_HOT_T + (1.0 - flame_charge) * FLAME_VENT_T
	var drift := rumble_player.get_playback_position() - want
	if absf(drift) > 0.06 and signf(drift) == signf(_fl_rumble_drift):
		if _fl_log:
			print("FLAME roar resync t=%.3f drift=%.3f" % [_fl_now(), drift])
		if _fl_rumble_tw != null and _fl_rumble_tw.is_valid():
			_fl_rumble_tw.kill()
		rumble_player.volume_db = -40.0
		rumble_player.seek(want)
		_fl_rumble_in = 0.0
		drift = 0.0
	_fl_rumble_drift = drift if absf(drift) > 0.06 else 0.0


## Where a sound is (s): its player's position, or the state clock if it has no file yet.
func _fl_pos(ap: AudioStreamPlayer, fallback: float) -> float:
	if ap.playing and ap.stream != null:
		return ap.get_playback_position() + minf(AudioServer.get_time_since_last_mix(), 0.03)     # (a movie's mix waits on its frames)
	return fallback


## The ferocity: the playing sound's loudness now, and its swell over the last 0.3 s.
func _fl_env(delta: float) -> void:
	var v := 0.0
	var k := 0.0
	match flame_state:
		FL_CHARGING:
			v = FlameEnv.value("flamer_ignite", _fl_pos(ign_player, flame_charge * FLAME_CHARGE_T))
		FL_FIRING:
			v = FlameEnv.value("flamer_loop", _fl_pos(loop_player, _fl_t))
			k = FlameEnv.norm("flamer_loop", v)
			if ign_player.playing or _fl_t < 0.35:
				var vi := FlameEnv.value("flamer_ignite", _fl_pos(ign_player, FLAME_CHARGE_T + _fl_t))
				v = maxf(v, vi)
				k = maxf(k, FlameEnv.norm("flamer_loop", vi))      # (the whoomph's tail: off the top of the roar's range)
		_:
			if _fl_stop_t >= 0.0:
				v = FlameEnv.value("flamer_stop", _fl_pos(stop_player, _fl_stop_t))
	_fl_v = v
	_fl_mean = lerpf(_fl_mean, v, 1.0 - exp(-delta / 0.3))
	_fl_surge = v - _fl_mean
	_fl_k = k
	_fl_kmean = lerpf(_fl_kmean, k, 1.0 - exp(-delta / 0.3))
	_fl_ksurge = k - _fl_kmean


## Any abort (a reload, a switch, lowering it, a pause, going down, a menu): both players
## stop, the stream goes out and the charge is gone. A pause is silent.
func _flame_abort(silent: bool = false) -> void:
	if flame_fx == null:
		return
	_fl_ign_stop(0.0 if silent else 0.012)
	_fl_rumble_cut(0.0 if silent else 0.04)      # the meter goes to 0 at once, the roar with it (the slap rings on)
	if flame_state == FL_FIRING:
		_flame_cut("" if silent else "flamer_stop")
	elif flame_state == FL_CHARGING and flame_charge > 0.2 and not silent:
		Sfx.play("flamer_vent", linear_to_db(clampf(flame_charge, 0.25, 1.0)), 0.03)
		_fl_vent_t = 0.6
	loop_player.stop()
	if silent or not (_fl_ghost_out and _fl_dry_net > 0.0):
		_fl_ghost_stop()                         # (an abort or a pause: the ghosts stop at once; but the reload that follows running dry lets their 0.3 s fade finish)
	if silent:
		stop_player.stop()
		_fl_stop_t = -1.0
		flame_fx.kill()
	_fl_set(FL_IDLE)
	flame_charge = 0.0


## The stream is cut: the loop stops, the valve slams, what's in flight burns out, a
## last belch and a puff of black smoke; the stop sound's envelope gutters the rest.
func _flame_cut(snd: String) -> void:
	loop_player.stop()
	if snd == "flamer_stop":
		_fl_ghost_release(0.8)                   # the slap: the voices sink back under its ring and the rumble
	elif snd == "flamer_dry":
		_fl_ghost_release(0.3)
	else:
		_fl_ghost_stop()
	flame_fx.stop()
	flame_fx.puff_smoke(_fl_from + _fl_dir * 0.3, _fl_dir)
	_fl_stop_t = 0.0
	beam_end = Vector3.INF
	if snd == "flamer_stop":
		_fl_play(stop_player, "flamer_stop")
	elif snd != "":
		stop_player.stop()
		Sfx.play(snd, 0.0, 0.03)
	if snd != "":
		rv += Vector3(-0.5, randf_range(-0.2, 0.2), randf_range(-0.3, 0.3)) * recoil_mult(cur)
		pv.z -= 0.02


func _flame_update(delta: float, want: bool, usable: bool) -> void:
	var m: Dictionary = models[cur]
	if not is_flamer():
		if flame_state != FL_IDLE:
			_flame_abort()
		_fl_rumble_cut()
		_fl_ghost_stop()
		if _fl_stop_t >= 0.0:
			_fl_stop_t = -1.0
			flame_fx.gutter(Vector3.ZERO, Vector3.FORWARD, 0.0, delta)
		for vp in _fl_vents:
			(vp as GPUParticles3D).emitting = false
		_fl_push_p = Vector3.ZERO
		return
	_fl_t += delta
	_fl_dry_net -= delta
	if _fl_ign_in >= 0.0:
		_fl_ign_fade_in(delta)
	if _fl_rumble_in >= 0.0:
		_fl_rumble_fade_in(delta)
	if not usable or busy():
		if flame_state != FL_IDLE:
			_flame_abort()
		want = false
	if want and mags[cur] <= 0 and flame_state != FL_FIRING:
		want = false
		if Input.is_action_just_pressed("fire"):
			Sfx.play("empty")
			if reserves[cur] > 0:
				start_reload()
	# the transitions first; then the state takes this frame's time unless a press or release
	# just changed it (input is seen at the end of the frame it happened in); HOT running out
	# hands the rest of its frame on to the venting
	var was_state := flame_state
	match flame_state:
		FL_IDLE:
			if want:
				_fl_set(FL_CHARGING)
				_fl_ign_start(0.0)
		FL_CHARGING:
			if not want:
				_fl_ign_stop()
				if flame_charge > 0.2:          # (a short tap has nothing to blow off)
					Sfx.play("flamer_vent", linear_to_db(clampf(flame_charge, 0.25, 1.0)), 0.03)
					_fl_vent_t = 0.6
				_fl_set(FL_VENTING)
		FL_FIRING:
			if not want:
				_flame_cut("flamer_stop")
				_fl_hot_t = FLAME_HOT_T
				_fl_set(FL_HOT)
				_fl_rumble_start()                # the slap, then the low roar until the meter is empty
		FL_HOT:
			if want:
				_flame_ignite(m, true)
			else:
				_fl_hot_t -= delta
				if _fl_hot_t <= 0.0:
					_fl_set(FL_VENTING)
					flame_charge = maxf(flame_charge + _fl_hot_t / FLAME_VENT_T, 0.0)     # (what's left of this frame vents)
		FL_VENTING:
			if want:
				_fl_rumble_cut()                  # the recharge: the roar stops, the start-up resumes where the charge is
				_fl_set(FL_CHARGING)
				_fl_ign_start(flame_charge * FLAME_CHARGE_T)
	if flame_state == FL_CHARGING and was_state == FL_CHARGING:
		flame_charge += delta / FLAME_CHARGE_T
		_fl_charging_for += delta
		_fl_sync_t -= delta
		if _fl_sync_t <= 0.0 and ign_player.playing and flame_charge < 0.97:
			_fl_sync_t = 0.25
			var want_pos := flame_charge * FLAME_CHARGE_T
			var drift := ign_player.get_playback_position() - want_pos
			if absf(drift) > 0.06 and signf(drift) == signf(_fl_drift):     # (twice running: the whoomph must land on the ignition frame)
				if _fl_log:
					print("FLAME resync t=%.3f drift=%.3f" % [_fl_now(), drift])
				_fl_ign_start(want_pos)           # (the seek with the 15 ms fade-in: a hard jump in the whistle would tick)
				drift = 0.0
			_fl_drift = drift if absf(drift) > 0.06 else 0.0
		if flame_charge + 0.5 * delta / FLAME_CHARGE_T >= 1.0:      # (the frame nearest the 3 s)
			flame_charge = 1.0
			_flame_ignite(m, false)
	elif flame_state == FL_VENTING and was_state == FL_VENTING:
		flame_charge = maxf(flame_charge - delta / FLAME_VENT_T, 0.0)
	if flame_state == FL_VENTING and flame_charge <= 0.0:
		_fl_rumble_cut(0.03)                      # the meter is empty: so is the roar (its file is silent from here: a guard)
		_fl_set(FL_IDLE)
	if rumble_player.playing and not _fl_rumble_out and (flame_state == FL_HOT or flame_state == FL_VENTING):
		_fl_rumble_resync(delta)
	if ghost_player != null and ghost_player.playing and not _fl_ghost_out and flame_state != FL_FIRING:
		if _fl_log:
			print("FLAME STUCK ghosts state=%s t=%.3f" % [FL_NAMES[flame_state], _fl_now()])     # debug: a guard that never should act
		_fl_ghost_stop()
	_fl_env(delta)
	if flame_state == FL_FIRING:
		_flame_burn(delta, m)
	_flame_gutter(delta, m)
	_flame_looks(delta, m, want)


## Ignition (the 3 s are up) or a relight (re-pressed while still hot).
func _flame_ignite(m: Dictionary, relight: bool) -> void:
	if _fl_log:
		print("FLAME %s t=%.3f charged_for=%.3f ign_pos=%.3f" % ["relight" if relight else "ignite", _fl_now(), _fl_charging_for, _fl_pos(ign_player, -1.0)])
	_fl_set(FL_FIRING)
	flame_charge = 1.0
	_fl_front = 0.0
	_fl_tick = 0.0
	_fl_stop_t = -1.0
	stop_player.stop()
	_fl_rumble_cut()                          # a relight from HOT: the roar gives way to the flame
	_fl_play(loop_player, "flamer_loop")
	_fl_ghost_start(relight)                  # the damned rise out of the whoomph
	if relight:
		ign_player.stop()
		Sfx.play("flamer_relight", 0.0, 0.03)
	var mz: Node3D = m["muzzle"]
	var dir := (aim_basis() * Vector3.FORWARD).normalized()
	flame_fx.set_palette(int(upgrades[cur]["ammo"]))
	flame_fx.burst(mz.global_position, dir)
	# the gun bucks, the view jolts
	var rm := recoil_mult(cur)
	var k := 1.0 if not relight else 0.55
	rv += Vector3(2.2, 0.4 * randf_range(-1.0, 1.0), 0.6 * randf_range(-1.0, 1.0)) * rm * k
	pv.z += 0.04 * k
	fov_kick = minf(fov_kick + 3.0 * k, 6.0)
	player.add_shake(0.5 * k)
	if Game.hud:
		Game.hud.gun_kick(1.4 * k)
	var f: Node3D = m["flash"]
	f.visible = true
	f.rotation.z = randf() * TAU
	f.scale = Vector3.ONE * 0.9
	flash_total = 0.06
	flash_t = 0.06
	flash_energy = 0.0
	# the whoomph shoves whatever stands right in front of the nozzle
	if not relight:
		var boost := 1.0 + 0.05 * int(upgrades[cur]["ammo"])
		for e in _flame_targets(mz.global_position, dir, 3.0, false, Vector3.ZERO, Vector3.ZERO):
			Net.enemy_impact(e[0], minf(0.6 * boost, 1.0), minf(0.15 * boost, 1.0), dir, false)


## Every frame of fire: the jet's front reaches out, it's clipped by whatever it hits, the
## gun shudders and bucks with the roar, and every 0.1 s it burns and drinks a unit of fuel.
func _flame_burn(delta: float, m: Dictionary) -> void:
	var mz: Node3D = m["muzzle"]
	var dir := (aim_basis() * Vector3.FORWARD).normalized()
	var from: Vector3 = mz.global_position
	# never start on the far side of a wall the viewmodel pokes through
	var cam_pos := camera.global_position
	var into := Game.raycast(cam_pos, from + dir * 0.05, Game.L_WORLD | Game.L_BUILD, [player.get_rid()])
	if not into.is_empty():
		from = (into.position as Vector3) - (from - cam_pos).normalized() * 0.08
	_fl_front = minf(_fl_front + FLAME_FRONT * delta, FLAME_REACH)
	var hit := Game.raycast(from, from + dir * _fl_front, Game.L_WORLD | Game.L_BUILD, [player.get_rid()])
	var reach := _fl_front
	var hit_pt := from + dir * _fl_front
	var hit_n := -dir
	if not hit.is_empty():
		hit_pt = hit.position
		hit_n = hit.normal
		reach = from.distance_to(hit_pt)
	_fl_from = from
	_fl_dir = dir
	_fl_reach = reach
	_fl_beam_hit = not hit.is_empty()
	beam_end = hit_pt
	heat[cur] = minf(float(heat[cur]) + delta * 0.2, 1.0)
	var inten := _fl_k                      # the roar over its own range: the surges show
	var surge := _fl_ksurge
	var sw := maxf(surge, 0.0)
	flame_fx.update(from, dir, reach, not hit.is_empty(), hit_pt, hit_n, delta, inten, surge, player.velocity)
	if _fl_env_log:
		print("FLENV frame=%d t=%.3f pos=%.3f v=%.3f k=%.3f reach=%.2f" % [Engine.get_frames_drawn(), _fl_now(), _fl_pos(loop_player, -1.0), _fl_v, inten, reach])     # debug: GP_FLENV
	# the gun shudders, bucks on the surges and is shoved back; the view trembles (all as loud as the roar)
	var rm := recoil_mult(cur)
	var f60 := clampf(delta * 60.0, 0.2, 3.0)
	rv += Vector3(randf_range(-0.06, 0.09), randf_range(-0.06, 0.06), randf_range(-0.04, 0.04)) * rm * (0.35 + 1.3 * inten) * f60
	rv.x += sw * 0.15 * rm * f60
	pv += Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-0.5, 1.0)) * 0.012 * (0.3 + 1.1 * inten) * rm * f60
	_fl_push_p = Vector3(0.0, -0.005 * inten, 0.01 + 0.02 * inten + 0.02 * sw)
	var steady_k := (1.0 - 0.04 * int(upgrades[cur]["grip"])) * (1.0 - 0.04 * int(upgrades[cur]["stock"]))
	player.shot_shake(clampf(0.15 + 0.4 * inten + 0.3 * sw, 0.0, 0.62) * steady_k)
	fov_kick = maxf(fov_kick, 0.3 + 0.9 * inten + 0.8 * sw)
	# the damage and fuel tick
	_fl_tick -= delta
	while _fl_tick <= 0.0 and flame_state == FL_FIRING:
		_fl_tick += FLAME_TICK
		if mags[cur] <= 0:
			_flame_dry()
			return
		mags[cur] -= 1
		_flame_tick(from, dir, reach, not hit.is_empty(), hit_pt, hit_n)
		var cam_k := rm * (1.0 - 0.1 * int(upgrades[cur]["stock"]))
		if Game.hud:
			Game.hud.gun_kick(0.22 + 0.3 * inten)
		player.add_recoil(0.08 * cam_k, randf_range(-0.08, 0.08) * cam_k)
	# the host's Shades blink away from the fire
	_fl_shade_t -= delta
	if _fl_shade_t <= 0.0 and not Net.is_client():
		_fl_shade_t = 0.5
		Net.shots_at_shades(from, [hit_pt])



## Out of fuel mid-burn: it coughs out (no stop sound: the dry one), vents, and reloads.
func _flame_dry() -> void:
	if _fl_log:
		print("FLAME dry t=%.3f" % _fl_now())
	_flame_cut("flamer_dry")
	_fl_set(FL_VENTING)
	_fl_dry_net = 0.6
	if reserves[cur] > 0:
		start_reload()


## Every zombie in the cone with a clear line from the nozzle, plus those caught by the
## splash where it hits a surface: [[zombie, distance along the jet, splash?], ...].
func _flame_targets(from: Vector3, dir: Vector3, reach: float, hit: bool, hit_pt: Vector3, hit_n: Vector3) -> Array:
	var out: Array = []
	var axis_end := from + dir * (reach + FLAME_BODY)
	var sp := hit_pt + hit_n * 0.3
	var ex: Array = [player.get_rid()]
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or e.dead or e.collision_layer == 0:
			continue
		var s: float = e.s
		var low: bool = e.crawling or e.down_t > 0.0
		var base: Vector3 = e.global_position
		var a := base + Vector3.UP * (0.1 if low else 0.3 * s)
		var b := base + Vector3.UP * (0.5 if low else 1.6 * s)
		var cp := Geometry3D.get_closest_points_between_segments(a, b, from, axis_end)
		var on_body: Vector3 = cp[0]
		var on_axis: Vector3 = cp[1]
		var d := (on_axis - from).dot(dir)
		var perp := on_body.distance_to(on_axis)
		var in_cone := d > 0.0 and d <= reach + FLAME_BODY and perp <= FLAME_R0 + FLAME_RK * d + FLAME_BODY + (0.4 if low else 0.0)     # (burning fuel rains on what lies under it)
		if in_cone and Game.raycast(from, on_body, Game.L_WORLD | Game.L_BUILD, ex).is_empty():
			out.append([e, d, false])
			continue
		if hit:
			var bp := Geometry3D.get_closest_point_to_segment(sp, a, b)
			if bp.distance_to(sp) <= FLAME_SPLASH_R and Game.raycast(sp, bp, Game.L_WORLD | Game.L_BUILD, ex).is_empty():
				out.append([e, reach, true])
	return out


## One 0.1 s tick of fire: 75 x the tier per zombie in it (full to 6 m, 60 % at 9 m; the
## splash 70 %), sent in one batch; corpses in it are pushed along.
func _flame_tick(from: Vector3, dir: Vector3, reach: float, hit: bool, hit_pt: Vector3, hit_n: Vector3) -> void:
	var mult := dmg_mult(cur)
	var ti := int(upgrades[cur]["ammo"])
	var rows: Array = []
	_fl_hits = 0
	_fl_splash = 0
	for t in _flame_targets(from, dir, reach, hit, hit_pt, hit_n):
		var d: float = t[1]
		var k := 1.0
		if t[2]:
			k = FLAME_SPLASH_K
			_fl_splash += 1
		else:
			if d > FLAME_FULL:
				k = maxf(1.0 - (1.0 - FLAME_FAR_K) * (d - FLAME_FULL) / (FLAME_REACH - FLAME_FULL), FLAME_FAR_K)
			_fl_hits += 1
		var dmg := float(DEFS[cur]["dmg"]) * mult * k
		rows.append([t[0], dmg, "splash" if t[2] else "stream"])
		if _fl_log:
			if not _fl_dps.has(t[0]):
				_fl_dps[t[0]] = [0.0, d, t[0].etype, t[0].net_id if t[0].net_id != 0 else t[0].get_instance_id()]
			_fl_dps[t[0]][0] += dmg
			_fl_dps[t[0]][1] = d
	if not rows.is_empty():
		var killed: int = Net.flame_hits(rows, dir, ti)
		if killed > 0 and Game.hud:
			Game.hud.hitmarker(true, false)
	# the dead (and loose bits) in the fire are pushed along by it
	for rd in Ragdoll.active:
		if not is_instance_valid(rd):
			continue
		for rb in rd.bodies:
			if not is_instance_valid(rb):
				continue
			var p: Vector3 = (rb as RigidBody3D).global_position
			var d := (p - from).dot(dir)
			if d > 0.0 and d < reach and (from + dir * d).distance_to(p) < FLAME_R0 + FLAME_RK * d:
				(rb as RigidBody3D).apply_central_impulse(dir * 0.3)
	if _fl_log:
		print("FLAME tick reach=%.2f hits=%d splash=%d fuel=%d" % [reach, _fl_hits, _fl_splash, mags[cur]])
		_fl_dps_t += FLAME_TICK
		if _fl_dps_t >= 0.999:
			_flame_log_dps()       # every 10 ticks (1.0 s of fire)


func _flame_log_dps() -> void:
	for e in _fl_dps:
		var r: Array = _fl_dps[e]
		print("FLAME dps id=%d type=%s dist=%.2f dmg_1s=%.1f ticks=10" % [r[3], r[2], r[1], r[0]])
	_fl_dps.clear()
	_fl_dps_t = 0.0


## After a cut: the stop sound's loudness gutters the last licks of fire out of the nozzle.
func _flame_gutter(delta: float, m: Dictionary) -> void:
	if _fl_stop_t < 0.0:
		return
	_fl_stop_t += delta
	var len_s := FlameEnv.length("flamer_stop")
	var mz: Node3D = m["muzzle"]
	var v := FlameEnv.value("flamer_stop", _fl_pos(stop_player, _fl_stop_t))
	if flame_state == FL_FIRING or _fl_stop_t > len_s + 0.1:
		_fl_stop_t = -1.0
		flame_fx.gutter(mz.global_position, _fl_dir, 0.0, delta)
		return
	var dir := (aim_basis() * Vector3.FORWARD).normalized()
	flame_fx.gutter(mz.global_position, dir, v, delta, player.velocity)
	if is_flamer():
		rv += Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 0.05 * v * recoil_mult(cur)
		player.shot_shake(0.3 * v)


## The gun shows what it's doing: the pilot light, the glowing ignition chamber, the
## pressure gauge, the valve, the throat, the fuel glass, steam from the vents, the
## hands straining, and the HUD's charge bar. All of it throbs with the sound.
func _flame_looks(delta: float, m: Dictionary, want: bool) -> void:
	var c := flame_charge
	var v := _fl_v
	var surge := maxf(_fl_surge, 0.0)
	var ti := int(upgrades[cur]["ammo"])
	var pal: Dictionary = FlameFX.palette(ti)
	var rm := recoil_mult(cur)
	var f60 := clampf(delta * 60.0, 0.2, 3.0)
	var tnow := Time.get_ticks_msec() / 1000.0
	if flame_state != FL_FIRING:
		_fl_push_p = _fl_push_p.lerp(Vector3.ZERO, 1.0 - exp(-8.0 * delta))
	# charging: the gun shudders harder and harder, the view trembles more and more
	if flame_state == FL_CHARGING:
		var amp := (0.05 * c * c + 0.12 * v * v + 0.5 * surge) * rm
		rv += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * amp * f60
		pv += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.004 * c * f60
		player.shot_shake(0.05 + 0.15 * c * c + 0.35 * v * c)
		_fl_kick_t -= delta
		if _fl_kick_t <= 0.0:
			_fl_kick_t = 0.1
			if Game.hud:
				Game.hud.gun_kick(0.04 + 0.12 * c * c + 0.3 * surge)
	# the pilot light at the nozzle
	var pilot: Node3D = m.get("pilot")
	if pilot != null and reloading <= 0.0:
		pilot.visible = mags[cur] > 0 and flame_state != FL_FIRING
		var flick := 1.0 + 0.12 * sin(tnow * TAU * 18.0) * randf_range(0.5, 1.0)
		var size := 1.0
		var stretch := 1.0
		match flame_state:
			FL_CHARGING:
				size = 1.0 + 1.4 * c + 2.0 * surge
				if c > 0.85:
					stretch = lerpf(1.0, 1.7, (c - 0.85) / 0.15) * randf_range(0.9, 1.1)     # it flares up, a fat teardrop
			FL_HOT:
				size = 1.6
			FL_VENTING:
				size = 1.0 + 0.8 * c
		var fat := 1.0 + 0.25 * (stretch - 1.0)
		pilot.scale = Vector3(size * flick * fat, size * flick * stretch, size * flick * fat)
		var pmats: Array = m.get("pilot_mats", [])
		if pmats.size() >= 2:
			# the outer flame warms from the pilot's blue to an orange tip as it builds; its core stays blue
			var pc: Color = pal["pilot"]
			(pmats[0] as StandardMaterial3D).albedo_color = pc.lerp(pal["tip"], clampf(0.35 + c * 0.75 + surge, 0.0, 1.0)) * (1.0 + 0.6 * c)
			(pmats[1] as StandardMaterial3D).albedo_color = pc * (1.0 + 0.4 * c)
		else:
			for q in pilot.get_children():
				if q is MeshInstance3D and (q as MeshInstance3D).material_override is StandardMaterial3D:
					var pc: Color = pal["pilot"]
					((q as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = pc.lerp(pal["tip"], clampf(c * 0.8 + surge, 0.0, 1.0)) * (1.0 + 0.6 * c)
	# the ignition chamber: dull red -> orange -> white-hot through its slots
	var glow_e := 0.15
	var glow_c := Color(0.6, 0.08, 0.02)
	match flame_state:
		FL_CHARGING, FL_VENTING:
			glow_e = (0.15 + 3.5 * pow(c, 1.5)) * (0.75 + 0.5 * v + surge)
			glow_c = Color(0.6, 0.08, 0.02).lerp(Color(1.6, 0.6, 0.1), clampf(c * 2.0, 0.0, 1.0)) if c < 0.5 else Color(1.6, 0.6, 0.1).lerp(Color(2.2, 1.8, 0.9), (c - 0.5) * 2.0)
		FL_FIRING:
			glow_e = 2.8 + 2.6 * _fl_k + 2.0 * maxf(_fl_ksurge, 0.0)      # (the roar's own throb)
			glow_c = Color(2.2, 1.8, 0.9)
		FL_HOT:
			glow_e = 4.0
			glow_c = Color(2.2, 1.8, 0.9)
	if ti >= 4:
		glow_c = glow_c.lerp(pal["core"] * 0.7, clampf(c, 0.0, 1.0) * 0.8)
	var target_e := glow_e
	_fl_glow = target_e if target_e > _fl_glow else lerpf(_fl_glow, target_e, 1.0 - exp(-delta / 0.5))
	for g in _fl_list(m, "chamber_glow"):
		_fl_emit(g, glow_c, _fl_glow)
	var throat: MeshInstance3D = m.get("nozzle_throat")
	if throat != null:
		var te := (1.0 + 2.6 * _fl_k) if flame_state == FL_FIRING else _fl_glow * 0.3
		_fl_emit(throat, Color(0.8, 0.12, 0.02).lerp(pal["mid"] * 0.5, 0.5 if ti >= 4 else 0.0), te)
	var glass: MeshInstance3D = m.get("fuel_glass")
	if glass != null:
		var gc: Color = TIERS[ti]["glow"] if ti == 6 else (Color(1.0, 0.55, 0.1) if ti == 0 else TIERS[ti]["col"])
		var fuel := 1.0 if reloading > 0.0 else float(mags[cur]) / float(DEFS[cur]["mag"])
		_fl_emit(glass, gc, 0.1 + 1.2 * fuel)
	# the gauge needle climbs with the pressure, the valve opens on the ignition
	var needle: Node3D = m.get("gauge_needle")
	if needle != null:
		var gmin := float(m.get("gauge_min", -2.3))
		var gmax := float(m.get("gauge_max", 0.7))
		var gp := c if flame_state != FL_FIRING else 1.0
		var jit := (0.03 if flame_state == FL_CHARGING else 0.05) * (0.5 + v) if flame_state != FL_IDLE else 0.0
		needle.rotation.z = lerpf(needle.rotation.z, lerpf(gmin, gmax, gp) + randf_range(-jit, jit), 1.0 - exp(-18.0 * delta))
	var valve: Node3D = m.get("valve")
	if valve != null:
		var vo := float(m.get("valve_open", -1.4))
		_fl_valve = move_toward(_fl_valve, 1.0 if flame_state == FL_FIRING else 0.0, delta / (0.15 if flame_state == FL_FIRING else 0.3))
		valve.rotation.z = vo * _fl_valve
	var trig: Node3D = m.get("trigger")
	if trig != null and reloading <= 0.0:
		trig.rotation.x = lerpf(trig.rotation.x, float(m.get("trigger_pull", -0.25)) if want else 0.0, 1.0 - exp(-25.0 * delta))
	# steam and gas hissing out of the relief vents
	_fl_vent_t -= delta
	var vent_k := 0.0
	if flame_state == FL_CHARGING:
		vent_k = clampf(c * c * 0.8 + surge * 3.0, 0.0, 1.0)
	elif _fl_vent_t > 0.0 or flame_state == FL_VENTING and c > 0.05:
		vent_k = clampf(maxf(_fl_vent_t / 0.6, c), 0.0, 1.0)
	var cb := camera.global_basis
	var root: Node3D = m["root"]
	for k in _fl_vents.size():
		var vp: GPUParticles3D = _fl_vents[k]
		var side := -1.0 if k == 0 else 1.0
		vp.emitting = vent_k > 0.03 and switching <= 0.0
		if vp.emitting:
			vp.amount_ratio = vent_k
			var at := root.global_transform * Vector3(0.075 * side, 0.03, 0.02)
			var out := (root.global_basis * Vector3(side, 0.1, 0.0)).normalized()
			vp.global_transform = Transform3D(Basis.looking_at(out, cb.y if absf(out.dot(cb.y)) < 0.95 else cb.x), at)
	# the hands straining on the grips
	var lh: Node3D = m.get("lh")
	if lh != null and m.has("lh_rest") and reloading <= 0.0 and switching <= 0.0:
		var strain := 0.0
		if flame_state == FL_CHARGING:
			strain = 0.008 * c * c + 0.006 * surge
		elif flame_state == FL_FIRING:
			strain = 0.004 + 0.005 * _fl_k
		# the strain is in the fingers, not the hand (a hand shaken about its grip goes into it): the
		# fist stays on its hold and the fingers tremble on the grip, easing a hair off it and back
		# (never closing past the hold, which is already on the surface)
		var sk := _skel(lh)
		if sk != null:
			var k := clampf(strain / 0.012, 0.0, 1.0)
			if k > 0.001:
				lh.transform = m["lh_rest"]
				lh.set_meta("open_w", -1.0)
				Models.hand_open(sk, 0.0)
				for f in range(2, 6):
					var th := 0.5 + 0.5 * sin(tnow * TAU * (7.0 + f * 1.3) + f * 1.7)
					Models.digit(sk, f, -0.045 * k * th, 1.0)
			elif float(lh.get_meta("open_w", 0.0)) < 0.0:
				lh.transform = m["lh_rest"]
				_restore_hold(lh)
	if Game.hud and Game.hud.has_method("set_charge"):
		var shown := c if (flame_state == FL_CHARGING or flame_state == FL_HOT or flame_state == FL_VENTING) else 0.0
		if absf(shown - _fl_charge_sent) > 0.001 or shown > 0.0:
			_fl_charge_sent = shown
			Game.hud.set_charge(shown, flame_state, ti)


func _fl_list(m: Dictionary, key: String) -> Array:
	var v = m.get(key)
	if v == null:
		return []
	if v is Array:
		return v
	return [v]


func _fl_emit(mi, col: Color, energy: float) -> void:
	if mi == null or not is_instance_valid(mi) or not (mi is MeshInstance3D):
		return
	var mat = (mi as MeshInstance3D).material_override
	if mat is ShaderMaterial:
		(mat as ShaderMaterial).set_shader_parameter("emission", col)
		(mat as ShaderMaterial).set_shader_parameter("emission_energy", energy)
	elif mat is StandardMaterial3D:
		(mat as StandardMaterial3D).emission_enabled = true
		(mat as StandardMaterial3D).emission = col
		(mat as StandardMaterial3D).emission_energy_multiplier = energy


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE:
		_wait_grids()
	if what == NOTIFICATION_PAUSED:
		_flame_abort(true)       # a pause puts it out, silently
		_fl_vent_t = 0.0
		for vp in _fl_vents:
			(vp as GPUParticles3D).emitting = false
		if Game.hud and Game.hud.has_method("set_charge"):
			_fl_charge_sent = 0.0
			Game.hud.set_charge(0.0, FL_IDLE, 0)


## Leaving the tree (quit, restart, map change): wait for every hand contact grid still being
## sampled on a worker thread (_start_grids) and keep its result, so no WorkerThreadPool task is
## left running or unwaited when the scene and its scripts go away (that aborted Godot at quit).
func _wait_grids() -> void:
	for m in models:
		if m == null or not is_instance_valid(m.get("root")) or not (m["root"] is Node3D):
			continue
		var root: Node3D = m["root"]
		var nodes: Array = [root]
		nodes.append_array(root.find_children("*", "", true, false))
		for n in nodes:
			for k in (n as Node).get_meta_list():
				if String(k) != "contact_grid" and not String(k).begins_with("body_grid"):
					continue
				var j = (n as Node).get_meta(k)
				if j is Dictionary and (j as Dictionary).has("task"):
					WorkerThreadPool.wait_for_task_completion(j["task"])
					(n as Node).set_meta(k, j["out"][0])


# ------------------------------------------------------------ reload / switch / ammo

func start_reload() -> void:
	if busy() or lowered:
		return
	var d: Dictionary = DEFS[cur]
	if mags[cur] >= int(d["mag"]):
		return
	if reserves[cur] <= 0:
		Game.hud.toast("No reserve ammo - find an ammo crate")
		Sfx.play("empty")
		return
	_beam_stop()
	_flame_abort()               # the reload vents the chamber: the 3 s charge starts from 0 after it
	reload_style = _style(d)
	reload_empty = mags[cur] == 0
	reload_ev = {}
	reload_total = float(d["reload"])
	if reload_style == "shell":
		shell_plan = mini(int(d["mag"]) - mags[cur], reserves[cur])
		shell_done = 0
		reload_total = SHELL_LEAD + SHELL_PER * shell_plan + SHELL_TAIL
	var rs = _reload_script(d["model"])
	if rs != null:
		reload_total = maxf(float(rs.length(self, d, reload_empty)), 0.2)
	reloading = reload_total
	if _fl_log and is_flamer():
		print("FLAME reload start t=%.3f length=%.3f empty=%s" % [_fl_now(), reload_total, reload_empty])
	reload_slam = false
	burst_left = 0
	pump_t = -1.0
	_reset_reload_parts(models[cur])
	if rs != null:
		rs.begin(self, models[cur], d)
	else:
		Sfx.play("click", -4.0)


func _style(d: Dictionary) -> String:
	match d["model"]:
		"revolver", "finest":
			return "cyl"
		"elephant":
			return "break"
		"shotgun":
			return "shell"
		"rpg", "sawbow":
			return "rocket"
	return "mag"


func _restore_mag(loaded: bool = false) -> void:
	for i in models.size():
		if models[i] == null:
			continue
		var m: Dictionary = models[i]
		if m["mag"] == null:
			continue
		var vis := true
		if DEFS[i]["model"] == "rpg" or DEFS[i]["model"] == "sawbow":
			vis = mags[i] > 0 or (loaded and i == cur)
		(m["mag"] as Node3D).visible = vis


## Put every part the reload moves back where it belongs.
func _reset_reload_parts(m: Dictionary) -> void:
	if m.has("lh_rest"):
		(m["lh"] as Node3D).transform = m["lh_rest"]
		_restore_hold(m["lh"])
	if m.get("rh") != null:
		(m["rh"] as Node3D).transform = m["rh_rest"]
		_lift_forearm(m)
		_restore_hold(m["rh"])
	var rs = _reload_script(String((m["root"] as Node3D).get_meta("model", "")))
	if rs != null:
		rs.reset(self, m)
	if m.has("mag_rest"):
		(m["mag"] as Node3D).transform = m["mag_rest"]
	if m["crane"] != null:
		(m["crane"] as Node3D).rotation = Vector3.ZERO
	if m["ejector"] != null:
		(m["ejector"] as Node3D).position = Vector3.ZERO
	for rd in m["rounds"]:
		(rd as Node3D).visible = true
	for c in m["breech"]:
		(c as Node3D).visible = true
	if m["loader"] != null:
		(m["loader"] as Node3D).visible = false
	if m["held"] != null:
		(m["held"] as Node3D).visible = false


func _finish_reload() -> void:
	if _fl_log and is_flamer():
		print("FLAME reload done t=%.3f" % _fl_now())
	reloading = 0.0
	_commit_rounds()
	_reset_reload_parts(models[cur])
	_restore_mag()
	if reload_style == "shell" and reload_empty:
		pump_t = 0.05   # rack it to chamber the first shell


## Move the rounds from the reserve into the gun (once the fresh mag, cell, round or blade is
## in: _slam() calls it at the seat, so a reload cut off after the seat keeps them; the
## shotgun counts its shells one by one instead).
func _commit_rounds() -> void:
	if reload_style == "shell":
		return
	var take: int = mini(int(DEFS[cur]["mag"]) - mags[cur], reserves[cur])
	if take > 0:
		mags[cur] += take
		reserves[cur] -= take


## Stop a reload part-way (shotgun interrupted by the trigger): keep what's loaded.
func _end_reload() -> void:
	reloading = 0.0
	_reset_reload_parts(models[cur])
	if reload_empty and mags[cur] > 0:
		pump_t = 0.05


func _force_switch(i: int) -> void:
	if i == cur:
		return
	_model(i)            # (normally built already, by _prebuild_step)
	switching = 0.0
	reloading = 0.0
	_beam_stop()
	_flame_abort()
	_reset_reload_parts(models[cur])
	_restore_mag()
	pump_t = -1.0
	burst_left = 0
	switch_to = i
	switching = SWITCH_T


func switch_weapon(i: int) -> void:
	if i < 0 or i >= DEFS.size() or i == cur or not owned.has(i) or switching > 0.0:
		return
	_force_switch(i)


func select_slot(slot: int) -> void:
	if slot < owned.size():
		switch_weapon(owned[slot])


func cycle(dirn: int) -> void:
	var k := owned.find(cur)
	switch_weapon(owned[posmod(k + dirn, owned.size())])


## Take generic rounds from a crate. Current weapon first. Returns rounds used.
func resupply(available: int) -> int:
	var used := 0
	var order: Array = [cur]
	for i in owned:
		if i != cur:
			order.append(i)
	for i in order:
		var d: Dictionary = DEFS[i]
		var each := int(d["ammo_cost"])
		var need := int(d["reserve_max"]) - int(reserves[i])
		var can := mini(need, (available - used) / each)
		if can > 0:
			reserves[i] += can
			used += can * each
	return used


# ------------------------------------------------------------ reload animation
# Each reload style is a short timeline over t = 0..1 (the shotgun's is in
# seconds, one cycle per shell). It returns a pose for the gun (added to the
# spring anchors, so the whole thing still wobbles) and moves the left hand,
# the magazine and the other loose parts directly, in the gun's own space.

## Keyframed motion through the poses (time, Vector3) as one smooth curve: a
## Hermite spline with Catmull-Rom tangents (scaled to each key's spacing in
## time), so the hands and gun carry their momentum through a pose instead of
## stopping dead at every key. The first and last keys, and any key held
## (the same pose either side of it), get zero velocity, so holds stay still.
static func _kf(t: float, keys: Array) -> Vector3:
	var n := keys.size()
	if t <= float(keys[0][0]):
		return keys[0][1]
	if t >= float(keys[n - 1][0]):
		return keys[n - 1][1]
	var i := 1
	while i < n - 1 and t > float(keys[i][0]):
		i += 1
	var t0 := float(keys[i - 1][0])
	var t1 := float(keys[i][0])
	var p0: Vector3 = keys[i - 1][1]
	var p1: Vector3 = keys[i][1]
	var dt := maxf(t1 - t0, 0.0001)
	if p0.is_equal_approx(p1):
		return p0
	var u := clampf((t - t0) / dt, 0.0, 1.0)
	var m0 := _kf_tan(keys, i - 1) * dt
	var m1 := _kf_tan(keys, i) * dt
	var u2 := u * u
	var u3 := u2 * u
	return p0 * (2.0 * u3 - 3.0 * u2 + 1.0) + m0 * (u3 - 2.0 * u2 + u) + p1 * (-2.0 * u3 + 3.0 * u2) + m1 * (u3 - u2)


## The curve's velocity at key i (per unit of t).
static func _kf_tan(keys: Array, i: int) -> Vector3:
	var n := keys.size()
	if i <= 0 or i >= n - 1:
		return Vector3.ZERO
	var pp: Vector3 = keys[i - 1][1]
	var pc: Vector3 = keys[i][1]
	var pn: Vector3 = keys[i + 1][1]
	if pc.is_equal_approx(pp) or pc.is_equal_approx(pn):
		return Vector3.ZERO                        # a hold: arrive and leave at rest
	var span := maxf(float(keys[i + 1][0]) - float(keys[i - 1][0]), 0.0001)
	var v := (pn - pp) / span
	# don't overshoot on a turnaround (the pose is a peak or valley in some axis)
	for ax in 3:
		if (pc[ax] - pp[ax]) * (pn[ax] - pc[ax]) <= 0.0:
			v[ax] = 0.0
	return v


static func _kf1(t: float, keys: Array) -> float:
	var vk: Array = []
	for k in keys:
		vk.append([k[0], Vector3(float(k[1]), 0, 0)])
	return _kf(t, vk).x


func _once(key: String, cond: bool) -> bool:
	if cond and not reload_ev.has(key):
		reload_ev[key] = true
		return true
	return false


# ---- the hands' toolkit (every reload uses these; see the list above _reload_script) ----------

func _hnode(m: Dictionary, side: String) -> Node3D:
	return m.get("lh") if side == "l" else m.get("rh")


func _hrest(m: Dictionary, side: String) -> Transform3D:
	return m["lh_rest"] if side == "l" else m["rh_rest"]


static func _skel(h: Node3D) -> Skeleton3D:
	return h.get_meta("hand_skel") if h != null and h.has_meta("hand_skel") else null


## A hand to `pos` (gun root space), turned by `rot` (euler, from its rest), side "l" / "r".
## The gun's own turn is countered so the hand keeps its bearing in the view, and the forearm is
## kept hanging toward the body: swung about the WRIST (never up across the view, never out past
## the gun), the hand bone turned back by as much so the palm stays where it was put, as far as
## the wrist's limits allow (`keep_palm` false: what the wrist can't take turns the hand too).
## Back at its rest (within a few mm, no turn) it is exactly its hold, wrist and all (C5).
func _hand(m: Dictionary, pos: Vector3, rot: Vector3 = Vector3.ZERO, side: String = "l", keep_palm: bool = true) -> void:
	var h := _hnode(m, side)
	if h == null:
		return
	var rest := _hrest(m, side)
	var away := pos.distance_to(rest.origin)
	var k := smoothstep(0.003, 0.03, away + rot.length() * 0.06)
	# (the gun's actual turn, minus its everyday sway; none on the hold itself)
	var counter := (r - (anchor_r - _pose_r)) * k
	var b := Basis.from_euler(counter).inverse() * rest.basis * Basis.from_euler(rot)
	h.transform = Transform3D(b, pos)
	if side == "l":
		_hand_open(h, smoothstep(0.03, 0.1, away) * 0.7)
	_hang(h, PI, keep_palm, k)


## Hand node h's forearm swung down toward the body about the wrist, until its direction to the
## elbow (camera space) is at most -0.45 up and at least 0.2 back; by at most `most` rad, times
## `k`, but always at least as far as keeps the elbow below the wrist (HANG_Y up). The hand bone
## turns back by the same amount (the palm stays put) as far as the wrist's
## limits allow (Models.wrist_excess; a wrist already past them may not go further); with
## `keep_palm` false the rest of the turn takes the hand along. Starts from h's transform as it is
## and the wrist's base bend (_wrist), so call it once a frame after placing the node.
func _hang(h: Node3D, most: float = PI, keep_palm: bool = true, k: float = 1.0) -> void:
	var sk := _skel(h)
	if sk == null:
		return
	var hb := sk.find_bone("hand")
	var base := _wrist_base(sk)
	sk.set_bone_pose_rotation(hb, base)
	sk.set_meta("wrist_turn", Quaternion.IDENTITY)
	if not h.has_meta("elbow") or not h.is_inside_tree() or camera == null:
		return
	var par := h.get_parent() as Node3D
	var nx := h.transform
	var sx: Transform3D = nx * sk.transform                         # skeleton -> the hand's parent
	var hg: Transform3D = sk.get_bone_global_pose(hb)
	var wp: Vector3 = sx * hg.origin                                 # the wrist
	var el: Vector3 = nx * (h.get_meta("elbow") as Vector3)         # where the forearm runs to
	var to_cam := (camera.global_basis.inverse() * par.global_basis).orthonormalized()
	var d_cam: Vector3 = (to_cam * (el - wp)).normalized()
	var want := d_cam
	want.y = minf(want.y, -0.45)
	want.z = maxf(want.z, 0.2)
	want = want.normalized()
	# (however little of the hang `k` asks for, an elbow never ends up above its wrist: HANG_Y)
	var low := d_cam
	low.y = minf(low.y, HANG_Y)
	low = low.normalized()
	var ang := d_cam.angle_to(want) * k
	if d_cam.angle_to(low) > ang:
		ang = d_cam.angle_to(low)
		want = low
	ang = minf(ang, most)
	var axis := d_cam.cross(want)
	if ang < 0.004 or axis.length() < 1e-5:
		return
	axis = axis.normalized()
	var sd := String(sk.get_meta("side", "r"))
	var sb := sx.basis.orthonormalized()
	var pb := sk.get_bone_parent(hb)
	var pg: Basis = sk.get_bone_global_pose(pb).basis.orthonormalized() if pb >= 0 else Basis()
	var hgb := hg.basis.orthonormalized()
	var ex0 := Models.wrist_excess(sd, base)
	# the hand bone's local rotation that keeps the hand where it is with the arm turned by a
	var keep := func(a: float) -> Quaternion:
		var rp: Basis = to_cam.inverse() * Basis(axis, a) * to_cam
		return (pg.inverse() * sb.inverse() * rp.inverse() * sb * hgb).orthonormalized().get_rotation_quaternion()
	var a_w := ang
	if Models.wrist_excess(sd, keep.call(ang)) > ex0 + 0.01:
		var lo := 0.0
		var hi := ang
		for it in 8:
			var mid := (lo + hi) * 0.5
			if Models.wrist_excess(sd, keep.call(mid)) > ex0 + 0.01:
				hi = mid
			else:
				lo = mid
		a_w = lo
	var a_all := ang if not keep_palm else a_w
	var rp_all: Basis = to_cam.inverse() * Basis(axis, a_all) * to_cam
	h.transform = Transform3D(rp_all, wp - rp_all * wp) * nx
	var q: Quaternion = keep.call(a_w)
	sk.set_bone_pose_rotation(hb, q)
	sk.set_meta("wrist_turn", q * base.inverse())


## The wrist's own bend before any forearm turn: the hold's, or as _wrist / hold_blend left it.
static func _wrist_base(sk: Skeleton3D) -> Quaternion:
	return sk.get_meta("wrist_base", sk.get_meta("wrist_hold", Quaternion.IDENTITY))


## Relax a hand's wrist from its hold's bend toward straight (w 0 = the hold, 1 = straight; study_0
## item 7): ramp it 0 -> 1 as the hand leaves the gun and 1 -> 0 as it comes back. The forearm (the
## node) stays, so the hand moves with it: call it before _hand (which turns the arm from this
## bend). hand_pose / hand_apply take the same w and place the PALM instead.
func _wrist(m: Dictionary, side: String, w: float) -> void:
	var sk := _skel(_hnode(m, side))
	if sk == null:
		return
	var q := _wrist_q(sk, w)
	if w <= 0.0:
		sk.remove_meta("wrist_base")
	else:
		sk.set_meta("wrist_base", q)
	sk.set_bone_pose_rotation(sk.find_bone("hand"), (sk.get_meta("wrist_turn", Quaternion.IDENTITY) as Quaternion) * q)


static func _wrist_q(sk: Skeleton3D, w: float) -> Quaternion:
	return (sk.get_meta("wrist_hold", Quaternion.IDENTITY) as Quaternion).slerp(Quaternion.IDENTITY, clampf(w, 0.0, 1.0))


## The shooting hand stays on its grip while a reload turns the gun, but its forearm swings
## down toward the body about the wrist (the wrist bends: the "hand" bone turned back by
## the same amount, within its limits), so a gun rolled or turned in never leaves the arm sticking
## out sideways across the view. At most `most` rad. Call it every frame of the turn; reset puts it back.
func _drop_forearm(m: Dictionary, most: float = 0.7) -> void:
	var rh: Node3D = m.get("rh")
	if rh == null:
		return
	rh.transform = m["rh_rest"]
	_hang(rh, most, true)


## Undo _drop_forearm (the hand's wrist back as its hold had it).
func _lift_forearm(m: Dictionary) -> void:
	var sk := _skel(m.get("rh"))
	if sk == null:
		return
	sk.set_meta("wrist_turn", Quaternion.IDENTITY)
	sk.set_bone_pose_rotation(sk.find_bone("hand"), _wrist_base(sk))


## The hand's fingers and wrist exactly as they hold the gun again (after a reload's work).
func _restore_hold(hand: Node3D) -> void:
	var sk := _skel(hand)
	if sk != null:
		hand.set_meta("open_w", 0.0)
		Models.hand_open(sk, 0.0)
		sk.remove_meta("wrist_base")
		sk.set_meta("wrist_turn", Quaternion.IDENTITY)
		sk.set_bone_pose_rotation(sk.find_bone("hand"), sk.get_meta("wrist_hold", Quaternion.IDENTITY))


## The support hand's fingers loosen off the gun while it's away fetching (0 = its hold).
func _hand_open(lh: Node3D, w: float) -> void:
	if not lh.has_meta("hand_skel") or absf(float(lh.get_meta("open_w", 0.0)) - w) < 0.02:
		return
	lh.set_meta("open_w", w)
	Models.hand_open(lh.get_meta("hand_skel"), w)


# ---- placing a hand by its palm (any reload, either hand) -------------------------------------
# A pose is a Dictionary: the hand BONE's frame in the gun root's space ("q" its rotation, "pos"
# the wrist joint), "off" the grip point it was placed by (hand-bone space), "f" the fingers
# [open 0..1, thumb, index, middle, ring, little curls past that (rad), thumb spread], "w" the
# wrist's relax (0 the hold's bend .. 1 straight), "hold"/"hw" a baked second hold and its weight.
# Build them with hand_pose / hand_rest / hand_on, blend with hand_mix / hand_path, put the hand
# there with hand_apply (which also hangs the forearm and can run _clear_hand).

const GRIP_POINTS := ["wrist", "palm", "heel", "knuckle", "hook", "pinch", "thumb", "index", "mid", "ring", "little"]


static func _fingers(f: Array) -> Array:
	var out := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for i in mini(f.size(), 7):
		out[i] = float(f[i])
	return out


## Pose the fingers as `f` (see above) on top of the hand's hold.
static func _set_fingers(sk: Skeleton3D, f: Array) -> void:
	Models.hand_open(sk, f[0])
	for k in 5:
		if absf(f[k + 1]) > 0.002 or (k == 0 and absf(f[6]) > 0.002):
			Models.digit(sk, k + 1, f[k + 1], 1.0, f[6] if k == 0 else 0.0)


## The hand's frame in its hand bone's space with fingers `f` (cached per hand, hold and
## fingers): "n" the palm's normal (out of the palm), "a" the metacarpal axis (wrist -> middle
## knuckle), and the grip points (GRIP_POINTS): "wrist" the joint, "palm" the palm's skin at its
## middle, "heel" its skin near the wrist, "knuckle" the middle knuckle's joint, "hook" the inside
## of the middle and ring fingers' middle joints (a charging handle, a strap), "pinch" between the
## thumb's and the index finger's pads, "thumb" .. "little" each digit's pad.
func hand_frame(m: Dictionary, side: String, f: Array = []) -> Dictionary:
	var h := _hnode(m, side)
	var sk := _skel(h)
	if sk == null:
		return {}
	f = _fingers(f)
	var key := "%s|%s" % [sk.get_meta("hold_name", ""), str(f.map(func(x): return snappedf(x, 0.01)))]
	var cache: Dictionary = sk.get_meta("frames", {})
	if cache.has(key):
		return cache[key]
	var sd := String(sk.get_meta("side", "r"))
	var rig: Dictionary = Models._hand_rig(sd)
	var heads: Dictionary = rig["heads"]
	var js: Dictionary = Models._hr_cache["json"][sd]
	var ax: Array = Models._palm_axes(sd)
	var n0: Vector3 = ax[0]
	# the fingers as asked (the hand's own pose put back after)
	var saved := []
	for bn in Models.HAND_BONES_F:
		saved.append(sk.get_bone_pose_rotation(sk.find_bone(bn)))
	_set_fingers(sk, f)
	var hb := sk.find_bone("hand")
	var to_h: Transform3D = sk.get_bone_global_pose(hb).affine_inverse()     # skeleton -> hand bone
	var at := func(bn: String, p_rest: Vector3) -> Vector3:
		return to_h * (sk.get_bone_global_pose(sk.find_bone(bn)) * (p_rest - (heads[bn] as Vector3)))
	var tip := func(fi: int) -> Vector3:
		var tp: Array = js["tips"][str(fi)]
		return Vector3(tp[0], tp[1], tp[2])
	var pad := func(fi: int) -> Vector3:
		var h3: Vector3 = heads["f%d_3" % fi]
		var p: Vector3 = h3.lerp(tip.call(fi), 0.65) + (n0 * 0.006 if fi > 1 else Vector3.ZERO)
		return at.call("f%d_3" % fi, p)
	var hh: Vector3 = heads["hand"]
	var k3: Vector3 = heads["f3_1"]
	# the palm's skin: the hand bone's palm-side flesh samples (their rest normals along the palm's)
	var fl: Dictionary = Models._flesh(sd)
	var pc := Vector3.ZERO
	var hc := Vector3.ZERO
	var npc := 0
	var nhc := 0
	if fl.has("hand"):
		var d: Dictionary = fl["hand"]
		var oo: PackedVector3Array = d["o"]
		var nn: PackedVector3Array = d["n"]
		var bb: PackedInt32Array = d["b"]
		var names: Array = rig["names"]
		var ln := (k3 - hh).length()
		for s in nn.size():
			if nn[s].dot(n0) < 0.6:
				continue
			var p: Vector3 = (heads[names[bb[s * 4]]] as Vector3) + oo[s * 4]
			var t := (p - hh).dot((k3 - hh).normalized()) / ln
			if t > 0.35 and t < 0.8:
				pc += p
				npc += 1
			elif t <= 0.3:
				hc += p
				nhc += 1
	var palm_r: Vector3 = (pc / npc) if npc > 0 else hh.lerp(k3, 0.6) + n0 * 0.015
	var heel_r: Vector3 = (hc / nhc) if nhc > 0 else hh.lerp(k3, 0.22) + n0 * 0.016
	var hook := Vector3.ZERO
	for fi in [3, 4]:
		var g: Transform3D = sk.get_bone_global_pose(sk.find_bone("f%d_2" % fi))
		hook += to_h * (g.origin + g.basis * (n0 * 0.009))
	# (n0 and the metacarpal axis are rest-space directions; the bones rest unturned, so they are
	# the hand bone's own, whatever the wrist's bend now)
	var out := {"n": n0.normalized(), "a": (k3 - hh).normalized(),
		"wrist": Vector3.ZERO, "palm": at.call("hand", palm_r), "heel": at.call("hand", heel_r), "knuckle": at.call("f3_1", k3),
		"hook": hook * 0.5, "thumb": pad.call(1), "index": pad.call(2), "mid": pad.call(3), "ring": pad.call(4), "little": pad.call(5)}
	out["pinch"] = ((out["thumb"] as Vector3) + (out["index"] as Vector3)) * 0.5
	for i in Models.HAND_BONES_F.size():
		sk.set_bone_pose_rotation(sk.find_bone(Models.HAND_BONES_F[i]), saved[i])
	cache[key] = out
	sk.set_meta("frames", cache)
	return out


## The camera's frame in the gun root's (the gun as it is turned right now).
func _cam_to_root(m: Dictionary) -> Basis:
	var root: Node3D = m["root"]
	if root.is_inside_tree() and camera != null:
		return (root.global_basis.orthonormalized().inverse() * camera.global_basis.orthonormalized()).orthonormalized()
	return Basis.from_euler(r).inverse()


static func _sq(z: Vector3, x: Vector3) -> Basis:
	var zz := z.normalized()
	var xx := (x - zz * x.dot(zz)).normalized()
	return Basis(xx, zz.cross(xx), zz)


## A pose for hand `side`: its grip point `grip` (GRIP_POINTS) on `at` (gun root space), the palm
## facing `palm_n` (root space: the palm's skin toward it), the forearm running toward `arm_cam`
## (camera space, wrist -> elbow: e.g. Vector3(-0.6, -0.6, 0.5) down, left and back), the fingers
## `fingers`, the wrist relaxed by `w` (1 straight). The palm's facing is exact; the forearm as
## near `arm_cam` as the palm allows (hand_apply then hangs it within the wrist's limits).
func hand_pose(m: Dictionary, side: String, at: Vector3, grip: String, palm_n: Vector3, arm_cam: Vector3, fingers: Array = [], w: float = 1.0) -> Dictionary:
	var sk := _skel(_hnode(m, side))
	var f := _fingers(fingers)
	if sk == null:
		return {"side": side, "q": Quaternion.IDENTITY, "pos": at, "off": Vector3.ZERO, "f": f, "w": w, "hold": "", "hw": 0.0, "aims": []}
	var fr := hand_frame(m, side, f)
	var hh: Vector3 = Models._hand_rig(String(sk.get_meta("side", "r")))["heads"]["hand"]
	var e_l: Vector3 = (_wrist_q(sk, w).inverse() * (-hh)).normalized()     # to the elbow, hand-bone space
	var arm_r := (_cam_to_root(m) * arm_cam).normalized()
	var bh := _sq(palm_n, arm_r) * _sq(fr["n"], e_l).inverse()
	var off: Vector3 = fr.get(grip, Vector3.ZERO)
	return {"side": side, "q": bh.get_rotation_quaternion(), "pos": at - bh * off, "off": off, "f": f, "w": w, "hold": "", "hw": 0.0, "aims": []}


## The pose of hand `side` on its hold (its rest: exactly where hand_apply snaps back to).
func hand_rest(m: Dictionary, side: String) -> Dictionary:
	var h := _hnode(m, side)
	var sk := _skel(h)
	if sk == null:
		var rt := _hrest(m, side)
		return {"side": side, "q": rt.basis.get_rotation_quaternion(), "pos": rt.origin, "off": Vector3.ZERO, "f": _fingers([]), "w": 0.0, "hold": "", "hw": 0.0, "aims": []}
	var hg := Transform3D(Basis(sk.get_meta("wrist_hold", Quaternion.IDENTITY) as Quaternion), sk.get_bone_global_pose(sk.find_bone("hand")).origin)
	var x: Transform3D = _hrest(m, side) * sk.transform * hg
	return {"side": side, "q": x.basis.orthonormalized().get_rotation_quaternion(), "pos": x.origin, "off": Vector3.ZERO, "f": _fingers([]), "w": 0.0, "hold": "", "hw": 0.0, "aims": []}


## The pose of hand `side` on an item held with baked second hold `name` (Models extra_holds:
## "mag", "vfg2"...), the item at `item_xf` (gun root space).
func hand_on(m: Dictionary, side: String, item_xf: Transform3D, name: String) -> Dictionary:
	var sk := _skel(_hnode(m, side))
	if sk == null or not Models.has_hold(sk, name):
		push_warning("hand_on: no hold %s" % name)
		return hand_rest(m, side)
	var x: Transform3D = item_xf * Models.hold_hand_xf(sk, name)
	return {"side": side, "q": x.basis.orthonormalized().get_rotation_quaternion(), "pos": x.origin, "off": Vector3.ZERO, "f": _fingers([]), "w": 0.0, "hold": name, "hw": 1.0, "aims": []}


## Blend two poses (w 0 = a): the grip point travels straight, the hand turns on the shortest arc.
static func hand_mix(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	w = clampf(w, 0.0, 1.0)
	var fa: Array = a["f"]
	var fb: Array = b["f"]
	var f: Array = []
	for i in fa.size():
		f.append(lerpf(fa[i], fb[i], w))
	var qa: Quaternion = a["q"]
	var qb: Quaternion = b["q"]
	var q := qa.slerp(qb, w)
	var off: Vector3 = (a["off"] as Vector3).lerp(b["off"], w)
	var at_a: Vector3 = (a["pos"] as Vector3) + Basis(qa) * off
	var at_b: Vector3 = (b["pos"] as Vector3) + Basis(qb) * off
	var hold: String = b["hold"] if b["hold"] != "" else a["hold"]
	var hwa: float = a["hw"] if a["hold"] == hold else 0.0
	var hwb: float = b["hw"] if b["hold"] == hold else 0.0
	# the digit aims fade out of a and into b (the same digit on both: toward a's target, then b's)
	var aims := []
	for x in a.get("aims", []):
		aims.append([x[0], x[1], x[2], float(x[3]) * (1.0 - w)])
	for x in b.get("aims", []):
		aims.append([x[0], x[1], x[2], float(x[3]) * w])
	return {"side": a["side"], "pos": at_a.lerp(at_b, w) - Basis(q) * off, "q": q, "off": off, "f": f,
		"w": lerpf(a["w"], b["w"], w), "hold": hold, "hw": lerpf(hwa, hwb, w), "aims": aims}


## Pose p with digit `digit` (1 thumb .. 5 little) aimed: its pad (`pad` along its last bone, 1 =
## the tip) on `at` (gun root space; a magazine's catch, a charging handle, a cell latch), at full
## weight `w` (hand_mix fades it in and out). hand_apply bends it there after placing the hand.
static func hand_with_aim(p: Dictionary, digit: int, at: Vector3, pad: float = 0.6, w: float = 1.0) -> Dictionary:
	var out := p.duplicate()
	var aims: Array = (p.get("aims", []) as Array).duplicate()
	aims.append([digit, at, pad, w])
	out["aims"] = aims
	return out


## Digit `digit` of hand `side` (as it is placed now) bent to put its pad on `at` (gun root space),
## blended from its current bend by `w` (0 none, 1 all the way). The hand's base pose is left as it
## was (Models.aim_digit's "aimed" memory is put back), so _restore_hold / hand_open still undo it.
func hand_aim(m: Dictionary, side: String, digit: int, at: Vector3, w: float = 1.0, pad: float = 0.6, k2: float = 1.0, k3: float = 0.6) -> void:
	var h := _hnode(m, side)
	var sk := _skel(h)
	if sk == null or w <= 0.001 or digit < 1 or digit > 5:
		return
	var bs := [sk.find_bone("f%d_1" % digit), sk.find_bone("f%d_2" % digit), sk.find_bone("f%d_3" % digit)]
	var q0 := []
	for b in bs:
		q0.append(sk.get_bone_pose_rotation(b))
	var had = sk.get_meta("aimed") if sk.has_meta("aimed") else null
	Models.aim_digit(sk, digit, (h.transform * sk.transform).affine_inverse() * at, pad, k2, k3)
	if had == null:
		sk.remove_meta("aimed")
	else:
		sk.set_meta("aimed", had)
	if w < 0.999:
		for i in 3:
			sk.set_bone_pose_rotation(bs[i], (q0[i] as Quaternion).slerp(sk.get_bone_pose_rotation(bs[i]), w))
	h.set_meta("open_w", -1.0)


## The pose along `keys` [[s, pose], ...] (s rising) at s, eased between keys.
static func hand_path(s: float, keys: Array) -> Dictionary:
	if s <= float(keys[0][0]):
		return keys[0][1]
	for i in range(1, keys.size()):
		if s < float(keys[i][0]):
			var a: float = keys[i - 1][0]
			var b: float = keys[i][0]
			var x := clampf((s - a) / maxf(b - a, 0.0001), 0.0, 1.0)
			return hand_mix(keys[i - 1][1], keys[i][1], x * x * (3.0 - 2.0 * x))
	return keys[keys.size() - 1][1]


## Put hand `p["side"]` where pose p has it: fingers, wrist, then the node so the hand bone lands
## on the pose; then the forearm hung (`hang`) and, if `clear` names parts, _clear_hand against
## them (`push`: the way out, root space; ZERO: each part's own surface normal). On its rest pose
## the hand is exactly its hold.
func hand_apply(m: Dictionary, p: Dictionary, hang: bool = true, clear: Array = [], push: Vector3 = Vector3.ZERO) -> void:
	var side: String = p["side"]
	var h := _hnode(m, side)
	if h == null:
		return
	var sk := _skel(h)
	var rest := hand_rest(m, side)
	var hw: float = p["hw"]
	var hold: String = p["hold"]
	var f: Array = p["f"]
	var at_rest: bool = hw <= 0.0 and float(p["w"]) <= 0.0 and f.all(func(x): return absf(x) < 0.001) \
		and (p.get("aims", []) as Array).all(func(x): return float(x[3]) < 0.001) \
		and (p["pos"] as Vector3).distance_to(rest["pos"]) < 0.0005 and (p["q"] as Quaternion).angle_to(rest["q"]) < 0.002
	if sk == null or at_rest:
		h.transform = _hrest(m, side) if at_rest else Transform3D(Basis(p["q"] as Quaternion), p["pos"])
		if sk != null:
			_restore_hold(h)
		return
	h.set_meta("open_w", -1.0)
	_set_fingers(sk, f)
	var hb := sk.find_bone("hand")
	var wq := _wrist_q(sk, p["w"])
	if hold != "" and hw > 0.0:
		# toward the second hold: its fingers (from these) and its wrist
		var key := Models._hold_key(sk, hold)
		var to: Array = Models._hold_cache.get(key, [])
		for i in mini(to.size(), Models.HAND_BONES_F.size()):
			var bi := sk.find_bone(Models.HAND_BONES_F[i])
			sk.set_bone_pose_rotation(bi, sk.get_bone_pose_rotation(bi).slerp(to[i], hw))
		if Models._hold_cache.has(key + ":wrist"):
			wq = wq.slerp(Models._hold_cache[key + ":wrist"], hw)
	sk.set_meta("wrist_base", wq)
	sk.set_meta("wrist_turn", Quaternion.IDENTITY)
	sk.set_bone_pose_rotation(hb, wq)
	var hx := Transform3D(Basis(p["q"] as Quaternion), p["pos"])
	h.transform = hx * (sk.transform * sk.get_bone_global_pose(hb)).affine_inverse()
	if hang:
		_hang(h, PI, true, smoothstep(0.003, 0.03, (p["pos"] as Vector3).distance_to(rest["pos"])))
	for x in p.get("aims", []):
		hand_aim(m, side, int(x[0]), x[1], float(x[3]), float(x[2]))
	if not clear.is_empty():
		_clear_hand(m, side, clear, push)


## The last line of defence: if any of hand `side`'s flesh (palm, fingers, thumb, a proxy sample
## every 8 mm) is inside one of `parts`, push the hand out (the node, the root's space) far enough
## for every point to come out (+1 mm): along `push_dir` (root space) if given, else along the
## way out that clears them all with the shortest move (each point's own way out is the part's
## surface normal there; the depth-weighted mean and the deepest points' normals are tried); a
## few passes, at most `most` in all. Returns the push.
## `parts`: keys of m ("mag", "held", "crane", a builder's own...), Node3Ds, or "body" (the gun
## root minus m's moving items: mag, held, loader, rounds and the other parts named; the gunsmith's
## attachments are in it).
## Each part's surface grid is sampled once, in its own frame (Models.part_grid, on a worker
## thread as the gun is built: name them in the reload script's clear_parts()), and kept on it.
## (Reloads should place hands right in the first place; this only catches what slips through.)
func _clear_hand(m: Dictionary, side: String, parts: Array, push_dir: Vector3 = Vector3.ZERO, most: float = 0.03) -> Vector3:
	var h := _hnode(m, side)
	var sk := _skel(h)
	if sk == null:
		return Vector3.ZERO
	var root: Node3D = m["root"]
	var nodes := []
	for p in parts:
		var n = p if p is Node3D else (null if String(p) == "body" else m.get(String(p)))
		if n is Node3D:
			nodes.append(n)
	var items := []
	for p in parts:
		if p is String and p == "body":
			items.append([root, _body_grid(m, nodes)])
	for n in nodes:
		items.append([n, Models.part_grid(n)])
	# each part's frame in the root's (the parts may move, the hand's pose doesn't, below)
	var live := []
	for item in items:
		var pn: Node3D = item[0]
		var grid: Dictionary = item[1]
		if grid.is_empty() or not pn.is_visible_in_tree():
			continue
		var px := Transform3D.IDENTITY
		var n: Node = pn
		while n != null and n != root:
			px = (n as Node3D).transform * px
			n = n.get_parent()
		live.append([px, px.affine_inverse(), grid])
	if live.is_empty():
		return Vector3.ZERO
	# the hand's flesh (a sample every 8 mm), in the hand node's space: moving the node moves it all
	var bones := ["hand", "f1_1", "f1_2", "f1_3", "f2_1", "f2_2", "f2_3", "f3_1", "f3_2", "f3_3", "f4_1", "f4_2", "f4_3", "f5_1", "f5_2", "f5_3"]
	var local: PackedVector3Array = Models._flesh_pts(sk, bones, sk.transform, Models._globals(sk), 0.0, 0.008)[0]
	var hx0 := h.transform
	# what is inside with the node moved by `off` (root space): [worst depth, [[depth, way out], ...]]
	var measure := func(off: Vector3) -> Array:
		var hx := hx0
		hx.origin += off
		var pts: PackedVector3Array = hx * local
		var inside := []
		var worst := 0.0
		var amount := 0.0              # (all the points' depths: deeper than the probe reaches reads as its reach)
		for lv in live:
			var grid: Dictionary = lv[2]
			var bb: AABB = (grid["aabb"] as AABB).grow(0.002)
			var gparts: Array = grid.get("parts", [])
			var lp: PackedVector3Array = (lv[1] as Transform3D) * pts
			for q in lp:
				if not bb.has_point(q) or not Models._inside_parts(gparts, q):
					continue
				var pr := Models._probe(grid, q, 0.012)
				var o := Vector3(pr.x, pr.y, pr.z)
				if o == Vector3.ZERO:          # (deep inside, nothing in reach: out from the part's middle)
					o = (q - (grid["aabb"] as AABB).get_center()).normalized()
				var dep := maxf(-pr.w, Models.TOUCH + 0.0004)
				if dep <= Models.TOUCH + 0.0003:
					continue
				inside.append([dep, ((lv[0] as Transform3D).basis * o).normalized()])
				worst = maxf(worst, dep)
				amount += dep
		return [worst, inside, amount]
	var cur: Array = measure.call(Vector3.ZERO)
	var total := Vector3.ZERO
	# the back of the hand: a hand sunk into what it holds comes out the way its palm faces from
	var back: Vector3 = -Models._palm_normal(sk, hx0 * sk.transform)
	for it in 4:
		var worst: float = cur[0]
		var inside: Array = cur[1]
		if inside.is_empty():
			break
		var room := most - total.length()
		if room < 0.0005:
			break
		# the ways out to try: the given one; else the depth-weighted mean of the points' own ways
		# out, the back of the hand, the deepest points' own ways out (fewest left inside, then the
		# shortest move, first), each tried until one leaves the hand less deep
		var cands := []
		if push_dir != Vector3.ZERO:
			cands.append(push_dir.normalized())
		else:
			var sum := Vector3.ZERO
			for e in inside:
				sum += (e[1] as Vector3) * float(e[0])
			if sum.length() > 1e-6:
				cands.append(sum.normalized())
			cands.append(back)
			inside.sort_custom(func(x, y): return x[0] > y[0])
			for e in inside.slice(0, 4):
				if not cands.any(func(c): return (c as Vector3).dot(e[1]) > 0.97):
					cands.append(e[1])
		var tries := []
		for dir: Vector3 in cands:
			var step := 0.0
			for e in inside:
				var c: float = dir.dot(e[1])
				if c > 0.3:
					step = maxf(step, (float(e[0]) + 0.001) / c)
			if step <= 0.0:
				step = worst + 0.001
			step = minf(step, room)
			var left := 0.0
			for e in inside:
				left = maxf(left, float(e[0]) + 0.001 - step * dir.dot(e[1]))
			tries.append([maxf(left, 0.0) * 4.0 + step, dir * step])
		tries.sort_custom(func(x, y): return x[0] < y[0])
		# each of the likeliest few measured: the one that leaves the least flesh inside wins (a
		# shorter move on a tie); none better than now (by a fifth, or a shallower worst): stop
		var best_res: Array = []
		var best_mv := Vector3.ZERO
		for tr in tries.slice(0, 4):
			var res: Array = measure.call(total + (tr[1] as Vector3))
			if OS.has_environment("GP_CLEARDBG"):
				print("CLEAR it %d worst %.2f mm n %d try %s -> %.2f mm n %d" % [it, worst * 1000.0, inside.size(), (tr[1] as Vector3) * 1000.0, float(res[0]) * 1000.0, (res[1] as Array).size()])
			var better: bool = best_res.is_empty() or float(res[2]) < float(best_res[2]) - 0.0005 \
				or (absf(float(res[2]) - float(best_res[2])) <= 0.0005 and (tr[1] as Vector3).length() < best_mv.length())
			if better:
				best_res = res
				best_mv = tr[1]
			if (res[1] as Array).is_empty():
				break
		if best_res.is_empty() or not ((best_res[1] as Array).is_empty() or float(best_res[0]) < worst - 0.0002 or float(best_res[2]) < float(cur[2]) * 0.8):
			break
		total += best_mv
		cur = best_res
	h.position = hx0.origin + total
	return total


## The gun body's grid (the root's meshes minus its moving items and `also`), one per set of
## items left out, kept on the root; `start` only starts its sampling (worker thread).
func _body_grid(m: Dictionary, also: Array, start: bool = false) -> Dictionary:
	var root: Node3D = m["root"]
	var skip := also.duplicate()
	for k in ["mag", "held", "loader"]:
		if m.get(k) is Node3D:
			skip.append(m[k])
	for rd in m.get("rounds", []):
		skip.append(rd)
	var ids := []
	for x in skip:
		if not ids.has((x as Node).get_instance_id()):
			ids.append((x as Node).get_instance_id())
	ids.sort()
	var key := "body_grid_" + "_".join(PackedStringArray(ids.map(func(x): return str(x))))
	if start:
		Models.part_grid_start(root, skip, key)
		return {}
	return Models.part_grid(root, skip, key)


## Every hand frame (no reload running): while a long gun is lowered, both forearms hang toward the
## body about the wrists (their elbows well down); at any other time (the hold, a sprint, a switch,
## the recoil) a forearm whose elbow would rise above its wrist is swung just far enough down that
## it doesn't (HANG_Y), within the wrist's limits; a hold already below that is exactly itself.
const HANG_Y := -0.04
var _hang_k := 0.0
func _hold_hang(m: Dictionary, delta: float) -> void:
	var want := 0.0
	if switching <= 0.0 and (lowered or (player != null and (player.mounted != null or player.in_minigame or player.in_menu))):
		want = 1.0
	_hang_k = move_toward(_hang_k, want, delta * 4.0)
	# (a handgun's forearms only ever take the least turn: the shooting hand's heel sits on the
	# magazine's base and a shoulder stock's rods run back past that wrist)
	var hg: bool = (m["root"] as Node3D).get_meta("pistol", false)
	for side in ["l", "r"]:
		var h := _hnode(m, side)
		if h == null or _skel(h) == null:
			continue
		h.transform = _hrest(m, side)
		_hang(h, PI, true, 0.0 if hg else _hang_k)


func _slam(m: Dictionary, kick: Vector3) -> void:
	reload_slam = true
	_commit_rounds()             # the rounds are in from here on, even if the reload is cut off
	rv += kick
	pv += Vector3(0, 0.2, 0)
	_restore_mag(true)


## Play this gun's own reload sound for `ev` (audio/reloads.py).
## How hard each moment of a reload jolts the view.
const RELOAD_JOLT := {"release": 0.15, "out": 0.35, "in": 1.0, "rack": 1.0, "drop": 0.85, "pump": 0.9, "shell": 0.3,
	"open": 0.45, "eject": 0.4, "load": 0.4, "close": 0.9, "extract": 0.55, "grab": 0.35, "slide": 0.45, "seat": 1.0}


func _rsnd(ev: String, vol: float = -3.0) -> void:
	Sfx.play("r_%s_%s" % [DEFS[cur]["model"], ev], vol, 0.04)
	# the view jolts with it, heavier guns harder
	var heft := clampf(0.55 + float(DEFS[cur].get("power", 1.0)) * 0.3, 0.5, 1.4)
	player.reload_jolt(float(RELOAD_JOLT.get(ev, 0.4)) * heft)
	if Game.hud:
		Game.hud.gun_kick(float(RELOAD_JOLT.get(ev, 0.4)) * heft * 0.45)


## Fire `ev` early enough that the impact `hit_at` seconds into the sound lands
## on the animation frame `t_hit` (sounds are timed, the reload length varies).
func _rsnd_at(ev: String, t: float, t_hit: float, hit_at: float, vol: float = -3.0) -> void:
	if _once("snd_" + ev, t >= t_hit - hit_at / maxf(reload_total, 0.1)):
		_rsnd(ev, vol)


# ---- per-weapon reloads: scripts/reloads/<model>.gd
# Every weapon's reload is animated by its own file (the rig only times it, credits
# the rounds at the seat (_slam / _commit_rounds) or at the end, and resets the parts). The file is a script of static
# functions, all four required:
#
#   static func length(r, d: Dictionary, empty: bool) -> float
#       The reload's length in seconds (r.reload_total). `empty`: run dry (a
#       chambered round is gone too: drop the slide, rack the bolt...). For the
#       shotgun ("shell" style) r.shell_plan, the shells to load, is already set.
#   static func begin(r, m: Dictionary, d: Dictionary) -> void
#       Once at the start (after every part is back at rest): pick a variant,
#       set up state in r.reload_ev, play an opening sound.
#   static func anim(r, m: Dictionary, d: Dictionary, t: float, e: float) -> Array
#       Every frame while reloading: t is 0..1 through it, e the seconds since it
#       began. Pose the gun, both hands, the fingers and the moving parts, fire
#       the sounds and effects; return [dp, dr], the gun's position and rotation
#       offsets in camera space (added to the spring anchors, so it still sways).
#       Set r._pose_r = dr (the forearm constraint counters it).
#   static func reset(r, m: Dictionary) -> void
#       Put back every part this file moves that _reset_reload_parts doesn't
#       (it already restores both hands, their fingers, the mag, the crane, the
#       ejector, rounds, breech, loader and held). Called when the reload ends,
#       is interrupted (a weapon switch, the shotgun's trigger) or starts.
#
# The rig's toolkit (all on r):
#   r._kf(t, [[t0, Vector3], ...]) / r._kf1(t, [[t0, float], ...])  smooth keyframed curves
#   r._once(key, cond) -> bool       true the first frame cond holds (per reload)
#   r._hand(m, pos, rot, side, keep_palm)  a hand's node to pos (gun root space) turned by rot
#                                    (euler, from its rest); side "l" (default) or "r"; the
#                                    forearm kept hanging toward the body, turned about the WRIST
#                                    within its limits (the palm stays put); exactly the hold at rest
#   r._wrist(m, side, w)             the wrist relaxed from the hold's bend toward straight (0..1):
#                                    ramp 0 -> 1 leaving the gun, 1 -> 0 coming back (before _hand)
#   r._hand_open(m["lh"], w)         the support hand's fingers loosened (0 hold .. 1 open)
#   r._drop_forearm(m)               the shooting hand stays on the grip, its forearm swung down
#                                    about the wrist (for a gun turned in or rolled: every frame)
#   r._hang(hand_node, most, keep_palm, k)   that forearm rule on any hand node as it stands
#   Placing a hand by its PALM (either hand; the wrist's bend can't throw it off):
#   r.hand_pose(m, side, at, grip, palm_n, arm_cam, fingers, w) -> pose   grip point `grip`
#                                    ("palm", "heel", "knuckle", "hook", "pinch", "thumb", "index",
#                                    "mid", "ring", "little", "wrist") on `at` (root space), the palm's
#                                    skin facing palm_n (root), the forearm toward arm_cam (camera,
#                                    wrist -> elbow), fingers [open, thumb, index, middle, ring,
#                                    little, thumb spread], wrist relax w (1 straight)
#   r.hand_rest(m, side) / r.hand_on(m, side, item_xf, "mag")   the hold / a baked second hold
#   r.hand_mix(a, b, w) / r.hand_path(s, [[s0, pose], ...])     blends (eased between keys)
#   r.hand_with_aim(pose, digit, at, pad, w) -> pose   a digit's pad on a point (root space): a
#                                    catch, a latch, a charging handle (blends in and out with the pose)
#   r.hand_apply(m, pose, hang, clear_parts, push_dir)         put the hand there (fingers, wrist,
#                                    node), hang the forearm, bend the aimed digits, optionally _clear_hand
#   r.hand_aim(m, side, digit, at, w, pad)   aim one digit of a hand as it is placed now
#   r.hand_frame(m, side, fingers)   the palm's normal/axis and grip points (hand-bone space)
#   r._clear_hand(m, side, parts, push_dir, most) -> push    the backstop: any flesh inside the
#                                    named parts ("mag", "held", "body", a builder's node...) pushes
#                                    the hand out (part surface grids, sampled once, cached)
#   static func clear_parts() -> Array   (optional, in the reload script) the parts its
#                                    _clear_hand calls name: their grids are sampled on worker
#                                    threads as the gun is built, so the reload never waits on one
#   Models.digit(m[hand].get_meta("hand_skel"), f, curl, w)   one digit's work (1 thumb .. 5)
#   r._slam(m, kick)                 the seat: a rotational kick, shows the fresh mag and
#                                    credits the rounds (a reload cut off after it keeps them)
#   r._rsnd(ev, vol) / r._rsnd_at(ev, t, t_hit, hit_at, vol)   this gun's reload sound
#                                    "r_<model>_<ev>" (audio/reload/<model>_<ev>.ogg)
#   r._eject_shell(m, n), Fx.debris(...)  spent brass, a dropped mag
#   r._load_shells(d, due, tail)     the shotgun: count shells into the tube
#   r.bolt_hold = x                  hold the bolt/slide back x m this frame (>= 0)
#   r.bolt, r.bolt_v                 the bolt's spring (bolt = 0.055 then let go: it flies home)
#   r.rv, r.pv                       the gun's spring velocities (a shove: r.rv += Vector3(...))
#   r.reload_empty, r.reload_total, r.reloading, r.reload_ev, r.pump_t, r.player, r.camera
#   r.POUCH                          where the left hand fetches ammo from (off screen, root space)
#   m: "root", "bolt", "bolt_rest", "mag", "mag_rest", "lh", "lh_rest", "rh", "rh_rest", "crane",
#      "spin", "ejector", "rounds", "loader", "held", "breech", "port", "scale" + the builder's own
func _reload_script(model: String):
	if not _reloads.has(model):
		var path := "res://scripts/reloads/%s.gd" % model
		_reloads[model] = load(path) if model != "" and ResourceLoader.exists(path) else null
	return _reloads[model]


var _reloads := {}


func _reload_anim(m: Dictionary, d: Dictionary, delta: float) -> Array:
	var rs = _reload_script(d["model"])
	if rs != null:
		return rs.anim(self, m, d, clampf(1.0 - reloading / maxf(reload_total, 0.001), 0.0, 1.0), reload_total - reloading)
	return [Vector3.ZERO, Vector3.ZERO]        # (every gun has its own file)


## Count shells in as their cycles complete (robust to any frame rate); once the tube is
## full (or the reserve dry) the reload skips ahead to its last `tail` seconds.
func _load_shells(d: Dictionary, due: int, tail: float = SHELL_TAIL) -> void:
	while shell_done < due and reserves[cur] > 0 and mags[cur] < int(d["mag"]):
		shell_done += 1
		mags[cur] += 1
		reserves[cur] -= 1
		_rsnd("shell", -3.0)
		rv += Vector3(0.25, 0.0, 0.1)
	if (mags[cur] >= int(d["mag"]) or reserves[cur] <= 0) and reloading > tail:
		reloading = tail


