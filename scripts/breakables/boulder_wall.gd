class_name BoulderWall
extends Breakable
## A pile of cracked boulders that hides the way to a secret room.
## The cracks light up when it can be broken.

const CRACK_COLOR := Color(1.0, 0.72, 0.25)

var _cracks: MeshInstance3D
var _light: OmniLight3D


func _ready() -> void:
	super()
	health.enabled = false


func build(seed_number: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_number
	# Row by row: how high, how far to each side, how many, and how big.
	for row: Array in [[0.45, 1.95, 4, 1.45], [1.35, 1.6, 4, 1.3], [2.35, 1.35, 3, 1.4], [3.35, 0.9, 2, 1.45]]:
		for i in row[2]:
			var x := lerpf(-row[1], row[1], float(i) / (row[2] - 1))
			_add_rock(rng, Vector3(x, row[0], 0.45 - row[0] * 0.1), row[3])
	# What rolled down.
	for i in 6:
		_add_rock(rng, Vector3(rng.randf_range(-2.9, 2.9), 0.1, rng.randf_range(1.3, 2.1)), rng.randf_range(0.25, 0.6))
	_cracks = MeshInstance3D.new()
	_cracks.mesh = _build_cracks(rng)
	_cracks.hide()
	visual.add_child(_cracks)
	_light = OmniLight3D.new()
	_light.light_color = CRACK_COLOR
	_light.light_energy = 0.0
	_light.omni_range = 4.0
	_light.position = Vector3(0.0, 1.5, 1.7)
	add_child(_light)


func _add_rock(rng: RandomNumberGenerator, spot: Vector3, size: float) -> void:
	var rock := MeshInstance3D.new()
	rock.mesh = NatureShapes.get_mesh(NatureShapes.Kind.ROCK, rng.randi())
	rock.position = spot + Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.15, 0.15), rng.randf_range(-0.15, 0.15)) * size
	rock.scale = Vector3(rng.randf_range(0.85, 1.2), rng.randf_range(0.7, 1.0), rng.randf_range(0.8, 1.05)) * size
	rock.rotation = Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.6, 0.6))
	visual.add_child(rock)


## From now on hits count.
func make_breakable() -> void:
	health.enabled = true
	_cracks.show()
	create_tween().tween_property(_light, "light_energy", 0.8, 0.6)


## A few jagged lines that run over the front.
func _build_cracks(rng: RandomNumberGenerator) -> ArrayMesh:
	var shape := ShapeBuilder.new()
	for i in 4:
		var spot := Vector3(rng.randf_range(-0.5, 0.5), 1.6 + rng.randf_range(-0.4, 0.4), 1.35)
		var angle := TAU * i / 4.0 + rng.randf_range(-0.4, 0.4)
		for step in 4:
			var next := spot + Vector3(cos(angle), sin(angle), 0.0) * rng.randf_range(0.3, 0.5)
			next.z = 1.5 - next.y * 0.12
			shape.add_stick(spot, next, 0.05 - step * 0.01, 0.04 - step * 0.01, CRACK_COLOR, 4)
			spot = next
			angle += rng.randf_range(-0.7, 0.7)
	return shape.build(2.0)


func _break() -> void:
	Sounds.play_at(Sounds.EXPLOSION, self, 0.8)
	_throw_shards(18, 0.5, Vector3(0.0, 1.5, 0.9), 2.6)
	Shockwave.spawn(self, 3.5, CRACK_COLOR)
	FollowCamera.shake_near(self, global_position, 0.8, 24.0)
	queue_free()
