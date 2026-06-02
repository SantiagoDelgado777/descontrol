extends Area3D
class_name Chest

@export var chest_id: String = ""
@export var max_slots: int = 20

@onready var mesh_instance = $MeshInstance3D
@onready var collision_shape = $CollisionShape3D

var inventory_data: Array = []
var is_open: bool = false
var player_in_range: bool = false
var chest_ui: CanvasLayer = null
var player_node: Node = null

signal chest_opened(chest_inventory: Array)
signal chest_closed()
signal inventory_updated()

func _ready():
	add_to_group("Chest")
	
	if chest_id == "":
		var scene_name = get_tree().current_scene.scene_file_path.get_file()
		var position_hash = str(hash(str(global_position)))
		chest_id = "chest_%s_%s" % [scene_name, position_hash]
	
	inventory_data.resize(max_slots)
	for i in range(max_slots):
		inventory_data[i] = -1
	
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	call_deferred("load_chest_data")

func _on_body_entered(body):
	if body.is_in_group("Player"):
		player_in_range = true
		player_node = body
		show_interaction_prompt()

func _on_body_exited(body):
	if body.is_in_group("Player"):
		player_in_range = false
		hide_interaction_prompt()
		if is_open:
			close_chest()

# 🔥 NUEVO: Método para TargetingSystem
func set_targeted(targeted: bool):
	pass

func _process(delta):
	if player_in_range and Input.is_action_just_pressed("interact") and not is_open:
		open_chest()

func show_interaction_prompt():
	var subtitle_manager = get_tree().get_first_node_in_group("SubtitleManager")
	if subtitle_manager and subtitle_manager.has_method("display"):
		subtitle_manager.display("[E] Abrir cofre", 2.0)

func hide_interaction_prompt():
	var subtitle_manager = get_tree().get_first_node_in_group("SubtitleManager")
	if subtitle_manager and subtitle_manager.has_method("display"):
		subtitle_manager.display("", 0.1)

func open_chest():
	if is_open:
		return
	
	is_open = true
	
	player_node = get_tree().get_first_node_in_group("Player")
	if not player_node:
		await get_tree().process_frame
		player_node = get_tree().get_first_node_in_group("Player")
		if not player_node:
			is_open = false
			return
	
	if player_node.has_method("set_shop_interaction"):
		player_node.set_shop_interaction(true)
	
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	show_chest_ui()
	play_open_effects()
	chest_opened.emit(inventory_data)

func close_chest():
	if not is_open:
		return
	
	is_open = false
	
	hide_chest_ui()
	save_chest_data()
	play_close_effects()
	
	if player_node and is_instance_valid(player_node) and player_node.has_method("set_shop_interaction"):
		player_node.set_shop_interaction(false)
	
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	chest_closed.emit()

func show_chest_ui():
	var chest_ui_scene = load("res://Resource/scenes/ui/ChestUI.tscn")
	if not chest_ui_scene:
		return
	
	chest_ui = chest_ui_scene.instantiate()
	get_tree().current_scene.add_child(chest_ui)
	
	if not player_node or not is_instance_valid(player_node):
		player_node = get_tree().get_first_node_in_group("Player")
		if not player_node:
			close_chest()
			return
	
	_disconnect_chest_ui_signals()
	_connect_chest_ui_signals()
	
	if chest_ui.has_method("load_chest_inventory"):
		chest_ui.load_chest_inventory(inventory_data.duplicate(), chest_id, player_node)

func _connect_chest_ui_signals():
	if not chest_ui:
		return
	
	if chest_ui.has_signal("chest_closed") and not chest_ui.chest_closed.is_connected(_on_chest_ui_closed):
		chest_ui.chest_closed.connect(_on_chest_ui_closed)
	
	if chest_ui.has_signal("item_deposited") and not chest_ui.item_deposited.is_connected(_on_item_deposited):
		chest_ui.item_deposited.connect(_on_item_deposited)
	
	if chest_ui.has_signal("item_withdrawn") and not chest_ui.item_withdrawn.is_connected(_on_item_withdrawn):
		chest_ui.item_withdrawn.connect(_on_item_withdrawn)
	
	if not inventory_updated.is_connected(_on_inventory_updated):
		inventory_updated.connect(_on_inventory_updated)

func _disconnect_chest_ui_signals():
	if not chest_ui:
		return
	
	if chest_ui.has_signal("chest_closed") and chest_ui.chest_closed.is_connected(_on_chest_ui_closed):
		chest_ui.chest_closed.disconnect(_on_chest_ui_closed)
	
	if chest_ui.has_signal("item_deposited") and chest_ui.item_deposited.is_connected(_on_item_deposited):
		chest_ui.item_deposited.disconnect(_on_item_deposited)
	
	if chest_ui.has_signal("item_withdrawn") and chest_ui.item_withdrawn.is_connected(_on_item_withdrawn):
		chest_ui.item_withdrawn.disconnect(_on_item_withdrawn)

func hide_chest_ui():
	if chest_ui:
		_disconnect_chest_ui_signals()
		
		if inventory_updated.is_connected(_on_inventory_updated):
			inventory_updated.disconnect(_on_inventory_updated)
		
		if is_instance_valid(chest_ui):
			chest_ui.queue_free()
		chest_ui = null

func _on_inventory_updated():
	if chest_ui and chest_ui.has_method("update_ui_data"):
		var current_player_data = []
		if player_node and is_instance_valid(player_node) and player_node.has_method("get_player_inventory"):
			current_player_data = player_node.get_player_inventory().duplicate()
		
		chest_ui.update_ui_data(inventory_data.duplicate(), current_player_data)
	
	save_chest_data()

func _on_chest_ui_closed():
	close_chest()

func _on_item_deposited(item_slot: int, item_data: Dictionary):
	if not player_node or not is_instance_valid(player_node):
		return
	
	if not player_node.has_method("get_player_inventory") or not player_node.has_method("remove_item_from_inventory_at"):
		return
	
	var player_inv = player_node.get_player_inventory()
	
	if item_slot >= player_inv.size():
		return
	
	var item_type = player_inv[item_slot]
	if item_type == -1:
		return
	
	if not player_node.get_item_data().has(item_type):
		return
	
	var empty_slot = get_empty_slot()
	if empty_slot != -1:
		inventory_data[empty_slot] = item_type
		
		var removed = player_node.remove_item_from_inventory_at(item_slot)
		if removed:
			if player_node.has_method("update_inventory_ui"):
				player_node.update_inventory_ui()
			inventory_updated.emit()
		else:
			inventory_data[empty_slot] = -1

func _on_item_withdrawn(chest_slot: int, item_data: Dictionary):
	if chest_slot >= inventory_data.size():
		return
	
	var item_type = inventory_data[chest_slot]
	if item_type == -1:
		return
	
	if not player_node or not is_instance_valid(player_node):
		return
	
	if player_node.has_method("has_inventory_space") and player_node.has_inventory_space():
		if player_node.has_method("add_item_to_inventory"):
			var success = player_node.add_item_to_inventory(item_type)
			if success:
				inventory_data[chest_slot] = -1
				if player_node.has_method("update_inventory_ui"):
					player_node.update_inventory_ui()
				inventory_updated.emit()

func get_empty_slot() -> int:
	for i in range(inventory_data.size()):
		if inventory_data[i] == -1:
			return i
	return -1

func play_open_effects():
	var tween = create_tween()
	tween.tween_property(mesh_instance, "rotation:x", deg_to_rad(-45), 0.5)

func play_close_effects():
	var tween = create_tween()
	tween.tween_property(mesh_instance, "rotation:x", 0.0, 0.3)

func get_chest_info() -> Dictionary:
	return {
		"chest_id": chest_id,
		"position": {
			"x": global_position.x,
			"y": global_position.y,
			"z": global_position.z
		},
		"inventory_data": inventory_data.duplicate(),
		"item_count": get_item_count(),
		"max_slots": max_slots
	}

func get_item_count() -> int:
	var count = 0
	for item in inventory_data:
		if item != -1:
			count += 1
	return count

func save_chest_data() -> bool:
	if not SaveSystem:
		return false
	
	var chest_data = {
		"chest_id": chest_id,
		"inventory_data": inventory_data.duplicate(),
		"position": {
			"x": global_position.x,
			"y": global_position.y,
			"z": global_position.z
		},
		"last_updated": Time.get_unix_time_from_system(),
		"max_slots": max_slots
	}
	
	if SaveSystem.current_slot > 0:
		return SaveSystem.save_chest_data_with_slot(chest_id, chest_data, SaveSystem.current_slot)
	else:
		return false

func load_chest_data() -> bool:
	if not SaveSystem:
		return false
	
	var chest_data = {}
	
	if SaveSystem.current_slot > 0:
		chest_data = SaveSystem.load_chest_data_from_slot(chest_id, SaveSystem.current_slot)
	else:
		return false
	
	if chest_data.is_empty():
		return false
	
	if chest_data.has("inventory_data"):
		var saved_inventory = chest_data["inventory_data"]
		if saved_inventory is Array:
			inventory_data.resize(max_slots)
			for i in range(max_slots):
				if i < saved_inventory.size():
					var item_value = saved_inventory[i]
					if item_value is float:
						inventory_data[i] = int(item_value)
					else:
						inventory_data[i] = item_value
				else:
					inventory_data[i] = -1
	
	return true

func reset_chest():
	for i in range(inventory_data.size()):
		inventory_data[i] = -1
	save_chest_data()
