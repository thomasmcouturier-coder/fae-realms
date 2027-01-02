class_name KiaraPose
extends Node2D
## Paint one continuous, opaque silhouette. The pond supplies depth and light
## after the far paws, tail, spine and near paws have occluded each other.

const STEPS := 18
static var _triangles := _strip_indices()

var awake := 0.0
var leap := 0.0
var time := 0.0


func _draw() -> void:
	var chest := Vector2(-6 - 4 * leap, 4 - 5 * leap)
	var hip := Vector2(9 + 3 * leap, 1)
	_tail(hip)

	_leg(&"right_front", chest)
	_leg(&"right_back", hip)
	# High, rounded shoulders narrow at the waist before the haunch.
	var arch := 7.0 - 2.5 * leap
	_coat(chest - Vector2(9, 0), chest - Vector2(1, arch),
		hip + Vector2(3, -arch), hip + Vector2(10, 0), 12.0 - leap, 11.5, true)
	_leg(&"left_back", hip)
	_leg(&"left_front", chest)
	var face := Vector2(-13, 0).lerp(Vector2(-15, -6.5), awake).lerp(Vector2(-18, -10), leap)
	draw_set_transform(face, -0.17 * awake)
	var plate := FaunaView.SLEEPING_HEAD if awake < 0.24 else FaunaView.HEAD
	draw_texture_rect_region(FaunaView.ART, Rect2(-15, -15.5, 30, 31), plate)


func _tail(hip: Vector2) -> void:
	# Unwrap the tip from the paws before lifting it into the streaming curve.
	var unwrap := smoothstep(0.0, 0.4, awake)
	var lift := smoothstep(0.35, 1.0, awake)
	var flick := 4 * sin(time * 3.1)
	var tip := Vector2(-8, 16).lerp(Vector2(39, 16), unwrap).lerp(Vector2(40, -13 + flick), lift)
	tip = tip.lerp(Vector2(45, -10 + flick * 0.55), leap)
	var bend := Vector2(23, 11).lerp(Vector2(28, 4), unwrap).lerp(Vector2(28, -7 + flick * 0.45), lift)
	var tangent := Vector2(-5, 7).lerp(Vector2(5, 4), unwrap).lerp(Vector2(6, -5), lift)
	var end := Vector2(12, 2).lerp(Vector2(-8, 1), unwrap).lerp(Vector2(-6, -6), lift)
	_coat(hip, hip + Vector2(12, -5), bend - tangent, bend, 4, 3)
	_coat(bend, bend + tangent, tip + end, tip, 3, 1.45)
	draw_circle(tip, 1.45, Color("655447"))


func _leg(limb: StringName, root: Vector2) -> void:
	var foot := FaunaView.paw(limb, 1, awake, leap)
	var front := limb in [&"left_front", &"right_front"]
	var near_side := limb in [&"left_front", &"left_back"]
	var elbow: Vector2
	var wrist: Vector2
	if front:
		elbow = root + Vector2(3 - 8 * leap, 9)
		wrist = foot + Vector2(7, -1 + 6 * leap)
	else:
		# The knee travels ahead of the hip as the hock folds underneath.
		elbow = root + Vector2(-6 + 8 * leap, 8 + 1.5 * leap)
		wrist = foot + Vector2(8 - 15 * leap, -2.5)
	_coat(root, elbow, wrist, foot, 5.2 if front else 7.4, 2.35, false, 1.0 if near_side else 0.75)
	FaunaView.draw_paw(self, limb, foot)


static func _strip_indices() -> PackedInt32Array:
	var indices := PackedInt32Array()
	for i in STEPS:
		for j in 2:
			var n := 3 * i + j
			indices.append_array(PackedInt32Array([n, n + 3, n + 4, n, n + 4, n + 1]))
	return indices


# Cross sections follow the cubic's normal. Shade the round of each limb
# with a single piece of Kiara's mottled coat, continuous through the joints.
func _coat(a: Vector2, b: Vector2, c: Vector2, d: Vector2, start: float, end: float,
		body := false, light := 1.0) -> void:
	var sheet := FaunaView.ART.get_size()
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	var shades := PackedColorArray()
	for i in STEPS + 1:
		var t := float(i) / STEPS
		var p := a.bezier_interpolate(b, c, d, t)
		var normal := a.bezier_derivative(b, c, d, t).normalized().orthogonal()
		var radius := lerpf(start, end, smoothstep(0, 0.92, t))
		if body:
			normal = Vector2.UP
			var cap := minf(minf(t, 1 - t) * 2.35, 1.0)
			radius *= sqrt(1 - (1 - cap) * (1 - cap))
			var tuck := 1.7 * sin(PI * t) ** 6
			radius -= tuck
			p.y -= tuck
		for j in 3:
			points.append(p + normal * radius * (1 - j))
			uv.append(Vector2(3 + 142 * t, 367 + 36 * j) / sheet)
			var tone := light * (1.16 if j == 1 else 0.78)
			shades.append(Color(tone, tone, tone))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _triangles, points, shades, uv,
		PackedInt32Array(), PackedFloat32Array(), FaunaView.ART.get_rid())
