extends Node
## Global game state, collision layers and input bindings.

signal points_changed(value: int, delta: int)

const L_WORLD := 1
const L_PLAYER := 2
const L_ENEMY := 4
const L_BUILD := 8
const L_DEBRIS := 16
const L_PROJ := 32
const L_TRAP := 64
const L_SMALL := 128
const L_NAVWALL := 256   # destructible map walls that the navmesh routes around (until they break)

const START_POINTS := 1000
## PS2 models: round parts get more sides (a hexagonal barrel becomes a
## round one) and spheres more rings. Square things (4 or fewer) stay square.
static func segs(n: int) -> int:
	return n if n <= 4 else clampi(n * 2, 16, 32)


static func rings(n: int) -> int:
	return n if n <= 1 else clampi(n * 2, 8, 24)


## Colour levels per channel when dithering is on (fewer = coarser steps, so the
## ordered dither shows more): the 3D view, and the HUD and menus.
const DITHER_LEVELS := 15.0
const DITHER_LEVELS_UI := 11.0
const VIEW_SHRINK := 2       # PS2: twice the pixels of the old PS1 look (the dither stays, finer)

var world: Node3D
var player: Node
var hud: Node
var waves: Node
var main: Node
var leave_message := ""
var points := START_POINTS
var kills := 0
var started := false
# the selected level, and a start that should happen as soon as it has loaded
const MAPS := [
	{"id": "compound", "name": "THE COMPOUND", "desc": "The walled compound, the graveyard, the scrapyard maze and the houses out in the dark."},
	{"id": "forest", "name": "DARK FOREST", "desc": "Deep snow and black pines. A cabin, an abandoned camp, a frozen pond. You won't see them coming."},
	{"id": "foundry", "name": "THE FOUNDRY", "desc": "A dead steelworks that never went cold. Furnaces and molten iron in the hall, and around it a maze of low, crooked corridors."},
	{"id": "mine", "name": "COAL MINE", "desc": "A worked-out seam far underground. Winding, timbered tunnels and dead ends, pitch black. Bring a light."},
	{"id": "slaughterhouse", "name": "THE SLAUGHTERHOUSE", "desc": "A pig slaughterhouse shut down with everything still inside. Rotting pens, a kill floor awash with blood, a freezer with no light at all, and the pit. Bring a light."},
]
var map_id := "compound"
var pending_start := ""
var over := false
var mouse_sens := 0.0022
# saved settings (user://settings.cfg)
const SETTINGS_PATH := "user://settings.cfg"
var vol_master := 0.9
var vol_music := 0.75
var vol_sfx := 0.9
var fullscreen := false
var dither := true
var balaclava := "classic"
# hitch hunting (--hitch): time spent per frame in the expensive jobs, keyed by name
var hitch_on := false
var prof := {}


func pa(key: String, usec: int) -> void:
	prof[key] = int(prof.get(key, 0)) + usec      # the CUSTOMISE menu's look (ZMesh.BALACLAVAS)


func load_settings() -> void:
	var c := ConfigFile.new()
	if c.load(SETTINGS_PATH) == OK:
		vol_master = c.get_value("audio", "master", vol_master)
		vol_music = c.get_value("audio", "music", vol_music)
		vol_sfx = c.get_value("audio", "sfx", vol_sfx)
		mouse_sens = c.get_value("input", "mouse_sens", mouse_sens)
		fullscreen = c.get_value("video", "fullscreen", fullscreen)
		dither = c.get_value("video", "dither", dither)
		balaclava = c.get_value("look", "balaclava", balaclava)
	apply_settings()


func save_settings() -> void:
	var c := ConfigFile.new()
	c.set_value("audio", "master", vol_master)
	c.set_value("audio", "music", vol_music)
	c.set_value("audio", "sfx", vol_sfx)
	c.set_value("input", "mouse_sens", mouse_sens)
	c.set_value("video", "fullscreen", fullscreen)
	c.set_value("video", "dither", dither)
	c.set_value("look", "balaclava", balaclava)
	c.save(SETTINGS_PATH)


func apply_settings() -> void:
	for pair in [["Master", vol_master], ["Music", vol_music], ["SFX", vol_sfx]]:
		var i := AudioServer.get_bus_index(pair[0])
		if i != -1:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(pair[1], 0.0001)))
	if DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want:
			DisplayServer.window_set_mode(want)
	if hud and hud.has_method("apply_dither"):
		hud.apply_dither(dither)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()


func reset() -> void:
	points = START_POINTS
	kills = 0
	started = false
	over = false
	world = null
	player = null
	hud = null
	waves = null
	main = null


func add_points(n: int) -> void:
	points += n
	points_changed.emit(points, n)


func spend(n: int) -> bool:
	if points < n:
		return false
	points -= n
	points_changed.emit(points, -n)
	return true


func space() -> PhysicsDirectSpaceState3D:
	return world.get_world_3d().direct_space_state


func raycast(from: Vector3, to: Vector3, mask: int, exclude: Array = []) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, mask, exclude)
	return space().intersect_ray(q)


func _setup_input() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE],
		"sprint": [KEY_SHIFT],
		"reload": [KEY_R],
		"interact": [KEY_E],
		"build_mode": [KEY_B, KEY_TAB],
		"flashlight": [KEY_F],
		"dismantle": [KEY_X],
		"repair": [KEY_V],
		"start_wave": [KEY_G],
		"pause": [KEY_ESCAPE, KEY_P],
		"mg_action": [KEY_SPACE],
		"slot_1": [KEY_1], "slot_2": [KEY_2], "slot_3": [KEY_3], "slot_4": [KEY_4],
		"slot_5": [KEY_5], "slot_6": [KEY_6], "slot_7": [KEY_7], "slot_8": [KEY_8],
		"slot_9": [KEY_9], "slot_0": [KEY_0],
	}
	for action in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	var mouse := {"fire": MOUSE_BUTTON_LEFT, "aim": MOUSE_BUTTON_RIGHT}
	for action in mouse:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var mb := InputEventMouseButton.new()
		mb.button_index = mouse[action]
		InputMap.action_add_event(action, mb)
	# minigame also accepts left click
	var mb2 := InputEventMouseButton.new()
	mb2.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("mg_action", mb2)
