# Fae Realms: architecture map

Read this instead of the whole code. It describes the code as it is (Godot 4.8, GDScript).
[Phase 3 slice contracts](#11-phase-3-slice-contracts) describe the shared model. Grep a name before you rely on it.

## 1. Purpose and tests

F5 runs [GardenClearing](src/core/garden_clearing.gd) with the Phase 3 model and v2 files.
F6 on [PondBank](pond_bank.tscn) uses the same rendering and input without persistence.
The eight v1 suites below use [a legacy fixture](tests/legacy/clearing_v1.tscn) whose
startup never opens a garden. The [10G verification scripts](playtest/commit10g/README.md)
are tracked. Local screenshots, logs and other playtest sessions stay ignored.

Run one suite and check both the exit code and output. `godot --headless --path . -s res://tests/<name>_test.gd`

| Suite | Covers | Suite | Covers |
|---|---|---|---|
| `planting` | planting, removal, pickups, tree art | `woodland` | woodland seeds |
| `propagation` | growth, seed drops, shade | `walking` | walking seeds, charged-flower attraction, forest lake |
| `sigil` | threads, sigils, pond ring, water | `pine` | pine discovery, pine ground cover, saving |
| `saving` | save, backup, damaged files, restore | `lanternwing` | altar gifts, lanternwings, cocoon, Drizzelknot, ending |

[clearing_v2](tests/clearing_v2_test.gd) follows the F5 route through real input, saved pines,
discovery, Chronicle rollover, reload, failed resets and recovery. [garden_save_v2](tests/garden_save_v2_test.gd)
exercises exact JSON, rotation, staged failures and future versions. Both run in
[disposable child profiles](tests/isolated_profile.gd) with synthetic v1 files.

[Botanical diversity](tests/botanical_diversity_test.gd) samples 64 groups of 30 settling walkers and checks the new draw and replay rules.
Fourteen more suites exercise the shared domain and bank. [garden_model](tests/garden_model_test.gd)
covers transfers, discoveries, trait bounds, conflicting owners and v2 JSON round trips.
[garden_planting](tests/garden_planting_test.gd) checks the real bank polygon, competing
actions, provenance and restoration of rooted owners.
[garden_lifecycle](tests/garden_lifecycle_test.gd) covers light boundaries, walker
ownership, recovery, chronology and deterministic continuation.
[garden_clock](tests/garden_clock_test.gd) checks boundaries, drift, catch-up and refusal.
[pond_bank](tests/pond_bank_test.gd) checks terrain agreement, simultaneous banks, pause,
cleanup, route interpolation and the same lifecycle and charging across frame rates.
[pond_bank_input](tests/pond_bank_input_test.gd) routes viewport events through the guide,
including passive inspection, charge readings, overlapping sources, transformed canvases,
ownership changes and cancellation. The [bank playthrough](tests/bank_acceptance_test.gd)
compares exact v2 JSON across frame rates, catch-up and reload. It also follows the
[shore donor](PHASE_3.md#commit-10d-acceptance) without moving it inland.
[circuit_solver](tests/circuit_solver_test.gd) checks conservation, competing
requests, dense convergence and cycles. [garden_circuit](tests/garden_circuit_test.gd) covers
geometry, relay roles, darkness, side buds, condensation, atomic refusal and v2 continuity.
[garden_tending](tests/garden_tending_test.gd) checks awakening, transplants, confirmed
losses, stale commands, recovery and v2 after editing.
[garden_walker](tests/garden_walker_test.gd) checks gradient choices, both bank routes,
mid-trip edits, charge limits, stale commands and atomic step refusal.
[garden_mobile](tests/garden_mobile_test.gd) checks first receipts, competing
walkers, full seeds, exact v2 continuation and legacy ID-only records.
[garden_settling](tests/garden_settling_test.gd) checks rest, competition for soil,
atomic refusal, blocked retries and v2 reload. [seed_walker](tests/seed_walker_test.gd)
covers partial charge, all four habitats, sparse accents, vine growth and v2 migration.

- Isolate `user://`: point `APPDATA` and `LOCALAPPDATA` to the same scratch folder for the test process, so the real
  `garden.json` is never touched (`saving` writes and deletes `user://saving_test*`).
- `saving` prints `ERROR` lines on purpose (broken saves). Fail any suite on a nonzero exit, `SCRIPT ERROR` or `FAIL`.
- After adding a `class_name` or new art, run `godot --headless --path . --import` once.

## 2. Godot in Java terms

| Godot | Java idea |
|---|---|
| `class_name Foo` | public class. Without it: `const Foo := preload("res://x.gd")` (import by path) |
| `extends RefCounted` | plain object (POJO), freed by reference count; no tree, no tick |
| `extends Node` / `Node2D` | component in the scene tree; `_ready()` ≈ `@PostConstruct`; `_process(delta)`, `_physics_process(delta)` = per-frame tick |
| `.tscn` scene | serialized object graph; `[connection]` lines wire signals by method name |
| `@export var` / `@onready var x = $Path` | field set from the scene file / field looked up by child path when ready |
| `signal`, `connect`, `emit` | listener interface, addListener, fire |
| group (`add_to_group`, `get_nodes_in_group`) | global registry keyed by string, one per SceneTree |
| `_name` | "private" by convention only; nothing enforces it |
| `Callable`, `Variant`, `obj.get("x")` | method reference, `Object`, reflection |
| `res://`, `user://`, `queue_free()` | classpath root, per-user data folder, deferred dispose |
| autoload | app-wide singleton. **Not used** (decision F7: no event bus) |

## 3. F5 composition root

[clearing.tscn](clearing.tscn) inherits [pond_bank.tscn](pond_bank.tscn). The original main scene
UID stays stable. One transformed Water polygon at (608, 362) defines the pond for
the ground, reflection, dry links, placement and shoreline contacts.

| Owner | Responsibilities |
|---|---|
| `GardenClearing` | Read v2 before binding. Install a validated model or establish starters. Save every five active seconds and on a window close request. Confirm New Garden. |
| `PondBank` | Create terrain, bind one GardenClock and GardenModel, then publish detached changes to the scene. |
| `FloraRenderer`, `GroundCarpet`, `BankWater` | Index plant faces, attachments and walkers. Rebuild UndergrowthView instances, cached washes, pads, projections and reflected night. |
| `BankInteraction`, `BankPreview`, `BankFeedback` | Capture physical ownership, validate commands, show placement, connections, root trails and milestone effects. |
| `FieldGuide` | Inspect, move, compost, read the Book and browse the Chronicle. The current page, folded state and fade are transient. |

[GardenSaveV2](src/core/garden_save_v2.gd) alone accesses the three [v2 files](PHASE_3.md#fresh-save-boundary).
When both generations are absent, F5 immediately saves the starter model. A failed
first write leaves the five-second and close retries active. A missing, malformed
or unreadable primary can open from backup. A newer primary or damage without a
usable fallback leaves the session unsaved with a visible warning.
New Garden writes the current state and then the replacement. Only after both succeed
does it disconnect the old signals, clear the view caches and install a new clock.
The former garden is the rotating backup until the next successful save.

[GardenChronicle](src/core/garden_chronicle.gd) records accepted actions and firsts
inside the model. The optional v2 record stores up to 25 keys and separate first-time
flags. Queued origins and source IDs live only until the next presentation.
After the renderer resolves attachments, the clearing sends each moment to pointer
feedback and emits `audio_cue(AudioCueEvent)` with its category and local position.
Restoration never replays an effect. No sound assets or global bus are required.

Pine planting and renewal wait for Storm and Lightning. A previously planted
pine keeps its 32 px footprint. Its trunk blocks walking. On each topology rebuild the graph combines mature planted pines with fixed
conifer centres for needle habitat and passive component queries. No current flows
through a pine. The graph belongs to one model, including during staged validation.

<details>
<summary>Historical v1 fixture and module reference (sections 4–10)</summary>

### Scene tree of tests/legacy/clearing_v1.tscn

```
Clearing          Node2D, tests/legacy/clearing_v1.gd (LegacyGardenClearing): composition root
├ WalkingSeeds    seeds/walking_seeds.gd (WalkingSeeds): walking seeds, rings, altars
├ Lanternwings    creatures/lanternwings.gd (CreatureRoster): moths, cocoons, Drizzelknots
├ SeedStore       where delivered seeds walk to
├ LightWeb        light/light_web.gd (LightWeb); children GroveGround (moss), Hint (sigil_hint.gdshader)
├ Fairy           CharacterBody2D, player/fairy.gd (Fairy): the player avatar
├ Tree            instance of tree.tscn; FlowerSeed, Sapling: starting pickups (garden/seed.gd)
├ Pond            Area2D; WaterShape (CollisionPolygon2D) is the only water
│ ├ ForestLake    pond/forest_lake.gd: woodland shore, light rays, deer, bird
│ └ PondLife      pond/pond_life.gd (PondLife): awake pond, sky mirror, fish, lilies
├ Weather         sky/weather.gd (Weather): storms, rain, lightning
└ Interface       CanvasLayer: PlantingPanel (Buttons, Actions, Hint, Message), NewGarden*
```
Added at runtime as children of Clearing: plants (`plant.tscn`, `moonbell.tscn`,
`woodland_flower.tscn`), trees (`tree.tscn`, `pine.tscn`), pickups (`pickup.tscn`), seed rings,
Drizzelknots, PlantingPreview, Ending, ReachRipple; a "Book" button in Actions.

## 4. Module map

| Folder | Script (`class_name`): job |
|---|---|
| core | `tests/legacy/clearing_v1.gd` (LegacyGardenClearing): builds and owns everything, input queue, save timer. `garden_events.gd`: wires all signals once. `garden_messages.gd` (GardenMessages): only status-line writer. `player_focus.gd` (PlayerFocus, abstract) and `fairy_focus.gd` (FairyFocus): "where is the player". `world_query.gd` (WorldQuery): water, free ground, shade, awake trees, groves |
| garden | `plant_growth.gd`: `Lifecycle` records, growing, ripening, seed drops. `gardening.gd`: plant and remove. `garden_rewards.gd`: dew, waking trees, sigil gifts, altar answers. `garden_pickups.gd`: create, place, collect pickups. `garden_inventory.gd` (GardenInventory): counts, inventory save keys. `plant.gd` (SacredPlant): one flower. `seed.gd` (ResourcePickup): one pickup, `ResourceType` enum. `planting_preview.gd`: ghost under the mouse |
| light | `light_member.gd` (LightMember): position, light colour, sky warmth and charge shared by SacredPlant and SeedRing. `light_web.gd` (LightWeb): thread graph, sigils, signals, public API. Helpers get the web passed in: `pond_ring.gd` (PondRing): ring search and growth; `light_flow.gd` (LightFlow): charge, water, warmth; `light_web_art.gd` (LightWebArt): all drawing; `light_web_save.gd` (LightWebSave): capture, restore, grove-history check |
| trees | `tree.gd` (SanctuaryTree): one tree or pine. `tree_shape.gd`: artwork from grove facts, shadows, eyes, bat. `tree_groves.gd` (TreeGroves): cached grove membership. `undergrowth.gd` (Undergrowth): ferns, lilies, vines. `pine_ground.gd`: berries, mushrooms. `grove_ground.gd` (GroveGround): moss inside light patterns |
| pond | `pond_life.gd` (PondLife). `forest_lake.gd`: woodland shore. `forest_lake_frame.gd`: low shore form of a tree. `forest_critters.gd`: frog and fish antics |
| creatures | `lanternwings.gd` (CreatureRoster): roster and moth movement. `lanternwing.gd`, `cocoon.gd`: data and drawing. `drizzelknot.gd`: storm creature, roams itself. `drizzelknot_controller.gd`, `flock_rest.gd`: helpers of the roster. `wing_pattern.gd`: wing art (Clifford attractor) |
| seeds | `walking_seeds.gd` (WalkingSeeds): coordinator. `walker.gd`: one walker's states. `seed_paths.gd`: A* grid. `seed_ring.gd`: ring / altar / nexus node |
| sky, ui | `weather.gd` (Weather). `garden_interface.gd`: buttons, counts. `garden_observer.gd`: Observe text. `next_hint.gd`: hint text. `ending.gd`: book, postcard. `reach_ripple.gd` |
| save, player | `garden_save.gd` (GardenSave): validate, file IO. `garden_capture.gd`: write. `garden_restore.gd` (GardenRestore): read. `fairy.gd` (Fairy): arrow-key movement |

Two meanings of "grove": a **tree grove** (TreeGroves: mature trees in each other's shade) and
a **light pattern** (`LightWeb.LightLoop`: a sigil or the pond ring, mossed by GroveGround).

## 5. Legacy composition root (LegacyGardenClearing)

| Field | Meaning |
|---|---|
| `messages`, `focus` (FairyFocus as PlayerFocus), `query` (WorldQuery) | services, built in field initialisers |
| `inventory`, `seeds_walk`, `reach_widened`, `planting_reach` | public state |
| `_growth`, `_gardening`, `_rewards`, `_interface`, `_pickups`, `_events` | RefCounted helpers holding `world` (the clearing) |
| `_web`, `_lanternwings`, `_walking_seeds`, `_weather`, `_pond_life`, `_seed_store`, `_message` | scene nodes (`@onready`) |
| `_lifecycles`, `_placements`, `_pending_rewards`, `_pending_clicks`, `_rng`; `_preview`, `_ending` | shared state; child nodes added in `_ready` |

Public methods: `capture_garden()`, `restore_garden(garden)`, `widen_reach()`. Clicks are queued in
`_unhandled_input` and handled in `_physics_process` (`_try_plant`). Saving runs every
`SAVE_INTERVAL` (5 s) and on window close, only when the clearing is the current scene.
`focus` is injected into each SanctuaryTree child (`child_entered_tree`), LightWeb and ReachRipple.

Rules:
- Helpers use services (`world.messages`, `world.focus`, `world.query`), not raw nodes.
- Leaf nodes get services injected, or call `WorldQuery.of(self)`. It works for direct
  children of a clearing; other nodes get a detached query (no water, no groves).
- No `get_parent().get(...)` reflection. Nothing but PlayerFocus reads the fairy. Nothing but
  GardenMessages writes the status line. WorldQuery is the only water geometry.
- Exceptions still in the code: section 12.

## 6. Contracts

- **PlayerFocus**: `is_valid()`, `position()`, `reaches(spot)`, `reach()`,
  `excluded_bodies() -> Array[RID]`, `is_collector(body)`, `save_point() -> Variant`,
  `restore_save_point(point)`. Callers keep their offsets (`(0,-40)` gathering, `(-60,10)` dawdle).
- **WorldQuery**: `var pond`; `static of(node)`; `is_water(spot)`, `crosses_water(a, b)`,
  `is_clear(spot, radius, block_player)` (physics only; plant spacing is `LegacyGardenClearing._is_clear`);
  `shade_trees()`, `shading_trees(spot)`, `is_shaded(spot)`, `tree_reaches(tree, spot)`;
  `awake_trees()` (this clearing), `awake_trees_anywhere()`; `groves() -> TreeGroves`; `pond_influence()`.
- **GardenMessages**: `say(text)`, `keep_visible()`, `advance(delta)`; `SHOW_TIME` 8 s.
- **CreatureRoster**: signals `cocoon_spun`, `storm_hatched`. `clearing`; untyped arrays `moths`,
  `cocoons`, `storms`. `add_moth(spot, home, wings, carrying)`, `add_cocoon(tree, wings, ripe)`,
  `add_storm(spot, parents)` (child of the clearing), `cocoon_on(tree)`, `waking_cocoon()`,
  `storm_started()`, `wake(cocoon)`, `release(tree)`, `removable_at(spot)`,
  `release_creature(c) -> String`, `describe_at(spot)`.
- **LightWeb**: signals `thread_formed(flower)`, `sigil_formed(flowers, center)`,
  `pond_encircled(members)`, `pond_ring_removed`, `pond_light_changed(warmth)`. State `pond`, `focus`,
  `threads`, `loops`, `pond_is_encircled`, `rain`. Methods `expect_flower`, `add_flower`,
  `remove_flower` (auto on `tree_exiting`), `replace_with_nexus`, `remove_nexus`, `grown_flowers()`,
  `neighbours_of` (flowers), `linked_members` (all endpoints), `is_in_sigil`, `is_settled`, `completes_triangle`, `hint_is_active`,
  `spread_charge`, `spread_water`, `pond_warmth`, `capture(plants, rings)`, `restore(plants, saved)`,
  `static make_mote_texture()`. Inner classes `LightThread`, `LightLoop` (`members`, `is_sigil`, `path`...).
- **WalkingSeeds**: signals `delivered(pickup)`, `ring_formed(ring)`, `gods_answered(ring)`,
  `altar_spacing_blocked(flower)`. Main methods `start(pickup)`, `startle(strike, ring, radius)`,
  `free_walkers_near`, `storm_passed`, `rings()`, `altar_at`, `ring_of`, `add_ring`, `dismantle`.
- **TreeGroves**: `static of(clearing)` (cached as meta `tree_groves`), `static depth_for(size)`,
  `info(tree)` → `grove_size, rank, neighbours, push, elder, older_pines, openness, shelter`.
  Rebuilds only when the signature of mature trees (id, position, shade radius) changes.
- **Weather** signals: `storm_gathering`, `storm_started`, `storm_ended`, `lightning_struck(tree)`,
  `ring_struck(ring)`, `cocoon_struck(cocoon)`.

## 7. Events (`core/garden_events.gd`, `connect_signals`)

| Signal | Handler |
|---|---|
| `LightWeb.thread_formed` | message |
| `LightWeb.sigil_formed` | `GardenRewards.sigil_formed` |
| `LightWeb.pond_encircled` / `pond_ring_removed` | wake PondLife and walking seeds / `PondLife.sleep` |
| `LightWeb.pond_light_changed` | PondLife warmth, message |
| `WalkingSeeds.delivered` | `_on_walking_seed_delivered` → quiet collect |
| `WalkingSeeds.ring_formed`, `altar_spacing_blocked` | message |
| `WalkingSeeds.gods_answered` | `GardenRewards.ring_answered` |
| `Weather.storm_gathering` | message |
| `Weather.storm_started` | message; `CreatureRoster.storm_started` |
| `Weather.lightning_struck` | `_on_lightning_struck`: startle seeds, pine reveal, message |
| `Weather.storm_ended` | `WalkingSeeds.storm_passed`; `GardenRewards.gather_dew` |
| `Weather.ring_struck` / `cocoon_struck` | `GardenRewards.ring_struck` / `CreatureRoster.wake` |
| `CreatureRoster.cocoon_spun` | message |
| `CreatureRoster.storm_hatched` | message; after `ENDING_DELAY` (11 s) `Ending.show_moment` |

Also set there: `web.pond`, `query.pond`, `web.focus`, `pond_life.web`, `walking_seeds.clearing/store`,
`lanternwings.clearing`, `weather.lanternwings`. In the legacy fixture, buttons → `_on_*_pressed`,
pickups' `fairy_entered_pickup` → `_on_seed_fairy_entered_pickup` (GardenPickups connects new ones).
Polled each physics frame, not signalled: `weather.cloud_cover()` and `weather.rain`.

## 8. Groups

| Group | Added by | Read by (F = filtered to this clearing) |
|---|---|---|
| `garden_trees` | `SanctuaryTree._ready` | `forest_lake.gd` (F), `flock_rest.gd` (F, mature only) |
| `shade_trees` | mature tree `_ready`; PlantGrowth on maturity | WorldQuery shade methods (not F) |
| `awake_trees` | `SanctuaryTree.awaken` | `WorldQuery.awake_trees` (F); `awake_trees_anywhere` in LightFlow and `storm_started` (not F); `weather.gd` (not F) |
| `seed_rings` | `seed_ring.gd` `_ready` | `WalkingSeeds.rings` (F); `weather.gd` (not F) |
| `resource_pickups` | `seed.gd` `_ready` | capture, rewards, `PlantGrowth._has_plenty` (F); `GardenPickups.position_is_clear` (not F) |

Groups are per SceneTree. Tests put several clearings in one tree, so "not F" readers see the
other clearings' nodes. Route new reads through WorldQuery.

## 9. Save format (`user://garden.json` + `.backup`, `GardenSave.VERSION` = 1)

| Key | Owner | Required |
|---|---|---|
| `version`; `plants`, `pickups`, `pending_gifts` | GardenSave; GardenCapture (`_lifecycles`, pickups, `_pending_rewards`) | yes |
| `fairy` | `focus.save_point()` / `restore_save_point` | **yes** (today) |
| `flower_seeds`, `tree_saplings`, `moonbell_seeds`, `twilight_dew` / `woodland_seeds`, `pine_saplings`, `fulgurites` | GardenInventory | yes / optional |
| `knows_moonbells`, `knows_dew` / `knows_woodland`, `knows_pine` | button visibility | yes / optional |
| `pine_revealed`, `seeds_walk`, `wide_reach`, `book`, `moon_phase` | clearing, Ending, PondLife | optional |
| `web` (`threads`, `loops`, `echoes`, `nexus_ring`) | LightWeb via LightWebSave | yes (`echoes` and `nexus_ring` optional) |
| `rings`; `lanternwings`, `cocoons`, `storms` | WalkingSeeds; CreatureRoster arrays | optional |
| `mothmen` | legacy, read only, loads as a Drizzelknot | optional |

GardenSave reads the staged file through the usual validator before rotating saves.
A first strike can hold a gift while its answer is pending at strength zero.
LightWeb keeps the latest 128 formation echoes. Older, longer histories load with that limit.

Restore rings before restoring the web. Optional `web.nexus_ring` indexes a detached,
open gateway in `rings`. Only inside the web, the slot after the last plant then
identifies that gateway in threads, pond loops and moss history. Sigils accept
only living flowers. Legacy gateways without that key keep their original echoes.
`LightWeb.replace_with_nexus` transfers edges and pond membership before the flower
leaves the scene. Dismantling cuts inherited links before the next save.

Plants are referenced by index into `plants`. Per-plant optional extras include
`woodland_progress`, `moth_rest_left`, `walking_charm`, `scene_name`, `undergrowth`, `pine_ground`.
For v1 optional keys, GardenCapture writes, GardenRestore supplies a default and
`GardenSave._optional(garden, key, check)` validates. Phase 3 starts fresh.
See the [save boundary](PHASE_3.md#fresh-save-boundary).

## 10. Test-visible internals (frozen: rename only together with the tests)

| Owner | Names |
|---|---|
| Clearing | `_try_plant`, `_try_remove_plant`, `_try_use_dew`, `_observe`, `_advance_lifecycles`, `_advance_woodland_seed`, `_register_plant`, `_ripen_seed`, `_create_pickup`, `_try_spawn_pickup`, `_is_clear`, `_is_saving`, `_save_path`, `_open_garden`, `_lifecycles`, `_placements`, `_pending_rewards`, `_pending_clicks`, `_selected_resource`, `_pine_revealed`, `_message`, `_ending`, `_web`, `_lanternwings`, `_walking_seeds`, `_pond_life`, `_weather`, `_rewards`, `_gardening`, `_seed_store`, `_fulgurite_count`, `_dew_button`, `_moonbell_button`, `_pine_button`, `_woodland_button`, `_on_seed_fairy_entered_pickup`, `_on_lightning_struck`, `_on_walking_seed_delivered`, `_on_new_garden_confirmed`, `_on_observe_button_pressed`, `_on_remove_button_pressed`, `_on_woodland_button_pressed` |
| LightWeb | `_crosses_water`, `_formation_echoes`, `_valid_grove_history`, `_update_company`, `_ground`, `_time` |
| Creatures | roster `_flock` (`_halo`), `_clouds`, `_wants`; Drizzelknot `_whim`, `_dawdle_left`, `_zap_wait`, `_rainbow`, `_bolt`, `_bolt_left` |
| WalkingSeeds | `_walkers`, `_gatherings`, `_paths`, `_hideouts`, `_ring_members`, `_arrive_at_flower` |
| Pond | ForestLake `_near_trees`, `_ray_tree`, `_floor`, `_critters`, `_amount`, `_overlaps_water`, `_deer_visibility`, `_bird_visibility`, `_wildlife_strength`, `_time`; critters `_antic`, `_frog_present`, `_wait`, `_was_active`; frame `_art_placement`; PondLife `_lilies`, `_lily_scales` |
| Weather | `_strike`, `_start_phase`, `_phase_left`, `_strike_left`, `_bolt` |
| Plant, trees | `_stem`, `_flower`, `_charged_form`, `_company_scale`, `_borrowed_color`, `_shown_charge`; tree `_shape`, `_is_filling`, `_lake_frame`; TreeShape `_depth`, `_grove_size`, `_neighbour_count`, `_next_texture`, `_eyes`, `_bat`, `_ground`; GroveGround `_tufts`; PineGround `_sprouts`, `_connected`, `_web`, `_amount`; pickup `_on_body_entered` |
| Paths | `res://tests/legacy/clearing_v1.tscn`, `plant.tscn`, `tree.tscn`, `pine.tscn`, `seeds/seed_ring.gd`, `seeds/walker.gd`, `creatures/wing_pattern.gd`, `trees/tree_shape.gd`; node `Fairy` / `world.fairy` |

</details>

## 11. Phase 3 slice contracts

**Shared by F5 and F6 since 3C.2.** [GardenModel](src/core/garden_model.gd)
owns transfers, planting, tending and discoveries. [GardenGround](src/core/garden_ground.gd)
checks a footprint against bounds and the supplied pond polygon. The model checks
other roots. [GardenSnapshot](src/core/garden_snapshot.gd) reuses those rules to
validate v2 data in memory. [TraitVector](src/circuit/trait_vector.gd) records
provenance separately from charge. See the [review](PHASE_3.md) for the work order.

A preview holds IDs and short-lived tokens for ownership and transfer destinations.
Changing hands replaces the ownership token, even on a return trip. Charging keeps
it valid. Planting reads the current material, retires the source and registers the
same ID as a rooted owner before emitting a result. The source names its sole owner.
The parent's ordinary place holds a non-owning ID. Spending a walker-held seed
looks up that parent once, releases the place and includes the parent in the result.
No listener needs to complete the transaction.

The [tending commands](tests/garden_tending_test.gd) use the same boundary.
Awakening checks the original bead and the chosen mature sleeping broadleaf,
then consumes the bead and activates the relay in one call. Transplant updates
the existing record after testing the footprint against every other root.
Losing water contact clears partial condensation. A physical bead stays attached.
Both operations replace the root token so a competing edit or transfer to the
old destination fails even after a round trip. Growth and charge leave tokens alone.

Compost captures the root token and a map of attached source IDs to ownership
tokens, plus whether a climbing vine would be lost. The guide marks that root
and names each loss. A first vine or a change of attachment ownership requires
review and a new confirmation. The model compares the map again before erasing
the root, its owner registration and those sources. A walker owns its own seed.
All three edits invalidate the graph before one synchronous publication.

[PlantLifecycle](src/flora/plant_lifecycle.gd) tracks light steps on each plant.
`GardenModel.advance_step()` asks [GardenStep](src/core/garden_step.gd) for a proposal.
Like a Java transaction's write set, it holds the new values until all required
IDs fit. A refusal leaves even a walker between corners at its last committed
position. The proposal advances lifecycles in planting order, then
checks the two starter lineages against actual plants and sources. A newly
mature flower joins the circuit on the next step. A red that finishes growing
can already bear the first moonbell bud. For that step the model checks the
new root with `CircuitGraph.contact_at`. Established roots use cached contacts.
Both rooting and restore insert plants in planting order, so the first eligible
red wins even when several reach maturity together.

[CircuitGraph](src/circuit/circuit_graph.gd) derives stationary links and shore
contacts from garden geometry. Rooting and maturity invalidate the local cache.
[CircuitSolver](src/circuit/circuit_solver.gd) reads previous storage in graph
order. Each donor shares charge across links, ground and visiting seeds.
Each receiver limits receipts to its previous free capacity. Light arrives
last. The frame tracks charge, signed transfers, discharge, mobile receipts,
light input and spill. Only actual discharge contributes to condensation
at a vacant contact. Each unit gives one unit of progress in ordinary weather
and 1.5 under nacreous clouds. Darkness still permits flow. The extra yield
does not change charge, the 1.5 bead threshold or the one-bead limit.

Each successful 4 Hz step advances the bank weather clock. A four-minute cycle
ends in 32 seconds of twilight. Hash the saved weather seed (default 55) and
cycle number for one 10% chance throughout that cycle. A winning cycle gives
nacreous clouds at twilight, or during a supplied cool mist when a connected
mature red and moonbell each hold at least 0.75 at the start of the step.
Preflight weather alongside the circuit and reserve any extra bead IDs before
commit. Keep the seed, tick, active flag and first atmospheric discovery in v2.
Older gardens start at tick zero. BankWater sets `u_nacreous_strength` on the
existing sky shader. No rendered colour, hover or visibility controls the gate.

**Dense transfer stability.** A conserved total can coexist with an oscillating
voltage. At graph rebuild, let `d` be a site's link count, `m` the mean degree
of its neighbours and `g` its discharge rate (1/4 at a contact, zero elsewhere).
Each linked site permits `(1.75 - g) / (d + m)`. Cache the smaller endpoint
limit and cap it by link type in both directions. Flower pairs use 1/8,
flower to tree links use 3/16 and tree pairs use 1/4. Isolated sites skip
division. The same solver applies its existing donor and receiver budgets.
A dry, unlit [three-hop chain](tests/garden_circuit_test.gd) carries over
0.10 of one starting unit to the far flower in eight steps.

For the grounded weighted graph Laplacian `L`, let `D` be the diagonal
degree matrix of the linked sites. The absolute row sums of
`D⁻¹ L D` are at most `g + limit × (d + m) ≤ 1.75`. The symmetric
positive semidefinite `L` therefore has eigenvalues in [0, 1.75]. The step
`I - L` damps every nonconstant mode of a connected dry component, with
a margin of 0.25 from the alternating instability at 2. Donor and receiver
scaling only reduce effective edge weights and discharge for that step.
Light and spill follow separately. Test lit banks directly as well.

Before committing anything, the model checks that enough IDs remain for all
beads, ordinary offspring, recovery offers and the possible side bud due together.
It creates them in that order and rechecks moonbell viability before making
the bud. A growing plant or existing source counts. Dew and the side bud
each inherit the flower's traits and start uncharged with independent IDs.
Spending or transferring dew frees the contact and explicitly zeros the
donor's progress. A sprout can hold transferred material.

[WalkerSteering](src/fauna/walker_steering.gd) reads the proposed circuit frame.
An ordinary red seed considers reachable linked flowers with a rise of at
least 0.125. Score eligible destinations by potential with a 0.125 bonus for
a dry awake relay link. Planting order breaks ties. Without a reachable rise, a
saturated flower can release its own visitor within dry Broadleaf or pine
reach, or near three reachable land patches. A canopy pulse every 48 ticks
also reaches donors at 0.375 potential or above. The flower pays the
usual receipts starting next step. Until arrival the threshold
is 0.0625 above the original departure potential. [WalkerNavigation](src/fauna/walker_navigation.gd)
checks the whole 8 px disc against bounds, pond edges and broadleaf trunks.
Direct paths skip the grid. Obstructed paths use a local A* grid with swept
edges, endpoint connections and shortcuts. Only changes to trunks invalidate
the grid. Walking changes neither stationary links nor contacts.

[WalkerState](src/fauna/walker_state.gd) carries position, activity and route progress.
Like a detached Java value object, the copy returned by `walker_by_id(owner_id)`
can be changed without moving the seed. The first departure replaces its ownership
token. Further steps keep that token, including after a target disappears.
Planting, weaving or return releases the automatic owner. A manually
registered walker remains reusable. The illustrated bank enables automatic departures.

Only unmatched seeds already at a flower enter the solver. They request the
positive potential difference divided by 16. The solver orders requests by
seed ID and applies the same donor factor to them, links and discharge.
The donor pays the actual increase in storage. The first receipt can occur
one step after arrival.

Think of the charge check as a guard in a Java state machine. A visitor with
`Q >= 0.0625` and `Q / 0.25 >= V_flower - 0.01` can finish even at a dim
flower. Check before taking another payment and after a receipt to prevent
immediate departure. Arrival and the last payment earn no rest. The first
credited light step stores the qualifying voltage in `departure_potential`.
Positive rest holds that decision as the donor brightens. The seed draws
nothing further and retains its actual charge. Losing the site or reducing
the charge clears rest. Darkness pauses rest and weaving.

[WalkerSettling](src/fauna/walker_settling.gd) samples a 6 px grid around
the arrival flower after eight full light steps. Check a 12 px dry footprint,
a swept walker path and 24 px between physical centres. Search within
48 px first, then expand by 24 px at a time up to 144 px. Outside canopy
reach, prefer spots with fewer than three earlier patches or reservations
within 64 px. Expand until one is available. Penalize each neighbour from
the third onward by ten points and each additional band by one. Shore
contact still ranks ahead of link strength at equal density and distance.
Within 160 dry pixels prefer the nearest awake Broadleaf, then a fixed or
mature saved pine. Compare sheltered candidates across bands. Count earlier
claims within 80 px using the 64 px spatial hash. Low cover costs 48 points,
focal centres and current reservations 96. Add five per outer band and one
per full 6 px of trunk distance. Shore wins an otherwise equal cost. Keep a
dry fallback if all sheltered routes fail. Variation breaks ties in band
and row order. A pulled visitor or one going beyond 48 px walks 6 px per
light step toward the reserved point. Recheck before moving. A blocked seed
keeps its charge, full rest and planting token and retries in light.

With eight nearby patches, sample twelve directions from each connected
land colony. Flood through dry links shorter than 112 px from the local bed.
Try a 42 px offshoot or an 88 px frontier step using seed variation, favouring
open soil and needle beds inside the woodland floor. Snap to the donor grid.
Recheck swept corners around water and trunks on every step and in the hover
preview. A full bank can accept a new shoot at an existing root without a new
physical centre. Store its host ID and validate it against earlier land roots.
Long trips require a connected bed on restore.

`GardenStep` reserves patches in seed ID order. Player planting, pond return and
autonomous weaving use `_consume_source` to release the walker and the parent's
ordinary place once. Only deliberate planting allocates a planting order.
Think of a Java sealed hierarchy with separate Plant and Cluster records.
Both retain material ID, traits, variation and charge. A Cluster has a habitat
and permanent position but no lifecycle, ownership, circuit site or seed slot.
It cannot prevent starter recovery. The guide closes a stale preview when
the walker weaves. Date the brief root trail from the weave, including any
pending clock time, so draining a backlog skips expired trails.

[Botany](src/flora/botany.gd) resolves the dry weave position in priority order.
Shore contact wins, followed by dry awake shade, conifer proximity and open meadow.
The two fixed pine margins and awake broadleaves use 160 px of dry root reach.
Revisions 2 through 6 share an independently hashed `matrix_kind` for v2 replay. The
renderer uses the habitat directly for the wash. Only eligible focal plants
compete for the visible species. Filter by gate, seed charge and spacing, then
map the revision, variation and floored garden coordinates into cumulative
integer weights in table order. Revisions 3 through 6 give undiscovered species
a 1.5× boost. Revisions 4 through 6 keep the revision 3 hash salt. When focal neighbours
are present within 120 px, multiply weights by eight for missing growth forms,
two for a single representative and one for more common forms.
Most Uncommon weights range from 0.55 to 0.70, Rare from 0.28 to 0.38. Cranberry
has weight 0.60 in both marsh and needle beds. Revision 5 adds blueberry
(0.55) to needle beds and hellebore (0.35) to broadleaf shade. With a nonempty
Book, these two habitats use half-hundredths to keep the bonus exact.
Revision 6 uses the same precision in meadows and sets violet thistle to
0.35 while keeping its Uncommon tier. Revisions 3–5 replay its 0.60 weight.
An empty pool leaves anonymous `carpet`
with the same wash. One patch owns the ID, traits, charge and age. Only
the focal species can add a botanical discovery.
[GardenSanctuary](src/core/garden_sanctuary.gd) checks live meadow patches
after the circuit, vines and walker weaves commit. Both woodland ivy sprays
share the broadleaf base. Young ivy has one stable slot, older ivy has two.
Choose a plantable triangle first, then host order, slot and patch IDs.
Only deliberate planting can convert the sanctuary seed into a rose. Store
the historical ivy base for v2 validation after a transplant. Losing the host
retires the resident's live reference and chord while retaining the encounter.
The surface and [pond chase](src/reflection/reflection_proxy.gd) share artwork
and named limbs. Neither view owns a material or consumes a pearl.

The [blueprints](src/flora/botanical_blueprint.gd) publish layer, rarity and float
weight for inspection. The model reads only pure tables and domain records.

| Habitat | Forest-floor wash | Focal Mythic and weight | Additional conditions |
| --- | --- | --- | --- |
| Marsh | Sedge-teal `#3b5e54` | Bog-Lantern Iris 0.40 | Charge ≥ 0.70, pair, nearby pearl |
| Pond shallows | Marsh wash on dry bank | Ghost-Waterlily 0.40 | Charge ≥ 0.70, nearby pearl, valid pad and night, reflected night or nacreous clouds |
| Broadleaf shade | Moss-green `#38593d` | Nightrider 0.40 | Charge ≥ 0.75, pair, night or reflected night |
| Needle bed | Russet `#5c4938` | Ghost-Pipes 0.12 | Charge ≥ 0.65, connected sheltering pine |
| Meadow | Olive `#4c6b42` | No random Mythic | Violet thistle is uncommon at 0.35 |
| Trunk and boughs | Separate from ground | Variegated Porcelain Berry 0.45 | Host charge ≥ 0.65, age stage ≥ 3, at least two independent loops |

A read-only [SpawnContext](src/flora/spawn_context.gd) samples the strongest committed
site within dry reach, breaking ties by planting order. In shade use the component
of the first sheltering relay. A bough samples its own host. The pair requires
mature red and moonbell flowers in that same connected component. A mature
red shore contact there supplies reflected night. The model accepts independent
phase and cool mist inputs through `advance_step(full_light, night_phase, cool_mist)`.
PondBank passes the optional `night_phase` and `cool_mist` inputs through
GardenClock. Both default to false. Reflected night and twilight work without
either input. The bank supplies full light, while dark model steps pause weaving.
An attached physical dew source counts within 96 px of the dry weave point,
measured at the owning plant. The pearl stays available.

The graph indexes connected components on rebuild. A fixed pine taps the nearest
linked site within dry reach and cannot bridge components or conduct power.
Count independent cycles through a host by subtracting the number of connected
neighbour groups after host removal from its degree. Cache that count until the
next structural change. Once a tree qualifies, a single 45 to 100 draw competes
with leaving the extra bough bare. Keep the original climber in either case.

[GroundIndex](src/flora/botany.gd) stores committed patches in 64 × 64 px cells.
A 160 px query touches at most 36 cells. Keep 24 px between physical patches,
96 px between identical named patches,
80 px between focal colonies and 130 px between any two Rare or Mythic colonies.
Focal candidates need 62.5% of the 0.25 mobile capacity. Earlier weaves in the same
step count immediately. Each lily or arrowhead retains the dry approach and claims focal
spacing at a verified shallow anchor inside the polygon. Its wash stays on the bank.
Cache closed donor sites only after a search free of temporary reservations.
Structural edits and new roots clear cached misses. All spatial indexes rebuild on restore.

Only awake trees with a dry link gain connected age in light. Each step adds
1/4096 of a lifetime, boosted by 12.5% each for a second flower, a third
flower and a second flower kind. The increments are exact binary fractions.
Cap age at one. Full growth takes 12 min 25 s to 17 min 4 s. Preserve
existing fractional ages when reopening v2. Moss grows from the left root
flare. At one quarter choose the climber once from the tree's variation.
Two or more direct flowers and tree charge of at least 0.625 qualify for
porcelain berry or nightshade.
Otherwise use ivy or honeysuckle. Unfurl four overlapping, feathered sections behind the
hollow and scale the final hanging spray along a lower bough. Moving a tree retains its age and
species. Disconnection pauses growth. No charge is consumed.

[WalkerSnapshot](src/core/walker_snapshot.gd) validates the owner, seed reference,
activity, position, last site, destination, rest and departure potential. Automatic
owners retire after use. Only a moving seed stores its trip start and distance
walked. Rebuild the route and advance that distance once. Reject a mismatch
with the saved position. Trunk edits and destination moves replan from the
current position before publication. A trunk cannot cover a walker. Losing a
site clears the reference. Stranded seeds retain their positions and charge.

A stranded visitor with an empty site has no entry in the adjacency map.
On each step, seek the nearest reachable mature flower within 140 px.
Measure the 0.125 departure rise from bare soil at zero potential. Accept
a mature flower directly underfoot even in darkness. Resolve ties in
planting order and follow the same swept route at 6 px per step. Resume
charging or start a fresh rest only after arrival. Interrupted trips with a
surviving origin still use that site's neighbours and the old trip voltage.
The same rule repairs stranded visitors in existing v2 snapshots.

Light steps also count consecutive inactivity. A payment above 0.000001,
walking, rest progress or a successful weave breaks dormancy. Smaller payments
still count in the electrical budget. Charge and weave each have eight bright
steps. Pausing hides the pulse without refilling it. Blocked soil tucks the
walker immediately. After 128 dormant steps, retry regular movement or weaving.
Only the excess above four active seed carriers can start pond trips. Subtract
visitors already returning and weaves completing this step. Empty registrations
never count. Allocate available trips in seed ID order and keep the allowance
if routing fails. Route the dry disc to within 8.25 px,
trying alternative edge samples if blocked. A sealed walker stays plantable.
Trunk edits invalidate cached navigation and replan pond trips.

Save the nonzero pulse and dormant counters. A `to_pond` trip rebuilds
its route from the saved start and validates distance, position and clearance.
The seed remains the single source until arrival. Release it through
`_consume_source`, then emit `sublimated` after all commits. A bank-local
ripple and star fade over 1.8 seconds. No charge, dew or new plant results.

An older occupied v2 walker ID requires a living parent to locate the seed.
Empty registrations need no position. A weaving visitor stores its committed
position, full rest and grid target. Trunks can move between ticks, so the next
step checks the path again. Restore validates each cluster against the saved
habitat, variation, fixed shoreline, spacing, material ID and discoveries.
Positive rest must match the saved qualifying voltage. Store cluster ages
as 0–96 light steps. Validate the `colony` flag and chosen species in weave
order. Revision 3 adds the discovery count before the draw. Replay against that
prefix of the append-only Book to recover the original novelty weights. The frozen
revision 2 table retains the 110 and 160 px gaps. Revision 2 records both `matrix_kind` and focal `kind`, the historical
context including night, reflection and cloud facts, and the optional lily anchor.
Revision 1 preserves the original mixed draw, old rarity weights, combined night
flag and 22 px low-cover exception. Recompute the anchor from terrain and replay the filtered
draw using historical facts. Preserve both winning and losing bough trials
with their original coordinates, revision and context. Encode context charge
with the same exact double format as other stores. Reject unknown revisions,
invalid gates and mismatched choices. Unversioned colonies use the frozen
10E–10F modulo selector, retaining earlier Nightrider and ghost-pipe discoveries.
Check older `accent` records against a separate 52 px index, then
reselect at 110 px without losing IDs, charge, growth or prior discoveries.
Records from 10B and 10C lack either flag. Validate their old table
entries, then reselect with the new spacing and ground table. Retain earlier
discoveries in order and add newly visible kinds. Only registered flora enter
Book. Assume mature cover for 10B. Round its six vine lengths up to quarters.
Reuse 10C's normalized `vine_light` as connected age. Store `vine_kind` at
emergence, reconstructing older climbers by the former variation table.
Earlier v2 records open with empty undergrowth and zero vine progress.

The v2 dictionary keeps charge, condensation, vine progress and departure potential numeric.
For JSON text, `GardenSnapshot.to_json()` encodes each as `f64:` and 16 lowercase hex
digits for the little-endian double. Even full-precision decimal JSON can
shift a threshold by one representable value in Godot. Restore accepts both
forms, checks bounds and rejects credit on occupied or ineligible plants.
Graph edges, shoreline points and proposed frames are transient.

[PondBank](src/core/pond_bank.gd) is a pausable Node2D. Each instance builds its own
ground, model and [GardenClock](src/core/garden_clock.gd). Its Water polygon supplies
both the reflection mask and the garden-space vertices, using its local transform.
A test compares every vertex with the packed v1 fixture. F5 inherits the bank polygon directly.

`_process(delta)` passes active seconds to the clock. No physics queries are needed.
The clock commits up to eight `GardenModel.STEP_SECONDS` steps per frame. A hitch
leaves all remaining time pending. A tolerance of 0.1 ns handles floating-point
boundaries. Subtracting the full step carries any tiny shortfall forward. Invalid
deltas leave pending time unchanged. A refusal retains that step and stops scene
processing with an error. The clock can retry with zero additional time.
Only committed model state goes into v2. A fresh clock starts with no pending time.

The shared adapter publishes detached plant, source and walker values on startup,
accepted actions and batches of committed steps. [FloraRenderer](src/flora/flora_renderer.gd)
indexes local views by material ID. A seed becomes a sprout or cluster under that ID.
[GroundCarpet](src/flora/ground_carpet.gd) caches one forest-floor wash below
the water. Each dry patch contributes a tinted rectangle with a radius growing
from 4 to 88 px over 96 light steps. The [shader](src/flora/carpet.gdshader)
uses garden-space noise to break up the feathered edge. A single centre has
90% coverage in the cache. The bank scales the premultiplied result by 0.40,
giving a single centre 36% opacity and limiting dense overlaps to 40%.
Refresh the SubViewport once after each batch of changes. Hover, wind and
frame time leave the cache alone.

One Y-sorted group shares the UndergrowthWind material. For low cover,
[UndergrowthView](src/flora/undergrowth_view.gd) varies upright and arching
sprays by seed and position. Low cover within 68 px of a host adds a
younger group of shoots. Old bare washes and dry pad approaches participate
only in historical spacing checks. Only focal roots have contact shadows.
The saved matrix key stays intact.

[ClusterContext](src/flora/cluster_context.gd) samples nearby colonies, trees
and woodland margins on load, visible weaves and tree layout edits.
Within 140 px, nearby colonies compress the facing side, raise sheltered
shoots and displace the crown into gaps. Exposed shoots lean up to 8°
toward openings. A shared cool modulation and per-instance light keep the sprites
batched. The shader softens ink below 0.18 luminance toward forest charcoal.
Both low cover and focal colonies ease
from 20% to full size over 24 light steps and leave the CPU animation list at full size. A single
[vertex shader](src/flora/undergrowth.gdshader) per bank uses root position
and the bank's pausable clock to bend the tips. Toadstools and shadows
have zero wind response. Hover, wind and unfurling
preserve the root coordinates and the cached carpet.

A focal patch has two to four shoots generated once from its variation
seed. Base spacing is 18–34 px and relative scales range from 0.65 to 1.10.
Dry terrain can shift the group inland. Each root has a back tuft at Y − 2,
a shadow at Y − 1, the plant at Y and a front tuft at Y + 2. The shared
atlas and inherited UndergrowthWind material allow Godot to batch all four
sprites. The gallery and garden still share one species record. Every shoot
inspects the same patch. None becomes an independent seed or physical target.

In Java terms each [BotanicalBlueprint](src/flora/botanical_blueprint.gd) is a
shared Flyweight. All 38 dry species, the lily and the variegated berry have
transparent [atlas regions](src/flora/botanical_atlas.gd).
Think of it as a shared BufferedImage with a source rectangle per species.
The [painter](src/flora/botanical_painter.gd) also supports composing stem,
foliage and crown when a new blueprint lacks painted art. An unknown species
has no default drawing. Book uses the same illustrations. The six lotus
cups keep their existing poses.

Godot [retains drawing commands](https://docs.godotengine.org/en/stable/tutorials/2d/custom_drawing_in_2d.html).
Retention saves script work, but every stored shape still needs rendering.
One [atlas](https://docs.godotengine.org/en/stable/classes/class_atlastexture.html)
and material let Godot [batch](https://docs.godotengine.org/en/stable/tutorials/performance/gpu_optimization.html)
the textured quads while retaining individual hover and root sorting.

Godot sorts whole plants by root Y. Each root owns its attachments and glints
at the same Z. Use `source_anchor(id)` for garden coordinates. A face's local
position includes its lift and any gait offset. For coincident walkers, group
by the interpolated anchor for display only. This works like a Java map
from a point to a count and a visible visitor. Keep every seed in the ID
index so the wheel can select it and planting can consume exactly that one.

The [water surface](src/reflection/bank_water.gd)
projects tree proportions from the nearest bank and maps blooms separately.
The model publishes a detached map of mature contacts to both flora and water.
A red contact anchors a night patch. Its bud adds a crescent until spent.
One [night-dew shader](src/flora/night_dew.gdshader) shapes the tear from
interpolated condensation divided by 1.5. Two cubic segments follow the contact
runner, stem and swaying leaf. A turned leaf and its preview use the same edge
correction. At commitment the partial sprite hides and the actual attachment
uses the same shader at full progress. All three effects can be reconstructed after a skipped frame.

[BroadleafContext](src/flora/broadleaf_context.gd) takes detached facts and returns
a read-only pose containing only values. A tree with no earlier neighbour within
140 px keeps full scale. The nearest earlier tree sets the younger one's scale
(0.72–0.88) and planting order breaks distance ties. Roots spread within 55 px
of water. A separate terrain sample behind the trunk lets low crowns frame the
pond while side trees keep their height. The renderer compares tree IDs, positions,
planting order and variation seeds at publication. Only a changed layout rebuilds
poses. Growth, maturity, blinking and charge leave them intact. Future grove
facts can replace this local neighbour calculation without changing the views.

`step_fraction()` excludes whole steps. Interpolate motion, growth, charge and dew only between
adjacent committed values. A batch of several steps, a remaining backlog or an
accepted action sets both endpoints to the latest state. This skips intermediate
pictures during catch-up without losing time or rewinding. Blinks, sway and
water use a separate pausable clock local to the bank. Static atmosphere is
baked into the [woodland art](tools/art/README.md).

The ground, shallow shelf and reeds each draw once into a bank-local
`SubViewport`. Think of drawing an expensive Java2D background into a
`BufferedImage` and reusing it in `paintComponent`. Godot retains drawing
commands between redraws but replaying thousands of moss strokes still costs
time every frame. Separate textures preserve the order of live sky, clipped
shelf, reflection and foreground reeds. The two transparent layers use
premultiplied alpha. All three ignore input. The shelf is centred in a
512 × 256 texture around Water's local origin. The other layers use the bank
bounds. A future shoreline edit would need to repaint these fixed layers.

[WalkerView](src/flora/walker_view.gd) replaces the attached face under the same seed ID.
Like a Java Swing view painting from detached records, it can draw many frames without
advancing the model. The first frame snaps to the departed seed. For adjacent steps,
keep any corners crossed between the previous and current positions. Sample distance
along that path for root Y, the 15 px hit and the stride. A stationary pointer can meet
a moving seed. The body bobs independently. Only active charging and weaving
raise the arms and light the roots. Dormant eyes hold a small ember. The
pond approach shrinks the walker near its destination. Both use the same pick radius.

[BankInteraction](src/ui_guide/bank_interaction.gd) is a Control covering one bank.
Its GUI events are already local, like mouse events on a Java Swing component.
The [guide](src/ui_guide/field_guide.gd) shares that canvas. Its Move,
Compost and Book controls intercept presses. A hover card behaves like a
Swing tooltip with hit testing disabled. It follows the neutral pointer,
shows species, status and seed charge, and vanishes on exit. Check the
actual hovered control during presentation as well as on motion.
Flora supplies the unlifted attachment positions and silhouette hits. The
controller ranks candidates by intent and keeps the chosen ID across cosmetic
motion. A departed seed has no hit on the parent that remembers it. Shift reaches
through a crown before selection and targets the soil during placement.

Selection holds one command. Its token acts like an optimistic version
on the source or root. Update only the placement or awakening target. Changing
owners twice can leave the original ID and owner intact but invalidates the
command. Only a new deliberate selection can obtain a fresh token. During
`apply`, the controller keeps the command in a local variable while synchronous
listeners reconcile the new plant. A blocked placement restores the same command.
Hovering never writes a discovery. Exposed clusters are the last candidates
after all physical subjects. A click on a seed, bud, sapling, walker or
dew takes it up immediately. Escape or right-click cancels. Plant clicks,
successful plantings and offerings can record discoveries. Book unlocks on
the first botanical or atmospheric discovery and shows four entries per page. The view
owns page state. Model discovery order survives reload and compost.

`GardenModel.thread_segments()` projects committed flower edges in garden
coordinates during sync. Pass `true` for dry relay links. Pointer feedback reads
the detached pairs and interpolates `link_signals(roots)` in the same order.
Mean endpoint charge controls the quiet line. A glint travels with signed
accepted flow and fades at equilibrium. A graph rebuild clears old flow.
The signal is transient and never feeds the solver. [BankFeedback](src/ui_guide/pointer_feedback.gd)
reuses feathered Line2D strips and rings. [One particle buffer](src/ui_guide/feedback_particles.gd)
shares a quad across all glints, footsteps, stars and motes. Routes occupy
the last slots so leaving can hide them without erasing circuit pulses.
Reserve capacity on geometry changes and celebrations. Presentation updates
transforms, colours and the visible count.
`CircuitGraph.contact_at` predicts a valid flower ghost's shore reach. A transient
root after planting is cosmetic. No pointer action runs a simulation step.

Direct dew selection prepares an awakening command. Like a Java query
returning a detached list, `preview_relay` reads existing sites and returns
garden positions. It uses the same `CircuitGraph.root_can_link` as the solver's
graph. Hover can show future links without registering a site. Root hits use
the same feeder curves as the drawing. The activation wave is local to the view.
In neutral mode a click on another material replaces the pending command,
even across planting and awakening. Shift with a planting command still
targets soil beneath a material.

Two clearing-local counters survive reload. Planting order advances on first
rooting. The separate `grown/` sequence names new materials, including seeds
that might never take root. A seed's ID, variation and planting order serve
different purposes. The [v2 boundary](PHASE_3.md#fresh-save-boundary) records
their validation rules.

| Read first | Owns | Current code to consult while moving a feature |
|---|---|---|
| [core](src/core/CONTRACT.md) | Composition, clock, commands, saves, water queries | `core/`, `save/` |
| [circuit](src/circuit/CONTRACT.md) | Graph, energy, provenance, contact, resonance, harmony | `light/`, `sky/weather.gd`, `garden/garden_rewards.gd` |
| [flora](src/flora/CONTRACT.md) | Plants, physical sources, grove context and habitat | `garden/`, `trees/` |
| [fauna](src/fauna/CONTRACT.md) | Walkers, moths, visitors, steering and processions | `seeds/`, `creatures/`, `pond/forest_critters.gd` |
| [reflection](src/reflection/CONTRACT.md) | Water masks, reflected sky, proxies and divergence | `pond/` |
| [sovereign](src/sovereign/CONTRACT.md) | Cocoon, deity, breath and closing moment trigger | `creatures/`, `ui/ending.gd` |
| [ui_guide](src/ui_guide/CONTRACT.md) | Pointer, palette, previews, book and postcards | `ui/`, `garden/planting_preview.gd` |

For a local change, start with one contract, its model or adapter and its test.
Keep contracts under 50 lines. Migrate a working feature at a time, updating scene
paths, preloads, save ownership and tests together. Retire the old writer in the
same change. No blanket move or duplicate source of truth.

### Boundaries worth keeping

- Wire typed signals per clearing. This takes a little more setup than the
  global bus in the reference diagram. It keeps a storm in one garden from
  selecting a tree in another. Scope the candidate queries as well as events.
- Let circuit own trait math. Flora, fauna and stones carry the same small
  value. Copy it when taking an imprint. Shared mutable Godot Resources
  could otherwise rewrite a crystal when its donor changes.
- Keep a single authority for material ownership. A guide, walker and altar
  may refer to one seed by ID. Only its current owner can release it. Keep
  discoveries in saved state so hiding a button cannot revoke a discovery.
- Prefer small components with one job. A tree can register a circuit node,
  project a silhouette and use a grove context independently. A seed walking
  along the shore needs neither a tree component nor a new creature base class.

### One simulation step (target)

1. Core validates pending actions per clearing. Batch topology changes and
   rebuild affected graph and grove data only if dirty. Include maturity,
   structural mutation, planting, movement of rooted objects, removal and shoreline
   edits. Branch glow, a flying moth and a passing seed cannot rebuild the grove.
2. `CircuitSolver.step()` advances by 0.25 seconds. Pure GDScript Resource or
   RefCounted models read a stable snapshot and write the next. Keep transfer,
   leakage, ground and storage bounded. A source-free loop must never amplify
   itself. Keep local signals separate from the global harmony reading.
3. Flora and fauna evaluate the committed frame. Their structural changes enter
   the next batch. Avoid recursive simulation from signals. Core wires typed,
   clearing-scoped adapters. A component may register or render a node. Pure
   graph, trait and grove code cannot read scenes, groups or GPU state.
4. Renderers interpolate adjacent frames. Shaders handle vein glow, pulse,
   weather lighting and water. Generate and cache patterned textures at creation
   or a meaningful mutation. Copy read-only harmony data for future audio.
   Rendering offscreen or headless must produce the same gameplay transitions.

### Technical questions to prove with small tests

- Compare saved/reloaded outcomes and different render rates using a seeded
  history and stable update order. Keep a slow-changing four-value memory of
  forces separate from live charge. Use bounded chaotic maps for variation,
  with stable seeds and curated extremes. Avoid restarting the map each frame.
- Build one graph with two overlapping paths, a bridge and a disconnected
  branch. Every closed path must be eligible. Avoid listing all simple cycles,
  which can grow exponentially. Test a local phase model against these cases.
- Project a trunk from its bank contact using facing, perspective and a water
  mask. Keep sky and mapped stars in the base layer. Change only selected proxies
  as resonance rises. Compare a masked draw pass and a small SubViewport on
  the target laptop before choosing. Never simulate a second fox to draw its eyes.
- Profile a sparse clearing, a dense mixed grove, a strike and a full pond
  reflection in a rendered build. Record hardware, frame pacing, CPU and GPU
  costs, 4 Hz spikes, topology rebuild counts and texture cache growth. A 60 FPS
  target allows about 16.7 ms per frame. Headless tests cannot prove it.

## 12. Historical v1 boundaries and debts

Phase 1 kept the current validation, drawing and helper boundaries stable.
Preserve strict validation and the single signal wiring site while replacing a
feature. The Phase 3 plan supersedes the old freeze on inventory, pickups, player
focus and UI. The architecture map remains a description of the current code.

Known debts (verified in code):
- In `save/garden_capture.gd`, four discovery flags read button visibility.
- `TreeGroves.of()` still scans the mature trees to compute a signature on each
  lookup. Replace these checks with structural notifications when moving groves.
- Unfiltered group reads: `weather.gd` (`awake_trees`, `seed_rings`), `GardenPickups.position_is_clear`,
  WorldQuery shade methods; LightFlow and `storm_started` use `awake_trees_anywhere()` on purpose.
- `flock_rest.gd` (own `_in_grove`) and `forest_lake.gd` scan `garden_trees` instead of TreeGroves.
- `seed.gd` still checks `body is Fairy`; `PlayerFocus.is_collector` has no caller yet.
- Reflection and path lookups: `pine_ground.gd` finds `LightWeb` by name and reads `_flowers`;
  `tree_groves.gd` reads `clearing.get("_lifecycles")`; `drizzelknot_controller.gd` gets
  `Pond/ForestLake`; `forest_critters.gd` reads `forest._near_trees`; `garden_restore.gd` writes
  `PineGround._amount`; `walking_seeds.gd` scans `clearing.get_children()` for hideouts.
- Helpers and `ending.gd` reach clearing privates (`_web`, `_lanternwings`, `_gardening`...).
- `seed_ring.gd` has no `class_name` (preloaded as `SeedRing`); CreatureRoster arrays are untyped.
- `forest_lake_tree.gdshader` (root) is unreferenced: no path or uid reference anywhere.
- Button texts still say "near the fairy".
