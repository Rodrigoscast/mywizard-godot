extends Node2D
## Sinaliza uma area perigosa antes do impacto. O jogador pode sair dela.

signal triggered(pattern: String, direction: Vector2)

const WARNING_TIME := 0.95
const IMPACT_TIME := 0.24
const CHARGE_DISTANCE := 265.0

var pattern := "slam"
var direction := Vector2.RIGHT
var victim: WizardPlayer
var elapsed := 0.0
var resolved := false


func configure(attack: String, where: Vector2, aim: Vector2, player: WizardPlayer) -> void:
	pattern = attack
	global_position = where
	direction = aim.normalized() if aim.length_squared() > 0.01 else Vector2.RIGHT
	victim = player
	z_index = 3
	queue_redraw()


func _process(delta: float) -> void:
	elapsed += delta
	if not resolved and elapsed >= WARNING_TIME:
		resolved = true
		if victim != null and is_instance_valid(victim) and victim.is_alive() and is_inside_danger(victim.global_position):
			victim.take_damage(2)
		triggered.emit(pattern, direction)
	if elapsed >= WARNING_TIME + IMPACT_TIME:
		queue_free()
	else:
		queue_redraw()


func is_inside_danger(world_position: Vector2) -> bool:
	var relative := world_position - global_position
	match pattern:
		"charge":
			var forward := relative.dot(direction)
			return forward >= -17.0 and forward <= CHARGE_DISTANCE and absf(relative.cross(direction)) < 25.0
		"slam":
			return relative.length() <= 75.0
		"shockwave":
			return relative.length() <= 120.0
	return false


func _draw() -> void:
	var ratio := minf(elapsed / WARNING_TIME, 1.0)
	var flashing := 0.12 * sin(elapsed * 13.0)
	var fill := Color(1.0, 0.21, 0.14, (0.21 + 0.31 * ratio + flashing) if not resolved else 0.72)
	var edge := Color(1.0, 0.76, 0.26, 0.75) if not resolved else Color(1.0, 0.92, 0.75, 1.0)
	match pattern:
		"charge":
			draw_set_transform(Vector2.ZERO, direction.angle())
			draw_rect(Rect2(0, -24, CHARGE_DISTANCE, 48), fill)
			draw_line(Vector2(0, -24), Vector2(CHARGE_DISTANCE, -24), edge, 2)
			draw_line(Vector2(0, 24), Vector2(CHARGE_DISTANCE, 24), edge, 2)
			draw_set_transform(Vector2.ZERO)
		"slam", "shockwave":
			var radius := 75.0 if pattern == "slam" else 120.0
			draw_circle(Vector2.ZERO, radius, fill)
			draw_arc(Vector2.ZERO, radius, 0, TAU, 64, edge, 3.0)
			draw_arc(Vector2.ZERO, radius * maxf(0.03, 1.0 - ratio), 0, TAU, 64, edge, 2.0)
