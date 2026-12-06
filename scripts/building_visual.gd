extends Node3D

const Defs = preload("res://scripts/factory_defs.gd")

const BELT_SCENE := preload("res://assets/models/belt_straight.glb")
const ASSEMBLER_SCENE := preload("res://assets/models/assembler.glb")
const STORAGE_SCENE := preload("res://assets/models/storage.glb")

const METAL := Color("#39464c")
const DARK := Color("#202a2f")
const ACCENT := Color("#f0a33c")
const BODY := Color("#4e7d8a")
const ROOF := Color("#263a42")
const FIRE := Color("#ff7a1e")
const GLASS := Color("#7fd8ff")

static var _material_cache: Dictionary = {}

var _smoke: Array = []
var _time := 0.0


func setup(type: String, resource: String = "") -> void:
	match type:
		"miner":
			_build_miner(resource)
		"belt":
			_build_belt()
		"furnace":
			_build_furnace()
		"assembler":
			_build_assembler()
		"storage":
			_build_storage()
		"generator":
			_build_generator()
		"pole":
			_build_pole()
		_:
			_build_assembler()
	_add_pick_body()
	if not _smoke.is_empty():
		set_process(true)


func _process(delta: float) -> void:
	_time += delta
	for index in range(_smoke.size()):
		var puff: MeshInstance3D = _smoke[index]
		var phase := fmod(_time * 0.55 + float(index) * 0.33, 1.0)
		puff.position.y = puff.get_meta("base_y") + phase * 0.85
		var scale := 0.55 + phase * 0.75
		puff.scale = Vector3(scale, scale, scale)
		puff.rotation.y = _time * 0.6 + float(index)


func _build_miner(resource: String) -> void:
	var ore_color := Defs.resource_color(resource)
	_add_box(Vector3(1.0, 0.18, 1.0), Vector3(0.0, 0.0, 0.0), _material(DARK))
	_add_box(Vector3(0.70, 0.28, 0.70), Vector3(0.0, 0.23, 0.0), _material(Color("#c99636")))
	_add_box(Vector3(0.76, 0.06, 0.76), Vector3(0.0, 0.40, 0.0), _material(METAL))
	_add_box(Vector3(0.09, 0.50, 0.09), Vector3(-0.21, 0.68, -0.12), _material(METAL))
	_add_box(Vector3(0.09, 0.50, 0.09), Vector3(0.21, 0.68, -0.12), _material(METAL))
	_add_box(Vector3(0.50, 0.08, 0.09), Vector3(0.0, 0.94, -0.12), _material(METAL))
	_add_cylinder(0.13, 0.01, 0.34, Vector3(0.0, 0.65, -0.12), _material(Color("#8b9aa1"), 0.45, 0.6))
	_add_box(Vector3(0.22, 0.12, 0.22), Vector3(0.0, 0.85, -0.12), _material(ACCENT))
	_add_box(Vector3(0.26, 0.16, 0.20), Vector3(0.26, 0.32, 0.20), _emissive(ore_color))
	_add_cylinder(0.02, 0.06, 0.16, Vector3(-0.25, 0.16, 0.27), _emissive(ore_color))
	_add_cylinder(0.02, 0.05, 0.12, Vector3(0.24, 0.14, 0.29), _emissive(ore_color))


func _build_belt() -> void:
	_add_box(Vector3(1.0, 0.18, 1.0), Vector3(0.0, 0.0, 0.0), _material(DARK))
	_add_model(BELT_SCENE, Vector3(0.0, 0.17, 0.0), 1.0, PI, false)


func _build_furnace() -> void:
	_add_box(Vector3(1.0, 0.18, 1.0), Vector3(0.0, 0.0, 0.0), _material(DARK))
	_add_box(Vector3(0.84, 0.50, 0.84), Vector3(0.0, 0.42, 0.0), _material(Color("#6b5a4a")))
	_add_box(Vector3(0.88, 0.07, 0.88), Vector3(0.0, 0.66, 0.0), _material(METAL))
	# Glowing firebox faces the output direction (local -Z).
	_add_box(Vector3(0.44, 0.24, 0.05), Vector3(0.0, 0.34, -0.44), _emissive(FIRE))
	_add_box(Vector3(0.54, 0.05, 0.05), Vector3(0.0, 0.50, -0.44), _material(ACCENT))
	_add_box(Vector3(0.34, 0.34, 0.34), Vector3(0.0, 0.82, 0.16), _material(Color("#5a4b3d")))
	_add_cylinder(0.13, 0.16, 0.44, Vector3(0.0, 1.02, 0.16), _material(METAL))
	_add_box(Vector3(0.10, 0.16, 0.05), Vector3(-0.34, 0.30, -0.44), _material(ACCENT))
	_add_smoke(Vector3(0.0, 1.34, 0.16))


func _build_assembler() -> void:
	_add_box(Vector3(1.0, 0.18, 1.0), Vector3(0.0, 0.0, 0.0), _material(DARK))
	_add_model(ASSEMBLER_SCENE, Vector3(0.0, 0.17, 0.0), 1.0, PI, true)


func _build_storage() -> void:
	_add_box(Vector3(1.0, 0.18, 1.0), Vector3(0.0, 0.0, 0.0), _material(DARK))
	_add_box(Vector3(0.92, 0.04, 0.92), Vector3(0.0, 0.10, 0.0), _material(ACCENT))
	_add_model(STORAGE_SCENE, Vector3(0.0, 0.17, 0.0), 1.15, 0.0, false)


func _build_generator() -> void:
	_add_box(Vector3(1.0, 0.18, 1.0), Vector3(0.0, 0.0, 0.0), _material(DARK))
	_add_box(Vector3(0.78, 0.52, 0.78), Vector3(0.0, 0.44, 0.0), _material(Color("#c99636")))
	_add_box(Vector3(0.82, 0.07, 0.82), Vector3(0.0, 0.68, 0.0), _material(METAL))
	_add_box(Vector3(0.30, 0.34, 0.05), Vector3(0.0, 0.40, -0.40), _emissive(GLASS))
	_add_box(Vector3(0.44, 0.05, 0.05), Vector3(0.0, 0.62, -0.40), _material(DARK))
	_add_cylinder(0.10, 0.12, 0.34, Vector3(0.0, 0.86, 0.14), _material(METAL))
	_add_box(Vector3(0.08, 0.20, 0.08), Vector3(-0.34, 0.36, 0.30), _material(DARK))
	_add_box(Vector3(0.08, 0.20, 0.08), Vector3(0.34, 0.36, 0.30), _material(DARK))


func _build_pole() -> void:
	_add_box(Vector3(1.0, 0.16, 1.0), Vector3(0.0, 0.0, 0.0), _material(Color("#3a4248")))
	_add_cylinder(0.06, 0.09, 1.15, Vector3(0.0, 0.72, 0.0), _material(METAL))
	_add_box(Vector3(0.56, 0.07, 0.07), Vector3(0.0, 1.10, 0.0), _material(METAL))
	_add_cylinder(0.05, 0.05, 0.12, Vector3(-0.24, 1.18, 0.0), _material(ACCENT))
	_add_cylinder(0.05, 0.05, 0.12, Vector3(0.24, 1.18, 0.0), _material(ACCENT))
	_add_box(Vector3(0.12, 0.10, 0.12), Vector3(0.0, 1.32, 0.0), _emissive(GLASS))


func _add_smoke(position: Vector3) -> void:
	for index in range(3):
		var mesh := SphereMesh.new()
		mesh.radius = 0.16
		mesh.height = 0.20
		mesh.radial_segments = 5
		mesh.rings = 3
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.72, 0.74, 0.75, 0.30)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material = material
		var puff := MeshInstance3D.new()
		puff.mesh = mesh
		puff.position = position
		puff.set_meta("base_y", position.y)
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(puff)
		_smoke.append(puff)


func _add_box(size: Vector3, position: Vector3, material: StandardMaterial3D, rotation_degrees: Vector3 = Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = position
	instance.rotation_degrees = rotation_degrees
	add_child(instance)


func _add_cylinder(top: float, bottom: float, height: float, position: Vector3, material: StandardMaterial3D, rotation_degrees: Vector3 = Vector3.ZERO) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 8
	mesh.rings = 1
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = position
	instance.rotation_degrees = rotation_degrees
	add_child(instance)


func _add_model(scene: PackedScene, position: Vector3, scale: float, rotation_y: float, animate: bool) -> void:
	var instance := scene.instantiate() as Node3D
	if instance == null:
		return
	instance.position = position
	instance.scale = Vector3(scale, scale, scale)
	instance.rotation.y = rotation_y
	add_child(instance)
	if animate:
		var player := instance.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if player != null:
			player.play("run_loop")


func _add_pick_body() -> void:
	var body := StaticBody3D.new()
	body.name = "PickBody"
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector3(0.0, 0.60, 0.0)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.98, 1.20, 0.98)
	collision.shape = shape
	body.add_child(collision)
	add_child(body)


static func _material(color: Color, roughness: float = 0.88, metallic: float = 0.0) -> StandardMaterial3D:
	var key := "m|%s|%.2f|%.2f" % [color.to_html(), roughness, metallic]
	if _material_cache.has(key):
		return _material_cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	_material_cache[key] = material
	return material


static func _emissive(color: Color) -> StandardMaterial3D:
	var key := "e|%s" % color.to_html()
	if _material_cache.has(key):
		return _material_cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.6
	material.roughness = 0.5
	_material_cache[key] = material
	return material
