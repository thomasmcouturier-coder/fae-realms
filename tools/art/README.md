# Pond bank artwork

The game uses the finished PNGs under `art/`. Godot needs neither Python nor the
local reference sheets. The optional offline scripts use Python, Pillow and
NumPy (prepared with Pillow 13.0.0 and NumPy 2.3.5).

```powershell
$r = 'C:\Users\A200311706\git\fae-realms'
$python = 'C:\Users\A200311706\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe'
& $python -B "$r\tools\art\prepare_bank_art.py"
& $python -B "$r\tools\art\woodland.py"
& $python -B "$r\tools\art\prepare_botany.py"
& $python -B "$r\tools\art\carpet.py"
& $python -B "$r\tools\art\prepare_kiara.py"
```

The first script needs the original 1344 × 756 JPEGs under the ignored
`my_assets/inspo/character-designs/` folder. It prepares the two flowers from
`flowers-seedstates.jpg`, the attached bodies from `seeds-basic.jpg` and the
large left broadleaf from `image_20e51d3b.jpg`. It also draws the small sapling,
dew and dormant crystal. Each run replaces those outputs.

Flood from the entire sheet boundary before selecting any sprite. Keep the
explicit pocket seeds and hand-traced polygon masks in sheet coordinates.
Check the gaps beneath the crown, pale hollow eyes, seed faces and moonbell
tip over dark green and light blue. The legless red body has slightly reinforced
eye dots for its 22 px display width. The visual assembly and attachment
offsets live in `src/flora/`. Keep the Godot mipmap settings for reduced sprites.

The second script paints an original, deterministic 1152 × 648 woodland floor
and frame. It replaces `art/bank/woodland.png`. Leave the pond and starters out
of this layer so they stay aligned with garden geometry. After changing art,
run Godot's isolated import and inspect the rendered bank at normal scale.

The third script reads the original named studies in the same ignored folder.
It keeps the six socket transforms in FlowerView and prepares the botanical art and a tucked walker face from the existing red body.

| Source | Destination |
|---|---|
| `red-and-meadow.png` | Burgundy bloom with its gold centre, plus four meadow tiles |
| `seeds-cultist-mode.jpg` | Raised-arm face with golden eyes |
| `woodland-undergrowth.png`, `fern-variations.jpg`, `lilium-nightrider.png`, `undergrowth.jpg` | Shade flowers, six ferns, Nightrider and wood sorrel |
| `lakeside-marshy-undergrowth.png`, `moss-study.jpg` | Six marsh tiles, woodland moss, stone and three trunk patches |
| `pine-undergrowth.png` and `.jpg`, `ghost-pipes.png` | Six needle-bed tiles |
| `woodland-vine-chaotic.jpg` | Four irregular climbers and Book details |
| `pond-marsh-grasses.png`, `woodland-grasses.png`, `pine-forest-grasses.png`, `meadow-grasses.png` | Atlas studies and the two blades of grass at each focal root |
| `kiara-sanctuary.jpg`, `bog-lantern-iris.png`, `nymphaea-ghost-waterlily.png`, `ampelopsis.png` | Violet thistle, bank iris, lily with pad and the hanging variegated berry spray |

The individual studies are `heuchera.png`, `cranberry-bush.png`, `ivy-variegata.png`,
`arrowhead.png`, `blueberry-bush.png` and `hellebore.png`. The standalone ivy
keeps the host tree out of the portrait. Key near-white paper between leaves,
retain opaque paint and back the reduced silhouettes with `#3b3532` ink.
Use only the spreading bush from `ground-rose-bush.png`. Restore pale petals
inside the blossom outline and leave the separate stalk unused. The calm brown
pose from `white-groundcover-rosebush-rosehip-seed.png` supplies `white_rose_seed`.

The 160 px tiles in `botany.png` follow [BotanicalAtlas.SLOTS](../../src/flora/botanical_atlas.gd),
six across. Ground studies occupy 0–28, climber portraits 29–32 and the
shoreline stone 33. Slot 34 contains a soft ground shadow and slot 35 contains
four 80 px grass stamps in marsh, woodland, needle and meadow order.
Slots 36–42 preserve the seven matrix studies for earlier discoveries. Slots 43–46 hold the thistle, iris,
lily and variegated berry. Slots 47–50 hold cranberry, the single white rose,
variegated woodland ivy and arrowhead. Slots 51-53 hold blueberry, hellebore
and the sanctuary seed. Heuchera keeps slot 11. The sheet measures 960 × 1440. Preserve padding for mipmaps. Ground subjects meet
the soil around (80, 144). Feather any painted soil and tuck grass over it.
The 34 px drawing box includes the transparent margin around the 30 px plate.

Each 1280 × 896 section of `climbers.png` holds a growth stage. Four trunk
sprays sit above three moss patches. The last cell of the first section holds
hanging boughs, two variants across and four species down. The baker overlaps
the feathered tips so mature stems join. BroadleafView scales the complete
sprays from their bases, then unfurls the bough.

The fourth script reproduces the older `art/flora/carpet.png` for reference.
The current [GroundCarpet](../../src/flora/ground_carpet.gd) draws tinted rectangles
in one cached viewport. The [shader](../../src/flora/carpet.gdshader) feathers
their edges using garden coordinates. Only focal roots carry grass sprites.

[prepare_kiara.py](prepare_kiara.py) cuts the curled study and alert face from
`kiara-sanctuary.jpg` into `art/fauna/kiara.png`. The leg and tail strips use
independent curves. Keep the pale straw toes on the left forepaw
and the matching spot on the right hind foot.
[FaunaView](../../src/fauna/fauna_view.gd) mirrors
the complete pose. The [sanctuary suite](../../tests/sanctuary_test.gd) checks
both facings, a real pearl, the live clearing and the v2 slot in isolated data.
