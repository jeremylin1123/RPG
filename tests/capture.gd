extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var world = load("res://scenes/World.tscn").instantiate()
	root.add_child(world)
	await process_frame
	await process_frame
	var open_editor := OS.get_environment("CAPTURE_EDITOR").to_lower()
	var want_editor := open_editor == "true" or (open_editor.is_empty() and OS.get_environment("ENABLE_LEVEL_EDITOR").to_lower() == "true")
	if want_editor:
		if not is_instance_valid(world.editor_module):
			push_error("Enable development editor before screenshot")
			quit(1)
			return
		var key := InputEventKey.new()
		key.physical_keycode = KEY_F1
		key.pressed = true
		Input.parse_input_event(key)
		await process_frame
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := OS.get_environment("CAPTURE_PATH")
	if path.is_empty():
		path = "C:/Users/User/rpg-stage/bgart2-editor.png" if want_editor else "C:/Users/User/rpg-stage/bgart2-game.png"
	var error := image.save_png(path)
	print("SCREENSHOT ", path, " size=", image.get_size(), " error=", error, " editing=", world.editing)
	quit(error)
