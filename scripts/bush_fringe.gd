extends Node2D
## Sparse warm grass strokes soften the cropped source foot without changing bounds.

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 713
	for i in 18:
		var x := rng.randf_range(-71.0, 72.0)
		var y := 14.0 - absf(x) * 0.02 + rng.randf_range(-3.0, 2.0)
		var length := rng.randf_range(3.0, 8.0)
		var lean := rng.randf_range(-3.5, 3.5)
		var stem := PackedVector2Array()
		for j in 6:
			var t := float(j) / 5.0
			stem.append(Vector2(x + lean * t * t, y - length * t))
		var color := Color("888439") if i % 3 == 0 else Color("b8b04d") if i % 3 == 1 else Color("c6be59")
		draw_polyline(stem, color, 1.2, true)
