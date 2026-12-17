extends Control
## Main menu. Continue resumes at the next stage, or replays the last
## completed stage while the next one has not yet been built.

const DUNGEON = preload("res://scripts/dungeon_room.gd")
const PROGRESS = preload("res://scripts/game_progress.gd")
const CURSORS = preload("res://scripts/game_cursor.gd")
const AUDIO = preload("res://scripts/audio_events.gd")
const SPELLBOOK: Texture2D = preload("res://assets/items/icons/spellbook.png")
const STAGE_SCENES := [
	"res://scenes/stage_01.tscn", "res://scenes/stage_02.tscn",
	"res://scenes/stage_03.tscn", "res://scenes/stage_04.tscn",
	"res://scenes/stage_05.tscn", "res://scenes/stage_06.tscn",
	"res://scenes/stage_07.tscn", "res://scenes/stage_08.tscn",
	"res://scenes/stage_09.tscn", "res://scenes/stage_10.tscn",
]

const GOLD := Color("#ecd09a")
const SOFT_GOLD := Color("#bda77f")
const PALE := Color("#f6ebd9")

@export var save_path_override := ""

var continue_button: Button
var new_game_button: Button
var progress_label: Label
var status_label: Label


func _ready() -> void:
	CURSORS.apply_menu()
	AUDIO.play_music("menu")
	_build_backdrop()
	_build_menu()
	refresh_continue()
	new_game_button.grab_focus()


func refresh_continue() -> void:
	var cleared := PROGRESS.get_last_completed(_save_path())
	continue_button.disabled = cleared == 0
	if cleared == 0:
		progress_label.text = "NENHUM PROGRESSO SALVO"
	elif cleared >= STAGE_SCENES.size():
		progress_label.text = "CAMPANHA CONCLUIDA  -  REJOGAR 10" 
	else:
		progress_label.text = "FASE %02d CONCLUIDA  -  CONTINUAR" % cleared


func get_continue_stage() -> int:
	var cleared := PROGRESS.get_last_completed(_save_path())
	return mini(cleared + 1, STAGE_SCENES.size())


func _on_new_game() -> void:
	AUDIO.play_sfx("menu_confirm")
	if not PROGRESS.reset_progress(_save_path()):
		status_label.text = "NAO FOI POSSIVEL CRIAR O SAVE"
		return
	_start_stage(1)


func _on_continue() -> void:
	if PROGRESS.get_last_completed(_save_path()) <= 0:
		AUDIO.play_sfx("menu_denied")
		return
	AUDIO.play_sfx("menu_confirm")
	_start_stage(get_continue_stage())


func _start_stage(stage_number: int) -> void:
	if stage_number < 1 or stage_number > STAGE_SCENES.size():
		return
	var error := get_tree().change_scene_to_file(STAGE_SCENES[stage_number - 1])
	if error != OK:
		status_label.text = "FALHA AO ABRIR A FASE"


func _save_path() -> String:
	return save_path_override if not save_path_override.is_empty() else PROGRESS.SAVE_FILE


func _build_backdrop() -> void:
	var room := DUNGEON.new() as Node2D
	room.position = Vector2(0, 48)
	room.modulate = Color(0.52, 0.43, 0.63)
	add_child(room)

	var shade := _rect(self, Vector2.ZERO, Vector2(640, 448), Color(0.025, 0.019, 0.055, 0.79))
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect(self, Vector2(0, 0), Vector2(640, 6), Color(0.38, 0.25, 0.51, 0.85))
	_rect(self, Vector2(0, 442), Vector2(640, 6), Color(0.38, 0.25, 0.51, 0.85))


func _build_menu() -> void:
	var sigil := TextureRect.new()
	sigil.texture = SPELLBOOK
	sigil.position = Vector2(299, 21)
	sigil.size = Vector2(42, 42)
	sigil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sigil.stretch_mode = TextureRect.STRETCH_SCALE
	sigil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sigil)

	_rect(self, Vector2(136, 119), Vector2(368, 1), Color(0.63, 0.44, 0.68, 0.7))
	var title := _label("MYWIZARD", Vector2(0, 66), Vector2(640, 62), 39, GOLD)
	title.add_theme_constant_override("outline_size", 3)
	title.add_theme_color_override("font_outline_color", Color("#110d27"))
	_label("A JORNADA DO MAGO", Vector2(0, 133), Vector2(640, 22), 12, Color("#d2b9e5"))

	var panel := Panel.new()
	panel.position = Vector2(163, 170)
	panel.size = Vector2(314, 216)
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_theme_stylebox_override("panel", _style(Color(0.075, 0.064, 0.13, 0.95), Color("#987453"), 2))
	add_child(panel)

	_rect(panel, Vector2(19, 14), Vector2(276, 1), Color(0.45, 0.37, 0.53, 0.9))
	new_game_button = _button("NOVO JOGO", Vector2(27, 32))
	panel.add_child(new_game_button)
	new_game_button.pressed.connect(_on_new_game)

	continue_button = _button("CONTINUAR", Vector2(27, 93))
	panel.add_child(continue_button)
	continue_button.pressed.connect(_on_continue)

	_rect(panel, Vector2(19, 154), Vector2(276, 1), Color(0.45, 0.37, 0.53, 0.9))
	progress_label = _label("", Vector2(11, 160), Vector2(292, 23), 10, SOFT_GOLD, panel)
	status_label = _label("", Vector2(11, 183), Vector2(292, 24), 10, Color("#ef9d9d"), panel)

	_label("ESC DURANTE A FASE: VOLTAR AO MENU", Vector2(0, 400), Vector2(640, 19), 10, Color("#bbaac3"))
	_label("CURSORES: LAPHKAL  |  MUSICA: JP SOUNDWORKS", Vector2(0, 422), Vector2(640, 17), 9, Color("#9284a2"))


func _button(caption: String, location: Vector2) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = location
	button.size = Vector2(260, 45)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_entered.connect(func() -> void:
		if not button.disabled:
			AUDIO.play_sfx("menu_hover")
	)
	button.focus_entered.connect(func() -> void:
		if not button.disabled:
			AUDIO.play_sfx("menu_hover")
	)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", PALE)
	button.add_theme_color_override("font_hover_color", GOLD)
	button.add_theme_color_override("font_focus_color", GOLD)
	button.add_theme_color_override("font_pressed_color", GOLD)
	button.add_theme_color_override("font_disabled_color", Color("#807686"))
	button.add_theme_stylebox_override("normal", _style(Color("#29203d"), Color("#83644e"), 1))
	button.add_theme_stylebox_override("hover", _style(Color("#4c315e"), Color("#edca91"), 2))
	button.add_theme_stylebox_override("pressed", _style(Color("#604071"), GOLD, 2))
	button.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0), Color("#d6b4f5"), 1))
	button.add_theme_stylebox_override("disabled", _style(Color("#231d2e"), Color("#514755"), 1))
	return button


func _style(background: Color, outline: Color, thickness: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = outline
	style.set_border_width_all(thickness)
	style.set_corner_radius_all(4)
	return style


func _label(content: String, location: Vector2, dimensions: Vector2, font_size: int, font_color: Color, parent: Node = self) -> Label:
	var label := Label.new()
	label.text = content
	label.position = location
	label.size = dimensions
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", font_color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _rect(parent: Node, location: Vector2, dimensions: Vector2, tint: Color) -> ColorRect:
	var rectangle := ColorRect.new()
	rectangle.position = location
	rectangle.size = dimensions
	rectangle.color = tint
	rectangle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rectangle)
	return rectangle
