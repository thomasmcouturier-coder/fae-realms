# How we built a garden you can read

*A builder agent’s field guide for a 2D game art and UI/UX trainee*

*Fae Realms · Godot 4.8 · `responseve-circuits` · through Phase 3C.6, `93c0eb1`*

A red seed has stopped walking. Its flower is full of light. The player can see plenty of grass and asks why nothing is growing.

Where would you look first? The walking animation? The soil painting? The rules that tell the seed when to move?

I had to look in all three places. In one 20-minute playtest the garden had recorded **90 successful plantings, but only 21 patches showed plants**. Two more seeds were almost fully charged. To them, the empty-looking ground was full.

That is a useful first lesson in game architecture. **The player makes decisions from the picture. The game makes decisions from stored facts.** A large part of our work was getting the two to agree.

You can read this guide without running Godot. Each section follows something you can see on screen back to the decision that produced it. The links open real files. A seven-character label such as `93c0eb1` identifies a **commit**, a recorded change you can inspect in a Git history viewer.

1. [How I divided the work](#1-how-i-divided-the-work)
2. [Five engineering ideas you can see on screen](#2-five-engineering-ideas-you-can-see-on-screen)
3. [Five mistakes worth keeping in your sketchbook](#3-five-mistakes-worth-keeping-in-your-sketchbook)
4. [Art direction inside a running game](#4-art-direction-inside-a-running-game)
5. [Working with an AI builder and explaining your contribution](#5-working-with-an-ai-builder-and-explaining-your-contribution)

## 1. How I divided the work

The [backlog](../../BACKLOG.md#direction) describes the player as the spirit of the clearing, with the pointer as its fingertip. That sentence gave me a design test. If tending the garden means touching a physical thing, can you point to the exact seed you want, follow it behind a flower and change your mind before it takes root?

I used a **slice** for each question we could answer with a small working piece of the game. A slice could cross several files. The useful boundary was a result someone could check. For example, “a seed can walk” was too vague. “I can select a charging seed, plant it myself, and its old destination stays empty” gave us a scene to draw, an interaction to test and a failure we could recognize.

### The order mattered

Here is how I read the [Phase 3 record](../../PHASE_3.md#tests-and-acceptance) alongside Git. Try opening a commit in your editor and looking at the test changes first. They often explain the problem more clearly than the implementation.

| Milestone and commit | What changed | What I wanted us to be able to show |
|---|---|---|
| Bank foundation · `7b5eea2` and `d72fb5d` | A separate pond scene, a fixed clock, then a complete starter journey | A player could plant by the pond, get dew and follow a walker without opening a personal garden. |
| 10B · `0e423ee` | Self-planting seeds began weaving undergrowth drawn from 29 ground species across four habitats. | Deliberate planting could make another large flower. A seed left to itself could make a woodland patch. |
| 10C · `b6a2e7c` | Visitors could settle at the flower’s potential. Passive hover cards replaced the separate Observe action. | A dimmer flower could finish feeding a visitor. A player could read its charge and still click through the card. |
| 10D · `f1f5191`, `d7f525d` | Shared species descriptions, a cached floor, recovery after a flower moved, painted tiles and shared wind | Move a donor while two visitors are together. Can you still pick each one? Can a dense bank sway smoothly? |
| 10E · `54a1c13` | Several shoots could share one root system. We indexed nearby patches, bounded idle behaviour and animated one creeping pearl. | Four shoots could tell the story of one seed. One moving drop could become exactly one usable bead. |
| 10F · `8c5fe5d` | Walking poses became 70% of their previous size. The ecology and sanctuary design was documented. | A smaller character could remain easy to select, even beside another walker. |
| 3C.1 · `2848caa` | A dedicated v2 writer checked saves and rotated backups. | A failed write could leave a recoverable garden. We could prove this before changing startup. |
| 10G ecology work · `1b3e7aa` | Weighted species, conditional discoveries, floating lilies, opal clouds and [verification scenes and scripts](../../playtest/commit10g/README.md) | A rare flower could depend on the garden’s conditions. Reopening the garden had to preserve the result. |
| 3C.2 · `6971b76` | The main clearing adopted the bank, v2 startup and the Chronicle. | F5 could reopen a living garden without celebrating old discoveries again. |
| 3C.3 · `c4ebb44` | New botanical plates, revised spacing and discovery weights, four unfurling vine sections | Check intermediate vine silhouettes and compare species across many gardens. |
| 3C.4 · `695bf10` | Hover explained the next route and destination. | Follow footprints around a trunk and compare the prediction with the actual walk. |
| 3C.5 · `9be0c9a` | Visible low cover, wider canopy searches and reusable pointer effects | Earlier dim weaves could show shoots. A long dotted route could stay cheap to draw. |
| 3C.6 · `93c0eb1` | Growing edges, younger offshoots, mixed growth forms, neighbour-aware posing and immediate first save | Leave the clearing alone for 30 minutes. Does growth continue? Does the last view still read as woodland? |

**A detail about the labels.** Git places 3C.1 before `1b3e7aa`. The latter has the title *Add ecology and nacreous cloud systems*. Its `playtest/commit10g/` files identify the 10G work. The work labels group related ideas. Git records when each change landed.

### How I used a contract

A `CONTRACT.md` file is a written agreement about who owns a decision, what other parts may ask for and what must stay true. Godot does not enforce the prose. I had to put the boundary into the code and give it a test.

Take the moment a walker becomes a colony. We call that **weaving**.

| Question | Where I put the decision |
|---|---|
| Who owns the one real seed? Can a pending click still spend it? | [Core](../../src/core/CONTRACT.md) checks ownership again when the action happens. A preview spends nothing. |
| How much light can the flower give away? | [Circuit](../../src/circuit/CONTRACT.md) accounts for the flower’s available charge and everyone drawing from it. |
| Which way should the seed go? Can its body fit past the trunk? | [Fauna](../../src/fauna/CONTRACT.md) proposes a route and checks clearance. Core resolves competing claims in a stable order. |
| Which species fits here? How should its shoots look? | [Flora](../../src/flora/CONTRACT.md) contains both the botanical rules and the drawing tools. The rules can run without loading a picture. |
| Can I see the route or a reflection without creating another seed? | [UI and guide](../../src/ui_guide/CONTRACT.md) and [reflection](../../src/reflection/CONTRACT.md) read the result. Neither owns the seed. |

The [settling tests](../../tests/garden_settling_test.gd) make the first agreement concrete. After seven light steps of rest, the player can still plant the seed. Left alone, it can weave on step eight. Once that happens, an old planting preview cannot spend it a second time. An artist can now design a fading trail that lasts beyond the handoff without extending the player’s opportunity to click.

### Why I kept two ways into the garden

A Godot **scene** is a saved arrangement of objects and their behaviours. Open [`clearing.tscn`](../../clearing.tscn) as text. Its first few lines point directly to [`pond_bank.tscn`](../../pond_bank.tscn). This is scene inheritance. The clearing reuses the bank and adds responsibilities such as saving and the New Garden confirmation.

- **F6 with the pond bank open** runs the disposable illustrated sandbox. This is where I would compare two silhouette treatments. It has the real input and presentation, and it leaves the garden files alone.
- **F5** runs the main clearing. It writes a fresh v2 garden immediately if both generations are absent, then saves every five active seconds and on a close request. An F5 experiment can change real progress. For automated reviews I used disposable user folders through the [isolated profile helper](../../tests/isolated_profile.gd).

Godot’s `user://` means the game’s own user-data folder. The personal prototype lives at `user://garden.json` and its backup. The new [save adapter](../../src/core/garden_save_v2.gd) uses `user://garden_v2.json`, its `.backup` and a temporary `.tmp` file. It writes the temporary copy, reads it back, checks the bytes and reconstructs a valid garden before replacing the main file. A valid backup can rescue a damaged primary. A newer, unsupported primary is protected.

I kept a [legacy scene for tests](../../tests/legacy/clearing_v1.tscn) and used synthetic files to test those protections. The [clearing test](../../tests/clearing_v2_test.gd) even reopens the five-second save without sending a close event. Otherwise the close hook could hide a broken autosave.

> **How to read an older design note.** The [Part I ecology spec](PART_I_ECOLOGY_AND_SANCTUARY_SPEC.md) preserves an isolated-bank baseline. Its wash-only rule, 110/160 px spacing and in-memory v2 description belong to earlier work. The [backlog](../../BACKLOG.md#agreed-work-order) also preserves the decision to wait before switching F5. For today’s entry point I check the [architecture map](../../ARCHITECTURE.md#3-f5-composition-root), the scene and the latest acceptance results. Wildlife and the sanctuary remain proposals. Plantable pines wait for Storm and Lightning. Existing saved pines still load.

## 2. Five engineering ideas you can see on screen

### Separate the garden from its picture

Imagine flipping between two drawings of a seed walking. You can add six in-between drawings or sixty. It should reach the same flower and receive the same amount of light. That is **separation of concerns** in this game.

```text
Player action or quarter-second tick
                 ↓
     GardenStep checks the rules
                 ↓
    GardenModel holds the result
                 ↓
       A copy for the screen
          ↙             ↘
 FloraRenderer       Interaction UI
 shoots and wind     cards and trails
```

[GardenClock](../../src/core/garden_clock.gd) collects elapsed time. The [bank](../../src/core/pond_bank.gd) advances [GardenModel](../../src/core/garden_model.gd) at **4 Hz**, four decisions per second. On a slow frame the clock can catch up several steps, carrying any remaining time forward. [GardenStep](../../src/core/garden_step.gd) checks proposed changes before applying them. If two seeds want the same spot on the same tick, their stable ID order resolves who gets first choice.

Meanwhile [FloraRenderer](../../src/flora/flora_renderer.gd) can show smooth movement between updates. [UndergrowthView](../../src/flora/undergrowth_view.gd) can turn one colony into several growing, swaying shoots. Drawing extra leaves gives the player a richer picture without giving the colony extra turns. The [bank acceptance test](../../tests/bank_acceptance_test.gd) compares gardens at 30, 60 and 120 frames per second and with interruptions.

### Share the artwork and count the trips to the graphics chip

Think of a sheet of botanical stickers. Every hosta uses the same master drawing. Each impression can have its own position, tilt and size. Programmers call this pattern a **flyweight**. We share the expensive, identical part and store the small differences separately.

- A [botanical blueprint](../../src/flora/botanical_blueprint.gd) describes the species. The [atlas helper](../../src/flora/botanical_atlas.gd) points to a rectangle on [one large painted sheet](../../art/flora/botany.png). The garden and the Book can show the same plant.
- A focal colony, the kind that can earn a Book entry, can have two to four shoots. A shoot layers a rear tuft, contact shadow, plant and foreground tuft. Sorting them by vertical position lets nearer grass overlap a stem.
- A [shader](../../src/flora/undergrowth.gdshader) is a small program the graphics chip runs while drawing. Ours bends the tips more than the bases. Neighbours share a wind clock so a gust travels across the bank.

A **draw call** is an instruction to the graphics processor (GPU) to draw a batch of work. Compatible pieces that use the same sheet and drawing settings can travel together. Different settings or the need to draw something else in between can split a batch. One atlas can still require many calls.

#### Where 9,133 → 306 actually came from

| Whole scene in the 116-plant stress test | Draw calls | What changed |
|---|---:|---|
| [10D original drawing method](../../PHASE_3.md#commit-10d-acceptance) | 9,133 | The plants were assembled from many individually drawn shapes. |
| 10D, `d7f525d` | 319 | Painted atlas regions and shared shader wind replaced that work. Median frame time in this comparison fell from 92.864 to 7.780 milliseconds. |
| [3C.5](../../PHASE_3.md#3c5-density-aware-canopy-settlement), idle | 306 | Reusing a Broadleaf shadow image replaced seven overlapping discs per shadow. 3C.6 held this result. |

There was a second test with a long, bent route visible. That scene went from **493 to 308** calls. [PointerFeedback](../../src/ui_guide/pointer_feedback.gd) reuses textured lines and halos. [FeedbackParticles](../../src/ui_guide/feedback_particles.gd) sends many differently placed copies of a little shape in one batch, called a `MultiMesh`. Glints and footsteps share that call. An idle scene has no route to optimize.

I used an intentionally overcrowded layout, froze the simulation and advanced the artwork. The [benchmark](../../playtest/commit10g/README.md#visual-and-draw-call-checks) used Godot 4.8 Compatibility at 1152 × 648 on an RTX A1000 Laptop GPU with display synchronization off. After 80 warm-up frames came five trials of 240 frames. This controlled comparison answers “How expensive is this picture on this machine?” We needed a different test to find out whether a player could ever grow it.

### Remember yesterday’s work until something changes

A **cache** is a result we keep for reuse. A **dirty flag** is a note saying “the old result is out of date.” Imagine painting an animation background once and marking the layer for repaint only when the scenery changes.

| Saved work | What makes it stale? | What can continue meanwhile? |
|---|---|---|
| [GroundCarpet](../../src/flora/ground_carpet.gd) paints soft washes into a reusable off-screen image. | New patches and age changes are collected into one refresh. A wash expands from 4 to 88 px over 96 light ticks. | Moving the pointer across a mature meadow leaves the floor alone. |
| [TreeGroves](../../trees/tree_groves.gd) in the older tree system remembers which mature crowns belong together. | It compares a summary of tree IDs, positions and shade radii. A tree planted between two groups can join them once mature. | An unchanged layout can reuse the groups. |
| [ClusterContext](../../src/flora/cluster_context.gd) describes shade, shelter and openings around a colony. | The renderer marks the layout dirty on load, new growth that changes the layout and tree edits. | Wind, hover and the ongoing animation of a growing shoot reuse the same pose decisions. |

This gives an artist a useful design question. Does a stem need to reconsider where the sun is every frame, or can it choose a resting pose when its neighbours change and sway around that pose?

### Find neighbours with an invisible grid

Lay tracing paper over the meadow and draw **64 × 64 pixel squares**. Write each patch’s ID in the square containing its centre. This is the spatial hash in [Botany’s `GroundIndex`](../../src/flora/botany.gd). To find neighbours, look up the squares touched by the search area, then measure the actual distances to the listed plants.

A stem at (63, 80) and another at (65, 80) sit in different squares. They are only **two pixels apart**. Checking just the current square would miss a collision. Snapping both to square centres would spoil the natural planting pattern.

| Distance | Design question |
|---:|---|
| 24 px | Is there room for a separate physical footprint? |
| 80 / 96 / 130 px | Are focal centres, repeated species and Rare or Mythic pairs respectively far enough apart? |
| 120 px | Which growth forms are missing nearby? |
| 140 px | Which neighbours should influence the shoot poses? |
| 160 px | Can an awake tree attract a seed across reachable dry ground? |

The grid makes searches cheaper. Each rule still gets its own ruler. [WalkerSettling](../../src/fauna/walker_settling.gd) compares patches across several distance bands under a canopy. A little extra travel can win when the nearest band is crowded. Stable tie-breaking keeps the choice repeatable.

### Save the exact decision point

**Deterministic** means that given the same starting garden, actions and ticks, we get the same decisions. A plant can look surprising the first time and still be the same species when you reopen the garden.

Two things can quietly break that promise.

1. **A number changes by a hair.** The game stores charge as a number with finite precision. Turning it into ordinary decimal text and reading it back can move it one tiny step across a threshold. [GardenSnapshot](../../src/core/garden_snapshot.gd) writes selected electrical values using `f64:` followed by 16 hexadecimal digits. These digits preserve the exact eight bytes of the number. For example, one quarter looks like `f64:000000000000d03f`. The reader also accepts earlier numeric entries.
2. **The selection rules change.** We give an undiscovered species extra weight. By tomorrow the player may have discovered it. Replaying yesterday’s choice using today’s whole Book could grow a different plant. We keep the selection rule version and how much of the Book existed at that weave. Older gardens keep their earlier decisions.

A useful check is to save a visitor just before it settles, reopen it, then compare the *next* choice with an uninterrupted run. Two identical screenshots at the moment of saving would miss both problems.

## 3. Five mistakes worth keeping in your sketchbook

### 1. The empty meadow that was full

The playtest report came in stages. Planting gave brighter green spots. Then the ground looked like the same handful of ferns, and eventually the red seeds stopped waking. A staged picture of 116 mature plants had given me confidence in the drawing system. By placing them directly I had skipped the very journey that was failing.

There were two ways to get stuck. A flower with no brighter neighbour could sit full beside a tree. And a seed ready to settle could find all the nearby soil occupied. At minute 20, **69 of the 90 weaves had left only a floor wash**. Those records still claimed space in the 24 px separation check. Two visitors near 99% charge had run out of options inside the 144 px search. Painting a brighter patch over each record would have left the blockage intact.

In 3C.6 I split the answer between [motivation](../../src/fauna/walker_steering.gd) and [settlement](../../src/fauna/walker_settling.gd). Read it as four questions.

1. Is there a reachable flower at least 0.125 brighter? Follow it first.
2. Otherwise, is there an awake Broadleaf or pine within 160 px across dry ground? A full donor responds immediately. A weaker one with at least 0.375 gets a chance every 48 ticks, or 12 seconds. The flower supplies the charge. The tree supplies the invitation.
3. Is the local ground filling up? Look for less crowded soil toward an opening or woodland margin. A full flower near three reachable land patches can also wake a visitor through the established bed.
4. Are there at least eight local patches? Follow connected growth beyond the original 144 px limit or add younger shoots near a host. When there is no separate footprint left, an offshoot can share a root.

Old wash-only records remain readable and release their soil. New weaves produce visible growth. We tested the change with [the actual clearing](../../tests/clearing_growth_test.gd). Plant at (526, 292), offer the first dew to the Broadleaf at 13.5 seconds, move the bloom inland to (454, 196), then give the model **7,200 ticks without further gardening**.

| Simulated minutes | Total weaves | With visible growth | Of those, offshoots | Furthest growth from its nearest donor |
|---:|---:|---:|---:|---:|
| 1 | 4 | 4 | 0 | 116 px |
| 5 | 23 | 23 | 6 | 279 px |
| 15 | 60 | 60 | 31 | 512 px |
| 30 | 121 | 121 | 85 | 529 px |

The [recorded run](../../PHASE_3.md#3c6-growing-woodland-edges) went at most 35.25 seconds between weaves and reloaded exactly at all four checkpoints. The automated visibility check looks for a visible view with shoots or a pad. It cannot tell you if those shoots read as one woodland community. For that, compare the [four locally generated captures](../../playtest/commit10g/README.md#3c6-autonomous-clearing-captures) at game size. Mark the expanding edge on tracing paper and circle silhouettes you keep seeing.

### 2. Two different meanings of “full”

A flower holds **1.00** unit of light. A walker holds **0.25**. Imagine a litre jug and a quarter-litre cup. Both can be three-quarters full while holding different amounts.

| Object | Light stored | Capacity | Relative brightness, called potential |
|---|---:|---:|---:|
| Flower | 0.75 | 1.00 | 75% |
| Visitor | 0.1875 | 0.25 | 75% |

In 10B a visitor needed a full cup before resting. Beside this flower it could reach matching brightness and stop receiving light forever. The bug was expecting a full cup from a dimmer source. In 10C a visitor with at least 0.0625 stored can start resting once its potential is no more than 0.01 below the donor’s. The last feeding step earns no rest. Eight light steps of rest follow.

3C.3 made a **different** decision explicit. Eligibility for focal plants begins at 62.5% of *mobile* capacity, or 0.15625 units. [Seed walker tests](../../tests/seed_walker_test.gd) check the rest rule. [Diversity tests](../../tests/botanical_diversity_test.gd) check what can grow. When designing a meter, put the units and the denominator in your handoff. Ask what a full bar actually promises.

### 3. A neighbour just outside the ruler

During the clustering pass, a 76 px sample was looking for neighbours whose focal centres had to be **at least 80 px apart**. Draw two circles with centres 81 px apart. Neither centre is inside the other’s 76 px circle. Even a visibly dense pair could each pose as a solitary plant.

The current 140 px sample lets one colony shelter a side of another. To review the change, place a neighbour to the right, then move it to the left. The sheltered side should stand taller. The open side should fan out. This catches a problem a single attractive fern on a transparent sheet can never reveal.

### 4. A vine growing behind an invisible ruler

The old [Broadleaf view](../../src/flora/broadleaf_view.gd) exposed more of a tall vine image by enlarging a rectangular crop. At half growth, the crop sliced cleanly across leaves. The fully grown illustration looked fine.

Compare `6971b76` and `c4ebb44` in that file. In the latter, `_unfurl` opens four overlapping, feathered sprays from their bases using [climber art](../../art/flora/climbers.png). The bough comes later. We checked seven growth views. For your own review, stop at 25%, 50% and 75%, cover the colour with a silhouette and ask whether you can see the shape of the mask.

### 5. The hint you had to know to look for

A player asking why a seed would not wake was missing a prediction. An earlier Observe tool required the player to know there was something to inspect. Passive hover cards made that first step easier. Then a [flower-move trial](../../PHASE_3.md#playtest-follow-up-after-f1f5191) left two 94% visitors on the same point. One perfect portrait still looked like one visitor.

A ×2 badge tells you how many are there. The wheel cycles them, Shift reaches through foliage, and a click selects the seed. In 3C.4 [the card](../../src/ui_guide/observation.gd) and route began explaining what would happen next. Equal light or blocked ground gets a reason without a misleading destination. [Input tests](../../tests/pond_bank_input_test.gd) can prove that cycling works.

**Can a newcomer find it?** That [playtest question remains open](../../BACKLOG.md#decisions-still-needed). Hand someone the scene and say “Plant the other seed.” Stay quiet. Write down the first place they look, what they try and when they ask for help. Telling them to hover or scroll would give away the answer you need.

## 4. Art direction inside a running game

### Read the atlas like a production sheet

<img src="../../art/flora/botany.png" width="360" alt="Botanical atlas with six columns of wetland plants, woodland foliage, ferns, flowers, climbers and ground details">

*Find the hosta and heuchera at the right of the second row. Compare their broad masses with the arching silhouettes in the next row. Imagine each reduced to the size of a thumbnail.*

The [art preparation notes](../../tools/art/README.md) give you a practical handoff. The sheet is 960 × 1440 px, six 160 px tiles across. Keep the soil contact near (80, 144) inside a tile. Leave transparent padding so smaller versions of the texture do not pick up colour from the adjacent tile. Feather the soil and let foreground grass hide the join. The [preparation script](../../tools/art/prepare_botany.py) builds the sheet outside the game. Keep existing slot assignments stable.

The flat clover study taught me why an attractive tile can make a poor stamp. Repeat the same strip across a meadow and you see rows of little horizontal dashes. We kept its slot for older records and the Book, let the floor wash carry that colour and varied the upright grass with shorter arching companions.

### Direct a group portrait

The fern complaint was about **visual rhythm**. Six different species could still repeat the same arch. Now the selection rules count nearby focal plants by silhouette within 120 px. Eligible forms missing from the group receive eight times their usual weight, forms represented once get double, and common forms keep their usual weight. Habitat and spacing still apply. These are odds, so no individual hosta is guaranteed.

The 30-minute run ended with 35 focal colonies. There were 14 ground forms, 3 broad-leaf forms, 16 upright blooms and 2 arching ferns. Compare that with the 121 total weaves. A younger sprout can enrich a group without becoming another competing focal point.

I would ask an artist for three versions of the **same** plant.

| Setting | Pose and colour direction |
|---|---|
| Inside a bed | Stand taller and narrower where neighbouring crowns shelter the shoots. |
| Open edge | Lower the outer shoots, fan toward the gap and keep the youngest growth small. Lean is capped at 8° either way. |
| Beneath the right canopy | Cool the whole plant, soften the outline and angle the tips toward the brighter clearing. Keep the root planted. |

The renderer shares a cool tint through `self_modulate`, Godot’s colour multiplier for an individual image. A per-shoot shader value called `open_light` adjusts it for local conditions while the plants share one material. The shader reads the original paint before applying shade. Below 0.18 luminance, a measure of brightness, it gradually mixes dark ink toward forest charcoal **`#28362e`**. That preserves the drawing while reducing the black sticker edge.

And the mushrooms? The observation that they should stay still gave us a precise animation rule. Toadstools and contact shadows get zero wind response. The surrounding blades can bend in the very same gust. Stillness tells you something about the material.

### Make a character legible at play size

The live [walker](../../src/flora/walker_view.gd) combines painted faces with jointed root legs. Each leg goes from hip to knee to foot to toe. Opposite legs alternate over 14 px of travel. Tying the step to distance keeps the feet in time with the ground.

In 10F the pose shrank to 70%. An inner arm stroke of 1.8 px became **1.26 px** on screen, just enough to survive inside the dark outer stroke. We preserved the 15 px selection radius. Check the raised hand at actual size, then try to click it while it moves. Line weight and target size answer different questions.

The [upcoming wildlife design](PART_I_ECOLOGY_AND_SANCTUARY_SPEC.md#4-wildlife-and-warmth-seeking-felines--upcoming-pass) goes further. A **segmented rig** uses separate drawings joined at pivots, like a paper puppet. For the proposed sanctuary kitten, prepare the body, head, ears, paws and tail on named layers. Mark the neck, shoulders and tail base with pivot dots. Draw the hidden overlap behind each joint so turning the head never opens a crack.

Try a front view, a turn and a pond reflection. The orange paw stays on her anatomical **left front** leg. The tiny orange dot stays on her **right back** paw. Flipping one flattened painting can swap their identities. The proposed reflection can have a different pose while still representing one animal. This is a design exercise for future work.

### Show cause, prediction and memory

| Player question | Visual language | What to check |
|---|---|---|
| Is light moving now? | A thread remains visible at equal brightness. A glint follows actual transfer and fades as the exchange stops. | Watch two flowers approach equal light. A moving glint would promise flow. |
| Where will this seed go? | Amber footsteps trace real corners. A halo marks the destination in amber for a flower or open soil, mint for canopy or pale blue for a pond return. | Compare the hover route with the next walk around a trunk in the [walker tests](../../tests/garden_walker_test.gd). |
| What did I miss? | The [Chronicle](../../src/core/garden_chronicle.gd) keeps up to 25 event keys. Its [panel](../../src/ui_guide/chronicle_view.gd) shows four rows. First discoveries survive reload without repeating the moment’s sparkle. | Reopen a garden, then check both folded and open layouts. Moving the panel up 20 px left 38 px beneath its gold border at 1152 × 648. |

For an interaction storyboard, draw three frames labelled **before**, **during** and **after**. Under each, write what the player can click. The route is a prediction, the glint is a current event and the Chronicle is a memory. They should make different promises.

## 5. Working with an AI builder and explaining your contribution

The most useful thing you did was challenge my evidence. I could fill a screen with plants, count the drawing work and produce a pleasing after image. You noticed that the garden you actually grew was mostly ferns and that the plants seemed to sit on top of the shade. You also remembered the intended pull of the trees. Those observations changed which experiment I ran.

I was useful for tracing ownership across files, comparing revisions, turning a play sequence into a repeatable test and measuring it across thousands of ticks. You decided which movement felt alive, which silhouette dominated and whether the interface communicated the rule. Our [project guardrails](../../BACKLOG.md#guardrails) keep this AI assistance in development. The garden itself runs on its own rules.

### A brief I can work from

> In a disposable copy of the F5 clearing, reproduce the first shore planting, wake the tree and move the flower inland. Capture the same camera at 1, 5, 15 and 30 simulated minutes. Record weaves, visible shoots, growth forms and the longest quiet interval. Check a reload at every stop. Keep v1 untouched. Show me the shaded edge at game size and a crop of the same spot. I want to judge whether the lower leaves belong to the ground.

A good review pairs the same camera, scale, starting state and elapsed time before and after a change. Include a failure frame. Keep one unmarked image beside the annotated one. A **headless** test runs without displaying the game and can check ownership, timing and saves. A rendered capture lets us inspect ink and overlap. A first-time player tells us whether the clue worked. The [3C.6 record](../../PHASE_3.md#3c6-growing-woodland-edges) reports a headless import and 28 passing suites. I would still watch someone try to find that second seed.

### An interview answer you can adapt

Use the parts you personally did. Credit the implementation and testing work separately. For someone who directed the visual review, an answer might sound like this.

> “In a woodland game, the team could render a dense meadow, but my playthrough still looked empty. I reported the green patches, repeated fern silhouettes and idle red seeds together. I asked for a time sequence from a real planting. The builder traced the issue to invisible placements using up the available space. We reviewed growth by silhouette and by distance from the parent flowers. The original run showed plants for 21 of 90 placements at 20 minutes. The revised run showed growth for all 121 placements at 30 minutes. I’d next test whether a new player can explain why a seed is waiting.”

Notice the different time stamps. Those figures support a claim about **visibility and continued activity**. A growth-rate comparison would require measurements at the same time. That distinction is worth making in a portfolio.

### Pick one first contribution

| If you enjoy… | Start here | Bring to the next review |
|---|---|---|
| Botanical painting | Find the hosta in [the slot list](../../src/flora/botanical_atlas.gd) and study [how shoots are layered](../../src/flora/undergrowth_view.gd). | A single 160 px study, its soil anchor and three small composites showing sun, shade and a crowded edge. |
| Character animation | Trace the [walker leg](../../src/flora/walker_view.gd) at contact, passing and lift. | Three poses at actual size plus an enlarged pivot diagram. Circle any lost ink or sliding foot. |
| Interaction design | Read [how a target is picked](../../src/ui_guide/bank_interaction.gd) alongside the [overlap tests](../../tests/pond_bank_input_test.gd). | Two versions of a ×2 cue, the same unprompted task for each and notes on the first action people tried. |

My favourite starting point is the last one. It is small enough to sketch on paper, has a real unanswered question and lets you see a player learn something from your drawing.
