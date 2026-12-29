class_name CardDef
extends RefCounted

var id: String = ""
var name: String = ""
var bloodline_id: String = ""
var owner_id: String = ""
var ap_cost: int = 1
var effect: String = ""
var target_kind: int = Ids.TargetKind.NONE
var range_tiles: int = 0
var description: String = ""


func clone() -> CardDef:
	var copy: CardDef = CardDef.new()
	copy.id = id
	copy.name = name
	copy.bloodline_id = bloodline_id
	copy.owner_id = owner_id
	copy.ap_cost = ap_cost
	copy.effect = effect
	copy.target_kind = target_kind
	copy.range_tiles = range_tiles
	copy.description = description
	return copy


func with_owner(p_owner_id: String) -> CardDef:
	var copy: CardDef = clone()
	copy.owner_id = p_owner_id
	return copy
