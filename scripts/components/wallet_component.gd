class_name WalletComponent
extends Component
## Holds gold. Gold pickups fly to anything with this component.

signal changed(gold: int)

var gold := 0
## Gold flies to its owner from this much further away.
var extra_reach := 0.0


func add(amount: int) -> void:
	gold += amount
	changed.emit(gold)


## Returns false, and takes nothing, if there is not enough gold.
func spend(amount: int) -> bool:
	if gold < amount:
		return false
	gold -= amount
	changed.emit(gold)
	return true
