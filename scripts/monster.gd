extends CharacterBody2D

signal encounter_requested(monster: CharacterBody2D)

# Order matches Vector2.angle() in 45-degree steps (y points down).
const FACINGS: Array[String] = ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
const COLORS: Array[SpriteFrames] = [
	preload("res://assets/slime/slime_moss.tres"),
	preload("res://assets/slime/slime_dew.tres"),
	preload("res://assets/slime/slime_honey.tres"),
	preload("res://assets/slime/slime_berry.tres"),
	preload("res://assets/slime/slime_lavender.tres"),
	preload("res://assets/slime/slime_mint.tres"),
	preload("res://assets/slime/slime_ember.tres"),
	preload("res://assets/slime/slime_night.tres"),
]
# Frames of the move clip where the body is off the ground.
const AIR_FRAMES: Array[int] = [2, 3, 4]
const HOP_SPEED := 150.0
const NOTICE_RANGE := 230.0
const ATTACK_RANGE := 108.0
const LUNGE_SPEED := 470.0
const ATTACK_COOLDOWN := 1.3

@export var max_health := 3
@export var hit_stun_duration := 0.25
@export var death_fade_duration := 0.55
var health := 3
var hurt := false
var hurt_remaining := 0.0
var hit_protection := 0.0
var dead := false
var death_finished := false
var fade_elapsed := 0.0

static var next_color := 0

var home := Vector2.ZERO
var radius: float = 200.0
var target := Vector2.ZERO
var rethink: float = 0.0
var rest: float = 0.0
var facing: String = "s"
var frozen := false
var turn_based := false
var attacking := false
var attack_direction := Vector2.ZERO
var attack_blocked := false
var attack_cooldown := 0.0
@onready var sprite: AnimatedSprite2D = $Visuals/AnimatedSprite2D
@onready var player: CharacterBody2D = get_tree().get_first_node_in_group("player")
@onready var visuals: Node2D = $Visuals

func _ready() -> void:
	health = max_health
	sprite.sprite_frames = COLORS[next_color]
	next_color = (next_color + 1) % COLORS.size()
	rest = randf() * 1.2
	sprite.animation_finished.connect(animation_finished)
	play("idle")
	sprite.frame = randi() % 8

func _physics_process(delta: float) -> void:
	if frozen:
		if attacking:
			finish_attack()
		velocity = Vector2.ZERO
		if dead or hurt:
			sprite.pause()
		else:
			play("idle")
		return
	if dead:
		if death_finished:
			fade_elapsed += delta
			visuals.modulate.a = maxf(0.0, 1.0 - fade_elapsed / death_fade_duration)
			if fade_elapsed >= death_fade_duration:
				queue_free()
		else:
			play("death")
		return
	hit_protection = maxf(0.0, hit_protection - delta)
	sprite.material.set_shader_parameter("flash", maxf(0.0, hit_protection / 0.16))
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	if hurt:
		hurt_remaining = maxf(0.0, hurt_remaining - delta)
		velocity = velocity.move_toward(Vector2.ZERO, 1000.0 * delta)
		var motion := velocity * delta
		if (position + motion).distance_to(home) <= radius:
			move_and_collide(motion)
		play("hit")
		if hurt_remaining <= 0.0:
			hurt = false
			velocity = Vector2.ZERO
			rest = 0.2
			play("idle")
		return
	if attacking:
		update_attack(delta)
		return
	rest -= delta
	rethink -= delta
	if rest > 0.0:
		velocity = Vector2.ZERO
		return
	var moving := str(sprite.animation).begins_with("move_")
	var airborne := moving and sprite.frame in AIR_FRAMES
	if not airborne:
		velocity = Vector2.ZERO
		# Only choose a heading on the ground; a hop keeps its direction.
		if not moving or sprite.frame < AIR_FRAMES[0]:
			if can_notice_player():
				target = player.position
				if position.distance_to(target) <= (58.0 if turn_based else ATTACK_RANGE) and attack_cooldown <= 0.0:
					if turn_based:
						var ray := PhysicsRayQueryParameters2D.create(global_position, player.global_position, 1)
						if get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
							encounter_requested.emit(self)
					else:
						start_attack()
					return
			elif rethink <= 0.0 or position.distance_to(target) < 20.0:
				if moving and sprite.frame == 0 and randf() < 0.6:
					rest = randf_range(0.8, 2.2)
					rethink = 0.0
					play("idle")
					return
				target = home + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * radius
				rethink = randf_range(2.5, 5.0)
			facing = FACINGS[posmod(roundi(position.direction_to(target).angle() / (PI / 4.0)), 8)]
			play("move")
		return
	if velocity == Vector2.ZERO:
		velocity = position.direction_to(target) * HOP_SPEED
	# Never take a step outside the patrol disc, even after sliding.
	move_and_slide()
	if position.distance_to(home) > radius:
		position = home + (position - home).limit_length(radius)

func can_notice_player() -> bool:
	return is_instance_valid(player) and player.controls_enabled and not player.dead and position.distance_to(player.position) <= NOTICE_RANGE and player.position.distance_to(home) <= radius

func start_attack() -> void:
	if turn_based or dead or hurt or frozen or not can_notice_player():
		return
	# Commit to this direction during anticipation, so stepping aside works.
	attack_direction = position.direction_to(player.position)
	if attack_direction == Vector2.ZERO:
		attack_direction = Vector2.DOWN
	facing = FACINGS[posmod(roundi(attack_direction.angle() / (PI / 4.0)), 8)]
	attacking = true
	attack_blocked = false
	velocity = Vector2.ZERO
	play("attack")

func update_attack(delta: float) -> void:
	velocity = Vector2.ZERO
	if sprite.frame in [2, 3] and not attack_blocked:
		velocity = attack_direction * LUNGE_SPEED
	elif sprite.frame == 4:
		velocity = -attack_direction * 70.0
	if velocity == Vector2.ZERO:
		return
	var motion := velocity * delta
	# Stop the attack at the patrol edge without teleporting through colliders.
	if (position + motion).distance_to(home) > radius:
		attack_blocked = true
		velocity = Vector2.ZERO
		return
	var collision := move_and_collide(motion)
	if collision and sprite.frame in [2, 3]:
		attack_blocked = true
		if collision.get_collider() == player:
			player.receive_hit(attack_direction)

func finish_attack() -> void:
	if not attacking:
		return
	attacking = false
	velocity = Vector2.ZERO
	attack_cooldown = ATTACK_COOLDOWN
	rest = 0.35
	rethink = 0.0
	play("idle")

func animation_finished() -> void:
	if dead:
		death_finished = true
	elif attacking:
		finish_attack()

func receive_hit(direction: Vector2, damage: int = 1) -> bool:
	if dead or frozen or hit_protection > 0.0 or damage <= 0:
		return false
	health = maxi(0, health - damage)
	attacking = false
	attack_blocked = true
	attack_cooldown = ATTACK_COOLDOWN
	if health == 0:
		defeat()
		return true
	hurt = true
	hurt_remaining = hit_stun_duration
	hit_protection = 0.16
	velocity = direction.normalized() * 160.0
	play("hit")
	sprite.speed_scale = 0.25 / maxf(hit_stun_duration, 0.01)
	return true

func play(clip: String) -> void:
	var name_ := clip + "_" + facing
	if sprite.animation == name_ and sprite.is_playing():
		return
	sprite.speed_scale = 1.0 if clip != "hit" else 0.25 / maxf(hit_stun_duration, 0.01)
	if sprite.animation == name_:
		# Resume a paused hit/death clip without resetting its progress.
		if frozen or dead or hurt:
			sprite.play()
		return
	# Keep the hop phase when only the facing changes.
	var keep_phase := str(sprite.animation).begins_with(clip + "_")
	var frame := sprite.frame
	var progress := sprite.frame_progress
	sprite.play(name_)
	if keep_phase:
		sprite.set_frame_and_progress(frame, progress)
	else:
		sprite.set_frame_and_progress(0, 0.0)

func defeat() -> void:
	if dead:
		return
	health = 0
	dead = true
	hurt = false
	attacking = false
	velocity = Vector2.ZERO
	sprite.material.set_shader_parameter("flash", 0.0)
	# Remove the corpse from combat immediately; leave its visual to finish.
	remove_from_group("monsters")
	collision_layer = 0
	collision_mask = 0
	$CollisionShape2D.set_deferred("disabled", true)
	play("death")
