class_name UndergrowthView
extends Node2D
## The carpet is cached separately. Retain one local drawing per living accent.

const GARDEN_SCALE := 1.18

var kind: String
var blueprint: BotanicalBlueprint
var accent: bool
var unfurl: float
var radius: float
var _width: float
var _mirror: float
var _previous: int
var _steps: int


func setup(cluster: GardenModel.Cluster) -> void:
	kind = cluster.kind
	position = cluster.position
	use_parent_material = true
	var phase := (cluster.variation_seed % 991) * 0.41
	_mirror = -1.0 if (cluster.variation_seed & 64) != 0 else 1.0
	accent = cluster.accent
	_width = GARDEN_SCALE * (29.0 + 2 * sin(phase) if accent else 19.0 + 2 * cos(phase))
	if kind != Botany.CARPET:
		blueprint = BotanicalBlueprint.lookup(kind)
		assert(blueprint != null, "Unregistered ground flora: " + kind)
	visible = blueprint != null
	sync_growth(cluster.growth_steps, true)
	present(1.0)


func _draw() -> void:
	if blueprint != null:
		BotanicalPainter.new(self, blueprint).paint()


func sync_growth(steps: int, snap: bool) -> void:
	_previous = steps if snap else _steps
	_steps = steps
	radius = GroundCarpet.radius(steps)


func present(fraction: float) -> void:
	var age := lerpf(_previous, _steps, fraction)
	unfurl = 0.2 + 0.8 * smoothstep(0, Botany.UNFURL_STEPS, age)
	scale = Vector2(_mirror, 1) * (_width / 30.0) * unfurl


func hit_at(local: Vector2) -> bool:
	var reach := clampf(radius * 0.45, 7, 15)
	if local.length_squared() <= reach * reach:
		return true
	if blueprint == null:
		return false
	var size_factor := _width / 30.0 * unfurl
	if blueprint.sprite != null:
		var box := BotanicalPainter.STUDY.grow(-2.0)
		return box.has_point(local / size_factor)
	return absf(local.x) < maxf(7, (blueprint.spread + 2) * size_factor) and local.y <= 0 \
		and local.y >= -(blueprint.height + 5) * size_factor
