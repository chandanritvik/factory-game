extends RefCounted

signal building_added(tile: Vector2i, data: Dictionary)
signal building_removed(tile: Vector2i, data: Dictionary)
signal building_changed(tile: Vector2i, data: Dictionary)

const SIZE := 80

var _deposits: Dictionary = {}
var _buildings: Dictionary = {}
var _next_id := 1


func is_inside(tile: Vector2i) -> bool:
	return tile.x >= 0 and tile.y >= 0 and tile.x < SIZE and tile.y < SIZE


func add_deposit(tile: Vector2i, resource: String) -> void:
	if is_inside(tile) and not _deposits.has(tile):
		_deposits[tile] = resource


func has_deposit(tile: Vector2i) -> bool:
	return _deposits.has(tile)


func get_deposit(tile: Vector2i) -> String:
	return str(_deposits.get(tile, ""))


func get_deposits() -> Dictionary:
	return _deposits.duplicate()


func is_empty(tile: Vector2i) -> bool:
	return is_inside(tile) and not _buildings.has(tile)


func has_building(tile: Vector2i) -> bool:
	return _buildings.has(tile)


func get_building(tile: Vector2i) -> Dictionary:
	return _buildings.get(tile, {})


func get_buildings() -> Dictionary:
	return _buildings.duplicate()


func get_building_tiles() -> Array:
	return _buildings.keys()


func count() -> int:
	return _buildings.size()


func count_by_type() -> Dictionary:
	var counts: Dictionary = {}
	for data in _buildings.values():
		var type := str(data.get("type", ""))
		counts[type] = int(counts.get(type, 0)) + 1
	return counts


func can_place(tile: Vector2i, type: String) -> bool:
	if not is_empty(tile):
		return false
	if type == "miner":
		return has_deposit(tile)
	if has_deposit(tile):
		return false
	return true


func place_building(tile: Vector2i, type: String, rotation: int = 0) -> bool:
	if not can_place(tile, type):
		return false
	var data := {
		"id": _next_id,
		"type": type,
		"rotation": posmod(rotation, 4),
	}
	_next_id += 1
	if type == "miner":
		data["resource"] = get_deposit(tile)
		data["progress"] = 0.0
		data["mined"] = 0
	elif type == "storage":
		data["inventory"] = {}
	elif type == "furnace" or type == "assembler":
		data["input"] = {}
		data["progress"] = 0.0
	_buildings[tile] = data
	building_added.emit(tile, data)
	return true


func rotate_building(tile: Vector2i, rotation: int) -> bool:
	if not _buildings.has(tile):
		return false
	var data: Dictionary = _buildings[tile]
	data["rotation"] = posmod(rotation, 4)
	building_changed.emit(tile, data)
	return true


func remove_building(tile: Vector2i) -> bool:
	if not _buildings.has(tile):
		return false
	var data: Dictionary = _buildings[tile]
	_buildings.erase(tile)
	building_removed.emit(tile, data)
	return true


func clear() -> void:
	for tile in _buildings.keys():
		remove_building(tile)


func to_dict() -> Dictionary:
	var deposit_data: Dictionary = {}
	for tile in _deposits.keys():
		deposit_data["%d,%d" % [tile.x, tile.y]] = _deposits[tile]
	var building_data: Dictionary = {}
	for tile in _buildings.keys():
		building_data["%d,%d" % [tile.x, tile.y]] = _buildings[tile].duplicate(true)
	return {
		"size": SIZE,
		"deposits": deposit_data,
		"buildings": building_data,
		"next_id": _next_id,
	}


func from_dict(data: Dictionary) -> void:
	_deposits.clear()
	_buildings.clear()
	var deposit_data: Dictionary = data.get("deposits", {})
	for key in deposit_data.keys():
		var tile := _parse_tile(str(key))
		if tile.x >= 0:
			_deposits[tile] = str(deposit_data[key])
	var building_data: Dictionary = data.get("buildings", {})
	for key in building_data.keys():
		var tile := _parse_tile(str(key))
		if tile.x < 0:
			continue
		var entry: Dictionary = building_data[key]
		entry["id"] = int(entry.get("id", 0))
		entry["rotation"] = int(entry.get("rotation", 0))
		if entry.has("progress"):
			entry["progress"] = float(entry["progress"])
		if entry.has("mined"):
			entry["mined"] = int(entry["mined"])
		_buildings[tile] = entry
	_next_id = int(data.get("next_id", 1))


func _parse_tile(key: String) -> Vector2i:
	var parts: PackedStringArray = key.split(",")
	if parts.size() != 2:
		return Vector2i(-1, -1)
	return Vector2i(int(parts[0]), int(parts[1]))
