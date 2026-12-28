extends RefCounted
## What one walking seed is doing. WalkingSeeds moves it.

## TRAVELLING: heading for a charged flower, a gathering, or the store.
## MEETING: waiting at a flower for a second seed.
## RESTING: standing still for a while, hiding or blocked.
## FLEEING: running from lightning.
## GATHERED: belongs to a ring or a temporary circle, and walks around it.
enum State { TRAVELLING, MEETING, RESTING, FLEEING, GATHERED }

var state: State = State.TRAVELLING
var path := PackedVector2Array()
## The flower it is heading for, or null for the store. Untyped, as it may be freed.
var target = null
## The flower it waits at or circles without a ring. Untyped, as it may be freed.
var flower = null
## The seed ring it belongs to. It stays a member while fleeing and hiding.
var ring = null
## Flowers that no longer interest it.
var visited: Array = []
## Seconds left while MEETING or RESTING.
var timer: float = 0.0
## Seconds until it looks around for something more interesting.
var look: float = 0.0
## Where it is on its circle.
var angle: float = 0.0


func travel() -> void:
	state = State.TRAVELLING
	flower = null
	path = PackedVector2Array()


func rest(seconds: float) -> void:
	state = State.RESTING
	flower = null
	path = PackedVector2Array()
	timer = seconds


func gather(around: SacredPlant) -> void:
	state = State.GATHERED
	flower = around
	path = PackedVector2Array()
	if not around in visited:
		visited.append(around)


func join_ring(new_ring: Node2D) -> void:
	gather(new_ring.flower)
	flower = null
	ring = new_ring


## A fleeing seed finishes its run first.
func leave_ring() -> void:
	ring = null
	if state == State.GATHERED or state == State.RESTING:
		travel()


func flee(route: PackedVector2Array) -> void:
	state = State.FLEEING
	target = null
	flower = null
	path = route
