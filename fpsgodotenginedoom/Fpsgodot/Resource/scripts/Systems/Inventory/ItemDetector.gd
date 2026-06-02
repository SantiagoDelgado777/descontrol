extends RefCounted
class_name ItemDetector

signal item_detected(item_data: Dictionary)
signal item_lost()
signal item_pickup_available(item_node: Node, item_data: Dictionary)
signal item_pickup_unavailable()

var _player: Node
var _detection_range: float = 5.0
var _detection_rate: float = 0.2
var _cooldown: float = 0.0
var _nearby_items: Array = []
var _current_item: Node = null
var _current_item_data: Dictionary = {}
var _pickup_groups: Array = ["HealthPickup", "AmmoPickup", "ShieldPickup", "WeaponPickup", "PickupItems"]

func _init(player: Node):
	_player = player

func process(delta: float) -> void:
	_cooldown -= delta
	if _cooldown <= 0:
		_detect_items()
		_update_current_item()
		_cooldown = _detection_rate

func _detect_items() -> void:
	_nearby_items.clear()
	for group in _pickup_groups:
		var items = _player.get_tree().get_nodes_in_group(group)
		for item in items:
			if _is_valid_item(item) and _is_in_range(item):
				_nearby_items.append(item)

func _is_valid_item(item: Node) -> bool:
	return is_instance_valid(item) and not item.is_queued_for_deletion()

func _is_in_range(item: Node) -> bool:
	if not _player or not item:
		return false
	var distance = _player.global_position.distance_to(item.global_position)
	return distance <= _detection_range

func _find_closest_item() -> Node:
	if _nearby_items.is_empty():
		return null
	var closest = null
	var closest_dist = INF
	for item in _nearby_items:
		if not _is_valid_item(item):
			continue
		var dist = _player.global_position.distance_to(item.global_position)
		if dist < closest_dist:
			closest_dist = dist
			closest = item
	return closest

func _update_current_item() -> void:
	var closest = _find_closest_item()
	if closest != _current_item:
		_current_item = closest
		if closest:
			_current_item_data = {"name": "Item Detectado", "node": closest}
			item_detected.emit(_current_item_data)
			item_pickup_available.emit(closest, _current_item_data)
		else:
			_current_item_data = {}
			item_lost.emit()
			item_pickup_unavailable.emit()

func get_current_item() -> Node:
	return _current_item

func get_current_item_data() -> Dictionary:
	return _current_item_data.duplicate()

func has_item_detected() -> bool:
	return _current_item != null
