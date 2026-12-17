extends Node2D
## Contorno gelado e cristais azuis mostrados enquanto o inimigo esta paralisado.

var radius := 17.0
var elapsed := 0.0

func _ready() -> void:
	z_index = 1
	hide()

func _process(delta: float) -> void:
	if visible:
		elapsed += delta
		queue_redraw()

func _draw() -> void:
	var shimmer := 0.82 + 0.18 * sin(elapsed * 6.0)
	draw_circle(Vector2.ZERO, radius * 0.8, Color(0.13, 0.65, 1.0, 0.16))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(0.28, 0.84, 1.0, 0.85 * shimmer), 2.0)
	for i in range(6):
		var angle := TAU * float(i) / 6.0 + 0.15
		var normal := Vector2.RIGHT.rotated(angle)
		var tangent := normal.orthogonal()
		var base := normal * (radius - 3.0)
		var tip := normal * (radius + (8.0 if i % 2 == 0 else 5.0))
		var points := PackedVector2Array([base + tangent * 3.5, tip, base - tangent * 3.5])
		draw_colored_polygon(points, Color(0.42, 0.91, 1.0, 0.7 * shimmer))
		draw_line(base, tip, Color(0.85, 0.97, 1.0, 0.85), 1.0)
