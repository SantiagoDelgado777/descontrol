# player_inventory_component.gd
extends Node
class_name PlayerInventoryComponent

signal inventory_toggled(is_open)
signal money_updated(amount)
signal item_added(item_id, slot_index)
signal item_removed(slot_index)
signal inventory_updated

@export_category("Configuración de Inventario")
@export var inventory_size: int = 16
@export var max_stack_size: int = 99

@export_category("Referencias de Escenas")
@export var inventory_ui_scene: PackedScene
@export var item_pickup_scenes: Dictionary = {
	0: "res://Resource/scenes/items/HealthPickup.tscn",
	1: "res://Resource/scenes/items/ShieldPickup.tscn",
	2: "res://Resource/scenes/items/AmmoPickup.tscn",
	3: "res://Resource/scenes/items/PistolaPickup.tscn",
	4: "res://Resource/scenes/items/ShotgunPickup.tscn",
	5: "res://Resource/scenes/items/RiflePickup.tscn"
}

var player: CharacterBody3D
var combat_component: Node
var player_inventory: Array = []
var equipped_weapons: Array = [-1, -1, -1, -1]
var inventory_open: bool = false
var inventory_ui: Control
var item_data: Dictionary = {}

func setup(player_node: CharacterBody3D, combat: Node):
	player = player_node
	combat_component = combat
	item_data = get_item_data_reference()
	initialize_inventory()
	load_inventory_ui()
	print("✅ PlayerInventoryComponent inicializado")

func get_item_data_reference() -> Dictionary:
	if Engine.has_singleton("ItemData"):
		return Engine.get_singleton("ItemData").get_data()
	
	var default_data = {}
	default_data[0] = {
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
	default_data[1] = {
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
	default_data[2] = {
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
	default_data[3] = {
		"name": "Pistola",
		"description": "Arma básica - Daño: 15",
		"icon": "🔫",
		"texture": "res://Resource/assets/Sprites/Items/pistol.png",
		"type": "weapon",
		"value": 15,
		"damage": 15,
		"weapon_type": 3,
		"color": Color(0.8, 0.8, 0.8)
	}
	default_data[4] = {
		"name": "Escopeta",
		"description": "Alto daño a corta distancia",
		"icon": "💥",
		"texture": "res://Resource/assets/Sprites/Items/shotgun.png",
		"type": "weapon",
		"value": 40,
		"damage": 40,
		"weapon_type": 4,
		"color": Color(1.0, 0.5, 0.0)
	}
	default_data[5] = {
		"name": "Subfusil",
		"description": "Cadencia rápida",
		"icon": "🔹",
		"texture": "res://Resource/assets/Sprites/Items/rifle.png",
		"type": "weapon",
		"value": 25,
		"damage": 25,
		"weapon_type": 5,
		"color": Color(0.0, 0.7, 1.0)
	}
	default_data[6] = {
		"name": "Puños",
		"description": "Combate cuerpo a cuerpo",
		"icon": "👊",
		"texture": "res://Resource/assets/Sprites/Items/fists.png",
		"type": "weapon",
		"value": 10,
		"damage": 10,
		"weapon_type": 6,
		"is_melee": true,
		"color": Color(0.9, 0.7, 0.3)
	}
	return default_data

func initialize_inventory():
	player_inventory.resize(inventory_size)
	for i in range(inventory_size):
		player_inventory[i] = -1
	
	player_inventory[0] = 0
	player_inventory[1] = 1
	player_inventory[2] = 2
	
	print("✅ Inventario inicializado con ", inventory_size, " slots")

func load_inventory_ui():
	if not inventory_ui_scene:
		var default_path = "res://Resource/scenes/inventory/InventoryUI.tscn"
		if ResourceLoader.exists(default_path):
			inventory_ui_scene = load(default_path)
		else:
			print("⚠️ No se encontró escena de UI de inventario")
			return
	
	inventory_ui = inventory_ui_scene.instantiate()
	player.add_child(inventory_ui)
	
	var signals_to_connect = [
		["inventory_closed", "_on_inventory_closed"],
		["item_used", "_on_inventory_item_used"],
		["weapon_equipped", "_on_weapon_equipped"],
		["weapon_unequipped", "_on_weapon_unequipped"],
		["item_dropped", "_on_item_dropped"],
		["weapon_swap_requested", "_on_weapon_swap_requested"]
	]
	
	for signal_data in signals_to_connect:
		if inventory_ui.has_signal(signal_data[0]):
			if not inventory_ui.is_connected(signal_data[0], Callable(self, signal_data[1])):
				inventory_ui.connect(signal_data[0], Callable(self, signal_data[1]))
	
	if inventory_ui.has_method("load_inventory"):
		inventory_ui.load_inventory(equipped_weapons, player_inventory)
	
	inventory_ui.hide()
	print("✅ UI de inventario cargada")

func handle_input(event: InputEvent) -> bool:
	if event.is_action_pressed("inventory"):
		toggle_inventory()
		return true
	
	if event.is_action_pressed("pause_menu") and inventory_open:
		toggle_inventory()
		return true
	
	return false

func toggle_inventory():
	if player.get_tree().paused:
		return
	
	inventory_open = !inventory_open
	
	if inventory_open:
		open_inventory()
	else:
		close_inventory()
	
	inventory_toggled.emit(inventory_open)
	return true

func open_inventory():
	if inventory_ui and inventory_ui.has_method("show_inventory"):
		inventory_ui.show_inventory()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.get_tree().paused = true

func close_inventory():
	if inventory_ui and inventory_ui.has_method("hide_inventory"):
		inventory_ui.hide_inventory()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	player.get_tree().paused = false
	inventory_open = false

func add_item(item_id: int) -> bool:
	if item_id == -1 or not item_data.has(item_id):
		return false
	
	var item_info = item_data[item_id]
	var stackable = item_info.get("stackable", false)
	
	if stackable:
		for i in range(player_inventory.size()):
			if player_inventory[i] == item_id:
				var current_stack = get_item_stack_count(i)
				var max_stack = item_info.get("max_stack", max_stack_size)
				if current_stack < max_stack:
					increment_item_stack(i)
					item_added.emit(item_id, i)
					update_inventory_ui()
					return true
	
	var empty_slot = get_empty_inventory_slot()
	if empty_slot != -1:
		player_inventory[empty_slot] = item_id
		item_added.emit(item_id, empty_slot)
		update_inventory_ui()
		return true
	
	return false

func remove_item(item_id: int) -> bool:
	for i in range(player_inventory.size()):
		if player_inventory[i] == item_id:
			player_inventory[i] = -1
			item_removed.emit(i)
			update_inventory_ui()
			return true
	return false

func remove_item_at_slot(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= player_inventory.size():
		return false
	
	if player_inventory[slot_index] != -1:
		player_inventory[slot_index] = -1
		item_removed.emit(slot_index)
		update_inventory_ui()
		return true
	
	return false

func get_empty_inventory_slot() -> int:
	for i in range(player_inventory.size()):
		if player_inventory[i] == -1:
			return i
	return -1

func has_inventory_space() -> bool:
	return get_empty_inventory_slot() != -1

func get_item_stack_count(slot_index: int) -> int:
	return 1

func increment_item_stack(slot_index: int):
	pass

func update_inventory_ui():
	if inventory_ui and inventory_ui.has_method("load_inventory"):
		inventory_ui.load_inventory(equipped_weapons, player_inventory)
	inventory_updated.emit()

func _on_inventory_closed():
	close_inventory()

func _on_inventory_item_used(slot_index: int, item_data_used: Dictionary):
	if item_data_used.is_empty():
		return
	
	var item_type = get_item_type_from_data(item_data_used)
	if item_type == -1:
		return
	
	var item_info = item_data.get(item_type, {})
	var item_type_str = item_info.get("type", "")
	
	match item_type_str:
		"consumable":
			use_consumable(item_type, item_info)
			player_inventory[slot_index] = -1
		"weapon":
			if item_info.get("weapon_type", -1) != -1:
				try_equip_weapon_from_inventory(item_info.get("weapon_type"), slot_index)
	
	update_inventory_ui()

func use_consumable(item_type: int, item_info: Dictionary):
	if item_info.has("heal_amount") and player.has_method("heal"):
		player.heal(item_info["heal_amount"])
	elif item_info.has("shield_amount") and player.has_method("add_shield"):
		player.add_shield(item_info["shield_amount"])
	elif item_info.has("ammo_amount") and combat_component:
		combat_component.add_ammo(item_info["ammo_amount"])

func try_equip_weapon_from_inventory(weapon_type: int, inventory_slot: int):
	if is_weapon_already_equipped(weapon_type):
		return
	
	var empty_weapon_slot = get_empty_weapon_slot()
	if empty_weapon_slot != -1:
		equip_weapon_to_slot(empty_weapon_slot, weapon_type, inventory_slot)
	else:
		var success = swap_weapon_with_inventory(0, inventory_slot, weapon_type)
		if not success:
			success = swap_weapon_with_inventory(1, inventory_slot, weapon_type)
		if not success:
			success = swap_weapon_with_inventory(2, inventory_slot, weapon_type)
		if not success:
			swap_weapon_with_inventory(3, inventory_slot, weapon_type)

func is_weapon_already_equipped(weapon_type: int) -> bool:
	for i in range(equipped_weapons.size()):
		if equipped_weapons[i] == weapon_type:
			return true
	return false

func get_empty_weapon_slot() -> int:
	for i in range(equipped_weapons.size()):
		if equipped_weapons[i] == -1:
			return i
	return -1

func equip_weapon_to_slot(weapon_slot: int, weapon_type: int, inventory_slot: int):
	var weapon_data = item_data.get(weapon_type, {})
	
	if weapon_data.get("is_melee", false) and weapon_type == 6:
		if is_fists_already_equipped():
			return
	
	if combat_component and combat_component.has_method("equip_weapon_to_slot"):
		var current_weapon = equipped_weapons[weapon_slot]
		
		if combat_component.equip_weapon_to_slot(weapon_slot, weapon_type):
			equipped_weapons[weapon_slot] = weapon_type
			player_inventory[inventory_slot] = -1
			
			if current_weapon != -1 and current_weapon != weapon_type:
				add_item(current_weapon)
			
			update_inventory_ui()

func is_fists_already_equipped() -> bool:
	for i in range(equipped_weapons.size()):
		if equipped_weapons[i] == 6:
			return true
	return false

func swap_weapon_with_inventory(weapon_slot: int, inventory_slot: int, new_weapon_type: int) -> bool:
	var current_weapon_type = equipped_weapons[weapon_slot]
	
	if current_weapon_type == -1:
		return false
	
	if combat_component and combat_component.has_method("equip_weapon_to_slot"):
		if combat_component.equip_weapon_to_slot(weapon_slot, new_weapon_type):
			equipped_weapons[weapon_slot] = new_weapon_type
			player_inventory[inventory_slot] = current_weapon_type
			update_inventory_ui()
			return true
	
	return false

func _on_weapon_equipped(weapon_slot: int, item_data_used: Dictionary):
	var item_type = get_item_type_from_data(item_data_used)
	if item_type == -1:
		return
	
	var inventory_slot = -1
	for i in range(player_inventory.size()):
		if player_inventory[i] == item_type:
			inventory_slot = i
			break
	
	if inventory_slot != -1:
		equip_weapon_to_slot(weapon_slot, item_type, inventory_slot)

func _on_weapon_unequipped(weapon_slot: int, item_data_used: Dictionary):
	if weapon_slot < 0 or weapon_slot >= equipped_weapons.size():
		return
	
	var weapon_type = equipped_weapons[weapon_slot]
	if weapon_type == -1:
		return
	
	if not has_inventory_space():
		return
	
	var success = unequip_weapon_from_slot(weapon_slot)
	if success:
		ensure_fists_available()

func unequip_weapon_from_slot(weapon_slot: int) -> bool:
	if weapon_slot < 0 or weapon_slot >= equipped_weapons.size():
		return false
	
	var weapon_type = equipped_weapons[weapon_slot]
	if weapon_type == -1:
		return false
	
	var empty_inventory_slot = get_empty_inventory_slot()
	if empty_inventory_slot == -1:
		return false
	
	if combat_component and combat_component.has_method("unequip_weapon_from_slot"):
		var success = combat_component.unequip_weapon_from_slot(weapon_slot)
		if success:
			player_inventory[empty_inventory_slot] = weapon_type
			equipped_weapons[weapon_slot] = -1
			update_inventory_ui()
			return true
	
	return false

func ensure_fists_available():
	var has_fists = false
	for i in range(equipped_weapons.size()):
		if equipped_weapons[i] == 6:
			has_fists = true
			break
	
	if not has_fists:
		var empty_slot = get_empty_weapon_slot()
		if empty_slot != -1:
			if combat_component and combat_component.has_method("equip_weapon_to_slot"):
				if combat_component.equip_weapon_to_slot(empty_slot, 6):
					equipped_weapons[empty_slot] = 6

func _on_item_dropped(slot_index: int, item_data_used: Dictionary):
	if slot_index < 0 or slot_index >= player_inventory.size():
		return
	
	var item_type = player_inventory[slot_index]
	if item_type == -1:
		return
	
	var success = create_dropped_item(item_type, item_data_used)
	if success:
		player_inventory[slot_index] = -1
		update_inventory_ui()

func create_dropped_item(item_type: int, item_info: Dictionary) -> bool:
	var pickup_scene_path = item_pickup_scenes.get(item_type, "")
	if pickup_scene_path.is_empty() or not ResourceLoader.exists(pickup_scene_path):
		return create_generic_drop(item_type, item_info)
	
	var pickup_scene = load(pickup_scene_path)
	var pickup_instance = pickup_scene.instantiate()
	player.get_tree().current_scene.add_child(pickup_instance)
	
	position_drop_in_front(pickup_instance)
	
	if pickup_instance.has_method("setup_item"):
		pickup_instance.setup_item(item_type, item_info)
	
	if pickup_instance.has_method("set_weapon_type") and item_info.get("type") == "weapon":
		pickup_instance.set_weapon_type(item_type)
	
	return true

func create_generic_drop(item_type: int, item_info: Dictionary) -> bool:
	var default_scene_path = "res://Resource/scenes/items/PistolaPickup.tscn"
	if not ResourceLoader.exists(default_scene_path):
		return false
	
	var pickup_scene = load(default_scene_path)
	var pickup_instance = pickup_scene.instantiate()
	player.get_tree().current_scene.add_child(pickup_instance)
	
	position_drop_in_front(pickup_instance)
	
	if pickup_instance.has_method("setup_item"):
		pickup_instance.setup_item(item_type, item_info)
	
	return true

func position_drop_in_front(pickup_instance: Node3D):
	if not pickup_instance or not is_instance_valid(pickup_instance):
		return
	
	var drop_distance = 2.0
	var drop_height = 0.5
	
	var forward_direction = -player.global_transform.basis.z
	var drop_position = player.global_position + (forward_direction * drop_distance)
	drop_position.y = drop_height
	
	pickup_instance.global_position = drop_position
	
	add_throw_force(pickup_instance, forward_direction)

func add_throw_force(pickup_instance: Node3D, direction: Vector3):
	var throw_force = 5.0
	
	if pickup_instance is RigidBody3D:
		pickup_instance.linear_velocity = direction * throw_force
		pickup_instance.angular_velocity = Vector3(
			randf_range(-2.0, 2.0),
			randf_range(-2.0, 2.0),
			randf_range(-2.0, 2.0)
		)
	elif pickup_instance.has_method("apply_throw_force"):
		pickup_instance.apply_throw_force(direction * throw_force)

func _on_weapon_swap_requested(weapon_slot: int, inventory_slot: int, new_weapon_type: int):
	var current_weapon_type = equipped_weapons[weapon_slot]
	
	if combat_component and combat_component.has_method("equip_weapon_to_slot"):
		if combat_component.equip_weapon_to_slot(weapon_slot, new_weapon_type):
			equipped_weapons[weapon_slot] = new_weapon_type
			
			if current_weapon_type != -1:
				player_inventory[inventory_slot] = current_weapon_type
			else:
				player_inventory[inventory_slot] = -1
	
	update_inventory_ui()

func get_item_type_from_data(item_info: Dictionary) -> int:
	for item_id in item_data:
		if item_data[item_id].get("name") == item_info.get("name"):
			return item_id
	return -1

func get_item_info(item_id: int) -> Dictionary:
	return item_data.get(item_id, {}).duplicate()

func get_inventory() -> Array:
	return player_inventory.duplicate()

func get_equipped_weapons() -> Array:
	return equipped_weapons.duplicate()

func is_inventory_open() -> bool:
	return inventory_open

func get_money() -> int:
	if player.has_method("get_money"):
		return player.get_money()
	return 0

func add_money(amount: int):
	if player.has_method("add_money"):
		player.add_money(amount)
		money_updated.emit(get_money())

func spend_money(amount: int) -> bool:
	if player.has_method("spend_money"):
		var success = player.spend_money(amount)
		if success:
			money_updated.emit(get_money())
		return success
	return false

func cleanup_duplicates():
	var unique_items = []
	var cleaned_inventory = []
	var duplicates_found = 0
	
	for i in range(inventory_size):
		cleaned_inventory.append(-1)
	
	var clean_index = 0
	for item in player_inventory:
		if item != -1 and item not in unique_items:
			unique_items.append(item)
			cleaned_inventory[clean_index] = item
			clean_index += 1
		elif item != -1 and item in unique_items:
			duplicates_found += 1
	
	player_inventory = cleaned_inventory
	
	if duplicates_found > 0:
		print("🧹 Limpieza completada: ", duplicates_found, " duplicados eliminados")
	
	update_inventory_ui()
	return duplicates_found
