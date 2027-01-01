# Core | Phase 3+ target

## Built in isolation through 3B Commit 10
- [PondBank](pond_bank.gd) owns terrain, model and [GardenClock](garden_clock.gd).
  Run up to eight steps per frame. Refusal retains time and stops the adapter.
  `pending_seconds()` includes backlog. `step_fraction()` interpolates adjacent states only.
- [GardenModel](garden_model.gd) takes [GardenGround](garden_ground.gd) with bounds and
  a pond polygon in garden coordinates. Without terrain only unrooted data can load.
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
  Reserve sprout footprints in seed ID order. Check planting orders separately from material IDs.
  `advance_step(full_light)` shares the planting transaction and emits no player action.
- The bank enables departures and passes detached `walker_by_id(owner_id)` values to flora.
  Departure replaces the token once. Walkers hold up to 0.25. Recovery offers keep zero traits and charge.
- `shore_contact(id)` gives a garden point or Vector2.INF. `shore_contacts()`
  returns a detached map of all current contacts keyed by plant ID.
- `thread_segments()` copies flower endpoint pairs. Pass `true` for dry relay links.
- [Tending](../../tests/garden_tending_test.gd) replaces root tokens on moves and awakening.
  `aim_awakening` keeps the bead token. `preview_relay` returns dry neighbours for `plan_awakening`.
  `plan_transplant` preserves identity and attachments. Preview flags unfinished dew lost inland.
  `plan_compost` requires confirmation and identical ownership of all attached sources.
- [GardenSnapshot](garden_snapshot.gd) saves lifecycle, roles, order, counters, wakefulness,
  charge, condensation and [walker motion and rest](walker_snapshot.gd). Use `to_json(model)` for
  exact electrical values. `restore(data, ground)` validates before publication.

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
