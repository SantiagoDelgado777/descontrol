extends Area2D
class_name MesaConfirmacion

@onready var sprite_mesa = $Sprite2D
@onready var collision_shape = $CollisionShape2D
@onready var luz_indicadora = $LuzIndicadora
@onready var label_estado = $Label

# SISTEMA DE MÚLTIPLES PLATOS
var platos_en_mesa: Array[Plato] = []  # ✅ Array para múltiples platos
var capacidad_maxima: int = 3  # ✅ Capacidad de la mesa
var recetas_nivel: Array[PlatoRecipe] = []

func _ready():
	add_to_group("mesas_confirmacion")
	
	# Conectar señales
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)
	
	# Configurar visual inicial
	actualizar_visual()
	
	print("🏠 Mesa de confirmación inicializada - Capacidad: ", capacidad_maxima, " platos")

func _on_area_entered(area):
	# ✅ EVITAR QUE PLATOS COMPLETADOS SEAN AGARRADOS NUEVAMENTE
	if area.is_in_group("platos") and platos_en_mesa.size() < capacidad_maxima:
		var plato = area.get_parent()
		if plato and plato is Plato and not plato.platillo_completado:  # ✅ Solo platos NO completados
			print("✅ Plato colocado en mesa: ", plato.name, " (", platos_en_mesa.size() + 1, "/", capacidad_maxima, ")")
			platos_en_mesa.append(plato)
			actualizar_visual()
			
			# Verificar automáticamente el plato
			verificar_plato(plato)
		else:
			print("❌ Plato ya completado - no se puede colocar en mesa: ", plato.name if plato else "null")
func _on_area_exited(area):
	if area.is_in_group("platos"):
		var plato = area.get_parent()
		if plato in platos_en_mesa:
			print("📦 Plato retirado de mesa: ", plato.name, " (", platos_en_mesa.size() - 1, "/", capacidad_maxima, ")")
			platos_en_mesa.erase(plato)
			actualizar_visual()

func verificar_plato(plato: Plato):
	"""Verifica un plato específico en la mesa"""
	if plato.platillo_completado:
		return
	
	print("🔍 Verificando plato en mesa: ", plato.name)
	print("   - Ingredientes: ", plato.ingredientes_actuales)
	
	# Verificar todas las recetas en el plato
	if plato.verificar_todas_recetas():
		# Éxito - plato completado
		print("🎉 ¡Plato confirmado y completado: ", plato.name, "!")
		crear_efecto_exito_para_plato(plato)
	else:
		# No coincide con ninguna receta
		print("❌ No se encontró receta válida para: ", plato.name)
		crear_efecto_error_para_plato(plato)

func actualizar_visual():
	# Actualizar luz indicadora según el estado de los platos
	if luz_indicadora:
		if platos_en_mesa.size() == 0:
			luz_indicadora.modulate = Color.WHITE  # Libre
		elif platos_en_mesa.size() == capacidad_maxima:
			luz_indicadora.modulate = Color.RED    # Llena
		else:
			luz_indicadora.modulate = Color.YELLOW # Parcialmente ocupada
	
	if label_estado:
		if platos_en_mesa.size() == 0:
			label_estado.text = "Mesa Libre\n(" + str(capacidad_maxima) + " slots)"
			label_estado.modulate = Color.WHITE
		else:
			var platos_completados = 0
			for plato in platos_en_mesa:
				if plato.platillo_completado:
					platos_completados += 1
			
			label_estado.text = "Platos: " + str(platos_en_mesa.size()) + "/" + str(capacidad_maxima) + "\nCompletados: " + str(platos_completados)
			
			# Color según estado
			if platos_completados == platos_en_mesa.size():
				label_estado.modulate = Color.GREEN  # Todos completados
			elif platos_completados > 0:
				label_estado.modulate = Color.YELLOW # Algunos completados
			else:
				label_estado.modulate = Color.ORANGE # Ninguno completado

func crear_efecto_exito_para_plato(plato: Plato):
	# Efecto de éxito para un plato específico
	if luz_indicadora:
		var tween = create_tween()
		tween.tween_property(luz_indicadora, "modulate", Color.GREEN, 0.2)
		tween.tween_property(luz_indicadora, "modulate", Color.YELLOW, 0.2)
	
	# Efecto en el plato mismo
	if plato.has_method("crear_efecto_exito"):
		plato.crear_efecto_exito(0)  # Calidad óptima para efecto visual
	
	print("✅ ", plato.name, " completado exitosamente!")

func crear_efecto_error_para_plato(plato: Plato):
	# Efecto de error para un plato específico
	if luz_indicadora:
		var tween = create_tween()
		tween.tween_property(luz_indicadora, "modulate", Color.RED, 0.1)
		tween.tween_property(luz_indicadora, "modulate", Color.YELLOW, 0.1)
		tween.tween_property(luz_indicadora, "modulate", Color.RED, 0.1)
		tween.tween_property(luz_indicadora, "modulate", Color.YELLOW, 0.1)
	
	print("❌ ", plato.name, " no tiene receta válida")

# NUEVA FUNCIÓN: Verificar si puede aceptar más platos
func puede_aceptar_plato() -> bool:
	"""Devuelve true si la mesa puede aceptar más platos"""
	return platos_en_mesa.size() < capacidad_maxima

# NUEVA FUNCIÓN: Obtener slots disponibles
func get_slots_disponibles() -> int:
	"""Devuelve cuántos slots libres tiene la mesa"""
	return capacidad_maxima - platos_en_mesa.size()

# Función para recibir recetas del nivel
func set_recetas_nivel(recetas: Array[PlatoRecipe]):
	recetas_nivel = recetas
	print("📋 Mesa recibió ", recetas_nivel.size(), " recetas para verificar")

# NUEVA FUNCIÓN: Información mejorada de la mesa
func get_info_mesa() -> String:
	if platos_en_mesa.size() == 0:
		return "Mesa libre (" + str(capacidad_maxima) + " slots disponibles)"
	else:
		var info = "Mesa: " + str(platos_en_mesa.size()) + "/" + str(capacidad_maxima) + " platos\n"
		for i in range(platos_en_mesa.size()):
			var plato = platos_en_mesa[i]
			var estado = "✅ COMPLETADO" if plato.platillo_completado else "⏳ EN PREPARACIÓN"
			var receta = plato.get_nombre_receta() if plato.platillo_completado else "Sin receta"
			info += "  " + str(i+1) + ". " + plato.name + " - " + estado + "\n"
			info += "     Receta: " + receta + "\n"
		return info

# NUEVA FUNCIÓN: Verificar todos los platos en la mesa
func verificar_todos_los_platos():
	"""Verifica todos los platos en la mesa (útil para debug)"""
	print("🔍 Verificando todos los platos en la mesa...")
	for plato in platos_en_mesa:
		verificar_plato(plato)

# NUEVA FUNCIÓN: Limpiar platos completados
func limpiar_platos_completados():
	"""Elimina los platos completados de la mesa"""
	var platos_a_eliminar = []
	
	for plato in platos_en_mesa:
		if plato.platillo_completado:
			platos_a_eliminar.append(plato)
	
	for plato in platos_a_eliminar:
		print("🗑️ Eliminando plato completado: ", plato.name)
		platos_en_mesa.erase(plato)
		# Opcional: hacer que el plato desaparezca o se mueva
		if is_instance_valid(plato):
			plato.queue_free()
	
	if platos_a_eliminar.size() > 0:
		actualizar_visual()
		print("🧹 ", platos_a_eliminar.size(), " platos completados eliminados")

# NUEVA FUNCIÓN: Forzar verificación de todos los platos
func forzar_verificacion():
	"""Fuerza la verificación de todos los platos en la mesa"""
	print("🔄 Forzando verificación de todos los platos...")
	for plato in platos_en_mesa:
		if not plato.platillo_completado:
			verificar_plato(plato)

# Función para debug
func _input(event):
	if event.is_action_pressed("debug_mesa"):
		print("=== 🏠 DEBUG MESA MULTIPLES PLATOS ===")
		print("Capacidad: ", capacidad_maxima, " platos")
		print("Platos en mesa: ", platos_en_mesa.size())
		print("Slots disponibles: ", get_slots_disponibles())
		print("Recetas cargadas: ", recetas_nivel.size())
		print("Posición: ", global_position)
		
		for i in range(platos_en_mesa.size()):
			var plato = platos_en_mesa[i]
			print("  Plato ", i+1, ": ", plato.name)
			print("    - Completado: ", plato.platillo_completado)
			print("    - Ingredientes: ", plato.ingredientes_actuales.size())
			if plato.platillo_completado:
				print("    - Receta: ", plato.get_nombre_receta())
	
	# NUEVO: Comando para limpiar platos completados (tecla C)
	if event.is_action_pressed("limpiar_mesa"):
		limpiar_platos_completados()
	
	# NUEVO: Comando para forzar verificación (tecla V)
	if event.is_action_pressed("forzar_verificacion"):
		forzar_verificacion()
