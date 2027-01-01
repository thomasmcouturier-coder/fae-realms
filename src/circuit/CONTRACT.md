# Circuit | Phase 3+ target

## Built in isolation through 3B Commit 10G
- [TraitVector](trait_vector.gd) holds finite values from 0 to 1 in storm, dew,
  shadow, bloom order. Copy it on inheritance. Charge belongs to the material.
- [CircuitGraph](circuit_graph.gd) derives sites, links and contact points in
  planting order. Rebuild after rooting, maturity, tending or restore. No scene queries.
- Cache adjacency and component membership alongside the links. `connected(a, b)`
  compares site indices. `circuit_count(host)` counts independent loops through the
  host as degree minus neighbour groups reachable with the host removed.
  Each fixed conifer or mature planted pine taps the closest linked site within dry reach. `pine_link`
  requires that same component and a patch beneath that pine. `nearest_pine` reads
  the same fixed and mature centres for settlement without requiring current. A passive tap
  adds no solver site, current or connection between otherwise separate groups.
- Mature flowers link over 40–140 px of dry ground. Another mature flower closer
  than 10 px to the segment blocks it. Crossings do not join. Awake broadleaves
  link to mature flowers and other relays over dry roots up to 160 px.
  `root_can_link` tests range and water for both preview and rebuild.
  `flower_potential_at` ranks possible links. Woven patches never join the graph or discharge.
- `CircuitGraph.contact_at(ground, spot, footprint, reach)` returns the nearest
  pond point when `footprint < distance <= footprint + reach`. A flower has
  a 12 px footprint and 24 px of reach. Use `GardenGround.radius(kind)`
  for the footprint. A relay stays ungrounded regardless of its geometry.
- A valid flower preview can call `CircuitGraph.contact_at` to anticipate the
  nearest shore. Only a mature committed site has a real contact. Core exposes
  detached flower and relay pairs and contact points. A red on its final growth
  step can qualify for a bud via the same geometry before its first discharge.
- [CircuitSolver.step](circuit_solver.gd) proposes a frame from graph, previous
  charge, light and vacant contacts. Each link requests its conductivity times
  the potential difference. Water requests 1/4 of grounded storage.
- Cache symmetric rates with ceilings of 1/8 between flowers, 3/16 on mixed
  links and 1/4 between awake trees. Respect both endpoints' [degree limits](../../ARCHITECTURE.md#11-phase-3-slice-contracts).
  Rebuild after structural changes. A bank pulse reads actual signed transfer and mean charge.
- Scale outgoing requests including ground to previous storage, then proposed
  receipts to previous free capacity. Debit only accepted flow. Add 1/32 per
  lit flower last. Relays generate nothing. Storage stays in [0, 1].
- Unmatched mobile loads at the start of a step request `max(0, donor - stored / 0.25) / 16`.
  If a full donor's increment rounds away, request the final gap. Share the same donor
  factor with links and ground. Debit actual increases in `Frame.mobile_receipts` by seed ID.
- Old storage plus light equals new storage plus discharge and spill. Count seeds and woven stores.
  Dark steps still move charge. See [conservation tests](../../tests/circuit_solver_test.gd).
- Only actual discharge advances vacant contacts. Multiply condensation progress by
  1.5 during the model’s nacreous event. Keep electrical discharge unchanged.
  At 1.5 accumulated progress, clear progress and
  propose a bead. Held beads block credit. Spending or detaching resets progress.
  [Core](../core/CONTRACT.md) commits the frame and owns all physical sources.
  See [garden tests](../../tests/garden_circuit_test.gd). The legacy fixture uses `light/`.

## Later responsibilities
- Extend the frame with phase and local resonance. Every closed path may
  participate. Avoid enumerating all simple cycles or requiring a pond ring.
- Supply ContactSite data to reflection and read-only AudioHarmonyState
  snapshots to future consumers. Publish committed data via local adapter
  signals `frame_ready`, `harmony_changed` and `resonance_changed`.
- Own trait mixing, henge transformation and the qualified strike at a completed
  nexus. An immutable Fulgurite imprint broadcasts a signal without adding energy.
- Stable ordering and seeded variation reproduce the same history after reload.
  Shader time and render FPS cannot change a simulation outcome.
