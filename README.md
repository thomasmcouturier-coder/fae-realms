# Fae Realms

## Play the clearing (F5)

Open the project in Godot 4.8 and press F5. [The clearing](clearing.tscn)
saves to `user://garden_v2.json` every five seconds and when the window closes.
It can recover from its own backup. Your original v1 garden stays untouched.
New Garden asks for confirmation and saves the current garden before starting over.
The next autosave can replace that backup.

The old root at lower left offers a pine. Plant it near linked flowers to make
a needle bed where Ghost-Pipes can grow. First discoveries, awakenings and
other milestones sparkle in the garden. Read the matching lines in the Chronicle.
Click its title to fold it. Scroll or use the arrows to browse the latest 25 entries.

For a fresh practice session, open [pond_bank.tscn](pond_bank.tscn) and press F6.
The practice bank has no disk saves, pine starter or Chronicle.

### Plant and tend

Touch the little crowned red seed in its cup, then click open moss. The circle shows
where the roots will fit. A pale turquoise shoot towards the water means
a grown bloom could reach the pond here. Try the sapling beside the sleeping
tree, too. You can plant anywhere the roots fit.

- A broken circle means the spot is blocked. Try again with the same seed.
  Escape or another click on that seed cancels. Click a different one to switch.
- Hover to inspect a flower, walker, seed, tree or patch. Shift reaches through
  foliage and the wheel cycles overlapping sources. Fold the guide to reach
  the moss behind it.
- The bank runs in full light at 4 Hz. Flowers and trees grow in eight seconds.
  A parent ripens another seed or sapling in twelve. Mature flowers can link.
- Try planting the first red just above the pond where the turquoise shoot
  appears. At maturity, look for a crescent in the reflection and a violet bud
  on the flower. Click the bud, then open moss to grow a moonbell. Its own
  violet seed ripens in a delicate, open husk.
- Watch the water and leaf each give up half a drop. Once the halves join
  and settle on the leaf, click the finished bead. Hover over a sleeping
  broadleaf. The dotted circle shows its 160 px reach. Dashed lines predict
  which neighbours its roots can reach over dry ground.
- Touch the golden roots to spend the bead. Watch the light reach the crystals.
  The flower needs fresh discharge into the pond to grow another bead.
- **Move** carries the plant and everything it holds. Pick the plant, then
  open soil. A finished bead travels with it. Unfinished dew evaporates if the
  flower leaves the shore. A warning appears before you move it.
- **Compost** marks one root and lists what will go with it. Choose **Keep**
  or **Confirm compost**. If the list changes, review it again. Escape cancels
  a pending action. The old root offers a replacement after four seconds of
  light without a living red, broadleaf or F5 pine. Moonbells return through shore reds.
- **Book** opens after your first botanical or atmospheric discovery.
  See [Garden interactions](INTERACTIONS.md) and [the Phase 3 notes](PHASE_3.md).

<details>
<summary>Original v1 experiments, retained for the legacy test fixture</summary>

### Original clearing

For a working catalogue of objects, effects and open interaction questions,
see [Garden interactions](INTERACTIONS.md).

Move the fairy with the arrow keys. A new garden starts with three flower
seeds, plus another flower seed and a sapling to collect from the ground.
Click Flower or Tree in the planting bar, then click the ground near the fairy.
The bar shows the available resources and explains when a spot cannot be used.
Planting does not consume a resource if the spot is invalid. Existing gardens
keep their saved inventories and pickups.

New plants grow for about 8 seconds before they mature. Mature flowers and
trees produce their own seeds or saplings at random intervals of 30-60 seconds.
Each plant can have one uncollected ordinary drop; walk over it to collect it.
Existing extra drops in older gardens remain available until collected.
These prototype timings can be adjusted on the Clearing node in the Inspector.
The fairy flies through trees, and a tree finishes growing even if she is near
its trunk. Trunks still matter for planting space and seed paths.
Flowers can grow close to the trunk and underneath the crown; trees still need
space between their trunks. Several trees near the pond gradually give it a
woodland shoreline with drifting mist, light and occasional wildlife.
Several light shafts share one selected canopy opening; a deer and bird visit
intermittently once at least two mature trees are near the pond. A tree or pine
in front of the water changes to a low, mossy root form if its growing artwork
would obscure the pond. Its roots are still the place to click for interaction.
Nearby trees add overhanging branches. The original tree artwork returns when
it no longer overlaps the water. These changes are visual, do not move the
tree or alter its gameplay, and remain early placeholder art.

As a provisional grove experiment, a mature tree near an earlier mature tree
gradually changes to a different broadleaf or pine silhouette. Its artwork
depends on the number of nearby mature trees, their positions and its own
position; it returns to its ordinary form when no earlier neighbour remains.
Dense pine patches mix full canopies, slender pines and open boughs, so adding
trees no longer makes every younger pine sparse.
Younger grove artwork is about 80% of the elder's height. Plant order supplies
the best available age approximation in older saves.
Mature trees linked through each other's shade radius form one grove, so a
single tree can join two patches. Grove size shapes every member gradually:
from three trees the open edge reaches into the gap, and each further tree up
to seven deepens the wood. Sheltered trees grow taller (pines into slender
pillars) or wider (broadleaf crowns interlock), their lower foliage takes a
cool shade, and soft shadow pools beneath them; the local elder stays tallest
and open edges stay lighter. This is purely visual. A tree keeps the form it
took from its own neighbours while still changing as distant trees join.
Grove trees can add connecting ground cover, blinking eyes and a small bat.
At an awake pond with at least two nearby mature trees, a frog and glowing
fish appear and take turns performing occasional decorative antics. Shade,
planting space, selection and pond framing are unchanged. The artwork and
antics need review at play scale.

Trees tint nearby flowers blue to demonstrate shade.

### Observing the garden

Select **Observe**, then click a flower, tree or pond to see its current state.
Watered flowers show droplets and damp ground. When charged, the ordinary flower
withers down and a new form pops up in its place: a red bloom with a round jaw,
twin hanging moonbell pitchers, or a three-lobed woodland trap. The forms never overlap.
Their teeth, tongues and lavender motes are decorative: the plants do not bite
or consume anything. As soon as a flower is no longer energised, the charged form
withers and the ordinary flower grows back.
The pond sends magical moisture through connected flowers, not
visible streams or new ponds. Rain waters flowers too.

Lightning charges awake trees. Up to three nearby mature flowers receive that
charge, which continues along their threads. It helps special woodland seeds
develop faster, but does not affect ordinary seed production. Ferns and lilies
grow slowly around a broadleaf tree's roots while it holds charge.

Trees are alive before they are magically awake: they grow, provide shade and
produce saplings. Twilight dew awakens their magic; lightning charges that
magic later. This distinction is an experiment, not final story lore.

### Pine experiment

The first lightning strike on an awake tree reveals a pine sapling. Collect it
and plant it using the Pine button. Mature pines produce more pine saplings and
can also be awakened with dew. When a mature pine has a mature flower within
its shade, without the pond between them, curly ferns, berries and mushrooms
gradually appear beneath it. They fade if no eligible flower remains and return
when one grows nearby again. This natural response needs neither dew nor
lightning. The plants are decorative, not harvestable.

### Unlocks, hints and the ending

When a seed is selected, its see-through plant preview follows the pointer;
valid spots are softly outlined, while distant or blocked spots are greyed out.
Planting spends one seed and keeps that kind selected; click the selected option
again to switch back to Observe. Waking the first tree sends a brief ripple to
show the longer reach.
Closing the first flower ring around the pond wakes the seeds: from then on they
walk. One line above the messages hints at the next step. When the cocoon hatches,
a short ending moment plays and the **Book** of pressed flowers can save a
postcard of the whole forest, the pond, or a chosen plant into the user data
folder. Gardening goes on afterwards.

### Walking seeds

The little seed store is at the lower left. Once seeds are awake, new ordinary
flower seeds ripen on the flower and walk to the store instead of falling nearby,
and ripe woodland seeds do too. They set off quietly. Seeds already lying on the ground stay where they
are. Seeds reaching the store join the normal inventory; there is no separate
store inventory. A walking seed is kept even when its kind already has
12 in inventory.
Walking seeds avoid water and tree trunks. A nearby charged flower
can attract a seed for a short visit. When two visits overlap, the seeds circle
the flower for 12 seconds, drawing other nearby walkers towards the gathering.
Lightning makes walkers near it run away briefly before continuing their
journey.

If a third seed joins while the flower is still charged, the three tread a
**seed ring**. A ring no longer needs the flower's charge. It waits for three
storms to end; if lightning has not struck it by then, its seeds move on to the
store. Lightning picks a seed ring as readily as an awake tree. Seeds in a ring
are devoted: they ignore strikes elsewhere. The first strike makes the ring a
lasting altar. Later lightning only advances it when a drop of twilight dew is
waiting there. Each gift hatches a lanternwing, and the first three gifts raise
the altar's three arches; lightning without a gift makes no further progress.
A flower whose seed waits in a ring grows no new one until that seed is
collected; a ring holds up to six seeds. Seeds in a ring are collected by
walking over them. Unstruck rings end when their last seed is gone; lasting
altars can be removed separately from their flowers. Rings and altars survive
saving and reopening; the short two-seed circles do not.

### Altar gifts, lanternwings and the Drizzelknot

1. Select Dew and click an altar while standing near it. One drop waits there.
   The next lightning strike goes to the gift before anything else.
2. The sky takes the gift: a stone arch rises and a **lanternwing** hatches. Its
   wing pattern is drawn by a small chaotic system from the flower's kind, the
   directions of its light threads, the number of ring seeds and which gift this
   is. The third gift completes all three arches, but does not open the gateway.
   Only a later answered lightning opens the ley-line nexus. It appears once per
   territory; dismantling it frees that place for another. There can be at most
   three lasting altars in a territory. When all three places are taken, seeds
   may still gather into rings, but lightning will not answer a new one. While a
   nexus is open, lightning on another completed altar does not queue or count.
   Later gifts still hatch more lanternwings without adding arches.
3. Lanternwings sip light from flowers that a charged tree feeds and leave it on
   a dark flower for 40 seconds, even across the pond. That light stays on the
   flower instead of flowing along its threads. Between errands they flit among flowers and
   awake trees. After about 50 seconds out, the flock has a 90-second rest window,
   including travel, near a grown tree's trunk. They prefer a grove, falling back
   to a lone tree if there is none. Two or more settled together in a grove give
   off a soft shared light. A lanternwing already carrying light finishes its
   trip first.
   When a flower loses its charge and returns to normal, it rests from
   lanternwing light for five minutes of play. Lightning and its usual flow
   through the web still work. Remaining rest time survives saving and reopening.
4. Once there are three lanternwings and a charged tree, they fly to the
   brightest one and spin a cocoon in its crown (on the roots by the forest
   lake). The rest of the flock keeps flying. Only one cocoon is spun at a
   time, and none while a Drizzelknot lives in the garden.
5. A later storm wakes it: a **Drizzelknot**, a small floating rain cloud, climbs
   out, and the three lanternwings return. The cloud's puffs, colours and three
   wisps are shaped by its parents' wing patterns. It can pass behind plants
   without being blocked. It takes curved paths to dry flowers and dawdles
   after showers. When the forest lake has sunrays, it sometimes detours to
   the pond and lingers in a sunbeam long enough for a rainbow to form.
   With no flower or sunbeam to visit, it dawdles near the fairy.
   Every 20 to 45 seconds a thin bolt teases a walking seed below it; the seed
   runs off but is never lost, and ring seeds are left alone. It stretches when
   observed. Only one can hatch at a time.

When a nexus opens, the whole altar becomes a compact stone-framed space with a
circular portal, warm corona, branching light and a glimpse of another world.
The flower leaves a tiny stone mark. Its threads stay tied to the gateway,
carrying water and charge. If it was part of the pond ring, the gateway takes
its place and the sky keeps its colour. Only living flowers make new links
and sigils. Dismantling the gateway cuts its threads, so the pond may rest.
The garden keeps the latest 128 visual echoes of former flower connections.
Possible portal-comedy effects are optional ideas, not built; see
[BACKLOG.md](BACKLOG.md).

Removing an altar's flower returns waiting dew but keeps its stones. Removing an
altar crumbles it and returns its ring seeds to inventory; removing an open
nexus also returns one Fulgurite. Its absorbed flower seed is not returned.
Removing a cocooned tree sets the three lanternwings free. Creatures are saved.
Use **Remove** to click a nearby lanternwing or the Drizzelknot's floating body
and let it go (the Drizzelknot asks for a second click). When the last Drizzelknot leaves, another cocoon can form.

After every storm, each triangle of different flowers leaves one new drop of
dew, unless one is still lying there.

If a route is blocked, the seed waits and can still be collected by walking over it. Removing
its flower does not remove a seed already walking. The unlocks, the book and
travelling seeds survive saving and reopening.

### Woodland seed experiment

A mature red flower or moonbell with both water and tree shade slowly grows a
small green woodland seed. Rain or pond moisture above 0.05 counts as water.
Without lightning it takes 30 seconds; tree energy can make it up to three
times faster. Growth pauses if water or shade disappears and continues when
both return. Observe the flower to check its progress. One woodland seed can
ripen at a time, independently of its ordinary seeds.

Walk up to collect the ripe seed, select Woodland in the bar and plant it to
grow a pale green woodland flower. It makes more woodland seeds like other
flowers make their own seeds, but has no additional power yet. Its artwork and
seed artwork are temporary placeholders. This is a designed discovery to
playtest, not yet an example of genuinely emergent behaviour.

### Removing plants

Select **Remove**, move close to a plant and click it. Removal is free and
returns its seed or sapling, even while the plant is still growing. A ripe seed
on the plant, including a ripe woodland seed, is collected too; an unfinished
woodland seed is lost. Loose seeds remain where they fell. Removing an
awake tree also removes its charge and root growth. A grown tree, and a flower
with an altar, asks for a second click first.

Plants rest once there are twelve seeds of their kind, so seeds do not pile up.
Each kind of pickup is explained once, and messages fade after a few seconds.

Removing a flower opens any patterns that used it. Their moss disappears, and
the pond rests if it no longer has a ring. Close a ring again to wake it.

### Saving

The garden saves itself every 5 seconds and when the game window closes, and opens
again at the next start. New garden puts the current one aside and starts fresh.
Weather is not saved: every visit starts calm. Woodland seed progress, ripe
woodland seeds and discoveries are saved. New garden is cancelled if the
current garden cannot be saved.

The game checks that each new save can be read before replacing the current file.
The file is `garden.json` in the project's user data folder (in Godot: Project >
Open User Data Folder). `garden.json.backup` is the save before it, and
`garden_previous.json` is the garden from before New garden. A file that cannot be
read is kept as `garden_unreadable.json`. To go back to an older garden, close the
game and rename that file to `garden.json`. If a damaged primary is recovered
from its backup, the damaged file is retained as `garden.json.damaged` (with a
number if needed) when the recovered garden is next saved.

### Light and sigils experiment

1. Two grown flowers link with a thread of light when they are 40-140 pixels
   apart. Different kinds link too, using the shorter of their two reaches.
   Threads never cross each other or the water, or run through another flower.
2. After two red flowers link, the ground glows softly wherever a third one
   would complete a triangle.
3. A closed triangle becomes a sigil: a brighter star shines briefly, then
   settles into a gentle, faint five-point star on the ground. Light circulates,
   and the sigil leaves one moonbell seed if all three flowers are red. A
   triangle of different kinds leaves a drop of twilight dew instead. Each
   flower can belong to only one sigil.
4. Two moonbells link up to 240 pixels apart. A closed ring of flowers around
   the pond wakes it, and the water reflects a sky. Moonbells bring a starry
   night, red flowers a bright day, and mixes the times between. Every flower
   linked to the ring counts, less with each step away from it, so planting more
   can still change the sky. A new flower can join an existing ring when it is
   close to a ring edge and links to both flowers on that edge; the rest of the
   ring stays in place. At night each grown flower is a star, placed as on
   a small map of the garden, and finished patterns draw constellations. The
   reflection blends with the water so fish and lilies remain visible.
   The reflected moon slowly changes phases over five minutes of play; its phase
   is saved and has no gameplay effect yet.
5. Flowers in a completed sigil or ring settle. Loose seeds they dropped float to
   the fairy, and each flower then holds one ripe seed; walk up to collect it.
   Moss spreads over the ground, up to the shore inside a pond ring, and the
   light rests until the fairy is near. Ivy joins the moss near grown trees, and
   reeds grow along the far shore.
6. Linked flowers grow slightly taller and lean towards each other. Red flowers
   share petal accents with moonbells and woodland flowers; moonbells and
   woodland flowers keep their own colours when linked to each other. A flower
   responds to its closest compatible neighbour, retaining its own base colour.
   The colour response fades when that connection disappears.
7. An awake pond sends water along its flower threads, weakening with each link.
   Watered flowers gradually become a little fuller and show droplets. Rain also
   waters flowers, including young and unconnected ones. When the source goes
   away the flowers gradually dry; water does not create new ponds yet.

### Waking trees and storms

1. Collect twilight dew, select it in the bar and click a grown tree near the
   fairy. The tree wakes and small lights appear in its crown.
2. Storms come on their own. The sky darkens for about 12 seconds first, then
   rain makes young plants grow twice as fast. Nothing is ever damaged.
3. Lightning visits only awake trees and seed rings. A dew gift waiting on an
   altar is struck first, then a waiting cocoon. Otherwise among trees it charges
   the one with the least charge.
4. A charged tree feeds the three closest flowers in its shade (160 pixels).
   The charge flows on along the threads; each link passes on 30% of it. Charged
   flowers shine and can grow woodland seeds up to three times as fast when
   watered and shaded. Ordinary seed timing does not change. A full charge lasts
   about 90 seconds.
5. While a broadleaf tree holds charge, growth slowly spreads from its roots and stays for
   good. One storm brings roughly half of it. Lily of the valley grows where the
   light of a nearby flower reaches, and ferns where it is dark. Every flower the
   tree feeds adds a vine to the trunk, up to three, with blooms in its colour.
   The growth changes when flowers around the tree change. It never blocks planting.

Storm timing and darkness are set on the Weather node, `charge_duration` and
`undergrowth_duration` on `tree.tscn`, and `charge_carried`, `pond_carried` (pond water and
sky colour per link, 85%) and `leads_per_tree` on LightWeb.

### Adjusting the experiment

Adjust `connection_reach` on `plant.tscn` and `moonbell.tscn`, and the shared
distance and triangle settings on the Clearing's LightWeb node. Its
`light_speed` and `spiral_radius` control how the breeze of light moves, and
`resting_glow` sets how visible settled light stays. Moss settings are on GroveGround.
The Pond's WaterShape is a `CollisionPolygon2D` traced around the artwork. If
the pond drawing changes, select WaterShape and drag its points to match.

Art in `placeholder_art/` is temporary: SVG drawings written with AI assistance.
When replacing flower art, also update its petal mask so colour sharing stays on
the petals. A new flower opts into colour sharing by listing compatible seed
types on both flowers and providing a petal mask; light links and other
interactions do not depend on colour compatibility.

See [the architecture map](ARCHITECTURE.md) for module contracts and save rules.
For the legacy fixture, `tests/legacy/clearing_v1.gd` coordinates the garden. `plant_growth.gd`,
`garden_rewards.gd` and `garden_interface.gd` handle growth, rewards and the
planting bar. `garden_pickups.gd` handles loose resources, and
`garden_events.gd` connects and handles garden events. `lanternwings.gd`
coordinates the creatures, with flock resting in `flock_rest.gd` and
Drizzelknot connections in `drizzelknot_controller.gd`. `tree_groves.gd` keeps
the shared grove map that `tree_shape.gd` reads to adapt each tree.
`garden_messages.gd` is the only code that writes the status line.
`player_focus.gd` is the only way the garden learns where the player is;
`fairy_focus.gd` implements it for the fairy, so removing her later swaps one class.
`world_query.gd` answers world facts (water, free ground, shade, awake trees,
groves); it is the only water geometry, so pond changes plug in there.
`light_web.gd` keeps the thread graph and sigils; its helpers are
`light_web_art.gd` (drawing), `light_web_save.gd` (saving), `pond_ring.gd`
(the pond ring) and `light_flow.gd` (charge, water and warmth flow).

After importing the project in Godot, the headless regression test can be run
with `godot --headless --path . --script res://tests/planting_test.gd`.
For propagation checks, use `res://tests/propagation_test.gd` instead,
`res://tests/sigil_test.gd` for threads, sigils and the pond, and
`res://tests/saving_test.gd` for saving. `res://tests/woodland_test.gd`
covers woodland seeds, and `res://tests/walking_test.gd` covers walking seeds,
charged-flower attraction and the forest lake. `res://tests/pine_test.gd`
covers pine discovery, natural ground cover and saving.
`res://tests/lanternwing_test.gd` covers altar gifts, lanternwings, the cocoon,
the Drizzelknot and the ending.

</details>

## Phase 3 regression tests

After `godot --headless --path . --import`, run the F5 integration suite with
`godot --headless --path . -s res://tests/clearing_v2_test.gd`. It and the
`garden_save_v2` suite use disposable profiles. Use `res://tests/garden_model_test.gd` for
ownership and v2 validation, `res://tests/garden_planting_test.gd` for planting
on the bank and `res://tests/garden_lifecycle_test.gd` for growth, ordinary
renewal and starter recovery. `res://tests/garden_clock_test.gd` checks elapsed
time and catch-up. `res://tests/pond_bank_test.gd` checks the scene, geometry
and lifecycle across different frame rates. `res://tests/pond_bank_input_test.gd`
drives real viewport events. `res://tests/circuit_solver_test.gd` and
`res://tests/garden_circuit_test.gd` check flow, stability, side buds and condensation.
Use [isolated test data](ARCHITECTURE.md#1-purpose-and-tests)
for all suites.
