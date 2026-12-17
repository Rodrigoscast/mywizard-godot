extends SceneTree
## Testa a perseguicao real ao redor de uma estante com colisao.


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var stage := load("res://scenes/stage_01.tscn").instantiate() as Node2D
	root.add_child(stage)
	await physics_frame
	var player := stage.get_node("Player") as WizardPlayer
	player.set_physics_process(false)
	player.global_position = Vector2(164, 144)
	var slime: SlimeEnemy
	for enemy in get_nodes_in_group("enemies"):
		(enemy as SlimeEnemy).set_physics_process(false)
		if slime == null:
			slime = enemy as SlimeEnemy
	slime.global_position = Vector2(109, 144)
	slime.set_physics_process(true)
	for frame in range(240):
		await physics_frame
	print("NAVIGATION: final slime position ", slime.global_position)
	if slime.global_position.x > 145.0:
		print("NAVIGATION TEST: OK - enemy went around the shelf")
		quit(0)
	else:
		push_error("NAVIGATION TEST: FAIL - enemy stayed on the wrong side")
		quit(1)
