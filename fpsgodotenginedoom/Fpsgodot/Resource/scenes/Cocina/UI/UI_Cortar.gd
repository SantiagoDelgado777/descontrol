extends Control

signal minijuego_completado
signal minijuego_fallido

@onready var puntos_corte = $PuntosCorte
@onready var progress_bar = $ProgressBar
@onready var ingrediente_node = $Node2D
@onready var animated_sprite = $Node2D/Ingredientes
@onready var label_instrucciones = $LabelInstrucciones

var ingrediente_actual: String = ""
var puntos_restantes: int = 0
var puntos_totales: int = 4
var tiempo_limite: float = 8.0
var timer: Timer
var cortando_activo: bool = false
var tiempo_inicio: float = 0.0

# SISTEMA DE CALIDAD POR VELOCIDAD
var calidad_resultado: int = 0
var tiempos_corte: Array[float] = []

enum Calidad {
	OPTIMO = 0,
	ACEPTABLE = 1,  
	CRUDO = 2,
	QUEMADO = 3,
	PASADO = 4
}

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 1000
	hide()
	
	timer = Timer.new()
	timer.wait_time = tiempo_limite
	timer.one_shot = true
	timer.timeout.connect(_on_tiempo_agotado)
	add_child(timer)

func mostrar(nombre_ingrediente: String):
	ingrediente_actual = nombre_ingrediente.to_lower()
	cortando_activo = false
	tiempos_corte.clear()
	tiempo_inicio = Time.get_ticks_msec()
	
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	match nombre_ingrediente:
		"Cebolla":
			puntos_totales = 4
			animated_sprite.play("cebolla")
			label_instrucciones.text = "¡Corta la cebolla en 4 partes!"
		"Jitomate":
			puntos_totales = 3
			animated_sprite.play("jitomate")
			label_instrucciones.text = "¡Corta el jitomate en 3 partes!"
		"Lechuga":
			puntos_totales = 6
			animated_sprite.play("lechuga")
			label_instrucciones.text = "¡Pica la lechuga en 6 partes!"
		_:
			puntos_totales = 4
			animated_sprite.play("default")
	
	generar_patron_corte()
	puntos_restantes = puntos_totales
	progress_bar.max_value = puntos_totales
	progress_bar.value = 0
	calidad_resultado = Calidad.OPTIMO
	
	timer.start()
	z_index = 1000
	show()

func generar_patron_corte():
	for punto in puntos_corte.get_children():
		punto.queue_free()
	
	var viewport_size = get_viewport_rect().size
	var centro_pantalla = viewport_size / 2
	
	for i in range(puntos_totales):
		var angulo = (2 * PI * i) / puntos_totales
		var radio = min(viewport_size.x, viewport_size.y) * 0.2
		var punto_pos = Vector2(cos(angulo), sin(angulo)) * radio + centro_pantalla
		
		var punto = TextureRect.new()
		punto.texture = preload("res://Resource/assets/UI/punto_corte.png")
		punto.position = punto_pos - Vector2(8, 8)
		punto.size = Vector2(16, 16)
		punto.name = "Punto_" + str(i)
		
		puntos_corte.add_child(punto)
	
	if ingrediente_node:
		ingrediente_node.position = centro_pantalla - Vector2(0, 100)
	
	if progress_bar:
		progress_bar.position = Vector2(centro_pantalla.x - progress_bar.size.x / 2, centro_pantalla.y + 150)
	
	if label_instrucciones:
		label_instrucciones.position = Vector2(centro_pantalla.x - label_instrucciones.size.x / 2, centro_pantalla.y - 200)

func _input(event):
	if not visible:
		return
	
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var click_pos = get_global_mouse_position()
		verificar_click_corte(click_pos)

func verificar_click_corte(click_pos: Vector2):
	var tiempo_actual = Time.get_ticks_msec()
	
	for punto in puntos_corte.get_children():
		if punto.visible:
			var punto_rect = Rect2(punto.global_position, punto.size)
			if punto_rect.has_point(click_pos):
				# CALCULAR VELOCIDAD DE ESTE CORTE
				var tiempo_transcurrido = (tiempo_actual - tiempo_inicio) / 1000.0
				tiempos_corte.append(tiempo_transcurrido)
				
				punto.hide()
				puntos_restantes -= 1
				progress_bar.value = puntos_totales - puntos_restantes
				
				crear_efecto_corte(punto.global_position + punto.size / 2)
				animar_corte()
				
				if puntos_restantes <= 0:
					completar_corte()
				break

func animar_corte():
	if cortando_activo:
		return
	
	cortando_activo = true
	
	var animacion_cortando = ingrediente_actual + "_cortando"
	if animated_sprite.sprite_frames.has_animation(animacion_cortando):
		animated_sprite.play(animacion_cortando)
		await animated_sprite.animation_finished
		
		if puntos_restantes > 0:
			animated_sprite.play(ingrediente_actual)
		
		cortando_activo = false
	else:
		var tween = create_tween()
		tween.tween_property(animated_sprite, "scale", Vector2(1.1, 1.1), 0.1)
		tween.tween_property(animated_sprite, "scale", Vector2(1.0, 1.0), 0.1)
		cortando_activo = false

func completar_corte():
	timer.stop()
	
	# CALCULAR CALIDAD BASADA EN VELOCIDAD
	calcular_calidad_por_velocidad()
	
	var animacion_picada = ingrediente_actual + "_picada"
	if animated_sprite.sprite_frames.has_animation(animacion_picada):
		animated_sprite.play(animacion_picada)
	else:
		animated_sprite.play("default")
	
	mostrar_mensaje_calidad()
	
	await get_tree().create_timer(1.5).timeout
	minijuego_completado.emit()
	hide()

func calcular_calidad_por_velocidad():
	if tiempos_corte.size() < 2:
		calidad_resultado = Calidad.ACEPTABLE
		return
	
	# Calcular velocidad promedio entre cortes
	var velocidad_promedio = 0.0
	for i in range(1, tiempos_corte.size()):
		velocidad_promedio += (tiempos_corte[i] - tiempos_corte[i-1])
	
	velocidad_promedio /= (tiempos_corte.size() - 1)
	
	# Más rápido = mejor calidad
	if velocidad_promedio < 0.5:  # Muy rápido
		calidad_resultado = Calidad.OPTIMO
	elif velocidad_promedio < 1.0:  # Rápido
		calidad_resultado = Calidad.ACEPTABLE
	elif velocidad_promedio < 1.5:  # Normal
		calidad_resultado = Calidad.ACEPTABLE
	else:  # Lento
		calidad_resultado = Calidad.CRUDO

func mostrar_mensaje_calidad():
	var mensaje = Label.new()
	
	match calidad_resultado:
		Calidad.OPTIMO:
			mensaje.text = "⭐ CORTE PERFECTO!"
			mensaje.add_theme_color_override("font_color", Color.GOLD)
		Calidad.ACEPTABLE:
			mensaje.text = "✅ BUEN CORTE"
			mensaje.add_theme_color_override("font_color", Color.GREEN)
		Calidad.CRUDO:
			mensaje.text = "🥶 CORTE LENTO"
			mensaje.add_theme_color_override("font_color", Color.SKY_BLUE)
		_:
			mensaje.text = "✅ CORTE COMPLETADO"
			mensaje.add_theme_color_override("font_color", Color.WHITE)
	
	mensaje.add_theme_font_size_override("font_size", 24)
	
	var viewport_size = get_viewport_rect().size
	mensaje.position = Vector2(viewport_size.x / 2 - 100, viewport_size.y / 2 + 50)
	mensaje.size = Vector2(200, 30)
	
	add_child(mensaje)
	
	var tween = create_tween()
	tween.tween_interval(1.0)
	tween.tween_property(mensaje, "modulate:a", 0.0, 0.5)
	tween.tween_callback(mensaje.queue_free)

func crear_efecto_corte(posicion: Vector2):
	var efecto = TextureRect.new()
	efecto.texture = preload("res://Resource/assets/UI/efecto_corte.png")
	efecto.global_position = posicion
	efecto.size = Vector2(32, 32)
	efecto.z_index = 1001
	add_child(efecto)
	
	var tween = create_tween()
	tween.tween_property(efecto, "scale", Vector2(1.5, 1.5), 0.2)
	tween.tween_property(efecto, "modulate:a", 0.0, 0.3)
	tween.tween_callback(efecto.queue_free)

func _on_tiempo_agotado():
	calidad_resultado = Calidad.PASADO
	minijuego_fallido.emit()
	
	var mensaje_fallo = Label.new()
	mensaje_fallo.text = "¡Demasiado lento!"
	mensaje_fallo.add_theme_color_override("font_color", Color.RED)
	mensaje_fallo.add_theme_font_size_override("font_size", 32)
	
	var viewport_size = get_viewport_rect().size
	mensaje_fallo.position = Vector2(viewport_size.x / 2 - 100, viewport_size.y / 2 + 50)
	mensaje_fallo.size = Vector2(200, 50)
	
	add_child(mensaje_fallo)
	
	await get_tree().create_timer(1.5).timeout
	hide()

func ocultar():
	for punto in puntos_corte.get_children():
		punto.queue_free()
	timer.stop()
	cortando_activo = false
	hide()
