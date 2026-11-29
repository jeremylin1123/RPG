extends CanvasLayer

const MAP = preload("res://scripts/map_data.gd")

const TOOL_SPECS := [
	{"label": "放置大樹 A", "kind": "prop", "type": "tree"},
	{"label": "放置大樹 B", "kind": "prop", "type": "tree_b"},
	{"label": "放置柵欄（128px 中段）", "kind": "prop", "type": "fence"},
	{"label": "放置柵欄（末端斜撐）", "kind": "prop", "type": "fence_end"},
	{"label": "放置岩石 A", "kind": "prop", "type": "rock"},
	{"label": "放置岩石 B", "kind": "prop", "type": "rock_b"},
	{"label": "放置灌木", "kind": "prop", "type": "bush"},
	{"label": "放置花叢（無碰撞）", "kind": "prop", "type": "flower"},
	{"label": "放置蘑菇（無碰撞）", "kind": "prop", "type": "mushroom"},
	{"label": "貼花：泥土空地（大）", "kind": "decal", "type": "dirt_patch_large"},
	{"label": "貼花：泥土空地（小）", "kind": "decal", "type": "dirt_patch_small"},
	{"label": "貼花：泥土小徑（直段）", "kind": "decal", "type": "dirt_path_straight"},
	{"label": "貼花：泥土小徑（彎段）", "kind": "decal", "type": "dirt_path_curve"},
	{"label": "崖壁磚：左端（含碰撞）", "kind": "cliff", "type": "cliff_left"},
	{"label": "崖壁磚：中段（含碰撞）", "kind": "cliff", "type": "cliff_mid"},
	{"label": "崖壁磚：右端（含碰撞）", "kind": "cliff", "type": "cliff_right"},
	{"label": "放置生怪點", "kind": "spawner", "type": "slime"},
	{"label": "繪製碰撞格", "kind": "collision", "type": "cell"},
	{"label": "橡皮擦", "kind": "eraser", "type": "erase"},
]

var world: Node2D
var panel: PanelContainer
var status: Label
var tools: OptionButton
var snap: CheckBox
var decal_angle: SpinBox
var dialog: FileDialog
var overlay: Node2D
var count := 0

func _ready() -> void:
	layer = 10
	panel = PanelContainer.new()
	panel.position = Vector2(1494, 90)
	panel.custom_minimum_size = Vector2(390, 720)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("172b32e8")
	style.border_color = Color("c9d99b")
	style.set_border_width_all(2)
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	var title := Label.new()
	title.text = "地圖工作台 / DEV"
	title.add_theme_font_size_override("font_size", 28)
	column.add_child(title)
	var hint := Label.new()
	hint.text = "F1 開關 · 編輯時暫停移動\n左鍵放置 · 右鍵刪除\n紅：阻擋 / 橘：崖壁 / 綠：巡邏半徑"
	hint.add_theme_font_size_override("font_size", 18)
	column.add_child(hint)
	tools = OptionButton.new()
	for spec in TOOL_SPECS:
		tools.add_item(spec.label)
	tools.custom_minimum_size.y = 46
	column.add_child(tools)
	snap = CheckBox.new()
	snap.text = "對齊 128 × 128 網格"
	snap.button_pressed = true
	column.add_child(snap)

	var angle_row := HBoxContainer.new()
	angle_row.add_theme_constant_override("separation", 10)
	var angle_label := Label.new()
	angle_label.text = "貼花旋轉角度 (°)"
	angle_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	angle_row.add_child(angle_label)
	decal_angle = SpinBox.new()
	decal_angle.min_value = -180.0
	decal_angle.max_value = 180.0
	decal_angle.step = 5.0
	decal_angle.value = 0.0
	decal_angle.custom_minimum_size = Vector2(110, 36)
	angle_row.add_child(decal_angle)
	column.add_child(angle_row)

	for entry in [["匯出 JSON（檔案＋剪貼簿）", export_json], ["載入 JSON", load_json]]:
		var button := Button.new()
		button.text = entry[0]
		button.custom_minimum_size.y = 46
		button.pressed.connect(entry[1])
		column.add_child(button)
	status = Label.new()
	status.text = "已載入草原範例\n支援道具、泥土貼花與崖壁磚\n新增生怪點：史萊姆 × 2（巡邏 200 px）"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(340, 130)
	column.add_child(status)
	dialog = FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = PackedStringArray(["*.json ; 地圖 JSON"])
	dialog.file_selected.connect(file_selected)
	add_child(dialog)
	overlay = Node2D.new()
	overlay.set_script(load("res://editor_tools/overlay.gd"))
	overlay.world = world
	world.add_child(overlay)
	panel.hide()
	overlay.hide()

func toggle() -> void:
	panel.visible = not panel.visible
	overlay.visible = panel.visible
	world.set_editing(panel.visible)
	if not panel.visible:
		dialog.hide()

func _unhandled_input(event: InputEvent) -> void:
	if not panel.visible or dialog.visible or not event is InputEventMouseButton or not event.pressed:
		return
	if event.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		return
	var pos: Vector2 = world.get_global_mouse_position()
	var spec: Dictionary = TOOL_SPECS[tools.selected]
	if event.button_index == MOUSE_BUTTON_RIGHT or spec.kind == "eraser":
		erase_at(pos)
	else:
		place_at(pos)
	get_viewport().set_input_as_handled()

func place_at(raw: Vector2) -> void:
	var extent := Vector2(world.map_data.ground.width, world.map_data.ground.height) * 128
	if not Rect2(Vector2.ZERO, extent).has_point(raw):
		status.text = "請放置於地圖範圍內"
		return
	var pos := raw.snapped(Vector2(128, 128)) if snap.button_pressed else raw
	pos = pos.clamp(Vector2.ZERO, extent - Vector2.ONE)
	count += 1
	var id := "edit_%d_%d" % [Time.get_ticks_usec(), count]
	var spec: Dictionary = TOOL_SPECS[tools.selected]
	match spec.kind:
		"prop":
			world.map_data.props.append({"id": id, "type": spec.type, "x": pos.x, "y": pos.y})
		"decal":
			if not world.map_data.has("decals"):
				world.map_data["decals"] = []
			world.map_data.decals.append({
				"id": id,
				"type": spec.type,
				"x": pos.x,
				"y": pos.y,
				"rotation": decal_angle.value,
				"scale": 1.0,
			})
		"cliff":
			if not world.map_data.has("cliffs"):
				world.map_data["cliffs"] = []
			var cell := (raw / 128.0).floor()
			for i in range(world.map_data.cliffs.size() - 1, -1, -1):
				var existing: Dictionary = world.map_data.cliffs[i]
				if int(existing.x) == int(cell.x) and int(existing.y) == int(cell.y):
					world.map_data.cliffs.remove_at(i)
			world.map_data.cliffs.append({"id": id, "type": spec.type, "x": int(cell.x), "y": int(cell.y)})
		"spawner":
			world.map_data.spawners.append({"id": id, "monsterType": "slime", "x": pos.x, "y": pos.y, "maxCount": 2, "respawnSec": 5.0, "patrolRadius": 200.0})
		"collision":
			var cell := (raw / 128.0).floor()
			for item in world.map_data.collisions:
				if item.type == "cell" and Vector2(item.x, item.y) == cell:
					return
			world.map_data.collisions.append({"id": id, "type": "cell", "x": int(cell.x), "y": int(cell.y)})
		_:
			return
	world.rebuild(world.map_data)
	status.text = "已放置（%s）· 尚未匯出" % spec.label

func erase_at(pos: Vector2) -> void:
	# Most recently placed item wins. Priority: props -> spawners -> collisions -> cliffs -> decals.
	for key in ["props", "spawners", "collisions", "cliffs", "decals"]:
		if not world.map_data.has(key):
			continue
		var items: Array = world.map_data[key]
		for i in range(items.size() - 1, -1, -1):
			var item: Dictionary = items[i]
			var hit := false
			if key == "collisions":
				hit = MAP.collision_rect(item).has_point(pos)
			elif key == "cliffs":
				hit = MAP.cliff_rect(item).has_point(pos)
			elif key == "decals":
				hit = pos.distance_to(Vector2(item.x, item.y)) < 96.0
			else:
				hit = pos.distance_to(Vector2(item.x, item.y)) < 64.0
			if hit:
				items.remove_at(i)
				world.rebuild(world.map_data)
				status.text = "已刪除 · 尚未匯出"
				return

func export_json() -> void:
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	dialog.current_file = "map.json"
	dialog.popup_centered_ratio(0.65)

func load_json() -> void:
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.popup_centered_ratio(0.65)

func file_selected(path: String) -> void:
	if dialog.file_mode == FileDialog.FILE_MODE_SAVE_FILE:
		var text := MAP.serialize(world.map_data)
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			status.text = "儲存失敗：" + error_string(FileAccess.get_open_error())
			return
		file.store_string(text)
		file.flush()
		var error := file.get_error()
		file.close()
		if error != OK:
			status.text = "寫入失敗：" + error_string(error)
			return
		DisplayServer.clipboard_set(text)
		status.text = "已儲存並複製至剪貼簿\n" + path
	else:
		var result := MAP.read(path)
		if result.has("error"):
			status.text = result.error
			return
		world.rebuild(result.data)
		status.text = "載入成功\n" + path
