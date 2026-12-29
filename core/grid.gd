class_name Grid
extends RefCounted

const SIZE: int = 5

const DIRS4: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
]

const DIRS8: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
	Vector2i(1, 1),
	Vector2i(1, -1),
	Vector2i(-1, 1),
	Vector2i(-1, -1),
]


static func in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.y >= 0 and pos.x < SIZE and pos.y < SIZE


static func manhattan(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


static func chebyshev(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


static func sign_i(value: int) -> int:
	if value > 0:
		return 1
	if value < 0:
		return -1
	return 0


static func step_toward(from_pos: Vector2i, to_pos: Vector2i) -> Vector2i:
	var dx: int = to_pos.x - from_pos.x
	var dy: int = to_pos.y - from_pos.y
	if absi(dx) >= absi(dy):
		return Vector2i(sign_i(dx), 0)
	return Vector2i(0, sign_i(dy))


static func away_from(origin: Vector2i, subject: Vector2i) -> Vector2i:
	var dx: int = subject.x - origin.x
	var dy: int = subject.y - origin.y
	if dx == 0 and dy == 0:
		return Vector2i(0, -1)
	if absi(dx) >= absi(dy):
		return Vector2i(sign_i(dx), 0)
	return Vector2i(0, sign_i(dy))


static func is_straight_line(a: Vector2i, b: Vector2i) -> bool:
	var dx: int = b.x - a.x
	var dy: int = b.y - a.y
	if dx == 0 and dy == 0:
		return false
	return dx == 0 or dy == 0 or absi(dx) == absi(dy)


static func direction_between(a: Vector2i, b: Vector2i) -> Vector2i:
	return Vector2i(sign_i(b.x - a.x), sign_i(b.y - a.y))


static func tiles_on_line(start: Vector2i, direction: Vector2i, include_start: bool) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	var cursor: Vector2i = start
	if include_start and in_bounds(cursor):
		tiles.append(cursor)
	cursor += direction
	while in_bounds(cursor):
		tiles.append(cursor)
		cursor += direction
	return tiles


static func all_tiles() -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	var y: int = 0
	while y < SIZE:
		var x: int = 0
		while x < SIZE:
			tiles.append(Vector2i(x, y))
			x += 1
		y += 1
	return tiles
