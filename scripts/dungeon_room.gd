class_name DungeonRoom
extends Node2D
## Dungeon expandida com obstaculos e rotas A* por sala.

const ATLAS: Texture2D = preload("res://assets/environment/dungeon/tileset/atlas_packed.png")
const CELL := 16
@export_range(48, 100, 1) var columns := 52
@export_range(30, 70, 1) var rows := 34
const NAV_CELL := 8
const NAV_CLEARANCE := 16.0

var navigation_grid: AStarGrid2D
var navigation_blockers: Array[Rect2] = []


func _ready() -> void:
	# A muralha ocupa duas células: personagens e magias não podem sair da sala.
	var width := float(columns * CELL)
	var height := float(rows * CELL)
	_create_wall(Vector2(width * 0.5, 16), Vector2(width, 32))
	_create_wall(Vector2(width * 0.5, height - 16), Vector2(width, 32))
	_create_wall(Vector2(16, height * 0.5), Vector2(32, height - 64))
	_create_wall(Vector2(width - 16, height * 0.5), Vector2(32, height - 64))

	# Caixotes e estantes com colisão dão volume ao cenário.
	for pillar in _pillar_positions():
		_create_wall(Vector2(pillar.x * CELL + 8, pillar.y * CELL + 16), Vector2(15, 30))
	# Todos os baus participam do grafo para que os inimigos contornem cada um.
	for sibling in get_parent().get_children():
		if sibling is PotionChest:
			var chest := sibling as PotionChest
			navigation_blockers.append(Rect2(chest.position - Vector2(11.5, 9.0), Vector2(23.0, 18.0)))
	_build_navigation_grid()
	queue_redraw()


func _build_navigation_grid() -> void:
	navigation_grid = AStarGrid2D.new()
	navigation_grid.region = Rect2i(0, 0, columns * CELL / NAV_CELL, rows * CELL / NAV_CELL)
	navigation_grid.cell_size = Vector2(NAV_CELL, NAV_CELL)
	navigation_grid.offset = Vector2(NAV_CELL, NAV_CELL) * 0.5
	navigation_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation_grid.update()
	for y in range(navigation_grid.region.size.y):
		for x in range(navigation_grid.region.size.x):
			var cell := Vector2i(x, y)
			var center := Vector2(x * NAV_CELL + NAV_CELL * 0.5, y * NAV_CELL + NAV_CELL * 0.5)
			for obstacle in navigation_blockers:
				if obstacle.grow(NAV_CLEARANCE).has_point(center):
					navigation_grid.set_point_solid(cell)
					break


func get_navigation_path(from_position: Vector2, to_position: Vector2) -> PackedVector2Array:
	if navigation_grid == null:
		return PackedVector2Array()
	var start_cell := _nearest_walkable_cell(from_position)
	var end_cell := _nearest_walkable_cell(to_position)
	if start_cell.x < 0 or end_cell.x < 0:
		return PackedVector2Array()
	return navigation_grid.get_point_path(start_cell, end_cell)


func nearest_spawn_point(position_hint: Vector2) -> Vector2:
	# Encaixa inimigos na grade com folga para colisoes de chefes e paredes.
	var safe_cell := _nearest_walkable_cell(position_hint)
	if safe_cell.x < 0:
		return Vector2(columns * CELL * 0.5, rows * CELL * 0.5)
	return navigation_grid.get_point_position(safe_cell)


func _nearest_walkable_cell(world_position: Vector2) -> Vector2i:
	var requested := Vector2i(floori(world_position.x / NAV_CELL), floori(world_position.y / NAV_CELL))
	if navigation_grid.is_in_boundsv(requested) and not navigation_grid.is_point_solid(requested):
		return requested
	# Quando o alvo encosta numa parede, procure o ponto livre mais proximo.
	var closest := Vector2i(-1, -1)
	var best_distance := INF
	for radius in range(1, 6):
		for y in range(requested.y - radius, requested.y + radius + 1):
			for x in range(requested.x - radius, requested.x + radius + 1):
				var candidate := Vector2i(x, y)
				if not navigation_grid.is_in_boundsv(candidate) or navigation_grid.is_point_solid(candidate):
					continue
				var distance := Vector2(candidate * NAV_CELL).distance_squared_to(world_position)
				if distance < best_distance:
					best_distance = distance
					closest = candidate
		if closest.x >= 0:
			return closest
	return closest


func _pillar_positions() -> Array[Vector2i]:
	# Uma so lista dirige colisao e desenho, evitando obstaculos invisiveis.
	var result: Array[Vector2i] = []
	for column in [8, 31]:
		for row in [8, 16]:
			result.append(Vector2i(column, row))
	if columns >= 58:
		for row in [9, 20]:
			result.append(Vector2i(columns - 11, row))
	if rows >= 40:
		for column in [17, 39]:
			result.append(Vector2i(column, rows - 11))
	return result


func _draw() -> void:
	for y in range(rows):
		for x in range(columns):
			var tile := 48
			if y == 0:
				tile = 28
			elif y == 1:
				tile = 14
			elif y == rows - 2:
				tile = 40
			elif y == rows - 1:
				tile = 28
			elif x == 0 or x == columns - 1:
				tile = 28
			elif x == 1 or x == columns - 2:
				tile = 14
			elif (x * 7 + y * 13) % 23 == 0:
				tile = 49
			elif (x * 17 + y * 3) % 31 == 0:
				tile = 51
			_draw_tile(tile, x, y)

	# Arcos decorativos e porta de saída ao fundo (acesso às próximas salas no futuro).
	for x in [3, 4, columns - 5, columns - 4]:
		_draw_tile(57, x, 2)
	_draw_tile(45, columns / 2 - 1, 1)
	_draw_tile(47, columns / 2, 1)
	for x in [5, 12, columns - 13, columns - 6]:
		_draw_tile(29, x, 1)
	for x in [7, columns - 8]:
		_draw_tile(32, x, 2)

	# Estantes nas laterais e runas/estilhaços no chão.
	for pillar in _pillar_positions():
		_draw_tile(75, pillar.x, pillar.y)
		_draw_tile(63, pillar.x, pillar.y + 1)
	for tile_pos in [
		Vector2i(13, 5), Vector2i(26, 5), Vector2i(5, 12),
		Vector2i(columns - 8, 12), Vector2i(13, rows - 7), Vector2i(26, rows - 7)
	]:
		_draw_tile(51, tile_pos.x, tile_pos.y)
	for tile_pos in [
		Vector2i(15, 12), Vector2i(24, 12), Vector2i(20, 18)
	]:
		_draw_tile(42, tile_pos.x, tile_pos.y)


func _draw_tile(tile_id: int, x: int, y: int) -> void:
	var atlas_x := (tile_id % 12) * CELL
	var atlas_y := int(tile_id / 12) * CELL
	draw_texture_rect_region(
		ATLAS,
		Rect2(x * CELL, y * CELL, CELL, CELL),
		Rect2(atlas_x, atlas_y, CELL, CELL)
	)


func _create_wall(center: Vector2, size: Vector2) -> void:
	navigation_blockers.append(Rect2(center - size * 0.5, size))
	var wall := StaticBody2D.new()
	wall.position = center
	wall.collision_layer = 1
	wall.collision_mask = 0
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	collider.shape = shape
	wall.add_child(collider)
	add_child(wall)
