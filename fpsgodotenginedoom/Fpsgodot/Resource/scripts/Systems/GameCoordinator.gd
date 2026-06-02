# res://Resource/scripts/Systems/GameCoordinator.gd
extends Node
class_name GameCoordinator

# Señales de coordinación
signal systems_initialized
signal systems_shutdown

# Referencias a sistemas principales
var signal_manager: SignalManager
var save_system: SaveSystem
var global_manager: GLOBAL
var pause_manager: PauseManager
var bucle_manager: BucleManager

# Estados
var initialization_complete: bool = false
var initialization_in_progress: bool = false

func _ready():
	print("🎮 GameCoordinator iniciando...")
	await get_tree().process_frame
	initialize_systems()

func initialize_systems():
	if initialization_in_progress:
		return
	
	initialization_in_progress = true
	print("🔄 Inicializando sistemas en orden...")
	
	# 1. SignalManager primero (coordinación)
	await initialize_signal_manager()
	
	# 2. GLOBAL (datos globales)
	await initialize_global_manager()
	
	# 3. SaveSystem (persistencia)
	await initialize_save_system()
	
	# 4. PauseManager (control de pausa)
	await initialize_pause_manager()
	
	# 5. BucleManager (gestión de bucles)
	await initialize_bucle_manager()
	
	initialization_complete = true
	initialization_in_progress = false
	
	print("✅ Todos los sistemas inicializados correctamente")
	systems_initialized.emit()

func initialize_signal_manager() -> void:
	print("📡 Inicializando SignalManager...")
	signal_manager = SignalManager.new()
	get_tree().root.add_child(signal_manager)
	await get_tree().process_frame
	print("✅ SignalManager listo")

func initialize_global_manager() -> void:
	print("🌍 Inicializando GLOBAL...")
	global_manager = GLOBAL.new()
	get_tree().root.add_child(global_manager)
	await get_tree().process_frame
	print("✅ GLOBAL listo")

func initialize_save_system() -> void:
	print("💾 Inicializando SaveSystem...")
	save_system = SaveSystem.new()
	get_tree().root.add_child(save_system)
	await get_tree().process_frame
	print("✅ SaveSystem listo")

func initialize_pause_manager() -> void:
	print("⏸️ Inicializando PauseManager...")
	pause_manager = PauseManager.new()
	get_tree().root.add_child(pause_manager)
	await get_tree().process_frame
	print("✅ PauseManager listo")

func initialize_bucle_manager() -> void:
	print("🔄 Inicializando BucleManager...")
	bucle_manager = BucleManager.new()
	get_tree().root.add_child(bucle_manager)
	await get_tree().process_frame
	print("✅ BucleManager listo")

func are_all_systems_ready() -> bool:
	return (signal_manager != null and 
			global_manager != null and 
			save_system != null and 
			pause_manager != null and 
			bucle_manager != null and 
			initialization_complete)

func get_system_status() -> Dictionary:
	return {
		"signal_manager": signal_manager != null,
		"global_manager": global_manager != null,
		"save_system": save_system != null,
		"pause_manager": pause_manager != null,
		"bucle_manager": bucle_manager != null,
		"initialization_complete": initialization_complete
	}

func shutdown_systems():
	print("🔄 Apagando sistemas...")
	systems_shutdown.emit()
