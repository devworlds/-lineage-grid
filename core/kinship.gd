class_name Kinship
extends RefCounted

const REL_NONE: String = "none"
const REL_PARENT_CHILD: String = "parent_child"
const REL_SIBLING: String = "sibling"
const REL_HALF_SIBLING: String = "half_sibling"
const REL_COUSIN: String = "cousin"
const REL_SHARED_ANCESTOR: String = "shared_ancestor"


static func shared_ids(a: Array[String], b: Array[String]) -> Array[String]:
	var shared: Array[String] = []
	for value: String in a:
		if b.has(value) and not shared.has(value):
			shared.append(value)
	return shared


static func relationship(a: Unit, b: Unit) -> String:
	if a.id == b.id:
		return REL_NONE
	if a.parent_ids.has(b.id) or b.parent_ids.has(a.id):
		return REL_PARENT_CHILD
	var shared_parents: Array[String] = shared_ids(a.parent_ids, b.parent_ids)
	if shared_parents.size() >= 2:
		return REL_SIBLING
	if shared_parents.size() == 1:
		return REL_HALF_SIBLING
	if shared_ids(a.grandparent_ids, b.grandparent_ids).size() > 0:
		return REL_COUSIN
	if shared_ids(a.ancestor_ids, b.ancestor_ids).size() > 0:
		return REL_SHARED_ANCESTOR
	if a.ancestor_ids.has(b.id) or b.ancestor_ids.has(a.id):
		return REL_SHARED_ANCESTOR
	return REL_NONE


static func closely_related(a: Unit, b: Unit) -> bool:
	var rel: String = relationship(a, b)
	return rel != REL_NONE


static func inbreeding_chance(a: Unit, b: Unit) -> float:
	match relationship(a, b):
		REL_PARENT_CHILD:
			return 0.80
		REL_SIBLING:
			return 0.60
		REL_HALF_SIBLING:
			return 0.40
		REL_COUSIN:
			return 0.25
		REL_SHARED_ANCESTOR:
			return 0.15
		_:
			return 0.0
