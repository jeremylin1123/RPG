extends Node2D
## Original meadow composition using the project's own vegetation.
const TREE = preload("res://assets/meadow/tree_a.png")
const BUSH = preload("res://assets/meadow/bush.png")
const GRASS = preload("res://assets/meadow/grass_0.png")

func ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 48:
		points.append(center + Vector2(cos(i * TAU / 48), sin(i * TAU / 48)) * radius)
	draw_colored_polygon(points, color)

func hill(y: float, height: float, phase: float, color: Color) -> void:
	var points := PackedVector2Array([Vector2(-100, 1080)])
	for x in range(-100, 2021, 20):
		points.append(Vector2(x, y + sin(x * 0.0028 + phase) * height + sin(x * 0.006 + phase) * height * 0.2))
	points.append(Vector2(2020, 1080))
	draw_colored_polygon(points, color)

func _draw() -> void:
	for i in 128:
		draw_rect(Rect2(0, i * 4, 1920, 5), Color("8abcc0").lerp(Color("e5ddb1"), i / 127.0))
	ellipse(Vector2(370, 154), Vector2(240, 22), Color(1, 0.97, 0.84, 0.24))
	ellipse(Vector2(1420, 105), Vector2(320, 28), Color(1, 0.97, 0.84, 0.18))
	hill(310, 85, 1.4, Color("89aaa0"))
	hill(365, 50, 3.1, Color("91a875"))
	hill(430, 32, 0.5, Color("718a4b"))
	for i in 16:
		var x := i * 146.0 - 80
		var size := Vector2(175, 200) * (0.8 + 0.15 * sin(i * 4.1))
		draw_texture_rect(TREE, Rect2(Vector2(x, 477 - size.y), size), false, Color(0.81, 0.87, 0.65, 0.9))
	for i in 120:
		draw_rect(Rect2(0, 449 + i * 5.3, 1920, 6), Color("8d9b50").lerp(Color("66783f"), i / 119.0))
	draw_texture_rect(GRASS, Rect2(0, 460, 1920, 620), true, Color(0.85, 0.82, 0.58, 0.18))
	hill(532, 20, 0.7, Color(0.78, 0.75, 0.41, 0.23))
	var rng := RandomNumberGenerator.new()
	rng.seed = 21045
	for i in 240:
		var y := rng.randf_range(480, 1080)
		var x := rng.randf_range(-40, 1950)
		var depth := (y - 420) / 660.0
		ellipse(Vector2(x, y), Vector2(rng.randf_range(25, 100) * depth, rng.randf_range(1, 5) * depth), Color(0.86, 0.83, 0.49, rng.randf_range(0.06, 0.15)))
	for i in 15:
		var x := i * 144.0 - 80
		draw_texture_rect(BUSH, Rect2(x, 431 + 13 * sin(i), 190, 65), false, Color(0.84, 0.88, 0.69))
	draw_texture_rect(TREE, Rect2(-220, 75, 560, 620), false, Color(0.85, 0.86, 0.65))
	draw_texture_rect(TREE, Rect2(1710, 130, 470, 535), false, Color(0.77, 0.82, 0.60))
