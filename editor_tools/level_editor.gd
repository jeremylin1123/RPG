extends CanvasLayer

const MAP = preload("res://scripts/map_data.gd")
const GENERATOR = preload("res://editor_tools/map_generator.gd")
const BUILDING = preload("res://scripts/building.gd")
const BUILDING_PANEL = preload("res://editor_tools/building_panel.gd")
const UNDO_LIMIT := 60
const BACKUP_DIR := "user://map_backups/"
const PANEL_WIDTH := 372.0

# kind decides how a stroke behaves; value is the material, block kind or object type.
const GROUPS := [
	{"title": "操作", "columns": 2, "tools": [
		{"id": "select", "label": "選取移動", "key": KEY_V, "kind": "select"},
		{"id": "erase", "label": "橡皮擦", "key": KEY_E, "kind": "erase"},
	]},
	{"title": "地形", "columns": 3, "tools": [
		{"id": "grass", "label": "草皮", "key": KEY_G, "kind": "terrain", "value": MAP.Terrain.GRASS},
		{"id": "road", "label": "道路", "key": KEY_R, "kind": "terrain", "value": MAP.Terrain.DIRT},
		{"id": "repair", "label": "補地", "key": KEY_H, "kind": "repair"},
		{"id": "sand", "label": "沙灘", "key": KEY_T, "kind": "terrain", "value": MAP.Terrain.SAND},
		{"id": "water", "label": "海水", "key": KEY_O, "kind": "terrain", "value": MAP.Terrain.WATER},
		{"id": "void", "label": "清空", "key": KEY_N, "kind": "terrain", "value": MAP.Terrain.EMPTY},
	]},
	{"title": "阻擋", "columns": 2, "tools": [
		{"id": "block_all", "label": "全部阻擋", "key": KEY_X, "kind": "block", "value": MAP.Block.ALL},
		{"id": "block_none", "label": "擦除阻擋", "key": KEY_C, "kind": "block", "value": MAP.Block.NONE},
		{"id": "block_player", "label": "只擋人物", "kind": "block", "value": MAP.Block.PLAYER},
		{"id": "block_monster", "label": "只擋怪物", "kind": "block", "value": MAP.Block.MONSTER},
	]},
	{"title": "自動接合", "columns": 2, "tools": [
		{"id": "fence", "label": "柵欄", "key": KEY_F, "kind": "fence"},
		{"id": "cliff", "label": "崖壁", "key": KEY_K, "kind": "cliff"},
	]},
	{"title": "建築", "columns": 3, "tools": [
		{"id": "cabin", "label": "小木屋", "kind": "building"},
		{"id": "cottage", "label": "石屋", "kind": "building"},
		{"id": "hut", "label": "茅屋", "kind": "building"},
	]},
	{"title": "植物與石頭", "columns": 6, "tools": [
		{"id": "tree", "label": "大樹 A", "kind": "prop"},
		{"id": "tree_b", "label": "大樹 B", "kind": "prop"},
		{"id": "bush", "label": "灌木", "kind": "prop"},
		{"id": "flower", "label": "花叢", "kind": "prop"},
		{"id": "mushroom", "label": "蘑菇", "kind": "prop"},
		{"id": "rock", "label": "岩石 A", "kind": "prop"},
		{"id": "rock_b", "label": "岩石 B", "kind": "prop"},
		{"id": "pebble_a", "label": "小石頭 A", "kind": "prop"},
		{"id": "pebble_b", "label": "小石頭 B", "kind": "prop"},
		{"id": "pebble_cluster", "label": "小石堆", "kind": "prop"},
	]},
	{"title": "海邊", "columns": 6, "tools": [
		{"id": "shell", "label": "貝殼", "kind": "prop"},
		{"id": "conch", "label": "海螺", "kind": "prop"},
		{"id": "starfish", "label": "海星", "kind": "prop"},
		{"id": "coral_red", "label": "紅珊瑚", "kind": "prop"},
		{"id": "coral_pink", "label": "粉珊瑚", "kind": "prop"},
		{"id": "seaweed", "label": "海草", "kind": "prop"},
		{"id": "driftwood", "label": "漂流木", "kind": "prop"},
		{"id": "reef_a", "label": "礁石 A", "kind": "prop"},
		{"id": "reef_b", "label": "礁石 B", "kind": "prop"},
		{"id": "dirt_patch_small", "label": "泥土貼花", "kind": "decal"},
	]},
	{"title": "水果（放在樹上會掛在樹前面）", "columns": 6, "tools": [
		{"id": "fruit_apple", "label": "紅蘋果", "kind": "prop"},
		{"id": "fruit_green_apple", "label": "青蘋果", "kind": "prop"},
		{"id": "fruit_orange", "label": "橘子", "kind": "prop"},
		{"id": "fruit_lemon", "label": "檸檬", "kind": "prop"},
		{"id": "fruit_grape", "label": "葡萄", "kind": "prop"},
		{"id": "fruit_banana", "label": "香蕉", "kind": "prop"},
	]},
	{"title": "出生點", "columns": 2, "tools": [
		{"id": "spawner", "label": "史萊姆生怪點", "kind": "spawner"},
		{"id": "player", "label": "玩家出生點", "kind": "player"},
	]},
]
const HINTS := {
	"select": "點物件選取，拖移搬動，Delete 刪除",
	"erase": "拖移擦除物件、柵欄、崖壁與生怪點；地形和阻擋不受影響",
	"terrain": "左鍵拖移塗畫，右鍵擦路補地。按住 Shift 點擊可畫直線",
	"repair": "拖過道路會補回旁邊的地形；拖過空白會補上最近的地形",
	"block": "左鍵拖移畫出阻擋，右鍵擦除。道路和草皮本身不會擋路",
	"fence": "拖移建立柵欄，端點與轉角自動接合；右鍵拖移拆除",
	"cliff": "拖移建立崖壁，左右端自動判斷；右鍵拖移拆除",
	"building": "點一下蓋房子；右側面板可換色、改尺寸、加門窗與裝飾",
	"prop": "點一下放置，拖移連續放置；右鍵刪除",
	"decal": "點一下放置；右鍵刪除",
	"spawner": "點一下放置生怪點；選取後可調數量與範圍",
	"player": "點一下設定玩家進入地圖的位置",
}

var world: Node2D
var overlay: Node2D
var root: Control
var status: Label
var title: Label
var tool_buttons := {}
var tool := {}
var rect_mode: Button
var brush: HSlider
var brush_label: Label
var brush_box: VBoxContainer
var place_box: VBoxContainer
var with_block: CheckBox
var snap: CheckBox
var water_block: CheckBox
var building_panel: PanelContainer
var part_index := -1
var last_edit := ""
var last_edit_time := 0
var inspector: VBoxContainer
var inspector_title: Label
var fields := {}
var view_blocks: Button
var view_grid: Button
var view_spawns: Button
var undo_button: Button
var redo_button: Button
var open_menu: MenuButton
var dialog: ConfirmationDialog
var confirm: ConfirmationDialog
var dialog_fields := {}
var dialog_action := ""
var pending_action := Callable()

var undo_stack: Array = []
var redo_stack: Array = []
var dirty := false
var selected := {}
var selected_group := ""
var filling_fields := false
# Current stroke.
var stroke := ""
var stroke_erase := false
var stroke_start := Vector2.ZERO
var stroke_last := Vector2.ZERO
var stroke_changed := false
var line_anchor := Vector2.INF
var grab_offset := Vector2.ZERO
var fence_node := Vector2i.ZERO
var panning := false
var edit_zoom := Vector2.ONE * 0.6
var edit_blocks_shown := true

func _ready() -> void:
	layer = 10
	build_ui()
	overlay = Node2D.new()
	overlay.set_script(load("res://editor_tools/overlay.gd"))
	overlay.world = world
	overlay.editor = self
	world.add_child(overlay)
	choose("road")
	root.hide()
	refresh_views()
	get_tree().auto_accept_quit = false
	if OS.get_environment("LEVEL_EDITOR_OPEN").to_lower() == "true":
		toggle.call_deferred()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		guard_unsaved(func(): get_tree().quit())

# ---- interface ----

func build_ui() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = make_theme()
	add_child(root)

	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	root.add_child(top)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	top.add_child(bar)
	title = Label.new()
	title.custom_minimum_size.x = 250
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bar.add_child(title)
	add_button(bar, "新地圖", ask_new)
	open_menu = MenuButton.new()
	open_menu.text = "開啟 ▾"
	open_menu.flat = false
	open_menu.focus_mode = Control.FOCUS_NONE
	open_menu.about_to_popup.connect(fill_open_menu)
	open_menu.get_popup().id_pressed.connect(open_listed)
	bar.add_child(open_menu)
	add_button(bar, "儲存", save, "Ctrl+S")
	add_button(bar, "另存", ask_save_as)
	add_button(bar, "地圖大小", ask_resize)
	add_button(bar, "設為起始地圖", make_start_map, "遊戲開始時載入這張地圖")
	bar.add_child(VSeparator.new())
	undo_button = add_button(bar, "復原", undo, "Ctrl+Z")
	redo_button = add_button(bar, "重做", redo, "Ctrl+Y")
	bar.add_child(VSeparator.new())
	view_blocks = add_toggle(bar, "顯示阻擋", false, "B，試玩時也能切換")
	view_grid = add_toggle(bar, "格線", false, "L")
	view_spawns = add_toggle(bar, "生怪範圍", true)
	add_button(bar, "看全圖", view_all, "Home")
	bar.add_child(VSeparator.new())
	add_button(bar, "試玩", toggle, "F1；在滑鼠處試玩按 P")

	var side := PanelContainer.new()
	side.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	side.offset_top = 72
	side.offset_bottom = -58
	side.custom_minimum_size.x = PANEL_WIDTH
	root.add_child(side)
	var split := VBoxContainer.new()
	split.add_theme_constant_override("separation", 8)
	side.add_child(split)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	scroll.add_child(column)
	for group in GROUPS:
		add_heading(column, group.title)
		var grid := GridContainer.new()
		grid.columns = group.columns
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		column.add_child(grid)
		for spec in group.tools:
			grid.add_child(make_tool_button(spec, group.columns))

	split.add_child(HSeparator.new())
	brush_box = VBoxContainer.new()
	split.add_child(brush_box)
	add_heading(brush_box, "筆刷")
	rect_mode = add_toggle(brush_box, "框選填滿（Tab）", false)
	brush_label = Label.new()
	brush_box.add_child(brush_label)
	brush = HSlider.new()
	brush.min_value = 16
	brush.max_value = 320
	brush.step = 8
	brush.value = 56
	brush.custom_minimum_size.y = 30
	brush.focus_mode = Control.FOCUS_NONE
	brush.value_changed.connect(func(_v): show_brush_size())
	brush_box.add_child(brush)
	show_brush_size()
	water_block = add_check(brush_box, "海水阻擋人物與怪物", true)
	water_block.toggled.connect(set_water_blocks)

	place_box = VBoxContainer.new()
	split.add_child(place_box)
	add_heading(place_box, "放置")
	with_block = add_check(place_box, "自帶阻擋", true)
	snap = add_check(place_box, "對齊 64 px 格線", false)

	inspector = VBoxContainer.new()
	split.add_child(inspector)
	inspector_title = add_heading(inspector, "")
	fields["block"] = add_check(inspector, "阻擋人物與怪物", true)
	fields.block.toggled.connect(func(v): edit_selected("block", v))
	add_field("maxCount", "數量", 1, 32, 1)
	add_field("respawnSec", "重生秒數", 0.5, 600, 0.5)
	add_field("patrolRadius", "活動範圍 px", 40, 2000, 20)
	add_field("rotation", "旋轉角度", -180, 180, 5)
	add_field("scale", "大小倍率", 0.2, 4, 0.1)
	fields["flip"] = add_check(inspector, "左右翻轉", false)
	fields.flip.toggled.connect(func(v): edit_selected("flip", v))
	var layers := OptionButton.new()
	layers.focus_mode = Control.FOCUS_NONE
	for text in ["圖層：自動（依前後）", "圖層：最上層", "圖層：貼地（人物腳下）"]:
		layers.add_item(text)
	layers.item_selected.connect(func(i): edit_selected("layer", MAP.PROP_LAYERS[i]))
	inspector.add_child(layers)
	fields["layer"] = layers
	fields["delete"] = add_button(inspector, "刪除", delete_selected, "Delete")
	inspector.hide()

	building_panel = BUILDING_PANEL.new()
	building_panel.editor = self
	root.add_child(building_panel)
	building_panel.build()

	var bottom := PanelContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(bottom)
	status = Label.new()
	bottom.add_child(status)

	dialog = ConfirmationDialog.new()
	dialog.min_size = Vector2i(480, 0)
	dialog.dialog_hide_on_ok = false
	dialog.ok_button_text = "確定"
	dialog.cancel_button_text = "取消"
	dialog.confirmed.connect(run_dialog)
	add_child(dialog)
	confirm = ConfirmationDialog.new()
	confirm.title = "尚未儲存"
	confirm.dialog_text = "這張地圖有尚未儲存的變更，要放棄嗎？"
	confirm.ok_button_text = "放棄變更"
	confirm.cancel_button_text = "返回編輯"
	confirm.confirmed.connect(func(): pending_action.call())
	add_child(confirm)

func make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 19
	var make := func(color: String, border: String) -> StyleBoxFlat:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(color)
		box.border_color = Color(border)
		box.set_border_width_all(2)
		box.set_corner_radius_all(6)
		box.set_content_margin_all(8)
		return box
	var panel: StyleBoxFlat = make.call("16272cf2", "3d5a55")
	panel.set_content_margin_all(12)
	panel.set_corner_radius_all(0)
	theme.set_stylebox("panel", "PanelContainer", panel)
	for type in ["Button", "MenuButton"]:
		theme.set_stylebox("normal", type, make.call("22383d", "22383d"))
		theme.set_stylebox("hover", type, make.call("2d4a4e", "58807a"))
		theme.set_stylebox("pressed", type, make.call("53672f", "dbe79a"))
		theme.set_stylebox("hover_pressed", type, make.call("5f7637", "dbe79a"))
		theme.set_stylebox("disabled", type, make.call("1a2b2f", "1a2b2f"))
		theme.set_color("font_disabled_color", type, Color("6d8280"))
		theme.set_color("font_pressed_color", type, Color.WHITE)
	return theme

func add_heading(parent: Node, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", Color("c9d99b"))
	label.add_theme_font_size_override("font_size", 17)
	parent.add_child(label)
	return label

func add_button(parent: Node, text: String, action: Callable, tip := "") -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tip
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func add_toggle(parent: Node, text: String, on: bool, tip := "") -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tip
	button.toggle_mode = true
	button.button_pressed = on
	button.focus_mode = Control.FOCUS_NONE
	button.toggled.connect(func(_on): refresh_views())
	parent.add_child(button)
	return button

func add_check(parent: Node, text: String, on: bool) -> CheckBox:
	var check := CheckBox.new()
	check.text = text
	check.button_pressed = on
	check.focus_mode = Control.FOCUS_NONE
	parent.add_child(check)
	return check

func add_spin(parent: Node, text: String, low: float, high: float, step: float, value: float) -> SpinBox:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var spin := SpinBox.new()
	spin.min_value = low
	spin.max_value = high
	spin.step = step
	spin.value = value
	spin.custom_minimum_size.x = 130
	row.add_child(spin)
	parent.add_child(row)
	return spin

func add_field(key: String, text: String, low: float, high: float, step: float) -> void:
	var spin := add_spin(inspector, text, low, high, step, low)
	spin.value_changed.connect(func(v): edit_selected(key, v))
	fields[key] = spin

func make_tool_button(spec: Dictionary, columns: int) -> Button:
	var button := Button.new()
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = spec.label
	var gap := 6.0 * (columns - 1)
	var width := floorf((PANEL_WIDTH - 40.0 - gap) / columns)
	if spec.kind == "building":
		button.text = spec.label
		button.custom_minimum_size = Vector2(width, 37)
	elif spec.kind in ["prop", "decal"]:
		button.icon = world.DECAL_TEXTURES[spec.id] if spec.kind == "decal" else world.PROP_CONFIG[spec.id].texture
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		# Small things look small in the palette too.
		button.add_theme_constant_override("icon_max_width", clampi(int(button.icon.get_width() * 0.55), 18, 52))
		button.custom_minimum_size = Vector2(width, 52)
	else:
		button.text = spec.label + ("  " + OS.get_keycode_string(spec.key) if spec.has("key") else "")
		button.custom_minimum_size = Vector2(width, 37)
	button.pressed.connect(func(): choose(spec.id))
	tool_buttons[spec.id] = button
	return button

func find_tool(id: String) -> Dictionary:
	for group in GROUPS:
		for spec in group.tools:
			if spec.id == id:
				return spec
	return {}

func choose(id: String) -> void:
	end_stroke()
	tool = find_tool(id)
	for key in tool_buttons:
		tool_buttons[key].set_pressed_no_signal(key == id)
	if tool.kind != "select":
		select({}, "")
	water_block.visible = id == "water"
	brush_box.visible = tool.kind in ["terrain", "repair", "block", "erase"]
	rect_mode.visible = tool.kind in ["terrain", "repair", "block"]
	place_box.visible = tool.kind in ["prop", "fence", "spawner", "decal", "building"]
	with_block.visible = tool.kind in ["prop", "fence"]
	snap.visible = tool.kind != "fence"
	if tool.kind == "block" and root.visible and not view_blocks.button_pressed:
		view_blocks.button_pressed = true
	status.text = "%s：%s" % [tool.label, HINTS[tool.kind]]

func show_brush_size() -> void:
	brush_label.text = "寬度 %d px　[ 變細　] 變粗" % int(brush.value * 2.0)

func refresh_views() -> void:
	if not is_instance_valid(overlay):
		return
	overlay.refresh()

func refresh_title() -> void:
	title.text = "%s%s　%d × %d" % ["● " if dirty else "", world.map_path.get_file().get_basename(), int(world.map_data.ground.width), int(world.map_data.ground.height)]
	water_block.set_pressed_no_signal(world.map_data.get("waterBlocks", true))
	undo_button.disabled = undo_stack.is_empty()
	redo_button.disabled = redo_stack.is_empty()

func toggle() -> void:
	end_stroke()
	if root.visible:
		edit_zoom = world.camera.zoom
		edit_blocks_shown = view_blocks.button_pressed
	root.visible = not root.visible
	world.set_editing(root.visible)
	# Play starts clean; B still shows blocking there when wanted.
	view_blocks.button_pressed = edit_blocks_shown and root.visible
	if root.visible:
		world.camera.zoom = edit_zoom
		refresh_title()
	else:
		dialog.hide()
		confirm.hide()
		select({}, "")
	refresh_views()

func dialog_open() -> bool:
	return dialog.visible or confirm.visible

# ---- input ----

func typing() -> bool:
	return get_viewport().gui_get_focus_owner() is LineEdit

func _input(event: InputEvent) -> void:
	# Releases must end a stroke even when the pointer is over a panel.
	if event is InputEventMouseButton and not event.pressed:
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			panning = false
		elif stroke != "" and event.button_index == (MOUSE_BUTTON_RIGHT if stroke_erase else MOUSE_BUTTON_LEFT):
			end_stroke()

func _unhandled_input(event: InputEvent) -> void:
	if dialog_open():
		return
	if event is InputEventKey and event.pressed and not typing():
		if key_pressed(event):
			get_viewport().set_input_as_handled()
		return
	if not root.visible:
		return
	if event is InputEventMouseButton and event.pressed:
		var focus := get_viewport().gui_get_focus_owner()
		if focus:
			focus.release_focus()
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				zoom_by(1.15)
			MOUSE_BUTTON_WHEEL_DOWN:
				zoom_by(1.0 / 1.15)
			MOUSE_BUTTON_MIDDLE:
				panning = true
			MOUSE_BUTTON_LEFT:
				if Input.is_key_pressed(KEY_SPACE):
					panning = true
				else:
					begin_stroke(map_point(event.position), false, event.shift_pressed)
			MOUSE_BUTTON_RIGHT:
				begin_stroke(map_point(event.position), true)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		if panning and (Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
			world.camera.position -= event.relative / world.camera.zoom
		elif stroke != "":
			move_stroke(map_point(event.position))

## Event positions stay exact when several arrive in one frame.
func map_point(at: Vector2) -> Vector2:
	return world.get_canvas_transform().affine_inverse() * at

func key_pressed(event: InputEventKey) -> bool:
	var key := event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	if key == KEY_B and not event.ctrl_pressed and not event.echo:
		view_blocks.button_pressed = not view_blocks.button_pressed
		return true
	if not root.visible:
		return false
	if event.ctrl_pressed:
		match key:
			KEY_Z:
				redo() if event.shift_pressed else undo()
			KEY_Y:
				redo()
			KEY_S:
				save()
			KEY_D:
				copy_part()
			_:
				return false
		return true
	match key:
		KEY_BRACKETLEFT:
			brush.value -= brush.step
		KEY_BRACKETRIGHT:
			brush.value += brush.step
		KEY_TAB:
			rect_mode.button_pressed = not rect_mode.button_pressed
		KEY_L:
			view_grid.button_pressed = not view_grid.button_pressed
		KEY_HOME:
			view_all()
		KEY_DELETE:
			delete_selected()
		KEY_P:
			play_here()
		_:
			if event.echo:
				return false
			for id in tool_buttons:
				if find_tool(id).get("key", KEY_NONE) == key:
					choose(id)
					return true
			return false
	return true

func _process(delta: float) -> void:
	if not root.visible or dialog_open() or typing():
		return
	var pan := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if pan != Vector2.ZERO and not Input.is_key_pressed(KEY_CTRL):
		world.camera.position += pan * 1100.0 * delta / world.camera.zoom.x
		if stroke != "":
			move_stroke(world.get_global_mouse_position())
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		panning = false
	world.camera.position = world.camera.position.clamp(Vector2.ZERO, world.extent())

func zoom_by(factor: float) -> void:
	var before: Vector2 = world.get_global_mouse_position()
	var screen: Vector2 = before - world.camera.position
	var zoom: float = clampf(world.camera.zoom.x * factor, 0.08, 3.0)
	var ratio: float = world.camera.zoom.x / zoom
	world.camera.zoom = Vector2.ONE * zoom
	# Keep the point under the pointer still.
	world.camera.position = before - screen * ratio
	overlay.refresh()

func view_all() -> void:
	var view := get_viewport().get_visible_rect().size - Vector2(PANEL_WIDTH, 140)
	var zoom := minf(view.x / world.extent().x, view.y / world.extent().y) * 0.96
	world.camera.zoom = Vector2.ONE * clampf(zoom, 0.04, 3.0)
	world.camera.position = world.extent() * 0.5 - Vector2(PANEL_WIDTH * 0.5, 0) / world.camera.zoom
	overlay.refresh()

func play_here() -> void:
	var at: Vector2 = world.get_global_mouse_position().clamp(Vector2.ONE * 40.0, world.extent() - Vector2.ONE * 40.0)
	world.player.position = at
	toggle()

# ---- strokes ----

func inside(at: Vector2) -> bool:
	return Rect2(Vector2.ZERO, world.extent()).has_point(at)

func uses_rect() -> bool:
	return rect_mode.button_pressed and tool.kind in ["terrain", "repair", "block"]

func begin_stroke(at: Vector2, erase: bool, straight := false) -> void:
	if stroke != "":
		return
	stroke = tool.kind
	if erase and not stroke in ["terrain", "repair", "block", "fence", "cliff"]:
		stroke = "erase"
	stroke_erase = erase
	stroke_start = at
	stroke_last = at
	stroke_changed = false
	if stroke == "select":
		select_at(at)
		return
	remember()
	if uses_rect():
		return
	match stroke:
		"fence":
			fence_node = Vector2i((at / MAP.FENCE_STEP).round())
			if erase:
				cut_fences(at, at)
		"prop", "decal", "spawner":
			place(at)
		"building":
			place_building(at)
		"player":
			world.map_data.playerSpawn = {"x": roundf(at.x), "y": roundf(at.y)} if inside(at) else world.map_data.playerSpawn
			mark_changed()
		_:
			var from := line_anchor if straight and line_anchor.is_finite() else at
			stroke_segment(from, at)

func move_stroke(at: Vector2) -> void:
	match stroke:
		"select":
			drag_selected(at)
		"fence":
			if stroke_erase:
				cut_fences(stroke_last, at)
			else:
				walk_fence(at)
		"prop":
			var gap := maxf(36.0, float(world.PROP_CONFIG[tool.id].texture.get_width()) * 0.75)
			if at.distance_to(stroke_last) < gap:
				return
			place(at)
		"decal", "spawner", "building":
			return
		"player":
			if inside(at):
				world.map_data.playerSpawn = {"x": roundf(at.x), "y": roundf(at.y)}
				overlay.refresh()
		_:
			if not uses_rect():
				stroke_segment(stroke_last, at)
	stroke_last = at

## Lifting a road sweeps a little wider, so retracing it leaves no slivers.
func brush_radius() -> float:
	var lifting: bool = tool.kind == "repair" or (stroke_erase and stroke == "terrain")
	return brush.value * (1.3 if lifting else 1.0)

func stroke_segment(from: Vector2, to: Vector2) -> void:
	match stroke:
		"terrain", "repair", "block":
			paint(cells_along(from, to, brush_radius()))
		"erase":
			erase_along(from, to)
		"cliff":
			paint_cliffs(from, to)

func end_stroke() -> void:
	if stroke == "":
		return
	var kind := stroke
	if kind in ["terrain", "repair", "block"] and uses_rect():
		paint(cells_in(Rect2(stroke_start, Vector2.ZERO).expand(stroke_last)))
	if kind == "fence" and not stroke_erase and not stroke_changed:
		# A plain click still gives one piece of fence.
		var cell := Vector2i((stroke_start / MAP.FENCE_STEP).floor())
		add_fence(Vector2i(cell.x, roundi(stroke_start.y / MAP.FENCE_STEP)), "h")
	stroke = ""
	if kind == "select":
		if stroke_changed:
			refresh_title()
		return
	line_anchor = stroke_last
	if not stroke_changed:
		undo_stack.pop_back()
	elif kind == "block":
		world.build_blocks()
	elif kind in ["terrain", "repair"]:
		world.build_water()
	refresh_title()
	overlay.refresh()

func mark_changed() -> void:
	stroke_changed = true
	dirty = true
	redo_stack.clear()
	overlay.refresh()

# ---- painting ----

func cells_along(from: Vector2, to: Vector2, radius: float) -> PackedInt32Array:
	var size := MAP.grid_size(world.map_data.ground)
	var box := Rect2(from, Vector2.ZERO).expand(to).grow(radius)
	var low := Vector2i((box.position / MAP.CELL).floor()).clamp(Vector2i.ZERO, size)
	var high := Vector2i((box.end / MAP.CELL).ceil()).clamp(Vector2i.ZERO, size)
	var found := PackedInt32Array()
	for y in range(low.y, high.y):
		for x in range(low.x, high.x):
			var middle := (Vector2(x, y) + Vector2(0.5, 0.5)) * MAP.CELL
			if Geometry2D.get_closest_point_to_segment(middle, from, to).distance_to(middle) <= radius:
				found.append(y * size.x + x)
	return found

func cells_in(box: Rect2) -> PackedInt32Array:
	var size := MAP.grid_size(world.map_data.ground)
	var low := Vector2i((box.position / MAP.CELL).round()).clamp(Vector2i.ZERO, size)
	var high := Vector2i((box.end / MAP.CELL).round()).clamp(Vector2i.ZERO, size)
	var found := PackedInt32Array()
	for y in range(low.y, high.y):
		for x in range(low.x, high.x):
			found.append(y * size.x + x)
	return found

func paint(cells: PackedInt32Array) -> void:
	var changed := false
	if stroke == "block":
		var value: int = MAP.Block.NONE if stroke_erase else tool.value
		for i in cells:
			if world.blocks[i] != value:
				world.blocks[i] = value
				changed = true
	elif stroke == "repair" or stroke_erase:
		# Right-dragging lifts whatever the tool paints; otherwise roads.
		var lift: int = MAP.Terrain.DIRT
		if tool.kind == "terrain" and tool.value > MAP.Terrain.GRASS:
			lift = tool.value
		changed = fill_from_surroundings(cells, lift)
	else:
		for i in cells:
			if world.terrain[i] != tool.value:
				world.terrain[i] = tool.value
				changed = true
	if not changed:
		return
	if stroke != "block":
		world.refresh_terrain()
	mark_changed()

## Replaces empty cells, and cells of the lifted material, with the nearest terrain
## around them. A lifted road never grows back from the rest of the same road.
func fill_from_surroundings(cells: PackedInt32Array, lift: int) -> bool:
	var size := MAP.grid_size(world.map_data.ground)
	var changed := false
	for lifting in [true, false]:
		if lifting and lift == MAP.Terrain.EMPTY:
			continue
		var waiting := {}
		for i in cells:
			if world.terrain[i] == (lift if lifting else MAP.Terrain.EMPTY):
				waiting[i] = true
		if waiting.is_empty():
			continue
		changed = true
		while not waiting.is_empty():
			var ready := {}
			for i in waiting:
				var counts := {}
				for step in [-1, 1, -size.x, size.x]:
					var j: int = i + step
					if j < 0 or j >= world.terrain.size() or waiting.has(j) or (absi(step) == 1 and j / size.x != i / size.x):
						continue
					var near: int = world.terrain[j]
					if near != MAP.Terrain.EMPTY and not (lifting and near == lift):
						counts[near] = counts.get(near, 0) + 1
				if not counts.is_empty():
					var best: int = counts.keys()[0]
					for near in counts:
						if counts[near] > counts[best]:
							best = near
					ready[i] = best
			if ready.is_empty():
				# Nothing usable around (for example a map that is all road).
				for i in waiting:
					world.terrain[i] = MAP.Terrain.GRASS
				break
			for i in ready:
				world.terrain[i] = ready[i]
				waiting.erase(i)
	return changed

func paint_cliffs(from: Vector2, to: Vector2) -> void:
	var count := maxi(1, int(from.distance_to(to) / 48.0))
	var changed := false
	for step in count + 1:
		var at := from.lerp(to, float(step) / count)
		if not inside(at):
			continue
		var cell := Vector2i((at / MAP.TILE_SIZE).floor())
		var found := -1
		for i in world.map_data.cliffs.size():
			var item: Dictionary = world.map_data.cliffs[i]
			if Vector2i(int(item.x), int(item.y)) == cell:
				found = i
		if stroke_erase and found >= 0:
			world.map_data.cliffs.remove_at(found)
			changed = true
		elif not stroke_erase and found < 0:
			world.map_data.cliffs.append({"id": new_id(), "type": "cliff_mid", "x": cell.x, "y": cell.y})
			changed = true
	if changed:
		join_cliffs()
		mark_changed()

func join_cliffs() -> void:
	var cells := {}
	for item in world.map_data.cliffs:
		cells[Vector2i(int(item.x), int(item.y))] = item
	for cell in cells:
		var left: bool = cells.has(cell + Vector2i.LEFT)
		var right: bool = cells.has(cell + Vector2i.RIGHT)
		cells[cell].type = "cliff_mid" if left == right else ("cliff_right" if left else "cliff_left")
	world.build_cliffs()

# ---- fences ----

func walk_fence(at: Vector2) -> void:
	var limit := Vector2i(world.extent() / MAP.FENCE_STEP)
	for guard in 400:
		var gap := at - Vector2(fence_node) * MAP.FENCE_STEP
		# Past the halfway point plus a little slack, so a wobbly hand keeps its line.
		if maxf(absf(gap.x), absf(gap.y)) < MAP.FENCE_STEP * 0.62:
			return
		var across := absf(gap.x) >= absf(gap.y)
		var step := Vector2i(int(signf(gap.x)), 0) if across else Vector2i(0, int(signf(gap.y)))
		var next := fence_node + step
		if next.x < 0 or next.y < 0 or next.x > limit.x or next.y > limit.y:
			return
		add_fence(Vector2i(mini(fence_node.x, next.x), mini(fence_node.y, next.y)), "h" if across else "v")
		fence_node = next

func add_fence(node: Vector2i, dir: String) -> void:
	var limit := Vector2i(world.extent() / MAP.FENCE_STEP)
	var end := node + (Vector2i.RIGHT if dir == "h" else Vector2i.DOWN)
	if node.x < 0 or node.y < 0 or end.x > limit.x or end.y > limit.y:
		return
	for item in world.map_data.fences:
		if int(item.x) == node.x and int(item.y) == node.y and item.dir == dir:
			return
	var item := {"x": node.x, "y": node.y, "dir": dir}
	if not with_block.button_pressed:
		item["block"] = false
	world.map_data.fences.append(item)
	world.build_fences()
	mark_changed()

func fence_line(item: Dictionary) -> Array:
	var at := Vector2(item.x, item.y) * MAP.FENCE_STEP
	return [at, at + (Vector2.RIGHT if item.dir == "h" else Vector2.DOWN) * MAP.FENCE_STEP]

func fence_hit(item: Dictionary, from: Vector2, to: Vector2) -> bool:
	var line := fence_line(item)
	# Aim at the drawn boards, which stand above the ground line.
	var lift := Vector2(0, -18)
	if Geometry2D.segment_intersects_segment(from, to, line[0] + lift, line[1] + lift) != null:
		return true
	var middle: Vector2 = (line[0] + line[1]) * 0.5 + lift
	return Geometry2D.get_closest_point_to_segment(middle, from, to).distance_to(middle) < 34.0

func cut_fences(from: Vector2, to: Vector2) -> bool:
	var before: int = world.map_data.fences.size()
	world.map_data.fences = world.map_data.fences.filter(func(item): return not fence_hit(item, from, to))
	if world.map_data.fences.size() == before:
		return false
	world.build_fences()
	mark_changed()
	return true

# ---- objects ----

func new_id() -> String:
	return "edit_%d_%d" % [Time.get_ticks_usec(), randi() % 100000]

func place(raw: Vector2) -> void:
	if not inside(raw):
		status.text = "請放在地圖範圍內"
		return
	var at := raw.snapped(Vector2.ONE * 64.0) if snap.button_pressed else raw.round()
	at = at.clamp(Vector2.ZERO, world.extent())
	var item := {"id": new_id(), "x": at.x, "y": at.y}
	match tool.kind:
		"prop":
			item["type"] = tool.id
			if not with_block.button_pressed:
				item["block"] = false
			if world.PROP_CONFIG[tool.id].get("hangs", false):
				var host := host_at(at)
				if not host.is_empty():
					item["on"] = host.id
			world.map_data.props.append(item)
			world.add_prop(item)
		"decal":
			item.merge({"type": tool.id, "rotation": 0.0, "scale": 1.0})
			world.map_data.decals.append(item)
			world.build_decals()
		"spawner":
			item.merge({"monsterType": "slime", "maxCount": 2, "respawnSec": 5.0, "patrolRadius": 200.0})
			world.map_data.spawners.append(item)
			world.build_spawners()
	mark_changed()

## The tree, bush or building drawn at a point, for fruit to hang on.
func host_at(at: Vector2) -> Dictionary:
	var best := {}
	for item in world.map_data.props:
		if item.type in ["tree", "tree_b", "bush"]:
			var box := prop_rect(item)
			# Only the leafy part; the ground beside the trunk stays ground.
			box = box.grow_individual(-box.size.x * 0.06, 0, -box.size.x * 0.06, -box.size.y * (0.28 if item.type != "bush" else 0.1))
			if box.has_point(at) and (best.is_empty() or float(item.y) > float(best.y)):
				best = item
	for item in world.map_data.buildings:
		var box := BUILDING.bounds(item)
		box.position += Vector2(item.x, item.y)
		box.size.y -= 24.0
		if box.has_point(at) and (best.is_empty() or float(item.y) > float(best.y)):
			best = item
	return best

func prop_rect(item: Dictionary) -> Rect2:
	var cfg: Dictionary = world.PROP_CONFIG[item.type]
	var size: Vector2 = cfg.texture.get_size() * float(item.get("scale", 1.0))
	return Rect2(Vector2(item.x - size.x * 0.5, item.y - size.y * cfg.anchor_y), size)

## Topmost object under a point: [group, item], or [] when there is none.
func object_at(at: Vector2) -> Array:
	var best := {}
	var best_depth := -INF
	var group := "props"
	for item in world.map_data.props:
		var box := prop_rect(item)
		# Small things get a little slack instead of a tighter outline.
		if maxf(box.size.x, box.size.y) < 70.0:
			box = box.grow(6.0)
		# Ignore the mostly empty outer part of each picture.
		if box.grow_individual(-box.size.x * 0.15, -box.size.y * 0.08, -box.size.x * 0.15, 0).has_point(at):
			var host: Dictionary = world.find_host(item)
			var depth := float(item.y) if host.is_empty() else float(host.y) + 0.5
			if item.get("layer", "auto") == "front":
				depth += 1000000.0
			if depth > best_depth:
				best = item
				best_depth = depth
	for item in world.map_data.buildings:
		var box := BUILDING.bounds(item)
		box.position += Vector2(item.x, item.y)
		var hit := box.has_point(at)
		for part in item.get("parts", []):
			hit = hit or BUILDING.part_rect(part).has_point(at - Vector2(item.x, item.y))
		if hit and float(item.y) > best_depth:
			best = item
			best_depth = float(item.y)
			group = "buildings"
	if not best.is_empty():
		return [group, best]
	for item in world.map_data.spawners:
		if at.distance_to(Vector2(item.x, item.y)) < 44.0:
			return ["spawners", item]
	for item in world.map_data.decals:
		var size: Vector2 = world.DECAL_TEXTURES[item.type].get_size() * float(item.get("scale", 1.0))
		var local := (at - Vector2(item.x, item.y)).rotated(-deg_to_rad(float(item.get("rotation", 0.0))))
		if Rect2(-size * 0.4, size * 0.8).has_point(local):
			return ["decals", item]
	return []

func erase_along(from: Vector2, to: Vector2) -> void:
	var count := maxi(1, int(from.distance_to(to) / 24.0))
	for step in count + 1:
		erase_at(from.lerp(to, float(step) / count))
	cut_fences(from, to)
	var was := stroke_erase
	stroke_erase = true
	paint_cliffs(from, to)
	stroke_erase = was

func erase_at(at: Vector2) -> void:
	# A click removes one thing; a wide eraser also sweeps object bases it touches.
	var hits: Array = []
	var top := object_at(at)
	if not top.is_empty():
		hits.append(top)
	if tool.kind == "erase":
		for group in ["props", "spawners", "decals", "buildings"]:
			for item in world.map_data[group]:
				if at.distance_to(Vector2(item.x, item.y)) < brush.value and not [group, item] in hits:
					hits.append([group, item])
	for hit in hits:
		remove_object(hit[0], hit[1])

func remove_object(group: String, item: Dictionary) -> void:
	# Whatever hangs on it goes too.
	for other in world.map_data.props.duplicate():
		if other.get("on", "") == item.id:
			remove_object("props", other)
	for i in world.map_data[group].size():
		if world.map_data[group][i].id == item.id:
			world.map_data[group].remove_at(i)
			break
	match group:
		"props":
			world.remove_prop(item.id)
			# Nothing painted under the object: continue the surrounding ground.
			if fill_from_surroundings(cells_along(Vector2(item.x, item.y), Vector2(item.x, item.y), 64.0), MAP.Terrain.EMPTY):
				world.refresh_terrain()
		"decals":
			world.build_decals()
		"spawners":
			world.build_spawners()
		"buildings":
			world.remove_building(item.id)
	if not selected.is_empty() and selected.id == item.id:
		select({}, "")
	mark_changed()

# ---- selection ----

func select(item: Dictionary, group: String, part := -1) -> void:
	selected = item
	selected_group = group
	part_index = part
	last_edit = ""
	inspector.visible = not item.is_empty() and group != "buildings"
	building_panel.show_item(item if group == "buildings" else {}, selected_part())
	if inspector.visible:
		filling_fields = true
		var names := {"props": "物件", "spawners": "史萊姆生怪點", "decals": "地面貼花"}
		inspector_title.text = names[group]
		if group == "props":
			inspector_title.text = find_tool(item.type).get("label", "物件")
		var is_prop := group == "props"
		var can_block: bool = is_prop and world.PROP_CONFIG[item.type].collision != "none"
		fields.block.visible = can_block
		fields.block.button_pressed = item.get("block", true)
		for key in ["maxCount", "respawnSec", "patrolRadius"]:
			fields[key].get_parent().visible = group == "spawners"
		fields.rotation.get_parent().visible = group == "decals"
		fields.scale.get_parent().visible = group == "decals" or is_prop
		fields.flip.visible = is_prop
		fields.layer.visible = is_prop
		fields.flip.button_pressed = item.get("flip", false)
		fields.layer.select(MAP.PROP_LAYERS.find(item.get("layer", "auto")))
		fields.scale.value = item.get("scale", 1.0)
		for key in ["maxCount", "respawnSec", "patrolRadius", "rotation"]:
			if item.has(key):
				fields[key].value = item[key]
		filling_fields = false
	if is_instance_valid(overlay):
		overlay.refresh()

func selected_part() -> Dictionary:
	if selected_group != "buildings" or selected.is_empty() or part_index < 0 or part_index >= selected.get("parts", []).size():
		return {}
	return selected.parts[part_index]

## Topmost part of a building under a point, or -1.
func part_at(item: Dictionary, at: Vector2) -> int:
	var local := at - Vector2(item.x, item.y)
	var parts: Array = item.get("parts", [])
	for i in range(parts.size() - 1, -1, -1):
		if BUILDING.part_rect(parts[i]).grow(4.0).has_point(local):
			return i
	return -1

func select_at(at: Vector2) -> void:
	var hit := object_at(at)
	if hit.is_empty():
		select({}, "")
		return
	var part := part_at(hit[1], at) if hit[0] == "buildings" else -1
	select(hit[1], hit[0], part)
	if part >= 0:
		grab_offset = Vector2(selected_part().x, selected_part().y) + Vector2(selected.x, selected.y) - at
	else:
		grab_offset = Vector2(selected.x, selected.y) - at

func drag_selected(at: Vector2) -> void:
	if selected.is_empty() or (not stroke_changed and at.distance_to(stroke_start) < 6.0):
		return
	if not stroke_changed:
		remember()
	var part := selected_part()
	if not part.is_empty():
		var local := (at + grab_offset - Vector2(selected.x, selected.y)).round()
		var area := BUILDING.bounds(selected).grow_individual(20, 110, 20, 10)
		local = local.clamp(area.position, area.end)
		part.x = local.x
		part.y = local.y
		rebuild_selected()
		mark_changed()
		return
	var to := at + grab_offset
	to = to.snapped(Vector2.ONE * 64.0) if snap.button_pressed else to.round()
	to = to.clamp(Vector2.ZERO, world.extent())
	var moved := to - Vector2(selected.x, selected.y)
	selected.x = to.x
	selected.y = to.y
	if selected_group == "props" and world.PROP_CONFIG[selected.type].get("hangs", false):
		var host := host_at(to)
		if host.is_empty():
			selected.erase("on")
		else:
			selected["on"] = host.id
	for other in world.map_data.props:
		if other.get("on", "") == selected.id:
			other.x += moved.x
			other.y += moved.y
	rebuild_selected()
	mark_changed()

func rebuild_selected() -> void:
	match selected_group:
		"props":
			world.remove_prop(selected.id)
			world.add_prop(selected)
		"decals":
			world.build_decals()
		"spawners":
			world.build_spawners()
		"buildings":
			world.remove_building(selected.id)
			world.add_building(selected)
	for other in world.map_data.props:
		if other.get("on", "") == selected.id:
			world.remove_prop(other.id)
			world.add_prop(other)

## One undo step per continuous adjustment, such as dragging one slider.
func remember_edit(key: String) -> void:
	var now := Time.get_ticks_msec()
	if key != last_edit or now - last_edit_time > 900:
		remember()
	last_edit = key
	last_edit_time = now

func edit_selected(key: String, value: Variant) -> void:
	if filling_fields or selected.is_empty() or selected.get(key) == value:
		return
	remember_edit(key)
	if (key == "block" and value) or (key == "flip" and not value) or (key == "layer" and value == "auto"):
		selected.erase(key)
	else:
		selected[key] = value
	rebuild_selected()
	mark_changed()
	refresh_title()

func delete_selected() -> void:
	if selected.is_empty():
		return
	remember()
	if not selected_part().is_empty():
		selected.parts.remove_at(part_index)
		rebuild_selected()
		mark_changed()
		select(selected, "buildings")
	else:
		remove_object(selected_group, selected)
	refresh_title()

# ---- buildings ----

func place_building(raw: Vector2) -> void:
	if not inside(raw):
		return
	var at := raw.snapped(Vector2.ONE * 64.0) if snap.button_pressed else raw.round()
	var item := BUILDING.make(tool.id, new_id(), at)
	world.map_data.buildings.append(item)
	world.add_building(item)
	mark_changed()
	# Straight to editing it; the panel only shows for a selected building.
	stroke = ""
	refresh_title()
	choose("select")
	select(item, "buildings")
	status.text = "已蓋好。拖移房子搬動，點門窗可單獨搬動，右側加入零件"

func edit_building(key: String, value: Variant) -> void:
	if selected_group != "buildings" or selected.is_empty():
		return
	var part := selected_part()
	var for_part := key in ["scale", "flip", "color"]
	if for_part and part.is_empty():
		return
	var target := part if for_part else selected
	if target.get(key) == value:
		return
	remember_edit(key)
	if not for_part:
		shift_parts(key, value)
	if key == "block" and value:
		target.erase(key)
	else:
		target[key] = value
	rebuild_selected()
	mark_changed()
	refresh_title()
	building_panel.show_item(selected, part)

## Keeps doors, windows and roof pieces in place while the house is resized.
func shift_parts(key: String, value: Variant) -> void:
	if not key in ["width", "wallHeight", "roofHeight"]:
		return
	var before := float(BUILDING.value(selected, key))
	var wall := float(BUILDING.value(selected, "wallHeight"))
	for part in selected.get("parts", []):
		if key == "width":
			part.x = float(part.x) * float(value) / before
		elif float(part.y) < -wall:
			if key == "wallHeight":
				part.y = float(part.y) - (float(value) - before)
			else:
				part.y = -wall + (float(part.y) + wall) * float(value) / before

func add_part(type: String) -> void:
	if selected_group != "buildings" or selected.is_empty():
		return
	remember()
	var size: Vector2 = BUILDING.PARTS[type].get_size() * BUILDING.PART_SCALE
	var wall := float(BUILDING.value(selected, "wallHeight"))
	var top := wall + float(BUILDING.value(selected, "roofHeight"))
	var y := -wall * 0.5
	if type.begins_with("door"):
		y = -size.y * 0.5
	elif type in ["dormer", "dormer_shutters"]:
		y = -(wall + top) * 0.5
	elif type in ["chimney", "weathervane", "finial"]:
		y = -top - size.y * 0.35
	elif type == "flower_box":
		y = -minf(34.0, wall * 0.3)
	elif type == "beam":
		y = -size.y * 0.5
	# Take the clearest spot along the wall.
	var x := 0.0
	var least := INF
	var half := float(BUILDING.value(selected, "width")) * 0.5 - size.x * 0.5
	for i in 24:
		var tried: float = ceilf(i / 2.0) * 28.0 * (1.0 if i % 2 == 0 else -1.0)
		var box := Rect2(Vector2(tried, y) - size * 0.5, size)
		if absf(tried) > half:
			continue
		var covered := 0.0
		for other in selected.get("parts", []):
			covered += BUILDING.part_rect(other).intersection(box).get_area()
		if covered < least:
			least = covered
			x = tried
	if type == "flower_box":
		# Under the first window that has none yet.
		for other in selected.get("parts", []):
			if not other.type.begins_with("window"):
				continue
			var below := Vector2(other.x, BUILDING.part_rect(other).end.y + 2.0)
			if not selected.parts.any(func(p): return p.type == "flower_box" and Vector2(p.x, p.y).distance_to(below) < 24.0):
				x = below.x
				y = below.y
				break
	if not selected.has("parts"):
		selected["parts"] = []
	selected.parts.append({"type": type, "x": x, "y": y})
	finish_parts(selected.parts.size() - 1)

func copy_part() -> void:
	var part := selected_part()
	if part.is_empty():
		return
	remember()
	var copy := part.duplicate()
	copy.x = float(copy.x) + BUILDING.part_rect(part).size.x + 12.0
	selected.parts.append(copy)
	finish_parts(selected.parts.size() - 1)

func raise_part() -> void:
	var part := selected_part()
	if part.is_empty():
		return
	remember()
	selected.parts.remove_at(part_index)
	selected.parts.append(part)
	finish_parts(selected.parts.size() - 1)

func finish_parts(index: int) -> void:
	rebuild_selected()
	mark_changed()
	refresh_title()
	select(selected, "buildings", index)

func copy_building() -> void:
	if selected_group != "buildings" or selected.is_empty():
		return
	remember()
	var copy := selected.duplicate(true)
	copy.id = new_id()
	copy.x = minf(float(copy.x) + float(BUILDING.value(copy, "width")) + 80.0, world.extent().x - 40.0)
	world.map_data.buildings.append(copy)
	world.add_building(copy)
	mark_changed()
	refresh_title()
	select(copy, "buildings")

func delete_building() -> void:
	if selected_group != "buildings" or selected.is_empty():
		return
	remember()
	remove_object("buildings", selected)
	refresh_title()

func set_water_blocks(on: bool) -> void:
	if world.map_data.get("waterBlocks", true) == on:
		return
	remember()
	world.map_data["waterBlocks"] = on
	world.build_water()
	mark_changed()
	refresh_title()

# ---- history ----

func snapshot() -> Dictionary:
	return {"map": world.map_data.duplicate(true), "terrain": world.terrain.duplicate(), "blocks": world.blocks.duplicate()}

func remember() -> void:
	undo_stack.append(snapshot())
	if undo_stack.size() > UNDO_LIMIT:
		undo_stack.pop_front()

func undo() -> void:
	step_history(undo_stack, redo_stack)

func redo() -> void:
	step_history(redo_stack, undo_stack)

func step_history(from: Array, to: Array) -> void:
	end_stroke()
	if from.is_empty():
		return
	to.append(snapshot())
	var state: Dictionary = from.pop_back()
	select({}, "")
	state.map["terrain"] = MAP.encode_grid(state.terrain)
	state.map["blocks"] = MAP.encode_grid(state.blocks)
	world.rebuild(state.map, true)
	dirty = true
	refresh_title()
	overlay.refresh()

# ---- files ----

func guard_unsaved(action: Callable) -> void:
	if not dirty:
		action.call()
		return
	pending_action = action
	confirm.popup_centered()

func map_names() -> PackedStringArray:
	var names := PackedStringArray()
	for file in DirAccess.get_files_at(world.MAP_DIR):
		if file.ends_with(".json"):
			names.append(file.get_basename())
	names.sort()
	return names

func fill_open_menu() -> void:
	var popup := open_menu.get_popup()
	popup.clear()
	for name_ in map_names():
		popup.add_item(name_)

func open_listed(id: int) -> void:
	var name_ := open_menu.get_popup().get_item_text(open_menu.get_popup().get_item_index(id))
	guard_unsaved(func(): open_map(name_))

func open_map(name_: String) -> void:
	var error: String = world.load_map(world.MAP_DIR + name_ + ".json")
	if not error.is_empty():
		status.text = "開啟失敗：" + error
		return
	start_fresh()
	status.text = "已開啟 " + name_

func start_fresh() -> void:
	undo_stack.clear()
	redo_stack.clear()
	dirty = false
	line_anchor = Vector2.INF
	select({}, "")
	refresh_title()
	if root.visible:
		view_all()
	overlay.refresh()

func show_dialog(action: String, text: String) -> VBoxContainer:
	dialog_action = action
	dialog.title = text
	dialog_fields = {}
	for child in dialog.get_children():
		if child is VBoxContainer:
			dialog.remove_child(child)
			child.queue_free()
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	dialog.add_child(column)
	var problem := Label.new()
	problem.add_theme_color_override("font_color", Color("ff9c8a"))
	problem.hide()
	column.add_child(problem)
	dialog_fields["problem"] = problem
	dialog.reset_size()
	return column

func add_name_field(column: VBoxContainer, value: String) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = "地圖名稱"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var edit := LineEdit.new()
	edit.text = value
	edit.custom_minimum_size.x = 240
	row.add_child(edit)
	column.add_child(row)
	dialog_fields["name"] = edit

func add_choice(column: VBoxContainer, key: String, options: Array) -> void:
	var choice := OptionButton.new()
	for option in options:
		choice.add_item(option)
	column.add_child(choice)
	dialog_fields[key] = choice

func ask_new() -> void:
	guard_unsaved(func():
		var column := show_dialog("new", "新地圖")
		add_name_field(column, free_name("map"))
		dialog_fields["width"] = add_spin(column, "寬（格，每格 128 px）", 8, 128, 1, 32)
		dialog_fields["height"] = add_spin(column, "高（格）", 6, 128, 1, 24)
		add_choice(column, "fill", ["空白", "全部草皮", "隨機草原", "隨機海岸"])
		dialog_fields["seed"] = add_spin(column, "隨機種子", 0, 999999, 1, randi() % 1000000)
		dialog.popup_centered())

func ask_save_as() -> void:
	add_name_field(show_dialog("save_as", "另存地圖"), free_name(world.map_path.get_file().get_basename()))
	dialog.popup_centered()

func ask_resize() -> void:
	var column := show_dialog("resize", "地圖大小")
	dialog_fields["width"] = add_spin(column, "寬（格，每格 128 px）", 8, 128, 1, world.map_data.ground.width)
	dialog_fields["height"] = add_spin(column, "高（格）", 6, 128, 1, world.map_data.ground.height)
	add_choice(column, "anchor", ["保留左上角，往右下增減", "保留中央，四邊增減"])
	add_choice(column, "fill", ["新增區域補草皮", "新增區域留空白"])
	dialog.popup_centered()

func free_name(base: String) -> String:
	var used := map_names()
	var name_ := base
	var n := 2
	while name_ in used:
		name_ = "%s_%d" % [base, n]
		n += 1
	return name_

func run_dialog() -> void:
	if dialog_fields.has("name"):
		var problem := name_problem(dialog_fields.name.text)
		dialog_fields.problem.text = problem
		dialog_fields.problem.visible = not problem.is_empty()
		if not problem.is_empty():
			return
	dialog.hide()
	match dialog_action:
		"new":
			new_map(dialog_fields.name.text.strip_edges(), int(dialog_fields.width.value), int(dialog_fields.height.value), dialog_fields.fill.selected, int(dialog_fields.seed.value))
		"save_as":
			write_map(world.MAP_DIR + dialog_fields.name.text.strip_edges() + ".json")
		"resize":
			resize_map(int(dialog_fields.width.value), int(dialog_fields.height.value), dialog_fields.anchor.selected == 1, MAP.Terrain.GRASS if dialog_fields.fill.selected == 0 else MAP.Terrain.EMPTY)

func name_problem(raw: String) -> String:
	var name_ := raw.strip_edges()
	if name_.is_empty() or not name_.is_valid_filename() or name_.begins_with("."):
		return "名稱不能空白，也不能含有 / \\ : * ? \" < > |"
	if name_.to_lower() in Array(map_names()).map(func(n): return n.to_lower()):
		return "已有同名地圖：" + name_
	return ""

func new_map(name_: String, width: int, height: int, fill: int, seed_value: int) -> void:
	var data: Dictionary = GENERATOR.meadow(width, height, seed_value, fill == 3) if fill >= 2 else MAP.blank(width, height, MAP.Terrain.GRASS if fill == 1 else MAP.Terrain.EMPTY)
	world.map_path = world.MAP_DIR + name_ + ".json"
	world.rebuild(data)
	start_fresh()
	dirty = true
	refresh_title()
	if fill == 0:
		choose("grass")
		rect_mode.button_pressed = true
		status.text = "空白地圖：拖出一個區塊鋪上草皮"
	else:
		status.text = "已建立 %s，按 Ctrl+S 儲存" % name_

func resize_map(width: int, height: int, centered: bool, fill: int) -> void:
	var old_ground: Dictionary = world.map_data.ground
	if width == int(old_ground.width) and height == int(old_ground.height):
		return
	remember()
	var data: Dictionary = world.map_data.duplicate(true)
	var shift := Vector2i.ZERO
	if centered:
		shift = Vector2i(floori((width - old_ground.width) / 2.0), floori((height - old_ground.height) / 2.0))
	data.ground.width = width
	data.ground.height = height
	var move := Vector2(shift) * MAP.TILE_SIZE
	var bounds := Rect2(Vector2.ZERO, Vector2(width, height) * MAP.TILE_SIZE)
	for group in ["props", "decals", "spawners", "buildings"]:
		for item in data[group]:
			item.x += move.x
			item.y += move.y
		data[group] = data[group].filter(func(item): return bounds.grow(1).has_point(Vector2(item.x, item.y)))
	for item in data.cliffs:
		item.x += shift.x
		item.y += shift.y
	data.cliffs = data.cliffs.filter(func(item): return Rect2i(0, 0, width, height).has_point(Vector2i(int(item.x), int(item.y))))
	for item in data.fences:
		item.x += shift.x * 2
		item.y += shift.y * 2
	data.fences = data.fences.filter(func(item): return item.x >= 0 and item.y >= 0 and item.x + int(item.dir == "h") <= width * 2 and item.y + int(item.dir == "v") <= height * 2)
	if data.ground.has("tiles"):
		for cell in data.ground.tiles:
			cell.x += shift.x
			cell.y += shift.y
		data.ground.tiles = data.ground.tiles.filter(func(cell): return Rect2i(0, 0, width, height).has_point(Vector2i(int(cell.x), int(cell.y))))
	var spawn := (Vector2(data.playerSpawn.x, data.playerSpawn.y) + move).clamp(Vector2.ONE * 40.0, bounds.end - Vector2.ONE * 40.0)
	data.playerSpawn = {"x": spawn.x, "y": spawn.y}
	data["terrain"] = MAP.encode_grid(moved_grid(world.terrain, old_ground, data.ground, shift, fill))
	data["blocks"] = MAP.encode_grid(moved_grid(world.blocks, old_ground, data.ground, shift, MAP.Block.NONE))
	world.rebuild(data, true)
	world.player.position = (world.player.position + move).clamp(Vector2.ONE * 40.0, bounds.end - Vector2.ONE * 40.0)
	select({}, "")
	mark_changed()
	refresh_title()
	view_all()
	status.text = "地圖改為 %d × %d 格，可復原" % [width, height]

func moved_grid(cells: PackedByteArray, from: Dictionary, to: Dictionary, shift: Vector2i, fill: int) -> PackedByteArray:
	var old_size := MAP.grid_size(from)
	var size := MAP.grid_size(to)
	var result := MAP.filled_grid(to, fill)
	var offset := shift * MAP.CELLS_PER_TILE
	for y in range(maxi(0, offset.y), mini(size.y, old_size.y + offset.y)):
		for x in range(maxi(0, offset.x), mini(size.x, old_size.x + offset.x)):
			result[y * size.x + x] = cells[(y - offset.y) * old_size.x + x - offset.x]
	return result

func save() -> void:
	write_map(world.map_path)

func write_map(path: String) -> void:
	end_stroke()
	var data: Dictionary = world.export_data()
	var problem := MAP.validate(data)
	if not problem.is_empty():
		status.text = "未儲存，資料有誤：" + problem
		return
	if FileAccess.file_exists(path):
		# Keep the previous version, so a bad save is never final.
		DirAccess.make_dir_recursive_absolute(BACKUP_DIR)
		var stamp := Time.get_datetime_string_from_system().replace(":", "-")
		DirAccess.copy_absolute(path, BACKUP_DIR + path.get_file().get_basename() + "_" + stamp + ".json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		status.text = "儲存失敗：" + error_string(FileAccess.get_open_error())
		return
	file.store_string(MAP.serialize(data))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		status.text = "寫入失敗：" + error_string(error)
		return
	world.map_path = path
	dirty = false
	refresh_title()
	var notes := warnings()
	status.text = "已儲存 " + ProjectSettings.globalize_path(path) + ("　注意：" + "；".join(notes) if not notes.is_empty() else "")

func make_start_map() -> void:
	if dirty or not FileAccess.file_exists(world.map_path):
		status.text = "請先儲存這張地圖，再設為起始地圖"
		return
	var file := FileAccess.open(world.START_MAP_FILE, FileAccess.WRITE)
	if file == null:
		status.text = "設定失敗：" + error_string(FileAccess.get_open_error())
		return
	var name_: String = world.map_path.get_file().get_basename()
	file.store_string(JSON.stringify({"map": name_}, "\t") + "\n")
	file.close()
	status.text = "遊戲開始時會載入 " + name_

## Problems that make a map hard to play; they never stop a save.
func warnings() -> PackedStringArray:
	var notes := PackedStringArray()
	var spawn := Vector2(world.map_data.playerSpawn.x, world.map_data.playerSpawn.y)
	if blocked_at(spawn, MAP.Block.PLAYER):
		notes.append("玩家出生點被擋住")
	for item in world.map_data.spawners:
		if blocked_at(Vector2(item.x, item.y), MAP.Block.MONSTER):
			notes.append("有生怪點被擋住")
			break
	var empty: int = world.terrain.count(MAP.Terrain.EMPTY)
	if empty > 0:
		notes.append("還有 %d%% 空白地面" % maxi(1, roundi(100.0 * empty / world.terrain.size())))
	return notes

func blocked_at(at: Vector2, audience: int) -> bool:
	var size := MAP.grid_size(world.map_data.ground)
	var cell := Vector2i((at / MAP.CELL).floor()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
	if world.blocks[cell.y * size.x + cell.x] in [MAP.Block.ALL, audience]:
		return true
	if world.map_data.get("waterBlocks", true) and world.terrain[cell.y * size.x + cell.x] == MAP.Terrain.WATER:
		return true
	for item in world.map_data.props:
		var cfg: Dictionary = world.PROP_CONFIG[item.type]
		var base: Vector2 = cfg.size * float(item.get("scale", 1.0))
		if cfg.collision != "none" and item.get("block", true) and Rect2(Vector2(item.x, item.y) - base * 0.5, base).has_point(at):
			return true
	for item in world.map_data.buildings:
		if item.get("block", true) and BUILDING.footprint(item).has_point(at - Vector2(item.x, item.y)):
			return true
	for item in world.map_data.fences:
		if item.get("block", true) and world.fence_rect(item).has_point(at):
			return true
	return world.map_data.cliffs.any(func(item): return Rect2(MAP.cliff_rect(item).position + Vector2(0, 48), Vector2(128, 58)).has_point(at))
