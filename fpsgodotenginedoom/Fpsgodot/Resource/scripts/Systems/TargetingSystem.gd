extends Node
class_name TargetingSystem

signal target_acquired(target_name, target_health, max_health)
signal target_updated(target_health)
signal target_lost()
signal pickup_detected(item_name: String, item_description: String, can_pickup: bool)
signal pickup_lost()
signal shop_detected(shop_name: String)
signal shop_lost()

var player_node: CharacterBody3D
var camera: Camera3D
var ray: RayCast3D
var current_target: Node = null
var current_target_health: int = 0
var current_pickup: Node = null
var current_shop: Node = null

var max_target_distance: float = 30.0
var min_target_distance: float = 1.0
var target_lock_timer: float = 0.0
var target_lock_duration: float = 0.15

func initialize(player: CharacterBody3D) -> void:
	player_node = player
	camera = player.camera
	ray = player.ray
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	if ray:
		ray.enabled = true
		ray.hit_from_inside = true
		ray.collide_with_areas = true
		ray.collide_with_bodies = true
		ray.collision_mask = 1
		ray.target_position = Vector3(0, 0, -max_target_distance)

func _physics_process(delta: float) -> void:
	process_targeting(delta)

func _process(delta: float) -> void:
	process_targeting(delta)

func process_targeting(delta: float) -> void:
	var hit_object = get_hit_object_from_raycast()
	
	if hit_object:
		if _is_enemy(hit_object):
			_process_enemy_target(hit_object, delta)
		elif _is_pickup(hit_object):
			_process_pickup_target(hit_object)
		elif _is_shop(hit_object):
			_process_shop_target(hit_object)
		else:
			_clear_all_targets()
	else:
		_clear_all_targets()

func _is_enemy(node: Node) -> bool:
	return node.is_in_group("Enemy") or node.is_in_group("enemy") or node.is_in_group("Enemigo")

func _is_pickup(node: Node) -> bool:
	return node.is_in_group("PickupItem") or \
		   node.is_in_group("WeaponPickup") or \
		   node.is_in_group("Pickupable") or \
		   node.has_method("pickup") or \
		   node.has_method("get_weapon_name") or \
		   node.has_method("get_item_name")

func _is_shop(node: Node) -> bool:
	return node.is_in_group("Shop") or node.is_in_group("ShopArea")

func _process_enemy_target(enemy: Node, delta: float) -> void:
	if enemy != current_target:
		_set_target(enemy)
	else:
		target_lock_timer = target_lock_duration
		
		if enemy.has_method("get_health"):
			var health = enemy.get_health()
			if health != current_target_health:
				current_target_health = health
				target_updated.emit(health)
	
	_clear_pickup()
	_clear_shop()

func _process_pickup_target(pickup: Node) -> void:
	if pickup == current_pickup:
		return
	
	if current_pickup and is_instance_valid(current_pickup):
		if current_pickup.has_method("set_targeted"):
			current_pickup.set_targeted(false)
		pickup_lost.emit()
	
	current_pickup = pickup
	
	if pickup.has_method("set_targeted"):
		pickup.set_targeted(true)
	
	var item_name = ""
	var item_description = ""
	var can_pickup = true
	
	if pickup.has_method("get_item_name"):
		item_name = pickup.get_item_name()
	elif pickup.has_method("get_weapon_name"):
		item_name = pickup.get_weapon_name()
	else:
		item_name = pickup.name
	
	if pickup.has_method("get_description"):
		item_description = pickup.get_description()
	
	if pickup.has_method("can_pickup"):
		can_pickup = pickup.can_pickup()
	
	pickup_detected.emit(item_name, item_description, can_pickup)
	
	_clear_target()
	_clear_shop()

func _process_shop_target(shop: Node) -> void:
	if shop == current_shop:
		return
	
	if current_shop:
		shop_lost.emit()
	
	current_shop = shop
	
	var shop_name = "Tienda"
	if shop.has_method("get_shop_name"):
		shop_name = shop.get_shop_name()
	
	shop_detected.emit(shop_name)
	_clear_target()
	_clear_pickup()

func _clear_target() -> void:
	current_target = null
	target_lock_timer = 0.0
	target_lost.emit()

func _clear_pickup() -> void:
	if current_pickup:
		pickup_lost.emit()
	current_pickup = null

func _clear_shop() -> void:
	if current_shop:
		shop_lost.emit()
	current_shop = null

func _clear_all_targets() -> void:
	_clear_target()
	_clear_pickup()
	_clear_shop()

func get_hit_object_from_raycast() -> Node:
	if not ray or not ray.enabled:
		return null
	
	var space_state = ray.get_world_3d().direct_space_state
	var ray_origin = ray.global_position
	var ray_end = ray_origin + -camera.global_transform.basis.z * max_target_distance
	
	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	query.collision_mask = 1
	query.exclude = [player_node]
	query.hit_from_inside = true
	
	var result = space_state.intersect_ray(query)
	
	if result:
		var collider = result.collider
		var target_root = _find_target_root(collider)
		if target_root:
			return target_root
	
	return null

func _find_target_root(node: Node) -> Node:
	if not node:
		return null
	
	var current = node
	var max_depth = 5
	var depth = 0
	
	while current and depth < max_depth:
		if current.is_in_group("PickupItem") or current.is_in_group("WeaponPickup"):
			return current
		
		if current.is_in_group("Shop") or current.is_in_group("ShopArea"):
			return current
		
		if current.is_in_group("Enemy") or current.is_in_group("enemy"):
			return current
		
		if current.has_method("pickup") or current.has_method("get_weapon_name"):
			return current
		
		current = current.get_parent()
		depth += 1
	
	return null

func get_target_from_raycast() -> Node:
	var obj = get_hit_object_from_raycast()
	if obj and _is_enemy(obj):
		return obj
	return null

func find_enemy_in_parents(node: Node) -> Node:
	var target = _find_target_root(node)
	if target and _is_enemy(target):
		return target
	return null

func set_target(enemy: Node) -> void:
	_set_target(enemy)

func _set_target(enemy: Node) -> void:
	if current_target == enemy:
		return
	
	current_target = enemy
	target_lock_timer = target_lock_duration
	
	if not enemy:
		return
	
	if not is_instance_valid(enemy):
		current_target = null
		return
	
	if enemy.has_method("get_health") and enemy.has_method("get_max_health"):
		current_target_health = enemy.get_health()
		var max_health = enemy.get_max_health()
		var enemy_name = _get_enemy_name(enemy)
		
		target_acquired.emit(enemy_name, current_target_health, max_health)

func _get_enemy_name(enemy: Node) -> String:
	if enemy.has_method("get_enemy_name"):
		return enemy.get_enemy_name()
	elif enemy.has_method("get_enemy_type"):
		var type = enemy.get_enemy_type()
		match type:
			"basic": return "Enemigo Básico"
			"sniper": return "Francotirador"
			"tank": return "Tanque"
			"medic": return "Médico"
			"stalker": return "Acechador"
			"technician": return "Técnico"
			"grenadier": return "Granadero"
			"berserker": return "Berserker"
			"commander": return "Comandante"
			"rusher": return "Corredor"
			"fast": return "Rápido"
			"turrent": return "Torreta"
			_: return type.capitalize()
	return "Enemigo"

func clear_target() -> void:
	current_target = null
	target_lock_timer = 0.0
	target_lost.emit()

func get_current_target() -> Node:
	return current_target

func get_current_pickup() -> Node:
	return current_pickup

func get_current_shop() -> Node:
	return current_shop
