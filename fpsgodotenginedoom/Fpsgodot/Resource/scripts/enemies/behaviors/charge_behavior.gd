class_name ChargeBehavior
extends EnemyBehavior

var charge_timer: float = 0.0
var charge_duration: float = 1.5
var charge_target: Vector3 = Vector3.ZERO
var original_speed: float = 0.0
var charge_damage: int = 40
var charge_speed_multiplier: float = 2.5
var has_impacted_player: bool = false
var _enemies_hit: Array = []
var _has_played_charge_sound: bool = false
var _has_played_start_sound: bool = false
var audio_manager: Node = null

func enter() -> void:
	print("🔥🔥🔥 [ChargeBehavior] ENTER EJECUTADO para: ", enemy.name)
	
	charge_timer = 0.0
	has_impacted_player = false
	_enemies_hit.clear()
	_has_played_charge_sound = false
	_has_played_start_sound = false
	
	audio_manager = get_node("/root/AudioManager")
	if not audio_manager:
		audio_manager = get_tree().get_first_node_in_group("AudioManager")
	
	if not enemy.enemy_stats:
		print("   ❌ ERROR: enemy_stats es null!")
		return
	
	charge_damage = enemy.enemy_stats.get_stat("charge_damage", 40)
	charge_speed_multiplier = enemy.enemy_stats.get_stat("charge_speed_multiplier", 2.5)
	
	print("   - Daño de carga: ", charge_damage)
	print("   - Multiplicador velocidad: ", charge_speed_multiplier)
	
	if charge_speed_multiplier <= 0:
		charge_speed_multiplier = 2.5
		print("   - ⚠️ Multiplicador inválido, usando default: ", charge_speed_multiplier)
	
	if enemy.movement_component:
		original_speed = enemy.movement_component.speed
		enemy.movement_component.set_speed(original_speed * charge_speed_multiplier)
		print("   - Velocidad original: ", original_speed)
		print("   - Nueva velocidad: ", enemy.movement_component.speed)
	else:
		print("   - ❌ No hay movement_component!")
		return
	
	var target = enemy.vision_component.get_target()
	if target and is_instance_valid(target):
		charge_target = target.global_position
		print("   - Target: ", target.name)
		print("   - Posición target: ", charge_target)
	else:
		print("   - ❌ No hay target!")
		return
	
	# 🎵 SONIDO DE CARGA (cuando empieza a preparar el ataque)
	_play_charge_sound()
	
	_spawn_charge_effect()
	
	if enemy.animation_component:
		enemy.animation_component.update_animation("charge")

func update(delta: float) -> void:
	if enemy.has_method("is_affected_by_combat") and enemy.is_affected_by_combat():
		_end_charge()
		return
	
	charge_timer += delta
	
	# 🎵 SONIDO DE INICIO DE RECORRIDO (cuando empieza a moverse, después de 0.2 segundos)
	if not _has_played_start_sound and charge_timer >= 0.2:
		_has_played_start_sound = true
		_play_start_charge_sound()
	
	var target = enemy.vision_component.get_target()
	if target and is_instance_valid(target):
		charge_target = target.global_position
	
	var direction = (charge_target - enemy.global_position).normalized()
	direction.y = 0
	enemy.movement_component.move_towards(charge_target)
	
	if direction.length() > 0:
		var target_rotation = atan2(direction.x, direction.z)
		enemy.rotation.y = target_rotation
	
	# VERIFICAR IMPACTO CON JUGADOR
	if not has_impacted_player and target and is_instance_valid(target):
		var distance = enemy.global_position.distance_to(target.global_position)
		if distance < 2.5:
			has_impacted_player = true
			print("💥 [Charge] IMPACTO CON JUGADOR! Distancia: ", distance)
			
			# 🎵 SONIDO DE IMPACTO CON JUGADOR
			_play_impact_sound(target.global_position)
			
			if target.has_method("take_damage"):
				target.take_damage(charge_damage)
				_spawn_impact_effect(target.global_position)
				print("   ✅ Daño aplicado al jugador: ", charge_damage)
				
				_apply_knockback_to_target(target, 25.0, 12.0)
	
	_check_and_knockback_enemies()
	
	if charge_timer >= charge_duration:
		_end_charge()

func _check_and_knockback_enemies() -> void:
	var all_enemies = get_tree().get_nodes_in_group("Enemy")
	var charge_position = enemy.global_position
	var knockback_radius = 3.5
	
	for other_enemy in all_enemies:
		if other_enemy == enemy:
			continue
		
		if not is_instance_valid(other_enemy):
			continue
		
		if other_enemy in _enemies_hit:
			continue
		
		if other_enemy.has_method("is_dead") and other_enemy.is_dead():
			continue
		
		var distance = charge_position.distance_to(other_enemy.global_position)
		if distance <= knockback_radius:
			_enemies_hit.append(other_enemy)
			print("🐂 [Charge] TORO ARRASA A: ", other_enemy.name)
			
			# 🎵 SONIDO DE IMPACTO CON ENEMIGO
			_play_impact_sound(other_enemy.global_position)
			
			var enemy_damage = charge_damage / 2
			if other_enemy.has_method("take_damage"):
				other_enemy.take_damage(enemy_damage)
			
			_apply_knockback_to_target(other_enemy, 20.0, 10.0)
			_spawn_impact_effect(other_enemy.global_position)

func _apply_knockback_to_target(target: Node, force_horizontal: float, force_vertical: float) -> void:
	if not target or not is_instance_valid(target):
		return
	
	var direction = (target.global_position - enemy.global_position).normalized()
	direction.y = 0.3
	
	if target.has_method("get_combat_effect_component"):
		var effect_component = target.get_combat_effect_component()
		if effect_component and effect_component.has_method("apply_effect"):
			var knockback_params = {
				"duration": 0.8,
				"force": force_horizontal,
				"source": enemy,
				"launch_height": force_vertical / 5.0
			}
			effect_component.apply_effect(CombatEffectComponent.EffectType.LAUNCH, knockback_params)
			return
	
	if target is CharacterBody3D:
		var impulse = direction * force_horizontal
		impulse.y = force_vertical
		target.velocity = impulse

func _play_charge_sound() -> void:
	if not audio_manager:
		return
	
	# Sonido de carga (preparando el ataque)
	if audio_manager.has_method("play_sound"):
		audio_manager.play_sound("melee_heavy", -2.0)
		print("🎵 [Charge] Sonido de CARGA")
	
	# También podemos usar un sonido de "gruñido" o "rugido"
	if enemy.audio_component and enemy.audio_component.has_method("play_charge"):
		enemy.audio_component.play_charge()

func _play_start_charge_sound() -> void:
	if not audio_manager:
		return
	
	# Sonido de inicio de carrera (zarpazo/sprint)
	if audio_manager.has_method("play_sound"):
		audio_manager.play_sound("dash", -3.0)
		print("🎵 [Charge] Sonido de INICIO DE CARRERA")

func _play_impact_sound(position: Vector3) -> void:
	if not audio_manager:
		return
	
	# Sonido de impacto violento
	if audio_manager.has_method("play_sound_at_position"):
		audio_manager.play_sound_at_position("explosion", position, 5.0)
		print("🎵 [Charge] Sonido de IMPACTO")
	elif audio_manager.has_method("play_sound"):
		audio_manager.play_sound("explosion", 5.0)

func _end_charge() -> void:
	if enemy.movement_component:
		enemy.movement_component.set_speed(original_speed)
	
	print("🐂 [Charge] CARGA FINALIZADA - Enemigos golpeados: ", _enemies_hit.size())
	
	if enemy.has_meta("previous_behavior"):
		var previous = enemy.get_meta("previous_behavior")
		enemy.change_behavior(previous)
	else:
		enemy.change_behavior("chase")

func _spawn_charge_effect() -> void:
	var dust = CPUParticles3D.new()
	dust.emitting = true
	dust.amount = 30
	dust.lifetime = 0.5
	dust.one_shot = true
	dust.position = Vector3(0, 0.5, -1.5)
	enemy.add_child(dust)
	
	var tween = enemy.create_tween()
	tween.tween_callback(dust.queue_free).set_delay(0.5)

func _spawn_impact_effect(position: Vector3) -> void:
	var impact = OmniLight3D.new()
	impact.light_color = Color(1, 0.3, 0)
	impact.omni_range = 6.0
	impact.light_energy = 4.0
	impact.global_position = position
	
	enemy.get_parent().add_child(impact)
	
	var tween = enemy.create_tween()
	tween.tween_property(impact, "light_energy", 0.0, 0.4)
	tween.tween_callback(impact.queue_free).set_delay(0.4)

func get_state_name() -> String:
	return "charge"
