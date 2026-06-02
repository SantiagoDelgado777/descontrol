extends Control

signal minijuego_completado(estado_final, calidad, ingrediente_resultante)
signal minijuego_fallido

@onready var barra_progreso = $Container/BarraProgreso
@onready var zona_optima = $Container/ZonaOptima
@onready var indicador_temperatura = $Container/IndicadorTemperatura
@onready var sprite_ingrediente = $Container/SpriteIngrediente
@onready var label_instrucciones = $Container/LabelInstrucciones

var timer: Timer
var progreso_real: float = 0.0
var velocidad_progreso: float = 1.0  # Velocidad base de cocción
var ingrediente_actual: String = ""
var estado_actual_ingrediente: String = "crudo"
var minijuego_ya_completado: bool = false

# SISTEMA MEJORADO: Transformaciones por estado inicial
var zonas_transformacion_actual: Array = []
var zonas_transformacion_por_estado = {
	"Cebolla": {
		"crudo": [
			{"progreso_min": 0.0, "progreso_max": 0.3, "nombre": "Cebolla Salteada", "estado": "cocinado", "color": Color.GREEN},
			{"progreso_min": 0.3, "progreso_max": 0.6, "nombre": "Cebolla Dorada", "estado": "cocinado", "color": Color.GOLD},
			{"progreso_min": 0.6, "progreso_max": 0.8, "nombre": "Cebolla Caramelizada", "estado": "cocinado", "color": Color.ORANGE},
			{"progreso_min": 0.8, "progreso_max": 1.0, "nombre": "Cebolla Quemada", "estado": "quemado", "color": Color.DARK_RED}
		],
		"cortado": [
			{"progreso_min": 0.0, "progreso_max": 0.2, "nombre": "Cebolla Cortada Salteada", "estado": "cocinado", "color": Color.GREEN},
			{"progreso_min": 0.2, "progreso_max": 0.5, "nombre": "Cebolla Cortada Dorada", "estado": "cocinado", "color": Color.GOLD},
			{"progreso_min": 0.5, "progreso_max": 0.7, "nombre": "Cebolla Frita", "estado": "cocinado", "color": Color.ORANGE},
			{"progreso_min": 0.7, "progreso_max": 1.0, "nombre": "Cebolla Cortada Quemada", "estado": "quemado", "color": Color.DARK_RED}
		],
		"cocinado": [
			{"progreso_min": 0.0, "progreso_max": 0.4, "nombre": "Cebolla Recocida", "estado": "cocinado", "color": Color.ORANGE},
			{"progreso_min": 0.4, "progreso_max": 1.0, "nombre": "Cebolla Sobrecoida", "estado": "quemado", "color": Color.DARK_RED}
		]
	},
	"Jitomate": {
		"crudo": [
			{"progreso_min": 0.0, "progreso_max": 0.4, "nombre": "Jitomate Salteado", "estado": "cocinado", "color": Color(1.0, 0.5, 0.5)},
			{"progreso_min": 0.4, "progreso_max": 0.7, "nombre": "Salsa de Tomate", "estado": "cocinado", "color": Color.RED},
			{"progreso_min": 0.7, "progreso_max": 1.0, "nombre": "Pasta de Tomate", "estado": "cocinado", "color": Color.DARK_RED}
		],
		"cortado": [
			{"progreso_min": 0.0, "progreso_max": 0.3, "nombre": "Sofrito de Tomate", "estado": "cocinado", "color": Color(1.0, 0.6, 0.6)},
			{"progreso_min": 0.3, "progreso_max": 0.6, "nombre": "Salsa de Tomate Casera", "estado": "cocinado", "color": Color.RED},
			{"progreso_min": 0.6, "progreso_max": 1.0, "nombre": "Concentrado de Tomate", "estado": "cocinado", "color": Color.DARK_RED}
		],
		"cocinado": [
			{"progreso_min": 0.0, "progreso_max": 0.5, "nombre": "Salsa de Tomate Reducida", "estado": "cocinado", "color": Color.DARK_RED},
			{"progreso_min": 0.5, "progreso_max": 1.0, "nombre": "Salsa de Tomate Quemada", "estado": "quemado", "color": Color(0.3, 0.1, 0.1)}
		]
	},
	"Ajo": {
		"crudo": [
			{"progreso_min": 0.0, "progreso_max": 0.5, "nombre": "Ajo Salteado", "estado": "cocinado", "color": Color(1.0, 1.0, 0.8)},
			{"progreso_min": 0.5, "progreso_max": 0.8, "nombre": "Ajo Dorado", "estado": "cocinado", "color": Color.GOLD},
			{"progreso_min": 0.8, "progreso_max": 1.0, "nombre": "Ajo Quemado", "estado": "quemado", "color": Color.DARK_RED}
		],
		"cortado": [
			{"progreso_min": 0.0, "progreso_max": 0.4, "nombre": "Ajo Picado Salteado", "estado": "cocinado", "color": Color(1.0, 1.0, 0.7)},
			{"progreso_min": 0.4, "progreso_max": 0.7, "nombre": "Ajo Picado Dorado", "estado": "cocinado", "color": Color.GOLD},
			{"progreso_min": 0.7, "progreso_max": 1.0, "nombre": "Ajo Picado Quemado", "estado": "quemado", "color": Color.DARK_RED}
		]
	},
	"Pepino": {
		"crudo": [
			{"progreso_min": 0.0, "progreso_max": 0.6, "nombre": "Pepino Salteado", "estado": "cocinado", "color": Color(0.7, 1.0, 0.7)},
			{"progreso_min": 0.6, "progreso_max": 1.0, "nombre": "Pepino A la Plancha", "estado": "cocinado", "color": Color(0.0, 0.5, 0.0)}
		],
		"cortado": [
			{"progreso_min": 0.0, "progreso_max": 0.5, "nombre": "Pepino Cortado Salteado", "estado": "cocinado", "color": Color(0.8, 1.0, 0.8)},
			{"progreso_min": 0.5, "progreso_max": 1.0, "nombre": "Pepino Cortado a la Plancha", "estado": "cocinado", "color": Color(0.2, 0.6, 0.2)}
		]
	},
	"Lechuga": {
		"crudo": [
			{"progreso_min": 0.0, "progreso_max": 0.4, "nombre": "Lechuga Salteada", "estado": "cocinado", "color": Color(0.8, 1.0, 0.8)},
			{"progreso_min": 0.4, "progreso_max": 0.7, "nombre": "Lechuga Sofrita", "estado": "cocinado", "color": Color(0.6, 0.8, 0.6)},
			{"progreso_min": 0.7, "progreso_max": 1.0, "nombre": "Lechuga Quemada", "estado": "quemado", "color": Color(0.3, 0.4, 0.3)}
		]
	},
	"Cilantro": {
		"crudo": [
			{"progreso_min": 0.0, "progreso_max": 0.3, "nombre": "Cilantro Salteado", "estado": "cocinado", "color": Color(0.8, 1.0, 0.8)},
			{"progreso_min": 0.3, "progreso_max": 0.6, "nombre": "Cilantro Seco", "estado": "cocinado", "color": Color(0.6, 0.7, 0.6)},
			{"progreso_min": 0.6, "progreso_max": 1.0, "nombre": "Cilantro Quemado", "estado": "quemado", "color": Color(0.3, 0.4, 0.3)}
		],
		"cortado": [
			{"progreso_min": 0.0, "progreso_max": 0.4, "nombre": "Cilantro Picado Salteado", "estado": "cocinado", "color": Color(0.7, 0.9, 0.7)},
			{"progreso_min": 0.4, "progreso_max": 0.8, "nombre": "Cilantro Picado Seco", "estado": "cocinado", "color": Color(0.5, 0.6, 0.5)},
			{"progreso_min": 0.8, "progreso_max": 1.0, "nombre": "Cilantro Picado Quemado", "estado": "quemado", "color": Color(0.2, 0.3, 0.2)}
		]
	}
}

# SISTEMA DE CALIDAD
var calidad_resultado: int = 0

enum Calidad {
	OPTIMO = 0,
	ACEPTABLE = 1,  
	CRUDO = 2,
	QUEMADO = 3,
	PASADO = 4
}

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()
	z_index = 1000
	
	timer = Timer.new()
	timer.one_shot = true
	timer.timeout.connect(_on_tiempo_agotado)
	add_child(timer)

func mostrar(nombre_ingrediente: String, estado_ingrediente: String = "crudo"):
	ingrediente_actual = nombre_ingrediente
	estado_actual_ingrediente = estado_ingrediente
	progreso_real = 0.0
	minijuego_ya_completado = false
	calidad_resultado = Calidad.OPTIMO
	velocidad_progreso = 1.0
	
	# OBTENER TRANSFORMACIONES SEGÚN ESTADO ACTUAL
	zonas_transformacion_actual = obtener_transformaciones_por_estado(nombre_ingrediente, estado_ingrediente)
	
	print("🎮 Minijuego de cocción iniciado para: ", nombre_ingrediente, " en estado: ", estado_ingrediente)
	print("   - Transformaciones disponibles: ", zonas_transformacion_actual.size())
	for zona in zonas_transformacion_actual:
		print("     ", zona["progreso_min"] * 100, "% - ", zona["progreso_max"] * 100, "%: ", zona["nombre"])
	
	# Configurar UI inicial
	if barra_progreso:
		barra_progreso.max_value = 100.0
		barra_progreso.value = 0.0
		barra_progreso.show()
	
	# Configurar zonas visuales
	configurar_zonas_transformacion_visual()
	
	configurar_sprite_ingrediente(nombre_ingrediente)
	
	if label_instrucciones:
		var resultado_inicial = determinar_resultado_actual_mejorado(0.0)
		label_instrucciones.text = "Cocinando: " + nombre_ingrediente + " (" + estado_ingrediente + ")\nProgreso: 0%\n" + resultado_inicial["nombre"] + "\n[ESPACIO] para sacar"
	
	# Iniciar timer de tiempo límite
	timer.start(30.0)
	
	show()

func obtener_transformaciones_por_estado(nombre_ingrediente: String, estado_actual: String) -> Array:
	if not zonas_transformacion_por_estado.has(nombre_ingrediente):
		# Fallback: transformación básica para ingrediente no definido
		return [
			{"progreso_min": 0.0, "progreso_max": 0.5, "nombre": nombre_ingrediente + " Cocinado", "estado": "cocinado", "color": Color.ORANGE},
			{"progreso_min": 0.5, "progreso_max": 1.0, "nombre": nombre_ingrediente + " Quemado", "estado": "quemado", "color": Color.DARK_RED}
		]
	
	var transformaciones_ingrediente = zonas_transformacion_por_estado[nombre_ingrediente]
	
	# Si existe transformación específica para este estado, usarla
	if transformaciones_ingrediente.has(estado_actual):
		return transformaciones_ingrediente[estado_actual]
	
	# Fallback: usar transformación para estado crudo
	if transformaciones_ingrediente.has("crudo"):
		print("⚠️ No hay transformaciones específicas para estado '", estado_actual, "', usando estado 'crudo'")
		return transformaciones_ingrediente["crudo"]
	
	# Último fallback
	print("⚠️ No hay transformaciones definidas para ", nombre_ingrediente, ", usando transformación básica")
	return [
		{"progreso_min": 0.0, "progreso_max": 0.5, "nombre": nombre_ingrediente + " Procesado", "estado": "cocinado", "color": Color.ORANGE},
		{"progreso_min": 0.5, "progreso_max": 1.0, "nombre": nombre_ingrediente + " Quemado", "estado": "quemado", "color": Color.DARK_RED}
	]

func configurar_zonas_transformacion_visual():
	if not barra_progreso:
		return
	
	# Limpiar zonas visuales anteriores
	for child in $Container.get_children():
		if child.name.begins_with("ZonaVisual_"):
			child.queue_free()
	
	# Crear zonas visuales para cada transformación
	for i in range(zonas_transformacion_actual.size()):
		var zona = zonas_transformacion_actual[i]
		var zona_visual = ColorRect.new()
		zona_visual.name = "ZonaVisual_" + str(i)
		
		# Calcular posición y tamaño en la barra
		var pos_x = zona["progreso_min"] * barra_progreso.size.x
		var ancho = (zona["progreso_max"] - zona["progreso_min"]) * barra_progreso.size.x
		
		zona_visual.position = Vector2(pos_x, 0)
		zona_visual.size = Vector2(ancho, barra_progreso.size.y)
		zona_visual.color = zona["color"]
		zona_visual.modulate.a = 0.3  # Semi-transparente
		
		# Añadir a la barra de progreso
		barra_progreso.add_child(zona_visual)
		zona_visual.z_index = -1  # Detrás de la barra

func _process(delta):
	if not visible or minijuego_ya_completado:
		return
	
	# EL PROGRESO AVANZA AUTOMÁTICAMENTE
	progreso_real += velocidad_progreso * delta * 0.15  # 0.15 = velocidad base ajustable
	progreso_real = min(progreso_real, 1.0)  # Máximo 100%
	
	actualizar_ui_tiempo_real()
	
	# Verificar si se pasó del tiempo óptimo (para calidad)
	verificar_calidad_automatica()

func actualizar_ui_tiempo_real():
	if minijuego_ya_completado:
		return
	
	if barra_progreso:
		barra_progreso.value = progreso_real * 100
	
	if indicador_temperatura and barra_progreso:
		var pos_x = (progreso_real / 1.0) * barra_progreso.size.x
		indicador_temperatura.position.x = pos_x - indicador_temperatura.size.x / 2
		
		# Cambiar color del indicador según progreso
		if progreso_real < 0.3:
			indicador_temperatura.modulate = Color.GREEN
		elif progreso_real < 0.6:
			indicador_temperatura.modulate = Color.YELLOW
		elif progreso_real < 0.8:
			indicador_temperatura.modulate = Color.ORANGE
		else:
			indicador_temperatura.modulate = Color.RED
	
	# MOSTRAR RESULTADO ACTUAL
	var resultado_actual = determinar_resultado_actual_mejorado(progreso_real)
	var tiempo_restante = timer.time_left
	
	if label_instrucciones:
		var texto_instruccion = "Cocinando: {ingrediente} ({estado})\nProgreso: {progreso}%\n{resultado}\n[ESPACIO] para sacar\nTiempo: {tiempo}s".format({
			"ingrediente": ingrediente_actual,
			"estado": estado_actual_ingrediente,
			"progreso": int(progreso_real * 100),
			"resultado": resultado_actual["nombre"],
			"tiempo": int(tiempo_restante)
		})
		label_instrucciones.text = texto_instruccion

func determinar_resultado_actual_mejorado(progreso: float) -> Dictionary:
	if zonas_transformacion_actual.is_empty():
		return {"nombre": ingrediente_actual + " Cocinado", "estado": "cocinado", "color": Color.WHITE}
	
	# Buscar la zona actual basada en el progreso
	for zona in zonas_transformacion_actual:
		if progreso >= zona["progreso_min"] and progreso < zona["progreso_max"]:
			return zona
	
	# Si pasa del máximo, última zona
	return zonas_transformacion_actual[zonas_transformacion_actual.size() - 1]

func _input(event):
	if not visible or minijuego_ya_completado:
		return
	
	# TECLA PARA SACAR EL INGREDIENTE (ESPACIO o E)
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interactuar"):
		print("🎮 Jugador decidió sacar el ingrediente")
		sacar_ingrediente_manual()
		get_viewport().set_input_as_handled()
	
	# TECLA PARA AUMENTAR FUEGO (OPCIONAL - para más control)
	if event.is_action_pressed("aumentar_fuego"):
		velocidad_progreso = 2.0  # Cocción más rápida
		print("🔥 Aumentando fuego - velocidad: ", velocidad_progreso)
	elif event.is_action_released("aumentar_fuego"):
		velocidad_progreso = 1.0  # Velocidad normal
		print("🔥 Fuego normal - velocidad: ", velocidad_progreso)

func sacar_ingrediente_manual():
	if minijuego_ya_completado:
		return
	
	minijuego_ya_completado = true
	timer.stop()
	
	var resultado = determinar_resultado_actual_mejorado(progreso_real)
	
	# Calcular calidad basada en el progreso
	calcular_calidad_segun_progreso()
	
	print("👨‍🍳 Jugador sacó el ingrediente manualmente")
	print("   - Progreso: ", int(progreso_real * 100), "%")
	print("   - Resultado: ", resultado["nombre"])
	print("   - Estado resultante: ", resultado["estado"])
	print("   - Calidad: ", get_icono_calidad())
	
	minijuego_completado.emit(resultado["estado"], calidad_resultado, resultado)
	
	hide()
	reiniciar_ui()

func calcular_calidad_segun_progreso():
	var resultado = determinar_resultado_actual_mejorado(progreso_real)
	
	# Calidad basada en qué tan "óptima" es la zona actual
	if progreso_real < 0.2:
		calidad_resultado = Calidad.CRUDO
	elif progreso_real < 0.4:
		calidad_resultado = Calidad.ACEPTABLE
	elif progreso_real < 0.7:
		calidad_resultado = Calidad.OPTIMO
	elif progreso_real < 0.9:
		calidad_resultado = Calidad.ACEPTABLE
	else:
		calidad_resultado = Calidad.QUEMADO
	
	# Ajustar si el resultado es "quemado"
	if resultado["estado"] == "quemado":
		calidad_resultado = Calidad.QUEMADO

func verificar_calidad_automatica():
	# Si el progreso llega al máximo, forzar resultado quemado
	if progreso_real >= 1.0 and not minijuego_ya_completado:
		print("⚠️ Ingrediente quemado por exceso de cocción")
		var resultado_quemado = zonas_transformacion_actual[zonas_transformacion_actual.size() - 1]  # Última zona (quemado)
		calidad_resultado = Calidad.QUEMADO
		
		minijuego_ya_completado = true
		timer.stop()
		minijuego_completado.emit(resultado_quemado["estado"], calidad_resultado, resultado_quemado)
		hide()
		reiniciar_ui()

func _on_tiempo_agotado():
	if minijuego_ya_completado:
		return
	
	print("⏰ Tiempo agotado - Ingrediente pasado")
	var resultado = determinar_resultado_actual_mejorado(progreso_real)
	calidad_resultado = Calidad.PASADO
	
	minijuego_fallido.emit()
	hide()
	reiniciar_ui()

func reiniciar_ui():
	progreso_real = 0.0
	minijuego_ya_completado = false
	calidad_resultado = Calidad.OPTIMO
	velocidad_progreso = 1.0
	zonas_transformacion_actual.clear()
	
	# Limpiar zonas visuales
	if barra_progreso:
		for child in barra_progreso.get_children():
			if child.name.begins_with("ZonaVisual_"):
				child.queue_free()

func configurar_sprite_ingrediente(nombre_ingrediente: String):
	if not sprite_ingrediente:
		return
		
	match nombre_ingrediente:
		"Cebolla":
			sprite_ingrediente.texture = load("res://assets/Ingredientes/cebolla.png")
		"Jitomate":
			sprite_ingrediente.texture = load("res://assets/Ingredientes/jitomate.png")
		"Ajo":
			sprite_ingrediente.texture = load("res://assets/Ingredientes/ajo.png")
		"Pepino":
			sprite_ingrediente.texture = load("res://assets/Ingredientes/pepino.png")
		"Lechuga":
			sprite_ingrediente.texture = load("res://assets/Ingredientes/lechuga.png")
		"Cilantro":
			sprite_ingrediente.texture = load("res://assets/Ingredientes/cilantro.png")

func get_icono_calidad() -> String:
	match calidad_resultado:
		Calidad.OPTIMO: return "⭐"
		Calidad.ACEPTABLE: return "✅"
		Calidad.CRUDO: return "🥶"
		Calidad.QUEMADO: return "🔥"
		Calidad.PASADO: return "💀"
		_: return "❓"

func ocultar():
	hide()
	reiniciar_ui()

# NUEVA FUNCIÓN: Debug del estado actual del minijuego
func debug_estado_actual():
	print("=== 🔥 DEBUG UI_COCINAR ===")
	print("Visible:", visible)
	print("Ingrediente actual:", ingrediente_actual)
	print("Estado ingrediente:", estado_actual_ingrediente)
	print("Progreso actual:", int(progreso_real * 100), "%")
	print("Minijuego completado:", minijuego_ya_completado)
	print("Velocidad progreso:", velocidad_progreso)
	print("Transformaciones cargadas:", zonas_transformacion_actual.size())
	print("Calidad actual:", get_icono_calidad())
	
	if timer:
		print("Tiempo restante:", int(timer.time_left), "s")
	
	var resultado_actual = determinar_resultado_actual_mejorado(progreso_real)
	print("Resultado actual:", resultado_actual["nombre"], "(", resultado_actual["estado"], ")")
	print("==========================")

# NUEVA FUNCIÓN: Obtener información para UI externa
func get_info_minijuego() -> String:
	if not visible:
		return "Minijuego inactivo"
	
	var resultado = determinar_resultado_actual_mejorado(progreso_real)
	return "Cocinando: {ingrediente} ({estado})\nProgreso: {progreso}% -> {resultado}".format({
		"ingrediente": ingrediente_actual,
		"estado": estado_actual_ingrediente,
		"progreso": int(progreso_real * 100),
		"resultado": resultado["nombre"]
	})

# NUEVA FUNCIÓN: Forzar resultado específico (útil para debug)
func forzar_resultado(progreso_forzado: float):
	if minijuego_ya_completado:
		return
	
	progreso_real = clamp(progreso_forzado, 0.0, 1.0)
	print("🔧 Progreso forzado a:", int(progreso_real * 100), "%")
	actualizar_ui_tiempo_real()

# Señal para manejar cuando se presiona ESC (delegar a EstacionCocina)
func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel") and visible:
		print("🎮 ESC presionado en UI_Cocinar - Delegando a estación...")
		# Permitir que EstacionCocina maneje el cierre
		get_viewport().set_input_as_handled()
