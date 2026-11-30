extends SceneTree
## Drives the map editor with real mouse and key events and saves screenshots.
## ENABLE_LEVEL_EDITOR=true CAPTURE_DIR=<dir> godot --path . --resolution 1920x1080 --script tests/capture_editor.gd

var world: Node2D
var editor: CanvasLayer
var out := OS.get_environment("CAPTURE_DIR")

func _initialize() -> void:
	call_deferred("run")

func frames(n: int) -> void:
	for i in n:
		await process_frame

func shot(name_: String) -> void:
	await frames(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name_ + ".png"))

func screen(at: Vector2) -> Vector2:
	return world.get_global_transform_with_canvas() * at

func mouse(at: Vector2, button: int, pressed: bool, shift := false) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = button
	event.pressed = pressed
	event.shift_pressed = shift
	event.button_mask = (1 << (button - 1)) if pressed else 0
	root.push_input(event)

func motion(at: Vector2, button := 0) -> void:
	root.warp_mouse(at)
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	event.button_mask = (1 << (button - 1)) if button else 0
	root.push_input(event)

func key(code: int, ctrl := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.ctrl_pressed = ctrl
	event.pressed = true
	root.push_input(event)
	await frames(2)

func drag(points: Array, button := MOUSE_BUTTON_LEFT) -> void:
	motion(screen(points[0]))
	await frames(2)
	mouse(screen(points[0]), button, true)
	for i in range(1, points.size()):
		for step in range(1, 9):
			motion(screen(points[i - 1].lerp(points[i], step / 8.0)), button)
			await process_frame
	mouse(screen(points[-1]), button, false)
	await frames(2)

func click_button(button: Control) -> void:
	var at := button.get_global_rect().get_center()
	motion(at)
	await process_frame
	mouse(at, MOUSE_BUTTON_LEFT, true)
	await process_frame
	mouse(at, MOUSE_BUTTON_LEFT, false)
	await frames(2)

func run() -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	world = load("res://scenes/World.tscn").instantiate()
	root.add_child(world)
	await frames(4)
	editor = world.editor_module
	await key(KEY_F1)
	await shot("1_open")
	await key(KEY_HOME)
	await shot("2_whole_map")
	editor.ask_new()
	await shot("3_new_dialog")
	editor.dialog.hide()
	editor.new_map("capture_tmp", 18, 10, 0, 0)
	await frames(3)
	await drag([Vector2(100, 100), Vector2(2200, 1180)])
	await shot("4_blank_area_fill")
	await key(KEY_TAB)
	await click_button(editor.tool_buttons.road)
	await drag([Vector2(120, 900), Vector2(500, 780), Vector2(850, 820), Vector2(1250, 520), Vector2(1700, 480), Vector2(2150, 260)])
	await drag([Vector2(1250, 520), Vector2(1050, 250), Vector2(1080, 120)])
	await click_button(editor.tool_buttons.fence)
	await drag([Vector2(1400, 700), Vector2(1980, 700), Vector2(1980, 1020), Vector2(1400, 1020), Vector2(1400, 700)])
	await drag([Vector2(1640, 940), Vector2(1640, 1060)], MOUSE_BUTTON_RIGHT)
	await click_button(editor.tool_buttons.cliff)
	await drag([Vector2(300, 320), Vector2(800, 320)])
	await click_button(editor.tool_buttons.tree)
	await drag([Vector2(300, 560), Vector2(900, 560)])
	await click_button(editor.tool_buttons.flower)
	await drag([Vector2(1000, 1000), Vector2(1250, 1060)])
	await shot("5_painted")
	await click_button(editor.tool_buttons.block_all)
	await drag([Vector2(140, 1060), Vector2(700, 1080), Vector2(900, 1000)])
	await click_button(editor.tool_buttons.block_player)
	await drag([Vector2(1900, 500), Vector2(2100, 560)])
	await click_button(editor.tool_buttons.block_monster)
	await drag([Vector2(1500, 250), Vector2(1800, 200)])
	await shot("6_blocks")
	await key(KEY_B)
	await click_button(editor.tool_buttons.repair)
	await drag([Vector2(1000, 660), Vector2(1140, 640)])
	await click_button(editor.tool_buttons.select)
	await drag([Vector2(300, 470), Vector2(302, 470)])
	await shot("7_repaired_and_selected")
	print("STATE fences=%d cliffs=%d props=%d dirt=%d blocks=%d undo=%d stroke=[%s]" % [world.map_data.fences.size(), world.map_data.cliffs.size(), world.map_data.props.size(), world.terrain.count(2), world.blocks.size() - world.blocks.count(0), editor.undo_stack.size(), editor.stroke])
	await key(KEY_F1)
	await shot("8_play")
	quit()
