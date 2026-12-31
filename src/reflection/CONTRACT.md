# Reflection | Phase 3+ target

**3B step 6.** [BankWater](bank_water.gd) clips sky, ripples, mapped mature flower
highlights and directional broadleaf silhouettes with the existing Water polygon.
Each bank owns its shader parameters and receives visual time from PondBank.
The optional garden-space pointer drives one local ripple under the same clip.
Vector2.INF suppresses it. Neither the ripple nor the tree anchor grants contact. Live v1 still uses
`pond/pond_life.gd` and `pond/forest_lake.gd`.

## Owns
- Sky, weather, moon, garden constellations, projected tree silhouettes and bounded
  Other Wood variations. Keep the sky legible even when a proxy diverges.
- `ReflectionProxyComponent` registers surface pose and optional alternate artwork.
- A water mask and shader blend the layers. Profile the cost before adding a SubViewport.

## Public data and operations
- `ReflectionProxy(id, anchor, facing, silhouette, alternate_pose)` is presentation data.
- `ContactSite(body_id, source_id, position, resonance)` is supplied by circuit.
- `project(proxy, shoreline)` anchors a silhouette to its bank in garden coordinates.
- `present(previous_frame, current_frame, fraction)` interpolates visual response.
  Read the same contact state that drives dew formation and pilgrim passage.

## Signals from the adapter
- `reflection_changed(body_id, subject_id)` is for presentation observers only.
  A rendered ripple, hidden sprite or dropped frame cannot grant a resource.

## Invariants
- No ring prerequisite. Retain calm sky, clouds and mapped stars under a partial canopy.
- Use local divergence first, such as a sleeping fox with an alert reflection.
  A proxy is never a duplicate animal, second source or second save entry.
- Test opposite banks, a moved tree, a visiting fox and an empty pond.
  Compare clear and storm screenshots at play scale and profile dense canopy overdraw.
- Part I has one pond. A second simulated world and additional water bodies are deferred.
