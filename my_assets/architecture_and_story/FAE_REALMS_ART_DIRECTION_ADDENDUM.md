# Fae Realms — Art Direction Addendum

## Beauty at maturity

Version 1.0 | Companion to FAE_REALMS_ART_DIRECTION.md

**Core principle: the garden should become more beautiful as it grows, not merely more abundant.**

## 1. Purpose and evidence

This addendum addresses the prolonged-idle gameplay screenshot: a dense bank surrounding the pond, three charming broadleaf trees, planted Solar Burgundy flowers, extensive autonomous undergrowth and Kiara's sanctuary. Preserve the existing visual identity; improve the relationship between artwork, composition and simulation.

The screenshot shows three competing styles: rounded storybook trees and planted flowers, intricate botanical undergrowth, and painterly realistic kitten artwork. The background forest can remain more atmospheric to establish depth. Foreground interactive objects should share the storybook language.

References: original tree and pond studies; red-and-meadow.png; latest prolonged-idle screenshot (image(1).png); architectural_charter.txt; BUILDER_WORKFLOW_GUIDE.md (through 3C.6); PART_I_ECOLOGY_AND_SANCTUARY_SPEC.md. The latest screenshot is visual evidence, not proof of the current code or ecological state. Verify implementation against the repository before changes.

## 2. Visual benchmark — preserve what works

- Trees and Solar Burgundy flowers are the primary rendering benchmarks: bold desaturated outlines, rounded organic shapes, broad colour patches, selective highlights, expressive asymmetry and readable silhouettes.
- Preserve the little walking seeds, glowing circuit connections, atmospheric forest backdrop and restrained interface unless a specific defect warrants a change.
- Maintain the cozy, cute-creepy, gently eldritch atmosphere. Avoid generic cartoon clip art, Victorian botanical plates and photorealistic foreground creatures.
- Keep species recognizable. Simplify anatomy and rendering rather than replacing every plant with a generic leaf shape.

## 3. Undergrowth diagnosis

The upper-left bank reads as a continuous noisy texture rather than distinct plants. Thin stems, fine veins, repeated upright silhouettes, similar heights and tightly packed colonies compete with the focal trees and flowers. The lower bank also contains scattered repeated stamps. Redrawing the sprites alone may not solve the composition problem.

### Visual hierarchy

| Layer | Role | Art direction |
|---|---|---|
| Ground carpet | Continuous habitat | Soft moss, soil, clover and colour washes; low contrast, no hard tile edges |
| Low vegetation | Young shoots and matrix cover | Few broad blades, compact forms, restrained outlines and detail |
| Focal colonies | Recognizable botanical discoveries | Distinct silhouettes, flowers and berries, room to read individual plants |
| Structural vegetation | Trees, large shrubs and climbers | Strongest masses, clear anchors, coherent canopy and root structure |

Use the existing four growth forms (ground, broadleaf, upright, arching) to create rhythm. A recoloured fern is not a new silhouette. Mix low cushions, broad leaves, upright flowers and arching fronds. Let the carpet carry density without turning every patch into a competing focal point.

### Negative space and habitat transitions

Open ground is a deliberate compositional element, not failed growth. A mature garden should contain dense thickets, sheltered pockets, irregular edges, quiet openings and gradual transitions. Avoid uniform spacing, repeated rows and a wall of equally tall grass. Preserve pond readability and the visual dominance of player-planted flowers and trees.

## 4. Maturation and local composition

Proposed direction, not a confirmed gameplay change: ecological succession should produce a calm mature woodland. Young shoots colonize, dense beds develop, and mature compositions resolve into dominant forms with low cover and open edges.

Prefer presentation-level changes first: vary shoot scale and pose using existing stable variation and neighbour context; reduce high-frequency detail; let sheltered shoots stand taller and open-edge shoots fan outward; visually merge compatible low cover without merging domain identities. Preserve the existing lean cap of 8 degrees unless deliberately revised. Keep mushrooms and contact shadows still.

A local visual density budget should consider projected silhouette area, height distribution, contrast, overlap and number of competing focal forms, not merely count plants. Tune it using captures, not arbitrary global caps. Do not hide valid interactive objects or botanical discoveries. Never create invisible occupied ground, change ownership, reroll species, erase discoveries, or alter charge/settlement rules as a side effect of rendering.

If presentation alone is insufficient, propose deterministic ecological self-thinning or succession as a separate domain change with explicit rules, migration and tests. Do not silently introduce it during an art replacement.

## 5. Kiara's sanctuary

The current realistic kitten and bright spotlight feel placed on top of the woodland rather than belonging to it. The sanctuary should be an intimate, quiet discovery, not a spectacle or a new mandatory habitat.

### Character brief

Kiara is a petite, slender dark tortoiseshell kitten. Preserve pale icy blue-green eyes, cream chin smudge, orange anatomical LEFT FRONT paw and tiny orange dot on anatomical RIGHT BACK paw. Use simplified irregular patches of charcoal, warm brown and muted orange instead of individual fur strands. Rounded contours, gentle asymmetry, readable ears and tail, peaceful curled pose. Avoid an excessively round or generic chibi cat. Markings must remain on the correct limbs in both facings and reflected poses; do not simply mirror asymmetric markings.

### Sanctuary composition

- One ivory white rose bloom per plant; keep it simple, recognizable and emotionally significant.
- Preserve the yarrow, violet thistle and selected variegated ivy stalk as meaningful botanical anchors. Do not change their documented emergence or planting conditions.
- Give the resting kitten a quiet pocket of low moss and soft ground cover. Surrounding plants may visually fan away or remain lower where appropriate; do not remove their domain presence.
- Integrate a warm diffuse sunbeam with existing shade and ground lighting. Avoid a hard circular spotlight, excessive sparkles or a separate pasted-on platform.
- Keep the kitten's contact shadow, breathing motion and resting silhouette readable at game size. The rose and kitten should remain visible without overwhelming the rest of the garden.

## 6. The Wood Beneath the Water

The screenshot's reflected kitten reads almost like a second physical animal standing on the pond. It should instead feel like the same animal dreaming in another world.

Use a playful alternate pose chasing starlight while the surface kitten sleeps. Experiment with restrained cyan/lavender spectral tint, lower contrast and opacity, ripple distortion, partial sky/cloud occlusion and soft clipping at the shoreline. Keep mapped stars and sky legible. Avoid an opaque duplicate, hard cutout or overly bright ghost.

Respect the reflection contract: one resident identity, alternate pose only, no second AI, hit target, cargo, charge or discovery. Profile the existing water mask before adding a render pass. A shared viewport is an option, not a requirement.

## 7. Gemini — artwork generation briefs

Attach the original tree and pond illustrations, red-and-meadow.png and the gameplay screenshot as style/context references. Attach each existing botanical plate as a subject reference only. Use the master prompt from the main art direction guide plus the following instructions.

### A. Undergrowth calibration sheet

Create six independent vegetation assets: compact meadow grass, broadleaf ground cushion, arching woodland fern, upright violet thistle, blueberry shrub and marsh sedge. Match the tree and Solar Burgundy rendering exactly: dark soft contours, broad rounded shapes, few internal marks, restrained texture and broad colour shading. Distinguish their silhouettes at small size. Keep species-specific features. No baked terrain rectangle, directional spotlight, text or frame. White or transparent background, generous separation. Provide high-resolution source artwork and independent shoot/frond variants suitable for atlas preparation. Do not generate a complete fixed meadow as the only output.

### B. Full botanical collection

After calibration approval, apply the same treatment to all existing vegetation references using the individual briefs in the main guide. Keep the four habitat identities, all six fern variations, Mythic morphology and the single-bloom sanctuary rose. Provide low-cover companions and mature focal forms where useful; do not add arbitrary new species or magical effects. Separate optional glows from base artwork. Review at target sprite size before proceeding to the next batch.

### C. Kiara character sheet

Create a cohesive storybook character sheet for the petite slender tortoiseshell kitten described in section 5. Match the woodland tree and fox reference style, not realistic fur painting. Show sleeping curl, relaxed awake pose, playful reach toward a star, and both facings. Include separated body, head, ears, paws and tail with overlapping joint artwork and a separate pivot guide if needed for rigging. Keep anatomical markings consistent. No text on production sprites, no baked lighting or scenery. Provide an additional sanctuary composition study with one ivory rose, low moss, surrounding yarrow/thistle/ivy and soft sunlight; this is a concept, not a flattened production sprite.

### D. Alternate-world kitten

Use the same approved Kiara design. Draw a playful reaching/chasing pose with a clear silhouette and the same anatomical markings. Provide neutral base artwork plus an optional spectral treatment study in soft cyan and lavender. Leave ripple distortion, clipping, opacity and sky blending to runtime. Do not bake a pond or star field into the character sprite.

## 8. Codex — implementation handoff

1. Inspect the current flora atlas, botanical blueprints, renderer, colony view, cluster context, ground carpet, reflection and sanctuary contracts. Treat the builder guide as a historical baseline, not a guarantee of current code.
2. Reproduce the prolonged-idle composition in a disposable profile. Preserve a baseline screenshot and model snapshot. Investigate the saving-disabled banner separately; its cause is unknown from the screenshot.
3. Replace art incrementally. Preserve stable species IDs and atlas slot assignments. Document any necessary atlas extension. Existing documented atlas: 960 x 1440 px, six 160 px tiles across, soil anchor near (80,144), transparent padding. Prepare source artwork offline; do not load large concept sheets in the live game.
4. Improve composition with deterministic presentation choices first. Use existing spatial/context caches and shared materials; avoid per-leaf nodes, per-frame topology queries or per-entity viewports. Preserve the shared wind clock and shade ink treatment toward #28362e. Keep the root anchor fixed.
5. Integrate Kiara and sanctuary as separate visual components. Preserve the single bloom, selected ivy stalk, resident identity and encounter semantics. Keep reflection as a read-only projection.
6. Run existing regression tests, compare identical starting states and ticks, and profile the dense scene on the same hardware/settings. The builder guide reports 306 idle draw calls in its 116-plant stress test; use that as a historical comparison, not a universal performance guarantee.
7. Deliver before/after captures, changed files, test results, performance measurements and remaining visual issues. Do not claim success based only on a staged dense screenshot.

## 9. Acceptance — beauty after extended growth

Capture the same camera, scale, starting garden and actions at 1, 5, 15, 30 and 60 simulated minutes. Include a prolonged idle run, a crowded edge, open meadow, canopy shade, marsh and sanctuary/reflection. Review at actual game size and enlarged crops. Compare daylight and available twilight/night states; do not implement deferred weather just for this review.

- [ ] Trees and Solar Burgundy remain the dominant style and visual anchors.
- [ ] Undergrowth no longer reads as a noisy botanical texture.
- [ ] Ground cover, young shoots, focal colonies and structural plants are distinguishable.
- [ ] Distinct growth forms create rhythm; repeated stamps and uniform heights are reduced.
- [ ] Mature garden retains intentional openings and irregular edges.
- [ ] Focal plants remain recognizable and interactive objects remain readable.
- [ ] Kiara matches the storybook style and all anatomical markings remain correct.
- [ ] Sanctuary reads as a quiet integrated resting place with one ivory bloom.
- [ ] Reflected Kiara reads as an alternate-world projection, not a second animal.
- [ ] Art changes do not alter species selection, ownership, charge, discovery or deterministic replay.
- [ ] No invisible occupied-ground regression; compare autonomous growth and reloads.
- [ ] Atlas padding, anchors, batching and performance remain acceptable.

## 10. Work order and document ownership

| Priority | Deliverable | Owner |
|---|---|---|
| 1 | Six-asset calibration and approval | Gemini + art director |
| 2 | Full vegetation restyle and atlas preparation | Gemini + Codex |
| 3 | Local composition and density improvements | Codex + art director |
| 4 | Kiara character sheet and sanctuary concept | Gemini |
| 5 | Sanctuary integration and reflection treatment | Codex |
| 6 | Extended autonomous-growth review and regression tests | Codex + art director |

Keep this file beside the main guide in docs/art/. The main guide owns the visual identity and species prompts; this addendum owns mature-garden composition, sanctuary refinement and screenshot-driven acceptance. Repository contracts own actual simulation semantics. Where older ecology notes conflict with newer implementation, verify the current contract and tests before editing. The artistic proposals here do not authorize a gameplay redesign.
