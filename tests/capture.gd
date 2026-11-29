extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var world = load("res://scenes/World.tscn").instantiate()
	root.add_child(world)
	await process_frame
	if not is_instance_valid(world.editor_module):
		push_error("Enable development editor before screenshot")
		quit(1)
		return
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F1
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := "C:/Users/User/rpg-stage/meadow-editor.png"
	var error := image.save_png(path)
	print("SCREENSHOT ", path, " error=", error, " editing=", world.editing)
	quit(error)
