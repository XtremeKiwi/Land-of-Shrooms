@tool
class_name MushroomCap
extends MeshInstance3D
## A mushroom cap made of primitive shapes. Its bottom is at the node's own position,
## so put it on top of a stem. Change the values in the Inspector to get another mushroom.

enum Style {
	DOME, ## Round, like a fly agaric.
	CONE, ## Pointed, like a witch's hat.
	PARASOL, ## Wide and flat with a bump in the middle.
	FUNNEL, ## Open at the top, like a chanterelle.
	MOREL, ## Tall and full of holes.
	SHAGGY, ## A bell covered in scales with an inky edge, like an ink cap.
}

## The angle between two neighbors that spreads points evenly over a round surface.
const GOLDEN_ANGLE := 2.39996

@export var style := Style.DOME:
	set(value):
		style = value
		_update()
@export var radius := 0.5:
	set(value):
		radius = value
		_update()
@export var height := 0.4:
	set(value):
		height = value
		_update()
@export var color := Color(0.8, 0.15, 0.12):
	set(value):
		color = value
		_update()
## The underside. For a morel, the inside of the holes. For a shaggy cap, the ink.
@export var gill_color := Color(0.93, 0.87, 0.75):
	set(value):
		gill_color = value
		_update()
@export var gill_count := 18:
	set(value):
		gill_count = value
		_update()
@export var spot_color := Color(0.97, 0.95, 0.88):
	set(value):
		spot_color = value
		_update()
## Number of spots, or of holes for a morel.
@export var spot_count := 14:
	set(value):
		spot_count = value
		_update()
## Compared to the size of the cap.
@export var spot_size := 0.13:
	set(value):
		spot_size = value
		_update()
## Makes the whole cap shine.
@export var glow := 0.0:
	set(value):
		glow = value
		_update()

## Caps with the same values share one mesh.
static var _finished: Dictionary[Array, ArrayMesh] = {}


func _ready() -> void:
	_update()


## The mesh follows from the other values, so it does not need to be saved in every scene.
func _validate_property(property: Dictionary) -> void:
	if property.name == "mesh":
		property.usage = PROPERTY_USAGE_NONE


func _update() -> void:
	if not is_node_ready():
		return
	var key := [style, radius, height, color, gill_color, gill_count, spot_color, spot_count, spot_size, glow]
	if not _finished.has(key):
		_finished[key] = _build()
	mesh = _finished[key]


func _build() -> ArrayMesh:
	var shape := ShapeBuilder.new()
	match style:
		Style.DOME:
			_add_dome(shape, radius, height)
			_add_gills(shape, radius * 0.95, radius * 0.3, height * 0.3)
			_add_spots(shape)
		Style.CONE:
			shape.add(ShapeBuilder.cone(radius * 0.13, radius, height, 28), ShapeBuilder.at(Vector3.UP * height / 2.0), color)
			shape.add(ShapeBuilder.ball(12, 6), ShapeBuilder.at(Vector3.UP * height, Vector3.ONE * radius * 0.14), color)
			_add_rim(shape, 0.0, radius, radius * 0.07, color)
			_add_gills(shape, radius * 0.95, radius * 0.3, radius * 0.2)
			_add_spots(shape)
		Style.PARASOL:
			_add_dome(shape, radius, height * 0.55)
			shape.add(ShapeBuilder.ball(20, 10), ShapeBuilder.at(Vector3.UP * height * 0.5, Vector3(radius * 0.3, height * 0.5, radius * 0.3)), color.darkened(0.2))
			_add_gills(shape, radius * 0.96, radius * 0.18, height * 0.25)
			_add_spots(shape)
		Style.FUNNEL:
			_add_funnel(shape)
		Style.MOREL:
			shape.add(ShapeBuilder.ball(24, 12), ShapeBuilder.at(Vector3.UP * height / 2.0, Vector3(radius, height / 2.0, radius)), color)
			_add_spots(shape)
		Style.SHAGGY:
			_add_bell(shape)
	return shape.build(glow)


func _add_dome(shape: ShapeBuilder, width: float, tall: float) -> void:
	var dome := ShapeBuilder.ball(28, 14)
	dome.is_hemisphere = true
	dome.height = 1.0
	shape.add(dome, ShapeBuilder.at(Vector3.UP * 0.0, Vector3(width, tall, width)), color)
	_add_rim(shape, 0.0, width, width * 0.05, color.darkened(0.12))


## The underside: a flat cone that narrows towards the stem, with ridges on it.
func _add_gills(shape: ShapeBuilder, outer: float, inner: float, depth: float) -> void:
	shape.add(ShapeBuilder.cone(outer, inner, depth, 28), ShapeBuilder.at(Vector3.UP * -depth / 2.0), gill_color)
	var slope := Vector2(outer - inner, depth)
	var ridge := BoxMesh.new()
	ridge.size = Vector3(0.018, 0.03, slope.length())
	for i in gill_count:
		var turn := Basis(Vector3.UP, TAU * i / gill_count)
		var middle := turn * Vector3(0.0, -depth / 2.0, (outer + inner) / 2.0)
		shape.add(ridge, Transform3D(turn * Basis(Vector3.RIGHT, -atan2(slope.y, slope.x)), middle), gill_color.darkened(0.3))


func _add_funnel(shape: ShapeBuilder) -> void:
	var foot := radius * 0.3
	shape.add(ShapeBuilder.cone(radius, foot, height, 28), ShapeBuilder.at(Vector3.UP * height / 2.0), color)
	shape.add(ShapeBuilder.cone(radius * 0.9, radius * 0.5, height * 0.2, 28), ShapeBuilder.at(Vector3.UP * height * 0.96), gill_color)
	# A wavy edge: bumps that go up and down around the rim.
	for i in 32:
		var angle := TAU * i / 32.0
		var up := sin(angle * 5.0) * 0.07 * radius
		var spot := Vector3(sin(angle) * radius, height + up, cos(angle) * radius)
		shape.add(ShapeBuilder.ball(10, 5), Transform3D(Basis.from_scale(Vector3(0.17, 0.13, 0.17) * radius), spot), color.lightened(0.1))
	# Ridges run down the outside, all the way to the stem.
	var slope := Vector2(radius - foot, height)
	var ridge := BoxMesh.new()
	ridge.size = Vector3(0.022, slope.length(), 0.03)
	for i in gill_count:
		var turn := Basis(Vector3.UP, TAU * i / gill_count)
		var middle := turn * Vector3(0.0, height / 2.0, (radius + foot) / 2.0)
		shape.add(ridge, Transform3D(turn * Basis(Vector3.RIGHT, atan2(slope.x, slope.y)), middle), color.darkened(0.25))


## A bell with rows of scales that hang over each other. The lowest ones have turned into ink.
func _add_bell(shape: ShapeBuilder) -> void:
	const ROWS := 7
	_add_dome(shape, radius * 0.93, height * 0.98)
	_add_rim(shape, 0.0, radius * 1.04, radius * 0.075, gill_color)
	_add_gills(shape, radius * 1.03, radius * 0.35, height * 0.14)
	for row in ROWS:
		# From just above the edge to near the top, where the cap is smooth.
		var level := lerpf(0.05, 0.8, float(row) / (ROWS - 1))
		# The edge flares out a little.
		var width := sqrt(1.0 - level * level) + 0.14 * pow(1.0 - level, 6.0)
		var count := maxi(roundi(20.0 * width), 6)
		for i in count:
			var angle := TAU * (i + 0.5 * (row % 2)) / count
			var around := Vector3(sin(angle), 0.0, cos(angle))
			var point := around * width * radius * 0.95 + Vector3.UP * level * height
			var normal := (around * width / radius + Vector3.UP * level / height).normalized()
			var side := Vector3.UP.cross(around)
			var down := side.cross(normal)
			# Tilted a little, so the lower end sticks out.
			var turn := Basis(side, normal, down).rotated(side, 0.3)
			var size := Vector3(0.17, 0.05, 0.2) * radius
			var tint := color if (i * 7 + row * 3) % 5 > 1 else spot_color
			if row == 0:
				tint = gill_color.lerp(color, 0.15)
			elif row == 1:
				tint = tint.lerp(gill_color, 0.35)
			shape.add(ShapeBuilder.ball(8, 4), Transform3D(turn * Basis.from_scale(size), point), tint)


## Flat spots, spread evenly over the surface.
func _add_spots(shape: ShapeBuilder) -> void:
	for i in spot_count:
		var share := (i + 0.5) / spot_count
		var angle := GOLDEN_ANGLE * i
		var around := Vector3(sin(angle), 0.0, cos(angle))
		var point := Vector3.ZERO
		var normal := Vector3.UP
		var is_morel := style == Style.MOREL
		if style == Style.CONE:
			var level := lerpf(0.08, 0.85, share)
			point = around * lerpf(radius, radius * 0.13, level) + Vector3.UP * height * level
			normal = (around * height + Vector3.UP * radius).normalized()
		else:
			# The height on a ball with radius 1. A morel uses the whole ball, the others the upper half.
			var level := lerpf(-0.85, 0.92, share) if is_morel else lerpf(0.12, 0.97, share)
			var on_ball := around * sqrt(1.0 - level * level) + Vector3.UP * level
			var stretch := Vector3(radius, height, radius)
			if is_morel:
				stretch.y = height / 2.0
			elif style == Style.PARASOL:
				stretch.y = height * 0.55
			point = on_ball * stretch + (Vector3.UP * height / 2.0 if is_morel else Vector3.ZERO)
			normal = (on_ball / stretch).normalized()
		# Not all the same size, but the same every time.
		var spot := radius * spot_size * (0.7 + 0.6 * fposmod(i * 0.618, 1.0))
		var turn := Basis(Quaternion(Vector3.UP, normal))
		var size := Vector3(spot, spot * 0.35, spot * (1.35 if is_morel else 1.0))
		shape.add(ShapeBuilder.ball(10, 5), Transform3D(turn * Basis.from_scale(size), point), gill_color if is_morel else spot_color)


func _add_rim(shape: ShapeBuilder, level: float, width: float, thickness: float, rim_color: Color) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = width - thickness
	ring.outer_radius = width + thickness
	ring.rings = 28
	ring.ring_segments = 8
	shape.add(ring, ShapeBuilder.at(Vector3.UP * level), rim_color)
