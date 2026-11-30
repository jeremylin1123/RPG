extends SceneTree
const MAP = preload("res://scripts/map_data.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label_: String) -> void:
	if not ok:
		failures += 1
		push_error(label_)

func appearance(world: Node2D, id: String) -> Array:
	var nodes: Array = world.prop_nodes[id]
	var sprite: Sprite2D = nodes[0].get_node("Sprite2D")
	return [sprite.texture.resource_path, sprite.rotation, sprite.scale, sprite.flip_h, nodes[1].visible]

func run() -> void:
	var world = load("res://scenes/World.tscn").instantiate()
	root.add_child(world)
	var data := MAP.blank(16, 10, MAP.Terrain.GRASS)
	data.props = [{"id": "tree", "type": "tree", "x": 720.0, "y": 460.0},
		{"id": "bush", "type": "bush", "x": 1055.0, "y": 640.0}]
	var points := [["light", 700, 194], ["shade", 805, 305], ["edge", 638, 326],
		["bush_fruit", 1055, 597], ["ground", 640, 466], ["outside", 570, 200], ["trunk", 720, 425]]
	for p in points:
		data.props.append({"id": p[0], "type": "fruit_apple", "x": p[1], "y": p[2], "flip": true})
	var serialized := MAP.serialize(data)
	world.rebuild(data)
	var first := {}
	for p in points:
		first[p[0]] = appearance(world, p[0])
		var hanging: bool = p[0] in ["light", "shade", "edge", "bush_fruit"]
		check(first[p[0]][4] != hanging, "ground shadow only on the ground " + p[0])
		check(not first[p[0]][3], "never mirror the light " + p[0])
		if hanging:
			check(absf(first[p[0]][1]) <= deg_to_rad(8.0), "rotation limit")
			check(first[p[0]][2].x >= .92 and first[p[0]][2].x <= 1.05, "scale limit")
			var fruit_node: Node2D = world.prop_nodes[p[0]][0]
			var host: Dictionary = world.find_host(data.props.filter(func(i): return i.id == p[0])[0])
			check(is_equal_approx(fruit_node.position.y, float(host.y) + .5) and fruit_node.z_index == 0, "shared Y sort at host foot")
	check("_light" in first.light[0] and "_shade" in first.shade[0], "actual crown luminance selects light/shade")
	check(MAP.serialize(world.export_data()) == serialized, "rendering never mutates map format or fields")
	data.props.reverse()
	world.rebuild(data)
	for p in points:
		check(appearance(world, p[0]) == first[p[0]], "reload and insertion order remain deterministic " + p[0])
	# Explicit old `on` metadata still loads; a stale one never floats over empty ground.
	var stale := {"id": "stale", "type": "fruit_apple", "x": 1400, "y": 700, "on": "tree"}
	check(world.find_host(stale).is_empty(), "stale host falls back to ground")
	# Mirrored/scaled canopy detection uses host-space coordinates, not unflipped UVs.
	var host := {"id": "flipped", "type": "tree", "x": 500, "y": 500, "flip": true, "scale": 1.4}
	check(world.foliage_at(host, Vector2(528, 127.6)), "flipped scaled foliage detection")
	var textures: Array = world.APPLE_CLUSTERS.duplicate()
	textures.append(world.PROP_CONFIG.fruit_apple.texture)
	for texture in textures:
		var image: Image = texture.get_image()
		var opaque := 0
		for y in image.get_height():
			for x in image.get_width():
				var c := image.get_pixel(x, y)
				if c.a > .01:
					opaque += 1
					check(not (c.r > c.g + .20 and c.b > c.g + .20), "no magenta fringe " + texture.resource_path)
		check(opaque > 50, "cluster contains painted pixels")
	world.queue_free()
	await process_frame
	print("VERIFY_FRUIT cases=7 deterministic=true failures=", failures)
	quit(0 if failures == 0 else 1)
