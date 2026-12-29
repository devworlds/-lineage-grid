# Lineage Grid

Turn-based 5×5 tactical grid roguelike deckbuilder with breeding and inherited mutations. The repo ships a headless combat, genetics, and run-loop engine plus a playable Godot client.

## Requirements

- Godot 4.8+ (`godot` on `PATH`)

## Layout

- `core/` — pure `RefCounted` combat, board, deck, breeding, kinship, run-loop, and play-session logic
- `data/` — bloodline, card, and enemy definitions
- `tests/` — headless test suite, seeded simulators, and client smoke
- `scenes/` — playable Godot client for a full five-encounter run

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

# Playable client smoke
godot --headless --path . --script res://tests/client_smoke.gd
```

Open the project in Godot 4.8 and run the main scene to play a seeded run.


See [AGENTS.md](AGENTS.md) for architecture rules and coding conventions.
