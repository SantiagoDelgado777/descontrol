class_name HealBehavior
extends EnemyBehavior

var heal_amount: int = 20
var heal_target: BaseEnemy = null
var heal_progress: float = 0.0
var HEAL_TIME: float = 1.0
var is_self_heal: bool = false
var _audio_manager: Node = null
var _casting_ring: MeshInstance3D = null

func enter() -> void:
	heal_progress = 0.0
	_audio_manager = get_node("/root/AudioManager")
	
	if enemy.movement_component:
		enemy.movement_component.stop()
	
	if enemy.enemy_stats:
		heal_amount = enemy.enemy_stats.get_stat("heal_amount", 20)
	
	# Prioridad 1: Autocuración
	if enemy.get_health_percentage() <= 0.5:
		is_self_heal = true
		heal_target = null
		print("🏥 [HealBehavior] AUTOCURACIÓN (", round(enemy.get_health_percentage() * 100), "%)")
	
	# Prioridad 2: Curar aliado desde meta
	elif enemy.has_meta("heal_target"):
		heal_target = enemy.get_meta("heal_target")
		if heal_target and is_instance_valid(heal_target):
			is_self_heal = false
			print("🏥 [HealBehavior] CURANDO ALIADO: ", heal_target.name)
		else:
			enemy.remove_meta("heal_target")
			enemy.change_behavior("chase")
			return
	
	# Prioridad 3: Buscar aliado herido
	else:
		is_self_heal = false
		heal_target = _find_injured_ally()
		if not heal_target:
			enemy.change_behavior("chase")
			return
		print("🏥 [HealBehavior] CURANDO ALIADO (búsqueda): ", heal_target.name)
	
	_create_casting_ring()
	_play_cast_sound()

func update(delta: float) -> void:
	heal_progress += delta
	
	# Actualizar anillo de casting (pulsación)
	if _casting_ring and is_instance_valid(_casting_ring):
		var scale_val = 0.8 + (heal_progress / HEAL_TIME) * 0.7
		_casting_ring.scale = Vector3(scale_val, scale_val, scale_val)
	
	# Si es autocuración, solo esperar
	if is_self_heal:
		if heal_progress >= HEAL_TIME:
			_perform_self_heal()
			_cleanup()
			enemy.change_behavior("chase")
		return
	
	# Si es curación de aliado, verificar distancia
	if not heal_target or not is_instance_valid(heal_target):
		_cleanup()
		enemy.change_behavior("chase")
		return
	
	# Verificar si sigue herido
	if heal_target.has_method("get_health_percentage"):
		if heal_target.get_health_percentage() >= 0.9:
			print("🏥 [HealBehavior] ", heal_target.name, " ya está curado")
			_cleanup()
			enemy.change_behavior("chase")
			return
	
	var distance = enemy.global_position.distance_to(heal_target.global_position)
	var heal_range = enemy.enemy_stats.get_stat("heal_range", 10.0)
	
	# Si está lejos, moverse hacia el objetivo
	if distance > heal_range:
		if enemy.movement_component:
			enemy.movement_component.move_towards(heal_target.global_position)
		return
	
	# Si está cerca y terminó el casting, curar
	if heal_progress >= HEAL_TIME:
		_perform_ally_heal()
		_cleanup()
		enemy.change_behavior("chase")

func _perform_self_heal() -> void:
	if enemy and enemy.has_method("heal"):
		var old_health = enemy.get_health()
		enemy.heal(heal_amount)
		print("🏥 [HealBehavior] ✅ SE CURÓ! +", heal_amount, " HP (", old_health, " → ", enemy.get_health(), ")")
		
		_play_heal_sound(enemy.global_position, true)
		_spawn_heal_effect(enemy.global_position, true)
		_spawn_heal_particles(enemy.global_position)
		_apply_heal_flash(enemy, true)

func _perform_ally_heal() -> void:
	if heal_target and is_instance_valid(heal_target) and heal_target.has_method("heal"):
		var old_health = heal_target.get_health() if heal_target.has_method("get_health") else 0
		heal_target.heal(heal_amount)
		print("🏥 [HealBehavior] ✅ CURÓ A ", heal_target.name, "! +", heal_amount, " HP")
		
		_play_heal_sound(heal_target.global_position, false)
		_play_healed_sound(heal_target.global_position)
		_spawn_heal_effect(heal_target.global_position, false)
		_spawn_heal_particles(heal_target.global_position)
		_apply_heal_flash(heal_target, false)

func _find_injured_ally() -> BaseEnemy:
	var allies = get_tree().get_nodes_in_group("Enemy")
	var heal_range = enemy.enemy_stats.get_stat("heal_range", 10.0)
	var most_injured: BaseEnemy = null
	var lowest_health: float = 1.0
	
	for ally in allies:
		if ally == enemy or not is_instance_valid(ally):
			continue
		
		if ally.has_method("get_enemy_type"):
			var ally_type = ally.get_enemy_type()
			if ally_type == "civil":
				continue
		
		if ally.has_method("get_health_percentage") and ally.has_method("is_alive") and ally.is_alive():
			var health_percent = ally.get_health_percentage()
			var distance = enemy.global_position.distance_to(ally.global_position)
			
			if health_percent < 0.7 and distance <= heal_range:
				if health_percent < lowest_health:
					lowest_health = health_percent
					most_injured = ally
					print("🏥 [HealBehavior] Aliado herido: ", ally.name, " (", round(health_percent * 100), "%) a ", round(distance), "m")
	
	return most_injured

func _create_casting_ring() -> void:
	_casting_ring = MeshInstance3D.new()
	_casting_ring.name = "CastingRing"
	
	var cylinder_mesh = CylinderMesh.new()
	cylinder_mesh.top_radius = 1.2
	cylinder_mesh.bottom_radius = 1.2
	cylinder_mesh.height = 0.05
	_casting_ring.mesh = cylinder_mesh
	
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.2, 0.5, 1.0, 0.7)  # AZUL
	material.emission = Color(0.0, 0.3, 0.8)
	material.emission_energy_multiplier = 2.0
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_casting_ring.material_override = material
	
	_casting_ring.position = Vector3(0, 0.05, 0)
	_casting_ring.scale = Vector3(0.8, 0.8, 0.8)
	enemy.add_child(_casting_ring)

func _play_cast_sound() -> void:
	if _audio_manager:
		_audio_manager.play_sound_3d("medic_cast", enemy.global_position, 0.0, 0.9)

func _play_heal_sound(position: Vector3, is_self: bool = false) -> void:
	if _audio_manager:
		var pitch = 1.0 if is_self else 0.95
		_audio_manager.play_sound_3d("medic_heal", position, 0.0, pitch)

func _play_healed_sound(position: Vector3) -> void:
	if _audio_manager:
		_audio_manager.play_sound_3d("medic_healed", position, 0.0, 1.1)

func _spawn_heal_particles(position: Vector3) -> void:
	var particle_pool = enemy.get_node("/root/ParticlePool")
	if particle_pool and particle_pool.has_method("spawn"):
		particle_pool.spawn("spark", position)
		particle_pool.spawn("spark", position + Vector3(0, 0.5, 0))

func _spawn_heal_effect(position: Vector3, is_self: bool = false) -> void:
	var heal_text = Label3D.new()
	if is_self:
		heal_text.text = "🩺 +%d ❤️" % heal_amount
		heal_text.modulate = Color(0.3, 1.0, 0.3)
	else:
		heal_text.text = "+%d ❤️" % heal_amount
		heal_text.modulate = Color.GREEN
	heal_text.font_size = 24
	heal_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	heal_text.outline_modulate = Color.BLACK
	heal_text.outline_size = 4
	heal_text.global_position = position + Vector3(0, 1.8, 0)
	enemy.get_parent().add_child(heal_text)
	var tween = enemy.create_tween()
	tween.set_parallel(true)
	tween.tween_property(heal_text, "position:y", heal_text.position.y + 1.5, 1.0)
	tween.tween_property(heal_text, "modulate:a", 0.0, 1.0)
	tween.tween_callback(heal_text.queue_free)

func _apply_heal_flash(target: BaseEnemy, is_self: bool = false) -> void:
	var sprite: Node = null
	
	if target.has_method("get_node") and target.has_node("AnimatedSprite3D"):
		sprite = target.get_node("AnimatedSprite3D")
	elif target.has_method("get_node") and target.has_node("Sprite3D"):
		sprite = target.get_node("Sprite3D")
	
	if sprite and sprite.has_method("get_modulate"):
		var original_modulate = sprite.modulate
		sprite.modulate = Color(0.2, 1.0, 0.2)
		var timer = Timer.new()
		timer.wait_time = 0.3
		timer.one_shot = true
		timer.timeout.connect(func():
			if is_instance_valid(sprite):
				sprite.modulate = original_modulate
			timer.queue_free()
		)
		target.add_child(timer)
		timer.start()

func _cleanup() -> void:
	if _casting_ring and is_instance_valid(_casting_ring):
		_casting_ring.queue_free()
		_casting_ring = null

func exit() -> void:
	_cleanup()
	print("🏥 [HealBehavior] Saliendo del estado heal")

func get_state_name() -> String:
	return "heal"
