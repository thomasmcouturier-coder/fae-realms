# Field guide | Phase 3B Commit 10B

## Built in the isolated bank
- [BankInteraction](bank_interaction.gd) is the garden-sized Control. Godot routes
  local mouse coordinates through the canvas. The focused bank handles Escape.
  A hidden, paused or covered surface cannot accept a garden press.
- [FieldGuide](field_guide.gd) draws above the garden. Its shell ignores input,
  its panels and buttons stop it. Local signals request Observe, Plant, Tend, Book,
  a species filter or folding. Folding hides drawers and notices and keeps the plan.
- Neutral clicks select one visible ripe material or inspect a subject. Observe
  follows travel, charge, rest and weaving. Plant includes mobile seeds.
  Only Observe picks exposed clusters after normal hits miss. Hover to read, click to pin.
  Book unlocks on the first woven discovery. Page through four entries at a time.
  Climbers and ground cover never appear in Plant. The page index stays local.
- Neutral selects dew directly. Tend also highlights beads. Keep the original
  token while aiming. Hover predicts dry relay links. Click the golden roots
  to spend the bead. A whisper explains the relay. Observe only inspects.
  Transplant marks the old root. Warn before losing unfinished dew inland.
  Compost lists actual attachments and marks one plant. Changes require review
  and explicit confirmation, including the first vine. A garden press cannot confirm.
- The real violet side bud is plantable beside ordinary seeds and dew.
  Observe distinguishes a bud on a red flower from a moonbell's ordinary
  seed. The crescent and joining halves are purely visual.
- The palette combines visible plantable kinds with model discoveries. Inspection,
  planting and awakening call `discover`. Known species stay dormant without a
  source. Opening the guide, pointing and cancelling never record progress.
- [Flora](../flora/CONTRACT.md) supplies detached hits. A foreground tree shields
  covered sources in Neutral and Observe. Shift or Plant reveals them through the tree.
  Rank eligible materials by direct hit, distance, root Y, local order and stable ID.
  Plants use root depth. Give the current hit a small release margin.
  The wheel cycles overlapping sources. Other faces recede without reordering roots.
  Shift can target the ground underneath during placement. Keep both gestures quiet.
- A nonempty `selected_id` identifies one pending model command. Only update
  the destination on pointer movement. Keep the original token through commit.
  Motion, charging and rest preserve the plan. Departure, return or weaving invalidates it.
  Planting feedback starts at the interpolated anchor at the instant of the click.
  Neutral switches between planting and dew with a fresh plan. Blocked ground keeps the plan.
  Escape, a repeat click, an incompatible tool or stale ownership discards it.
- `preview` is advisory. `apply` validates again. Its synchronous publication
  reconciles flora immediately. The pending action leaves the active slot during
  apply so a successful spend cannot be mistaken for external invalidation.
- [BankPreview](planting_preview.gd) draws the real radius and refusal. Only a valid
  flower ghost can predict a shoot via `CircuitGraph.contact_at`. It grants nothing.
- [BankFeedback](pointer_feedback.gd) draws dry relay links, brightens nearby threads and
  disturbs moss. Manual planting and simultaneous settlements each leave a short root trail.
  Water owns the clipped pointer ripple. All use the bank's pausable visual time.
- [Input tests](../../tests/pond_bank_input_test.gd) drive the viewport directly.
  The prototype still uses `ui/`, the fairy, inventory and `core/clearing.gd`.
- Later, Book and postcards can request a frame without controls or previews.
