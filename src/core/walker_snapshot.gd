class_name WalkerSnapshot
extends RefCounted
## The v2 walker part of GardenSnapshot. Routes and grid nodes stay transient.

const EMPTY := ["id", "activity"]
const OCCUPIED := EMPTY + [
	"seed_id", "automatic", "position", "site_id", "destination_id", "departure_potential",
]
const MOVING := OCCUPIED + ["trip_start", "trip_distance"]
const RESTING := OCCUPIED + ["rest_steps"]
const WEAVING := RESTING + ["weave_target"]

var automatic := false
var motion: WalkerState


static func capture(model: GardenModel, id: String, seed: String) -> Dictionary:
	var state := model.walker_by_id(id)
	if state == null:
		return {"id": id, "activity": "empty"}
	var entry := {
		"id": id,
		"seed_id": seed,
		"automatic": model._owners[id] is GardenModel.AutomaticWalker,
		"activity": WalkerState.Activity.keys()[state.activity].to_lower(),
		"position": [state.position.x, state.position.y],
		"site_id": state.site_id,
		"destination_id": state.destination_id,
		"departure_potential": state.departure_potential,
	}
	if state.pulse_steps > 0:
		entry["pulse_steps"] = state.pulse_steps
	if state.dormant_steps > 0:
		entry["dormant_steps"] = state.dormant_steps
	if state.activity in [WalkerState.Activity.WALKING, WalkerState.Activity.TO_POND]:
		entry["trip_start"] = [state.trip_start.x, state.trip_start.y]
		entry["trip_distance"] = state.trip_distance
	elif state.activity == WalkerState.Activity.WEAVING:
		entry["weave_target"] = [state.weave_target.x, state.weave_target.y]
		entry["rest_steps"] = state.rest_steps
	elif state.activity == WalkerState.Activity.AT_SITE:
		entry["rest_steps"] = state.rest_steps
	return entry


## Called only on a private candidate after validating owner and parent references.
static func decode(model: GardenModel, entry: Variant, seed: String, parent: GardenModel.Plant) -> WalkerSnapshot:
	var walker := WalkerSnapshot.new()
	if entry is String:
		# Older v2 data registered an owner ID without any motion.
		if seed.is_empty():
			return walker
		if parent == null:
			return null
		var nav := model._walker_navigation()
		var spot := nav.root_position(parent.position)
		if not nav.is_clear(spot, spot):
			return null
		walker.motion = WalkerState.new(parent.id, spot)
		return walker
	if not entry is Dictionary or not entry.get("activity") is String:
		return null
	if seed.is_empty():
		return walker if GardenSnapshot._matches(entry, EMPTY) and entry["activity"] == "empty" else null
	var fields := MOVING if entry["activity"] in ["walking", "to_pond"] else OCCUPIED
	# Older v2 visitors begin with no credited rest.
	if entry["activity"] == "weaving":
		fields = WEAVING
		if model._sources[seed].charge < WalkerState.MIN_CHARGE:
			return null
	elif entry["activity"] == "at_site" and entry.has("rest_steps"):
		fields = RESTING
		if not GardenSnapshot._uint(entry["rest_steps"], WalkerState.REST_STEPS):
			return null
		if entry["rest_steps"] > 0 and model._sources[seed].charge < WalkerState.MIN_CHARGE:
			return null
	if entry.has("dormant_steps"):
		if entry["activity"] not in ["at_site", "weaving", "stranded"]:
			return null
		if not GardenSnapshot._uint(entry["dormant_steps"], WalkerState.DORMANT_LIMIT) or entry["dormant_steps"] == 0:
			return null
		fields = fields + ["dormant_steps"]
	if entry.has("pulse_steps"):
		if entry["activity"] not in ["at_site", "weaving"]:
			return null
		if not GardenSnapshot._uint(entry["pulse_steps"], WalkerState.PULSE_STEPS + 1) or entry["pulse_steps"] == 0:
			return null
		fields = fields + ["pulse_steps"]
	if not GardenSnapshot._matches(entry, fields):
		return null
	if not entry["seed_id"] is String or entry["seed_id"] != seed:
		return null
	if not entry["automatic"] is bool or model._ground == null:
		return null
	walker.automatic = entry["automatic"]
	walker.motion = _motion(model, entry, parent)
	if walker.motion == null:
		return null
	if walker.motion.rest_steps > 0 and not WalkerState.matches_flower(
			model._sources[seed].charge, walker.motion.departure_potential):
		return null
	walker.motion.dormant_steps = int(entry.get("dormant_steps", 0))
	walker.motion.pulse_steps = int(entry.get("pulse_steps", 0))
	return walker


static func _motion(model: GardenModel, entry: Dictionary, parent: GardenModel.Plant) -> WalkerState:
	if not entry["site_id"] is String or not entry["destination_id"] is String:
		return null
	var site: String = entry["site_id"]
	var destination: String = entry["destination_id"]
	if not site.is_empty() and not _flower(model, site):
		return null
	var nav := model._walker_navigation()
	var spot := GardenSnapshot._point(entry["position"])
	var potential := GardenSnapshot._electrical(entry["departure_potential"])
	if not nav.is_clear(spot, spot) or not is_finite(potential) or potential < 0.0 or potential > 1.0:
		return null
	var state := WalkerState.new(site, spot)
	state.departure_potential = potential
	if entry["activity"] in ["walking", "to_pond"]:
		var pond: bool = entry["activity"] == "to_pond"
		if pond and (not site.is_empty() or not destination.is_empty() or potential != 0.0):
			return null
		if not pond and (destination == site or not _flower(model, destination)):
			return null
		var distance: Variant = entry["trip_distance"]
		if not GardenSnapshot._uint(distance) or fmod(distance, WalkerSteering.STEP_DISTANCE) != 0.0:
			return null
		state.position = GardenSnapshot._point(entry["trip_start"])
		state.destination_id = destination
		if pond:
			if not state.to_pond(nav):
				return null
		elif not state.replan(nav, model._plants[destination].position):
			return null
		state.advance(distance)
		if state.position != spot or state.route.is_empty():
			return null
	elif not destination.is_empty():
		return null
	elif entry["activity"] == "weaving" and not site.is_empty():
		if not GardenSnapshot._uint(entry["rest_steps"]) or entry["rest_steps"] != WalkerState.REST_STEPS:
			return null
		var origin := model._plants[site].position
		var target := GardenSnapshot._point(entry["weave_target"])
		if not model._ground.refusal(target, GardenGround.FLOWER_RADIUS).is_empty():
			return null
		# A later edit can obstruct the target. Recheck reachability on the next light step.
		var offset := target - origin
		if offset.distance_to(offset.snapped(Vector2.ONE * WalkerSettling.SPACING)) > 0.001:
			return null
		if offset.length() < GardenGround.FLOWER_RADIUS * 2 or spot == target:
			return null
		# Extended targets are checked against the restored bed once the
		# undergrowth records are available in GardenSnapshot.
		state.activity = WalkerState.Activity.WEAVING
		state.rest_steps = WalkerState.REST_STEPS
		state.weave_target = target
	elif entry["activity"] == "stranded":
		state.strand()
	elif entry["activity"] == "at_site" and not site.is_empty():
		state.rest_steps = int(entry.get("rest_steps", 0))
		var root := model._plants[site].position
		if spot != root and (parent == null or parent.id != site or not nav.at_root(spot, root)):
			return null
	else:
		return null
	return state


static func _flower(model: GardenModel, id: String) -> bool:
	var plant: GardenModel.Plant = model._plants.get(id)
	return plant != null and plant.kind in ["red", "moonbell"] and plant.lifecycle.is_mature()
