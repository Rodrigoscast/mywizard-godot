extends Area2D
## Projétil com oito direções, dano por contato e explosão no impacto.

const AUDIO = preload("res://scripts/audio_events.gd")

const PROJECTILE_SHEET: Texture2D = preload(
	"res://assets/spells/fire/fireball_32x32_8dir_sheet.png"
)
const IMPACT_SHEET: Texture2D = preload(
	"res://assets/spells/fire/fire_burst_32x32_sheet.png"
)
const SPEED := 226.0
const LIFETIME := 1.65

@onready var visual: AnimatedSprite2D = $Visual

var direction := Vector2.RIGHT
var time_alive := 0.0
var exploded := false


func _ready() -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for row in range(8):
		var name := "dir_%d" % row
		frames.add_animation(name)
		frames.set_animation_speed(name, 12.0)
		frames.set_animation_loop(name, true)
		for column in range(8):
			var frame := AtlasTexture.new()
			frame.atlas = PROJECTILE_SHEET
			frame.region = Rect2(column * 32, row * 32, 32, 32)
			frames.add_frame(name, frame)
	visual.sprite_frames = frames
	body_entered.connect(_on_body_entered)


func launch(aim: Vector2) -> void:
	direction = aim.normalized() if aim.length_squared() > 0.01 else Vector2.RIGHT
	# A planilha do pack define: E, SE, S, SW, W, NW, N, NE.
	var direction_row := posmod(roundi(direction.angle() / (PI / 4.0)), 8)
	visual.play("dir_%d" % direction_row)


func _physics_process(delta: float) -> void:
	if exploded:
		return
	global_position += direction * SPEED * delta
	time_alive += delta
	if time_alive >= LIFETIME:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if exploded:
		return
	if body.is_in_group("enemies"):
		body.call("take_damage", 1)
		explode()
	elif body is StaticBody2D:
		explode()


func explode() -> void:
	if exploded:
		return
	exploded = true
	AUDIO.play_sfx("fire_impact")
	var impact := AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("explode")
	frames.set_animation_speed("explode", 12.0)
	frames.set_animation_loop("explode", false)
	for column in range(10):
		var frame := AtlasTexture.new()
		frame.atlas = IMPACT_SHEET
		frame.region = Rect2(column * 32, 0, 32, 32)
		frames.add_frame("explode", frame)
	impact.sprite_frames = frames
	get_parent().add_child(impact)
	impact.global_position = global_position
	impact.animation_finished.connect(impact.queue_free)
	impact.play("explode")
	queue_free()
