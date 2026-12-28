class_name BreakableGallery
extends Node3D
## Pots, explosive pots and cracked boulders to break. They come back after a while.

const POT := preload("res://scenes/breakables/pot.tscn")
const BLAST_POT := preload("res://scenes/breakables/blast_pot.tscn")
const BOULDERS := preload("res://scenes/breakables/boulder_wall.tscn")

@export var pots := 5
@export var blast_pots := 3
@export var spacing := 1.6


func _ready() -> void:
	for i in pots:
		_add_dispenser(Vector3(i * spacing, 0.0, 0.0), _make_pot)
	for i in blast_pots:
		_add_dispenser(Vector3((pots + 1 + i) * spacing, 0.0, 0.0), BLAST_POT.instantiate)
	_add_dispenser(Vector3(-5.0, 0.0, 0.0), _make_boulders)


func _add_dispenser(spot: Vector3, make: Callable) -> void:
	var dispenser := Dispenser.new()
	dispenser.position = spot
	add_child(dispenser)
	dispenser.dispense(make)


func _make_pot() -> Node3D:
	var pot: Pot = POT.instantiate()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	pot.roll(rng)
	return pot


func _make_boulders() -> Node3D:
	var boulders: BoulderWall = BOULDERS.instantiate()
	boulders.ready.connect(func() -> void:
		boulders.build(randi())
		boulders.make_breakable())
	return boulders
