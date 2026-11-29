extends CharacterBody2D

var home := Vector2.ZERO
var radius: float = 200.0
var target := Vector2.ZERO
var rethink: float = 0.0
var frozen := false

func _physics_process(delta: float) -> void:
	if frozen:
		velocity = Vector2.ZERO
		return
	rethink -= delta
	if rethink <= 0.0 or position.distance_to(target) < 10.0:
		target = home + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * radius
		rethink = randf_range(1.5, 3.5)
	velocity = velocity.move_toward(position.direction_to(target) * 75.0, 400.0 * delta)
	# Never take a step outside the patrol disc, even after sliding.
	move_and_slide()
	if position.distance_to(home) > radius:
		position = home + (position - home).limit_length(radius)
	if velocity.x != 0.0:
		$Visuals.scale.x = signf(velocity.x)

func defeat() -> void:
	queue_free()
