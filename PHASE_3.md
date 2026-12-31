# Phase 3 review | The Awakening Spirit

**3A built in isolation.** Only the model and its tests were approved for implementation.
The [current prototype](ARCHITECTURE.md) runs on version 1.
The [work order](BACKLOG.md#agreed-work-order) establishes fairy removal and planting
without a range limit. The player will click a ripe source and then valid ground.
The guide will highlight real sources. The first moonbell grows from a red bloom
in a patch of reflected night, even in daylight. Review 3B and 3C before implementing them.

## First experience

A tree leans over the bank. Its reflection reaches a little farther. The player touches a
ripe red seed, sees its parent brighten, then touches open ground. A root thread briefly
shows the path. A second bloom answers the first. At the shore a bead of water rises
from the reflection to meet a leaf. Both halves of the bead come together in midair.

This is a proposed test scene. The first interaction must work before the player has a
closed loop, an awake tree, dew or a storm.

## First playable build and remaining proposals

| Question | Recommendation | Trade-off |
|---|---|---|
| How do I plant? | Start with one renewable red seed head and a mature broadleaf source. Select a ripe source in the garden, then click any valid ground. The guide can highlight a source by species. | Two deliberate actions preserve provenance. A palette of unlimited copies would make the source meaningless. |
| How do I recover? | Keep a starter root at the old store site. It can sprout again from ambient light if the last viable source goes. | An explicit recovery route prevents a dead garden. It needs a distinct visual cue. |
| How do I rearrange? | Offer transplanting with a preview. Separate it from deliberate uprooting. Keep the source in place until a valid transfer commits. | Moving is forgiving. Destructive pruning and its consequences need a separate decision. |
| How do I discover a moonbell? | **Agreed.** Let a red bloom at the bank grow a moonbell seed when its reflection catches moonlight. Give that reflection a small patch of night even under a bright sky. | A red-only web warms the sky in v1. Requiring a dark pond could make the first moonbell depend on itself. A local difference hints at the Other Wood early. |
| Where does dew come from? | A grounded shore contact between a living shoot and its reflected counterpart can condense a bead. Show the two halves joining. Touch the bead and then a tree or stone. | Ambient light must suffice for the first contact. Strong resonance can intensify it. A prerequisite of awakened trees would create a deadlock. |
| How do seeds wake? | A ripe seed moves when there is a reachable potential difference. At equal potential it rests, available for planting. | Retain pathfinding. A blocked route must neither delete the seed nor consume its charge indefinitely. |

Treat the first shore interaction as the smallest real circuit. Light supplies energy,
a living node stores it and the water provides ground. The circuit declares the contact.
The renderer depicts it. Harvest the bead once per discharge, without a timed reward queue.
No per-species bank, hidden wallet or magnetic collection. Source readiness and discoveries
are separate. A seed retains its identity when carried, walking or joining a procession.

## Implementation order

**3A · Model and tests complete.** [GardenModel](src/core/CONTRACT.md) resolves a
source and target by ID. A successful action transfers ownership once. A competing
preview becomes stale even if the seed returns. Discoveries are independent of UI
and current supplies. The [fixtures](tests/garden_model_test.gd) exercise the
in-memory format, including a bead held at an altar. The live game is unchanged.

**3B · One playable bank.** Build the pointer and guide against that model. Try Observe,
Plant, Tend, Book and a separate edit control. Expand only the selected palette. Escape
or a second click cancels. Menus block garden clicks and can uncover the ground. Keep
New Garden separate. Test direct planting, a red-only sky, shore dew and one walker
with the supplied seed art. Use a fixed 0.25 s step for the local source, storage and
ground. The same contact must work headless. The graphic only reveals it.

**3C · Switch the clearing.** Wire the validated actions into the main scene. Retire
inventory, the store, collision collection, triangle prizes, the ring unlock and the
dismantling crystal when switching producers and consumers. Check every return path,
including pine discovery, interrupted offerings and dismantled altars, before the switch.
Keep the old and new reward systems isolated. Use small commits with tests at each step.

| Former fairy responsibility | Proposed replacement |
|---|---|
| Collection and planting reach | Explicit source and target. Keep bounds, water, spacing and preview checks. |
| Settled thread visibility | Brighten near the pointer. Fade to the quiet baseline over menus or outside the garden. |
| First reach upgrade | A ripple from the awakened roots shows where the change happened. |
| A cloud with no errand | Linger by the grove until the Sovereign takes over. |
| Ending and postcards | Frame the hatch and the garden without an avatar. Keep the book accessible. |
| Saved position | Pointer focus lasts for the session only. |

**Phase 4 boundary.** Extend the same solver to overlapping loops and wider fields.
Wireless loss, overload, network resonance and Fulgurite formation can wait. Confirm
handling of permanent edits, source renewal and any tuning before enabling them.

## Fresh save boundary

Start fresh. No v1 import, hidden inventory reserve, fairy coordinates, wide-reach flags
or legacy cloud conversion. Use `user://garden_v2.json` with `version = 2`
and its own backup and New Garden paths. Never read, move or delete the v1 garden during
startup or testing. Reject a newer unsupported version without starting autosave over it.

| Save | Rebuild on load |
|---|---|
| Stable entity IDs, species, positions, planting order, variation seeds and discoveries | Scene instances, selection, guide visibility and hover |
| Four finite trait values in fixed storm, dew, shadow, bloom order, range 0–1 | Visual uniforms and cached textures from stable seeds |
| Ripe material, unique owners, current activity, committed offerings and crossing state | Routes, target highlights and transient animation |
| Circuit storage, phase, meaningful topology choices, world seed, simulation step and any evolving generator state | Derived edges, loop state, grove facts, reflection proxies and harmony snapshot |
| Henge state, Fulgurite imprints, creature lineage and book discoveries as introduced | Portraits, glows and presentation cues |

3A covers the version, owner and material IDs, kind, traits, charge and discoveries
as data in memory. The later rows describe the planned direction. File writes, backup
rotation and startup integration wait for the clearing switch.

Introduce fields only with the feature that owns them. Keep planting order and any links
that depend on historical choices, including inherited nexus links. Rebuild derived
links on load. Save the last committed state. Reopening during a preview leaves the
material at its source.
Validate identifiers, ownership, trait bounds and references before mutating a scene.
Validate a staged file with the reader before rotating known-good backups.

## Tests and acceptance

- Run the model suite and all eight prototype suites. When retiring mechanics, test
  their successors in the same change. Keep coverage of failed actions and recovery.
- Verify a fresh start, last-source recovery, unobstructed remote placement, cancellation,
  overlapping targets, blocked seeds, one-shot transfers and disappearing sources.
- Demonstrate a first moonbell, dew, tree awakening and moving seed without a pond ring.
  A mixed triangle pays nothing. Removing a nexus gives no crystal. Reach the current
  cocoon, ending and book from a fresh clearing before switching off the old route.
- Round-trip v2 with a pending ritual. Reject duplicate owners, dangling IDs and invalid
  traits. Verify backup recovery, failed writes, New Garden and isolation of the v1 path.
- Run headless tests with isolated APPDATA and LOCALAPPDATA. Check every suite for
  exit status, SCRIPT ERROR and FAIL. Profile the rendered build separately on a laptop.
