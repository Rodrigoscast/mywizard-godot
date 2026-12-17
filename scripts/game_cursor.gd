class_name GameCursor
extends RefCounted
## Cursor art is sourced from Laphkal's fantasy cursors pack.

const MENU_ARROW: Texture2D = preload("res://assets/ui/cursors/menu_arrow.png")
const MENU_HAND: Texture2D = preload("res://assets/ui/cursors/menu_hand.png")
const GAME_CROSSHAIR: Texture2D = preload("res://assets/ui/cursors/game_crosshair.png")


static func apply_menu() -> void:
	Input.set_custom_mouse_cursor(MENU_ARROW, Input.CURSOR_ARROW, Vector2(7, 5))
	Input.set_custom_mouse_cursor(MENU_HAND, Input.CURSOR_POINTING_HAND, Vector2(35, 5))


static func apply_game() -> void:
	Input.set_custom_mouse_cursor(GAME_CROSSHAIR, Input.CURSOR_ARROW, Vector2(23, 23))
	Input.set_custom_mouse_cursor(GAME_CROSSHAIR, Input.CURSOR_CROSS, Vector2(23, 23))
