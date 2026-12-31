# Core | Phase 3+ target

## Built in isolation through 3B step 2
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
- `advance_step(full_light)` advances [flora](../flora/CONTRACT.md) by 0.25 s. It returns
  false before any change if the step would exhaust exact material IDs.
- [GardenSnapshot](garden_snapshot.gd) persists lifecycle, owner roles, planting order
  and separate planting and `grown/` ID counters. `restore(data, ground)` returns a
  new validated v2 model or null. No file I/O.
- Live v1 still uses `core/clearing.gd`, `core/garden_events.gd` and `save/`.

## Target responsibilities
- One clearing’s composition, input commands, stable entity identity and save boundary.
- Fixed simulation clock and per-clearing weather inputs, including local strike candidates.
- A scoped registry of components. Connect typed signals at the clearing, without global lookups.
- Validate a command against current state, apply it once, then publish the result.
- Start fresh in a separate save file. Validate references before binding components.
  See [Phase 3 review](../../PHASE_3.md) for the fresh save boundary.

## Target public data and operations
- `EntityId` identifies one saved object. Never persist a NodePath or engine instance ID.
- `GardenModel.Action` describes a transfer or planting intent.
- `ActionResult(accepted, reason, changed_ids)` feeds preview feedback and tests.
- `WaterBody` supplies shoreline, containment and segment queries in garden coordinates.
  Begin with the current pond. Reflection receives a geometry snapshot.

## Target signals
- `garden_ready()` once after a successful restore, with rewards and ceremonies suppressed.
- `topology_changed(changed_ids)` after a structural edit, batched before the next tick.

## Invariants
- Advance the solver in fixed 0.25 s increments. Keep the remainder for rendering.
- Pass data across boundaries. Core wires adapters and never computes local circuit or grove rules.
- A failed action or save leaves the previous state usable. Never overwrite unknown versions.
- Test two simultaneous clearings, stale targets, cancellation and repeated restore.
