# Fae Realms — Botanical atlas audit and Gemini calibration

**2 January 2027 · Godot 4.8 Compatibility · `responseve-circuits` · `eaddc7d` · Milestone 10I**

This document records the atlas before the vegetation restyle. It accompanies the [art direction guide](FAE_REALMS_ART_DIRECTION.md) and [mature-garden addendum](FAE_REALMS_ART_DIRECTION_ADDENDUM.md). The [flora contract](../../src/flora/CONTRACT.md), [core contract](../../src/core/CONTRACT.md) and [reflection contract](../../src/reflection/CONTRACT.md) govern live behavior.

**For the first Gemini sheet, start with [the six-subject brief](#7-gemini-calibration-sheet) and [the proposed pixel budgets](#6-proposed-pixel-budgets).** Sections 1–4 describe the shipped implementation. Section 5 compares it with the requested artwork. Sections 6–8 are recommendations awaiting visual approval.

| Question | Finding |
|---|---|
| Can the existing species be restyled in place? | Yes. All 54 slots are occupied, including 50 botanical identities and four utility or material cells. The six ferns already have individual slots. |
| Why do grasses compete with flowers? | The six main matrix grasses measure 130–131 px high at half opacity. The thistle and iris measure 131 and 132 px. |
| Why do some plants appear to hover? | The builder adds a shadow, soil fade and miniature tuft to 37 tiles. Each focal root then receives another shadow and two habitat tufts in the scene. |
| Where should roots sit? | The documented soil line is near (80, 144). The actual full-cell land pivot is (80, 145.6). Aim for the anatomical root at (80, 146) during packing. |
| What sets the scale? | At 1152 × 648 the starter broadleaf rises about 233 px above its root and Solar Burgundy is about 62 px tall. Aim for 14–20 px matrix grasses and 30–37 px tall focal shoots. |
| What requires extra storage? | Independently selectable alternative shoots, fronds, buds, ground accents and effect masks. Approval plates can stay in the source collection. |

## Contents

1. [Atlas layout and import](#1-atlas-layout-and-import)
2. [Source sheets and preparation](#2-source-sheets-and-preparation)
3. [Slot register and measured bounds](#3-slot-register-and-measured-bounds)
4. [Game scale, lighting and wind](#4-game-scale-lighting-and-wind)
5. [Section 9 coverage and gaps](#5-section-9-coverage-and-gaps)
6. [Proposed pixel budgets](#6-proposed-pixel-budgets)
7. [Gemini calibration sheet](#7-gemini-calibration-sheet)
8. [Expansion options and review](#8-expansion-options-and-review)

## 1. Atlas layout and import

The [shipped atlas](../../art/flora/botany.png) matched the Git blob at the audited commit, `55dc5d92d0a62e4269dedd48926d06d5c6253c4e2aa1e3cb225c0ab746bc0f2c`. The measurements below describe that version. Links to artwork resolve to the current working copy.

| Property | Measured value |
|---|---|
| Format | RGBA, 8 bits per channel |
| Canvas | 960 × 1440 px, 1,382,400 pixels |
| Grid | 6 columns × 9 rows, 160 × 160 px per cell |
| Occupancy | 54 of 54 cells. Slot 35 contains four 80 × 80 regions. |
| Whole-image alpha > 0 bounds | 960 × 1413 px, with outer margins 0 / 14 / 0 / 13 in left / top / right / bottom order |
| Estimated uncompressed RGBA8 memory | 5.27 MiB at base resolution, approximately 7.03 MiB with a full mip chain |

[BotanicalAtlas](../../src/flora/botanical_atlas.gd) uses zero-based row-major indexing. For slot `i`, column = `i % 6`, row = `floor(i / 6)`, and tile origin = `(column × 160, row × 160)`. The four tuft regions use explicit coordinates.

### Grid at a glance

| Row | Column 0 | Column 1 | Column 2 | Column 3 | Column 4 | Column 5 |
|---:|---|---|---|---|---|---|
| 0 | 0 Sedge | 1 Forget-me-not | 2 Plantain | 3 Cotton grass | 4 Bank moss | 5 Sphagnum |
| 1 | 6 Wood moss | 7 Sorrel | 8 Valley lily | 9 Astilbe | 10 Hosta | 11 Heuchera |
| 2 | 12 Nightrider | 13 Fiddlehead | 14 Unfurling | 15 Emerald fern | 16 Maidenhair | 17 Bronze fern |
| 3 | 18 Lady fern | 19 Cyclamen | 20 Lingonberry | 21 Toadstools | 22 Ghost pipes | 23 Clubmoss |
| 4 | 24 Twinflower | 25 Flower grass | 26 Lavender | 27 Poppy | 28 Yarrow | 29 Porcelain vine |
| 5 | 30 Ivy | 31 Nightshade | 32 Honeysuckle | 33 Stone | 34 Shadow | 35 Four tufts |
| 6 | 36 Soft rush | 37 Ribbon sedge | 38 Woodland millet | 39 Shade sedge | 40 Hair grass | 41 Reed grass |
| 7 | 42 Clover | 43 Thistle | 44 Iris | 45 Waterlily | 46 Porcelain berry | 47 Cranberry |
| 8 | 48 White rose | 49 Variegated ivy | 50 Arrowhead | 51 Blueberry | 52 Hellebore | 53 Rose seed |

### Padding and filtering

There is no universal transparent gutter. On all 37 cells prepared by `ground_tile()`, the maximum alpha on the left, right and bottom edges is respectively 3, 4 and 1 out of 255. This faint shadow extends the literal bounds to the cell edges. Across the 50 botanical cells, the smallest margins at alpha ≥128 are 6 left, 13 top, 6 right and 11 bottom. These minima occur on different tiles.

[Import settings](../../art/flora/botany.png.import) enable lossless compression, mipmaps and alpha-border correction. Premultiplied alpha and alpha-test coverage preservation are disabled. [PondBank](../../pond_bank.tscn) uses linear mipmapped filtering (`texture_filter = 4`) on the undergrowth, flora and water nodes.

For the next packing pass, aim for 10–12 genuinely transparent pixels around ordinary 160 px tiles. Inspect the lower mip levels on light and dark backgrounds. Keep a soft contact shadow available separately in slot 34.

## 2. Source sheets and preparation

The offline [botany builder](../../tools/art/prepare_botany.py) reads the [character-design studies](../inspo/character-designs/). The [art build notes](../../tools/art/README.md) describe the other outputs. The botany builder also writes Burgundy, climbers and seed faces, so running the whole builder would affect more than this atlas.

### Background, trimming and ink

- `paper()` converts to RGB and reconstructs alpha with `clip((246 − min(R,G,B)) / 27, 0, 1)`. It then removes estimated white contamination from partial edges. Existing alpha is discarded.
- A minimum RGB channel of 246 or higher becomes fully transparent. At 240, 235, 230 and 225 the reconstructed coverage is approximately 22%, 41%, 59% and 78%. At 219 or lower it is opaque.
- The sampled source PNGs have opaque alpha and near-white RGB backgrounds. Pure white `#FFFFFF` is the safest export for this path. Transparent PNGs need an alpha-preserving input path before direct use. Hidden RGB can otherwise become visible.
- Pale highlights, cream variegation and ivory petals need inspection. Woodland flowers have hand-selected opaque patches. The rose has a custom polygon and a closed-contour fill for the pale blossom. The detached rose stalk is excluded.
- `trim()` finds bounds at alpha >80. The ground path uses >5. Foliage extraction from painted wood applies color selection and alpha >35. These thresholds serve different purposes.
- The tree and older flower builder, [prepare_bank_art.py](../../tools/art/prepare_bank_art.py), asserts 1344 × 756 JPEG inputs and uses boundary flood filling, reviewed interior pockets and polygon masks. Its extraction rules differ from `paper()`.
- [woodland.py](../../tools/art/woodland.py) paints the fixed backdrop. [carpet.py](../../tools/art/carpet.py) reproduces the older grass carpet. The live bank uses [GroundCarpet](../../src/flora/ground_carpet.gd) and its [shader](../../src/flora/carpet.gdshader) for a cached habitat wash.

### Packing paths

All thumbnail fits use Lanczos reduction, preserve aspect ratio and leave undersized inputs at their original scale. Positions below are cell-local. Bottom edges are exclusive before the rim is added.

| Path and slots | Maximum artwork box | Alignment | Processing |
|---|---:|---|---|
| `ground_tile()` · 0–10, 12–28, 36–44 | 138 × 131 | Center X, bottom 147 | Alpha >5 crop, color ×1.24, brightness ×1.12, 5 × 5 rim at 65%, soil fade, shadow and tuft |
| `study_tile(soil=True)` · 11, 47, 49, 51, 52 | 138 × 132 | Center X, bottom 146 | Pale exposed-edge repair, 3 × 3 rim, 14 px soil fade ending at y=148 |
| `study_tile()` · 48 | 138 × 132 | Center X, bottom 146 | Same edge repair and rim, no soil fade |
| `study_tile(centered=True)` · 50, 53 | 138 × 132 | Center X and Y | Aquatic arrowhead and brown sanctuary seed |
| `vine_portrait()` · 29–32 | 136 × 132 | Center X, bottom 146 | 20 px feather, color ×1.16, brightness ×1.12, 3 × 3 rim at 36% |
| `tile()` · 33, 46 | 136 × 127 | Center X, bottom 146 | Color ×1.22, brightness ×1.13, 7 × 7 rim |
| Waterlily · 45 | 146 × 136 | Center X and Y | Color ×1.25, 3 × 3 rim |
| Shadow · 34 | 160 × 160 | Center (80, 80) | Generated Gaussian, maximum alpha 139 |
| Habitat tufts · 35 | 70 × 68 in each 80 × 80 region | Center X, bottom 74 | 5 px feather |

The standard rim expands alpha behind the plant in warm brown `#3b3532`. The ground path fades the bottom over roughly 30 px with a sinusoidal edge, adds a green `#203420` Gaussian centered on (80, 140) at peak alpha 144 and tucks in a grass sprite up to 46 px wide and 32–44 px high. That treatment survives later downscaling. Finished storybook contours and compact soil-free shoots should be reviewed before reapplying it.

### Root registration

The builder trims and centers the bounding box, then aligns the bottom to a fixed row. It does not identify the plant's anatomical root. An asymmetric fern can therefore appear to pivot beside its actual stem.

[UndergrowthView._stamp()](../../src/flora/undergrowth_view.gd#L81) assigns `sprite.offset.y = -0.41 * size.y` to every stamp except the shadow. With a centered sprite the effective pivot is 91% down the texture.

| Drawing path | Effective pivot or alignment |
|---|---|
| Full land tile | (80, 145.6), with soil transition near y=144 |
| Habitat tuft | (40, 72.8) within its 80 px region |
| Shadow | (80, 80), stamped one game pixel above the focal root |
| Arrowhead and waterlily | Centered art in `Rect2(-18, -20, 36, 36)` under the clipped water layer |
| Sanctuary seed | Centered attachment |
| Independent ivy stalk | Trunk-relative rectangle with 91% of its height above the local pivot |

### Measured input resolutions

The botany builder uses named sources and hand-authored rectangles. A replacement sheet of different dimensions needs updated crop coordinates or a regular-grid input path.

| Original study or group | Width × height in px |
|---|---:|
| `fern-variations.jpg`, `moss-study.jpg`, `woodland-vine-chaotic.jpg`, `pine-undergrowth.jpg` | 1344 × 756 |
| `lakeside-marshy-undergrowth.png` | 1344 × 319 |
| `woodland-undergrowth.png` | 1344 × 274 |
| `pine-undergrowth.png` | 1344 × 381 |
| `red-and-meadow.png` | 1344 × 427 |
| `undergrowth.jpg`, `ground-rose-bush.png` | 1152 × 864 |
| `thistle.png` | 395 × 864 |
| `kiara-sanctuary.jpg` | 864 × 1152 |
| `ghost-pipes.png` | 883 × 366 |
| `blueberry-bush.png`, `cranberry-bush.png` | 461 × 756, 356 × 756 |
| `heuchera.png`, `hellebore.png` | 266 × 756, 429 × 756 |
| `ivy-variegata.png`, `arrowhead.png` | 226 × 756, 299 × 756 |
| `bog-lantern-iris.png`, `nymphaea-ghost-waterlily.png` | 660 × 756, 706 × 756 |
| `ampelopsis.png`, `lilium-nightrider.png` | 705 × 750, 697 × 756 |
| `white-groundcover-rosebush-rosehip-seed.png` | 680 × 473 |

The grass sheets contain five consecutive subjects each. `row()` slices the full sheet height between successive X boundaries. The last column below gives the four gaps measured between adjacent trimmed subjects at alpha >80.

| Sheet | Size | X boundaries | Gaps in px |
|---|---:|---|---|
| `pond-marsh-grasses.png` | 864 × 318 | 20, 224, 309, 537, 627, 849 | 26, 17, 0, 18 |
| `woodland-grasses.png` | 864 × 285 | 28, 230, 335, 537, 631, 842 | 0, 25, 0, 12 |
| `pine-forest-grasses.png` | 864 × 248 | 20, 228, 329, 542, 628, 844 | 9, 24, 20, 20 |
| `meadow-grasses.png` | 864 × 303 | 25, 237, 324, 539, 633, 836 | 3, 18, 13, 19 |

The fern crops begin at x=62, 450 and 861, each 404 px wide. The two vertical intervals are [55, 365) and [375, 706). There is no enforced minimum source margin or sheet-layout detection.

## 3. Slot register and measured bounds

The register combines [atlas lookup](../../src/flora/botanical_atlas.gd), [blueprint records](../../src/flora/botanical_blueprint.gd#L52), [habitat pools and growth forms](../../src/flora/botany.gd#L148), and the actual drawing paths. Headings group entries by the code's growth form. Habitat describes registration. Matrix companions can borrow artwork across habitats.

**How to read the tables**

- **Bounds** are the smallest rectangle containing every pixel with alpha >0. **Core** repeats the measurement at alpha ≥128 to make faint shadows less dominant. Both are width × height in atlas pixels. Core can still include painted ground, tuft and shadow pixels.
- **Padding** gives transparent left / top / right / bottom margins at alpha >0. PIL bounds use exclusive right and bottom edges. The measured horizontal reach from x=80 is `80 − left` and `80 − right`.
- **Soil** gives reach above y=144 and signed extent below it, calculated as `144 − top` and `16 − bottom`. A dash marks a centered, non-soil or composite region. Independent ivy stalks use the comparable 91% pivot.
- Ordinary land focal cells supply the mature illustration and may also be rescaled as younger shoots. The current atlas has no independent juvenile, flower-only, bud-only or botanical glow-mask cells.

### Ground · `ground`

| Slot (col,row) | ID | Habitat | Role or variant | Bounds | Padding | Soil ↑/↓ | Core |
|---|---|---|---|---:|---|---|---:|
| 4 (4,0) | `bank_moss` | Marsh | Trailing bank moss | 160×125 | 0/35/0/0 | 109/+16 | 139×110 |
| 5 (5,0) | `sphagnum` | Marsh | Copper moss cushion | 160×98 | 0/62/0/0 | 82/+16 | 140×83 |
| 6 (0,1) | `wood_moss` | Shade | Woodland moss cushion | 160×111 | 0/49/0/0 | 95/+16 | 128×90 |
| 20 (2,3) | `lingonberry` | Needles | Berry cushion | 160×94 | 0/66/0/0 | 78/+16 | 136×79 |
| 23 (5,3) | `clubmoss` | Needles | Staghorn ground spray | 160×120 | 0/40/0/0 | 104/+16 | 139×104 |
| 25 (1,4) | `flower_grass` | Meadow | Flowering mound | 160×92 | 0/68/0/0 | 76/+16 | 134×77 |
| 42 (0,7) | `clover_turf` | Meadow | Legacy matrix and Book | 160×50 | 0/110/0/0 | 34/+16 | 136×32 |
| 47 (5,7) | `cranberry_bush` | Marsh, needles | Spreading berry bush | 140×121 | 10/26/10/13 | 118/+3 | 140×115 |

### Broad leaf · `broad_leaf`

| Slot (col,row) | ID | Habitat | Role or variant | Bounds | Padding | Soil ↑/↓ | Core |
|---|---|---|---|---:|---|---|---:|
| 2 (2,0) | `plantain` | Marsh | Rounded aquatic leaves on land | 160×122 | 0/38/0/0 | 106/+16 | 140×107 |
| 7 (1,1) | `wood_sorrel` | Shade | Low trefoil | 160×89 | 0/71/0/0 | 73/+16 | 135×73 |
| 10 (4,1) | `hosta` | Shade | Blue rosette | 160×111 | 0/49/0/0 | 95/+16 | 140×95 |
| 11 (5,1) | `heuchera` | Shade | Plum rosette and bells | 117×134 | 21/13/22/13 | 131/+3 | 117×128 |
| 45 (3,7) | `ghost_waterlily` | Shallows | Mythic bloom and floating pad | 148×89 | 6/35/6/36 | — | 148×89 |
| 46 (4,7) | `variegated_porcelain_berry` | Vines | Mythic hanging berry spray | 115×133 | 22/16/23/11 | — | 115×133 |
| 49 (1,8) | `climbing_ivy_variegated` | Shade, trunk | Sanctuary ivy stalk | 76×134 | 42/13/42/13 | 131/+3 | 76×128 |
| 50 (2,8) | `arrowhead` | Shallows | Floating flowering shoot | 109×134 | 25/13/26/13 | — | 109×134 |
| 51 (3,8) | `blueberry` | Needles | Branching berry shrub | 138×134 | 11/13/11/13 | 131/+3 | 138×128 |

### Arching fern · `arching_fern`

| Slot (col,row) | ID | Habitat | Role or variant | Bounds | Padding | Soil ↑/↓ | Core |
|---|---|---|---|---:|---|---|---:|
| 13 (1,2) | `fiddlehead` | Shade | Curled fiddleheads | 160×146 | 0/14/0/0 | 130/+16 | 109×131 |
| 14 (2,2) | `unfurling_fern` | Shade | Partially open sage fern | 160×123 | 0/37/0/0 | 107/+16 | 142×109 |
| 15 (3,2) | `emerald_fern` | Shade | Mature green rosette | 160×111 | 0/49/0/0 | 95/+16 | 141×96 |
| 16 (4,2) | `maidenhair` | Shade | Teal fan leaves | 160×141 | 0/19/0/0 | 125/+16 | 142×127 |
| 17 (5,2) | `bronze_fern` | Shade | Copper autumn fern | 160×115 | 0/45/0/0 | 99/+16 | 142×101 |
| 18 (0,3) | `lady_fern` | Shade | Silver lady fern | 160×129 | 0/31/0/0 | 113/+16 | 141×113 |

### Upright focal plants · `upright_bloom`

| Slot (col,row) | ID | Habitat | Role or variant | Bounds | Padding | Soil ↑/↓ | Core |
|---|---|---|---|---:|---|---|---:|
| 0 (0,0) | `sedge` | Marsh | Flowering sedge | 160×146 | 0/14/0/0 | 130/+16 | 124×132 |
| 1 (1,0) | `forget_me_not` | Marsh | Blue flowering rosette | 160×137 | 0/23/0/0 | 121/+16 | 140×123 |
| 3 (3,0) | `cotton_grass` | Marsh | Ivory seed heads | 160×146 | 0/14/0/0 | 130/+16 | 110×132 |
| 8 (2,1) | `valley_lily` | Shade | Arching bells | 160×146 | 0/14/0/0 | 130/+16 | 98×131 |
| 9 (3,1) | `astilbe` | Shade | Pink plume | 160×146 | 0/14/0/0 | 130/+16 | 88×131 |
| 12 (0,2) | `nightrider` | Shade | Mythic burgundy lily | 160×146 | 0/14/0/0 | 130/+16 | 105×132 |
| 19 (1,3) | `cyclamen` | Needles | Nodding flower cluster | 160×133 | 0/27/0/0 | 117/+16 | 139×118 |
| 21 (3,3) | `toadstools` | Needles | Stationary fungus cluster | 160×139 | 0/21/0/0 | 123/+16 | 138×124 |
| 22 (4,3) | `ghost_pipe` | Needles | Mythic ivory cluster | 160×146 | 0/14/0/0 | 130/+16 | 136×131 |
| 24 (0,4) | `twinflower` | Needles | Paired arching bells | 160×110 | 0/50/0/0 | 94/+16 | 141×95 |
| 26 (2,4) | `lavender` | Meadow | Flower spikes | 160×146 | 0/14/0/0 | 130/+16 | 86×131 |
| 27 (3,4) | `poppy` | Meadow | Nodding plum bloom | 160×146 | 0/14/0/0 | 130/+16 | 103×132 |
| 28 (4,4) | `yarrow` | Meadow | Blush umbels | 160×146 | 0/14/0/0 | 130/+16 | 92×130 |
| 43 (1,7) | `violet_thistle` | Meadow | Cropped thistle bloom | 160×146 | 0/14/0/0 | 130/+16 | 94×131 |
| 44 (2,7) | `bog_lantern_iris` | Marsh | Mythic iris on dry ground | 160×146 | 0/14/0/0 | 130/+16 | 112×132 |
| 48 (0,8) | `white_groundcover_rose` | Shade | Sanctuary rose, one bloom | 140×74 | 10/73/10/13 | 71/+3 | 140×74 |
| 52 (4,8) | `hellebore` | Shade | Nodding pink blooms | 130×134 | 15/13/15/13 | 131/+3 | 130×128 |

### Matrix grasses · `upright_bloom`

| Slot (col,row) | ID | Habitat | Role or variant | Bounds | Padding | Soil ↑/↓ | Core |
|---|---|---|---|---:|---|---|---:|
| 36 (0,6) | `soft_rush` | Marsh | Upright rush matrix | 160×146 | 0/14/0/0 | 130/+16 | 99×131 |
| 37 (1,6) | `ribbon_sedge` | Marsh | Arching matrix and companion | 160×146 | 0/14/0/0 | 130/+16 | 134×131 |
| 38 (2,6) | `woodland_millet` | Shade | Seed spray matrix | 160×146 | 0/14/0/0 | 130/+16 | 116×131 |
| 39 (3,6) | `shade_sedge` | Shade | Arching matrix and companion | 160×145 | 0/15/0/0 | 129/+16 | 140×131 |
| 40 (4,6) | `wavy_hair_grass` | Needles | Needle-bed matrix | 160×146 | 0/14/0/0 | 130/+16 | 111×130 |
| 41 (5,6) | `feather_reed_grass` | Meadow | Golden reed matrix | 160×146 | 0/14/0/0 | 130/+16 | 112×131 |

### Original climber portraits · vines

| Slot (col,row) | ID | Habitat | Role or variant | Bounds | Padding | Soil ↑/↓ | Core |
|---|---|---|---|---:|---|---|---:|
| 29 (5,4) | `porcelain_vine` | Vines | Ordinary porcelain berry portrait | 131×134 | 14/13/15/13 | — | 119×121 |
| 30 (0,5) | `climbing_ivy` | Vines | Green ivy portrait and stalk | 112×134 | 24/13/24/13 | 131/+3 | 98×122 |
| 31 (1,5) | `nightshade` | Vines | Nightshade portrait | 134×133 | 12/14/14/13 | — | 119×118 |
| 32 (2,5) | `honeysuckle` | Vines | Honeysuckle portrait | 134×132 | 13/14/13/14 | — | 120×118 |

### Utility and material cells

| Slot (col,row) | ID | Habitat | Role or variant | Bounds | Padding | Soil ↑/↓ | Core |
|---|---|---|---|---:|---|---|---:|
| 33 (3,5) | `stone` | Shore | Mossy shore stone | 142×99 | 9/50/9/11 | — | 142×99 |
| 34 (4,5) | `shadow` | Land | Contact shadow | 160×125 | 0/18/0/17 | — | 23×17 |
| 35 (5,5) | Zone keys | All four | Four tufts combined | 132×146 | 13/7/15/7 | — | 128×135 |
| 53 (5,8) | `white_rose_seed` | Sanctuary | Brown plantable sanctuary seed | 83×134 | 38/13/39/13 | — | 83×134 |

### Slot 35 · habitat grass stamps

The empty string at index 35 reserves four 80 × 80 regions. Margins are relative to the individual region.

| Region | Key | Atlas origin | Bounds | Padding | Core |
|---|---|---|---:|---|---:|
| 35A | `marsh` | (800,800) | 44×66 | 18/7/18/7 | 40×55 |
| 35B | `shade` | (880,800) | 41×64 | 19/9/20/7 | 37×42 |
| 35C | `needles` | (800,880) | 54×66 | 13/7/13/7 | 50×62 |
| 35D | `meadow` | (880,880) | 50×66 | 15/7/15/7 | 46×62 |

### How the register maps to play

- [FieldGuide](../../src/ui_guide/field_guide.gd#L264) draws the shared species plate in a 54 × 54 px square. Changes to a runtime illustration also affect its Book portrait unless the lookup is split.
- Slots 13–18 are six distinct discovery identities. Fiddleheads and unfurling ferns have their own records. Additional life-stage art should keep the existing IDs.
- `toadstools` and `white_groundcover_rose` use the default `upright_bloom` classification. The first has zero wind and the second has a single spreading plate. Classification affects selection and should remain stable during an art pass.
- Slots 46 and 49 are classified as `broad_leaf` and drawn on trees. The original four climbers in slots 29–32 are registered in the vines species list without individual blueprint records. The generic classifier would fall back to `upright_bloom` for them.
- Slot 42 remains available to historical records and the Book. The land view substitutes `ribbon_sedge` for live clover art, then applies the low-cover variation rules. [BankReeds](../../src/core/bank_reeds.gd#L74) uses slot 33 on larger shoreline stones.
- The [sanctuary](../../src/core/garden_sanctuary.gd) is live in 10I. Slot 48 is a planted, single-root rose with exactly one open flower, excluded from autonomous draws. Slot 49 marks only the chosen stalk. Slot 53 is a centered material without a Book species entry. Keep the detached single rose stalk unused.

## 4. Game scale, lighting and wind

### Mature reference plants at 1152 × 648

[PondBank](../../src/core/pond_bank.gd#L5) defines the garden bounds and [registers the starter plants](../../src/core/pond_bank.gd#L72). At default play resolution one garden unit corresponds to one screen pixel. The figures below project occupied source pixels through the current draw transforms. They are geometric estimates, rounded to tenths of a pixel. Filtering, animation and final rasterization can move the visible edge. No new game capture or import was run for this audit.

| Subject | Texture | Alpha >0 source bounds | Projected width × height in game px |
|---|---:|---:|---:|
| Starter broadleaf crown | 316 × 248 | 309 × 243 | 147.6 × 124.9 |
| Starter broadleaf through painted roots | Composite | Composite | 147.6 × 238.9 |
| Starter broadleaf with feeder-root crystals | Composite | Composite | 147.6 × 264.9 |
| Mature pine, smallest variation | 320 × 400 | 184 × 305 | 92.3 × 152.1 |
| Mature pine, largest variation | 320 × 400 | 184 × 305 | 106.4 × 175.4 |
| Solar Burgundy body, upright | 156 × 194 | 148 × 194 | 41.7 × 62.0 |
| Starter Burgundy body, time zero | 156 × 194 | 148 × 194 | 42.1 × 62.2 |
| Starter Burgundy with side cup | Composite | Composite | About 53 × 62 |

These comparisons exclude ground shadows, temporary effects, light halos and carried materials. Use height **above the root** when judging neighboring plants. The starter broadleaf reaches about 233.4 px above its root. The larger total height includes roots and crystals below the soil line.

**Broadleaf.** [BroadleafView](../../src/flora/broadleaf_view.gd) assembles the crown, trunk, roots, branches and crystals. [BroadleafContext](../../src/flora/broadleaf_context.gd) adjusts them for growth, shore and nearby trees. The reference uses a mature, unawakened tree at (392, 290), variation 33, time zero, with no neighboring broadleaf. The pond polygon gives about 72.65 px to shore and 152.56 px of upward canopy clearance, so this tree has no shore compression. A younger neighboring tree can have a mature scale factor of 0.72–0.88.

| Broadleaf component | Texture size | Base drawing size before posture |
|---|---:|---:|
| Crown | 316 × 248 | 158 × 124 |
| Trunk | 180 × 208 | 90 × 104 |
| Roots | 180 × 80 | 90 × 40 |
| Crystal | 60 × 86 | 10 × 14 |
| Hanging vine | 34 × 114 | 18 × variable |

**Pine.** [PineView](../../src/flora/pine_view.gd) uses [pine_full_young.png](../../placeholder_art/tree_art/pine_full_young.png). Mature nominal height `H = 150 + variation_seed % 24` ranges from 150 to 173. The full drawing rectangle is `1.07H × 1.33H`, or 160.50 × 199.50 through 185.11 × 230.09 px. The visible width and height use 184/320 and 305/400 of those dimensions.

**Solar Burgundy.** [FlowerView](../../src/flora/flower_view.gd#L130) draws [burgundy.png](../../art/flora/burgundy.png) into `Rect2(-19, -62, 44, 62)`. The starter at (500, 222) uses variation 22 and a short side fork. The socket, budding material and water runner are separate. This flower is the most useful height reference for keeping a player-planted bloom prominent among mature undergrowth.

### Land shoots and colonies

[UndergrowthView](../../src/flora/undergrowth_view.gd) derives a drawing size for each shoot. [Botany.rhizomes()](../../src/flora/botany.gd#L362) supplies two to four roots with individual scale from 0.65 to 1.10. [ClusterContext](../../src/flora/cluster_context.gd) samples nearby vegetation within 140 px. [FloraRenderer](../../src/flora/flora_renderer.gd) applies the cached context when the structure changes.

```text
phase         = (variation_seed % 991) × 0.41
base width    = 1.18 × (29 + 2 × sin(phase))
focal side    = 40 × root scale × base width / 30
visible height before rotation = core height × focal side / 160 × posture height × unfurl
```

| Quantity | Value |
|---|---:|
| Base width | 31.86–36.58 px, reference 34.22 |
| Mature focal drawing square before contextual adjustment | 27.61–53.65 px, reference 45.63 |
| Reference focal conversion | 0.2852 game px per atlas px, about 3.51 atlas px per game px |
| Contextual width | ×0.84–1.24 |
| Contextual height | ×0.84–1.42 |
| Lean | Up to 8° either way |
| Unfurl | ×0.20–1.00 over 24 light steps |
| Mathematical outer height envelope of the mature focal square | 23.2–76.2 px before rotation, combining independent extremes |

The reference calculation uses root scale 1, neutral sinusoidal variation, a fully open shoot and no contextual stretch. Matrix figures use the midpoint 0.90 of the additional 0.82–0.98 multiplier. The extremes describe a drawing square. Visible pixels occupy only part of it.

| Role | Drawing dimensions or rule |
|---|---|
| Ordinary focal root | Rear habitat tuft 16 × 12, shadow 33 × 10, species square 40 × 40, front habitat tuft 13 × 8, all multiplied by the shared root factor |
| Main matrix shoot | Height 36 before root and matrix factors |
| Matrix companions | Height 20–28 before factors |
| Borrowed young shoots | Reuse host art at heights 30 or 23 before factors |
| Low-cover width | Height × `(0.96 + 0.12 × cos(phase + shoot index))` |
| Sanctuary rose | Single 61.33 × 61.33 square at maturity, without ordinary posture adjustments |
| Aquatic plate | 36 × 36 scaled by 34/30 to 40.8 × 40.8, clipped by water |
| Sanctuary seed | 34 × 34 centered square, separate glimmer |

A four-root focal colony can have 16 atlas sprites, including four copies of the complete botanical study. Some of those studies already contain painted tufts and shadows. Compact shoots and independently drawn companions would let the existing local composition system assemble a more natural colony while keeping one inspectable owner.

### Current projected core heights

| Group | Measured core height in atlas px | Reference visible height in game px |
|---|---:|---:|
| Ground, excluding legacy clover | 77–115 | 22.0–32.8 |
| Terrestrial broad leaf | 73–128 | 20.8–36.5 |
| Arching fern | 96–131 | 27.4–37.4 |
| Upright focal, excluding sanctuary rose | 95–132 | 27.1–37.6 |
| Main matrix grasses | 130–131 | 30.0–30.3 |
| White groundcover rose | 74 | 28.4 |
| Ghost waterlily | 89 | 22.7 |
| Arrowhead | 134 | 34.2 |
| White rose seed | 134 | 28.5 |

| Reference illustration | Projected core width × height in game px |
|---|---:|
| Trailing bank moss | 39.6 × 31.4 |
| Violet thistle | 26.8 × 37.4 |
| Bog-lantern iris | 31.9 × 37.6 |
| Blueberry | 39.4 × 36.5 |
| Cranberry | 39.9 × 32.8 |
| Emerald fern | 40.2 × 27.4 |
| Toadstools | 39.4 × 35.4 |
| White rose | 53.7 × 28.4 |

At this reference scale the main grass reaches about 80% of a tall focal flower's height. The trailing moss reaches 31.4 px and currently receives full wind. The source is a hanging fragment from the moss study. Commissioning a low, soil-hugging silhouette and reducing its wind response would address both aspects.

### Climbers and trunk moss

[climbers.png](../../art/flora/climbers.png) is 1280 × 3584 px. Four growth stages each occupy 1280 × 896 px. Each stage contains four 320 × 448 climber cells above three trunk-moss cells and a utility cell. In the first section the utility cell holds two hanging bough variants per species, each 160 × 112 px. The builder feathers and overlaps the growth sections along a curved distance field.

[The trunk renderer](../../src/flora/broadleaf_view.gd#L182) scales whole sections from lower pivots. The following measurements composite all four grown layers in memory. The local drawing rectangles are 72 × 105 for vines and 44 × 70 for trunk moss, before tree posture.

| Mature composite | Alpha >0 bounds in source px | Visible height in local game px |
|---|---:|---:|
| Porcelain vine | 299 × 358 | 83.9 |
| Woodland ivy | 248 × 342 | 80.2 |
| Nightshade | 265 × 365 | 85.5 |
| Honeysuckle | 278 × 312 | 73.1 |
| Trunk moss A | 189 × 245 | 38.3 |
| Trunk moss B | 272 × 238 | 37.2 |
| Trunk moss C | 189 × 220 | 34.4 |

The independent green ivy and marked sanctuary stalks use botany slots 30 and 49, respectively. Their local widths are 36 and 52 px, with height `37 + 40 × shown age` before rotation and tree scaling. The marked stalk uses a warm multiplier of (1.42, 1.37, 1.22). Slot 46 supplies two additional berry sprays. Replacing a Book portrait alone will not replace the four growth sections.

### Ink, light and alpha

The [undergrowth shader](../../src/flora/undergrowth.gdshader) samples the texture before shade and hover. It computes `L = dot(RGB, (0.2126, 0.7152, 0.0722))`, then blends toward `#28362e` by `0.72 × (1 − smoothstep(0.06, 0.18, L))`. Below 0.06 the blend reaches 72%. At 0.18 and above it is zero.

| Color | Use | Luminance using the shader coefficients |
|---|---|---:|
| `#000000` | Black | 0.000 |
| `#162423` | Contact shadow | 0.129 |
| `#28362e` | Moss charcoal target | 0.198 |
| `#3b3532` | Builder ink | 0.212 |
| `#203420` | Baked ground shadow | 0.182 |

The existing warm brown rim lies above the ink cutoff. Its unfiltered color passes through unchanged before environmental tinting. A visibly dark contour can therefore persist even with the shader enabled.

[Land modulation](../../src/flora/undergrowth_view.gd#L99) shares `self_modulate = Color(0.62, 0.79, 0.89)`, approximately `#9ec9e3`. Each stamp receives `open_light = layout.tint / ClusterContext.SHADE`. This preserves common modulation for batching and varies the effective tint per instance.

| Condition | RGB treatment |
|---|---|
| Open clearing | Approximately original colors before density and hover |
| Full shade | ×(0.62, 0.79, 0.89) |
| Dense vegetation | Up to 8% additional darkening |
| Cluster hover | ×(1.32, 1.28, 1.12) |
| Sanctuary rose shoot | White self-modulation and ×(1.20, 1.15, 1.08) open light |

The [water pads](../../src/reflection/bank_water.gd) and tree-mounted climbers follow separate drawing paths. The land shader has no alpha discard. Half opacity is an audit threshold only. Keep leaf interiors solid, preserve controlled edge antialiasing and avoid baked lighting. A 3.5 px atlas contour becomes approximately one screen pixel at the reference focal scale.

### Wind

```text
phase = dot(root, (0.042, 0.029)) + wind_time × 1.35
wind  = 0.044 × sin(phase) + 0.017 × sin(phase × 2.37)
vertex X displacement = max(0, −vertex Y) × wind_response × wind × sign(model X scale)
```

The upper vertices of the sprite bend while the lower vertices stay fixed. The bend coefficient is bounded by 0.061. For the reference 45.63 px square, the upper-edge displacement is bounded by about 2.53 px before further posture changes. The response is currently 1.0 for ordinary land stamps, including bank moss, and 0.0 for toadstools and contact shadows.

**Proposed response ranges for visual testing** use the existing per-instance parameter.

| Visual habit | Suggested response |
|---|---:|
| Ground moss | 0.00–0.08 |
| Firm berry cushion | 0.10–0.20 |
| Broad-leaf rosette | 0.20–0.40 |
| Toadstools and contact shadows | 0.00 |
| Fern | 0.40–0.65 |
| Upright flower | 0.55–0.85 |
| Tall grass and reeds | 0.80–1.00 |

## 5. Section 9 coverage and gaps

The [individual generation briefs](FAE_REALMS_ART_DIRECTION.md#9-individual-generation-briefs) request complete portraits and modular source pieces. A dedicated runtime region is needed only when a piece must be displayed independently. Most local source filenames omit the guide's “ - Copy” suffix.

| Brief | Existing slots | Coverage and missing pieces |
|---|---|---|
| Violet thistle | 43 | Current crop is from the wrong study. Use the three-head plant. Keep separate bloom and compact shoot sources. |
| Six fern studies | 13–18 | All identities have slots. Separate fronds and juvenile companion variants would need additional regions. |
| Ampelopsis | 29, 46 | Ordinary and variegated portraits exist. Independent variegated trunk sections would require additional growth art. |
| Arrowhead | 50 | Flowering shoot exists. Water accent is integrated. Preserve the committed aquatic anchor. |
| Blueberry | 51 | Whole shrub exists. Reusable branch cluster missing. |
| Bog-lantern iris | 44 | Flowering plant exists. Separate bud and localized glow mask missing. |
| Cranberry | 47 | Main shrub exists. Smaller spreading cluster missing. |
| Ghost pipes | 22 | One composite cluster. Second size and separate coral fungus missing. |
| Groundcover rose | 48, 53 | Single-bloom bush and plantable seed exist. Flower-free foliage and separate shoot illustration missing. |
| Hellebore | 52 | Primary study exists. A second compact shoot is optional. |
| Heuchera | 11 | Primary study exists. Flowering stem is integrated. |
| Variegated ivy | 30, 49 | Green and cream-edged stalks are independent. Dedicated variegated growth sections and an optional mask are absent. |
| Lakeside marsh undergrowth | 0–3 | All four identities exist. Water and soil details remain painted into some subjects. |
| Nightrider | 12 | Flowering study exists. Separate bud missing. |
| Meadow grasses | 41, 42, 35D | One live reed-grass silhouette, legacy turf and one independent tuft. Two further mature shapes and a second tuft would complete the set. |
| Ghost waterlily | 45 | Composite bloom and pad. Separate bloom, pad, bud and glint missing. |
| Pine forest grasses | 40, 35C | One mature shape and one independent tuft. Two more mature shapes, another tuft and separate litter requested. |
| Pine undergrowth | 20–23 | Four identities represented. Keep the low teal fern-like subject as Staghorn clubmoss, slot 23. |
| Pond-marsh grasses | 36, 37, 35A | Two matrix shapes and one tuft. Third matrix shape and second tuft missing. Slot 0 is a separate focal sedge. |
| Red and meadow | 25–28 and `burgundy.png` | All five subjects covered. Burgundy is a standalone interactive flower. |
| General grasses, `image_bacd4e3c.jpg` | No direct mapping | File absent from the audited repository, including ignored assets. The seven shapes cannot yet be matched individually. |

### Thistle source correction

The [current crop](../../tools/art/prepare_botany.py#L317) takes a 165 × 207 rectangle, `(646, 885, 811, 1092)`, from `kiara-sanctuary.jpg`. The [standalone thistle study](../inspo/character-designs/thistle.png) contains both a detached bloom and a complete three-head plant. Using minimum RGB channel <200 to locate painted pixels gives these inclusive coordinates.

| Subject | X range | Y range | Width × height |
|---|---|---|---:|
| Detached bloom | 225–320 | 252–380 | 96 × 129 |
| Complete three-head plant | 60–332 | 476–814 | 273 × 339 |

The complete plant's width-to-height ratio is about 0.805. The existing slot's half-opacity core ratio is 0.718. The full study is the appropriate anatomical reference for the replacement. Use compact secondary shoots to avoid repeating four complete three-head plants in one colony.

### Grass families

The [combined grass study](../inspo/character-designs/image_7b4315ad.jpg) and four habitat sheets show three mature silhouettes and two smaller tufts per habitat. The builder uses one small source tuft baked into ground plates and another as the independent stamp. [Low-cover selection](../../src/flora/botanical_atlas.gd#L24) borrows ribbon sedge and shade sedge across habitats.

| Habitat | Mature shapes in source | Dedicated live matrix shapes | Independent small tufts | Suggested mature / tuft count |
|---|---:|---:|---:|---:|
| Marsh | 3 | 2 | 1 | 3 / 2 |
| Shade | 3 | 2 | 1 | 3 / 2 |
| Needles | 3 | 1 | 1 | 3 / 2 |
| Meadow | 3 | 1 | 1 | 3 / 2 |
| **Total** | **12** | **6** | **4** | **12 / 8** |

Use the seven general grass studies as a silhouette reference collection when available. Compare them against these four families before allocating more regions. The reference count alone gives no reason to create additional species IDs.

### Existing subjects needing explicit production coverage

| Subjects | Slots |
|---|---|
| Trailing bank moss and copper sphagnum | 4, 5 |
| Woodland moss and wood sorrel | 6, 7 |
| Lily of the valley, astilbe and hosta | 8–10 |
| Cyclamen and twinflower | 19, 24 |
| Nightshade and honeysuckle | 31, 32 |
| Woodland grasses | 38, 39, 35B |
| Shoreline stone and contact shadow | 33, 34 |
| Sanctuary seed, retained brown pose | 53 |

## 6. Proposed pixel budgets

These targets describe the visible colored silhouette after preparation, excluding shadow, separate soil accents and faint antialiasing. Game heights use the representative scale from Section 4. Local environmental variation still applies. Source ratios describe isolated canvases or the shape inside a square calibration cell. Full runtime botanical cells remain 160 × 160.

| Growth form or visual role | Target atlas height in px | Target game height in px | Suggested source W:H |
|---|---:|---:|---|
| Flat moss and ground cushion | 42–63 | 12–18 | 2:1 to 5:2 |
| Flowering groundcover | 53–74 | 15–21 | 7:4 to 2:1 |
| Cranberry and low berry cushion | 67–88 | 19–25 | 3:2 to 7:4 |
| Main matrix grasses | 60–86 | 14–20 | 1:1 to 4:3 |
| Small habitat tuft, 80 px cell | 44–62 | 5–11 | 1:1 |
| Young companion shoot | 70–100 | 10–19 | 4:5 to 1:1 |
| Broad-leaf rosette | 78–108 | 22–31 | 4:3 to 3:2 |
| Blueberry and larger shrub | 98–122 | 28–35 | 1:1 to 6:5 |
| Mature arching fern | 82–115 | 23–33 | 4:3 to 3:2 |
| Curled fiddleheads | 88–114 | 25–33 | 4:5 |
| Upright flowering shoot | 106–130 | 30–37 | 2:3 to 4:5 |
| Nodding or drooping flower | 88–112 | 25–32 | 4:5 to 1:1 |
| Ghost-pipe cluster | 82–108 | 23–31 | 4:5 to 1:1 |
| Toadstools and fungi | 56–84 | 16–24 | 4:3 to 3:2 |
| Waterlily and floating pad | 72–95 | 18–24 | 3:2 to 2:1 |
| Aquatic arrowhead | 100–125 | 26–32 | 4:5 |
| Single-bloom groundcover rose | 65–78 | 25–30 | 2:1 |
| Ivy stalk portrait | 118–132 | About 57–64 at maturity before tree transforms | 1:2 |
| Full climbing growth study, 448 px cell | 310–370 | About 73–87 before tree posture | 5:7 |

**Packing implication.** The current maximum-box fit can bring a grass blade back to the same height as an iris. Apply a target height per role during the future packing pass, preserve aspect ratio and reduce further when a wide silhouette exceeds the available width. Preserve the anatomy of the root while centering the plant. The new source resolution alone cannot establish the desired game-scale hierarchy.

## 7. Gemini calibration sheet

The [main guide, Section 12](FAE_REALMS_ART_DIRECTION.md#12-workflow-and-acceptance) includes iris and ghost pipes. The [addendum, Section 7A](FAE_REALMS_ART_DIRECTION_ADDENDUM.md#a-undergrowth-calibration-sheet) swaps in a broadleaf cushion and marsh sedge. Use the addendum's set first to compare silhouette, height and soil contact. Use iris and ghost pipes in the next study to test Mythic pigment, ivory extraction and delicate highlights.

### Sheet A · terrestrial and habitat forms

Use a **3072 × 2048 px landscape PNG** with a 3 × 2 grid of six 1024 × 1024 cells. A 1536 × 1024 sheet with 512 px cells is a smaller alternative. Keep the grid invisible in the artwork.

| Position | Subject | Slot | Target game height |
|---|---|---:|---:|
| Top left | Compact golden meadow grass | 41 | 16–19 px |
| Top center | Broadleaf ground cushion using blue hosta | 10 | 22–27 px |
| Top right | Arching emerald fern | 15 | 26–31 px |
| Bottom left | Complete three-head violet thistle | 43 | 33–37 px |
| Bottom center | Blueberry shrub | 51 | 29–34 px |
| Bottom right | Flowering marsh sedge | 0 | 27–33 px |

- Attach the [tree style reference](../inspo/character-designs/image_20e51d3b.jpg), [pond reference](../inspo/character-designs/image_db2f4911.jpg) and [Solar Burgundy and meadow study](../inspo/character-designs/red-and-meadow.png). Use individual plant studies for identity and anatomy.
- Leave roughly 10–12% clear space around each subject. Allow at least 15–20% of a cell width between adjacent silhouettes. Make the root easy to locate, about 85–90% down its cell.
- Use pure white for the current extraction path. Preserve a true RGBA original separately if available. Retain high-resolution source artwork and establish game heights during packing.
- Favor diffuse light, soft colored contours, broad value masses and a few strong details. Keep contact shadows, water, soil, optional glows and surrounding grass separate.

### Prompt addition for Gemini

Append the following to the [master style prompt](FAE_REALMS_ART_DIRECTION.md#8-master-prompt-for-gemini-or-an-image-generator).

> Create a landscape botanical calibration sheet with six independent illustrations in a spacious, evenly arranged three-column, two-row layout. Use the attached broadleaf and pine tree illustration as the primary authority for line weight, shape language, pigmentation and simplified shading. Use Solar Burgundy as the small-scale rendering reference.
>
> In the top row, from left to right, draw a compact golden meadow grass shoot with a few broad curved blades, a low blue-green hosta cushion with broad overlapping leaves, and an asymmetrical arching emerald woodland fern with fewer, larger leaflets.
>
> In the bottom row, from left to right, draw a complete upright violet thistle with three distinct flower heads, thorny cups and a recognizable basal leaf rosette, a compact branching blueberry shrub with rounded oval leaves and dusty blue berry clusters, and an upright marsh sedge with simplified chunky seed heads.
>
> Preserve each subject's anatomy and natural proportions. Make the groundcover low and spreading, the fern arching and open, the blueberry compact and branching, and the flowering plants distinctly upright. Give each plant a clear point where its stems emerge from the ground. Use softly colored dark woodland contours, broad pigment masses and selective highlights. Keep fine interior linework sparse.
>
> Keep each illustration complete, uncropped and isolated on pure white. Leave generous empty space around every subject. Omit cast shadows, ground islands, circular dirt patches, water puddles, decorative surrounding grass, labels, borders, text, lighting effects and magical glows. The artwork will be reduced to approximately 15–37 pixels tall in the game.

## 8. Expansion options and review

### Preserve the existing grid for primary replacements

A one-for-one restyle can keep every current slot, all four tuft regions, the shared material and the existing memory footprint. Store complete approval plates and unused modular studies with the source artwork. Only pack alternatives that the renderer or Book will actually select.

### Append rows if modular artwork is approved

Retaining six columns preserves row-major slot coordinates and the fixed tuft origins. Additional rows require changes to the allocation, packing and lookup code. Changing the column count would also require revisiting existing region calculations. The following are approximate uncompressed RGBA8 mip-chain costs.

| Grid | Canvas | Capacity | Extra cells | Estimated memory |
|---|---|---:|---:|---:|
| Current 6 × 9 | 960 × 1440 | 54 | 0 | 7.03 MiB |
| 6 × 10 | 960 × 1600 | 60 | 6 | 7.81 MiB |
| 6 × 11 | 960 × 1760 | 66 | 12 | 8.59 MiB |
| 6 × 12 | 960 × 1920 | 72 | 18 | 9.38 MiB |
| 6 × 13 | 960 × 2080 | 78 | 24 | 10.16 MiB |

**Illustrative 6 × 12 allocation, pending approval**

| Proposed slots | Purpose | Cells |
|---|---|---:|
| 54–59 | Six more mature habitat grass silhouettes | 6 |
| 60 | Four additional 80 × 80 habitat tufts | 1 |
| 61–66 | Six companion fern fronds | 6 |
| 67 | Compact thistle shoot | 1 |
| 68 | Blueberry branch cluster | 1 |
| 69 | Smaller ghost-pipe cluster | 1 |
| 70 | Separate coral fungus | 1 |
| 71 | Flower-free rose foliage | 1 |
| **Total** | | **18** |

Separate iris and Nightrider buds, waterlily parts and localized effect masks could use a later row or supplementary texture. Review their actual animation and batching needs first. Additional visual variants can share existing ecological identities.

### Review sequence for the future art pass

- [ ] Review Sheet A in isolation and at default game scale beside the original trees and Solar Burgundy.
- [ ] Confirm the source layout, alpha handling, leaf opacity, root registration, transparent padding and target sizes before packing a candidate.
- [ ] Compare the candidate with the baseline using the same camera, elapsed time and garden layout. Check open soil, sheltered groups, pond edges, sunlight, shade, hover and wind.
- [ ] Review intermediate growth, the Book, climbing layers, reflected subjects and the sanctuary's one flower and one marked stalk.
- [ ] Inspect crowded colonies and extended autonomous growth. Keep discoveries, seeds and other interactive objects readable. Preserve ownership, placement, eligibility and deterministic replay.
- [ ] After approval, verify import, automated suites, isolated save/reload tests and matching performance captures. Keep the shipping atlas unchanged until the candidate is accepted.
