# Core | Phase 3+ target

## Built in isolation through 3B Commit 10G
- [PondBank](pond_bank.gd) owns terrain, model and [GardenClock](garden_clock.gd).
  Run up to eight steps per frame. Refusal retains time and stops the adapter.
  `pending_seconds()` includes backlog. `step_fraction()` interpolates adjacent states only.
- [GardenModel](garden_model.gd) takes [GardenGround](garden_ground.gd) with bounds and
  a pond polygon and optional conifer centres. Without terrain only unrooted data can load.
- Register stable IDs with `add_owner`, `add_plant` and `add_source`. Plants are owners.
  Each source has one owner. Material records carry kind, traits, charge and a 32-bit
  unsigned variation seed. `source_by_id` and `plant_by_id` return detached values.
- `plan_transfer(source_id, target_id)` and `plan_planting(source_id, position)` capture
  ownership tokens. Changing owners or replacing a destination invalidates earlier plans.
  `set_source_charge` preserves the token. Update the planting position as the pointer moves.
- `preview` spends nothing. Discard to cancel. `apply` repeats validation and emits
  `action_resolved(result)` once with acceptance, reason and changed IDs. Planting
  keeps ID, traits, variation and charge. Reject overflow instead of clipping.
- `discover`, `knows` and `discoveries` work independently of sources and UI.
- `add_plant` registers an established plant. `add_walker` registers an empty owner for
  one ordinary red seed. `add_starter_root` enables independent red and broadleaf recovery.
- [GardenStep](garden_step.gd) preflights flow, dew, growth, recovery, buds, walking and settling.
  Reserve patches by seed ID. Weaving shares the release path with planting, without allocating an order.
  `cluster_ids()` and detached `cluster_by_id(id)` expose terminal records. They never block a root.
  A 64 px spatial hash records earlier claims in weave order. Canopy settlement samples
  that index and the current step’s reservations across distance bands. Patch centres need 24 px,
  focal centres 80 px and Rare or Mythic pairs 130 px. Index floating pads at their
  actual water anchors and keep the dry approach reserved.
  `spawn_context(spot, night_phase)` samples the strongest dry site within 160 px,
  restricted to the sheltering component in shade. Resolve mature red and moonbell,
  reflected night and a real dew source within 96 px. A tree samples its own charge.
  `advance_step(full_light, night_phase, cool_mist)` accepts phase and mist separately
  from light. PondBank supplies optional night and mist inputs through GardenClock.
  One saved weather seed and cycle determine a 10% cloud chance.
  Apply it in the last 128 of 960 committed steps or to a cool, misty pair with
  ≥ 0.75 charge on both blooms. Preflight any accelerated dew before publication.
  Pond arrival spends the same seed and emits `sublimated(seed_id, shore)` after commit.
  Weaves respect colony and species distances. A weave without a focal species retains its ID, charge and habitat wash. Lit steps age linked trees.
- The bank enables departures and passes detached `walker_by_id(owner_id)` values to flora.
  Departure replaces the token once. Walkers hold up to 0.25. Recovery offers keep zero traits and charge.
- `preview_walk(source_id)` returns a detached [WalkPreview](../fauna/walk_preview.gd)
  for an ordinary seed eligible to depart or an occupied walker. Other IDs return null.
  Read `origin` and the remaining `route` through `target_position`. An empty route
  has an infinite target and a waiting reason. Only a flower has a `target_id`.
  Previewing writes no ownership, reservation, discovery or snapshot state.
- `shore_contact(id)` gives a garden point or Vector2.INF. `shore_contacts()`
  copies the current map by ID. `thread_segments(roots)` gives pairs, `link_signals(roots)` their mean charge and signed flow.
- [Tending](../../tests/garden_tending_test.gd) replaces root tokens on moves and awakening.
  `aim_awakening` keeps the bead token. `preview_relay` returns dry neighbours for `plan_awakening`.
  `plan_transplant` preserves identity and attachments. Preview flags unfinished dew lost inland.
  `plan_compost` requires confirmation and unchanged attachments, vine and berry status.
- [GardenSnapshot](garden_snapshot.gd) saves lifecycle, roles, order, counters, wakefulness,
  charge, condensation, [motion and weave targets](walker_snapshot.gd), patch ages, connected tree age, vine kind
  and ordered discoveries. Record the weather seed, tick and cloud state. Store the matrix
  kind, selector revision, discovery count from revision 3 onward, historical context, optional
  pad and first eligible bough trial, including misses. Validate in weave order with the
  correct table for each patch. Preserve modulo and mixed-pool outcomes on older patches.
  Revision 4 replays local growth forms and derives peripheral hosts. Validate
  shared roots against a previous physical centre and extended trips against
  connected beds. Exclude bare washes from new spacing checks.
  [Sanctuary](garden_sanctuary.gd) binds one physical offer after a daylight
  step. Pending and planted v2 records use the same material ID. Validate the
  historical triangle, one bloom, ivy slot and resident against the Book and
  Chronicle. Rebuild [harmony](../circuit/audio_harmony_state.gd) from the
  resting resident, with no new cue on reload.
  Use `to_json` for exact charge. `restore` validates before publication.

## Phase 3C Commit 1 · V2 disk persistence

- [GardenSaveV2](garden_save_v2.gd) is a synchronous, single-writer adapter.
  Call `GardenSaveV2.new().read(ground)` with the same fixed terrain used by the model.
  Only `PRIMARY` and `BACKUP` return a model. Distinguish `MISSING`, `INVALID`,
  `UNSUPPORTED` and `IO_ERROR` before deciding how to start a session.
- `write(model)` returns true only after publication. Flush and close the staged
  `GardenSnapshot.to_json` bytes, read them back, check equality and restore against
  the model's terrain before rotating a valid primary. A failed stage changes
  neither committed file. Never promote a leftover temporary file on load.
- A missing, unreadable or invalid primary allows read-only recovery. The next successful
  write replaces the primary and keeps the recovered backup. A future schema
  or I/O error in either slot blocks writing, even on a fresh adapter.
- Only the three [v2 paths](../../PHASE_3.md#fresh-save-boundary) belong to this adapter.
  V1 lookup and migration are excluded.

## Phase 3C Commit 2 · Clearing

- [GardenClearing](garden_clearing.gd) extends PondBank and reads v2 before binding.
  Write the starter model immediately only when both generations are absent.
  Save every five active seconds and on close, even if the first write failed. Refuse New Garden if either
  the outgoing or replacement state fails to save. Reset all transient views on success.
- Preserve 3C.2 pine records and fixed woodland margins. Since 3C.3 pine planting,
  renewal and recovery wait for Storm and Lightning. Keep validation terrain immutable.
- [GardenChronicle](garden_chronicle.gd) stores 25 event keys and independent firsts.
  Attach it after restoring discoveries. The clearing consumes transient moments
  after view synchronization and emits `audio_cue(AudioCueEvent)` once per first.

## Target responsibilities
- Clearing-local commands, weather inputs, strike candidates, stable identity and saves.
- Connect typed signals at the clearing, without global lookups.
- Validate stable IDs and references before binding. See the [save boundary](../../PHASE_3.md).
- `WaterBody` supplies shoreline, containment and segment queries in garden coordinates.
- `garden_ready()` once after a successful restore, with rewards and ceremonies suppressed.
- `topology_changed(changed_ids)` after a structural edit, batched before the next tick.

## Invariants
- Use the same fixed step for the solver. Keep the remainder for rendering.
- Pass data across boundaries. Core wires adapters and never computes local circuit or grove rules.
- A failed action or save leaves the previous state usable. Never overwrite unknown versions.
- Test two simultaneous clearings, stale targets, cancellation and repeated restore.
