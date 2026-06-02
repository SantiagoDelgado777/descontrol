extends RigidBody3D

signal exploded(position)
signal bounced()

var damage: int = 100
var splash_damage: int = 50
var explosion_radius: float = 6.0

var fuse_time: float = 2.5
var arm_time: float = 0.2
var max_bounces: int = 3
var bounce_factor: float = 0.6
var gravity: float = 15.0
var explosion_force: float = 30.0      # Empuje a ENEMIGOS (horizontal)
var upward_force: float = 15.0         # Empuje a ENEMIGOS (vertical)
var owner_node: Node

# 🔥 NUEVAS: EMPUJE AL JUGADOR
var player_force: float = 20.0         # Empuje horizontal al JUGADOR
var player_upward_force: float = 10.0  # Empuje vertical al JUGADOR

var detonate_on_collision: bool = true
var collision_detonation_delay: float = 0.1
var max_lifetime: float = 10.0

var bounce_sound: AudioStream = null
var explosion_sound: AudioStream = null
var bounce_effect_scene: PackedScene = null

var is_armed: bool = false
var bounce_count: int = 0
var is_exploding: bool = false
var has_collided: bool = false
var explosion_timer: SceneTreeTimer = null
var safety_timer: SceneTreeTimer = null

var headbob_manager: Node = null

@onready var audio_player: AudioStreamPlayer3D = $AudioStreamPlayer3D
var audio_manager: Node = null

func _ready():
	print("💥 [GRANADA] Creada en: ", global_position)
	
	body_entered.connect(_on_body_entered)
	
	collision_layer = 1
	collision_mask = 1
	
	contact_monitor = true
	max_contacts_reported = 4
	
	print("   ✅ Colisiones configuradas - contact_monitor: ", contact_monitor)
	
	audio_manager = get_node_or_null("/root/AudioManager")
	if not audio_manager:
		audio_manager = get_tree().get_first_node_in_group("audio_manager")
	
	if not audio_player:
		audio_player = AudioStreamPlayer3D.new()
		audio_player.name = "AudioStreamPlayer3D"
		add_child(audio_player)
	
	headbob_manager = get_node_or_null("/root/HeadBobManager")
	if not headbob_manager:
		var player = owner_node
		if not player:
			player = get_tree().get_first_node_in_group("player")
		if player and player.has_node("HeadBobManager"):
			headbob_manager = player.get_node("HeadBobManager")
		elif player and player.has_node("Head/HeadBobManager"):
			headbob_manager = player.get_node("Head/HeadBobManager")
	
	if headbob_manager:
		print("   ✅ HeadBobManager encontrado")
	else:
		print("   ⚠️ HeadBobManager NO encontrado")
	
	await get_tree().create_timer(arm_time).timeout
	is_armed = true
	print("   ✅ Granada armada")
	
	start_fuse_timer()
	start_safety_timer()

func set_owner_node(new_owner: Node) -> void:
	owner_node = new_owner
	print("👤 Dueño de la granada establecido: ", owner_node.name if owner_node else "null")

func start_fuse_timer():
	print("   ⏰ Iniciando temporizador de fusión: ", fuse_time, " segundos")
	explosion_timer = get_tree().create_timer(fuse_time)
	await explosion_timer.timeout
	
	if not is_exploding and not has_collided:
		print("   ⏰ [TEMPORIZADOR] Sin colisión en ", fuse_time, "s - Activando explosión por tiempo")
		explode()

func start_safety_timer():
	print("   🛡️ Iniciando temporizador de seguridad: ", max_lifetime, " segundos")
	safety_timer = get_tree().create_timer(max_lifetime)
	await safety_timer.timeout
	
	if not is_exploding:
		print("   ⚠️ [SEGURIDAD] Límite de tiempo alcanzado - Forzando explosión")
		explode()

func _integrate_forces(state):
	if gravity > 0:
		state.apply_central_force(Vector3(0, -gravity * state.step * mass, 0))

func _on_body_entered(body):
	print("💥 [COLISIÓN DETECTADA] Granada golpeó: ", body.name, " - Tipo: ", body.get_class())
	
	if not _should_detonate_on_collision(body):
		print("   ⏸️ Ignorando colisión (condiciones no cumplidas)")
		return
	
	print("   💥 [COLISIÓN] ¡DETONANDO POR COLISIÓN!")
	
	has_collided = true
	
	if detonate_on_collision:
		await get_tree().create_timer(collision_detonation_delay).timeout
		if not is_exploding:
			explode()
	else:
		if bounce_count < max_bounces:
			bounce_count += 1
			print("   🔄 Rebote #", bounce_count, " de ", max_bounces)
			bounced.emit()
			play_bounce_sound()
			spawn_bounce_effect()
			linear_velocity *= bounce_factor
		else:
			explode()

func _should_detonate_on_collision(body: Node) -> bool:
	if is_exploding:
		return false
	
	if not is_armed and body == owner_node:
		return false
	
	if detonate_on_collision:
		print("   🎯 ¡Colisión detectada con: ", body.name, " - Detonando!")
		return true
	
	return false

func explode():
	if is_exploding:
		return
	
	print("💥💥💥 [EXPLOSIÓN] Granada explota en: ", global_position)
	is_exploding = true
	
	if explosion_timer:
		explosion_timer.timeout.disconnect(explode)
	
	exploded.emit(global_position)
	
	play_explosion_sound()
	spawn_explosion_effect()
	show_nuke_effect()
	
	trigger_explosion_headbob()
	
	# ========== DAÑO Y EMPUJE A ENEMIGOS ==========
	var enemies = get_tree().get_nodes_in_group("Enemy")
	var hit_count = 0
	
	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue
		
		if enemy == owner_node:
			print("   🛡️ Saltando daño al dueño (granadero): ", enemy.name)
			continue
		
		var distance = global_position.distance_to(enemy.global_position)
		if distance <= explosion_radius:
			var damage_amount = calculate_damage(distance)
			
			if enemy.has_method("take_damage"):
				enemy.take_damage(damage_amount)
				hit_count += 1
				print("   🎯 Enemigo golpeado a ", distance, "m - Daño: ", damage_amount)
			
			# 🔥 EMPUJE A ENEMIGOS (usando explosion_force y upward_force)
			apply_violent_impulse(enemy, distance)
	
	print("   Total enemigos golpeados: ", hit_count)
	
	# ========== DAÑO Y EMPUJE AL JUGADOR ==========
	var player = get_tree().get_first_node_in_group("Player")
	if player and is_instance_valid(player):
		# Verificar si el dueño es el jugador (para evitar autodaño)
		var is_self_damage = (owner_node and owner_node.is_in_group("Player"))
		
		if is_self_damage:
			print("   ⚠️ El dueño es el jugador - Saltando autodaño")
		else:
			var distance = global_position.distance_to(player.global_position)
			if distance <= explosion_radius:
				var damage_amount = calculate_damage(distance)
				if player.has_method("take_damage"):
					player.take_damage(damage_amount)
					print("   ⚠️ Jugador golpeado a ", distance, "m - Daño: ", damage_amount)
				
				# 🔥🔥🔥 EMPUJE AL JUGADOR (usando player_force y player_upward_force)
				apply_player_impulse(player, distance)
	
	await get_tree().create_timer(1.0).timeout
	queue_free()

# 🔥 NUEVA FUNCIÓN: Empuje específico para el JUGADOR
func apply_player_impulse(player: CharacterBody3D, distance: float):
	"""Aplica impulso al jugador usando las fuerzas específicas para jugador"""
	
	# Calcular multiplicador basado en distancia (más cerca = más fuerza)
	var force_multiplier = 1.0 - (distance / explosion_radius)
	force_multiplier = clamp(force_multiplier, 0.3, 1.0)
	
	# Usar las fuerzas específicas para jugador
	var horizontal_force = player_force * 2.0 * force_multiplier
	var vertical_force = player_upward_force * 2.5 * force_multiplier
	
	# Dirección desde la explosión hacia el jugador
	var direction = (player.global_position - global_position).normalized()
	direction.y = 0  # Mantener horizontal para el empuje lateral
	
	# Aplicar impulso
	player.velocity.x += direction.x * horizontal_force
	player.velocity.z += direction.z * horizontal_force
	player.velocity.y += vertical_force
	
	print("💥 ¡JUGADOR empujado! Fuerza horizontal: ", horizontal_force, " | Vertical: ", vertical_force)
	print("   📍 Dirección: ", direction, " | Distancia: ", distance, "m")

func apply_violent_impulse(target: Node, distance: float):
	"""Aplica impulso a enemigos usando explosion_force y upward_force"""
	var force_multiplier = 1.0 - (distance / explosion_radius)
	force_multiplier = max(0.3, force_multiplier)
	
	var horizontal_force = explosion_force * 2.0 * force_multiplier
	var vertical_force = upward_force * 2.5 * force_multiplier
	
	var direction = (target.global_position - global_position).normalized()
	direction.y = 0
	
	var impulse = direction * horizontal_force + Vector3(0, vertical_force, 0)
	
	if target is CharacterBody3D:
		target.velocity += impulse
	elif target is RigidBody3D:
		target.apply_central_impulse(impulse)

func apply_violent_grenade_jump(player: CharacterBody3D, distance: float):
	"""Mantiene la función original para compatibilidad (ahora usa apply_player_impulse internamente)"""
	apply_player_impulse(player, distance)

func trigger_explosion_headbob():
	if not headbob_manager:
		print("   ⚠️ No se pudo activar headbob - HeadBobManager no disponible")
		return
	
	var distance_to_player = 0.0
	var player = get_tree().get_first_node_in_group("Player")
	if player and is_instance_valid(player):
		distance_to_player = global_position.distance_to(player.global_position)
	
	var intensity = 0.0
	if distance_to_player <= explosion_radius:
		intensity = 0.3 + (1.0 - (distance_to_player / explosion_radius)) * 0.5
		intensity = clamp(intensity, 0.3, 0.8)
	else:
		intensity = 0.25
	
	var duration = 0.2 + intensity * 0.3
	
	var kickback_dir = Vector3.ZERO
	if player and is_instance_valid(player):
		var direction_from_explosion = (player.global_position - global_position).normalized()
		kickback_dir = Vector3(
			direction_from_explosion.x * intensity * 1.5,
			-intensity * 0.8,
			-direction_from_explosion.z * intensity * 1.2
		)
	else:
		kickback_dir = Vector3(randf_range(-0.5, 0.5), -intensity * 0.8, -intensity * 1.5)
	
	print("   💥 Activando headbob por explosión - Intensidad: ", intensity, " Duración: ", duration)
	
	if headbob_manager.has_method("trigger_kick_headbob"):
		headbob_manager.trigger_kick_headbob(intensity, duration, kickback_dir)
	elif headbob_manager.has_method("trigger_action_headbob"):
		headbob_manager.trigger_action_headbob("explosion")
	else:
		print("   ⚠️ HeadBobManager no tiene métodos de headbob disponibles")

func show_nuke_effect():
	var player = get_tree().get_first_node_in_group("Player")
	if player and player.has_node("Head/Camera3D/Nuke"):
		var nuke_node = player.get_node("Head/Camera3D/Nuke")
		if nuke_node is TextureRect:
			nuke_node.show()
			nuke_node.modulate = Color(1, 1, 1, 1)
			
			var tween = create_tween()
			tween.tween_property(nuke_node, "modulate", Color(1, 1, 1, 0), 0.5)
			tween.tween_callback(nuke_node.hide)
			print("   ☢️ Efecto NUKE mostrado")
	else:
		create_fallback_nuke_effect()

func create_fallback_nuke_effect():
	var viewport = get_viewport()
	if not viewport:
		return
	
	var overlay = ColorRect.new()
	overlay.color = Color(1, 1, 1, 0)
	overlay.size = viewport.get_visible_rect().size
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.z_index = 100
	
	get_tree().root.add_child(overlay)
	
	var tween = create_tween()
	tween.tween_property(overlay, "color", Color(1, 1, 1, 0.9), 0.1)
	tween.tween_property(overlay, "color", Color(1, 1, 1, 0), 0.4)
	tween.tween_callback(overlay.queue_free)

func play_bounce_sound():
	if audio_manager and audio_manager.has_method("play_sound_at_position"):
		audio_manager.play_sound_at_position("bullet_impact", global_position, 5.0)
	elif bounce_sound and audio_player:
		audio_player.stream = bounce_sound
		audio_player.pitch_scale = randf_range(0.9, 1.1)
		audio_player.volume_db = 5.0
		audio_player.play()

func play_explosion_sound():
	if audio_manager and audio_manager.has_method("play_sound_at_position"):
		audio_manager.play_sound_at_position("explosion", global_position, 15.0)
	elif explosion_sound and audio_player:
		audio_player.stream = explosion_sound
		audio_player.pitch_scale = randf_range(0.9, 1.1)
		audio_player.volume_db = 15.0
		audio_player.play()

func spawn_explosion_effect():
	var explosion_light = OmniLight3D.new()
	explosion_light.omni_range = explosion_radius * 2.0
	explosion_light.light_color = Color(1, 0.5, 0)
	explosion_light.light_energy = 10.0
	
	get_tree().root.add_child(explosion_light)
	explosion_light.global_position = global_position
	
	var tween = create_tween()
	tween.tween_property(explosion_light, "light_energy", 0.0, 0.3)
	tween.tween_callback(explosion_light.queue_free)

func calculate_damage(distance: float) -> int:
	if distance <= explosion_radius * 0.3:
		return damage
	elif distance <= explosion_radius * 0.7:
		return int(damage * 0.7)
	else:
		return splash_damage

func set_sounds(bounce: AudioStream, explosion: AudioStream):
	bounce_sound = bounce
	explosion_sound = explosion

func set_bounce_effect(effect_scene: PackedScene):
	bounce_effect_scene = effect_scene

func setup(props: Dictionary):
	if props.has("damage"): 
		damage = props.damage
	if props.has("splash_damage"): 
		splash_damage = props.splash_damage
	if props.has("explosion_radius"): 
		explosion_radius = props.explosion_radius
	if props.has("fuse_time"): 
		fuse_time = props.fuse_time
	if props.has("arm_time"): 
		arm_time = props.arm_time
	if props.has("max_bounces"): 
		max_bounces = props.max_bounces
	if props.has("bounce_factor"): 
		bounce_factor = props.bounce_factor
	if props.has("gravity"): 
		gravity = props.gravity
	if props.has("owner"): 
		owner_node = props.owner
	if props.has("explosion_force"): 
		explosion_force = props.explosion_force
	if props.has("upward_force"): 
		upward_force = props.upward_force
	
	# 🔥 NUEVAS propiedades para empuje al jugador
	if props.has("player_force"): 
		player_force = props.player_force
	if props.has("player_upward_force"): 
		player_upward_force = props.player_upward_force
	
	if props.has("bounce_sound"): 
		bounce_sound = props.bounce_sound
	if props.has("explosion_sound"): 
		explosion_sound = props.explosion_sound
	if props.has("detonate_on_collision"): 
		detonate_on_collision = props.detonate_on_collision
	if props.has("max_lifetime"): 
		max_lifetime = props.max_lifetime
	if props.has("collision_detonation_delay"): 
		collision_detonation_delay = props.collision_detonation_delay

func set_detonation_mode(instant_detonation: bool):
	detonate_on_collision = instant_detonation
	print("   🔧 Modo de detonación: ", "Instantánea" if instant_detonation else "Retrasada")

func set_max_lifetime(seconds: float):
	max_lifetime = seconds
	print("   🔧 Límite de vida configurado: ", max_lifetime, " segundos")

func spawn_bounce_effect():
	if bounce_effect_scene:
		var effect = bounce_effect_scene.instantiate()
		get_tree().root.add_child(effect)
		effect.global_position = global_position
