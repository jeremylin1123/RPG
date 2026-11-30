extends RefCounted
## Validate the actual loaded player art, including an exported PCK's textures.
## Called by verification/release probes, not in the gameplay hot path.
const MANIFEST_PATH := "res://data/character_version.json"

static func digest(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish().hex_encode()

static func verify(sprite: AnimatedSprite2D, check_source_files := false) -> PackedStringArray:
	var errors := PackedStringArray()
	var version: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
	if not version is Dictionary or version.get("id") != "traveler_v2":
		errors.append("Missing or incorrect approved character manifest")
		return errors
	if sprite.sprite_frames.resource_path != version.sprite_frames:
		errors.append("Player is not using the approved traveler_v2 SpriteFrames")
	for clip in version.animations:
		var expected: Dictionary = version.animations[clip]
		var path: String = expected.texture
		var texture := load(path) as Texture2D
		if texture == null or digest(texture.get_image().get_data()) != expected.rgba_sha256:
			errors.append("Approved character pixels changed: " + path)
		if check_source_files and FileAccess.get_sha256(path) != expected.source_file_sha256:
			errors.append("Approved character source PNG changed: " + path)
		for facing in version.facings:
			var name_: String = clip + "_" + facing
			if not sprite.sprite_frames.has_animation(name_):
				errors.append("Missing approved animation: " + name_)
				continue
			if sprite.sprite_frames.get_frame_count(name_) != int(expected.frames) or not is_equal_approx(sprite.sprite_frames.get_animation_speed(name_), float(expected.fps)) or sprite.sprite_frames.get_animation_loop(name_) != bool(expected.loop):
				errors.append("Approved animation timing changed: " + name_)
			for i in sprite.sprite_frames.get_frame_count(name_):
				var frame := sprite.sprite_frames.get_frame_texture(name_, i) as AtlasTexture
				if frame == null or frame.atlas.resource_path != path:
					errors.append("Unapproved animation texture: " + name_)
					continue
				var row: int = version.facings.find(facing)
				var cell := Vector2(float(expected.cell[0]), float(expected.cell[1]))
				if frame.region != Rect2(Vector2(i, row) * cell, cell):
					errors.append("Approved frame registration changed: " + name_)
	return errors
