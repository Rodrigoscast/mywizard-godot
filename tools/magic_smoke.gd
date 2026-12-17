extends SceneTree
## Integration coverage: unlocks, combat, potions and per-spell cooldowns.

const PROGRESS = preload("res://scripts/game_progress.gd")
const SAVE := "res://tools/.magic_smoke.cfg"

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	PROGRESS.reset_progress(SAVE)
	var catalog = load("res://scripts/spell_book.gd")
	_check(catalog != null, "Catalogo das seis magias")
	if catalog == null:
		quit(1)
		return
	_check(catalog.SPELLS.size() == 6, "Seis magias configuradas")
	_check(catalog.unlocked_spell_ids(0) == ["fireball"], "Somente fogo disponivel no novo jogo")
	_check(catalog.unlocked_spell_ids(1).size() == 2, "Vitoria na fase 1 concede gelo")
	_check(catalog.unlocked_spell_ids(3).size() == 3, "Vitoria na fase 3 concede arcano")
	_check(catalog.unlocked_spell_ids(5).size() == 4, "Vitoria na fase 5 concede chama permanente")
	_check(catalog.unlocked_spell_ids(7).size() == 5, "Vitoria na fase 7 concede raio")
	_check(catalog.unlocked_spell_ids(9).size() == 6, "Vitoria na fase 9 concede meteoro")
	_check(PROGRESS.record_victory(5, SAVE), "Salvar vitoria para liberar recompensas")
	_check(catalog.unlocked_spell_ids(PROGRESS.get_last_completed(SAVE)).size() == 4, "Magias de fases concluidas persistem")
	PROGRESS.reset_progress(SAVE)
	var stage = load("res://scenes/stage_01.tscn").instantiate()
	stage.save_path_override = SAVE
	root.add_child(stage)
	await process_frame
	var player = stage.player
	player.set_physics_process(false)
	for enemy in get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
	_check(player.unlocked_spells.size() == 1, "Jogador inicia com uma unica magia")
	_check(not player.select_spell(1), "Nao seleciona poder bloqueado")
	var old_mana: float = player.mana
	_check(player.cast_spell("fireball", Vector2.RIGHT), "Fogo pode ser lancado")
	_check(player.mana < old_mana, "Magia consome mana")
	_check(not player.cast_spell("fireball", Vector2.RIGHT), "Recarga impede spam")
	player.fire_cooldown = 0.0
	player.mana = 0.0
	_check(not player.cast_spell("fireball", Vector2.RIGHT), "Sem mana impede lancamento")
	player.mana = 2.0
	_check(player.restore_mana(6.0), "Pocao restaura mana")
	_check(player.mana == 8.0, "Pocao respeita valor de recuperacao")
	player.mana = 10.0
	_check(not player.restore_mana(6.0), "Pocao nao e consumida com mana cheia")
	for enemy in get_nodes_in_group("enemies"):
		enemy.take_damage(999)
	_check(stage.cleared and "NOVA MAGIA" in stage.hud.center_description.text, "Tela de vitoria anuncia magia desbloqueada")
	stage.queue_free()
	await process_frame
	PROGRESS.record_victory(9, SAVE)
	var advanced = load("res://scenes/stage_10.tscn").instantiate()
	advanced.save_path_override = SAVE
	root.add_child(advanced)
	await process_frame
	advanced.player.set_physics_process(false)
	for enemy in get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
	_check(advanced.player.unlocked_spells.size() == 6, "Continuar recupera todas as magias")
	var power = advanced.player
	for spell in catalog.SPELLS:
		power.mana = 10.0
		power.clear_spell_cooldowns()
		_check(power.cast_spell(spell["id"], Vector2.RIGHT), "Conjurar: %s" % spell["id"])
		_check(power.get_spell_cooldown(spell["id"]) > 0.0, "Cooldown: %s" % spell["id"])
		_check(power.mana <= 10.0 - float(spell["mana"]), "Custo: %s" % spell["id"])
	advanced.queue_free()
	await process_frame
	PROGRESS.reset_progress(SAVE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("MAGIC TEST: ", "OK" if failures == 0 else "%d falhas" % failures)
	quit(0 if failures == 0 else 1)

func _check(condition: bool, description: String) -> void:
	if condition:
		print("[OK] ", description)
	else:
		failures += 1
		push_error("[FALHA] " + description)
