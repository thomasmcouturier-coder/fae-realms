# Flora | Phase 3+ target

**3B step 7.** [Core](../core/CONTRACT.md) owns transactions and rooted records.
Red and moonbell roots use a 12 px footprint, broadleaves 32 px.
- [PlantLifecycle](plant_lifecycle.gd) counts full-light steps. Planting starts at zero.
  Step 32 completes growth. An empty mature place ripens one offspring in 48 steps.
- `ordinary_source_id` blocks renewal even while a walker owns the red seed. Only
  spending it clears the place. Ordinary offspring copy traits and start uncharged.
- Without a plant or source for 16 light steps, the starter root [offers](../../tests/garden_lifecycle_test.gd)
  that red or broadleaf lineage with zero traits and charge. Offers stay attached until planted.
- Flowers join the [circuit](../circuit/CONTRACT.md) after maturity. Dew, ordinary seed and
  side bud are independent. Sleeping trees retain charge. Only awake trees relay.
  The awakening action is deferred to step 8.

[FloraRenderer](flora_renderer.gd) sorts by root Y. `view_for(id)` returns a plant or its local face.
[Attachments](attachment_view.gd) and glints follow their real owner at the same depth.
[BroadleafContext](broadleaf_context.gd) derives a frozen pose from the tree layout and shore.
Growth samples the cached pose. `projections()` supplies reflections independently of contact.

For [interaction](../ui_guide/CONTRACT.md), `targets_at(point, retained_id)` returns detached hits.
`source_anchor(id)` gives the unlifted garden position or Vector2.INF. `visible_kinds()` lists attachments.
[FlowerView](flower_view.gd) derives each red socket's side and height from its parent's variation seed.
The socket, resting seed and hit target share one centre through sway and inward turns at the edge.
Red and moonbell seeds draw at 60% with a 15 px hit radius. Dew has an 11 px
hit radius. Across all six mature shore forms, the three resting anchors clear
the sum of their two hit radii plus the 3 px hover margin at native scale.
A violet bud on a red stem has its own sepals and hit. On a moonbell the
ordinary violet seed rests on the leaf. At a mature contact the two halves
of the dew texture follow the fraction of actual discharge needed for a bead.
Interpolate that fraction between adjacent steps. A short shimmer marks the
merge once per crossing. Snap on catch-up or restore without replaying it.
The halves disappear when the physical bead takes over picking.
Call `focus` after `present`. Cosmetic lift and glints never change picking, footprints or ownership.

Live v1 uses `garden/`, `trees/` and parts of `pond/forest_lake.gd`.

## Owns
- Rooted growth, physical propagules, provenance, overload responses and habitat geometry.
- Compute `GroveContext` from tree and shore snapshots. `GroveContextComponent` supplies sprite layers.
- Mix species in one neighbour graph. Compose circuit roles with species data.

## Public data and operations
- `TreeFacts(id, species, position, maturity, radius, planting_order)` is a value snapshot.
- `GroveContext` describes connected group, elder, gaps, enclosure, species mix and
  direction to shore. Derive hollows, perches and shared arches from these facts.
- Wildlife reads `HabitatSite(owner_id, kind, position, shelter)`. One owner per shared feature.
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
