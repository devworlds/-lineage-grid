class_name Breeding
extends RefCounted

const MUTATION_LOCK_CHANCE: float = 0.40


static func breed(parent_a: Unit, parent_b: Unit, rng: SeededRng, offspring_id: String) -> Unit:
	var dominant_from_a: bool = rng.chance(0.5)
	var dominant: Unit = parent_a if dominant_from_a else parent_b
	var other: Unit = parent_b if dominant_from_a else parent_a
	var child: Unit = Catalog.make_starter_unit(dominant.bloodline_id, offspring_id, Vector2i.ZERO)
	child.display_name = "%s Hybrid" % BloodlineCatalog.display_name(dominant.bloodline_id)
	child.core_gene = dominant.core_gene
	if child.core_gene == "":
		child.core_gene = other.core_gene
	child.card_ids = _inherit_cards(parent_a, parent_b, rng)
	child.parent_ids = [parent_a.id, parent_b.id]
	child.grandparent_ids = _unique_concat(parent_a.parent_ids, parent_b.parent_ids)
	child.ancestor_ids = _collect_ancestors(parent_a, parent_b)
	child.generation = maxi(parent_a.generation, parent_b.generation) + 1
	child.mutations = []
	child.defects = []
	_maybe_lock_mutation(child, parent_a, parent_b, rng)
	_maybe_apply_inbreeding(child, parent_a, parent_b, rng)
	Catalog.apply_defect_stats(child)
	child.hp = child.max_hp
	return child


static func _inherit_cards(parent_a: Unit, parent_b: Unit, rng: SeededRng) -> Array[String]:
	var from_a: Array[String] = _pick_cards(parent_a.card_ids, 3, rng)
	var from_b: Array[String] = _pick_cards(parent_b.card_ids, 3, rng)
	var inherited: Array[String] = []
	inherited.append_array(from_a)
	inherited.append_array(from_b)
	return inherited


static func _pick_cards(card_ids: Array[String], count: int, rng: SeededRng) -> Array[String]:
	var pool: Array[String] = card_ids.duplicate()
	rng.shuffle_strings(pool)
	var picked: Array[String] = []
	var i: int = 0
	while i < count and i < pool.size():
		picked.append(pool[i])
		i += 1
	while picked.size() < count and card_ids.size() > 0:
		picked.append(card_ids[picked.size() % card_ids.size()])
	return picked


static func _maybe_lock_mutation(child: Unit, parent_a: Unit, parent_b: Unit, rng: SeededRng) -> void:
	var pool: Array[String] = []
	for mutation_id: String in parent_a.mutations:
		if not pool.has(mutation_id):
			pool.append(mutation_id)
	for mutation_id: String in parent_b.mutations:
		if not pool.has(mutation_id):
			pool.append(mutation_id)
	if pool.is_empty():
		return
	if rng.chance(MUTATION_LOCK_CHANCE):
		var locked: String = pool[rng.pick_index(pool.size())]
		child.mutations.append(locked)


static func _maybe_apply_inbreeding(child: Unit, parent_a: Unit, parent_b: Unit, rng: SeededRng) -> void:
	if not Kinship.closely_related(parent_a, parent_b):
		return
	var chance: float = Kinship.inbreeding_chance(parent_a, parent_b)
	if not rng.chance(chance):
		return
	var defect_pool: Array[String] = []
	var defect_a: String = BloodlineCatalog.inbreeding_defect(parent_a.bloodline_id)
	var defect_b: String = BloodlineCatalog.inbreeding_defect(parent_b.bloodline_id)
	if defect_a != "":
		defect_pool.append(defect_a)
	if defect_b != "" and not defect_pool.has(defect_b):
		defect_pool.append(defect_b)
	for defect_id: String in parent_a.defects:
		if not defect_pool.has(defect_id):
			defect_pool.append(defect_id)
	for defect_id: String in parent_b.defects:
		if not defect_pool.has(defect_id):
			defect_pool.append(defect_id)
	if defect_pool.is_empty():
		return
	child.defects.append(defect_pool[rng.pick_index(defect_pool.size())])


static func _collect_ancestors(parent_a: Unit, parent_b: Unit) -> Array[String]:
	var ancestors: Array[String] = []
	_append_unique(ancestors, parent_a.id)
	_append_unique(ancestors, parent_b.id)
	for ancestor_id: String in parent_a.ancestor_ids:
		_append_unique(ancestors, ancestor_id)
	for ancestor_id: String in parent_b.ancestor_ids:
		_append_unique(ancestors, ancestor_id)
	for parent_id: String in parent_a.parent_ids:
		_append_unique(ancestors, parent_id)
	for parent_id: String in parent_b.parent_ids:
		_append_unique(ancestors, parent_id)
	return ancestors


static func _unique_concat(a: Array[String], b: Array[String]) -> Array[String]:
	var values: Array[String] = []
	for value: String in a:
		_append_unique(values, value)
	for value: String in b:
		_append_unique(values, value)
	return values


static func _append_unique(values: Array[String], value: String) -> void:
	if value == "":
		return
	if not values.has(value):
		values.append(value)
