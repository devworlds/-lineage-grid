class_name Board
extends RefCounted

var tiles: Array[int] = []


func _init() -> void:
	clear()


func clear() -> void:
	tiles.clear()
	var i: int = 0
	while i < Grid.SIZE * Grid.SIZE:
		tiles.append(Ids.Tile.NONE)
		i += 1


func clone() -> Board:
	var copy: Board = Board.new()
	copy.tiles = tiles.duplicate()
	return copy


func index_of(pos: Vector2i) -> int:
	return pos.y * Grid.SIZE + pos.x


func get_tile(pos: Vector2i) -> int:
	if not Grid.in_bounds(pos):
		return Ids.Tile.WALL
	return tiles[index_of(pos)]


func set_tile(pos: Vector2i, tile: int) -> void:
	if not Grid.in_bounds(pos):
		return
	tiles[index_of(pos)] = tile


func is_wall(pos: Vector2i) -> bool:
	return get_tile(pos) == Ids.Tile.WALL


func is_walkable_tile(pos: Vector2i) -> bool:
	if not Grid.in_bounds(pos):
		return false
	return get_tile(pos) != Ids.Tile.WALL


func place_walls(walls: Array[Vector2i]) -> void:
	for wall: Vector2i in walls:
		if Grid.in_bounds(wall):
			set_tile(wall, Ids.Tile.WALL)


func infect_spore(pos: Vector2i) -> void:
	if not Grid.in_bounds(pos):
		return
	if get_tile(pos) == Ids.Tile.WALL:
		return
	set_tile(pos, Ids.Tile.SPORE)


func spore_tiles() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for pos: Vector2i in Grid.all_tiles():
		if get_tile(pos) == Ids.Tile.SPORE:
			found.append(pos)
	return found
