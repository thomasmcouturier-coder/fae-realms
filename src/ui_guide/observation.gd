extends RefCounted
## Short readings of committed life. No discoveries are written here.

static func subject(model: GardenModel, id: String) -> String:
	if id == GardenModel.STARTER_ROOT:
		return "The old root remembers the first bloom and the first tree.\nShould either vanish, it will cradle another."
	var source := model.source_by_id(id)
	if source != null:
		if source.owner_id == GardenModel.STARTER_ROOT:
			return "The old root has kept a little life safe for you."
		match source.kind:
			"red":
				return "A ripe seed in a leafy crown.\nTwo bright eyes are watching for a patch of moss."
			"broadleaf":
				return "A sapling nestles among the roots.\nA whole wood sleeps between its leaves."
			"moonbell":
				var parent := model.plant_by_id(source.owner_id)
				if parent != null and parent.kind == "red":
					return "A moonbell bud on a red flower.\nIt found a little night beneath the water."
				return "A violet seed, round with dreams of little bells."
			"dew":
				return "A pearl of twilight dew.\nThe pond has left a little of its sky behind."
	var plant := model.plant_by_id(id)
	if plant == null:
		return ""
	if plant.kind == "broadleaf":
		if not plant.lifecycle.is_mature():
			return "A young broadleaf is stretching towards the light."
		if plant.awake:
			return "The broadleaf relays light through dry roots.\nIts leaves make no light of their own."
		return "Something blinks inside the broadleaf.\nThe pale buds on its vines still sleep."
	var name := "moonbell" if plant.kind == "moonbell" else "red flower"
	if not plant.lifecycle.is_mature():
		return "A little %s is unfolding in the light." % name
	if model.shore_contact(id).is_finite():
		if plant.kind == "red":
			return "The red flower has reached the water.\nOnly its reflection has seen the moon."
		return "The %s has reached the water.\nHere the light can turn to dew." % name
	if plant.lifecycle.ordinary_source_id.is_empty():
		return "The %s opens to the sun.\nAnother seed is ripening in its heart." % name
	return "The %s gathers sunlight in its petals." % name


static func losses(model: GardenModel, plan: GardenModel.Compost, review: bool) -> String:
	var plant := model.plant_by_id(plan.source_id)
	var names := {"red": "red seed", "dew": "dew bead", "broadleaf": "sapling",
		"moonbell": "moonbell bud" if plant.kind == "red" else "moonbell seed"}
	var items := PackedStringArray()
	for id in plan.attachments:
		var source := model.source_by_id(id)
		items.append(names.get(source.kind, source.kind))
	var title := "Losses changed" if review else "Compost"
	var kind: String = FieldGuide.NAMES[plant.kind]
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
