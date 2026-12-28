class_name RandomTools
extends RefCounted
## Random choices with a given number generator, so that a run can be repeated.


static func pick(rng: RandomNumberGenerator, choices: Array) -> Variant:
	return choices[rng.randi_range(0, choices.size() - 1)]


## Picks an entry by weight: one with weight 4 comes up twice as often as one with weight 2.
static func pick_weighted(rng: RandomNumberGenerator, entries: Array, key := "weight") -> Variant:
	var total := 0.0
	for entry: Variant in entries:
		total += entry[key]
	var roll := rng.randf() * total
	for entry: Variant in entries:
		roll -= entry[key]
		if roll <= 0.0:
			return entry
	return entries.back()


static func shuffle(rng: RandomNumberGenerator, list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swapped: Variant = list[i]
		list[i] = list[j]
		list[j] = swapped
