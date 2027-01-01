# Fae Realms · Part I ecology, rarity, night-dew and sanctuary

**Design baseline** · Godot 4.8 · `responseve-circuits` · `8c5fe5d` · isolated [pond bank](../../pond_bank.tscn)

A grass head bends beside a flower. A bead climbs the stem. A seed crosses the bank
and leaves a little stand of ferns. Over time the garden becomes a place where an
animal might choose to sleep. The pond is where a player can catch that animal dreaming.

| Part I | Player experience | Status |
| --- | --- | --- |
| I · A reflection answers | Tend a flower by water, watch one pearl form, follow a seed and find what grew. | The bank supports dew, walkers, four habitat washes, weighted focal colonies, five Mythic gates and the Book. |
| II · The stones remember | Cultivate habitat, recognize rare conditions, notice a visitor and its reflection. | Wildlife and the optional sanctuary are upcoming passes. |
| II–III · Storm and crossing | Read an approaching eclipse, raise a henge and meet the keeper of the crossing. | Deferred to the Henges/Sovereign pass. The sanctuary is independent of the ending. |

Follow the [Part I work order](../../BACKLOG.md#agreed-work-order) and [story](../../CONCEPT.md).
This specification leaves the v1 clearing, personal saves and Phase 3C untouched.

## 1. Where a decision lives

| Boundary | What it owns |
| --- | --- |
| [GardenModel](../../src/core/garden_model.gd) and [GardenStep](../../src/core/garden_step.gd) | One pure domain per bank. Every 0.25 s, preflight the circuit and ecological changes, then commit once. A refused step leaves the garden intact. Reserve competing weave sites in seed ID order. |
| [GardenClock](../../src/core/garden_clock.gd) and [PondBank](../../src/core/pond_bank.gd) | Run up to eight 4 Hz steps per frame, carry time debt and interpolate adjacent committed states. Snap when catching up. Growth, rest and dormancy advance in light. |
| [Botany](../../src/flora/botany.gd) and [GardenGround](../../src/core/garden_ground.gd) | Resolve habitat, neighbours and seeded choices from garden coordinates. The domain never samples a sprite, shader, clock on the wall or pointer. |
| [BotanicalBlueprint](../../src/flora/botanical_blueprint.gd) and [BotanicalAtlas](../../src/flora/botanical_atlas.gd) | Share anatomy, pigments and stable art regions by species ID. Keep weight, eligibility and individual garden facts outside the artwork. |
| [FloraRenderer](../../src/flora/flora_renderer.gd) and [BankWater](../../src/reflection/bank_water.gd) | Present detached values. A bend in the wind, a reflective glint or a hidden view cannot make a discovery or spend a source. |

In Java terms, the proposed species rules are immutable records evaluated by a
selection strategy. Blueprints and atlas tiles are Flyweights. Each patch owns its
identity, charge and age. A variegated leaf belongs to one instance, so changing a
shared blueprint would mark every garden.

## 2. The living bank today

### One creeping night-dew pearl

Only actual discharge at a vacant flower contact advances condensation.
[FlowerView](../../src/flora/flower_view.gd) follows one drop along two joined Bézier
curves. The [glass shader](../../src/flora/night_dew.gdshader) changes its shape and
colour continuously with `progress = condensation / 1.5`. The percentages below
are visual checkpoints. They do not create four items.

| Stage | Sight at play scale | Physical state |
| --- | --- | --- |
| 1 · 0–25%, study at **17%** | An indigo-black tear gathers at pond contact and follows the runner to the stem base. | Condensation only |
| 2 · 25–60% | A slender translucent twilight-violet drop stretches as it climbs the stem. | Condensation only |
| 3 · 60–85% | Lavender and turquoise move through the glass. The drop reaches the leaf near 68% and settles. | Condensation only |
| 4 · 85–**100%** | The neck rounds away. At 100% an iridescent sphere holds a midnight-sky core with one pinpoint of starlight. | Commit exactly one selectable dew pearl at threshold. |

The physical bead takes over at the same leaf tip. Its occupied place blocks further
credit. Moving an unfinished contact inland loses that progress. The reflected shoot
and its stars cannot supply a second bead.

### Calm AFK equilibrium & overcrowding-gated sublimation

1. A walker carries **one physical seed**. Its parent's ordinary place stays reserved.
   Arrival earns no immediate charge or rest. At `Q >= 0.0625` and
   `Q / 0.25 >= V_flower - 0.01`, the seed can rest for eight light steps and weave.
   A 0.75 flower can satisfy a seed at 0.1875 charge.
2. [WalkerState](../../src/fauna/walker_state.gd) grants up to eight lit steps of
   golden eyes and raised arms for charging and up to eight for the weave. A
   receipt of at most 0.000001 still transfers its real value quietly.
3. **`WALKER_DORMANT`** names the tucked, warm-eyed pose. The implementation uses
   `dormant_steps > 0` over the existing activity. Equilibrium without progress,
   blocked soil or an idle stranded visitor can enter it. Arms lower and the halo
   goes out. A pause cannot refill the pulse.
4. After **128 consecutive dormant light steps** (32 s of light), retry the ordinary
   action first on step 129. If still idle **and active walkers in the glade exceed 4**
   (`active_walkers > 4`), `TO_POND` follows the nearest reachable dry landing at
   6 px per light step. Keeping a calm baseline of 3–4 tucked seeds ensures future
   3-arch henges and storm processions always have local participants without overcrowding.
   An impassable route leaves the seed available, and planting can intercept it until arrival.
5. At arrival the model consumes that seed once, releases the parent's place if it
   survives and emits `sublimated(seed_id, shore)`. BankWater clips a star and ripple
   to the pond for 1.8 s, retaining at most twelve. The effect grants no charge,
   permanent star, second seed or ritual credit.

The [walker view](../../src/flora/walker_view.gd) refinement scales the pose to 70%.
Walking and returning faces span 15.4 px before the shore fade, raised faces 19.6 px
and tucked faces 14 px. Keep the unlifted 15 px hit radius, full-size ×2 count and
wheel access to each coincident ID. Hover reports charge without locking selection.

## 3. Forest-floor wash and focal colonies

Every successful weave preserves the seed’s ID, traits, charge and `variation_seed`
in one terminal patch. It produces no seed, obstacle or circuit site. The ground
takes on the habitat’s colour. Only an eligible `&"focal"` colony adds visible
shoots and a botanical discovery. Grass blades and shadows belong at those roots.

### Habitat order and ground colour

Read this table from the top down at the settled spot. Each weave needs a dry
footprint, including the bank approach to a floating waterlily.

| Priority and zone | Geometry in the bank | Forest-floor wash |
| --- | --- | --- |
| A · Pond / `marsh` | Shore contact, nearest water distance `12 < d <= 36` px | Damp sedge-teal `#3b5e54` |
| B · Broadleaf / `shade` | Dry root link to an awake broadleaf within 160 px | Cool moss-green `#38593d` |
| C · Pine / `needles` | Conifer proximity via `has_needles` | Warm russet needle litter `#5c4938` |
| D · Meadow / `meadow` | Remaining open ground | Warm meadow-olive `#4c6b42` |

[GroundCarpet](../../src/flora/ground_carpet.gd) spreads from a radius of 4 to
**88 px** over **96 light steps** (24 s). The [shader](../../src/flora/carpet.gdshader)
feathers each edge with noise fixed in garden coordinates. Overlapping weaves
merge on one cached surface below the pond. Keep the underlying painted shadows
and light visible. Aim for 0.32–0.42 opacity in the interior, with 0.36 at a single
centre, a 0.40 cap at overlaps and a smooth fade to zero at the edge.

Keep the existing `matrix_kind` key and weights for deterministic v2 replay.
They never create standalone grass sprites, satellite tufts or Book entries.
The wash uses the patch’s zone and age. A colour change cannot alter a focal draw.

### Focal rarity tiers (`layer = &"focal"`)

| Focal rarity | Weight per eligible species | Suggested visual distribution |
| --- | --- | --- |
| Common | ~1.0 | Familiar patches of yarrow, fiddleheads, sedges or forget-me-nots |
| Uncommon | 0.30–0.50 | Scattered astilbe, woodland cyclamen, toadstools or violet thistle |
| Rare | 0.08–0.18 | Occasional cotton-grass, lily of the valley, nodding poppies or silver lady fern |
| Mythic | Conditional | Each species has an explicit ecological/circuit gate. The sanctuary rose comes exclusively from a plantable shoot and has no random weight. |

### Selection procedure

1. Use an ordered, versioned focal table of stable species IDs, habitat,
   integer weight in hundredths and `SpawnContext` predicate. Keep 24 px between patch
   centres and 96 px between identical named patches. A focal candidate requires seed
   charge `>= 0.15625` and `>= 110 px` to every other focal colony centre (enforcing a
   **`160 px` exclusion radius** between any two `&"rare"` or `&"mythic"` focal colonies).
   Reuse the derived 64 px spatial hash, including earlier reservations this step.
2. Hash the selection revision, seed variation and garden coordinates, then
   walk the cumulative weights of eligible focal species in table order. An
   empty focal pool yields anonymous `carpet` and the habitat wash alone.
   Hover, reload, camera movement and changes to the art never reroll the choice.
3. [UndergrowthView](../../src/flora/undergrowth_view.gd) places 2–4 shoots per dry focal
   colony, 18–34 px apart, at 0.65–1.10× local size. Preserve the 0.2× to 1.0× unfurl
   over 24 light steps and [carpet](../../src/flora/ground_carpet.gd) spread over 96.
   A shadow at root Y − 1 and tufts at Y − 2 and Y + 2 ground the stems. Share
   `art/flora/botany.png` and the parent wind material. Update the carpet cache only on
   change. Keep hover behind physical targets.

### Conditional Mythic unlocks

Define `has_sol_luna_pair == true` when the local connected circuit component contains
**both** at least one mature Solar Burgundy bloom (`red`) and at least one mature Lunar
Moonbell (`moonbell`).

| Discovery | Required place and condition | How to resolve it |
| --- | --- | --- |
| Iris ‘Star-Mirror’ | Pond bank inside the marsh contact band (`12 < d <= 36` px) | Requires `local_charge >= 0.70`, `has_sol_luna_pair == true`, and `has_nearby_dew_pearl == true` (`weight = 0.40` once eligible). |
| Nymphaea ‘Opal-Nocturne’ | Shallow pond water surface (`BankWater`) | Give the lily a persistent aquatic anchor inside the polygon and a floating pad. Requires `local_charge >= 0.70`, `has_nearby_dew_pearl == true`, and domain `is_night == true`, `has_reflected_night == true`, or `nacreous_clouds_active == true` (`weight = 0.40` once eligible). A visual shader alone cannot unlock it. |
| Lilium ‘Nightrider’ | Awake broadleaf shade (`160 px` relay zone) | Requires `local_charge >= 0.75`, `has_sol_luna_pair == true`, and either `is_night == true` **or** active shore night-reflection (`has_reflected_night == true`) so it remains achievable in Part I (`weight = 0.40` once eligible). |
| *Monotropa uniflora* · ghost-pipes | Needle bed on a **connected pine circuit** | Requires `local_charge >= 0.65` and `has_pine_link == true` (`weight = 0.12`). |
| Variegated *Ampelopsis elegans* · porcelain berries | An **age-3+ multi-circuit trunk** | Require `vine_steps >= 3`, `distinct_circuit_count >= 2` (cached independent loops/branches through host), and `local_charge >= 0.65` (`weight = 0.45` once eligible). Reveal cream-edged foliage around pastel berries only on that trunk or its boughs. |

**Compatibility.** Existing gardens can already contain `nightrider`, `ghost_pipe`
and ordinary `porcelain_vine`. Retain those plants and discoveries. Apply new gates
to future emergence under the revised rules. Give the variegated form its own
discovery key. Keep all climbers on trunks and boughs.

## 4. Wildlife and warmth-seeking felines · upcoming pass

A player should be able to follow a cat's gaze to a dark branch, or see a change
in the current by watching a quill. Start with one readable gesture per visitor.
Use local habitat facts and the committed circuit frame. Warmth-seekers prefer a
sunlit or warm high-current resting place, finish their settling motion and linger
through small changes. Break equal choices by stable site ID. A missing perch triggers
a new choice. Register a visitor once in the Book when it first arrives. Its
reflection shares that discovery.

| Visitor and home | Surface gesture and ecological role | The Wood Beneath the Water |
| --- | --- | --- |
| Margay / Kodkod · fern-rich broadleaf bough | One tree-cat design. Hook the hind feet over a branch, hang head down and bat at dew. Its gaze can point toward a sleeping relay. The playful swipe leaves the pearl available. | The paw trails a star while the real paw withdraws. |
| Pallas's Cat (manul) · mossy stone by pines | Seek the warmest stone, tuck paws into a loaf and let static lift the fur as resonance builds. A later henge can offer another perch. | A faint static fringe anticipates the next puff. |
| Spirit Fox · sheltered root hollow | Dive into ferns, drink or fall asleep. One fox bridges day and night. | Its **spectral cyan twin** wakes and plays while the surface fox sleeps. |
| Dew-Bearer Stag Beetle · ferns below porcelain berries | Lift one eligible unattended pearl in its mandibles and carry it to a dormant root. Transfer the same source ID at each handoff. | Antennae follow the reflected trail of the carried light. |
| Spore-Back Toad · bank moss | Hop between cushions. Two luminous mushroom caps show the fill and release of a small shoreline capacitor. Bound storage and account for both directions in the solver. | The cap lights linger on the water after a hop. |
| Hollow Moon-Owlet · awake trunk hollow | Blink a crescent mark and chime once when a walker enters the relay zone. | The crescent opens like a third eye. |
| Star-Bellied Newt · sheltered waterline | Trace the nearest real contact between root and water. Belly spots follow discharge. | The spots align briefly with mapped stars. |
| Static-Spined Pine Hedgehog · needles and cyclamen | Curl up on litter. Turquoise quill tips indicate the strength of pine coupling. | A pale arc hints at the coupled neighbour. |

**Authority and scarcity.** [Fauna](../../src/fauna/CONTRACT.md) proposes visits.
Core resolves competing claims once, in stable order. Only an explicit accepted
transfer can change ownership. Give the player first access to fresh dew. A
grace period of 16–24 light steps is a playtest option. Protect a held item and
the last viable seed of a lineage. Before spending a seed, require
`has_viable_lineage(kind, excluding_source)` to stay true without it.
If the target disappears, keep the beetle's cargo with its owner until a legal
handoff. Indicators read the circuit for free. A real electrical load must debit
a real source.

**Parts and projection.** Use lightweight `Node2D` rigs with shared sprite parts
and local pivots. Interpolate body, head, paws, ears and tail from activity and
facing. Sort at the ground or perch anchor. Cache static parts and avoid a new
viewport, physics body or per-frame drawing routine for each animal.

[BankWater](../../src/reflection/bank_water.gd) already clips live sky, mapped stars,
tree projections and ripples. The [reflection contract](../../src/reflection/CONTRACT.md)
proposes `ReflectionProxy(id, anchor, facing, silhouette, alternate_pose)`.
Project the same ID against the bank and select a bounded alternate pose locally.
Keep the sky legible. A proxy owns no hit, cargo, saved identity or second AI.
Profile the existing mask first. A shared 576 × 324 reflection viewport is an
option if profiling supports it. Part I hints at the other wood through one pond.

## 5. The secret botanical sanctuary · upcoming tribute

*The kitten sleeps with one orange paw in the sunshine. In the pond, that paw
is just about to catch a star.*

An ivory shoot appears at the edge of a sunlit patch. The player chooses where
to plant it. When the rose takes root inside the triangle, a pale edge traces
one ivy stalk and the kitten steps out to curl beside the bloom. Let the plants
tell the story without a timer, quest prompt or required visit to the Book.

| Botanical ID | Rarity and relative weight | Required detail |
| --- | --- | --- |
| `yarrow` | Existing species | A living patch of pale umbels |
| `violet_thistle` | Uncommon · **0.35** | A violet tuft above a thorny green cup |
| `climbing_ivy` | Existing woodland ivy | At least one real stalk attached to a broadleaf |
| `white_groundcover_rose` | Mythic · player-planted only | One ivory white-rose shoot produces exactly one white bloom per plant (`flower_count == 1`). All other growth is foliage. |

### 1. The patch offers a shoot

When **yarrow, violet thistle and at least one woodland ivy stalk** grow
**within 140 px** during an **active daylight step** with **`local_charge >= 0.50`**,
one plantable **ivory white-rose shoot** emerges at the patch margin. This offer is
guaranteed. Exclude the rose from all weighted undergrowth draws. The shoot
alone leaves the ivy green and the kitten hidden.

Measure from the ivy's attachment at the trunk base to each living patch
centre, including exactly 140 px. Use garden coordinates and the host relay's
committed charge. Because woodland ivy only grows on broadleaf trunks, active
daylight at `local_charge >= 0.50` satisfies the warm-sunlight condition without
excluding the host broadleaf's own shade radius. Decorative tufts, porcelain
vines and Book entries cannot qualify. Include the 140 px boundary explicitly.

Register the shoot as a physical source with a stable ID. Bind it to the
yarrow and thistle IDs and the chosen ivy stalk's `(tree_id, stalk_slot)`.
For overlapping candidates, prefer a triangle with room to plant. Break ties
by host planting order, stalk slot and stable patch IDs. Repeated steps and
reloads preserve the same offer. A passing shadow cannot take it away.

### 2. The player plants the rose

Pick up the shoot directly. While it is held, let a soft glimmer show where
the rose can take root **inside the thistle–ivy–yarrow triangle**. Its vertices
are the two patch centres and the chosen stalk's base. Use the same live
positions for preview and planting. Check the rose's root point against the
triangle interior and apply ordinary dry-ground and root clearance rules.
The 110 px spacing between autonomous colonies does not apply to this hand-planted rose.

Keep the shoot available on cancellation, blocked ground, an edge or outside
click, or a triangle with no area. If an anchor disappears, clear the stale
binding and reuse the same shoot when another trio qualifies.

On a valid planting, turn the shoot into the single-bloom rose, set
**`is_variegated = true`** on **only the chosen woodland ivy stalk** and call
out **one petite dark tortoiseshell kitten** in the same transaction.
Record the encounter once so the trio cannot keep producing shoots.
Use a separate mask for that stalk so its neighbours keep their colour.
Keep the encounter and resident ID across shade changes and reloads. If the
host is removed, clear its live reference and let the kitten retreat gently.

**Geometric example.** Relative to the ivy base at `(0, 0)`, thistle at
`(-60, 100)` and yarrow at `(60, 100)` lie about 117 px from the ivy and 120 px apart.
Planting at `(0, 65)` places the rose inside the triangle, clear of the trunk.
The meadow patches can grow before the broadleaf awakens.

### Portrait, sound and reflection

Keep the kitten **petite and slender**, with dark tortoiseshell mottling, pale
icy blue-green eyes and a cream chin smudge. Give her a warm orange **left front
paw** and a tiny orange dot on the **right back paw**. Bind both to anatomical
limbs. Check both facings, the curl and the reflected chase so flipping a sprite
never transfers a marking to another paw.

She curls peacefully in the sunbeam. Let a soft rise of the ribs carry the hum.
The future [circuit adapter](../../src/circuit/CONTRACT.md) includes one warm chord
in its read-only `AudioHarmonyState` while she rests. Key it by resident ID so
repeated frames and reopening cannot stack voices. In her `ReflectionProxy`, she
uncurls to chase starlight while her sleeping body stays still. That game in the
water spends nothing and never disturbs a real dew pearl.

## 6. Storm and climax · deferred to the Henges/Sovereign pass

During a lightning surge, the **Dark Night of the Soul** eclipse cycle can turn a
familiar flower into a Were-Plant. Let the canopy fade to petrol blue, quiet the
ordinary blooms and reveal the electrical behaviour in silhouette. Keep a visible
warning and a route to dawn without sacrificing the last viable lineage.

| Were-Plant | Electrical role | Readable transformation |
| --- | --- | --- |
| Sundew-Maw | Diode | A jaw opens along the permitted direction of flow. |
| Cobra-Bell | Lure | A nodding hood draws visitors toward an active node. |
| Velvet Butterwort | Capacitor | A velvet leaf swells with stored charge and relaxes on release. |

**3-Arch Stone Henges** transform the incoming surge. A later strike through a
completed, highly resonant nexus can vitrify wet soil into **Fulgurite crystals**.
A crystal remembers and transmits a plant's traits and tuning without supplying
unlimited energy. Preserve a route to the cocoon without a crystal.

Three lanternwings spin the cradle. A storm hatches the **Dew-Maw Sovereign**,
releases the parents and leaves a curious five-eyed, four-winged resident with an
arch halo. Its breath supports one temporary **Drizzelknot** at a time. Keep the
[sovereign contract](../../src/sovereign/CONTRACT.md) responsible for the hatch,
cloud and ending. A seed returning to water after dormancy cannot initiate a
procession, pilgrimage or hatch. Gardening continues after Chapter III.

## 7. Continuity and acceptance

[GardenSnapshot v2](../../src/core/garden_snapshot.gd) is an in-memory boundary.
It validates a candidate before publication. Use `GardenSnapshot.to_json` for
exact electrical values. File startup and rotation still belong to v1.

| Save now | Add only with the relevant future pass | Rebuild after restore |
| --- | --- | --- |
| Stable owners, material IDs, lineage slots, traits, variation, charge, condensation, order, growth, recovery and discoveries | A rules revision and any phase, pending choice or eligibility fact required to reproduce future decisions | Graph, grove facts, habitat queries and 64 px index |
| Patch kind, zone, centre, growth, `colony`, selection revision, historical context, `matrix_kind` and optional aquatic anchor. Tree `vine_light`, `vine_steps`, `vine_kind` and bough trial | Pending shoot or planted rose ID, triangle references, single-bloom constraint, stalk variegation and encounter identity | Atlas regions, individual shoot transforms, wind, carpet cache and Book layout |
| [Walker](../../src/core/walker_snapshot.gd) activity, motion references, rest, pulse, dormant count, weave target or trip start and distance | Resident ID, home, position, activity, target, timers and material ownership wherever they affect play | Paths, part rigs, reflection proxies, glints, ripple history, hover and harmony mix |

The current reader checks exact field sets and replays species choice in weave
order. Keep the earlier selectors for existing v2 records and use explicit
schema branches with validated defaults for older gardens. Track the selection revision per patch in a mixed garden. Preserve any
historical gate facts that later moves or weather could invalidate. Reject
unknown revisions and dangling owners before swapping models. Never replay a
discovery, handoff, hum onset or hatch as a load side effect.

### Checks for each upcoming pass

- **Replay.** Compare uninterrupted and reopened runs at 30, 60 and 120 FPS
  and after catch-up. Include the last rest step, dormant step 128 (`active_walkers > 4`),
  a pond trip, first Mythic emergence and the sanctuary reveal. Match exact JSON, IDs and
  discovery order. Use [bank acceptance](../../tests/bank_acceptance_test.gd) as the pattern.
- **Ecology.** Exercise each habitat boundary and exact 24, 96, 110 and 160 px distances.
  Verify cumulative focal weight intervals with fixed seeds,
  zero chance for a closed gate, and one charge store for four shoots. Reopen a
  pre-weighting garden with Nightrider, ghost-pipes and porcelain berries.
- **Forest floor.** Check all four tints, the 88 px radius and continuous shading
  across closely spaced patches. A wash alone has no grass sprite. Each focal root
  keeps its blades and shadow. Compare [matching views](../../playtest/commit10g/README.md)
  and keep the 116-patch benchmark at or below 319 whole-scene draw calls.
- **Sanctuary.** Test 140 and 140.01 px, 0.50 and just below, daylight and darkness,
  each missing prerequisite and two eligible ivy stalks. Vary the seed and verify
  one guaranteed shoot with no early reveal. Test cancellation, blocked ground,
  edges, outside points and collinear anchors. Planting inside yields one bloom,
  one marked stalk, one kitten and one chord. Restore before and after planting
  without duplicating the shoot or replaying the encounter. Check paw sides in
  both facings and host removal.
- **Wildlife and water.** Contest a pearl between player and beetle, remove a
  perch, and hide the reflection layer. Assert unique cargo, protected lineages
  and identical domain results with water rendering disabled. Check both banks
  at 1152 × 648 and profile a dense garden before adding a render pass.

## 8. Rare Atmospheric Event: Mother-of-Pearl (Nacreous) Twilight Clouds

Inspired by real-world polar stratospheric ("Mother-of-Pearl") clouds—high-altitude ice-crystal clouds that catch sunlight after the sun has dipped below the horizon—this rare domain weather state bridges **Sol & Luna Coniunctio**, **Opalescent Night-Dew Pearls**, and **Ghost-Waterlily (*Nymphaea 'Opal-Nocturne'*)**.

### 1. Domain Weather State & Pond Sky Shader (`GardenModel` -> `bank_sky.gdshader`)
- **Domain Trigger:** During **Twilight / Dusk** ticks (or high-resonance **Sol & Luna** circuit states in cool/misty weather), `GardenModel` rolls a rare deterministic chance (`~10%` per qualifying twilight cycle) to activate `nacreous_clouds_active = true`.
- **Zero-Draw-Call Rendering:** `BankWater` reads that detached state into a single `u_nacreous_strength` (`0.0–1.0`) uniform in `bank_sky.gdshader`, rendering undulating thin-film opal, rose-violet, and turquoise bands across the reflected sky.
- **Gameplay & Ecological Effect:** Because these high-altitude clouds catch sunlight while the ground sits in shadow, `nacreous_clouds_active == true` accelerates **Night-Dew Pearl** condensation along the bank and—alongside `is_night` and `has_reflected_night`—satisfies the sky-phase requirement for **Ghost-Waterlily (*Nymphaea 'Opal-Nocturne'*)** on its shallow aquatic anchor (`local_charge >= 0.70` + nearby Night-Dew pearl).

### 2. Nacreous Drizzelknot Variant (Chapter III — Dew-Maw Sovereign)
- **Emergence Condition:** When the **Dew-Maw Sovereign** exhales a temporary **Drizzelknot** cloud while carrying high **Night-Dew** and **Storm** material provenance (`TraitVector.dew >= 0.75` and `TraitVector.storm >= 0.65`), there is a rare deterministic chance (`~10%`) the pocket cloud manifests as a **Nacreous Drizzelknot**.
- **Behavior & Visuals:** Shimmers with pastel mother-of-pearl edges rather than plain storm-grey; its drizzle imparts a subtle opalescent dew sheen to watered blooms and unlocks a unique **Mother-of-Pearl Postcard** memory.

### 3. Field Guide (`Book`) Fragment
- Unlocks an atmospheric entry upon first sighting in the pond reflection or sky:
  > *"High above the dark wood, ice remembers the sun long after the roots have gone to sleep."*

**Local art references** · Under `my_assets/inspo/character-designs/`, use
`kiara-sanctuary.jpg` for the curl and botanical grouping, `dew-formation2.png`
for glass and starlight, `kodkod-manul-fox-spiritfox.png`, `animal-antics.jpg`
and `emergent-creatures.png` for wildlife. The four grass sheets and individual
Iris, Nymphaea, Lilium, ghost-pipe and Ampelopsis studies guide habitat silhouettes.
Use the studies during art preparation. Load shared game art in the bank.
