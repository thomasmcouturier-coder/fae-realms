# Circuit | Phase 3+ target

**Built in 3A.** [TraitVector](trait_vector.gd) holds four finite values from 0 to 1.
`copy()` detaches a history. `to_array()` writes storm, dew, shadow, bloom in that order.
`from_array(values)` returns null on invalid input. See [tests](../../tests/garden_model_test.gd).

The rest is planned. Today `light/` owns links and flow. `sky/weather.gd` supplies storms.

## Owns
- `CircuitGraph`, `CircuitSolver`, trait mixing, resonance and read-only harmony snapshots.
- Pure Resource or RefCounted data. A thin `CircuitNodeComponent` registers the host by ID.
- Rebuild links and loop structure only on topology changes. Sample mobile seeds against
  the field each step so every movement does not invalidate the stationary graph.

## Public data and operations
- `TraitVector(storm, dew, shadow, bloom)` records provenance. Copy on transfer or imprint.
- `CircuitNodeData` holds ID, roles, traits and dynamic electrical state separately.
- `CircuitSolver.step(inputs, 0.25)` reads the previous state and commits the next together.
  Inputs include source energy, ground contacts, weather and prior ecological feedback.
- `CircuitFrame` exposes per-ID potential, stored charge, phase, local resonance and flow.
- `AudioHarmonyState(harmonic_ratio, dominant_frequencies, world_phase)` is a read-only
  snapshot. Consumers receive copies of collections. No audio engine dependency.
- `ContactSite(body_id, source_id, position, resonance)` links a shore contact to its source.
  The circuit owns condensation, henge transformation and the qualified strike at a
  completed nexus. A placed crystal broadcasts an immutable trait and frequency sample.

## Signals from the adapter
- `frame_ready(frame)` and `harmony_changed(state)` carry committed data only.
- `resonance_changed(region_id, state)` describes a transition, never a per-frame reward.

## Invariants
- Every closed path can participate. No triangle prize or pond-enclosure prerequisite.
  Avoid enumerating all simple cycles. Test overlapping loops and a branch on a cycle.
- Condense once per eligible discharge. A renderer cannot trigger condensation.
- Bound energy transfers by available input and storage. Wireless paths and an exact
  Fulgurite imprint cannot manufacture energy. Frequency and energy are different quantities.
- Stable ordering and seeded variation must reproduce the same input history after reload.
  Shader time and render FPS cannot change a simulation outcome.
