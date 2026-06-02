extends Node
# Singleton para compartir datos entre escenas - SIN class_name para autoload

# Datos del jugador FPS
var datos_fps: Dictionary = {}

# Sistema de ingredientes global
var ingredientes_recolectados: Array[String] = []

# Datos de la cocina
var datos_cocina: Dictionary = {}

func _ready():
	print("🌍 DatosGlobales inicializado")
	set_process(false)
	set_physics_process(false)

func set_datos_fps(datos: Dictionary):
	datos_fps = datos
	print("📊 Datos FPS establecidos: ", datos)

func get_datos_fps() -> Dictionary:
	return datos_fps.duplicate()

func set_datos_cocina(datos: Dictionary):
	datos_cocina = datos
	print("🍳 Datos Cocina establecidos: ", datos)

func get_datos_cocina() -> Dictionary:
	return datos_cocina.duplicate()

func agregar_ingrediente(ingrediente: String):
	if not ingrediente in ingredientes_recolectados:
		ingredientes_recolectados.append(ingrediente)
		print("➕ Ingrediente agregado globalmente: ", ingrediente)

func get_ingredientes_recolectados() -> Array[String]:
	return ingredientes_recolectados.duplicate()

func limpiar_ingredientes():
	ingredientes_recolectados.clear()
	print("🧹 Ingredientes globales limpiados")

func resetear_todo():
	datos_fps.clear()
	datos_cocina.clear()
	ingredientes_recolectados.clear()
	print("🔄 Todos los datos globales reseteados")
func debug_datos_globales():
	print("=== DEBUG DATOS GLOBALES ===")
	print("Ingredientes recolectados: ", DatosGlobales.get_ingredientes_recolectados())
	print("Datos FPS: ", DatosGlobales.get_datos_fps())
	print("Datos Cocina: ", DatosGlobales.get_datos_cocina())
	print("=============================")
