extends RefCounted
class_name WeaponEquipService

signal weapon_equipped(weapon_slot: int, weapon_type: int)
signal weapon_unequipped(weapon_slot: int, weapon_type: int)
signal equip_failed(reason: String)

var _player: Node
var _weapon_manager: WeaponManager
var _inventory_storage: ItemStorage
var _item_repo: ItemRepository

func _init(player: Node, inventory_storage: ItemStorage, item_repo: ItemRepository = null):
	_player = player
	_inventory_storage = inventory_storage
	_item_repo = item_repo if item_repo else ItemRepository.new()
	if player.has_node("WeaponManager"):
		_weapon_manager = player.weapon_manager

func unequip_weapon(weapon_slot: int) -> bool:
	if not _weapon_manager:
		equip_failed.emit("WeaponManager no disponible")
		return false
	
	var weapon_type = _weapon_manager.weapon_slots[weapon_slot]
	if weapon_type == null or weapon_type == -1:
		equip_failed.emit("No hay arma en ese slot")
		return false
	
	var empty_slot = -1
	for i in range(_inventory_storage.get_all().size()):
		if _inventory_storage.get_at(i) == -1:
			empty_slot = i
			break
	
	if empty_slot == -1:
		equip_failed.emit("No hay espacio en inventario")
		return false
	
	var inventory_array = _inventory_storage.get_all()
	if _weapon_manager.unequip_weapon_from_slot(weapon_slot, inventory_array):
		for i in range(inventory_array.size()):
			_inventory_storage.set_at(i, inventory_array[i])
		weapon_unequipped.emit(weapon_slot, weapon_type)
		return true
	
	return false

func equip_from_inventory(weapon_slot: int, inventory_slot: int, weapon_type: int) -> bool:
	if not _weapon_manager:
		equip_failed.emit("WeaponManager no disponible")
		return false
	
	if _inventory_storage.get_at(inventory_slot) != weapon_type:
		equip_failed.emit("El arma ya no está en ese slot")
		return false
	
	if not _item_repo.is_weapon(weapon_type):
		equip_failed.emit("El item no es un arma")
		return false
	
	if _weapon_manager.equip_weapon_to_slot(weapon_slot, weapon_type):
		_inventory_storage.remove_at(inventory_slot)
		weapon_equipped.emit(weapon_slot, weapon_type)
		return true
	
	return false

func is_weapon_equipped(weapon_type: int) -> bool:
	if not _weapon_manager:
		return false
	for slot in _weapon_manager.weapon_slots:
		if slot == weapon_type:
			return true
	return false

func get_available_weapon_slots() -> Array:
	var available = []
	if not _weapon_manager:
		return available
	for i in range(_weapon_manager.weapon_slots.size()):
		if _weapon_manager.weapon_slots[i] == null or _weapon_manager.weapon_slots[i] == -1:
			available.append(i)
	return available
