# Lineage Grid — Agent Guide

The project is a **headless-first** Godot 4 tactics + genetics engine. Milestone 1 shipped combat and breeding. Milestone 2 adds a seeded run loop. Milestone 3 adds a playable client that renders `PlaySession` without putting Node or UI code in `core/`. Prefer changing `core/` and proving it with the CLI test suite. Do not add Node, scene, or UI dependencies to `core/`.

## Architecture

| Folder | Role |
| --- | --- |
| `core/` | 100% pure `RefCounted` GDScript. Board, units, knockback, intents, deck/AP/undo, genes, breeding, kinship, encounter generation, battle AI, run loop, play session. |
| `data/` | Card, bloodline, and enemy definitions. No scene/UI code. |
| `tests/` | Headless automated tests, seeded simulators, and a client smoke script. |
| `scenes/` | Playable Godot client. Reads `PlaySession` and never owns combat rules. |

Rules:

1. `core/` must not extend `Node`, load scenes, or touch UI.
2. All combat and breeding randomness goes through `SeededRng`. Do not call global `randi()` / `randf()`.
3. Keep battle state cloneable. Undo restores a start-of-turn `CombatSnapshot`.
4. Card, gene, mutation, defect, and enemy IDs live in `core/ids.gd`.
5. New mechanics need a failing-then-passing headless test in `tests/run_tests.gd`.

## Combat model

- 5×5 board. Tiles: `NONE`, `SPORE`, `ELECTRIFIED`, `PIT`, `WALL`.
- 3 player units, 6 gene-locked cards each, shared 18-card deck.
- Draw 5, spend 3 AP. Playing a card activates its owner.
- Pushing a unit into a wall or another unit deals +3 collision damage.
- Enemies telegraph target tiles/lanes before the player acts and still fire at those tiles after pushes/swaps.
- One undo per battle rewinds to the start of the current player turn.

## Starter bloodlines

- **Carapace** — Heavy Shell, Ram / Brace / Quake Step, Spiked Hull, Brittle Molt
- **Spore** — Mycelium Spread, Seed Pod / Detonate / Pull Tendril, Volatile Bloom, Auto-Rot
- **Volt** — Arc Relay, Blink Dash / Coil Shot / Polarity Swap, Overcharge, Short Circuit

Each bloodline also has three kit cards so every unit contributes a 6-card mini-deck.

## Genetics

`Breeding.breed(parent_a, parent_b, rng, offspring_id)` produces an offspring with:

- 3 cards from each parent
- 1 dominant core gene
- parent / grandparent / ancestor IDs
- a chance to lock a parent mutation
- an inbreeding defect roll when `Kinship.closely_related` is true

## Run loop

`RunState.start_run(seed)` begins a 5-encounter run:

- Squad HP carries between battles, then survivors rest for +5 HP
- A won battle can grant each survivor its bloodline signature mutation
- Fallen units are replaced by breeding two survivors when possible, otherwise by a fresh recruit
- Encounter depth raises enemy count, HP, and later attack damage
- Losing a battle, or wiping the squad, ends the run

## Coding conventions

- Strict static typing on every function, parameter, and variable.
- `project.godot` treats untyped declarations as errors and other GDScript warnings as errors.
- Use `Array[T]` and explicit casts when reading `Dictionary` or `Variant` values.
- Public core types use `class_name` and `extends RefCounted`.

## CLI

Install Godot 4.8+ and run from the repo root:

```bash
# Import / parse the whole project
godot --headless --path . --import

# Confirm the project loads with zero errors
godot --headless --path . --quit

# Full automated test suite
godot --headless --path . --script res://tests/run_tests.gd

# 100 seeded automated battles with win/loss/turn stats
godot --headless --path . --script res://tests/sim_runner.gd

# 40 seeded full runs with win/loss/battle stats
godot --headless --path . --script res://tests/run_sim_runner.gd

# Headless smoke of the playable client scene
godot --headless --path . --script res://tests/client_smoke.gd
```

Tests exit `0` on success and non-zero on failure. The sim runner fails on crashes, non-progress, or battles that exceed the turn/play caps.
