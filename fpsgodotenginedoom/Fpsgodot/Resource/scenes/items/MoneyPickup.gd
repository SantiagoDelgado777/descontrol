extends Area3D
class_name MoneyPickup

@export var money_amount: int = 10
@export var rotation_speed: float = 4.0
@export var bob_height: float = 0.2
@export var bob_speed: float = 5.0

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

var original_y: float
var time: float = 0.0
var player_in_range: Node = null

func _ready():
	add_to_group("PickupItem")
	add_to_group("MoneyPickup")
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
	
	if player.has_method("add_money"):
		player.add_money(money_amount, "money_pickup")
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
	if mesh_instance:
		tween.tween_property(mesh_instance, "scale", Vector3.ZERO, 0.3)
		tween.parallel().tween_property(mesh_instance, "rotation", Vector3(0, TAU, 0), 0.3)
	
	var audio_player = get_node_or_null("AudioStreamPlayer3D")
	if audio_player:
		audio_player.play()

func setup_visuals():
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.8, 0.0)
	material.emission_enabled = true
	material.emission = Color(0.8, 0.6, 0.0)
	material.emission_energy = 0.8
	
	if mesh_instance:
		mesh_instance.material_override = material

func get_money_amount() -> int:
	return money_amount

func get_item_name() -> String:
	return "Dinero"
