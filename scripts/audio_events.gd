extends RefCounted
## Safe access to the sound autoload from scenes and headless SceneTree tests.


static func play_music(track_name: String) -> void:
	var audio := _get_audio()
	if audio != null:
		audio.call("play_music", track_name)


static func stop_music() -> void:
	var audio := _get_audio()
	if audio != null:
		audio.call("stop_music")


static func play_sfx(event_name: String) -> void:
	var audio := _get_audio()
	if audio != null:
		audio.call("play_sfx", event_name)


static func play_at(event_name: String, source: Vector2, listener: Vector2) -> void:
	var audio := _get_audio()
	if audio != null:
		audio.call("play_at", event_name, source, listener)


static func _get_audio() -> Node:
	var scene_tree := Engine.get_main_loop() as SceneTree
	if scene_tree == null:
		return null
	return scene_tree.root.get_node_or_null("GameAudio")
