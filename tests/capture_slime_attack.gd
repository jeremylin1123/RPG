extends SceneTree

# Actual gameplay recording; run with --fixed-fps 60 in graphical mode.
const MONSTER = preload("res://scenes/Monster.tscn")
var output := "C:/Users/User/rpg-stage/slime-attack-v1"

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	if not OS.get_environment("SLIME_CAPTURE_DIR").is_empty():
		output = OS.get_environment("SLIME_CAPTURE_DIR")
	DirAccess.make_dir_recursive_absolute(output)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var world = load("res://scenes/World.tscn").instantiate()
	root.add_child(world)
	world.get_node("HUD").hide()
	world.get_node("Spawners").process_mode = Node.PROCESS_MODE_DISABLED
	for node in world.entities.get_children():
		if node.get_script() == load("res://scripts/monster.gd"):
			node.queue_free()
	await process_frame
	await process_frame

	for scenario in ["hit", "dodge"]:
		var hit_count := [0]
		var on_hit := func(): hit_count[0] += 1
		world.player.hit_received.connect(on_hit)
		world.player.position = Vector2(960, 620)
		world.player.velocity = Vector2.ZERO
		world.player.hit_stun = 0.0
		world.player.invulnerability_remaining = 0.0
		world.player.facing = "ne"
		var slime = MONSTER.instantiate()
		slime.position = Vector2(1040, 575)
		slime.home = slime.position
		slime.radius = 300.0
		world.entities.add_child(slime)
		slime.sprite.sprite_frames = slime.COLORS[0]
		slime.rest = 0.35
		slime.facing = "sw"
		slime.play("idle")
		for i in 120:
			if scenario == "dodge":
				if i == 24:
					Input.action_press("move_down")
					Input.action_press("move_right")
				if i == 49:
					Input.action_release("move_down")
					Input.action_release("move_right")
			await process_frame
			await RenderingServer.frame_post_draw
			if i % 3 == 0:
				var image := root.get_texture().get_image().get_region(Rect2i(800, 350, 480, 300))
				var error := image.save_png(output.path_join("%s-%03d.png" % [scenario, i / 3]))
				if error != OK:
					push_error("Could not save capture")
					quit(1)
					return
		world.player.hit_received.disconnect(on_hit)
		print("CAPTURE ", scenario, " hits=", hit_count[0])
		if hit_count[0] != (1 if scenario == "hit" else 0):
			push_error("Capture did not reproduce the intended hit/miss")
			quit(1)
			return
		slime.queue_free()
		await process_frame
	print("SLIME_CAPTURE ", output, " hit=40 frames dodge=40 frames at 20fps size=480x300")
	quit()
