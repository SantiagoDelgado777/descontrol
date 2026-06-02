extends Node
class_name InventoryManager

signal inventory_updated(inventory: Array)
signal equipped_weapons_updated(weapons: Array)
signal item_used(item_type: int, item_data: Dictionary)
signal item_added(item_type: int, slot: int)
signal item_removed(item_type: int, slot: int)
signal weapons_swapped(slot_a: int, slot_b: int)
signal inventory_toggled(is_open)
signal item_nearby_detected(item_name, item_description, can_pickup)
signal item_nearby_lost()
signal inventory_ui_ready()

const INVENTORY_SIZE: int = 16
const EMPTY_SLOT: int = -1

var player_node: Node
var weapon_manager: WeaponManager
var inventory_ui: CanvasLayer
var nearby_items: Array = []
var current_nearby_item: Node = null

var player_inventory: Array = []
var equipped_weapons: Array = [-1, -1, -1, -1]

@export var item_detection_range: float = 5.0
var item_detection_cooldown: float = 0.0
@export var item_detection_rate: float = 0.2

var dropped_items: Array = []
var last_compared_item: Dictionary = {}

var _inventory_ui_ready: bool = false
var _pending_show_inventory: bool = false
var _pending_update_data: Dictionary = {}

func initialize(player: Node) -> void:
	player_node = player
	
	if player.has_node("WeaponManager"):
		weapon_manager = player.weapon_manager
	
	reset_inventory()
	
	call_deferred("_deferred_load_inventory_ui")
	
	print("✅ InventoryManager inicializado")

func _deferred_load_inventory_ui():
	load_inventory_ui()
	
	if inventory_ui and inventory_ui.inventory_panel:
		inventory_ui.inventory_panel.hide()

func reset_inventory() -> void:
	player_inventory.clear()
	player_inventory.resize(INVENTORY_SIZE)
	for i in range(INVENTORY_SIZE):
		player_inventory[i] = EMPTY_SLOT
	
	player_inventory[0] = 0
	player_inventory[1] = 1
	player_inventory[2] = 2
	
	print("📦 Inventario inicializado con ", INVENTORY_SIZE, " slots")

func get_inventory() -> Array:
	print("📦 InventoryManager: get_inventory() = ", player_inventory)
	return player_inventory.duplicate()

func get_equipped_weapons() -> Array:
	if weapon_manager:
		var weapons = weapon_manager.get_equipped_weapons()
		print("📦 InventoryManager: get_equipped_weapons() = ", weapons)
		return weapons
	print("📦 InventoryManager: get_equipped_weapons() - weapon_manager null, retornando ", equipped_weapons)
	return equipped_weapons.duplicate()

func get_item_at_slot(slot: int) -> int:
	if slot >= 0 and slot < player_inventory.size():
		return player_inventory[slot]
	return EMPTY_SLOT

func get_item_data(item_type: int) -> Dictionary:
	return ItemDatabase.ITEM_DATA.get(item_type, {})

func get_item_name(item_type: int) -> String:
	var data = get_item_data(item_type)
	return data.get("name", "Item Desconocido")

func get_item_description(item_type: int) -> String:
	var data = get_item_data(item_type)
	return data.get("description", "")

func get_item_icon(item_type: int) -> String:
	var data = get_item_data(item_type)
	return data.get("icon", "❓")

func get_item_type_from_name(item_name: String) -> int:
	for item_type in ItemDatabase.ITEM_DATA:
		if ItemDatabase.ITEM_DATA[item_type].get("name") == item_name:
			return item_type
	return EMPTY_SLOT

func add_item(item_type: int) -> bool:
	print("📦 Intentando añadir item: ", item_type, " - ", get_item_name(item_type))
	
	if item_type == EMPTY_SLOT or not ItemDatabase.ITEM_DATA.has(item_type):
		print("❌ Tipo de item inválido: ", item_type)
		return false
	
	if is_item_in_inventory(item_type):
		print("❌ Item ya existe en inventario, evitando duplicado")
		return false
	
	var empty_slot = find_empty_slot()
	if empty_slot == -1:
		print("❌ No hay espacio en el inventario")
		return false
	
	player_inventory[empty_slot] = item_type
	print("✅ Item añadido en slot ", empty_slot, ": ", get_item_name(item_type))
	
	item_added.emit(item_type, empty_slot)
	inventory_updated.emit(player_inventory)
	
	update_inventory_ui()
	return true

func remove_item(item_type: int) -> bool:
	print("🗑️ Intentando remover item: ", item_type, " - ", get_item_name(item_type))
	
	for i in range(player_inventory.size()):
		if player_inventory[i] == item_type:
			player_inventory[i] = EMPTY_SLOT
			print("✅ Item removido del inventario en slot ", i)
			
			item_removed.emit(item_type, i)
			inventory_updated.emit(player_inventory)
			
			update_inventory_ui()
			return true
	
	print("❌ Item no encontrado en el inventario: ", item_type)
	return false

func remove_item_at_slot(slot: int) -> bool:
	if slot < 0 or slot >= player_inventory.size():
		return false
	
	if player_inventory[slot] != EMPTY_SLOT:
		var item_type = player_inventory[slot]
		player_inventory[slot] = EMPTY_SLOT
		
		item_removed.emit(item_type, slot)
		inventory_updated.emit(player_inventory)
		
		update_inventory_ui()
		return true
	
	return false

func use_item(slot: int) -> bool:
	if slot < 0 or slot >= player_inventory.size():
		return false
	
	var item_type = player_inventory[slot]
	if item_type == EMPTY_SLOT:
		return false
	
	var item_data = get_item_data(item_type)
	var success = consume_item(item_type, item_data)
	
	if success:
		player_inventory[slot] = EMPTY_SLOT
		item_used.emit(item_type, item_data)
		inventory_updated.emit(player_inventory)
		update_inventory_ui()
		
		if AudioManager and AudioManager.has_method("play_sound"):
			match item_type:
				0: AudioManager.play_sound("health_potion")
				1: AudioManager.play_sound("shield_potion")
				2: AudioManager.play_sound("ammo_pickup")
	
	return success

func consume_item(item_type: int, item_data: Dictionary) -> bool:
	match item_type:
		0:
			PlayerState.heal(50)
			print("❤️ Poción de vida usada")
			if AudioManager: AudioManager.play_sound("health_potion")
			return true
		1:
			PlayerState.add_shield(25)
			print("🛡️ Poción de escudo usada")
			if AudioManager: AudioManager.play_sound("shield_potion")
			return true
		2:
			print("🎯 Paquete de munición usado")
			if weapon_manager:
				weapon_manager.add_ammo(30)
			if AudioManager: AudioManager.play_sound("ammo_pickup")
			return true
		_:
			print("❌ Item no consumible: ", item_type)
			return false

func swap_items(slot_a: int, slot_b: int) -> bool:
	if slot_a < 0 or slot_a >= player_inventory.size() or slot_b < 0 or slot_b >= player_inventory.size():
		return false
	
	var temp = player_inventory[slot_a]
	player_inventory[slot_a] = player_inventory[slot_b]
	player_inventory[slot_b] = temp
	
	inventory_updated.emit(player_inventory)
	update_inventory_ui()
	return true

func find_empty_slot() -> int:
	for i in range(player_inventory.size()):
		if player_inventory[i] == EMPTY_SLOT:
			return i
	return -1

func has_space() -> bool:
	return find_empty_slot() != -1

func get_item_count() -> int:
	var count = 0
	for item in player_inventory:
		if item != EMPTY_SLOT:
			count += 1
	return count

func is_item_in_inventory(item_type: int) -> bool:
	for item in player_inventory:
		if item == item_type:
			return true
	return false

# ===== FUNCIONES DE INTERCAMBIO =====

func _on_weapon_equipped(weapon_slot: int, item_data: Dictionary) -> void:
	print("\n🔫 InventoryManager._on_weapon_equipped() RECIBIDO")
	print("   weapon_slot: ", weapon_slot)
	print("   item_data: ", item_data)
	
	if not weapon_manager:
		print("   ❌ weapon_manager no disponible")
		return
	
	var weapon_type = get_item_type_from_name(item_data.get("name", ""))
	if weapon_type == EMPTY_SLOT:
		print("   ❌ No se pudo determinar el tipo de arma")
		return
	
	print("   weapon_type: ", weapon_type)
	
	var inventory_slot = -1
	for i in range(player_inventory.size()):
		if player_inventory[i] == weapon_type:
			inventory_slot = i
			print("   Arma encontrada en inventario slot ", inventory_slot)
			break
	
	if inventory_slot != -1:
		print("   Equipando desde inventario...")
		
		var current_weapon = weapon_manager.weapon_slots[weapon_slot]
		
		if current_weapon != null and current_weapon != -1:
			print("   Slot destino ya tiene arma: ", current_weapon)
			
			var empty_slot = find_empty_slot()
			if empty_slot != -1:
				player_inventory[empty_slot] = current_weapon
				print("   Arma actual movida a inventario slot ", empty_slot)
			else:
				print("   ❌ No hay espacio en inventario")
				return
		
		var success = weapon_manager.equip_weapon_to_slot(weapon_slot, weapon_type)
		if success:
			player_inventory[inventory_slot] = EMPTY_SLOT
			print("   ✅ Arma equipada correctamente")
			
			inventory_updated.emit(player_inventory)
			equipped_weapons_updated.emit(weapon_manager.get_equipped_weapons())
			update_inventory_ui()
		else:
			print("   ❌ Error al equipar el arma")
	else:
		print("   Equipando arma nueva (pickup)...")
		var success = weapon_manager.equip_weapon_to_slot(weapon_slot, weapon_type)
		if success:
			print("   ✅ Arma equipada correctamente")
			equipped_weapons_updated.emit(weapon_manager.get_equipped_weapons())
			update_inventory_ui()

func _on_weapon_unequipped(weapon_slot: int, item_data: Dictionary) -> void:
	print("\n🔫 InventoryManager._on_weapon_unequipped() RECIBIDO")
	print("   weapon_slot: ", weapon_slot)
	print("   item_data: ", item_data)
	
	if not weapon_manager:
		print("   ❌ weapon_manager no disponible")
		return
	
	var weapon_type = weapon_manager.weapon_slots[weapon_slot]
	if weapon_type == null or weapon_type == -1:
		print("   ❌ No hay arma en ese slot")
		return
	
	print("   weapon_type: ", weapon_type)
	
	var empty_slot = find_empty_slot()
	if empty_slot == -1:
		print("   ❌ No hay espacio en inventario")
		return
	
	player_inventory[empty_slot] = weapon_type
	print("   📦 Arma movida a inventario slot ", empty_slot)
	
	var success = weapon_manager.unequip_weapon_from_slot(weapon_slot, player_inventory)
	
	if success:
		print("   ✅ Arma desequipada correctamente")
		inventory_updated.emit(player_inventory)
		equipped_weapons_updated.emit(weapon_manager.get_equipped_weapons())
		update_inventory_ui()

func _on_item_dropped(slot_index: int, item_data: Dictionary) -> void:
	print("\n📦 InventoryManager._on_item_dropped() RECIBIDO")
	print("   slot_index: ", slot_index)
	print("   item_data: ", item_data)
	
	drop_item(slot_index)

# ===== DETECCIÓN DE ITEMS =====

func process_item_detection(delta: float) -> void:
	item_detection_cooldown -= delta
	if item_detection_cooldown <= 0:
		detect_nearby_items()
		update_nearby_item_display()
		item_detection_cooldown = item_detection_rate

func detect_nearby_items() -> void:
	var previous_nearby_items = nearby_items.duplicate()
	nearby_items.clear()
	
	var all_items = []
	var pickup_groups = ["HealthPickup", "AmmoPickup", "ShieldPickup", "WeaponPickup", "PickupItems"]
	
	for group in pickup_groups:
		var items_in_group = player_node.get_tree().get_nodes_in_group(group)
		for item in items_in_group:
			if is_instance_valid(item) and not item.is_queued_for_deletion() and item not in all_items:
				all_items.append(item)
	
	for item in all_items:
		if player_node.global_position.distance_to(item.global_position) <= item_detection_range:
			if item not in nearby_items:
				nearby_items.append(item)
	
	if nearby_items != previous_nearby_items:
		if nearby_items.is_empty() and not previous_nearby_items.is_empty():
			item_nearby_lost.emit()
			current_nearby_item = null

func update_nearby_item_display() -> void:
	if nearby_items.is_empty():
		if current_nearby_item:
			item_nearby_lost.emit()
			current_nearby_item = null
		return
	
	var valid_items = []
	for item in nearby_items:
		if is_instance_valid(item) and not item.is_queued_for_deletion():
			valid_items.append(item)
	
	nearby_items = valid_items
	
	if nearby_items.is_empty():
		if current_nearby_item:
			item_nearby_lost.emit()
			current_nearby_item = null
		return
	
	var closest_item = null
	var closest_distance = item_detection_range + 1.0
	
	for item in nearby_items:
		var distance = player_node.global_position.distance_to(item.global_position)
		if distance < closest_distance:
			closest_distance = distance
			closest_item = item
	
	if closest_item and closest_item != current_nearby_item:
		current_nearby_item = closest_item
		show_item_info(closest_item)
	elif not closest_item and current_nearby_item:
		item_nearby_lost.emit()
		current_nearby_item = null

# ===== MOSTRAR INFORMACIÓN DEL ITEM =====

func show_item_info(item: Node) -> void:
	var item_name = ""
	var item_description = ""
	var can_pickup = true
	
	if item.is_in_group("HealthPickup"):
		item_name = "Poción de Vida"
		item_description = "Restaura " + str(item.get_heal_amount()) + " HP"
		can_pickup = PlayerState.health < PlayerState.max_health
		
	elif item.is_in_group("AmmoPickup"):
		item_name = "Paquete de Munición" 
		item_description = "+" + str(item.get_ammo_amount()) + " balas"
		can_pickup = not is_ammo_full()
		
	elif item.is_in_group("ShieldPickup"):
		item_name = "Poción de Escudo"
		if item.has_method("get_shield_amount"):
			item_description = "Restaura " + str(item.get_shield_amount()) + " de escudo"
		else:
			item_description = "Restaura escudo"
		can_pickup = PlayerState.shield < PlayerState.max_shield
		
	elif item.is_in_group("WeaponPickup") or item.has_method("get_weapon_type"):
		if item.has_method("get_weapon_name"):
			item_name = item.get_weapon_name()
		else:
			item_name = "Arma Desconocida"
			
		if item.has_method("get_weapon_type"):
			var weapon_type = item.get_weapon_type()
			item_description = get_weapon_description(weapon_type)
			
			if is_weapon_already_equipped(weapon_type):
				can_pickup = false
				item_description += " (YA EQUIPADA)"
			else:
				can_pickup = can_equip_weapon()
		else:
			item_description = "Arma - Equipar en slot disponible"
			can_pickup = can_equip_weapon()
	else:
		return
	
	item_nearby_detected.emit(item_name, item_description, can_pickup)

func is_ammo_full() -> bool:
	if not weapon_manager:
		return true
	for weapon_type in weapon_manager.reserve_ammo:
		var weapon_data = ItemDatabase.ITEM_DATA.get(weapon_type, {})
		var max_reserve = weapon_data.get("max_ammo", 0) * 5
		if weapon_manager.reserve_ammo[weapon_type] < max_reserve:
			return false
	return true

func is_weapon_already_equipped(weapon_type: int) -> bool:
	if not weapon_manager:
		return false
	for slot in weapon_manager.weapon_slots:
		if slot == weapon_type:
			return true
	return false

func can_equip_weapon() -> bool:
	if not weapon_manager:
		return false
	for slot in range(weapon_manager.weapon_slots.size()):
		if weapon_manager.weapon_slots[slot] == null:
			return true
	return false

func has_weapons_equipped() -> bool:
	if not weapon_manager:
		return false
	
	for i in range(weapon_manager.weapon_slots.size()):
		if weapon_manager.weapon_slots[i] != null and weapon_manager.weapon_slots[i] != -1:
			return true
	return false

func get_weapon_description(weapon_type: int) -> String:
	match weapon_type:
		3: return "Pistola - Daño: 15, Cadencia: 0.3s"
		4: return "Escopeta - Daño: 40, Cadencia: 1.0s" 
		5: return "Subfusil - Daño: 25, Cadencia: 0.1s"
		_: return "Arma - Equipar en slot disponible"

# ===== RECOGER ITEMS =====

func try_pickup_item() -> bool:
	if not current_nearby_item or not is_instance_valid(current_nearby_item):
		return false
	
	if current_nearby_item.is_queued_for_deletion():
		current_nearby_item = null
		item_nearby_lost.emit()
		return false
	
	if current_nearby_item.is_in_group("WeaponPickup") or current_nearby_item.has_method("get_weapon_type"):
		return try_pickup_weapon(current_nearby_item)
	else:
		return try_pickup_consumable(current_nearby_item)

func try_pickup_consumable(item: Node) -> bool:
	var can_pickup = false
	var item_type = ""
	
	if item.is_in_group("HealthPickup"):
		can_pickup = PlayerState.health < PlayerState.max_health
		item_type = "HealthPickup"
	elif item.is_in_group("AmmoPickup"):
		can_pickup = not is_ammo_full()
		item_type = "AmmoPickup"
	elif item.is_in_group("ShieldPickup"):
		can_pickup = PlayerState.shield < PlayerState.max_shield
		item_type = "ShieldPickup"
	
	if can_pickup:
		pickup_consumable(item, item_type)
		return true
	else:
		AudioManager.play_sound("error")
		return false

func pickup_consumable(item: Node, item_type: String) -> void:
	match item_type:
		"HealthPickup":
			if item.has_method("get_heal_amount"):
				var heal_amount = item.get_heal_amount()
				PlayerState.heal(heal_amount)
				item.queue_free()
		"AmmoPickup":
			if item.has_method("get_ammo_amount"):
				var ammo_amount = item.get_ammo_amount()
				if weapon_manager:
					weapon_manager.add_ammo(ammo_amount)
				item.queue_free()
		"ShieldPickup":
			if item.has_method("get_shield_amount"):
				var shield_amount = item.get_shield_amount()
				PlayerState.add_shield(shield_amount)
				item.queue_free()

func try_pickup_weapon(weapon_pickup: Node) -> bool:
	var weapon_type = weapon_pickup.get_weapon_type()
	
	print("🔫 Intentando recoger arma tipo: ", weapon_type)
	
	if is_weapon_already_equipped(weapon_type):
		print("⚠️ Arma ya equipada")
		AudioManager.play_sound("error")
		return false
	
	if can_equip_weapon():
		print("✅ Hay espacio para equipar")
		pickup_weapon(weapon_type, weapon_pickup)
		return true
	else:
		print("❌ No hay espacio para equipar")
		AudioManager.play_sound("error")
		return false

func pickup_weapon(weapon_type: int, weapon_pickup: Node) -> void:
	print("\n🎯 InventoryManager.pickup_weapon() llamado")
	print("   weapon_type: ", weapon_type)
	
	var item_data = ItemDatabase.ITEM_DATA.get(weapon_type, {})
	var has_healing = item_data.has("healing_effects")
	print("   Tiene efectos curativos? ", has_healing)
	
	var success = false
	
	if has_healing:
		print("   🧛 Usando equip_weapon_with_healing()")
		success = weapon_manager.equip_weapon_with_healing(weapon_type, -1)
	else:
		print("   🔫 Usando equip_weapon_to_slot()")
		success = weapon_manager.equip_weapon_to_slot(weapon_type, -1)
	
	if success:
		print("   ✅ Arma equipada correctamente")
		
		if not weapon_manager.reserve_ammo.has(weapon_type):
			var base_ammo = ItemDatabase.ITEM_DATA[weapon_type].get("max_ammo", 0)
			weapon_manager.reserve_ammo[weapon_type] = base_ammo * 3
			print("   📦 Reserva de munición creada: ", base_ammo * 3)
		
		weapon_pickup.pickup_success()
		current_nearby_item = null
		item_nearby_lost.emit()
	else:
		print("   ❌ Error al equipar el arma")

# ===== DROPEAR ITEMS =====

func drop_item(slot: int) -> bool:
	if slot < 0 or slot >= player_inventory.size():
		return false
	
	var item_type = player_inventory[slot]
	if item_type == EMPTY_SLOT:
		return false
	
	var item_data = get_item_data(item_type)
	var drop_success = create_dropped_item(item_data, slot)
	
	if drop_success:
		player_inventory[slot] = EMPTY_SLOT
		inventory_updated.emit(player_inventory)
		update_inventory_ui()
		return true
	
	return false

func create_dropped_item(item_data: Dictionary, slot_index: int) -> bool:
	if item_data.is_empty():
		return false
	
	var item_type = get_item_type_from_name(item_data.get("name", ""))
	if item_type == EMPTY_SLOT:
		return false
	
	match item_data.get("type"):
		"consumable":
			return create_consumable_drop(item_type, item_data)
		"weapon":
			return create_weapon_drop(item_type, item_data)
		_:
			return create_generic_drop(item_type, item_data)

func create_consumable_drop(item_type: int, item_data: Dictionary) -> bool:
	var pickup_scene = null
	
	match item_type:
		0:
			pickup_scene = preload("res://Resource/scenes/items/HealthPickup.tscn")
		1:
			pickup_scene = preload("res://Resource/scenes/items/ShieldPickup.tscn")
		2:
			pickup_scene = preload("res://Resource/scenes/items/AmmoPickup.tscn")
		_:
			return create_generic_drop(item_type, item_data)
	
	if pickup_scene:
		var pickup_instance = pickup_scene.instantiate()
		player_node.get_tree().current_scene.add_child(pickup_instance)
		position_drop_in_front(pickup_instance)
		return true
	
	return false

func create_weapon_drop(item_type: int, item_data: Dictionary) -> bool:
	var weapon_pickup_scene = preload("res://Resource/scenes/items/ShotgunPickup.tscn")
	
	if weapon_pickup_scene:
		var pickup_instance = weapon_pickup_scene.instantiate()
		player_node.get_tree().current_scene.add_child(pickup_instance)
		
		if pickup_instance.has_method("set_weapon_type"):
			pickup_instance.set_weapon_type(item_type)
		
		position_drop_in_front(pickup_instance)
		return true
	
	return false

func create_generic_drop(item_type: int, item_data: Dictionary) -> bool:
	var generic_pickup_scene = preload("res://Resource/scenes/items/PistolaPickup.tscn")
	
	if not generic_pickup_scene:
		return false
	
	var pickup_instance = generic_pickup_scene.instantiate()
	player_node.get_tree().current_scene.add_child(pickup_instance)
	
	if pickup_instance.has_method("setup_item"):
		pickup_instance.setup_item(item_type, item_data)
	
	position_drop_in_front(pickup_instance)
	return true

func position_drop_in_front(pickup_instance: Node3D) -> void:
	if not pickup_instance or not is_instance_valid(pickup_instance):
		return
	
	var drop_distance = 2.0
	var drop_height = 0.5
	
	var forward_direction = -player_node.global_transform.basis.z
	var drop_position = player_node.global_position + (forward_direction * drop_distance)
	drop_position.y = drop_height
	
	pickup_instance.global_position = drop_position
	
	add_throw_force(pickup_instance, forward_direction)

func add_throw_force(pickup_instance: Node3D, direction: Vector3) -> void:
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

# ========== FUNCIONES DE UI ==========

func load_inventory_ui():
	var existing_ui = find_existing_inventory_ui()
	if existing_ui:
		print("✅ InventoryUI ya existe, reutilizando...")
		inventory_ui = existing_ui
		
		if inventory_ui and inventory_ui.inventory_panel:
			inventory_ui.inventory_panel.hide()
			print("📦 Inventario ocultado al inicio")
		
		connect_inventory_ui_signals()
		_inventory_ui_ready = true
		inventory_ui_ready.emit()
		return
	
	var inventory_scene = load("res://Resource/scenes/inventory/InventoryUI.tscn")
	if not inventory_scene:
		print("❌ No se pudo cargar la escena de inventario")
		return
	
	inventory_ui = inventory_scene.instantiate()
	
	if player_node and is_instance_valid(player_node):
		player_node.call_deferred("add_child", inventory_ui)
		print("✅ InventoryUI creado (deferred)")
	else:
		print("❌ player_node no válido")
		return
	
	await get_tree().process_frame
	
	if not inventory_ui or not is_instance_valid(inventory_ui):
		print("❌ InventoryUI no válido después de creación")
		return
	
	if inventory_ui.has_method("setup_ui"):
		inventory_ui.setup_ui()
	
	connect_inventory_ui_signals()
	
	if inventory_ui and inventory_ui.inventory_panel:
		inventory_ui.inventory_panel.hide()
		print("📦 Inventario ocultado")
	
	_inventory_ui_ready = true
	inventory_ui_ready.emit()
	print("✅ InventoryUI inicializado")

func find_existing_inventory_ui() -> CanvasLayer:
	for child in player_node.get_children():
		if child is CanvasLayer and child.name == "InventoryUI":
			return child
	
	var all_ui = get_tree().get_nodes_in_group("InventoryUI")
	if all_ui.size() > 0:
		return all_ui[0]
	
	var found = get_tree().root.find_child("InventoryUI", true, false)
	if found and found is CanvasLayer:
		return found
	
	return null

func connect_inventory_ui_signals() -> void:
	if not inventory_ui:
		return
	
	var signals_to_connect = [
		["inventory_closed", "_on_inventory_closed"],
		["weapon_equipped", "_on_weapon_equipped"],
		["weapon_unequipped", "_on_weapon_unequipped"],
		["item_dropped", "_on_item_dropped"]
	]
	
	for signal_data in signals_to_connect:
		if inventory_ui.has_signal(signal_data[0]):
			if not inventory_ui.is_connected(signal_data[0], Callable(self, signal_data[1])):
				inventory_ui.connect(signal_data[0], Callable(self, signal_data[1]))
				print("✅ Señal conectada: ", signal_data[0])
		else:
			print("❌ Señal no encontrada: ", signal_data[0])

func update_inventory_ui() -> void:
	if not _inventory_ui_ready:
		print("⚠️ InventoryManager: UI no lista, guardando datos")
		_pending_update_data = {
			"weapons": get_equipped_weapons(),
			"inventory": player_inventory.duplicate()
		}
		return
	
	if inventory_ui and inventory_ui.has_method("load_inventory"):
		var equipped = get_equipped_weapons()
		var inventory_copy = player_inventory.duplicate()
		print("📦 InventoryManager: Actualizando UI - Equipped: ", equipped, " Inventory: ", inventory_copy)
		inventory_ui.load_inventory(equipped, inventory_copy)
		_pending_update_data = {}

func force_refresh_ui() -> void:
	print("📦 InventoryManager: Forzando refresco de UI")
	
	if not _pending_update_data.is_empty():
		if inventory_ui and inventory_ui.has_method("load_inventory"):
			inventory_ui.load_inventory(
				_pending_update_data.get("weapons", []),
				_pending_update_data.get("inventory", [])
			)
			_pending_update_data = {}
	else:
		update_inventory_ui()
	
	if inventory_ui and inventory_ui.has_method("refresh_player_reference"):
		inventory_ui.refresh_player_reference()

# ========== FUNCIONES DE APERTURA/CIERRE ==========

func show_inventory() -> void:
	if not _inventory_ui_ready:
		print("⚠️ InventoryManager: UI no lista, marcando apertura pendiente")
		_pending_show_inventory = true
		return
	
	if inventory_ui and inventory_ui.has_method("show_inventory"):
		update_inventory_ui()
		inventory_ui.show_inventory()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		inventory_toggled.emit(true)
		print("✅ InventoryManager: Inventario mostrado")

func hide_inventory() -> void:
	if inventory_ui and inventory_ui.has_method("hide_inventory"):
		inventory_ui.hide_inventory()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		inventory_toggled.emit(false)
		_pending_show_inventory = false
		print("✅ InventoryManager: Inventario ocultado")

func toggle_inventory() -> void:
	if player_node.get_tree().paused or (player_node.has_method("is_in_shop") and player_node.in_shop):
		return
	
	if not _inventory_ui_ready:
		print("⚠️ InventoryManager: UI no lista, esperando...")
		var wait_time = 0.0
		while wait_time < 1.0 and not _inventory_ui_ready:
			await get_tree().create_timer(0.1).timeout
			wait_time += 0.1
		
		if not _inventory_ui_ready:
			print("❌ InventoryManager: UI no se pudo inicializar")
			return
	
	if inventory_ui and inventory_ui.inventory_panel and inventory_ui.inventory_panel.visible:
		hide_inventory()
	else:
		show_inventory()

func _on_inventory_closed() -> void:
	print("📦 InventoryManager: Recibida señal inventory_closed")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	inventory_toggled.emit(false)
	_pending_show_inventory = false

# ========== GUARDADO/CARGA ==========

func get_save_data() -> Dictionary:
	return {
		"player_inventory": player_inventory.duplicate()
	}

func load_save_data(data: Dictionary) -> void:
	if data.has("player_inventory"):
		player_inventory = data.player_inventory.duplicate()
		inventory_updated.emit(player_inventory)
		update_inventory_ui()

# ========== DEBUG ==========

func debug_inventory() -> void:
	print("=== 📦 DEBUG INVENTARIO ===")
	print("Slots totales: ", INVENTORY_SIZE)
	print("Items: ", get_item_count())
	print("Espacio libre: ", INVENTORY_SIZE - get_item_count())
	print("UI Ready: ", _inventory_ui_ready)
	print("UI Visible: ", inventory_ui.inventory_panel.visible if inventory_ui else "No UI")
	
	for i in range(player_inventory.size()):
		var item_type = player_inventory[i]
		if item_type != EMPTY_SLOT:
			print("  Slot ", i, ": ", get_item_name(item_type), " (", item_type, ")")
		else:
			print("  Slot ", i, ": Vacío")
	
	print("============================")

func can_pickup_item(item_id: int) -> bool:
	if item_id == 6:
		return false
	return true
	
func _input(event):
	if event.is_action_pressed("inventory"):
		print("🎯 InventoryManager: Tecla I detectada!")
		toggle_inventory()
		get_viewport().set_input_as_handled()

func debug_inventory_state():
	print("\n=== 📦 DEBUG INVENTARIO ===")
	print("Player inventory: ", player_inventory)
	print("Items en inventario: ", get_item_count())
	print("UI ready: ", _inventory_ui_ready)
	print("UI visible: ", inventory_ui.inventory_panel.visible if inventory_ui else "No UI")
	
	if inventory_ui and inventory_ui.has_method("get_slot_data"):
		for i in range(player_inventory.size()):
			if player_inventory[i] != EMPTY_SLOT:
				print("  Slot ", i, ": ", get_item_name(player_inventory[i]))
	
	print("===========================\n")
