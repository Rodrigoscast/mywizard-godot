extends Area2D
## Projetil inimigo: colide com a dungeon e com o mago.

var direction := Vector2.RIGHT
var speed := 155.0
var damage := 1
var lifetime := 2.7
var tint := Color(0.7, 0.4, 1.0)
var active := true


func _ready() -> void:
	collision_layer = 0
	collision_mask = 3
	monitoring = true
	var shape := CircleShape2D.new()
	shape.radius = 5.0
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)
	body_entered.connect(_on_body_entered)
	queue_redraw()


func launch(aim: Vector2, projectile_color: Color, projectile_speed: float = 155.0) -> void:
	direction = aim.normalized()
	tint = projectile_color
	speed = projectile_speed
	rotation = direction.angle()
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not active:
		return
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if not active:
		return
	if body is WizardPlayer:
		active = false
		body.take_damage(damage)
		queue_free()
	elif body is StaticBody2D:
		active = false
		queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 7.5, Color(tint.r, tint.g, tint.b, 0.25))
	draw_circle(Vector2.ZERO, 4.2, tint)
	draw_line(Vector2(-12, 0), Vector2(-4, 0), Color(tint.r, tint.g, tint.b, 0.45), 3.0)
