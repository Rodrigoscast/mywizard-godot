extends SceneTree
## Verifica imobilizacao, aparencia e retorno ao combate apos tres segundos.

const ENEMY = preload("res://scripts/enemy_unit.gd")
const GUARDIAN = preload("res://scripts/guardian_boss.gd")
const SLIME = preload("res://scenes/slime.tscn")

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var level = load("res://scenes/stage_01.tscn").instantiate()
	root.add_child(level)
	await process_frame
	var wizard = level.player
	wizard.set_physics_process(false)
	for actor in get_nodes_in_group("enemies"):
		actor.set_physics_process(false)

	var monster = ENEMY.new()
	monster.kind = "demon"
	monster.target = wizard
	level.add_child(monster)
	monster.global_position = wizard.global_position + Vector2(14, 0)
	monster.set_physics_process(false)
	var before_hp: int = wizard.health
	monster.damage_cooldown = 0.0
	monster.apply_freeze(3.0)
	_check(monster.freeze_timer == 3.0 and monster.freeze_aura.visible, "Criatura recebe congelamento visual imediato")
	_check(monster.enemy_visual.modulate.b > monster.enemy_visual.modulate.r, "Criatura fica azul")
	var origin: Vector2 = monster.global_position
	monster._physics_process(1.5)
	monster._physics_process(1.4)
	_check(monster.freeze_timer > 0.0 and monster.velocity == Vector2.ZERO, "Criatura fica imovel durante tres segundos")
	_check(wizard.health == before_hp and monster.global_position == origin, "Criatura congelada nao ataca nem se move")
	monster.target = null
	monster._physics_process(0.11)
	_check(monster.freeze_timer == 0.0 and not monster.freeze_aura.visible, "Criatura descongela apos tres segundos")
	_check(monster.enemy_visual.modulate == Color.WHITE, "Criatura recupera cor normal")

	var slime = SLIME.instantiate()
	slime.target = wizard
	level.add_child(slime)
	slime.global_position = wizard.global_position + Vector2(12, 0)
	slime.set_physics_process(false)
	slime.apply_freeze(3.0)
	_check(slime.freeze_timer == 3.0 and slime.freeze_aura.visible, "Gosma recebe congelamento")
	slime.damage_cooldown = 0.0
	slime._physics_process(1.5)
	_check(wizard.health == before_hp and slime.velocity == Vector2.ZERO, "Gosma congelada nao pode atacar")
	slime._physics_process(1.51)
	_check(slime.freeze_timer == 0.0 and not slime.freeze_aura.visible, "Gosma volta ao normal")

	var boss = GUARDIAN.new()
	boss.target = wizard
	level.add_child(boss)
	boss.global_position = wizard.global_position + Vector2(100, 0)
	boss.set_physics_process(false)
	boss._begin_attack()
	_check(boss.attack_marker != null, "Chefe inicia ataque especial")
	boss.apply_freeze(3.0)
	_check(boss.freeze_aura.visible and boss.attack_marker == null, "Congelamento interrompe ataque especial")
	boss._physics_process(1.0)
	_check(boss.velocity == Vector2.ZERO and boss.dash_time == 0.0, "Chefe fica imovel enquanto congelado")
	boss._physics_process(2.01)
	_check(not boss.freeze_aura.visible and boss.freeze_timer == 0.0, "Chefe descongela")

	level.queue_free()
	await process_frame
	print("FREEZE TEST: ", "OK" if failures == 0 else "%d falhas" % failures)
	quit(0 if failures == 0 else 1)

func _check(result: bool, message: String) -> void:
	if result:
		print("[OK] ", message)
	else:
		failures += 1
		push_error("[FALHA] " + message)
