extends SceneTree

var failures := 0
var world: Node2D
var battle: CanvasLayer

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, description: String) -> void:
	if not value:
		failures += 1
		push_error(description)

func until_phase(expected: Array) -> bool:
	for i in 1500:
		if battle.phase in expected:
			return true
		await process_frame
	check(false, "Battle timed out: " + battle.phase + " expected " + str(expected))
	return false

func encounter(count_: int = 1) -> Array[Node]:
	var sources: Array[Node] = []
	for i in count_:
		var monster = load("res://scenes/Monster.tscn").instantiate()
		monster.position = world.player.position + Vector2(45 + 3 * i, 0)
		monster.home = monster.position if count_ == 1 else world.player.position
		monster.rest = 999
		monster.turn_based = true
		world.entities.add_child(monster)
		sources.append(monster)
	world.encounter_grace = 0
	check(world.begin_encounter(sources[0]), "encounter starts")
	return sources

func run() -> void:
	world = load("res://scenes/World.tscn").instantiate()
	root.add_child(world)
	await process_frame
	# An empty map isolates combat from random patrols while exercising World wiring.
	world.rebuild(load("res://scripts/map_data.gd").blank(20, 14, 0))
	battle = world.battle
	battle.pace = 0.02
	var sources := encounter(3)
	check(battle.phase == "entering" and world.battle_active, "animated entry gates commands")
	check(not battle.submit("attack"), "cannot act during entrance")
	check(not world.begin_encounter(sources[1]), "no duplicate encounter")
	await until_phase(["command"])
	check(world.player.turn_based and world.player.max_health == 30, "World uses turn combat")
	check(battle.enemies.size() == 3, "nearby patrol members form the opposing party")
	var at: Vector2 = world.player.position
	var hp: int = battle.hp
	Input.action_press("move_left")
	Input.action_press("attack")
	for i in 20:
		await physics_frame
	Input.action_release("move_left")
	Input.action_release("attack")
	check(world.player.position == at and battle.hp == hp and battle.round_number == 1, "map freezes and command phase has no realtime damage")
	world.set_editing(true)
	check(not world.editing, "editor cannot interrupt battle")
	check(not battle.submit("heal") and battle.herbs == 2, "full-health healing is rejected without spending a turn")
	battle.buttons[0].grab_focus()
	var tab := InputEventKey.new()
	tab.physical_keycode = KEY_TAB
	tab.pressed = true
	Input.parse_input_event(tab)
	Input.flush_buffered_events()
	await process_frame
	await process_frame
	check(battle.selected == 1, "Tab changes target even when a command button has focus")
	check(battle.choose_target(2), "can target the back member")
	check(battle.submit("attack") and not battle.submit("attack"), "one command per turn")
	await until_phase(["command"])
	check(battle.enemies[2].hp == 6 and battle.enemies[0].hp == 12 and battle.hp == hp - 6, "selected enemy is hit once and all living enemies retaliate once")
	check(battle.submit("guard"), "guard accepted")
	await until_phase(["command"])
	check(battle.hp == hp - 9, "guard halves damage for the whole enemy turn")
	check(battle.submit("heal"), "healing accepted")
	await until_phase(["command"])
	check(battle.herbs == 1 and battle.hp == hp - 6, "healing restores HP, consumes one herb and one turn")
	battle.submit("attack")
	await until_phase(["command"])
	check(battle.enemies[2].hp == 0 and not battle.choose_target(2), "dead targets cannot be selected")
	check(battle.hp == hp - 10, "defeated enemy does not retaliate")
	# Finish the remaining pair without dying; verify no double settlement.
	for i in 4:
		battle.submit("attack")
		await until_phase(["command", "victory"])
	check(battle.phase == "victory" and world.battle_active, "victory waits for confirmation")
	var remaining: int = battle.hp
	battle.close()
	battle.close()
	await until_phase(["closed"])
	await process_frame
	check(not world.battle_active and world.player.health == remaining and world.player.controls_enabled, "victory preserves HP and restores world control")
	check(not is_instance_valid(sources[0]) and not is_instance_valid(sources[1]), "victory removes encountered patrol members")
	check(world.encounter_grace > 0, "return grants encounter grace")
	check(world.entities.process_mode == Node.PROCESS_MODE_INHERIT and world.get_node("Spawners").process_mode == Node.PROCESS_MODE_INHERIT, "world physics and spawning resume")
	# Retreat preserves opponents and HP, with no damage after leaving.
	world.player.health = 14
	sources = encounter()
	await until_phase(["command"])
	check(battle.herbs == 2, "per-encounter herb budget resets")
	battle.submit("flee")
	await until_phase(["closed"])
	check(is_instance_valid(sources[0]) and not sources[0].dead and world.player.health == 14, "retreat retains monsters and remaining HP")
	sources[0].free()
	# Defeat has a real death animation and a controlled retry, not a stuck modal.
	world.player.health = 1
	encounter()
	await until_phase(["command"])
	battle.submit("attack")
	await until_phase(["defeat"])
	check(battle.hp == 0 and battle.hero_sprite.animation == &"death_sw", "lethal enemy action plays v2 death")
	battle.close()
	await until_phase(["closed"])
	check(not world.battle_active and world.player.health == 30 and world.player.controls_enabled, "defeat restarts exploration")
	# Exercise the actual proximity signal instead of directly beginning a battle.
	var monster = load("res://scenes/Monster.tscn").instantiate()
	monster.turn_based = true
	monster.encounter_requested.connect(world.begin_encounter)
	monster.position = world.player.position + Vector2(45, 0)
	monster.home = monster.position
	monster.radius = 300
	world.entities.add_child(monster)
	monster.rest = 0
	world.encounter_grace = 0
	await until_phase(["entering", "command"])
	await until_phase(["command"])
	check(world.battle_active and world.player.health == 30, "proximity enters battle without realtime damage")
	battle.submit("flee")
	await until_phase(["closed"])
	for error in load("res://scripts/character_version.gd").verify(world.player.sprite, true):
		check(false, error)
	world.queue_free()
	await process_frame
	print("VERIFY_TURN_BATTLE entry commands targeting guard heal victory flee defeat proximity baseline failures=%d" % failures)
	quit(0 if failures == 0 else 1)
