# 10G pond bank verification

Run these checks from the repository root with Godot 4.8. In a fresh PowerShell
session, point `$godot` at the console executable and keep user data local.

```powershell
$godot = 'godot'
$results = Join-Path $PWD 'playtest/commit10g'
$env:APPDATA = $results
$env:LOCALAPPDATA = $results
& $godot --headless --path . --import
& $godot --headless --path . --log-file "$results/ecology.log" -s res://playtest/commit10g/ecology.gd
& $godot --headless --path . --log-file "$results/visual-headless.log" -s res://playtest/commit10g/visual.gd
& $godot --path . --windowed --disable-vsync --log-file "$results/visual.log" -s res://playtest/commit10g/visual.gd
```

Check each exit code and scan for `SCRIPT ERROR` and `FAIL:`. Use a graphical session
for the final command. With `--headless` the visual suite only verifies scene
structure, material inheritance, timing, pointer targets and Book state.

## Inspect the sky in the editor

Run `pond_bank.tscn` with the default weather seed of 55. The second cycle
gives a reproducible dusk from 7 min 28 s to 8 min of active simulation time.
The Book keeps its verse after the bands fade. The bank’s optional `cool_mist`
input also permits the event earlier in that cycle if connected mature red and
moonbell flowers each hold at least 0.75 charge. The separate `night_phase`
input supplies night for the flower gates. Both inputs default to off.

## Ecology

### 3C.6 autonomous clearing captures

The [growth suite](../../tests/clearing_growth_test.gd) uses the actual F5
starters, the first dew and a transplant inland. After setup it advances
7,200 model ticks and publishes the scene at 1, 5, 15 and 30 minutes.
It checks exact disk recovery, a trip past 144 px, all four growth forms
and the longest interval without a weave. Run it headlessly with the
other suites. For PNGs, continue in the PowerShell session above.

```powershell
$profileDir = Join-Path $results ("garden-save-v2-" + [guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $profileDir | Out-Null
$env:APPDATA = $profileDir
$env:LOCALAPPDATA = $profileDir
$isolated = $profileDir.Replace('\', '/')
& $godot --path . --resolution 1152x648 -s res://tests/clearing_growth_test.gd -- --isolated-v2 $isolated
```

Inspect `clearing-01.png`, `clearing-05.png`, `clearing-15.png` and
`clearing-30.png` in this directory. Like other generated frames they stay
local. The idle benchmark excludes live pointer movement while sampling.
It still measures the explicitly supplied active route separately.

### Selection and replay

[ecology.gd](ecology.gd) samples 30,000 distinct coordinates with the same seed.
The saved matrix key stays independent of the visible species. The meadow focal weights
are 1.00 for common yarrow and 0.38 for rare poppy. Revision 3 yielded
8,146 and 3,145, a ratio of 2.59 against an expected 2.63 before novelty. The suite checks
the wash colours and spread, anonymous fallback, every Mythic predicate at equality
and with each required fact removed, spatial boundaries, component changes,
immature blooms, cycles, connected pine terminals and exact v2 replay.

Walker variations 50, 18 and 5 pin the iris, waterlily and arrowhead draws with the same saved matrix key.
Reopen the garden one step before emergence and compare exact JSON at 30, 60
and 120 FPS and during catch-up. Pre-weighting gardens keep their discoveries.
New records reject invalid gates, revisions, aquatic anchors and bough outcomes.

The weather test found 971 winning tickets in 10,000 cycles. It checks dusk,
cool mist, accelerated condensation, atomic refusal, discovery and replay.
Clouds satisfy the waterlily’s sky condition. Nightrider still needs night or
reflected night. Run
[garden_mobile_test.gd](../../tests/garden_mobile_test.gd) headless to compare
four and five tucked walkers at the dormancy limit. The return budget reserves
four residents when several visitors can leave in the same step.

## Visual and draw-call checks

[visual.gd](visual.gd) selects reproducible variations through the live habitat
table. It stages a mature host, real pearls, flowers, connected pines and all
five Mythics in an isolated bank. It also checks Book pagination and hover.

| Local output | What to check |
| --- | --- |
| `bank-10.png`, `bank-96.png` | Compare the young shoots at 10 steps with the full 88 px wash at 96. Look for varied low sprays and soft washes without clover strips. Only focal roots carry shadows and companion grass. |
| `wash-base.png`, `wash.png` | A controlled colour test shows shade, pine, marsh and meadow from left to right, then overlapping shade patches below the pond. |
| `nacreous.png`, `book-clouds.png` | Inspect the reflected bands and the atmospheric verse on Book page three. |
| `pad.png` | The hover card identifies the lily at its floating anchor. |
| `book-1.png`, `book-2.png` | Five gold Mythic names, distinct plates and readable habitat clues. |
| `vines-025.png` through `vines-100.png` | Inspect all four trunk sprays at quarters and intermediate growth points. |
| `field.png`, `route.png`, `visual.log` | Dense 116-patch bank, bent canopy route and whole-scene measurements. |

The GPU check samples the rendered pixels before and after the wash. It checks
the 36% opacity of single centres, the feather at 50 px, clear ground at 89 px
and a continuous strip of 40% opacity across 24 px spaced patches. The
`before-` captures from the earlier 10G render use the same coordinates,
variation seeds, age and camera as the new `bank-96.png` and `field.png`.

The benchmark deliberately bypasses ecological spacing to fill the same 10E
grid. It keeps the starter garden, 1152 × 648 camera, 80 warmup frames and
five trials of 240 frames. The first three use clear water and the last two
enable the cloud shader. On an NVIDIA RTX A1000 Laptop GPU with the OpenGL
compatibility renderer, 3C.5 reduced the idle baseline from 319 to 306 draw
calls at median, 95th percentile and maximum in all five trials. The cached
Broadleaf shadow accounts for the idle change. The test rejects a maximum
above 306. After the fifth trial, present a fixed route for 60 frames.
The active field fell from 493 draws to 308. Hiding only the MultiMesh
leaves 307, including the destination ring. The wash stayed cached throughout.
The scripts and this procedure are tracked. Generated images, user data and
logs stay local.
