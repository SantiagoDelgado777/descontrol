class_name StealthBehavior
extends EnemyBehavior

var stealth_timer: float = 0.0
var stealth_duration: float = 4.0
var original_modulate: Color = Color.WHITE
var original_speed: float = 0.0

func enter() -> void:
	stealth_timer = 0.0
	stealth_duration = enemy.enemy_stats.get_stat("camouflage_duration", 4.0)
	
	# Guardar valores originales
	if enemy.animation_component and enemy.animation_component.animated_sprite:
		original_modulate = enemy.animation_component.animated_sprite.modulate
		enemy.animation_component.animated_sprite.modulate = Color(0.3, 0.3, 0.3, 0.5)
	
	original_speed = enemy.movement_component.speed
	enemy.movement_component.set_speed(original_speed * 0.7)
	
	if enemy.animation_component:
		enemy.animation_component.update_animation("stealth")

func update(delta: float) -> void:
	stealth_timer += delta
	
	var target = enemy.vision_component.get_target()
	if not target:
		_deactivate_stealth()
		enemy.change_behavior("patrol")
		return
	
	# Movimiento sigiloso
	var direction = (target.global_position - enemy.global_position).normalized()
	direction.y = 0
	enemy.movement_component.move_towards(target.global_position)
	
	# Rotar
	if direction.length() > 0:
		var target_rotation = atan2(direction.x, direction.z)
		enemy.rotation.y = target_rotation
	
	# Verificar backstab
	var distance = enemy.global_position.distance_to(target.global_position)
	if distance < 5.0 and _is_behind_target(target):
		_perform_backstab(target)
		return
	
	# Fin del sigilo
	if stealth_timer >= stealth_duration:
		_deactivate_stealth()
		enemy.change_behavior("chase")

func _is_behind_target(target: Node3D) -> bool:
	var to_target = (target.global_position - enemy.global_position).normalized()
	var target_forward = -target.global_transform.basis.z
	var angle = rad_to_deg(to_target.angle_to(target_forward))
	return abs(angle) < 45.0

func _perform_backstab(target: Node3D) -> void:
	var backstab_multiplier = enemy.enemy_stats.get_stat("backstab_multiplier", 2.5)
	var final_damage = int(enemy.enemy_stats.damage * backstab_multiplier)
	
	if target.has_method("take_damage"):
		target.take_damage(final_damage)
		
		# Efecto visual
		var effect = Label3D.new()
		effect.text = "⚡ BACKSTAB! ⚡"
		effect.font_size = 32
		effect.modulate = Color(1, 0.5, 0)
		effect.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		effect.position = Vector3(0, 2, 0)
		enemy.add_child(effect)
		
		var tween = enemy.create_tween()
		tween.tween_property(effect, "position:y", effect.position.y + 1.0, 0.8)
		tween.tween_property(effect, "modulate:a", 0.0, 0.8)
		tween.tween_callback(effect.queue_free)
	
	_deactivate_stealth()
	enemy.change_behavior("attack")

func _deactivate_stealth() -> void:
	if enemy.animation_component and enemy.animation_component.animated_sprite:
		enemy.animation_component.animated_sprite.modulate = original_modulate
	
	enemy.movement_component.set_speed(original_speed)

func get_state_name() -> String:
	return "stealth"
