extends Node2D

const MONSTER = preload("res://scenes/Monster.tscn")
var definition: Dictionary
var entities: Node2D
var monsters: Array[Node] = []
var remaining: float = 0.0
var frozen := false
var turn_based := false

func configure(data: Dictionary, layer: Node2D) -> void:
	definition = data.duplicate(true)
	entities = layer
	position = Vector2(data.x, data.y)
	for i in range(int(data.maxCount)):
		spawn_one()

func spawn_one() -> void:
	var monster = MONSTER.instantiate()
	monster.turn_based = turn_based
	if turn_based:
		monster.encounter_requested.connect(get_parent().get_parent().begin_encounter)
	monster.position = position + Vector2.from_angle(randf() * TAU) * minf(48.0, float(definition.patrolRadius)) * randf()
	monster.home = position
	monster.radius = float(definition.patrolRadius)
	monster.target = position
	entities.add_child(monster)
	monsters.append(monster)

func _physics_process(delta: float) -> void:
	monsters = monsters.filter(func(m): return is_instance_valid(m) and not m.is_queued_for_deletion() and not m.dead)
	for monster in monsters:
		monster.frozen = frozen
	if frozen:
		return
	if monsters.size() >= int(definition.maxCount):
		remaining = float(definition.respawnSec)
		return
	remaining -= delta
	if remaining <= 0.0:
		spawn_one()
		remaining = float(definition.respawnSec)
