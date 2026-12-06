extends Node3D

signal stats_changed(stats: Dictionary)
signal status_changed(text: String)

const FactoryGrid = preload("res://scripts/grid_model.gd")
const FactorySim = preload("res://scripts/factory_sim.gd")
const BuildingVisual = preload("res://scripts/building_visual.gd")
const Defs = preload("res://scripts/factory_defs.gd")
const BOULDER_SCENE := preload("res://assets/models/boulder.glb")
const ORE_GRAVEL_SCENE := preload("res://assets/models/ore_gravel.glb")
const STONE_BLOCK_SCENE := preload("res://assets/models/stone_block.glb")
const CLAY_BRICK_SCENE := preload("res://assets/models/clay_brick.glb")

const TOOL_MINER := "miner"
const TOOL_BELT := "belt"
const TOOL_STORAGE := "storage"
const TOOL_SELECT := "select"
const TOOL_DELETE := "delete"

const CAMERA_OFFSET := Vector3(12.0, 12.0, 12.0)
const CAMERA_DEFAULT_SIZE := 28.0
const CAMERA_MIN_SIZE := 8.0
const CAMERA_MAX_SIZE := 70.0
const GROUND_EXTENT := 340.0
const FOCUS_MARGIN := 0.0
const TAP_MOVE_LIMIT := 14.0
const TAP_TIME_LIMIT_MS := 650

var grid := FactoryGrid.new()
var sim = null
var tool: String = TOOL_MINER
var build_rotation := 1
var camera: Camera3D = null

var _focus := Vector3(FactoryGrid.SIZE * 0.5, 0.0, FactoryGrid.SIZE * 0.5)
var _buildings_root: Node3D = null
var _building_nodes: Dictionary = {}
var _deposits_root: Node3D = null
var _deposit_tile_instances: Dictionary = {}
var _items_root: Node3D = null
var _item_nodes: Dictionary = {}
var _highlight: MeshInstance3D = null
var _highlight_material: StandardMaterial3D = null
var _cables: MeshInstance3D = null
var _cable_material: StandardMaterial3D = null
var _highlight_tile := Vector2i(-1, -1)
var _selection_marker: MeshInstance3D = null
var _selection_material: StandardMaterial3D = null
var _selection_tile := Vector2i(-1, -1)
var _visual_time := 0.0
var _stats_timer := 0.0

var _deposit_materials: Dictionary = {}
var _deposit_slab_materials: Dictionary = {}
var _deposit_rock_meshes: Dictionary = {}
var _deposit_crystal_meshes: Dictionary = {}
var _ore_overlay_materials: Dictionary = {}
var _boulder_mesh: Mesh = null
var _gravel_mesh: Mesh = null
var _item_meshes: Dictionary = {}
var _item_materials: Dictionary = {}

var _touches: Dictionary = {}
var _primary_index := -1
var _tap_start := Vector2.ZERO
var _tap_start_time := 0
var _gesture_moved := false
var _pan_anchor := Vector3.INF
var _pinch_start_distance := 0.0
var _pinch_start_size := CAMERA_DEFAULT_SIZE

var _mouse_down := false
var _mouse_start := Vector2.ZERO
var _mouse_moved := false
var _ui_touch_active := false


func _init() -> void:
	sim = FactorySim.new(grid)


func setup(cam: Camera3D) -> void:
	camera = cam
	if camera == null:
		return
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = CAMERA_DEFAULT_SIZE
	camera.near = 0.1
	camera.far = 450.0
	camera.keep_aspect = Camera3D.KEEP_HEIGHT


func _ready() -> void:
	_build_ground()
	_build_highlight()
	_build_selection_marker()
	_build_deposits()
	_build_cables()
	_buildings_root = Node3D.new()
	_buildings_root.name = "Buildings"
	add_child(_buildings_root)
	_items_root = Node3D.new()
	_items_root.name = "Items"
	add_child(_items_root)
	grid.building_added.connect(_on_building_added)
	grid.building_removed.connect(_on_building_removed)
	grid.building_changed.connect(_on_building_changed)
	_update_highlight_color()
	_apply_camera()


func _process(delta: float) -> void:
	sim.update(delta)
	_visual_time += delta
	_update_item_visuals()
	_stats_timer += delta
	if _stats_timer >= 0.2:
		_stats_timer = 0.0
		_emit_stats()


func set_paused(value: bool) -> void:
	sim.paused = value
	_emit_stats()


func set_tool(new_tool: String) -> void:
	tool = new_tool
	if tool != TOOL_SELECT:
		_clear_selection()
	_update_highlight_color()
	if _highlight_tile.x >= 0:
		_set_highlight(_highlight_tile)
	_emit_stats()


func rotate_build() -> void:
	if tool == TOOL_SELECT:
		if _selection_tile.x < 0:
			status_changed.emit("Select a building to rotate.")
			return
		var data: Dictionary = grid.get_building(_selection_tile)
		var type := str(data.get("type", ""))
		if not bool(Defs.BUILDINGS.get(type, {}).get("rotatable", false)):
			status_changed.emit("This building cannot rotate.")
			return
		build_rotation = (int(data.get("rotation", 0)) + 1) % 4
		sim.rotate_building(_selection_tile, build_rotation)
		status_changed.emit("Belt rotated %s." % Defs.direction_name(build_rotation))
		_emit_stats()
		return

	build_rotation = (build_rotation + 1) % 4
	status_changed.emit("Belt direction: %s." % Defs.direction_name(build_rotation))
	_emit_stats()


func get_stats() -> Dictionary:
	var stats: Dictionary = sim.get_stats()
	stats["selection"] = sim.describe_building(_selection_tile) if _selection_tile.x >= 0 else ""
	stats["tool"] = tool
	stats["rotation"] = build_rotation
	stats["paused"] = sim.paused
	return stats


func _emit_stats() -> void:
	stats_changed.emit(get_stats())


func _build_ground() -> void:
	var center := float(grid.SIZE) * 0.5
	var plane := PlaneMesh.new()
	plane.size = Vector2(GROUND_EXTENT, GROUND_EXTENT)
	plane.material = _material(Color("#4e7d3e"), 0.96)
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	ground.position = Vector3(center, 0.0, center)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)

	_build_ground_patches(center)
	_build_grass(center)
	_build_trees(center)


func _build_ground_patches(center: float) -> void:
	var patch_mesh := CylinderMesh.new()
	patch_mesh.top_radius = 1.0
	patch_mesh.bottom_radius = 1.0
	patch_mesh.height = 0.02
	patch_mesh.radial_segments = 9
	patch_mesh.rings = 1
	var patch_material := StandardMaterial3D.new()
	patch_material.vertex_color_use_as_albedo = true
	patch_material.roughness = 1.0
	patch_mesh.material = patch_material

	var count := 260
	var patches := MultiMesh.new()
	patches.transform_format = MultiMesh.TRANSFORM_3D
	patches.use_colors = true
	patches.mesh = patch_mesh
	patches.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var shades := [Color("#4a783b"), Color("#528343"), Color("#578a47"), Color("#477435")]
	for i in range(count):
		var radius := rng.randf_range(0.9, 3.2)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(radius, 1.0, radius))
		var pos := Vector3(center + rng.randf_range(-70.0, 70.0), 0.006, center + rng.randf_range(-70.0, 70.0))
		patches.set_instance_transform(i, Transform3D(basis, pos))
		patches.set_instance_color(i, Color(shades[i % shades.size()]).srgb_to_linear())

	var view := MultiMeshInstance3D.new()
	view.multimesh = patches
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)


func _make_grass_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blades := [
		{"angle": 0.0, "lean": 0.18, "height": 0.10},
		{"angle": 2.1, "lean": 0.22, "height": 0.08},
		{"angle": 4.2, "lean": 0.16, "height": 0.11},
	]
	for blade in blades:
		var angle: float = blade["angle"]
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		var side := Vector3(-direction.z, 0.0, direction.x) * 0.026
		var base := direction * 0.03
		var tip := direction * float(blade["lean"]) + Vector3(0.0, float(blade["height"]), 0.0)
		for vertex in [base - side, base + side, tip]:
			surface.set_normal(Vector3.UP)
			surface.add_vertex(vertex)
	return surface.commit()


func _build_grass(center: float) -> void:
	var grass_mesh := _make_grass_mesh()
	var grass_material := StandardMaterial3D.new()
	grass_material.vertex_color_use_as_albedo = true
	grass_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	grass_material.roughness = 1.0
	grass_mesh.surface_set_material(0, grass_material)

	var count := 6000
	var grass := MultiMesh.new()
	grass.transform_format = MultiMesh.TRANSFORM_3D
	grass.use_colors = true
	grass.mesh = grass_mesh
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var shades := [Color("#5c9a4a"), Color("#4f8a3e"), Color("#6aa855"), Color("#447a36")]
	var placements: Array[Transform3D] = []
	var guard := 0
	while placements.size() < count and guard < count * 8:
		guard += 1
		var x := center + rng.randf_range(-82.0, 82.0)
		var z := center + rng.randf_range(-82.0, 82.0)
		# Keep grass off ore patches so a deposit reads as one solid ore field.
		if grid.has_deposit(Vector2i(floori(x), floori(z))):
			continue
		var scale := rng.randf_range(0.8, 1.25)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(scale, scale, scale))
		placements.append(Transform3D(basis, Vector3(x, 0.0, z)))
	grass.instance_count = placements.size()
	for i in range(placements.size()):
		grass.set_instance_transform(i, placements[i])
		grass.set_instance_color(i, Color(shades[i % shades.size()]).srgb_to_linear())

	var view := MultiMeshInstance3D.new()
	view.multimesh = grass
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)


func _build_trees(center: float) -> void:
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.10
	trunk_mesh.bottom_radius = 0.17
	trunk_mesh.height = 1.0
	trunk_mesh.radial_segments = 5
	trunk_mesh.rings = 1
	trunk_mesh.material = _material(Color("#4a3b2b"), 1.0)

	var canopy_mesh := CylinderMesh.new()
	canopy_mesh.top_radius = 0.0
	canopy_mesh.bottom_radius = 0.85
	canopy_mesh.height = 2.4
	canopy_mesh.radial_segments = 6
	canopy_mesh.rings = 1
	var canopy_material := StandardMaterial3D.new()
	canopy_material.vertex_color_use_as_albedo = true
	canopy_material.roughness = 0.95
	canopy_mesh.material = canopy_material

	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var shades := [Color("#3f7a3c"), Color("#4b8a42"), Color("#356b34"), Color("#578f45")]
	var placements: Array[Transform3D] = []
	var edge := float(grid.SIZE) * 0.5 + 2.5
	var guard := 0
	while placements.size() < 130 and guard < 1000:
		guard += 1
		var x := center + rng.randf_range(-100.0, 100.0)
		var z := center + rng.randf_range(-100.0, 100.0)
		if absf(x - center) < edge and absf(z - center) < edge:
			continue
		var scale := rng.randf_range(0.8, 1.5)
		placements.append(Transform3D(Basis().scaled(Vector3(scale, scale, scale)), Vector3(x, 0.5 * scale, z)))

	var trunks := MultiMesh.new()
	trunks.transform_format = MultiMesh.TRANSFORM_3D
	trunks.mesh = trunk_mesh
	var canopies := MultiMesh.new()
	canopies.transform_format = MultiMesh.TRANSFORM_3D
	canopies.use_colors = true
	canopies.mesh = canopy_mesh
	trunks.instance_count = placements.size()
	canopies.instance_count = placements.size()
	for i in range(placements.size()):
		var trunk_transform: Transform3D = placements[i]
		trunks.set_instance_transform(i, trunk_transform)
		var scale := trunk_transform.basis.get_scale().x
		var canopy_transform := Transform3D(
			trunk_transform.basis,
			trunk_transform.origin + Vector3(0.0, 1.7 * scale, 0.0)
		)
		canopies.set_instance_transform(i, canopy_transform)
		canopies.set_instance_color(i, Color(shades[i % shades.size()]).srgb_to_linear())

	var trunk_view := MultiMeshInstance3D.new()
	trunk_view.multimesh = trunks
	add_child(trunk_view)
	var canopy_view := MultiMeshInstance3D.new()
	canopy_view.multimesh = canopies
	add_child(canopy_view)

	var rock_mesh := _boulder_mesh_resource()
	if rock_mesh != null:
		var rocks := MultiMesh.new()
		rocks.transform_format = MultiMesh.TRANSFORM_3D
		rocks.mesh = rock_mesh
		var rock_transforms: Array[Transform3D] = []
		var rock_guard := 0
		while rock_transforms.size() < 45 and rock_guard < 500:
			rock_guard += 1
			var x := center + rng.randf_range(-100.0, 100.0)
			var z := center + rng.randf_range(-100.0, 100.0)
			if absf(x - center) < edge and absf(z - center) < edge:
				continue
			var scale := rng.randf_range(0.4, 0.9)
			var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * scale)
			rock_transforms.append(Transform3D(basis, Vector3(x, 0.02, z)))
		rocks.instance_count = rock_transforms.size()
		for i in range(rock_transforms.size()):
			rocks.set_instance_transform(i, rock_transforms[i])
		var rock_view := MultiMeshInstance3D.new()
		rock_view.multimesh = rocks
		add_child(rock_view)


func _build_highlight() -> void:
	_highlight = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.99, 0.03, 0.99)
	_highlight.mesh = mesh
	_highlight_material = StandardMaterial3D.new()
	_highlight_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_highlight_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_highlight_material.albedo_color = Color(0.45, 1.0, 0.60, 0.38)
	_highlight.material_override = _highlight_material
	_highlight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_highlight.position.y = 0.10
	_highlight.visible = false
	add_child(_highlight)


func _build_selection_marker() -> void:
	_selection_marker = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.0, 0.025, 1.0)
	_selection_marker.mesh = mesh
	_selection_material = StandardMaterial3D.new()
	_selection_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_selection_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_selection_material.albedo_color = Color(0.30, 0.90, 1.0, 0.42)
	_selection_marker.material_override = _selection_material
	_selection_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_selection_marker.position.y = 0.16
	_selection_marker.visible = false
	add_child(_selection_marker)


func _update_highlight_color() -> void:
	if _highlight_material == null:
		return
	if tool == TOOL_DELETE:
		_highlight_material.albedo_color = Color(1.0, 0.36, 0.28, 0.42)
	elif tool == TOOL_SELECT:
		_highlight_material.albedo_color = Color(0.30, 0.90, 1.0, 0.35)
	else:
		_highlight_material.albedo_color = Color(0.45, 1.0, 0.60, 0.38)


func _set_highlight(tile: Vector2i) -> void:
	_highlight_tile = tile
	if _highlight == null:
		return
	if tile.x < 0:
		_highlight.visible = false
		return
	_highlight.position = Vector3(tile.x + 0.5, 0.10, tile.y + 0.5)
	_highlight.visible = true


func _build_deposits() -> void:
	_deposits_root = Node3D.new()
	_deposits_root.name = "Deposits"
	add_child(_deposits_root)
	var deposits: Dictionary = grid.get_deposits()
	var visited: Dictionary = {}
	for tile in deposits.keys():
		if visited.has(tile):
			continue
		var resource := str(deposits[tile])
		var component := _collect_deposit_component(tile, resource, deposits, visited)
		_build_deposit_component(component, resource)


func _collect_deposit_component(start: Vector2i, resource: String, deposits: Dictionary, visited: Dictionary) -> Array:
	var component: Array = []
	var queue: Array = [start]
	visited[start] = true
	while not queue.is_empty():
		var tile: Vector2i = queue.pop_back()
		component.append(tile)
		for rotation in range(4):
			var neighbor: Vector2i = tile + Defs.direction_vector(rotation)
			if visited.has(neighbor) or str(deposits.get(neighbor, "")) != resource:
				continue
			visited[neighbor] = true
			queue.append(neighbor)
	return component


func _build_deposit_component(tiles: Array, resource: String) -> void:
	var root := Node3D.new()
	root.name = "Deposit_%s" % resource
	_deposits_root.add_child(root)

	# Full-tile ore bed: adjacent slabs share the same material, so a connected
	# deposit reads as one solid ore field with no grass showing between tiles.
	var slab_mesh := BoxMesh.new()
	slab_mesh.size = Vector3(1.0, 0.06, 1.0)
	slab_mesh.material = _deposit_slab_material(resource)
	var slabs := MultiMesh.new()
	slabs.transform_format = MultiMesh.TRANSFORM_3D
	slabs.mesh = slab_mesh
	slabs.instance_count = tiles.size()

	var boulders := MultiMesh.new()
	boulders.transform_format = MultiMesh.TRANSFORM_3D
	boulders.mesh = _boulder_mesh_resource()
	var gravel := MultiMesh.new()
	gravel.transform_format = MultiMesh.TRANSFORM_3D
	gravel.mesh = _gravel_mesh_resource()
	var crystals := MultiMesh.new()
	crystals.transform_format = MultiMesh.TRANSFORM_3D
	crystals.mesh = _deposit_crystal_mesh(resource)

	var rng := RandomNumberGenerator.new()
	rng.seed = 4242 + resource.hash()
	var boulder_transforms: Array = []
	var boulder_tiles: Array = []
	var gravel_transforms: Array = []
	var gravel_tiles: Array = []
	var crystal_transforms: Array = []
	var crystal_tiles: Array = []

	for i in range(tiles.size()):
		var tile: Vector2i = tiles[i]
		var tile_center := Vector3(tile.x + 0.5, 0.0, tile.y + 0.5)
		slabs.set_instance_transform(i, Transform3D(Basis(), Vector3(tile.x + 0.5, 0.03, tile.y + 0.5)))

		var boulder_scale := rng.randf_range(0.30, 0.42)
		var boulder_basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * boulder_scale)
		boulder_transforms.append(Transform3D(
			boulder_basis,
			tile_center + Vector3(rng.randf_range(-0.22, 0.22), 0.06, rng.randf_range(-0.22, 0.22))
		))
		boulder_tiles.append(tile)

		for _g in range(2):
			var gravel_scale := rng.randf_range(0.55, 0.85)
			var gravel_basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * gravel_scale)
			gravel_transforms.append(Transform3D(
				gravel_basis,
				tile_center + Vector3(rng.randf_range(-0.30, 0.30), 0.06, rng.randf_range(-0.30, 0.30))
			))
			gravel_tiles.append(tile)

		if rng.randf() < 0.55:
			var crystal_count := 2 if rng.randf() < 0.25 else 1
			for _c in range(crystal_count):
				var scale := rng.randf_range(0.7, 1.25)
				var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(scale, scale, scale))
				basis = basis * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25))
				var offset := Vector3(rng.randf_range(-0.28, 0.28), 0.06 + 0.18 * scale, rng.randf_range(-0.28, 0.28))
				crystal_transforms.append(Transform3D(basis, tile_center + offset))
				crystal_tiles.append(tile)

	boulders.instance_count = boulder_transforms.size()
	for i in range(boulder_transforms.size()):
		var transform: Transform3D = boulder_transforms[i]
		boulders.set_instance_transform(i, transform)
		_register_deposit_instance(boulder_tiles[i], boulders, i, transform)

	gravel.instance_count = gravel_transforms.size()
	for i in range(gravel_transforms.size()):
		var transform: Transform3D = gravel_transforms[i]
		gravel.set_instance_transform(i, transform)
		_register_deposit_instance(gravel_tiles[i], gravel, i, transform)

	crystals.instance_count = crystal_transforms.size()
	for i in range(crystal_transforms.size()):
		var transform: Transform3D = crystal_transforms[i]
		crystals.set_instance_transform(i, transform)
		_register_deposit_instance(crystal_tiles[i], crystals, i, transform)

	var slab_view := MultiMeshInstance3D.new()
	slab_view.multimesh = slabs
	slab_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(slab_view)
	var boulder_view := MultiMeshInstance3D.new()
	boulder_view.multimesh = boulders
	boulder_view.material_overlay = _ore_overlay_material(resource)
	root.add_child(boulder_view)
	var gravel_view := MultiMeshInstance3D.new()
	gravel_view.multimesh = gravel
	gravel_view.material_overlay = _ore_overlay_material(resource)
	root.add_child(gravel_view)
	var crystal_view := MultiMeshInstance3D.new()
	crystal_view.multimesh = crystals
	root.add_child(crystal_view)


func _register_deposit_instance(tile: Vector2i, mesh: MultiMesh, index: int, transform: Transform3D) -> void:
	if not _deposit_tile_instances.has(tile):
		_deposit_tile_instances[tile] = []
	var entries: Array = _deposit_tile_instances[tile]
	entries.append({"mesh": mesh, "index": index, "transform": transform})


func _set_deposit_tile_visible(tile: Vector2i, visible: bool) -> void:
	var entries = _deposit_tile_instances.get(tile)
	if entries == null:
		return
	for entry in entries:
		var mesh: MultiMesh = entry["mesh"]
		var transform: Transform3D = entry["transform"] if visible else Transform3D(Basis(), Vector3(0.0, -100.0, 0.0))
		mesh.set_instance_transform(int(entry["index"]), transform)


func _make_item_visual(resource: String) -> Node3D:
	var root := Node3D.new()
	var instance := MeshInstance3D.new()
	match resource:
		"iron_ore":
			instance.mesh = _item_mesh("stone_block", STONE_BLOCK_SCENE)
		"copper_ore":
			instance.mesh = _item_mesh("clay_brick", CLAY_BRICK_SCENE)
		"iron_plate", "circuit":
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.18, 0.05, 0.18)
			mesh.material = _item_material(resource)
			instance.mesh = mesh
		"copper_wire":
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.05
			mesh.bottom_radius = 0.05
			mesh.height = 0.18
			mesh.radial_segments = 6
			mesh.rings = 1
			mesh.material = _item_material(resource)
			instance.mesh = mesh
			instance.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		_:
			var mesh := SphereMesh.new()
			mesh.radius = 0.09
			mesh.height = 0.18
			mesh.radial_segments = 5
			mesh.rings = 3
			mesh.material = _item_material(resource)
			instance.mesh = mesh
	root.add_child(instance)
	return root


func _item_mesh(key: String, scene: PackedScene) -> Mesh:
	if not _item_meshes.has(key):
		_item_meshes[key] = _mesh_from_scene(scene)
	return _item_meshes[key]


func _update_item_visuals() -> void:
	var active: Dictionary = {}
	for tile in sim.items.keys():
		var item: Dictionary = sim.items[tile]
		var id := int(item.get("id", 0))
		active[id] = true
		var node = _item_nodes.get(id)
		if node == null:
			node = _make_item_visual(str(item.get("resource", "")))
			_items_root.add_child(node)
			_item_nodes[id] = node
		var building: Dictionary = grid.get_building(tile)
		if building.is_empty():
			node.visible = false
			continue
		var direction := Defs.direction_vector(int(building.get("rotation", 0)))
		var offset := (float(item.get("progress", 0.0)) - 0.5) * 0.72
		node.position = Vector3(tile.x + 0.5, 0.69, tile.y + 0.5) + Vector3(direction.x, 0.0, direction.y) * offset
		node.rotation.y = _visual_time * 2.0 + float(id)
		node.visible = true

	for id in _item_nodes.keys():
		if not active.has(id):
			var node = _item_nodes[id]
			node.queue_free()
			_item_nodes.erase(id)


func _on_building_added(tile: Vector2i, data: Dictionary) -> void:
	var type := str(data.get("type", ""))
	var node := BuildingVisual.new()
	node.setup(type, str(data.get("resource", "")))
	node.position = Vector3(tile.x + 0.5, 0.06, tile.y + 0.5)
	if bool(Defs.BUILDINGS.get(type, {}).get("rotatable", false)):
		node.rotation.y = _belt_angle(int(data.get("rotation", 0)))
	_buildings_root.add_child(node)
	var pick_body := node.get_node_or_null("PickBody")
	if pick_body != null:
		pick_body.set_meta("tile", tile)
	_building_nodes[tile] = node
	if _deposit_tile_instances.has(tile):
		_set_deposit_tile_visible(tile, false)
	_rebuild_power_cables.call_deferred()
	_emit_stats()


func _on_building_changed(tile: Vector2i, data: Dictionary) -> void:
	var node = _building_nodes.get(tile)
	if node != null and bool(Defs.BUILDINGS.get(str(data.get("type", "")), {}).get("rotatable", false)):
		node.rotation.y = _belt_angle(int(data.get("rotation", 0)))
	_emit_stats()


func _on_building_removed(tile: Vector2i, _data: Dictionary) -> void:
	var node = _building_nodes.get(tile)
	if node != null:
		node.queue_free()
		_building_nodes.erase(tile)
	if _deposit_tile_instances.has(tile):
		_set_deposit_tile_visible(tile, true)
	if _selection_tile == tile:
		_clear_selection()
	_rebuild_power_cables.call_deferred()
	_emit_stats()


func reload_world() -> void:
	for node in _building_nodes.values():
		node.queue_free()
	_building_nodes.clear()
	_clear_selection()
	for id in _item_nodes.keys():
		_item_nodes[id].queue_free()
	_item_nodes.clear()
	if _deposits_root != null:
		_deposits_root.queue_free()
	_deposit_tile_instances.clear()
	_build_deposits()
	for tile in grid.get_building_tiles():
		_on_building_added(tile, grid.get_building(tile))
	_rebuild_power_cables()
	_emit_stats()


func _build_cables() -> void:
	_cables = MeshInstance3D.new()
	var mesh := ImmediateMesh.new()
	_cables.mesh = mesh
	_cable_material = StandardMaterial3D.new()
	_cable_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cable_material.albedo_color = Color("#ffd45e")
	_cables.material_override = _cable_material
	_cables.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cables)


func _rebuild_power_cables() -> void:
	if _cables == null:
		return
	var mesh: ImmediateMesh = _cables.mesh
	mesh.clear_surfaces()
	if sim.power_links.is_empty():
		return
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, _cable_material)
	for link in sim.power_links:
		var from: Vector2i = link[0]
		var to: Vector2i = link[1]
		var start := Vector3(from.x + 0.5, 1.28, from.y + 0.5)
		var end := Vector3(to.x + 0.5, 1.28, to.y + 0.5)
		var middle := (start + end) * 0.5 + Vector3(0.0, -0.35, 0.0)
		mesh.surface_add_vertex(start)
		mesh.surface_add_vertex(middle)
		mesh.surface_add_vertex(middle)
		mesh.surface_add_vertex(end)
	mesh.surface_end()


func _belt_angle(direction_index: int) -> float:
	var direction := Defs.direction_vector(direction_index)
	return atan2(-float(direction.x), -float(direction.y))


func set_ui_touch_active(active: bool) -> void:
	_ui_touch_active = active
	if active:
		_touches.clear()
		_primary_index = -1
		_gesture_moved = true
		_pan_anchor = Vector3.INF
		_pinch_start_distance = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if camera == null or _ui_touch_active:
		return
	if event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag:
		_handle_drag(event)
	elif event is InputEventMouseButton:
		_handle_mouse_button(event)
	elif event is InputEventMouseMotion:
		_handle_mouse_motion(event)
	elif event is InputEventMagnifyGesture:
		camera.size = clampf(camera.size / maxf(event.factor, 0.01), CAMERA_MIN_SIZE, CAMERA_MAX_SIZE)


func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		_touches[event.index] = event.position
		if _touches.size() == 1:
			_primary_index = event.index
			_tap_start = event.position
			_tap_start_time = Time.get_ticks_msec()
			_gesture_moved = false
			_pan_anchor = _screen_to_ground(event.position)
		elif _touches.size() == 2:
			_gesture_moved = true
			_pinch_start_distance = _touch_distance()
			_pinch_start_size = camera.size
		return

	var was_primary := event.index == _primary_index
	_touches.erase(event.index)
	if _touches.size() == 0:
		if was_primary and not _gesture_moved:
			var elapsed := Time.get_ticks_msec() - _tap_start_time
			if elapsed <= TAP_TIME_LIMIT_MS and event.position.distance_to(_tap_start) <= TAP_MOVE_LIMIT:
				_handle_tap(event.position)
		_primary_index = -1
		_pan_anchor = Vector3.INF
		_pinch_start_distance = 0.0
	elif _touches.size() == 1:
		_gesture_moved = true
		_primary_index = int(_touches.keys()[0])
		var remaining: Vector2 = _touches.values()[0]
		_pan_anchor = _screen_to_ground(remaining)


func _handle_drag(event: InputEventScreenDrag) -> void:
	if not _touches.has(event.index):
		return
	_touches[event.index] = event.position

	if _touches.size() >= 2:
		_gesture_moved = true
		var distance := _touch_distance()
		if distance > 0.01 and _pinch_start_distance > 0.01:
			camera.size = clampf(_pinch_start_size * _pinch_start_distance / distance, CAMERA_MIN_SIZE, CAMERA_MAX_SIZE)
		return

	if _pan_anchor.is_finite():
		var ground := _screen_to_ground(event.position)
		if ground.is_finite():
			_focus += _pan_anchor - ground
			_clamp_focus()
			_apply_camera()

	if event.position.distance_to(_tap_start) > TAP_MOVE_LIMIT:
		_gesture_moved = true


func _handle_mouse_button(event: InputEventMouseButton) -> void:
	if event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_mouse_down = true
			_mouse_start = event.position
			_mouse_moved = false
			_pan_anchor = _screen_to_ground(event.position)
		else:
			if _mouse_down and not _mouse_moved:
				_handle_tap(event.position)
			_mouse_down = false
			_pan_anchor = Vector3.INF
		return

	if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
		camera.size = clampf(camera.size * 0.9, CAMERA_MIN_SIZE, CAMERA_MAX_SIZE)
	elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		camera.size = clampf(camera.size * 1.1, CAMERA_MIN_SIZE, CAMERA_MAX_SIZE)


func _handle_mouse_motion(event: InputEventMouseMotion) -> void:
	if _mouse_down:
		if event.position.distance_to(_mouse_start) > TAP_MOVE_LIMIT:
			_mouse_moved = true
		if _pan_anchor.is_finite():
			var ground := _screen_to_ground(event.position)
			if ground.is_finite():
				_focus += _pan_anchor - ground
				_clamp_focus()
				_apply_camera()
	else:
		_set_highlight(_pick_tile(event.position))


func _handle_tap(screen_position: Vector2) -> void:
	var tile := _pick_tile(screen_position)
	if tile.x < 0:
		return
	_set_highlight(tile)

	match tool:
		TOOL_DELETE:
			_delete_at(tile)
		TOOL_SELECT:
			_select_at(tile)
		_:
			_place_at(tile)


func _place_at(tile: Vector2i) -> void:
	if not sim.is_unlocked(tool):
		status_changed.emit("%s is locked. Need %s." % [Defs.building_name(tool), Defs.unlock_text(tool)])
		return
	if not sim.can_place(tile, tool):
		if grid.has_building(tile):
			status_changed.emit("That tile is already occupied.")
		elif tool == TOOL_MINER:
			status_changed.emit("Miners need an iron or copper deposit.")
		elif grid.has_deposit(tile):
			status_changed.emit("Deposits can only hold miners.")
		else:
			status_changed.emit("Cannot place here.")
		return

	if not sim.place_building(tile, tool, build_rotation):
		status_changed.emit("Cannot place here.")
		return

	match tool:
		TOOL_MINER:
			status_changed.emit("%s miner placed." % Defs.resource_name(grid.get_deposit(tile)))
		TOOL_BELT:
			status_changed.emit("Belt placed facing %s." % Defs.direction_name(build_rotation))
		TOOL_STORAGE:
			status_changed.emit("Storage placed.")
		_:
			status_changed.emit("%s placed." % Defs.building_name(tool))
	_emit_stats()


func _delete_at(tile: Vector2i) -> void:
	var data: Dictionary = grid.get_building(tile)
	if data.is_empty():
		status_changed.emit("No building on that tile.")
		return
	var name := _building_name(data)
	if sim.remove_building(tile):
		if _selection_tile == tile:
			_clear_selection()
		status_changed.emit("%s removed." % name)
		_emit_stats()


func _select_at(tile: Vector2i) -> void:
	var data: Dictionary = grid.get_building(tile)
	if data.is_empty():
		_clear_selection()
		if grid.has_deposit(tile):
			status_changed.emit("%s deposit - place a miner here." % Defs.resource_name(grid.get_deposit(tile)))
		else:
			status_changed.emit("No building selected.")
		_emit_stats()
		return

	_selection_tile = tile
	_selection_marker.position = Vector3(tile.x + 0.5, 0.16, tile.y + 0.5)
	_selection_marker.visible = true
	var type := str(data.get("type", ""))
	if type == "belt":
		build_rotation = int(data.get("rotation", 0))
	status_changed.emit("Selected %s." % _building_name(data))
	_emit_stats()


func _clear_selection() -> void:
	_selection_tile = Vector2i(-1, -1)
	if _selection_marker != null:
		_selection_marker.visible = false


func _building_name(data: Dictionary) -> String:
	var type := str(data.get("type", ""))
	if type == "miner":
		return "%s Miner" % Defs.resource_name(str(data.get("resource", "")))
	return Defs.building_name(type)


func _pick_tile(screen_position: Vector2) -> Vector2i:
	var building_tile := _pick_building_tile(screen_position)
	if building_tile.x >= 0:
		return building_tile

	var ground := _screen_to_ground(screen_position)
	if not ground.is_finite():
		return Vector2i(-1, -1)
	var tile := Vector2i(floori(ground.x), floori(ground.z))
	if not grid.is_inside(tile):
		return Vector2i(-1, -1)
	return tile


func _pick_building_tile(screen_position: Vector2) -> Vector2i:
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 200.0)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return Vector2i(-1, -1)
	var collider = hit.get("collider")
	if collider != null and collider.has_meta("tile"):
		var tile: Vector2i = collider.get_meta("tile")
		return tile
	return Vector2i(-1, -1)


func _screen_to_ground(screen_position: Vector2) -> Vector3:
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	if absf(direction.y) < 0.0001:
		return Vector3.INF
	var distance := -origin.y / direction.y
	if distance < 0.0:
		return Vector3.INF
	return origin + direction * distance


func _touch_distance() -> float:
	if _touches.size() < 2:
		return 0.0
	var points := _touches.values()
	var first: Vector2 = points[0]
	var second: Vector2 = points[1]
	return first.distance_to(second)


func _clamp_focus() -> void:
	_focus.x = clampf(_focus.x, -FOCUS_MARGIN, float(grid.SIZE) + FOCUS_MARGIN)
	_focus.z = clampf(_focus.z, -FOCUS_MARGIN, float(grid.SIZE) + FOCUS_MARGIN)
	_focus.y = 0.0


func _apply_camera() -> void:
	if camera == null:
		return
	camera.global_position = _focus + CAMERA_OFFSET
	camera.look_at(_focus, Vector3.UP)


func _mesh_from_scene(scene: PackedScene) -> Mesh:
	var instance := scene.instantiate()
	var mesh: Mesh = null
	for child in instance.find_children("*", "MeshInstance3D", true, false):
		mesh = (child as MeshInstance3D).mesh
		break
	instance.free()
	return mesh


func _boulder_mesh_resource() -> Mesh:
	if _boulder_mesh == null:
		_boulder_mesh = _mesh_from_scene(BOULDER_SCENE)
	return _boulder_mesh


func _gravel_mesh_resource() -> Mesh:
	if _gravel_mesh == null:
		_gravel_mesh = _mesh_from_scene(ORE_GRAVEL_SCENE)
	return _gravel_mesh


func _ore_overlay_material(resource: String) -> StandardMaterial3D:
	if _ore_overlay_materials.has(resource):
		return _ore_overlay_materials[resource]
	var color := Defs.resource_color(resource)
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(color.r, color.g, color.b, 0.22)
	_ore_overlay_materials[resource] = material
	return material


func _deposit_slab_material(resource: String) -> StandardMaterial3D:
	if _deposit_slab_materials.has(resource):
		return _deposit_slab_materials[resource]
	var ore := Defs.resource_color(resource)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#3c3a33").lerp(ore, 0.30)
	material.roughness = 1.0
	material.emission_enabled = true
	material.emission = ore
	material.emission_energy_multiplier = 0.08
	_deposit_slab_materials[resource] = material
	return material


func _deposit_rock_mesh(resource: String) -> SphereMesh:
	if _deposit_rock_meshes.has(resource):
		return _deposit_rock_meshes[resource]
	var ore := Defs.resource_color(resource)
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 0.5
	mesh.radial_segments = 6
	mesh.rings = 3
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#45433c").lerp(ore, 0.35)
	material.roughness = 1.0
	mesh.material = material
	_deposit_rock_meshes[resource] = mesh
	return mesh


func _deposit_crystal_mesh(resource: String) -> CylinderMesh:
	if _deposit_crystal_meshes.has(resource):
		return _deposit_crystal_meshes[resource]
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.01
	mesh.bottom_radius = 0.09
	mesh.height = 0.36
	mesh.radial_segments = 5
	mesh.rings = 1
	mesh.material = _deposit_material(resource)
	_deposit_crystal_meshes[resource] = mesh
	return mesh


func _deposit_material(resource: String) -> StandardMaterial3D:
	if _deposit_materials.has(resource):
		return _deposit_materials[resource]
	var color := Defs.resource_color(resource)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.55
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.25
	_deposit_materials[resource] = material
	return material


func _item_material(resource: String) -> StandardMaterial3D:
	if _item_materials.has(resource):
		return _item_materials[resource]
	var color := Defs.resource_color(resource)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.45
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.45
	_item_materials[resource] = material
	return material


func _material(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material
