class_name SlimeEnemy
extends CharacterBody2D
## Persegue o mago ao se aproximar e causa dano por contato.

signal defeated
signal provoked

const ANIMATIONS = preload("res://scripts/actor_animations.gd")
const AUDIO = preload("res://scripts/audio_events.gd")
const FREEZE_AURA = preload("res://scripts/freeze_aura.gd")
const FROZEN_TINT := Color(0.39, 0.82, 1.0)
const HEALTH_FRAME: Texture2D = preload("res://assets/ui/larchrow/NineSlice/bar_frame_stone_64x16.png")
const HEALTH_FILL: Texture2D = preload("res://assets/ui/larchrow/NineSlice/bar_fill_green_64x16.png")
const MOVE_SPEED := 49.0
const MAX_HEALTH := 3
const DETECTION_DISTANCE := 340.0
const CONTACT_DISTANCE := 18.0

@onready var visual: AnimatedSprite2D = $Visual
@onready var collision: CollisionShape2D = $CollisionShape2D

var target: WizardPlayer
var navigator: DungeonRoom
var navigation_path := PackedVector2Array()
var navigation_index := 0
var repath_timer := 0.0
var last_target_position := Vector2.INF
var health := MAX_HEALTH
var facing := "down"
var dead := false
var hurt_timer := 0.0
var attack_timer := 0.0
var damage_cooldown := 0.0
var freeze_timer := 0.0
var freeze_visual_active := false
var freeze_aura: Node2D
var hp_bar: Control
var hp_fill_clip: Control


func _ready() -> void:
	visual.sprite_frames = ANIMATIONS.make_frames(
		"res://assets/enemies/slime_green/sheets", "slime_green", "move"
	)
	visual.play("idle_down")
	visual.animation_finished.connect(_on_animation_finished)
	_make_health_bar()
	freeze_aura = FREEZE_AURA.new()
	freeze_aura.radius = 16.0
	freeze_aura.position.y = -5.0
	add_child(freeze_aura)


func _physics_process(delta: float) -> void:
	if dead:
		return
	freeze_timer = maxf(0.0, freeze_timer - delta)
	_set_freeze_visual(freeze_timer > 0.0)
	if freeze_timer > 0.0:
		velocity = Vector2.ZERO
		return
	damage_cooldown = maxf(0.0, damage_cooldown - delta)
	hurt_timer = maxf(0.0, hurt_timer - delta)
	attack_timer = maxf(0.0, attack_timer - delta)
	velocity = Vector2.ZERO

	if target != null and is_instance_valid(target) and target.is_alive():
		var to_player := target.global_position - global_position
		var distance := to_player.length()
		if distance < DETECTION_DISTANCE:
			var chase_direction := _chase_direction(delta)
			if absf(chase_direction.x) > absf(chase_direction.y):
				facing = "right" if chase_direction.x > 0.0 else "left"
			else:
				facing = "down" if chase_direction.y > 0.0 else "up"
			if distance > CONTACT_DISTANCE:
				velocity = chase_direction * MOVE_SPEED
			elif damage_cooldown <= 0.0:
				damage_cooldown = 1.1
				attack_timer = 0.35
				AUDIO.play_at("enemy_attack", global_position, target.global_position)
				provoked.emit()
				target.take_damage(1)

	move_and_slide()
	if hurt_timer > 0.0:
		_play("hurt_" + facing)
	elif attack_timer > 0.0:
		_play("attack_" + facing)
	elif velocity.length_squared() > 1.0:
		_play("walk_" + facing)
	else:
		_play("idle_" + facing)


func _chase_direction(delta: float) -> Vector2:
	if navigator == null:
		return (target.global_position - global_position).normalized()
	repath_timer -= delta
	if repath_timer <= 0.0 or last_target_position.distance_to(target.global_position) > 16.0:
		navigation_path = navigator.get_navigation_path(global_position, target.global_position)
		navigation_index = 1 if navigation_path.size() > 1 else 0
		last_target_position = target.global_position
		repath_timer = 0.28
	while navigation_index < navigation_path.size() and global_position.distance_to(navigation_path[navigation_index]) < 6.0:
		navigation_index += 1
	if navigation_index < navigation_path.size():
		return (navigation_path[navigation_index] - global_position).normalized()
	return (target.global_position - global_position).normalized()


func take_damage(amount: int) -> void:
	if dead:
		return
	health = maxi(0, health - amount)
	hp_fill_clip.size.x = 42.0 * float(health) / float(MAX_HEALTH)
	provoked.emit()
	if health <= 0:
		freeze_timer = 0.0
		_set_freeze_visual(false)
		AUDIO.play_at("enemy_death", global_position, target.global_position if is_instance_valid(target) else global_position)
		hp_bar.visible = false
		dead = true
		velocity = Vector2.ZERO
		collision.set_deferred("disabled", true)
		visual.play("death_" + facing)
		defeated.emit()
	else:
		AUDIO.play_at("enemy_hurt", global_position, target.global_position if is_instance_valid(target) else global_position)
		hurt_timer = 0.24
		visual.play("hurt_" + facing)


func apply_freeze(seconds: float) -> void:
	if dead or seconds <= 0.0:
		return
	freeze_timer = maxf(freeze_timer, seconds)
	velocity = Vector2.ZERO
	attack_timer = 0.0
	_set_freeze_visual(true)


func _set_freeze_visual(frozen: bool) -> void:
	if freeze_visual_active == frozen:
		return
	freeze_visual_active = frozen
	freeze_aura.visible = frozen
	visual.modulate = FROZEN_TINT if frozen else Color.WHITE
	if frozen:
		visual.pause()
	else:
		visual.play()


func _play(animation_name: String) -> void:
	if visual.animation != animation_name:
		visual.play(animation_name)


func _make_health_bar() -> void:
	hp_bar = Control.new()
	hp_bar.position = Vector2(-21, -29)
	hp_bar.size = Vector2(42, 11)
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hp_bar)

	var frame := NinePatchRect.new()
	frame.texture = HEALTH_FRAME
	frame.size = hp_bar.size
	frame.patch_margin_left = 6
	frame.patch_margin_right = 6
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bar.add_child(frame)

	hp_fill_clip = Control.new()
	hp_fill_clip.size = hp_bar.size
	hp_fill_clip.clip_contents = true
	hp_fill_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bar.add_child(hp_fill_clip)

	var fill := NinePatchRect.new()
	fill.texture = HEALTH_FILL
	fill.size = hp_bar.size
	fill.patch_margin_left = 6
	fill.patch_margin_right = 6
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_fill_clip.add_child(fill)


func _on_animation_finished() -> void:
	if dead and visual.animation.begins_with("death_"):
		queue_free()
