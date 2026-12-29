extends RefCounted

const ZAP_REACH: float = 110.0
const ZAP_STARTLE: float = 30.0

var creatures: Node2D


func _init(owner: Node2D) -> void:
	creatures = owner


func advance(delta: float) -> void:
	var clearing: Node2D = creatures.clearing
	var forest := clearing.get_node_or_null("Pond/ForestLake")
	var sun_spots: Array[Vector2] = []
	if forest != null and not creatures.storms.is_empty():
		sun_spots = forest.sunlit_pond_spots()
	for storm in creatures.storms:
		storm.sunlight = forest.sunlight_on(storm.cloud_spots()) if forest != null else 0.0
		if storm.zap_ready():
			zap_seed(storm)
		storm.roam(clearing._web.grown_flowers(), clearing.fairy.global_position + Vector2(-60, 10), delta, sun_spots)


func zap_seed(storm: Node2D) -> void:
	var walking_seeds: WalkingSeeds = creatures.clearing._walking_seeds
	var seeds: Array = walking_seeds.free_walkers_near(storm.global_position, ZAP_REACH)
	if seeds.is_empty():
		storm.no_target()
		return
	var target: Vector2 = seeds.pick_random().global_position
	storm.zap(target)
	walking_seeds.startle(target, null, ZAP_STARTLE)
