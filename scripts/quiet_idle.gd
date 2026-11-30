extends AnimatedSprite2D
## Hold the approved neutral pose; add only a small, smooth breathing movement.
## Walk/attack/death keep their original frames and timing.
var rest_scale: Vector2
var rest_offset: Vector2
var elapsed := 0.0

func _ready() -> void:
	rest_scale = scale
	rest_offset = offset

func _process(delta: float) -> void:
	elapsed += delta
	if str(animation).begins_with("idle_"):
		pause()
		set_frame_and_progress(0, 0.0)
		var breath := sin(elapsed * TAU / 3.6)
		scale = rest_scale * Vector2(1.0, 1.0 + 0.002 * breath)
		offset = rest_offset + Vector2(0, -0.25 * breath)
	else:
		scale = rest_scale
		offset = rest_offset
