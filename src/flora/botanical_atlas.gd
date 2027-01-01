class_name BotanicalAtlas
extends RefCounted
## Stable art slots, independent of garden selection and Field Guide ordering.

const SHEET := preload("res://art/flora/botany.png")
const CELL := 160
const SLOTS := [
	"sedge", "forget_me_not", "plantain", "cotton_grass", "bank_moss", "sphagnum",
	"wood_moss", "wood_sorrel", "valley_lily", "astilbe", "hosta", "heuchera",
	"nightrider", "fiddlehead", "unfurling_fern", "emerald_fern", "maidenhair", "bronze_fern",
	"lady_fern", "cyclamen", "lingonberry", "toadstools", "ghost_pipe", "clubmoss",
	"twinflower", "flower_grass", "lavender", "poppy", "yarrow", "porcelain_vine",
	"climbing_ivy", "nightshade", "honeysuckle", "stone", "shadow",
]
static var _tiles: Dictionary[String, AtlasTexture] = {}


static func tile(kind: String) -> AtlasTexture:
	if _tiles.is_empty():
		for i in SLOTS.size():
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
