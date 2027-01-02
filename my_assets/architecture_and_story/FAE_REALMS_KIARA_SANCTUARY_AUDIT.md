# Fae Realms — Kiara sanctuary, reflection and character sheet audit

**2 January 2027 · Godot 4.8 Compatibility · `responseve-circuits` · Milestone 10I**

This is a snapshot of the **working tree based on `eaddc7d`**. It includes the local straw-colored paw refinements, articulated [KiaraPose](../../src/fauna/kiara_pose.gd) and [spirit shader](../../src/reflection/spirit.gdshader). Checking out the commit alone will give an older rendering implementation.

**For Gemini, start with [the six-pose sheet](#7-character-sheet-specifications) and [the generation prompts](#8-gemini-prompts).** Sections 1–6 record current code and artwork. Sections 7–9 propose a production direction for review.

| Decision | Evidence and recommendation |
|---|---|
| Keep Kiara petite | Her visible sleeping silhouette is **54.2 × 34.4–35.2 px**. It fits the current 56 × 36 px hover ellipse and sits beside a 53.7 × 28.4 px white rose. |
| Preserve the sleeping curl | One complete illustration carries the expression. An overlapping rib patch supplies the breathing motion. |
| Preserve the articulated reflection | A 448 × 288 transparent viewport produces a 112 × 72 game-pixel frame. At the apex the kitten occupies about **88 × 51 px** before the glow. |
| Keep the markings anatomical | A pale hay-gold **left front paw** and a tiny straw fleck on the **right hind foot** must stay with their limbs. Ask for both views to check occlusion. |
| Protect cream and highlights | The current extractor gives `#EEE7D7` only 10/255 alpha on the curl and removes it from the alert head. Preserve true source alpha or mask pale interiors in the next preparation pass. |
| Separate the character from her surroundings | Light, contact shadow, particles, star and spectral appearance are drawn at runtime. Supply neutral character art and a separate sanctuary composition study. |

### Contents

1. [Scene and resident contract](#1-scene-and-resident-contract)
2. [Source artwork and packed regions](#2-source-artwork-and-packed-regions)
3. [Surface placement, scale and light](#3-surface-placement-scale-and-light)
4. [Reflection frame and motion](#4-reflection-frame-and-motion)
5. [Anatomy and asymmetric markings](#5-anatomy-and-asymmetric-markings)
6. [Extraction, alpha and water shaders](#6-extraction-alpha-and-water-shaders)
7. [Character sheet specifications](#7-character-sheet-specifications)
8. [Gemini prompts](#8-gemini-prompts)
9. [Future review and implementation](#9-future-review-and-implementation)

The [art direction addendum, §§5–7](FAE_REALMS_ART_DIRECTION_ADDENDUM.md#5-kiaras-sanctuary) describes the desired presentation. The [ecology and sanctuary specification](PART_I_ECOLOGY_AND_SANCTUARY_SPEC.md#portrait-sound-and-reflection), [reflection contract](../../src/reflection/CONTRACT.md) and [core contract](../../src/core/CONTRACT.md) describe identity, ownership and game behavior. The [botanical audit](FAE_REALMS_BOTANICAL_ATLAS_AUDIT.md) supplies the garden scale references.

## 1. Scene and resident contract

[Clearing](../../clearing.tscn) inherits [PondBank](../../pond_bank.tscn). The diagram uses script and role names for dynamically created nodes. It shows relevant parentage, with drawing order discussed below.

```text
Clearing (PondBank root)
├── Ground, Carpet
├── Water (BankWater, Polygon2D)
│   ├── Shallows
│   ├── Reflection
│   │   ├── Depth (tree silhouettes and night shoots)
│   │   └── ReflectionProxy (Kiara)
│   │       ├── SubViewport
│   │       │   └── KiaraPose
│   │       └── Sprite2D (viewport texture and spirit shader)
│   └── Pads
├── Reeds, Undergrowth, FloraRenderer
├── FaunaView (surface Kiara)
└── PointerFeedback, FieldGuide
```

[PondBank._ready()](../../src/core/pond_bank.gd#L31) creates one `FaunaView` and supplies it to the input adapter. [BankWater](../../src/reflection/bank_water.gd#L24) adds one `ReflectionProxy` under `Water/Reflection`. Both start hidden. The proxy creates its offscreen drawing resources lazily on the first visible bind. Neither character uses a separate scene, skeleton or frame-based AnimationPlayer.

### From planting to presentation

1. [GardenSanctuary](../../src/core/garden_sanctuary.gd) binds a physical `white_rose_seed` offer to the living yarrow, violet thistle and selected ivy stalk. [GardenModel](../../src/core/garden_model.gd#L984) calls the offer check on a daylight step. The host charge threshold is 0.50 and both plant centers must lie within 140 px of the trunk base, inclusive.
2. A valid root strictly inside the triangle passes normal placement checks. Planting consumes `sanctuary/rose` as a seed and records the same material as one white rose. It marks one ivy stalk, sets `resident_id = &"kiara"` and records the discoveries and Chronicle first.
3. The model considers her resting while the resident ID is Kiara and the host tree ID is nonempty. [PondBank._sync()](../../src/core/pond_bank.gd#L127) passes the sanctuary, rose position and terrain to `fauna.sync()`. Then `water.kiara.bind(fauna.resident_id, fauna.position)` supplies the proxy with only an ID and a position.
4. The [presentation loop](../../src/core/pond_bank.gd#L138) advances the surface and water with the same visual clock. Repeated synchronization with the same resident ID does not reset the pose or anchor.

### One resident, two presentations

| Boundary | Current enforcement |
|---|---|
| Identity | One sanctuary record owns the resident ID. The reflected node has no animal registration or AI. |
| Input | [BankInteraction](../../src/ui_guide/bank_interaction.gd#L168) checks only the surface view. The reflection viewport disables GUI input and has no collision or hit target. |
| Dew, charge and cargo | The proxy receives no garden, circuit or resource collection. Its star and motes are local drawings. They have no ownership, energy or discovery effects. |
| Persistence | [GardenSnapshot v2](../../src/core/garden_snapshot.gd#L280) verifies one resident, one flower, the historical triangle, Book and Chronicle entries, plus the live marked stalk when present. Pose, chase phase, star and proxy are absent from the save. |
| Audio | [AudioHarmonyState](../../src/circuit/audio_harmony_state.gd) exposes one read-only chord keyed by the resting resident, at 174.61, 220.00, 261.63 and 329.63 Hz. Reopening does not repeat the first encounter cue. |
| Host removal | The live tree and stalk references clear. The proxy hides immediately. The surface loses its hit target and fades over 1.6 seconds. The rose and encounter history remain. |

The [sanctuary tests](../../tests/sanctuary_test.gd#L215) check the marks, both facings, the material, the shot beneath the ripples, unchanged snapshot data during the chase, a real pearl's owner, reload and retreat. These assertions were inspected during the audit. The suite and Godot import were not run for this document.

## 2. Source artwork and packed regions

### Original study

[kiara-sanctuary.jpg](../inspo/character-designs/kiara-sanctuary.jpg) is an **864 × 1152 RGB JPEG**, portrait 3:4. Its upper-left sample is (254, 255, 255). The entire image is opaque. The meaningful silhouette only appears after extraction. The top sleeping subject occupies approximately x=55–325 and y=74–245 inclusive under the current curl key.

| Source subject | X, Y | Crop W × H | Use |
|---|---:|---:|---|
| Sleeping curl | 45, 60 | 300 × 200 | Complete surface body, sleeping head and breathing patch |
| Alert head | 210, 350 | 280 × 290 | Reflected face and Field Guide |
| Pale forepaw | 228, 624 | 90 × 80 | Moving anatomical left front paw |
| Dark foot | 400, 731 | 90 × 70 | Reusable unmarked and spotted foot |
| Flank | 477, 505 | 149 × 143 | Continuous coat swatch resized to 149 × 80 |

The open-eyed composition has an ambiguous rear-leg and tail silhouette. The builder takes the face, a clean dark foot, the forepaw and a coat sample. The moving legs and tail are constructed independently. The surrounding moss, flowers and pendant stay out of the character atlas.

### Packed runtime atlas

[kiara.png](../../art/fauna/kiara.png) is a **600 × 448 RGBA** image, 286,503 bytes at the time of the audit. The occupied rectangle runs from (0, 12) to (592, 444) exclusive, measuring 592 × 432 px. The outer margins are 0 / 12 / 8 / 4. Estimated uncompressed RGBA8 memory is 1.03 MiB at base level and 1.37 MiB with mipmaps.

The audited working-copy PNG has Git blob ID `5041a9cdac7e9905facdd7266a8903ac8083d8aa3f94b2dad1068b05b462155f`. The links here follow the working copy, so remeasure if the art changes.

**Reading the table.** X and Y are zero-based atlas coordinates. Bounds include every pixel with alpha >0. Padding is left / top / right / bottom within the assigned region. Projected sizes are measured bounds scaled into the local drawing rectangle, before rotation, glow or filtering. Numbers are rounded to 0.1 px where needed.

| Region | X,Y | Allocated px | Bounds px | Padding | Draw size → visible game px |
|---|---:|---:|---:|---|---|
| Curl | 0,0 | 300×200 | 271×172 | 10/14/19/14 | 60×40 → 54.2×34.4 |
| Alert head | 310,0 | 280×290 | 256×266 | 11/12/13/12 | 30×31 → 27.4×28.4 |
| Sleeping head | 0,206 | 147×153 | 140×143 | 6/9/1/1 | 30×31 → 28.6×29.0 |
| Ribs | 154,210 | 150×127 | 148×96 | 1/14/1/17 | 30×25.4 → 29.6×19.2 before rise |
| Tucked left front | 310,310 | 50×26 | 50×26 | 0/0/0/0 | 10×5.2 → 10×5.2 |
| Tucked right hind | 370,310 | 33×23 | 33×23 | 0/0/0/0 | 6.6×4.6 → 6.6×4.6 |
| Extended left front | 414,306 | 90×80 | 77×67 | 6/4/7/9 | 10×8.6 → 8.6×7.2 |
| Dark moving foot | 505,304 | 90×70 | 83×61 | 4/7/3/2 | 10×7.8 → 9.2×6.8 |
| Spotted right hind | 164,359 | 90×70 | 83×61 | 4/7/3/2 | 10×7.8 → 9.2×6.8 |
| Coat swatch | 0,364 | 149×80 | 149×80 | 0/0/0/0 | Mesh UVs determine the silhouette |

The tucked patches overlap the curl. Their full-size bounds include fur surrounding the colored areas. The swatch is fully opaque. [FieldGuide](../../src/ui_guide/field_guide.gd#L276) reuses the alert head in a 52 × 54 px rectangle, producing about 47.5 × 49.5 px of visible portrait.

[Texture import](../../art/fauna/kiara.png.import) uses lossless compression, mipmaps and alpha-border correction. Premultiplied alpha and alpha-test coverage preservation are disabled. The source art uses linear mipmapped filtering. The final viewport sprite uses linear filtering.

## 3. Surface placement, scale and light

### Position and picking

[FaunaView.sync()](../../src/fauna/fauna_view.gd#L39) tries these offsets from the planted rose in order, in garden pixels.

| Priority | Offset | Position |
|---:|---:|---|
| 1 | (+43, −9) | Right and slightly above |
| 2 | (−43, −9) | Left and slightly above |
| 3 | (+31, +26) | Lower right |
| 4 | (−31, +26) | Lower left |
| 5 | (+31, −36) | Upper right |
| 6 | (−31, −36) | Upper left |

The first candidate passing [GardenGround.refusal](../../src/core/garden_ground.gd#L62) with a 22 px radius wins. This checks the garden bounds and distance to water. It does not reserve visual space among leaves, neighboring plants or tree crowns. If all six fail, the view stays centered on the rose.

The illustration faces left when `facing = +1`, on or to the right of the rose. On the left, `facing = −1` reflects the whole drawing through an X-axis scale of −1. The surface uses custom Node2D drawing, with no separate opposite-facing texture.

A centered ellipse of radii (28, 18) accepts neutral hover while Kiara is present, with no active plan or through-selection. [Observation](../../src/ui_guide/observation.gd#L5) shows **Kiara** and *Purring softly in the warm sunbeam*.

### Pivot and breathing

[draw_curl()](../../src/fauna/fauna_view.gd#L108) maps the 300 × 200 curl to `Rect2(-30, -20, 60, 40)` at scale 0.2. The pivot is the **body center (150, 100)** in the packed region, equivalent to (195, 160) in the JPEG. The visible horizontal extent is −28.0 to +26.2 px before facing. Ground contact lies near y=+17.2 px.

The rib patch uses `rise = 0.45 + 0.42 × sin(2.65 × time)`, ranging from 0.03 to 0.87 px with a 2.37 s period. Its rectangle begins at (−6.2, −20 − rise) and measures 30 × (25.4 + rise), keeping its lower edge at y=5.4. The silhouette top ranges from −17.23 to −17.97 px. Composite height is 34.43–35.17 px.

The surface appears immediately at full opacity and sleeps continuously. There is no independent ear twitch, sleeping tail motion, opening eye, awake sit, stretch, walk or lake-entry state. The implemented departure is the host-removal fade.

### Scale in the clearing

| Subject | Visible height at 1152 × 648 |
|---|---:|
| Starter broadleaf above root | 233.4 px |
| Mature pine | 152–175 px |
| Solar Burgundy | 62 px |
| Reflected Kiara at maximum extension | About 51.3 px after rotation |
| Sleeping Kiara | 34.4–35.2 px |
| Ordinary tall botanical focal | About 30–37 px at reference scale |
| Sanctuary rose | 28.4 px |
| Proposed matrix grass and low moss | 14–20 px and 12–18 px respectively |

The sleeping kitten is about 15% of the broadleaf’s height and 56% of Burgundy’s. Her width is almost the same as the sanctuary rose. Lower surrounding foliage can make the resting silhouette easier to see without enlarging her.

### Procedural sanctuary light

[FaunaView._draw()](../../src/fauna/fauna_view.gd#L116) draws the light, contact shadow, curl and motes. There is no separate packed spotlight or sunbeam texture.

| Layer | Dimensions and behavior |
|---|---|
| Radial warmth | Generated 160 × 100 gradient drawn at (−79, −41) in a 148 × 84 rectangle. Center (−5, +1) before facing. Stops 0, 0.58 and 1 use `#ffe799bc`, `#ffc75655` and `#ffdc6800`. |
| Directional beam | Six overlapping polygons from y=−126 to +11. Each is 43 px wide at the top and uses `#fff7ab0e`, about 5.5% opacity. |
| Contact shadow | Circle of radius 27 at (+1, +12), flattened vertically to 0.34. Result is 54 × 18.36 px in `#39232177`. |
| Motes | Seven animated gold points, radius 1.25 px. |
| Planting triangle | [PointerFeedback](../../src/ui_guide/pointer_feedback.gd#L81) draws the temporary gold triangle separately while the seed is held. |

The 148 px light spans 2.73 times the kitten's visible width. Its center opacity is about 74%. The entire surface view draws at Z=2 above much of the vegetation, with the sanctuary rose at Z=3. The light does not sample canopy shade. This helps explain the isolated spotlight appearance. Keep ground illumination, terrain and cast shadows out of the character artwork.

## 4. Reflection frame and motion

### Pond placement

The [water polygon](../../pond_bank.tscn#L77) is centered at (608, 362) in garden space and spans about 392.2 × 118.8 px. Its `clip_children = 2` clips the drawings inside its outline. [ReflectionProxy.bind()](../../src/reflection/reflection_proxy.gd#L49) compresses the surface location into the deep basin.

```text
anchor = (surface / (1152, 648) − (0.5, 0.5)) × (38, 8)
phase = fractional part of ((visual time − start) / 3.4)
flight = clamp((phase − 0.32) / 0.47, 0, 1)
leap = 4 × flight × (1 − flight)
position.x = anchor.x + facing × (48 − 96 × smoothstep(0, 1, flight))
position.y = anchor.y + 8 − 15 × leap
rotation = facing × leap × (0.15 + (0.5 − flight) × 1.06) radians
```

The anchor ranges over ±19 px horizontally and ±4 px vertically. The chase moves 96 px across the pond and rises 15 px. The spirit stays upright. The tree-crown inversion used elsewhere in the water renderer does not apply to Kiara.

In the [sanctuary test fixture](../../tests/sanctuary_test.gd#L5), the rose is at (370, 241) and the sleeping kitten is at (413, 232). This yields a local anchor near (−5.38, −1.14), a world anchor near (602.62, 360.86) and an apex center near (602.62, 353.86).

### Offscreen assembly

| Property | Current value |
|---|---|
| Logical frame and pivot | 112 × 72 game px, pivot (56, 36) |
| Transparent SubViewport and pivot | 448 × 288 px, pivot (224, 144) |
| Scale | KiaraPose ×4, output Sprite2D ×0.25 |
| Input and rendering | GUI input and 3D disabled. Initially `UPDATE_DISABLED`, then `UPDATE_ONCE` requested on each visible presentation update. |
| Minimum RGBA8 color buffer | About 0.49 MiB before renderer overhead |
| Final orientation | `_spirit.flip_h = facing < 0`, followed by the visible pose rotation |

[The proxy](../../src/reflection/reflection_proxy.gd#L26) renders the complete kitten within the viewport first. Only the composed silhouette receives spectral opacity, keeping the far legs from showing through the torso. The tracked star and eight motes are independent drawings outside that viewport.

### Timing and visible pose bounds

`awake = smoothstep(0.11, 0.32, phase) × (1 − smoothstep(0.78, 0.97, phase))`. The sleeping head switches to the alert head at `awake ≥ 0.24`. Wake, leap and dissolve overlap.

| Phase | Seconds from cycle start | Action |
|---|---:|---|
| 0–0.085 | 0–0.289 | Dissolve into view |
| 0–0.110 | 0–0.374 | Curled with sleeping head |
| 0.110–0.320 | 0.374–1.088 | Wake and unwrap tail |
| 0.320 | 1.088 | Ready crouch |
| 0.320–0.790 | 1.088–2.686 | Chase the star |
| 0.555 | 1.887 | Maximum extension, pitch ±0.15 radians or about 8.59° |
| 0.780–0.970 | 2.652–3.298 | Curl back up |
| 0.915–1.000 | 3.111–3.400 | Dissolve before turning |

The animation repeats every 3.4 seconds with alternating direction, or 6.8 seconds per round trip. The current presentation continues while bound. A fresh view starts a new visual cycle on reload. There is no finite chase count, long idle interval or altar-click replay.

The following geometric bounds reconstruct the first cycle starting at visual time zero. They include the 18-step curved strips and occupied texture pixels. They exclude spectral haze, UV displacement, the star and motes. Final rasterization can shift the visible edge.

| Pose | Phase | Projected width × height |
|---|---:|---:|
| Curl | 0.090 | 54.5 × 33.6 px |
| Awake crouch | 0.320 | 70.8 × 38.3 px |
| Maximum extension before rotation | 0.555 | 88.1 × 42.8 px |
| Maximum extension after rotation | 0.555 | 87.9 × 51.3 px |
| Late landing | 0.780 | 71.7 × 38.0 px |

A 1,000-sample sweep gave independent maxima of about 88.0 px wide and 57.0 px high after rotation. The maximum height occurs away from the apex. Keep clearance for ear tips and the tail across the whole arc.

**Existing local visual references** include the [game-scale sanctuary](../../playtest/sanctuary-test/sunbeam.png), [both facings](../../playtest/sanctuary-test/kiara-poses.png), [twelve chase poses](../../playtest/sanctuary-test/kiara-chase.png) and [starlight animation](../../playtest/sanctuary-test/kiara-starlight.gif). These are playtest captures and may be absent from a fresh checkout.

## 5. Anatomy and asymmetric markings

[KiaraPose](../../src/fauna/kiara_pose.gd#L14) draws the tail, right front leg, right hind leg, torso, left hind leg, left front leg and head in that order. The authored left limbs are nearer the viewer. The tail uses two joined curves, the torso one and the legs one each. Each strip has 18 longitudinal subdivisions, three vertices per cross-section, 57 vertices and 72 triangles. The seven strips total 399 vertices and 504 triangles before paw, head and tail-tip drawing.

The [coat mesh](../../src/fauna/kiara_pose.gd#L76) samples x=3–145 and y=367, 403 and 439 in the shared atlas. Center shading is ×1.16, outer shading ×0.78, and far legs receive an additional ×0.75 multiplier. A single repeated coat swatch can stretch the same pigment pattern across several limbs. Dedicated coat samples are an option if this remains visible after the restyle.

### Local joint and paw anchors

All values are game pixels relative to the pose origin before facing and global rotation. [FaunaView.paw()](../../src/fauna/fauna_view.gd#L84) interpolates tucked to ready by `awake`, then toward extended by `leap`. The last four rows describe the body controls in KiaraPose.

| Anchor | Tucked | Ready | Extended |
|---|---:|---:|---:|
| Right front | (−17, 12) | (−14, 15) | (−30, 8) |
| **Right hind, small fleck** | **(1, 10.4)** | **(14, 14)** | **(36, 8)** |
| Left hind | (6, 10) | (6, 16) | (26, 17) |
| **Left front, pale straw paw** | **(−11.8, 14.4)** | **(−22, 13)** | **(−38, −5)** |
| Chest | (−6, 4) | (−6, 4) | (−10, −1) |
| Hip | (9, 1) | (9, 1) | (12, 1) |
| Head center | (−13, 0) | (−15, −6.5) | (−18, −10) |
| Tail tip before flick | (−8, 16) | (40, −13) | (45, −10) |

Head tilt reaches −0.17 radians, about −9.74°. The tail flick is `4 × sin(3.1 × time)`, a period of about 2.03 s. Its vertical contribution is reduced to 55% at full extension. The star follows the left front paw with a changing offset, so the reach remains tied to that limb.

The 30 × 31 head rectangle is centered on the head joint. Tucked front and hind patches begin at the foot anchor minus (3.8, 2.6) and (3, 2.2), respectively. The extended straw paw begins at the foot minus (4.3, 3.9). Dark feet use (5, 3.9) and reverse their horizontal texture orientation for hind limbs.

### Color and size of identifying marks

[FaunaView.marking()](../../src/fauna/fauna_view.gd#L77) assigns `#E6CD97` to `left_front` and `#EDD29B` to `right_back`. The sleeping chin receives a blurred `#FFE1BABC` overlay after extraction. The values below are the painted texels sampled by the [paw tests](../../tests/sanctuary_test.gd#L215).

| Atlas pixel | Actual RGBA | Feature |
|---|---|---|
| (339, 324) | `#DABA82FF` | Tucked forepaw |
| (384, 321) | `#E0C189FF` | Sleeping hind fleck |
| (447, 336) | `#DCCF97FF` | Extended forepaw |
| (198, 399) | `#EDD29BFF` | Moving hind fleck |

The tests require alpha >0.95, red >0.78, green >0.70 and blue >0.46 with R > G > B at those fixed pixels. If regions move in a future atlas, review the sample positions alongside the renderer.

Comparing each patch with the corresponding unmarked artwork, the strongly recolored area is about 9.0 × 3.8 game px on the tucked forepaw, 2.2 × 1.6 px on the sleeping hind foot and 2.7 × 2.2 px on the moving hind foot. This comparison uses alpha ≥128 and a maximum absolute RGB channel change of at least 64. The hind spot should remain a tiny two-to-three-pixel feature.

The current mirror keeps marks attached to the same named limbs. It does not change which side of the body occludes the other. For a true opposite-side view, ask the artist to check the coat pattern and which feet are visible. Preserve anatomical labels even when a paw is hidden.

## 6. Extraction, alpha and water shaders

### Why pale cream needs protection

[prepare_kiara.py](../../tools/art/prepare_kiara.py) owns the character atlas. It imports path, polygon-cut and save helpers from [prepare_bank_art.py](../../tools/art/prepare_bank_art.py). The source is the fixed near-white JPEG. The hand-traced cuts and pixel coordinates are specific to that composition.

- The curl reconstructs alpha as `clip((236 − L) / 122, 0, 1)` using Pillow grayscale L. Values ≤114 are opaque and ≥236 become transparent. The builder repairs pale exposed edges with `#3B3532` and increases saturation by 8%.
- The alert head uses a polygon mask and removes all pixels with L >223. It increases saturation by 12% and brightens selected eye regions by 23%.
- The sleeping paw recoloring and cream chin are added after keying. The moving forepaw receives a saturation reduction and green-channel adjustment. A blurred straw fleck is applied to a copy of the dark foot.
- The ribs use a feathered crop of the curl. The flank remains opaque for the mesh. The builder allocates a 600 × 448 output and places each part at fixed coordinates.

| Hypothetical source color | Pillow L | Curl alpha /255 | Alert head alpha /255 inside polygon |
|---|---:|---:|---:|
| `#FFFFFF` | 255 | 0 | 0 |
| `#EEE7D7` | 231 | **10** | **0** |
| `#FFE1BA` | 230 | 12 | 0 |
| `#E6CD97` | 206 | 62 | 255 |
| `#EDD29B` | 212 | 50 | 255 |
| `#3B3532` | 54 | 255 | 255 |

The botanical `min(R,G,B) ≥ 246` key and the undergrowth shader's `#28362e` charcoal blend do not apply to Kiara. Her own luminance rules are the risk. A new transparent PNG needs an alpha-preserving preparation path, since the existing curl step replaces alpha. For white-paper exports, isolate the exterior and preserve enclosed pale marks. Keep the desired pigment on the original.

### Pond clipping and spectral treatment

[BankWater](../../src/reflection/bank_water.gd) draws the [sky shader](../../src/reflection/bank_sky.gdshader), shallow shelf, tree silhouettes and night patches beneath the chase. The proxy draws behind its parent’s surface ripples and glints. Floating pads and shoreline reeds can overlap the character. The polygon clips the layers. There is no dedicated soft shore-distance fade or explicit cloud occlusion over the kitten. Sky color remains visible through the translucent spirit.

[spirit.gdshader](../../src/reflection/spirit.gdshader) receives time, supersampling, local pond origin and pitch. It reconstructs coat color by dividing the viewport sample RGB by `max(alpha, 0.001)`. The shader then applies a water gradient, moving light band, warm-color preservation, inner rim and outer haze.

| Operation | Current setting |
|---|---|
| Ripple displacement | Up to ±0.17 game px horizontally and ±0.14 vertically |
| Sampling | Four offset silhouette samples plus eight samples at each of two radii, 20 texture reads per fragment |
| Ring radii | 1.0 and 2.6 game px |
| Rim | `smoothstep(0.08, 0.60, 1 − 0.76 × near edge − 0.24 × glow)` |
| Main opacity | `fur alpha × (0.69 + 0.16 × rim)` before haze and turn dissolve |
| Haze | `(1 − fur alpha) × (0.87 × near edge + 0.48 × glow)` |
| Warm preservation | `smoothstep(0.09, 0.25, R − B)`, multiplied by 0.90 for the mix |
| Water gradient | Cyan ≈ `#21ADD9` to violet ≈ `#8063DB` across UV y=0.24–0.78 |
| Rim and highlights | Ice ≈ `#ADFFFF` and moving highlight ≈ `#80E3FF` |

For a fully opaque interior the shader uses about 69% opacity. The main silhouette term reaches 85% at full rim strength. The separate haze and turn dissolve also affect the final alpha. The normalized R − B differences for `#E6CD97` and `#EDD29B` are 0.310 and 0.322, above the full warm-preservation threshold. Cream `#EEE7D7` is near 0.090 and takes more of the water tint.

## 7. Character sheet specifications

**Recommended approach.** Keep the cohesive sleeping illustration with a small breathing overlay. Use an articulated character for the reflected chase. Commission approved whole poses first to establish anatomy and emotional expression. Then request separate parts where they support motion.

### Sheet A · identity and pose calibration

Use a **3072 × 2048 px landscape canvas**, aspect 3:2, with six 1024 × 1024 cells in an invisible 3 × 2 grid. Allow 10–15% clear space on each side of each cell. Prefer genuine transparent RGBA PNG with opaque painted interiors. Pure white `#FFFFFF` is an alternative when alpha export is unavailable. Both layouts need revised source crops and careful handling of pale pigments.

| Row | Left | Center | Right |
|---|---|---|---|
| Top | Sleeping curl facing left | Sleeping curl facing right | Relaxed awake three-quarter portrait |
| Bottom | Long waking stretch | Airborne star reach facing left | Airborne star reach facing right |

Keep the head, shoulders, muzzle, ear shape, spine length and leg proportions consistent. The fully extended pose is about 1.6 times the width of the sleeping curl. Check which leg is nearer the viewer in each direction. The waking stretch is a proposed future transition.

### Sheet B · production parts after approval

Use **3072 × 3072 px**, with nine 1024 × 1024 cells. Provide hidden overlap at joints so a small rotation cannot expose a gap. Keep the registration guide separate from the painted parts.

| Row | Left | Center | Right |
|---|---|---|---|
| Top | Complete neutral sleeping curl | Sleeping head, ears and neck overlap | Alert head, clear eyes and cream muzzle |
| Middle | Torso and continuous coat swatch | Tail with overlapping root | Anatomical left front leg and straw paw |
| Bottom | Anatomical right front leg and dark paw | Anatomical left hind leg and dark paw | Anatomical right hind leg and tiny straw fleck |

Optional pieces include relaxed and attentive ears, half-open eyelids, a breathing patch, tucked tail tip and separate torso, tail and limb coat samples. Favor complete pose drawings for rest and approved key poses for a future stretch or gait. Keep markings assigned to the correct anatomical limb when creating jointed motion. The current rig consumes curved strips and foot textures. Independently illustrated full legs and ears would need renderer support.

### Proposed packing targets

Start with the current 600 × 448 allocations where possible. The larger sizes below are options for clearer edges, joint overlap and transparent gutters. A larger region needs coordinated changes to the builder, hardcoded source rectangles, mesh UVs and any fixed pixel tests.

| Element | Current px | Optional future px |
|---|---:|---:|
| Sleeping curl | 300 × 200 | 320 × 208 |
| Alert head | 280 × 290 | 288 × 304 |
| Sleeping head | 147 × 153 | 160 × 168 |
| Breathing patch | 150 × 127 | 160 × 128 |
| Moving forepaw | 90 × 80 | 96 × 80 |
| Moving hind paw | 90 × 70 | 96 × 80 |
| Tucked front patch | 50 × 26 | 56 × 32 |
| Tucked hind patch | 33 × 23 | 40 × 32 |
| Continuous coat | 149 × 80 | 160 × 96 |
| Independent tail | Procedural | 192 × 96 |
| Independent ear | Integrated | 80 × 80 |
| Reflected pose | 448 × 288 viewport | Retain the same frame if precomposing |
| Complete atlas | 600 × 448 | Up to 1024 × 768 for modular expansion |

A 1024 × 768 RGBA8 texture with mipmaps would take approximately 4 MiB. The existing 600 × 448 atlas already carries sufficient resolution for the current poses.

### Target visible sizes at default zoom

These are silhouette budgets. They exclude transparent padding, particles and spectral haze. The 4× values describe occupied art at that sampling density. The existing sleeping region uses 5× source resolution.

| Pose | Visible game px | Occupied artwork at 4× |
|---|---:|---:|
| Sleeping curl | 52–56 × 32–36 | 208–224 × 128–144 |
| Relaxed awake crouch | 60–72 × 36–43 | 240–288 × 144–172 |
| Awake sitting pose | 38–48 × 46–54 | 152–192 × 184–216 |
| Waking stretch | 74–86 × 28–38 | 296–344 × 112–152 |
| Walking pose | 62–76 × 35–44 | 248–304 × 140–176 |
| Playful airborne reach | 82–90 × 42–55 | 328–360 × 168–220 |
| Book portrait | 46–50 × 48–52 | 184–200 × 192–208 |

### Suggested palette

| Feature | Pigment | Direction |
|---|---|---|
| Darkest and main coat | `#302D32`, `#40393B` | Warm charcoal and brown-black |
| Secondary coat | `#59473F` | Woodland umber |
| Warm tortoiseshell patches | `#987252`, `#C29A68` | Restrained warm brown and muted honey |
| Anatomical left front paw | **`#E6CD97`** | Pale hay gold |
| Anatomical right hind fleck | **`#EDD29B`** | Tiny light straw spot |
| Chin | `#EEE7D7` | Soft warm ivory |
| Iris and iris shadow | `#A4CEC7`, `#638D8B` | Icy blue-green and muted teal |
| Eye highlight | `#E3F2E9` | Soft reflected light |
| Inner ear | `#AD8074` | Dusty rose-brown |

Keep the coat predominantly dark. Three or four broad irregular pigment groups read better at 35 px than dense flecks. Reserve the palest warm accents for the front paw, hind spot and cream chin.

## 8. Gemini prompts

Attach the [original Kiara study](../inspo/character-designs/kiara-sanctuary.jpg) for identity, the [tree reference](../inspo/character-designs/image_20e51d3b.jpg), [pond reference](../inspo/character-designs/image_db2f4911.jpg), [Burgundy and meadow illustration](../inspo/character-designs/red-and-meadow.png) and [gameplay capture](../../playtest/sanctuary-test/sunbeam.png) for scale and style. The [main guide](FAE_REALMS_ART_DIRECTION.md) establishes the woodland illustration language.

### Character identity and pose sheet

> Create a cohesive 3072 × 2048 landscape character sheet for Kiara, a beloved petite, slender dark tortoiseshell kitten living in a quiet enchanted woodland. Arrange six isolated illustrations in three columns and two rows with generous empty space.
>
> Match the supplied broadleaf and pine trees in drawing language, softly colored contours, rounded organic shapes, broad pigment patches, restrained cel-like shadows and gentle hand-painted detail. Use the existing kitten study for her identity and sleeping curl. Simplify her rendering so she belongs beside the illustrated trees and flowers.
>
> Give Kiara a slender torso, delicate legs, four distinct paws, softly pointed ears, a finely tapered independent tail, pale icy blue-green eyes and a small cream chin smudge. Keep her fur predominantly charcoal and warm brown with a few irregular muted honey patches. Avoid individual realistic fur strands, glossy 3D shading, hard black outlines, an oversized head, a thick round body and extremely short legs.
>
> Her anatomical LEFT FRONT PAW is pale hay-gold, approximately #E6CD97. Her anatomical RIGHT HIND FOOT carries one tiny straw-colored spot, approximately #EDD29B. Keep the other paws dark. Preserve these markings on the same limbs in both viewing directions. Let normal body overlap conceal them when appropriate. Avoid saturated orange and bright ginger.
>
> Top left, show Kiara sleeping in a compact curl facing left. Her eyes are gently closed, head near the straw forepaw and tail wrapped naturally around her body. Top center, show the sleeping curl facing right with correct opposite-side anatomy and coat markings. Top right, draw a relaxed awake three-quarter portrait with clear eyes, recognizable ears and the cream chin.
>
> Bottom left, show her waking into a long gentle stretch with forelegs reaching forward, shoulders low, hindquarters slightly raised and tail curved independently. Bottom center, show a playful airborne reach toward an imaginary point of light to her left. Lead with her pale left forepaw. Give her a credible spine, softly bent hind legs and a separate flowing tail. Bottom right, show the playful action in the opposite direction with anatomically consistent markings.
>
> Keep her head construction, muzzle, torso length, proportions and major coat patches consistent. Use diffuse light and subtle upper-left highlights. Leave every ear, paw and tail tip uncropped. Use genuine transparency or a pure white background. Omit labels, frames, scenery, ground shadows, moss platforms, spotlights, water, stars, magical trails and jewelry. Her sleeping form must remain readable at about 35 pixels tall. Keep the expression quiet, affectionate and slightly mysterious.

### Optional spectral treatment study

> Use the approved Kiara design for a separate study of her dreaming reflection in the enchanted pond. Show the complete, naturally proportioned kitten beneath the water, stretching her pale straw left forepaw toward a tiny point of starlight. Her physical body sleeps peacefully in the real garden. This underwater pose expresses her playful dreaming self.
>
> Use restrained translucency, soft cyan and lavender edge light, lowered contrast, delicate refraction and a suggestion of reflected sky crossing her. Let the original dark tortoiseshell coat, straw forepaw, tiny right hind-foot fleck, cream chin and icy eyes remain recognizable. Avoid a monochrome blue ghost, opaque duplicate, half-submerged standing pose, hard waterline cutting the body or a fused tail and hind leg.
>
> Deliver the treatment as a lighting reference. Keep the neutral production character free of baked water distortion, spectral transparency, bubbles, glows and stars.

### Separate sanctuary composition study

> Show sleeping Kiara in a quiet opening among low woodland moss and soft groundcover, beside one spreading rose with exactly one open ivory flower. Keep the surrounding yarrow, violet thistle and selected cream-edged ivy stalk identifiable. Let neighboring leaves fan gently away from the resting kitten. Integrate warm diffuse sunlight into the canopy shade with a soft contact shadow and restrained highlights. Avoid a hard spotlight, platform, dense sparkles or extra rose blooms. Preserve the scale and visual language of the supplied clearing. Deliver this scene as a composition reference separate from the character sprites.

## 9. Future review and implementation

- [ ] Approve the six whole poses beside the tree and Burgundy references at normal game scale. Review both sides for the left forepaw, tiny right hind fleck, chin and independent tail.
- [ ] Prepare the character parts with preserved interior alpha. Check the sleeping silhouette, eye highlights, chin, straw marks, joint overlap and mipmapped edges on dark green and pale blue.
- [ ] Preserve the body-centered pivot and verify the hover ellipse, 54 px Book drawing area and rose relationship. Inspect all six placement offsets and the fallback when crowded.
- [ ] Review the sunbeam separately from the character. Test lower surrounding foliage and canopy-aware light while preserving the botanical anchors and real interactive objects.
- [ ] Evaluate a gentle arrival, breathing, occasional ear or tail-tip motion and a finite chase followed by quiet reflection. Treat altar replay, stretching, walking and lake entry as future design choices.
- [ ] Review the complete reflected arc in both directions. Check the tail, ear tips and glow against the viewport and shore. Keep warm markings visible through spectral tint, without a second hit target or resource.
- [ ] Before shipping a later implementation, run isolated import and sanctuary tests, reload and host-removal checks, and compare performance on matching hardware. Preserve one resident, the existing v2 record, one encounter and one chord.
