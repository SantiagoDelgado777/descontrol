extends Area3D
class_name AmmoPickup

@export var ammo_amount: int = 30
@export var rotation_speed: float = 3.0
@export var bob_height: float = 0.3
@export var bob_speed: float = 4.0
@export var weapon_type: int = -1

@onready var animated_sprite: AnimatedSprite3D = $AnimatedSprite3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

var original_y: float
var time: float = 0.0
var player_in_range: Node = null

func _ready():
	add_to_group("PickupItem")
	add_to_group("AmmoPickup")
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
	
	if player.has_method("add_ammo"):
		var final_amount = ammo_amount
		var final_weapon_type = weapon_type
		
		# CASO 1: La munición tiene tipo específico (ej: granada tipo 11)
		if final_weapon_type != -1:
			print("📦 Recogiendo munición específica tipo ", final_weapon_type)
			player.add_ammo(final_amount, final_weapon_type)
			play_pickup_sound()
			pickup_success()
			return true
		
		# CASO 2: Munición genérica
		var current_weapon = player.get_current_weapon() if player.has_method("get_current_weapon") else {}
		var current_weapon_type = current_weapon.get("weapon_type", -1)
		
		# Si el arma actual son las manos, buscar primera arma equipada
		if current_weapon_type == -1 or current_weapon_type == 6:
			if player.has_method("get_first_equipped_weapon"):
				current_weapon_type = player.get_first_equipped_weapon()
				print("   → Manos equipadas, redirigiendo a arma: ", current_weapon_type)
		
		if current_weapon_type != -1 and current_weapon_type != 6:
			final_weapon_type = current_weapon_type
			if player.has_method("get_pickup_amount_for_weapon"):
				final_amount = player.get_pickup_amount_for_weapon(current_weapon_type)
		
		if final_amount <= 0:
			final_amount = 30
		
		if final_weapon_type == -1:
			print("   ⚠️ No hay arma para recibir munición genérica")
			return false
		
		player.add_ammo(final_amount, final_weapon_type)
		play_pickup_sound()
		pickup_success()
		return true
	
	return false

func play_pickup_sound():
	if not AudioManager:
		return
	
	var sound_name = ""
	
	match weapon_type:
		3:
			sound_name = "consumable_ammo"
		4:
			sound_name = "consumable_ammo"
		5:
			sound_name = "consumable_ammo"
		10:
			sound_name = "consumable_ammo"
		11:
			sound_name = "consumable_ammo"
		12:
			sound_name = "upgrade_apply"
		_:
			sound_name = "item_pickup"
	
	if weapon_type == 11:
		AudioManager.play_sound_3d("grenade_explosion", global_position, -5.0, 0.8)
	else:
		AudioManager.play_sound_at_position(sound_name, global_position, -5.0)

func pickup_success():
	collision_shape.disabled = true
	play_pickup_effects()
	await get_tree().create_timer(0.5).timeout
	queue_free()

func play_pickup_effects():
	var tween = create_tween()
	tween.tween_property(animated_sprite, "scale", Vector3.ZERO, 0.3)

func setup_visuals():
	setup_visuals_for_type(weapon_type)

func setup_visuals_for_type(type_id: int):
	if not animated_sprite:
		return
	
	var animation_name = ""
	
	match type_id:
		3:
			animation_name = "pistol_ammo"
		4:
			animation_name = "shotgun_ammo"
		5:
			animation_name = "smg_ammo"
		10:
			animation_name = "sniper_ammo"
		11:
			animation_name = "grenade_ammo"
		12:
			animation_name = "turret_ammo"
		_:
			animation_name = "generic_ammo"
	
	if animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation(animation_name):
		animated_sprite.play(animation_name)
	else:
		if animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation("generic_ammo"):
			animated_sprite.play("generic_ammo")
		else:
			animated_sprite.play()

func get_ammo_amount() -> int:
	return ammo_amount

func get_item_name() -> String:
	match weapon_type:
		3:
			return "Munición de Pistola"
		4:
			return "Munición de Escopeta"
		5:
			return "Munición de Subfusil"
		10:
			return "Munición de Francotirador"
		11:
			return "Granada"
		12:
			return "Carga de Torreta"
		_:
			return "Munición"
