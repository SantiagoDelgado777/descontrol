extends BaseEnemy
class_name BerserkerEnemy

var is_berserk: bool = false
var berserk_threshold: float = 0.3

func _ready():
	enemy_type = "berserker"
	super._ready()

func setup_components() -> void:
	super.setup_components()
	if enemy_stats:
		berserk_threshold = enemy_stats.get_stat("berserk_threshold", 0.3)

func setup_behaviors() -> void:
	super.setup_behaviors()

func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	
	# Usar el método existente en BaseEnemy en lugar de acceder directamente al componente
	var health_percent = get_health_percentage()
	
	if not is_berserk and health_percent <= berserk_threshold:
		_activar_berserker()
		return
	
	super._physics_process(delta)
	
	if current_behavior and current_behavior.get_state_name() == "chase":
		var jugador = target
		if jugador and is_instance_valid(jugador):
			var direccion = (jugador.global_position - global_position).normalized()
			direccion.y = 0
			
			if direccion.length() > 0:
				var rotacion_objetivo = atan2(direccion.x, direccion.z)
				rotation.y = rotacion_objetivo
			
			var distancia = global_position.distance_to(jugador.global_position)
			if distancia <= enemy_stats.attack_range:
				change_behavior("attack")
			
			# Usar get_health_percentage() aquí también
			if get_health_percentage() <= 0.15:
				change_behavior("flee")

func _activar_berserker() -> void:
	is_berserk = true
	change_behavior("berserk")

func get_enemy_type() -> String:
	return "berserker"
