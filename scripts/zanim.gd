class_name ZAnim
## Character clips made in Blender (tools/blender/anim.py -> assets/anim/
## characters.json): an IK-legged armature on the bodies' own pivots, key
## poses on Bezier curves, baked to each joint's local rotation (Euler, the way
## Node3D.rotation takes it) and the hips' offset from rest, per frame.
##
## A pose is a Dictionary: joint name -> Vector3 rotation, plus "hips_off".
## Looping gaits carry "dist", how far the body travels in one cycle, so a
## character can drive them by distance and its feet stay planted.

const JOINTS: Array[String] = ["hips", "chest", "head", "arm_l", "fore_l", "arm_r", "fore_r", "leg_l", "shin_l", "leg_r", "shin_r"]
const ANKLE_Y := 0.085
const LEG := 0.9234         # the rig's hip height above the ankle (walker proportions)

static var _clips := {}


static func _load() -> void:
	if not _clips.is_empty():
		return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/anim/characters.json"))
	for name in d["clips"]:
		var c: Dictionary = d["clips"][name]
		var rot := {}
		for j in JOINTS:
			var arr := PackedVector3Array()
			for e in c["rot"][j]:
				arr.append(Vector3(e[0], e[1], e[2]))
			rot[j] = arr
		var hips := PackedVector3Array()
		for h in c["hips"]:
			hips.append(Vector3(h[0], h[1], h[2]))
		_clips[name] = {"n": int(c["frames"]), "fps": float(c["fps"]), "loop": bool(c["loop"]), "dist": float(c["dist"]), "rot": rot, "hips": hips}
		_clips[name + "_m"] = _mirrored(_clips[name])


## The same clip, left for right: a crowd of the same few clips looks less alike.
## (Reflected across x: each joint's Euler angles (x, y, z) become (x, -y, -z), sides swapped.)
static func _mirrored(c: Dictionary) -> Dictionary:
	var rot := {}
	for j in JOINTS:
		var src: String = j.replace("_l", "_R").replace("_r", "_l").replace("_R", "_r")
		var arr := PackedVector3Array()
		for e in (c["rot"][src] as PackedVector3Array):
			arr.append(Vector3(e.x, -e.y, -e.z))
		rot[j] = arr
	var hips := PackedVector3Array()
	for h in (c["hips"] as PackedVector3Array):
		hips.append(Vector3(-h.x, h.y, h.z))
	var m := c.duplicate()
	m["rot"] = rot
	m["hips"] = hips
	return m


static func clip(name: String) -> Dictionary:
	_load()
	return _clips[name]


## Length in seconds.
static func length(c: Dictionary) -> float:
	return float(c["n"]) / float(c["fps"])


static func new_pose() -> Dictionary:
	var p := {"hips_off": Vector3.ZERO}
	for j in JOINTS:
		p[j] = Vector3.ZERO
	return p


## Sample `c` at u (0..1 through it; a loop wraps) into `out`.
static func sample(c: Dictionary, u: float, out: Dictionary) -> void:
	var n: int = c["n"]
	var loop: bool = c["loop"]
	var f: float = fposmod(u, 1.0) * n if loop else clampf(u, 0.0, 1.0) * (n - 1)
	var i0 := int(f)
	var i1 := (i0 + 1) % n if loop else mini(i0 + 1, n - 1)
	i0 = mini(i0, n - 1)
	var w := f - floorf(f)
	var rot: Dictionary = c["rot"]
	for j in JOINTS:
		var a: PackedVector3Array = rot[j]
		var p := a[i0]
		var q := a[i1]
		out[j] = Vector3(lerp_angle(p.x, q.x, w), lerp_angle(p.y, q.y, w), lerp_angle(p.z, q.z, w))
	var h: PackedVector3Array = c["hips"]
	out["hips_off"] = h[i0].lerp(h[i1], w)


## out = a blended toward b by w, for the given joints (all of them by default).
static func blend(a: Dictionary, b: Dictionary, w: float, out: Dictionary, joints: Array = JOINTS, hips: bool = true) -> void:
	for j in joints:
		var p: Vector3 = a[j]
		var q: Vector3 = b[j]
		out[j] = Vector3(lerp_angle(p.x, q.x, w), lerp_angle(p.y, q.y, w), lerp_angle(p.z, q.z, w))
	if hips:
		out["hips_off"] = (a["hips_off"] as Vector3).lerp(b["hips_off"], w)
