extends CanvasLayer

const MAP = preload("res://scripts/map_data.gd")
var world: Node2D
var panel: PanelContainer
var status: Label
var tools: OptionButton
var snap: CheckBox
var dialog: FileDialog
var overlay: Node2D
var count := 0

func _ready() -> void:
	layer = 10
	panel = PanelContainer.new()
	panel.position = Vector2(1510, 110)
	panel.custom_minimum_size = Vector2(374, 650)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("172b32")
	style.border_color = Color("a6c5ad")
	style.set_border_width_all(2)
	style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	panel.add_child(column)
	var title := Label.new()
	title.text = "地圖工作台 / DEV"
	title.add_theme_font_size_override("font_size", 28)
	column.add_child(title)
	var hint := Label.new()
	hint.text = "F1 開關 · 編輯時暫停移動\n左鍵放置 · 右鍵刪除\n紅色：阻擋 / 綠色：巡邏半徑"
	hint.add_theme_font_size_override("font_size", 20)
	column.add_child(hint)
	tools = OptionButton.new()
	for label in ["放置樹木", "放置柵欄", "放置岩石", "放置生怪點", "繪製碰撞格", "橡皮擦"]:
		tools.add_item(label)
	tools.custom_minimum_size.y = 48
	column.add_child(tools)
	snap = CheckBox.new()
	snap.text = "對齊 128 × 128 網格"
	snap.button_pressed = true
	column.add_child(snap)
	for entry in [["匯出 JSON（檔案＋剪貼簿）", export_json], ["載入 JSON", load_json]]:
		var button := Button.new()
		button.text = entry[0]
		button.custom_minimum_size.y = 48
		button.pressed.connect(entry[1])
		column.add_child(button)
	status = Label.new()
	status.text = "已載入草原範例\n新增生怪點：史萊姆 × 2\n重生 5 秒 / 巡邏 200 px"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(320, 120)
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
	if event.button_index == MOUSE_BUTTON_RIGHT or tools.selected == 5:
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
	if tools.selected < 3:
		world.map_data.props.append({"id": id, "type": MAP.PROP_TYPES[tools.selected], "x": pos.x, "y": pos.y})
	elif tools.selected == 3:
		world.map_data.spawners.append({"id": id, "monsterType": "slime", "x": pos.x, "y": pos.y, "maxCount": 2, "respawnSec": 5.0, "patrolRadius": 200.0})
	else:
		var cell := (raw / 128.0).floor()
		for item in world.map_data.collisions:
			if item.type == "cell" and Vector2(item.x, item.y) == cell:
				return
		world.map_data.collisions.append({"id": id, "type": "cell", "x": cell.x, "y": cell.y})
	world.rebuild(world.map_data)
	status.text = "已放置 · 尚未匯出"

func erase_at(pos: Vector2) -> void:
	# Most recently placed item wins. Collision rectangles use their actual bounds.
	for key in ["props", "spawners", "collisions"]:
		var items: Array = world.map_data[key]
		for i in range(items.size() - 1, -1, -1):
			var item: Dictionary = items[i]
			var hit := MAP.collision_rect(item).has_point(pos) if key == "collisions" else pos.distance_to(Vector2(item.x, item.y)) < 64.0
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
