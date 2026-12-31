# Field guide | Phase 3+ target

Proposed boundary. Today `ui/`, `garden/planting_preview.gd`, `player/fairy.gd` and
parts of `core/clearing.gd` handle input and presentation.

## Owns
- Pointer focus, compact guide palette, placement preview, Observe, book and postcards.
- Show discovered species and source readiness visually, without stock totals.
  A hovering or moving cursor is never a collection command.
- Wordless story, with short poetic fragments in the book. Keep accessible controls,
  essential warnings and save errors legible.

## Public data and operations
- `PointerFocus` supplies a garden position and whether the cursor is over playable ground.
- `GuideState(discoveries, selected_action, source_id)` reads discoveries from the model.
- `show_preview(result)` and `present(frame)` use model results and the latest snapshots.
- Core validates and commits GardenAction. Closing the palette cannot change progress.

## Signals from the adapter
- `preview_requested(action)`, `action_requested(action)`, `selection_cancelled()`.
- `postcard_requested(subject_id)` asks for a frame without controls or previews.

## Invariants
- No fairy body, reach checks, magnetic pickups or gameplay stored as button visibility.
- Observe, deliberate material transfer and removal must be distinguishable on the
  same crowded patch. Invalid placement and cancellation leave the source intact.
- No preview feedback while over UI. Keep a way to act on previously covered ground.
- Test pointer transforms, menu click-through, keyboard cancellation, tool changes,
  discovered but dormant sources, warning visibility and unobstructed postcards.
