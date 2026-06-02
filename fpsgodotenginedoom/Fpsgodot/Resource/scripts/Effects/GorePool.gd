extends Node
#class_name GorePool

const GIB_SCENES = {
	"chunk": preload("res://Resource/scenes/effects/gib_chunk.tscn"),
	"organ": preload("res://Resource/scenes/effects/gib_organ.tscn"),
	"bone": preload("res://Resource/scenes/effects/gib_bone.tscn"),
	"head": preload("res://Resource/scenes/effects/gib_head.tscn")
}

const BLOOD_SPLAT_SCENE = preload("res://Resource/scenes/effects/blood_splat_particles.tscn")

var _gib_pools: Dictionary = {}
var _splat_pool: Array = []

var _pool_sizes: Dictionary = {
	"chunk": 20,
	"organ": 15,
	"bone": 10,
	"head": 5
}

func _ready():
	_initialize_pools()

func _initialize_pools():
	# Inicializar gibs (OptimizedGoreSystem)
	for gib_type in GIB_SCENES:
		_gib_pools[gib_type] = []
		var scene = GIB_SCENES[gib_type]
		if not scene:
			print("❌ No se pudo cargar la escena para: ", gib_type)
			continue
		
		for i in range(_pool_sizes.get(gib_type, 10)):
			var instance = scene.instantiate()
			
			if not instance is OptimizedGoreSystem:
				print("⚠️ La instancia no es OptimizedGoreSystem para: ", gib_type)
				instance.queue_free()
				continue
			
			instance.gib_type = gib_type
			if instance.has_signal("finished"):
				if not instance.finished.is_connected(_on_gib_finished):
					instance.finished.connect(_on_gib_finished.bind(instance, gib_type))
			
			add_child(instance)
			instance.hide()
			_gib_pools[gib_type].append(instance)
	
	# 🔥 Inicializar blood_splat (OptimizedParticleSystem)
	if BLOOD_SPLAT_SCENE:
		for i in range(30):
			var instance = BLOOD_SPLAT_SCENE.instantiate()
			
			# Verificar que sea OptimizedParticleSystem
			if not instance is OptimizedParticleSystem:
				print("⚠️ La instancia de blood_splat no es OptimizedParticleSystem")
				instance.queue_free()
				continue
			
			instance.effect_type = "blood_splat"
			instance.particle_count = 1
			instance.lifetime = 30.0
			
			if instance.has_signal("finished"):
				if not instance.finished.is_connected(_on_splat_finished):
					instance.finished.connect(_on_splat_finished.bind(instance))
			
			add_child(instance)
			instance.hide()
			_splat_pool.append(instance)
	else:
		print("❌ BLOOD_SPLAT_SCENE no cargada")
	
	print("✅ GorePool inicializado con ", _gib_pools.keys())

func spawn_gib(gib_type: String, position: Vector3) -> bool:
	if not _gib_pools.has(gib_type):
		return false
	
	if _gib_pools[gib_type].is_empty():
		return false
	
	var gib = _gib_pools[gib_type].pop_back()
	if gib and is_instance_valid(gib) and gib.has_method("emit"):
		gib.emit(position)
		return true
	
	return false

func spawn_blood_splat(position: Vector3) -> bool:
	if _splat_pool.is_empty():
		return false
	
	var splat = _splat_pool.pop_back()
	if splat and is_instance_valid(splat) and splat.has_method("emit"):
		splat.emit(position)
		return true
	
	return false

func _on_gib_finished(gib: OptimizedGoreSystem, gib_type: String):
	if not is_instance_valid(gib):
		return
	
	gib.hide()
	if not _gib_pools.has(gib_type):
		_gib_pools[gib_type] = []
	_gib_pools[gib_type].append(gib)

func _on_splat_finished(splat: OptimizedParticleSystem):
	if not is_instance_valid(splat):
		return
	
	splat.hide()
	_splat_pool.append(splat)

func cleanup():
	for gib_type in _gib_pools:
		for gib in _gib_pools[gib_type]:
			if is_instance_valid(gib):
				gib.stop()
				gib.queue_free()
		_gib_pools[gib_type].clear()
	
	for splat in _splat_pool:
		if is_instance_valid(splat):
			splat.stop()
			splat.queue_free()
	_splat_pool.clear()
	
	print("🧹 GorePool limpiado")
