# Core | Phase 3+ target

## Built in 3A
- [GardenModel](garden_model.gd) is one clearing's isolated data. Register stable string
  IDs with `add_owner(id)` and `add_source(id, owner_id, kind, traits, charge)`.
  Every source has one registered owner. Transfer its material before removing an owner.
- `plan_transfer(source_id, target_id)` returns a local intent. `preview` never spends.
  `apply` rechecks both records and emits `action_resolved(result)` once, even on refusal.
  Changing either record invalidates that intent. Cancel by discarding it.
- `source_by_id` returns a copy. `discover`, `knows` and `discoveries` work without UI.
- [GardenSnapshot](garden_snapshot.gd) captures a v2 dictionary. `restore(data)` returns
  a new validated model or null. No file I/O. See [model tests](../../tests/garden_model_test.gd).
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
- `GardenAction(kind, source_id, target_id, position)` describes intent.
- `ActionResult(accepted, reason, changed_ids)` feeds preview feedback and tests.
- `WaterBody` supplies shoreline, containment and segment queries in garden coordinates.
  Begin with the current pond. Reflection receives a geometry snapshot.

## Target signals
- `garden_ready()` once after a successful restore, with rewards and ceremonies suppressed.
- `topology_changed(changed_ids)` after a structural edit, batched before the next tick.
- `action_resolved(result)` once per committed or refused request.

## Invariants
- Advance the solver in fixed 0.25 s increments. Keep the remainder for rendering.
- Pass data across boundaries. Core wires adapters and never computes local circuit or grove rules.
- A failed action or save leaves the previous state usable. Never overwrite unknown versions.
- Test two simultaneous clearings, stale targets, cancellation and repeated restore.
