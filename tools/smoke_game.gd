extends SceneTree
## Teste funcional do loop básico da fase sem interface gráfica.

var failures := 0


func _initialize() -> void:
	call_deferred("_run_checks")


func _run_checks() -> void:
	var stage := load("res://scenes/stage_01.tscn").instantiate() as Node2D
	root.add_child(stage)
	await process_frame
	var player := stage.get_node("Player") as WizardPlayer
	var chest := stage.get_node("Chest") as PotionChest
	var hud := stage.get_node("HUD") as GameHud
	_check(player != null and chest != null and hud != null, "Cena e atores carregados")
	_check(get_nodes_in_group("enemies").size() == 3, "Três slimes ativos")
	_check(hud.heart_icons.size() == 5, "Corações de vida na HUD")
	_check(hud.mana_label.text == "10/10", "Mana inicial na HUD")
	_check(hud.mana_segments.size() == 10, "Mana possui 10 blocos")
	_check(int(ProjectSettings.get_setting("display/window/size/viewport_height")) == 448, "HUD possui area exclusiva")

	player.cast_fireball(Vector2.RIGHT)
	_check(is_equal_approx(player.mana, 8.0), "Bola de fogo custa 2 MP")
	_check(hud.mana_label.text == "8/10", "Gasto de mana atualiza a HUD")
	_check(hud.mana_segments[8].color.a < hud.mana_segments[7].color.a, "Blocos de mana vazios")
	_check(_count_projectiles(stage) == 1, "Projétil criado com mana")
	player.fire_cooldown = 0.0
	player.mana = 1.0
	player.cast_fireball(Vector2.RIGHT)
	_check(is_equal_approx(player.mana, 1.0), "Magia bloqueada sem mana suficiente")
	_check(_count_projectiles(stage) == 1, "Sem mana não cria outro projétil")
	player.mana = 2.0
	player.cast_fireball(Vector2.RIGHT)
	_check(is_zero_approx(player.mana) and _count_projectiles(stage) == 2, "2 MP permitem exatamente uma magia")
	player.mana = 0.0
	player._physics_process(1.0)
	_check(is_equal_approx(player.mana, 1.2), "Mana regenera 1.2 MP por segundo")
	var dungeon := stage.get_node("Dungeon") as DungeonRoom
	var route := dungeon.get_navigation_path(Vector2(109, 144), Vector2(164, 144))
	_check(route.size() > 2, "A* encontra rota ao redor da estante")
	var detours := false
	for waypoint in route:
		if waypoint.y < 120.0 or waypoint.y > 170.0:
			detours = true
	_check(detours, "Rota desvia da parede")

	var slime := get_nodes_in_group("enemies")[0] as SlimeEnemy
	slime.take_damage(1)
	_check(slime.health == 2 and is_equal_approx(slime.hp_fill_clip.size.x, 28.0), "Barra de vida acompanha o dano")
	slime.take_damage(2)
	_check(slime.dead and not slime.hp_bar.visible, "Barra de vida some na morte do slime")
	_check(not chest.interaction_prompt.visible, "Aviso do baú inicialmente oculto")
	player.global_position = chest.global_position + Vector2(130, 0)
	await process_frame
	_check(not chest.interaction_prompt.visible, "Aviso oculto fora do alcance")
	stage.call("_try_open_chest")
	_check(not chest.opened and not hud.potions_label.text.contains("x1"), "Baú não abre à distância")
	player.global_position = chest.global_position + Vector2(20, 0)
	await process_frame
	_check(chest.interaction_prompt.visible, "Aviso de E aparece perto do baú")
	stage.call("_try_open_chest")
	_check(chest.opened and not chest.interaction_prompt.visible, "Aviso some ao abrir baú")
	_check(hud.potions_label.text.contains("x1"), "Recompensa atualiza poções")
	player.take_damage(1)
	_check(hud.life_label.text == "4/5 HP" and hud.heart_icons[4].texture == hud.HEART_EMPTY, "Dano esvazia um coração")
	_check(hud.screen_flash.color.r > hud.screen_flash.color.g and hud.screen_flash.color.a > 0.0, "Dano produz flash vermelho")
	stage.call("_try_use_potion")
	_check(hud.screen_flash.color.g > hud.screen_flash.color.r and hud.screen_flash.color.a > 0.0, "Pocao produz flash verde")
	_check(hud.potion_effect_count == 2, "Pocao animada ao pegar e usar")
	_check(player.health == 5 and hud.potions_label.text.contains("x0"), "Poção restaura vida e é consumida")

	print("SMOKE TEST: ", "OK" if failures == 0 else "%d falhas" % failures)
	quit(0 if failures == 0 else 1)


func _count_projectiles(stage: Node) -> int:
	var amount := 0
	for child in stage.get_children():
		if child is Area2D:
			amount += 1
	return amount


func _check(condition: bool, description: String) -> void:
	if condition:
		print("[OK] ", description)
	else:
		failures += 1
		push_error("[FALHA] " + description)
