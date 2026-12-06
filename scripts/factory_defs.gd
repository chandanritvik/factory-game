extends RefCounted

# Resource definitions. `short` is used by the HUD chips.
const RESOURCES := {
	"iron_ore": {"name": "Iron Ore", "color": Color("#a8bac4"), "short": "Iron"},
	"copper_ore": {"name": "Copper Ore", "color": Color("#d9824a"), "short": "Copper"},
	"iron_plate": {"name": "Iron Plate", "color": Color("#cdd9e0"), "short": "Plates"},
	"copper_wire": {"name": "Copper Wire", "color": Color("#e8944a"), "short": "Wire"},
	"circuit": {"name": "Circuit", "color": Color("#6fdc8c"), "short": "Circuits"},
}

# Ore -> product mapping used by the furnace.
const SMELT := {
	"iron_ore": "iron_plate",
	"copper_ore": "copper_wire",
}

const ASSEMBLY := {
	"inputs": {"iron_plate": 1, "copper_wire": 1},
	"output": "circuit",
}

# `unlock` values are checked against total mined ore or total produced resources.
const BUILDINGS := {
	"miner": {
		"name": "Miner", "rotatable": false, "mine_interval": 1.5,
		"power": 0, "unlock": {},
	},
	"belt": {
		"name": "Belt", "rotatable": true, "speed": 1.35,
		"power": 0, "unlock": {},
	},
	"furnace": {
		"name": "Furnace", "rotatable": true, "smelt_time": 2.0,
		"power": 1, "unlock": {"mined": 10},
	},
	"assembler": {
		"name": "Assembler", "rotatable": true, "craft_time": 3.0,
		"power": 2, "unlock": {"iron_plate": 10, "copper_wire": 5},
	},
	"storage": {
		"name": "Storage", "rotatable": false, "capacity": 5000,
		"power": 0, "unlock": {},
	},
	"generator": {
		"name": "Generator", "rotatable": false, "supply_radius": 10.0,
		"power": 0, "unlock": {"mined": 10},
	},
	"pole": {
		"name": "Power Pole", "rotatable": false, "supply_radius": 4.0,
		"link_range": 7.0, "power": 0, "unlock": {"mined": 10},
	},
}

const BUILD_ORDER := ["miner", "belt", "furnace", "assembler", "storage", "generator", "pole"]

const DIRECTIONS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const DIRECTION_NAMES := ["North", "East", "South", "West"]
const DIRECTION_SHORT := ["N", "E", "S", "W"]


static func direction_vector(rotation: int) -> Vector2i:
	return DIRECTIONS[posmod(rotation, 4)]


static func direction_name(rotation: int) -> String:
	return DIRECTION_NAMES[posmod(rotation, 4)]


static func direction_short(rotation: int) -> String:
	return DIRECTION_SHORT[posmod(rotation, 4)]


static func opposite(rotation: int) -> int:
	return (posmod(rotation, 4) + 2) % 4


static func resource_name(resource: String) -> String:
	return str(RESOURCES.get(resource, {}).get("name", resource.capitalize()))


static func resource_color(resource: String) -> Color:
	return RESOURCES.get(resource, {}).get("color", Color.WHITE)


static func building_name(type: String) -> String:
	return str(BUILDINGS.get(type, {}).get("name", type.capitalize()))


static func unlock_text(type: String) -> String:
	var unlock: Dictionary = BUILDINGS.get(type, {}).get("unlock", {})
	if unlock.is_empty():
		return ""
	var parts: Array = []
	for key in unlock:
		if key == "mined":
			parts.append("%d ore mined" % int(unlock[key]))
		else:
			parts.append("%d %s" % [int(unlock[key]), resource_name(str(key)).to_lower()])
	return ", ".join(parts)
