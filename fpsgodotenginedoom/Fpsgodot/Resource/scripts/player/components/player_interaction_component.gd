# player_interaction_component.gd
extends Node
class_name PlayerInteractionComponent

signal item_nearby_detected(item_name, item_description, can_pickup)
signal item_nearby_lost()
signal interaction_performed(interactable_type, interactable_id)
signal shop_interaction_started(shop_data)
signal shop_interaction_ended()
signal chest_opened(chest_id, rewards)

@export_category("Configuración de Detección")
@export var interaction_range: float = 3.0
@export var item_detection_range: float = 5.0
@export var detection_update_rate: float = 0.2
@export var show_debug_rays: bool = false

@export_category("Capas de Colisión")
@export var interactable_collision_mask: int = 2
@export var item_collision_mask: int = 4
@export var chest_collision_mask: int = 8
@export var shop_collision_mask: int = 16

var player: CharacterBody3D
var head: Node3D
var camera: Camera3D
var inventory_component: Node
var nearby_items: Array = []
var current_nearby_item: Node = null
var current_interactable: Node = null
var detection_cooldown: float = 0.0
var interaction_cooldown: float = 0.0
var is_in_shop: bool = false
var current_shop: Node = null
var pickup_ray: RayCast3D

func setup(player_node: CharacterBody3D, head_node: Node3D, camera_node: Camera3D, inventory: Node):
	player = player_node
	head = head_node
	camera = camera_node
	inventory_component = inventory
	
	initialize_pickup_ray()
	print("✅ PlayerInteractionComponent inicializado")

func initialize_pickup_ray():
	pickup_ray = RayCast3D.new()
	pickup_ray.name = "PickupRay"
	pickup_ray.enabled = true
	pickup_ray.collision_mask = item_collision_mask | interactable_collision_mask | chest_collision_mask | shop_collision_mask
	pickup_ray.target_position = Vector3(0, 0, -interaction_range)
	pickup_ray.exclude_parent = true
	
	if head:
		head.add_child(pickup_ray)
		print("✅ Raycast de interacción creado")

func process_detection(delta: float):
	detection_cooldown -= delta
	interaction_cooldown -= delta
	
	if detection_cooldown <= 0:
		detect_nearby_items()
		detect_interactables()
		update_nearby_item_display()
		detection_cooldown = detection_update_rate

func handle_input(event: InputEvent) -> bool:
	if event.is_action_pressed("interact") and interaction_cooldown <= 0:
		return perform_interaction()
	
	return false

func perform_interaction() -> bool:
	if is_in_shop and current_shop:
		return interact_with_shop()
	
	if current_nearby_item and is_instance_valid(current_nearby_item):
		return try_pickup_item(current_nearby_item)
	
	if current_interactable and is_instance_valid(current_interactable):
		return interact_with_object(current_interactable)
	
	if pickup_ray and pickup_ray.is_colliding():
		var collider = pickup_ray.get_collider()
		if collider:
			return try_interact_with_collider(collider)
	
	return false

func try_interact_with_collider(collider: Node) -> bool:
	if collider.is_in_group("Chest"):
		return open_chest(collider)
	elif collider.is_in_group("Shop"):
		return enter_shop(collider)
	elif collider.is_in_group("Door"):
		return open_door(collider)
	elif collider.is_in_group("PickupItems") or collider.is_in_group("WeaponPickup"):
		return try_pickup_item(collider)
	
	return false

func detect_nearby_items():
	var previous_items = nearby_items.duplicate()
	nearby_items.clear()
	
	var pickup_groups = ["HealthPickup", "AmmoPickup", "ShieldPickup", "WeaponPickup", "PickupItems"]
	
	for group in pickup_groups:
		var items = player.get_tree().get_nodes_in_group(group)
		for item in items:
			if is_instance_valid(item) and not item.is_queued_for_deletion():
				if player.global_position.distance_to(item.global_position) <= item_detection_range:
					if item not in nearby_items:
						nearby_items.append(item)
	
	if nearby_items != previous_items:
		if nearby_items.is_empty() and not previous_items.is_empty():
			item_nearby_lost.emit()
			current_nearby_item = null

func detect_interactables():
	var closest_distance = interaction_range + 1.0
	var new_interactable = null
	
	var interactable_groups = ["Chest", "Shop", "Door", "Lever", "NPC"]
	
	for group in interactable_groups:
		var objects = player.get_tree().get_nodes_in_group(group)
		for obj in objects:
			if is_instance_valid(obj) and not obj.is_queued_for_deletion():
				var distance = player.global_position.distance_to(obj.global_position)
				if distance <= interaction_range and distance < closest_distance:
					closest_distance = distance
					new_interactable = obj
	
	current_interactable = new_interactable

func update_nearby_item_display():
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
		var distance = player.global_position.distance_to(item.global_position)
		if distance < closest_distance:
			closest_distance = distance
			closest_item = item
	
	if closest_item and closest_item != current_nearby_item:
		current_nearby_item = closest_item
		show_item_info(closest_item)
	elif not closest_item and current_nearby_item:
		item_nearby_lost.emit()
		current_nearby_item = null

func show_item_info(item: Node):
	var item_name = ""
	var item_description = ""
	var can_pickup = true
	
	if item.is_in_group("HealthPickup"):
		item_name = "Poción de Vida"
		item_description = "Restaura " + str(get_heal_amount(item)) + " HP"
		can_pickup = not is_health_full()
		
	elif item.is_in_group("AmmoPickup"):
		item_name = "Paquete de Munición"
		item_description = "+" + str(get_ammo_amount(item)) + " balas"
		can_pickup = not is_ammo_full()
		
	elif item.is_in_group("ShieldPickup"):
		item_name = "Poción de Escudo"
		item_description = "Restaura " + str(get_shield_amount(item)) + " de escudo"
		can_pickup = not is_shield_full()
		
	elif item.is_in_group("WeaponPickup") or item.has_method("get_weapon_type"):
		item_name = get_weapon_name(item)
		item_description = get_weapon_description(item)
		can_pickup = can_pickup_weapon(item)
		
	elif item.is_in_group("Chest"):
		item_name = "Cofre"
		item_description = "Presiona E para abrir"
		can_pickup = true
		
	elif item.is_in_group("Shop"):
		item_name = "Tienda"
		item_description = "Presiona E para comprar"
		can_pickup = true
		
	elif item.is_in_group("Door"):
		item_name = "Puerta"
		item_description = "Presiona E para abrir"
		can_pickup = true
		
	else:
		return
	
	item_nearby_detected.emit(item_name, item_description, can_pickup)

func get_heal_amount(item: Node) -> int:
	if item.has_method("get_heal_amount"):
		return item.get_heal_amount()
	return 50

func get_ammo_amount(item: Node) -> int:
	if item.has_method("get_ammo_amount"):
		return item.get_ammo_amount()
	return 30

func get_shield_amount(item: Node) -> int:
	if item.has_method("get_heal_amount"):
		return item.get_heal_amount()
	return 25

func get_weapon_name(item: Node) -> String:
	if item.has_method("get_weapon_name"):
		return item.get_weapon_name()
	
	if item.has_method("get_weapon_type"):
		var weapon_type = item.get_weapon_type()
		return get_weapon_name_by_type(weapon_type)
	
	return "Arma"

func get_weapon_name_by_type(weapon_type: int) -> String:
	match weapon_type:
		3: return "Pistola"
		4: return "Escopeta"
		5: return "Subfusil"
		6: return "Puños"
		7: return "Portal Gun"
		8: return "Generador de Armas"
		9: return "Lanzacohetes"
		10: return "Francotirador"
		_: return "Arma Desconocida"

func get_weapon_description(item: Node) -> String:
	if item.has_method("get_weapon_type"):
		var weapon_type = item.get_weapon_type()
		
		match weapon_type:
			3: return "Pistola - Daño: 15, Cadencia media"
			4: return "Escopeta - Alto daño a corta distancia"
			5: return "Subfusil - Cadencia rápida"
			6: return "Puños - Combate cuerpo a cuerpo"
			7: return "Portal Gun - Crea portales de teletransporte"
			8: return "Generador - Crea armas aleatorias"
			9: return "Lanzacohetes - Daño explosivo en área"
			10: return "Francotirador - Precisión letal"
	
	if item.has_method("get_description"):
		return item.get_description()
	
	return "Arma equipable"

func can_pickup_weapon(item: Node) -> bool:
	if not inventory_component:
		return true
	
	if item.has_method("get_weapon_type"):
		var weapon_type = item.get_weapon_type()
		var equipped = inventory_component.get_equipped_weapons() if inventory_component.has_method("get_equipped_weapons") else []
		
		for slot in equipped:
			if slot == weapon_type:
				return false
	
	return inventory_component.has_inventory_space() if inventory_component.has_method("has_inventory_space") else true

func is_health_full() -> bool:
	if player.has_method("get_health") and player.has_method("get_max_health"):
		return player.get_health() >= player.get_max_health()
	return false

func is_shield_full() -> bool:
	if player.has_method("get_shield") and player.has_method("get_max_shield"):
		return player.get_shield() >= player.get_max_shield()
	return true

func is_ammo_full() -> bool:
	if player.has_method("get_reserve_ammo"):
		var reserve = player.get_reserve_ammo()
		for weapon_type in reserve:
			var max_reserve = get_max_reserve_for_weapon(weapon_type)
			if reserve[weapon_type] < max_reserve:
				return false
		return true
	return false

func get_max_reserve_for_weapon(weapon_type: int) -> int:
	match weapon_type:
		3: return 60
		4: return 30
		5: return 90
		7: return 2
		8: return 12
		_: return 30

func try_pickup_item(item: Node) -> bool:
	if not is_instance_valid(item) or item.is_queued_for_deletion():
		return false
	
	interaction_cooldown = 0.5
	
	if item.is_in_group("HealthPickup"):
		return pickup_health_item(item)
	elif item.is_in_group("AmmoPickup"):
		return pickup_ammo_item(item)
	elif item.is_in_group("ShieldPickup"):
		return pickup_shield_item(item)
	elif item.is_in_group("WeaponPickup") or item.has_method("get_weapon_type"):
		return pickup_weapon_item(item)
	
	return false

func pickup_health_item(item: Node) -> bool:
	if is_health_full():
		return false
	
	var heal_amount = get_heal_amount(item)
	
	if player.has_method("heal"):
		player.heal(heal_amount)
	
	interaction_performed.emit("health_pickup", heal_amount)
	item.queue_free()
	
	return true

func pickup_ammo_item(item: Node) -> bool:
	if is_ammo_full():
		return false
	
	var ammo_amount = get_ammo_amount(item)
	
	if player.has_method("add_ammo"):
		player.add_ammo(ammo_amount)
	
	interaction_performed.emit("ammo_pickup", ammo_amount)
	item.queue_free()
	
	return true

func pickup_shield_item(item: Node) -> bool:
	if is_shield_full():
		return false
	
	var shield_amount = get_shield_amount(item)
	
	if player.has_method("add_shield"):
		player.add_shield(shield_amount)
	
	interaction_performed.emit("shield_pickup", shield_amount)
	item.queue_free()
	
	return true

func pickup_weapon_item(item: Node) -> bool:
	if not item.has_method("get_weapon_type"):
		return false
	
	var weapon_type = item.get_weapon_type()
	
	if not inventory_component or not inventory_component.has_method("add_item"):
		return false
	
	if inventory_component.add_item(weapon_type):
		interaction_performed.emit("weapon_pickup", weapon_type)
		
		if item.has_method("pickup_success"):
			item.pickup_success()
		else:
			item.queue_free()
		
		return true
	
	return false

func interact_with_object(obj: Node) -> bool:
	if obj.is_in_group("Chest"):
		return open_chest(obj)
	elif obj.is_in_group("Shop"):
		return enter_shop(obj)
	elif obj.is_in_group("Door"):
		return open_door(obj)
	elif obj.is_in_group("Lever"):
		return use_lever(obj)
	elif obj.is_in_group("NPC"):
		return talk_to_npc(obj)
	
	return false

func open_chest(chest: Node) -> bool:
	interaction_cooldown = 1.0
	
	if chest.has_method("open_chest"):
		var rewards = chest.open_chest()
		chest_opened.emit(chest.name, rewards)
		interaction_performed.emit("chest", chest.get_instance_id())
		return true
	
	return false

func enter_shop(shop: Node) -> bool:
	current_shop = shop
	is_in_shop = true
	
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.get_tree().paused = true
	
	if shop.has_method("open_shop"):
		var shop_data = shop.open_shop()
		shop_interaction_started.emit(shop_data)
	
	interaction_performed.emit("shop_enter", shop.get_instance_id())
	return true

func exit_shop():
	if not is_in_shop:
		return
	
	is_in_shop = false
	current_shop = null
	
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	player.get_tree().paused = false
	
	shop_interaction_ended.emit()
	interaction_performed.emit("shop_exit", 0)

func interact_with_shop() -> bool:
	if current_shop and current_shop.has_method("process_interaction"):
		return current_shop.process_interaction()
	return false

func open_door(door: Node) -> bool:
	interaction_cooldown = 0.5
	
	if door.has_method("open_door"):
		door.open_door()
		interaction_performed.emit("door", door.get_instance_id())
		return true
	
	return false

func use_lever(lever: Node) -> bool:
	interaction_cooldown = 0.5
	
	if lever.has_method("toggle"):
		lever.toggle()
		interaction_performed.emit("lever", lever.get_instance_id())
		return true
	
	return false

func talk_to_npc(npc: Node) -> bool:
	interaction_cooldown = 1.0
	
	if npc.has_method("start_dialogue"):
		npc.start_dialogue()
		interaction_performed.emit("npc", npc.get_instance_id())
		return true
	
	return false

func get_current_interactable_name() -> String:
	if current_interactable and is_instance_valid(current_interactable):
		if current_interactable.has_method("get_interactable_name"):
			return current_interactable.get_interactable_name()
		
		if current_interactable.is_in_group("Chest"):
			return "Cofre"
		elif current_interactable.is_in_group("Shop"):
			return "Tienda"
		elif current_interactable.is_in_group("Door"):
			return "Puerta"
		elif current_interactable.is_in_group("Lever"):
			return "Palanca"
		elif current_interactable.is_in_group("NPC"):
			return current_interactable.name
	
	return ""

func get_current_item_name() -> String:
	if current_nearby_item and is_instance_valid(current_nearby_item):
		if current_nearby_item.is_in_group("HealthPickup"):
			return "Poción de Vida"
		elif current_nearby_item.is_in_group("AmmoPickup"):
			return "Munición"
		elif current_nearby_item.is_in_group("ShieldPickup"):
			return "Poción de Escudo"
		elif current_nearby_item.is_in_group("WeaponPickup"):
			return get_weapon_name(current_nearby_item)
	
	return ""

func is_anything_nearby() -> bool:
	return (current_nearby_item != null and is_instance_valid(current_nearby_item)) or \
		   (current_interactable != null and is_instance_valid(current_interactable))

func clear_current_item():
	current_nearby_item = null
	item_nearby_lost.emit()

func force_interaction_check():
	detect_nearby_items()
	detect_interactables()
	update_nearby_item_display()

func set_interaction_range(new_range: float):
	interaction_range = new_range
	if pickup_ray:
		pickup_ray.target_position = Vector3(0, 0, -interaction_range)

func set_detection_range(new_range: float):
	item_detection_range = new_range

func is_in_shop_mode() -> bool:
	return is_in_shop

func get_current_shop() -> Node:
	return current_shop
