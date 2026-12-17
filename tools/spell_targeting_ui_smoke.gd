extends SceneTree
## Regression: targeted spells, chain lightning hit FX, and readable skill slots.

const SPELL_BOOK = preload("res://scripts/spell_book.gd")
const MAGIC_EFFECT = preload("res://scripts/magic_effect.gd")
const PROGRESS = preload("res://scripts/game_progress.gd")
const SAVE := "res://tools/.spell_targeting_ui_smoke.cfg"

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check(PROGRESS.record_victory(9, SAVE), "Progress unlocks spells 4-6")
	var stage = load("res://scenes/stage_10.tscn").instantiate()
	stage.save_path_override = SAVE
	root.add_child(stage)
	await process_frame
	var wizard = stage.player
	wizard.set_physics_process(false)
	wizard.global_position = Vector2(400, 300)
	for enemy in get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
		enemy.global_position = Vector2(950, 570)
	await physics_frame
	_check(wizard.unlocked_spells.size() == 6, "Six spells unlocked")
	var hud = stage.hud
	_check(hud.spell_cells.size() == 6 and hud.spell_icons.size() == 6, "Six illustrated skill slots")
	for index in range(6):
		_check(hud.spell_icons[index].texture != null, "Skill icon %d populated" % (index + 1))
		_check(hud.spell_key_badges[index].text == str(index + 1), "Skill key %d visible" % (index + 1))

	var aim := Vector2(443, 313)
	var direction: Vector2 = (aim - wizard.global_position).normalized()
	for id in ["flame_pillar", "meteor"]:
		wizard.mana = 10.0
		wizard.clear_spell_cooldowns()
		_check(wizard.cast_spell(id, direction, aim), "Cast: %s" % id)
		var fx = _last_effect(stage, id)
		_check(fx != null, "Effect exists: %s" % id)
		if fx != null:
			_check(fx.global_position.distance_to(aim) < 0.25, "Effect follows cursor precisely: %s" % id)
			fx.queue_free()
		await process_frame

	# Do not let an area effect jump through a solid pillar.
	wizard.global_position = Vector2(98, 144)
	wizard.mana = 10.0
	wizard.clear_spell_cooldowns()
	var through_wall := Vector2(200, 144)
	_check(wizard.cast_spell("flame_pillar", Vector2.RIGHT, through_wall), "Cast toward pillar")
	var pillar_fx = _last_effect(stage, "flame_pillar")
	_check(pillar_fx != null and pillar_fx.global_position.x < 130.0, "Area spell stops at pillar")
	if pillar_fx != null:
		pillar_fx.queue_free()
	await process_frame

	# The lightning strike sprite should appear at the first enemy struck.
	wizard.global_position = Vector2(400, 300)
	var target = get_nodes_in_group("enemies")[0]
	target.global_position = Vector2(452, 301)
	await physics_frame
	wizard.mana = 10.0
	wizard.clear_spell_cooldowns()
	_check(wizard.cast_spell("chain_lightning", Vector2.RIGHT), "Cast chain lightning")
	var lightning_fx = _last_effect(stage, "chain_lightning")
	_check(lightning_fx != null, "Chain effect exists")
	if lightning_fx != null:
		_check(lightning_fx.targets_hit >= 1, "Lightning hits target")
		_check(lightning_fx.visual != null and lightning_fx.visual.global_position.distance_to(target.global_position) < 2.0, "Lightning strike appears on first target")
		lightning_fx.queue_free()
	await process_frame

	# Cooldown text and overlay should be visible for the selected spell.
	hud.set_spell_loadout(SPELL_BOOK.unlocked_spell_ids(9), 3)
	hud.update_spell_cooldowns(wizard)
	_check(hud.spell_cooldown_labels[4].text != "", "Cooldown is displayed")
	_check(hud.spell_cooldown_overlays[4].visible, "Cooldown darkens spell icon")
	stage.queue_free()
	await process_frame
	PROGRESS.reset_progress(SAVE)
	print("SPELL TARGETING & UI: ", "OK" if failures == 0 else "%d failures" % failures)
	quit(0 if failures == 0 else 1)


func _last_effect(stage: Node, id: String) -> Node2D:
	for child in stage.get_children():
		if child.get_script() == MAGIC_EFFECT and child.kind == id and not child.is_queued_for_deletion():
			return child
	return null


func _check(condition: bool, message: String) -> void:
	if condition:
		print("[OK] ", message)
	else:
		failures += 1
		push_error("[FAIL] " + message)
