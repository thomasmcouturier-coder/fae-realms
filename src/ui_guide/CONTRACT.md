# Field guide | Phase 3B Commit 10G

## Built in the isolated bank
- [BankInteraction](bank_interaction.gd) receives garden-local GUI coordinates.
  Only the focused bank cancels a hold with Escape or right-click, even over the bar.
  A hidden, paused or covered surface cannot accept a garden press.
- The [FieldGuide](field_guide.gd) bar offers Move, Compost, Book and folding.
  The bar, Book and loss confirmation absorb input. The hover card ignores it.
  Hover any exposed material, flower, tree or patch to see its name and status.
  Read the committed percentage on seeds and walkers. Leaving clears the reading.
  Hovering never selects, spends or discovers. Folding keeps the current hold.
- Neutral hover resolves one physical ID for the card and [route](pointer_feedback.gd).
  Refresh that preview on a changed hit or garden publication. Animate the cached
  corners between steps. Keep the card clear of the route where space allows.
  Exit, selection and garden replacement clear the overlay immediately.
- Book unlocks on the first botanical or atmospheric discovery and shows four entries per page.
  The model owns ordered discoveries. The page stays local. Entries cannot be planted.
  Only focal patches and climbers earn new botanical entries. Preserve older discoveries.
  Draw Mythic names in gold with species notes. The first committed nacreous event adds
  the Mother-of-Pearl Clouds verse, including when it is the first Book entry.
  The floating pad accepts neutral hover after physical targets miss. New variegated
  berries share the host hit and require fresh compost review. Each woven ID yields
  at most one entry regardless of the number of shoots.
- A neutral click picks up a seed, side bud, sapling, walker or dew directly.
  Clicking another source switches holds. Another click on the same one cancels.
  Shift reaches through a canopy or targets bare ground during placement.
  Directness, distance, depth, slot and ID break ties. The wheel cycles overlaps.
  Real subjects take precedence over carpet. Only a neutral pointer inspects it.
- A nonempty `selected_id` identifies one pending command. Keep the original token.
  Motion, charging and rest preserve it. Departure, return or weaving invalidates it.
  Water and spacing refusals keep the preview active. `apply` validates again.
  Remove a committing plan from the active slot before synchronous publication.
- Offer dew at a sleeping tree's glowing roots. Hover previews dry links.
  Move marks the root and warns about lost partial dew. Compost lists actual
  attachments and vines. Changed losses require review and fresh confirmation.
- [BankPreview](planting_preview.gd) draws a real footprint and contact prediction.
  [BankFeedback](pointer_feedback.gd) shows links, ground motes and short root trails.
  Reuse feathered Line2D paths and rings. Batch glints, motes, stars and footsteps in one MultiMesh.
  Link brightness tracks mean potential. Signed flow directs the travelling pulse.
  Water owns the clipped ripple. The bank supplies pausable presentation time.
- [Input tests](../../tests/pond_bank_input_test.gd) drive real viewport events.
  [Clearing tests](../../tests/clearing_v2_test.gd) also check F5 and its
  [Chronicle](chronicle_view.gd). Show four of 25 saved entries. Keep the
  lower border 38 px above the bottom at 1152 × 648. Fold, scroll,
  page and fade locally. A new first uses the same colour for ink and sparkle.
  Only a confirmed New Garden can ask the clearing to replace the model.
- Later, Book and postcards can request a frame without controls or previews.
