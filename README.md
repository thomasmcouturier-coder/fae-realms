# Fae Realms

## Clearing prototype

Move the fairy with the arrow keys and walk over flower seeds or a sapling to
collect them. Click Flower or Tree in the planting bar, then click the ground
near the fairy. The bar shows the available resources and explains when a spot
cannot be used. Planting does not consume a resource if the spot is invalid.

New plants grow for about 8 seconds before they mature. Mature flowers and
trees drop their own seeds or saplings at random intervals of 8-16 seconds.
Each plant can have up to 3 uncollected drops; walk over them to collect them.
These prototype timings can be adjusted on the Clearing node in the Inspector.
A tree waits to finish growing if the fairy is standing inside its trunk area.

Trees tint nearby flowers blue to demonstrate shade.
The clearing and inventory currently reset when the game closes.

### Light and sigils experiment

1. Two grown flowers of the same kind link with a thread of light when they are
   40-140 pixels apart. Threads never cross each other or the water.
2. After two red flowers link, the ground glows softly wherever a third one
   would complete a triangle.
3. A closed triangle becomes a sigil: light circulates and it leaves one
   moonbell seed. Each flower can belong to only one sigil.
4. Moonbells link up to 240 pixels apart. A closed ring of one kind of flower
   around the pond wakes it, bringing lilies, goldfish and ripples.
5. Flowers in a completed sigil or ring settle. Loose seeds they dropped float to
   the fairy, and each flower then holds one ripe seed; walk up to collect it.
   Moss spreads over the ground, up to the shore inside a pond ring, and the light rests until the fairy is near.

Adjust `connection_reach` on `plant.tscn` and `moonbell.tscn`, and the shared
distance and triangle settings on the Clearing's LightWeb node. Its
`light_speed` and `spiral_radius` control how the breeze of light moves, and
`resting_glow` sets how visible settled light stays. Moss settings are on GroveGround.
The Pond's WaterShape is a `CollisionPolygon2D` traced around the artwork. If
the pond drawing changes, select WaterShape and drag its points to match.

Art in `placeholder_art/` is temporary: SVG drawings written with AI assistance.
Replace it with hand-drawn art by assigning a new texture to the sprite.

After importing the project in Godot, the headless regression test can be run
with `godot --headless --path . --script res://tests/planting_test.gd`.
For propagation checks, use `res://tests/propagation_test.gd` instead,
and for threads, sigils and the pond, `res://tests/sigil_test.gd`.
