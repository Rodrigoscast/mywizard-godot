extends Node2D
## Area damage, persistent fire, chain lightning and telegraphed meteor.

const AUDIO = preload("res://scripts/audio_events.gd")
const FROST: Texture2D = preload("res://assets/spells/ice/frost_nova_32x32_sheet.png")
const FLAME: Texture2D = preload("res://assets/spells/fire/flame_pillar_32x32_sheet.png")
const STORM: Texture2D = preload("res://assets/spells/lightning/lightning_strike_32x32_sheet.png")
const METEOR: Texture2D = preload("res://assets/spells/arcane/void_collapse_32x32_sheet.png")

var kind := ""
var elapsed := 0.0
var next_pulse := 0.0
var origin := Vector2.ZERO
var aim := Vector2.RIGHT
var targets_hit := 0
var lines: Array[Line2D] = []
var visual: AnimatedSprite2D

func start(spell_id: String, caster: Vector2, direction: Vector2) -> void:
	kind = spell_id
	origin = caster
	aim = direction.normalized() if direction.length_squared() > 0.01 else Vector2.RIGHT
	match kind:
		"frost_nova":
			global_position = caster
			_show(FROST, 12, 3.8, true)
			_damage_near(global_position, 90.0, 2, 3.0)
			AUDIO.play_sfx("ice_shatter")
		"flame_pillar":
			_show(FLAME, 12, 2.5, true)
			_pulse_flame()
		"chain_lightning":
			global_position = caster
			_chain()
		"meteor":
			queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	match kind:
		"frost_nova":
			if elapsed >= 0.65:
				queue_free()
		"flame_pillar":
			if elapsed >= 4.8:
				queue_free()
			elif elapsed >= next_pulse:
				_pulse_flame()
		"chain_lightning":
			modulate.a = clampf(1.0 - elapsed / 0.38, 0.0, 1.0)
			if elapsed >= 0.4:
				queue_free()
		"meteor":
			if next_pulse == 0.0 and elapsed >= 0.8:
				next_pulse = 1.0
				_damage_near(global_position, 108.0, 5)
				_show(METEOR, 10, 4.5, false)
				AUDIO.play_sfx("meteor_impact")
			if elapsed >= 1.8:
				queue_free()
			queue_redraw()

func _draw() -> void:
	if kind == "flame_pillar":
		draw_circle(Vector2.ZERO, 65.0, Color(1.0, 0.26, 0.06, 0.075))
		draw_arc(Vector2.ZERO, 65.0, 0, TAU, 64, Color(1.0, 0.45, 0.14, 0.55), 2.0)
	elif kind == "frost_nova":
		draw_circle(Vector2.ZERO, 90.0, Color(0.27, 0.80, 1.0, 0.09))
	elif kind == "meteor" and next_pulse == 0.0:
		var color := Color(0.96, 0.38, 0.83, 0.25 + 0.25 * elapsed / 0.8)
		draw_circle(Vector2.ZERO, 108.0, color)
		draw_arc(Vector2.ZERO, 108.0, 0, TAU, 64, Color(1, 0.6, 0.85, 0.9), 2.0)

func _pulse_flame() -> void:
	next_pulse = elapsed + 0.95
	_damage_near(global_position, 65.0, 1)
	if elapsed < 0.01 or elapsed > 2.5:
		AUDIO.play_sfx("fire_impact")

func _damage_near(center: Vector2, radius: float, amount: int, freeze_seconds: float = 0.0) -> void:
	for body in get_tree().get_nodes_in_group("enemies"):
		if body is Node2D and not body.get("dead") and body.global_position.distance_to(center) <= radius:
			body.call("take_damage", amount)
			if freeze_seconds > 0.0 and body.has_method("apply_freeze"):
				body.call("apply_freeze", freeze_seconds)
			targets_hit += 1

func _chain() -> void:
	var current := origin
	var strike_position := origin + aim * 80.0
	var used := {}
	for step in range(4):
		var next: Node2D
		var best := 999999.0
		for body in get_tree().get_nodes_in_group("enemies"):
			if not body is Node2D or body.get("dead") or used.has(body.get_instance_id()):
				continue
			var distance := current.distance_to(body.global_position)
			if step == 0:
				if distance > 340.0 or (body.global_position - origin).normalized().dot(aim) < 0.65:
					continue
			elif distance > 146.0:
				continue
			var ray := PhysicsRayQueryParameters2D.create(current, body.global_position, 1)
			if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
				continue
			if distance < best:
				best = distance
				next = body
		if next == null:
			break
		if step == 0:
			strike_position = next.global_position
		var arc := Line2D.new()
		arc.width = 4.0 if step == 0 else 2.5
		arc.default_color = Color("#fff39d") if step == 0 else Color("#a0ccff")
		arc.add_point(to_local(current))
		var between := (current + next.global_position) * 0.5
		arc.add_point(to_local(between + Vector2(0, -7)))
		arc.add_point(to_local(next.global_position))
		add_child(arc)
		used[next.get_instance_id()] = true
		next.take_damage(3 if step == 0 else 2)
		current = next.global_position
		targets_hit += 1
	AUDIO.play_sfx("lightning_hit")
	_show(STORM, 10, 1.8, false)
	visual.global_position = strike_position

func _show(sheet: Texture2D, columns: int, scale_factor: float, looping: bool) -> void:
	visual = AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("magic")
	frames.set_animation_speed("magic", 12.0)
	frames.set_animation_loop("magic", looping)
	for index in range(columns):
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(index * 32, 0, 32, 32)
		frames.add_frame("magic", atlas)
	visual.sprite_frames = frames
	visual.scale = Vector2.ONE * scale_factor
	add_child(visual)
	visual.play("magic")
