# Fae Realms: concept outline

This describes what the game is for and which features belong in it. It changes
rarely. Day-to-day ideas and priorities live in the [backlog](BACKLOG.md);
implemented rules live in the [interaction catalogue](INTERACTIONS.md).
Labels: **built** = in the prototype now; **proposal** = agreed direction, not
built; **open** = undecided.

## Game summary

**Fae Realms** is a single-player woodland garden in Godot 4.8. The pleasure
is in arranging living things and noticing what starts to happen between
them. Planting one tree can shade a flower, close a gap in a grove and frame
the pond. The creatures are small, endearing and occasionally unnerving.

**Playable now.** A fairy plants flowers and trees, connects them with light,
awakens the pond and cultivates a gathering of walking seeds. Storms raise
arches and hatch lanternwings. Three moths spin a cocoon. Its pocket storm,
the Drizzelknot, marks the current ending. Players can keep gardening, open
the book and take postcards. Art and progression are still in development.

**Where it is going.** The player becomes an unseen spirit. Their garden is
a living circuit whose charge, moisture and history are legible in plants,
visitors and reflections. Something in the water responds. The first complete
release ends when a five-eyed moth deity hatches and makes the garden its home.

**The central design question.** Once the player can grow everything, what
makes them want to rearrange the garden tomorrow? One test is whether opening
a patch of canopy to light feels worth disturbing the shade where a fox
sleeps. Different gardens should invite different lives. A player should be
able to see why, change their mind and try another arrangement.

## The promise

> Create a living place and discover what it can become.

A calm, angled-2D woodland garden. Players may choose lasting transformations.
Failed actions protect what they have grown. Three rewards feed each other.

| Reward | What the player does | What they get |
|---|---|---|
| **Create** | Plant, arrange and reshape a garden | A place that looks beautiful and is visibly theirs |
| **Discover** | Notice how living things affect each other and try combinations | The pleasure of "I worked out why that happened" |
| **Nurture** | Look after inhabitants and special places | Creatures and structures that grow with the garden and change it |

Not every garden has to use every system. A player who only wants a beautiful
forest lake should get one. A player who loves puzzles should find deeper
combinations. A player who loves creatures should be able to raise them.

## Part I | The living circuit

**Design target for Chapters I–III.** The [work order](BACKLOG.md#agreed-work-order)
governs implementation. Earlier prototype examples below record where the game
started. See [current interactions](INTERACTIONS.md) for the actual rules today.

The player is the awakening spirit of the glade. The cursor is its fingertip.
The Sovereign embodies the union of opposites, the alchemical Rebis. Storm and
dew meet in something vast, tender and a little ridiculous. It sometimes comes
close to investigate who has been touching its garden. These are storytelling
motifs. Let players form their own interpretation.

### Chapter I | A reflection answers

Place living material directly. The field guide records what grows here.
The pond always has a sky. At the bank a shoot and its reflection can touch.
Twilight dew forms at that contact. Potential differences draw the little
walking seeds into the garden. There is no inventory grind, mandatory pond
ring or special payment for a triangle.

### Chapter II | The stones remember

Every ecological entity contributes as a source, wire, resistor, capacitor or
oscillator. All closed paths can resonate. Geometry and phase matter. Energy
can be stored, transferred or grounded. A seed carries it away. An overloaded
bloom may change shape, prune overcrowding or pulse across a gap. The habits
of wildlife make the energy visible in quieter places.

A gathering of charged seeds can draw lightning to the stones. The three arches
take shape. A surge through a highly resonant completed nexus can fuse the wet
ground into Fulgurite. The crystal keeps the exact traits and tuning of a plant
beside it and broadcasts them through linked life. Dismantling gives no crystal.

### Chapter III | The keeper of the crossing

Three lanternwings spin a silk cradle. In a storm the Dew-Maw Sovereign hatches.
The moths return. The little god roams, leads processions and occasionally
breathes out a pocket rain cloud. The book and postcards mark a complete
ending. The keeper stays, and the player can go on gardening.

### The Wood Beneath the Water

Keep the sky, weather, mapped stars and direction of reflected trees consistent
enough for one small discrepancy to be unmistakable. A sleeping fox opens its
eyes only in the water. A pilgrim steps into its reflection. A star or spirit-fish
stirs underneath. A poetic line in the book can linger after the moment.

A possible fragment reads *On this bank the fox had closed both eyes.*

Save the deeper crossing for Chapter IV. Part I needs only the reflected hints.
Additional waters, companion fairies, adaptive music, large spell systems and
multiplayer remain outside this milestone.

### Memory of forces

A seed from a storm-struck plant can carry part of that encounter elsewhere.
Four values, storm, dew, shadow and bloom, describe accumulated influences.
The game can use the same memory to shape conductivity, wing markings or
petal geometry through bounded deterministic variation. Preserve the seed
of a pattern across movement and reloads. Keep short-lived electrical state
separate so a lightning flash cannot redraw every creature.

Players should be able to predict the kind of response while discovering
the particular form. A pine’s crown might pulse, then a tuned blossom across
a gap answers in the same rhythm. A faint corona and a travelling pause echo
Tesla’s experiments with resonance. Wireless magic and the crystal’s powers
are fiction. Emergence comes from interacting local rules, without runtime
agents or API keys.

## Where the science inspirations belong

Science is a source of **feel and structure**, never homework. The player never
needs to know physics. Nothing in the game claims to be real science.

| Inspiration | Place in the game | Purpose |
|---|---|---|
| **Circuits** | The design language: source, connection, condition, response | Makes interactions readable and combinable |
| **Tesla, resonance** | Charged things affect tuned things nearby without a thread; storms as a source | Wonder, and a second way to connect besides threads |
| **Fractals, self-similarity** | Branching undergrowth, moss, ring shapes, spell glyphs | Aesthetic reward; patterns repeat at different sizes |
| **Emergence** | Simple local rules (seeds noticing each other) produce gatherings nobody scripted | Surprise that comes from the player's own garden |
| **Chaos** | Deterministic, sensitive patterns that make spells and inhabitants individual | Uniqueness the player authored, not luck |
| **Quantum-inspired** | Paired things showing coordinated light or song at a distance | Pure fantasy mood; never claims controllable faster-than-light messages |

## Later exploration | Invented spells and real chaos

**What chaos means here.** A chaotic system is fully deterministic: the same
starting values always produce the same result. But tiny changes in the
starting values lead to very different results, while the result stays within
a bounded shape. Randomness is different: the same inputs give different
results. The game uses chaos, not randomness, for invention.

**Why this matters for play.** If a spell's outcome comes from the player's
own choices through a chaotic process, then:

- the same weave always gives the same spell, so it can be rediscovered,
  shared and refined (it is a discovery, not a lottery);
- a slightly different weave gives a noticeably different spell, so spells
  feel individual to each player;
- the result stays inside designed limits, so nothing breaks the garden.

**How it could work (proposal, to prototype small).**

1. The player **weaves**: traces a route along their own
   connected flowers, or chooses a few ingredients (flower colours, a tree,
   water).
2. The game turns the weave into a handful of starting numbers: the order of
   flower colours, angles between links, route length.
3. Those numbers feed a small, well-known chaotic system run for a fixed number
   of steps, for example a logistic map, coupled pendulums or a strange
   attractor such as the Lorenz or Clifford attractor.
4. The output picks values inside **safe, designed ranges**: the spell's glyph
   shape (attractor drawings look naturally beautiful), its colour, its pulse
   rhythm, its reach, and which one of a few designed effects it leans toward.
5. The player names and keeps spells they like in a spellbook.

Designed effects stay few and gentle (for example: bloom, colour shift, call
seeds, brief rain, light a path). Chaos selects and shapes; it never creates
unbounded effects, destroys plants or loses resources.

**Open:** which chaotic system feels best, how much of the mapping should be
learnable, how many effects to start with, and whether inhabitants use the
same mechanism for their appearance (a natural fit).

## Prototype example | The Lantern Circle

This is the earlier v1 route. The Part I design above supersedes the fairy,
triangle gifts, mandatory pond ring and permanent cloud ending.

A small story showing create, discover and nurture working together. It is the
test case for whether the concept works. Status per step in brackets.

1. **Create.** The player plants red flowers and moonbells around the pond,
   links them into a ring, and plants two trees on the bank. The pond wakes;
   the woodland floor, mist and canopy light begin to appear. [built]
2. **Discover.** Twilight dew wakes a tree. A storm comes and lightning charges
   it. Nearby linked flowers glow and grow extra blossoms. [built]
3. **Unlock.** The pond ring has woken the seeds: ripe ones now walk. [built]
4. **Notice.** Passing a charged flower, walking seeds pause. When two visits
   overlap, they circle the flower and attract nearby walking seeds. A third
   seed turns the circle into a ring that waits through three storms; nearby
   lightning can startle a temporary circle away, but not a ring. [built]
5. **Choose.** The player can watch the gathering or collect its seeds.
   A temporary circle ends after a short while or when the flower's charge
   fades, and its seeds resume delivery. [built]
6. **Awaken.** Lightning can choose the ring as readily as an awake tree. Its
   seeds hide, return, and the ring becomes a lasting **altar**. [built] The
   player leaves twilight dew on it as a gift; the next lightning takes it,
   raises a stone arch and hatches a lanternwing whose wing pattern comes from
   the circle through the chaotic process. Three gifts close the stone circle:
   the folk-tale rule of three. [built] Other offerings that shape its traits
   (flower, moonbell or woodland seeds, a pine sapling) remain a [proposal].
7. **Nurture.** Lanternwings, a fantasy mix of moth and firefly, sip light from
   charged flowers and carry it to dark ones, crossing gaps that threads cannot,
   such as the pond. [built, simple] Following the fairy's light at night and
   drawing light displays remain a [proposal].
8. **Gather.** Three lanternwings drawn to the same charged tree wrap it in a
   cocoon that twitches and pulses: eerie but harmless. A later storm hatches a
   **Drizzelknot**, a catlike pocket storm whose looks come from its three
   parents, followed by the ending: book of pressed flowers and postcard. [built]
9. **Become.** The garden now looks different because of choices the player
   made: a stone circle, living lights crossing the water, a new neighbour.
   Another circle gives a different lanternwing.

**What this example must prove in a playtest:** the player notices the
gathering without being told; they understand roughly why it happened; they
care about the lanternwing; and the garden looks better afterwards. If any of these
fail, fix that before adding more features.

**Open in this example:** what the closed stone circle gives back and which
other resources make good offerings. The tone stays eerie-cute, never horror (a horror variant is a
joke for much later).

Offerings are used up. They may leave an inert residue, but only if it has a
role (decoration or a later use); otherwise it adds a pointless item.

## Earlier experiments with chains, numbers and rewards

A **chain** is the number of distinct conditions or player actions needed to
reach a result.

| Chain length | Reward | Example |
|---|---|---|
| 1-2 | Small, frequent, visible response | A flower links; a tree casts shade |
| 3 | A discovery | Mixed sigil gives dew; dew wakes a tree |
| 5 | A major, rare reward; not obvious | Lantern Circle awakening |
| 7 | Upper limit, for the game's deepest secrets | Cocoon hatching |

- Cap any chain at 7. Beyond that, players cannot remember why something
  happened, and it feels like a hidden recipe rather than a discovery.
- Each step must leave a visible trace, so the player can see progress and
  retrace the chain. Grow the game by **branching** chains, not lengthening them.
- Mystic numbers and primes (3, 5, 7, 13) are good thresholds and visual
  rhythms: a triangle sigil is already 3; a cocoon might need 7 lanternwings;
  a display might pulse in a 13-beat pattern. The game should show the
  number (seven cocoon segments, five lit blossoms) rather than require
  the player to guess it.

## Chaos with direction

The chaos formula stays, and it must follow the player's actions and the
garden's light, not a recipe list. Its starting numbers come from things the
player shaped, all read at the moment lightning strikes the altar:

1. **Light:** the direction and strength of light reaching the altar through
   the player's linked flowers and charged trees.
2. **Offerings:** which existing garden resources the player placed on the
   altar, and how many. No new item types are needed for this.
3. **Arrangement:** how the seed circle is shaped.

Similar choices give related results; very different choices give clearly
different ones. Each offering pushes traits in a direction (dew might lean
towards dusk colours, a pine sapling towards a darker, woodland look) instead
of selecting a fixed creature, so there is no recipe list to look up.

## Later possibilities

- **Fog creatures.** Creatures shaped from the forest lake's mist (inspired by
  artists who draw fog creatures into mountain photographs, not copying their
  work). They fit the existing mist and eerie-cute tone. They could be one
  answer to "what hatches", or an ambient discovery in an old forest lake.
  Not designed or built.

## Guardrails

See the [backlog](BACKLOG.md#guardrails). Keep play calm and causes visible.
Lasting transformations need a readable commitment. Let players recover
from mistakes without grinding or following a mandatory layout.
