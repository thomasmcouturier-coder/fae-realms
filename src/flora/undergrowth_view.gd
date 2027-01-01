class_name UndergrowthView
extends Sprite2D
## Soft ground lies below water. Only a sparse accent grows to botanical plate size.
const CARPET := preload("res://art/flora/carpet.png")
const TILES := [Botany.MARSH, Botany.SHADE, Botany.NEEDLES, Botany.MEADOW]

const ATLAS := preload("res://art/flora/botany.png")
const CELL := 160
const STONE := 33

var kind: String
var _phase: float
var carpet := Sprite2D.new()
var accent: bool
var unfurl: float
var radius: float
var _width: float
var _previous: int
var _steps: int


static func region(index: int) -> Rect2:
	return Rect2(Vector2(index % 6, floori(index / 6.0)) * CELL, Vector2.ONE * CELL)


static func illustration(species: String) -> Rect2:
	return region(Botany.NAMES.keys().find(species))


func setup(cluster: GardenModel.Cluster) -> void:
	kind = cluster.kind
	position = cluster.position
	texture = ATLAS
	region_enabled = true
	region_rect = illustration(kind)
	centered = false
	offset = Vector2(-80, -143)
	_phase = (cluster.variation_seed % 991) * 0.41
	flip_h = (cluster.variation_seed & 64) != 0
	accent = cluster.accent
	_width = 29.0 + 2 * sin(_phase) if accent else 10.0 + 2 * cos(_phase)
	# Dot the meadow in the floor texture itself, without a repeated grass icon.
	visible = kind != "flower_grass"
	var tile := TILES.find(cluster.zone)
	carpet.texture = CARPET
	carpet.position = position
	carpet.region_enabled = true
	carpet.region_rect = Rect2((tile % 2) * 320, floori(tile / 2.0) * 320, 320, 320)
	carpet.use_parent_material = true
	carpet.scale = Vector2(0.25, 0.19)
	carpet.flip_h = flip_h
	carpet.flip_v = (cluster.variation_seed & 8) != 0
	sync_growth(cluster.growth_steps, true)


func sync_growth(steps: int, snap: bool) -> void:
	_previous = steps if snap else _steps
	_steps = steps


func present(time: float, fraction: float) -> void:
	var age := lerpf(_previous, _steps, fraction)
	radius = 4.0 + 35.0 * age / Botany.CARPET_STEPS
	carpet.self_modulate.a = radius / 40.0
	unfurl = 0.2 + 0.8 * smoothstep(0, Botany.UNFURL_STEPS, age)
	scale = Vector2.ONE * (_width / CELL) * unfurl
	rotation = 0.043 * sin(time * 1.35 + _phase) + 0.018 * sin(time * 2.7 + _phase)


func hit_at(local: Vector2) -> bool:
	var height := _width * unfurl
	var reach := clampf(radius * 0.45, 7, 15)
	return local.length_squared() <= reach * reach or (visible and absf(local.x) < maxf(7, height * 0.46)
		and local.y <= 0 and local.y >= -height * 0.9)
