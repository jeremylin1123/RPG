extends RefCounted
## Builds a random meadow as an ordinary map document, ready to edit by hand.

const MAP = preload("res://scripts/map_data.gd")

var rng := RandomNumberGenerator.new()
var size: Vector2i
var extent: Vector2
var terrain: PackedByteArray
var data: Dictionary
# Placed object footprints as [position, radius].
var taken: Array = []
var clearings: Array = []
var next_id := 0

static func meadow(width: int, height: int, seed_value: int, coast := false) -> Dictionary:
	return new().build(width, height, seed_value, coast)

func build(width: int, height: int, seed_value: int, coast: bool) -> Dictionary:
	rng.seed = seed_value
	data = MAP.blank(width, height, MAP.Terrain.GRASS)
	size = MAP.grid_size(data.ground)
	extent = Vector2(width, height) * MAP.TILE_SIZE
	terrain = MAP.filled_grid(data.ground, MAP.Terrain.GRASS)
	if coast:
		lay_coast()
	place_clearings()
	lay_roads()
	place_cliffs()
	place_paddocks()
	place_spawners()
	plant_forest()
	scatter()
	if coast:
		scatter_shore()
	data.terrain = MAP.encode_grid(terrain)
	return data

func item_id(prefix: String) -> String:
	next_id += 1
	return "%s_%d" % [prefix, next_id]

## Sea along the south edge behind a winding beach.
func lay_coast() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.012
	for x in size.x:
		var shore := size.y * 0.76 + noise.get_noise_1d(x) * size.y * 0.13
		var beach := 9.0 + noise.get_noise_1d(x * 1.7 + 900.0) * 6.0
		for y in range(maxi(0, int(shore - beach)), size.y):
			terrain[y * size.x + x] = MAP.Terrain.WATER if y > shore else MAP.Terrain.SAND

func ground_at(at: Vector2) -> int:
	var cell := Vector2i((at / MAP.CELL).floor())
	return terrain[cell.y * size.x + cell.x] if Rect2i(Vector2i.ZERO, size).has_point(cell) else MAP.Terrain.EMPTY

func scatter_shore() -> void:
	for i in int(extent.x / 90.0):
		for attempt in 30:
			var at := spot(40.0)
			var sandy := ground_at(at) == MAP.Terrain.SAND
			if not sandy and ground_at(at) != MAP.Terrain.WATER:
				continue
			var kinds := ["shell", "shell", "conch", "starfish", "pebble_a", "pebble_b", "driftwood"] if sandy else ["reef_a", "reef_b", "coral_red", "coral_pink", "seaweed", "seaweed"]
			var type: String = kinds[rng.randi() % kinds.size()]
			if is_free(at, 34.0):
				add_prop(type, at, 44.0)
				break

func place_clearings() -> void:
	var wanted := clampi(int(extent.x * extent.y / 3200000.0), 2, 12)
	var margin := minf(420.0, minf(extent.x, extent.y) * 0.3)
	for attempt in 400:
		if clearings.size() >= wanted:
			break
		var at := Vector2(rng.randf_range(margin, extent.x - margin), rng.randf_range(margin, extent.y - margin))
		if ground_at(at + Vector2(0, 260)) == MAP.Terrain.GRASS and clearings.all(func(c): return c.distance_to(at) > 1000.0):
			clearings.append(at)
	if clearings.is_empty():
		clearings.append(extent * Vector2(0.5, 0.35))
	clearings.sort_custom(func(a, b): return a.x < b.x)
	var home := 0
	for i in clearings.size():
		if clearings[i].distance_to(extent * 0.5) < clearings[home].distance_to(extent * 0.5):
			home = i
	data.playerSpawn = {"x": roundf(clearings[home].x), "y": roundf(clearings[home].y)}
	taken.append([clearings[home], 190.0])
	for at in clearings:
		for i in 7:
			paint(at + Vector2.from_angle(i * TAU / 7.0) * rng.randf_range(40, 120) * Vector2(1.3, 0.75), rng.randf_range(85, 125))

func lay_roads() -> void:
	# Nearest-neighbour tree over the clearings, then exits through all four edges.
	var joined: Array = [clearings[0]]
	var waiting: Array = clearings.slice(1)
	while not waiting.is_empty():
		var best := [INF, Vector2.ZERO, Vector2.ZERO]
		for a in joined:
			for b in waiting:
				if a.distance_to(b) < best[0]:
					best = [a.distance_to(b), a, b]
		draw_road([best[1], best[2]], rng.randf_range(46.0, 56.0))
		joined.append(best[2])
		waiting.erase(best[2])
	var exits := [
		Vector2(-80, rng.randf_range(0.3, 0.7) * extent.y),
		Vector2(extent.x + 80, rng.randf_range(0.3, 0.7) * extent.y),
		Vector2(rng.randf_range(0.3, 0.7) * extent.x, -80),
		Vector2(rng.randf_range(0.3, 0.7) * extent.x, extent.y + 80),
	]
	for way_out in exits:
		var nearest: Vector2 = clearings[0]
		for at in clearings:
			if at.distance_to(way_out) < nearest.distance_to(way_out):
				nearest = at
		draw_road([nearest, way_out], 46.0)

func draw_road(stops: Array, radius: float) -> void:
	for i in range(stops.size() - 1):
		var a: Vector2 = stops[i]
		var b: Vector2 = stops[i + 1]
		var before: Vector2 = stops[maxi(i - 1, 0)]
		var after: Vector2 = stops[mini(i + 2, stops.size() - 1)]
		var normal := (b - a).orthogonal().normalized()
		var phase := rng.randf() * TAU
		var count := maxi(8, int(a.distance_to(b) / 24.0))
		for step in count + 1:
			var t := float(step) / count
			var at := a.cubic_interpolate(b, before, after, t)
			at += normal * sin(t * TAU + phase) * minf(130.0, a.distance_to(b) * 0.12) * sin(t * PI)
			paint(at, radius + sin(t * 9.0 + phase) * 7.0)

func paint(at: Vector2, radius: float) -> void:
	var from := Vector2i(((at - Vector2.ONE * radius) / MAP.CELL).floor()).clamp(Vector2i.ZERO, size)
	var to := Vector2i(((at + Vector2.ONE * radius) / MAP.CELL).ceil()).clamp(Vector2i.ZERO, size)
	for y in range(from.y, to.y):
		for x in range(from.x, to.x):
			if ((Vector2(x, y) + Vector2(0.5, 0.5)) * MAP.CELL).distance_to(at) <= radius and terrain[y * size.x + x] != MAP.Terrain.WATER:
				terrain[y * size.x + x] = MAP.Terrain.DIRT

func dirt_near(at: Vector2, reach: float) -> bool:
	for offset in [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(0.7, 0.7), Vector2(-0.7, 0.7), Vector2(0.7, -0.7), Vector2(-0.7, -0.7)]:
		for part in [0.5, 1.0]:
			var cell := Vector2i(((at + offset * reach * part) / MAP.CELL).floor())
			if Rect2i(Vector2i.ZERO, size).has_point(cell) and terrain[cell.y * size.x + cell.x] != MAP.Terrain.GRASS:
				return true
	return false

func is_free(at: Vector2, radius: float) -> bool:
	return taken.all(func(t): return t[0].distance_to(at) > t[1] + radius)

## True when a tree here would cover a fence or cliff standing behind it.
func hides_low_object(at: Vector2) -> bool:
	var crown := Rect2(at - Vector2(130, 300), Vector2(260, 300))
	for item in data.fences:
		if crown.has_point(Vector2(item.x, item.y) * MAP.FENCE_STEP):
			return true
	return data.cliffs.any(func(c): return crown.intersects(MAP.cliff_rect(c).grow(-30.0)))

func spot(margin: float) -> Vector2:
	return Vector2(rng.randf_range(margin, extent.x - margin), rng.randf_range(margin, extent.y - margin))

func add_prop(type: String, at: Vector2, radius: float) -> void:
	data.props.append({"id": item_id("prop"), "type": type, "x": roundf(at.x), "y": roundf(at.y)})
	taken.append([at, radius])

func place_cliffs() -> void:
	var wanted := int(extent.x * extent.y / 3000000.0)
	for attempt in 300:
		if wanted <= 0:
			break
		var length := rng.randi_range(3, 5)
		var cell := Vector2i(rng.randi_range(1, int(data.ground.width) - length - 1), rng.randi_range(1, int(data.ground.height) - 2))
		var clear := true
		for i in length:
			var middle := (Vector2(cell.x + i, cell.y) + Vector2(0.5, 0.5)) * MAP.TILE_SIZE
			clear = clear and not dirt_near(middle, 130.0) and is_free(middle, 110.0)
		if not clear:
			continue
		for i in length:
			var type := "cliff_left" if i == 0 else ("cliff_right" if i == length - 1 else "cliff_mid")
			data.cliffs.append({"id": item_id("cliff"), "type": type, "x": cell.x + i, "y": cell.y})
			taken.append([(Vector2(cell.x + i, cell.y) + Vector2(0.5, 0.5)) * MAP.TILE_SIZE, 100.0])
		wanted -= 1

func place_paddocks() -> void:
	# Fenced corners beside clearings, each with an opening on its lower side.
	for at in clearings:
		for attempt in 12:
			var w := rng.randi_range(4, 6)
			var h := rng.randi_range(3, 4)
			var corner := Vector2i(((at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(380, 520)) / MAP.FENCE_STEP).round())
			var middle := (Vector2(corner) + Vector2(w, h) * 0.5) * MAP.FENCE_STEP
			var reach := Vector2(w, h).length() * 0.5 * MAP.FENCE_STEP
			if not Rect2(Vector2.ZERO, extent).grow(-reach).has_point(middle) or dirt_near(middle, reach) or not is_free(middle, reach):
				continue
			var gate := rng.randi_range(1, w - 2)
			for x in w:
				add_fence(corner + Vector2i(x, 0), "h")
				if x != gate and x != gate + 1:
					add_fence(corner + Vector2i(x, h), "h")
			for y in h:
				add_fence(corner + Vector2i(0, y), "v")
				add_fence(corner + Vector2i(w, y), "v")
			taken.append([middle, reach * 0.95])
			break

func add_fence(node: Vector2i, dir: String) -> void:
	data.fences.append({"x": node.x, "y": node.y, "dir": dir})

func place_spawners() -> void:
	var wanted := clampi(int(extent.x * extent.y / 2400000.0), 1, 16)
	for attempt in 600:
		if wanted <= 0:
			break
		var at := spot(260.0)
		var home := Vector2(data.playerSpawn.x, data.playerSpawn.y)
		if at.distance_to(home) < 620.0 or ground_at(at + Vector2(0, 240)) in [MAP.Terrain.SAND, MAP.Terrain.WATER] or not is_free(at, 200.0):
			continue
		data.spawners.append({"id": item_id("slime"), "monsterType": "slime", "x": roundf(at.x), "y": roundf(at.y), "maxCount": rng.randi_range(2, 3), "respawnSec": 6, "patrolRadius": 220})
		taken.append([at, 130.0])
		wanted -= 1

func plant_forest() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.0011
	for attempt in int(extent.x * extent.y / 9000.0):
		var at := spot(30.0)
		var edge := minf(minf(at.x, extent.x - at.x), minf(at.y, extent.y - at.y))
		var density := noise.get_noise_2dv(at) * 1.2 + clampf(1.0 - edge / 420.0, 0.0, 1.0) * 0.9
		if rng.randf() * 0.9 > density or dirt_near(at, 150.0) or not is_free(at, 62.0) or hides_low_object(at):
			continue
		add_prop("tree" if rng.randf() < 0.5 else "tree_b", at, 78.0)
	var trees: Array = data.props.duplicate()
	for tree in trees:
		var base := Vector2(tree.x, tree.y)
		if rng.randf() < 0.28:
			litter("mushroom" if rng.randf() < 0.6 else "flower", base + Vector2(rng.randf_range(-110, 110), rng.randf_range(34, 80)), 26.0)
		if rng.randf() < 0.14:
			litter("bush", base + Vector2(rng.randf_range(-150, 150), rng.randf_range(50, 110)), 56.0)

func scatter() -> void:
	var area := extent.x * extent.y
	for rule in [["rock", 2400000.0, 70.0], ["rock_b", 2200000.0, 60.0], ["bush", 1700000.0, 70.0], ["flower", 620000.0, 34.0], ["mushroom", 2600000.0, 30.0]]:
		for i in int(area / float(rule[1])) + 1:
			for attempt in 8:
				if litter(rule[0], spot(60.0), rule[2]):
					break

func litter(type: String, at: Vector2, radius: float) -> bool:
	if not Rect2(Vector2.ZERO, extent).grow(-30.0).has_point(at) or dirt_near(at, radius) or not is_free(at, radius * 0.6):
		return false
	add_prop(type, at, radius * 0.6)
	return true
