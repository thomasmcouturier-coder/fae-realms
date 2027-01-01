# Flora | Phase 3+ target

**3B Commit 9E.** [Core](../core/CONTRACT.md) owns transactions and rooted records.
Flower footprints are 12 px, broadleaves 32 px. Live v1 uses `garden/`, `trees/` and `pond/forest_lake.gd`.
- [PlantLifecycle](plant_lifecycle.gd) counts 32 light steps to maturity, then 48 per empty place.
- `ordinary_source_id` blocks renewal even while a walker owns the red seed. Only
  manual or autonomous planting clears it. The sprout keeps the seed's ID, traits, variation and charge.
- Without a plant or source for 16 light steps, the starter root [offers](../../tests/garden_lifecycle_test.gd)
  that red or broadleaf lineage with zero traits and charge. Offers stay attached until planted.
- Flowers join the [circuit](../circuit/CONTRACT.md) after maturity. Dew, ordinary seed and
  side bud are independent. Sleeping trees retain charge. Only awake trees relay.
  Awakening lights root veins and crystals. Moving a tree updates poses and projections.

[FloraRenderer](flora_renderer.gd) sorts by root Y. `view_for(id)` returns a plant or its local face.
[Attachments](attachment_view.gd) and glints follow their real owner at the same depth.
[WalkerView](walker_view.gd) replaces the pod face at full width. Interpolated position sets
depth and picking. Distance along the committed path drives the legs, even across corners.
[BroadleafContext](broadleaf_context.gd) derives poses from layout and shore. `projections()` supplies reflections.

For [interaction](../ui_guide/CONTRACT.md), `targets_at(point, retained_id)` returns detached hits.
`source_anchor(id)` gives the unlifted garden position or Vector2.INF. `visible_kinds()` includes walkers.
[FlowerView](flower_view.gd) derives lotus cups and open moonbell husks from the parent's variation seed.
The socket, resting seed and hit target share one centre through sway and inward turns at the edge.
Seeds draw at 60% while attached. All seeds use 15 px hits, dew 11 px. All six mature shore forms
clear both radii plus the 3 px hover margin between resting anchors at native scale.
Violet buds have sepals on red stems. All six moonbell husks clear dew by at least 29 px.
Interpolate discharge progress between adjacent steps. The halves shimmer once as they
merge. Snap on catch-up or restore. Only the finished bead replaces them and accepts hits.
Call `focus` after `present`. Lift, gait and glints never change picking, footprints or ownership.

## Target responsibilities and operations
- Rooted growth, physical propagules, provenance, overload responses and habitat geometry.
- Compute `GroveContext` from tree and shore snapshots. `GroveContextComponent` supplies sprite layers.
- Mix species in one neighbour graph. Compose circuit roles with species data.
- `TreeFacts(id, species, position, maturity, radius, planting_order)` is a value snapshot.
- `GroveContext` describes connected group, elder, gaps, enclosure, species mix and
  direction to shore. Derive hollows, perches and shared arches from these facts.
- Wildlife reads `HabitatSite(owner_id, kind, position, shelter)`. One owner per shared feature.
- `growth_step(frame, context)` returns local changes and available harvest sources.
- `TraitVector` comes from circuit. Keep inherited traits distinct from transient voltage.
- `structure_changed(ids)` when growth, removal or mutation changes connectivity or habitat.
- `habitats_changed(sites)` and `source_changed(id)` publish updated places and ripe material.

## Invariants
- Rebuild structure on changes to trees, links, radii or banks. Glow and sway are visual.
- Broadleaf relays, high-resistance pines, conductive blooms, fanged diodes and prism
  oscillators have readable responses. Limit wireless transfer to the supplied energy.
- Test a corridor versus an enclosure, a mixed grove joining and splitting, shore edits,
  and equivalent contexts after reload. An appearance change must preserve root selection.
