# Flora | Phase 3+ target

**3B step 1.** [Core](../core/CONTRACT.md) owns the isolated planting transaction and
rooted records. Red and moonbell roots use a 12 px footprint, broadleaves 32 px.
A rooted ID can hold material. Growth and renewal are still planned.
Live v1 uses `garden/`, `trees/` and parts of `pond/forest_lake.gd`.

## Owns
- Rooted growth, physical propagules, provenance, overload responses and habitat geometry.
- Pure `GroveContext` computation from tree and shoreline snapshots. A
  `GroveContextComponent` supplies the results to a tree’s sprite layers.
- Compose circuit roles with species data. Mixed groves share one neighbour graph.

## Public data and operations
- `TreeFacts(id, species, position, maturity, radius, planting_order)` is a value snapshot.
- `GroveContext` describes connected group, elder, gaps, enclosure, species mix and
  direction to shore. Derive hollows, perches and shared arches from these facts.
- `HabitatSite(owner_id, kind, position, shelter)` lets wildlife use a place without
  inspecting tree textures. One stable owner per shared feature.
- `growth_step(frame, context)` returns local changes and available harvest sources.
- `TraitVector` comes from circuit. Keep inherited traits distinct from transient voltage.

## Signals from the adapter
- `structure_changed(ids)` when growth, removal or mutation changes connectivity or habitat.
- `habitats_changed(sites)` and `source_changed(id)` publish updated places and ripe material.

## Invariants
- Rebuild structure on changes to trees, links, radii or banks. Glow and sway are visual.
- Broadleaf relays, high-resistance pines, conductive blooms, fanged diodes and prism
  oscillators have readable responses. Limit wireless transfer to the supplied energy.
- Test a corridor versus an enclosure, a mixed grove joining and splitting, shore edits,
  and equivalent contexts after reload. An appearance change must preserve root selection.
