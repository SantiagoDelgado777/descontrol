extends Control
class_name UITiempoEconomia

@onready var label_tiempo = $LabelTiempo
@onready var label_dia = $LabelDia
@onready var label_ganancias = $LabelGanancias
@onready var barra_tiempo = $BarraTiempo
@onready var panel_resultados = $PanelResultados
@onready var label_resultados = $PanelResultados/LabelResultados
@onready var boton_continuar = $PanelResultados/BotonContinuar

var sistema_tiempo: SistemaTiempoEconomia

func _ready():
	panel_resultados.hide()
	boton_continuar.pressed.connect(_on_boton_continuar_pressed)

func configurar(sistema: SistemaTiempoEconomia):
	sistema_tiempo = sistema
	sistema.tiempo_actualizado.connect(_on_tiempo_actualizado)
	sistema.dia_completado.connect(_on_dia_completado)
	sistema.platillo_vendido.connect(_on_platillo_vendido)
	
	actualizar_ui_dia()

func _on_tiempo_actualizado(segundos_restantes: int):
	label_tiempo.text = sistema_tiempo.get_tiempo_formateado()
	barra_tiempo.value = (segundos_restantes / sistema_tiempo.tiempo_por_nivel) * 100
	
	# Cambiar color según el tiempo restante
	if segundos_restantes <= 10:
		label_tiempo.modulate = Color.RED
	elif segundos_restantes <= 30:
		label_tiempo.modulate = Color.YELLOW
	else:
		label_tiempo.modulate = Color.WHITE

func _on_dia_completado(platos_vendidos: int, ganancias_totales: int, platos_preparados: int):
	mostrar_resultados(platos_vendidos, ganancias_totales, platos_preparados)

func _on_platillo_vendido(nombre_platillo: String, calidad: int, ganancia: int):
	# Efecto visual cuando se vende un platillo
	var efecto = Label.new()
	efecto.text = "+$" + str(ganancia)
	efecto.add_theme_font_size_override("font_size", 20)
	efecto.add_theme_color_override("font_color", Color.GREEN)
	efecto.position = Vector2(500, 300)
	add_child(efecto)
	
	var tween = create_tween()
	tween.tween_property(efecto, "position:y", efecto.position.y - 50, 0.5)
	tween.tween_property(efecto, "modulate:a", 0.0, 0.5)
	tween.tween_callback(efecto.queue_free)

func mostrar_resultados(platos_vendidos: int, ganancias: int, platos_preparados: int):
	var texto = "DÍA COMPLETADO!\n\n"
	texto += "📊 RESULTADOS:\n"
	texto += "Platos preparados: " + str(platos_preparados) + "\n"
	texto += "Platos vendidos: " + str(platos_vendidos) + "\n"
	texto += "Ganancias: $" + str(ganancias) + "\n\n"
	texto += "Día: " + sistema_tiempo.obtener_nombre_dia(sistema_tiempo.dia_actual) + "\n"
	texto += "Multiplicador: x" + str(sistema_tiempo.multiplicador_dia[sistema_tiempo.dia_actual]) + "\n\n"
	texto += "Presiona CONTINUAR para el siguiente día"
	
	label_resultados.text = texto
	panel_resultados.show()

func _on_boton_continuar_pressed():
	panel_resultados.hide()
	sistema_tiempo.avanzar_dia()
	sistema_tiempo.iniciar_nivel()
	actualizar_ui_dia()

func actualizar_ui_dia():
	label_dia.text = "Día: " + sistema_tiempo.obtener_nombre_dia(sistema_tiempo.dia_actual)
	label_ganancias.text = "Ganancias: $" + str(sistema_tiempo.ganancias_totales)
