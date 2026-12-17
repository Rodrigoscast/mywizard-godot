class_name EnemyUnit
extends CharacterBody2D
## Inimigo de especie fixa: a campanha modifica apenas quantidades e combinacoes.

signal defeated
signal provoked

const ANIMATIONS = preload("res://scripts/actor_animations.gd")
const AUDIO = preload("res://scripts/audio_events.gd")
const BOLT = preload("res://scripts/enemy_bolt.gd")
const FREEZE_AURA = preload("res://scripts/freeze_aura.gd")
const FROZEN_TINT := Color(0.39, 0.82, 1.0)
const HEALTH_FRAME: Texture2D = preload("res://assets/ui/larchrow/NineSlice/bar_frame_stone_64x16.png")
const HEALTH_FILL: Texture2D = preload("res://assets/ui/larchrow/NineSlice/bar_fill_green_64x16.png")

const STATS := {
	"goblin": {"health": 3, "speed": 78.0, "damage": 1, "range": 18.0, "cooldown": 0.9, "behavior": "hunter"},
	"spider": {"health": 1, "speed": 91.0, "damage": 1, "range": 16.0, "cooldown": 1.1, "behavior": "swarm"},
	"ghost": {"health": 2, "speed": 54.0, "damage": 1, "range": 245.0, "cooldown": 2.0, "behavior": "ranged"},
	"jack": {"health": 4, "speed": 41.0, "damage": 1, "range": 275.0, "cooldown": 2.5, "behavior": "ranged"},
	"demon": {"health": 6, "speed": 70.0, "damage": 2, "range": 19.0, "cooldown": 1.65, "behavior": "hunter"},
	"minotaur": {"health": 12, "speed": 64.0, "damage": 2, "range": 28.0, "cooldown": 1.7, "behavior": "boss"},
}

const ATTACK_AUDIO := {
	"goblin": "goblin_attack", "spider": "spider_attack", "ghost": "ghost_attack",
	"jack": "jack_attack", "demon": "demon_attack", "minotaur": "minotaur_attack",
}
const HURT_AUDIO := {
	"goblin": "goblin_hurt", "spider": "spider_hurt", "ghost": "ghost_hurt",
	"jack": "jack_hurt", "demon": "demon_hurt", "minotaur": "minotaur_hurt",
}
const DEATH_AUDIO := {
	"goblin": "goblin_death", "spider": "spider_death", "ghost": "ghost_death",
	"jack": "jack_death", "demon": "demon_death", "minotaur": "minotaur_death",
}

@export_enum("goblin", "spider", "ghost", "jack", "demon", "minotaur") var kind := "goblin"

var target: WizardPlayer
var navigator: DungeonRoom
var pack_id := -1
var health := 0
var max_health := 0
var dead := false
var facing := "down"
var attack_timer := 0.0
var damage_cooldown := 0.7
var hurt_timer := 0.0
var repath_timer := 0.0
var navigation_path := PackedVector2Array()
var navigation_index := 0
var last_target_position := Vector2.INF
var charge_cooldown := 2.5
var charge_time := 0.0
var charge_direction := Vector2.RIGHT
var freeze_timer := 0.0
var freeze_visual_active := false
var freeze_aura: Node2D
var enemy_visual: Node2D
var animated_visual: AnimatedSprite2D
var collision: CollisionShape2D
var hp_bar: Control
var hp_fill: Control


func _ready() -> void:
	if not STATS.has(kind):
		kind = "goblin"
	health = int(STATS[kind]["health"])
	max_health = health
	collision_layer = 4
	collision_mask = 1 | 4
	add_to_group("enemies")
	collision = CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 15.0 if kind == "minotaur" else 8.0
	collision.shape = shape
	add_child(collision)
	_make_visual()
	_make_health_bar()
	freeze_aura = FREEZE_AURA.new()
	freeze_aura.radius = 33.0 if kind == "minotaur" else 16.0
	freeze_aura.position.y = -20.0 if kind == "minotaur" else -7.0
	add_child(freeze_aura)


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
	damage_cooldown = maxf(0.0, damage_cooldown - delta)
	hurt_timer = maxf(0.0, hurt_timer - delta)
	attack_timer = maxf(0.0, attack_timer - delta)
	charge_cooldown = maxf(0.0, charge_cooldown - delta)
	var stats: Dictionary = STATS[kind]
	var to_target := target.global_position - global_position
	var distance := to_target.length()
	if distance > 950.0:
		velocity = Vector2.ZERO
		return
	var behavior: String = stats["behavior"]
	var can_shoot := behavior == "ranged" and distance < float(stats["range"]) and _line_of_sight()
	if can_shoot and damage_cooldown <= 0.0:
		_fire_bolt(to_target.normalized())
		damage_cooldown = float(stats["cooldown"])
		attack_timer = 0.36
		provoked.emit()
	if behavior == "boss" and charge_time > 0.0:
		charge_time -= delta
		velocity = charge_direction * float(stats["speed"]) * 3.1
	elif behavior == "boss" and charge_cooldown <= 0.0 and distance > 65.0 and distance < 260.0 and _line_of_sight():
		charge_cooldown = 4.5
		charge_time = 0.52
		charge_direction = to_target.normalized()
		velocity = charge_direction * float(stats["speed"]) * 3.1
		AUDIO.play_at("boss_charge", global_position, target.global_position)
		provoked.emit()
	elif can_shoot:
		velocity = Vector2.ZERO if distance > 106.0 else -to_target.normalized() * float(stats["speed"]) * 0.65
	elif distance > float(stats["range"]) * (0.70 if behavior == "ranged" else 1.0):
		var heading := _swarm_direction(delta) if behavior == "swarm" else _chase_direction(delta)
		velocity = heading * float(stats["speed"])
	else:
		velocity = Vector2.ZERO
	if velocity.length_squared() > 0.1:
		_update_facing(velocity)
	move_and_slide()
	if behavior != "ranged" and distance < float(stats["range"]) and damage_cooldown <= 0.0:
		damage_cooldown = float(stats["cooldown"])
		attack_timer = 0.28
		AUDIO.play_at(ATTACK_AUDIO[kind], global_position, target.global_position)
		provoked.emit()
		target.take_damage(int(stats["damage"]))
	_update_visual()


func apply_freeze(seconds: float) -> void:
	if dead or seconds <= 0.0:
		return
	freeze_timer = maxf(freeze_timer, seconds)
	velocity = Vector2.ZERO
	charge_time = 0.0
	attack_timer = 0.0
	_set_freeze_visual(true)


func _set_freeze_visual(frozen: bool) -> void:
	if freeze_visual_active == frozen:
		return
	freeze_visual_active = frozen
	freeze_aura.visible = frozen
	enemy_visual.modulate = FROZEN_TINT if frozen else Color.WHITE
	if animated_visual != null:
		if frozen:
			animated_visual.pause()
		else:
			animated_visual.play()


func _line_of_sight() -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, target.global_position, 1)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _chase_direction(delta: float) -> Vector2:
	if navigator == null:
		return (target.global_position - global_position).normalized()
	repath_timer -= delta
	if repath_timer <= 0.0 or last_target_position.distance_to(target.global_position) > 24.0:
		navigation_path = navigator.get_navigation_path(global_position, target.global_position)
		navigation_index = 1 if navigation_path.size() > 1 else 0
		last_target_position = target.global_position
		repath_timer = 0.45 if kind == "spider" else 0.32
	while navigation_index < navigation_path.size() and global_position.distance_to(navigation_path[navigation_index]) < 8.0:
		navigation_index += 1
	if navigation_index < navigation_path.size():
		return (navigation_path[navigation_index] - global_position).normalized()
	return (target.global_position - global_position).normalized()


func _swarm_direction(delta: float) -> Vector2:
	# O bando segue a rota A* ate o mago, mantendo coesao e evitando
	# empilhar todas as aranhas no mesmo ponto.
	var heading := _chase_direction(delta)
	var center := Vector2.ZERO
	var separation := Vector2.ZERO
	var neighbors := 0
	for actor in get_tree().get_nodes_in_group("enemies"):
		if actor == self or not actor is EnemyUnit:
			continue
		var other := actor as EnemyUnit
		if other.kind != "spider" or other.pack_id != pack_id or other.dead:
			continue
		var difference := other.global_position - global_position
		var distance := difference.length()
		if distance < 100.0:
			center += other.global_position
			neighbors += 1
			if distance > 0.1 and distance < 25.0:
				separation -= difference.normalized() * (1.0 - distance / 25.0)
	if neighbors > 0:
		var cohesion := (center / float(neighbors) - global_position).normalized()
		return (heading + cohesion * 0.14 + separation.limit_length(1.0) * 0.55).normalized()
	return heading


func _fire_bolt(aim: Vector2) -> void:
	var bolt := BOLT.new()
	get_parent().add_child(bolt)
	bolt.global_position = global_position + aim * 18.0 - Vector2(0, 4)
	bolt.launch(aim, Color("#ad86ff") if kind == "ghost" else Color("#ff9b38"), 170.0 if kind == "ghost" else 130.0)
	AUDIO.play_at(ATTACK_AUDIO[kind], global_position, target.global_position)


func take_damage(amount: int) -> void:
	if dead:
		return
	health = maxi(0, health - amount)
	hp_fill.size.x = 46.0 * float(health) / float(maxi(1, max_health))
	provoked.emit()
	if health <= 0:
		freeze_timer = 0.0
		_set_freeze_visual(false)
		dead = true
		velocity = Vector2.ZERO
		collision.set_deferred("disabled", true)
		hp_bar.hide()
		AUDIO.play_at(DEATH_AUDIO[kind], global_position, target.global_position if is_instance_valid(target) else global_position)
		defeated.emit()
		if animated_visual != null:
			animated_visual.play("death_" + facing)
			get_tree().create_timer(0.6).timeout.connect(queue_free)
		else:
			var fade := create_tween()
			fade.tween_property(enemy_visual, "modulate:a", 0.0, 0.45)
			fade.tween_callback(queue_free)
	else:
		hurt_timer = 0.24
		AUDIO.play_at(HURT_AUDIO[kind], global_position, target.global_position if is_instance_valid(target) else global_position)
		if animated_visual == null:
			enemy_visual.modulate = FROZEN_TINT if freeze_timer > 0.0 else Color(1.0, 0.5, 0.5)


func _make_visual() -> void:
	if kind == "goblin":
		animated_visual = AnimatedSprite2D.new()
		animated_visual.sprite_frames = ANIMATIONS.make_frames("res://assets/enemies/goblin/sheets", "goblin", "move")
		animated_visual.position.y = -7.0
		enemy_visual = animated_visual
		add_child(animated_visual)
		animated_visual.play("idle_down")
		return
	if kind == "jack":
		animated_visual = AnimatedSprite2D.new()
		var frames := SpriteFrames.new()
		frames.remove_animation("default")
		for direction in ["down", "up", "left", "right"]:
			for animation in ["idle", "walk", "attack", "hurt", "death"]:
				var anim_name: String = str(animation) + "_" + str(direction)
				frames.add_animation(anim_name)
				frames.set_animation_speed(anim_name, 9.0)
				frames.set_animation_loop(anim_name, animation in ["idle", "walk"])
				var texture := load("res://assets/enemies/jack_o_lantern/sheets/jack_o_lantern_attack_down.png") as Texture2D
				for i in range(8 if animation in ["walk", "attack"] else 2):
					var frame := AtlasTexture.new()
					frame.atlas = texture
					frame.region = Rect2(i * 32, 0, 32, 32)
					frames.add_frame(anim_name, frame)
		animated_visual.sprite_frames = frames
		animated_visual.position.y = -7.0
		enemy_visual = animated_visual
		add_child(animated_visual)
		animated_visual.play("idle_down")
		return
	var sprite := Sprite2D.new()
	var source := {
		"spider": "res://assets/enemies/placeholders_static/spider_0122.png",
		"ghost": "res://assets/enemies/placeholders_static/ghost_0121.png",
		"demon": "res://assets/enemies/placeholders_static/demon_0110.png",
		"minotaur": "res://assets/bosses/minotaur/minotaur_idle_right.png",
	}
	if kind == "minotaur":
		var atlas := AtlasTexture.new()
		atlas.atlas = load(source[kind])
		atlas.region = Rect2(0, 0, 192, 192)
		sprite.texture = atlas
		sprite.scale = Vector2(0.29, 0.29)
		sprite.position.y = -19.0
	else:
		sprite.texture = load(source[kind])
		sprite.scale = Vector2(1.6, 1.6)
		sprite.position.y = -7.0
	enemy_visual = sprite
	add_child(sprite)


func _update_facing(direction: Vector2) -> void:
	if absf(direction.x) > absf(direction.y):
		facing = "right" if direction.x > 0.0 else "left"
	else:
		facing = "down" if direction.y > 0.0 else "up"


func _update_visual() -> void:
	if animated_visual != null:
		var animation := "idle_" + facing
		if hurt_timer > 0.0:
			animation = "hurt_" + facing
		elif attack_timer > 0.0:
			animation = "attack_" + facing
		elif velocity.length_squared() > 1.0:
			animation = "walk_" + facing
		if animated_visual.animation != animation:
			animated_visual.play(animation)
	elif hurt_timer <= 0.0:
		enemy_visual.modulate = Color.WHITE


func _make_health_bar() -> void:
	hp_bar = Control.new()
	hp_bar.position = Vector2(-23, -52 if kind == "minotaur" else -29)
	hp_bar.size = Vector2(46, 11)
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hp_bar)
	var frame := NinePatchRect.new()
	frame.texture = HEALTH_FRAME
	frame.size = hp_bar.size
	frame.patch_margin_left = 6
	frame.patch_margin_right = 6
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bar.add_child(frame)
	hp_fill = Control.new()
	hp_fill.size = hp_bar.size
	hp_fill.clip_contents = true
	hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bar.add_child(hp_fill)
	var fill := NinePatchRect.new()
	fill.texture = HEALTH_FILL
	fill.size = hp_bar.size
	fill.patch_margin_left = 6
	fill.patch_margin_right = 6
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_fill.add_child(fill)
