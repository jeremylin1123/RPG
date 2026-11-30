extends SceneTree

const MAP = preload("res://scripts/map_data.gd")
var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var result := MAP.read("res://data/maps/meadow.json")
	check(result.has("data"), "sample map loads")
	if not result.has("data"):
		quit(1)
		return
	var data: Dictionary = result.data
	for pair in [["move_up", KEY_W, KEY_UP], ["move_down", KEY_S, KEY_DOWN], ["move_left", KEY_A, KEY_LEFT], ["move_right", KEY_D, KEY_RIGHT], ["toggle_editor", KEY_F1, KEY_F1]]:
		var codes := []
		for event in InputMap.action_get_events(pair[0]):
			codes.append(event.physical_keycode)
		check(pair[1] in codes and pair[2] in codes, "input binding " + pair[0])
	var decoded := MAP.decode(MAP.serialize(data))
	check(decoded.has("data"), "serialized JSON parses")
	check(MAP.serialize(decoded.get("data", {})) == MAP.serialize(data), "all fields round trip")
	# Backward compatibility: legacy v1 map without decals, cliffs, or ground.tiles
	var legacy := '{"version":1,"ground":{"width":15,"height":9,"tileSize":128,"defaultTile":0},"playerSpawn":{"x":720,"y":570},"props":[{"id":"p0","type":"tree","x":256,"y":300}],"spawners":[],"collisions":[]}'
	check(MAP.decode(legacy).has("data"), "legacy map backward compatible")
	check(MAP.decode('{"ground":true}').has("error"), "malformed map rejected")
	var invalid := data.duplicate(true)
	invalid.spawners[0].maxCount = -1
	check(not MAP.validate(invalid).is_empty(), "invalid spawner rejected")

	var world = load("res://scenes/World.tscn").instantiate()
	root.add_child(world)
	await physics_frame
	check(world.ground.get_used_cells().size() == int(data.ground.width * data.ground.height), "ground count")
	check(world.decals_layer.get_child_count() == data.get("decals", []).size(), "decal count")
	check(world.cliff_layer.get_used_cells().size() == data.get("cliffs", []).size(), "cliff count")
	check(world.shadows_layer.get_child_count() == data.props.size(), "separate non-Y-sorted prop shadow count")
	check(world.ground.z_index < world.decals_layer.z_index and world.decals_layer.z_index < world.cliff_layer.z_index and world.cliff_layer.z_index < world.shadows_layer.z_index and world.shadows_layer.z_index < world.entities.z_index, "layer z-order")
	check(world.get_node("Spawners").get_child_count() == data.spawners.size(), "spawner count")
	check(world.get_node("Collisions").get_child_count() == data.collisions.size(), "collision count")
	var monster_count := 0
	for s in data.spawners:
		monster_count += int(s.maxCount)
	check(world.entities.get_child_count() == data.props.size() + monster_count + 1, "entity count")
	var props := 0
	var monsters := 0
	var decorative_no_collision := 0
	for node in world.entities.get_children():
		if node is StaticBody2D:
			props += 1
			if node.collision_layer == 0 and node.get_node("CollisionShape2D").disabled:
				decorative_no_collision += 1
		elif node != world.player:
			monsters += 1
	check(props == data.props.size() and monsters == monster_count, "separate prop and monster counts")
	check(decorative_no_collision > 0, "decorative flowers/mushrooms have no collision")
	check(world.entities.y_sort_enabled, "shared Y sort")
	var traveler: AnimatedSprite2D = world.player.sprite
	for dir in world.player.FACINGS:
		for clip in [["idle", 8], ["walk", 8], ["attack", 6]]:
			var clip_name: String = clip[0] + "_" + dir
			check(traveler.sprite_frames.has_animation(clip_name) and traveler.sprite_frames.get_frame_count(clip_name) == clip[1], "traveler clip " + clip_name)
		check(not traveler.sprite_frames.get_animation_loop("attack_" + dir), "attack one-shot " + dir)

	var start: Vector2 = world.player.position
	Input.action_press("move_left")
	for i in 12:
		await physics_frame
	Input.action_release("move_left")
	check(world.player.position.x < start.x, "player movement")
	check(world.player.facing == "w" and traveler.animation == &"walk_w", "faces and walks west")
	check(world.player.scale.x == 1.0 and world.player.visuals.scale.x == 1.0, "eight drawn facings, no flip")
	for i in 20:
		await physics_frame
	check(world.player.velocity.length() < 0.1, "deceleration")
	check(traveler.animation == &"idle_w", "idle keeps last facing")
	for probe in [["move_right", "", "e"], ["move_right", "move_down", "se"], ["move_down", "", "s"], ["move_left", "move_down", "sw"], ["move_left", "move_up", "nw"], ["move_up", "", "n"], ["move_right", "move_up", "ne"]]:
		for action in [probe[0], probe[1]]:
			if action != "":
				Input.action_press(action)
		await physics_frame
		await physics_frame
		check(world.player.facing == probe[2], "facing " + probe[2])
		for action in [probe[0], probe[1]]:
			if action != "":
				Input.action_release(action)
	for i in 20:
		await physics_frame
	world.player.position = Vector2(580, 570)
	Input.action_press("move_down")
	for i in 30:
		await physics_frame
	Input.action_release("move_down")
	check(world.player.position.y < 607.0, "fence footprint blocks movement")
	for node in world.entities.get_children():
		if node.get_script() == load("res://scripts/monster.gd"):
			check(node.position.distance_to(node.home) <= node.radius + 0.1, "monster within patrol radius")
	var spawner = world.get_node("Spawners").get_child(0)
	spawner.monsters[0].defeat()
	await physics_frame
	await physics_frame
	check(spawner.monsters.size() == monster_count - 1, "defeat removes monster")
	spawner.remaining = 0.02
	for i in 6:
		await physics_frame
	check(spawner.monsters.size() == monster_count, "respawn after countdown")
	world.rebuild(data)
	await physics_frame
	check(world.get_node("Bounds").get_child_count() == 4, "rebuild does not duplicate boundaries")

	if is_instance_valid(world.editor_module):
		var editor = world.editor_module
		editor.toggle()
		check(world.editing, "F1 module opens")
		# Place and erase tree prop (tool 0)
		editor.tools.selected = 0
		editor.place_at(Vector2(800, 300))
		check(world.map_data.props.size() == data.props.size() + 1, "editor placement")
		editor.erase_at(Vector2(768, 256))
		check(world.map_data.props.size() == data.props.size(), "editor eraser")
		# Place and erase new decorative prop (flower, tool 7)
		editor.tools.selected = 7
		editor.place_at(Vector2(900, 400))
		check(world.map_data.props.size() == data.props.size() + 1, "editor new prop placement")
		editor.erase_at(Vector2(896, 384))
		check(world.map_data.props.size() == data.props.size(), "editor new prop eraser")
		# Place and erase dirt decal (tool 10: dirt_patch_small)
		var base_decals: int = data.get("decals", []).size()
		editor.tools.selected = 10
		editor.place_at(Vector2(1024, 384))
		check(world.map_data.decals.size() == base_decals + 1, "editor decal placement")
		editor.erase_at(Vector2(1024, 384))
		check(world.map_data.decals.size() == base_decals, "editor decal eraser")
		# Place and erase cliff tile (tool 14: cliff_mid) in an empty cell
		var base_cliffs: int = data.get("cliffs", []).size()
		editor.tools.selected = 14
		editor.place_at(Vector2(128 * 6 + 32, 32))
		check(world.map_data.cliffs.size() == base_cliffs + 1, "editor cliff placement")
		editor.erase_at(Vector2(128 * 6 + 32, 32))
		check(world.map_data.cliffs.size() == base_cliffs, "editor cliff eraser")

		editor.dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
		editor.file_selected("user://verification-map.json")
		check(MAP.read("user://verification-map.json").has("data"), "editor file export")
		editor.dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		editor.file_selected("user://verification-map.json")
		check(world.map_data.props.size() == data.props.size(), "editor file load")
		editor.toggle()
	else:
		check(not world.editor_allowed(), "editor gate closed")
	print("VERIFY props=%d decals=%d cliffs=%d spawners=%d monsters=%d collisions=%d round_trip=OK failures=%d" % [data.props.size(), data.get("decals", []).size(), data.get("cliffs", []).size(), data.spawners.size(), monster_count, data.collisions.size(), failures])
	world.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
