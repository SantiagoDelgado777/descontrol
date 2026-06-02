extends Area3D

@export var escena_destino: String = "res://Resource/scenes/Cocina/Niveles/Nivel1.tscn"
@export var mensaje_activacion: String = "Presiona E para cocinar"
@export var teletransporte_automatico: bool = false  # Si es true, se teletransporta automáticamente al entrar

var jugador_cercano: bool = false
var jugador: Node3D = null

# Efectos visuales
@onready var mesh_instance = $MeshInstance3D
@onready var particles = $GPUParticles3D

func _ready():
	# Configurar el área
	collision_layer = 2
	collision_mask = 1
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	# Configurar efectos visuales
	configurar_efectos_visuales()
	
	print("🚪 Teletransporte a cocina inicializado en posición: ", global_position)

func configurar_efectos_visuales():
	# Configurar mesh si existe
	if mesh_instance:
		var material = StandardMaterial3D.new()
		material.albedo_color = Color(0, 1, 0, 0.3)  # Verde semitransparente
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.emission_enabled = true
		material.emission = Color(0, 0.5, 0, 0.5)
		mesh_instance.material_override = material
	
	# Configurar partículas si existen
	if particles:
		particles.emitting = true
		particles.one_shot = false

func _on_body_entered(body):
	if body.is_in_group("Player"):
		print("🚪 Jugador cerca del teletransporte a cocina")
		jugador_cercano = true
		jugador = body
		
		# Mostrar mensaje de activación
		SubtitleManager.display(mensaje_activacion, 3.0)
		
		# Efectos visuales cuando el jugador está cerca
		activar_efectos_cercania()
		
		# Teletransporte automático si está activado
		if teletransporte_automatico:
			print("🔜 Teletransporte automático activado")
			await get_tree().create_timer(1.0).timeout  # Pequeño delay
			teletransportar_a_cocina()

func _on_body_exited(body):
	if body.is_in_group("Player"):
		print("🚪 Jugador se alejó del teletransporte")
		jugador_cercano = false
		jugador = null
		
		# Desactivar efectos de cercanía
		desactivar_efectos_cercania()

func _process(_delta):
	# Procesar entrada solo si el jugador está cerca y no es automático
	if jugador_cercano and not teletransporte_automatico and Input.is_action_just_pressed("interact"):
		teletransportar_a_cocina()
	
	# Efecto de pulsación cuando el jugador está cerca
	if jugador_cercano and mesh_instance:
		var time = Time.get_ticks_msec() / 1000.0
		var pulse = sin(time * 3.0) * 0.2 + 0.8
		mesh_instance.scale = Vector3.ONE * pulse

func activar_efectos_cercania():
	"""Activar efectos visuales cuando el jugador está cerca"""
	if mesh_instance:
		var material = mesh_instance.material_override as StandardMaterial3D
		if material:
			material.emission = Color(0, 1, 0, 0.8)  # Verde brillante
	
	if particles:
		particles.emitting = true
		# Cambiar color de partículas a verde
		var particle_material = particles.process_material
		if particle_material and particle_material is ParticleProcessMaterial:
			particle_material.color = Color(0, 1, 0, 0.5)

func desactivar_efectos_cercania():
	"""Desactivar efectos visuales cuando el jugador se aleja"""
	if mesh_instance:
		var material = mesh_instance.material_override as StandardMaterial3D
		if material:
			material.emission = Color(0, 0.5, 0, 0.5)  # Verde normal
	
	if particles:
		# Restaurar color original de partículas
		var particle_material = particles.process_material
		if particle_material and particle_material is ParticleProcessMaterial:
			particle_material.color = Color(0, 0.8, 0, 0.3)

# En tu script de teletransporte (Teleport3D) - modifica la función:

# En el script del teletransporte - MODIFICA la función teletransportar_a_cocina:

func teletransportar_a_cocina():
	"""Teletransportar al jugador a la cocina CON SISTEMA DE COSTOS"""
	if not jugador_cercano or not jugador:
		print("❌ No hay jugador cerca para teletransportar")
		return
	
	print("🍳 Iniciando teletransporte a la cocina...")
	
	# 1. VERIFICAR COSTOS DE BUCLE
	if not GLOBAL.pay_bucle_exit_cost("fps"):
		SubtitleManager.display("❌ Dinero insuficiente para salir de FPS", 3.0)
		return
	
	if not GLOBAL.pay_bucle_entry_cost("cocina"):
		SubtitleManager.display("❌ Dinero insuficiente para entrar a Cocina", 3.0)
		return
	
	print("🎫 Costos de bucle pagados exitosamente")
	
	# 2. GUARDADO AUTOMÁTICO DEL BUCLE FPS
	GLOBAL.save_current_bucle_state()
	
	# 3. Efectos de transición
	efecto_transicion_salida()
	
	# 4. Esperar un poco para que se vean los efectos
	await get_tree().create_timer(0.5).timeout
	
	# 5. Configurar mouse para cocina
	GLOBAL.set_mouse_for_kitchen_gameplay()
	
	# 6. Cambiar a escena de cocina
	if ResourceLoader.exists(escena_destino):
		print("🎯 Cargando escena de cocina: ", escena_destino)
		var escena_cocina = load(escena_destino)
		get_tree().change_scene_to_packed(escena_cocina)
		
		# 7. LA RESTAURACIÓN SE HARÁ DESDE EL BUCLEMANAGER, NO DESDE AQUÍ
		print("💾 La restauración del estado se hará automáticamente desde BucleManager")
	else:
		print("❌ No se encuentra la escena de cocina: ", escena_destino)
		SubtitleManager.display("❌ Error: No se encuentra la cocina", 3.0)

func _restaurar_estado_cocina_desde_teleport():
	"""Restaura el estado del bucle Cocina después del teletransporte"""
	print("🔄 Restaurando estado de cocina desde teletransporte...")
	
	# Esperar a que la escena esté completamente cargada
	await get_tree().create_timer(0.1).timeout
	
	# Cargar estado guardado del bucle Cocina
	var estado_cocina = GLOBAL.load_bucle_state("cocina")
	if not estado_cocina.is_empty():
		print("📂 Estado Cocina encontrado, restaurando...")
		
		# Restaurar datos de cocina en GLOBAL
		if estado_cocina.has("datos_cocina"):
			GLOBAL.datos_cocina = estado_cocina["datos_cocina"].duplicate(true)
			print("🍳 Datos de cocina restaurados")
		
		# Restaurar stacks de ingredientes
		if estado_cocina.has("ingredientes_stacks"):
			GLOBAL.INGREDIENT_STACKS = estado_cocina["ingredientes_stacks"].duplicate(true)
			print("🌿 Stacks de ingredientes restaurados: ", GLOBAL.INGREDIENT_STACKS.size())
	else:
		print("💡 No hay estado guardado para Cocina, empezando nuevo día")

func efecto_transicion_salida():
	"""Efectos visuales y de sonido al teletransportar"""
	
	# Efecto de sonido
	AudioManager.play_sound("teleport")
	
	# Efectos visuales intensos
	if mesh_instance:
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(mesh_instance, "scale", Vector3(2.0, 2.0, 2.0), 0.3)
		tween.tween_property(mesh_instance, "modulate:a", 0.0, 0.3)
	
	if particles:
		# Intensificar partículas
		particles.explosiveness = 0.8
		particles.amount = 100
		particles.emitting = true
		
		# Restaurar después
		await get_tree().create_timer(0.5).timeout
		if is_instance_valid(particles):
			particles.explosiveness = 0.0
			particles.amount = 20

func guardar_estado_jugador_fps():
	"""Guardar datos importantes del jugador FPS antes de ir a la cocina"""
	var jugador = get_tree().get_first_node_in_group("Player")
	if jugador:
		# Obtener datos del jugador
		var salud = jugador.health if jugador.has_method("get_health") else 100
		var escudo = jugador.shield if jugador.has_method("get_shield") else 0
		var dinero = jugador.money if jugador.has_method("get_money") else 0
		var experiencia = 0
		var nivel_arma = 0
		
		# Obtener sistema de niveles si existe
		if jugador.has_method("get_weapon_level_system"):
			var weapon_system = jugador.get_weapon_level_system()
			if weapon_system and weapon_system.has_method("get_total_experience"):
				experiencia = weapon_system.get_total_experience()
			if weapon_system and weapon_system.has_method("get_highest_weapon_level"):
				nivel_arma = weapon_system.get_highest_weapon_level()
		
		var datos_fps = {
			"salud": salud,
			"escudo": escudo,
			"dinero": dinero,
			"experiencia": experiencia,
			"nivel_arma": nivel_arma,
			"ingredientes_recolectados": GLOBAL.get_ingredientes_recolectados(),
			"posicion_original": jugador.global_position,
			"timestamp": Time.get_unix_time_from_system(),
			"escena_actual": get_tree().current_scene.scene_file_path
		}
		
		# Guardar en singleton global
		GLOBAL.set_datos_fps(datos_fps)
		print("💾 Estado FPS guardado: ", datos_fps)
		
		# Mostrar mensaje de confirmación
		SubtitleManager.display("💾 Progreso guardado - Yendo a la cocina...", 2.0)
	else:
		print("⚠️ No se pudo encontrar el jugador para guardar estado")

# Función para debug
func debug_teletransporte():
	print("=== 🚪 DEBUG TELETRANSPORTE ===")
	print("Posición: ", global_position)
	print("Escena destino: ", escena_destino)
	print("Jugador cercano: ", jugador_cercano)
	print("Teletransporte automático: ", teletransporte_automatico)
	print("Recursos disponibles: ", ResourceLoader.exists(escena_destino))
	print("Ingredientes recolectados: ", GLOBAL.get_ingredientes_recolectados().size())
	print("================================")

# Función para configurar desde código
func configurar_teletransporte(nueva_escena: String, automatico: bool = false):
	escena_destino = nueva_escena
	teletransporte_automatico = automatico
	print("🎯 Teletransporte configurado - Escena: ", escena_destino, " - Automático: ", automatico)

# Función para verificar si la escena destino existe
func escena_destino_existe() -> bool:
	return ResourceLoader.exists(escena_destino)

# Función para obtener información del teletransporte
func get_info_teletransporte() -> Dictionary:
	return {
		"posicion": global_position,
		"escena_destino": escena_destino,
		"automatico": teletransporte_automatico,
		"jugador_cercano": jugador_cercano,
		"escena_existe": escena_destino_existe()
	}

# Señal para notificar eventos del teletransporte
signal teletransporte_activado()
signal teletransporte_completado()
signal teletransporte_fallido()

func _input(event):
	# Debug con tecla específica
	if event.is_action_pressed("debug_teletransporte"):
		debug_teletransporte()
	
	# Teletransporte manual con tecla alternativa
	if event.is_action_pressed("teleport") and jugador_cercano and not teletransporte_automatico:
		print("🎮 Teletransporte manual activado")
		teletransportar_a_cocina()
		get_viewport().set_input_as_handled()

# Función para forzar el teletransporte (útil para debug)
func forzar_teletransporte():
	print("🔧 Forzando teletransporte...")
	jugador_cercano = true
	jugador = get_tree().get_first_node_in_group("Player")
	teletransportar_a_cocina()

# Función para resetear el teletransporte
func resetear_teletransporte():
	jugador_cercano = false
	jugador = null
	desactivar_efectos_cercania()
	print("🔄 Teletransporte reseteado")

func _enter_tree():
	# Asegurar que estamos en el grupo correcto
	add_to_group("teletransportes")
	add_to_group("teletransporte_cocina")

# Función para manejar cuando el nodo sale del árbol
func _exit_tree():
	print("🚪 Teletransporte a cocina removido de la escena")
