extends RefCounted
## Carrega faixas horizontais de 32x32 sem precisar editar os PNGs originais.

const DIRECTIONS := ["down", "left", "right", "up"]


static func make_frames(directory: String, prefix: String, walking_name: String) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")

	var actions := {
		"idle": [4, 6.25, true],
		"walk": [6, 10.0, true],
		"attack": [5, 11.11, false],
		"hurt": [3, 10.0, false],
		"death": [5, 8.0, false],
	}
	for action: String in actions:
		for direction: String in DIRECTIONS:
			var name := "%s_%s" % [action, direction]
			var source_action: String = walking_name if action == "walk" else action
			var path := "%s/%s_%s_%s.png" % [directory, prefix, source_action, direction]
			var sheet: Texture2D = load(path)
			if sheet == null:
				push_error("Spritesheet ausente: " + path)
				continue
			var settings: Array = actions[action]
			frames.add_animation(name)
			frames.set_animation_speed(name, float(settings[1]))
			frames.set_animation_loop(name, bool(settings[2]))
			for i in range(int(settings[0])):
				var frame := AtlasTexture.new()
				frame.atlas = sheet
				frame.region = Rect2(i * 32, 0, 32, 32)
				frames.add_frame(name, frame)
	return frames
