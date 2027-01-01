extends RefCounted
## Short readings of committed life. No discoveries are written here.

static func subject(model: GardenModel, id: String) -> String:
	if id == GardenModel.STARTER_ROOT:
		return "The old root\nKeeps a seed safe if a starter lineage vanishes."
	var source := model.source_by_id(id)
	if source != null:
		var seed := model.walker_by_id(source.owner_id)
		var name := "Burgundy flower seed"
		var status := "Ripe in its lotus cup. Click to plant."
		match source.kind:
			"dew":
				return "Twilight dew pearl\nReady to awaken a sleeping broadleaf."
			"pine":
				return "Pine sapling\nPlant near linked flowers to shelter Ghost-Pipes."
			"broadleaf":
				return "Broadleaf sapling\nA young tree ready for planting."
			"moonbell":
				var parent := model.plant_by_id(source.owner_id)
				var bud := parent != null and parent.kind == "red"
				name = "Moonbell bud" if bud else "Moonbell seed"
				status = "Formed in reflected night." if bud else "Ripe in its open husk."
		if seed != null:
			name = "Walking seed"
			status = _walker(model, seed, source.charge)
		elif source.owner_id == GardenModel.STARTER_ROOT:
			status = "Kept safe by the old root. Click to plant."
		return "%s   ·   %d%% charge\n%s" % [name, roundi(100 * source.charge / WalkerState.CAPACITY), status]
	var cluster := model.cluster_by_id(id)
	if cluster != null:
		if cluster.kind == Botany.CARPET:
			return "Soft ground cover\n" + Botany.NOTES[cluster.zone]
		return Botany.reading(cluster.kind)
	var plant := model.plant_by_id(id)
	if plant == null:
		return ""
	if plant.kind == "pine":
		if plant.lifecycle.is_mature():
			return "Pine\nIts needles shelter flowers near connected roots."
		return "Young pine\nIts needle bed will form at maturity."
	if plant.kind == "broadleaf":
		if not plant.lifecycle.is_mature():
			return "Broadleaf\nA young tree reaching for light."
		if not plant.awake:
			return "Sleeping broadleaf\nOffer dew at the roots to wake the tree."
		if plant.vine_steps > 0:
			if plant.has_berries:
				return "Variegated Porcelain Berry\n%s · vine stage %d of %d" % [
					Botany.NAMES[plant.vine_kind], plant.vine_steps, Botany.VINE_STAGES]
			var vine := plant.vine_kind
			return "Awake broadleaf\n%s · vine stage %d of %d" % [
				Botany.NAMES[vine], plant.vine_steps, Botany.VINE_STAGES]
		return "Awake broadleaf\nIts roots relay light between flowers."
	var bloom := "Moonbell" if plant.kind == "moonbell" else "Burgundy flower"
	if not plant.lifecycle.is_mature():
		return bloom + "\nYoung petals are unfolding."
	if model.shore_contact(id).is_finite():
		return bloom + "\nAt the water’s edge, gathering dew."
	if plant.lifecycle.ordinary_source_id.is_empty():
		return bloom + "\nA new seed is ripening in the light."
	return bloom + "\nMature petals gather sunlight."


static func _walker(model: GardenModel, walker: WalkerState, charge: float) -> String:
	if walker.dormant_steps > 0 and walker.rest_steps == WalkerState.REST_STEPS:
		return "Waiting for room. Click to plant before it leaves."
	match walker.activity:
		WalkerState.Activity.TO_POND:
			return "Returning to the pond. Click to plant it here."
		WalkerState.Activity.WEAVING:
			return "Carrying light to a new patch of ground."
		WalkerState.Activity.WALKING:
			return "Walking toward a brighter flower."
		WalkerState.Activity.STRANDED:
			if walker.site_id.is_empty():
				return "Off the path. Seeking a flower. Click to plant."
			return "Off the path. Click to plant this seed."
	if walker.rest_steps == WalkerState.REST_STEPS:
		return "Waiting for room to weave. Still plantable."
	if walker.dormant_steps > 0:
		return "Dormant. Seeking light before returning to water."
	var flower := model.plant_by_id(walker.site_id)
	if walker.rest_steps > 0 or WalkerState.matches_flower(charge, flower.charge):
		return "Resting before weaving new ground cover."
	if flower.charge > charge / WalkerState.CAPACITY:
		return "Charging at the flower."
	return "Waiting for light to gather at the flower."


static func losses(model: GardenModel, plan: GardenModel.Compost, review: bool) -> String:
	var plant := model.plant_by_id(plan.source_id)
	var names := {"red": "red seed", "dew": "dew bead", "broadleaf": "sapling", "pine": "pine sapling",
		"moonbell": "moonbell bud" if plant.kind == "red" else "moonbell seed"}
	var items := PackedStringArray()
	for id in plan.attachments:
		var source := model.source_by_id(id)
		items.append(names.get(source.kind, source.kind))
	var title := "Losses changed" if review else "Compost"
	var kind: String = FieldGuide.NAMES[plant.kind]
	if plan.loses_vine:
		items.append("vine and berries" if plan.loses_berries else "climbing vine")
	if plant.awake:
		kind = "Awake broadleaf"
	return "%s · %s #%d\n%s" % [title, kind, plant.planting_order + 1,
		"No attachments" if items.is_empty() else "Also lost · " + ", ".join(items)]


static func terrain(ground: GardenGround, spot: Vector2) -> String:
	if ground.nearest_water(spot) == spot:
		return "The pond keeps a second sky beneath the leaves."
	if CircuitGraph.contact_at(ground, spot).is_finite():
		return "Here a flower could grow tall enough\nto touch its own reflection."
	return "Soft moss lies waiting for roots."
