extends "res://scripts/enemy_unit.gd"
## Guardiao da quinta sala: carga em linha, runa explosiva e onda de choque.

const MARKER = preload("res://scripts/boss_attack_marker.gd")
const BOSS_MAX_HEALTH := 34

var attack_wait := 1.7
var pattern_index := 0
var attack_marker: Node2D
var dash_time := 0.0
var dash_direction := Vector2.RIGHT


func _ready() -> void:
	kind = "minotaur"
	super._ready()
	health = BOSS_MAX_HEALTH
	max_health = BOSS_MAX_HEALTH
	(collision.shape as CircleShape2D).radius = 22.0
	(enemy_visual as Sprite2D).scale = Vector2(0.49, 0.49)
	enemy_visual.position.y = -29.0
	freeze_aura.radius = 41.0
	freeze_aura.position.y = -29.0
	hp_bar.position = Vector2(-42, -83)
	hp_bar.scale = Vector2(1.83, 1.35)
	defeated.connect(_cleanup_marker)


func _physics_process(delta: float) -> void:
	if dead:
		velocity = Vector2.ZERO
		return
	freeze_timer = maxf(0.0, freeze_timer - delta)
	_set_freeze_visual(freeze_timer > 0.0)
	if freeze_timer > 0.0:
		velocity = Vector2.ZERO
		return
	if target == null or not is_instance_valid(target) or not target.is_alive():
		velocity = Vector2.ZERO
		return
	attack_wait = maxf(0.0, attack_wait - delta)
	hurt_timer = maxf(0.0, hurt_timer - delta)
	attack_timer = maxf(0.0, attack_timer - delta)
	var distance := global_position.distance_to(target.global_position)
	if dash_time > 0.0:
		dash_time -= delta
		velocity = dash_direction * 370.0
		move_and_slide()
		if global_position.distance_to(target.global_position) < 37.0:
			target.take_damage(2)
	elif attack_marker != null and is_instance_valid(attack_marker):
		velocity = Vector2.ZERO
	elif attack_wait <= 0.0 and distance <= 360.0:
		_begin_attack()
	else:
		velocity = _chase_direction(delta) * 58.0 if distance > 95.0 else Vector2.ZERO
		move_and_slide()
	if velocity.length_squared() > 0.1:
		_update_facing(velocity)
	_update_visual()


func apply_freeze(seconds: float) -> void:
	if dead or seconds <= 0.0:
		return
	super.apply_freeze(seconds)
	dash_time = 0.0
	if attack_marker != null and is_instance_valid(attack_marker):
		attack_marker.set_process(false)
		attack_marker.queue_free()
	attack_marker = null


func _begin_attack() -> void:
	var patterns := ["slam", "charge", "shockwave"]
	var chosen: String = patterns[pattern_index % patterns.size()]
	pattern_index += 1
	attack_wait = 3.3
	attack_timer = 0.95
	velocity = Vector2.ZERO
	var toward := (target.global_position - global_position).normalized()
	var origin := target.global_position if chosen == "slam" else global_position
	attack_marker = MARKER.new()
	get_parent().add_child(attack_marker)
	attack_marker.call("configure", chosen, origin, toward, target)
	attack_marker.connect("triggered", _on_attack_triggered)
	AUDIO.play_at("boss_warning", global_position, target.global_position)
	provoked.emit()


func _on_attack_triggered(pattern: String, direction: Vector2) -> void:
	if dead or freeze_timer > 0.0:
		return
	AUDIO.play_at("boss_impact", global_position, target.global_position)
	if pattern == "charge":
		dash_direction = direction
		dash_time = 0.65
		AUDIO.play_at("boss_charge", global_position, target.global_position)


func _cleanup_marker() -> void:
	if attack_marker != null and is_instance_valid(attack_marker):
		attack_marker.queue_free()
