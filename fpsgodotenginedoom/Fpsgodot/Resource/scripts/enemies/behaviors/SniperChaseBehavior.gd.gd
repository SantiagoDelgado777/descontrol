class_name SniperChaseBehavior
extends EnemyBehavior

var preferred_distance: float = 20.0
var aim_timer: float = 0.0
var is_aiming: bool = false
var aim_time: float = 1.5
var sniper: SniperEnemy
var frames_without_vision: int = 0
const VISION_TOLERANCE_FRAMES: int = 30

func initialize(enemy_node):
	super.initialize(enemy_node)
	sniper = enemy_node as SniperEnemy

func enter() -> void:
	is_aiming = false
	aim_timer = 0.0
	frames_without_vision = 0

func update(delta: float) -> void:
	if not sniper or not sniper.target:
		enemy.change_behavior("patrol")
		return
	
	# 🔥 VERIFICAR LÍNEA DE VISIÓN
	var can_see = enemy.vision_component.can_see_target()
	
	if not can_see:
		frames_without_vision += 1
		print("🧱 [Sniper] ", enemy.name, " NO VE al target (pared bloquea) por ", frames_without_vision, " frames")
		
		if frames_without_vision >= VISION_TOLERANCE_FRAMES:
			print("🏁 [Sniper] ", enemy.name, " perdió visión por mucho tiempo, investigando...")
			enemy.change_behavior("investigate")
			return
		else:
			# Si no ve, dejar de apuntar y moverse hacia la última posición conocida
			is_aiming = false
			if enemy.movement_component:
				var last_pos = sniper.get_last_known_position()
				if last_pos != Vector3.ZERO:
					enemy.movement_component.move_towards(last_pos)
			return
	else:
		frames_without_vision = 0
	
	var distance = sniper.global_position.distance_to(sniper.target.global_position)
	
	if is_aiming:
		aim_timer += delta
		enemy.movement_component.stop()
		
		if sniper.target:
			var look_pos = Vector3(sniper.target.global_position.x, sniper.global_position.y, sniper.target.global_position.z)
			enemy.look_at(look_pos, Vector3.UP)
		
		if aim_timer >= aim_time:
			shoot(sniper.target)
			is_aiming = false
		return
	
	if distance < preferred_distance - 5.0:
		enemy.movement_component.move_away(sniper.target.global_position)
	elif distance > preferred_distance + 5.0:
		enemy.movement_component.move_towards(sniper.target.global_position)
	else:
		enemy.movement_component.stop()
		
		if enemy.vision_component and enemy.vision_component.can_see_target() and not is_aiming:
			is_aiming = true
			aim_timer = 0.0
			if enemy.animation_component:
				enemy.animation_component.update_animation("aim")
	
	if enemy.health_component.get_percentage() <= 0.25:
		enemy.change_behavior("flee")

func shoot(target: Node3D):
	if not target or not is_instance_valid(target):
		return
	
	if target.has_method("take_damage"):
		target.take_damage(enemy.enemy_stats.damage)
		
		if enemy.audio_component:
			enemy.audio_component.play_attack()
		
		if sniper:
			sniper.spawn_muzzle_flash()

func get_state_name() -> String:
	if is_aiming:
		return "aim"
	return "chase"
