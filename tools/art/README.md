# Pond bank artwork

The game uses the finished PNGs under `art/`. Godot needs neither Python nor the
local reference sheets. The two optional offline scripts use Python, Pillow and
NumPy (prepared with Pillow 13.0.0 and NumPy 2.3.5).

```powershell
$r = 'C:\Users\A200311706\git\fae-realms'
$python = 'C:\Users\A200311706\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe'
& $python -B "$r\tools\art\prepare_bank_art.py"
& $python -B "$r\tools\art\woodland.py"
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
