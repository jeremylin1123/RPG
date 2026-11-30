extends SceneTree

const PLAYER = preload("res://scenes/Player.tscn")
const MONSTER = preload("res://scenes/Monster.tscn")
var failures := 0
var arena: Node2D
var player: CharacterBody2D
var slime: CharacterBody2D

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func ticks(count_: int) -> void:
	for i in count_:
		await physics_frame

func setup(direction: Vector2 = Vector2.RIGHT, distance_: float = 70.0) -> void:
	arena = Node2D.new()
	root.add_child(arena)
	player = PLAYER.instantiate()
	arena.add_child(player)
	player.facing = player.FACINGS[posmod(roundi(direction.angle() / (PI / 4.0)), 8)]
	slime = MONSTER.instantiate()
	slime.position = direction * distance_
	slime.home = slime.position
	slime.radius = 400
	arena.add_child(slime)
	slime.rest = 999

func cleanup() -> void:
	arena.queue_free()
	await ticks(2)

func run() -> void:
	for frames in load("res://scripts/monster.gd").COLORS:
		for facing in player_facings():
			for pair in [["hit", 3], ["death", 8]]:
				var clip: String = pair[0] + "_" + facing
				check(frames.get_frame_count(clip) == pair[1] and not frames.get_animation_loop(clip), "one-shot slime resource " + clip)
	for i in 8:
		setup(Vector2.from_angle(i * PI / 4.0))
		check(player.start_attack(), "player can swing " + str(i))
		await ticks(7)
		check(slime.health == 3, "windup does not damage " + str(i))
		await ticks(9)
		check(slime.health == 2 and slime.hurt and not slime.attacking, "swing starts hit reaction once " + str(i))
		await ticks(22)
		check(slime.health == 2 and not slime.hurt and not player.attacking, "hit recovery and no duplicate damage " + str(i))
		await cleanup()

	# Neither a wall nor targets outside the forward range/arc can be hit.
	for scenario in ["wall", "behind", "far"]:
		setup(Vector2.RIGHT, 140.0 if scenario == "far" else 80.0)
		if scenario == "behind":
			player.facing = "w"
		if scenario == "wall":
			var wall := StaticBody2D.new()
			wall.position = Vector2(40, 0)
			var shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2(8, 160)
			shape.shape = rect
			wall.add_child(shape)
			arena.add_child(wall)
		await ticks(2)
		player.start_attack()
		await ticks(35)
		check(slime.health == 3, "sword rejects " + scenario)
		await cleanup()

	setup()
	slime.rest = 0
	slime.start_attack()
	await ticks(7)
	player.start_attack()
	await ticks(12)
	check(slime.hurt and not slime.attacking, "hit interrupts lunge anticipation")
	await ticks(25)
	check(player.health == 5, "interrupted attack has no delayed damage")
	# Fatal damage must bypass the hit clip and permanently disable combat.
	slime.hit_protection = 0
	check(slime.receive_hit(Vector2.RIGHT, 10), "fatal hit accepted")
	check(slime.dead and not slime.attacking and str(slime.sprite.animation).begins_with("death_"), "fatal hit starts death immediately")
	check(not slime.receive_hit(Vector2.RIGHT) and not slime.is_in_group("monsters"), "corpse cannot be hit again")
	await ticks(3)
	check(slime.get_node("CollisionShape2D").disabled, "corpse no longer blocks movement")
	await ticks(52)
	check(is_instance_valid(slime) and slime.death_finished and slime.visuals.modulate.a < 1.0, "flat puddle fades after death clip")
	await ticks(40)
	check(not is_instance_valid(slime), "faded corpse is removed")
	await cleanup()

	setup()
	slime.rest = 999
	player.hit_stun_duration = 0.0
	check(player.receive_hit(Vector2.LEFT), "zero-stun hit accepted")
	check(player.hit_stun == 0 and player.invulnerability_remaining > 0 and player.feedback_remaining > 0, "zero stun keeps feedback and invulnerability")
	Input.action_press("move_right")
	await ticks(10)
	Input.action_release("move_right")
	check(player.position.x > 10, "zero stun permits immediate movement")
	check(not player.receive_hit(Vector2.LEFT), "zero stun still rejects stacked damage")
	await cleanup()

	setup()
	player.hit_stun_duration = 0.45
	player.receive_hit(Vector2.LEFT)
	Input.action_press("move_right")
	await ticks(20)
	check(player.hit_stun > 0 and player.position.x < 0, "longer configured stun blocks control")
	await ticks(12)
	check(player.hit_stun == 0 and player.velocity.x > 0, "configured stun expires and restores control")
	Input.action_release("move_right")
	await cleanup()

	for facing in player_facings():
		setup()
		player.facing = facing
		player.health = 1
		check(player.receive_hit(Vector2.LEFT), "lethal player damage " + facing)
		check(player.dead and player.sprite.animation == StringName("death_" + facing), "player death facing " + facing)
		check(not player.start_attack() and not player.receive_hit(Vector2.LEFT), "dead player rejects attack and damage " + facing)
		await ticks(12)
		player.controls_enabled = false
		await ticks(2)
		var frame_: int = player.sprite.frame
		await ticks(12)
		check(player.sprite.frame == frame_, "editor pauses death " + facing)
		player.controls_enabled = true
		Input.action_press("move_left")
		await ticks(60)
		Input.action_release("move_left")
		check(player.position == Vector2.ZERO and player.death_finished and player.sprite.frame == 7, "prone last frame persists " + facing)
		player.reset_combat()
		await ticks(2)
		check(not player.dead and player.health == player.max_health and not player.get_node("CollisionShape2D").disabled, "retry restores living state " + facing)
		await cleanup()
	var world = load("res://scenes/World.tscn").instantiate()
	root.add_child(world)
	await ticks(2)
	world.player.hit_stun_duration = 0.35
	world.player.receive_hit(Vector2.RIGHT, 10)
	await ticks(60)
	check(world.player.dead and world.player.death_finished, "world reaches retry prompt")
	Input.action_press("retry")
	await ticks(4)
	Input.action_release("retry")
	check(not world.player.dead and world.player.health == 5, "R rebuilds living world")
	check(is_equal_approx(world.player.hit_stun_duration, 0.35), "retry preserves trial stun setting")
	check(world.get_tree().get_nodes_in_group("monsters").size() == world.map_data.spawners.reduce(func(sum, item): return sum + int(item.maxCount), 0), "retry restores monster population")
	world.queue_free()
	await ticks(2)
	print("VERIFY_COMBAT eight-way sword/hit/death wall interrupt zero/long-stun corpse fade retry failures=%d" % failures)
	quit(0 if failures == 0 else 1)

func player_facings() -> Array:
	return load("res://scripts/player.gd").FACINGS
