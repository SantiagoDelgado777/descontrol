class_name AimBehavior
extends EnemyBehavior

var aim_timer: float = 0.0
var aim_time: float = 1.5

func enter() -> void:
	aim_timer = 0.0
	aim_time = enemy.enemy_stats.get_stat("aim_time", 1.5)
	enemy.movement_component.stop()
	
	if enemy.animation_component:
		enemy.animation_component.update_animation("aim")

func update(delta: float) -> void:
	if not enemy:
		return
	
	aim_timer += delta
	
	var target = enemy.vision_component.get_target()
	if not target or not is_instance_valid(target):
		enemy.change_behavior("chase")
		return
	
	# Apuntar al jugador
	var direction = (target.global_position - enemy.global_position).normalized()
	if direction.length() > 0:
		var target_rotation = atan2(direction.x, direction.z)
		enemy.rotation.y = target_rotation
	
	# Verificar línea de visión
	if not enemy.vision_component.has_line_of_sight():
		enemy.change_behavior("chase")
		return
	
	if aim_timer >= aim_time:
		_shoot(target)

func _shoot(target: Node3D) -> void:
	if target.has_method("take_damage"):
		var damage = enemy.enemy_stats.damage
		target.take_damage(damage)
		
		if enemy.audio_component:
			enemy.audio_component.play_attack()
		
		_spawn_muzzle_flash()
	
	enemy.change_behavior("chase")

func _spawn_muzzle_flash() -> void:
	var flash = OmniLight3D.new()
	flash.light_color = Color(1, 0.8, 0.3)
	flash.omni_range = 3.0
	flash.light_energy = 2.0
	flash.position = Vector3(0, 1, -1)
	enemy.add_child(flash)
	
	var tween = enemy.create_tween()
	tween.tween_property(flash, "light_energy", 0.0, 0.1)
	tween.tween_callback(flash.queue_free)

func get_state_name() -> String:
	return "aim"
