# Garden interactions

The first section covers F5 and the isolated bank. The historical v1 tables below
record the old experiments. Each row describes the condition, subject and effect. A response
can require more than one condition. Ideas and unknowns are marked separately.

When adding an object or effect, check what it offers, what it responds to,
whether the result can be seen, what happens when conditions change, and whether
its state needs saving and tests. Record an intentional lack of interaction too.

The [Part I work order](BACKLOG.md#agreed-work-order) supersedes earlier plans.
## F5 clearing

Click an attached seed, walking seed or sapling, then dry ground anywhere it fits.
A failed placement keeps the selection. Shift reaches through a canopy or targets
bare soil. The wheel cycles overlapping sources. Right-click or Escape cancels.
Hover for a reading. Use Move or Compost to tend a plant. Confirm the actual losses.
The old wallet, fairy, magnetic pickup, reach upgrade, store and triangle rewards
have no role in this scene.

| Trigger | What the player sees |
|---|---|
| First shore bud | A violet arc rises to the Moonbell bud. The Chronicle names reflected night. |
| First complete Night-Dew pearl | A blue ripple and glints point from the bloom to the finished bead. |
| First dew offered at sleeping roots | Green light spreads from the tree. Its dry links now relay charge. |
| First ordinary seed to set out | A gold ripple marks the parent as the walker unfolds. |
| First Rare and first Mythic discoveries | Coral and gold respectively mark the new plant. The Book keeps the species and the Chronicle names the discovery. |
| Plant, move, confirm compost or wake another tree | One line records each commitment. Inspection and unsuccessful actions leave no entry. |

The Chronicle at lower left holds the latest 25 lines. Click the heading to fold
or reopen it. Scroll or use the arrows for history. Hover brings the ink back
after it fades. A gold dot marks new activity while folded. Milestones stay
remembered after their lines expire. F5 restores the garden, Book and Chronicle
from v2. New Garden asks for confirmation and keeps this garden open if saving fails.

The woodland margins shelter pine-bed flora. Ghost-Pipes require a connection
to the sampled component and at least 0.65 local charge. Pine planting waits
for Storm and Lightning. Gardens from 3C.2 keep existing pines and stored
saplings. The root offers only red seeds and broadleaf saplings.

The [bank scene](pond_bank.tscn) shares direct planting and the [field guide](src/ui_guide/CONTRACT.md).
Its F6 session starts fresh without the Chronicle.

The illustrated bank shows physical sources on their actual owners. A red seed
rests in one of six lotus cups on its burgundy parent. After a transfer to a walker the empty place
stays reserved. The seed unfolds its root-legs and walks with a 15.4 px face and a 15 px hit radius.
Held dew has its own attachment.
The broadleaf responds to shore direction and nearby mature trees. Its hollow
can blink while asleep. Awakened roots and crystals glow. The tree's reflection and the mapped
highlights of mature flowers have no ecological effect.

### Shared bank model

| Condition | Result in full light at 4 Hz |
|---|---|
| The bank opens | A mature red holds one seed and a mature sleeping broadleaf holds one sapling. All four materials have zero charge and traits. The starter root is available for recovery. No discoveries are recorded. |
| The spirit points | A quiet card shows the subject's name and status, including charge as a percentage on seeds, buds and walkers. A ripe source lifts. Elsewhere moss motes stir, water ripples or a thread brightens. Hovering never spends or discovers. |
| Click a seed, sapling, bud, walker or pearl | Take it up immediately. Its owner keeps the material until commitment. Click it again, right-click or press Escape to cancel. |
| Click another source while holding one | Switch directly, including between planting and dew. Shift during planting targets the soil underneath. |
| A placement is blocked | Water, occupied roots and bounds keep the original plan valid. Loss of ownership cancels it even if the material returns. |
| The proposed flower could reach the pond | A broken shoot anticipates future contact. A growing plant has no electrical contact. Broadleaves have no such preview. |
| Open the guide | Choose Move, Compost or Book. Folding leaves hover inspection and direct planting available. |
| Click a plant, plant a seed or spend dew | The guide remembers the kind. Hovering alone leaves the record unchanged. |
| Choose a bead directly | Hover over a mature sleeping tree to preview dry links within 160 px. Click its golden roots to spend the bead. Light reaches the crystals. Links conduct on the next step. |
| A flower gives up dew | Its progress resets to zero. The next bead takes 1.5 units of fresh condensation. Nacreous clouds increase the yield from each discharge. |
| Move | The plant stays put until valid soil is chosen. Its history and attached materials travel with it. A move out of reach of the pond warns before clearing unfinished condensation. Right-click or Escape cancels. |
| Compost | A ring marks the selected plant. Review the listed losses and confirm explicitly. Changed attachments require another review. A seed held by a walker survives. |
| The pointer crosses a control | Garden hover and previews stop. Inspection cards let clicks through. Folding keeps the selected source and hides notices. Unfolding restores any unexpired notice. |
| The scene tree pauses | Progress and pending time stay put. Only active frames supply time on resume. |
| A red, moonbell or broadleaf takes root | It matures on step 32. With an empty place, its first ordinary seed or sapling ripens on step 80. |
| A mature red reaches water | A patch of night surrounds its reflected shoot. When no moonbell plant or source survives, the earliest planted eligible red grows one uncharged violet bud with its traits. A crescent marks that shoot. |
| A moonbell closes a triangle with two reds | The three dry links conduct normally. The triangle gives no seed or dew. No pond ring is needed to walk, condense dew or wake a tree. |
| The spirit plants the violet bud | The bud becomes a moonbell sprout. The crescent disappears and the stars remain. Dew and ordinary seeds keep their places. The moonbell ripens its own seed in an open husk. |
| A mature plant spends its ordinary seed | A replacement takes 48 new steps. It copies the parent's traits at ripening, starts uncharged and gets its own stable ID and variation seed. |
| A walker takes or returns an ordinary red seed | Ownership changes. The same seed still occupies its parent's ordinary place. Planting or weaving frees that place. A walker can hold at most 0.25 charge. |
| A linked flower is at least 0.125 above the current site | An ordinary ripe red moves 6 px per step. Among reachable rises, a flower in awake shade gets a 0.125 preference. Earlier planting breaks ties. A sapling, side bud or recovery offer stays attached. |
| The spirit points at a walker | Its 15 px target follows the displayed position. Read its charge and activity. A count such as ×2 marks seeds sharing a spot. Use the wheel to cycle them. Hold Shift to reach through foliage. |
| Hover a ripe red seed or walker | Read why it waits or where it will go. Follow the amber footprints and travelling sparks. An amber ring marks a flower or open patch, mint marks a canopy patch and pale blue marks a return to water. The route updates with the garden and clears on selection or exit. |
| The spirit clicks a walker | Select it for planting, including during charging or rest. A successful placement carries its current charge into the sprout and frees the parent’s place. |
| The route changes or the target fades | Recheck the swept path. Continue at 0.0625 or more above the departure potential. Without a reachable rise the walker waits in place with its seed. Motion preserves charge and any planting plan made after departure. |
| The spirit moves or composts a visited flower | The visitor keeps its charge and loses any rest. It seeks the nearest reachable mature flower within 140 px with at least 0.125 potential. A mature replacement directly underfoot also works. While waiting, the seed remains plantable. |
| A walker reaches a flower | From the next step, while unmatched, request 1/16 of any positive potential difference. The flower shares its previous charge across links, pond discharge and visitors. The seed keeps its planting token. |
| A ripe red finds no brighter flower | An awake Broadleaf or a pine bed within 160 dry pixels draws a visitor from a full flower. Every 12 seconds the roots also reach flowers with at least 0.375 potential. A full flower near three reachable land patches can continue the spread. The flower pays for the seed's charge. |
| A visitor holds at least 0.0625 and its potential reaches the flower's potential minus 0.01 | Stop drawing charge. Raise arms, light eyes and rest for eight light steps even if the donor brightens. Arrival and the final payment earn no rest. |
| A visitor finishes resting | Within 160 px of dry canopy reach, walk toward an awake Broadleaf or a pine bed. Compare nearby bands and favour openings with fewer neighbours. Outside canopy reach, spread beyond crowded patches and favour shore contact, then the strongest link. A pulled seed walks to its patch. |
| Local soil is crowded | Leave 24 px between patch centres. Search from 48 px through 144 px in 24 px bands. An established bed guides walkers beyond 144 px toward open margins and around the pond. Another seed can add young shoots to a colony. On a full bank it can share a root. A sealed visitor stays selectable and retries in light. Losing the flower or charge clears progress. |
| A seed charges or starts weaving | A golden pulse and raised arms last up to eight light steps for each activity. Waiting visitors tuck their legs, lower their arms and keep a soft ember in their eyes. |
| A visitor stays idle or blocked | After 128 quiet light steps (32 s), it retries its usual activity. If more than four walkers remain, only the excess can start trips to the pond. The others stay tucked until something changes. A new opening or charge can wake it before departure. It stays plantable through the walk. A sealed route keeps the seed safe. |
| A visitor reaches the pond | It dissolves into a short ripple and starlight. Its parent can renew. No new flower, patch or bead appears. |
| A walker weaves | The seed becomes one permanent cluster with its ID, traits, variation and charge. A short trail marks the handoff. Its parent can renew. A pending placement closes. A cluster never reproduces, conducts or reserves planting space. |
| A patch qualifies for multiple habitats | Shore contact wins, then awake broadleaf shade, then a conifer needle bed, then open meadow. Tree reach is 160 px over dry ground. The west and east woodland margins shelter needle beds. |
| A walker chooses a species | The weighted draw considers eligible focal species. Nearby repeats and closed Mythic gates leave the pool first. A species missing from the Book gets 1.5 times its usual weight. Nearby growth forms influence the draw within 120 px. Missing forms get the strongest preference. Selection is permanent. |
| A weave colours the ground | A feathered wash spreads from 4 to 88 px in radius over 24 s of light. It blends into neighbouring patches, from 36% opacity at a single centre to at most 40% in dense cover. The original light and shade show through. |
| A patch takes on its habitat colour | The marsh bank turns damp sedge-teal, broadleaf shade deep moss-green, pine beds russet and meadow ground olive. Dim seeds can grow low grasses and sedges. A nearby colony can gain a new fringe of young shoots. Old empty washes leave room for new roots. All stay inspectable without adding a Book entry. |
| A focal colony grows | At 62.5% seed charge or more, a patch can grow a colony if every other colony centre is at least 80 px away. Two to four shoots start 18–34 px apart. Neighbours within 140 px encourage taller, narrower interior shoots. Toadstools stay still as nearby grass sways. Edge shoots fan toward open light and woodland shade cools their colour. They share one discovery and unfurl from 20% to full size in 6 s of light. Rare and Mythic colonies need 130 px from one another. |
| A seed weaves near water | Arrowhead pads can grow in the shallows without a Mythic gate. Cranberry bushes grow along the shore and on needle beds. |
| An ivory shoot appears beside yarrow and violet thistle | A living woodland ivy stalk within 140 px of both centres and a relay charge of at least 0.50 offer one seed in daylight. The offer survives shade. |
| You pick up the white rose seed | A warm glimmer traces the three living anchors. Plant strictly inside on clear dry soil. Escape, right-click and refused placements preserve the seed. |
| The white rose opens | Its ivy stalk gains a pale edge. Kiara rests in a sunbeam and her reflection chases a star. The Chronicle and Book remember her after the host is gone. |
| A species already grows within 96 px | Exclude the repeat. An empty focal pool leaves a wash with low cover where space allows. The patch retains its charge and ID without adding a Book entry. |
| Both blooms share a circuit | A mature Burgundy and a mature Moonbell make a pair anywhere in the same connected component. A mature Burgundy touching the shore also brings reflected night to that component. |
| Mother-of-pearl clouds ripple over the pond | Each four-minute cycle has a 10% chance of opal bands at dusk. A strong pair in cool mist can reveal them earlier. Vacant contacts gather dew 50% faster from the same discharge. The first sighting adds a verse to the Book. |
| A pearl hangs within 96 px of a marsh weave | At 70% local charge the pair can bring a Bog-Lantern Iris. At the same charge, night, reflected night or nacreous clouds can bring a Ghost-Waterlily on a pad just inside the pond. The pearl remains usable. Planting on water still fails. |
| A walker weaves under an awake broadleaf | At 75% local charge, a pair at night or in reflected night can bring the black lily Nightrider. |
| A pine reaches a live circuit | At 65% local charge Ghost-Pipes can appear under the connected pine. Needles alone support ordinary species. |
| An awake broadleaf stays connected | Moss starts at the root flare. The first vine takes about 3–4 minutes of connected light. Full growth takes about 12–17 minutes depending on flower count and diversity. Moving carries the vine. Compost lists it and leaves ground cover in place. A first vine requires review. |
| A climber emerges | At least two linked flowers and tree charge of 0.625 or more permit porcelain berry or nightshade. Otherwise grow ivy or honeysuckle. The climber stays on the trunk and lower boughs. |
| A tree at vine stage 3 or 4 holds 65% charge and two loops pass through it | The tree has one chance to add Variegated Porcelain Berry. Its first climber stays. Moving the tree keeps both the outcome and the vine. A new berry cluster prompts compost review. |
| A dry link conducts | A glint travels with the flow and fades as transfer drops. Mean charge lights the path. Balanced links stop pulsing. |
| The first focal colony or vine of a kind appears | The model remembers it. Book opens once there is an entry and lists four discoveries per page. No entry becomes planting stock. |
| Hover over exposed ground cover | Read the botanical name and habitat. The floating pad can also be inspected on the water. Walkers, attachments and plants keep priority. Hover over a tree to read its vine stage. Moving away clears the card. |
| The spirit plants or moves a broadleaf | Its trunk must leave the full walker footprint clear. Affected routes restart from the last committed position. |
| A starter lineage is absent | After 16 steps the starter root offers one uncharged red seed or broadleaf sapling with zero traits. Each stays attached until planted. A sprout, mature plant or physical source including a walker prevents recovery of that kind. Discoveries have no effect. |

Mature flowers exchange charge along dry 40–140 px threads. A third mature
flower closer than 10 px to a thread blocks it. Threads can cross without
joining. Dense neighbourhoods reduce transfer strength equally in both
directions along a link to keep voltages stable. A sleeping broadleaf retains
its charge. An established awake tree can relay through dry root links up
to 160 px and generates no charge.

A mature bloom on dry soil more than 12 and at most 36 px from water drains
charge into the pond. At 1.5 units of condensation it holds one
uncharged bead with its traits. The occupied bloom keeps draining without
saving credit. Planting immediately at (526, 292) gives the first bead at
13.5 seconds. See the [circuit trial](PHASE_3.md#circuit-trial) for inputs
and transfer limits. One indigo tear leaves the contact, stretches into translucent violet along the
stem and gathers lavender and turquoise on the leaf. At completion a pinpoint
star shines in the round pearl's midnight core. Only the physical bead at the leaf can be inspected or spent.

Dark steps stop light input and biological progress. Transfer, discharge and
condensation continue. A moonbell sprout, mature plant or seed blocks
new side buds. Discovery alone leaves the shore free to supply a new bud.

## Historical v1 experiments

The remaining tables describe [the v1 test fixture](tests/legacy/clearing_v1.tscn).

| Source or condition | Recipient | Current response |
|---|---|---|
| Fairy collects a pickup | Seed, sapling or twilight dew | Adds it to inventory; the matching button appears when discovered. |
| First flower ring around the pond | All flowers | Unlocks walking seeds for good: newly ripe ordinary and woodland seeds walk to the store. Existing loose drops stay on the ground. |
| First tree woken | Fairy | Her planting reach widens for good; a short outward ripple marks the change. |
| Walking seed | Store | On arrival, the seed joins ordinary inventory, even if its kind already has 12 in inventory. It avoids water and tree trunks; if blocked, it waits and remains manually collectible. |
| Charged flower | Nearby walking seed | Attracts it for a brief visit, at most once per flower per journey. Two overlapping visits start a 12-second circling gathering that draws nearby walkers. Seeds resume delivery when it ends or charge fades; distant gatherings can coexist. Sigils do not attract gatherings yet. |
| Tree-fed charge | Mature flower | The ordinary flower withers first, then its distinct charged form pops up: round-jawed red bloom, twin moonbell pitchers, or three-lobed woodland trap. Once the flower is no longer energised, the charged form withers and the ordinary flower grows back, without overlapping silhouettes. Teeth and tongues are decorative. |
| Third seed joining a gathering | The gathering | Becomes a seed ring (up to six seeds) that no longer needs charge. Three storm endings without a strike release the seeds. Walking over ring seeds collects them; removing the flower ends the ring. |
| Lightning strike on a tree | Nearby walking seed | Briefly runs away along a clear route, leaving a gathering if necessary, then resumes delivery. Seeds in a ring ignore it. If no escape route is available, the seed remains collectible. |
| First lightning strike on a seed ring | Its seeds and the ring | The seeds hide (in grown undergrowth if near), return, and the ring becomes a lasting altar. A ring with no seeds left answers at once. Other walkers nearby flee as usual. |
| Twilight dew, used by the fairy | Altar | Consumes one dew; it waits as a gift. One gift at a time, even on a completed altar. Dew can wait while seeds return from the first strike and survives reopening. Unanswered rings take none. |
| Later lightning on an altar without a gift | Altar | Before the third arch, seeds may hide and return without advancing the altar. With three arches, the next answer opens a nexus if the territory has none. Lightning does not queue while a nexus is open. |
| Storm lightning with a gift waiting | Altar | Strikes the gift before anything else. Each gift hatches a lanternwing; the first three also raise its three arches. A later answered strike opens the gateway. |
| Lightning on a new ring when three lasting altars exist | New ring | Ignored; its seeds may keep circling until the ring ends after three storms. Temporary rings do not count toward the altar limit. |
| Lightning after the third arch stands | Completed altar | Transforms the whole altar into the territory's compact, circular ley-line nexus, unless another is already open. The garden keeps the latest 128 visual echoes of former flower connections. On opening, a tiny flower mark and chaos-varied glyphs appear on the stones. The absorbed flower leaves Fulgurite when the nexus is removed. |
| A nexus absorbs its centre flower | Existing threads and pond ring | Inherits every existing thread, including branches away from the pond. Water and charge still flow. The gateway takes the same place in a pond ring and keeps the flower’s contribution to the sky. Its sigil opens. It cannot grow new links, join sigils, produce seeds or lend petal colour. Dismantling removes the inherited threads and checks for another ring. |
| Charged tree's flowers and a lanternwing | Dark flower | The lanternwing sips and carries light to it for 40 seconds. Only tree-fed light can be sipped; carried light stays on the recipient and does not spread through threads. |
| Flower returning to normal after charge | Lanternwing light | The flower rests for five minutes of play after it finishes returning to normal. Lanternwings do not deliver light to it during this time; lightning and its normal spread are unaffected. Remaining rest is saved. |
| Three lanternwings and a charged tree | Tree | They gather and spin a cocoon while the rest keep flying. No new cocoon forms while another cocoon or a Drizzelknot exists. |
| Idle lanternwings, after ~50 seconds out | Mature trees | The flock has a 90-second rest window, including travel, near a trunk. It prefers a tree in a grove, falling back to a lone tree; two or more settled in a grove share a soft glow. Moths carrying light finish their trip first. |
| A storm, after the cocoon was spun | Cocoon | Lightning goes to it (after gifts) and a Drizzelknot hatches, shaped by the three wing patterns; the lanternwings return. The ending moment follows. |
| Drizzelknot | A dry flower, chosen on a whim (nearer and drier is likelier) | Takes a curved path past trees and flowers without being blocked, then dawdles after each shower. Its drizzle keeps a flower wet for 45 seconds, which counts for woodland growth. With no flower or sunbeam to visit, it dawdles near the fairy. |
| Drizzelknot | A sunray over the forest lake | Sometimes detours to the pond and lingers in a beam. A small, soft rainbow shows inside its drizzle. |
| Drizzelknot's little bolt, every 20–45 seconds | A walking seed below it (not a ring seed) | The seed runs off and resumes its journey; it is never lost. |
| Remove tool, within the fairy's reach | Lanternwing or Drizzelknot | Lets the clicked creature go; the Drizzelknot needs a second click. After the last cloud leaves, three moths can spin another cocoon. |
| End of a storm | Each triangle of different flowers | Gathers one dew, unless one already lies there. |
| Fairy selects a seed or sapling | Pointer | A translucent plant preview shows the likely planting footprint. Valid spots are outlined; too-far, blocked, or out-of-bounds spots are dimmed. |
| Fairy plants a seed or sapling | Flower or tree | Consumes one resource if the spot is valid and keeps that kind selected. Clicking the selected option again switches back to Observe. The plant grows before becoming mature. |
| Fairy removes a plant | Plant and its pickups | Removal is free; the plant's seed or sapling and ripe attached seeds return to inventory. Loose drops stay. Unfinished woodland seed progress is lost. A grown tree or an altar flower needs a second click. |
| Remove tool on an altar | Altar and ring seeds | The stones crumble; ring seeds and waiting dew return to inventory. Creatures stay. Removing only its flower leaves the altar standing. |
| Twelve seeds of one kind (stored and loose) | Plants of that kind | They rest and ripen no more. Once seeds walk, only loose seeds count, so rings can still form. |
| Rain | Growing flower or tree | Speeds growth, up to twice the normal rate. |
| Mature flower or tree | Matching seed or sapling | Produces ordinary drops every 30-60 seconds. A plant can have one uncollected ordinary drop; older saves retain any extras until collected. |
| Completed sigil or pond ring | Member flowers | They settle: existing loose drops go to the fairy, and each flower holds one ordinary ripe seed at a time instead of scattering. A sigil keeps a gentle, faint five-point star after its forming glow fades. A separate woodland seed can coexist. |
| Mature tree | Nearby flower | Casts shade, giving it a cooler tint. A tree does not need to be awake to cast shade. The fairy flies through trunks; trunks still constrain planting and seed paths. |
| Earlier mature tree within a later tree's shade radius | Later mature tree | Gradually changes to a different tree silhouette, about 80% of its species' elder artwork height, and adds connecting ground cover. Nearby tree count and positions determine the selected form and orientation; either broadleaf or pine can be a neighbour. The ordinary form returns if no earlier neighbour remains. Saved plant order supplies the best available age approximation. Shade, selection, planting space and pond framing do not change. |
| Mature trees in a grove | Tree artwork | An earlier broadleaf can show blinking eyes; a pine can show a hanging bat. These are decorative and disappear when their grove conditions no longer apply. |
| Dense pine patch | Younger pines | With three or more mature neighbours, a younger pine uses the local planting order of pines to select a full, slender or open-boughed canopy. Less crowded pines pick a full, slender or windswept form by position. |
| Mature trees linked through each other's shade radius | Every tree in that grove | They count as one grove, even when joined by one tree. Grove size changes each member gradually, from three trees (first grove) to seven (deep wood): sheltered trees stretch (pines taller and slimmer, broadleaf wider), their lower foliage takes a cool shade and a soft shadow pools beneath them. The local elder stays tallest; open edges stay lighter and, from three trees, reach outward. A tree keeps its neighbour-based form while distant trees join. Purely visual: growth, shade, selection, seed routes and pond framing are unchanged. Not saved; it is derived from plant order and positions. |
| Eligible mature flowers within reach | Each other | Create threads of light, subject to distance and obstacles. Linked flowers lean and become slightly taller; compatible kinds share petal accents. |
| Water and tree shade together | Mature red flower or moonbell | A woodland seed gradually develops. Losing either condition pauses its progress. Only one such seed can be ripe on a flower at a time. Manual collection gets a prompt. Walking seeds leave quietly. |
| Tree energy, with water and shade | Mature red flower or moonbell | Speeds woodland seed development, up to three times the uncharged rate. Ordinary seed timing does not change. |
| Water or tree energy | Mature woodland flower | Water makes it fuller and adds droplets; charge brings out a three-lobed trap with a tiny central eye. It makes ordinary woodland seeds, but does not grow the extra woodland discovery seed. |
| Three linked red flowers in a new sigil | Sigil | Leaves a moonbell seed. |
| A new sigil containing at least two flower kinds | Sigil | Leaves twilight dew. Same-kind moonbell or woodland sigils have no special gift currently. |
| Twilight dew, used by the fairy | Mature sleeping tree | Consumes one dew and wakes the tree. An awake tree does not consume another. |
| Storm lightning | Awake tree | Charges it. A waiting gift or cocoon goes first; otherwise each seed ring and each awake tree has the same chance to be struck; among trees, the one with the least charge is chosen. Sleeping trees are not struck. The first strike reveals one pine sapling, kept pending if there is no space to place it. |
| Charged awake tree | Nearby mature flowers | Feeds up to three closest eligible flowers in its shade, if the connection does not cross the pond. Energy can then travel through flower threads; each link passes on 30%. |
| Tree energy | Connected mature flowers | Their charged forms appear and fade with the energy. Charged flowers can attract walking seeds; this does not increase ordinary seed production. |
| Charge held by a broadleaf tree | Its root area | Gradually establishes undergrowth. Flower light influences ferns versus lilies of the valley and the colours of vines; established spread stays after the charge fades. |
| Mature flower near a mature pine, without water between | Pine's root area | Decorative curly ferns, berries and mushrooms grow gradually over about three minutes without dew or lightning: ferns first, mushrooms last. They fade over about ninety seconds when the last eligible flower is gone and return on reconnection. Growth is saved. They are not harvestable or obstacles. |
| Flower ring surrounding the pond | Pond | Wakes it. The reflected sky follows the mix of flowers connected to the ring, with influence weakening along links. Fish and lilies appear. |
| Tree or pine in front of the pond | Its own appearance | If its growing sprite overlaps the water, it becomes a low, opaque mossy root form. Its roots remain selectable; its original artwork returns if it no longer overlaps. Growth, position, shade, collision and lightning are unchanged. |
| Several trees near the pond | Pond and nearby trees | A woodland floor, shoreline, mist, branches between neighbouring broadleaf trees and several rays from one selected canopy appear progressively. From two nearby mature trees, a deer and bird visit intermittently. Removing trees reverses the response; a precise ring is not required. |
| Awake pond with at least two nearby mature trees | Pond wildlife | A frog and glowing fish appear. They take turns performing decorative antics, with a 20–40 second wait between them. They disappear if the pond sleeps or too few trees remain. |
| Awake pond | Ring flowers and their linked network | Sends moisture along threads, weakening with distance through the network. Rain also waters flowers. This is not a visible stream and does not create new water bodies. |
| Weather and the passage of time | Pond reflection | Clouds hide some starlight. The moon changes phase; the phase currently has no gameplay effect. |

### Flower differences

| Flower | Light-thread reach to its own kind | Pond-sky contribution | Own ordinary drop |
|---|---|---|---|
| Red flower | 140 pixels | Daylight | Red flower seed |
| Moonbell | 240 pixels | Night | Moonbell seed |
| Woodland flower | 140 pixels | Between day and night | Woodland seed |

For different kinds, the shorter reach applies. Links cannot cross the pond or
existing non-shared threads, or pass through another flower.

### Colour compatibility

| Linked flowers | Share petal colour? |
|---|---|
| Red and moonbell | Yes |
| Red and woodland | Yes |
| Moonbell and woodland | No |
| Two of the same kind | No |

This affects colour only: incompatible flowers can still link, share water and
energy, influence the pond and form mixed sigils. A flower takes an accent from
its closest compatible linked neighbour rather than averaging every colour in
the garden. Accents gradually appear or fade and are limited to a petal mask.
Tree shade still tints the whole flower, more gently so its colour stays legible.
New flower kinds opt in mutually; they need a suitable mask and an accent colour.

## Patterns and changes

- When a flower matures, it tries to link to existing flowers and can complete
  a sigil or a pond ring. Planting order can affect the resulting web.
- A new flower can connect to an existing pond ring's network and contribute to
  its sky and moisture. If it links to both ends of a nearby ring edge and the
  resulting ring still surrounds the pond, it joins that edge locally. Other
  ring members remain in place; the pond does not wake again or repeat a gift.
- A flower can belong to at most one sigil. Existing sigils do not automatically
  replace a member when another flower is planted.
- Removing a member removes the affected patterns; the pond ring is searched
  for again if needed. Re-forming patterns and their rewards need care in any
  future adaptive design.
- Saved gardens retain plants, inventory, progress, discoveries, threads and
  patterns, among other state. Weather starts calm on a new visit; water and
  flower energy are worked out again from the garden.

## Playtest observations and open questions

- **Colour visibility:** a player reported that red neighbours did not visibly
  change woodland flowers. A new petal-only accent and gentler shade are built;
  check them in the player's garden, including mixed groups and tree shade.
- **Player-guided colours:** gems that influence nearby petals, and plants that
  respond to environmental conditions, are ideas rather than built mechanics.
- **Adaptive patterns:** local pond-ring adoption is built and needs playtesting.
  For triangles, first decide what should happen when a new flower is nearby:
  adding a fourth vertex would no longer make it a triangle.
- **Unlocks:** check that players notice the walking seeds and the wider reach.
- **Circuits and music:** consider charge flow, thresholds, storage and gentle
  pulses as inspirations. Sound and music are not implemented. Keep any future
  musical system bounded and pleasant even in a dense garden.
- **Portal comedy (ideas, not built):** possible occasional visual gags include
  a silent color-synced seed-and-lanternwing dance, brief static-puffed seed
  petals, a temporary pastel color pulse, and a drifting bubble portal. A seed
  gathering around a portal-spawned item would need a separate item-spawning
  design; the bubble's bloop belongs after the soundscape is discussed. These
  are optional ideas, not approved mechanics.

Sources: [plant behaviour](garden/plant.gd), [flower links and patterns](light/light_web.gd),
[garden coordination](core/clearing.gd), [plant growth](garden/plant_growth.gd),
[pickup handling](garden/garden_pickups.gd), [garden events](core/garden_events.gd),
[dew and rewards](garden/garden_rewards.gd), [planting interface](ui/garden_interface.gd),
[lanternwing flock resting](creatures/flock_rest.gd),
[Drizzelknot connections](creatures/drizzelknot_controller.gd), [trees](trees/tree.gd),
[undergrowth](trees/undergrowth.gd), [weather](sky/weather.gd) and
[pond reflection](pond/pond_life.gd).
