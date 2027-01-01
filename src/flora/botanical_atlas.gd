class_name BotanicalAtlas
extends RefCounted
## Stable art slots, independent of garden selection and Field Guide ordering.

const SHEET := preload("res://art/flora/botany.png")
const CELL := 160
const WHITE_ROSE_SEED := "white_rose_seed"
const SLOTS := [
	"sedge", "forget_me_not", "plantain", "cotton_grass", "bank_moss", "sphagnum",
	"wood_moss", "wood_sorrel", "valley_lily", "astilbe", "hosta", "heuchera",
	"nightrider", "fiddlehead", "unfurling_fern", "emerald_fern", "maidenhair", "bronze_fern",
	"lady_fern", "cyclamen", "lingonberry", "toadstools", "ghost_pipe", "clubmoss",
	"twinflower", "flower_grass", "lavender", "poppy", "yarrow", "porcelain_vine",
	"climbing_ivy", "nightshade", "honeysuckle", "stone", "shadow", "", # Four 80 px subtiles.
	"soft_rush", "ribbon_sedge", "woodland_millet", "shade_sedge", "wavy_hair_grass", "feather_reed_grass",
	"clover_turf", "violet_thistle", "bog_lantern_iris", "ghost_waterlily", "variegated_porcelain_berry",
	Botany.CRANBERRY, Botany.ROSE, Botany.IVY, Botany.ARROWHEAD, Botany.BLUEBERRY, Botany.HELLEBORE, WHITE_ROSE_SEED,
]
static var _tiles: Dictionary[String, AtlasTexture] = {}


# The clover plate is a flat strip of soil. Keep its slot for old records
# and the Book, but let the carpet shader supply that ground in the bank.
static func low_cover(key: String, zone: String, variation: int, shoot: int) -> String:
	if key.is_empty() or key == "clover_turf":
		return ""
	if key not in Botany.MATRIX:
		return key
	# One main spray with shorter arching companions. Alternate silhouettes
	# even on needle beds, where the saved matrix has only one species.
	if shoot > 0:
		return "ribbon_sedge" if (variation + shoot) % 2 == 0 else "shade_sedge"
	match variation % 4:
		1:
			return "ribbon_sedge"
		2:
			return "soft_rush" if zone == Botany.MARSH else "shade_sedge"
		3:
			return "woodland_millet" if zone == Botany.SHADE else "wavy_hair_grass"
	return key


static func tile(kind: String) -> AtlasTexture:
	if _tiles.is_empty():
		for i in SLOTS.size():
			if SLOTS[i].is_empty():
				continue
			var texture := AtlasTexture.new()
			texture.atlas = SHEET
			texture.region = Rect2(Vector2(i % 6, floori(i / 6.0)) * CELL, Vector2.ONE * CELL)
			_tiles[SLOTS[i]] = texture
		var zones := [Botany.MARSH, Botany.SHADE, Botany.NEEDLES, Botany.MEADOW]
		for i in zones.size():
			var grass := AtlasTexture.new()
			grass.atlas = SHEET
			grass.region = Rect2(800 + 80 * (i % 2), 800 + 80 * (i >> 1), 80, 80)
			_tiles[zones[i]] = grass
	return _tiles.get(kind)
