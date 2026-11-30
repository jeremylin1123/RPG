extends SceneTree

# Real gameplay/physics, fixed 60 fps. The sword showcase uses a passive target.
const MONSTER = preload("res://scenes/Monster.tscn")
const OUTPUT := "C:/Users/User/rpg-stage/slime-combat-v2"

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var world = load("res://scenes/World.tscn").instantiate()
	root.add_child(world)
	world.get_node("Spawners").process_mode = Node.PROCESS_MODE_DISABLED
	for node in world.entities.get_children():
		if node.get_script() == load("res://scripts/monster.gd"):
			node.queue_free()
	await process_frame
	await process_frame
	for scenario in ["slime", "player"]:
		world.player.reset_combat()
		world.player.position = Vector2(960, 620)
		world.player.facing = "e" if scenario == "slime" else "se"
		var slime = MONSTER.instantiate()
		slime.position = Vector2(1030, 600) if scenario == "slime" else Vector2(1040, 575)
		slime.home = slime.position
		slime.radius = 300.0
		world.entities.add_child(slime)
		slime.sprite.sprite_frames = slime.COLORS[0]
		slime.rest = 999.0 if scenario == "slime" else 0.35
		slime.facing = "sw"
		slime.play("idle")
		if scenario == "player":
			world.player.health = 1
		world.get_node("HUD").hide()
		var count_ := 240 if scenario == "slime" else 180
		for i in count_:
			if scenario == "slime":
				if is_instance_valid(slime) and not slime.dead and not slime.hurt:
					slime.rest = 999.0
				if i in [18, 62, 106]:
					Input.action_press("attack")
				if i in [19, 63, 107]:
					Input.action_release("attack")
			await process_frame
			await RenderingServer.frame_post_draw
			if i % 3 == 0:
				var screenshot := root.get_texture().get_image().get_region(Rect2i(760, 390, 600, 360))
				if screenshot.save_png(OUTPUT.path_join("%s-%03d.png" % [scenario, i / 3])) != OK:
					push_error("Cannot write combat capture")
					quit(1)
					return
		if scenario == "slime":
			if is_instance_valid(slime) or world.player.health != 5:
				push_error("Sword showcase did not kill the target")
				quit(1)
				return
		else:
			if not world.player.dead or not world.player.death_finished:
				push_error("Player showcase did not finish the prone animation")
				quit(1)
				return
			world.get_node("HUD").show()
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OUTPUT.path_join("death-screen.png"))
			if is_instance_valid(slime):
				slime.queue_free()
		await process_frame
	# A living-game shot includes the live stun slider and controls.
	world.player.reset_combat()
	world.get_node("HUD").show()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUTPUT.path_join("playtest.png"))
	print("CAPTURE_COMBAT slime=80 player=60 frames, 20fps, 600x360")
	quit()
