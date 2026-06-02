extends Area3D
class_name WeaponPickup

@export var weapon_type: int = 3
@export var rotation_speed: float = 2.0
@export var bob_height: float = 0.4
@export var bob_speed: float = 3.0

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var sprite: Sprite3D = $Sprite3D

var original_y: float
var time: float = 0.0
var weapon_data: Dictionary = {}
var player_in_range: Node = null

func _ready():
	add_to_group("PickupItem")
	add_to_group("WeaponPickup")
	add_to_group("PickupItems")
	
	collision_layer = 2
	collision_mask = 1
	
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	original_y = global_position.y
	load_weapon_data()
	setup_visuals()

func _process(delta):
	rotate_y(rotation_speed * delta)
	time += delta
	var new_y = original_y + sin(time * bob_speed) * bob_height
	global_position.y = new_y

func _on_body_entered(body):
	if body.is_in_group("Player"):
		player_in_range = body

func _on_body_exited(body):
	if body.is_in_group("Player"):
		player_in_range = null

func set_targeted(targeted: bool):
	"""Called by TargetingSystem when player aims at this pickup"""
	if targeted:
		# Efecto visual cuando se apunta
		highlight_pickup(true)
	else:
		highlight_pickup(false)

func load_weapon_data():
	weapon_data = {
		3: {"name": "Pistola", "color": Color(0.8, 0.8, 0.8)},
		4: {"name": "Escopeta", "color": Color(1.0, 0.5, 0.0)},
		5: {"name": "Subfusil", "color": Color(0.0, 0.7, 1.0)},
		7: {"name": "Portal Gun", "color": Color(0.5, 0.0, 1.0)},
		20: {"name": "Vampire Rifle", "color": Color(0.8, 0.0, 0.0)}
	}

func try_pickup(player):
	if not player_in_range or player_in_range != player:
		return false
	
	if not player.has_node("WeaponManager"):
		return false
	
	var weapon_manager = player.weapon_manager
	var target_slot = -1
	
	for i in range(weapon_manager.weapon_slots.size()):
		if weapon_manager.weapon_slots[i] == null or weapon_manager.weapon_slots[i] == -1:
			target_slot = i
			break
	
	if target_slot == -1:
		if player.has_method("show_message"):
			player.show_message("No hay espacio para más armas")
		return false
	
	if not player.has_node("InventoryManager"):
		return false
	
	var inventory_manager = player.inventory_manager
	var empty_inventory_slot = inventory_manager.find_empty_slot()
	
	if empty_inventory_slot == -1:
		if player.has_method("show_message"):
			player.show_message("Inventario lleno")
		return false
	
	inventory_manager.player_inventory[empty_inventory_slot] = weapon_type
	
	var item_data = ItemDatabase.ITEM_DATA.get(weapon_type, {})
	var success = false
	
	if item_data.has("healing_effects"):
		success = weapon_manager.equip_weapon_with_healing(weapon_type, target_slot)
	else:
		success = weapon_manager.equip_weapon_to_slot(weapon_type, target_slot)
	
	if success:
		pickup_success()
		return true
	else:
		inventory_manager.player_inventory[empty_inventory_slot] = -1
		return false

func pickup_success():
	collision_shape.disabled = true
	play_pickup_effects()
	await get_tree().create_timer(0.5).timeout
	queue_free()

func play_pickup_effects():
	var tween = create_tween()
	tween.tween_property(mesh_instance, "scale", Vector3.ZERO, 0.3)
	tween.parallel().tween_property(mesh_instance, "rotation", Vector3(0, TAU, 0), 0.3)
	
	var audio_player = get_node_or_null("AudioStreamPlayer3D")
	if audio_player:
		audio_player.play()

func setup_visuals():
	if weapon_data.has(weapon_type):
		var data = weapon_data[weapon_type]
		var material = StandardMaterial3D.new()
		material.albedo_color = data["color"]
		material.emission_enabled = true
		material.emission = data["color"] * 0.3
		material.emission_energy = 0.6
		
		if mesh_instance:
			mesh_instance.material_override = material

func get_weapon_type() -> int:
	return weapon_type

func get_weapon_name() -> String:
	if weapon_data.has(weapon_type):
		return weapon_data[weapon_type].get("name", "Arma Desconocida")
	return "Arma Desconocida"

func get_item_name() -> String:
	return get_weapon_name()

# AÑADE ESTOS MÉTODOS A TU WEAPONPICKUP EXISTENTE



func highlight_pickup(highlight: bool):
	"""Visual feedback when aiming at pickup"""
	if not mesh_instance:
		return
	
	if highlight:
		# Brillo y escala cuando se apunta
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(mesh_instance, "scale", Vector3(1.2, 1.2, 1.2), 0.15)
		
		if mesh_instance.material_override:
			var original_emission = mesh_instance.material_override.emission_energy
			tween.tween_property(mesh_instance.material_override, "emission_energy", original_emission * 2, 0.15)
	else:
		# Volver a normal
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(mesh_instance, "scale", Vector3(1.0, 1.0, 1.0), 0.2)
		
		if mesh_instance.material_override:
			var original_emission = mesh_instance.material_override.emission_energy
			tween.tween_property(mesh_instance.material_override, "emission_energy", original_emission / 2, 0.2)

func get_description() -> String:
	"""Return item description for UI"""
	var item_data = ItemDatabase.ITEM_DATA.get(weapon_type, {})
	if item_data.has("description"):
		return item_data.description
	
	# Descripciones por defecto según tipo de arma
	var descriptions = {
		3: "Pistola básica. Buena precisión y cadencia.",
		4: "Escopeta de alto daño a corta distancia.",
		5: "Subfusil de alta cadencia de fuego.",
		7: "Portal Gun - Crea portales para teletransportarte.",
		20: "Vampire Rifle - Roba vida al impactar."
	}
	return descriptions.get(weapon_type, "Arma para recoger")

func can_pickup() -> bool:
	"""Check if player can pickup this weapon"""
	if not player_in_range:
		return false
	
	var player = player_in_range
	if not player.has_node("WeaponManager"):
		return false
	
	var weapon_manager = player.weapon_manager
	var has_empty_slot = false
	
	# Verificar si hay espacio en armas
	for i in range(weapon_manager.weapon_slots.size()):
		if weapon_manager.weapon_slots[i] == null or weapon_manager.weapon_slots[i] == -1:
			has_empty_slot = true
			break
	
	# Verificar inventario
	if player.has_node("InventoryManager"):
		var inventory_manager = player.inventory_manager
		var empty_inventory_slot = inventory_manager.find_empty_slot()
		return has_empty_slot and empty_inventory_slot != -1
	
	return has_empty_slot
