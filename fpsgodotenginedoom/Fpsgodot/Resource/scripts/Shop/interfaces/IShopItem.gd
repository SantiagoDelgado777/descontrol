# interfaces/IShopItem.gd
class_name IShopItem
extends RefCounted

# Define el contrato que debe cumplir cualquier item de tienda
func get_id() -> int:
	return -1

func get_name() -> String:
	return ""

func get_description() -> String:
	return ""

func get_icon() -> Variant:
	return null

func get_type() -> String:
	return ""

func get_stock() -> int:
	return -1

func is_available() -> bool:
	return true
