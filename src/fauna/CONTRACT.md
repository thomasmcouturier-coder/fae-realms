# Fauna | Phase 3+ target

## Built in isolation through 3B Commit 9D
- [Core](../core/CONTRACT.md) owns each ordinary red seed. Look up its owner ID
  on the source, then use `walker_by_id` for detached [motion](walker_state.gd).
  Empty registrations have no motion. The parent's place stays occupied.
- [WalkerSteering](walker_steering.gd) proposes one step against the stationary
  frame, including in darkness. Pick the highest reachable linked flower at
  least 0.125 above the current site. Earlier planting wins ties. Continue at
  0.0625 above the departure potential. Replan from the current position if
  blocked. A lost destination can leave a stranded, plantable seed.
- [WalkerNavigation](walker_navigation.gd) sweeps an 8 px disc against terrain
  and trunks, including shortcuts and endpoint connections. Spend 6 px per
  step across corners. Reuse the stationary circuit through the entire walk.
- [Trips](../../tests/garden_walker_test.gd) preserve ownership and charge during motion.
  [Charging](../../tests/garden_mobile_test.gd) can begin on the next step after arrival.
  Full seeds stay at the flower and request zero. Only the physical seed stores charge.
- [WalkerSnapshot](../core/walker_snapshot.gd) rebuilds routes from the trip start
  and distance walked. Only legacy occupied IDs with living parents can recover
  missing positions. A positioned orphan remains plantable.
- [WalkerView](../flora/walker_view.gd) samples committed travel for drawing and picking.
  Motion and charge preserve a planting plan. Autonomous settling and sprouting wait for 9E.

Live v1 uses `seeds/`, `creatures/` and `pond/forest_critters.gd`.

## Owns
- Walking seeds as mobile capacitors, route choice, gatherings, pilgrimage and processions.
- Lanternwings carry charge across gaps. Forest and shore wildlife choose habitat sites.
  Give each visitor an electrical role and a visible response to local conditions.
- Reusable steering and obstacle checks. The Sovereign owns its own life cycle.

## Later data and operations
- `VisitIntent(site_id, actor_id, activity)` references a registered habitat.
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
