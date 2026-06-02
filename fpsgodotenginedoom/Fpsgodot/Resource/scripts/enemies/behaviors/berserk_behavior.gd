class_name BerserkBehavior
extends EnemyBehavior

var berserk_timer: float = 0.0
var berserk_duration: float = 10.0
var original_speed: float = 0.0
var original_damage: int = 0
var original_cooldown: float = 0.0

func enter() -> void:
	berserk_timer = 0.0
	
	# Guardar valores originales
	original_speed = enemy.movement_component.speed
	original_damage = enemy.enemy_stats.damage
	original_cooldown = enemy.enemy_stats.attack_cooldown
	
	# Aplicar buffs berserk
	var speed_mult = enemy.enemy_stats.get_stat("berserk_speed_multiplier", 1.75)
	var damage_mult = enemy.enemy_stats.get_stat("berserk_damage_multiplier", 1.75)
	var cooldown_div = enemy.enemy_stats.get_stat("berserk_attack_speed_multiplier", 1.5)
	
	enemy.movement_component.set_speed(original_speed * speed_mult)
	enemy.enemy_stats.damage = int(original_damage * damage_mult)
	enemy.enemy_stats.attack_cooldown = original_cooldown / cooldown_div
	
	# Efecto visual
	if enemy.animation_component and enemy.animation_component.animated_sprite:
		enemy.animation_component.animated_sprite.modulate = Color.RED
	
	# Sonido
	if enemy.audio_component:
		enemy.audio_component.play_attack()

func update(delta: float) -> void:
	berserk_timer += delta
	
	var target = enemy.vision_component.get_target()
	if not target:
		_deactivate_berserk()
		enemy.change_behavior("patrol")
		return
	
	# Movimiento agresivo
	var direction = (target.global_position - enemy.global_position).normalized()
	direction.y = 0
	enemy.movement_component.move_towards(target.global_position)
	
	# Rotar
	if direction.length() > 0:
		var target_rotation = atan2(direction.x, direction.z)
		enemy.rotation.y = target_rotation
	
	# Atacar si está en rango
	var distance = enemy.global_position.distance_to(target.global_position)
	if distance <= enemy.enemy_stats.attack_range:
		var attack_behavior = enemy.behaviors.get("attack")
		if attack_behavior:
			attack_behavior.perform_attack(target)
	
	# Fin del berserk
	if berserk_timer >= berserk_duration:
		_deactivate_berserk()
		enemy.change_behavior("chase")

func _deactivate_berserk() -> void:
	enemy.movement_component.set_speed(original_speed)
	enemy.enemy_stats.damage = original_damage
	enemy.enemy_stats.attack_cooldown = original_cooldown
	
	if enemy.animation_component and enemy.animation_component.animated_sprite:
		enemy.animation_component.animated_sprite.modulate = Color.WHITE

func get_state_name() -> String:
	return "berserk"
