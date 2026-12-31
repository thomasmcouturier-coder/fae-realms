# Fauna | Phase 3+ target

**3B step 2.** [Core](../core/CONTRACT.md) can register a walker owner for one
ordinary red seed. It holds the physical seed by ID. Movement is still planned.
Live v1 uses `seeds/`, `creatures/` and `pond/forest_critters.gd`.

## Owns
- Walking seeds as mobile capacitors, route choice, gatherings, pilgrimage and processions.
- Lanternwings carry charge across gaps. Forest and shore wildlife choose habitat sites.
  Give each visitor an electrical role and a visible response to local conditions.
- Reusable steering and obstacle checks. The Sovereign owns its own life cycle.

## Public data and operations
- `WalkerState` tracks destination and activity. Read traits and charge from the owned seed.
- `VisitIntent(site_id, actor_id, activity)` references a registered habitat.
- `choose_destination(walker, frame, sites)` samples local gradients and reachable ground.
- `invite_procession(altar_id)` borrows eligible walkers. `release_procession(altar_id)`
  releases them even if the altar disappears. A pilgrimage is a separate transition.
- A wired adapter reads CircuitFrame, HabitatSite and WaterBody snapshots.

## Signals from the adapter
- `gathering_changed(site_id, member_ids)` updates the circuit load at the next tick.
- `crossing_requested(seed_id, bank_position)` asks core to resolve one passage.
- `cocoon_ready(tree_id, parent_ids)` hands three lanternwings to the Sovereign life cycle.

## Invariants
- Start movement from a readable potential difference. No pond ring or store quota.
- Ordinary walkers, ritual participants and pilgrims have distinct ownership.
  Only a confirmed crossing consumes a pilgrim. A blocked route keeps the seed accessible.
- Test flat fields, competing gradients, interrupted chants, save mid-crossing,
  roost eviction and the same seed being returned or transformed exactly once.
