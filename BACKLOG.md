# Fairy game: working backlog

This is a working document, not a finished game design. Items marked as ideas or
decisions are not commitments. Priorities describe the next useful learning
step, not dates.

## Direction so far

- A chill, meditative game with rewarding, human-made artwork and inspiring,
  playful ideas.
- A 2D world drawn from an angled perspective. The initial prototype uses
  Godot and GDScript.
- Each player controls a primary fairy that can collect resources and decide
  what to build or plant.
- The game starts as single-player. Eventually, a second player can join, and
  either player should be able to access the same world alone.
- The world and inventory are shared. Players cooperate rather than compete.
- Other fairies may eventually move and collect resources autonomously. Their
  acquisition and behaviour are undecided and are not part of the first build.
- For the initial prototype, collecting a resource credits the shared
  inventory immediately. Carrying and magical delivery are later possibilities.
- The player character is not attacked. Exploration and challenge must still
  offer interest without undermining the calm tone.

## Creative direction: a living sanctuary

Explore, collect, plant or build, and observe the landscape respond. Progress
could introduce new interactions and choices instead of primarily demanding
larger quantities of the same resources.

Sacred ponds and streams are central to the atmosphere and a candidate source
of interactions. Other waters, landscapes and weather are later possibilities.
The experience should reward curiosity and creation without requiring combat,
production optimisation or repetitive grinding.

Planting trees and creating forest scenes are central goals. Plants can be both
things players grow and ingredients in the world's magic. The same world should
support growing more of a known plant as well as discovering something new.

The distinctive combination is a hypothesis, not a verified market gap:
shared world, meditative creation, human-made art, and discoverable magical or
natural interactions. Test the idea against other games and with players.

### Ideas to explore, not requirements

- **Playful resource delivery:** a fairy might carry a resource home, or cast a
  spell that gives it legs so it runs to storage. Delivery must be charming
  rather than a repetitive chore.
- **Patterns and discoveries:** spatial arrangements of plants or structures
  could influence weather, sky objects, magic, or other world changes.
- **Buildable magic:** players might combine a small set of magical effects
  into useful or surprising behaviours rather than only unlocking fixed spells.
- **Living habitats:** plant combinations and landscape features might attract
  different creatures or change the appearance of an area.
- **Propagation:** flowers might provide seeds of the same kind, while trees
  could provide saplings or tree seeds. Growing a known plant should not require
  constant harvesting or turn into repetitive maintenance.
- **Discovery through combinations:** ingredients such as seeds or magical
  materials could interact with conditions such as water and tree shade to
  reveal a new plant or resource. Whether the result appears directly, becomes
  a seed, or is offered as a choice remains open.
- **Influenced seeds:** explore whether a mature plant affected by another
  plant, light, water, shade or weather can sometimes drop a different seed as
  well as its own. Choose a first combination, result, visual clue and
  probability through playtesting; none are decided yet.
- **Interactions that compose:** a newly discovered plant could itself change
  how lights or walking seeds behave. The individual rules would be designed;
  unexpected outcomes could come from how players arrange and combine them.
- **Readable, forgiving discovery:** explore visual hints and reliable access
  to ordinary seeds so rare results feel inviting rather than like mandatory
  grinding. How probability, guarantees and clues work remains undecided.
- **Environmental influences:** trees could create shaded areas that change a
  flower's appearance or light. Water and, later, weather could contribute
  other understandable conditions. These can be simple game rules inspired by
  nature rather than a detailed ecological or lighting simulation.
- **Flower populations:** flowers might reproduce when some remain, respond to
  their surroundings, and disappear from the landscape if over-collected.
  Explore the choice between collecting a flower now and leaving it to help the
  patch reproduce. Distinguish disappearance from the landscape from permanent
  extinction: a saved seed could restore a flower, while recovery without one
  might involve exploration or a restoration project rather than grinding.
- **A landscape's memory:** a vanished flower might leave a visible trace in the
  soil. Recovery could involve finding a seed and restoring the conditions it
  needs, making the history of a place part of the experience.
- **Plants influence behaviour:** a flower might distract walking seeds from a
  route, while another helps guide them. Players could observe and shape those
  paths; wandering should be delightful rather than a frustrating loss of
  resources.
- **Playful seed communities:** walking seeds might react to one another and
  gather into surprising little groups, perhaps even a whimsical seed cult.
  Explore this as a possible consequence of simple movement rules, not as a
  promised feature.
- **Water and weather:** ponds, streams, lakes, sea, rain and mist could shape
  the feel of a place; their mechanics and extent remain undecided.
- **Atmospheric patterns:** landscape arrangements could gradually influence
  mist, music or the night sky. Explore feedback that rewards experimentation
  without requiring exact, undisclosed shapes.
- **Magical pathways:** overlapping influences might become visible as
  fictional ley lines. They are a fantasy idea, not an established scientific
  explanation of nature.
- **Travelling lights:** a plant near water might attract a light. Explore
  lights travelling between special places and creating visible, ley-line-like
  connections that influence the world. Lights should be able to follow changes
  in the landscape and update their routes or connections as places move or
  change; the exact rules and response to obstacles remain to be designed.
  Players travelling between connected places is another possibility, not a
  decided rule.
- **Electricity-inspired magic:** explore lights and their connections as a
  playful analogy for electric charge and current. Plants, water and other
  objects might generate, guide, transform, store or use magical energy.
  Players could shape the landscape to create useful or surprising interactions
  and discover achievements or new possibilities. How lights, energy and
  connections relate is undecided; this need not simulate real electricity.
- **A responsive lake:** lights might circle a lake, pass across it or travel
  through it, bringing it to life. Explore different interpretations: the lake
  might use energy, conduct it, store it, or influence the flow in a way
  inspired by a coil. These are alternatives to discuss, not established rules.
- **Magical waves and vibrations:** explore whether rhythm, waves or resonance
  could change how lights and landscape features interact. Keep any scientific
  analogy distinct from the fantasy and make changes visible and understandable.
- **Flower-to-flower connections:** nearby plants could attract lights that
  travel between them without requiring a pond. A nearby pond might respond
  to a connection by filling with life, such as a water plant or goldfish.
  Separate the general connection from the pond's particular response.
- **Patterns create places:** a visible arrangement of connected flowers might
  reveal a crystal structure that fairies could inhabit later. Explore
  forgiving patterns and clear feedback rather than exact hidden layouts.
- **Organic, combinable spacing:** beautiful planting needs varied spacing and
  mixed species, not a uniform grid. Interactions should tolerate irregular,
  natural-looking arrangements.
- **Growing sigils:** after several plants of one kind are placed, the land
  might gently highlight where the next one could go. Completing the shape
  forms a geometric sigil that unlocks something. Explore whether hints show
  areas instead of exact points, so players can still compose freely.
- **Autonomous fairies:** additional fairies could eventually gather resources
  according to rules to be designed, while making the world feel alive.

### Chosen core direction (being tested)

**Plant living patterns that channel magical light, and the land responds.**
This direction feels right to pursue; the individual rules below are still an
experiment and can change after playtesting.

- Grown plants of one kind connect within a distance range, and light travels
  along the threads. Different kinds can have different ranges.
- As in an electric circuit, light circulates only in a closed loop. A closed
  loop becomes a sigil.
- A loop around the pond acts like a coil around a centre and wakes the water.
  This replaces the earlier light travelling between a flower and the pond,
  which has been removed.
- Shapes are recognised by structure and distance tolerance, never by exact
  coordinates, so gardens can stay irregular and organic.
- Hints show a soft area where a plant would fit, not one exact point.
- Rewards open new arrangements instead of only increasing quantities. First
  chain: red triangle, moonbell seed, longer threads, ring around the pond.

Supports the core later: shade changing connections, influenced seeds, weather
and waves changing the flow, crystals, atmospheric responses.
Parked, not deleted: walking seeds, extinction and landscape memory, autonomous
fairies, delivery, multiplayer, monsters and dungeons.

Open questions: should hints appear only for sigils already discovered? Should
mixed kinds be able to share a loop? How do we avoid one best layout being
repeated everywhere? What should an awake pond give the player?

Playtest feedback so far: the experiment is charming. The hint was too bright
and is now a faint haze with fireflies. The result becomes cluttered. Moonbells
show no planting hint, which may be good; keep it that way for now. The lights
between flowers felt like aggressive lasers and are now a slow, spiralling
breeze of motes. Overall, magic should feel soothing and aesthetic.

### Latest playtest and ideas

- **Readability:** lightning wakes a response, but the flower glow, root growth
  and water are hard to notice. The player expected visible water or a new pond;
  magical moisture currently creates neither. An Observe mode and clearer plant
  cues have been added for playtesting. Keep the magic calm, not laser-like.
- **Woodland colours:** a player cannot noticeably see woodland flowers borrow
  red from nearby red flowers. A magnified visual check with an assigned red
  neighbour showed a muted beige shift and some leaf tinting, but did not check
  real links or game scale. Petal-only accents, selective pairings and gentler
  shade are now built and need playtesting in a varied garden.
- **Player-guided colour:** explore gems that deliberately influence nearby
  flowers, and flowers whose colours respond to conditions rather than other
  flowers. Keep these separate from automatic pair compatibility; gem effects,
  costs and interactions are undecided.
- **Woodland discovery experiment (built; playtest):** a watered red flower or
  moonbell in tree shade gradually offers a woodland seed alongside ordinary
  seeds; lightning speeds it up and lost conditions pause progress. The seed
  grows a distinct flower that reproduces normally. Its artwork is temporary
  and its eventual role is open. This is a designed discovery, not yet emergent
  behaviour. Check if the growing seed and its conditions are understandable.
- **Walking seeds:** give them the job of delivering seeds to a store. Their
  attraction to other seeds and plants could create surprising groups, including
  a seed cult, without losing seeds. Decide how the spell is unlocked.
- **Seed economy:** players currently collect too many seeds relative to what
  they plant. Explore fewer seeds, meaningful uses, or both, without forcing
  grinding. Removing established plants should have a reasonable cost, but the
  resource and amount are open; removal remains free in the current prototype.
- **Living development:** treat player-discovered dead ends as opportunities to
  discuss and extend the game, rather than committing to every solution in advance.
- **Future care:** revisit architecture, documentation and refactoring soon,
  keeping code approachable and extensible without redesigning everything early.
- **Adaptive patterns:** explore locally including new flowers in pond rings
  without rewiring the whole garden or repeatedly awarding a discovery gift.
  A nearby flower could influence an existing triangle without replacing a
  corner; changing a corner could instead be a deliberate player action.
- **Energy and circuits:** explore collecting tree afterglow as a resource and
  drawing inspiration from signal flow, thresholds, storage and simple
  computing. A collector might capture a little energy that would otherwise
  fade, without interrupting the garden or requiring constant clicking. How
  collection relates to energy already feeding the garden is undecided.
- **Sound and creatures:** explore ambient rain, birds, purring cats and wild
  felines. The environment could influence music made from composed pieces or
  rules; generative AI is not required. Start with a small harmonious set of
  notes, a slow pace and a limit on simultaneous sounds, so dense gardens do not
  become noisy. Sound is not built yet.
- **Further ideas:** a reviewable player-submitted field guide for remarkable
  creations; tree reflections; streams, lakes and waterfalls; an unlockable
  neighbouring area; gems from the landscape; responsive plant artwork; pine
  groves with berries, curly ferns and mushrooms. Keep these exploratory.

### Agreed order of the next steps

Agreed on 2026-12-27. Playtest after each step before starting the next one; the
exact rules may still change. The ideas behind them are in the next section.

1. **Settled groves** (built, needs playtesting). Flowers in a completed pattern
   hold one ripe seed instead of scattering several. Loose seeds drift to the
   fairy, light rests until she comes near, and moss covers the ground.
2. **Water and company.** An awake pond sends water along connected threads, and
   watered plants change visibly. Plants also respond to how many plants and
   kinds are close by. Start with existing sprites: size, colour and lean.
   - **Company** (built, needs playtesting): different kinds link everywhere,
     linked flowers grow, lean and share colour, and the mix of a pond ring
     decides whether the pond is sunlit, moonlit or twilit.
   - **Waking trees and storms** (built, needs playtesting; added on 2026-12-28
     before water): a mixed triangle gives twilight dew, dew wakes a tree,
     storms charge awake trees, and the charge flows along the threads.
   - **Growth around trees** (built, needs playtesting; requested on 2026-12-28):
     lightning makes ferns, lily of the valley and climbing vines grow.
   - **Water** (built, needs playtesting): an awake pond sends water along
     connected flower threads, weakening with distance. Rain also waters
     flowers. Their droplets and slightly fuller shape fade as they dry.
     Water has no further gameplay effect yet.
   - **Water ideas:** water could reach trees and bring fuller root growth.
     Explore guiding water to form new ponds or other bodies of water under
     suitable conditions, with rain possibly contributing. Exact rules are open.
3. **Saving** (built on 2026-12-28, moved before water). The garden saves itself and
   keeps a backup. Threads and patterns are saved too, because they depend on the
   order of planting. Moss, colours and the sky are worked out again.
   New saved values need a default, so that older gardens still open.
4. **Shade and longer moonbell reach.** Tall plants cast shade, and shade lets
   moonbells connect farther. This tests the full chain: water, height, shade,
   reach, new loop, water somewhere new.

Test for every new rule: can the player see it, does it affect something another
rule uses, does it have a limit, and does it create a choice instead of one best
answer? A rule that only changes looks is decoration, which is also fine.

### Ideas for mixed groves and tree circles

- **Mixed links (decided and built):** different kinds link everywhere, using
  the shorter of their two reaches. Every mix should be lovely, never wrong.
- **Playtest result:** mixed groves look prettier than single-kind ones, and the
  shared colour is noticeable. Keep the current strength.
- **Changing the pond's mood (built, needs playtesting):** remove plants or add
  linked flowers to change the effect. See "Removing plants" below.
- **Mixed triangles (built):** every mix leaves twilight dew for now. Later, each
  mix could give its own special material for magic and buildings.
- **Star sigils (changed):** the star looked off because it was stretched to fit
  the triangle. It now lies flat, shines briefly and fades to a few small stars.
- **Growth from the surroundings (started):** ivy grows near trees and reeds by
  the water. Around awake trees, ferns take the dark places and lily of the
  valley the places near flower light. Other ground plants could follow.
- **Pine trees (idea):** pine trees could make the soil around them more acidic.
  Explore how that influence combines with water, shade and other plants; avoid
  making it a penalty or adding a separate bespoke rule for every species.
  Add one at a time, only where it stays pretty.
- **Tree circles:** a loop around a tree currently acts like any other sigil.
  Dew now wakes trees, so a loop around an awake tree could do something new,
  such as letting it hold more charge.
- **Known gaps:** a sigil's gift can land behind a big tree and be hard to see.
  Planted trees keep flowers at least 86 pixels away, so three red flowers
  cannot enclose one; moonbells can.
- **Shade today:** only a blue tint within 160 pixels of a grown tree. It has no
  effect on growth, seeds or reach until step 4.

### Big picture: one circuit from sky to ground (proposal)

A way to connect the collected ideas, not a decision. Everything in the world
follows the same three steps: it **senses** a few values, **changes** how it
looks, and **gives** something its neighbours can sense. New content should be a
new set of values, not a new rule.

| Part | Role in the circuit | Senses | Gives |
|---|---|---|---|
| Sky and weather | source | time, moon phase | light, rain, charge |
| Trees | aerial and store | rain, charge | shade, stored charge |
| Flowers | wires with a colour | light, water, shade, company | light, colour |
| Pond | coil | the ring around it | water, mood, reflection |
| Creatures | visitors | the mood of a grove | charm, special materials |

- **Trees take part (built):** dew wakes a tree, which catches lightning and
  stores charge for nearby threads. Lightning never burns or destroys anything.
- **Weather (first version built):** rain helps young plants, and a storm charges
  trees. Bad weather is always an opportunity, never damage. Storms come on
  their own at first; calling one could be a later power.
- **Sky in the pond (built, needs playtesting):** red flowers bring daylight,
  moonbells a starry night, and mixes the times between. The colour spreads from
  all linked flowers by the same rule as lightning charge. Only the reflection
  changes, not the whole clearing.
- **Constellations (built, needs playtesting):** every grown flower is a star and
  every finished pattern a constellation, so the water is a map of the garden.
  Later, recognised shapes could mean something.
- **Moon phases (visual experiment built):** the reflected moon changes phases
  over five minutes of play, and its phase is saved. Later, phases could change
  how far moonbells reach.
- **Walking trees or seeds (idea to reconsider):** a charged seed or sapling could
  walk to a place that suits it. It must stay charming and never lose resources.
- **Colour as vibration:** real colours are light waves of different frequency.
  Groves with matching colours could resonate across a distance.
- **Creatures to collect:** small dragons or animals visit groves that suit them.
  Their colours come from the grove, using the same rule as flowers, so gardens
  lead to different visitors. Hatch Dragons is a reference for the calm
  pleasure of collecting. Avoid timers, luck-based eggs and missed events.
- **Later:** buildings made from special materials.

The first test, one waking tree and one gentle storm, is built. Playtest it before
adding more kinds of weather.

### Removing plants (free: built, needs playtesting)

- The separate Remove button returns the seed or sapling for free. A ripe seed
  is collected, and loose seeds stay on the ground. Removing an awake tree also
  removes its charge and growth. A broken pattern and its moss disappear.
- Opening the last pond ring lets the pond rest; a new ring wakes it again.
- **Open:** compost as an additional resource, and a slower pattern gift.
  Rebuilding a triangle currently creates its gift again, so this may be too
  easy to repeat. Explore a gentle solution without punishing rearrangement.

### Ideas behind responsive plants and groves

Plants could adapt to their surroundings, like a responsive font. Each plant
senses a few simple values and changes. Surprises can emerge when one plant's
change becomes something another plant senses.

- **Senses:** light (threads and loops), water (an awake pond), shade (trees)
  and company (how many plants, and how many kinds, are close by).
- **Looks:** height, openness of the bloom, colour, lean and glow.
- **Example rules:** water makes plants taller; tall plants cast shade; shade
  lets moonbells reach farther; mixed company blends colours.
- **Awake pond as a source:** the reward could be a new influence, not an item.
  Water travels along connected threads, so players can carry it elsewhere.
- **Settled groves reduce clutter:** plants in a completed pattern stop
  scattering seeds and each hold one visible ripe seed. Their threads fade until
  a fairy comes near, and moss or tiny flowers fill the ground.
- **Guardrails:** few rules, each visible on its own; limited values so feedback
  cannot run away; gradual change; no arrangement is punished.
- **Art:** start by scaling, tinting and leaning existing sprites. Later, try
  separate stem, leaf and bloom layers, with closed, half-open and open blooms.

## How novelty might work without generative AI

- **Procedural generation:** rules and inputs, such as a random seed, generate
  new arrangements from designed components. The same seed and compatible
  rules can reproduce a result.
- **Emergent behaviour:** simple interacting rules allow players to create
  outcomes or machines the designer did not individually script. The rules
  still define what is possible; this does not automatically invent new rules.
- **Human-made art with variation:** combine, recolour, layer or arrange
  artist-created pieces to produce variations while preserving the intended
  visual style and the artist's permissions.
- **Generative AI:** a separate possibility, not a prerequisite. It introduces
  questions about quality, control, cost, rights and deployment. Set it aside
  until there is a specific player problem it would solve.

Minecraft is a useful comparison: it generates terrain procedurally and lets
players combine redstone components into circuits. That does not mean it
automatically invents arbitrary new game mechanics. A smaller version of the
same principle could be a few carefully designed magical components whose
combinations yield surprising results.

### Science-inspired possibilities

- **Entanglement-inspired pairs:** explore linked gems or flowers whose
  occasional light or musical notes show a related pattern across two parts of
  the garden. One possible prototype gives a pair coordinated, unpredictable
  flashes when they are observed together. Decide how pairs form, how the
  player discovers them, and what happens if one is removed. Avoid duplicating
  resources or requiring constant attention. A simulated coordinated pair is
  game magic, not real quantum entanglement.
- **Resonant groves and wireless energy:** explore coils, pulses and matching
  rhythms inspired by historical electrical experiments. A charged tree might
  send a gentle pulse to a nearby tuned gem without a visible thread; the gem
  could store it or guide it onward. Keep the range and available energy
  limited, and consider loss, so it does not replace every other connection.
  Real wireless power transfer exists but does not imply limitless free energy.
- **Small magical circuits:** combine a few understandable behaviours: a link
  carries a pulse, a gem stores a limited amount, and a plant responds above a
  threshold. Explore local combinations that create surprising behaviour,
  rather than writing a separate special case for every arrangement. Make
  feedback visible and prevent uncontrolled loops.
- **Pattern formation:** explore simple local rules that create spots, stripes
  or branching-looking arrangements; investigate reaction-diffusion as
  inspiration, without claiming a decorative effect is a scientific simulation.
- **Fractals and self-similarity:** repeated arrangements at different scales
  could inspire plant growth or optional spatial puzzles.
- **Ecology:** relationships between habitat, plants and creatures could inspire
  understandable interactions.
- **Soil and flower colour:** some bigleaf hydrangeas can shift between blue and
  pink as soil acidity changes the availability of aluminium. Different
  varieties respond differently; white varieties may not change. This could
  inspire a soil-sensitive plant, not a universal rule for every flower.
  [Horticultural reference](https://www.umass.edu/agriculture-food-environment/ht/home-lawn-garden/fact-sheets/growing-tips-hydrangeas-color-fertilizing).
- **Chaos theory:** investigate sensitivity to initial conditions separately;
  not every irregular pattern or fractal is evidence of chaos.

For context, [experiments with entangled photons](https://www.nobelprize.org/prizes/physics/2022/press-release/)
show correlations that cannot be explained by local hidden-variable models;
they do not provide a way to send a controllable faster-than-light message.
[Wireless power transfer](https://www.energy.gov/technologycommercialization/events/national-lab-discovery-series-unveiling-polyphase-wireless-power)
is real, but requires an energy source.

Any science connection should be accurate about what is real and what is
fantasy. Avoid making exact hidden layouts or external research mandatory for
ordinary progress; consider discoverable clues, feedback and accessible
alternatives.

## Roadmap: the Sacred Clearing

The first scope goal is a small, polished single-player clearing with a sacred
pond or stream, one controllable fairy, collecting and planting, one visible
world response, and a save that can be reopened. This tests the experience
without committing to a full economy, ecosystem or multiplayer implementation.
The iterations are ordered by learning value, not calendar dates.

1. **Understand and stabilise the existing project.** Inspect the scene tree
   and current scripts on the development computer. Verify movement, tree
   collision and seed pickup; do not assume earlier instructions were completed.
   Done when the current behaviour and code are understood.
2. **Complete a basic loop.** Move inventory from the fairy to the world;
   collect a seed, show its count and spend one to plant. Reject invalid
   placement without losing resources. Done when the loop works in one session.
3. **Give water a presence.** Create one pleasant clearing with a sacred pond
   or stream, using permitted artwork and appropriate visual or sound cues.
   A static water area is sufficient; realistic fluid physics are not required.
   Done when the space is navigable, readable and enjoyable to visit.
4. **Test one response.** Add a small, observable interaction between water
   and a plant, such as a visual change or lights. The exact behaviour is an
   experiment, not a final rule. Done when someone can notice and investigate
   the response without needing an external guide.
5. **Persist the clearing.** Save and restore world inventory and planted
   objects; handle errors visibly. Done when the result survives reopening.
6. **Playtest and review.** Let people try the clearing; record confusion,
   delight, repetitive actions and accessibility issues. Decide what to
   improve, remove or test next rather than simply adding features.
7. **Investigate cooperation early, before major expansion.** Explore how
   either player can access the same world alone, and how simultaneous or
   separate changes are resolved. A manually transferred save is only an
   experiment, not a complete shared-world or conflict-resolution solution.

The world inventory, action rules and saved state should not depend on a
specific fairy or player. This supports future exploration but does not make
the game multiplayer-ready by itself.

For now, the people learning Godot make the project changes by hand, with
explanations and review. Later agent-assisted editing is optional. Keep the
learning work and design choices understandable enough to discuss and show,
and share only artwork and assets with appropriate permission.

## Backlog

### Now: establish a playable core

- [ ] Inspect the existing Godot project and its current pickup and movement
      scripts before making changes.
- [ ] Create one shared inventory for the current world, independent of fairy
      and player instances; remove the prototype's personal seed count.
- [ ] Make an eligible fairy collect a seed into that inventory immediately.
      Ensure a pickup is credited only once and stays available if collection
      cannot complete.
- [ ] Display the shared seed count.
- [ ] Distinguish flower seeds and tree saplings in the shared inventory, then
      let the player choose and plant each kind. An invalid or failed placement
      must not consume its resource.
- [ ] Playtest a graphical planting bar with resource counts, a clear selected
      plant and feedback when planting is not possible. Clicking the bar must
      not plant in the world behind it.
- [x] Save and reopen the world, retaining the shared inventory and planted
      trees. Define how incompatible or invalid saves are reported.
- [ ] Play the loop: move, collect, plant, observe, save and reload. Record
      what is satisfying, confusing or repetitive before adding systems.
- [ ] Create a small sacred pond or stream in the clearing without requiring
      realistic water simulation.

### Next: small design experiments

- [ ] Playtest the light and sigil experiment. Does it feel magical, does the
      spacing still look organic, and do hints help without feeling like
      paint-by-numbers?
- [ ] Playtest settled groves (built): do finished patterns look calm and
      beautiful, is the ripe seed easy to notice, and is resting light still
      readable? Decide whether trees should also hold seeds instead of
      scattering saplings.
- [ ] Playtest company (built): do mixed groves look better than single-kind
      ones, is the shared colour noticeable but gentle, and do the three pond
      moods feel different and equally lovely?
- [ ] Playtest waking trees and storms (built): is it clear that dew is for trees,
      do storms feel soothing, do they come at a good pace, and is it fun to
      plan which flowers a tree feeds?
- [ ] Playtest saving and the sky in the pond (built): does the garden come back as
      you left it, can you steer the sky, and do you notice the constellations?
- [ ] Playtest growth around trees (built): do you notice that lilies gather near
      flowers, and does a grown tree feel richer without looking crowded?
- [ ] Playtest free plant removal and the softer pond reflection: is removing
      deliberate and intuitive, and can you see the fish, lilies and sky?
- [ ] Playtest water and moon phases (built): can you see which flowers are
      watered, does the garden stay calm, and are the moon's phases visible?
- [ ] Add water as the second sense, with an awake pond sending it along
      threads. Add shade feedback only if company and water are fun and readable.
- [ ] Allow more natural tree spacing so crowns can overlap into forest scenes;
      trees currently keep a wide uniform distance from everything.
- [ ] Replace the temporary moonbell, moonbell seed, water lily, goldfish, moss,
      ivy, reed, twilight dew and tiny bloom in `placeholder_art/` with hand-drawn art.
- [ ] Develop the planting interface into a cohesive, accessible game UI;
      its visual design and wider inventory and menu features remain open.
- [ ] Try a small planting experiment with one tree sapling and two flower
      seeds as simple pickups. A tree creates a shaded area; a flower placed in
      it shows one clear visual change. Test the interaction before adding
      reproduction, weather or a crafting system.
- [ ] Try lights travelling between two nearby flowers independently of a
      pond, then let a nearby pond respond with one visible sign of life. A
      static placeholder is sufficient; animation and simulation can wait.
- [ ] Explore a forgiving flower-connection pattern that reveals a crystal
      structure; fairy habitation is a separate, later possibility.
- [ ] Explore discovery of a new plant or ingredient through a combination of
      resources and observable conditions, such as water and tree shade.
      Keep the result understandable and avoid making exact hidden recipes
      mandatory.
- [ ] Prototype one visible world response to a plant near water; compare it
      with a version without the response.
- [ ] Explore how lights update their routes and connections as the landscape
      changes, including moving or disappearing destinations and obstacles.
      Distinguish following moving endpoints from finding a path around terrain.
- [ ] Investigate obstacle-aware light routing later; the first moving light
      can follow its endpoints without navigating around intervening objects.
- [ ] Explore whether travelling lights can create visible connections that
      influence nearby world interactions; investigate player travel separately.
- [ ] Discuss electricity-inspired light networks, including object roles,
      possible lake responses, waves and vibrations. Compare small, readable
      interactions before choosing rules, rewards or a simulation approach.
- [ ] Explore flower reproduction, over-collection and recovery from local
      disappearance. Test whether care feels calming rather than obligatory.
- [ ] Prototype one flower reproducing under one observable condition. Test
      whether choosing to collect it or leave it to reproduce is interesting;
      do not add permanent extinction to this first experiment.
- [ ] Explore visible traces and seed-based restoration as a way for a place to
      remember plants that have disappeared from the landscape.
- [ ] Explore plants distracting or guiding walking seeds, and whether players
      find those behaviours charming and understandable.
- [ ] Explore gradual atmospheric responses to landscape patterns, such as
      mist, music or changes to the night sky.
- [ ] Experiment with one low-stakes pattern interaction and useful feedback.
      Check whether players discover it without feeling forced to use a guide.
- [ ] Prototype one whimsical delivery idea, such as a walking resource, and
      evaluate whether watching or using it remains enjoyable.
- [ ] Explore a tiny combination of magic effects with bounded, understandable
      outcomes. Check whether discovery is fun without producing overwhelming
      complexity.
- [ ] Compare the experiments, choose a primary direction, and explicitly
      set aside ideas that dilute it.

### Later: progression and scope

- [ ] Investigate progression through discoveries, new choices and world
      changes rather than merely larger resource quantities.
- [ ] Explore possible resource and building tiers, costs, accessibility, and
      safeguards against repetitive grinding. Do not fix numbers prematurely.
- [ ] Explore creature and dungeon interactions compatible with a calm game
      where player characters are not attacked.
- [ ] Define how autonomous fairies are gained and what they do; prototype
      only after the player-controlled loop is enjoyable.
- [ ] Still open: whether anything changes while 
      nobody is playing; “no surprise offline 
      losses” isn’t recorded as a starting 
      principle.
- [ ] Research comparable games and talk to potential players before claiming
      the proposed audience or niche is underserved.

### Later: shared-world cooperation

- [ ] Define how a second player joins and how each player can access the same
      world while the other is absent.
- [ ] Compare local, hosted and other storage and connection options; assess
      their cost, privacy, availability and operational burden.
- [ ] Decide what happens when players make separate offline changes. Avoid
      silently overwriting either player's progress.
- [ ] Design one authoritative way to resolve simultaneous pickup and
      spending requests, then synchronise the resulting world state.
- [ ] Test simultaneous collection and spending, disconnection, recovery and
      preservation of both players' work.

## Decisions and open questions

- [ ] **Creative focus:** which single experience should the game do
      exceptionally well? Which attractive ideas should be set aside?
- [ ] **Resource delivery:** keep immediate credit, use physical carrying, use
      magic delivery, or allow more than one? The prototype uses immediate
      credit only.
- [ ] **Discovery:** how mysterious should world rules be, and how should the
      game communicate them without forcing players to consult a guide?
- [ ] **Creative generation:** which outcomes should be player-composed,
      procedurally varied, handcrafted, or some combination?
- [ ] **Progression:** which actions unlock possibilities, and how do we make
      increased difficulty interesting rather than grindy?
- [ ] **Growing and discovery:** how are seeds, saplings and magical
      ingredients obtained? Which interactions propagate known species, and
      which reveal new ones?
- [ ] **Environmental influences:** how should tree shade, water and eventual
      weather interact, and how can players understand their effects?
- [ ] **Living-world recovery:** what counts as extinction, where can seeds
      come from, and how much work should restoration require? Decide whether
      and how a world changes while nobody is playing.
- [ ] **Sacred water:** which aspects of water are atmospheric, interactive or
      important to progression? What should remain optional?
- [ ] **World persistence:** where does the shared world live, who can access
      it, and how are conflicting changes resolved?
- [ ] **Cooperation:** local, online, or both? How should joining, permissions
      and shared spending work?
- [ ] **Autonomous fairies:** how are they obtained, directed and represented?
      What happens to them while nobody is playing?
- [ ] **Art:** what variation is appropriate for the human-made artwork, and
      what do the asset licences permit?

## Design and engineering guardrails

- Keep the world and inventory independent of any specific player or fairy.
  Player and autonomous behaviour can later invoke the same world rules.
- Keep current implementation single-player; do not build a networking
  framework in advance. Shared-world saves and future synchronisation require
  explicit design and testing.
- Validate actions before changing shared state; failed actions must not lose
  resources. Notify the interface after successful changes.
- Separate saved game state from its visual presentation. Preserve placed
  objects and inventory across reloads.
- Prefer a few understandable interactions over a large, opaque simulation.
  Reuse human-made art in ways consistent with its licences.
- For the living-world experiments, start with visible, gradual and recoverable
  decline and no surprise losses while nobody is playing. Revisit these as
  design decisions rather than treating them as permanent rules.
- Review the big picture periodically: what have we learned, what is the
  primary experience, and what should we simplify or remove?

## References for exploration

- [Minecraft world generation overview](https://learn.microsoft.com/en-us/minecraft/creator/documents/world-generation)
- [Minecraft redstone guide](https://learn.microsoft.com/en-us/minecraft/creator/documents/redstoneguide)
- [Pattern formation: an introduction to mathematical modelling](https://opentextbooks.library.arizona.edu/mathematicalmodeling/chapter/pattern-formation/)
- [Kamaeru: A Frog Refuge](https://store.steampowered.com/app/1978150/)
- [Everafter Falls](https://store.steampowered.com/app/1416960/Everafter_Falls/)
