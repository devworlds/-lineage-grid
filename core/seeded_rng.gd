class_name SeededRng
extends RefCounted

var seed_value: int = 1
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(p_seed: int = 1) -> void:
	reseed(p_seed)


func reseed(p_seed: int) -> void:
	seed_value = p_seed
	_rng.seed = p_seed as int


func get_state() -> int:
	return int(_rng.state)


func set_state(p_state: int) -> void:
	_rng.state = p_state


func randi() -> int:
	return int(_rng.randi())


func randi_range(from_inclusive: int, to_inclusive: int) -> int:
	return _rng.randi_range(from_inclusive, to_inclusive)


func randf() -> float:
	return _rng.randf()


func chance(probability: float) -> bool:
	return _rng.randf() < probability


func pick_index(size: int) -> int:
	assert(size > 0)
	return _rng.randi_range(0, size - 1)


func shuffle_ints(values: Array[int]) -> void:
	var i: int = values.size() - 1
	while i > 0:
		var j: int = _rng.randi_range(0, i)
		var tmp: int = values[i]
		values[i] = values[j]
		values[j] = tmp
		i -= 1


func shuffle_strings(values: Array[String]) -> void:
	var i: int = values.size() - 1
	while i > 0:
		var j: int = _rng.randi_range(0, i)
		var tmp: String = values[i]
		values[i] = values[j]
		values[j] = tmp
		i -= 1
