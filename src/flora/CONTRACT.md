# Flora | Phase 3+ target

**3B Commit 10E.** [Core](../core/CONTRACT.md) owns transactions and rooted records.
Flower footprints are 12 px, broadleaves 32 px. Live v1 uses `garden/`, `trees/` and `pond/forest_lake.gd`.
- [PlantLifecycle](plant_lifecycle.gd) counts 32 light steps to maturity, then 48 per empty place.
- `ordinary_source_id` blocks renewal even while a walker owns the red seed. Planting,
  weaving or dissolution clears it. Planting and weaving preserve the seed's ID, traits, variation and charge.
- Without a plant or source for 16 light steps, the starter root [offers](../../tests/garden_lifecycle_test.gd)
  that red or broadleaf lineage with zero traits and charge. Offers stay attached until planted.
- Flowers join the [circuit](../circuit/CONTRACT.md) after maturity. Dew, ordinary seed and
  side bud are independent. Sleeping trees retain charge. Only awake trees relay.
  Awakening lights root veins and crystals. Moving a tree updates poses and projections.

[FloraRenderer](flora_renderer.gd) sorts by root Y. `view_for(id)` returns a plant, face or cluster.
[Attachments](attachment_view.gd) and glints follow their real owner at the same depth.
[WalkerView](walker_view.gd) scales the whole pose to 70%. Keep the 15 px hit radius and full-size count
through the final shrink at the pond. Interpolated position sets
depth and picking. Coincident visitors show one face, one glow and a count.
Keep every seed available to the wheel. Removing a seed updates the count on the same publication.
Only active charging and weaving raise arms. Dormancy uses a tucked ember-eyed face. Burgundy petals keep the red kind and six cups.
[Botany](botany.gd) ranks marsh, dry awake shade, conifer beds and meadow in order.
[Blueprints](botanical_blueprint.gd) supply 29 ground species to [garden and Book](botanical_painter.gd).
[Atlas](botanical_atlas.gd) shares one tile per species. Grow garden art at 1.18×.
Keep colony centers 110 px apart and identical patch species 96 px apart. Unfurl over 24 light steps.
One seed yields 2–4 focal sprites spaced 18–34 px apart with 0.65–1.10 scale variation.
Interleave grass at root Y ± 2 and a shadow at Y − 1. All share the atlas and parent wind.
Only opening plants need CPU animation. The [wind shader](undergrowth.gdshader) bends tips.
[Carpet](ground_carpet.gd) grows over 96 steps. Refresh its viewport only on changes.
Linked awake trees take 4096 light steps before bonuses. All four climbers stay on trunks and boughs.
[BroadleafContext](broadleaf_context.gd) derives poses from layout and shore. `projections()` supplies reflections.

For [interaction](../ui_guide/CONTRACT.md), `targets_at(point, retained_id)` returns detached hits.
`source_anchor(id)` gives the unlifted garden position or Vector2.INF. `visible_kinds()` includes walkers.
[FlowerView](flower_view.gd) derives lotus cups and open moonbell husks from the parent's variation seed.
The socket, resting seed and hit target share one centre through sway and inward turns at the edge.
Draw attached seeds at 60%. Keep 15 px seed hits and 11 px dew hits plus 3 px hover clearance
on all six cups and six husks. Violet buds have sepals. Interpolate a single [tear](night_dew.gdshader) from contact
to stem to leaf using condensation / 1.5. Snap on catch-up. Only the finished bead accepts hits.
Call `focus` after `present`. Lift, gait and glints never change picking, footprints or ownership.

## Target responsibilities and operations
- Own growth, provenance, propagules, overload and habitat geometry. Compute `GroveContext` from trees
  and shore. `GroveContextComponent` supplies sprite layers.
- Mix species in one graph using `TreeFacts(id, species, position, maturity, radius, planting_order)` values.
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
