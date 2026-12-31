# Core | Phase 3+ target

## Built in isolation through 3B step 7
- [PondBank](pond_bank.gd) owns terrain, model and [GardenClock](garden_clock.gd).
  Run up to eight steps per frame. Refusal retains time and stops the adapter.
  `pending_seconds()` includes backlog. `step_fraction()` interpolates adjacent states only.
- [GardenModel](garden_model.gd) takes [GardenGround](garden_ground.gd) with bounds and
  a pond polygon in garden coordinates. Without terrain only unrooted data can load.
- Register stable IDs with `add_owner`, `add_plant` and `add_source`. Plants are owners.
  Each source has one owner. Material records carry kind, traits, charge and a 32-bit
  unsigned variation seed. `source_by_id` and `plant_by_id` return detached values.
- `plan_transfer(source_id, target_id)` and `plan_planting(source_id, position)` capture
  ownership tokens. Moving a seed or replacing a destination invalidates earlier plans.
  `set_source_charge` preserves the token. Update the planting position as the pointer moves.
- `preview` spends nothing. Discard to cancel. `apply` repeats validation and emits
  `action_resolved(result)` once after commitment or refusal. Planting preserves the
  material ID, traits, variation and current charge. Reject overflow instead of clipping.
- `discover`, `knows` and `discoveries` work independently of sources and UI.
- `add_plant` registers an established plant. `add_walker` registers an empty owner for
  one ordinary red seed. `add_starter_root` enables independent red and broadleaf recovery.
- `advance_step(full_light)` checks all IDs before committing [flow](../circuit/CONTRACT.md),
  dew, renewal, recovery and the first moonbell bud. On light steps, the first
  eligible red in planting order can bear a bud even as it matures. Recheck for
  any moonbell plant or source before creating it. Discoveries have no effect.
- `shore_contact(id)` gives a garden point or Vector2.INF. `shore_contacts()`
  returns a detached map of all current contacts keyed by plant ID.
- `thread_segments()` copies mature flower endpoint pairs for [the guide](../ui_guide/CONTRACT.md).
- [GardenSnapshot](garden_snapshot.gd) persists lifecycle, owner roles, planting order
  and `grown/` counters, wakefulness, charge and condensation. Use `to_json(model)`
  for exact electrical values. `restore(data, ground)` validates before publication.
- Live v1 still uses `core/clearing.gd`, `core/garden_events.gd` and `save/`.

## Target responsibilities
- Clearing-local commands, weather inputs, strike candidates, stable identity and saves.
- A scoped registry of components. Connect typed signals at the clearing, without global lookups.
- Validate a command against current state, apply it once, then publish the result.
- Validate references before binding components. Use the [fresh save boundary](../../PHASE_3.md).

## Target public data and operations
- `EntityId` identifies one saved object. Never persist a NodePath or engine instance ID.
- `GardenModel.Action` previews and commits return `ActionResult(accepted, reason, changed_ids)`.
- `WaterBody` supplies shoreline, containment and segment queries in garden coordinates.
  Begin with the current pond. Reflection receives a geometry snapshot.

## Target signals
- `garden_ready()` once after a successful restore, with rewards and ceremonies suppressed.
- `topology_changed(changed_ids)` after a structural edit, batched before the next tick.

## Invariants
- Use the same fixed step for the solver. Keep the remainder for rendering.
- Pass data across boundaries. Core wires adapters and never computes local circuit or grove rules.
- A failed action or save leaves the previous state usable. Never overwrite unknown versions.
- Test two simultaneous clearings, stale targets, cancellation and repeated restore.
