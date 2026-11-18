extends "res://scripts/buildables/buildable.gd"
## Wooden door: the player can open/close it, zombies have to beat it down.

var hinge: Node3D
var panel_shape: CollisionShape3D
var open := false
var angle := 0.0
const PANEL := Vector3(1.7, 2.3, 0.1)


func _build() -> void:
	display_name = "Door"
	max_hp = 380.0
	mat_kind = "wood"
	var dark := Art.mat("darkwood", Color.WHITE, 2)
	var wood := Art.mat("wood", Color(0.9, 0.85, 0.8), 2)
	var metal := Art.mat("gunmetal", Color.WHITE, 2)
	add_box(Vector3(0.15, 2.6, 0.22), Vector3(-0.925, 1.3, 0), dark)
	add_box(Vector3(0.15, 2.6, 0.22), Vector3(0.925, 1.3, 0), dark)
	add_box(Vector3(2.0, 0.2, 0.22), Vector3(0, 2.5, 0), dark)
	hinge = Node3D.new()
	visual.add_child(hinge)
	hinge.position = Vector3(-0.85, 0, 0)
	add_box(PANEL, Vector3(0.85, 1.17, 0), wood, Vector3.ZERO, hinge)
	add_box(Vector3(1.6, 0.12, 0.13), Vector3(0.85, 0.5, 0), dark, Vector3.ZERO, hinge)
	add_box(Vector3(1.6, 0.12, 0.13), Vector3(0.85, 1.8, 0), dark, Vector3.ZERO, hinge)
	add_box(Vector3(0.08, 0.08, 0.2), Vector3(1.5, 1.1, 0), metal, Vector3.ZERO, hinge)
	add_shape(Vector3(0.15, 2.6, 0.22), Vector3(-0.925, 1.3, 0))
	add_shape(Vector3(0.15, 2.6, 0.22), Vector3(0.925, 1.3, 0))
	panel_shape = add_shape(PANEL, Vector3(0, 1.17, 0))
	_update_panel()


func _on_placed() -> void:
	add_to_group("door")


func _update_panel() -> void:
	hinge.rotation.y = angle
	panel_shape.transform = hinge.transform * Transform3D(Basis.IDENTITY, Vector3(0.85, 1.17, 0))


func _process(delta: float) -> void:
	super(delta)
	if ghost:
		return
	var target := -1.75 if open else 0.0
	if not is_equal_approx(angle, target):
		angle = move_toward(angle, target, delta * 4.0)
		_update_panel()


func get_interact_text(_p: Node) -> String:
	return "%s   [E] %s" % [status_text(), "Close" if open else "Open"]


func interact(_p: Node) -> void:
	Net.act(self, "door")
