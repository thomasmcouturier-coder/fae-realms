# Pond bank artwork

The game uses the finished PNGs under `art/`. Godot needs neither Python nor the
local reference sheets. The four optional offline scripts use Python, Pillow and
NumPy (prepared with Pillow 13.0.0 and NumPy 2.3.5).

```powershell
$r = 'C:\Users\A200311706\git\fae-realms'
$python = 'C:\Users\A200311706\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe'
& $python -B "$r\tools\art\prepare_bank_art.py"
& $python -B "$r\tools\art\woodland.py"
& $python -B "$r\tools\art\prepare_botany.py"
& $python -B "$r\tools\art\carpet.py"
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
It keeps the six socket transforms in FlowerView and makes four new PNGs.

| Source | Destination |
|---|---|
| `red-and-meadow.png` | Burgundy bloom with its gold centre, plus four meadow tiles |
| `seeds-cultist-mode.jpg` | Raised-arm face with golden eyes |
| `woodland-undergrowth.png`, `fern-variations.jpg` | Seven shade plants and six fern tiles |
| `lakeside-marshy-undergrowth.png`, `moss-study.jpg` | Six marsh tiles, mossy stone and three left trunk patches |
| `pine-undergrowth.png` and `.jpg` | Six needle-bed tiles |
| `woodland-vine-chaotic.jpg` | Four irregular climbers and Book details |

The 160 px tiles in `botany.png` follow [Botany.NAMES](../../src/flora/botany.gd)
in row order, six across, followed by the stone at index 33. The upper row of
`climbers.png` follows the vine list. Reveal each tile from the bottom upward.
The lower row supplies moss. Inspect fine stems, the hollow and raised hands
over the actual bank as well as at Book size.

The fourth script bakes four soft textures into `art/flora/carpet.png`.
The top row holds marsh and shade moss. Pine litter and meadow grass are below.
[The carpet shader](../../src/flora/carpet.gdshader) reveals each region from
its centre with the committed growth radius passed in sprite alpha. This keeps
the grass blades and flowers the same size as the patch spreads. Enable mipmaps.
