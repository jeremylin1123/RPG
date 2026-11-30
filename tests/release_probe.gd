extends SceneTree

# Copy this probe outside the repository, then run against the exported PCK.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var failures := 0
	for path in ["res://editor_tools/level_editor.gd", "res://editor_tools/level_editor.gdc", "res://editor_tools/overlay.gd", "res://editor_tools/overlay.gdc"]:
		if ResourceLoader.exists(path) or FileAccess.file_exists(path):
			push_error("Editor shipped: " + path)
			failures += 1
	var world = load("res://scenes/World.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var character_errors: PackedStringArray = load("res://scripts/character_version.gd").verify(world.player.sprite)
	for error in character_errors:
		push_error(error)
		failures += 1
	print("RELEASE_CHARACTER traveler_v2 verified=", character_errors.is_empty())
	if is_instance_valid(world.editor_module):
		failures += 1
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F1
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	if world.editing:
		failures += 1
	world.battle.pace = 0.01
	world.encounter_grace = 0.0
	var foe = world.get_node("Spawners").get_child(0).monsters[0]
	if not world.begin_encounter(foe):
		failures += 1
	for i in 600:
		if world.battle.phase == "command":
			break
		await process_frame
	if world.battle.phase != "command" or world.player.controls_enabled or not world.battle.hero_sprite.sprite_frames == world.player.sprite.sprite_frames:
		failures += 1
	else:
		world.battle.submit("flee")
	for i in 600:
		if world.battle.phase == "closed":
			break
		await process_frame
	if world.battle.phase != "closed" or world.battle_active or not world.player.controls_enabled:
		failures += 1
	print("RELEASE_TURN_BATTLE encounter/entry/retreat verified=", failures == 0)
	print("RELEASE editor_absent=", not is_instance_valid(world.editor_module), " editing=", world.editing, " failures=", failures)
	world.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
