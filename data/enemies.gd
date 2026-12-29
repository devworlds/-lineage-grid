class_name EnemyCatalog
extends RefCounted

static func archetypes() -> Array[String]:
	var ids: Array[String] = [
		Ids.ENEMY_SKITTER,
		Ids.ENEMY_LANCER,
		Ids.ENEMY_CHARGER,
	]
	return ids


static func display_name(archetype_id: String) -> String:
	match archetype_id:
		Ids.ENEMY_SKITTER:
			return "Skitter"
		Ids.ENEMY_LANCER:
			return "Lancer"
		Ids.ENEMY_CHARGER:
			return "Charger"
		_:
			return archetype_id


static func max_hp(archetype_id: String) -> int:
	match archetype_id:
		Ids.ENEMY_SKITTER:
			return 7
		Ids.ENEMY_LANCER:
			return 6
		Ids.ENEMY_CHARGER:
			return 9
		_:
			return 6


static func attack_damage(archetype_id: String) -> int:
	match archetype_id:
		Ids.ENEMY_SKITTER:
			return 3
		Ids.ENEMY_LANCER:
			return 4
		Ids.ENEMY_CHARGER:
			return 4
		_:
			return 3


static func make_enemy(archetype_id: String, enemy_id: String, pos: Vector2i) -> Unit:
	return make_scaled_enemy(archetype_id, enemy_id, pos, 0)


static func make_scaled_enemy(archetype_id: String, enemy_id: String, pos: Vector2i, depth: int) -> Unit:
	var unit: Unit = Unit.new()
	unit.id = enemy_id
	unit.display_name = display_name(archetype_id)
	unit.team = Ids.Team.ENEMY
	unit.archetype_id = archetype_id
	unit.max_hp = max_hp(archetype_id) + maxi(0, depth)
	unit.hp = unit.max_hp
	unit.pos = pos
	unit.attack_damage = attack_damage(archetype_id)
	if depth >= 4:
		unit.attack_damage += 1
	unit.move_range = 1
	return unit
