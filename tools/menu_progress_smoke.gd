extends SceneTree
## Smoke test for the menu, cursor resources and stage-clear persistence.

const PROGRESS = preload("res://scripts/game_progress.gd")
const CURSORS = preload("res://scripts/game_cursor.gd")
const TEST_SAVE := "res://tools/.menu_progress_smoke.cfg"

var failures := 0


func _initialize() -> void:
	call_deferred("_run_checks")


func _run_checks() -> void:
	_delete_test_save()
	_check(PROGRESS.get_last_completed(TEST_SAVE) == 0, "Sem save inicia na fase 1")
	_check(PROGRESS.record_victory(1, TEST_SAVE), "Vitoria e gravada")
	_check(PROGRESS.get_last_completed(TEST_SAVE) == 1, "Save pode ser relido")
	_check(PROGRESS.record_victory(3, TEST_SAVE), "Salva o maior progresso")
	_check(PROGRESS.record_victory(1, TEST_SAVE), "Repetir uma fase nao regride o progresso")
	_check(PROGRESS.get_last_completed(TEST_SAVE) == 3, "Progresso continua na fase 3")
	_check(PROGRESS.reset_progress(TEST_SAVE), "Novo jogo limpa o progresso")
	_check(PROGRESS.get_last_completed(TEST_SAVE) == 0, "Save zerado apos novo jogo")

	var menu: Control = load("res://scenes/main_menu.tscn").instantiate() as Control
	menu.set("save_path_override", TEST_SAVE)
	root.add_child(menu)
	await process_frame
	_check((menu.get("continue_button") as Button).disabled, "Continuar indisponivel sem vitoria")
	_check(str(ProjectSettings.get_setting("application/run/main_scene")) == "res://scenes/main_menu.tscn", "O jogo abre pelo menu")
	_check(CURSORS.GAME_CROSSHAIR.get_width() == 48, "Mira roxa tem 48 pixels")
	_check(CURSORS.MENU_ARROW.get_width() == 48, "Seta medieval tem 48 pixels")
	CURSORS.apply_menu()

	_check(PROGRESS.record_victory(1, TEST_SAVE), "Conclusao reabilita continuar")
	menu.call("refresh_continue")
	_check(not (menu.get("continue_button") as Button).disabled, "Continuar ativado com save")
	_check(menu.call("get_continue_stage") == 2, "Continuar entra na fase 2 depois de vencer a 1")
	menu.queue_free()
	await process_frame

	_check(PROGRESS.reset_progress(TEST_SAVE), "Preparar teste de vitoria")
	var stage: Node2D = load("res://scenes/stage_01.tscn").instantiate() as Node2D
	stage.set("save_path_override", TEST_SAVE)
	root.add_child(stage)
	await process_frame
	stage.set("enemies_left", 1)
	stage.call("_on_enemy_defeated")
	_check(stage.get("cleared"), "Ultimo inimigo completa a fase")
	_check(PROGRESS.get_last_completed(TEST_SAVE) == 1, "Vitoria da fase grava save")
	_check((stage.get_node("HUD") as GameHud).center_overlay.visible, "Vitoria aparece na HUD")
	stage.queue_free()
	await process_frame
	_delete_test_save()

	print("MENU/PROGRESS TEST: ", "OK" if failures == 0 else "%d falhas" % failures)
	quit(0 if failures == 0 else 1)


func _delete_test_save() -> void:
	var absolute := ProjectSettings.globalize_path(TEST_SAVE)
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(absolute)


func _check(condition: bool, description: String) -> void:
	if condition:
		print("[OK] ", description)
	else:
		failures += 1
		push_error("[FALHA] " + description)
