extends "res://scripts/buildables/buildable.gd"
## A work light on a pole. Light is life.

var light: SpotLight3D
var head_mesh: MeshInstance3D
var t := 0.0


func _build() -> void:
	display_name = "Floodlight"
	max_hp = 160.0
	mat_kind = "metal"
	var metal := Art.mat("metal", Color.WHITE, 2)
	var dark := Art.mat("gunmetal", Color.WHITE, 2)
	add_box(Vector3(0.5, 0.08, 0.5), Vector3(0, 0.04, 0), dark)
	add_cyl(0.05, 2.7, Vector3(0, 1.35, 0), metal)
	add_box(Vector3(0.55, 0.38, 0.22), Vector3(0, 2.75, -0.05), dark, Vector3(-0.3, 0, 0))
	head_mesh = add_box(Vector3(0.48, 0.3, 0.02), Vector3(0, 2.72, -0.17), Art.lamp_mat, Vector3(-0.3, 0, 0))
	add_shape(Vector3(0.4, 2.9, 0.4), Vector3(0, 1.45, 0))


func _on_placed() -> void:
	light = SpotLight3D.new()
	light.light_color = Color(1.0, 0.93, 0.8)
	light.light_energy = 5.0
	light.spot_range = 28.0
	light.spot_angle = 38.0
	light.spot_attenuation = 0.8
	light.shadow_enabled = true
	# its shadows fade out past 15-25 m like the map's lights (each one redraws the
	# crowd in its beam every frame); the beam itself stays lit as far as the fog lets it
	light.distance_fade_enabled = true
	light.distance_fade_begin = 100.0
	light.distance_fade_length = 10.0
	light.distance_fade_shadow = 15.0
	light.light_volumetric_fog_energy = 1.2
	add_child(light)
	light.position = Vector3(0, 2.72, -0.25)
	light.rotation = Vector3(-0.3, 0, 0)


func _process(delta: float) -> void:
	super(delta)
	if ghost or light == null:
		return
	t += delta
	var dmg := 1.0 - hp / max_hp
	var e := 5.0
	if dmg > 0.4 and fmod(t * 7.0, 3.1) < dmg * 1.2:
		e = randf_range(0.0, 2.0)
	light.light_energy = e
	head_mesh.visible = e > 1.0
