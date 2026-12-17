extends SceneTree
## Checks soundtrack changes and the actual SFX triggered by gameplay.

const AUDIO = preload("res://scripts/audio_events.gd")
const TEST_SAVE := "res://tools/.audio_smoke_progress.cfg"

var failures := 0


func _initialize() -> void:
	call_deferred("_run_checks")


func _run_checks() -> void:
	var audio: Variant = root.get_node_or_null("GameAudio")
	var created_audio := false
	if audio == null:
		audio = load("res://scripts/game_audio.gd").new()
		audio.name = "GameAudio"
		root.add_child(audio)
		created_audio = true
	await process_frame
	var library: Dictionary = audio.get_script().get_script_constant_map()
	var music: Dictionary = library["MUSIC"]
	var effects: Dictionary = library["SFX"]
	_check(music.size() == 5, "Cinco musicas: menu, exploracao, combate, vitoria e poder")
	_check(effects.size() >= 17, "Efeitos para magias, personagens, itens e interface")
	_check(audio.music_players.size() == 2 and audio.effect_players.size() == 18, "Dois canais de musica e pool de efeitos")
	var enemy_script = load("res://scripts/enemy_unit.gd")
	for event_group in ["ATTACK_AUDIO", "HURT_AUDIO", "DEATH_AUDIO"]:
		var aliases: Dictionary = enemy_script.get_script_constant_map()[event_group]
		var sources: Array[AudioStream] = []
		for kind in ["goblin", "spider", "ghost", "jack", "demon", "minotaur"]:
			var event_name: String = aliases[kind]
			_check(effects.has(event_name) and effects[event_name] != null, "%s tem som %s" % [kind, event_group])
			if effects.has(event_name):
				sources.append(effects[event_name])
		_check(sources.size() == 6 and _unique_streams(sources), "Seis sons distintos por %s" % event_group)
	for track_name in ["menu", "dungeon", "battle", "victory", "unlock"]:
		var track: AudioStream = music[track_name]
		_check(track != null and track.get_length() > 10.0, "Musica carregada: %s" % track_name)
		_check(track is AudioStreamOggVorbis and track.loop, "Loop ativo: %s" % track_name)

	var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	menu.set("save_path_override", TEST_SAVE)
	root.add_child(menu)
	await process_frame
	_check(audio.current_music == "menu", "Menu inicia trilha exclusiva")
	_check(audio.music_players[audio.music_index].playing, "Trilha do menu reproduzida")
	menu.queue_free()
	await process_frame

	var stage: Node2D = load("res://scenes/stage_01.tscn").instantiate()
	stage.set("save_path_override", TEST_SAVE)
	root.add_child(stage)
	await process_frame
	_check(audio.current_music == "dungeon", "Fase inicia musica de exploracao")
	stage.get_node("Player").cast_fireball(Vector2.RIGHT)
	_check(audio.current_music == "battle", "Primeira magia ativa musica de combate")
	_check(_has_effect(audio, effects["fire_cast"]), "Magia emite som de lancamento")
	AUDIO.play_sfx("fire_impact")
	_check(_has_effect(audio, effects["fire_impact"]), "Explosao possui efeito proprio")
	_check(_playing_effects(audio) >= 2, "Efeitos simultaneos nao se cortam")
	var slime: SlimeEnemy = get_nodes_in_group("enemies")[0]
	slime.take_damage(1)
	_check(_has_effect(audio, effects["enemy_hurt"]), "Inimigo ferido emite som")
	slime.take_damage(2)
	_check(_has_effect(audio, effects["enemy_death"]), "Inimigo derrotado emite som")
	var mage: WizardPlayer = stage.get_node("Player")
	mage.fire_cooldown = 0.0
	mage.mana = 0.0
	mage.cast_fireball(Vector2.RIGHT)
	_check(_has_effect(audio, effects["mana_empty"]), "Falta de mana toca efeito de falha")

	var chest: PotionChest = stage.get_node("Chest")
	var player: WizardPlayer = mage
	player.global_position = chest.global_position + Vector2(20, 0)
	stage.call("_try_open_chest")
	_check(_has_effect(audio, effects["chest_open"]), "Bau emite som de abertura")
	_check(_has_effect(audio, effects["potion_pickup"]), "Pocao emite som de coleta")
	player.take_damage(1)
	_check(_has_effect(audio, effects["player_hurt"]), "Dano no jogador possui som")
	stage.call("_try_use_potion")
	_check(_has_effect(audio, effects["item_use"]) and _has_effect(audio, effects["heal"]), "Pocao e cura possuem sons distintos")
	stage.set("enemies_left", 1)
	stage.call("_on_enemy_defeated")
	_check(audio.current_music == "unlock", "Nova magia inicia trilha especial de desbloqueio")
	_check(_has_effect(audio, effects["victory"]), "Vitoria toca fanfarra")
	stage.queue_free()
	await process_frame

	var retry: Node2D = load("res://scenes/stage_01.tscn").instantiate()
	retry.set("save_path_override", TEST_SAVE)
	root.add_child(retry)
	await process_frame
	retry.get_node("Player").take_damage(5)
	_check(audio.current_music == "" and _has_effect(audio, effects["defeat"]), "Derrota interrompe trilha e toca efeito")
	retry.queue_free()
	await process_frame
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	if created_audio:
		audio.queue_free()
	await process_frame
	print("AUDIO TEST: ", "OK" if failures == 0 else "%d falhas" % failures)
	quit(0 if failures == 0 else 1)


func _has_effect(audio: Node, stream: AudioStream) -> bool:
	for voice in audio.get("effect_players"):
		if voice.playing and voice.stream == stream:
			return true
	return false


func _playing_effects(audio: Node) -> int:
	var playing := 0
	for voice in audio.get("effect_players"):
		if voice.playing:
			playing += 1
	return playing


func _unique_streams(sources: Array[AudioStream]) -> bool:
	for i in range(sources.size()):
		for j in range(i + 1, sources.size()):
			if sources[i] == sources[j]:
				return false
	return true


func _check(condition: bool, description: String) -> void:
	if condition:
		print("[OK] ", description)
	else:
		failures += 1
		push_error("[FALHA] " + description)
