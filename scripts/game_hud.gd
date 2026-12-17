class_name GameHud
extends CanvasLayer
## Faixa compacta acima da dungeon, com feedback visual sem mensagens de rodape.

signal next_stage_requested
signal retry_requested
signal menu_requested

const HEART_FULL: Texture2D = preload("res://assets/ui/larchrow/Tiles/heart_red_full.png")
const HEART_EMPTY: Texture2D = preload("res://assets/ui/larchrow/Tiles/heart_empty.png")
const MANA_ORB: Texture2D = preload("res://assets/ui/larchrow/Tiles/orb_blue_full.png")
const COIN: Texture2D = preload("res://assets/ui/larchrow/Tiles/coin_gold.png")
const HEAL: Texture2D = preload("res://assets/ui/potion_healing.png")
const MANA_POTION: Texture2D = preload("res://assets/ui/potion_mana.png")
const SPELL_ICON: Texture2D = preload("res://assets/items/icons/spellbook.png")
const SPELL_ICON_SHEETS := [
	preload("res://assets/spells/fire/fireball_32x32_sheet.png"),
	preload("res://assets/spells/ice/frost_nova_32x32_sheet.png"),
	preload("res://assets/spells/arcane/arcane_missile_32x32_sheet.png"),
	preload("res://assets/spells/fire/flame_pillar_32x32_sheet.png"),
	preload("res://assets/spells/lightning/lightning_strike_32x32_sheet.png"),
	preload("res://assets/spells/arcane/void_collapse_32x32_sheet.png"),
]
const SPELL_ICON_FRAMES := [3, 5, 3, 6, 4, 5]
const AUDIO = preload("res://scripts/audio_events.gd")
const SPELL_BOOK = preload("res://scripts/spell_book.gd")

const GOLD := Color("#f6c987")
const CREAM := Color("#f6e8d0")
const MANA_FULL := Color(0.23, 0.72, 1.0, 0.98)
const MANA_EMPTY := Color(0.14, 0.24, 0.37, 0.46)
const GAME_TOP := 48.0

var ui: Control
var screen_flash: ColorRect
var heart_icons: Array[TextureRect] = []
var mana_segments: Array[ColorRect] = []
var mana_group: Control
var life_label: Label
var mana_label: Label
var potions_label: Label
var mana_potions_label: Label
var coins_label: Label
var enemy_label: Label
var center_overlay: ColorRect
var center_panel: Panel
var center_title: Label
var center_description: Label
var center_reward: Label
var center_reward_icon: TextureRect
var primary_button: Button
var secondary_button: Button
var reward_animating := false
var flash_tween: Tween
var mana_pulse_tween: Tween
var previous_health := -1
var potion_effect_count := 0
var current_stage := 1
var current_wave := 1
var total_waves := 1
var enemy_amount := 0
var spell_cells: Array[Panel] = []
var spell_icons: Array[TextureRect] = []
var spell_key_badges: Array[Label] = []
var spell_cooldown_overlays: Array[ColorRect] = []
var spell_names: Array[Label] = []
var spell_costs: Array[Label] = []
var spell_cooldown_labels: Array[Label] = []
var spells_unlocked: Array[String] = []
var selected_spell_index := 0


func _ready() -> void:
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(ui)

	# Efeito limitado ao campo jogavel; o topo permanece legivel.
	screen_flash = _rect(ui, Vector2(0, GAME_TOP), Vector2(640, 400), Color(1, 0, 0, 0))

	_rect(ui, Vector2.ZERO, Vector2(640, GAME_TOP), Color(0.06, 0.07, 0.12, 0.63))
	_rect(ui, Vector2(0, GAME_TOP - 2), Vector2(640, 2), Color(0.45, 0.50, 0.69, 0.5))

	for index in range(5):
		heart_icons.append(_icon(ui, HEART_FULL, Vector2(11 + index * 19, 14), Vector2(18, 18)))
	life_label = _label(ui, "5/5 HP", Vector2(112, 13), Vector2(60, 23), 11, Color("#ffb7be"))

	_icon(ui, MANA_ORB, Vector2(174, 13), Vector2(21, 21))
	mana_group = Control.new()
	mana_group.position = Vector2(201, 16)
	mana_group.size = Vector2(139, 18)
	mana_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(mana_group)
	for index in range(10):
		mana_segments.append(_rect(mana_group, Vector2(index * 14, 0), Vector2(11, 17), MANA_FULL))
	mana_label = _label(ui, "10/10", Vector2(346, 13), Vector2(52, 23), 11, Color("#b5e7ff"))

	_icon(ui, HEAL, Vector2(399, 12), Vector2(21, 23))
	potions_label = _label(ui, "x0", Vector2(422, 13), Vector2(28, 23), 11, CREAM)
	_potion_key_hint("Q", Vector2(404, 30), CREAM)
	_icon(ui, MANA_POTION, Vector2(448, 12), Vector2(21, 23))
	mana_potions_label = _label(ui, "x0", Vector2(472, 13), Vector2(29, 23), 11, Color("#b5e7ff"))
	_potion_key_hint("F", Vector2(453, 30), Color("#b5e7ff"))
	_icon(ui, COIN, Vector2(502, 13), Vector2(18, 20))
	coins_label = _label(ui, "x0", Vector2(524, 13), Vector2(27, 23), 11, GOLD)
	enemy_label = _label(ui, "01 1/1 x3", Vector2(550, 14), Vector2(86, 23), 10, Color("#b7e7aa"))
	enemy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# Barra de magias curta, translúcida, sem bloquear cliques ou a visão central.
	var spell_strip := Control.new()
	spell_strip.position = Vector2(110, 398)
	spell_strip.size = Vector2(420, 48)
	spell_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(spell_strip)
	_rect(spell_strip, Vector2.ZERO, spell_strip.size, Color(0.06, 0.07, 0.14, 0.42))
	for index in range(SPELL_BOOK.SPELLS.size()):
		var entry: Dictionary = SPELL_BOOK.SPELLS[index]
		var x := float(index * 69)
		var cell := Panel.new()
		cell.position = Vector2(x + 4, 2)
		cell.size = Vector2(65, 44)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spell_strip.add_child(cell)
		spell_cells.append(cell)
		var icon_frame := AtlasTexture.new()
		icon_frame.atlas = SPELL_ICON_SHEETS[index]
		icon_frame.region = Rect2(SPELL_ICON_FRAMES[index] * 32, 0, 32, 32)
		spell_icons.append(_icon(cell, icon_frame, Vector2(22, 2), Vector2(29, 27)))
		spell_key_badges.append(_skill_key_badge(cell, str(index + 1), entry["color"]))
		spell_cooldown_overlays.append(_rect(cell, Vector2(22, 2), Vector2(29, 27), Color(0.05, 0.06, 0.14, 0.78)))
		var cooldown := _label(cell, "", Vector2(21, 4), Vector2(31, 25), 10, CREAM)
		cooldown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cooldown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		spell_cooldown_labels.append(cooldown)
		spell_names.append(_label(cell, str(entry["short"]), Vector2(3, 29), Vector2(38, 13), 9, entry["color"]))
		spell_costs.append(_label(cell, "%dMP" % int(entry["mana"]), Vector2(41, 29), Vector2(24, 13), 9, Color("#9cccf0")))
	set_spell_loadout(["fireball"], 0)

	# Tela de resultado com sobreposicao, painel de pedra e botoes de verdade.
	center_overlay = _rect(ui, Vector2.ZERO, Vector2(640, 448), Color(0.015, 0.012, 0.045, 0.71))
	center_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	center_panel = Panel.new()
	center_panel.position = Vector2(99, 77)
	center_panel.size = Vector2(442, 298)
	center_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#181329")
	panel_style.border_color = Color("#b58d57")
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(8)
	panel_style.shadow_color = Color(0, 0, 0, 0.72)
	panel_style.shadow_size = 11
	center_panel.add_theme_stylebox_override("panel", panel_style)
	center_overlay.add_child(center_panel)
	_rect(center_panel, Vector2(20, 18), Vector2(402, 2), Color("#7c618b"))
	_rect(center_panel, Vector2(20, 118), Vector2(402, 1), Color("#6f5972"))
	center_title = _label(center_panel, "", Vector2(16, 30), Vector2(410, 45), 23, GOLD)
	center_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	center_description = _label(center_panel, "", Vector2(22, 75), Vector2(398, 38), 13, CREAM)
	center_description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_description.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	center_reward_icon = _icon(center_panel, SPELL_ICON, Vector2(132, 141), Vector2(49, 49))
	center_reward = _label(center_panel, "", Vector2(195, 136), Vector2(223, 63), 14, Color("#ecdbac"))
	center_reward.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	primary_button = _result_button(center_panel, "PROXIMA FASE", Vector2(27, 223), Vector2(244, 50))
	secondary_button = _result_button(center_panel, "MENU", Vector2(284, 223), Vector2(130, 50))
	primary_button.pressed.connect(_on_primary_pressed)
	secondary_button.pressed.connect(func() -> void: menu_requested.emit())
	primary_button.focus_mode = Control.FOCUS_ALL
	secondary_button.focus_mode = Control.FOCUS_ALL
	center_overlay.visible = false


func set_life(current: int, maximum: int) -> void:
	if previous_health >= 0 and current < previous_health:
		flash_screen(Color(1.0, 0.08, 0.12, 0.28), 0.38)
	previous_health = current
	life_label.text = "%d/%d HP" % [current, maximum]
	for index in range(heart_icons.size()):
		heart_icons[index].texture = HEART_FULL if index < current else HEART_EMPTY


func set_mana(current: int, maximum: int) -> void:
	mana_label.text = "%d/%d" % [current, maximum]
	for index in range(mana_segments.size()):
		mana_segments[index].color = MANA_FULL if index < current else MANA_EMPTY


func set_potions(amount: int) -> void:
	potions_label.text = "x%d" % amount


func set_mana_potions(amount: int) -> void:
	mana_potions_label.text = "x%d" % amount


func set_spell_loadout(ids: Array[String], index: int) -> void:
	spells_unlocked = ids.duplicate()
	selected_spell_index = index
	for i in range(spell_cells.size()):
		var entry: Dictionary = SPELL_BOOK.SPELLS[i]
		var unlocked: bool = spells_unlocked.has(str(entry["id"]))
		var chosen := unlocked and i == selected_spell_index
		spell_cells[i].add_theme_stylebox_override("panel", _skill_card_style(entry["color"], chosen, not unlocked))
		spell_names[i].text = str(entry["short"]) if unlocked else "---"
		spell_names[i].modulate.a = 1.0 if unlocked else 0.36
		spell_icons[i].modulate = Color.WHITE if unlocked else Color(0.34, 0.37, 0.47, 0.65)
		spell_key_badges[i].modulate.a = 1.0 if unlocked else 0.5
		spell_costs[i].text = "%dMP" % int(entry["mana"]) if unlocked else "--"
		spell_costs[i].modulate.a = 1.0 if unlocked else 0.35
		spell_cooldown_overlays[i].visible = not unlocked
		spell_cooldown_labels[i].text = "?" if not unlocked else ""
		spell_cooldown_labels[i].modulate.a = 0.7 if not unlocked else 1.0


func update_spell_cooldowns(player: WizardPlayer) -> void:
	for i in range(spell_cooldown_labels.size()):
		var id: String = SPELL_BOOK.SPELLS[i]["id"]
		if not spells_unlocked.has(id):
			continue
		var remaining: float = player.get_spell_cooldown(id)
		spell_cooldown_labels[i].text = "%.1f" % remaining if remaining > 0.05 else ""
		spell_cooldown_overlays[i].visible = remaining > 0.05
		spell_icons[i].modulate = Color(0.66, 0.72, 0.84, 0.88) if remaining > 0.05 else Color.WHITE
		spell_costs[i].add_theme_color_override("font_color", Color("#ff879d") if player.mana + 0.001 < float(SPELL_BOOK.SPELLS[i]["mana"]) else Color("#9cccf0"))


func set_coins(amount: int) -> void:
	coins_label.text = "x%d" % amount


func set_enemies(amount: int) -> void:
	enemy_amount = amount
	enemy_label.text = "%02d %d/%d x%d" % [current_stage, current_wave, total_waves, enemy_amount]


func set_stage(number: int, wave: int, total: int) -> void:
	current_stage = number
	current_wave = wave
	total_waves = total
	set_enemies(enemy_amount)


func flash_screen(tint: Color, duration: float) -> void:
	if flash_tween != null and flash_tween.is_running():
		flash_tween.kill()
	screen_flash.color = tint
	flash_tween = create_tween()
	flash_tween.tween_property(
		screen_flash, "color", Color(tint.r, tint.g, tint.b, 0.0), duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func play_potion_pickup(chest_world_position: Vector2, kind: String = "health") -> void:
	potion_effect_count += 1
	var destination := Vector2(448, 12) if kind == "mana" else Vector2(399, 12)
	_animate_potion(_world_to_screen(chest_world_position) - Vector2(11, 11), destination, 2.5, kind)
	flash_screen(Color(0.12, 0.52, 1.0, 0.16) if kind == "mana" else Color(1.0, 0.80, 0.32, 0.11), 0.35)


func play_potion_use(player_world_position: Vector2, kind: String = "health") -> void:
	potion_effect_count += 1
	var origin := Vector2(448, 12) if kind == "mana" else Vector2(399, 12)
	_animate_potion(origin, _world_to_screen(player_world_position) - Vector2(11, 11), 1.0, kind)
	flash_screen(Color(0.12, 0.48, 1.0, 0.22) if kind == "mana" else Color(0.16, 0.95, 0.34, 0.24), 0.48)


func _world_to_screen(world_position: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform() * world_position


func _animate_potion(start: Vector2, destination: Vector2, starting_scale: float, kind: String = "health") -> void:
	var flying_icon := _icon(ui, MANA_POTION if kind == "mana" else HEAL, start, Vector2(22, 22))
	flying_icon.pivot_offset = Vector2(11, 11)
	flying_icon.scale = Vector2.ONE * starting_scale
	var movement := create_tween().set_parallel(true)
	movement.tween_property(flying_icon, "position", destination, 0.68).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	movement.tween_property(flying_icon, "scale", Vector2.ONE * 1.2, 0.68)
	movement.tween_property(flying_icon, "modulate", Color(1, 1, 1, 0), 0.22).set_delay(0.46)
	movement.chain().tween_callback(flying_icon.queue_free)


func pulse_no_mana() -> void:
	if mana_pulse_tween != null and mana_pulse_tween.is_running():
		mana_pulse_tween.kill()
	mana_group.modulate = Color(1, 0.3, 0.35, 1)
	mana_pulse_tween = create_tween()
	mana_pulse_tween.tween_property(mana_group, "modulate", Color.WHITE, 0.45)


func show_victory(saved: bool = true, next_stage: bool = false, spell_reward: String = "", spell_id: String = "", player_world_position: Vector2 = Vector2.ZERO) -> void:
	center_overlay.visible = true
	center_overlay.color = Color(0.018, 0.014, 0.047, 0.73)
	center_panel.visible = true
	center_title.text = "DUNGEON CONCLUIDA!" if current_stage == 10 else "FASE %02d CONCLUIDA!" % current_stage
	center_title.add_theme_color_override("font_color", GOLD)
	center_description.text = "NOVA MAGIA: %s" % spell_reward.to_upper() if not spell_reward.is_empty() else "O CAMINHO PARA A PROXIMA SALA ESTA LIVRE"
	if not saved:
		center_description.text = "ERRO AO SALVAR O PROGRESSO"
	center_reward_icon.visible = true
	center_reward_icon.texture = SPELL_ICON if not spell_reward.is_empty() else COIN
	center_reward_icon.modulate = SPELL_BOOK.get_spell(spell_id).get("color", GOLD) if not spell_id.is_empty() else GOLD
	center_reward.text = "PODER DESBLOQUEADO!\n%s" % spell_reward.to_upper() if not spell_reward.is_empty() else "RECOMPENSA DE FASE\n+%d MOEDAS" % current_stage
	primary_button.text = "PROXIMA FASE" if next_stage else "CONCLUIR CAMPANHA"
	secondary_button.text = "MENU"
	primary_button.disabled = not saved
	reward_animating = saved and not spell_id.is_empty()
	if reward_animating:
		primary_button.disabled = true
		center_panel.visible = false
		_play_power_arrival(spell_id, player_world_position)
	else:
		_animate_panel_entrance()


func show_defeat() -> void:
	center_overlay.visible = true
	center_overlay.color = Color(0.11, 0.015, 0.025, 0.78)
	center_title.text = "O MAGO CAIU..."
	center_title.add_theme_color_override("font_color", Color("#ff8c99"))
	center_description.text = "A DUNGEON AINDA GUARDA SEUS SEGREDOS"
	center_reward_icon.visible = false
	center_reward.text = "FASE %02d  |  ONDA %d/%d\nLEVANTE-SE E TENTE NOVAMENTE" % [current_stage, current_wave, total_waves]
	primary_button.text = "TENTAR NOVAMENTE"
	primary_button.disabled = false
	secondary_button.text = "MENU"
	center_panel.visible = true
	reward_animating = false
	_animate_panel_entrance()


func _on_primary_pressed() -> void:
	if reward_animating or primary_button.disabled:
		return
	if primary_button.text == "TENTAR NOVAMENTE":
		retry_requested.emit()
	else:
		next_stage_requested.emit()


func _animate_panel_entrance() -> void:
	center_panel.pivot_offset = center_panel.size / 2.0
	center_panel.scale = Vector2(0.90, 0.90)
	center_panel.modulate.a = 0.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(center_panel, "scale", Vector2.ONE, 0.37).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(center_panel, "modulate:a", 1.0, 0.28)


func _play_power_arrival(spell_id: String, player_position: Vector2) -> void:
	var magic_color: Color = SPELL_BOOK.get_spell(spell_id).get("color", GOLD)
	var origin := Vector2(306, 120)
	var destination := _world_to_screen(player_position) - Vector2(22, 22)
	var heading := _label(ui, "NOVO PODER!", Vector2(188, 40), Vector2(264, 38), 23, magic_color)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_constant_override("outline_size", 5)
	heading.add_theme_color_override("font_outline_color", Color("#1a1025"))
	var halo := _rect(ui, origin - Vector2(18, 18), Vector2(88, 88), Color(magic_color.r, magic_color.g, magic_color.b, 0.23))
	halo.pivot_offset = halo.size / 2.0
	var icon := _icon(ui, SPELL_ICON, origin, Vector2(52, 52))
	icon.modulate = magic_color
	icon.pivot_offset = icon.size / 2.0
	icon.scale = Vector2(0.30, 0.30)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(icon, "scale", Vector2(2.25, 2.25), 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(icon, "rotation", 0.25, 0.48)
	tween.tween_property(halo, "scale", Vector2(1.65, 1.65), 0.48)
	tween.chain().tween_interval(0.32)
	tween.chain().set_parallel(true)
	tween.tween_property(icon, "position", destination, 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(icon, "scale", Vector2(0.40, 0.40), 0.75)
	tween.tween_property(icon, "rotation", TAU * 1.5, 0.75)
	tween.tween_property(halo, "position", destination - Vector2(18, 18), 0.75)
	tween.tween_property(halo, "modulate:a", 0.0, 0.75)
	tween.tween_property(heading, "modulate:a", 0.0, 0.75)
	tween.chain().tween_callback(func() -> void:
		_spawn_power_sparks(destination + Vector2(22, 22), magic_color)
		icon.queue_free()
		halo.queue_free()
		heading.queue_free()
		flash_screen(Color(magic_color.r, magic_color.g, magic_color.b, 0.33), 0.6)
		AUDIO.play_sfx("power_received")
		AUDIO.play_music("victory")
		reward_animating = false
		primary_button.disabled = false
		center_panel.visible = true
		_animate_panel_entrance()
	)


func _spawn_power_sparks(position: Vector2, color: Color) -> void:
	for i in range(12):
		var spark := _rect(ui, position, Vector2(5, 5), color)
		var angle := float(i) * TAU / 12.0
		var distance := 25.0 + float((i * 13) % 31)
		var tween := create_tween().set_parallel(true)
		tween.tween_property(spark, "position", position + Vector2.RIGHT.rotated(angle) * distance, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(spark, "modulate:a", 0.0, 0.45)
		tween.chain().tween_callback(spark.queue_free)


func _result_button(parent: Node, caption: String, location: Vector2, dimensions: Vector2) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = location
	button.size = dimensions
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_color_override("font_hover_color", GOLD)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#352749")
	normal.border_color = Color("#806582")
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(4)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#57416f")
	hover.border_color = GOLD
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("focus", hover)
	button.pressed.connect(func() -> void: AUDIO.play_sfx("menu_confirm"))
	parent.add_child(button)
	return button


func _skill_card_style(tint: Color, selected: bool, locked: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.17, 0.15, 0.27, 0.91) if selected else Color(0.09, 0.10, 0.17, 0.78)
	if locked:
		style.bg_color = Color(0.075, 0.08, 0.12, 0.64)
	style.border_color = tint if selected else (Color(0.20, 0.21, 0.29, 0.72) if locked else tint.darkened(0.47))
	style.set_border_width_all(2 if selected else 1)
	style.set_corner_radius_all(4)
	return style


func _skill_key_badge(parent: Control, key_name: String, tint: Color) -> Label:
	var badge := Panel.new()
	badge.position = Vector2(3, 3)
	badge.size = Vector2(16, 16)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.09, 0.19, 0.94)
	style.border_color = tint.darkened(0.28)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	badge.add_theme_stylebox_override("panel", style)
	parent.add_child(badge)
	var key_label := _label(badge, key_name, Vector2.ZERO, badge.size, 11, CREAM)
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return key_label


func _potion_key_hint(key_name: String, location: Vector2, text_color: Color) -> void:
	# Tecla sobreposta ao rodape do icone, sem ocupar mais espaco na HUD.
	var badge := Panel.new()
	badge.position = location
	badge.size = Vector2(15, 14)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.09, 0.19, 0.94)
	style.border_color = Color(0.67, 0.56, 0.78, 0.88)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	badge.add_theme_stylebox_override("panel", style)
	ui.add_child(badge)
	var key_label := _label(badge, key_name, Vector2.ZERO, badge.size, 10, text_color)
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _rect(parent: Node, position: Vector2, size: Vector2, color: Color) -> ColorRect:
	var rectangle := ColorRect.new()
	rectangle.position = position
	rectangle.size = size
	rectangle.color = color
	rectangle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rectangle)
	return rectangle


func _icon(parent: Node, texture: Texture2D, position: Vector2, size: Vector2) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.position = position
	icon.size = size
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_SCALE
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	return icon


func _label(parent: Node, content: String, position: Vector2, size: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = content
	label.position = position
	label.size = size
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
