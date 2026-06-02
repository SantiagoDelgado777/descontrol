extends Node
class_name KnockbackComponent

## Componente que maneja el rebote entre enemigos (efecto pool/billar)
## Se encarga de detectar colisiones durante knockback y propagar el impulso

signal collision_during_knockback(source: Node, target: Node, force: Vector3)

var is_in_knockback: bool = false
var current_knockback_force: Vector3 = Vector3.ZERO
var knockback_source: Node = null
var _collision_check_timer: float = 0.0
var _collision_check_interval: float = 0.05  # Check cada 50ms durante knockback

@export var bounce_damper: float = 0.7  # Cuánta fuerza se pierde al rebotar (0.7 = 70% de transferencia)
@export var min_bounce_force: float = 3.0  # Fuerza mínima para causar rebote
@export var max_bounce_chain: int = 3  # Máximo de rebotes en cadena

func _ready():
	# Esperar a que el padre esté listo
	await get_tree().process_frame

func start_knockback(force: Vector3, source: Node) -> void:
	"""Inicia un estado de knockback con la fuerza dada"""
	is_in_knockback = true
	current_knockback_force = force
	knockback_source = source
	_collision_check_timer = 0.0
	
	# Conectar señales de colisión del padre (CharacterBody3D)
	var parent = get_parent()
	if parent and parent.has_signal("body_entered"):
		if not parent.body_entered.is_connected(_on_collision_during_knockback):
			parent.body_entered.connect(_on_collision_during_knockback)

func end_knockback() -> void:
	"""Finaliza el estado de knockback"""
	is_in_knockback = false
	current_knockback_force = Vector3.ZERO
	
	var parent = get_parent()
	if parent and parent.has_signal("body_entered"):
		if parent.body_entered.is_connected(_on_collision_during_knockback):
			parent.body_entered.disconnect(_on_collision_during_knockback)

func _on_collision_during_knockback(body: Node) -> void:
	"""Detecta colisión durante knockback para propagar el impulso"""
	if not is_in_knockback:
		return
	
	# Solo interesar enemigos vivos
	if not body.is_in_group("Enemy"):
		return
	
	if body.has_method("is_dead") and body.is_dead():
		return
	
	# Evitar rebotar contra el source o contra sí mismo
	if body == knockback_source or body == get_parent():
		return
	
	var current_force_magnitude = current_knockback_force.length()
	if current_force_magnitude < min_bounce_force:
		return
	
	# Calcular dirección de rebote
	var parent = get_parent()
	var bounce_direction = (body.global_position - parent.global_position).normalized()
	
	# La fuerza transferida depende del ángulo de impacto
	var impact_angle = abs(current_knockback_force.normalized().dot(bounce_direction))
	var transferred_force = current_force_magnitude * bounce_damper * impact_angle
	
	if transferred_force < min_bounce_force:
		return
	
	var bounce_force = bounce_direction * transferred_force
	
	# Aplicar knockback al enemigo golpeado
	if body.has_method("apply_knockback"):
		# Obtener el componente de knockback del objetivo
		var target_knockback = body.get_node_or_null("KnockbackComponent")
		if not target_knockback:
			target_knockback = KnockbackComponent.new()
			body.add_child(target_knockback)
		
		# Iniciar knockback en cadena (con un nivel menos de profundidad)
		var chain_level = get_meta("bounce_chain_level", 0) + 1
		if chain_level <= max_bounce_chain:
			target_knockback.set_meta("bounce_chain_level", chain_level)
			target_knockback.start_knockback(bounce_force, knockback_source)
			
			# Aplicar la velocidad directamente también
			if body.has_method("get_movement_component"):
				var movement = body.get_movement_component()
				if movement:
					movement.velocity = bounce_force
			
			# Cambiar comportamiento a knocked
			if body.has_method("change_behavior"):
				body.change_behavior("knocked")
			
			collision_during_knockback.emit(get_parent(), body, bounce_force)
			
			print("💥 [BOUNCE] ", body.name, " recibe ", transferred_force, " de fuerza (cadena: ", chain_level, ")")
	
	# Reducir la fuerza actual después del impacto
	current_knockback_force = current_knockback_force * 0.5

func _process(delta: float) -> void:
	if not is_in_knockback:
		return
	
	_collision_check_timer += delta
	# La detección se hace principalmente via signals, esto es solo respaldo
