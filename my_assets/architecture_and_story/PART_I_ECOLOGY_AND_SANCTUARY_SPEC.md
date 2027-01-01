# Fae Realms · Part I ecology, rarity, night-dew and sanctuary

**Design baseline** · Godot 4.8 · `responseve-circuits` · `54a1c13` · isolated [pond bank](../../pond_bank.tscn)

A grass head bends beside a flower. A bead climbs the stem. A seed crosses the bank
and leaves a little stand of ferns. Over time the garden becomes a place where an
animal might choose to sleep. The pond is where a player can catch that animal dreaming.

| Part I | Player experience | Status |
| --- | --- | --- |
| I · A reflection answers | Tend a flower by water, watch one pearl form, follow a seed and find what grew. | Dew, walkers, four habitat rules, colonies and the Book work in the bank. Weighted selection is proposed. |
| II · The stones remember | Cultivate habitat, recognize rare conditions, notice a visitor and its reflection. | Wildlife, Mythic conditions and the optional sanctuary are upcoming designs. |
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

### Calm AFK equilibrium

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
   action first on step 129. If still idle, `TO_POND` follows the nearest reachable
   dry landing at 6 px per light step. An impassable route leaves the seed available.
   Planting can intercept it until arrival.
5. At arrival the model consumes that seed once, releases the parent's place if it
   survives and emits `sublimated(seed_id, shore)`. BankWater clips a star and ripple
   to the pond for 1.8 s, retaining at most twelve. The effect grants no charge,
   permanent star, second seed or ritual credit.

The [walker view](../../src/flora/walker_view.gd) refinement scales the pose to 70%.
Walking and returning faces span 15.4 px before the shore fade, raised faces 19.6 px
and tucked faces 14 px. Keep the unlifted 15 px hit radius, full-size ×2 count and
wheel access to each coincident ID. Hover reports charge without locking selection.

## 3. Two layers of undergrowth

**Current rules.** A successful weave preserves ID, traits, charge and
`variation_seed` in a terminal cluster. It produces no seed, obstacle or circuit site.
Botany rotates through 29 ground species by seed and eligibility. Today the habitat
tufts are decorative atlas stamps. The weights below describe the next selection
policy.

**Proposed rules.** A quiet `&"matrix"` of grasses, rushes, moss or litter connects
the garden. A `&"focal"` colony breaks its rhythm. Keep one patch record and one
charge store per weave. Draw matrix detail beneath either outcome. Only the selected
botanical identity earns a Book entry. Repeated decorative blades never count as
independent plants.

### Habitat order and matrix weights

Read this table from the top down at the settled spot. A dry ground footprint is
required throughout. The weights express relative abundance inspired by each
habitat. They are game tuning values, independent of measured population frequencies.

| Priority and zone | Geometry in the bank | Proposed matrix species | Relative weight |
| --- | --- | --- | --- |
| A · Pond / `marsh` | Shore contact, nearest water distance `12 < d <= 36` px | Soft Rush and Ribbon Sedge | 1.40 each |
| B · Broadleaf / `shade` | Dry root link to an awake broadleaf within 160 px | Woodland Millet | 1.30 |
| C · Pine / `needles` | Conifer proximity via `has_needles`. Live pine circuits come later. | Wavy Hair-Grass | 1.10 |
| D · Meadow / `meadow` | Remaining open ground | Feather Reed-Grass | 1.50 |

| Focal rarity | Weight per eligible species | Suggested visual distribution |
| --- | --- | --- |
| Common | ~1.0 | Familiar patches of yarrow, fiddleheads or forget-me-nots |
| Uncommon | 0.30–0.50 | Scattered astilbe or violet thistle |
| Rare | 0.08–0.18 | Occasional cyclamen or silver lady fern |
| Mythic | Conditional | Require the ecological gate before considering a weight. A weight of 0.12 alone cannot grant Mythic status. |

### Proposed selection procedure

1. Use an ordered, versioned table of stable species IDs, habitat, layer, integer
   weight in hundredths and predicate. Filter before drawing. Keep 24 px between
   patch centres and 96 px between identical named patches. A focal candidate also
   needs seed charge ≥ 0.15625 and ≥ 110 px to every other colony centre.
   Reuse the derived 64 px spatial hash, including earlier reservations this step.
2. Draw once across eligible matrix and focal entries. Use a deterministic integer
   derived from the seed and table revision, mapped into the sum of eligible weights.
   Walk cumulative weights in table order. For example, a pool containing only
   millet (130) and a fern (100) gives millet 130 of 230 outcomes. A matrix result
   leaves breathing room. An empty pool yields anonymous `carpet`. Never reroll on
   hover, reload, camera movement or a change in art.
3. [UndergrowthView](../../src/flora/undergrowth_view.gd) already places 2–4 shoots
   per colony, 18–34 px apart, at 0.65–1.10× local size. Preserve the 0.2× to 1.0×
   unfurl over 24 light steps and [carpet](../../src/flora/ground_carpet.gd) spread
   over 96. A shadow at root Y − 1 and tufts at Y − 2 and Y + 2 ground the stems.
   Share `art/flora/botany.png` and the parent wind material. Update the carpet cache
   only on change. Keep hover behind physical targets.

### Conditional Mythic unlocks · upcoming

| Discovery | Required place and condition | How to resolve it |
| --- | --- | --- |
| Iris ‘Star-Mirror’ | Pond bank inside the marsh contact band | Root the violet iris on dry ground. Let its reflected gold mark touch the water. |
| Nymphaea ‘Opal-Nocturne’ | Pond water surface | Give the lily a persistent aquatic anchor inside the polygon and a floating pad. Keep terrestrial planting refusals intact. A reflected image cannot unlock it. |
| Lilium ‘Nightrider’ | Awake broadleaf shade **at night with the Sol & Luna pair** | Use a committed pair and night predicate. The night patch that accompanies a daylight moonbell is insufficient. |
| *Monotropa uniflora* · ghost-pipes | Needle bed on a **connected pine circuit** | Check the circuit membership of the sheltering pine. A terrain hint alone can support ordinary needle flora. |
| Variegated *Ampelopsis elegans* · porcelain berries | An **age-3+ multi-circuit trunk** | Require `vine_steps >= 3` and multiple circuits through the host. Reveal cream foliage around pastel berries only on that trunk or its boughs. |

A connected awake tree currently ages over 4096 light steps before count and
diversity bonuses. It keeps its first climber. At least two flower neighbours and
charge ≥ 0.625 give access to the rich climber pool. Two links alone do not prove
two circuits. A proposed multi-circuit test counts independent loops through the
host, cached after topology edits.

**Compatibility.** Existing gardens can already contain `nightrider`, `ghost_pipe`
and ordinary `porcelain_vine`. Retain those plants and discoveries. Apply new gates
to future emergence under the revised rules. Give the variegated form its own
discovery key. Keep all climbers on trunks and boughs.

**Night timing needs a domain decision.** Weaving currently advances only in light.
One option is to reserve a dormant shade bud during a qualifying weave, then test
for the pair and open it on a committed night step. Persist a pending bud if it
can influence a future step. Define the Sol & Luna identities and pair range
before enabling this rule. Never infer them from palette or sprite proximity.

## 4. Wildlife and warmth-seeking felines · upcoming pass

A player should be able to follow a cat's gaze to a dark branch, or see a change
in the current by watching a quill. Start with one readable gesture per visitor.
Use local habitat facts and the committed circuit frame. Warmth-seekers prefer a
sunlit resting place, finish their settling motion and linger through small changes.
Break equal choices by stable site ID. A missing perch triggers a new choice.
Register a visitor once in the Book when it first arrives. Its reflection shares
that discovery.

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

Let the player notice one pale-edged ivy leaf first. Leave the kitten time to
settle beside the rose. The moment is complete even if the player never opens
the Book. Keep it free of costs, timers, quest prompts and progress requirements.

| Botanical ID | Rarity and relative weight | Required detail |
| --- | --- | --- |
| `yarrow` | Existing species | A living patch of pale umbels |
| `violet_thistle` | Uncommon · **0.35** | A violet tuft above a thorny green cup |
| `white_groundcover_rose` | Mythic · **0.12** | Strictly **`flower_count == 1`** for this patch. Draw one white bloom in the entire colony. Other shoots carry leaves only. |
| `climbing_ivy` | Existing woodland ivy | At least one real stalk attached to a broadleaf |

### Recognition rule

When all four coexist **within 120 px**, in **warm sunlight** with
**`local_charge >= 0.50`**, mark **one** ivy stalk `is_variegated = true` and
welcome one kitten. Use living botanical records. A Book entry, decorative tuft,
porcelain vine or extra rendered shoot cannot stand in for one of the four.

The following interpretations are proposed so the rule can be tested.

1. Centre the inclusive 120 px circle on the ivy's attachment at the trunk base.
   Compare squared garden distances to patch centres, ignoring animation. Sample
   warm sunlight at that resting spot and the host relay's committed normalized
   charge for `local_charge`. A mobile seed tops out at 0.25. Neither its raw charge
   nor the brightness of a shader can supply this reading.
2. Check coexistence after a step's botanical changes, using a single consistent
   set of facts. Search nearby patches with the spatial index and include the
   exact boundary. The current `GroundIndex.near` uses a strict comparison, so an
   inclusive query needs its own boundary test. Preserve existing spacing rules.
3. Give a stalk a stable key such as `(tree_id, stalk_slot)`. Today the model has
   one `vine_kind` per tree and the view paints a tangle. Add an identifiable
   stalk and a selective art mask before implementing the tribute. Among eligible
   stalks choose the earliest planted host, then lowest slot. Commit the chosen key,
   variegation and one resident ID together. Repeated checks reuse that identity.
4. Let shade soften the hum and the kitten's pose. Keep the mark and the encounter
   remembered. If the host is removed, clear its live reference, let the kitten
   retreat gently and allow the same resident to return when a site qualifies again.

**Geometric example.** Three meadow colonies can precede the tree. Relative to
the future ivy base, place yarrow at `(0, -65)`, thistle at `(-56, 32)` and rose
at `(56, 32)`. Their centres are roughly 112 px apart, clear the trunk and fit
inside 120 px. Awaken a broadleaf there, let it grow ivy and allow a shaft of
sun to reach its base. The 160 px relay zone classifies **new** weaves. It cannot erase an old
meadow patch or turn the entire circle into permanent darkness. This layout
also lets the rose arise before the sanctuary so its own unlock is never circular.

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
| Patch kind, zone, centre, growth and `colony`. Tree `vine_light`, `vine_steps` and `vine_kind` | Chosen forms, single-bloom constraint, aquatic anchors, selected ivy key, variegation and encounter identity | Atlas regions, individual shoot transforms, wind, carpet cache and Book layout |
| [Walker](../../src/core/walker_snapshot.gd) activity, motion references, rest, pulse, dormant count, weave target or trip start and distance | Resident ID, home, position, activity, target, timers and material ownership wherever they affect play | Paths, part rigs, reflection proxies, glints, ripple history, hover and harmony mix |

The current reader checks exact field sets and replays species choice in weave
order. Freeze that selector for existing v2 records before adding a weighted
table. Introduce explicit schema branches with validated defaults for older
gardens. Track the selection revision per patch in a mixed garden. Preserve any
historical gate facts that later moves or weather could invalidate. Reject
unknown revisions and dangling owners before swapping models. Never replay a
discovery, handoff, hum onset or hatch as a load side effect.

### Checks for each upcoming pass

- **Replay.** Compare uninterrupted and reopened runs at 30, 60 and 120 FPS
  and after catch-up. Include the last rest step, dormant step 128, a pond trip,
  first Mythic emergence and the sanctuary reveal. Match exact JSON, IDs and
  discovery order. Use [bank acceptance](../../tests/bank_acceptance_test.gd) as the pattern.
- **Ecology.** Exercise each habitat boundary and exact 24, 96 and 110 px distances.
  Verify cumulative weight intervals with fixed seeds, zero chance for a closed
  gate, and one charge store for four shoots. Reopen a pre-weighting garden with
  Nightrider, ghost-pipes and porcelain berries.
- **Sanctuary.** Test 120 and 120.01 px, 0.50 and just below, sunlight and shade,
  each missing species, zero or two rose blooms, and two eligible ivy stalks.
  A qualifying garden gets one marked stalk, one kitten and one chord. Verify
  paw sides in both facings, host removal and repeated restore.
- **Wildlife and water.** Contest a pearl between player and beetle, remove a
  perch, and hide the reflection layer. Assert unique cargo, protected lineages
  and identical domain results with water rendering disabled. Check both banks
  at 1152 × 648 and profile a dense garden before adding a render pass.

**Local art references** · Under `my_assets/inspo/character-designs/`, use
`kiara-sanctuary.jpg` for the curl and botanical grouping, `dew-formation2.png`
for glass and starlight, `kodkod-manul-fox-spiritfox.png`, `animal-antics.jpg`
and `emergent-creatures.png` for wildlife. The four grass sheets and individual
Iris, Nymphaea, Lilium, ghost-pipe and Ampelopsis studies guide habitat silhouettes.
Use the studies during art preparation. Load shared game art in the bank.
