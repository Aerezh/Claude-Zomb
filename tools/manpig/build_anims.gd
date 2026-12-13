extends SceneTree
## Builds THE MAN PIG's animation library, assets/enemies/manpig/manpig_anims.res, from the three clip GLBs that
## tools/manpig/anim/build_anim_a.py, build_anim_b.py and build_anim_c.py write (armature only, one glTF animation
## per clip, sampled every frame at 30 fps). A clip may be in two files only if a later file is listed as replacing
## it (REPLACES: C's death v4 may replace B's; B no longer exports its old death, so this is only a guard).
##
## The GLBs are read with GLTFDocument.append_from_file() + generate_scene(state, 30, false, false), NOT
## through Godot's scene importer: the importer thins the keys lossily even with its optimizer off (a
## 3 deg clavicle hitch in idle_sniff vanishes, hand contacts move up to 5 cm, a hand pops 12 cm in bite).
## This path keeps every key (checked against Blender: under 1 mm).
## Then per clip: drop the BoneRoot tracks (identity by contract) and every track that holds its bone's rest
## for the whole clip (the unweighted helpers, all scale tracks, the position tracks of every bone but Hip);
## a track that is constant but not at rest keeps one key. Loop modes from LOOPS, the events (EV) as
## Animation markers and as the "events" meta. One library, "", track paths "Armature/Skeleton3D:<Bone>"
## relative to the model root (manpig.glb's scene root).
##
## Usage: godot --headless --path . -s res://tools/manpig/build_anims.gd -- <dir with manpig_anim_a.glb,
##        manpig_anim_b.glb and manpig_anim_c.glb>
const MC = preload("res://scripts/manpig_const.gd")
const OUT := "res://assets/enemies/manpig/manpig_anims.res"
const EPS_ROT := 1e-5
const EPS_POS := 1e-6
const FILES := ["manpig_anim_a.glb", "manpig_anim_b.glb", "manpig_anim_c.glb"]
const REPLACES := {"manpig_anim_c.glb": ["death"]}
var _rest_of := {}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("usage: -s build_anims.gd -- <clip glb dir>")
		quit(1)
		return
	var dir: String = args[0]
	var lib := AnimationLibrary.new()
	var report := {}
	for f in FILES:
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		var err := doc.append_from_file(dir.path_join(f), st)
		if err != OK:
			push_error("cannot read %s (%d)" % [dir.path_join(f), err])
			quit(1)
			return
		var root: Node = doc.generate_scene(st, 30.0, false, false)
		var sk: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0]
		var ap: AnimationPlayer = root.find_children("*", "AnimationPlayer", true, false)[0]
		for nm in ap.get_animation_list():
			if lib.has_animation(nm):
				if String(nm) in REPLACES.get(f, []):
					lib.remove_animation(nm)
					print("  %s: %s replaces the earlier one" % [f, nm])
				else:
					push_error("clip %s is in two files" % nm)
					quit(1)
					return
			var src: Animation = ap.get_animation(nm)
			var a := _clean(src, sk, root.get_path_to(sk), report, nm)
			lib.add_animation(nm, a)
		_rest_of = {}
		for i in sk.get_bone_count():
			_rest_of[sk.get_bone_name(i)] = sk.get_bone_rest(i)
		root.free()
	_fill_union(lib, report)
	var missing := []
	for c in MC.FRAMES:
		if not lib.has_animation(c):
			missing.append(c)
		elif absf(lib.get_animation(c).length - MC.FRAMES[c] / MC.FPS) > 0.001:
			push_error("clip %s is %.3f s, expected %.3f" % [c, lib.get_animation(c).length, MC.FRAMES[c] / MC.FPS])
	if not missing.is_empty():
		push_error("missing clips: %s" % [missing])
		quit(1)
		return
	var err2 := ResourceSaver.save(lib, OUT, ResourceSaver.FLAG_COMPRESS)
	print("MANPIGANIMS saved %s (%d clips, err %d)" % [OUT, lib.get_animation_list().size(), err2])
	for k in report:
		print("  ", k, " ", report[k])
	quit(0 if err2 == OK else 1)


func _clean(src: Animation, sk: Skeleton3D, sk_path: NodePath, report: Dictionary, nm: String) -> Animation:
	var a := Animation.new()
	a.length = src.length
	a.step = 1.0 / MC.FPS
	a.loop_mode = Animation.LOOP_LINEAR if nm in MC.LOOPS else Animation.LOOP_NONE
	var kept := 0
	var dropped := 0
	var keys := 0
	for t in src.get_track_count():
		var typ := src.track_get_type(t)
		var path := src.track_get_path(t)
		var bone := String(path.get_concatenated_subnames())
		var bi := sk.find_bone(bone)
		if bi < 0 or bone == "BoneRoot" or typ == Animation.TYPE_SCALE_3D or \
				not (typ == Animation.TYPE_ROTATION_3D or typ == Animation.TYPE_POSITION_3D):
			dropped += 1
			continue
		var rest := sk.get_bone_rest(bi)
		var n := src.track_get_key_count(t)
		var at_rest := true
		var constant := true
		var v0 = src.track_get_key_value(t, 0)
		for k in n:
			var v = src.track_get_key_value(t, k)
			if typ == Animation.TYPE_ROTATION_3D:
				var q: Quaternion = v
				var r := rest.basis.get_rotation_quaternion()
				if absf(absf(q.dot(r)) - 1.0) > EPS_ROT:
					at_rest = false
				if absf(absf(q.dot(v0)) - 1.0) > EPS_ROT:
					constant = false
			else:
				var p: Vector3 = v
				if p.distance_to(rest.origin) > EPS_POS:
					at_rest = false
				if p.distance_to(v0) > EPS_POS:
					constant = false
		if at_rest:
			dropped += 1
			continue
		var nt := a.add_track(typ)
		a.track_set_path(nt, NodePath(String(sk_path) + ":" + bone))
		a.track_set_interpolation_type(nt, Animation.INTERPOLATION_LINEAR)
		a.track_set_interpolation_loop_wrap(nt, true)
		if constant:
			a.track_insert_key(nt, 0.0, v0)
			keys += 1
		else:
			for k in n:
				a.track_insert_key(nt, src.track_get_key_time(t, k), src.track_get_key_value(t, k))
			keys += n
		kept += 1
	var ev: Dictionary = MC.EV.get(nm, {})
	a.set_meta("events", ev)
	if a.has_method("add_marker"):
		for e in ev:
			a.add_marker(e, minf(float(ev[e]) / MC.FPS, a.length))
	report[nm] = "%.3f s, %d tracks kept (%d keys), %d dropped, loop %s" % [a.length, kept, keys, dropped, a.loop_mode]
	return a


## Every played clip gets the same tracks: the AnimationPlayer does NOT put a bone back to its rest when the
## next clip has no track for it (measured: a finger stayed 73 deg off after walk -> idle), so a clip that
## leaves a bone at rest gets a one-key rest track for every bone some other clip animates.
func _fill_union(lib: AnimationLibrary, report: Dictionary) -> void:
	var union := {}
	for nm in lib.get_animation_list():
		if String(nm) in MC.ADDITIVE:
			continue
		var a := lib.get_animation(nm)
		for t in a.get_track_count():
			union[[String(a.track_get_path(t)), a.track_get_type(t)]] = true
	for nm in lib.get_animation_list():
		if String(nm) in MC.ADDITIVE:
			continue
		var a := lib.get_animation(nm)
		var added := 0
		for key in union:
			var path := NodePath(key[0])
			if a.find_track(path, key[1]) >= 0:
				continue
			var rest: Transform3D = _rest_of[String(path.get_concatenated_subnames())]
			var nt := a.add_track(key[1])
			a.track_set_path(nt, path)
			a.track_set_interpolation_type(nt, Animation.INTERPOLATION_LINEAR)
			a.track_insert_key(nt, 0.0, rest.basis.get_rotation_quaternion() if key[1] == Animation.TYPE_ROTATION_3D else rest.origin)
			added += 1
		report[nm] = str(report[nm]) + ", %d rest tracks added (%d total)" % [added, a.get_track_count()]
