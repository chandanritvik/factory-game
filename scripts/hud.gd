extends Control

signal tool_selected(tool: String)
signal rotate_pressed()
signal ui_touch_changed(active: bool)
signal save_pressed()
signal pause_pressed()

const Defs = preload("res://scripts/factory_defs.gd")

const ICONS := {
	"belt": preload("res://assets/icons/belt.png"),
	"assembler": preload("res://assets/icons/assembler.png"),
	"storage": preload("res://assets/icons/storage.png"),
}

const TEXT := Color("#e8eef2")
const MUTED := Color("#93a4ae")
const ACCENT := Color("#f0a33c")
const PANEL_BG := Color("#151d24")
const PANEL_BORDER := Color("#2f3b44")

const TOOL_SELECT := "select"
const TOOL_DELETE := "delete"

const ACCENTS := {
	"miner": Color("#f0c14b"),
	"belt": Color("#e8944a"),
	"furnace": Color("#ff7a4a"),
	"assembler": Color("#6fd0e8"),
	"storage": Color("#8fb4c4"),
	"generator": Color("#7fdc8c"),
	"pole": Color("#f0d24b"),
	"select": Color("#6fd0e8"),
	"delete": Color("#ff6a5e"),
	"rotate": Color("#f0a33c"),
}

var _tool := "miner"
var _rotation := 1
var _stats: Dictionary = {}
var _build_buttons: Dictionary = {}
var _tool_buttons: Dictionary = {}
var _resource_labels: Dictionary = {}
var _prompt_label: Label
var _message_label: Label
var _selection_label: Label
var _counts_label: Label
var _power_label: Label
var _rotate_button: Button
var _pause_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_top_bar()
	_build_status_panel()
	_build_tool_column()
	_build_palette()
	_update_tool_styles()
	set_message("")


func _build_top_bar() -> void:
	var bar := _panel(PANEL_BG, PANEL_BORDER, 14)
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 8
	bar.offset_right = -8
	bar.offset_top = 8
	bar.offset_bottom = 62
	add_child(bar)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)

	var title := _label("FACTORY", 22, TEXT)
	title.add_theme_color_override("font_color", ACCENT)
	row.add_child(title)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(12, 0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)

	for resource in ["iron_ore", "copper_ore", "iron_plate", "copper_wire", "circuit"]:
		row.add_child(_make_resource_chip(resource))

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)

	_power_label = _label("Power 0/0", 15, MUTED)
	row.add_child(_power_label)

	_pause_button = _make_button("Pause", ACCENTS["select"], Vector2(96, 38))
	_pause_button.pressed.connect(func() -> void: pause_pressed.emit())
	row.add_child(_pause_button)

	var save_button := _make_button("Save", ACCENTS["generator"], Vector2(84, 38))
	save_button.pressed.connect(func() -> void: save_pressed.emit())
	row.add_child(save_button)


func _make_resource_chip(resource: String) -> Control:
	var chip := _panel(Color("#1b242b"), Color("#33414b"), 9)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 3)
	margin.add_theme_constant_override("margin_bottom", 3)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)

	var dot := ColorRect.new()
	dot.color = Defs.resource_color(resource)
	dot.custom_minimum_size = Vector2(10, 10)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(dot)

	var value := _label("0", 15, TEXT)
	row.add_child(value)
	_resource_labels[resource] = value
	return chip


func _build_status_panel() -> void:
	var panel := _panel(Color(0.08, 0.11, 0.14, 0.90), PANEL_BORDER, 12)
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.offset_left = 8
	panel.offset_top = 70
	panel.offset_right = 430
	panel.offset_bottom = 202
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)

	_prompt_label = _label("", 16, TEXT)
	column.add_child(_prompt_label)
	_message_label = _label("", 15, ACCENT)
	column.add_child(_message_label)
	_selection_label = _label("", 14, ACCENTS["select"])
	column.add_child(_selection_label)
	_counts_label = _label("", 13, MUTED)
	column.add_child(_counts_label)


func _build_tool_column() -> void:
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	column.offset_left = 8
	column.offset_right = 104
	column.offset_top = -118
	column.offset_bottom = 118
	column.add_theme_constant_override("separation", 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)

	for tool in [TOOL_SELECT, TOOL_DELETE]:
		var button := _make_button(Defs.building_name(tool) if tool != TOOL_SELECT else "Select", ACCENTS[tool], Vector2(96, 56))
		button.pressed.connect(_on_tool_button.bind(tool))
		column.add_child(button)
		_tool_buttons[tool] = button

	_rotate_button = _make_button("Rotate E", ACCENTS["rotate"], Vector2(96, 56))
	_rotate_button.pressed.connect(func() -> void: rotate_pressed.emit())
	column.add_child(_rotate_button)


func _build_palette() -> void:
	var panel := _panel(Color(0.08, 0.11, 0.14, 0.92), PANEL_BORDER, 14)
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.offset_left = -466
	panel.offset_right = 466
	panel.offset_top = -120
	panel.offset_bottom = -8
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)

	for type in Defs.BUILD_ORDER:
		var button := _make_button(Defs.building_name(type), ACCENTS.get(type, ACCENT), Vector2(122, 88))
		button.add_theme_font_size_override("font_size", 15)
		if ICONS.has(type):
			button.icon = ICONS[type]
			button.expand_icon = false
		button.pressed.connect(_on_tool_button.bind(type))
		row.add_child(button)
		_build_buttons[type] = button


func _on_tool_button(tool: String) -> void:
	_tool = tool
	_update_tool_styles()
	tool_selected.emit(tool)


func _update_tool_styles() -> void:
	for type in _build_buttons:
		_set_active(_build_buttons[type], type == _tool, ACCENTS.get(type, ACCENT))
	for tool in _tool_buttons:
		_set_active(_tool_buttons[tool], tool == _tool, ACCENTS.get(tool, ACCENT))


func _set_active(button: Button, active: bool, accent: Color) -> void:
	var background := Color("#1b242b")
	var border := Color("#33414b")
	if active:
		background = Color(accent.r * 0.22, accent.g * 0.22, accent.b * 0.22, 0.98)
		border = accent
	button.add_theme_stylebox_override("normal", _style(background, border, 10, 2 if active else 1))
	button.add_theme_stylebox_override("hover", _style(background.lightened(0.08), accent, 10, 2))
	button.add_theme_stylebox_override("pressed", _style(background.lightened(0.16), accent, 10, 2))


func set_tool(tool: String, rotation: int) -> void:
	_tool = tool
	_rotation = rotation
	_update_tool_styles()
	_rotate_button.text = "Rotate %s" % Defs.direction_short(rotation)
	var prompt := ""
	match tool:
		"miner":
			prompt = "Miner - tap an iron or copper deposit"
		"belt":
			prompt = "Belt - tap empty ground; Rotate changes direction"
		"furnace":
			prompt = "Furnace - smelts ore into plates/wire; needs power"
		"assembler":
			prompt = "Assembler - plates + wire make circuits; needs power"
		"storage":
			prompt = "Storage - stores everything delivered by belts"
		"generator":
			prompt = "Generator - powers poles and nearby machines"
		"pole":
			prompt = "Power Pole - extends the power grid"
		TOOL_SELECT:
			prompt = "Select - tap a building for details"
		TOOL_DELETE:
			prompt = "Delete - tap a building to remove it"
		_:
			prompt = ""
	_prompt_label.text = prompt


func set_message(text: String) -> void:
	if _message_label != null:
		_message_label.text = text


func set_stats(stats: Dictionary) -> void:
	_stats = stats
	var inventory: Dictionary = stats.get("inventory", {})
	for resource in _resource_labels:
		_resource_labels[resource].text = str(int(inventory.get(resource, 0)))

	var power: Dictionary = stats.get("power", {})
	_power_label.text = "Power %d/%d" % [int(power.get("powered", 0)), int(power.get("machines", 0))]
	_power_label.add_theme_color_override(
		"font_color",
		Color("#7fdc8c") if int(power.get("machines", 0)) == 0 or int(power.get("powered", 0)) > 0 else Color("#ff6a5e")
	)

	var counts: Dictionary = stats.get("counts", {})
	var mined: Dictionary = stats.get("mined", {})
	var total_mined := 0
	for value in mined.values():
		total_mined += int(value)
	_counts_label.text = "Miner %d  Belt %d  Furnace %d  Assembler %d  Storage %d  |  Ore mined %d" % [
		int(counts.get("miner", 0)), int(counts.get("belt", 0)), int(counts.get("furnace", 0)),
		int(counts.get("assembler", 0)), int(counts.get("storage", 0)), total_mined,
	]

	var selection := str(stats.get("selection", ""))
	_selection_label.text = selection

	var unlocks: Dictionary = stats.get("unlocks", {})
	for type in _build_buttons:
		var unlocked := bool(unlocks.get(type, true))
		var button: Button = _build_buttons[type]
		button.disabled = not unlocked
		button.text = Defs.building_name(type) if unlocked else "%s\n%s" % [Defs.building_name(type), Defs.unlock_text(type)]
		button.modulate = Color(1, 1, 1, 1) if unlocked else Color(1, 1, 1, 0.45)

	if _pause_button != null:
		_pause_button.text = "Resume" if bool(stats.get("paused", false)) else "Pause"


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _make_button(text: String, accent: Color, min_size: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = min_size
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color(0.7, 0.75, 0.78, 0.5))
	button.add_theme_stylebox_override("normal", _style(Color("#1b242b"), Color("#33414b"), 10, 1))
	button.add_theme_stylebox_override("hover", _style(Color("#243038"), accent, 10, 2))
	button.add_theme_stylebox_override("pressed", _style(Color("#2c3a44"), accent, 10, 2))
	button.add_theme_stylebox_override("disabled", _style(Color("#141b20"), Color("#2a343b"), 10, 1))
	button.button_down.connect(func() -> void: ui_touch_changed.emit(true))
	button.button_up.connect(func() -> void: ui_touch_changed.emit(false))
	return button


func _panel(background: Color, border: Color, radius: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(background, border, radius, 1))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel


func _style(background: Color, border: Color, radius: int, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style
