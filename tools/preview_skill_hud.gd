extends SceneTree
## Captures the skill bar with all spells unlocked for visual inspection.

const PROGRESS = preload("res://scripts/game_progress.gd")
const SAVE := "res://tools/.preview_skill_hud.cfg"


func _initialize() -> void:
	call_deferred("_capture")


func _capture() -> void:
	PROGRESS.record_victory(9, SAVE)
	var stage = load("res://scenes/stage_10.tscn").instantiate()
	stage.save_path_override = SAVE
	root.add_child(stage)
	await process_frame
	stage.player.set_physics_process(false)
	for enemy in get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
	stage.hud.set_spell_loadout(stage.player.unlocked_spells, 3)
	await create_timer(0.3).timeout
	await process_frame
	var status := root.get_texture().get_image().save_png("res://builds/skill_hud_preview.png")
	print("PREVIEW_STATUS=", status)
	stage.queue_free()
	PROGRESS.reset_progress(SAVE)
	quit(0 if status == OK else 1)
