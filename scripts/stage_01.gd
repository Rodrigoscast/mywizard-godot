extends Node2D
## Campanha: dez fases, ondas e baus. Atributos pertencem as especies.

const SLIME_SCENE: PackedScene = preload("res://scenes/slime.tscn")
const ENEMY_UNIT = preload("res://scripts/enemy_unit.gd")
const GUARDIAN_BOSS = preload("res://scripts/guardian_boss.gd")
const PROGRESS = preload("res://scripts/game_progress.gd")
const CURSORS = preload("res://scripts/game_cursor.gd")
const AUDIO = preload("res://scripts/audio_events.gd")
const SPELL_BOOK = preload("res://scripts/spell_book.gd")

# Cada dicionario representa uma onda. Nenhum numero multiplica a vida ou o
# ataque das especies; fases mais avancadas oferecem combinacoes mais dificeis.
const WAVES := [
    [{"slime": 3}],
    [{"slime": 3, "goblin": 2}, {"slime": 3, "goblin": 3}],
    [{"slime": 3, "goblin": 2, "ghost": 1}, {"goblin": 3, "ghost": 2}],
    [{"spider": 6, "ghost": 1}, {"spider": 8, "goblin": 2, "ghost": 1}],
    [{"goblin": 4, "spider": 4, "ghost": 2}, {"goblin": 3, "jack": 2}, {"guardian": 1, "spider": 3}],
    [{"ghost": 3, "spider": 8}, {"jack": 2, "goblin": 5, "ghost": 2}, {"demon": 2, "spider": 6}],
    [{"demon": 2, "goblin": 6}, {"spider": 10, "jack": 2}, {"demon": 3, "ghost": 3, "spider": 5}],
    [{"goblin": 6, "ghost": 3, "demon": 2}, {"spider": 11, "jack": 3}, {"minotaur": 2, "ghost": 3}],
    [{"demon": 4, "ghost": 4}, {"spider": 13, "jack": 3}, {"demon": 5, "goblin": 7, "jack": 2}],
    [{"spider": 13, "ghost": 4, "goblin": 4}, {"demon": 5, "jack": 4, "spider": 8}, {"minotaur": 3, "ghost": 4, "demon": 3}],
]

const SPAWN_POINTS := [
    Vector2(164, 120), Vector2(480, 135), Vector2(185, 276),
    Vector2(705, 116), Vector2(100, 410), Vector2(702, 430),
    Vector2(433, 436), Vector2(110, 224), Vector2(746, 280),
    Vector2(556, 204), Vector2(315, 440), Vector2(590, 375),
    Vector2(220, 183), Vector2(381, 93), Vector2(737, 365),
]

@export_range(1, 10, 1) var stage_number := 1
@export var save_path_override := ""

@onready var player: WizardPlayer = $Player
@onready var chest: PotionChest = $Chest
@onready var hud: GameHud = $HUD
@onready var dungeon: DungeonRoom = $Dungeon

var chests: Array[PotionChest] = []
var enemies_left := 0
var potions := 0
var mana_potions := 0
var coins := 0
var cleared := false
var wave_count := 1
var active_wave := 0
var boss_count := 0
var wave_pending := false


func _ready() -> void:
    CURSORS.apply_game()
    AUDIO.play_music("dungeon")
    player.health_changed.connect(hud.set_life)
    player.mana_changed.connect(hud.set_mana)
    player.not_enough_mana.connect(hud.pulse_no_mana)
    player.died.connect(_on_player_died)
    hud.next_stage_requested.connect(_next_stage)
    hud.retry_requested.connect(_retry_stage)
    hud.menu_requested.connect(_return_to_menu)
    player.fireball_cast.connect(_start_combat_music)
    hud.set_life(player.health, WizardPlayer.MAX_HEALTH)
    hud.set_mana(floori(player.mana), int(WizardPlayer.MAX_MANA))
    var starting_save: String = save_path_override if not save_path_override.is_empty() else PROGRESS.SAVE_FILE
    var inventory: Dictionary = PROGRESS.get_potions(starting_save)
    potions = int(inventory["health"])
    mana_potions = int(inventory["mana"])
    hud.set_potions(potions)
    hud.set_mana_potions(mana_potions)
    player.configure_unlocked(PROGRESS.get_last_completed(starting_save))
    hud.set_spell_loadout(player.unlocked_spells, player.selected_spell)
    player.spell_selected.connect(func(index: int) -> void:
        hud.set_spell_loadout(player.unlocked_spells, index)
    )
    coins = PROGRESS.get_total_coins(starting_save)
    hud.set_coins(coins)
    for child in get_children():
        if child is PotionChest:
            chests.append(child)
    # Primeiro bau garante cura; o segundo da mana. Um terceiro alterna por fase.
    for i in range(chests.size()):
        if i == 1 or (i >= 2 and stage_number % 2 == 0):
            chests[i].set_reward("mana")
    wave_count = (WAVES[stage_number - 1] as Array).size()
    for wave in WAVES[stage_number - 1]:
        boss_count += int(wave.get("minotaur", 0))
        boss_count += int(wave.get("guardian", 0))
    _spawn_wave()


func has_archetype(archetype: String) -> bool:
    for wave in WAVES[stage_number - 1]:
        if wave.has(archetype):
            return true
    return false


func _spawn_wave() -> void:
    if cleared or not player.is_alive() or active_wave >= wave_count:
        return
    wave_pending = false
    active_wave += 1
    var wave: Dictionary = WAVES[stage_number - 1][active_wave - 1]
    enemies_left = 0
    for species in wave:
        enemies_left += int(wave[species])
    hud.set_stage(stage_number, active_wave, wave_count)
    hud.set_enemies(enemies_left)
    if active_wave > 1:
        AUDIO.play_sfx("wave_spawn")
        hud.flash_screen(Color(0.59, 0.24, 0.83, 0.18), 0.65)
        _start_combat_music()
    var index := 0
    var spider_count := 0
    var occupied_positions: Array[Vector2] = []
    var occupied_radii: Array[float] = []
    for species in wave:
        for j in range(int(wave[species])):
            var enemy: CharacterBody2D
            if species == "slime":
                enemy = SLIME_SCENE.instantiate() as SlimeEnemy
            elif species == "guardian":
                enemy = GUARDIAN_BOSS.new() as EnemyUnit
            else:
                var unit := ENEMY_UNIT.new() as EnemyUnit
                unit.kind = species
                if species == "spider":
                    unit.pack_id = int(spider_count / 4)
                enemy = unit
            enemy.set("target", player)
            enemy.set("navigator", dungeon)
            add_child(enemy)
            var spawn_radius := 23.0 if species == "guardian" else (15.0 if species == "minotaur" else 8.0)
            enemy.global_position = _separated_spawn_position(
                _spawn_position(index, species, spider_count), spawn_radius,
                occupied_positions, occupied_radii
            )
            occupied_positions.append(enemy.global_position)
            occupied_radii.append(spawn_radius)
            enemy.connect("defeated", _on_enemy_defeated)
            enemy.connect("provoked", _start_combat_music)
            index += 1
            if species == "spider":
                spider_count += 1


func _spawn_position(index: int, species: String, spider_index: int) -> Vector2:
    if stage_number == 1:
        return SPAWN_POINTS[index]
    # Espalhar os inimigos por toda a dungeon, inclusive as alas ampliadas.
    var scale := Vector2(float(dungeon.columns * DungeonRoom.CELL) / 832.0,
        float(dungeon.rows * DungeonRoom.CELL) / 544.0)
    var slot: int = (index * 7 + (active_wave - 1) * 4) % SPAWN_POINTS.size()
    var candidate: Vector2 = SPAWN_POINTS[slot] * scale
    if species == "spider":
        # Quatro aranhas chegam juntas e passam a perseguir em bando.
        var pack_index := int(spider_index / 4)
        var pack_slot: int = (pack_index * 7 + active_wave * 2 + stage_number) % SPAWN_POINTS.size()
        var offsets := [Vector2(-24, -22), Vector2(24, -22), Vector2(-24, 22), Vector2(24, 22)]
        candidate = SPAWN_POINTS[pack_slot] * scale + offsets[spider_index % 4]
    elif index >= SPAWN_POINTS.size():
        var ring := int(index / SPAWN_POINTS.size())
        candidate += Vector2(28.0 * ring, -25.0 * ring)
    var room_size := Vector2(dungeon.columns * DungeonRoom.CELL, dungeon.rows * DungeonRoom.CELL)
    candidate = candidate.clamp(Vector2(57, 57), room_size - Vector2(57, 57))
    if candidate.distance_to(player.global_position) < 130.0:
        var away := (candidate - player.global_position).normalized()
        if away.is_zero_approx():
            away = Vector2.RIGHT
        candidate = player.global_position + away * 130.0
    return dungeon.nearest_spawn_point(candidate)


func _separated_spawn_position(hint: Vector2, radius: float, positions: Array[Vector2], radii: Array[float]) -> Vector2:
    # Procura espaco livre ao redor do ponto escolhido; hordas conservam a
    # proximidade do grupo, mas nenhum monstro nasce dentro de outro.
    var room_size := Vector2(dungeon.columns * DungeonRoom.CELL, dungeon.rows * DungeonRoom.CELL)
    for distance in [0.0, 24.0, 40.0, 56.0, 80.0, 112.0, 144.0, 192.0]:
        for angle_index in range(12):
            var angle := float(angle_index) * TAU / 12.0
            var offset: Vector2 = Vector2.RIGHT.rotated(angle) * float(distance)
            var candidate := dungeon.nearest_spawn_point(
                (hint + offset).clamp(Vector2(55, 55), room_size - Vector2(55, 55))
            )
            if candidate.distance_to(player.global_position) < 75.0:
                continue
            var free := true
            for i in range(positions.size()):
                # Reserva folga para o primeiro passo dos inimigos apos nascer.
                if candidate.distance_to(positions[i]) < radius + radii[i] + 10.0:
                    free = false
                    break
            if free:
                return candidate
    return dungeon.nearest_spawn_point(hint)


func _process(_delta: float) -> void:
    hud.update_spell_cooldowns(player)
    for item in chests:
        item.set_interaction_prompt(not cleared and player.is_alive() and not item.opened and item.is_near(player.global_position))


func _unhandled_input(event: InputEvent) -> void:
    if not (event is InputEventKey):
        return
    var key_event := event as InputEventKey
    if not key_event.pressed or key_event.echo:
        return
    var key: int = key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
    match key:
        KEY_ESCAPE:
            _return_to_menu()
        KEY_E:
            _try_open_chest()
        KEY_Q:
            _try_use_potion()
        KEY_F:
            _try_use_mana_potion()
        KEY_R:
            _retry_stage()
        KEY_ENTER, KEY_KP_ENTER, KEY_N:
            if cleared and not hud.reward_animating:
                _next_stage()


func _next_stage() -> void:
    if not cleared or hud.reward_animating or hud.primary_button.disabled:
        return
    AUDIO.play_sfx("menu_confirm")
    if stage_number < WAVES.size():
        get_tree().change_scene_to_file("res://scenes/stage_%02d.tscn" % (stage_number + 1))
    else:
        _return_to_menu()


func _retry_stage() -> void:
    AUDIO.play_sfx("menu_confirm")
    get_tree().reload_current_scene()


func _return_to_menu() -> void:
    AUDIO.play_sfx("menu_confirm")
    get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _try_open_chest() -> void:
    if cleared or not player.is_alive():
        return
    var nearest: PotionChest
    var distance := INF
    for item in chests:
        if item.opened or not item.is_near(player.global_position):
            continue
        var how_far := item.global_position.distance_squared_to(player.global_position)
        if how_far < distance:
            nearest = item
            distance = how_far
    if nearest != null and nearest.open():
        AUDIO.play_sfx("chest_open")
        if nearest.reward_type == "mana":
            AUDIO.play_sfx("mana_pickup")
            mana_potions += 1
            hud.set_mana_potions(mana_potions)
            hud.play_potion_pickup(nearest.global_position, "mana")
        else:
            AUDIO.play_sfx("potion_pickup")
            potions += 1
            hud.set_potions(potions)
            hud.play_potion_pickup(nearest.global_position)


func _try_use_potion() -> void:
    if cleared or not player.is_alive() or potions == 0:
        return
    if player.heal(2):
        AUDIO.play_sfx("item_use")
        potions -= 1
        hud.set_potions(potions)
        hud.play_potion_use(player.global_position)


func _try_use_mana_potion() -> void:
    if cleared or not player.is_alive() or mana_potions == 0:
        return
    if player.restore_mana(6.0):
        mana_potions -= 1
        hud.set_mana_potions(mana_potions)
        hud.play_potion_use(player.global_position, "mana")


func _on_enemy_defeated() -> void:
    if cleared or not player.is_alive():
        return
    enemies_left = maxi(0, enemies_left - 1)
    hud.set_enemies(enemies_left)
    if enemies_left != 0:
        return
    if active_wave < wave_count:
        if not wave_pending:
            wave_pending = true
            get_tree().create_timer(1.4).timeout.connect(_spawn_wave)
        return
    cleared = true
    player.controls_enabled = false
    # Projeteis restantes nao podem transformar a vitoria em game over.
    player.invulnerable_timer = INF
    AUDIO.play_sfx("victory")
    coins += stage_number
    hud.set_coins(coins)
    var save_path: String = save_path_override if not save_path_override.is_empty() else PROGRESS.SAVE_FILE
    var newly_completed: bool = PROGRESS.get_last_completed(save_path) < stage_number
    var saved: bool = PROGRESS.record_victory(stage_number, save_path, potions, mana_potions)
    if saved:
        coins = PROGRESS.get_total_coins(save_path)
        hud.set_coins(coins)
    var reward: Dictionary = SPELL_BOOK.reward_for_stage(stage_number)
    var new_reward: bool = saved and newly_completed and not reward.is_empty()
    AUDIO.play_music("unlock" if new_reward else "victory")
    hud.show_victory(saved, stage_number < WAVES.size(), str(reward.get("name", "")) if new_reward else "", str(reward.get("id", "")) if new_reward else "", player.global_position)


func _start_combat_music() -> void:
    if not cleared and player.is_alive():
        AUDIO.play_music("battle")


func _on_player_died() -> void:
    AUDIO.stop_music()
    AUDIO.play_sfx("defeat")
    hud.show_defeat()
