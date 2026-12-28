class_name CaveShapes
extends RefCounted
## Builds the meshes for everything that stands, lies, grows or hangs in a cave.
## NatureShapes calls these and keeps the results, see there.
## In all colors here, a lower alpha means that it shines.

const Kind := NatureShapes.Kind

const STONES: Array[Color] = [Color(0.54, 0.55, 0.57), Color(0.49, 0.52, 0.55), Color(0.58, 0.54, 0.53), Color(0.49, 0.55, 0.53)]
const MOSSES: Array[Color] = [Color(0.3, 0.55, 0.26), Color(0.22, 0.5, 0.32), Color(0.42, 0.58, 0.22), Color(0.2, 0.46, 0.38)]
const CRYSTALS: Array[Color] = [Color(0.35, 0.85, 0.95, 0.62), Color(0.72, 0.5, 1.0, 0.62), Color(0.4, 0.95, 0.65, 0.62), Color(1.0, 0.6, 0.75, 0.62)]
const CAPS: Array[Color] = [Color(0.2, 0.58, 0.62), Color(0.56, 0.36, 0.7), Color(0.86, 0.52, 0.26), Color(0.74, 0.3, 0.42)]
const STEM := Color(0.82, 0.84, 0.8)
const GLOWS: Array[Color] = [Color(0.3, 0.92, 0.95, 0.3), Color(0.7, 0.52, 1.0, 0.3), Color(0.45, 1.0, 0.6, 0.3), Color(1.0, 0.68, 0.36, 0.3)]
const BONE := Color(0.84, 0.8, 0.7)
const ROOT := Color(0.4, 0.31, 0.25)


## Adds one kind to a shape. Returns false if it is not something from a cave.
static func add_to(shape: ShapeBuilder, kind: Kind, variant: int, rng: RandomNumberGenerator) -> bool:
	var stone := STONES[variant]
	var moss := MOSSES[variant]
	match kind:
		Kind.STALAGMITE: _stalagmite(shape, rng, stone, moss)
		Kind.ROCK_PILLAR: _rock_pillar(shape, rng, stone, moss)
		Kind.PILLAR_MOSS: _pillar_moss(shape, rng, moss)
		Kind.CRYSTAL_ROCK: _crystal_rock(shape, rng, stone, moss)
		Kind.CRYSTAL_SPIRES: _crystal_spires(shape, rng, CRYSTALS[variant], 7, 1.0)
		Kind.TIERED_MUSHROOM: _tiered_mushroom(shape, rng, CAPS[variant])
		Kind.ROOT_TANGLE: _root_tangle(shape, rng)
		Kind.ROOT_MOSS: _root_moss(shape, rng, moss)
		Kind.BOULDER: _boulder(shape, rng, stone, moss)
		Kind.SLAB: _slab(shape, rng, stone, moss)
		Kind.GEODE: _geode(shape, rng, stone, CRYSTALS[variant])
		Kind.SHELF_MUSHROOM: _shelf_mushroom(shape, rng, CAPS[variant])
		Kind.STONE_LOG: _stone_log(shape, stone, moss)
		Kind.CLIFF: _cliff(shape, rng, stone, moss)
		Kind.MOSS_TUFT: _moss_tuft(shape, rng, moss)
		Kind.LICHEN: _lichen(shape, rng, variant)
		Kind.CAVE_BELL: _cave_bell(shape, rng, GLOWS[(variant + 1) % 4])
		Kind.PUFFBALL: _puffballs(shape, rng)
		Kind.CAVE_FERN: _cave_fern(shape, moss)
		Kind.RUBBLE: _rubble(shape, rng, stone, moss)
		Kind.SPORE_STALKS: _spore_stalks(shape, rng, GLOWS[variant])
		Kind.CRYSTAL_SHARDS: _crystal_spires(shape, rng, CRYSTALS[variant], 5, 0.16)
		Kind.MOSS_CUSHION: _moss_cushion(shape, rng, moss)
		Kind.FOSSIL: _fossil(shape, rng, variant)
		Kind.LANTERN_MUSHROOM: _lantern_mushrooms(shape, rng, GLOWS[variant])
		Kind.HANGING_MOSS: _hanging_moss(shape, rng, moss)
		Kind.STALACTITE: _stalactites(shape, rng, stone, moss)
		Kind.HANGING_ROOTS: _hanging_roots(shape, rng, moss)
		Kind.GLOW_WORMS: _glow_worms(shape, rng, GLOWS[variant])
		_: return false
	return true


static func _out(angle: float) -> Vector3:
	return Vector3(sin(angle), 0.0, cos(angle))


# --- Tall things. They take the place of trees. ---

## A spire of dripstone in rings, with a few small ones around its foot.
static func _stalagmite(shape: ShapeBuilder, rng: RandomNumberGenerator, stone: Color, moss: Color) -> void:
	shape.top_color = moss
	var height := rng.randf_range(5.2, 7.4)
	var parts := 6
	for i in parts:
		var share := float(i) / parts
		var next := float(i + 1) / parts
		var bottom := lerpf(0.72, 0.08, pow(share, 0.75))
		var top := lerpf(0.72, 0.08, pow(next, 0.75)) * 0.82
		var lean := Vector3(sin(share * 3.0 + height) * 0.12, 0.0, cos(share * 2.6) * 0.1)
		shape.add(ShapeBuilder.cone(top, bottom, height / parts + 0.12, 9, 1),
			ShapeBuilder.at(lean + Vector3.UP * (share + 0.5 / parts) * height), stone.lightened(share * 0.16), 0.1)
	for i in 4:
		shape.add(ShapeBuilder.ball(7, 4), ShapeBuilder.at(_out(i * 1.7) * 0.6 + Vector3.UP * (0.1 + i * 0.22), Vector3(0.36, 0.18, 0.36)), moss.darkened(rng.randf() * 0.15), 0.25)
	for i in 5:
		var spot := _out(TAU * i / 5.0 + rng.randf()) * rng.randf_range(0.7, 1.0)
		var small := rng.randf_range(0.6, 1.7)
		shape.add(ShapeBuilder.cone(0.03, 0.26, small + 0.4, 7, 2), ShapeBuilder.at(spot + Vector3.UP * (small / 2.0 - 0.2)), stone.darkened(0.06), 0.1)


## Stacked rocks that carry the ceiling: wide at the foot and at the top.
static func _rock_pillar(shape: ShapeBuilder, rng: RandomNumberGenerator, stone: Color, moss: Color) -> void:
	shape.top_color = moss
	var heights: Array[float] = [-0.4, 1.1, 2.9, 4.8, 6.6, 8.4, 10.2, 12.0]
	for i in heights.size():
		var share := i / float(heights.size() - 1)
		var width := lerpf(0.72, 1.7, pow(absf(share - 0.42) / 0.58, 1.8))
		var turn := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(width * rng.randf_range(0.9, 1.1), 1.35, width))
		shape.add(ShapeBuilder.ball(8, 5), Transform3D(turn, Vector3(rng.randf_range(-0.08, 0.08), heights[i], rng.randf_range(-0.08, 0.08))),
			stone.darkened(rng.randf() * 0.14), 0.22)


## Hangs around a pillar and in long beards from its top.
static func _pillar_moss(shape: ShapeBuilder, rng: RandomNumberGenerator, moss: Color) -> void:
	for i in 5:
		var out := _out(TAU * i / 5.0 + rng.randf()) * 0.62
		shape.add(ShapeBuilder.ball(7, 4), ShapeBuilder.at(out + Vector3.UP * rng.randf_range(0.5, 3.0), Vector3(0.42, 0.26, 0.42)), moss.darkened(rng.randf() * 0.15), 0.25)
	for i in 14:
		var out := _out(TAU * i / 14.0) * rng.randf_range(0.95, 1.35)
		var top := out + Vector3.UP * rng.randf_range(8.2, 9.6)
		shape.add_stick(top, top + out * 0.05 + Vector3.DOWN * rng.randf_range(1.2, 3.0), 0.14, 0.02, moss.lightened(rng.randf() * 0.15), 5)


static func _crystal_rock(shape: ShapeBuilder, rng: RandomNumberGenerator, stone: Color, moss: Color) -> void:
	shape.top_color = moss
	for i in 7:
		var out := _out(TAU * i / 7.0 + rng.randf() * 0.4) * (0.55 if i else 0.0)
		var size := rng.randf_range(0.42, 0.62)
		shape.add(ShapeBuilder.ball(7, 5), ShapeBuilder.at(out + Vector3.UP * 0.12, Vector3(size, size * 0.9, size)), stone.darkened(rng.randf() * 0.12), 0.25)


## Six-sided crystals that lean away from each other. The size is that of the whole group.
static func _crystal_spires(shape: ShapeBuilder, rng: RandomNumberGenerator, color: Color, count: int, size: float) -> void:
	for i in count:
		var out := _out(TAU * i / maxi(count - 1, 1) + rng.randf() * 0.5) * (0.0 if i == 0 else 1.0)
		var tall := (rng.randf_range(4.4, 5.6) if i == 0 else rng.randf_range(1.5, 3.4)) * size
		var wide := tall * rng.randf_range(0.075, 0.1) + 0.03 * size
		var foot := out * 0.34 * size
		var way := (Vector3.UP + out * rng.randf_range(0.2, 0.55)).normalized()
		var turn := Basis(Quaternion(Vector3.UP, way)) * Basis(Vector3.UP, rng.randf() * TAU)
		var shade := color.lightened(rng.randf() * 0.18)
		shape.add(ShapeBuilder.cone(wide, wide * 0.78, tall, 6, 0), Transform3D(turn, foot + way * tall / 2.0), shade)
		shape.add(ShapeBuilder.cone(0.0, wide, wide * 2.2, 6, 0), Transform3D(turn, foot + way * (tall + wide * 1.1)), shade.lightened(0.15))


## A tall mushroom with one cap above the other.
static func _tiered_mushroom(shape: ShapeBuilder, rng: RandomNumberGenerator, color: Color) -> void:
	shape.add(ShapeBuilder.cone(0.2, 0.42, 6.6, 10, 5), ShapeBuilder.at(Vector3.UP * 2.9), STEM, 0.06)
	for i in 4:
		var height := 3.4 + i * 1.05
		var wide := lerpf(1.9, 0.75, i / 3.0) * rng.randf_range(0.92, 1.08)
		var tint := color.lightened(i * 0.07)
		shape.add(ShapeBuilder.cone(wide * 0.45, wide, 0.42, 14, 1), ShapeBuilder.at(Vector3(0.0, height + 0.2, 0.0)), tint)
		shape.add(ShapeBuilder.cone(0.12, wide * 0.45, 0.2, 14, 0), ShapeBuilder.at(Vector3(0.0, height + 0.5, 0.0)), tint.lightened(0.1))
		# Below the cap it shines, so the ground around it is easy to see.
		shape.add(ShapeBuilder.cone(wide * 0.97, 0.24, 0.24, 14, 0), ShapeBuilder.at(Vector3(0.0, height - 0.13, 0.0)), Color(color.lightened(0.45), 0.45))
		for k in 5:
			var spot := _out(k * 1.26 + i) * wide * 0.7
			shape.add(ShapeBuilder.ball(6, 3), ShapeBuilder.at(spot + Vector3.UP * (height + 0.27), Vector3(0.13, 0.05, 0.13)), Color(1.0, 0.98, 0.92, 0.75))


## Roots from the forest above, that have grown all the way down.
static func _root_tangle(shape: ShapeBuilder, rng: RandomNumberGenerator) -> void:
	for i in 8:
		var angle := TAU * i / 8.0
		var last := _out(angle) * rng.randf_range(0.7, 1.2) + Vector3.DOWN * 0.3
		var thick := rng.randf_range(0.13, 0.22)
		for part in range(1, 8):
			var share := part / 7.0
			var wide := lerpf(0.85, 0.24, sin(share * PI)) + share * 0.5
			var next := _out(angle + share * 2.6) * wide + Vector3.UP * share * 12.2
			shape.add_stick(last, next, thick, thick * 0.94, ROOT.darkened(rng.randf() * 0.18), 5)
			last = next


static func _root_moss(shape: ShapeBuilder, rng: RandomNumberGenerator, moss: Color) -> void:
	for i in 16:
		var out := _out(i * 2.4) * rng.randf_range(0.3, 0.6)
		var spot := out + Vector3.UP * rng.randf_range(0.8, 8.0)
		shape.add(ShapeBuilder.ball(6, 3), ShapeBuilder.at(spot, Vector3(0.3, 0.12, 0.3)), moss.darkened(rng.randf() * 0.2), 0.2)
		if i % 2:
			shape.add_stick(spot, spot + Vector3.DOWN * rng.randf_range(0.5, 1.3), 0.06, 0.01, moss.lightened(0.08), 4)


# --- Obstacles, with their top at height 1 and their foot below the ground at -1. ---

## Rounder than a rock from the forest, with a thick blanket of moss.
static func _boulder(shape: ShapeBuilder, rng: RandomNumberGenerator, stone: Color, moss: Color) -> void:
	_block(shape, rng, stone, moss, 0.42, 0.08, 12, 9)


## Flat layers of stone on top of each other, none quite above the last.
static func _slab(shape: ShapeBuilder, rng: RandomNumberGenerator, stone: Color, moss: Color) -> void:
	var layers := 5
	for i in layers:
		var points := PackedVector3Array()
		var indices := PackedInt32Array()
		var bottom := -1.0 + 2.0 * i / layers
		var top := bottom + 2.0 / layers + (0.0 if i == layers - 1 else 0.02)
		var sides := 9
		var size := 0.99 if i == layers - 1 else rng.randf_range(0.84, 0.97)
		for level: float in [bottom, top]:
			for k in sides:
				var corner := _out(TAU * k / sides + 0.2)
				# Between round and square, so it fills its area well.
				corner /= lerpf(1.0, maxf(absf(corner.x), absf(corner.z)), 0.75)
				points.append(corner * size * (0.97 if k % 2 else 1.0) + Vector3.UP * level)
		for k in sides:
			var n := (k + 1) % sides
			indices.append_array([k, k + sides, n + sides, k, n + sides, n])
			if k > 1:
				indices.append_array([sides, sides + k, sides + k - 1])
		shape.top_color = moss if i == layers - 1 else moss.lerp(stone, 0.5)
		_add_solid(shape, points, indices, stone.darkened((i % 2) * 0.12))


## A rock that broke open. The crystals are in its sides, so the top stays flat.
static func _geode(shape: ShapeBuilder, rng: RandomNumberGenerator, stone: Color, crystal: Color) -> void:
	_block(shape, rng, stone.darkened(0.16), stone.lightened(0.05), 0.6, 0.06, 11, 8, 0.84)
	shape.top_color = Color.TRANSPARENT
	for i in 30:
		var angle := i * 2.4
		var side := _out(angle)
		side /= lerpf(1.0, maxf(absf(side.x), absf(side.z)), 0.55)
		var foot := side * 0.72 + Vector3.UP * rng.randf_range(-0.25, 0.72)
		var tip := (foot + side * rng.randf_range(0.2, 0.34) + Vector3.UP * 0.14).clamp(-Vector3.ONE, Vector3(1.0, 0.97, 1.0))
		shape.add_stick(foot, tip, 0.09, 0.02, crystal.lightened(rng.randf() * 0.2), 5)


## A wide, flat mushroom that is easy to walk on, with rings on its cap.
static func _shelf_mushroom(shape: ShapeBuilder, rng: RandomNumberGenerator, color: Color) -> void:
	shape.add(ShapeBuilder.cone(0.5, 0.7, 1.8, 11, 3), ShapeBuilder.at(Vector3(0.0, -0.1, 0.0)), STEM.darkened(0.08), 0.05)
	shape.faceted = false
	shape.add(ShapeBuilder.cone(0.97, 0.5, 0.2, 24, 0), ShapeBuilder.at(Vector3(0.0, 0.66, 0.0)), Color(color.lightened(0.5), 0.55))
	shape.add(ShapeBuilder.cone(0.98, 1.0, 0.16, 24, 0), ShapeBuilder.at(Vector3(0.0, 0.84, 0.0)), color.darkened(0.12))
	for i in 5:
		var size := 0.98 - i * 0.18
		shape.add(ShapeBuilder.cone(size * 0.985, size, 0.03, 24, 0), ShapeBuilder.at(Vector3(0.0, 0.935 + i * 0.0125, 0.0)), color.lightened(0.16) if i % 2 else color)
	for i in 6:
		var spot := _out(TAU * i / 6.0 + rng.randf() * 0.5) * 0.62
		shape.add(ShapeBuilder.ball(7, 4), ShapeBuilder.at(spot + Vector3.UP * 0.5, Vector3(0.1, 0.16, 0.1)), Color(color.lightened(0.55), 0.35))


## A pillar that fell over. Lies along the z axis.
static func _stone_log(shape: ShapeBuilder, stone: Color, moss: Color) -> void:
	shape.top_color = moss
	var lying := Basis(Vector3.RIGHT, PI / 2.0)
	for i in 5:
		var spot := Vector3(0.0, 0.0, -0.8 + i * 0.4)
		shape.add(ShapeBuilder.cone(0.96, 0.99, 0.385, 10, 1), Transform3D(lying * Basis(Vector3.UP, 0.0), spot), stone.darkened(0.12 * (i % 2)), 0.02)


## A ball pushed outwards until it is nearly a block, with a level top to walk on.
static func _block(shape: ShapeBuilder, rng: RandomNumberGenerator, stone: Color, top: Color, boxy_share: float, bumps: float, segments: int, rings: int, width := 1.0) -> void:
	var arrays := ShapeBuilder.ball(segments, rings).get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var shift := Vector3(rng.randf(), rng.randf(), rng.randf()) * 10.0
	for i in points.size():
		var p := points[i]
		p = p.lerp(p / maxf(maxf(absf(p.x), absf(p.y)), absf(p.z)), boxy_share)
		var q := p.snapped(Vector3.ONE * 0.001) * 3.0 + shift
		p.x += sin(q.y * 1.7 + q.z) * bumps
		p.z += sin(q.x * 1.3 + q.y * 1.1) * bumps
		p = p.clamp(-Vector3.ONE, Vector3.ONE)
		p.y = 1.0 if p.y > 0.68 else p.y
		points[i] = p * Vector3(width, 1.0, width)
	shape.top_color = top
	shape.add_triangles(points, arrays[Mesh.ARRAY_NORMAL], arrays[Mesh.ARRAY_INDEX], Transform3D.IDENTITY, stone)


static func _add_solid(shape: ShapeBuilder, points: PackedVector3Array, indices: PackedInt32Array, color: Color) -> void:
	shape.add_triangles(points, PackedVector3Array(), indices, Transform3D.IDENTITY, color)


# --- Walls and ceiling ---

## A piece of the wall from the floor to the ceiling, about 4 m wide. The wall is towards -z.
static func _cliff(shape: ShapeBuilder, rng: RandomNumberGenerator, stone: Color, moss: Color) -> void:
	shape.top_color = moss
	var columns := 6
	var rows := 9
	var points := PackedVector3Array()
	var indices := PackedInt32Array()
	for r in rows:
		var share := r / float(rows - 1)
		for c in columns:
			var side := c / float(columns - 1) * 2.0 - 1.0
			# The middle comes forward, and so do the foot and the top.
			var depth := (1.0 - side * side) * 0.75 + pow(absf(share - 0.45) * 1.8, 2.0) * 0.7 - 0.45
			points.append(Vector3(side * 2.3 + rng.randf_range(-0.2, 0.2), share * 13.0 - 0.5 + rng.randf_range(-0.35, 0.35), depth + rng.randf_range(-0.28, 0.28)))
	for r in rows - 1:
		for c in columns - 1:
			var i := r * columns + c
			indices.append_array([i, i + columns, i + columns + 1, i, i + columns + 1, i + 1])
	_add_solid(shape, points, indices, stone.darkened(0.12))
	# Ledges with moss, and rocks at the foot.
	for i in 3:
		var spot := Vector3(rng.randf_range(-1.3, 1.3), 2.4 + i * 2.7 + rng.randf(), 0.25)
		shape.add(ShapeBuilder.ball(7, 4), ShapeBuilder.at(spot, Vector3(rng.randf_range(0.6, 1.1), 0.3, 0.5)), stone, 0.25)
	for i in 3:
		var size := rng.randf_range(0.35, 0.75)
		shape.add(ShapeBuilder.ball(7, 5), ShapeBuilder.at(Vector3(rng.randf_range(-1.9, 1.9), size * 0.3, 0.55), Vector3(size, size * 0.85, size * 0.8)), stone.lightened(0.05), 0.25)


## A few spikes that point down. Hangs from y = 0.
static func _stalactites(shape: ShapeBuilder, rng: RandomNumberGenerator, stone: Color, moss: Color) -> void:
	for i in 5:
		var spot := _out(TAU * i / 4.0 + rng.randf()) * (0.0 if i == 0 else rng.randf_range(0.5, 0.95))
		var tall := rng.randf_range(2.6, 3.6) if i == 0 else rng.randf_range(0.8, 2.0)
		var wide := 0.2 + tall * 0.13
		shape.add(ShapeBuilder.cone(wide, wide * 0.5, tall * 0.45, 8, 1), ShapeBuilder.at(spot + Vector3.DOWN * (tall * 0.225 - 0.25)), stone.darkened(0.08), 0.12)
		shape.add(ShapeBuilder.cone(wide * 0.54, 0.0, tall * 0.62, 7, 2), ShapeBuilder.at(spot + Vector3.DOWN * (tall * 0.74 - 0.25)), stone.lightened(0.06), 0.06)
		if i < 3:
			shape.add(ShapeBuilder.ball(7, 3), ShapeBuilder.at(spot + Vector3.DOWN * 0.05, Vector3(wide * 1.25, 0.2, wide * 1.25)), moss.darkened(0.1), 0.2)


static func _hanging_roots(shape: ShapeBuilder, rng: RandomNumberGenerator, moss: Color) -> void:
	for i in 6:
		var last := _out(TAU * i / 6.0 + rng.randf()) * rng.randf_range(0.1, 0.8) + Vector3.UP * 0.2
		var thick := rng.randf_range(0.05, 0.1)
		for part in rng.randi_range(3, 5):
			var next := last + Vector3(rng.randf_range(-0.3, 0.3), -rng.randf_range(0.5, 0.9), rng.randf_range(-0.3, 0.3))
			shape.add_stick(last, next, thick, thick * 0.75, ROOT.darkened(rng.randf() * 0.15), 5)
			thick *= 0.75
			last = next
		shape.add(ShapeBuilder.ball(5, 3), ShapeBuilder.at(last, Vector3(0.12, 0.2, 0.12)), moss, 0.2)


## Threads with shining drops, like the ceiling of a glowworm cave.
static func _glow_worms(shape: ShapeBuilder, rng: RandomNumberGenerator, color: Color) -> void:
	for i in 9:
		var top := _out(i * 2.4) * 0.3 * sqrt(i) + Vector3.UP * 0.2
		var long := rng.randf_range(0.7, 2.4)
		shape.add_stick(top, top + Vector3.DOWN * long, 0.012, 0.008, Color(color, 0.7), 3)
		for bead in int(long / 0.3):
			var size := rng.randf_range(0.022, 0.045)
			shape.add(ShapeBuilder.ball(5, 3), ShapeBuilder.at(top + Vector3.DOWN * (0.3 + bead * 0.3), Vector3(size, size * 1.4, size)), Color(color.lightened(0.2), 0.0))


## Beards of moss on a wall. The wall is behind them, towards -z. Hangs from y = 0.
static func _hanging_moss(shape: ShapeBuilder, rng: RandomNumberGenerator, moss: Color) -> void:
	for i in 11:
		var x := (i - 5) * 0.26 + rng.randf_range(-0.1, 0.1)
		var long := rng.randf_range(1.2, 4.2) * (1.0 - absf(i - 5.0) * 0.08)
		var top := Vector3(x, rng.randf_range(-0.2, 0.2), 0.08)
		shape.add_stick(top, top + Vector3(rng.randf_range(-0.15, 0.15), -long, 0.08), 0.17, 0.02, moss.darkened(rng.randf() * 0.25), 5)
	shape.add(ShapeBuilder.ball(9, 4), ShapeBuilder.at(Vector3(0.0, 0.05, 0.05), Vector3(1.6, 0.3, 0.35)), moss.lightened(0.05), 0.25)


# --- Small things on the ground ---

static func _moss_tuft(shape: ShapeBuilder, rng: RandomNumberGenerator, moss: Color) -> void:
	for i in 3:
		var spot := _out(TAU * i / 3.0 + rng.randf()) * 0.13
		var size := rng.randf_range(0.12, 0.2)
		shape.add(ShapeBuilder.ball(6, 3), ShapeBuilder.at(spot, Vector3(size, size * 0.62, size)), moss.darkened(rng.randf() * 0.2), 0.2)
	for i in 4:
		var foot := _out(i * 1.6 + rng.randf()) * rng.randf_range(0.05, 0.2)
		var tip := foot * 1.4 + Vector3.UP * rng.randf_range(0.14, 0.28)
		shape.add_stick(foot, tip, 0.008, 0.006, moss.lightened(0.15), 3)
		shape.add(ShapeBuilder.ball(4, 2), ShapeBuilder.at(tip, Vector3(0.018, 0.028, 0.018)), Color(0.85, 0.62, 0.3))


## Flat, crinkled rosettes.
static func _lichen(shape: ShapeBuilder, rng: RandomNumberGenerator, variant: int) -> void:
	var color: Color = [Color(0.72, 0.74, 0.5), Color(0.55, 0.72, 0.66), Color(0.82, 0.58, 0.34), Color(0.66, 0.6, 0.74)][variant]
	for patch in 2:
		var middle := _out(TAU * patch / 2.0 + rng.randf()) * 0.24
		var size := rng.randf_range(0.13, 0.22)
		for i in 6:
			var out := _out(TAU * i / 6.0) * size * 0.7
			shape.add(ShapeBuilder.ball(5, 2), ShapeBuilder.at(middle + out + Vector3.UP * 0.02, Vector3(size * 0.42, 0.022, size * 0.42)), color.darkened(rng.randf() * 0.14), 0.15)
		shape.add(ShapeBuilder.ball(5, 2), ShapeBuilder.at(middle + Vector3.UP * 0.03, Vector3(size * 0.4, 0.03, size * 0.4)), color.lightened(0.16))


## A stalk that bends over with shining bells.
static func _cave_bell(shape: ShapeBuilder, rng: RandomNumberGenerator, color: Color) -> void:
	for stalk in 3:
		var out := _out(TAU * stalk / 3.0 + rng.randf())
		var tall := rng.randf_range(0.36, 0.6)
		var foot := out * 0.07
		var middle := foot + out * 0.06 + Vector3.UP * tall
		var tip := middle + out * 0.17 + Vector3.DOWN * 0.04
		shape.add_stick(foot, middle, 0.016, 0.012, Color(0.3, 0.46, 0.36), 4)
		shape.add_stick(middle, tip, 0.012, 0.008, Color(0.3, 0.46, 0.36), 4)
		for bell in 2:
			var spot := middle.lerp(tip, 0.35 + bell * 0.65) + Vector3.DOWN * 0.07
			shape.add(ShapeBuilder.cone(0.018, 0.055, 0.09, 7, 1), ShapeBuilder.at(spot), color)
			shape.add(ShapeBuilder.ball(5, 3), ShapeBuilder.at(spot + Vector3.DOWN * 0.05, Vector3.ONE * 0.02), Color(1.0, 0.96, 0.75, 0.0))
		shape.add(ShapeBuilder.ball(5, 2), ShapeBuilder.at(foot + out * 0.08 + Vector3.UP * 0.05, Vector3(0.05, 0.012, 0.1)), Color(0.27, 0.46, 0.34))


static func _puffballs(shape: ShapeBuilder, rng: RandomNumberGenerator) -> void:
	shape.faceted = false
	for i in 4:
		var spot := _out(TAU * i / 4.0 + rng.randf()) * 0.17
		var size := rng.randf_range(0.07, 0.17)
		shape.add(ShapeBuilder.ball(8, 5), ShapeBuilder.at(spot + Vector3.UP * size * 0.8, Vector3(size, size * 0.92, size)), Color(0.92, 0.89, 0.84))
		shape.add(ShapeBuilder.ball(6, 3), ShapeBuilder.at(spot + Vector3.UP * size * 1.7, Vector3(size * 0.25, size * 0.1, size * 0.25)), Color(0.55, 0.42, 0.36))
		for dot in 4:
			var way := (_out(dot * 1.3 + i) + Vector3.UP * 0.55).normalized()
			shape.add(ShapeBuilder.ball(4, 2), ShapeBuilder.at(spot + Vector3.UP * size * 0.8 + way * size * 0.95, Vector3.ONE * size * 0.1), Color(0.76, 0.68, 0.6))


## Young ferns that are still rolled up.
static func _cave_fern(shape: ShapeBuilder, moss: Color) -> void:
	for i in 5:
		var out := _out(TAU * i / 5.0)
		var last := out * 0.05
		var way := Vector3.UP + out * 0.35
		for part in 9:
			var share := part / 8.0
			var next := last + way.normalized() * lerpf(0.13, 0.045, share)
			shape.add_stick(last, next, 0.028 * (1.1 - share * 0.6), 0.026 * (1.1 - share * 0.6), moss.lightened(share * 0.2), 4)
			last = next
			# Turns inwards more and more.
			way = way.rotated(out.cross(Vector3.UP).normalized(), lerpf(-0.05, -0.95, share))


static func _rubble(shape: ShapeBuilder, rng: RandomNumberGenerator, stone: Color, moss: Color) -> void:
	shape.top_color = moss.lerp(stone, 0.45)
	for i in 6:
		var size := rng.randf_range(0.07, 0.26)
		var turn := Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())) * Basis.from_scale(Vector3(size, size * 0.75, size * 1.1))
		shape.add(ShapeBuilder.ball(5, 3), Transform3D(turn, _out(i * 1.9) * rng.randf_range(0.1, 0.42) + Vector3.UP * size * 0.35), stone.darkened(rng.randf() * 0.2), 0.3)


## Thin and tall, with a shining drop at the end.
static func _spore_stalks(shape: ShapeBuilder, rng: RandomNumberGenerator, color: Color) -> void:
	for i in 7:
		var out := _out(TAU * i / 7.0 + rng.randf())
		var foot := out * rng.randf_range(0.03, 0.14)
		var tip := foot * 2.2 + Vector3.UP * rng.randf_range(0.6, 1.25)
		shape.add_stick(foot, tip, 0.018, 0.01, Color(0.5, 0.6, 0.58), 4)
		shape.add(ShapeBuilder.ball(6, 4), ShapeBuilder.at(tip, Vector3(0.04, 0.062, 0.04)), color)


static func _moss_cushion(shape: ShapeBuilder, rng: RandomNumberGenerator, moss: Color) -> void:
	shape.top_color = moss.lightened(0.14)
	for i in 6:
		var size := rng.randf_range(0.3, 0.58)
		shape.add(ShapeBuilder.ball(8, 4), ShapeBuilder.at(_out(TAU * i / 6.0 + rng.randf()) * 0.45 + Vector3.UP * size * 0.2, Vector3(size, size * 0.6, size)), moss.darkened(rng.randf() * 0.15), 0.2)


## What is left of those who lived here long ago: a coiled shell, or ribs that stick out of the ground.
static func _fossil(shape: ShapeBuilder, rng: RandomNumberGenerator, variant: int) -> void:
	if variant % 2 == 0:
		for i in 22:
			var angle := i * 0.55
			var wide := 0.05 + i * 0.013
			var spot := Vector3(cos(angle) * wide, 0.34 + sin(angle) * wide, 0.0)
			shape.add(ShapeBuilder.ball(6, 4), ShapeBuilder.at(spot, Vector3(1.0, 1.0, 1.35) * (0.035 + i * 0.0042)), BONE.darkened(0.12 * (i % 2)))
		return
	for i in 5:
		var z := (i - 2) * 0.24
		var tall := 0.62 - absf(i - 2) * 0.1
		for side: float in [-1.0, 1.0]:
			var last := Vector3(side * 0.3, -0.1, z)
			for part in range(1, 5):
				var angle := part / 4.0 * 1.9
				var next := Vector3(side * (0.3 + sin(angle) * 0.13 - part * 0.045), tall * sin(part / 4.0 * PI * 0.5), z)
				shape.add_stick(last, next, 0.036 - part * 0.004, 0.032 - part * 0.004, BONE.darkened(rng.randf() * 0.1), 5)
				last = next


## Tall and thin, with caps like lanterns that light up the cave.
static func _lantern_mushrooms(shape: ShapeBuilder, rng: RandomNumberGenerator, color: Color) -> void:
	shape.faceted = false
	for i in 5:
		var foot := _out(TAU * i / 5.0 + rng.randf()) * 0.13
		var tall := rng.randf_range(0.24, 0.52)
		var top := foot * 1.5 + Vector3.UP * tall
		var size := rng.randf_range(0.065, 0.1)
		shape.add_stick(foot, top, 0.022, 0.016, Color(color.lerp(Color.WHITE, 0.45), 0.7), 6)
		shape.add(ShapeBuilder.cone(size * 0.25, size, size * 1.7, 10, 2), ShapeBuilder.at(top + Vector3.UP * size * 0.5), color)
		shape.add(ShapeBuilder.ball(8, 4), ShapeBuilder.at(top + Vector3.UP * size * 1.35, Vector3(size * 0.32, size * 0.3, size * 0.32)), color.lightened(0.3))
		shape.add(ShapeBuilder.ball(7, 4), ShapeBuilder.at(top + Vector3.DOWN * size * 0.25, Vector3.ONE * size * 0.45), Color(1.0, 0.98, 0.85, 0.0))
