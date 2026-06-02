extends CharacterBody3D

signal turret_destroyed
signal enemy_hit(damage: int)
signal enemy_died()
signal target_health_changed(current_health: int, max_health: int)
signal target_destroyed
signal experience_gained(amount: int)

var max_health: int = 1
var health: int = max_health
var damage: int = 0
var fire_rate: float = 1.2
var attack_range: float = 20.0
var is_active: bool = true
var current_target = null
var shoot_cooldown: float = 0.0
var is_dead: bool = false

var enemy_type: String = "turret"
var display_name: String = "Torreta"
var experience_value: int = 25

var detection_timer: float = 0.0
var rotation_speed: float = 2.0

@onready var turret_head = $TurretHead
@onready var muzzle = $TurretHead/Muzzle
@onready var detection_area = $DetectionArea
@onready var base_mesh = $TurretBase

func _ready():
	add_to_group("Enemy")
	add_to_group("Targetable")
	add_to_group("turret")
	add_to_group("Destructible")
	
	max_health = health
	display_name = "Torreta " + str(randi() % 100)
	
	if detection_area:
		detection_area.body_entered.connect(_on_detection_area_body_entered)
		detection_area.body_exited.connect(_on_detection_area_body_exited)
	else:
		_create_detection_area()
	
	if not has_node("CollisionShape3D"):
		_create_collision_shape()

func _create_detection_area():
	detection_area = Area3D.new()
	detection_area.name = "DetectionArea"
	add_child(detection_area)
	detection_area.owner = self
	
	var collision_shape = CollisionShape3D.new()
	var shape = SphereShape3D.new()
	shape.radius = attack_range
	collision_shape.shape = shape
	detection_area.add_child(collision_shape)
	
	detection_area.collision_layer = 32
	detection_area.collision_mask = 4
	
	detection_area.body_entered.connect(_on_detection_area_body_entered)
	detection_area.body_exited.connect(_on_detection_area_body_exited)

func _create_collision_shape():
	var collision_shape = CollisionShape3D.new()
	collision_shape.name = "CollisionShape3D"
	
	var shape = CylinderShape3D.new()
	shape.height = 2.0
	shape.radius = 0.8
	collision_shape.shape = shape
	
	add_child(collision_shape)

func setup(params: Dictionary):
	if "health" in params: 
		health = params["health"]
		max_health = health
	if "damage" in params: damage = params["damage"]
	if "fire_rate" in params: 
		fire_rate = params["fire_rate"]
		if fire_rate <= 0: fire_rate = 1.0
	if "range" in params: attack_range = params["range"]
	if "name" in params: display_name = params["name"]

func _process(delta):
	if not is_active or is_dead:
		return
	
	if shoot_cooldown > 0:
		shoot_cooldown -= delta
	
	_update_targeting(delta)
	
	if current_target and is_instance_valid(current_target):
		_follow_target(delta)
		
		if shoot_cooldown <= 0 and _can_see_target():
			_shoot()
			shoot_cooldown = 1.0 / fire_rate
	elif current_target and not is_instance_valid(current_target):
		current_target = null

func _update_targeting(delta):
	if not current_target:
		_find_player_in_range()
	
	detection_timer += delta
	if detection_timer >= 0.5:
		detection_timer = 0.0
		if not current_target:
			_find_player_in_range()

func _find_player_in_range():
	if detection_area:
		var bodies = detection_area.get_overlapping_bodies()
		for body in bodies:
			if body.is_in_group("Player") and is_instance_valid(body):
				current_target = body
				
				if body.has_method("_on_targetable_entered"):
					body._on_targetable_entered(self)
				break

func _follow_target(delta):
	if not current_target or not is_instance_valid(current_target):
		return
	
	var target_pos = current_target.global_position
	var look_pos = Vector3(target_pos.x, turret_head.global_position.y, target_pos.z)
	
	var current_rotation = turret_head.global_transform.basis.get_euler()
	var target_direction = (look_pos - turret_head.global_position).normalized()
	var target_rotation = Basis.looking_at(target_direction, Vector3.UP).get_euler()
	
	var new_rotation = Vector3(
		lerp_angle(current_rotation.x, target_rotation.x, delta * rotation_speed),
		lerp_angle(current_rotation.y, target_rotation.y, delta * rotation_speed),
		lerp_angle(current_rotation.z, target_rotation.z, delta * rotation_speed)
	)
	
	turret_head.global_rotation = new_rotation

func _can_see_target() -> bool:
	if not current_target:
		return false
	
	var distance = global_position.distance_to(current_target.global_position)
	if distance > attack_range:
		return false
	
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(
		muzzle.global_position,
		current_target.global_position + Vector3(0, 1, 0),
		4
	)
	query.exclude = [self]
	
	var result = space_state.intersect_ray(query)
	return result and result.collider == current_target

func _shoot():
	if not current_target or not is_instance_valid(current_target):
		return
	
	_muzzle_flash()
	
	if current_target.has_method("take_damage"):
		current_target.take_damage(damage)
		emit_signal("enemy_hit", damage)
	
	_play_shoot_sound()

func take_damage(dmg: int):
	if is_dead or not is_active:
		return
	
	health -= dmg
	
	emit_signal("enemy_hit", dmg)
	if has_signal("target_health_changed"):
		emit_signal("target_health_changed", health, max_health)
	
	_show_damage_feedback(dmg)
	
	_notify_player_targeted()
	
	if health <= 0:
		_destroy()
	else:
		if not current_target:
			_find_player_in_range()

func _notify_player_targeted():
	var players = get_tree().get_nodes_in_group("Player")
	var closest_player = null
	var closest_distance = INF
	
	for player in players:
		if is_instance_valid(player):
			var distance = global_position.distance_to(player.global_position)
			if distance < closest_distance and distance < attack_range * 1.5:
				closest_distance = distance
				closest_player = player
	
	if closest_player and closest_player.has_method("_on_targetable_entered"):
		closest_player._on_targetable_entered(self)

func _show_damage_feedback(damage_amount: int):
	var damage_text = Label3D.new()
	damage_text.text = "-" + str(damage_amount)
	damage_text.font_size = 24
	damage_text.modulate = Color.RED
	damage_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	damage_text.outline_size = 4
	damage_text.outline_modulate = Color.BLACK
	
	add_child(damage_text)
	damage_text.global_position = global_position + Vector3(0, 2, 0)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(damage_text, "position:y", damage_text.position.y + 1.5, 1.0)
	tween.tween_property(damage_text, "modulate:a", 0.0, 1.0)
	tween.tween_callback(damage_text.queue_free)
	
	var hit_light = OmniLight3D.new()
	hit_light.light_color = Color(1.0, 0.3, 0.3)
	hit_light.omni_range = 3.0
	hit_light.light_energy = 5.0
	
	add_child(hit_light)
	hit_light.global_position = global_position + Vector3(0, 1, 0)
	
	var light_tween = create_tween()
	light_tween.tween_property(hit_light, "light_energy", 0.0, 0.3)
	light_tween.tween_callback(hit_light.queue_free)
	
	_play_hit_sound()

func _destroy():
	if is_dead:
		return
	
	is_active = false
	is_dead = true
	
	emit_signal("enemy_died")
	if has_signal("target_destroyed"):
		emit_signal("target_destroyed")
	emit_signal("turret_destroyed", self)
	
	emit_signal("experience_gained", experience_value)
	
	var explosion = preload("res://Resource/scenes/infiernolaboral/explosion.tscn").instantiate()
	get_parent().add_child(explosion)
	explosion.global_position = global_position
	
	if has_node("CollisionShape3D"):
		$CollisionShape3D.disabled = true
	
	if detection_area:
		detection_area.monitoring = false
	
	if base_mesh:
		base_mesh.hide()
	if turret_head:
		turret_head.hide()
	
	await get_tree().create_timer(2.0).timeout
	queue_free()

func _on_detection_area_body_entered(body):
	if not is_active or is_dead:
		return
	
	if body.is_in_group("Player"):
		current_target = body
		
		if body.has_method("_on_targetable_entered"):
			body._on_targetable_entered(self)

func _on_detection_area_body_exited(body):
	if body == current_target:
		current_target = null
		
		if body.has_method("_on_targetable_exited"):
			body._on_targetable_exited(self)

func _muzzle_flash():
	var muzzle_light = OmniLight3D.new()
	muzzle_light.light_color = Color(1.0, 0.8, 0.3)
	muzzle_light.omni_range = 4.0
	muzzle_light.light_energy = 8.0
	
	add_child(muzzle_light)
	muzzle_light.global_position = muzzle.global_position
	
	var tween = create_tween()
	tween.tween_property(muzzle_light, "light_energy", 0.0, 0.1)
	tween.tween_callback(muzzle_light.queue_free)

func _play_shoot_sound():
	var sound = preload("res://Resource/assets/Sounds/Weapons/fxesplosion.mp3")
	if sound:
		var audio = AudioStreamPlayer3D.new()
		get_parent().add_child(audio)
		audio.stream = sound
		audio.global_position = global_position
		audio.volume_db = -5.0
		audio.play()
		audio.finished.connect(audio.queue_free)

func _play_hit_sound():
	var hit_sound_paths = [
		"res://Resource/assets/Sounds/FX/metal_hit.mp3",
		"res://Resource/assets/Sounds/FX/metal_impact.wav",
		"res://Resource/assets/Sounds/FX/explosion_small.mp3"
	]
	
	for path in hit_sound_paths:
		if ResourceLoader.exists(path):
			var sound = load(path)
			if sound:
				var audio = AudioStreamPlayer3D.new()
				get_parent().add_child(audio)
				audio.stream = sound
				audio.global_position = global_position
				audio.volume_db = -15.0
				audio.play()
				audio.finished.connect(audio.queue_free)
				break

func get_target_info() -> Dictionary:
	return {
		"name": display_name,
		"health": health,
		"max_health": max_health,
		"object": self,
		"type": "turret",
		"position": global_position,
		"is_alive": is_alive()
	}

func get_current_health() -> int:
	return health

func get_max_health() -> int:
	return max_health

func get_display_name() -> String:
	return display_name

func is_targetable_now() -> bool:
	return is_active and not is_dead and health > 0

func is_alive() -> bool:
	return not is_dead and health > 0

func get_enemy_type() -> String:
	return "turret"

func get_health() -> int:
	return health

func get_health_percentage() -> float:
	return float(health) / float(max_health) if max_health > 0 else 0.0

func debug_info():
	print("=== 🎯 INFO TORRETA '" + display_name + "' ===")
	print("   Salud: " + str(health) + "/" + str(max_health))
	print("   Activa: " + str(is_active))
	print("   Target actual: " + (current_target.name if current_target else "Ninguno"))
	print("   Posición: " + str(global_position))
	print("   En grupos: Enemy=" + str(is_in_group("Enemy")) + 
		  ", Targetable=" + str(is_in_group("Targetable")))
	print("================================")

func quick_setup():
	health = 1
	max_health = 1
	damage = 1
	fire_rate = 1.0
	attack_range = 25.0
	display_name = "Torreta de Prueba"

func _input(event):
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_F2:
			debug_info()
		elif event.keycode == KEY_F3:
			take_damage(20)
		elif event.keycode == KEY_F4:
			quick_setup()

func get_enemy_name() -> String:
	return "Torreta"
