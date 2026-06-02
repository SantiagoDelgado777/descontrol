extends CharacterBody3D

signal turret_destroyed
signal enemy_hit(damage: int)
signal enemy_died()
signal target_health_changed(current_health: int, max_health: int)
signal target_destroyed
signal experience_gained(amount: int)

var max_health: int = 80
var health: int = max_health
var damage: int = 15
var fire_rate: float = 1.2
var attack_range: float = 20.0
var is_active: bool = true
var current_target = null
var shoot_cooldown: float = 0.0
var is_dead: bool = false

var enemy_type: String = "turret_ally"
var display_name: String = "Torreta Aliada"
var experience_value: int = 25
var owner_player: Node = null

var detection_timer: float = 0.0
var rotation_speed: float = 3.0

@onready var turret_head = $TurretHead
@onready var muzzle = $TurretHead/Muzzle
@onready var detection_area = $DetectionArea
@onready var base_mesh = $TurretBase

func _ready():
	add_to_group("Ally")
	add_to_group("Targetable")
	add_to_group("TurretAlly")
	add_to_group("Destructible")
	
	max_health = health
	display_name = "Torreta #" + str(randi() % 1000)
	
	if detection_area:
		detection_area.collision_mask = 1 | 2 | 4 | 8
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
	
	var collision_shape = CollisionShape3D.new()
	var shape = SphereShape3D.new()
	shape.radius = attack_range
	collision_shape.shape = shape
	detection_area.add_child(collision_shape)
	
	detection_area.collision_mask = 1 | 2 | 4 | 8
	detection_area.body_entered.connect(_on_detection_area_body_entered)
	detection_area.body_exited.connect(_on_detection_area_body_exited)

func _create_collision_shape():
	var collision_shape = CollisionShape3D.new()
	var shape = CylinderShape3D.new()
	shape.height = 1.8
	shape.radius = 0.6
	collision_shape.shape = shape
	add_child(collision_shape)

func setup(params: Dictionary):
	if "health" in params:
		health = params["health"]
		max_health = health
	if "damage" in params:
		damage = params["damage"]
	if "fire_rate" in params:
		fire_rate = params["fire_rate"]
	if "range" in params:
		attack_range = params["range"]
		if detection_area and detection_area.get_child(0) is CollisionShape3D:
			var shape = detection_area.get_child(0).shape
			if shape is SphereShape3D:
				shape.radius = attack_range
	if "owner" in params:
		owner_player = params["owner"]
	if "name" in params:
		display_name = params["name"]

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
		_find_enemy_in_range()
	
	detection_timer += delta
	if detection_timer >= 0.5:
		detection_timer = 0.0
		if not current_target:
			_find_enemy_in_range()

func _find_enemy_in_range():
	if not detection_area:
		return
	
	var bodies = detection_area.get_overlapping_bodies()
	
	for body in bodies:
		if not is_instance_valid(body):
			continue
		
		if body == self:
			continue
		
		if body.is_in_group("TurretAlly") or body.is_in_group("Ally"):
			continue
		
		if body.is_in_group("Player"):
			continue
		
		var is_enemy = (body.is_in_group("Enemy") or 
					   body.is_in_group("Enemigo") or
					   body.is_in_group("enemies") or
					   body.has_method("take_damage"))
		
		if is_enemy:
			var is_alive = true
			if body.has_method("is_alive"):
				is_alive = body.is_alive()
			elif body.has_method("is_dead"):
				is_alive = not body.is_dead()
			
			if is_alive:
				current_target = body
				return

func _follow_target(delta):
	if not current_target or not is_instance_valid(current_target):
		return
	
	var target_pos = current_target.global_position
	var look_pos = Vector3(target_pos.x, turret_head.global_position.y, target_pos.z)
	
	var target_direction = (look_pos - turret_head.global_position).normalized()
	var target_rotation = Basis.looking_at(target_direction, Vector3.UP).get_euler()
	
	turret_head.global_rotation = turret_head.global_rotation.lerp(target_rotation, delta * rotation_speed)

func _can_see_target() -> bool:
	if not current_target:
		return false
	
	var distance = global_position.distance_to(current_target.global_position)
	if distance > attack_range:
		return false
	
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(
		muzzle.global_position,
		current_target.global_position + Vector3(0, 0.5, 0),
		0xFFFFFFFF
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
		
		if owner_player and current_target.has_method("is_alive") and not current_target.is_alive():
			if owner_player.has_method("add_experience"):
				owner_player.add_experience(experience_value)
	
	_play_shoot_sound()

func take_damage(dmg: int):
	if is_dead or not is_active:
		return
	
	health -= dmg
	
	emit_signal("enemy_hit", dmg)
	_show_damage_feedback(dmg)
	
	if health <= 0:
		_destroy()

func _show_damage_feedback(damage_amount: int):
	var damage_text = Label3D.new()
	damage_text.text = "-" + str(damage_amount)
	damage_text.font_size = 24
	damage_text.modulate = Color.RED
	damage_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(damage_text)
	damage_text.global_position = global_position + Vector3(0, 2, 0)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(damage_text, "position:y", damage_text.position.y + 1.5, 1.0)
	tween.tween_property(damage_text, "modulate:a", 0.0, 1.0)
	tween.tween_callback(damage_text.queue_free)

func _destroy():
	if is_dead:
		return
	
	is_active = false
	is_dead = true
	
	emit_signal("enemy_died")
	emit_signal("turret_destroyed", self)
	
	var explosion = load("res://Resource/scenes/infiernolaboral/explosion.tscn")
	if explosion:
		var exp = explosion.instantiate()
		get_parent().add_child(exp)
		exp.global_position = global_position
	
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
	
	if body == self:
		return
	
	if body.is_in_group("TurretAlly") or body.is_in_group("Ally"):
		return
	
	if body.is_in_group("Player"):
		return
	
	var is_enemy = (body.is_in_group("Enemy") or 
				   body.is_in_group("Enemigo") or
				   body.has_method("take_damage"))
	
	if is_instance_valid(body) and is_enemy and not current_target:
		var is_alive = true
		if body.has_method("is_alive"):
			is_alive = body.is_alive()
		
		if is_alive:
			current_target = body

func _on_detection_area_body_exited(body):
	if body == current_target:
		current_target = null

func _muzzle_flash():
	var muzzle_light = OmniLight3D.new()
	muzzle_light.light_color = Color(1.0, 0.8, 0.3)
	muzzle_light.omni_range = 3.0
	muzzle_light.light_energy = 5.0
	add_child(muzzle_light)
	muzzle_light.global_position = muzzle.global_position
	
	var tween = create_tween()
	tween.tween_property(muzzle_light, "light_energy", 0.0, 0.1)
	tween.tween_callback(muzzle_light.queue_free)

func _play_shoot_sound():
	var audio = AudioStreamPlayer3D.new()
	var sound = load("res://Resource/assets/Sounds/FX/shotgun_shot.wav")
	if sound:
		audio.stream = sound
		audio.volume_db = -10.0
		get_parent().add_child(audio)
		audio.global_position = global_position
		audio.play()
		audio.finished.connect(audio.queue_free)

func get_target_info() -> Dictionary:
	return {
		"name": display_name,
		"health": health,
		"max_health": max_health,
		"object": self,
		"type": "turret_ally",
		"position": global_position,
		"is_alive": is_alive()
	}

func is_alive() -> bool:
	return not is_dead and health > 0

func get_health() -> int:
	return health

func get_health_percentage() -> float:
	return float(health) / float(max_health) if max_health > 0 else 0.0
