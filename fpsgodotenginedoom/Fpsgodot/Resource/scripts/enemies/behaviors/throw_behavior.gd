class_name ThrowBehavior
extends EnemyBehavior

var grenade_scene = preload("res://Resource/scenes/projectiles/QuakeGrenade.tscn")
var gravity_scale: float = 1.0

var grenade_damage: int = 10
var grenade_splash_damage: int = 50
var grenade_explosion_radius: float = 6.0
var grenade_explosion_force: float = 30.0
var grenade_upward_force: float = 15.0
var grenade_fuse_time: float = 2.5
var grenade_arm_time: float = 0.2
var grenade_max_bounces: int = 3
var grenade_bounce_factor: float = 0.6
var grenade_gravity: float = 15.0
var launch_speed: float = 20.0

func enter() -> void:
	enemy.movement_component.stop()
	_throw_grenade()

func update(delta: float) -> void:
	pass

func _throw_grenade() -> void:
	var target = enemy.vision_component.get_target()
	if not target:
		enemy.change_behavior("chase")
		return
	
	if not grenade_scene:
		print("❌ [Throw] Escena de granada no encontrada")
		enemy.change_behavior("chase")
		return
	
	var grenade = grenade_scene.instantiate()
	
	# 🔥 CRÍTICO: Usar el padre correcto (la escena principal)
	get_tree().current_scene.add_child(grenade)
	
	# 🔥🔥🔥 POSICIÓN CORREGIDA - DELANTE DEL ENEMIGO (NO DENTRO DE ÉL)
	var direction_to_target = (target.global_position - enemy.global_position).normalized()
	var spawn_offset = direction_to_target * 2.5  # 2.5 metros adelante
	var throw_position = enemy.global_position + spawn_offset + Vector3(0, 1.2, 0)
	
	# 🔥 VERIFICAR QUE NO NAZCA DENTRO DE UNA PARED
	var space_state = enemy.get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.new()
	query.from = enemy.global_position
	query.to = throw_position
	query.collision_mask = 1  # Capa de paredes
	
	var result = space_state.intersect_ray(query)
	if result:
		# Si hay una pared, ajustar hacia arriba
		throw_position = enemy.global_position + Vector3(0, 2.5, 0)
		print("⚠️ [Throw] Ajustando posición de spawn por obstáculo")
	
	grenade.global_position = throw_position
	
	# 🔥 CONFIGURAR EL DUEÑO (para que la granada sepa quién la lanzó)
	if grenade.has_method("set_owner_node"):
		grenade.set_owner_node(enemy)
	
	var target_position = _predict_target_position(target)
	
	print("💥 [GRANADA] Creada en: ", throw_position)
	print("   🎯 Objetivo en: ", target_position)
	print("   👤 Dueño: ", enemy.name)
	print("   📏 Distancia al dueño: ", enemy.global_position.distance_to(throw_position))
	
	_setup_grenade(grenade)
	_direct_throw(grenade, target_position)
	
	# 🔥 OPCIONAL: REACTIVAR COLISIONES CON EL DUEÑO DESPUÉS DE 0.5 SEGUNDOS
	_reactivate_owner_collision(grenade, enemy)
	
	if enemy.audio_component:
		enemy.audio_component.play_attack()
	
	await get_tree().create_timer(0.5).timeout
	if not enemy.is_dead():
		enemy.change_behavior("chase")

func _predict_target_position(target: Node3D) -> Vector3:
	var target_pos = target.global_position + Vector3(0, 0.8, 0)
	
	var target_velocity = Vector3.ZERO
	if target.has_method("get_velocity"):
		target_velocity = target.get_velocity()
	
	var distance = enemy.global_position.distance_to(target_pos)
	var flight_time = distance / launch_speed
	
	var predicted_pos = target_pos + target_velocity * flight_time
	
	return predicted_pos

func _setup_grenade(grenade: Node) -> void:
	# Configurar todas las propiedades
	grenade.set("damage", grenade_damage)
	grenade.set("splash_damage", grenade_splash_damage)
	grenade.set("explosion_radius", grenade_explosion_radius)
	grenade.set("explosion_force", grenade_explosion_force)
	grenade.set("upward_force", grenade_upward_force)
	grenade.set("fuse_time", grenade_fuse_time)
	grenade.set("arm_time", grenade_arm_time)
	grenade.set("max_bounces", grenade_max_bounces)
	grenade.set("bounce_factor", grenade_bounce_factor)
	grenade.set("gravity", grenade_gravity)
	
	if grenade.has_method("setup"):
		grenade.setup({
			"damage": grenade_damage,
			"splash_damage": grenade_splash_damage,
			"explosion_radius": grenade_explosion_radius,
			"explosion_force": grenade_explosion_force,
			"upward_force": grenade_upward_force,
			"fuse_time": grenade_fuse_time,
			"arm_time": grenade_arm_time,
			"max_bounces": grenade_max_bounces,
			"bounce_factor": grenade_bounce_factor,
			"gravity": grenade_gravity,
			"owner": enemy
		})

func _direct_throw(grenade: RigidBody3D, target_position: Vector3) -> void:
	var launch_position = grenade.global_position
	var to_target = target_position - launch_position
	
	var horizontal_distance = Vector3(to_target.x, 0, to_target.z).length()
	var vertical_distance = to_target.y
	var gravity = 9.8 * grenade_gravity / 10.0
	
	var angle = _calculate_optimal_angle(horizontal_distance, vertical_distance, launch_speed, gravity)
	
	if angle == null:
		angle = deg_to_rad(35.0)
	
	var horizontal_velocity = launch_speed * cos(angle)
	var vertical_velocity = launch_speed * sin(angle)
	
	var horizontal_direction = Vector3(to_target.x, 0, to_target.z).normalized()
	if horizontal_direction.length() < 0.1:
		horizontal_direction = Vector3.FORWARD
	
	var launch_velocity = horizontal_direction * horizontal_velocity
	launch_velocity.y = vertical_velocity
	
	grenade.linear_velocity = launch_velocity
	grenade.angular_velocity = Vector3(randf_range(-2, 2), randf_range(-2, 2), randf_range(-2, 2))
	
	print("💣 [Throw] Granada lanzada!")
	print("   📐 Ángulo: ", rad_to_deg(angle), "°")
	print("   🚀 Velocidad: ", launch_velocity)
	print("   🎯 Distancia horizontal: ", horizontal_distance, " | Vertical: ", vertical_distance)

func _calculate_optimal_angle(distance: float, height: float, speed: float, gravity: float):
	if distance == 0:
		return deg_to_rad(45.0)
	
	var a = gravity * distance * distance
	var b = 2 * height * speed * speed
	var c = speed * speed * speed * speed
	
	var term = c - gravity * (a + b)
	
	if term < 0:
		return null
	
	var sqrt_term = sqrt(term)
	var angle1 = atan((speed * speed + sqrt_term) / (gravity * distance))
	var angle2 = atan((speed * speed - sqrt_term) / (gravity * distance))
	
	return min(angle1, angle2)
# 🔥 NUEVO MÉTODO: Reactivar colisiones con el dueño después de un tiempo
func _reactivate_owner_collision(grenade: Node, owner: Node) -> void:
	"""Reactivar colisiones con el dueño después de 0.5 segundos"""
	var timer = Timer.new()
	timer.wait_time = 0.5
	timer.one_shot = true
	grenade.add_child(timer)
	timer.timeout.connect(func():
		if is_instance_valid(grenade):
			print("🔓 [Throw] Granada ahora puede dañar al dueño (si aplica)")
		timer.queue_free()
	)
	timer.start()

func get_state_name() -> String:
	return "throw"
