extends CharacterBody2D

@export var speed: float = 300.0
@export var acceleration: float = 1400.0
@export var deceleration: float = 1800.0
var controls_enabled: bool = true
@onready var visuals: Node2D = $Visuals
@onready var animation: AnimationPlayer = $Visuals/AnimationPlayer

func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down") if controls_enabled else Vector2.ZERO
	velocity = velocity.move_toward(direction * speed, (acceleration if direction != Vector2.ZERO else deceleration) * delta)
	if direction.x != 0.0:
		visuals.scale.x = -1.0 if direction.x < 0.0 else 1.0
	var state := "walk" if velocity.length_squared() > 4.0 else "idle"
	if animation.current_animation != state:
		animation.play(state)
	move_and_slide()
