class_name WizardPlayer
extends CharacterBody2D
## Movimento livre, mira com mouse e magia na direção do olhar.

signal health_changed(current: int, maximum: int)
signal mana_changed(current: int, maximum: int)
signal not_enough_mana
signal died
signal fireball_cast
signal spell_cast(id: String)
signal spell_selected(index: int)

const ANIMATIONS = preload("res://scripts/actor_animations.gd")
const AUDIO = preload("res://scripts/audio_events.gd")
const FIREBALL_SCENE = preload("res://scenes/fireball.tscn")
const SPELL_BOOK = preload("res://scripts/spell_book.gd")
const MAGIC_EFFECT = preload("res://scripts/magic_effect.gd")
const ARCANE_MISSILE = preload("res://scripts/wizard_missile.gd")
const WALK_SPEED := 116.0
const FIRE_COOLDOWN := 0.34
const MAX_HEALTH := 5
const MAX_MANA := 10.0
const FIREBALL_MANA_COST := 2.0
const MANA_REGEN_PER_SECOND := 1.2

@onready var visual: AnimatedSprite2D = $Visual

var health := MAX_HEALTH
var mana := MAX_MANA
var facing := "down"
var fire_cooldown := 0.0
var mana_warning_cooldown := 0.0
var hurt_timer := 0.0
var attack_timer := 0.0
var invulnerable_timer := 0.0
var footstep_timer := 0.0
var alive := true
var controls_enabled := true
var unlocked_spells: Array[String] = ["fireball"]
var selected_spell := 0
var spell_cooldowns := {}


func _ready() -> void:
	visual.sprite_frames = ANIMATIONS.make_frames(
		"res://assets/characters/mage/sheets", "mage", "walk"
	)
	visual.play("idle_down")
	visual.animation_finished.connect(_on_animation_finished)


func _physics_process(delta: float) -> void:
	if not alive:
		return
	if not controls_enabled:
		velocity = Vector2.ZERO
		_play("idle_" + facing)
		return
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	for id in spell_cooldowns:
		spell_cooldowns[id] = maxf(0.0, float(spell_cooldowns[id]) - delta)
	mana_warning_cooldown = maxf(0.0, mana_warning_cooldown - delta)
	if mana < MAX_MANA:
		var previous_mana := floori(mana)
		mana = minf(MAX_MANA, mana + MANA_REGEN_PER_SECOND * delta)
		if floori(mana) != previous_mana:
			mana_changed.emit(floori(mana), int(MAX_MANA))
	attack_timer = maxf(0.0, attack_timer - delta)
	hurt_timer = maxf(0.0, hurt_timer - delta)
	invulnerable_timer = maxf(0.0, invulnerable_timer - delta)

	var x_axis := int(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) \
		- int(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var y_axis := int(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) \
		- int(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	var move_direction := Vector2(x_axis, y_axis).normalized()
	velocity = move_direction * WALK_SPEED
	move_and_slide()
	footstep_timer = maxf(0.0, footstep_timer - delta)
	if move_direction != Vector2.ZERO and footstep_timer <= 0.0:
		footstep_timer = 0.34
		AUDIO.play_sfx("step_stone")

	if move_direction != Vector2.ZERO and attack_timer <= 0.0:
		face_direction(move_direction)

	for index in range(SPELL_BOOK.SPELLS.size()):
		if Input.is_physical_key_pressed(KEY_1 + index):
			select_spell(index)
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var mouse_target := get_global_mouse_position()
		cast_selected_spell((mouse_target - global_position).normalized(), mouse_target)
	elif Input.is_physical_key_pressed(KEY_SPACE):
		cast_selected_spell(facing_vector())

	if invulnerable_timer > 0.0:
		visual.modulate.a = 0.55 if int(invulnerable_timer * 12.0) % 2 == 0 else 1.0
	else:
		visual.modulate.a = 1.0

	if hurt_timer > 0.0:
		_play("hurt_" + facing)
	elif attack_timer > 0.0:
		_play("attack_" + facing)
	elif move_direction != Vector2.ZERO:
		_play("walk_" + facing)
	else:
		_play("idle_" + facing)


func cast_fireball(direction: Vector2) -> void:
	cast_spell("fireball", direction)


func configure_unlocked(completed_stage: int) -> void:
	unlocked_spells = SPELL_BOOK.unlocked_spell_ids(completed_stage)
	selected_spell = 0
	spell_selected.emit(selected_spell)


func select_spell(index: int) -> bool:
	if index < 0 or index >= unlocked_spells.size():
		return false
	if selected_spell != index:
		selected_spell = index
		spell_selected.emit(index)
	return true


func cast_selected_spell(direction: Vector2, target_position: Vector2 = Vector2.INF) -> bool:
	return cast_spell(unlocked_spells[selected_spell], direction, target_position)


func get_spell_cooldown(id: String) -> float:
	return fire_cooldown if id == "fireball" else float(spell_cooldowns.get(id, 0.0))


func clear_spell_cooldowns() -> void:
	fire_cooldown = 0.0
	spell_cooldowns.clear()


func cast_spell(id: String, direction: Vector2, target_position: Vector2 = Vector2.INF) -> bool:
	var spell: Dictionary = SPELL_BOOK.get_spell(id)
	if not alive or not unlocked_spells.has(id) or spell.is_empty() or get_spell_cooldown(id) > 0.0:
		return false
	var cost: float = spell["mana"]
	if mana + 0.001 < cost:
		if mana_warning_cooldown <= 0.0:
			mana_warning_cooldown = 1.4
			not_enough_mana.emit()
			AUDIO.play_sfx("mana_empty")
		return false
	if direction.length_squared() < 0.01:
		direction = facing_vector()
	direction = direction.normalized()
	face_direction(direction)
	mana = maxf(0.0, mana - cost)
	mana_changed.emit(floori(mana), int(MAX_MANA))
	if id == "fireball":
		fire_cooldown = float(spell["cooldown"])
	else:
		spell_cooldowns[id] = float(spell["cooldown"])
	attack_timer = 0.27
	match id:
		"fireball", "arcane_lance":
			var projectile = FIREBALL_SCENE.instantiate() if id == "fireball" else ARCANE_MISSILE.new()
			get_parent().add_child(projectile)
			projectile.global_position = global_position + direction * 18.0 + Vector2(0, -6)
			projectile.call("launch", direction)
		"frost_nova", "flame_pillar", "chain_lightning", "meteor":
			var effect := MAGIC_EFFECT.new()
			get_parent().add_child(effect)
			if id in ["flame_pillar", "meteor"]:
				# Mouse position is a precise spell target; navigation nodes are for enemies.
				# Stop a ground spell at the first wall/chest instead of jumping to a grid cell.
				effect.global_position = _ground_spell_target(direction, target_position)
			effect.start(id, global_position, direction)
	var cast_sounds := {
		"fireball": "fire_cast", "frost_nova": "ice_cast", "arcane_lance": "arcane_cast",
		"flame_pillar": "flame_cast", "chain_lightning": "lightning_cast", "meteor": "meteor_cast"
	}
	AUDIO.play_sfx(cast_sounds[id])
	fireball_cast.emit()
	spell_cast.emit(id)
	return true


func _ground_spell_target(direction: Vector2, target_position: Vector2) -> Vector2:
	var desired := global_position + direction * 145.0 if target_position == Vector2.INF else global_position + (target_position - global_position).limit_length(260.0)
	var query := PhysicsRayQueryParameters2D.create(global_position, desired, 1)
	var obstacle := get_world_2d().direct_space_state.intersect_ray(query)
	if not obstacle.is_empty():
		var wall_position: Vector2 = obstacle["position"]
		return wall_position - (desired - global_position).normalized() * 8.0
	return desired


func restore_mana(amount: float) -> bool:
	if not alive or mana >= MAX_MANA:
		return false
	mana = minf(MAX_MANA, mana + amount)
	mana_changed.emit(floori(mana), int(MAX_MANA))
	AUDIO.play_sfx("mana_use")
	return true


func face_direction(direction: Vector2) -> void:
	if absf(direction.x) > absf(direction.y):
		facing = "right" if direction.x > 0.0 else "left"
	else:
		facing = "down" if direction.y > 0.0 else "up"


func facing_vector() -> Vector2:
	match facing:
		"left":
			return Vector2.LEFT
		"right":
			return Vector2.RIGHT
		"up":
			return Vector2.UP
	return Vector2.DOWN


func take_damage(amount: int) -> void:
	if not alive or invulnerable_timer > 0.0:
		return
	health = maxi(0, health - amount)
	health_changed.emit(health, MAX_HEALTH)
	AUDIO.play_sfx("player_hurt")
	if health == 0:
		alive = false
		velocity = Vector2.ZERO
		visual.modulate.a = 1.0
		visual.play("death_" + facing)
		died.emit()
	else:
		hurt_timer = 0.28
		invulnerable_timer = 1.0
		visual.play("hurt_" + facing)


func heal(amount: int) -> bool:
	if not alive or health == MAX_HEALTH:
		return false
	health = mini(MAX_HEALTH, health + amount)
	health_changed.emit(health, MAX_HEALTH)
	AUDIO.play_sfx("heal")
	return true


func is_alive() -> bool:
	return alive


func _play(animation_name: String) -> void:
	if visual.animation != animation_name:
		visual.play(animation_name)


func _on_animation_finished() -> void:
	if not alive and visual.animation.begins_with("death_"):
		visual.stop()
