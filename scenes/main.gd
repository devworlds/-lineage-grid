extends Node

## Placeholder entry scene so the project opens cleanly in Godot 4.
## Milestone 1 combat and genetics live in `core/` and are exercised headlessly.


func _ready() -> void:
	print("Lineage Grid — headless engine ready.")
	print("Run tests:    godot --headless --path . --script res://tests/run_tests.gd")
	print("Battle sim:   godot --headless --path . --script res://tests/sim_runner.gd")
	print("Run sim:      godot --headless --path . --script res://tests/run_sim_runner.gd")
