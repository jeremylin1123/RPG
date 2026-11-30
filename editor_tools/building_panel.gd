extends PanelContainer
## Right-hand panel for the selected building. It exists on screen only while one is selected.

const BUILDING = preload("res://scripts/building.gd")
const PART_NAMES := {
	"door_wood": "木門", "door_red": "紅門", "door_iron": "鐵門",
	"window_square": "方窗", "window_arch": "拱窗", "window_round": "圓窗", "window_small": "小窗",
	"shutter": "百葉", "hatch": "木板窗", "dormer": "老虎窗", "dormer_shutters": "開窗老虎窗",
	"chimney": "煙囪", "flower_box": "花台", "lantern": "壁燈", "sign": "招牌", "clock": "時鐘",
	"weathervane": "風向標", "finial": "屋脊飾", "plank": "橫木", "beam": "直木",
}
const SWATCHES := {
	"wallColor": ["b98a5a", "8a5a3a", "e0cfa8", "d9d3c7", "c9826b", "7f9a8c"],
	"roofColor": ["b4553c", "7d3b34", "4f8f8c", "4a6a9c", "d9b45a", "6f7f4a"],
	"trimColor": ["7c5233", "55372a", "a9794a", "e8ddc6", "4d5a5e", "8c3b34"],
}

var editor: CanvasLayer
var filling := false
var controls := {}
var part_box: VBoxContainer
var part_title: Label

func build() -> void:
	set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_top = 72
	offset_bottom = -58
	custom_minimum_size.x = 372
	offset_left = -372
	offset_right = 0
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 7)
	scroll.add_child(column)

	editor.add_heading(column, "建築樣式")
	add_choice(column, "wall", {"logs": "原木牆", "planks": "木板牆", "stone": "石牆"})
	add_choice(column, "roof", {"shingles": "木瓦屋頂", "straw": "茅草屋頂"})
	editor.add_heading(column, "顏色")
	add_color(column, "wallColor", "牆面")
	add_color(column, "roofColor", "屋頂")
	add_color(column, "trimColor", "木框")
	editor.add_heading(column, "尺寸")
	add_slider(column, "width", "寬", 160, 1280, 16)
	add_slider(column, "wallHeight", "牆高", 80, 480, 8)
	add_slider(column, "roofHeight", "屋頂高", 48, 480, 8)
	controls["block"] = editor.add_check(column, "阻擋人物與怪物", true)
	controls.block.toggled.connect(func(v): change("block", v))

	editor.add_heading(column, "加入門窗與裝飾")
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	column.add_child(grid)
	for type in BUILDING.PARTS:
		var button: Button = editor.add_button(grid, "", func(): editor.add_part(type), PART_NAMES[type])
		button.icon = BUILDING.PARTS[type]
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.custom_minimum_size = Vector2(62, 58)

	part_box = VBoxContainer.new()
	part_box.add_theme_constant_override("separation", 7)
	column.add_child(part_box)
	part_title = editor.add_heading(part_box, "")
	add_slider(part_box, "scale", "大小", 0.3, 3.0, 0.05)
	add_color(part_box, "color", "染色")
	controls["flip"] = editor.add_check(part_box, "左右翻轉", false)
	controls.flip.toggled.connect(func(v): change("flip", v))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	part_box.add_child(row)
	editor.add_button(row, "複製", func(): editor.copy_part(), "Ctrl+D")
	editor.add_button(row, "移到最前", func(): editor.raise_part())
	editor.add_button(row, "刪除零件", func(): editor.delete_selected(), "Delete")
	var whole := HBoxContainer.new()
	whole.add_theme_constant_override("separation", 6)
	column.add_child(whole)
	editor.add_button(whole, "複製整棟", func(): editor.copy_building())
	editor.add_button(whole, "刪除整棟", func(): editor.delete_building())
	hide()

func add_choice(parent: Node, key: String, options: Dictionary) -> void:
	var choice := OptionButton.new()
	choice.focus_mode = Control.FOCUS_NONE
	for id in options:
		choice.add_item(options[id])
		choice.set_item_metadata(-1, id)
	choice.item_selected.connect(func(i): change(key, choice.get_item_metadata(i)))
	parent.add_child(choice)
	controls[key] = choice

func add_color(parent: Node, key: String, text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var label := Label.new()
	label.text = text
	label.custom_minimum_size.x = 52
	row.add_child(label)
	for code in SWATCHES.get(key, ["ffffff", "e0a080", "90b0d0", "a0c090"]):
		var swatch := Button.new()
		swatch.focus_mode = Control.FOCUS_NONE
		swatch.custom_minimum_size = Vector2(32, 34)
		for state in ["normal", "hover", "pressed"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color(code)
			box.set_corner_radius_all(5)
			box.set_border_width_all(2)
			box.border_color = Color.WHITE if state == "hover" else Color("0e1a1d")
			swatch.add_theme_stylebox_override(state, box)
		swatch.pressed.connect(func(): change(key, code))
		row.add_child(swatch)
	var picker := ColorPickerButton.new()
	picker.focus_mode = Control.FOCUS_NONE
	picker.tooltip_text = "自訂顏色"
	picker.edit_alpha = false
	picker.custom_minimum_size = Vector2(48, 34)
	picker.color_changed.connect(func(c): change(key, c.to_html(false)))
	row.add_child(picker)
	parent.add_child(row)
	controls[key] = picker

func add_slider(parent: Node, key: String, text: String, low: float, high: float, step: float) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = text
	label.custom_minimum_size.x = 62
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.focus_mode = Control.FOCUS_NONE
	slider.scrollable = false
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var shown := Label.new()
	shown.custom_minimum_size.x = 56
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(shown)
	slider.value_changed.connect(func(v):
		shown.text = "%d" % v if step >= 1.0 else "%d%%" % roundi(v * 100.0)
		change(key, v))
	parent.add_child(row)
	controls[key] = slider

func change(key: String, value: Variant) -> void:
	if not filling:
		editor.edit_building(key, value)

## Shows a building and, when one is picked, the selected part.
func show_item(item: Dictionary, part: Dictionary) -> void:
	visible = not item.is_empty()
	if item.is_empty():
		return
	filling = true
	for key in ["wall", "roof"]:
		var choice: OptionButton = controls[key]
		for i in choice.item_count:
			if choice.get_item_metadata(i) == BUILDING.value(item, key):
				choice.select(i)
	for key in SWATCHES:
		controls[key].color = Color(BUILDING.value(item, key))
	for key in ["width", "wallHeight", "roofHeight"]:
		controls[key].value = BUILDING.value(item, key)
	controls.block.button_pressed = item.get("block", true)
	part_box.visible = not part.is_empty()
	if not part.is_empty():
		part_title.text = "零件：" + PART_NAMES[part.type]
		controls.scale.value = part.get("scale", 1.0)
		controls.color.color = Color(part.get("color", "ffffff"))
		controls.flip.button_pressed = part.get("flip", false)
	filling = false
