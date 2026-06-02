extends RefCounted
class_name ItemStorage

signal inventory_updated(inventory: Array)
signal item_added(item_type: int, slot: int)
signal item_removed(item_type: int, slot: int)

var _slots: Array = []
var _max_slots: int
var _item_repo: ItemRepository

func _init(max_slots: int = 16, item_repo: ItemRepository = null):
	_max_slots = max_slots
	_item_repo = item_repo if item_repo else ItemRepository.new()
	_reset()

func _reset():
	_slots.resize(_max_slots)
	for i in range(_max_slots):
		_slots[i] = -1

func add(item_type: int) -> bool:
	var slot = _find_empty_slot()
	if slot == -1:
		return false
	_slots[slot] = item_type
	item_added.emit(item_type, slot)
	inventory_updated.emit(_slots)
	return true

func remove_at(slot: int) -> bool:
	if slot < 0 or slot >= _slots.size() or _slots[slot] == -1:
		return false
	var item_type = _slots[slot]
	_slots[slot] = -1
	item_removed.emit(item_type, slot)
	inventory_updated.emit(_slots)
	return true

func get_at(slot: int) -> int:
	if slot < 0 or slot >= _slots.size():
		return -1
	return _slots[slot]

func get_all() -> Array:
	return _slots.duplicate()

func set_at(slot: int, item_type: int) -> bool:
	if slot < 0 or slot >= _slots.size():
		return false
	_slots[slot] = item_type
	inventory_updated.emit(_slots)
	return true

func _find_empty_slot() -> int:
	for i in range(_slots.size()):
		if _slots[i] == -1:
			return i
	return -1

func has_space() -> bool:
	return _find_empty_slot() != -1

func size() -> int:
	return _slots.size()
