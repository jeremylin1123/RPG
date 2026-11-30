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
	var upgraded := MAP.decode(legacy)
	check(upgraded.has("data"), "legacy map backward compatible")
	check(upgraded.get("data", {}).get("version") == 2 and upgraded.data.has("terrain"), "legacy map upgraded")
	var old_map := MAP.read("res://data/maps/meadow_classic.json")
	check(old_map.has("data") and old_map.data.collisions.is_empty(), "legacy collisions move to painted blocks")
	check(MAP.decode_grid(old_map.data.blocks, old_map.data.ground, 3).count(MAP.Block.ALL) > 128, "legacy collision cells kept")
	var broken := data.duplicate(true)
	broken.terrain.data = "AAAA"
	check(not MAP.validate(broken).is_empty(), "damaged terrain rejected")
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
	check(world.terrain.size() == MAP.grid_size(data.ground).x * MAP.grid_size(data.ground).y, "terrain grid size")
	check(world.get_node("Collisions/FenceBody").get_child_count() == data.fences.size(), "fence collision count")
	var monster_count := 0
	for s in data.spawners:
		monster_count += int(s.maxCount)
	check(world.entities.get_child_count() == data.props.size() + monster_count + 2, "entity count")
	var props := 0
	var monsters := 0
	var decorative_no_collision := 0
	for node in world.entities.get_children():
		if node is StaticBody2D:
			props += 1
			if node.collision_layer == 0 and node.get_node("CollisionShape2D").disabled:
				decorative_no_collision += 1
		elif node != world.player and node != world.fences:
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
	# An empty arena isolates blocking from the objects on the random map.
	world.rebuild(MAP.blank(16, 12, MAP.Terrain.GRASS))
	world.map_data.fences = [{"x": 6, "y": 8, "dir": "h"}, {"x": 7, "y": 8, "dir": "h"}]
	world.build_fences()
	check(await walked(world, Vector2(448, 440), "move_down") < 495.0, "fence blocks movement")
	var row: int = MAP.grid_size(world.map_data.ground).x
	for kind in [MAP.Block.ALL, MAP.Block.PLAYER, MAP.Block.MONSTER]:
		for y in range(60, 64):
			for x in range(40, 100):
				world.blocks[y * row + x] = kind
		world.build_blocks()
		check(world.block_rects(kind).size() == 1, "painted cells merge")
		var y_end: float = await walked(world, Vector2(1000, 920), "move_down")
		check((y_end < 955.0) == (kind != MAP.Block.MONSTER), "player against block kind %d" % kind)
		var slime = load("res://scenes/Monster.tscn").instantiate()
		slime.frozen = true
		slime.position = Vector2(1200, 920)
		world.entities.add_child(slime)
		await physics_frame
		slime.move_and_collide(Vector2(0, 120))
		check((slime.position.y < 955.0) == (kind != MAP.Block.PLAYER), "monster against block kind %d" % kind)
		slime.free()
	world.rebuild(data)
	await physics_frame
	for node in world.entities.get_children():
		if node.get_script() == load("res://scripts/monster.gd"):
			check(node.position.distance_to(node.home) <= node.radius + 0.1, "monster within patrol radius")
	var spawner = world.get_node("Spawners").get_child(0)
	spawner.monsters[0].defeat()
	await physics_frame
	await physics_frame
	var wanted := int(data.spawners[0].maxCount)
	check(spawner.monsters.size() == wanted - 1, "defeat removes monster")
	spawner.remaining = 0.02
	for i in 6:
		await physics_frame
	check(spawner.monsters.size() == wanted, "respawn after countdown")
	world.rebuild(data)
	await physics_frame
	check(world.get_node("Bounds").get_child_count() == 4, "rebuild does not duplicate boundaries")

	if is_instance_valid(world.editor_module):
		var editor = world.editor_module
		editor.toggle()
		check(world.editing, "F1 module opens")
		await check_editor(world, editor)
		editor.toggle()
	else:
		check(not world.editor_allowed(), "editor gate closed")
	print("VERIFY props=%d fences=%d cliffs=%d spawners=%d monsters=%d failures=%d" % [data.props.size(), data.fences.size(), data.cliffs.size(), data.spawners.size(), monster_count, failures])
	world.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)

## Walks the player for a while and returns where it ended on the Y axis.
func walked(world: Node2D, from: Vector2, action: String) -> float:
	world.player.position = from
	Input.action_press(action)
	for i in 60:
		await physics_frame
	Input.action_release(action)
	for i in 12:
		await physics_frame
	return world.player.position.y

func drag(editor: CanvasLayer, points: Array, erase := false) -> void:
	editor.begin_stroke(points[0], erase)
	for i in range(1, points.size()):
		editor.move_stroke(points[i])
	editor.end_stroke()

func check_editor(world: Node2D, editor: CanvasLayer) -> void:
	editor.new_map("verify_tmp", 20, 14, 0, 0)
	check(world.terrain.count(MAP.Terrain.EMPTY) == world.terrain.size(), "blank map starts empty")
	check(editor.dirty, "new map is unsaved")
	check(editor.uses_rect(), "blank map starts in area fill")
	drag(editor, [Vector2(0, 0), Vector2(1600, 1280)])
	var grass: int = world.terrain.count(MAP.Terrain.GRASS)
	check(grass == 100 * 80, "area fill paints grass")
	editor.rect_mode.button_pressed = false

	editor.choose("road")
	drag(editor, [Vector2(200, 300), Vector2(600, 340), Vector2(1000, 600)])
	var dirt: int = world.terrain.count(MAP.Terrain.DIRT)
	check(dirt > 300, "dragging draws a road")
	var blocked: int = world.blocks.size() - world.blocks.count(MAP.Block.NONE)
	check(blocked == 0, "roads never block")
	editor.undo()
	check(world.terrain.count(MAP.Terrain.DIRT) == 0, "undo road")
	editor.redo()
	check(world.terrain.count(MAP.Terrain.DIRT) == dirt, "redo road")
	drag(editor, [Vector2(200, 300), Vector2(600, 340), Vector2(1000, 600)], true)
	check(world.terrain.count(MAP.Terrain.DIRT) == 0 and world.terrain.count(MAP.Terrain.GRASS) == grass, "right drag restores surrounding grass")

	editor.choose("tree")
	editor.begin_stroke(Vector2(1530, 640), false)
	editor.end_stroke()
	check(world.map_data.props.size() == 1 and world.prop_nodes.size() == 1, "place tree")
	editor.choose("void")
	editor.begin_stroke(Vector2(1530, 640), false)
	editor.end_stroke()
	editor.choose("erase")
	editor.begin_stroke(Vector2(1530, 630), false)
	editor.end_stroke()
	check(world.map_data.props.is_empty() and world.prop_nodes.is_empty(), "erase tree")
	var size := MAP.grid_size(world.map_data.ground)
	check(world.terrain[40 * size.x + 95] == MAP.Terrain.GRASS, "ground under a removed tree follows its surroundings")

	editor.choose("fence")
	drag(editor, [Vector2(128, 128), Vector2(256, 128), Vector2(384, 128), Vector2(384, 256), Vector2(384, 320)])
	check(world.map_data.fences.size() == 7, "fence follows the drag around a corner")
	var sprites: int = world.fences.get_child_count()
	check(sprites == 4 * 2 + 3 * 3 + 8, "one post per joint")
	drag(editor, [Vector2(224, 60), Vector2(224, 200)], true)
	check(world.map_data.fences.size() == 6, "right drag cuts one piece")
	check(world.fences.get_child_count() == 3 * 2 + 3 * 3 + 8, "cut leaves posts at both new ends")

	editor.choose("cliff")
	drag(editor, [Vector2(700, 200), Vector2(1080, 200)])
	var kinds: Array = world.map_data.cliffs.map(func(c): return c.type)
	check(kinds == ["cliff_left", "cliff_mid", "cliff_mid", "cliff_right"], "cliff ends chosen automatically")

	editor.choose("block_all")
	drag(editor, [Vector2(300, 800), Vector2(900, 800)])
	check(world.blocks.count(MAP.Block.ALL) > 200 and world.get_node("Collisions/Block1").get_child_count() > 0, "block brush builds collision")
	editor.choose("block_none")
	drag(editor, [Vector2(300, 800), Vector2(900, 800)])
	check(world.get_node("Collisions/Block1").get_child_count() == 0, "erasing blocks clears collision")
	var shown: bool = editor.view_blocks.button_pressed
	editor.view_blocks.button_pressed = not shown
	check(editor.overlay.block_sprite.visible == not shown, "block display toggles")

	editor.choose("rock")
	editor.with_block.button_pressed = false
	editor.begin_stroke(Vector2(900, 900), false)
	editor.end_stroke()
	check(not world.map_data.props[0].block and world.prop_nodes[world.map_data.props[0].id][0].collision_layer == 0, "object placed without blocking")
	editor.with_block.button_pressed = true
	editor.choose("select")
	drag(editor, [Vector2(900, 880), Vector2(960, 880), Vector2(1000, 880)])
	check(is_equal_approx(world.map_data.props[0].x, 1000.0), "select and drag moves an object")
	editor.edit_selected("block", true)
	check(world.prop_nodes[world.map_data.props[0].id][0].collision_layer == 1, "inspector turns blocking on")

	var fences: int = world.map_data.fences.size()
	editor.resize_map(26, 18, true, MAP.Terrain.GRASS)
	check(world.map_data.ground.width == 26 and is_equal_approx(world.map_data.props[0].x, 1000.0 + 3 * 128), "centred resize shifts contents")
	check(world.map_data.fences.size() == fences and world.map_data.fences[0].x == 2 + 6, "resize keeps fences")
	editor.undo()
	check(world.map_data.ground.width == 20, "undo resize")

	editor.write_map("user://verify_tmp.json")
	check(not editor.dirty, "saving clears the unsaved mark")
	var saved := MAP.read("user://verify_tmp.json")
	check(saved.has("data") and MAP.decode_grid(saved.data.terrain, saved.data.ground, 2) == world.terrain, "saved terrain matches")
	check(world.load_map("user://verify_tmp.json") == "" and world.map_data.fences.size() == fences, "saved map loads")
	var random: Dictionary = load("res://editor_tools/map_generator.gd").meadow(30, 20, 5)
	check(MAP.validate(random).is_empty() and random.props.size() > 20, "random map is valid")
	check(MAP.serialize(random) == MAP.serialize(load("res://editor_tools/map_generator.gd").meadow(30, 20, 5)), "same seed, same map")
	await process_frame
