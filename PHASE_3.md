# Phase 3 review | The Awakening Spirit

**[3C.6](#3c6-growing-woodland-edges) grows mixed colonies across the clearing.**
The [composition root](ARCHITECTURE.md#3-f5-composition-root) inherits the illustrated bank.
The [work order](BACKLOG.md#agreed-work-order) establishes fairy removal and planting
without a range limit. The player clicks a ripe source and then valid ground.
Hovering reads the subject beside the pointer. The illustrated bank runs separately.
A mature red at the shore can grow a moonbell bud in reflected night, even in daylight.
F6 on the bank remains a disposable playtest. The original v1 files stay untouched.

## First experience

A tree leans over the bank. Its reflection reaches a little farther. The player touches a
ripe red seed, sees its parent brighten, then touches open ground. A root thread briefly
shows the path. A second bloom answers the first. At the shore a bead of water rises
from the reflection to meet a leaf. A midnight star appears inside the finished pearl.

The first interaction must work without a closed loop, an awake tree, dew or a storm.

## Historical 3B scope

Build a separate, playable northwestern bank. Keep `clearing.tscn` as the v1 main scene.
Use the supplied flower and seed art. Frame the open water with a responsive broadleaf,
a pool of warm light and a blinking hollow. Keep the reflected sky and garden map.
Let only the reflected shoot find night in daylight. Leave the Sovereign and cloud for later.
The circuit declares contact even when headless. Illustrations reveal it. No hidden
wallet, magnetic collection or timed gift queue. Keep New Garden separate from editing.

- **Plant.** Begin with a ripe red head and a mature sleeping broadleaf with a sapling.
  Touch the physical source, then any valid ground. Check the footprint, water and
  spacing again when committing. Create the plant and spend the seed together.
  Preserve traits, variation and the exact charge at commitment. Routine electrical
  changes cannot invalidate a selection.
- **Guide.** Inspect by hovering. Show species, activity and seed charge, even
  with the strip folded. Leave clicks free for materials. Keep Move, Compost and
  Book on the strip. Right-click or Escape cancels a hold or move.
- **Renewal.** A parent has one ordinary seed place. An ordinary red seed can walk
  and stays selectable. The walker owns it and the parent remembers its ID until
  planting or transformation frees that place. Returning to the pond also frees the place. Only then can light ripen another.
  Saplings and violet side buds stay attached until deliberately used.
- **Weaving.** A walker that matches its donor can weave one lasting patch.
  It keeps its identity and charge and gives its parent room to renew. Only
  deliberate planting produces another centerpiece. Hover reads exposed cover.
  Book lists ground cover and climbers in discovery order.
- **Contact.** A mature shore red grows a violet side bud when no viable moonbell
  exists. Plant it to grow a moonbell. A bud or a growing plant already counts.
  Resolve simultaneous candidates in stable order and recheck viability before
  creating a bud. Existing moonbells reproduce from their own ordinary sources.
- **Dew.** Grounded flowers condense dew from actual discharge. Show a single dark tear
  creeping from pond contact to leaf. Hold one physical bead per source. While occupied, drain
  excess without banking progress for another. Choose the bead directly,
  then touch the roots of a mature sleeping broadleaf.
  Light follows its roots as it becomes a relay.
- **Edit.** Transplant moves the same plant with its history and attachments.
  It stays put until a valid move commits. Uprooting requires confirmation and
  composts the plant and listed attachments. Refresh confirmation if the losses
  change. A departed walker survives.
- **Recovery.** The starter root at the old store site checks red and broadleaf
  independently. Offer the missing starter only when no viable plant, sprout,
  seed or sapling of that lineage remains. A walker still counts. Moonbells return
  through the shore. Discovery alone never counts as a living source.

## Bank playtest settings

Initial constants for the first isolated bank. Use full light and a 0.25 s step (4 Hz).
Count active simulation steps. Growth uses light exposure, separate from live charge.
The first bead depends on how much charge actually reached ground.

| Setting | First trial | Meaning |
|---|---|---|
| Maturity | 8 s, 32 steps | Flowers and broadleaves start growing on a successful planting. |
| Ordinary renewal | 12 s, 48 steps | Begin at maturity with an empty place, or when the previous seed is used. |
| Starter recovery | 4 s, 16 steps | Begin only after losing the last viable member of that lineage. |
| Shore | 24 px of dry soil | The existing 12 px flower footprint must clear water. Require an outside root centre with nearest-edge distance greater than 12 px and at most 36 px. |
| First bead | 5.5 s linked, 13 s isolated | Full-light reference cases from first grounded step, with empty storage in the new flower. |
| Walker speed | 24 px/s, 6 px per step | Follow a clear route, carrying unused movement across corners. Interpolate between steps. |
| Settling | 8 light steps after matching | Rest for 2 s. Check a 6 px grid in local bands, then follow connected undergrowth beyond 144 px. |
| Carpet | 96 light steps | Increase the horizontal radius from 4 to 39 px over 24 s. |
| Accents | 80 px between colony centers, 96 px between identical species | From 0.15625 charge, a patch with room can grow a colony of 2–4 shoots. Ease from 20% to full size over 24 light steps (6 s). |
| Climbers | 4 stages | Moss climbs the left side. The vine takes 12–17 minutes of connected light to fully cover its path. |

Use garden coordinates for the footprint, preview, contact and reflection. At x = 526
the current polygon gives eligible integer y positions 274–299 on the north bank
before checking neighbours. Try a red head at (500, 222), a broadleaf at (392, 290)
and a second red at (526, 292). Moving that red to (526, 266) keeps a thread
but breaks contact. At (526, 306) the footprint overlaps water and placement fails.
These are test positions, never planting sockets. Use the existing 40–140 px
red thread range and 160 px broadleaf radius for these examples.

### Circuit trial

Use normalized storage of 0–1 for a stationary node. Potential equals stored charge
at that capacity. Read all potentials from the previous step. Calculate flows
before adding this step's light. Commit all changes together.

- A mature flower receives 1/32 charge per step in full light. An awakened broadleaf
  conducts through its root links and supplies no charge of its own.
- Request a fraction of the potential difference from higher to lower. Use 1/8
  for a flower pair, 3/16 between a flower and tree and 1/4 between two trees.
  Dense connections use the smaller of the two sites' [conductivity limits](ARCHITECTURE.md#11-phase-3-slice-contracts)
  to damp voltage oscillations. The reference pair retains the full 1/8.
  A grounded bloom also requests 1/4 of its previous charge into the pond.
  Scale outgoing requests together, including discharge, to fit the donor's old
  charge. Then scale proposed receipts to each receiver's old free capacity.
  Rejected charge stays with its donor. Add light last and spill any excess.
  Spilled light earns no dew.
- With no held bead, accumulate only the actual discharge at this contact.
  At or above 1.5 units, clear that progress and form one bead. This is cumulative flow
  through the plant, so it can exceed what the flower stores at any instant.
  Each bead copies the flower's traits and starts uncharged with its own ID and
  deterministic variation. A held bead cannot prepay its replacement.
  Spending or detaching it resets the donor to zero. Replacement needs
  another 1.5 units of discharge. Spend the linked reference bead as soon
  as it appears at 13.5 s to see a replacement 26 steps (6.5 s) later.

Use mature flower threads from 40 through 140 px. Water blocks a thread, as
does another mature flower closer than 10 px to it. Crossing threads share no
junction. Sleeping trees retain charge in isolation. Awake broadleaves link
through dry roots to all mature flowers and awake broadleaves within 160 px.
Both kinds of link use the same transfer rule. Darkness stops light input,
growth, renewal and recovery. Stored charge still moves and condenses.
A scene pause suspends every step.

The reference calculation starts the grounded flower empty with the broadleaf
asleep. Isolated, it takes 52 steps. With one link to an inland flower starting
full, it takes 22. A fully charged transplant with the same neighbour takes 12
steps. These are predictions for those inputs. Do not schedule dew by elapsed time.
A dry pair can exchange charge without creating dew.

### Walker trial

An ordinary ripe red seed can depart when a reachable neighbour is at least
0.125 above the seed's current site. Continue toward that destination while the
rise stays at or above 0.0625. This gap between starting and stopping keeps a
small fluctuation from repeatedly turning the seed around. During the trip, compare
the current destination potential with the potential at departure.

Exclude blocked routes before choosing a destination. Recheck on an obstruction
or loss of the target. A stranded seed stays selectable with its charge intact.
If the visited flower moves or disappears, seek the nearest reachable mature
flower within 140 px. Require at least 0.125 potential for the new trip.
An exact replacement underfoot needs only to mature. Reset the rest window
and draw nothing until the step after arrival.
Walking cannot dirty stationary links. A seed holds up to 0.25 charge.
Its potential is stored charge divided by 0.25. A visitor matches when
`Q_seed >= 0.0625` and `V_seed >= V_flower - 0.01`. Until then, request
`max(0, V_flower - V_seed) / 16` per step after arrival. The donor pays
the actual increase from the same budget as the stationary links.
Below the minimum, a seed still needs more light.

Start counting on the next light step after arrival and matching. Keep the
qualifying voltage and stop drawing charge, even if the donor brightens.
Darkness pauses rest. Losing the site or reducing charge resets it.
Among eligible rises, a dry link to an awakened broadleaf adds 0.125 to
the destination score. On a flat field, a full donor can wake a visitor within
dry Broadleaf or pine reach, or beside three reachable patches. Weaker donors
at 0.375 potential or above respond to canopy pulses every 48 ticks.
The flower pays for the transferred charge.

At eight steps the visitor seeks dry soil. Within 160 px of an awake tree,
prefer the nearest linked trunk. Otherwise prefer shore contact and then
the strongest possible link. Walk toward the tree or out to the fringe
at 6 px per light step. A blocked seed keeps its full rest and retries
in light. Player planting remains available until the weave commits.

To try it in F6, plant at (526, 292), then plant the inland flower's renewed
seed at (595, 143) at 12 s. In the [bank test](tests/bank_acceptance_test.gd)
two visitors weave at 44.5 s. To try a dimmer donor, start over and leave
the second flower at (526, 292). At 13.5 s offer its bead to the original
broadleaf. Woodland plants appear and the tree develops climbing ivy.

A patch selects low cover if the seed has less than 62.5% mobile charge or
a nearby colony center is closer than 80 px. Otherwise the full habitat table is
available. Skip any species already growing within 96 px. If all eligible
kinds are taken, grow low cover or young shoots around an existing colony. Each light step advances
existing carpets once. The cached texture refreshes only after a change.

Awake trees start with glowing roots and sparse base moss. A tree with a
dry link ages once per light step. Extra flowers and a second flower kind
gently accelerate growth. At one quarter of its connected lifetime, a tree
with at least two direct flower links and 0.625 charge qualifies for
porcelain berry or nightshade. Otherwise it grows ivy or honeysuckle.
Keep the choice and accumulated growth on transplant. Leave the hollow
and crystals clear as the vine reaches a lower bough.

From (526, 292) to (500, 222), a clear 74.7 px trip takes 13 steps. A trunk at
(488, 266) blocks that line. A clear detour via (540, 252) takes 16 steps.
Test the whole swept footprint, including any shortcuts across grid corners.
Use the existing 8 px walker radius for these reference trips.

### First playtest

Plant the starter red at the bank on a clear, fully lit patch. With a full inland
neighbour and a sleeping tree, expect a mature bloom and violet bud at 8 s,
a renewed parent at 12 s, dew at 13.5 s and the new bloom's first ripe ordinary
seed at 20 s. Walking then depends on the field and a route. An isolated flower
would instead produce its first bead at 21 s. Check that the player can tell
which red head is ready and notice the bud before the bead. Keep renewal quiet.
These predictions assume no further actions. Verify the results headless and
playtest the artwork.

## Implementation order

**3A · Model and tests complete.** [GardenModel](src/core/CONTRACT.md) resolves a
source and target by ID. A successful action transfers ownership once. A competing
preview becomes stale even if the seed returns. Discoveries are independent of UI
and current supplies. The [fixtures](tests/garden_model_test.gd) exercise the
in-memory format, including a bead held at an altar. The live game is unchanged.

**3B · One playable bank.** Use the [playtest settings](#bank-playtest-settings).
Keep the main scene and its producers untouched. Include tests and relevant
contract changes in each small commit.

1. **Built.** [Planting](tests/garden_planting_test.gd) turns one physical source into
   a rooted owner with the same ID. Preview and commit check the footprint against
   bounds, the pond and existing roots. Cancelling leaves no reservation.
2. **Built.** [Lifecycle tests](tests/garden_lifecycle_test.gd) advance explicit light steps.
   A mature parent has one ordinary place, including when a walker holds its red seed.
   Ordinary offspring copy the parent's traits at ripening. Recovery offers have zero
   traits and stay attached to the starter root until planted. Both start uncharged
   with stable variation derived from the new ID, kind and parent variation when present.
   Transferring or planting existing material preserves its actual charge.
3. **Built.** [PondBank](pond_bank.tscn) starts with a red at (500, 222), a sleeping
   broadleaf at (392, 290) and the starter root at (108, 480). Both plants and
   their attached materials start with zero traits and charge. Discoveries start
   empty. The full inland flower above is a circuit trial input only.
   [GardenClock](src/core/garden_clock.gd) runs up to eight full-light steps per
   active frame, retaining all outstanding time. Pausing suspends the adapter.
4. **Built.** [Bounded flow](tests/circuit_solver_test.gd) and
   [shore discharge](tests/garden_circuit_test.gd) produce physical dew in
   the isolated model. Step 4.1 bounds conductivity in dense gardens and
   preserves the three bead timings.
5. **Built.** [Illustrated bank](pond_bank.tscn) with a quiet moss strip, blinking hollow,
   dormant vine and root crystals, attached starters and a directional tree reflection.
   [Offline preparation](tools/art/README.md) floods from the original sheet edges,
   protects pale enclosed features and masks shared artwork. Check over dark moss
   and bright water at 1152 × 648. Production PNGs live under `art/`.
6. **Built.** [Direct planting and observation](src/ui_guide/CONTRACT.md) with
   a folding guide, hover highlights, thread focus and a future shore shoot.
   One plan follows the pointer. Escape, right-click or selecting the same
   source cancels. Invalid ground keeps the selection. [Input tests](tests/pond_bank_input_test.gd)
   exercise the viewport, translated banks, simultaneous attachments and stale plans.
7. **Built.** A mature shore red finds night in the pond. A crescent marks the
   flower carrying the first violet side bud. Planting it leaves the patch of
   stars, ordinary seed and dew in place. One drop climbs from water to leaf
   as discharge accumulates. Only the finished bead can be inspected.
   [Circuit tests](tests/garden_circuit_test.gd) cover competing parents, ID
   exhaustion and reload. [Bank tests](tests/pond_bank_test.gd) check the
   linked and isolated timings, independent banks and opposite shores.
   The polished rim follows the pond polygon. A damp strip hints at the
   24 px of reach outside the dry footprint. A star marks the finished
   bead. The three attachments clear each other's hit areas on all six forms.
8. **Built.** [Awakening](tests/garden_tending_test.gd) spends one physical bead
   to wake a mature sleeping broadleaf. The tree lights its roots and relays
   charge. Transplant keeps the same root, order, history and attachments.
   Unfinished condensation survives a move within reach of water. A warning
   precedes its loss inland. Compost compares the marked plant and its actual
   attachments at confirmation. A change requires review and fresh confirmation.
   An ordinary red seed on a walker survives its parent.
9. **9A built.** Select dew directly. Hover previews the sleeping broadleaf's
   dry links. Click its roots to wake it. Moonbells have six open husks.
   Reflected night blends across nearby shore reds. Daylight stays fixed
   in this bank. Full time-of-day cycling is deferred to Chapter IV.
   **9B built.** [Ordinary red seeds](tests/garden_walker_test.gd) follow reachable
   rises in the pure model. A step checks the full route and material budget
   before committing movement. **9C built.** [Mobile loads](tests/garden_mobile_test.gd)
   join the shared donor budget on the step after arrival. At capacity a
   walker stays selectable at its destination with zero request. The v2 model
   restores motion and charge. **9D built.** The bank enables departures.
   [Walkers](src/flora/walker_view.gd) unfold their roots at full size. Hover
   over or select the moving seed, then plant it even if it has since arrived and
   charged. **9E built.** [Full visitors](tests/garden_settling_test.gd) can
   take root together. The same planting operation preserves their charge,
   releases each parent's place and starts each new sprout at zero growth.
10. **Verified.** See [Commit 10 acceptance](#commit-10-acceptance).
    **10B** supersedes the autonomous planting part of 9E. See
    [woodland acceptance](#commit-10b-acceptance). **10C** adds voltage
    matching, passive inspection and spreading cover. See
    [playtest acceptance](#commit-10c-acceptance). **10D** separates ground
    flora and climbers and tunes relay conductivity. See
    [botanical and circuit acceptance](#commit-10d-acceptance).

**3C · Switch the clearing.** Commit 1 added the standalone disk adapter.
Commit 2 uses the shared bank controls, renderer and fixed-step simulation in F5.
The legacy fixture keeps collision collection, the inventory, fairy, store, reach
upgrade, ring unlock, triangle prizes and dismantling rewards out of the active game.
The former altar, creature, cocoon and ending routes remain in that fixture.
The table includes future responsibilities for the Sovereign and ending.

| Former fairy responsibility | Proposed replacement |
|---|---|
| Collection and planting reach | Explicit source and target. Keep bounds, water, spacing and preview checks. |
| Settled thread visibility | Brighten near the pointer. Fade to the quiet baseline over menus or outside the garden. |
| First reach upgrade | A ripple from the awakened roots shows where the change happened. |
| A cloud with no errand | Linger by the grove until the Sovereign takes over. |
| Ending and postcards | Frame the hatch and the garden without an avatar. Keep the book accessible. |
| Saved position | Pointer focus lasts for the session only. |

**Phase 4 boundary.** Extend the same solver to overlapping loops and wider fields.
Wireless loss, overload, network resonance and Fulgurite formation can wait.

## Fresh save boundary

Start fresh. No v1 import, hidden inventory reserve, fairy coordinates, wide-reach flags
or legacy cloud conversion. Use `user://garden_v2.json` with `version = 2`
and its own backup and New Garden paths. Never read, move or delete the v1 garden during
startup or testing. Reject a newer unsupported version without starting autosave over it.

[GardenSaveV2](src/core/garden_save_v2.gd) owns three files in the same directory.

| File | Role |
|---|---|
| `user://garden_v2.json` | Read first. Return a validated model or refuse a newer schema. |
| `user://garden_v2.json.backup` | Read when the primary is missing, unreadable or structurally invalid. Recovery leaves both files in place. |
| `user://garden_v2.json.tmp` | Write, flush, close and verify the exact staged bytes. Ignore on load. |

Each write checks both committed files for unsupported future versions or I/O errors.
Reopen the staged JSON with `GardenSnapshot.restore` and the model's terrain.
Only a validated primary replaces the backup. Then rename the stage into place.
An interruption between renames leaves the previous primary available as the backup.
After recovery, keep that backup through the next successful write. Resume rotation
on the following write. When both slots are missing, F5 writes the starter garden
immediately. Even if that write fails, F5 retries every five active seconds and on a window close
request. A newer primary or an unreadable garden with no usable fallback starts
an unsaved session with a visible warning. New Garden requires confirmation and
successful writes of both the current and fresh states before replacing the live model.
A later autosave can replace the backup of the old garden.

| Save | Rebuild on load |
|---|---|
| Stable entity IDs, species, positions, planting order, variation seeds and discoveries | Scene instances, selection, guide visibility and hover |
| Four finite trait values in fixed storm, dew, shadow, bloom order, range 0–1 | Visual uniforms and cached textures from stable seeds |
| Ripe material, unique owners, current activity, committed offerings and crossing state | Routes, target highlights and transient animation |
| Circuit storage, phase, meaningful topology choices, world seed, simulation step and any evolving generator state | Derived edges, loop state, grove facts, reflection proxies and harmony snapshot |
| Henge state, Fulgurite imprints, creature lineage and book discoveries as introduced | Portraits, glows and presentation cues |

The in-memory model covers the version, IDs, kind, traits, charge, variation
seeds and discoveries. Plants, walkers and other owners register separately.
A nonempty recovery record registers the starter root and stores independent
red and broadleaf progress. Growth stops at 32. Renewal progress must be zero
until maturity and while the ordinary place holds a source ID. Only an ordinary
red seed may have a walker owner and a living parent. The parent stores that
reference. A walker can survive without a parent.

Step 9C saves walker activity, the held seed ID, automatic or reusable ownership,
position, last site, destination and exact departure potential. A moving walker
also records trip start and distance. Rebuild its route and validate the resulting
position. Only an older v2 ID without motion data can use the living parent's
root offset, 4 px above the centre when clear. Reject an occupied legacy ID
without a parent. An empty registration carries no position.

Step 9E adds `rest_steps` to visitors at a site. Accept integers from 0 through 8.
Older records start at zero. Step 10B adds a `weave_target` for visitors
heading to a patch. A cluster keeps its material ID, habitat, position and
species even after a tree moves. It consumes no planting order. Preserve
ordered discoveries. Older v2 records without cover or vine fields still open.

In 10C positive rest requires a match against the stored voltage. Save each
patch's `growth_steps` and each tree's exact `vine_light` with its derived
`vine_steps`. Load 10B patches at mature size and give earlier accents spacing
priority. Map the old six vine lengths to the next equal or greater quarter.
In 10D use the progress field for connected age. Remember `vine_kind` at
first emergence. Validate the `colony` flag and seeded species in weave order.
Check 10D's `accent` records using their historical 52 px exclusion first.
On older cover, check the historical species before applying spacing and the
new woodland table. Preserve material identity, charge and discovery history.
The pointer, pulse, trails, wind, inspection card and open Book page stay transient.

Plants store positions and strictly increasing planting orders. Gaps survive
reload, including after the last remaining plant. Save `next_planting_order`
separately from `next_material_id`, which allocates IDs under `grown/`.
Each counter must exceed every corresponding assigned number. Both use exact
nonnegative JSON integers through 2^53 − 1. A transplant keeps its order.
Restore checks terrain and references before publication. Startup and New Garden use the same validation.

Step 4 also saves broadleaf wakefulness, partial condensation and held dew.
Step 7 uses the existing source record for a bud. Its owner is the red plant.
Step 8 needs no new saved fields. Spent beads disappear. Only awake trees
relay. Plans, ownership tokens, warnings and confirmations stay transient.
Rebuild the reflection and creeping drop from contacts, sources and condensation.
Use `GardenSnapshot.to_json()` for exact charge, voltage, vine progress and condensation.
Rebuild links and contacts on demand. A growing plant keeps its charge and first
participates in the step after maturity.

Save committed growth, renewal and recovery. Preserve weather seed, tick and cloud
state when present, along with selection revisions and historical emergence gates.
A new clock starts at the last committed state with zero pending time. Frame
fractions and unprocessed catch-up time are transient. Reopening adds no time away.

Introduce fields only with the feature that owns them. Keep planting order and any links
that depend on historical choices, including inherited nexus links. Rebuild derived
links on load. Save the last committed state. Reopening during a preview leaves the
material at its source.
Validate identifiers, ownership, trait bounds and references before mutating a scene.
Validate a staged file with the reader before rotating known-good backups.

## Tests and acceptance

### 3C.6 Growing woodland edges

[Clearing growth](tests/clearing_growth_test.gd) replays the stalled garden.
Plant at (526, 292), wake the starter Broadleaf at 13.5 s and move the
shore bloom to (454, 196). Let the clearing run for 7,200 further ticks.
The earlier run stopped at 90 weaves with 21 visible patches by minute 20.

| Autonomous minutes | Weaves | Visible growth | Offshoots | Furthest from either donor, px |
|---|---:|---:|---:|---:|
| 1 | 4 | 4 | 0 | 116 |
| 5 | 23 | 23 | 6 | 279 |
| 15 | 60 | 60 | 31 | 512 |
| 30 | 121 | 121 | 85 | 529 |

The longest gap was 35.25 s. Both roots remained open. The final 35 focal
colonies included 14 ground, 3 broad-leaf, 16 upright and 2 fern colonies.
Every checkpoint reloaded exactly. The [capture recipe](playtest/commit10g/README.md)
uses the F5 scene in a disposable profile. Godot 4.8 stable passed headless
import and 28 suites. The 116-patch benchmark stayed at 306 idle draws
across five trials and 308 with the active route.

Revision 4 uses the earlier hash salt and Book prefix. Focal neighbours
within 120 px give missing forms eight times their weight, singly represented
forms twice and all others their usual weight. Preserve gates and spacing.
Keep old wash-only records for replay and free their soil for new visitors.
At eight local patches, sample the connected bed for openings or younger
shoots. A full bank can share a root. Only a shared root requires an extra
host ID on disk. Validate it in weave order.

A 140 px neighbourhood shapes each clump on load, new growth and tree edits.
Sheltered shoots narrow and stand tall. Edge shoots spread toward gaps and
lean up to 8° toward light. The shared atlas shader cools woodland shade and
softens dark ink. Grass moves around stationary mushrooms. The Chronicle
sits 20 px higher, leaving 38 px below its gold border at 1152 × 648.

### 3C.5 Density-aware canopy settlement

Plant at (526, 292), offer the first pearl at 13.5 s and leave the bloom at
the shore. At 63.5 s both visitors have woven at about 36% charge. Before
3C.5 the renderer hid both plants. Both now grow visible sprays over six
seconds of light. The Book still records only focal species and climbers
among garden plants. Reopening v2 preserves the stored material and charge.

The F5 playtest exposed horizontal clover and shadow strips. Empty and
clover patches now keep just the soft wash, as does new low cover within
48 px of an existing land colony. Other low cover varies its silhouettes
and grows without separate shadows. Cached shoot poses respond to woodland
shade, nearby shoots and the light in the clearing. The same 116-patch
benchmark retained 306 idle draws and 308 with the route active.

[Settling tests](tests/garden_settling_test.gd) repeat eight full visitors at
the 160 px limit for both an awake Broadleaf and a fixed pine. They check
three or more bands, at least four focal colonies, dry reach, reservations,
preview and replay. The meadow search expands beyond crowded
bands when all available spots have at least three neighbours within 64 px.
Plantable pines still wait for Storm and Lightning.

The [116-patch benchmark](playtest/commit10g/README.md) ran in Godot 4.8
Compatibility on the RTX A1000 Laptop GPU at 1152 × 648 with VSync off.

| Whole scene | 695bf10 | 3C.5 |
|---|---:|---:|
| Idle across five trials, median, p95 and maximum | 319 | 306 |
| Same field with a bent canopy route at frame 60 | 493 | 308 |

The idle fixture has no active pointer effects. One shared radial texture
replaces seven layered Broadleaf shadow discs. The active route adds one
feathered Line2D halo and one MultiMesh draw. Hiding the particle node alone
removed one draw. The input suite checks reuse of nodes and buffer capacity.
In a separate active link and route check, Godot reported zero net change in
static memory across 5,000 presentations after warmup.

Godot 4.8 stable passed headless import and all 27 suites with isolated
app data. Each process exited zero with no script errors or failed checks.
The 64 diversity gardens grew hosta in 46, lily of the valley in 31, poppy
in 29, arrowhead in 38 and cranberry in 56. Five gardens grew all five.

### 3C.4 Walking seed route previews

Hover a ripe Burgundy seed or walker in F5 or F6. Its card explains the next
choice. Amber footprints and travelling sparks follow the swept path around
trunks. The halo marks a flower or open patch in amber, soil beneath an awake
Broadleaf in mint and a pond return in pale blue. Equal light, charging, rest
and blocked soil have a reading without a speculative destination.

[GardenModel](src/core/garden_model.gd) samples the next light step on a new
hover or garden publication. The [walker tests](tests/garden_walker_test.gd)
compare the corners and patch to actual movement and check v2 continuity.
The [input tests](tests/pond_bank_input_test.gd) cover Shift, overlap cycling,
card placement, reuse between ticks and clearing the overlay. The preview
never steers the seed or enters a save.

### 3C.3 Botanical diversity and vine growth

F5 and F6 use the two fixed woodland margins for needle beds. Pine planting,
renewal and recovery wait for Storm and Lightning. Older v2 files retain
rooted pines and dormant saplings. The root offers red and broadleaf recovery.

Selection revision 3 checks mobile charge against 0.25 capacity. From 62.5%,
all habitat candidates enter the draw subject to spacing and ecological gates.
Use 80 px between focal centres, 96 px between identical species and 130 px
between Rare or Mythic pairs. An unseen species gets 1.5× its base weight.
The saved discovery count identifies the Book prefix used for that weave.
Earlier selectors retain their own spacing, weights, matrix keys and gate facts.

[Botanical diversity](tests/botanical_diversity_test.gd) starts thirty walking
seeds across four habitats in each of 64 deterministic gardens. It checks
hosta, lily of the valley, poppy, arrowhead and cranberry, including a garden
with all five and an exact v2 replay. No individual garden guarantees a species.

[Botanical preparation](tools/art/README.md) adds three studies and an
arrowhead pad. The rose stays a single reserved bloom. Four full, feathered
sections replace the trunk wipe. Inspect the seven growth views and the
116-patch [render benchmark](playtest/commit10g/README.md).

Godot 4.8 passed headless import and 27 suites under isolated app data.
In the 64 gardens, 42 grew hosta, 30 lily of the valley, 33 poppy, 38 arrowhead
and 53 cranberry. Six grew all five. All five graphical trials measured 319
draw calls at median, p95 and maximum. The seven rendered growth views
showed no horizontal edge across the four climbing vines.

### 3C.2 Clearing and Chronicle

The pine starter described below was limited to 3C.2.

Run [clearing.tscn](clearing.tscn) with F5. The mature Solar Burgundy at
(500, 222), sleeping broadleaf at (392, 290) and recovery root at (108, 480)
share the bank polygon and all shoreline rules. Plant the red seed at (526, 292).
After eight seconds the violet bud appears. At 13.5 seconds the first pearl
can wake the tree. Watch the travelling seed and the line explaining its departure.
The initial pine comes from the root. A mature pine adds a passive terminal
and a needle bed. Moving or composting it changes future eligibility only.

The [Chronicle](src/core/garden_chronicle.gd) keeps up to 25 ordered event keys
in the optional v2 `chronicle.entries` list. The separate `seen` list remembers
the first bud, pearl, awakening, departure, Rare and Mythic discoveries. On a
pre-Chronicle v2 save, infer completed firsts from surviving evidence without
inventing log entries. Selection, idle fade, ripple, sparkle and audio cues
are transient. The old two-lineage recovery record remains readable.

[Clearing tests](tests/clearing_v2_test.gd) use synthetic v1 files in a disposable
profile. They check real pointer input, five-second and close saves, exact replay,
backup and future-version handling, both failed writes in New Garden, successful
reset, pine habitat, renewal, recovery, Ghost-Pipes and Chronicle history.
Godot 4.8 stable passed headless import and all 26 suites with isolated app data.
These included 24 test scripts (eight against the [legacy fixture](tests/legacy/clearing_v1.tscn))
and the [10G ecology and headless visual checks](playtest/commit10g/README.md).
A rendered 1152 × 648 check covered the fresh scene, milestone effects, grown
pine and fading Chronicle.

### 3C.1 V2 disk persistence

Godot 4.8 stable passed headless import and 25 suites on the 10G working tree
with isolated `APPDATA` and `LOCALAPPDATA`. These included 23 scripts in `tests/`
and the 10G ecology and headless visual checks.

The [disk suite](tests/garden_save_v2_test.gd) creates a disposable child profile
with synthetic v1 files and traces every file the adapter opens. It compares exact
JSON before and after restoration and for eight more steps, including one pond
arrival. The 10G fixture combines dormant walkers, creeping dew, an awakened tree,
nacreous clouds, both selector revisions and two Mythic Book entries after the
original conditions changed. It exercises a blocked staging path, a truncated
write, invalid model data, damage to the primary, interrupted rotation and
version 3 in either slot. The clearing, its rewards and personal v1 saves remain unchanged.

### Commit 10E acceptance

From `d7f525d` on `responseve-circuits`, still in the isolated 3B bank.
See `playtest/commit10e/overview.png` for four habitat crops, six stages
of a single pearl and the walker poses. The pond sequence uses a displaced
visitor. Only the 100% pearl accepts input. The remaining placements in
the starter journey and the F6 entry point are unchanged.

The [mobile tests](tests/garden_mobile_test.gd) verify the 16-step total
light budget and the 128-step dormant boundary. Charge, weaving and available
soil take priority before the return. On step 129 an idle seed walks toward
the nearest reachable bank. It remains plantable until it dissolves.
A headless hour at the awakened starter with v2 JSON checks every ten
minutes reached 84 patches, 26 pond returns and at most one simultaneous
walker. Caching failed searches cut this run from 46.36 s to 3.12 s.
See `afk-before.log` and `afk.log`. These are two simulation timings on
one machine, separate from the rendering measurements.

Using the 116-patch fixture and hardware described below, with VSync off,
five trials of 240 frames each produced the following medians.
This fixture bypasses spacing to keep the same patch count and positions.

| Presentation | Whole-scene draw calls | Median ms | 95th percentile ms |
|---|---:|---:|---:|
| 10D single accents | 319 | 8.436 | 11.996 |
| 10E colonies, shadows and grass | 319 | 9.261 | 12.840 |

See `benchbefore.log`, `benchafter.log` and `suites.txt` in the same directory.
Godot 4.8 headless import and all 22 suites ran with isolated app data.

### Commit 10D acceptance

#### Playtest follow-up after `f1f5191`

Godot 4.8 headless import and all 22 suites passed using isolated
`APPDATA` and `LOCALAPPDATA`. See `playtest/commit10d-polish/suites.txt`.
A tree now takes 4096 connected light steps before flower bonuses. The
first vine appears after 3 min 6 s to 4 min 16 s. At two minutes even a
tree with the maximum bonus still has clear bark. Existing saved progress
is preserved. The ground illustrations use the supplied studies with an
18% increase in garden scale, soft shadows, and overlapping grasses.

See `playtest/commit10d-polish/overview.png` for the local before and after
captures. The two-minute starter uses the first shore bead. The controlled
grove shows single and mixed flower links at 2, 5, 8, 12 and 17 minutes.
The habitat fixture includes a supplied conifer position.

The [input regression](tests/pond_bank_input_test.gd) reproduces a flower
move with one and two charging visitors. After moving the upper flower 68 px
at 39 s, two 94% visitors shared one point. The count showed ×2. Cycling
then planting one removed that visitor immediately. The other walked to the
new root and wove a poppy. At 51 s the planted flower had matured and the
old spot was clear. See the six `walker-*.png` captures and `walker.log`.
[Mobile replay](tests/garden_mobile_test.gd) reopens both after displacement
and during the trip. [Settling](tests/garden_settling_test.gd) also checks
compost, a sprout growing under a waiting seed and a fresh eight-step rest.

The rendering stress test places four of each species across the bank for
116 mature plants. This deliberately bypasses normal spacing. Hold simulation
still and advance only the presentation clock at 1/60 s per frame. Use Godot
4.8 Compatibility on the RTX A1000 Laptop GPU, 1152 × 648, VSync off. After
80 warm-up frames, take medians across five trials of 240 frames each.

| Whole scene | Draw calls | Median ms | 95th percentile ms |
|---|---:|---:|---:|
| 10D retained shapes | 9133 | 92.864 | 110.035 |
| Shared atlas and wind shader | 319 | 7.780 | 10.106 |

The benchmark measures the entire presentation through frame submission.
Both runs use a mature cached carpet. The results apply to this synthetic
load on this machine. See `bench-before.log` and `bench-after.log` next
to the captures. A separate 60-frame test changed visible lavender pixels
with zero plant redraws or carpet refreshes. The image stayed identical
when the presentation clock stopped. See `wind.log`.

#### Original 10D trial

The isolated bank started from `b6a2e7c` on `responseve-circuits`.
Godot 4.8 passed headless import and all 22 suites. Each used fresh isolated
`APPDATA` and `LOCALAPPDATA`. The only errors were the three deliberate v1
saving checks for an invalid garden and failed writes. See the local
`playtest/commit10d/suites.txt` for per-suite results.

The [seed suite](tests/seed_walker_test.gd) checks every blueprint, the
52 and 96 px boundaries, saturated ground, connected tree age and both
climber tiers. It reloads legacy and current v2 records. The [bank suite](tests/bank_acceptance_test.gd)
checks that repeated presentations and hover leave the cache alone, while
three eight-step growth batches trigger three refreshes.

The [relay trial](tests/garden_circuit_test.gd) uses four dry sites, 144 px
apart, with a flower on each end and two awake trees between them. One unit
at the first flower and no sunlight gives 0.19264 at hop two and 0.10120 at
hop three after two seconds. The total remains one. Direction and amplitude
use accepted transfer. The glint vanishes at equilibrium.

Local viewport captures in `playtest/commit10d/` are 1152 × 648. See
`overview.png` for enlarged comparisons and `23-blueprints.png` for every
ground recipe. The first ten use starter inputs. The rest are controlled
fixtures using the same renderer.

| Frames | Review |
|---|---|
| 01–05 | Plant at (526, 292), wake the starter tree at 13.5 s and leave the flower at the shore. Follow bark, ivy and woodland cover through 160 s. |
| 06–10 | Repeat the three-flower meadow trial. Compare lavender at ages 0, 3, 6 and 24 s and look at the carpet at 180 s. |
| 11–14 | Inspect four habitats with selected visitor variations and a supplied conifer centre. Hover over cyclamen and open Book. |
| 15–18 | Compare four awake trees at 0.25, 36, 75 and 132 s. Left to right, ivy, honeysuckle, porcelain berry and nightshade. |
| 19–22 | Watch a single stored unit cross three 151 px links in darkness. Compare steps 1, 3, 8 and 128. |
| 23 | Inspect all 29 shared botanical drawings at enlarged scale. |

**Frame-time trial.** Godot 4.8 Compatibility on an RTX A1000 Laptop GPU,
VSync off, at 1152 × 648. Use 640 synthetic mature meadow patches without
visible accents. Hold simulation time still and present a frame at a time.
After 80 warm-up frames, take the median of five 240-frame trial medians.
The last column likewise summarizes the five within-trial 95th percentiles.

| Presentation | Median ms | 95th percentile ms |
|---|---:|---:|
| 10C meadow sprite floor | 12.645 | 16.436 |
| 10D cached carpet | 9.553 | 12.530 |
| 10D forced viewport repaint | 9.354 | 12.398 |
| 10D reused viewport | 9.238 | 11.477 |

The first comparison fell 24.5% and includes removing per-frame work on
invisible sprigs. The last two rows alternate forced repaint and reuse on
identical 10D art, allowing 12 frames after each switch. Reuse saved 0.116 ms
at the median and 0.921 ms at the 95th percentile. Individual trials overlap.
Treat these as local stress measurements. The guaranteed change is zero
carpet repaints during unchanged frames. Raw trials live in `before.log`,
`after.log` and `control.log` next to the captures.

### Commit 10C acceptance

The following results describe the earlier throughput-driven trunks and runner species.

On 1 January 2027 the isolated bank based on `0e423ee` on `responseve-circuits`
passed Godot 4.8 headless import and all 22 suites. Each process used fresh
isolated APPDATA and LOCALAPPDATA. The only errors were the three expected
v1 saving failures. No startup or file rotation code changed.

[Seed walker tests](tests/seed_walker_test.gd) exercise donors near 0.375,
0.75 and 0.875, the charge floor and tolerance, darkness, increased donor
voltage during rest, spacing, vine diversity and 10B migration. At step
seven a player can still plant. An unattended visitor weaves with the same
stored charge. [Input tests](tests/pond_bank_input_test.gd) cover pass-through
cards, direct selection, overlapping targets, Escape and right-click.

The [bank suite](tests/bank_acceptance_test.gd) checks charge balance within
1e−12 and exact v2 JSON after all 178 steps to the first meadow weaves.
The first 45 s match at 30, 60 and 120 simulated FPS and after a hitch.
After another 120 s of growth and renewal the reopened gardens still agree.
Catch-up omits expired root trails.

Local review frames in `playtest/commit10c/` use the 1152 × 648 viewport.
See `overview.png` for enlarged comparisons. The first 20 frames follow
starter inputs. The final three use selected visitor
variations and a terrain fixture for the future conifer habitat.

| Frames | What to look for |
|---|---|
| 01–04 | Hover the starter seed, click to preview a shore planting, then inspect the violet bud and dew pearl. |
| 05–08 | Offer dew and watch the four vine stages on the awakened trunk. The hollow and crystals remain visible. |
| 09–13 | Leave the flower at the shore. The same visitor charges at 35%, rests at 38%, walks inland and weaves. Compare the carpet at 45 and 177 s. |
| 14–15 | Preview a move, cancel with right-click and inspect the compost losses, including the vine. |
| 16–20 | Use the three-flower trial. Look at lavender around (631, 167) at ages 0, 3, 6 and 24 s, then the whole meadow at 156 s. |
| 21–23 | Compare woodland, marsh, needle bed and meadow. Inspect woodland cyclamen and open Book. No plantable pine was added. |

### Commit 10B acceptance

These results record the earlier full-charge rule and guide.

On 1 January 2027 the isolated bank based on `d72fb5d` passed Godot 4.8
headless import and all 22 suites with fresh APPDATA and LOCALAPPDATA.
The [walker suite](tests/seed_walker_test.gd) exercises 29 ground species
and four vines, overlapping zones, the 160 px boundary, outward walking,
compost review, legacy data and malformed snapshots. The [settling tests](tests/garden_settling_test.gd)
cover simultaneous claims, manual intervention and exhausted counters.

The [bank suite](tests/bank_acceptance_test.gd) reopens each of 287 steps
through both first weaves and checks charge balance within 1e−12. The
clusters retain 0.5 together outside the active circuit. The first 72 s
match at 30, 60 and 120 simulated FPS and after catch-up, followed by
another 120 s with identical renewal after reload. The [input suite](tests/pond_bank_input_test.gd)
checks Observe, an obsolete placement, planting over cover and hit priority.

The local review folder `playtest/commit10b/` contains 1152 × 648 viewport
frames. See `overview.png` for enlarged details and `book.png` for the two
sets of Book pages. The numbered fixtures use real settlement with chosen full visitors.
The terrain accepts optional conifer centres so the pine species can be
reviewed before any pine becomes plantable.

| Frames | Reproduction and observation |
|---|---|
| 01–05 | Follow the walker trial. The six lotus sockets still use the red kind. At 70.5 s the full visitors hold up glowing hands. At 71.75 s they weave lavender and a plum poppy. Observe reads the patch and Book opens with two illustrations. |
| 06–08 | Plant at (526, 292), awaken the tree with the first bead at 13.5 s and transplant that flower to (454, 196). After 244 s inland the tree carries full climbing ivy, and multiple shade species appear in Book. |
| 10–11 | Compare a mossy trunk at awakening with porcelain berry after one, three and six weaves. |
| 12–14 | In the four-habitat fixture look left for shade, along the north bank for marsh, upper right for needles and below the pond for meadow. The eight Book pages show the 29 ground species and one climber. Observe identifies woodland cyclamen. |
| 15–16 | Compare porcelain berry, ivy, bittersweet nightshade and honeysuckle from left to right and inspect their illustrated entries. |

In Java terms, a terminal Cluster record has no lifecycle methods to call on
the next tick. A LinkedHashSet preserves first discovery order across pages
and JSON. An atlas works like choosing a source rectangle in Graphics2D.
Only the view animates those regions. No new file access or v1 scene wiring
was introduced. F6 still opens the bank fresh. Two coincident visitors can
look like one until cycled, and canopy or flower hits take precedence over
covered clusters. The Book retains each discovery even when hidden.

### Commit 10 acceptance

The following results describe the bank before 10B. The current walker
outcome and Book behaviour are documented above.

**Pass for the isolated bank.** On 1 January 2027, Godot 4.8 stable ran all
12 isolated and 8 prototype suites from the working tree based on `7346224`.
Each suite had a fresh directory for both APPDATA and LOCALAPPDATA. All exited
zero with a pass line and no `SCRIPT ERROR` or `FAIL`. The prototype saving
suite deliberately exercises invalid data and failed writes.

The rendered runs used real viewport events and controlled active time.
Local captures in `playtest/commit10/` are numbered in the order below.
`overview.png` shows all 30 at reduced size. The original frames are 1152 × 648.

| Frames | How to reproduce | What to look for |
|---|---|---|
| 01–09 | Choose the ripe red. Try (526, 306), then (526, 292). | The wet refusal keeps the selection. The broken shoot becomes a real contact at 8 s. A violet bud appears to the right above the bead site, with a crescent below. The inland cup refills at 12 s. The joining halves become selectable dew at 13.5 s. |
| 10–19 | Offer that bead at the sleeping roots. Plant the bud at (610, 222). Observe the shore seed at 21.5 s and plant the charged visitor at (956, 190) at 26.5 s. | Two dashed paths become conducting roots. The stars remain after the crescent goes. The mixed triangle gives no prize. The visitor keeps its charge and the moonbell bears its own seed. No ring is needed. |
| 20–25 | Start fresh, plant at the shore and preview a move to (526, 266) at 10 s. Cancel. Mark the bloom for compost and wait until 20 s. Review, confirm, then compost both starters. | The preview warns about unfinished dew. Review lists the bud, bead and ordinary seed. Both starter offers appear after 4 s. Planting the recovered red at the shore brings the violet bud back at maturity. |
| 26–30 | Start fresh and follow the [walker trial](#walker-trial). Select a full visitor and aim elsewhere without clicking. | Both visitors fill at 69.75 s, then root separately at 71.75 s. Two trails lead to sprouts. The pending ghost clears and the old click cannot spend either seed again. |

**Interaction.** Directly switching between dew and a bud previously ignored
the bud in one direction and treated the bead as soil in the other. A neutral
click now switches both ways on all six forms. Folding also clears the notice
panel from the garden. The [input suite](tests/pond_bank_input_test.gd) covers
overlapping hits, wheel cycling, Shift, paused or covered panels, cancellation,
stale owners, blocked settlers and confirmed losses. The walking face can pass
behind its parent's petals. Hover reveals it. Two visitors at the same point
can look like one. First-time recognition of the bud and wheel gesture still
needs observation with a new player.

**Continuity.** The input suite selects the visitor in motion and holds that
selection through charging. At 30, 60 and 120 simulated FPS and after catch-up
the 34.5 s route produced identical v2 JSON. Reopening mid-trip reproduced
landing and receipts. Reopening one step before simultaneous rooting gave
the same patches, planting order and charge. Compare a Java integration test
that deserializes a fresh object graph and runs the same next commands.
An old preview token belongs only to its original model.

On the two-visitor route, each of 287 committed states survived a JSON
round trip. The charge balance held within 1e−12 on every step. At 71.75 s,
23.40625 units of light accounted for 2.65 stored, 20.028508 discharged and
0.727742 spilled (rounded). The walkers' combined 0.5 is already in sprout
storage. The [circuit](tests/garden_circuit_test.gd) and [route](tests/garden_walker_test.gd)
fixtures separately check the 52, 22 and 12 step bead cases and travel around trunks.

**Rendered performance.** The laptop used an i7-12850HX, an RTX A1000 Laptop GPU
and OpenGL Compatibility. Each sample measured elapsed time between completed
draws for 120 frames after 12 warm-up frames, feeding 1/60 s per frame. Caching the
ground, shelf and reeds cut repeated draw calls. Across all 30 before/after
pairs the largest channel difference was 3 levels out of 255.

| Scene | Draw calls before → after | Median ms before → after | Final p95 ms |
|---|---|---|---|
| Mixed garden, folded guide | 5,792 → 532 | 58.47 → 16.66 | 20.27 |
| Six plants after settling | 5,874 → 614 | 59.22 → 16.64 | 17.03 |

Both medians fit a 60 Hz frame. Slower frames exceed 16.7 ms. Dense gardens
and sustained performance remain open.

**Boundary.** F6 on `pond_bank.tscn` starts fresh. Book is disabled.
`clearing.tscn`, its rewards and v1 saves remain unchanged. V2 covers in-memory
state including a held offering fixture. Disk writes, backup recovery and
New Garden were exercised only by the v1 suites. The clearing switch, reward
retirement and a fresh route to the ending require separate approval.

### Phase 3 checklist

- Run all isolated and prototype suites, including the disk and 10G checks. When retiring mechanics, test
  their successors in the same change. Keep coverage of failed actions and recovery.
- Verify a fresh start, last-source recovery, unobstructed remote placement, cancellation,
  overlapping targets, blocked seeds, one-shot transfers and disappearing sources.
- Check the reference discharges and routes above. Verify that an occupied bead
  cannot accumulate a second one. A flat field without canopy reach or an established bed keeps a seed resting.
  Run the same actions at different render rates. Track source input, storage,
  ground discharge and losses, including charge received by walkers.
- Demonstrate a first moonbell, dew, tree awakening and moving seed without a pond ring.
  A mixed triangle pays nothing. Removing a nexus gives no crystal. Verify the Book
  in F5. Keep legacy cocoon and ending coverage until their successors arrive.
- Round-trip v2 with a pending ritual. Reject duplicate owners, dangling IDs and invalid
  traits. Verify backup recovery, failed writes, New Garden and isolation of the v1 path.
- Run headless tests with isolated APPDATA and LOCALAPPDATA. Check every suite for
  exit status, SCRIPT ERROR and FAIL. Profile the rendered build separately on a laptop.
