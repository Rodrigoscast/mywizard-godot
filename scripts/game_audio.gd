extends Node
## Persistent audio controller, with crossfading music and overlapping SFX.
## This node is an Autoload so changing scenes cannot interrupt menu click sounds.

const MUSIC = {
	"menu": preload("res://assets/audio/music/menu.ogg"),
	"dungeon": preload("res://assets/audio/music/dungeon.ogg"),
	"battle": preload("res://assets/audio/music/battle.ogg"),
	"victory": preload("res://assets/audio/music/victory.ogg"),
	"unlock": preload("res://assets/audio/music/unlock.ogg"),
}
const SFX = {
	"menu_hover": preload("res://assets/audio/sfx/menu_hover.wav"),
	"menu_confirm": preload("res://assets/audio/sfx/menu_confirm.wav"),
	"menu_denied": preload("res://assets/audio/sfx/menu_denied.wav"),
	"fire_cast": preload("res://assets/audio/sfx/fire_cast.ogg"),
	"fire_impact": preload("res://assets/audio/sfx/fire_impact.ogg"),
	"ice_cast": preload("res://assets/audio/sfx/ice_cast.ogg"),
	"ice_shatter": preload("res://assets/audio/sfx/ice_shatter.ogg"),
	"arcane_cast": preload("res://assets/audio/sfx/arcane_cast.ogg"),
	"arcane_impact": preload("res://assets/audio/sfx/arcane_impact.ogg"),
	"flame_cast": preload("res://assets/audio/sfx/fire_impact.ogg"),
	"lightning_cast": preload("res://assets/audio/sfx/lightning_cast.ogg"),
	"lightning_hit": preload("res://assets/audio/sfx/lightning_hit.ogg"),
	"meteor_cast": preload("res://assets/audio/sfx/meteor_cast.ogg"),
	"meteor_impact": preload("res://assets/audio/sfx/meteor_impact.ogg"),
	"mana_use": preload("res://assets/audio/sfx/mana_use.ogg"),
	"mana_pickup": preload("res://assets/audio/sfx/mana_pickup.ogg"),
	"mana_empty": preload("res://assets/audio/sfx/mana_empty.ogg"),
	"player_hurt": preload("res://assets/audio/sfx/player_hurt.wav"),
	"enemy_attack": preload("res://assets/audio/sfx/enemy_attack.wav"),
	"enemy_hurt": preload("res://assets/audio/sfx/enemy_hurt.wav"),
	"enemy_death": preload("res://assets/audio/sfx/enemy_death.wav"),
	"step_stone": preload("res://assets/audio/sfx/step_stone.wav"),
	"chest_open": preload("res://assets/audio/sfx/chest_open.ogg"),
	"potion_pickup": preload("res://assets/audio/sfx/potion_pickup.ogg"),
	"item_use": preload("res://assets/audio/sfx/item_use.wav"),
	"heal": preload("res://assets/audio/sfx/heal.ogg"),
	"victory": preload("res://assets/audio/sfx/victory.ogg"),
	"defeat": preload("res://assets/audio/sfx/defeat.wav"),
	"goblin_attack": preload("res://assets/audio/sfx/goblin_attack.wav"),
	"goblin_hurt": preload("res://assets/audio/sfx/goblin_hurt.wav"),
	"goblin_death": preload("res://assets/audio/sfx/goblin_death.wav"),
	"spider_attack": preload("res://assets/audio/sfx/spider_attack.wav"),
	"spider_hurt": preload("res://assets/audio/sfx/spider_hurt.wav"),
	"spider_death": preload("res://assets/audio/sfx/spider_death.wav"),
	"ghost_attack": preload("res://assets/audio/sfx/ghost_attack.wav"),
	"ghost_hurt": preload("res://assets/audio/sfx/ghost_hurt.wav"),
	"ghost_death": preload("res://assets/audio/sfx/ghost_death.wav"),
	"jack_attack": preload("res://assets/audio/sfx/jack_attack.wav"),
	"jack_hurt": preload("res://assets/audio/sfx/jack_hurt.wav"),
	"jack_death": preload("res://assets/audio/sfx/jack_death.wav"),
	"demon_attack": preload("res://assets/audio/sfx/demon_attack.wav"),
	"demon_hurt": preload("res://assets/audio/sfx/demon_hurt.wav"),
	"demon_death": preload("res://assets/audio/sfx/demon_death.wav"),
	"minotaur_attack": preload("res://assets/audio/sfx/minotaur_attack.wav"),
	"minotaur_hurt": preload("res://assets/audio/sfx/minotaur_hurt.wav"),
	"minotaur_death": preload("res://assets/audio/sfx/minotaur_death.wav"),
	"wave_spawn": preload("res://assets/audio/sfx/wave_spawn.wav"),
	"boss_charge": preload("res://assets/audio/sfx/boss_charge.wav"),
	"boss_warning": preload("res://assets/audio/sfx/boss_charge.wav"),
	"boss_impact": preload("res://assets/audio/sfx/meteor_impact.ogg"),
	"power_received": preload("res://assets/audio/sfx/victory.ogg"),
}

const MUSIC_VOLUME_DB := -17.0
const SFX_VOLUME_DB := -11.0
const MUSIC_FADE_TIME := 0.95
const SFX_VOICES := 18
const SFX_TRIMS = {
	"menu_hover": -5.0,
	"menu_confirm": -3.0,
	"menu_denied": -4.0,
	"step_stone": -15.0,
	"fire_cast": -2.0,
	"fire_impact": -3.0,
	"enemy_attack": -5.0,
	"enemy_hurt": -5.0,
	"enemy_death": -5.0,
	"player_hurt": -3.0,
	"potion_pickup": -5.0,
	"item_use": -6.0,
	"mana_empty": -6.0,
	"victory": 0.0,
	"defeat": -3.0,
	"wave_spawn": -8.0,
	"boss_charge": -5.0,
	"goblin_attack": -8.0,
	"spider_attack": -10.0,
	"ghost_attack": -12.0,
	"jack_attack": -12.0,
	"demon_attack": -13.0,
	"minotaur_attack": -10.0,
}

var music_players: Array[AudioStreamPlayer] = []
var effect_players: Array[AudioStreamPlayer] = []
var current_music := ""
var music_index := -1
var music_tween: Tween
var next_effect_index := 0


func _ready() -> void:
	for track: AudioStream in MUSIC.values():
		if track is AudioStreamOggVorbis:
			(track as AudioStreamOggVorbis).loop = true
	for i in range(2):
		var music := AudioStreamPlayer.new()
		music.name = "Music%d" % i
		music.volume_db = -60.0
		music_players.append(music)
		add_child(music)
	for i in range(SFX_VOICES):
		var effect := AudioStreamPlayer.new()
		effect.name = "SFX%d" % i
		effect_players.append(effect)
		add_child(effect)


func play_music(track_name: String) -> void:
	if track_name == current_music or not MUSIC.has(track_name):
		return
	if music_tween != null and music_tween.is_running():
		music_tween.kill()
	# A crossfade uses both players. Clean up any old voice from a killed fade.
	for i in range(music_players.size()):
		if i != music_index:
			music_players[i].stop()
	var outgoing: AudioStreamPlayer = music_players[music_index] if music_index >= 0 else null
	var next_index := 1 - music_index if music_index >= 0 else 0
	var incoming := music_players[next_index]
	incoming.stream = MUSIC[track_name]
	incoming.volume_db = -60.0
	incoming.play()
	current_music = track_name
	music_index = next_index
	music_tween = create_tween().set_parallel(true)
	music_tween.tween_property(incoming, "volume_db", MUSIC_VOLUME_DB, MUSIC_FADE_TIME)
	if outgoing != null:
		music_tween.tween_property(outgoing, "volume_db", -60.0, MUSIC_FADE_TIME)
		music_tween.chain().tween_callback(outgoing.stop)


func stop_music(fade_time: float = 0.6) -> void:
	if music_tween != null and music_tween.is_running():
		music_tween.kill()
	if music_index < 0:
		return
	for i in range(music_players.size()):
		if i != music_index:
			music_players[i].stop()
	var outgoing := music_players[music_index]
	current_music = ""
	music_index = -1
	music_tween = create_tween()
	music_tween.tween_property(outgoing, "volume_db", -60.0, fade_time)
	music_tween.tween_callback(outgoing.stop)


func play_sfx(event_name: String, volume_adjust_db: float = 0.0) -> void:
	if not SFX.has(event_name):
		push_warning("Sound effect not registered: %s" % event_name)
		return
	var voice := _get_effect_voice()
	voice.stop()
	voice.stream = SFX[event_name]
	voice.volume_db = SFX_VOLUME_DB + float(SFX_TRIMS.get(event_name, 0.0)) + volume_adjust_db
	voice.pitch_scale = randf_range(0.975, 1.025)
	voice.play()


func play_at(event_name: String, source: Vector2, listener: Vector2, radius: float = 400.0) -> void:
	var proximity := clampf(1.0 - source.distance_to(listener) / radius, 0.15, 1.0)
	play_sfx(event_name, linear_to_db(proximity))


func _get_effect_voice() -> AudioStreamPlayer:
	for voice in effect_players:
		if not voice.playing:
			return voice
	var voice := effect_players[next_effect_index]
	next_effect_index = (next_effect_index + 1) % effect_players.size()
	return voice
