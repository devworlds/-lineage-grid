class_name Intent
extends RefCounted

var enemy_id: String = ""
var kind: int = Ids.IntentKind.ATTACK_TILE
var origin: Vector2i = Vector2i.ZERO
var direction: Vector2i = Vector2i.ZERO
var target_tile: Vector2i = Vector2i.ZERO
var target_tiles: Array[Vector2i] = []
var damage: int = 0
var label: String = ""


func clone() -> Intent:
	var copy: Intent = Intent.new()
	copy.enemy_id = enemy_id
	copy.kind = kind
	copy.origin = origin
	copy.direction = direction
	copy.target_tile = target_tile
	copy.target_tiles = target_tiles.duplicate()
	copy.damage = damage
	copy.label = label
	return copy
