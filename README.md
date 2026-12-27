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

Trees tint nearby flowers blue to demonstrate shade. Flowers near the pond
also have a travelling light. These effects are independent experiments.
The clearing and inventory currently reset when the game closes.

A flower's Water Reach is measured from the pond's collision area, not the
centre of its image. The Pond can use an enabled `CollisionShape2D` or
`CollisionPolygon2D`; adjust the collision outline to match the water artwork.
The light still travels to the pond's centre.

After importing the project in Godot, the headless regression test can be run
with `godot --headless --path . --script res://tests/planting_test.gd`.
For propagation checks, use `res://tests/propagation_test.gd` instead.
