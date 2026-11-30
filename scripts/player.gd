extends CharacterBody2D

# Order matches Vector2.angle() in 45-degree steps (y points down).
const FACINGS: Array[String] = ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
# Ground speed at which the walk clip plays at 1x without foot sliding.
const WALK_CLIP_SPEED := 120.0

@export var speed: float = 160.0
@export var acceleration: float = 1400.0
@export var deceleration: float = 1800.0
var controls_enabled: bool = true
var facing: String = "s"
@onready var visuals: Node2D = $Visuals
@onready var sprite: AnimatedSprite2D = $Visuals/AnimatedSprite2D

func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down") if controls_enabled else Vector2.ZERO
	velocity = velocity.move_toward(direction * speed, (acceleration if direction != Vector2.ZERO else deceleration) * delta)
	if direction != Vector2.ZERO:
		facing = FACINGS[posmod(roundi(direction.angle() / (PI / 4.0)), 8)]
	move_and_slide()
	update_animation()

func update_animation() -> void:
	var walking := velocity.length_squared() > 4.0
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
