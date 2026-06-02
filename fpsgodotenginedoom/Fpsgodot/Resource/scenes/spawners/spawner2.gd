extends Node3D

# Variables exportadas para configurar en el editor
@export var enemy_scene: PackedScene  # Escena del enemigo a instanciar
@export var target: Node3D  # Objetivo al que apuntarán los enemigos
@export var spawn_radius: float = 5.0  # Radio máximo de generación
@export var spawn_interval: float = 10.0  # Intervalo entre generaciones automáticas
@export var max_enemies: int = 3  # Máximo número de enemigos permitidos
@export var look_at_target: bool = true  # Si los enemigos deben mirar al objetivo
@export var random_y_rotation: bool = true  # Si aplicar rotación aleatoria en Y
@export var min_height: float = 0.0  # Altura mínima de generación
@export var max_height: float = 0.0  # Altura máxima de generación
@export var enemies_per_teleport: int = 2  # Número de enemigos a generar por teletransporte

# Variables internas
var spawned_enemies: Array = []  # Array para trackear enemigos generados
@onready var spawn_timer: Timer = $Timer  # Referencia al timer

func _ready():
	"""
	Función llamada cuando el nodo entra en el árbol de escena.
	Configura el timer y conecta sus señales.
	"""
	# Configurar el tiempo de espera del timer
	spawn_timer.wait_time = spawn_interval
	
	# Iniciar el timer
	spawn_timer.start()
	
	# Conectar la señal de timeout del timer a la función de manejo
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)

func _on_spawn_timer_timeout():
	"""
	Función llamada cuando el timer alcanza su tiempo límite.
	Se encarga de la generación automática de enemigos.
	"""
	# Limpiar enemigos que ya no existen o están muertos
	_cleanup_dead_enemies()
	
	# Solo spawnear si estamos por debajo del límite máximo
	if spawned_enemies.size() < max_enemies:
		spawn_enemy()

func spawn_enemy_at_destination(destination_position: Vector3):
	"""
	Genera enemigos en una posición específica (para teletransportes).
	
	Parameters:
		destination_position: Posición alrededor de la cual generar enemigos
	"""
	# Generar la cantidad configurada de enemigos por teletransporte
	for i in range(enemies_per_teleport):
		# Verificar que no excedamos el máximo de enemigos
		if spawned_enemies.size() >= max_enemies:
			break  # Salir del bucle si alcanzamos el límite
			
		# Instanciar el enemigo desde la escena
		var enemy = enemy_scene.instantiate()
		
		# Asignar objetivo si está configurado
		if target:
			enemy.target = target
		
		# Generar posición aleatoria alrededor del destino
		var random_direction = Vector3(
			randf_range(-1.0, 1.0),  # Dirección X aleatoria
			randf_range(0.0, 1.0),   # Dirección Y aleatoria
			randf_range(-1.0, 1.0)   # Dirección Z aleatoria
		).normalized()  # Normalizar para obtener dirección uniforme
		
		# Calcular distancia aleatoria dentro del radio
		var random_distance = randf_range(0.5, spawn_radius)
		
		# Calcular offset final
		var offset = random_direction * random_distance
		
		# Ajustar altura si se configuró un rango de alturas
		if max_height > min_height:
			offset.y = randf_range(min_height, max_height)
		else:
			offset.y = 0.0  # Mantener en el suelo por defecto
		
		# Añadir el enemigo como hijo de este nodo
		add_child(enemy)
		
		# Establecer la posición global del enemigo
		enemy.global_position = destination_position + offset
		
		# Configurar rotación según las opciones
		if look_at_target and target:
			# Hacer que el enemigo mire hacia el objetivo
			enemy.look_at(target.global_position)
			# Añadir rotación aleatoria pequeña en Y para variación
			enemy.rotate_y(randf_range(-0.2, 0.2))
		elif random_y_rotation:
			# Rotación completamente aleatoria en Y
			enemy.rotate_y(randf_range(0, 2 * PI))
		
		# Pequeñas rotaciones aleatorias en X y Z para naturalidad
		enemy.rotate_x(randf_range(-0.1, 0.1))
		enemy.rotate_z(randf_range(-0.1, 0.1))
		
		# Añadir el enemigo a la lista de trackeo
		spawned_enemies.append(enemy)

func spawn_enemy():
	"""
	Genera un enemigo en una posición aleatoria alrededor del spawner.
	Para generación automática por timer.
	"""
	# Doble verificación por seguridad
	if spawned_enemies.size() >= max_enemies:
		return  # Salir si ya estamos en el límite
	
	# Instanciar el enemigo desde la escena
	var enemy = enemy_scene.instantiate()
	
	# Asignar objetivo si está configurado
	if target:
		enemy.target = target
	
	# Generar posición aleatoria alrededor del spawner
	var random_direction = Vector3(
		randf_range(-1.0, 1.0),  # Dirección X aleatoria
		randf_range(0.0, 1.0),   # Dirección Y aleatoria
		randf_range(-1.0, 1.0)   # Dirección Z aleatoria
	).normalized()  # Normalizar para obtener dirección uniforme
	
	# Calcular distancia aleatoria dentro del radio
	var random_distance = randf_range(0.5, spawn_radius)
	
	# Calcular offset final
	var offset = random_direction * random_distance
	
	# Ajustar altura si se configuró un rango de alturas
	if max_height > min_height:
		offset.y = randf_range(min_height, max_height)
	else:
		offset.y = 0.0  # Mantener en el suelo por defecto
	
	# Añadir el enemigo como hijo de este nodo
	add_child(enemy)
	
	# Establecer la posición global del enemigo
	enemy.global_position = global_position + offset
	
	# Configurar rotación según las opciones
	if look_at_target and target:
		# Hacer que el enemigo mire hacia el objetivo
		enemy.look_at(target.global_position)
		# Añadir rotación aleatoria pequeña en Y para variación
		enemy.rotate_y(randf_range(-0.2, 0.2))
	elif random_y_rotation:
		# Rotación completamente aleatoria en Y
		enemy.rotate_y(randf_range(0, 2 * PI))
	
	# Pequeñas rotaciones aleatorias en X y Z para naturalidad
	enemy.rotate_x(randf_range(-0.1, 0.1))
	enemy.rotate_z(randf_range(-0.1, 0.1))
	
	# Añadir el enemigo a la lista de trackeo
	spawned_enemies.append(enemy)

func _cleanup_dead_enemies():
	"""
	Limpia la lista de enemigos, eliminando los que ya no existen o están muertos.
	"""
	# Array temporal para enemigos vivos
	var alive_enemies: Array = []
	
	# Iterar por todos los enemigos trackeados
	for enemy in spawned_enemies:
		# Saltar enemigos que ya no son instancias válidas
		if not is_instance_valid(enemy):
			continue
		
		# Verificar si el enemigo tiene un método para comprobar si está vivo
		if enemy.has_method("is_alive"):
			# Si tiene método is_alive, usarlo para verificar
			if enemy.is_alive():
				alive_enemies.append(enemy)
		else:
			# Si no tiene método is_alive, asumir que está vivo
			alive_enemies.append(enemy)
	
	# Reemplazar la lista de enemigos con solo los vivos
	spawned_enemies = alive_enemies
