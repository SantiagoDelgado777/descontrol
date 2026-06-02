# InventoryCraftingSystem.gd
extends Node
class_name InventoryCraftingSystem

var inventory_manager: InventoryManager
var recipes: Dictionary = {}

func initialize(manager: InventoryManager):
	inventory_manager = manager
	_load_recipes()
	print("🔨 InventoryCraftingSystem inicializado")

func _load_recipes():
	# Definir recetas
	recipes = {
		# Ejemplo: 3 pociones pequeñas = 1 grande
		"health_potion_large": {
			"result": 101,  # ID de poción grande
			"ingredients": {0: 3},  # 3 pociones pequeñas (ID 0)
			"quantity": 1
		}
	}

func can_craft(recipe_name: String) -> bool:
	if not recipes.has(recipe_name):
		return false
	
	var recipe = recipes[recipe_name]
	var ingredients = recipe.ingredients
	
	for item_type in ingredients:
		var needed = ingredients[item_type]
		var count = 0
		
		for slot in inventory_manager.player_inventory:
			if slot == item_type:
				count += 1
		
		if count < needed:
			return false
	
	return true

func craft(recipe_name: String) -> bool:
	if not can_craft(recipe_name):
		return false
	
	var recipe = recipes[recipe_name]
	var ingredients = recipe.ingredients
	
	# Remover ingredientes
	for item_type in ingredients:
		var needed = ingredients[item_type]
		var removed = 0
		
		for i in range(inventory_manager.player_inventory.size()):
			if inventory_manager.player_inventory[i] == item_type:
				inventory_manager.player_inventory[i] = InventoryManager.EMPTY_SLOT
				removed += 1
				if removed >= needed:
					break
	
	# Añadir resultado
	inventory_manager.add_item(recipe.result)
	
	inventory_manager.inventory_updated.emit(inventory_manager.player_inventory)
	inventory_manager.update_ui()
	
	return true
