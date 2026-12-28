class_name Unit
extends RefCounted

var id: String = ""
var display_name: String = ""
var team: int = Ids.Team.PLAYER
var bloodline_id: String = ""
var archetype_id: String = ""
var hp: int = 1
var max_hp: int = 1
var shield: int = 0
var pos: Vector2i = Vector2i.ZERO
var alive: bool = true
var anchored: bool = false
var move_range: int = 2
var move_bonus: int = 0
var core_gene: String = ""
var mutations: Array[String] = []
var defects: Array[String] = []
var card_ids: Array[String] = []
var parent_ids: Array[String] = []
var grandparent_ids: Array[String] = []
var ancestor_ids: Array[String] = []
var generation: int = 0
var attack_damage: int = 0


func clone() -> Unit:
	var copy: Unit = Unit.new()
	copy.id = id
	copy.display_name = display_name
	copy.team = team
	copy.bloodline_id = bloodline_id
	copy.archetype_id = archetype_id
	copy.hp = hp
	copy.max_hp = max_hp
	copy.shield = shield
	copy.pos = pos
	copy.alive = alive
	copy.anchored = anchored
	copy.move_range = move_range
	copy.move_bonus = move_bonus
	copy.core_gene = core_gene
	copy.mutations = mutations.duplicate()
	copy.defects = defects.duplicate()
	copy.card_ids = card_ids.duplicate()
	copy.parent_ids = parent_ids.duplicate()
	copy.grandparent_ids = grandparent_ids.duplicate()
	copy.ancestor_ids = ancestor_ids.duplicate()
	copy.generation = generation
	copy.attack_damage = attack_damage
	return copy


func has_mutation(mutation_id: String) -> bool:
	return mutations.has(mutation_id)


func has_defect(defect_id: String) -> bool:
	return defects.has(defect_id)


func current_move_range() -> int:
	return move_range + move_bonus


func is_player() -> bool:
	return team == Ids.Team.PLAYER


func is_enemy() -> bool:
	return team == Ids.Team.ENEMY
