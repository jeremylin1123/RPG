extends Node2D

const MAP = preload("res://scripts/map_data.gd")
var world: Node2D

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(world):
		return
	for item in world.map_data.collisions:
		var rect := MAP.collision_rect(item)
		draw_rect(rect, Color(1, 0.22, 0.25, 0.28))
		draw_rect(rect, Color(1, 0.4, 0.4, 0.85), false, 2.0)
	for item in world.map_data.spawners:
		var pos := Vector2(item.x, item.y)
		draw_circle(pos, item.patrolRadius, Color(0.25, 1, 0.5, 0.14))
		draw_arc(pos, item.patrolRadius, 0, TAU, 96, Color(0.4, 1, 0.6, 0.8), 2)
		draw_line(pos - Vector2(12, 0), pos + Vector2(12, 0), Color.GREEN, 2)
		draw_line(pos - Vector2(0, 12), pos + Vector2(0, 12), Color.GREEN, 2)
