extends RefCounted

var world: LegacyGardenClearing


func _init(clearing: LegacyGardenClearing) -> void:
	world = clearing


func toggle_resource(resource_type: int, message: String) -> void:
	if world._selected_resource == resource_type:
		select_observe()
		return
	world._selected_resource = resource_type
	world.messages.say(message)
	update_inventory()


func select_remove() -> void:
	world._selected_resource = world.REMOVE_PLANT
	world._gardening.remove_asked = null
	world.get_node("Interface/PlantingPanel/Margin/Contents/Actions/RemoveButton").set_pressed_no_signal(true)
	world.messages.say("Remove selected. Click a plant, altar stones or flying creature.")
	update_inventory()


func select_observe() -> void:
	world._selected_resource = world.OBSERVE
	world.get_node("Interface/PlantingPanel/Margin/Contents/Actions/ObserveButton").set_pressed_no_signal(true)
	world.messages.say("Observe selected. Click a flower, tree or pond to see what it is doing.")
	update_inventory()


func update_inventory() -> void:
	var flower_seed_count := world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED)
	var tree_sapling_count := world.inventory.count(ResourcePickup.ResourceType.TREE_SAPLING)
	var moonbell_seed_count := world.inventory.count(ResourcePickup.ResourceType.MOON_SEED)
	var twilight_dew_count := world.inventory.count(ResourcePickup.ResourceType.TWILIGHT_DEW)
	var woodland_seed_count := world.inventory.count(ResourcePickup.ResourceType.WOODLAND_SEED)
	var pine_sapling_count := world.inventory.count(ResourcePickup.ResourceType.PINE_SAPLING)
	var flower_selected := " (selected)" if world._selected_resource == ResourcePickup.ResourceType.FLOWER_SEED else ""
	var tree_selected := " (selected)" if world._selected_resource == ResourcePickup.ResourceType.TREE_SAPLING else ""
	var moonbell_selected := " (selected)" if world._selected_resource == ResourcePickup.ResourceType.MOON_SEED else ""
	world._flower_button.text = "Flower: %d%s" % [flower_seed_count, flower_selected]
	world._tree_button.text = "Tree: %d%s" % [tree_sapling_count, tree_selected]
	world._moonbell_button.text = "Moonbell: %d%s" % [moonbell_seed_count, moonbell_selected]
	var dew_selected := " (selected)" if world._selected_resource == ResourcePickup.ResourceType.TWILIGHT_DEW else ""
	world._dew_button.text = "Dew: %d%s" % [twilight_dew_count, dew_selected]
	var woodland_selected := " (selected)" if world._selected_resource == ResourcePickup.ResourceType.WOODLAND_SEED else ""
	world._woodland_button.text = "Woodland: %d%s" % [woodland_seed_count, woodland_selected]
	var pine_selected := " (selected)" if world._selected_resource == ResourcePickup.ResourceType.PINE_SAPLING else ""
	world._pine_button.text = "Pine: %d%s" % [pine_sapling_count, pine_selected]
	if moonbell_seed_count > 0:
		world._moonbell_button.show()
	if twilight_dew_count > 0:
		world._dew_button.show()
	if woodland_seed_count > 0:
		world._woodland_button.show()
	if pine_sapling_count > 0:
		world._pine_button.show()
	var fulgurite_count: int = world.inventory.count(ResourcePickup.ResourceType.FULGURITE)
	world._fulgurite_count.text = "Fulgurite: %d" % fulgurite_count
	world._fulgurite_count.get_parent().visible = fulgurite_count > 0
