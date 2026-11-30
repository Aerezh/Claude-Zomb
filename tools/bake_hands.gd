extends SceneTree
## Solves every gun's first-person hand holds (the palm seated and the fingers closed on the gun
## itself at the flesh's real thickness, WeaponModels._seat_hand/_wrap_digit/_aim_clear, plus any
## second holds a builder lists in "extra_holds") and saves them to assets/anim/hand_holds.json,
## so the game just loads them. Rerun after changing a gun model, its hand spots or a pose:
##     GP_BAKEHANDS=1 godot --headless --path . --script tools/bake_hands.gd
## Only some guns (the others' holds in the file are kept; parallel bakes are safe: the file is
## merged under flock /tmp/gp_holds.lock):
##     GUNS=pistol,ak GP_BAKEHANDS=1 godot --headless --path . --script tools/bake_hands.gd
const ALL := ["pistol", "rifle", "shotgun", "m16", "ak", "revolver", "finest", "elephant", "rpg", "sawbow", "laser", "flamer"]
const LOCK := "/tmp/gp_holds.lock"

# the merge, run under flock: the old file's keys of other guns kept, this run's guns replaced
const MERGE_PY := """
import json, os, sys
new_p, dst, models = sys.argv[1], sys.argv[2], sys.argv[3].split(',')
old = {}
if os.path.exists(dst):
    try:
        old = json.load(open(dst))
    except Exception:
        old = {}
new = json.load(open(new_p))
out = {k: v for k, v in old.items() if k.split(':')[0] not in models}
out.update(new)
tmp = dst + '.tmp%d' % os.getpid()
with open(tmp, 'w') as f:
    json.dump(out, f, separators=(',', ':'))
os.replace(tmp, dst)
print('merged %d keys (%d new) into %s' % (len(out), len(new), dst))
"""


func _init() -> void:
	await process_frame
	if OS.get_environment("GP_BAKEHANDS") == "":
		push_error("bake_hands: set GP_BAKEHANDS=1 (or the baked holds are loaded, not solved)")
		quit(1)
		return
	var M = load("res://scripts/weapon_models.gd")
	var models: Array = []
	var env := OS.get_environment("GUNS").strip_edges()
	for g in (env.split(",", false) if env != "" else PackedStringArray(ALL)):
		if not ALL.has(g.strip_edges()):
			push_error("bake_hands: no gun %s" % g)
			quit(1)
			return
		models.append(g.strip_edges())
	for model in models:
		var t := Time.get_ticks_msec()
		var holder := Node3D.new()
		root.add_child(holder)
		var res: Dictionary = M.build(model, holder, true, 1.0)
		# a builder's hand-tuned seats (root meta "baked_seat", {key: Vector3}) replace the solved
		# ones in the file; the fingers stay as solved (the game loads both, see rifle.gd)
		var fix: Dictionary = (res["root"] as Node3D).get_meta("baked_seat", {})
		for k in fix:
			M._hold_cache[k] = fix[k]
		holder.queue_free()
		print("%s: %d ms" % [model, Time.get_ticks_msec() - t])
	var dst := ProjectSettings.globalize_path(M.HOLDS_PATH)
	var tmp := "/tmp/hand_holds_%d.json" % OS.get_process_id()
	M.save_holds(tmp, models)
	var out := []
	var code := OS.execute("flock", [LOCK, "python3", "-B", "-c", MERGE_PY, tmp, dst, ",".join(models)], out, true)
	DirAccess.remove_absolute(tmp)
	for line in out:
		print(String(line).strip_edges())
	if code != 0:
		push_error("bake_hands: merge failed (%d)" % code)
		quit(1)
		return
	print("wrote ", M.HOLDS_PATH, " (", ",".join(models), ")")
	quit()
