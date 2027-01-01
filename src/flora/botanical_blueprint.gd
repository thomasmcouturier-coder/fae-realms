class_name BotanicalBlueprint
extends RefCounted
## Shared anatomy and pigments. A plant's age, position and wind phase stay in its view.

enum Stem { NONE, UPRIGHT_STALK, ARCHING_STEM, NODDING_STEM }
enum Foliage { NONE, GRASS_TUFT, ROSETTE, COILED_FIDDLEHEAD, FRACTAL_FERN, HEART_MARBLED,
	ROUND_PAD, CUSHION, TRIFOIL, CLUBMOSS }
enum Detail { PLAIN, RUFFLED, FAN, PINNATE, REED, WOOLLY, VEINED, SPORING }
enum Crown { NONE, SPIKE, NODDING_CUP, FLAT_UMBEL, ARCHING_BELLS, PLUME, STAR_BLOOM, PUFF, CAP_CLUSTER }

var stem: Stem
var foliage: Foliage
var crown: Crown
var leaf: Color
var petal: Color
var height: float
var spread: float
var count: int
var flower_count: int
var detail: Detail
var sprite: AtlasTexture
var layer: StringName
var spawn_weight: float
var rarity_tier: StringName
var growth_form: StringName

static var _records: Dictionary[String, BotanicalBlueprint] = {}


func _init(axis: Stem, leaves: Foliage, flower: Crown, green: String, bloom: String,
		tall: float, wide: float, number: int, finish := Detail.PLAIN, override_art: AtlasTexture = null) -> void:
	stem = axis
	foliage = leaves
	crown = flower
	leaf = Color(green)
	petal = Color(bloom)
	height = tall
	spread = wide
	count = number
	flower_count = 0 if flower == Crown.NONE else number
	detail = finish
	sprite = override_art


static func lookup(kind: String) -> BotanicalBlueprint:
	if _records.is_empty():
		_register()
	return _records.get(kind)


# In plate coordinates the root is (0, 0). Spread is the radius of the foliage.
static func _register() -> void:
	_records = {
		Botany.BLUEBERRY: new(Stem.ARCHING_STEM, Foliage.ROSETTE, Crown.CAP_CLUSTER, "69864b", "565f99", 20, 13, 8),
		Botany.HELLEBORE: new(Stem.NODDING_STEM, Foliage.ROSETTE, Crown.NODDING_CUP, "59734c", "d49b9b", 21, 12, 5),
		Botany.CRANBERRY: new(Stem.ARCHING_STEM, Foliage.CUSHION, Crown.CAP_CLUSTER, "5b8247", "c7314c", 14, 13, 7),
		Botany.ROSE: new(Stem.ARCHING_STEM, Foliage.ROSETTE, Crown.STAR_BLOOM, "76864c", "fff6dd", 13, 14, 1),
		Botany.IVY: new(Stem.ARCHING_STEM, Foliage.HEART_MARBLED, Crown.NONE, "4a795e", "ede7b2", 23, 10, 6),
		Botany.ARROWHEAD: new(Stem.UPRIGHT_STALK, Foliage.ROUND_PAD, Crown.STAR_BLOOM, "75a85d", "fffef1", 12, 12, 3),
		"soft_rush": new(Stem.UPRIGHT_STALK, Foliage.GRASS_TUFT, Crown.SPIKE, "96ac64", "d7b779", 23, 10, 5),
		"ribbon_sedge": new(Stem.NONE, Foliage.GRASS_TUFT, Crown.NONE, "aac569", "b1bb67", 20, 12, 6),
		"woodland_millet": new(Stem.ARCHING_STEM, Foliage.GRASS_TUFT, Crown.PLUME, "79905b", "c6c68a", 24, 10, 4),
		"shade_sedge": new(Stem.NONE, Foliage.GRASS_TUFT, Crown.NONE, "6fa355", "97b376", 16, 11, 8),
		"wavy_hair_grass": new(Stem.ARCHING_STEM, Foliage.GRASS_TUFT, Crown.PLUME, "858557", "d5c6ad", 22, 10, 7),
		"feather_reed_grass": new(Stem.UPRIGHT_STALK, Foliage.GRASS_TUFT, Crown.PLUME, "a9b755", "e9bf66", 25, 10, 5),
		"clover_turf": new(Stem.NONE, Foliage.TRIFOIL, Crown.PUFF, "8ba553", "ffe3dc", 7, 13, 6),
		"violet_thistle": new(Stem.UPRIGHT_STALK, Foliage.ROSETTE, Crown.PUFF, "829363", "cc88de", 23, 8, 1),
		Botany.IRIS: new(Stem.UPRIGHT_STALK, Foliage.GRASS_TUFT, Crown.STAR_BLOOM, "74945c", "a888f4", 25, 11, 2),
		Botany.WATERLILY: new(Stem.NONE, Foliage.ROUND_PAD, Crown.STAR_BLOOM, "60958e", "faeafb", 12, 13, 1),
		Botany.BERRY: new(Stem.ARCHING_STEM, Foliage.HEART_MARBLED, Crown.CAP_CLUSTER, "d9dcb0", "b3cdff", 22, 10, 6),
		"sedge": new(Stem.UPRIGHT_STALK, Foliage.GRASS_TUFT, Crown.SPIKE, "81a253", "d8ae78", 24, 9, 3, Detail.REED),
		"forget_me_not": new(Stem.ARCHING_STEM, Foliage.ROSETTE, Crown.STAR_BLOOM, "629779", "91caff", 14, 10, 3),
		"plantain": new(Stem.NONE, Foliage.ROUND_PAD, Crown.NONE, "6dab84", "b3dd88", 10, 11, 4),
		"cotton_grass": new(Stem.UPRIGHT_STALK, Foliage.GRASS_TUFT, Crown.PUFF, "83a46c", "fffbec", 22, 8, 3),
		"bank_moss": new(Stem.NONE, Foliage.CUSHION, Crown.NONE, "43806b", "83b18c", 7, 12, 7, Detail.VEINED),
		"sphagnum": new(Stem.NONE, Foliage.CUSHION, Crown.NONE, "a4ac5b", "d78d6a", 10, 9, 5, Detail.WOOLLY),

		"wood_moss": new(Stem.NONE, Foliage.CUSHION, Crown.NONE, "607c49", "dcb363", 8, 10, 6, Detail.SPORING),
		"wood_sorrel": new(Stem.NONE, Foliage.TRIFOIL, Crown.NONE, "81a953", "e9e4c0", 11, 9, 3),
		"valley_lily": new(Stem.ARCHING_STEM, Foliage.ROSETTE, Crown.ARCHING_BELLS, "57914b", "fff9e4", 21, 10, 4),
		"astilbe": new(Stem.UPRIGHT_STALK, Foliage.ROSETTE, Crown.PLUME, "648556", "f0a4b8", 25, 9, 3),
		"hosta": new(Stem.NONE, Foliage.ROSETTE, Crown.NONE, "498887", "99c2a9", 16, 11, 5),
		"heuchera": new(Stem.NONE, Foliage.ROSETTE, Crown.NONE, "804859", "ce906f", 13, 10, 7, Detail.RUFFLED),
		"nightrider": new(Stem.UPRIGHT_STALK, Foliage.GRASS_TUFT, Crown.STAR_BLOOM, "528258", "5a1d38", 20, 8, 1),
		"fiddlehead": new(Stem.NONE, Foliage.COILED_FIDDLEHEAD, Crown.NONE, "80c453", "bcdc61", 16, 8, 3),
		"unfurling_fern": new(Stem.NONE, Foliage.FRACTAL_FERN, Crown.NONE, "8eb578", "b6cf8a", 21, 9, 3),
		"emerald_fern": new(Stem.NONE, Foliage.FRACTAL_FERN, Crown.NONE, "328260", "80ba56", 18, 13, 7, Detail.PINNATE),
		"maidenhair": new(Stem.NONE, Foliage.FRACTAL_FERN, Crown.NONE, "397d81", "7ac3b5", 17, 11, 4, Detail.FAN),
		"bronze_fern": new(Stem.NONE, Foliage.FRACTAL_FERN, Crown.NONE, "aa6242", "e8a451", 17, 12, 5),
		"lady_fern": new(Stem.NONE, Foliage.FRACTAL_FERN, Crown.NONE, "759b92", "ccdccc", 22, 11, 6, Detail.PINNATE),

		"cyclamen": new(Stem.NODDING_STEM, Foliage.HEART_MARBLED, Crown.NODDING_CUP, "557e61", "cf529b", 19, 10, 2),
		"lingonberry": new(Stem.NONE, Foliage.CUSHION, Crown.CAP_CLUSTER, "586b45", "b82c59", 10, 9, 4),
		"toadstools": new(Stem.UPRIGHT_STALK, Foliage.NONE, Crown.CAP_CLUSTER, "efd9b6", "d34c3a", 14, 10, 3),
		"ghost_pipe": new(Stem.NODDING_STEM, Foliage.NONE, Crown.NODDING_CUP, "d6dfce", "e6d8e5", 18, 8, 3),
		"clubmoss": new(Stem.NONE, Foliage.CLUBMOSS, Crown.NONE, "43817a", "8cba9e", 14, 9, 5),
		"twinflower": new(Stem.ARCHING_STEM, Foliage.ROUND_PAD, Crown.ARCHING_BELLS, "699457", "f2adbc", 17, 7, 2),

		"flower_grass": new(Stem.UPRIGHT_STALK, Foliage.GRASS_TUFT, Crown.FLAT_UMBEL, "869943", "f9e69e", 10, 10, 3),
		"lavender": new(Stem.UPRIGHT_STALK, Foliage.GRASS_TUFT, Crown.SPIKE, "658574", "a88bde", 25, 7, 3),
		"poppy": new(Stem.NODDING_STEM, Foliage.ROSETTE, Crown.NODDING_CUP, "63935b", "973f78", 21, 10, 1),
		"yarrow": new(Stem.UPRIGHT_STALK, Foliage.ROSETTE, Crown.FLAT_UMBEL, "869955", "ffe1c2", 18, 9, 2),
	}
	for kind in _records:
		var record := _records[kind]
		record.layer = &"matrix" if kind in Botany.MATRIX else &"focal"
		if kind == Botany.IVY:
			record.layer = &"climber"
		record.spawn_weight = Botany.weight(kind) / 100.0
		record.rarity_tier = Botany.rarity(kind)
		record.growth_form = Botany.growth_form(kind)
		if record.sprite == null:
			record.sprite = BotanicalAtlas.tile(kind)
