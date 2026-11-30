extends CharacterBody2D

signal hit_received
signal health_changed(current: int, maximum: int)
signal died
signal retry_requested

# Order matches Vector2.angle() in 45-degree steps (y points down).
const FACINGS: Array[String] = ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
# Ground speed at which the walk clip plays at 1x without foot sliding.
const WALK_CLIP_SPEED := 120.0

@export var speed: float = 160.0
@export var acceleration: float = 1400.0
@export var deceleration: float = 1800.0
@export var max_health := 5
@export_range(0.0, 0.6, 0.01) var hit_stun_duration := 0.18
@export var invulnerability_duration := 0.85
@export var hit_knockback_speed := 260.0
@export var sword_reach := 100.0
@export var sword_half_angle := 65.0
var controls_enabled: bool = true
@export var turn_based := false
var facing: String = "s"
var health := 5
var dead := false
var death_finished := false
var attacking := false
var attack_direction := Vector2.DOWN
var attack_targets: Dictionary = {}
var hit_stun := 0.0
var invulnerability_remaining := 0.0
var feedback_remaining := 0.0
var knockback_remaining := 0.0
@onready var visuals: Node2D = $Visuals
@onready var sprite: AnimatedSprite2D = $Visuals/AnimatedSprite2D

func _ready() -> void:
	health = max_health
	sprite.animation_finished.connect(animation_finished)

func _physics_process(delta: float) -> void:
	if not controls_enabled:
		velocity = Vector2.ZERO
		hit_stun = 0.0
		invulnerability_remaining = 0.0
		feedback_remaining = 0.0
		knockback_remaining = 0.0
		attacking = false
		update_hit_flash()
		if dead:
			sprite.pause()
		else:
			update_animation()
		return
	if dead:
		if not death_finished and not sprite.is_playing():
			sprite.play()
		if death_finished and Input.is_action_just_pressed("retry"):
			retry_requested.emit()
		return
	invulnerability_remaining = maxf(0.0, invulnerability_remaining - delta)
	feedback_remaining = maxf(0.0, feedback_remaining - delta)
	update_hit_flash()
	if knockback_remaining > 0.0:
		knockback_remaining = maxf(0.0, knockback_remaining - delta)
		velocity = velocity.move_toward(Vector2.ZERO, 1100.0 * delta)
		move_and_slide()
		if knockback_remaining <= 0.0:
			velocity = Vector2.ZERO
	if hit_stun > 0.0:
		hit_stun = maxf(0.0, hit_stun - delta)
		update_animation()
		return
	if attacking:
		velocity = Vector2.ZERO
		if sprite.frame in [2, 3]:
			apply_sword_hits()
		return
	if not turn_based and Input.is_action_just_pressed("attack"):
		start_attack()
		return
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down") if controls_enabled else Vector2.ZERO
	velocity = velocity.move_toward(direction * speed, (acceleration if direction != Vector2.ZERO else deceleration) * delta)
	if direction != Vector2.ZERO:
		facing = FACINGS[posmod(roundi(direction.angle() / (PI / 4.0)), 8)]
	move_and_slide()
	update_animation()

func update_animation() -> void:
	if dead or attacking:
		return
	var walking := hit_stun <= 0.0 and velocity.length_squared() > 4.0
	var clip := ("walk_" if walking else "idle_") + facing
	sprite.speed_scale = clampf(velocity.length() / WALK_CLIP_SPEED, 0.6, 1.8) if walking else 1.0
	if sprite.animation == clip:
		return
	# Keep the stride phase when only the facing changes.
	var keep_phase := walking and str(sprite.animation).begins_with("walk_")
	var frame := sprite.frame
	var progress := sprite.frame_progress
	sprite.play(clip)
	if keep_phase:
		sprite.set_frame_and_progress(frame, progress)

func receive_hit(direction: Vector2, damage: int = 1) -> bool:
	if dead or not controls_enabled or invulnerability_remaining > 0.0 or damage <= 0:
		return false
	health = maxi(0, health - damage)
	attacking = false
	hit_stun = hit_stun_duration
	invulnerability_remaining = invulnerability_duration
	feedback_remaining = 0.16
	# Zero stun also allows free movement immediately, while keeping hit feedback.
	knockback_remaining = minf(hit_stun_duration, hit_knockback_speed / 1100.0)
	velocity = direction.normalized() * hit_knockback_speed if hit_stun > 0.0 else Vector2.ZERO
	update_hit_flash()
	update_animation()
	health_changed.emit(health, max_health)
	hit_received.emit()
	if health == 0:
		defeat()
	return true

func update_hit_flash() -> void:
	var elapsed := invulnerability_duration - invulnerability_remaining
	sprite.material.set_shader_parameter("flash", feedback_remaining / 0.16)
	sprite.self_modulate.a = 0.6 if invulnerability_remaining > 0.0 and elapsed > 0.16 and int(elapsed * 16.0) % 2 == 0 else 1.0

func start_attack() -> bool:
	if turn_based or dead or not controls_enabled or hit_stun > 0.0 or attacking:
		return false
	attacking = true
	attack_targets.clear()
	attack_direction = Vector2.from_angle(FACINGS.find(facing) * PI / 4.0)
	velocity = Vector2.ZERO
	sprite.speed_scale = 1.0
	sprite.play("attack_" + facing)
	sprite.set_frame_and_progress(0, 0.0)
	return true

func apply_sword_hits() -> void:
	for monster in get_tree().get_nodes_in_group("monsters"):
		if monster.dead or monster.frozen or attack_targets.has(monster.get_instance_id()):
			continue
		var offset: Vector2 = monster.global_position - global_position
		if offset.length() > sword_reach or absf(attack_direction.angle_to(offset)) > deg_to_rad(sword_half_angle):
			continue
		# Only map geometry blocks the sword; another monster cannot hide a wall.
		var ray := PhysicsRayQueryParameters2D.create(global_position, monster.global_position, 1)
		if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
			continue
		if monster.receive_hit(offset.normalized()):
			attack_targets[monster.get_instance_id()] = true

func animation_finished() -> void:
	if dead:
		death_finished = true
	elif attacking:
		attacking = false
		update_animation()

func defeat() -> void:
	if dead:
		return
	dead = true
	health = 0
	attacking = false
	velocity = Vector2.ZERO
	hit_stun = 0.0
	invulnerability_remaining = 0.0
	feedback_remaining = 0.0
	knockback_remaining = 0.0
	update_hit_flash()
	collision_layer = 0
	collision_mask = 0
	$CollisionShape2D.set_deferred("disabled", true)
	sprite.speed_scale = 1.0
	sprite.play("death_" + facing)
	sprite.set_frame_and_progress(0, 0.0)
	died.emit()

func reset_combat() -> void:
	health = max_health
	dead = false
	death_finished = false
	attacking = false
	attack_targets.clear()
	hit_stun = 0.0
	invulnerability_remaining = 0.0
	feedback_remaining = 0.0
	knockback_remaining = 0.0
	velocity = Vector2.ZERO
	collision_layer = 4
	collision_mask = 11
	$CollisionShape2D.set_deferred("disabled", false)
	update_hit_flash()
	update_animation()
	health_changed.emit(health, max_health)
