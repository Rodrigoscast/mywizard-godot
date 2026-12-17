extends Area2D
## Strong piercing arcane projectile, independent from the basic fireball.

const AUDIO = preload("res://scripts/audio_events.gd")
const SHEET: Texture2D = preload("res://assets/spells/arcane/arcane_missile_32x32_8dir_sheet.png")
const IMPACT: Texture2D = preload("res://assets/spells/arcane/void_collapse_32x32_sheet.png")

var direction := Vector2.RIGHT
var elapsed := 0.0
var hit_ids := {}
var hits_left := 3
var damage := 3
var visual: AnimatedSprite2D

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 4
	monitoring = true
	var collider := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 7.0
	collider.shape = circle
	add_child(collider)
	visual = AnimatedSprite2D.new()
	visual.sprite_frames = _frames(SHEET, 8, 8, true)
	add_child(visual)
	body_entered.connect(_hit)

func launch(aim: Vector2) -> void:
	direction = aim.normalized() if aim.length_squared() > 0.01 else Vector2.RIGHT
	var row := posmod(roundi(direction.angle() / (PI / 4.0)), 8)
	visual.play("dir_%d" % row)

func _physics_process(delta: float) -> void:
	global_position += direction * 315.0 * delta
	elapsed += delta
	if elapsed >= 1.4:
		queue_free()

func _hit(body: Node2D) -> void:
	if body.is_in_group("enemies") and not hit_ids.has(body.get_instance_id()):
		hit_ids[body.get_instance_id()] = true
		body.call("take_damage", damage)
		hits_left -= 1
		if hits_left <= 0:
			_explode()
	elif body is StaticBody2D:
		_explode()

func _explode() -> void:
	if is_queued_for_deletion():
		return
	AUDIO.play_sfx("arcane_impact")
	var burst := AnimatedSprite2D.new()
	burst.sprite_frames = _frames(IMPACT, 10, 1, false)
	get_parent().add_child(burst)
	burst.global_position = global_position
	burst.animation_finished.connect(burst.queue_free)
	burst.play("dir_0")
	queue_free()

func _frames(sheet: Texture2D, columns: int, rows: int, looping: bool) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for row in range(rows):
		var name := "dir_%d" % row
		frames.add_animation(name)
		frames.set_animation_speed(name, 12.0)
		frames.set_animation_loop(name, looping)
		for column in range(columns):
			var frame := AtlasTexture.new()
			frame.atlas = sheet
			frame.region = Rect2(column * 32, row * 32, 32, 32)
			frames.add_frame(name, frame)
	return frames
