# Sovereign | Phase 3+ target

Proposed boundary. Today `creatures/lanternwings.gd`, `creatures/cocoon.gd` and
`creatures/drizzelknot*.gd` implement the earlier hatchling.

## Owns
- Cocoon, hatch, roaming Dew-Maw Sovereign and one temporary breath cloud at a time.
  Model the deity as an oscillator. A cloud draws on its owner’s stored energy.
- Combine its three parents’ markings and force histories within the illustrated palette.
  Preserve the supplied silhouette. Cache generated wing textures at creation.
- Reuse fauna steering for flight. Use position and habitat data to visit the sunbeams,
  henge, nexus and occasionally the cursor. Let the ceremony be funny and sincere.

## Public data and operations
- `CocoonState(tree_id, parent_ids, parent_patterns, traits)` owns the parent handoff.
- `SovereignState(id, position, traits, parent_patterns, phase)` drives one resident.
- `BreathState(owner_id, position, charge)` describes the temporary Drizzelknot.
- `begin_cocoon(tree_id, parent_ids)` and `receive_surge(frame)` handle transitions.
- `visit(site_id)` can request a procession. Fauna owns participating walkers.

## Signals from the adapter
- `hatched(id, parent_ids)` returns the parents and opens the ending once.
- `procession_requested(site_id)`, `breath_started(owner_id)`, `breath_ended(owner_id)`.

## Invariants
- One completed hatch ends Chapter III. Continue gardening after the closing moment.
- Restore the saved parent patterns and position. Opening a Part I garden must never
  replay a hatch or conjure a second cloud. Legacy residents need no conversion.
- Test tree removal during cocooning, repeated strikes, a restored resident, interrupted
  processions, rain that outlasts the cloud and the book after reopening.
