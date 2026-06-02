# item_data.gd
extends Node
class_name ItemData

var data: Dictionary = {}

func _ready():
	initialize_item_data()
	print("✅ ItemData inicializado con ", data.size(), " items")

func initialize_item_data():
	data.clear()
	
	# ========== CONSUMIBLES (0-2) ==========
	data[0] = {
		"name": "Poción de Vida",
		"description": "Restaura 50 HP",
		"icon": "🩸",
		"texture": "res://Resource/assets/Sprites/Items/health_potion.png",
		"type": "consumable",
		"value": 50,
		"heal_amount": 50,
		"color": Color(1, 0.2, 0.2),
		"stackable": true,
		"max_stack": 10
	}
	
	data[1] = {
		"name": "Poción de Escudo",
		"description": "Restaura 25 de escudo",
		"icon": "🛡️",
		"texture": "res://Resource/assets/Sprites/Items/shield_potion.png",
		"type": "consumable",
		"value": 25,
		"shield_amount": 25,
		"color": Color(0.2, 0.5, 1),
		"stackable": true,
		"max_stack": 10
	}
	
	data[2] = {
		"name": "Paquete de Munición",
		"description": "30 balas para armas",
		"icon": "🎯",
		"texture": "res://Resource/assets/Sprites/Items/ammo_pack.png",
		"type": "consumable",
		"value": 30,
		"ammo_amount": 30,
		"color": Color(1, 0.8, 0.2),
		"stackable": true,
		"max_stack": 20
	}
	
	# ... (continuar con todos los items del ITEM_DATA original)
	# ... (aquí irían los items 3-3002 del script original)

func get_item(item_id: int) -> Dictionary:
	return data.get(item_id, {}).duplicate()

func get_item_name(item_id: int) -> String:
	return data.get(item_id, {}).get("name", "Desconocido")

func get_item_type(item_id: int) -> String:
	return data.get(item_id, {}).get("type", "unknown")

func item_exists(item_id: int) -> bool:
	return data.has(item_id)

func get_all_items() -> Dictionary:
	return data.duplicate()

func get_weapons() -> Dictionary:
	var weapons = {}
	for id in data:
		if data[id].get("type") == "weapon":
			weapons[id] = data[id]
	return weapons
