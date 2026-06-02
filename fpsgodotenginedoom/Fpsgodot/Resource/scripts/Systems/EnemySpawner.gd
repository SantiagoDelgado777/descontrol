extends Node3D
class_name EnemySpawner

# Señales
signal enemy_spawned(enemy: Node)

# Configuración
@export var enemy_scene: PackedScene
@export var max_enemies: int = 5
@export var spawn_radius: float = 3.0
@export var spawn_interval: float = 10.0

# Variables
var current_enemies: int = 0
var spawn_timer: float = 0.0

func _ready():
	add_to_group("enemy_spawner")
	print("✅ EnemySpawner inicializado")

func _process(delta):
	if current_enemies < max_enemies:
		spawn_timer += delta
		if spawn_timer >= spawn_interval:
			spawn_enemy()
			spawn_timer = 0.0

func spawn_enemy():
	if not enemy_scene:
		push_warning("❌ No hay escena de enemigo asignada al spawner")
		return
	
	var enemy_instance = enemy_scene.instantiate()
	get_parent().add_child(enemy_instance)
	
	# Posición aleatoria alrededor del spawner
	var random_angle = randf() * 2 * PI
	var random_distance = randf() * spawn_radius
	var offset = Vector3(
		sin(random_angle) * random_distance,
		0,
		cos(random_angle) * random_distance
	)
	
	enemy_instance.global_position = global_position + offset
	
	current_enemies += 1
	print("👶 Enemigo spawnado: ", enemy_instance.get_enemy_type())
	
	# Conectar señal de muerte para reducir el contador
	if enemy_instance.has_signal("enemy_died"):
		enemy_instance.enemy_died.connect(_on_enemy_died.bind(enemy_instance))
	
	# Emitir señal
	enemy_spawned.emit(enemy_instance)

func _on_enemy_died(enemy_type: String, position: Vector3, experience: int, enemy: Node):
	current_enemies -= 1
	print("💀 Enemigo eliminado del spawner. Restantes: ", current_enemies)

# Función para spawn manual
func spawn_manual():
	spawn_enemy()
