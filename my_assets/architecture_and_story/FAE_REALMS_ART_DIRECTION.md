# Fae Realms — Art direction & vegetation production bible
Version 1.0 · Art and AI-builder handoff · Part I

## 1. Artistic north star
Enchanted botanical storybook × living alchemy × gentle eldritch folklore. A peaceful woodland that becomes increasingly strange through observation. The garden is an ecosystem, a living electrical circuit and a symbolic landscape. European folklore, alchemy and Jungian motifs should emerge through behavior, reflections and material transformations rather than explanatory decoration. The awakening spirit tends the clearing; the innocent, curious, powerful and slightly uncanny Dew-Maw Sovereign is the Part I climax. Preserve a satisfying standalone garden before expanding the Other Wood.

**Beauty first, readability always.** Botanical identity without botanical rendering. The garden is something the player can read; the simulation composes the garden from an illustrated vocabulary.

## 2. Reference hierarchy
- `image_20e51d3b.jpg` (broadleaf and pine trees), `image_db2f4911.jpg` (pond), `forest-animal-appearance-animations.jpg`: authoritative rendering, perspective and atmosphere.
- `red-and-meadow.png`: secondary reference for simplified flower shapes; the red flower, grassy mound and nodding purple bloom are especially useful.
- `image_bacd4e3c.jpg` and remaining botanical studies: subject anatomy, pigments, growth habit and variants only. Do not copy their fine botanical rendering.
- `BUILDER_WORKFLOW_GUIDE.md`: latest supplied implementation baseline, through Phase 3C.6 / 93c0eb1.
- `PART_I_ECOLOGY_AND_SANCTUARY_SPEC.md`: ecology, species gates, sanctuary and future wildlife; older implementation baseline.
- `architectural_charter.txt`: vision and proposed future responsive systems, not a binding description of implemented code.

Where style conflicts, the trees win. Where technical documents conflict, inspect current repository contracts and tests; do not silently restore obsolete wash-only growth, spacing or save rules.

## 3. Illustration language
- Rounded, organic, asymmetric silhouettes; gently exaggerated proportions. Preserve distinctive points, thorns and leaf shapes where essential to identity.
- Dark desaturated green, teal or warm-brown outlines, slightly irregular and confident. Avoid thin botanical ink and heavy pure-black cartoon contours.
- Broad, softly defined shadow patches, two or three main value masses, selective rounded highlights and restrained hand-painted texture. Avoid fine hatching, dense veins, photorealism, glossy 3D and muddy watercolor.
- Simplify leaf counts, petals, bracts and seed heads; make important structures larger and readable. Do not turn every species into the same rounded bush.
- Slightly elevated frontal view matching the trees; diffuse lighting, subtle upper-left highlights, no hard baked cast shadows. Keep roots anchored.
- Use magic selectively: small glowing centres, opalescent surfaces, hidden eyes and strange silhouettes. Ordinary vegetation provides contrast. No gratuitous sparkles or neon.
- Keep the charming and uncanny in balance: neither generic children's clip art nor horror. Let the quiet sanctuary remain quiet.

## 4. Habitat palettes
First swatch is the documented habitat wash; remaining swatches are proposed complementary art colors, not mandatory exact pigments.

| Habitat | Palette | Visual identity |
|---|---|---|
| Marsh (`marsh`) | #3b5e54 #709889 #A1C1AA #8FA6D0 #D8DFE6 | Sedges, aquatic leaves, soft periwinkle ripples |
| Broadleaf shade (`shade`) | #38593d #648A61 #9ABD85 #B9CE9B #B98D9B | Moss, broad leaves, layered sheltered foliage |
| Pine needles (`needles`) | #5c4938 #365B55 #63877C #B48A58 #E6DECC | Cool teal against russet litter, fungi and pale ghost plants |
| Meadow (`meadow`) | #4c6b42 #8EAE75 #B6CB91 #DCC48A #C78694 | Airy grasses, golden seeds, cream umbels and floral accents |
| Magical accents (not a habitat) | #EEE7D7 #C8D8E5 #B7A2CF #96708E #674254 #45323F | Ivory, opal, dusty violet and deep plum |

## 5. Composition, rarity and growth
Use the existing four growth forms: ground, broad-leaf, upright bloom and arching. Different species must contribute different visual rhythms, not just recolored versions of the same arch. Common plants form a quiet ecological foundation; uncommon plants provide accents; rare plants reward close observation; Mythic plants express specific ecological conditions. Rarity is not equivalent to brightness. Do not alter rarity weights or gates as part of an art replacement.

Create complete species plates for approval and Book use, then reusable shoot/frond or compact plant sprites for runtime. Do not split every leaf into a separate draw operation. Keep soil, shadows, foreground tufts and optional effects separable where practical. Existing focal colonies use two to four shoots; one colony remains one domain entity. Younger offshoots should look subordinate. Shelter favors taller, narrower poses; open edges fan outward; canopy shade cools colors and softens ink. Preserve root anchors while posing.

## 6. Visual grammar: the picture must tell the truth
| Signal | Meaning / direction |
|---|---|
| Height, density | Age, growth and shelter; proposed morphology extensions must follow domain state |
| Lean | Open space or canopy context; existing pose limit ±8 degrees |
| Circuit thread | Connection may remain visible at equal potential |
| Moving glint | Actual electrical transfer only; fade when exchange stops |
| Glow | Charge/activity where explicitly mapped; decorative highlights must not imply flow |
| Wind / stillness | Shared gusts; mushrooms and contact shadows remain still; dormancy has its own pose |
| Reflection | Same entity, possibly alternate pose; never a second owner or resource |
| Route / Chronicle | Prediction versus memory, visually distinct from present transfer |

Future material-memory mappings (proposals): storm → branching patterns and static; dew → rounded translucent forms and iridescence; shadow → deep pigments and hidden eyes; bloom → fuller petals and warm accents. Use bounded deterministic variation, masks and shared shader parameters; avoid unbounded procedural complexity. Rendering reads committed state and never changes gameplay or rerolls discoveries.

## 7. Production contract for Codex
Current supplied baseline: `art/flora/botany.png`, 960 × 1440 px, six columns of 160 × 160 px tiles. Soil contact near (80,144) within each tile. Preserve existing slot assignments and stable species IDs. Transparent padding prevents texture bleed; feather soil and use foreground tufts to hide joins. Generate high-resolution source art first, then prepare tiles with the existing `tools/art/prepare_botany.py` workflow after inspecting it. Do not overwrite the atlas until a candidate is approved.

Use shared textures, shared wind material, tip-weighted bending and existing `self_modulate` / `open_light` behavior. Existing shade ink tends toward #28362e below 0.18 luminance. Climbers use four overlapping feathered growth sections rather than a rectangular reveal cutting leaves. Keep ordinary and variegated stalks separately addressable. Floating lilies need aquatic anchors; do not bake a large water patch into their runtime sprite. GroundCarpet owns habitat washes; art must not change footprint or eligibility.

Keep pure domain rules separate from presentation. Read current flora/core/reflection contracts and atlas mapping before implementation. Preserve deterministic selection, save compatibility and ownership. No new per-plant viewport, per-leaf draw routine or runtime AI dependency. Existing benchmark reported 306 idle draw calls in a 116-plant stress scene; use matching hardware/settings and compare against current baseline, not a universal performance promise. Use F6 disposable pond bank for art experiments; use isolated profiles for F5 clearing tests.

## 8. Master prompt for Gemini or an image generator
Attach the original tree and pond references plus the relevant subject study. Append one brief from section 9.

> Create beautiful hand-drawn 2D environmental artwork for Fae Realms, a cozy enchanted woodland storybook with subtle eldritch folklore. The supplied tree and pond images are the authoritative style references. Match their confident soft dark outlines, rounded organic silhouettes, broad color patches, restrained cel-like shadows, selective highlights, muted woodland pigments and slightly elevated frontal perspective. The botanical study defines subject identity only: preserve its distinctive anatomy, colors and growth habit while completely replacing its Victorian botanical rendering. Simplify small structures and exaggerate the important ones. Make the plant feel drawn by the same illustrator as the trees, not a scientific specimen or generic vector icon. Prioritize a beautiful, expressive silhouette readable at small game size. Use diffuse light and minimal ground detail. Produce complete uncropped isolated artwork, generous padding, plain white or transparent background, no labels, frames or overlapping assets. For modular sheets, separate each shoot or frond, align roots consistently and keep effects and ground details separate. Avoid fine hatching, intricate veins, excessive petals, realistic engraving, heavy gradients, glossy 3D, neon, hard black outlines and photorealism. Do not add magic unless specified.

## 9. Individual generation briefs
Each row is a subject-specific suffix to the master prompt. Produce an approved reference plate first; the modular output is a proposed production target to reconcile with the actual atlas mapping. Preserve original variants rather than inventing new species IDs.

| Subject reference | Art direction and requested output |
|---|---|
| `thistle.png` | Violet thistle: fluffy chunky purple crowns, green thorny cups, simplified jagged basal leaves. Whole three-head plant plus isolated bloom and compact shoot. Keep recognizable spines. |
| `fern-variations - Copy.jpg` | Six distinct studies: young curled fiddleheads, partially unfurling fern, mature green fern, blue fan-leaf maidenhair, copper fern, silver fern. Fewer broad leaflets; retain curls and contrasting silhouettes. Separate fronds/shoots. |
| `ampelopsis - Copy.png` | Porcelain berry climber: thick curling vines, pastel turquoise/lavender/cream berry clusters, broad lobed leaves. Separate ordinary and cream-edged foliage; four overlapping vine sprays and optional bough attachment. Trunk is a reference, not baked into vine sprite. |
| `arrowhead - Copy.png` | Broad soft arrow-shaped leaves, tiny white flowers, upright marsh stems. Compact rooted shoot; separate water accent. |
| `blueberry-bush - Copy.png` | Compact branching shrub, broad oval leaves, plump dusty-blue berries, restrained highlights. Whole bush and reusable branch cluster. |
| `bog-lantern-iris - Copy.png` | Iris ‘Star-Mirror’: broad purple petals, upright sword leaves, golden and lunar-blue centre. One flowering shoot, bud and optional localized glow mask. |
| `cranberry-bush - Copy.png` | Low spreading shrub with small rounded leaves and plump ruby berries. Keep lower and denser than blueberry. Compact ground clusters. |
| `ghost-pipes - Copy.png` | Monotropa: curved ivory stems, drooping translucent bells, uncanny quiet presence. Separate coral-like fungus from ghost pipes; two cluster sizes, no baked glow. |
| `ground-rose-bush - Copy.png` | Sanctuary white groundcover rose: sweeping thorny branches, simplified leaf groups, exactly one ivory open bloom per plant; all other growth foliage. Separate plantable shoot and flower-free foliage. Avoid extra open flowers or buds implying extra blooms in the runtime rose. |
| `hellebore - Copy.png` | Dusty pink and cream nodding flowers, broad palmate leaves, simplified golden centres. Compact shoot with distinct downward-facing blossom. |
| `heuchera - Copy.png` | Layered scalloped burgundy/plum leaves and delicate pink bells on slender stems. Broad-leaf mass contrasts with arching ferns. |
| `ivy-variegata - Copy.png` | Thick curling stalk, rounded star-shaped leaves, broad cream markings. Green and variegated versions; overlapping growth sections and per-stalk mask. |
| `lakeside-marshy-undergrowth - Copy.png` | Four independent assets: sedge with chunky seed heads, blue forget-me-nots, rounded aquatic leaves, cotton-grass with soft ivory heads. Keep silhouettes distinct; separate water/soil. |
| `lilium-nightrider - Copy.png` | Deep burgundy-black lily, curled broad petals, golden stamens, restrained celestial speckling. One flowering shoot and bud; preserve dark identity in shade. |
| `meadow-grasses.png` | Golden seed heads, broad arching blades, occasional clover. Three mature silhouette variants and two small tufts; avoid repetitive horizontal ground strips. |
| `nymphaea-ghost-waterlily.png` | Nymphaea ‘Opal-Nocturne’: rounded mother-of-pearl petals, midnight centre, subtle starlight, broad floating pad. Separate bloom, bud, pad and optional glint; no baked water field. |
| `pine-forest-grasses - Copy.png` | Cooler, darker narrow blades with simplified seed sprays. Three mature variants and two small tufts; separate russet needle litter. |
| `pine-undergrowth.png` | Four assets: moss/berry cushion, chunky red-spotted toadstools, ivory ghost pipes and low teal fern. Separate fungi from moving foliage; avoid duplicate species IDs. |
| `pond-marsh-grasses.png` | Three mature sedge/reed silhouettes and two small tufts, broad curved blades, rounded seed clusters. Separate aquatic accents. |
| `red-and-meadow.png` | Preserve already closer storybook style: coral red flower, rounded flowering grass mound, lavender, nodding purple bloom and pale yarrow umbels. Minor simplification only; separate five assets. |
| `image_bacd4e3c.jpg` | General grass collection: preserve seven distinct tuft silhouettes and seed-head types, including wetland form; broaden blades and simplify fine detail. Reuse existing grass families where applicable. |

## 10. Mythic and sanctuary continuity
The ecological spec defines five conditional Mythic gates: Star-Mirror iris (marsh, Sol/Luna pair, dew and charge); Opal-Nocturne (aquatic anchor, charge, dew and qualifying night/reflection/nacreous sky); Nightrider (awake broadleaf shade, Sol/Luna, charge and night/reflection); ghost pipes (connected pine circuit and charge); variegated Ampelopsis (mature multi-circuit trunk and charge). Artwork should evoke these conditions, not implement them. Preserve the exact predicates in code.

The sanctuary is a future optional encounter: yarrow, violet thistle and woodland ivy qualify a physical rose shoot; valid planting yields one ivory bloom, one variegated stalk and one kitten. The kitten is petite dark tortoiseshell, icy blue-green eyes, cream chin, orange anatomical left front paw and tiny orange dot on right back paw. Preserve markings across facing and reflection. The sleeping surface animal can have a playful reflected pose. Do not make the rose a glowing trophy or a random drop.

## 11. Future creature, atmosphere and reflection direction
Wildlife should express one readable gesture first: playful tree-cat, warmth-seeking manul, sleeping fox with awake cyan twin, dew-bearing beetle, spore-backed toad, moon owlet, star-bellied newt and static-spined hedgehog. These are upcoming designs. Use shared segmented rigs with named pivots and hidden joint overlaps. Reflections share entity identity and never create cargo or another AI.

Night-dew: indigo tear → violet climbing drop → lavender/turquoise glass → opalescent sphere with midnight core and pinpoint starlight. One continuous physical event, not four items. Nacreous clouds: thin-film rose, violet and turquoise in reflected sky. Dark Night: petrol-blue canopy, quiet blooms and localized eyes/glow. Were-plants communicate electrical roles through jaw direction, lure posture and swelling storage. Fulgurite records storm history; avoid implying unlimited energy. Sovereign: curious, silly, innocent, five-eyed, four-winged and arch-haloed; powerful without knowing it. Keep these future passes separate from current vegetation replacement.

## 12. Workflow and acceptance
1. Gemini: calibrate with six assets (thistle, fern, blueberry, iris, meadow grass, ghost pipes). Use a spacious 3 × 2 sheet, no labels. Review beside original trees at equal game scale.
2. Approve style before generating remaining families in small batches. Keep high-resolution originals and rejected variants separate from production textures.
3. Codex: inspect atlas slots, renderer, contracts and preparation script; propose a mapping and preserve IDs. Prepare candidate atlas and compare with existing artwork before replacement.
4. Review isolated sprite, crowded colony, sun/shade, open edge, intermediate growth, pond reflection and actual game-size capture. Use identical camera and elapsed time for before/after.
5. Run relevant import, headless, replay and visual/performance checks. Art changes must not affect ownership, charge, discovery or save results. Compare a real autonomous growth sequence as well as a staged stress scene.

Acceptance checklist:
- [ ] Beautiful and recognizably drawn in the tree style, not Victorian.
- [ ] Species identity, silhouette diversity and intended variants preserved.
- [ ] Clear at gameplay size; consistent ink, lighting and perspective.
- [ ] Ground contact, padding and atlas slot verified; no clipped growth or sticker edges.
- [ ] Shade, wind, overlap and reflection behave correctly; mushrooms remain still.
- [ ] Magic and moving signals communicate actual state where applicable.
- [ ] Mythic/sanctuary distinctions preserved; no accidental gameplay changes.
- [ ] Current contracts, tests and benchmark reviewed; no regressions accepted silently.

## 13. Documentation ownership
Suggested repository structure: `docs/art/ART_DIRECTION.md` (this guide), later split into vegetation prompts, sprite production, responsive graphics, creatures and reflections only when useful. Keep one authoritative technical contract per feature; link rather than duplicate mutable rules. Sources: supplied Builder Workflow Guide §§2–4; Part I Ecology and Sanctuary Spec §§1–8; Architectural Charter (vision and proposed architecture); original reference images. Current repository must be checked before implementation.
