extends SceneTree
## Teste integrado: spawns, ondas, chefes, recompensas e progresso nas dez fases.

const SAVE := "res://tools/.campaign_runtime_smoke.cfg"
const PROGRESS = preload("res://scripts/game_progress.gd")

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	PROGRESS.reset_progress(SAVE)
	for number in range(1, 11):
		var stage = load("res://scenes/stage_%02d.tscn" % number).instantiate()
		stage.save_path_override = SAVE
		root.add_child(stage)
		await process_frame
		stage.player.set_physics_process(false)
		var total_waves: int = stage.wave_count
		for wave in range(1, total_waves + 1):
			_check(stage.active_wave == wave, "Fase %d: onda %d gerada" % [number, wave])
			var alive: Array[Node] = []
			for actor in get_nodes_in_group("enemies"):
				if not actor.dead:
					actor.set_physics_process(false)
					alive.append(actor)
			_check(alive.size() == stage.enemies_left, "Fase %d: contagem da onda %d" % [number, wave])
			var far_enemy := false
			var spiders: Array[Node] = []
			var spawn_spacing_ok := true
			for i in range(alive.size()):
				for j in range(i + 1, alive.size()):
					var a := alive[i]
					var b := alive[j]
					var radius_a := 15.0 if a is EnemyUnit and a.kind == "minotaur" else 8.0
					var radius_b := 15.0 if b is EnemyUnit and b.kind == "minotaur" else 8.0
					# Corpos podem encostar durante o movimento; somente penetracao real e falha.
					var min_gap := radius_a + radius_b - 0.25
					if a.global_position.distance_to(b.global_position) < min_gap:
						spawn_spacing_ok = false
						push_warning("Sobreposicao na fase %d onda %d: %s %s (%s) e %s %s (%s), distancia %.2f" % [number, wave, a.name, a.get("kind"), a.global_position, b.name, b.get("kind"), b.global_position, a.global_position.distance_to(b.global_position)])
			_check(spawn_spacing_ok, "Criaturas nao se sobrepoem: fase %d onda %d" % [number, wave])
			for actor in alive:
				var radius := 15.0 if actor is EnemyUnit and actor.kind == "minotaur" else 8.0
				var shape := CircleShape2D.new()
				shape.radius = radius
				var query := PhysicsShapeQueryParameters2D.new()
				query.shape = shape
				query.transform = Transform2D(0.0, actor.global_position)
				query.collision_mask = 1
				var blocked: Array = stage.get_world_2d().direct_space_state.intersect_shape(query, 1)
				_check(blocked.is_empty(), "Spawn livre: fase %d onda %d %s" % [number, wave, actor.name])
				if actor.global_position.x > stage.dungeon.columns * 16.0 * 0.75:
					far_enemy = true
				if actor is EnemyUnit and actor.kind == "spider":
					spiders.append(actor)
			if number >= 5 and alive.size() >= 7:
				_check(far_enemy, "Fase %d onda %d utiliza a sala ampliada" % [number, wave])
			if spiders.size() >= 4:
				var close_pair := false
				for i in range(spiders.size()):
					for j in range(i + 1, spiders.size()):
						if spiders[i].global_position.distance_to(spiders[j].global_position) < 55.0:
							close_pair = true
				_check(close_pair, "Aranhas chegam em grupos na fase %d" % number)
			for actor in alive:
				actor.take_damage(999)
			_check(stage.enemies_left == 0, "Fase %d onda %d derrotada" % [number, wave])
			if wave < total_waves:
				await create_timer(1.55).timeout
				await process_frame
		_check(stage.cleared, "Fase %d concluida" % number)
		_check(PROGRESS.get_last_completed(SAVE) == number, "Progresso salvo na fase %d" % number)
		_check(stage.coins == number * (number + 1) / 2, "Recompensa de moedas acumulada ate a fase %d" % number)
		stage.queue_free()
		await process_frame
	PROGRESS.reset_progress(SAVE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("CAMPAIGN RUNTIME: ", "OK" if failures == 0 else "%d falhas" % failures)
	quit(0 if failures == 0 else 1)


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("[FALHA] " + label)
	else:
		print("[OK] " + label)
