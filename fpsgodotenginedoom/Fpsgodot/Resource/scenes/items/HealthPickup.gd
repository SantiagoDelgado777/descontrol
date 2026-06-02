extends Area3D
class_name HealthPickup

@export var heal_amount: int = 25
@export var rotation_speed: float = 2.5
@export var bob_height: float = 0.4
@export var bob_speed: float = 3.5

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

var original_y: float
var time: float = 0.0
var player_in_range: Node = null

func _ready():
	add_to_group("PickupItem")
	add_to_group("HealthPickup")
	add_to_group("PickupItems")
	
	collision_layer = 2
	collision_mask = 1
	
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	original_y = global_position.y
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
	pass

func try_pickup(player):
	if not player_in_range or player_in_range != player:
		return false
	
	if player.has_method("get_health") and player.has_method("get_max_health"):
		var current_health = player.get_health()
		var max_health = player.get_max_health()
		
		if current_health < max_health:
			player.heal(heal_amount)
			pickup_success()
			return true
	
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
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.2, 0.2)
	material.emission_enabled = true
	material.emission = Color(0.5, 0.0, 0.0)
	material.emission_energy = 0.6
	
	if mesh_instance:
		mesh_instance.material_override = material

func get_heal_amount() -> int:
	return heal_amount

func get_item_name() -> String:
	return "Poción de Salud"
