extends SceneTree
## End-to-end checks for the new reward UI, potion inventory, and stage-five boss.

const PROGRESS = preload("res://scripts/game_progress.gd")
const SAVE := "res://tools/.feature_screens_smoke.cfg"
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check(PROGRESS.reset_progress(SAVE), "Novo jogo inicializa inventario")
	var stage = load("res://scenes/stage_01.tscn").instantiate()
	stage.save_path_override = SAVE
	root.add_child(stage)
	await process_frame
	stage.player.set_physics_process(false)
	for enemy in get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
	stage.potions = 2
	stage.mana_potions = 3
	stage.enemies_left = 1
	stage._on_enemy_defeated()
	var result: GameHud = stage.hud
	_check(stage.cleared and result.center_overlay.visible, "Vitoria abre tela de conclusao")
	_check(result.reward_animating and not result.center_panel.visible, "Novo poder aparece antes da tela de recompensa")
	_check(result.primary_button.disabled, "Avanco fica bloqueado durante animacao")
	_check(stage.player.invulnerable_timer == INF, "Jogador fica protegido durante a celebracao")
	stage.player.take_damage(99)
	_check(stage.player.is_alive(), "Projetil tardio nao provoca game over apos vencer")
	stage.player.health = 1
	stage.player.mana = 0.0
	stage._try_use_potion()
	stage._try_use_mana_potion()
	_check(stage.potions == 2, "Nao consome inventario apos gravar a vitoria")
	_check(stage.mana_potions == 3, "Nao consome pocao de mana apos vencer")
	var unopened_chest: PotionChest = stage.chests[0]
	stage.player.global_position = unopened_chest.global_position
	stage._try_open_chest()
	_check(not unopened_chest.opened, "Bau nao pode ser aberto apos a vitoria")
	for advance_key in [KEY_ENTER, KEY_N]:
		var key_event := InputEventKey.new()
		key_event.pressed = true
		key_event.physical_keycode = advance_key
		stage._unhandled_input(key_event)
		_check(stage.is_inside_tree() and result.reward_animating, "Atalho %s nao interrompe animacao" % OS.get_keycode_string(advance_key))
	_check(root.get_node("GameAudio").current_music == "unlock", "Trilha especial toca na descoberta de poder")
	_check(PROGRESS.get_potions(SAVE) == {"health": 2, "mana": 3}, "Poções de vida e mana sao salvas ao vencer")
	await create_timer(2.3).timeout
	_check(not result.reward_animating and result.center_panel.visible, "Animacao brilhante termina mostrando recompensas")
	_check(not result.primary_button.disabled and result.primary_button.text == "PROXIMA FASE", "Botao proxima fase fica disponivel")
	_check(root.get_node("GameAudio").current_music == "victory", "Musica de conclusao inicia apos receber o poder")
	stage.queue_free()
	await process_frame

	var next_stage = load("res://scenes/stage_02.tscn").instantiate()
	next_stage.save_path_override = SAVE
	root.add_child(next_stage)
	await process_frame
	_check(next_stage.potions == 2 and next_stage.mana_potions == 3, "Saldo de potions persiste ao carregar proxima fase")
	_check(next_stage.hud.potions_label.text == "x2" and next_stage.hud.mana_potions_label.text == "x3", "HUD recupera as duas contagens")
	next_stage.queue_free()
	await process_frame

	var hud := GameHud.new()
	root.add_child(hud)
	await process_frame
	var requests := {"retry": 0, "next": 0, "menu": 0}
	hud.retry_requested.connect(func() -> void: requests["retry"] += 1)
	hud.next_stage_requested.connect(func() -> void: requests["next"] += 1)
	hud.menu_requested.connect(func() -> void: requests["menu"] += 1)
	hud.show_defeat()
	_check(hud.center_overlay.visible and hud.primary_button.text == "TENTAR NOVAMENTE", "Game Over tem opcao para tentar novamente")
	hud._on_primary_pressed()
	_check(requests["retry"] == 1, "Botao de game over envia sinal de reinicio")
	hud.secondary_button.pressed.emit()
	_check(requests["menu"] == 1, "Botao de menu envia sinal de retorno")
	hud.show_victory(true, true)
	hud._on_primary_pressed()
	_check(requests["next"] == 1, "Botao da vitoria envia sinal da proxima fase")
	hud.queue_free()
	await process_frame

	var boss_stage = load("res://scenes/stage_05.tscn").instantiate()
	boss_stage.save_path_override = SAVE
	root.add_child(boss_stage)
	await process_frame
	boss_stage.player.set_physics_process(false)
	for enemy in get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
	boss_stage.active_wave = 2
	boss_stage._spawn_wave()
	var boss: EnemyUnit
	for actor in get_nodes_in_group("enemies"):
		actor.set_physics_process(false)
		if actor is EnemyUnit and actor.max_health == 34:
			boss = actor as EnemyUnit
	_check(boss != null, "O guardiao especial aparece na ultima onda da fase 5")
	if boss != null:
		_check(boss.health == 34 and (boss.collision.shape as CircleShape2D).radius == 22.0, "Boss tem vida e colisao ampliadas")
		_check(boss.enemy_visual.scale.x > 0.3, "Visual do chefe tem escala aumentada")
		for expected in ["slam", "charge", "shockwave"]:
			boss.call("_begin_attack")
			var marker: Node2D = boss.get("attack_marker")
			_check(marker != null and marker.get("pattern") == expected, "Boss sinaliza ataque: %s" % expected)
			if marker != null:
				marker.queue_free()
			await process_frame

	var marker = load("res://scripts/boss_attack_marker.gd").new()
	boss_stage.add_child(marker)
	var player: WizardPlayer = boss_stage.player
	var starting_health := player.health
	marker.configure("slam", player.global_position + Vector2(180, 0), Vector2.RIGHT, player)
	marker._process(1.0)
	_check(player.health == starting_health, "Ataque sinalizado pode ser evitado fora da area")
	marker.queue_free()
	await process_frame
	var impact = load("res://scripts/boss_attack_marker.gd").new()
	boss_stage.add_child(impact)
	impact.configure("shockwave", player.global_position, Vector2.RIGHT, player)
	impact._process(1.0)
	_check(player.health < starting_health, "Onda de choque causa dano quando jogador permanece na area")
	impact.queue_free()
	boss_stage.queue_free()
	await process_frame

	PROGRESS.reset_progress(SAVE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("FEATURE SCREENS: ", "OK" if failures == 0 else "%d falhas" % failures)
	quit(0 if failures == 0 else 1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("[OK] ", label)
	else:
		failures += 1
		push_error("[FALHA] " + label)
