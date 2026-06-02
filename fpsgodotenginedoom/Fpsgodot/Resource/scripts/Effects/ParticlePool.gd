extends Node
#class_name ParticlePool

# Singleton - Añadir como Autoload en Project Settings

const PARTICLE_SCENES = {
	"blood": preload("res://Resource/scenes/effects/blood_particles.tscn"),
	"spark": preload("res://Resource/scenes/effects/spark_particles.tscn"),
	"smoke": preload("res://Resource/scenes/effects/smoke_particles.tscn"),
	"explosion": preload("res://Resource/scenes/effects/explosion_particles.tscn"),
	"gibs": preload("res://Resource/scenes/effects/gibs_particles.tscn"),
	"blood_splat": preload("res://Resource/scenes/effects/blood_splat_particles.tscn"),
	"gore_decal": preload("res://Resource/scenes/effects/gore_decal_particles.tscn"),
}

var _pools: Dictionary = {}
var _pool_sizes: Dictionary = {
	"blood": 16,
	"spark": 12,
	"smoke": 8,
	"explosion": 8,
	"gibs": 12, 
	"blood_splat": 20,
	"gore_decal": 15,
}

# 🔥 NUEVO: Para evitar errores de null
var _initialized: bool = false

func _ready():
	_initialize_pools()
	_initialized = true

func _initialize_pools():
	for effect_type in PARTICLE_SCENES:
		_pools[effect_type] = []
		for i in range(_pool_sizes.get(effect_type, 10)):
			var instance = _create_particle_instance(effect_type)
			if instance:
				_pools[effect_type].append(instance)
	print("✅ ParticlePool inicializado con ", _pools.keys())

# 🔥 NUEVO: Función separada para crear instancias (mejor para debugging)
func _create_particle_instance(effect_type: String) -> OptimizedParticleSystem:
	var scene = PARTICLE_SCENES.get(effect_type)
	if not scene:
		print("❌ No se encontró escena para: ", effect_type)
		return null
	
	var instance = scene.instantiate()
	
	# Verificar que sea del tipo correcto
	if not instance is OptimizedParticleSystem:
		print("⚠️ La escena no es un OptimizedParticleSystem: ", effect_type)
		instance.free()
		return null
	
	instance.effect_type = effect_type
	
	# 🔥 Conectar señal de forma segura
	if instance.has_signal("finished"):
		if not instance.finished.is_connected(_on_particle_finished):
			instance.finished.connect(_on_particle_finished.bind(instance, effect_type))
	else:
		print("⚠️ La instancia no tiene señal 'finished': ", effect_type)
	
	add_child(instance)
	instance.hide()
	return instance

func spawn(effect_type: String, position: Vector3, direction: Vector3 = Vector3.ZERO, color: Color = Color.WHITE) -> bool:
	# 🔥 Verificar inicialización
	if not _initialized:
		print("⚠️ ParticlePool no inicializado aún")
		return false
	
	if not _pools.has(effect_type):
		print("⚠️ Tipo de efecto no soportado: ", effect_type)
		return false
	
	# 🔥 Verificar que el pool no sea null
	if _pools[effect_type] == null:
		_pools[effect_type] = []
		_expand_pool(effect_type)
	
	if _pools[effect_type].is_empty():
		_expand_pool(effect_type)
	
	if _pools[effect_type].is_empty():
		print("❌ No se pudo obtener partícula para: ", effect_type)
		return false
	
	var particle_system = _pools[effect_type].pop_back()
	if particle_system and is_instance_valid(particle_system):
		particle_system.emit(position, direction, color)
		return true
	else:
		print("❌ Partícula inválida para: ", effect_type)
		return false

func _expand_pool(effect_type: String):
	print("📈 Expandiendo pool para: ", effect_type)
	for i in range(4):
		var instance = _create_particle_instance(effect_type)
		if instance:
			_pools[effect_type].append(instance)

func _on_particle_finished(particle: OptimizedParticleSystem, effect_type: String):
	if not is_instance_valid(particle):
		return
	
	particle.hide()
	
	# 🔥 Verificar que el pool existe antes de añadir
	if not _pools.has(effect_type):
		_pools[effect_type] = []
	
	_pools[effect_type].append(particle)

# 🔥 NUEVO: Spawn rápido sin dirección (más conveniente)
func spawn_at(effect_type: String, position: Vector3) -> bool:
	return spawn(effect_type, position, Vector3.ZERO, Color.WHITE)

# 🔥 NUEVO: Spawn con color personalizado
func spawn_colored(effect_type: String, position: Vector3, color: Color) -> bool:
	return spawn(effect_type, position, Vector3.ZERO, color)

func cleanup():
	for effect_type in _pools:
		if _pools[effect_type] != null:
			for particle in _pools[effect_type]:
				if is_instance_valid(particle):
					if particle.has_method("stop"):
						particle.stop()
					particle.hide()
	print("🧹 ParticlePool limpiado")
