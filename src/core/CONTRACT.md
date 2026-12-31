# Core | Phase 3+ target

Proposed boundary. Today `core/clearing.gd`, `core/garden_events.gd` and `save/` own these jobs.

## Owns
- One clearing’s composition, input commands, stable entity identity and save boundary.
- Fixed simulation clock and per-clearing weather inputs, including local strike candidates.
- A scoped registry of components. Connect typed signals at the clearing, without global lookups.
- Validate a command against current state, apply it once, then publish the result.
- Start fresh in a separate save file. Validate references before binding components.
  See [Phase 3 review](../../PHASE_3.md) for the fresh save boundary.

## Public data and operations
- `EntityId` identifies one saved object. Never persist a NodePath or engine instance ID.
- `GardenAction(kind, source_id, target_id, position)` describes intent.
- `ActionResult(accepted, reason, changed_ids)` feeds preview feedback and tests.
- `preview(action)` has no effects. `apply(action)` checks again before spending a source.
- `WaterBody` supplies shoreline, containment and segment queries in garden coordinates.
  Begin with the current pond. Reflection receives a geometry snapshot.

## Signals
- `garden_ready()` once after a successful restore, with rewards and ceremonies suppressed.
- `topology_changed(changed_ids)` after a structural edit, batched before the next tick.
- `action_resolved(result)` once per committed or refused request.

## Invariants
- Advance the solver in fixed 0.25 s increments. Keep the remainder for rendering.
- Pass data across boundaries. Core wires adapters and never computes local circuit or grove rules.
- A failed action or save leaves the previous state usable. Never overwrite unknown versions.
- Test two simultaneous clearings, stale targets, cancellation and repeated restore.
