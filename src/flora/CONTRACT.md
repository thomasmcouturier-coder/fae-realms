# Flora | Phase 3+ target

**3B step 5.** [Core](../core/CONTRACT.md) owns transactions and rooted records.
Red and moonbell roots use a 12 px footprint, broadleaves 32 px.
- [PlantLifecycle](plant_lifecycle.gd) counts full-light steps. Planting starts at zero.
  Step 32 completes growth. An empty mature place ripens one offspring in 48 steps.
- `ordinary_source_id` blocks renewal even while a walker owns the red seed. Only
  spending it clears the place. Ordinary offspring copy traits and start uncharged.
- The starter root takes 16 light steps per absent lineage. Growing plants, mature
  plants and physical sources count. Red and broadleaf offers have zero traits and
  charge at creation. They stay attached until planted. See [tests](../../tests/garden_lifecycle_test.gd).

Mature flowers enter the [circuit](../circuit/CONTRACT.md) after their final growth
step. An attached bead is separate from the ordinary seed and violet side bud.
A sleeping broadleaf keeps its charge. Only awake trees relay. The awakening
action is deferred to step 8.

[FloraRenderer](flora_renderer.gd) reconciles detached records by ID and actual owner.
`view_for(id)` returns the local plant or attached material view. Broadleaf pose
uses stable variation, shore direction and nearby mature trees. Position remains
the model root. `projections()` supplies visual anchors independently of grounding.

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
