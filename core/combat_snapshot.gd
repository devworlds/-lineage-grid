class_name CombatSnapshot
extends RefCounted

var rng_state: int = 0
var rng_seed: int = 1
var board: Board = Board.new()
var units: Array[Unit] = []
var deck: Deck = Deck.new()
var intents: Array[Intent] = []
var ap: int = 3
var turn: int = 0
var undo_available: bool = true
var battle_over: bool = false
var player_won: bool = false
var player_turn_active: bool = false
