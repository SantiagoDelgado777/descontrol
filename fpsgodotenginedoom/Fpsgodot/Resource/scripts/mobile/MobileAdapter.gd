# MobileAdapter.gd
extends Node

# Señales para comunicación global
signal mobile_controls_loaded
signal graphics_optimized

# Configuración móvil
var is_mobile: bool = false
var performance_mode: bool = false

func _ready():
	# Detectar plataforma
	is_mobile = OS.has_feature("mobile") or OS.has_feature("Android")
	print("📱 MobileAdapter iniciado - Plataforma: ", "Móvil" if is_mobile else "PC")
	
	if is_mobile:
		apply_mobile_optimizations()
		emit_signal("mobile_controls_loaded")

func apply_mobile_optimizations():
	print("🎮 Aplicando optimizaciones para móvil...")
	
	# Optimizaciones gráficas
	optimize_graphics()
	
	# Optimizaciones de física
	optimize_physics()
	
	# Configuración de rendimiento
	setup_performance_settings()
	
	emit_signal("graphics_optimized")

func optimize_graphics():
	print("🖼️ Optimizando gráficos...")
	
	# Reducir calidad 3D
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	
	# Deshabilitar efectos costosos
	ProjectSettings.set_setting("rendering/anti_aliasing/quality/msaa", 0)
	ProjectSettings.set_setting("rendering/reflections/reflection_quality", 0)
	ProjectSettings.set_setting("rendering/quality/shadows/filter_mode", 0)
	
	# Reducir distancia de dibujado
	ProjectSettings.set_setting("rendering/limits/rendering/max_renderable_elements", 10000)
	ProjectSettings.set_setting("rendering/limits/rendering/max_renderable_lights", 8)
	
	# Configurar LOD
	ProjectSettings.set_setting("rendering/quality/shadows/shadow_atlas_size", 1024)

func optimize_physics():
	print("⚡ Optimizando física...")
	
	# Reducir iteraciones de física para mejor rendimiento
	PhysicsServer3D.set_active(true)
	ProjectSettings.set_setting("physics/common/physics_ticks_per_second", 50)
	
	# Optimizar colisiones
	ProjectSettings.set_setting("physics/3d/default_contact_bias", 0.8)

func setup_performance_settings():
	print("🚀 Configurando rendimiento...")
	
	# Limitar FPS para ahorrar batería
	Engine.max_fps = 60
	
	# Reducir uso de CPU
	ProjectSettings.set_setting("physics/common/physics_jitter_fix", 0.5)
	
	# Optimizar memoria
	ProjectSettings.set_setting("memory/limits/message_queue/max_size_mb", 16)

func enable_performance_mode():
	"""Modo de máximo rendimiento (baja calidad)"""
	if performance_mode:
		return
	
	print("🔧 Activando modo rendimiento...")
	performance_mode = true
	
	# Deshabilitar más efectos
	get_viewport().debug_draw = Viewport.DEBUG_DRAW_DISABLED
	ProjectSettings.set_setting("rendering/quality/depth_prepass/enable", false)
	ProjectSettings.set_setting("rendering/quality/subsurface_scattering/quality", 0)
	
	# Reducir aún más la calidad
	ProjectSettings.set_setting("rendering/quality/shading/force_vertex_shading", true)

func disable_performance_mode():
	"""Restaurar calidad normal"""
	if not performance_mode:
		return
	
	print("🎨 Desactivando modo rendimiento...")
	performance_mode = false
	
	# Restaurar configuración normal
	get_viewport().debug_draw = Viewport.DEBUG_DRAW_DISABLED
	ProjectSettings.set_setting("rendering/quality/shading/force_vertex_shading", false)

# Funciones de utilidad
func get_device_performance_level() -> String:
	"""Detectar nivel de rendimiento del dispositivo"""
	var mem = OS.get_static_memory_usage()
	
	if mem < 500000000:  # Menos de 500MB
		return "low"
	elif mem < 1000000000:  # Menos de 1GB
		return "medium"
	else:
		return "high"

func should_use_low_quality() -> bool:
	return get_device_performance_level() == "low"

# Debug info
func print_optimization_status():
	print("=== ESTADO DE OPTIMIZACIÓN MÓVIL ===")
	print("Plataforma: ", "Móvil" if is_mobile else "PC")
	print("Modo Rendimiento: ", performance_mode)
	print("Nivel Dispositivo: ", get_device_performance_level())
	print("FPS Máximo: ", Engine.max_fps)
	print("MSAA 3D: ", get_viewport().msaa_3d)
	print("================================")
