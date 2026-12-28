# Fae Realms: concept outline

This describes what the game is for and which features belong in it. It changes
rarely. Day-to-day ideas and priorities live in the [backlog](BACKLOG.md);
implemented rules live in the [interaction catalogue](INTERACTIONS.md).
Labels: **built** = in the prototype now; **proposal** = agreed direction, not
built; **open** = undecided.

## The promise

> Create a living place and discover what it can become.

A calm, angled-2D fairy garden. The fairy is never attacked and nothing is lost
by waiting. Three rewards matter equally and feed each other:

| Reward | What the player does | What they get |
|---|---|---|
| **Create** | Plant, arrange and reshape a garden | A place that looks beautiful and is visibly theirs |
| **Discover** | Notice how living things affect each other and try combinations | The pleasure of "I worked out why that happened" |
| **Nurture** | Look after inhabitants and special places | Creatures and structures that grow with the garden and change it |

Not every garden has to use every system. A player who only wants a beautiful
forest lake should get one. A player who loves puzzles should find deeper
combinations. A player who loves creatures should be able to raise them.

## One design language: living circuits

Everything uses the same four ideas, so new features extend one language
instead of adding unrelated subsystems:

| Part | Meaning in the garden | Built examples |
|---|---|---|
| **Source** | Something that gives energy, water or influence | Pond, charged tree, storm |
| **Connection** | Something that carries it | Flower threads, tree shade, pond ring |
| **Condition** | Something that must be true for a response | Mature, watered, shaded, enclosed by a sigil |
| **Response** | What visibly changes | Dew, woodland seeds, undergrowth, forest lake, colour |

A player who understands one interaction should be able to guess at the next.

## Compact feature set

Keep the game to these features until playtests show they are enjoyable.

1. **Garden shaping (built, keep refining).** Plants, trees, pines, the pond,
   forest lake, colour sharing, undergrowth. This is the foundation.
2. **Living connections (built, extend carefully).** Flower threads, sigils,
   pond ring, water and charge spreading through links.
3. **Weather and lightning (built).** Storms charge awake trees.
4. **Afterglow (first experiment built).** After a strike, the fairy can collect a little
   leftover light near the tree. It is stored in a small, limited vessel.
   Collecting does **not** drain the tree's charge, at least at first. Basic
   gardening never costs afterglow. Starting the seed-walking spell on a grown
   flower costs one afterglow; stopping is free. A new garden starts with 3,
   the vessel holds 7, and each strike leaves one. [built as first experiment]
5. **Woven spells (proposal).** Spells are discovered or invented, not bought
   from a list. See [Invented spells](#invented-spells-and-real-chaos).
6. **Gatherings and inhabitants (proposal).** Walking seeds (built) can gather
   where charge lingers. A lasting gathering can form a meeting place; a later
   lightning strike can bring an inhabitant or structure to life there.
7. **Inhabitants that change the garden (proposal).** An inhabitant needs
   something from the garden and gives something back, so nurturing feeds
   creating and discovering.

### Deliberately postponed

A large spell catalogue, several currencies, detailed electrical or quantum
simulation, combat and dungeons, multiplayer, and generative AI. Each may
return later if it serves the promise above.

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

## Invented spells and real chaos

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

1. The player **weaves**: spends afterglow and traces a route along their own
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

## Example of the complete experience: the Lantern Circle

A small story showing create, discover and nurture working together. It is the
test case for whether the concept works. Status per step in brackets.

1. **Create.** The player plants red flowers and moonbells around the pond,
   links them into a ring, and plants two trees on the bank. The pond wakes;
   the woodland floor, mist and canopy light begin to appear. [built]
2. **Discover.** Twilight dew wakes a tree. A storm comes and lightning charges
   it. Nearby linked flowers glow and grow extra blossoms. [built]
3. **Collect.** Afterglow lingers after the strike; the fairy gathers some.
   The tree keeps its charge. [built]
4. **Notice.** The player spends afterglow to cast the seed-walking spell on a
   flower. Passing a charged flower, walking seeds pause. When two visits
   overlap, they circle the flower and attract nearby walking seeds. A third
   seed turns the circle into a ring that waits through three storms; nearby
   lightning can startle a temporary circle away, but not a ring. [built]
5. **Choose.** The player can watch the gathering or collect its seeds.
   A temporary circle ends after a short while or when the flower's charge
   fades, and its seeds resume delivery. [built]
6. **Awaken.** Lightning can choose the ring as readily as an awake tree. Its
   seeds hide, return, and the ring becomes a lasting **altar**. [built] The
   player can place existing garden resources on it as offerings (flower,
   moonbell or woodland seeds, twilight dew, a pine sapling). When lightning
   strikes, a lanternwing appears and the offerings are used up. They influence
   its traits; its wing pattern comes from the circle's arrangement through the
   chaotic process, so it is individual to that garden. [proposal]
7. **Nurture.** Lanternwings, a fantasy mix of moth and firefly, follow the
   brightest nearby light at night. They sip light from charged flowers and
   carry it to where they settle, crossing gaps that threads cannot, such as
   the pond. Together they draw light displays. The player steers them by
   deciding where light shines. [proposal]
8. **Gather.** Many lanternwings drawn to the same tree wrap it in a cocoon that
   twitches and pulses: eerie but harmless. Something hatches from the tree.
   [proposal; what hatches is open]
9. **Become.** The garden now looks different because of choices the player
   made: a lit circle, living lights crossing the water, a transformed tree.
   Another circle with other offerings gives a different lanternwing.

**What this example must prove in a playtest:** the player notices the
gathering without being told; they understand roughly why it happened; they
care about the lanternwing; and the garden looks better afterwards. If any of these
fail, fix that before adding more features.

**Open in this example:** what happens to the altar after a lanternwing,
whether the afterglow amounts feel right,
which existing resources make good offerings, how many lanternwings make a
cocoon, and what hatches. Something likeable, not a generic monster; a
comical moth-guardian is one candidate. The tone stays eerie-cute, never
horror (a horror variant is a joke for much later).

Offerings are used up. They may leave an inert residue, but only if it has a
role (decoration or a later use); otherwise it adds a pointless item.

## Chains, numbers and rewards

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

The guardrails in the [backlog](BACKLOG.md#guardrails) apply. In short: calm,
no punishing loss, visible causes and effects, no mandatory layout, no grind,
recoverable resources, science as inspiration only.
