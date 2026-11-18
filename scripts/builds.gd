extends RefCounted
## Catalogue of buildable structures and a factory to create them.

const BASE = preload("res://scripts/buildables/buildable.gd")
const DOOR = preload("res://scripts/buildables/door.gd")
const WIRE = preload("res://scripts/buildables/wire.gd")
const CRATE = preload("res://scripts/buildables/ammo_crate.gd")
const LIGHT = preload("res://scripts/buildables/floodlight.gd")
const SENTRY = preload("res://scripts/buildables/sentry.gd")
const MOUNT = preload("res://scripts/buildables/mounted.gd")

# size = footprint used for placement checks (x width, y height, z depth)
const DEFS := [
	{"id": "wood_wall", "name": "Wooden Wall", "cost": 250, "size": Vector3(2.0, 2.5, 0.25), "desc": "Cheap barricade"},
	{"id": "sandbags", "name": "Sandbags", "cost": 150, "size": Vector3(2.0, 0.95, 0.6), "desc": "Waist-high cover, shoot over it"},
	{"id": "door", "name": "Door", "cost": 400, "size": Vector3(2.0, 2.6, 0.25), "desc": "You can pass, they can't"},
	{"id": "steel_wall", "name": "Steel Wall", "cost": 650, "size": Vector3(2.0, 2.5, 0.25), "desc": "Very tough barricade"},
	{"id": "wire", "name": "Barbed Wire", "cost": 200, "size": Vector3(2.0, 0.9, 0.7), "desc": "Slows and shreds walkers"},
	{"id": "ammo_crate", "name": "Ammo Crate", "cost": 350, "size": Vector3(0.95, 0.6, 0.55), "desc": "Resupply point (comes half full)"},
	{"id": "floodlight", "name": "Floodlight", "cost": 200, "size": Vector3(0.45, 2.9, 0.45), "desc": "Push back the dark"},
	{"id": "sentry", "name": "Sentry Gun", "cost": 1500, "size": Vector3(0.75, 1.4, 0.75), "desc": "Automatic defence, needs belts"},
	{"id": "mg", "name": "Mounted MG", "cost": 1000, "size": Vector3(1.7, 1.3, 1.6), "desc": "Man it yourself. Heavy rounds"},
	{"id": "gl", "name": "Grenade Launcher", "cost": 1400, "size": Vector3(1.7, 1.3, 1.6), "desc": "Mounted, explosive, slow"},
]


static func def(id: String) -> Dictionary:
	for d in DEFS:
		if d["id"] == id:
			return d
	return {}


static func create(id: String, ghost: bool = false) -> StaticBody3D:
	var b: StaticBody3D
	match id:
		"door":
			b = DOOR.new()
		"wire":
			b = WIRE.new()
		"ammo_crate":
			b = CRATE.new()
		"floodlight":
			b = LIGHT.new()
		"sentry":
			b = SENTRY.new()
		"mg", "gl":
			b = MOUNT.new()
		_:
			b = BASE.new()
	b.kind = id
	b.ghost = ghost
	b.cost = def(id).get("cost", 0)
	return b
