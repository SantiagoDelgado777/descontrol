# InventoryFilterSystem.gd
extends Node
class_name InventoryFilterSystem

enum FilterType {
	ALL,
	WEAPONS,
	CONSUMABLES,
	UPGRADES,
	AMMO
}

var inventory_manager: InventoryManager
var current_filter: FilterType = FilterType.ALL

func initialize(manager: InventoryManager):
	inventory_manager = manager
	print("🔍 InventoryFilterSystem inicializado")

func set_filter(filter: FilterType):
	current_filter = filter
	inventory_manager.update_ui()

func get_filtered_inventory() -> Array:
	var filtered = []
	var inventory = inventory_manager.player_inventory
	
	for i in range(inventory.size()):
		var item_type = inventory[i]
		if item_type == InventoryManager.EMPTY_SLOT:
			continue
		
		var item_data = ItemDatabase.ITEM_DATA.get(item_type, {})
		if _matches_filter(item_data):
			filtered.append({
				"slot": i,
				"type": item_type,
				"data": item_data
			})
	
	return filtered

func _matches_filter(item_data: Dictionary) -> bool:
	match current_filter:
		FilterType.ALL:
			return true
		FilterType.WEAPONS:
			return item_data.get("type") == "weapon"
		FilterType.CONSUMABLES:
			return item_data.get("type") == "consumable"
		FilterType.UPGRADES:
			return item_data.get("type") == "weapon_upgrade"
		FilterType.AMMO:
			return item_data.get("type") == "ammo"
	
	return true

func validate_item(item_type: int) -> Dictionary:
	var result = {"valid": true, "reason": ""}
	
	if not ItemDatabase.ITEM_DATA.has(item_type):
		result.valid = false
		result.reason = "Item no existe en base de datos"
	
	return result
