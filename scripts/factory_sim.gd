extends RefCounted

const Defs = preload("res://scripts/factory_defs.gd")

const DEPOSIT_RESOURCES := ["iron_ore", "copper_ore"]
const DEPOSIT_CLUSTER_SIZE := 6
const DEPOSIT_CLUSTER_GRID := 5
const MACHINE_INPUT_LIMIT := 10

var grid = null
var items: Dictionary = {}
var mined_totals: Dictionary = {}
var produced_totals: Dictionary = {}
var power_links: Array = []
var paused := false

var _powered_tiles: Dictionary = {}
var _power_timer := 0.0
var _next_item_id := 1


func _init(grid_ref) -> void:
	grid = grid_ref
	for resource in Defs.RESOURCES:
		mined_totals[resource] = 0
		produced_totals[resource] = 0
	_generate_deposits()
	_recompute_power()


func update(delta: float) -> void:
	if paused:
		return
	var step := minf(delta, 0.2)
	_update_miners(step)
	_update_machines(step)
	_update_items(step)
	_power_timer -= step
	if _power_timer <= 0.0:
		_power_timer = 0.4
		_recompute_power()


func place_building(tile: Vector2i, type: String, rotation: int = 0) -> bool:
	if not is_unlocked(type):
		return false
	var placed: bool = grid.place_building(tile, type, rotation)
	if placed:
		_recompute_power()
	return placed


func remove_building(tile: Vector2i) -> bool:
	if items.has(tile):
		items.erase(tile)
	var removed: bool = grid.remove_building(tile)
	if removed:
		_recompute_power()
	return removed


func rotate_building(tile: Vector2i, rotation: int) -> bool:
	var data: Dictionary = grid.get_building(tile)
	if data.is_empty():
		return false
	var type := str(data.get("type", ""))
	if not bool(Defs.BUILDINGS.get(type, {}).get("rotatable", false)):
		return false
	return grid.rotate_building(tile, rotation)


func can_place(tile: Vector2i, type: String) -> bool:
	if not is_unlocked(type):
		return false
	return grid.can_place(tile, type)


func is_unlocked(type: String) -> bool:
	var unlock: Dictionary = Defs.BUILDINGS.get(type, {}).get("unlock", {})
	for key in unlock:
		var needed := int(unlock[key])
		if key == "mined":
			if _total_mined() < needed:
				return false
		elif int(produced_totals.get(key, 0)) < needed:
			return false
	return true


func get_inventory_totals() -> Dictionary:
	var totals: Dictionary = {}
	for data in grid.get_buildings().values():
		if str(data.get("type", "")) != "storage":
			continue
		var inventory: Dictionary = data.get("inventory", {})
		for resource in inventory:
			totals[resource] = int(totals.get(resource, 0)) + int(inventory[resource])
	return totals


func get_power_stats() -> Dictionary:
	var counts: Dictionary = grid.count_by_type()
	var machines := int(counts.get("furnace", 0)) + int(counts.get("assembler", 0))
	var powered := 0
	for tile in _powered_tiles.keys():
		var data: Dictionary = grid.get_building(tile)
		if data.is_empty():
			continue
		var type := str(data.get("type", ""))
		if type == "furnace" or type == "assembler":
			powered += 1
	return {"powered": powered, "machines": machines, "generators": int(counts.get("generator", 0))}


func get_stats() -> Dictionary:
	var unlocks: Dictionary = {}
	for type in Defs.BUILDINGS:
		unlocks[type] = is_unlocked(type)
	return {
		"inventory": get_inventory_totals(),
		"mined": mined_totals.duplicate(),
		"produced": produced_totals.duplicate(),
		"counts": grid.count_by_type(),
		"power": get_power_stats(),
		"unlocks": unlocks,
		"paused": paused,
	}


func describe_building(tile: Vector2i) -> String:
	var data: Dictionary = grid.get_building(tile)
	if data.is_empty():
		return ""
	var type := str(data.get("type", ""))
	if type == "miner":
		return "%s Miner - %d mined" % [
			Defs.resource_name(str(data.get("resource", ""))),
			int(data.get("mined", 0)),
		]
	if type == "belt":
		return "Belt - %s" % Defs.direction_name(int(data.get("rotation", 0)))
	if type == "storage":
		var inventory: Dictionary = data.get("inventory", {})
		var parts: Array = []
		for resource in Defs.RESOURCES:
			parts.append("%s %d" % [Defs.resource_name(resource), int(inventory.get(resource, 0))])
		return "Storage - " + "  ".join(parts)
	if type == "furnace":
		var inputs: Dictionary = data.get("input", {})
		var held := 0
		for value in inputs.values():
			held += int(value)
		var state := "powered" if _is_powered(tile) else "NO POWER"
		return "Furnace - %s, %d ore buffered" % [state, held]
	if type == "assembler":
		var inputs: Dictionary = data.get("input", {})
		var state := "powered" if _is_powered(tile) else "NO POWER"
		return "Assembler - %s, %d plates / %d wire" % [
			state, int(inputs.get("iron_plate", 0)), int(inputs.get("copper_wire", 0)),
		]
	if type == "generator":
		return "Generator - supplies nearby power poles"
	if type == "pole":
		return "Power Pole - extends the power grid"
	return type.capitalize()


func to_dict() -> Dictionary:
	var item_data: Dictionary = {}
	for tile in items.keys():
		item_data["%d,%d" % [tile.x, tile.y]] = items[tile].duplicate()
	return {
		"grid": grid.to_dict(),
		"items": item_data,
		"mined": mined_totals.duplicate(),
		"produced": produced_totals.duplicate(),
		"next_item_id": _next_item_id,
	}


func from_dict(data: Dictionary) -> void:
	var grid_data: Dictionary = data.get("grid", {})
	if not grid_data.is_empty():
		grid.from_dict(grid_data)
	items.clear()
	var item_data: Dictionary = data.get("items", {})
	for key in item_data.keys():
		var parts: PackedStringArray = str(key).split(",")
		if parts.size() != 2:
			continue
		var item: Dictionary = item_data[key]
		items[Vector2i(int(parts[0]), int(parts[1]))] = {
			"id": int(item.get("id", 0)),
			"resource": str(item.get("resource", "")),
			"progress": float(item.get("progress", 0.0)),
		}
	for resource in Defs.RESOURCES:
		mined_totals[resource] = 0
		produced_totals[resource] = 0
	var mined: Dictionary = data.get("mined", {})
	for key in mined.keys():
		mined_totals[str(key)] = int(mined[key])
	var produced: Dictionary = data.get("produced", {})
	for key in produced.keys():
		produced_totals[str(key)] = int(produced[key])
	_next_item_id = int(data.get("next_item_id", 1))
	_recompute_power()


func _total_mined() -> int:
	var total := 0
	for value in mined_totals.values():
		total += int(value)
	return total


func _generate_deposits() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var size: int = grid.SIZE
	var index := 0
	for cell_z in range(DEPOSIT_CLUSTER_GRID):
		for cell_x in range(DEPOSIT_CLUSTER_GRID):
			var center := Vector2i(
				int(float(size) * (float(cell_x) + 1.0) / float(DEPOSIT_CLUSTER_GRID + 1)),
				int(float(size) * (float(cell_z) + 1.0) / float(DEPOSIT_CLUSTER_GRID + 1))
			)
			var resource: String = DEPOSIT_RESOURCES[index % DEPOSIT_RESOURCES.size()]
			index += 1
			_grow_cluster(rng, center, resource)


# Random-walk growth keeps every deposit a single connected patch of tiles.
func _grow_cluster(rng: RandomNumberGenerator, center: Vector2i, resource: String) -> void:
	var tiles: Array[Vector2i] = []
	var guard := 0
	while tiles.is_empty() and guard < 40:
		guard += 1
		var start := center + Vector2i(rng.randi_range(-2, 2), rng.randi_range(-2, 2))
		if grid.is_inside(start) and not grid.has_deposit(start):
			tiles.append(start)
	if tiles.is_empty():
		return
	grid.add_deposit(tiles[0], resource)
	var attempts := 0
	while tiles.size() < DEPOSIT_CLUSTER_SIZE and attempts < 200:
		attempts += 1
		var from: Vector2i = tiles[rng.randi_range(0, tiles.size() - 1)]
		var neighbor: Vector2i = from + Defs.direction_vector(rng.randi_range(0, 3))
		if not grid.is_inside(neighbor) or grid.has_deposit(neighbor):
			continue
		grid.add_deposit(neighbor, resource)
		tiles.append(neighbor)


func _update_miners(delta: float) -> void:
	var interval: float = Defs.BUILDINGS["miner"]["mine_interval"]
	for tile in grid.get_building_tiles():
		var data: Dictionary = grid.get_building(tile)
		if str(data.get("type", "")) != "miner":
			continue
		data["progress"] = minf(float(data.get("progress", 0.0)) + delta, interval)
		if float(data["progress"]) < interval:
			continue
		var belt_tile := _find_output_belt(tile)
		if belt_tile.x < 0:
			continue
		var resource := str(data.get("resource", ""))
		items[belt_tile] = {
			"id": _next_item_id,
			"resource": resource,
			"progress": 0.0,
		}
		_next_item_id += 1
		data["progress"] = float(data["progress"]) - interval
		data["mined"] = int(data.get("mined", 0)) + 1
		mined_totals[resource] = int(mined_totals.get(resource, 0)) + 1


func _update_machines(delta: float) -> void:
	for tile in grid.get_building_tiles():
		var data: Dictionary = grid.get_building(tile)
		var type := str(data.get("type", ""))
		if type == "furnace":
			_update_furnace(tile, data, delta)
		elif type == "assembler":
			_update_assembler(tile, data, delta)


func _update_furnace(tile: Vector2i, data: Dictionary, delta: float) -> void:
	if not _is_powered(tile):
		return
	var inputs: Dictionary = data.get("input", {})
	var ore := ""
	for resource in Defs.SMELT.keys():
		if int(inputs.get(resource, 0)) > 0:
			ore = str(resource)
			break
	if ore == "":
		data["progress"] = 0.0
		return
	var interval: float = Defs.BUILDINGS["furnace"]["smelt_time"]
	data["progress"] = float(data.get("progress", 0.0)) + delta
	if float(data["progress"]) < interval:
		return
	var product := str(Defs.SMELT[ore])
	if not _try_output(tile, product, int(data.get("rotation", 0))):
		data["progress"] = interval
		return
	inputs[ore] = int(inputs[ore]) - 1
	data["input"] = inputs
	data["progress"] = float(data["progress"]) - interval
	produced_totals[product] = int(produced_totals.get(product, 0)) + 1


func _update_assembler(tile: Vector2i, data: Dictionary, delta: float) -> void:
	if not _is_powered(tile):
		return
	var inputs: Dictionary = data.get("input", {})
	var recipe: Dictionary = Defs.ASSEMBLY["inputs"]
	for resource in recipe:
		if int(inputs.get(resource, 0)) < int(recipe[resource]):
			data["progress"] = 0.0
			return
	var interval: float = Defs.BUILDINGS["assembler"]["craft_time"]
	data["progress"] = float(data.get("progress", 0.0)) + delta
	if float(data["progress"]) < interval:
		return
	var product := str(Defs.ASSEMBLY["output"])
	if not _try_output(tile, product, int(data.get("rotation", 0))):
		data["progress"] = interval
		return
	for resource in recipe:
		inputs[resource] = int(inputs[resource]) - int(recipe[resource])
	data["input"] = inputs
	data["progress"] = float(data["progress"]) - interval
	produced_totals[product] = int(produced_totals.get(product, 0)) + 1


func _find_output_belt(miner_tile: Vector2i) -> Vector2i:
	for rotation in range(4):
		var tile: Vector2i = miner_tile + Defs.direction_vector(rotation)
		if not grid.has_building(tile):
			continue
		var data: Dictionary = grid.get_building(tile)
		if str(data.get("type", "")) != "belt":
			continue
		if items.has(tile):
			continue
		var back_direction := _direction_toward(tile, miner_tile)
		if int(data.get("rotation", 0)) == back_direction:
			continue
		return tile
	return Vector2i(-1, -1)


func _try_output(machine_tile: Vector2i, resource: String, preferred_rotation: int) -> bool:
	for offset in range(4):
		var rotation := posmod(preferred_rotation + offset, 4)
		var tile: Vector2i = machine_tile + Defs.direction_vector(rotation)
		if not grid.has_building(tile) or items.has(tile):
			continue
		var data: Dictionary = grid.get_building(tile)
		if str(data.get("type", "")) != "belt":
			continue
		if int(data.get("rotation", 0)) == _direction_toward(tile, machine_tile):
			continue
		items[tile] = {
			"id": _next_item_id,
			"resource": resource,
			"progress": 0.0,
		}
		_next_item_id += 1
		return true
	return false


func _update_items(delta: float) -> void:
	var speed: float = Defs.BUILDINGS["belt"]["speed"]
	for tile in items.keys():
		var item: Dictionary = items[tile]
		var building: Dictionary = grid.get_building(tile)
		if building.is_empty() or str(building.get("type", "")) != "belt":
			items.erase(tile)
			continue
		item["progress"] = float(item.get("progress", 0.0)) + speed * delta
		if float(item["progress"]) < 1.0:
			continue
		var rotation := int(building.get("rotation", 0))
		var next_tile: Vector2i = tile + Defs.direction_vector(rotation)
		if not grid.has_building(next_tile):
			item["progress"] = 1.0
			continue
		var next_building: Dictionary = grid.get_building(next_tile)
		var next_type := str(next_building.get("type", ""))
		var resource := str(item.get("resource", ""))
		if next_type == "storage":
			if _store(next_building, resource):
				items.erase(tile)
			else:
				item["progress"] = 1.0
		elif next_type == "furnace" or next_type == "assembler":
			if _machine_accept(next_building, resource):
				items.erase(tile)
			else:
				item["progress"] = 1.0
		elif next_type == "belt":
			if items.has(next_tile) or int(next_building.get("rotation", 0)) == Defs.opposite(rotation):
				item["progress"] = 1.0
				continue
			items.erase(tile)
			item["progress"] = 0.0
			items[next_tile] = item
		else:
			item["progress"] = 1.0


func _machine_accept(machine: Dictionary, resource: String) -> bool:
	var inputs: Dictionary = machine.get("input", {})
	var total := 0
	for value in inputs.values():
		total += int(value)
	if total >= MACHINE_INPUT_LIMIT:
		return false
	var type := str(machine.get("type", ""))
	var accepted := false
	if type == "furnace":
		accepted = Defs.SMELT.has(resource)
	elif type == "assembler":
		accepted = Defs.ASSEMBLY["inputs"].has(resource)
	if not accepted:
		return false
	inputs[resource] = int(inputs.get(resource, 0)) + 1
	machine["input"] = inputs
	return true


func _store(storage: Dictionary, resource: String) -> bool:
	var inventory: Dictionary = storage.get("inventory", {})
	var total := 0
	for value in inventory.values():
		total += int(value)
	if total >= int(Defs.BUILDINGS["storage"]["capacity"]):
		return false
	inventory[resource] = int(inventory.get(resource, 0)) + 1
	storage["inventory"] = inventory
	return true


func _recompute_power() -> void:
	_powered_tiles.clear()
	power_links.clear()
	var generators: Array = []
	var poles: Array = []
	for tile in grid.get_building_tiles():
		var type := str(grid.get_building(tile).get("type", ""))
		if type == "generator":
			generators.append(tile)
		elif type == "pole":
			poles.append(tile)
	if generators.is_empty() and poles.is_empty():
		return
	var generator_radius: float = Defs.BUILDINGS["generator"]["supply_radius"]
	var pole_radius: float = Defs.BUILDINGS["pole"]["supply_radius"]
	var link_range: float = Defs.BUILDINGS["pole"]["link_range"]
	var powered_poles: Dictionary = {}
	var queue: Array = []
	for generator in generators:
		for pole in poles:
			if _tile_distance(generator, pole) <= generator_radius and not powered_poles.has(pole):
				powered_poles[pole] = true
				queue.append(pole)
				power_links.append([generator, pole])
	while not queue.is_empty():
		var current: Vector2i = queue.pop_back()
		for pole in poles:
			if powered_poles.has(pole):
				continue
			if _tile_distance(current, pole) <= link_range:
				powered_poles[pole] = true
				queue.append(pole)
				power_links.append([current, pole])
	for generator in generators:
		_mark_radius(generator, generator_radius)
	for pole in powered_poles.keys():
		_mark_radius(pole, pole_radius)


func _mark_radius(center: Vector2i, radius: float) -> void:
	var span := int(ceil(radius))
	for dz in range(-span, span + 1):
		for dx in range(-span, span + 1):
			if float(dx * dx + dz * dz) > radius * radius:
				continue
			var tile := center + Vector2i(dx, dz)
			if grid.is_inside(tile):
				_powered_tiles[tile] = true


func _is_powered(tile: Vector2i) -> bool:
	return _powered_tiles.has(tile)


func _tile_distance(a: Vector2i, b: Vector2i) -> float:
	var delta := a - b
	return sqrt(float(delta.x * delta.x + delta.y * delta.y))


func _direction_toward(from_tile: Vector2i, to_tile: Vector2i) -> int:
	var delta := to_tile - from_tile
	for rotation in range(4):
		if Defs.direction_vector(rotation) == delta:
			return rotation
	return -1
