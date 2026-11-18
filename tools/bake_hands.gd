extends SceneTree
## Solves every gun's first-person hand holds (the fingers closed on the gun itself,
## WeaponModels._wrap_digit) and saves them to assets/anim/hand_holds.json, so the
## game just loads them. Rerun after changing a gun model, its hand spots or a pose:
##     GP_BAKEHANDS=1 godot --headless --path . --script tools/bake_hands.gd
func _init() -> void:
	await process_frame
	var M = load("res://scripts/weapon_models.gd")
	for model in ["pistol", "rifle", "shotgun", "m16", "ak", "revolver", "finest", "elephant", "rpg", "sawbow", "laser", "flamer"]:
		var t := Time.get_ticks_msec()
		var holder := Node3D.new()
		root.add_child(holder)
		M.build(model, holder, true, 1.0)
		holder.queue_free()
		print("%s: %d ms" % [model, Time.get_ticks_msec() - t])
	M.save_holds()
	print("wrote ", M.HOLDS_PATH)
	quit()
