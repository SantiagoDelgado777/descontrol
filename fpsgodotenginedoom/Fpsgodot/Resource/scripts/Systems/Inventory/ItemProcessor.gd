extends RefCounted
class_name ItemProcessor

signal item_used(item_type: int, result: Dictionary)
signal item_use_failed(item_type: int, reason: String)

var _player: Node
var _item_repo: ItemRepository
var _handlers: Dictionary = {}

func _init(player: Node, item_repo: ItemRepository = null):
	_player = player
	_item_repo = item_repo if item_repo else ItemRepository.new()
	_register_default_handlers()

func _register_default_handlers():
	_handlers["consumable"] = Callable(self, "_handle_consumable")

func register_handler(item_type: String, handler: Callable):
	_handlers[item_type] = handler

func use(item_type: int, slot: int = -1) -> bool:
	var item_data = _item_repo.get_data(item_type)
	var type = item_data.get("type", "unknown")
	
	if _handlers.has(type):
		var result = _handlers[type].call(item_type, item_data)
		if result is bool and result:
			item_used.emit(item_type, {})
			return true
	
	item_use_failed.emit(item_type, "No handler for type: " + type)
	return false

func _handle_consumable(item_type: int, item_data: Dictionary) -> bool:
	var stats = _item_repo.get_consumable_stats(item_type)
	
	if stats.get("heal_amount", 0) > 0:
		if _player.has_method("heal"):
			_player.heal(stats.heal_amount)
			return true
		elif PlayerState.has_method("heal"):
			PlayerState.heal(stats.heal_amount)
			return true
	
	if stats.get("shield_amount", 0) > 0:
		if _player.has_method("add_shield"):
			_player.add_shield(stats.shield_amount)
			return true
		elif PlayerState.has_method("add_shield"):
			PlayerState.add_shield(stats.shield_amount)
			return true
	
	if stats.get("ammo_amount", 0) > 0:
		var weapon_manager = _player.get_node_or_null("WeaponManager")
		if weapon_manager and weapon_manager.has_method("add_ammo"):
			weapon_manager.add_ammo(stats.ammo_amount)
			return true
	
	return false
