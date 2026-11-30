extends SceneTree

const PLAYER = preload("res://scenes/Player.tscn")
const MONSTER = preload("res://scenes/Monster.tscn")
const MONSTER_SCRIPT = preload("res://scripts/monster.gd")
var failures := 0
var hits := 0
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

func setup(direction: Vector2, color: int = 0) -> void:
	hits = 0
	arena = Node2D.new()
	root.add_child(arena)
	player = PLAYER.instantiate()
	player.position = direction * 90.0
	arena.add_child(player)
	player.hit_received.connect(func(): hits += 1)
	MONSTER_SCRIPT.next_color = color
	slime = MONSTER.instantiate()
	slime.radius = 400.0
	arena.add_child(slime)
	slime.rest = 0.0

func cleanup() -> void:
	arena.queue_free()
	await ticks(2)

func run() -> void:
	for frames in MONSTER_SCRIPT.COLORS:
		for facing in MONSTER_SCRIPT.FACINGS:
			var clip: String = "attack_" + facing
			check(frames.has_animation(clip), "attack exists " + clip)
			check(frames.get_frame_count(clip) == 6, "six attack poses " + clip)
			check(not frames.get_animation_loop(clip), "attack is one-shot " + clip)
			var duration := 0.0
			for i in 6:
				duration += frames.get_frame_duration(clip, i) / frames.get_animation_speed(clip)
			check(is_equal_approx(duration, 0.8), "attack timing " + clip)

	for i in 8:
		var direction := Vector2.from_angle(i * PI / 4.0)
		setup(direction, i)
		await ticks(8)
		check(slime.attacking and slime.sprite.frame < 2, "anticipation before lunge " + str(i))
		check(slime.position.length() < 0.01 and hits == 0, "anticipation stays grounded, no early hit " + str(i))
		await ticks(26)
		check(hits == 1, "lunge connects once " + str(i))
		check(not player.receive_hit(-direction), "invulnerability prevents stacked hits " + str(i))
		check(player.invulnerability_remaining > 0.0, "hit feedback active " + str(i))
		await ticks(30)
		check(hits == 1 and not slime.attacking, "one hit and clean recovery " + str(i))
		check(slime.attack_cooldown > 0.0, "cooldown after recovery " + str(i))
		check((player.position - direction * 90.0).dot(direction) > 15.0, "player knocked away " + str(i))
		check(slime.position.distance_to(slime.home) <= slime.radius, "lunge stays in patrol area " + str(i))
		await cleanup()

	# The target can step aside during the windup; the lunge must not home in.
	setup(Vector2.RIGHT)
	await ticks(8)
	Input.action_press("move_down")
	await ticks(18)
	check(slime.attack_direction.is_equal_approx(Vector2.RIGHT) and slime.facing == "e", "attack heading remains locked")
	await ticks(38)
	Input.action_release("move_down")
	check(hits == 0 and not slime.attacking, "sidestep makes attack miss and recover")
	await cleanup()

	# A solid wall blocks the swept lunge and protects the player behind it.
	setup(Vector2.RIGHT)
	var wall := StaticBody2D.new()
	wall.position = Vector2(45, 0)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(8, 160)
	shape.shape = rect
	wall.add_child(shape)
	arena.add_child(wall)
	await ticks(64)
	check(hits == 0 and slime.position.x < 26.0, "wall blocks lunge and hit")
	check(not slime.attacking, "blocked attack recovers")
	await cleanup()

	# Entering the editor during anticipation cancels any pending hit.
	setup(Vector2.RIGHT)
	await ticks(8)
	slime.frozen = true
	player.controls_enabled = false
	await ticks(60)
	check(hits == 0 and not slime.attacking and slime.position.length() < 0.01, "editor cancels attack without delayed hit")
	check(not player.receive_hit(Vector2.RIGHT), "editor disables player hit reaction")
	slime.frozen = false
	player.controls_enabled = true
	await ticks(20)
	check(not slime.attacking and hits == 0, "unfreezing respects cooldown")
	await cleanup()

	# Do not chase a target outside the authored patrol disc.
	setup(Vector2.RIGHT)
	slime.radius = 50.0
	await ticks(64)
	check(not slime.attacking and hits == 0, "target outside patrol area is ignored")
	await cleanup()

	print("VERIFY_SLIME_ATTACK colors=8 facings=8 hit/miss/wall/cooldown/editor/bounds failures=%d" % failures)
	quit(0 if failures == 0 else 1)
