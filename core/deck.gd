class_name Deck
extends RefCounted

var draw_pile: Array[CardDef] = []
var discard_pile: Array[CardDef] = []
var hand: Array[CardDef] = []
var rng: SeededRng = SeededRng.new(1)


func setup(cards: Array[CardDef], p_rng: SeededRng) -> void:
	rng = p_rng
	draw_pile.clear()
	discard_pile.clear()
	hand.clear()
	for card: CardDef in cards:
		draw_pile.append(card.clone())
	shuffle_draw_pile()


func clone_into(p_rng: SeededRng) -> Deck:
	var copy: Deck = Deck.new()
	copy.rng = p_rng
	copy.draw_pile = _clone_cards(draw_pile)
	copy.discard_pile = _clone_cards(discard_pile)
	copy.hand = _clone_cards(hand)
	return copy


func _clone_cards(cards: Array[CardDef]) -> Array[CardDef]:
	var cloned: Array[CardDef] = []
	for card: CardDef in cards:
		cloned.append(card.clone())
	return cloned


func shuffle_draw_pile() -> void:
	var i: int = draw_pile.size() - 1
	while i > 0:
		var j: int = rng.randi_range(0, i)
		var tmp: CardDef = draw_pile[i]
		draw_pile[i] = draw_pile[j]
		draw_pile[j] = tmp
		i -= 1


func reshuffle_discard_into_draw() -> void:
	if discard_pile.is_empty():
		return
	for card: CardDef in discard_pile:
		draw_pile.append(card)
	discard_pile.clear()
	shuffle_draw_pile()


func draw(count: int) -> Array[CardDef]:
	var drawn: Array[CardDef] = []
	var n: int = 0
	while n < count:
		if draw_pile.is_empty():
			reshuffle_discard_into_draw()
		if draw_pile.is_empty():
			break
		var card: CardDef = draw_pile.pop_back()
		hand.append(card)
		drawn.append(card)
		n += 1
	return drawn


func discard_hand() -> void:
	for card: CardDef in hand:
		discard_pile.append(card)
	hand.clear()


func play_from_hand(hand_index: int) -> CardDef:
	var card: CardDef = hand[hand_index]
	hand.remove_at(hand_index)
	discard_pile.append(card)
	return card


func total_cards() -> int:
	return draw_pile.size() + discard_pile.size() + hand.size()
