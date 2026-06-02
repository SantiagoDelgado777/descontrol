extends Area2D
class_name Ingrediente

@export var nombre: String
@export var tipo_interaccion: int
@export var estado: String = "crudo"
@export var calidad: int = 0  # 0=Óptimo, 1=Aceptable, 2=Crudo, 3=Quemado, 4=Pasado

# Texturas directamente exportadas - TODAS LAS NECESARIAS
@export var texture_crudo: Texture2D
@export var texture_cortado: Texture2D
@export var texture_cocinado: Texture2D
@export var texture_derretida: Texture2D
@export var texture_hervido: Texture2D
@export var texture_listo: Texture2D

# NUEVAS TEXTURAS PARA CALIDAD
@export var texture_quemado: Texture2D
@export var texture_pasado: Texture2D

@onready var sprite = $Sprite2D

# ENUM de calidades
enum Calidad {
	OPTIMO = 0,     # ⭐ Perfecto
	ACEPTABLE = 1,  # ✅ Comestible  
	CRUDO = 2,      # 🥶 No se cocinó suficiente
	QUEMADO = 3,    # 🔥 Demasiado cocido
	PASADO = 4      # 💀 Demasiado tiempo fuera de temperatura
}

func _ready():
	add_to_group("ingrediente")
	
	# CONFIGURACIÓN PARA ESTAR SIEMPRE ENCIMA
	z_index = 10
	if sprite:
		sprite.z_index = 11
	
	actualizar_sprite_visual()

# FUNCIÓN ACTUALIZADA CON CALIDAD
func actualizar_estado(nuevo_estado: String, nueva_calidad: int = Calidad.OPTIMO):
	estado = nuevo_estado
	calidad = nueva_calidad
	print("🔄 ", nombre, " ahora está: ", estado, " (Calidad: ", _get_nombre_calidad(calidad), ")")
	actualizar_sprite_visual()
	
func _get_nombre_calidad(nivel_calidad: int) -> String:
	match nivel_calidad:
		Calidad.OPTIMO: return "ÓPTIMO"
		Calidad.ACEPTABLE: return "ACEPTABLE"
		Calidad.CRUDO: return "CRUDO"
		Calidad.QUEMADO: return "QUEMADO"
		Calidad.PASADO: return "PASADO"
		_: return "DESCONOCIDO"

# FUNCIÓN MEJORADA CON SISTEMA DE CALIDAD
func actualizar_sprite_visual():
	var texture = null
	
	# PRIMERO VERIFICAR CALIDAD - tiene prioridad
	match calidad:
		Calidad.QUEMADO:
			texture = texture_quemado if texture_quemado else texture_cocinado
			sprite.modulate = Color(0.5, 0.0, 0.0)  # DARK_RED corregido
		Calidad.PASADO:
			texture = texture_pasado if texture_pasado else texture_cocinado
			sprite.modulate = Color(0.3, 0.3, 0.3)  # DARK_GRAY corregido
		Calidad.CRUDO:
			texture = texture_crudo
			sprite.modulate = Color(0.7, 0.7, 1.0)  # LIGHT_BLUE corregido
		Calidad.ACEPTABLE:
			sprite.modulate = Color(1.0, 1.0, 0.7)  # LIGHT_YELLOW corregido
		Calidad.OPTIMO:
			sprite.modulate = Color.WHITE

	# Si no hay textura específica de calidad, usar las normales
	if not texture:
		match estado:
			"crudo": texture = texture_crudo
			"cortado": texture = texture_cortado
			"cocinado": texture = texture_cocinado
			"hervido": texture = texture_hervido
			"quemado": texture = texture_quemado
	
	if texture:
		sprite.texture = texture

# NUEVA FUNCIÓN PARA COLORES SEGÚN CALIDAD
func aplicar_color_por_calidad():
	match calidad:
		Calidad.QUEMADO:
			sprite.modulate = Color(0.5, 0.0, 0.0)  # DARK_RED
		Calidad.PASADO:
			sprite.modulate = Color(0.3, 0.3, 0.3)  # DARK_GRAY
		Calidad.CRUDO:
			sprite.modulate = Color(0.7, 0.7, 1.0)  # LIGHT_BLUE
		Calidad.ACEPTABLE:
			sprite.modulate = Color(1.0, 1.0, 0.7)  # LIGHT_YELLOW
		Calidad.OPTIMO:
			sprite.modulate = Color.WHITE
		_:
			sprite.modulate = Color.WHITE

# FUNCIÓN PARA OBTENER EL ID COMPLETO DEL INGREDIENTE (usado en recetas)
func get_id_completo() -> String:
	# Solo usamos nombre + estado para el ID (sin calidad)
	# La calidad se maneja por separado para determinar el resultado final del platillo
	
	# Para ingredientes cortados: nombre + "_cortado"
	if estado == "cortado":
		return nombre + "_cortado"
	
	# Para ingredientes cocinados: nombre + "_cocinado" 
	if estado == "cocinado":
		return nombre + "_cocinado"
	
	# Para ingredientes hervidos: nombre + "_hervido"
	if estado == "hervido":
		return nombre + "_hervido"
	
	# Para ingredientes derretidos: nombre + "_derretida"
	if estado == "derretida":
		return nombre + "_derretida"
	
	# Para ingredientes listos (sin procesar): nombre + "_listo"  
	if estado == "listo":
		return nombre + "_listo"
	
	# Para ingredientes crudos: nombre + "_crudo"
	if estado == "crudo":
		return nombre + "_crudo"
	
	# Fallback: nombre + "_" + estado
	return nombre + "_" + estado

# NUEVA FUNCIÓN: Obtener la calidad del ingrediente
func get_calidad() -> int:
	return calidad

# FUNCIÓN PARA VERIFICAR SI ES INGREDIENTE VÁLIDO (no quemado/pasado)
func es_comestible() -> bool:
	return calidad != Calidad.QUEMADO and calidad != Calidad.PASADO

# FUNCIÓN PARA VERIFICAR SI ES INGREDIENTE DE ALTA CALIDAD
func es_optimo() -> bool:
	return calidad == Calidad.OPTIMO

# MANTENER FUNCIONES EXISTENTES CON MEJORAS
func puede_tener_estado(estado_a_verificar: String) -> bool:
	match estado_a_verificar:
		"crudo":
			return texture_crudo != null
		"cortado":
			return texture_cortado != null
		"cocinado":
			return texture_cocinado != null
		"derretida":
			return texture_derretida != null
		"hervido":
			return texture_hervido != null
		"listo":
			return texture_listo != null
		"quemado":
			return texture_quemado != null
		"pasado":
			return texture_pasado != null
		_:
			return false

# Función para cuando el ingrediente es soltado
func cuando_es_soltado():
	z_index = 10
	if sprite:
		sprite.z_index = 11

# Función para cuando el ingrediente es agarrado
func cuando_es_agarrado():
	z_index = 100
	if sprite:
		sprite.z_index = 101
	
	# Mostrar subtítulo al agarrar
	mostrar_subtitulo_interaccion()

# NUEVA FUNCIÓN: Resetear calidad (útil para reinicios)
func resetear_calidad():
	calidad = Calidad.OPTIMO
	actualizar_sprite_visual()

# NUEVA FUNCIÓN: Obtener icono de calidad para UI
func get_icono_calidad() -> String:
	match calidad:
		Calidad.OPTIMO: return "⭐"
		Calidad.ACEPTABLE: return "✅"
		Calidad.CRUDO: return "🥶"
		Calidad.QUEMADO: return "🔥"
		Calidad.PASADO: return "💀"
		_: return "❓"

# NUEVA FUNCIÓN: Obtener información completa del ingrediente
func get_info() -> String:
	return nombre + " (" + estado + ") - Calidad: " + _get_nombre_calidad(calidad)

# Función para debug
func _input(event):
	if event.is_action_pressed("ui_select"):  # F1
		print("=== DEBUG INGREDIENTE ===")
		print("Nombre: ", nombre)
		print("Estado: ", estado)
		print("Calidad: ", _get_nombre_calidad(calidad))
		print("ID Completo: ", get_id_completo())
		print("Es comestible: ", es_comestible())
		print("Es óptimo: ", es_optimo())
		print("Posición: ", global_position)

func mostrar_subtitulo_interaccion():
	var texto = ""
	
	match estado:
		"crudo":
			texto = nombre + " - Crudo"
		"cortado":
			texto = nombre + " - Cortado"
		"cocinado":
			texto = nombre + " - Cocinado"
		"hervido":
			texto = nombre + " - Hervido"
		"derretida":
			texto = nombre + " - Derretido"
		"quemado":
			texto = nombre + " - ¡Quemado!"
		"pasado":
			texto = nombre + " - En mal estado"
		_:
			texto = nombre + " - " + estado
	
	# Añadir calidad al subtítulo
	match calidad:
		Calidad.OPTIMO:
			texto += " ⭐ Óptimo"
		Calidad.ACEPTABLE:
			texto += " ✅ Aceptable"
		Calidad.CRUDO:
			texto += " 🥶 Crudo"
		Calidad.QUEMADO:
			texto += " 🔥 Quemado"
		Calidad.PASADO:
			texto += " 💀 Pasado"
	
	# SubtitleManager.display(texto, 3.0)  # Descomenta si tienes SubtitleManager
	print("📢 ", texto)  # Fallback temporal
