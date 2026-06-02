extends RefCounted
class_name ItemRepository

var _item_database = ItemDatabase.ITEM_DATA

func get_data(item_type: int) -> Dictionary:
	return _item_database.get(item_type, {})

func get_name(item_type: int) -> String:
	return get_data(item_type).get("name", "Item Desconocido")

func get_description(item_type: int) -> String:
	return get_data(item_type).get("description", "")

func get_icon(item_type: int) -> String:
	return get_data(item_type).get("icon", "❓")

func get_type(item_type: int) -> String:
	return get_data(item_type).get("type", "unknown")

func get_texture_path(item_type: int) -> String:
	return get_data(item_type).get("texture", "")

func is_weapon(item_type: int) -> bool:
	return get_type(item_type) == "weapon"

func is_consumable(item_type: int) -> bool:
	return get_type(item_type) == "consumable"

func get_weapon_stats(item_type: int) -> Dictionary:
	var data = get_data(item_type)
	if data.get("type") == "weapon":
		return {
			"damage": data.get("damage", 0),
			"fire_rate": data.get("fire_rate", 0.0),
			"max_ammo": data.get("max_ammo", 0),
			"reload_time": data.get("reload_time", 0.0),
			"weapon_type": data.get("weapon_type", -1)
		}
	return {}

func get_consumable_stats(item_type: int) -> Dictionary:
	var data = get_data(item_type)
	if data.get("type") == "consumable":
		return {
			"heal_amount": data.get("heal_amount", 0),
			"shield_amount": data.get("shield_amount", 0),
			"ammo_amount": data.get("ammo_amount", 0)
		}
	return {}
