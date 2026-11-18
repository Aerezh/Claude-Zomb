extends RigidBody3D
## Launcher grenade: arcs, explodes on contact.

var armed := 0.04
var fuse := 5.0
var done := false
var source := "player"


func _ready() -> void:
	collision_layer = Game.L_PROJ
	collision_mask = Game.L_WORLD | Game.L_ENEMY | Game.L_BUILD | Game.L_DEBRIS
	mass = 0.3
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 2
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.06
	cs.shape = sp
	add_child(cs)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.035
	cm.bottom_radius = 0.045
	cm.height = 0.14
	cm.radial_segments = Game.segs(6)
	mi.mesh = cm
	mi.material_override = Art.mat("olive", Color.WHITE, 2)
	mi.rotation.x = PI * 0.5
	add_child(mi)
	var glow := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.03, 0.03, 0.03)
	glow.mesh = bm
	glow.material_override = Art.red_led
	glow.position.z = 0.07
	add_child(glow)
	body_entered.connect(_on_hit)


func _physics_process(delta: float) -> void:
	armed -= delta
	fuse -= delta
	if fuse <= 0.0:
		_explode()


func _on_hit(_b: Node) -> void:
	if armed <= 0.0:
		_explode()


func _explode() -> void:
	if done:
		return
	done = true
	Fx.explosion(global_position, 5.5, 240.0, source)
	queue_free()
