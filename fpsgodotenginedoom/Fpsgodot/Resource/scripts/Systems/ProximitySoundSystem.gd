# res://Resource/scripts/Systems/ProximitySoundSystem.gd
extends Node3D
class_name ProximitySoundSystem

@export var detection_radius: float = 8.0
@export var sound_update_interval: float = 0.5

var player: Node3D
var current_nearest_item: Node = null
var update_timer: float = 0.0
var is_playing: bool = false

func _ready():
	# Esperar un frame para que el Player esté listo
	await get_tree().process_frame
	player = get_tree().get_first_node_in_group("Player")
	if not player:
		print("⚠️ ProximitySoundSystem: Player no encontrado")
	else:
		print("✅ ProximitySoundSystem inicializado")

func _process(delta: float):
	if not player:
		return
	
	update_timer += delta
	if update_timer >= sound_update_interval:
		update_timer = 0.0
		check_proximity_sounds()

func check_proximity_sounds():
	var nearest_item = find_nearest_pickup()
	
	if nearest_item != current_nearest_item:
		current_nearest_item = nearest_item
		
		if current_nearest_item:
			start_proximity_sound(current_nearest_item)
		else:
			stop_proximity_sound()

func find_nearest_pickup() -> Node:
	var nearest = null
	var nearest_distance = detection_radius + 1
	
	var pickups = get_tree().get_nodes_in_group("PickupItem")
	for pickup in pickups:
		if not is_instance_valid(pickup):
			continue
		
		var distance = player.global_position.distance_to(pickup.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = pickup
	
	if nearest_distance <= detection_radius:
		return nearest
	return null

func start_proximity_sound(item: Node):
	if not AudioManager:
		return
	
	var distance = player.global_position.distance_to(item.global_position)
	var volume = calculate_volume_by_distance(distance)
	
	var sound_name = "item_hum"
	if item.has_method("get_proximity_sound"):
		var custom_sound = item.get_proximity_sound()
		if custom_sound and custom_sound is String:
			sound_name = custom_sound
	
	if not is_playing:
		AudioManager.play_sound(sound_name, volume)
		is_playing = true
		
		await get_tree().create_timer(2.0).timeout
		is_playing = false

func calculate_volume_by_distance(distance: float) -> float:
	var normalized = clamp(distance / detection_radius, 0.0, 1.0)
	var volume = -5.0 + (normalized * -20.0)
	return volume

func stop_proximity_sound():
	is_playing = false
