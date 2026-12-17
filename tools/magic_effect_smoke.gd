extends SceneTree
## Verifica o efeito real das magias e o ciclo de poções de mana.

const PROGRESS = preload("res://scripts/game_progress.gd")
const SAVE := "res://tools/.magic_effect_smoke.cfg"
const ENEMY = preload("res://scripts/enemy_unit.gd")
const EFFECT = preload("res://scripts/magic_effect.gd")

var failures := 0

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	PROGRESS.reset_progress(SAVE)
	PROGRESS.record_victory(9, SAVE)
	var stage = load("res://scenes/stage_10.tscn").instantiate()
	stage.save_path_override = SAVE
	root.add_child(stage)
	await process_frame
	var player = stage.player
	player.set_physics_process(false)
	for enemy in get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
	_check(stage.chests.size() >= 2 and stage.chests[1].reward_type == "mana", "Segundo bau oferece mana")
	player.global_position = stage.chests[1].global_position + Vector2(0, 26)
	stage._try_open_chest()
	_check(stage.mana_potions == 1 and stage.chests[1].opened, "Abrir bau adiciona pocao de mana")
	player.mana = 2.0
	stage._try_use_mana_potion()
	_check(stage.mana_potions == 0 and player.mana == 8.0, "Consumir pocao regenera seis pontos")
	stage.mana_potions = 1
	player.mana = 10.0
	stage._try_use_mana_potion()
	_check(stage.mana_potions == 1 and player.mana == 10.0, "Mana cheia nao desperdiça pocao")

	# Fora dos obstaculos e das ondas: efeito isolado em dois inimigos vivos.
	player.global_position = Vector2(2000, 2000)
	var a = ENEMY.new()
	a.kind = "demon"
	a.target = player
	stage.add_child(a)
	a.global_position = player.global_position + Vector2(58, 0)
	a.set_physics_process(false)
	var b = ENEMY.new()
	b.kind = "demon"
	b.target = player
	stage.add_child(b)
	b.global_position = player.global_position + Vector2(84, 10)
	b.set_physics_process(false)
	await physics_frame
	player.mana = 10.0
	_check(player.cast_spell("frost_nova", Vector2.RIGHT), "Nova gelida lancada")
	_check(a.health == 4 and b.health == 4, "Nova gelida atinge dois inimigos")
	_check(a.freeze_timer > 2.9 and b.freeze_timer > 2.9, "Nova gelida congela por tres segundos")
	_check(a.freeze_aura.visible and b.freeze_aura.visible, "Inimigos congelados exibem aura azul")

	var flame = EFFECT.new()
	stage.add_child(flame)
	flame.global_position = player.global_position + Vector2(69, 4)
	flame.start("flame_pillar", player.global_position, Vector2.RIGHT)
	_check(a.health == 3 and b.health == 3, "Circulo de chamas causa primeiro dano em area")
	flame._process(0.96)
	_check(a.health == 2 and b.health == 2, "Chamas persistem e causam dano novamente")
	flame.queue_free()

	a.health = 6
	b.health = 6
	player.mana = 10.0
	_check(player.cast_spell("chain_lightning", Vector2.RIGHT), "Raio em cadeia lancado")
	_check(a.health == 3 and b.health == 4, "Raio encadeia dano entre dois inimigos")
	var meteor = EFFECT.new()
	stage.add_child(meteor)
	meteor.global_position = player.global_position + Vector2(69, 4)
	meteor.start("meteor", player.global_position, Vector2.RIGHT)
	_check(a.health == 3 and b.health == 4, "Meteoro anuncia o impacto antes do dano")
	meteor._process(0.85)
	_check(a.dead and b.dead, "Meteoro elimina inimigos dentro da area")

	var c = ENEMY.new()
	c.kind = "demon"
	c.target = player
	stage.add_child(c)
	c.global_position = player.global_position + Vector2(95, -6)
	c.set_physics_process(false)
	await physics_frame
	player.mana = 10.0
	player.clear_spell_cooldowns()
	_check(player.cast_spell("arcane_lance", Vector2.RIGHT), "Lanca arcana disparada")
	await create_timer(0.65).timeout
	_check(c.health <= 3, "Projetil arcano acerta alvo e causa dano maior")

	stage.queue_free()
	await process_frame
	PROGRESS.reset_progress(SAVE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("MAGIC EFFECTS: ", "OK" if failures == 0 else "%d falhas" % failures)
	quit(0 if failures == 0 else 1)


func _check(ok: bool, message: String) -> void:
	if ok:
		print("[OK] ", message)
	else:
		failures += 1
		push_error("[FALHA] " + message)
