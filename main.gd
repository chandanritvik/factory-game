extends Node3D

const WorldView = preload("res://scripts/world_view.gd")
const Hud = preload("res://scripts/hud.gd")

const SAVE_PATH := "user://factory_save.json"

var _world
var _hud
var _camera: Camera3D


func _ready() -> void:
	_setup_environment()

	_camera = Camera3D.new()
	_camera.name = "IsoCamera"
	add_child(_camera)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = WorldView.CAMERA_DEFAULT_SIZE
	_camera.near = 0.1
	_camera.far = 450.0
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT

	_world = WorldView.new()
	_world.name = "World"
	_world.setup(_camera)
	_world.stats_changed.connect(_on_stats_changed)
	_world.status_changed.connect(_on_status_changed)
	add_child(_world)
	var loaded := _load_game()

	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)

	_hud = Hud.new()
	_hud.name = "HudRoot"
	_hud.tool_selected.connect(_on_tool_selected)
	_hud.rotate_pressed.connect(_on_rotate_pressed)
	_hud.ui_touch_changed.connect(_world.set_ui_touch_active)
	_hud.save_pressed.connect(_on_save_pressed)
	_hud.pause_pressed.connect(_on_pause_pressed)
	layer.add_child(_hud)
	_hud.set_tool(_world.tool, _world.build_rotation)
	_hud.set_stats(_world.get_stats())
	if loaded:
		_hud.set_message("Factory loaded. Tap the Save button to overwrite.")
	else:
		_hud.set_message("Tap a deposit with Miner to start.")


func _notification(what: int) -> void:
	# 2015 is NOTIFICATION_APPLICATION_PAUSED (Android background/close).
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == 2015:
		_save_game()


func _setup_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#5f9fd0")
	sky_material.sky_horizon_color = Color("#d8ecf5")
	sky_material.ground_horizon_color = Color("#9ab7b2")
	sky_material.ground_bottom_color = Color("#2a3a3f")
	sky_material.sun_angle_max = 22.0

	var sky := Sky.new()
	sky.sky_material = sky_material

	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.85
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.05
	environment.fog_enabled = true
	environment.fog_light_color = Color("#cfe4ee")
	environment.fog_density = 0.0015
	environment.fog_sky_affect = 0.2

	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-52.0, -38.0, 0.0)
	sun.light_color = Color("#fff3dc")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.shadow_bias = 0.05
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)


func _save_game() -> void:
	if _world == null:
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(_world.sim.to_dict()))
	file.close()


func _load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var text := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	_world.sim.from_dict(parsed)
	_world.reload_world()
	return true


func _on_stats_changed(stats: Dictionary) -> void:
	if _hud != null:
		_hud.set_stats(stats)


func _on_status_changed(text: String) -> void:
	if _hud != null:
		_hud.set_message(text)


func _on_tool_selected(tool: String) -> void:
	_world.set_tool(tool)
	_hud.set_tool(_world.tool, _world.build_rotation)
	_hud.set_message("")


func _on_rotate_pressed() -> void:
	_world.rotate_build()
	_hud.set_tool(_world.tool, _world.build_rotation)


func _on_save_pressed() -> void:
	_save_game()
	_hud.set_message("Factory saved.")


func _on_pause_pressed() -> void:
	_world.set_paused(not _world.sim.paused)
	_hud.set_stats(_world.get_stats())
	_hud.set_message("Paused." if _world.sim.paused else "Resumed.")
