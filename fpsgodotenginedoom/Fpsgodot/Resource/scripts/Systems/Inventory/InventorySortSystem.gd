# InventorySortSystem.gd
extends Node
class_name InventorySortSystem

enum SortBy {
	NAME,
	TYPE,
	VALUE,
	RARITY
}

var inventory_manager: InventoryManager

func initialize(manager: InventoryManager):
	inventory_manager = manager
	print("📊 InventorySortSystem inicializado")

func sort_inventory(by: SortBy = SortBy.NAME, ascending: bool = true):
	# Crear lista de items no vacíos con sus slots
	var items = []
	for i in range(inventory_manager.player_inventory.size()):
		var item_type = inventory_manager.player_inventory[i]
		if item_type != InventoryManager.EMPTY_SLOT:
			var item_data = ItemDatabase.ITEM_DATA.get(item_type, {})
			items.append({
				"slot": i,
				"type": item_type,
				"data": item_data
			})
	
	# Ordenar según criterio
	match by:
		SortBy.NAME:
			items.sort_custom(func(a, b): 
				var name_a = a.data.get("name", "")
				var name_b = b.data.get("name", "")
				return name_a < name_b if ascending else name_a > name_b
			)
		SortBy.TYPE:
			items.sort_custom(func(a, b):
				var type_a = a.data.get("type", "")
				var type_b = b.data.get("type", "")
				return type_a < type_b if ascending else type_a > type_b
			)
		SortBy.VALUE:
			items.sort_custom(func(a, b):
				var val_a = a.data.get("value", 0)
				var val_b = b.data.get("value", 0)
				return val_a < val_b if ascending else val_a > val_b
			)
	
	# Reconstruir inventario ordenado
	var new_inventory = []
	new_inventory.resize(inventory_manager.player_inventory.size())
	for i in range(new_inventory.size()):
		new_inventory[i] = InventoryManager.EMPTY_SLOT
	
	for i in range(items.size()):
		new_inventory[i] = items[i].type
	
	# Aplicar nuevo orden
	inventory_manager.player_inventory = new_inventory
	inventory_manager.inventory_updated.emit(inventory_manager.player_inventory)
	inventory_manager.update_ui()
