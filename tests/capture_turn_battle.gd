extends SceneTree

const OUTPUT := "C:/Users/User/rpg-stage/map-editor/turn-based-v1"

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var world = load("res://scenes/World.tscn").instantiate()
	root.add_child(world)
	await process_frame
	await process_frame
	var spawner = world.get_node("Spawners").get_child(0)
	var source = spawner.monsters[0]
	world.player.position = source.position + Vector2(155, 25)
	world.player.facing = "w"
	world.encounter_grace = 4.0
	for i in 630:
		if i == 18:
			Input.action_press("move_left")
		if i == 30:
			Input.action_release("move_left")
			world.encounter_grace = 0
			world.begin_encounter(source)
		if world.battle.phase == "command":
			if i > 555:
				world.battle.submit("flee")
			elif i > 460:
				world.battle.submit("attack")
			elif i > 355 and world.battle.round_number == 3:
				world.battle.submit("heal")
			elif i > 250 and world.battle.round_number == 2:
				world.battle.submit("guard")
			elif i > 140 and world.battle.round_number == 1:
				world.battle.choose_target(0)
				world.battle.submit("attack")
		if world.battle.phase == "victory" and i > 570:
			world.battle.close()
		await process_frame
		await RenderingServer.frame_post_draw
		if i in [0, 48, 120, 180, 300, 390, 480, 620]:
			root.get_texture().get_image().save_png(OUTPUT.path_join("frame-%03d.png" % i))
		if i == 120:
			root.get_texture().get_image().save_png(OUTPUT.path_join("battle.png"))
	print("CAPTURE_TURN_BATTLE 630 frames actual World/player=traveler_v2")
	quit()
