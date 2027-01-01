class_name Botany
extends RefCounted
## The atlas follows this order. Stable species keys double as discovery IDs.

const MARSH := "marsh"
const SHADE := "shade"
const NEEDLES := "needles"
const MEADOW := "meadow"
const VINES := "vines"
const VINE_STAGES := 4
const CARPET_STEPS := 96
const UNFURL_STEPS := 24
const ACCENT_DISTANCE := 52.0
const ACCENT_CHARGE := 0.15625
const COVER := {
	MARSH: ["bank_moss", "sphagnum", "plantain"],
	SHADE: ["ivy", "ampelopsis"],
	NEEDLES: ["lingonberry", "clubmoss"],
	MEADOW: ["flower_grass"],
}
const SPECIES := {
	MARSH: ["sedge", "forget_me_not", "plantain", "cotton_grass", "bank_moss", "sphagnum"],
	SHADE: ["ivy", "ampelopsis", "valley_lily", "astilbe", "hosta", "heuchera", "nightrider",
		"fiddlehead", "unfurling_fern", "emerald_fern", "maidenhair", "bronze_fern", "lady_fern"],
	NEEDLES: ["cyclamen", "lingonberry", "toadstools", "ghost_pipe", "clubmoss", "twinflower"],
	MEADOW: ["flower_grass", "lavender", "poppy", "yarrow"],
	VINES: ["porcelain_vine", "climbing_ivy", "nightshade", "honeysuckle"],
}
const NAMES := {
	"sedge": "Flowering sedge", "forget_me_not": "Water forget-me-not",
	"plantain": "Water plantain", "cotton_grass": "Cotton grass",
	"bank_moss": "Trailing bank moss", "sphagnum": "Copper sphagnum",
	"ivy": "Running ivy", "ampelopsis": "Ampelopsis elegans", "valley_lily": "Lily of the valley",
	"astilbe": "Pink astilbe", "hosta": "Blue hosta", "heuchera": "Plum heuchera",
	"nightrider": "Lilium ‘Nightrider’", "fiddlehead": "Coiled fiddleheads",
	"unfurling_fern": "Unfurling sage fern", "emerald_fern": "Emerald rosette fern",
	"maidenhair": "Teal maidenhair", "bronze_fern": "Autumn fern", "lady_fern": "Silver lady fern",
	"cyclamen": "Woodland cyclamen", "lingonberry": "Lingonberry",
	"toadstools": "Spotted toadstools", "ghost_pipe": "Ghost pipes and coral fungi",
	"clubmoss": "Staghorn clubmoss", "twinflower": "Twinflower",
	"flower_grass": "Flowering grass", "lavender": "Lavender", "poppy": "Plum poppy",
	"yarrow": "Blush yarrow", "porcelain_vine": "Climbing porcelain berry",
	"climbing_ivy": "Climbing ivy", "nightshade": "Bittersweet nightshade",
	"honeysuckle": "Woodland honeysuckle",
}
const NOTES := {
	MARSH: "Marsh margin · damp soil at the water’s edge",
	SHADE: "Woodland shade · under an awakened broadleaf",
	NEEDLES: "Needle bed · sheltered by a conifer",
	MEADOW: "Sunny meadow · in the open beside flowers",
	VINES: "Climber · woven around an awakened tree",
}


static func species(zone: String, variation: int) -> String:
	var choices: Array = SPECIES[zone]
	return choices[variation % choices.size()]


static func ground_species(zone: String, variation: int, charge: float, room: bool) -> String:
	if room and charge >= ACCENT_CHARGE:
		return species(zone, variation)
	var options: Array = COVER[zone]
	return options[variation % options.size()]


static func habitat(ground: GardenGround, graph: CircuitGraph, spot: Vector2) -> String:
	if CircuitGraph.contact_at(ground, spot).is_finite():
		return MARSH
	for site in graph.sites:
		if site.relay and CircuitGraph.root_can_link(ground, spot, site.position):
			return SHADE
	return NEEDLES if ground.has_needles(spot) else MEADOW


static func reading(kind: String) -> String:
	for zone in SPECIES:
		if kind in SPECIES[zone]:
			return NAMES[kind] + "\n" + NOTES[zone]
	return ""
