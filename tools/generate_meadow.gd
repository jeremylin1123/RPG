extends SceneTree
## Writes a random meadow map:
## godot --headless --path . --script res://tools/generate_meadow.gd -- <name> <width> <height> <seed> [coast]

const MAP = preload("res://scripts/map_data.gd")
const GENERATOR = preload("res://editor_tools/map_generator.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 4:
		push_error("expected: <name> <width> <height> <seed> [coast]")
		quit(1)
		return
	var data: Dictionary = GENERATOR.meadow(int(args[1]), int(args[2]), int(args[3]), "coast" in args)
	var problem := MAP.validate(data)
	if not problem.is_empty():
		push_error(problem)
		quit(1)
		return
	var file := FileAccess.open("res://data/maps/%s.json" % args[0], FileAccess.WRITE)
	file.store_string(MAP.serialize(data))
	file.close()
	print("MAP props=%d fences=%d cliffs=%d spawners=%d" % [data.props.size(), data.fences.size(), data.cliffs.size(), data.spawners.size()])
	quit()
