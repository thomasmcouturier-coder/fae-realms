# Fauna | Phase 3+ target

## Built in isolation through 3B Commit 10G
- [Core](../core/CONTRACT.md) owns each seed. `walker_by_id(source.owner_id)` returns
  detached [motion](walker_state.gd) or null. The parent's place stays occupied.
- [WalkerSteering](walker_steering.gd) ranks reachable rises of at least 0.125.
  A dry awake link adds 0.125 to the score. With no rise, a saturated flower
  can feed its visitor near a Broadleaf, pine bed or three reachable patches.
  Within canopy reach, donors at 0.375 or above also respond every 48 ticks. Earlier planting wins ties. Continue 0.0625 above departure potential.
  Replan from the current point if blocked. A stranded walker stays plantable.
  With no surviving site, retry from bare soil each step. Choose the nearest
  reachable mature flower within 140 px at 0.125 or above. Accept an exact
  replacement underfoot at any voltage. Arrival still earns no charge or rest.
- `WalkerSteering.evaluate` returns a detached decision before any progress.
  `propose` then advances it. A hover reads the same next light frame with
  mobile receipts and the same seed-ordered patch reservations on the last rest step.
- [WalkerNavigation](walker_navigation.gd) sweeps an 8 px disc against terrain and trunks,
  including shortcuts and endpoints. Spend 6 px per step across corners. Reuse the graph.
- [Trips](../../tests/garden_walker_test.gd) preserve ownership and charge during motion.
  [Charging](../../tests/garden_mobile_test.gd) can begin on the next step after arrival.
  At Q ≥ 0.0625 and Q / 0.25 ≥ donor − 0.01, draw nothing and rest for eight light steps.
  The last receipt earns no rest. The first credited step records the qualifying voltage.
- [Settling](walker_settling.gd) searches a 6 px grid in bands from 48 to 144 px.
  Within 160 dry pixels of an awake Broadleaf or pine, compare bands by density
  within 80 px, travel cost and trunk distance. Include earlier reservations.
  Else expand through bands where every legal spot has at least three earlier
  patches or reservations within 64 px. Prefer lower crowding, then nearby soil,
  shore and strong links. Variation breaks ties. Keep simultaneous
  reservations and permanent patch centres 24 px apart. A visitor always
  lands on dry soil, including the approach to a future lily pad.
  After eight local patches, follow connected land colonies toward open soil or
  enrich a nearby group. Use dry links under 112 px, allow swept detours and
  share a root if no new footprint fits. Walk at 6 px per light step.
  Retry blocked patches in light.
- Charge and weave pulses last at most eight light steps each. A blocked or idle visitor
  tucks immediately. Any actual payment still transfers, even below the 0.000001 quiet cutoff.
  After 128 consecutive dormant light steps, retry normal activities before returning.
  Reserve trips only for the excess above four occupied walkers, in seed ID order.
  Ignore empty registrations, existing trips and weaves completing now. A failed route
  leaves the trip available to another eligible seed. Use the ordinary swept path. Trunk edits replan. Keep the seed selectable until arrival.
- Save nonzero pulse and idle counters. Rebuild a pond route from the trip start and distance.
- [WalkerSnapshot](../core/walker_snapshot.gd) rebuilds routes from the trip start
  and distance walked. Only legacy occupied IDs with living parents can recover
  missing positions. Losing the site or reducing the seed's charge clears rest.
- [WalkerView](../flora/walker_view.gd) samples committed travel for drawing and picking.
  Motion and charge preserve a planting plan. Weaving spends the seed and retires the plan.

The legacy fixture uses `seeds/`, `creatures/` and `pond/forest_critters.gd`.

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
- Depart on a real rise, follow awake shade after charging or return to shore after dormancy. No pond ring or store quota.
- Ordinary walkers, ritual participants and pilgrims have distinct ownership.
  Only a confirmed crossing consumes a pilgrim. A blocked route keeps the seed accessible.
- Test flat fields, competing gradients, interrupted chants, save mid-crossing,
  roost eviction and the same seed being returned or transformed exactly once.
