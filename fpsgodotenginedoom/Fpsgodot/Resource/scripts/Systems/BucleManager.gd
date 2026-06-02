extends Node

enum BUCLE_ACTUAL { FPS = 0, COCINA = 1, ENTREGA = 2 }

var bucle_actual: int = BUCLE_ACTUAL.FPS
var ciclo_actual: int = 1
var ingredientes_recolectados: Array = []
var platillos_preparados: Array = []
var is_respawning: bool = false

signal bucle_cambiado(bucle_anterior: int, bucle_nuevo: int)
signal ciclo_completado(ciclo: int, ganancias: int)

func _ready():
	print("🔄 BucleManager inicializado - Ciclo: ", ciclo_actual)

func set_respawning_mode(active: bool):
	is_respawning = active
	
	if PauseManager:
		PauseManager.set_blocked(active)
	
	if GLOBAL:
		GLOBAL.set_is_respawning(active)

func iniciar_nuevo_ciclo():
	ciclo_actual += 1
	ingredientes_recolectados.clear()
	platillos_preparados.clear()
	cambiar_a_bucle(BUCLE_ACTUAL.FPS)

func cambiar_a_bucle(nuevo_bucle: int):
	var bucle_anterior = bucle_actual
	var bucle_origen_nombre = _nombre_bucle(bucle_anterior).to_lower()
	
	if not GLOBAL.pay_bucle_exit_cost(bucle_origen_nombre):
		return false
	
	var bucle_destino_nombre = _nombre_bucle(nuevo_bucle).to_lower()
	if not GLOBAL.pay_bucle_entry_cost(bucle_destino_nombre):
		return false
	
	bucle_actual = nuevo_bucle
	bucle_cambiado.emit(bucle_anterior, nuevo_bucle)
	
	var carga_exitosa = false
	match nuevo_bucle:
		BUCLE_ACTUAL.FPS:
			carga_exitosa = _cargar_escena_fps_seguro()
		BUCLE_ACTUAL.COCINA:
			carga_exitosa = _cargar_escena_cocina_seguro()
		BUCLE_ACTUAL.ENTREGA:
			carga_exitosa = _cargar_escena_entrega_seguro()
	
	if not carga_exitosa:
		bucle_actual = bucle_anterior
		return false
	
	return true

func _cargar_escena_fps_seguro() -> bool:
	var escena_fps = "res://Resource/Maps/presentacion/nivelnieve.tscn"
	
	if not ResourceLoader.exists(escena_fps):
		return false
	
	if PauseManager:
		PauseManager.cleanup()
	
	var error = get_tree().change_scene_to_file(escena_fps)
	if error != OK:
		return false
	
	GLOBAL.set_mouse_for_gameplay()
	
	# 🔥 SOLUCIÓN: Restaurar estado después de cargar la escena
	if SaveSystem and SaveSystem.current_slot > 0:
		call_deferred("_restaurar_estado_despues_de_carga")
	
	return true

func _restaurar_estado_despues_de_carga():
	await get_tree().create_timer(0.5).timeout
	
	var player = get_tree().get_first_node_in_group("Player")
	if not player:
		return
	
	print("🔄 BucleManager: Restaurando estado guardado...")
	
	# Volver a aplicar los datos guardados
	var save_data = SaveSystem.load_game(SaveSystem.current_slot)
	if not save_data.is_empty():
		SaveSystem.apply_all_data()
		print("✅ Estado restaurado correctamente")


func _cargar_escena_cocina_seguro() -> bool:
	var escena_cocina = "res://Resource/scenes/Cocina/Niveles/Nivel1.tscn"
	
	if not ResourceLoader.exists(escena_cocina):
		return false
	
	var error = get_tree().change_scene_to_file(escena_cocina)
	if error != OK:
		return false
	
	GLOBAL.set_mouse_for_kitchen_gameplay()
	return true

func _cargar_escena_entrega_seguro() -> bool:
	var escena_entrega = "res://Resource/scenes/level.tscn"
	
	if not ResourceLoader.exists(escena_entrega):
		return false
	
	var error = get_tree().change_scene_to_file(escena_entrega)
	if error != OK:
		return false
	
	GLOBAL.set_mouse_for_kitchen_gameplay()
	return true

func completar_bucle_fps(ingredientes: Array):
	ingredientes_recolectados = ingredientes.duplicate()
	
	if cambiar_a_bucle(BUCLE_ACTUAL.COCINA):
		print("🍳 Transición a cocina exitosa")
	else:
		print("❌ Falló la transición a cocina")

func completar_bucle_cocina(platillos: Array, ganancias_cocina: int):
	platillos_preparados = platillos.duplicate()
	GLOBAL.add_money_global(ganancias_cocina, "cocina")
	
	if cambiar_a_bucle(BUCLE_ACTUAL.ENTREGA):
		print("🚚 Transición a entrega exitosa")
	else:
		print("❌ Falló la transición a entrega")

func completar_bucle_entrega(ganancias_entrega: int):
	GLOBAL.add_money_global(ganancias_entrega, "entrega")
	
	var dinero_total_actual = GLOBAL.get_global_money()
	ciclo_completado.emit(ciclo_actual, dinero_total_actual)
	iniciar_nuevo_ciclo()

func obtener_estado_actual() -> Dictionary:
	return {
		"ciclo_actual": ciclo_actual,
		"bucle_actual": _nombre_bucle(bucle_actual),
		"dinero_total": GLOBAL.get_global_money(),
		"ingredientes_recolectados": ingredientes_recolectados.size(),
		"platillos_preparados": platillos_preparados.size()
	}

func _nombre_bucle(bucle: int) -> String:
	match bucle:
		BUCLE_ACTUAL.FPS: return "FPS"
		BUCLE_ACTUAL.COCINA: return "COCINA"
		BUCLE_ACTUAL.ENTREGA: return "ENTREGA"
		_: return "DESCONOCIDO"

func reiniciar_sistema():
	ciclo_actual = 1
	ingredientes_recolectados.clear()
	platillos_preparados.clear()
	bucle_actual = BUCLE_ACTUAL.FPS
