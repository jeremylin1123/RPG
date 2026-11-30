extends CharacterBody2D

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

static var next_color := 0

var home := Vector2.ZERO
var radius: float = 200.0
var target := Vector2.ZERO
var rethink: float = 0.0
var rest: float = 0.0
var facing: String = "s"
var frozen := false
@onready var sprite: AnimatedSprite2D = $Visuals/AnimatedSprite2D

func _ready() -> void:
	sprite.sprite_frames = COLORS[next_color]
	next_color = (next_color + 1) % COLORS.size()
	rest = randf() * 1.2
	play("idle")
	sprite.frame = randi() % 8

func _physics_process(delta: float) -> void:
	if frozen:
		velocity = Vector2.ZERO
		play("idle")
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
			if rethink <= 0.0 or position.distance_to(target) < 20.0:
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

func play(clip: String) -> void:
	var name_ := clip + "_" + facing
	if sprite.animation == name_ and sprite.is_playing():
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
	queue_free()
