extends BaseEnemy
class_name TankEnemy

var charge_cooldown_timer: float = 0.0

func _ready():
	enemy_type = "tank"
	super._ready()
	
	if movement_component:
		movement_component.gravity = 30.0
		print("🏃 [Tank] Velocidad inicial: ", movement_component.speed)

func setup_components():
	super.setup_components()
	
	if health_component and enemy_stats:
		var reduction = enemy_stats.get_stat("damage_reduction", 0.3)
		health_component.damage_reduction = reduction
		print("🛡️ [Tank] Reducción de daño: ", reduction * 100, "%")

func _physics_process(delta):
	if _is_dead:
		return
	
	if charge_cooldown_timer > 0:
		charge_cooldown_timer -= delta
	
	super._physics_process(delta)
	
	if not _is_dead and current_behavior and current_behavior.get_state_name() == "chase":
		var player = target
		if player and is_instance_valid(player):
			var distance = global_position.distance_to(player.global_position)
			
			if distance >= 2.5 and distance <= 15.0 and charge_cooldown_timer <= 0:
				if vision_component and vision_component.can_see_target():
					charge_cooldown_timer = enemy_stats.get_stat("charge_cooldown", 10.0)
					print("🐂 [Tank] ¡ACTIVANDO CARGA! Distancia: ", distance)
					change_behavior("charge")

func get_enemy_name() -> String:
	return "Tanque"
