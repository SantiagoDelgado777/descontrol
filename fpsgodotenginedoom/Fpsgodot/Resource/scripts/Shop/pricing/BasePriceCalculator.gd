# pricing/BasePriceCalculator.gd
class_name BasePriceCalculator
extends IPriceCalculator

var shop_node: Node
var player_node: Node

func _init(shop: Node, player: Node):
	shop_node = shop
	player_node = player

func get_price(item_id: int, action: String) -> int:
	match action:
		"buy":
			return _get_buy_price(item_id)
		"sell":
			return _get_sell_price(item_id)
		"ammo":
			return _get_ammo_price(item_id)
	return 0

func can_afford(item_id: int, action: String) -> bool:
	if action != "buy":
		return true
	
	var price = get_price(item_id, action)
	var player_money = _get_player_money()
	return player_money >= price

func _get_buy_price(item_id: int) -> int:
	# Primero intentar con el shop
	if shop_node and shop_node.has_method("get_buy_price"):
		var price = shop_node.get_buy_price(item_id)
		if price > 0:
			return price
	
	# Fallback a ItemDatabase
	return _get_price_from_database(item_id, "buy")

func _get_sell_price(item_id: int) -> int:
	if shop_node and shop_node.has_method("get_sell_price"):
		var price = shop_node.get_sell_price(item_id)
		if price > 0:
			return price
	
	return _get_price_from_database(item_id, "sell")

func _get_ammo_price(weapon_id: int) -> int:
	if shop_node and shop_node.has_method("get_ammo_price"):
		var price = shop_node.get_ammo_price(weapon_id)
		if price > 0:
			return price
	
	var weapon_data = ItemDatabase.ITEM_DATA.get(weapon_id, {})
	var max_ammo = weapon_data.get("max_ammo", 30)
	return max_ammo * 2

func _get_price_from_database(item_id: int, action: String) -> int:
	var item_data = ItemDatabase.ITEM_DATA.get(item_id, {})
	var base_value = item_data.get("value", 0)
	
	if base_value <= 0:
		return _get_default_price(item_data.get("type", ""))
	
	if action == "buy":
		return base_value * (5 if item_data.get("type") == "weapon" else 1)
	else: # sell
		return int(base_value * 0.5)

func _get_default_price(item_type: String) -> int:
	match item_type:
		"weapon": return 500
		"consumable": return 100
		"weapon_upgrade": return 300
	return 0

func _get_player_money() -> int:
	if GLOBAL:
		return GLOBAL.get_global_money()
	if player_node and player_node.has_method("get_money"):
		return player_node.get_money()
	return 0
