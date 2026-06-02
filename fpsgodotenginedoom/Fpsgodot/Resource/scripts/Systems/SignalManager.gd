# res://Resource/scripts/Systems/SignalManager.gd
extends Node

# Señales globales para coordinación entre sistemas
signal bucle_transition_started
signal bucle_transition_completed  
signal player_initialization_started
signal player_initialization_completed
signal save_operation_started
signal save_operation_completed
signal weapon_systems_ready

# Singleton instance
static var instance: SignalManager

# Estados del sistema
var is_bucle_transition_active: bool = false
var is_player_initializing: bool = false
var is_save_operation_active: bool = false

func _ready():
	instance = self
	print("✅ SignalManager inicializado (Singleton)")
	
	# Conectar señales internas para tracking de estado
	bucle_transition_started.connect(_on_bucle_transition_started)
	bucle_transition_completed.connect(_on_bucle_transition_completed)
	player_initialization_started.connect(_on_player_initialization_started)
	player_initialization_completed.connect(_on_player_initialization_completed)
	save_operation_started.connect(_on_save_operation_started)
	save_operation_completed.connect(_on_save_operation_completed)

#region MANEJADORES DE ESTADO
func wait_for_safe_player_initialization() -> void:
	"""Espera condiciones seguras para inicializar el Player"""
	print("🎮 SignalManager: Esperando condiciones seguras para Player...")
	
	var safe_conditions_met = false
	var attempts = 0
	var max_attempts = 50  # 5 segundos máximo
	
	while not safe_conditions_met and attempts < max_attempts:
		safe_conditions_met = can_initialize_player()
		
		if not safe_conditions_met:
			print("⏳ SignalManager: Condiciones no seguras, esperando... (", attempts + 1, "/", max_attempts, ")")
			await get_tree().create_timer(0.1).timeout
			attempts += 1
	
	if safe_conditions_met:
		print("✅ SignalManager: Condiciones seguras alcanzadas para Player")
	else:
		print("⚠️ SignalManager: Timeout - Inicializando Player de todas formas")

func register_system_ready(system_name: String) -> void:
	"""Registra que un sistema está listo"""
	print("✅ SignalManager: Sistema listo - ", system_name)
	
	# Emitir señal específica según el sistema
	match system_name:
		"weapon_systems":
			weapon_systems_ready.emit()
		"save_system":
			print("💾 SignalManager: SaveSystem reportado como listo")
		"pause_system":
			print("⏸️ SignalManager: PauseSystem reportado como listo")

func _on_bucle_transition_started():
	is_bucle_transition_active = true
	print("🔄 SignalManager: Transición de bucle INICIADA")

func _on_bucle_transition_completed():
	is_bucle_transition_active = false
	print("✅ SignalManager: Transición de bucle COMPLETADA")

func _on_player_initialization_started():
	is_player_initializing = true
	print("🎮 SignalManager: Inicialización de Player INICIADA")

func _on_player_initialization_completed():
	is_player_initializing = false
	print("✅ SignalManager: Inicialización de Player COMPLETADA")

func _on_save_operation_started():
	is_save_operation_active = true
	print("💾 SignalManager: Operación de guardado INICIADA")

func _on_save_operation_completed():
	is_save_operation_active = false
	print("✅ SignalManager: Operación de guardado COMPLETADA")
#endregion

#region FUNCIONES DE CONSULTA DE ESTADO
func can_initialize_player() -> bool:
	"""Verifica si es seguro inicializar el Player"""
	return not is_bucle_transition_active and not is_save_operation_active

func can_start_bucle_transition() -> bool:
	"""Verifica si es seguro iniciar transición de bucle"""
	return not is_player_initializing and not is_save_operation_active

func can_save_game() -> bool:
	"""Verifica si es seguro guardar el juego"""
	return not is_player_initializing and not is_bucle_transition_active

func get_system_status() -> Dictionary:
	"""Obtiene el estado actual de todos los sistemas"""
	return {
		"bucle_transition_active": is_bucle_transition_active,
		"player_initializing": is_player_initializing,
		"save_operation_active": is_save_operation_active
	}

func wait_for_safe_initialization() -> void:
	"""Espera hasta que sea seguro inicializar el Player"""
	var attempts = 0
	var max_attempts = 30  # Máximo 3 segundos
	
	while not can_initialize_player() and attempts < max_attempts:
		print("⏳ SignalManager: Esperando condiciones seguras... (", attempts + 1, "/", max_attempts, ")")
		await get_tree().create_timer(0.1).timeout
		attempts += 1
	
	if attempts >= max_attempts:
		print("⚠️ SignalManager: Timeout - Inicializando de todas formas")
	else:
		print("✅ SignalManager: Condiciones seguras alcanzadas")
#endregion

#region FUNCIONES ESTÁTICAS PARA ACCESO GLOBAL
static func transition_started():
	if instance:
		instance.bucle_transition_started.emit()

static func transition_completed():
	if instance:
		instance.bucle_transition_completed.emit()

static func player_init_started():
	if instance:
		instance.player_initialization_started.emit()

static func player_init_completed():
	if instance:
		instance.player_initialization_completed.emit()

static func save_started():
	if instance:
		instance.save_operation_started.emit()

static func save_completed():
	if instance:
		instance.save_operation_completed.emit()

static func weapons_ready():
	if instance:
		instance.weapon_systems_ready.emit()

static func is_system_busy() -> bool:
	"""Verifica si algún sistema está ocupado"""
	if instance:
		return (instance.is_bucle_transition_active or 
				instance.is_player_initializing or 
				instance.is_save_operation_active)
	return false

static func debug_status():
	"""Debug del estado del sistema"""
	if instance:
		var status = instance.get_system_status()
		print("=== 🔍 SIGNALMANAGER STATUS ===")
		for key in status:
			print("   ", key, ": ", status[key])
		print("================================")
	else:
		print("❌ SignalManager no disponible")
#endregion

func register_pause_system() -> void:
	"""Registra que el sistema de pausa está listo"""
	print("⏸️ SignalManager: PauseMenu reportado como listo")
	
	# Conectar señales del PauseMenu si está disponible
	if PauseMenu and PauseMenu.instance:
		print("✅ Conectando señales del PauseMenu...")
