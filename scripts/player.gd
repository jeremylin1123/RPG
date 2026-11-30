extends CharacterBody2D

signal hit_received

# Order matches Vector2.angle() in 45-degree steps (y points down).
const FACINGS: Array[String] = ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
# Ground speed at which the walk clip plays at 1x without foot sliding.
const WALK_CLIP_SPEED := 120.0

@export var speed: float = 160.0
@export var acceleration: float = 1400.0
@export var deceleration: float = 1800.0
var controls_enabled: bool = true
var facing: String = "s"
var hit_stun := 0.0
var invulnerability_remaining := 0.0
@onready var visuals: Node2D = $Visuals
@onready var sprite: AnimatedSprite2D = $Visuals/AnimatedSprite2D

func _physics_process(delta: float) -> void:
	if not controls_enabled:
		velocity = Vector2.ZERO
		hit_stun = 0.0
		invulnerability_remaining = 0.0
		update_hit_flash()
		update_animation()
		return
	invulnerability_remaining = maxf(0.0, invulnerability_remaining - delta)
	update_hit_flash()
	if hit_stun > 0.0:
		hit_stun = maxf(0.0, hit_stun - delta)
		velocity = velocity.move_toward(Vector2.ZERO, 1100.0 * delta)
		move_and_slide()
		update_animation()
		return
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down") if controls_enabled else Vector2.ZERO
	velocity = velocity.move_toward(direction * speed, (acceleration if direction != Vector2.ZERO else deceleration) * delta)
	if direction != Vector2.ZERO:
		facing = FACINGS[posmod(roundi(direction.angle() / (PI / 4.0)), 8)]
	move_and_slide()
	update_animation()

func update_animation() -> void:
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

func receive_hit(direction: Vector2) -> bool:
	if not controls_enabled or invulnerability_remaining > 0.0:
		return false
	hit_stun = 0.18
	invulnerability_remaining = 0.85
	velocity = direction.normalized() * 260.0
	update_hit_flash()
	hit_received.emit()
	return true

func update_hit_flash() -> void:
	var elapsed := 0.85 - invulnerability_remaining
	sprite.material.set_shader_parameter("flash", maxf(0.0, 1.0 - elapsed / 0.16) if invulnerability_remaining > 0.0 else 0.0)
	sprite.self_modulate.a = 0.6 if invulnerability_remaining > 0.0 and elapsed > 0.16 and int(elapsed * 16.0) % 2 == 0 else 1.0
