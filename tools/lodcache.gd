extends SceneTree
## Fills assets/zombies/lodcache/: every zombie and garment mesh with its levels of
## detail made up front, so nothing has to make them while you play.
##   GP_LODCACHE=1 godot --headless --path . --script tools/lodcache.gd
## (re-run after rebuilding the zombies with tools/zbuild; stale entries are
## ignored anyway: a cached mesh carries the checksum of the file it was made from)
func _init() -> void:
	await process_frame
	var ZM = load("res://scripts/zmesh.gd")
	var d := DirAccess.open("res://assets/zombies")
	var n := 0
	for f in d.get_files():
		if f.ends_with(".zmesh"):
			ZM._read("res://assets/zombies/" + f, ["skin", "eyes", "teeth"])
			n += 1
	# and every body part cut out of every body and garment (ZMesh.piece)
	var np := 0
	for f in d.get_files():
		if not f.ends_with(".zmesh"):
			continue
		var b := f.get_basename()
		var kind := b.get_slice("_", 0)
		var item := b.substr(kind.length() + 1) if b.contains("_") else ""
		for part in ZM.PARTS:
			if ZM.piece(kind, part, item) != null:
				np += 1
	print("lodcache: %d meshes, %d pieces" % [n, np])
	quit()
