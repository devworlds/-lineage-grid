# Lineage Grid

Turn-based 5×5 tactical grid roguelike deckbuilder with breeding and inherited mutations. The repo ships a headless combat, genetics, and run-loop engine designed for fully agentic development.

## Requirements

- Godot 4.8+ (`godot` on `PATH`)

## Layout

- `core/` — pure `RefCounted` combat, board, deck, breeding, kinship, and run-loop logic
- `data/` — bloodline, card, and enemy definitions
- `tests/` — headless test suite and seeded battle simulator
- `scenes/` — placeholder main scene so the project opens in Godot 4

## Commands

```bash
# Parse / import the project
godot --headless --path . --import

# Open-check: load the project and quit
godot --headless --path . --quit

# Automated tests
godot --headless --path . --script res://tests/run_tests.gd

# 100 seeded balance battles
godot --headless --path . --script res://tests/sim_runner.gd

# 40 seeded full runs
godot --headless --path . --script res://tests/run_sim_runner.gd
```

See [AGENTS.md](AGENTS.md) for architecture rules and coding conventions.
