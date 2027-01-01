# Fae Realms: working backlog

This is a working design document, not a promise to build every idea.
Priorities describe what to learn next, not deadlines. The game's purpose and
compact feature set are in the [concept outline](CONCEPT.md). The current rules
are catalogued in [Garden interactions](INTERACTIONS.md); player instructions
are in [README](README.md).

## Direction

A peaceful, slightly unsettling woodland folk tale authored by gardening. The
player is the awakening spirit of the clearing. The pointer is its fingertip.
Its counterpart is the Dew-Maw Sovereign, an innocent, formidable union of
storm and dew. The seeds have customs of their own. Tell the story through
behaviour, reflections and brief poetic fragments in the pressed-flower book.

**Part I ends with Chapter III.** A new player can raise the Sovereign, watch
it live freely and keep gardening. The ending, book and postcards must stand
on their own. Chapter IV, *The Wood Beneath the Water*, is a possibility
glimpsed in this garden. Save other water bodies, autonomous companion fairies,
a deeper Other Wood and adaptive music for later. Keep their interfaces small.

The Phase 3+ charter governs new work. The [current interaction catalogue](INTERACTIONS.md)
describes the playable build. The notes below the current prototype preserve
earlier experiments and art references. They cannot override this work order.

### Guardrails

- **Living circuits.** Every ecological entity has an electrical role. Energy,
  resistance, storage, phase and grounding drive the consequences. Retire
  disconnected progression counters, reward clocks and quota-based walking.
  Keep the fixed simulation clock and smooth animation.
- **Material provenance.** Plants, seeds, dew and stones carry four values in
  `TraitVector(storm, dew, shadow, bloom)`. Contact leaves a memory. Keep it
  distinct from instantaneous voltage, wetness and available energy.
- **Chaotic emergence.** Local interactions and deterministic, bounded variation
  produce individual forms within the illustrated palette. No in-game AI agents,
  model calls or API keys. Preserve predictable cause and effect underneath.
- **Legibility.** Let shape, motion and light show cause, direction and readiness.
  Reserve strong effects for changes. Keep glades readable at play scale.
  Use the supplied character designs directly as source art. Prepare clean
  sprites outside the ignored reference folder. Other images guide mood.
- **Agency.** A clear, intentional offering can be irreversible. A failed action,
  interrupted transfer or unsuccessful save must not consume anything. Show the
  cost before commitment. Avoid punishment for time away.
- **Scope change.** A clean start is approved. No compatibility requirement for
  prototype gardens. Keep the existing personal save isolated and untouched.
  Protect new gardens with validation, recovery and regression tests.

### Agreed work order

Steps 1–2 and the isolated [Phase 3A models and tests](PHASE_3.md) are complete.
**3B passed isolated bank acceptance.** The isolated model covers atomic planting, ordinary renewal,
starter recovery and a parent's link to a departed seed. The separate
[bank scene](pond_bank.tscn) runs a fixed clock. Step 4 added bounded conduction
and shore discharge. A flower can hold one physical dew bead independently of
its seed. Step 4.1 stabilised dense networks. Step 5 illustrated the bank,
responsive broadleaf, reflected sky and physical starters. Step 6 added direct
planting, the compact guide, Observe and spirit pointer feedback. Step 7 added
reflected night, the first moonbell bud and joining dew. Step 8 added one-bead awakening, transplanting
and confirmed composting. Commit 9A added direct dew selection, a dry root
preview, moonbell husks and softer night reflections. Commit 9B added ordinary
red seed movement and navigation in the pure model. Commit 9C added shared
donor budgets for charging and structured walker state in the v2 model.
Commit 9D enabled departures in the illustrated bank. The player can observe
or plant the seed while it walks or charges. Commit 9E added a two-second
rest in light for full visitors, followed by local rooting when soil is free.
[Commit 10](PHASE_3.md#commit-10-acceptance) verified the full bank, fixed direct
switching between a seed and dew, and cached the fixed shoreline layers.
[Commit 10B](PHASE_3.md#commit-10b-acceptance) replaced autonomous red sprouts
with 29 ground species across four habitats. Full walkers raise their arms,
seek awake shade and spread outward on crowded banks. Four progressive climbers,
left-side moss and burgundy petals use the supplied studies. Observe and Book
show the species that walkers have woven. Pine proximity is a terrain hook.
The isolated bank still has no plantable pine.
[Commit 10C](PHASE_3.md#commit-10c-acceptance) lets a visitor finish charging
when it matches the flower with at least 0.0625 stored charge. Hover shows the
subject and seed percentage. Click a material directly, or use Move, Compost
and Book. Ground cover spreads in light and widely spaced accents unfurl
over six seconds. Flower traffic and diversity grow four stages of climbing vine.
[Commit 10D](PHASE_3.md#commit-10d-acceptance) separates climbers from the
29 ground blueprints. Connected awake trees age in light, the carpet repaints
only as it grows, and pulses follow live transfer across dry relay chains.
[Commit 10E](PHASE_3.md#commit-10e-acceptance) groups accents into rhizome
colonies, lets idle visitors return to the pond, and follows one starry
pearl from the shore to a leaf.
The [bank settings](PHASE_3.md#bank-playtest-settings) are agreed. The live game
stays on v1. The 3C switch needs separate approval.
The chapter names are working titles.

1. **Architecture round — complete.** GardenMessages, PlayerFocus, WorldQuery,
   LightWeb helpers, CreatureRoster, save validation helpers, module folders and
   [architecture map](ARCHITECTURE.md). Keep composition and local signal wiring.
2. **Quick fixes — complete.** Validate staged saves, preserve pending gifts and
   the most recent 128 echoes, quiet walking seeds and retain the absorbed
   flower’s links and pond membership when a nexus opens.
3. **Chapter I · The awakening spirit.** Remove the playable fairy and range
   limits. Use a compact field guide and direct ecological harvesting. Retire
   stock counters, magnetic pickups, reach upgrades and the store economy.
   Keep placement rules and previews. The seven [slice contracts](ARCHITECTURE.md#11-phase-3-slice-contracts)
   describe the target. The model tests cover transfers, planting, renewal, recovery
   and fresh save data. The illustrated bank has direct planting and observation.
   A mature red at the shore can now grow the first moonbell bud.
   Replace triangle gifts and the walking unlock with this first contact and
   a local voltage gradient. Retire the dismantling reward with the inventory.
   Select a ripe source and then the destination. The guide highlights
   sources. A patch of reflected night at a red bloom lets the first moonbell
   grow even in daylight. Keep the new save model isolated until the switch.
4. **Chapter I · The first living circuit.** Generalize the first contact into
   a network using the same 4 Hz step. All closed paths can resonate according
   to geometry and phase. Compare triangles with other loops. Pond rings are
   optional arrangements. Map the brightest nodes onto the reflected sky even
   with an open web. Extend shore condensation to suitable contacts around the
   pond. Walkers sample the wider field and store charge along their routes.
5. **Chapter II · Groves and the mirror.** Derive gaps, canopy enclosure, shelter,
   species mix and direction to water from the grove and bank geometry. Broadleaf
   relays grow luminous vine traces and root hollows. High-resistance pines
   store storm charge and couple to tuned neighbours across gaps. Test one
   illustrated bank with directional reflections before changing collision.
   Extend to root coves only after protecting trails, planting and existing links.
6. **Chapter II · Inhabitants and overload.** Charged or grounded habitats attract
   visitors. Let a bat wake, fly from a pine perch and vanish into the wood.
   Show a bird or owl changing its route and a Spirit Fox drinking at a sheltered
   bank. A sleeping fox’s reflection may be awake. Redraw the frog from the
   supplied concept and let it respond to nectar. Standard blooms share phase.
   Storm + bloom favours a fanged diode that prunes overcrowded growth and
   secretes hunger nectar. Storm + dew favours a wireless prism oscillator.
   Set the warning and protection rules for pruning before enabling it.
7. **Chapter II · Stones and sky-fire.** Charged seed gatherings raise their arms
   and invite a strike. The three-arch henge transforms incoming energy.
   Fulgurite returns as a rare physical crystal. A strike at an already completed,
   highly resonant nexus vitrifies wet ground at its base. Show alignment
   before the strike so players can cultivate the condition deliberately.
   A placed crystal freezes a neighbour’s exact traits and frequency and
   broadcasts that imprint through its circuit. It carries a signal, never
   an unlimited supply of energy. Preserve a route to the cocoon independent
   of obtaining a crystal.
8. **Chapter III · The Dew-Maw Sovereign.** Three lanternwings spin a hanging
   cradle. A storm hatches the five-eyed, four-winged deity and releases its
   parents. The little god wears the arches as a halo, wanders the garden,
   leads seed processions, recognises the cursor and breathes one temporary
   Drizzelknot at a time. Keep the watering, rainbows and harmless mischief.
   Show the book, ending and postcards, then let gardening continue.
9. **Part I completion.** A surplus seed carrying both charge and dew can
   quietly follow its reflection into water. A ripple becomes a new star or
   spirit-fish. Keep such pilgrimages occasional and distinct from a temporary
   procession. Finish the backdrop, trees, inhabitants and field guide as a
   coherent illustration. Observe a new player, check dense scenes at 60 FPS
   and run the model and prototype suites before declaring Part I complete.

### What sustains a garden after the ending

Removing the wallet can move the pile onto the ground. Test a full garden
left alone through repeated storms. Measure loose seeds, beads, walkers and
new visual marks. Check that they settle without requiring constant tending.

- **Production proposal.** Let a ripe source hold its material while unused.
  If nothing can accept more energy, let the excess drain to ground. A rare
  pilgrimage should feel significant even in a crowded garden.
- **Choices.** The same bead can wake a tree or become an altar gift. The same
  seed can be planted or follow charge. Make each alternative visible before
  commitment. Show an offering’s history in what it changes.
- **Reason to return.** Compare a sheltered fox grove with a lively stand of
  pines. Can the player change the habitat by opening a gap, then recognise
  the old grove’s influence in a seed they moved? Test this before adding a
  new reward. Check that stars and spirit-fish also stay visually bounded.

### Visual work alongside the mechanics

Use the supplied art in `my_assets/inspo/character-designs/`. Keep the source
files local. Use illustrated creature sprites and cache generated markings.
Make each feature readable at play scale before extending its art.

| Phase | What to compare on the same patch of garden |
|---|---|
| 3–4 | Use the basic and ritual seed sheets for a ripe seed, a walker and raised arms. Check the guide, a bright thread, a reflection and one joining bead with the pointer away. |
| 5–6 | Use the forest animal sheet for a pine perch and a broadleaf hollow. Move one tree. Check the change in open sky, shared shadow, water-facing roots, reflections and available shelter. |
| 7–8 | Use the henge and cocoon sheet. Check that an aligned arch, a charged cradle and a hatch look distinct in a storm. Compare the original rainbow Sovereign with the newer mint and lilac design before preparing its layers. |
| 9 | Compare clear daylight, storm and moonlit water in the same composition, with and without the guide. Check the backdrop, canopy, ground, inhabitants and book as a whole. |

### Decisions still needed

- Observe a new player without prompting. Check whether they notice the violet
  bud before dew, can select a walker behind a bloom, find wheel cycling when
  two visitors coincide and understand the cost of uprooting.
- How phase, distance and grounding affect transfer, overload and wireless loss.
  Compare a triangle, quadrilateral, overlapping paths and a broken circuit.
- What defines surplus without a stored quota, when a seed commits to passage,
  and what protects the final viable source. Never double-spend a pilgrim.
- How the current three-arch altar becomes a completed nexus, how to make a
  later strike achievable, which plant to sample and how competing imprints interact.
- Which neighbours can be pruned, how a player sees it coming, and whether
  pruning can break established structures. No destructive defaults yet.
- How the Sovereign’s charge drives cloud release and landing, what removal
  does, and what a chant changes. A chant cannot mint dew away from contact
  with the Other Wood. No fixed prices, thresholds or frequencies are approved.

## Current prototype

Move a fairy, collect and plant red flowers, moonbells, woodland flowers and
trees, remove plants, observe their states, and save and reopen the garden.
Flowers grow, link with threads, form triangular sigils and can encircle the
pond. Mixed sigils give twilight dew; red sigils give moonbell seeds. A pond
ring wakes the pond, and connected flowers influence its reflected sky.

An awake pond sends moisture through linked flowers; rain also waters plants.
A watered red flower or moonbell in mature tree shade can grow a woodland
seed. Dew wakes trees; storms charge awake trees, feeding nearby flowers and
their networks and speeding woodland-seed formation. Charge also establishes
undergrowth around tree roots. The woodland flower reproduces, but its further
role remains open.

Linked flowers lean and grow slightly taller. Red flowers share petal accents
with moonbells and woodland flowers; moonbells and woodland flowers do not
share accents directly. A flower responds to its closest compatible linked
neighbour. Trees cast shade and gently tint nearby flowers.

Settled patterns reduce scattered drops and grow moss. Plant removal currently
returns the plant's seed or sapling for free. Existing rings can locally
adopt a suitable flower planted later. The moon's reflected phase currently has
no gameplay effect. The pond supplies magical moisture, not visible streams or
new water bodies.

This is a collection of experiments, not yet a complete or balanced game.
Automated tests cover important behaviour, but the feel and clarity need
ongoing playtesting. See the interaction catalogue for the precise rules.

## Prototype notes and earlier design explorations

The sections below through “Cooperation and scope” are historical observations,
ideas and playtest notes. For current priorities and approvals use the
[agreed work order](#agreed-work-order). In particular, v1 pickup counts,
rewards, fairy movement, cloud migration and earlier work orders are superseded.

### Previous ending and playtest notes

Story: "make the garden answer you". Flowers make friends, triangles give gifts,
a tree wakes, a stone circle rises and the Drizzelknot hatches. That is an ending
you can reach, after which gardening goes on.

1. Built: one next-step hint, a reach circle, three empty arch places.
2. Built: walking seeds unlock at the first pond ring, reach widens at the first
   woken tree, charged flowers attract more strongly. Afterglow and the seed
   spell are removed. Still unproven: whether altars form reliably in real play.
3. Built: ending moment, book of pressed flowers, postcard.
4. Built: the static reach circle is replaced by a planting preview and a brief
   reach-growth ripple; the fairy now passes through trees; the selected seed
   option toggles off when clicked again; postcards can frame the whole forest,
   pond or an individual plant.
   The Drizzelknot is a calmer, readable rain cloud. Open: redesign the artwork
   as a whole, including backdrop, smaller toolbar, soft shadows and atmosphere.
5. Open: add quiet sound, then have a new player try the game without help before
   adding more content.

Built from the playtest review: the light threads no longer slow a crowded
garden (50 ms to 6 ms per frame with 177 plants), removal of grown trees and
altars asks twice, and there are fewer messages and seeds.

### Earlier prototype priorities

1. **Play the current garden.** Check colour at normal scale, visibility of
   water and charge, woodland discovery, seed collection, pond atmosphere,
   save/reload and the clarity of Observe. Record delight, confusion and chores.
2. **Adapt the pond ring locally (built; playtest).** A suitable newly grown
   flower can join an edge without changing the other members or restarting
   the pond. A nearby linked flower can still influence the pond without joining
   its ring. Triangles remain a separate design question.
3. **Improve the seed economy and start (built; playtest).** A new garden has
   three red seeds in inventory, plus one red seed and one sapling to collect.
   Mature plants produce ordinary seeds every 30-60 seconds, with at most one
   uncollected per plant. Existing inventories and extra drops are preserved.
   Walking seeds should not be needed to repair a tedious economy.
4. **Refresh placeholder artwork (built; playtest).** The fairy, red flower,
   tree and sapling use matching temporary artwork. Their earlier assets remain
   available. Check their appearance and interactions in the player's garden.
5. **Shape the visual language.** Research points to a soft variable serif for
   headings and a few restrained living-circuit motifs: thresholded charge,
   faint corona at charged tips and temporary branching marks after lightning.
   Prototype one art slice first; do not animate font axes continuously or add
   extra electrical puzzles before playtesting the sigils and altar. Responsive
   typography is also an inspiration for researching subtle, aesthetic changes
   in objects' appearance and interactions in response to their neighbours.
   Marion Bulot's fox and dragon art is a visual reference to research online,
   not artwork to copy.
6. **Continue code and architecture cleanup.** The first save-safety fixes
   are built; plant growth, rewards, the planting interface and walking-seed
   routing, pickup handling and garden event wiring are separate from the
   clearing. Flock resting and Drizzelknot connections are separate from the
   lanternwing coordinator. Refactor incrementally with tests rather than
   designing a speculative framework.
7. **Playtest walking seeds and charged flowers.** After the unlock, ripe seeds
   walk to a shared-inventory store. Charged flowers unfurl into their
   carnivorous form and attract passing seeds. Blocked seeds remain collectible.
8. **Playtest the forest lake and pines.** Nearby trees gradually add a woodland
   floor, shore, mist, overhanging branches, light from one selected canopy and
   occasional wildlife. Foreground trees that would cover the water become
   low mossy roots and return to normal when they no longer overlap.
   The first lightning strike reveals a pine sapling. A mature flower near a
   mature pine brings reversible, decorative woodland ground cover without
   requiring magic. Check readability, visual quality and discovery in a real
   garden; the art is still an early placeholder.

Playtest after each change. The recent colour work also needs the player's own
assessment in mixed gardens and tree shade.

### Art references and early designs

- Walking seeds should use small, rounded seed bodies, tiny sprouts or leaves,
  simple expressive faces and distinct colour/silhouette variations.
- **Walking seeds in cultist mode:** use the supplied seed trio as a ritual
  pose reference. The green teardrop has a single leaf, the round red seed has
  a leafy crown, and the blue-violet oval has a curled sprout and three eyes.
  Raised twig arms, warm yellow eyes and little open mouths give them an
  expression of awe. Make the pose readable at normal play scale before
  relying on tiny details or sparkles. This is art direction, not a new mechanic.
- Henges should draw from the supplied mossy stone-circle and small glowing
  pool reference; the cocoon should feel like a silk-wrapped cradle suspended
  from a branch.
- The cocoon hatchling's visual target is the **Dew-Maw Sovereign**: a plump,
  stubby moth-grub with five glowing eyes, a tiny fanged grin and tongue, four
  chaotic patterned wings, dew drops and a floating miniature stone-arch halo.
- **Moth deity and its breath:**
  the cocoon hatches the moth deity (Dew-Maw Sovereign) instead of the
  Drizzelknot. Its direction combines moth, storm and carnivorous plant.
  Inspired by Vorja Sánchez's misty mountain creatures, not copied.
  - The deity roams calmly, visits the lake's sunbeams and the nexus, and
    visits other things on a whim. A lamp design is not needed yet.
  - At calm, random intervals, potentially several minutes apart, it exhales a
    tiny, low-lying cloud spirit, one at a time. That cloud is today's
    Drizzelknot with the same behaviour (calm
    drift, watering dry plants, rainbows at the pond's sunbeams and little
    bolts). It lasts long enough for its antics before dissipating. Dew already
    dropped stays; collectible blue dew is not part of today's Drizzelknot.
  - Open: how charge drives the cloud’s lifetime and return, what Remove
    does to the deity and whether it applies to a temporary cloud.
- **Earlier cult procession proposal:** when the
  deity lands on a completed three-arch altar, nearby walking seeds drop their
  errand, circle the stones and chant, with funny visuals (cultist seed poses
  above). The chant gives dew or storm charge depending on the henge's
  location. The deity should also visit the nexus and trigger behaviours there;
  whether the same chant happens at both places is open. Also open: which
  locations give which, the cap per chant (free dew must not trivialise altar
  gifts), and how often the deity lands. Carried seeds must be delivered
  afterwards, never lost.
- Seed parades, excited flower reactions, and wing-generated dew or static are
  proposed behaviours, not implemented. Decide their gameplay and resource
  effects separately before building them.

### Discovery and progression

- What is satisfying to do repeatedly once a discovery has been made? The
  woodland flower currently propagates but has no additional power.
- Which discoveries should be predictable, and how should the garden hint at
  conditions without explaining every surprise in advance?
- Trees are naturally alive before dew awakens their magic. Is that distinction
  clear and satisfying, and should pine discovery remain tied to lightning?
- How should we prevent repeated pattern rewards from becoming an exploit
  without making rearrangement feel punishing?
- How should removal balance thoughtful choices and creative freedom? It is
  currently free; a cost for established plants was requested but its form
  is undecided. Losing unfinished growth is one existing consequence.
- Can a new territory be unlocked through meaningful resources or discoveries
  without requiring repetitive production? Its size and unlock are undecided.
- Where should gems come from, and which different types and uses make sense?
  Collecting or storing fading tree energy is a possibility, not a decision.
- Lightning afterglow and the seed spell were tried and removed: a resource to
  collect before the fun part slowed the main path.
- **Long-distance casting (idea, not built).** A discoverable spell should let
  the fairy cast from far away, so walking close is not required forever.
  Open: how it is discovered (for example through lanternwings or a ring),
  which actions it applies to, and how the
  target is clearly shown. Early play should still teach by walking close.
- How might buildings and special materials support creative play rather than
  merely introducing larger resource requirements?

### Nature and living places

- **Future art direction:** explore layered, lush foliage and ferns, deep
  blue-green shadow, pockets of warm light, misty woodland depth and botanical
  or architectural framing. The supplied images are mood references, not
  assets to copy; find an original, consistent style that remains readable
  during play. Redesign the whole game as a coherent world, preserving and
  improving emergent interactions; explore trees taking different shapes in
  response to nearby plants and their environment. The current lake art is
  still a simple placeholder.

- **Adaptive forest direction (partly built).** Let each tree respond
  to mature neighbours and water, like letters adapting to their neighbours.
  Keep individual variation deterministic and stable at a given position.
  - Provisional slice: mature broadleaf trees and pines near an earlier mature
    tree gradually change to distinct silhouettes chosen from tree count,
    positions and species, and add connecting ground cover. Shoreline broadleaf
    and pine artwork are separate. Saved plant order is the best available age
    approximation for existing gardens; full cluster-wide elder selection is
    not built. Younger forms are about 80% of their species' elder height.
    Tree parts are not yet assembled independently in the game.
  - Dense pines now alternate younger canopy forms by local planting order
    rather than all using open boughs. Review it in clustered and mixed groves.
  - Grove size (built): linked mature trees form one grove; its size deepens
    every member gradually between three and seven trees (stretch, cool lower
    shade and pooled shadow, strongest for sheltered trees), and the open edge
    of a grove of three or more uses outward-reaching forms. Provisional
    values to review at play scale: pine pillars up to 16% taller and 8%
    narrower, broadleaf crowns up to 12% wider, elder bonus 6% height, shade
    up to 40%, shadow opacity up to 34%, about five seconds per full change.
  - Next pond art pass: let water grow toward nearby roots, with shaped banks
    and coves that give the frog, fish and a drinking fox somewhere to be.
    Decide how active planting, seed paths and established light threads are
    protected before changing the gameplay water boundary.
    Review the artwork at play scale; the previous narrowing and leaning
    experiment was rejected.
  - Broadleaf groves could form leafy arches with hanging vines, while pine
    groves become tall, narrow and shadowy. Their ground cover could merge
    into a continuous carpet, retaining each tree's characteristic plants.
  - Foreground shore trees should remain low so the pond stays visible;
    root-arches, mossy bushes and windswept pines are visual directions.
    Background trees may frame the water with taller foliage. The existing
    low-root lake framing is already built.
  - Near charged flowers, broadleaf trees could develop subtle cool tones and
    lilies, while pines could show luminous mushrooms and resin. Blinking eyes
    and a hanging bat are provisional grove details. An awake pond with two
    nearby mature trees also has a frog and glowing fish with occasional antics.
  - Further widths, tilt limits, density thresholds and interaction distances
    need play-scale review and approval; this map has no tile grid.
    Preserve tree selection, shade, pathfinding, saves and resources.
  - A supplied pond illustration combines the little storm cloud, a rainbow,
    mist, frogs and fish with this forest. It remains visual direction; the
    current slice does not change the cloud's rainbow behaviour.

- **Woodland flower and the pond (visual direction, not built).** Let woodland
  flowers connected to the awake pond add dark mauve and a hint of muted
  northern-lights green to its reflection. Keep it an accent to the existing
  day/night blend, not a replacement sky. Check that the tint stays gentle
  even when woodland flowers dominate the network.

- **Water's role (explore later).** Water currently enables woodland seeds in
  shaded flowers and adds visual moisture, while rain also speeds young growth.
  Explore a richer story for water without making it a chore; interactions and
  outcomes are undecided.

- **Waters, sacred islands and a sailboat (goal, not designed).** Players
  create different bodies of water with sacred islands or patches of land
  inside. The fairy can fly over water carrying small things such as seeds,
  but larger things (saplings, offerings) need a sailboat. Islands fit the
  existing rule that threads cannot cross water: they are naturally isolated
  places for altars, and lanternwings could be the living link to them.
  This needs a larger, scrolling map, water stored as editable terrain data
  instead of a fixed pond shape, a carrying rule, and boat movement. That is
  a major architecture step and needs its own refactoring round first.
  Possible order: one fixed island in a larger map (fly with seeds only), then
  the boat for heavy items, then player-made water.

- **Adaptive forest forms (design direction, not built).** Tree shapes should
  respond to spacing between nearby trees and to distinctive neighbouring tree
  types. A planted grove should form an organic, varied forest rather than a
  collection of separate, similar-looking trees. Preserve the existing lake
  and fairy interactions through the redesign; they are valued. Exact shape
  generation rules remain open.
- **Tree moss (art pass, not built).** Where moss appears on a tree, keep it
  on the same side across all trees. Make it a subtle accent. Choose the
  direction and treatment during the art pass.
- Explore forest spacing, overlapping crowns, pines, blueberries, cranberries,
  curly ferns, mushrooms and other woodland plants, adding only interactions
  that help the garden feel alive.
- Consider weeping Atlas cedars, including blue-green Glauca Pendula, as
  distinct evergreen varieties with cascading, irregular branches. Their
  availability and interactions are undecided; they are not pines.
- Different water bodies could include streams, lakes, sea and waterfalls;
  rocks and mountains could support the latter. Decide separately what is
  atmospheric and what affects play. Tree reflections are also an idea.
- Environmental colour could be deliberate, through nearby gems, or emerge
  from plant-specific conditions. Some bigleaf hydrangeas change between pink
  and blue as soil acidity affects aluminium availability; different varieties
  respond differently. This is inspiration for a particular plant, not a rule
  that every flower must follow.
- A pine might influence soil, water and neighbouring plants. Avoid a penalty
  system or a bespoke interaction for every species.
- Consider plants reproducing, local disappearance after over-collection, and
  recovery from saved seeds or restoration. Permanent extinction is not a
  requirement. A visible trace could let a place remember what once grew.
- Creatures, cats and wild felines could visit habitats shaped by the player.
  They should feel like inhabitants rather than random rewards or chores.
- Ambient rain, birds and purring could complement music influenced by the
  garden. Start with composed, compatible material, a slow pace and a limit on
  simultaneous sounds; avoid cacophony. Sound is not built.

### Walking seeds, cults and lightning

- Refine the seed store: check that delivery stays understandable without
  visual clutter.
- Seeds might react to neighbouring plants, other seeds or magical charge.
  Small local rules could produce routes and gatherings the designer did not
  specify individually. The player should be able to understand and influence
  them, and resources must never be lost.
- Playful groups might become a seed cult. Explore what conditions allow a
  gathering to create a special place, and whether lightning can bring a
  creature or other result to life there. Alternatively, interference could
  help walking seeds grow into a creature or building.
- **Built, playtest:** two overlapping seed visits to a charged flower form
  a temporary 12-second circling gathering that draws nearby walkers. Nearby
  lightning startles walkers into a brief escape; they then resume delivery.
- **Built, playtest (seed ring, step 1):** a third seed turns the gathering
  into a ring that waits three storm endings. Lightning weighs each ring like one
  awake tree. A struck ring's seeds hide in undergrowth, return, and the ring
  becomes a lasting, visual-only altar. Ring seeds ignore strikes elsewhere.
  Left out on purpose: the "solidifying while seeds join" and slow fading.
  Playtest: whether three seeds ever meet (each flower holds one seed, so it
  takes three flowers ripening close together), whether rings held
  seeds feel stuck, and whether altars steal too much lightning from trees.
  Built for this: walker states are a small class in `walker.gd`, path finding
  is in `seed_paths.gd`, and saving and Observe texts have left `clearing.gd`.
  The plant lifecycle (growing, ripening, dropping) is in `plant_growth.gd`.
- **Built, playtest (gifts to Drizzelknot):** a drop of dew on an altar is struck
  next; each answered gift raises one stone arch and hatches a lanternwing with
  a chaotic wing pattern. Three gifts create three lanternwings and raise all
  three arches; only a later answered, gift-free strike opens the gateway. A
  territory has at most three lasting altars and one open ley-line nexus.
  Dismantling a nexus returns Fulgurite. Three lanternwings spin a cocoon in a
  charged tree, and a later storm hatches a Drizzelknot. Every mixed triangle
  gathers one dew after each storm, so dew no longer needs new triangles.
  Playtest: whether the chain is understood (it is longer than the cap of 7 in
  CONCEPT.md), whether losing arches by removing the flower feels unfair, and
  whether moths are noticed carrying light.
- **Next (undecided):** other offerings than dew. Storm seeds and their
  storm-flower lightning rod are on hold: nothing above depends on them.
  Sigil gatherings are a separate future experiment.
- **Refactored:** plant lifecycle, dew and reward rules, and planting-bar
  selection and display are separated from `clearing.gd`.
- **Later ideas for rings (not built):** first strike turns the circling
  seeds into a rare "storm seed".
  Rings might eventually evolve into a building whose purpose is undecided.
  Open: what a storm seed does.
- **Altar flower and formation (partly built).** The centre flower is absorbed
  when the gateway opens; removing a flower before then leaves its altar
  standing. Removing the altar returns its ring seeds, and dismantling an open
  nexus returns Fulgurite. Open gateways conduct along inherited threads.
  Still open: how far visual evolution should go beyond the current
  three stages and gateway.
- **Portal comedy (ideas, not built or approved for implementation).** Keep
  any gags occasional, cosmetic and gentle so they do not crowd the calm garden.
  Possibilities: at night, lanternwings and ring seeds quietly bob in a
  color-synced "moth rave"; nearby walking seeds briefly puff into static hair;
  seeds briefly gather around and worship a harmless item if item-spawning is
  ever designed; the portal sends a temporary pastel color pulse through nearby
  grass, seeds or clouds; or a tiny soap-bubble portal drifts by and pops with
  a soft bloop. The item gag would require a separate item-spawning design, and
  the bloop should wait for the planned soundscape discussion. Preserve the
  rule that resources are never lost.
- **Mushroom fairy rings (idea, not built).** Mushrooms from pine ground cover
  could form circles that later let fairies appear. Possibly a second, quieter
  kind of gathering place beside seed rings. Undecided.
- **Decluttering and altars (agreed; partly built).** Principle: things look
  busy only where something is still happening; finished things go quiet.
  - No global seed cap: settled flowers already hold one seed, and a cap would
    hurt the early garden where altars form.
  - Built: settled-loop threads and charge glows fade while the fairy is far
    away, then wake as she approaches.
  - Built: a sigil's forming star fades into a gentle, faint five-point star.
    It is visual only.
  - Built: energized flowers wither down before their charged shape pops up,
    without a crossfade. The reference-inspired sprites give red flowers round
    jaws, moonbells twin hanging pitchers, and woodland flowers three toothed
    lobes and a tiny eye. Once a flower is no longer energised, the charged
    form withers and the ordinary flower grows back. Each thread link now
    passes on 30% of lightning charge (previously 60%), so a strike lights its own
    corner rather than the far side of the garden; pond water and sky colour
    keep 85%. The current charged sprites are liked for now; playtest whether
    their silhouettes, teeth and tongues read at normal scale.
  - Built: moth-carried light stays on one flower rather than passing through
    threads. A flower rests from lanternwing light for five minutes of play
    after returning to normal; lightning still flows normally. Rest time
    survives saving. Playtest whether the moths and flowers feel calmer.
  - Built: after about 50 seconds out, lanternwings have a 90-second rest
    window, including travel, near a trunk. They prefer a tree with another
    mature tree within its shade radius, falling back to a lone tree. Two
    settled moths in a grove share a subtle glow. This is a first approximation
    of a dark forest resting place; playtest its look and pacing.
  - Built: new lasting altars need more than two altar widths of space.
  - Built: the Remove tool crumbles an altar and returns its ring seeds and
    waiting dew; removing only its flower keeps the altar standing.
  - Built: at most three lasting altars and one open ley-line nexus per
    territory. Three dew gifts form the moth flock and raise all three arches;
    only a later answered lightning opens the gateway. Raising each arch
    takes a dew gift. Opening the completed gateway needs no further dew.
  - Built: the whole altar becomes a smaller circular portal framed by
    standing stones, a warm corona, branching light and a glimpse of an
    imagined otherworld. The absorbed flower’s threads continue to conduct, and
    its tiny stone mark and other glyphs vary by the lanternwing chaos formula.
  - Still to refine: altar evolution should stay modest, preserve its original
    formation, absorb the centre flower only when the gateway opens, and gain a
    small folk, mythological or spiritual design that may depend on location.
- **Built (Drizzelknot and flock, playtest):** the Drizzelknot drifts slowly
  with a sway, dawdles after showers, chooses dry flowers on a whim, shows a
  rainbow in sunrays over the forest lake, and teases walking seeds with a small
  bolt (they run, never lost). Idle lanternwings rest together in a tree every
  ~50 seconds. The cloud now takes curved paths and detours to linger in
  pond sunbeams. Completed circles still hatch lanternwings from dew gifts.
  Only one Drizzelknot can hatch at a time; the Remove tool lets either kind of
  flying creature go, and the flock can replace the last cloud once it leaves.
  The player's quick check found the drifting, bolt and flock resting working;
  whether the bolt feels playful and the resting is noticed still needs a
  new-player playtest.
- **Resource safety:** walking seeds delivered to a store already holding
  twelve of their kind are kept. Unfinished woodland seed growth is lost on
  removal; whether progress counts as a resource needs clarification.
- **Too many sparks (problem).** Every strike leaves a spark and nothing caps
  them per tree, so an idle garden collects a mechanical glowing ring. Proposal:
  at most a few waiting sparks per tree (for example 3); further strikes still
  charge the tree but add no spark; gentler, slower shimmer. Seeds may need a
  similar look at idle accumulation.
- A specific lightning-triggered creature would be a **designed result**;
  unexpected paths, gatherings or uses of interacting rules could be
  **emergent**. Neither outcome is implemented or promised.
- Playtest blocked routes, garden edits, saving and opting out. Blocked seeds
  can currently be collected, and existing journeys survive saving.

### Living circuits without new objects

These are ideas, not implemented electrical rules. The existing web already
passes a weakening influence through flower links; when routes meet, it uses
the strongest influence rather than adding or conserving electrical current.
Fantasy inspiration need not behave like real electrical circuits.

- **Branching signals:** a charged tree's light can reach different flower
  branches. Let each branch visibly respond without requiring identical plants.
- **A natural gate:** a particular flower could respond to energy only while
  also watered or shaded. Show both conditions clearly; do not make every
  flower use the same condition.
- **A gentle pulse:** a settled ring could briefly pass light around its
  existing connections, then rest. Bound its duration so loops cannot run
  forever or create visual and audio noise.
- **Living memory:** a flower or root patch could retain a visible trace for
  a short time after charge fades. This could delay a later response without
  adding a resource to collect or permanently changing the landscape.
- **Landscape response:** a path of lit moss or temporary blooms could follow
  charged links, or a wet bank could affect a flower's response. Avoid making
  water suddenly destroy existing connections or requiring terrain editing.
- **Combination rather than arithmetic:** two nearby conditions could produce
  a distinct response at one flower, such as water plus a pulse attracting
  seeds briefly. Test whether a player can notice the cause before adding
  more rules.

### Light, electricity and science-inspired magic

- Explore links that carry gentle pulses, limited storage in a gem, thresholds
  that change a plant's behaviour, and visible feedback. Prevent uncontrolled
  loops. A small combination may be more interesting than many fixed spells.
- Resonance or a charged tree might transfer a limited pulse to a tuned nearby
  gem without a visible thread. Range, energy source and loss would need
  limits so this does not replace every other connection.
- Linked gems or flowers might show coordinated light or musical patterns
  across a garden. This is fantasy inspired by quantum entanglement, not a
  simulation of it or a way to send controllable faster-than-light messages.
- A pond could be considered a coil, store, conductor or user of energy;
  these are alternatives to investigate, not current rules.
- Explore waves, vibration, pattern formation, reaction-diffusion, fractals,
  self-similarity and ecology as inspiration where they lead to legible play.
  Irregular patterns are not automatically evidence of chaos.
- Coloured groves might resonate, and patterns might influence mist, music or
  the sky. A tree circle might affect an awake tree's storage. None is decided.
- A crystal structure or a fairy home could result from a forgiving pattern;
  habitation, moving lights around obstacles and player travel along connections
  are separate, later questions.

### Generative AI and community discovery

- Part I uses local rules and authored artwork. Runtime generative AI is out of scope.
- Explore a player-submitted, reviewable field guide for remarkable creations:
  names, attribution, verification of first discovery and privacy would need
  careful design. No online submission or attribution system exists yet.
- Procedural variation recombines designed rules or pieces; emergence comes
  from their interaction; generative AI is a separate choice. None guarantees
  surprising or enjoyable results by itself.

### Cooperation and scope

- Investigate how two players can share one world and each access it alone.
  Compare local and hosted storage, permissions, availability, privacy and
  operating costs before choosing an approach.
- Decide how simultaneous actions, offline changes, disconnections and
  conflicting saves are resolved without silently losing either player's work.
  A manually transferred save is only an experiment, not a complete solution.
- Autonomous fairies are a later possibility. Their role, acquisition and
  behaviour while nobody plays are undecided.
- Monsters and dungeons remain optional exploration ideas. Any encounter must
  fit a calm game in which the player's character is not attacked.
- Human-made art, responsive plant layers, an accessible planting interface,
  and asset permissions need continued attention.

## Playtest and engineering checklist

- [ ] Can a new player find a source, plant, observe, save and reopen without a guide?
- [ ] Can a player see a seed follow a gradient and dew form at a contact without text?
- [ ] Does a qualified strike produce a crystal while leaving the nexus intact?
- [ ] Can a player complete Chapter III without building a compulsory pond ring?
- [ ] Does a dense scene sustain the frame budget on a representative laptop?
- [ ] Is each new effect visible, understandable and pleasant in a mixed garden?
- [ ] Does a rule have useful limits and combine with another rule without
      making one layout mandatory?
- [ ] Can players distinguish reversible edits from lasting transformations?
      Can they recover after an interruption or a shortage without grinding?
- [ ] Do state changes survive saving, loading and removal where appropriate?
- [ ] Deferred after review: dismantling an altar returns a walking woodland
      seed but leaves its source flower at full progress. It ripens another
      seed immediately. Leave the prototype fix for later. Test single ownership
      when direct transfers replace pickups.
- [ ] Do tests cover changed behaviour and important edge cases?
- [ ] Does the interaction catalogue distinguish implemented behaviour from
      proposals and intentional non-interactions?
- [ ] Keep source material visible and selectable behind overlapping crowns.
- [ ] Compare overlapping loops, broken paths and a simple triangle without unique prizes.
- [ ] Review the big picture periodically and set aside ideas that dilute it.

### Initial architecture review

- [x] Validate saved fields, references and ring history before restoration;
      try the backup when the primary is structurally invalid. Preserve a
      recovered backup when saving again.
- [x] Prevent New Garden from proceeding when saving the current garden fails.
- [x] Separate inventory counts, save keys and scene restoration from the
      central clearing script without changing the save format.
- [x] Separate lightning target selection from bolt drawing.
- [ ] Scope weather, light and shade queries to one clearing. A storm in one
      test garden can currently strike an awake tree in another.
- [x] Record discoveries independently of button visibility in the 3A model.
- [ ] Bind the guide to model discoveries when replacing the toolbar.
- [ ] Continue separating plant lifecycle and interface responsibilities when
      upcoming features need those boundaries.
- [ ] Measure larger gardens before optimising. The light web repeatedly
      traverses links, and adapted rings save and replay their moss-shape
      history. These are potential scaling concerns, not measured slowdowns.
- [x] **Refactor: make the grove its own object.** Grove membership, elder,
      neighbour order and push direction now live in `tree_groves.gd`, shared
      per clearing and rebuilt only when a mature tree is added, removed,
      moved or matures. The forest lake still rescans trees for framing and
      links; move that onto the grove map with the pond expansion.
- [x] Add regression cases for structurally damaged saves and a failed save
      before New Garden. Repeat these checks for the fresh format.

## References for exploration

- [Minecraft world generation overview](https://learn.microsoft.com/en-us/minecraft/creator/documents/world-generation)
- [Minecraft redstone guide](https://learn.microsoft.com/en-us/minecraft/creator/documents/redstoneguide)
- [Pattern formation and mathematical modelling](https://opentextbooks.library.arizona.edu/mathematicalmodeling/chapter/pattern-formation/)
- [Hydrangea colour and soil](https://www.umass.edu/agriculture-food-environment/ht/home-lawn-garden/fact-sheets/growing-tips-hydrangeas-color-fertilizing)
- [Entangled photon experiments](https://www.nobelprize.org/prizes/physics/2022/press-release/)
- [Wireless power transfer](https://www.energy.gov/technologycommercialization/events/national-lab-discovery-series-unveiling-polyphase-wireless-power)
- [Kamaeru: A Frog Refuge](https://store.steampowered.com/app/1978150/)
- [Everafter Falls](https://store.steampowered.com/app/1416960/Everafter_Falls/)

## Superseded or deprecated ideas

These are retained for context, not active plans. Revisit them if playtesting
gives us a reason; deprecation does not erase the underlying inspiration.

- **A flower's only light travels directly to the pond:** replaced by
  flower-to-flower networks and pond rings.
- **Lightning accelerates ordinary seed drops:** replaced by its effect on
  woodland discovery, because ordinary seeds were already too plentiful.
- **Every different flower automatically blends colours with every neighbour:**
  replaced by selective compatibility and a nearest-neighbour accent.
- **Shade currently only changes appearance; water has no further gameplay
  effect:** outdated descriptions, since shade and water form woodland seeds.
- **Longer moonbell reach in shade as the next required step:** an earlier
  proposal, no longer the agreed next experiment. It can be reconsidered if it
  helps the garden without prescribing a single layout.
- **Exact hidden layouts, permanent extinction or mandatory collection as
  the default experience:** inconsistent with current forgiving-play goals.
  Optional challenges or reversible experiments remain open.
