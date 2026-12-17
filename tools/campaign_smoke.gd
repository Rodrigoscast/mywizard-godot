extends SceneTree
## Regression coverage for the ten-stage campaign and fixed enemy archetypes.

const SAVE := "res://tools/.campaign_smoke.cfg"
const PROGRESS = preload("res://scripts/game_progress.gd")

var failures := 0


func _initialize() -> void:
	call_deferred("_run_checks")


func _run_checks() -> void:
	var enemy_script = load("res://scripts/enemy_unit.gd")
	_check(enemy_script != null, "Arquivo com novos arquetipos")
	var menu_script = load("res://scripts/main_menu.gd")
	var stages: Array = menu_script.STAGE_SCENES
	_check(stages.size() == 10, "Menu disponibiliza dez fases")
	for number in range(1, 11):
		var path := "res://scenes/stage_%02d.tscn" % number
		var packed: PackedScene = load(path)
		_check(packed != null, "Cena da fase %d" % number)
		if packed == null:
			continue
		var stage = packed.instantiate()
		stage.set("save_path_override", SAVE)
		root.add_child(stage)
		await process_frame
		var player: CharacterBody2D = stage.get_node("Player")
		var dungeon = stage.get_node("Dungeon")
		_check(stage.stage_number == number, "Numero correto da fase %d" % number)
		_check(dungeon.columns >= 48 and dungeon.rows >= 30, "Mapa expandido na fase %d" % number)
		var expected_pillars := 4 + (2 if dungeon.columns >= 58 else 0) + (2 if dungeon.rows >= 40 else 0)
		_check(dungeon._pillar_positions().size() == expected_pillars, "Obstaculos visiveis e com colisao na fase %d" % number)
		_check(stage.chests.size() >= (1 if number == 1 else 2), "Baus na fase %d" % number)
		_check(stage.enemies_left >= 3, "Inimigos na fase %d" % number)
		_check(stage.get_node("Player/Camera2D").get_parent() == player, "Camera segue o mago na fase %d" % number)
		_check(stage.wave_count >= (1 if number == 1 else 2), "Ondas planejadas na fase %d" % number)
		if number in [5, 8, 10]:
			_check(stage.boss_count >= (1 if number == 5 else 2 if number == 8 else 3), "Chefes previstos na fase %d" % number)
		if number == 4:
			_check(stage.has_archetype("spider"), "Fase de hordas possui aranhas")
		if number >= 3:
			_check(stage.has_archetype("ghost") or stage.has_archetype("jack"), "Fase inclui atiradores")
		stage.queue_free()
		await process_frame
	if enemy_script != null:
		var stats: Dictionary = enemy_script.STATS
		for kind in ["goblin", "spider", "ghost", "jack", "demon", "minotaur"]:
			_check(stats.has(kind), "Especie configurada: %s" % kind)
		_check(stats["goblin"]["behavior"] == "hunter", "Goblin e perseguidor")
		_check(stats["spider"]["behavior"] == "swarm", "Aranhas perseguem em horda")
		_check(stats["ghost"]["behavior"] == "ranged" and stats["jack"]["behavior"] == "ranged", "Duas especies atacam a distancia")
		_check(stats["minotaur"]["behavior"] == "boss", "Minotauro investe como chefe")
		_check(stats["minotaur"]["health"] > stats["goblin"]["health"], "Chefe tem atributos proprios")
		_check(enemy_script.STATS == stats, "Atributos nao variam com a fase")
	_check(PROGRESS.record_victory(5, SAVE), "Salvar vitoria da fase 5")
	_check(PROGRESS.get_last_completed(SAVE) == 5, "Continuar deve entrar na fase 6")
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	menu.set("save_path_override", SAVE)
	root.add_child(menu)
	await process_frame
	_check(menu.get_continue_stage() == 6, "Menu avanca apos fase 5")
	menu.queue_free()
	await process_frame
	PROGRESS.reset_progress(SAVE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("CAMPAIGN TEST: ", "OK" if failures == 0 else "%d falhas" % failures)
	quit(0 if failures == 0 else 1)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("[OK] ", message)
	else:
		failures += 1
		push_error("[FALHA] " + message)
