extends EnemyBehavior
class_name PlaceTurretBehavior

var turret_scene = preload("res://Resource/scenes/infiernolaboral/auto_turret.tscn")
var placement_position: Vector3 = Vector3.ZERO
var placement_attempts: int = 0

func enter() -> void:
	print("📍📍📍 [PLACE] INICIANDO COLOCACIÓN DE TORRETA")
	
	if not enemy or not is_instance_valid(enemy):
		print("❌ [PLACE] Enemy inválido")
		enemy.change_behavior("chase")
		return
	
	# Detener movimiento
	if enemy.movement_component:
		enemy.movement_component.stop()
	
	# Buscar posición
	placement_position = _find_valid_position()
	
	if placement_position == Vector3.ZERO:
		print("❌ [PLACE] No se encontró posición válida")
		enemy.change_behavior("chase")
		return
	
	print("✅ [PLACE] Posición encontrada: ", placement_position)
	
	# Efecto visual de preparación
	_show_preparation_effect()
	
	# Pequeña pausa para el efecto
	await get_tree().create_timer(0.3).timeout
	
	# Colocar torreta
	_place_turret()

func _find_valid_position() -> Vector3:
	if not enemy:
		return Vector3.ZERO
	
	var space_state = enemy.get_world_3d().direct_space_state
	
	# Posiciones alrededor del técnico (círculo completo)
	var angles = [0, 45, 90, 135, 180, 225, 270, 315, 30, 60, 120, 150, 210, 240, 300, 330]
	var distances = [2.5, 3.0, 3.5]
	
	# Mezclar para variedad
	angles.shuffle()
	
	for distance in distances:
		for angle_deg in angles:
			var angle_rad = deg_to_rad(angle_deg)
			var offset = Vector3(cos(angle_rad) * distance, 0, sin(angle_rad) * distance)
			var check_pos = enemy.global_position + offset
			
			# Raycast para encontrar suelo
			var query = PhysicsRayQueryParameters3D.create(
				check_pos + Vector3(0, 3, 0),
				check_pos + Vector3(0, -5, 0),
				1 | 2
			)
			query.exclude = [enemy]
			var result = space_state.intersect_ray(query)
			
			if result and result.position:
				var ground_y = result.position.y
				
				# Verificar que no esté en el aire
				if ground_y > -10 and ground_y < 100:
					var final_pos = Vector3(check_pos.x, ground_y + 0.2, check_pos.z)
					
					# Verificar que no haya torreta cerca
					var too_close = false
					if enemy.has_meta("active_turrets"):
						var turrets = enemy.get_meta("active_turrets")
						for turret in turrets:
							if is_instance_valid(turret):
								if final_pos.distance_to(turret.global_position) < 2.0:
									too_close = true
									break
					
					# Verificar que no esté demasiado cerca del jugador
					if enemy.target and is_instance_valid(enemy.target):
						if final_pos.distance_to(enemy.target.global_position) < 3.0:
							too_close = true
					
					if not too_close:
						print("✅ [PLACE] Posición válida: distancia=", distance, " ángulo=", angle_deg)
						return final_pos
	
	print("⚠️ [PLACE] No se encontró posición, usando posición detrás del técnico")
	# Fallback: posición detrás del técnico
	var behind = enemy.global_position - enemy.global_transform.basis.z * 2.5
	var query_behind = PhysicsRayQueryParameters3D.create(
		behind + Vector3(0, 3, 0),
		behind + Vector3(0, -5, 0),
		1 | 2
	)
	var result_behind = space_state.intersect_ray(query_behind)
	if result_behind:
		return Vector3(behind.x, result_behind.position.y + 0.2, behind.z)
	
	return Vector3.ZERO

func _place_turret():
	print("🔫 [PLACE] Instanciando torreta...")
	
	if not turret_scene:
		print("❌ [PLACE] Escena de torreta no cargada")
		enemy.change_behavior("chase")
		return
	
	# Obtener nodo padre válido
	var parent_node = get_tree().current_scene
	if not parent_node:
		parent_node = get_tree().root
	
	# Instanciar
	var turret = turret_scene.instantiate()
	
	if not turret:
		print("❌ [PLACE] No se pudo instanciar")
		enemy.change_behavior("chase")
		return
	
	# Añadir al árbol
	parent_node.add_child(turret)
	turret.global_position = placement_position
	
	# Esperar un frame
	await get_tree().process_frame
	
	# Configurar
	if turret.has_method("setup"):
		turret.setup({
			"health": 80,
			"damage": 15,
			"range": 20.0,
			"fire_rate": 1.2,
			"owner": enemy
		})
	
	# Conectar señal
	if turret.has_signal("turret_destroyed"):
		turret.turret_destroyed.connect(_on_turret_destroyed.bind(turret))
	
	# Registrar en el técnico
	if enemy.has_method("add_active_turret"):
		enemy.add_active_turret(turret)
	
	# También guardar en meta
	if not enemy.has_meta("active_turrets"):
		enemy.set_meta("active_turrets", [])
	var turrets = enemy.get_meta("active_turrets")
	turrets.append(turret)
	enemy.set_meta("active_turrets", turrets)
	
	print("✅✅✅ [PLACE] ¡TORRETA COLOCADA EXITOSAMENTE!")
	
	# Efecto de spawn
	_spawn_effect(placement_position)
	
	# Sonido
	if enemy.audio_component:
		enemy.audio_component.play_attack()
	
	# Esperar antes de volver a chase
	await get_tree().create_timer(0.5).timeout
	
	if enemy and not enemy.is_dead() and is_instance_valid(enemy):
		print("🔄 [PLACE] Volviendo a CHASE")
		enemy.change_behavior("chase")

func _show_preparation_effect():
	var parent = get_tree().current_scene
	if not parent:
		return
	
	# Luz de preparación
	var prep_light = OmniLight3D.new()
	prep_light.light_color = Color(1.0, 0.5, 0.0)
	prep_light.omni_range = 2.0
	prep_light.light_energy = 2.0
	parent.add_child(prep_light)
	prep_light.global_position = enemy.global_position + Vector3(0, 1.5, 0)
	
	var tween = prep_light.create_tween()
	tween.tween_property(prep_light, "light_energy", 0.0, 0.3)
	tween.tween_callback(prep_light.queue_free)

func _spawn_effect(position: Vector3):
	var parent = get_tree().current_scene
	if not parent:
		return
	
	# Luz de spawn
	var light = OmniLight3D.new()
	light.light_color = Color(0.3, 0.3, 1.0)
	light.omni_range = 4.0
	light.light_energy = 5.0
	parent.add_child(light)
	light.global_position = position + Vector3(0, 1.0, 0)
	
	var tween = light.create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.5)
	tween.tween_callback(light.queue_free)

func _on_turret_destroyed(turret):
	print("📢 [PLACE] Torreta destruida notificada")
	if enemy and enemy.has_method("remove_active_turret"):
		enemy.remove_active_turret(turret)

func exit() -> void:
	print("🚪 [PLACE] Saliendo del estado")

func get_state_name() -> String:
	return "placing_turret"
