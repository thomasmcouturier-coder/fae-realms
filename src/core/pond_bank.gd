class_name PondBank
extends Node2D
## Garden space is local to this scene, even when several banks share a viewport.

const BOUNDS := Rect2(0, 0, 1152, 648)
const RED := Vector2(500, 222)
const BROADLEAF := Vector2(392, 290)
const STARTER_SITE := Vector2(108, 480)

var ground: GardenGround
var model: GardenModel
var clock: GardenClock


func _ready() -> void:
	var water: Polygon2D = $Water
	ground = GardenGround.new(BOUNDS, water.transform * water.polygon)
	var garden := GardenModel.new(ground)
	if not _register_starters(garden):
		set_process(false)
		push_error("Could not establish the pond bank starters.")
		return
	model = garden
	clock = GardenClock.new(model)


func _register_starters(garden: GardenModel) -> bool:
	var neutral := TraitVector.new(0, 0, 0, 0)
	return (
		garden.add_starter_root()
		and garden.add_plant("flower", "red", neutral, 0, 22, RED)
		and garden.add_plant("tree", "broadleaf", neutral, 0, 33, BROADLEAF)
		and garden.add_source("seed", "flower", "red", neutral, 0, 44)
		and garden.add_source("sapling", "tree", "broadleaf", neutral, 0, 55)
	)


func _process(delta: float) -> void:
	match clock.advance(delta):
		GardenClock.Result.INVALID_DELTA:
			push_error("Rejected invalid pond bank delta: %s" % delta)
		GardenClock.Result.STEP_REFUSED:
			set_process(false)
			push_error("Pond bank simulation stopped with an uncommitted step.")


# Temporary footprint markers for checking the initial layout.
func _draw() -> void:
	draw_rect(BOUNDS, Color("253d38"))
	draw_circle(RED, GardenGround.radius("red"), Color("e87567"))
	draw_circle(BROADLEAF, GardenGround.radius("broadleaf"), Color("86b578"))
	draw_circle(STARTER_SITE, 8, Color("e2b979"))
