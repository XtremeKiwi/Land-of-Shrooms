class_name FortuneDeck
extends Resource
## All cards of the fortune teller.

@export var fortunes: Array[Fortune] = []
## How often a card is a good one.
@export_range(0.0, 1.0) var luck := 0.6


## Draws a card that is not in the list of cards that were drawn before.
func draw(rng: RandomNumberGenerator, drawn: Array[Fortune]) -> Fortune:
	var is_good := rng.randf() < luck
	var choices := fortunes.filter(func(fortune: Fortune) -> bool:
		return fortune.is_good == is_good and fortune not in drawn)
	return RandomTools.pick_weighted(rng, choices.map(func(fortune: Fortune) -> Dictionary:
		return { "fortune": fortune, "weight": fortune.weight })).fortune
