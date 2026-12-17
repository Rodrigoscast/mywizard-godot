class_name PotionChest
extends Node2D
## Primeiro tesouro da dungeon: uma poção de cura (uma abertura por partida).

const CLOSED: Texture2D = preload("res://assets/environment/dungeon/props/chests/tile_0090.png")
const OPEN: Texture2D = preload("res://assets/environment/dungeon/props/chests/tile_0092.png")
const PROMPT_PANEL: Texture2D = preload("res://assets/ui/larchrow/NineSlice/panel_dark_48x48.png")
const INTERACTION_RADIUS := 34.0

var opened := false
var reward_type := "health"
var sprite: Sprite2D
var interaction_prompt: NinePatchRect
var prompt_label: Label


func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.texture = CLOSED
	sprite.scale = Vector2(2, 2)
	add_child(sprite)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(23, 18)
	collider.shape = shape
	body.add_child(collider)
	add_child(body)
	interaction_prompt = NinePatchRect.new()
	interaction_prompt.texture = PROMPT_PANEL
	interaction_prompt.patch_margin_left = 6
	interaction_prompt.patch_margin_top = 6
	interaction_prompt.patch_margin_right = 6
	interaction_prompt.patch_margin_bottom = 6
	interaction_prompt.position = Vector2(-58, -48)
	interaction_prompt.size = Vector2(116, 27)
	interaction_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interaction_prompt.visible = false
	add_child(interaction_prompt)
	prompt_label = Label.new()
	prompt_label.text = "[E] ABRIR BAÚ"
	prompt_label.position = Vector2(4, 2)
	prompt_label.size = Vector2(108, 23)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 12)
	prompt_label.add_theme_color_override("font_color", Color("#ffe0a3"))
	prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interaction_prompt.add_child(prompt_label)
	set_reward("health")


func set_reward(kind: String) -> void:
	reward_type = "mana" if kind == "mana" else "health"
	if sprite != null:
		sprite.modulate = Color("#a5c8ff") if reward_type == "mana" else Color.WHITE
	if prompt_label != null:
		prompt_label.text = "[E] BAU DE MANA" if reward_type == "mana" else "[E] ABRIR BAU"


func is_near(player_position: Vector2) -> bool:
	return global_position.distance_to(player_position) <= INTERACTION_RADIUS


func set_interaction_prompt(show_prompt: bool) -> void:
	interaction_prompt.visible = show_prompt and not opened


func open() -> bool:
	if opened:
		return false
	opened = true
	sprite.texture = OPEN
	interaction_prompt.visible = false
	return true
