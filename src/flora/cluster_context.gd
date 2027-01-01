class_name ClusterContext
extends RefCounted
## Presentation only. One layout sample per structural change, shared by the
## shoots of a colony. Wind, hover and growth never change the sample.

const SHADE := Color(0.62, 0.79, 0.89)
const NEAR := 140.0
const MAX_LEAN := 8.0

var tint: Color
var light: float
var shelter_left := 0.0
var shelter_right := 0.0
var density := 0.0
var gap := Vector2.ZERO


func _init(spot: Vector2, bounds: Rect2, trees: PackedVector2Array, neighbours: Array[Botany.Patch]) -> void:
	# The bright opening is just left of centre in the painted woodland.
	var uv := (spot - bounds.position) / bounds.size
	var opening := 0.46 - uv.x
	var shade := maxf(smoothstep(0.22, 0.44, absf(opening)), 1.0 - smoothstep(0.08, 0.29, uv.y))
	shade = maxf(shade, smoothstep(0.70, 0.94, uv.y))
	light = opening * 1.6
	for tree in trees:
		var away := spot - (tree + Vector2.UP * 52)
		var canopy := 1.0 - smoothstep(35, 155, away.length())
		shade = maxf(shade, canopy)
		light += away.normalized().x * canopy * 0.55
	for neighbour in neighbours:
		var offset := neighbour.position - spot
		if offset.is_zero_approx():
			continue
		var influence := 1.0 - smoothstep(48, NEAR, offset.length())
		if not neighbour.accent:
			influence *= 0.55
		var direction := offset.normalized()
		density += influence
		gap -= direction * influence
		var shelter := influence * (0.35 + 0.65 * absf(direction.x))
		if offset.x < 0:
			shelter_left += (1.0 - shelter_left) * shelter
		else:
			shelter_right += (1.0 - shelter_right) * shelter
	density = clampf(density / 3.5, 0, 1)
	gap = gap.limit_length()
	light = clampf(light + gap.x * 0.45, -1, 1)
	tint = Color.WHITE.lerp(SHADE, shade).darkened(0.08 * density)


func width(offset_x: float) -> float:
	var shelter := shelter_left if offset_x < 0 else shelter_right
	return 1.24 - 0.28 * shelter - 0.12 * density


func spread(offset: Vector2) -> Vector2:
	# Keep a compact core and open the crown toward the least occupied sector.
	var widened := Vector2(offset.x * width(offset.x), offset.y * (1.12 - 0.16 * density))
	return widened + gap * 5.0 + Vector2.RIGHT * light * 2.0


## The outermost stems fan into space. A neighbouring colony shelters that
## flank, keeping the stems more upright. Return height factor and radians.
func shoot(offset_x: float) -> Vector2:
	var shelter := shelter_left if offset_x < 0 else shelter_right
	var edge := smoothstep(2, 15, absf(offset_x)) * (1.0 - shelter)
	var lean := signf(offset_x) * MAX_LEAN * edge + 4.0 * light * (1.0 - 0.6 * shelter)
	var height := lerpf(1.2 + 0.22 * density, 0.84, edge)
	return Vector2(height, deg_to_rad(clampf(lean, -MAX_LEAN, MAX_LEAN)))
