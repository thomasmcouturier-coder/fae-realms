# Reflection | Phase 3+ target

**3B Commit 10G.** [BankWater](bank_water.gd) clips sky, ripples, mapped mature flower
highlights and directional broadleaf silhouettes with the existing Water polygon.
A static translucent shelf and broken glints sit inside that mask below the reflections.
[PondBank](../core/pond_bank.gd) passes the same garden-space vertices to the
[peat and turf](../core/bank_ground.gd), [sedges and stones](../core/bank_reeds.gd)
and planting terrain. The damp strip hints at a flower's reach. Seeded detail
has no hit or collision shape. Reeds sit above the water and behind plants.
Ground, shelf and reeds each paint once into a noninteractive SubViewport.
The shelf covers the fixed polygon in local space. Blend the transparent
shelf and reeds with premultiplied alpha. Keep the sky and reflection live.
Each bank owns its shader parameters and receives visual time from PondBank.
Moves and removals publish the updated tree projections and contacts immediately.
Use the detached cloud flag to set `u_nacreous_strength` on the existing sky
material. The shader adds rose-violet and turquoise ice bands in the same draw.
The model owns cloud timing, dew yield, the Book entry and the aquatic gate.
A waterlily is one committed material with a persistent shallow anchor. `Pads`
cancels the polygon transform so garden-space picking and drawing agree. The mask
clips the shared atlas plate. The iris stays dry and casts a gold mark at the shore.
Only the model tests for a mature red contact in the local component. Hiding this
layer cannot affect eligibility, charge, plantability or Book history.
The optional garden-space pointer drives one local ripple under the same clip.
Vector2.INF suppresses it. A committed seed return adds one clipped ripple and star at
the shore for 1.8 seconds. Keep at most twelve live returns. Discard expired effects on catch-up. Neither the ripple nor the tree anchor grants contact.
Each mature red in the model's contact map has a reflected shoot in a patch of
night. A soft 1.35× halo blends neighbouring patches without changing daylight.
A crescent marks the shoot with a physical moonbell bud. Spending the bud
leaves the stars. The reflection has no hit target or saved state. The legacy fixture uses
`pond/pond_life.gd` and `pond/forest_lake.gd`.

[KiaraPose](../fauna/kiara_pose.gd) draws the complete kitten into one small
transparent viewport only while she is playing. [Spirit](spirit.gdshader)
applies translucency once to the silhouette, keeping fur and paw colour under
moving light. Draw her above the reflected sky and below ripples and pads.
The star follows her forepaw independently of real dew and charge.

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
