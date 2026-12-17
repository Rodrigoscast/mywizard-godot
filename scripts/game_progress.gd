class_name GameProgress
extends RefCounted
## Progress is local to the device; only winning a room advances the save.

const SAVE_FILE := "user://mywizard_progress.cfg"
const SAVE_VERSION := 2
const SECTION := "progress"
const STAGE_KEY := "highest_completed_stage"
const HEALTH_POTIONS_KEY := "health_potions"
const MANA_POTIONS_KEY := "mana_potions"


static func get_last_completed(save_path: String = SAVE_FILE) -> int:
	if not FileAccess.file_exists(save_path):
		return 0
	var save := ConfigFile.new()
	var error := save.load(save_path)
	if error != OK:
		push_warning("Nao foi possivel ler o progresso salvo: %s" % error_string(error))
		return 0
	var value: Variant = save.get_value(SECTION, STAGE_KEY, 0)
	if typeof(value) != TYPE_INT:
		return 0
	return maxi(0, value)


static func get_total_coins(save_path: String = SAVE_FILE) -> int:
	# Cada sala concede suas moedas uma unica vez; voltar a salas antigas
	# nao permite acumular recompensas artificialmente.
	var completed := mini(get_last_completed(save_path), 10)
	return int(completed * (completed + 1) / 2)


static func get_potions(save_path: String = SAVE_FILE) -> Dictionary:
	var result := {"health": 0, "mana": 0}
	var save := ConfigFile.new()
	if save.load(save_path) != OK:
		return result
	result["health"] = maxi(0, int(save.get_value(SECTION, HEALTH_POTIONS_KEY, 0)))
	result["mana"] = maxi(0, int(save.get_value(SECTION, MANA_POTIONS_KEY, 0)))
	return result


static func record_victory(stage_number: int, save_path: String = SAVE_FILE, health_potions: int = -1, mana_potions: int = -1) -> bool:
	if stage_number <= 0:
		return false
	var last_completed := get_last_completed(save_path)
	var inventory := get_potions(save_path)
	# A recompensa do bau entra no save ao vencer uma fase nova.
	# Rejogar fases concluidas nao permite duplicar itens.
	if stage_number > last_completed:
		if health_potions >= 0:
			inventory["health"] = health_potions
		if mana_potions >= 0:
			inventory["mana"] = mana_potions
	return _write_save(maxi(last_completed, stage_number), save_path, inventory)


static func reset_progress(save_path: String = SAVE_FILE) -> bool:
	return _write_save(0, save_path, {"health": 0, "mana": 0})


static func _write_save(last_completed: int, save_path: String, inventory: Dictionary = {}) -> bool:
	var save := ConfigFile.new()
	save.set_value(SECTION, "version", SAVE_VERSION)
	save.set_value(SECTION, STAGE_KEY, last_completed)
	save.set_value(SECTION, HEALTH_POTIONS_KEY, maxi(0, int(inventory.get("health", 0))))
	save.set_value(SECTION, MANA_POTIONS_KEY, maxi(0, int(inventory.get("mana", 0))))
	var error := save.save(save_path)
	if error != OK:
		push_warning("Nao foi possivel salvar o progresso: %s" % error_string(error))
	return error == OK
