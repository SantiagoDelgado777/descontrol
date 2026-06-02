extends Node

signal money_updated(amount: int)
signal game_paused
signal game_resumed
signal player_died

static var instance: Node

enum GameMode { NEW_GAME, LOADED_GAME, RESPAWN }
var difficulty_mode: int = 1  # 0=CASUAL, 1=NORMAL, 2=HARDCORE
var is_loading_save: bool = false:
	set(value):
		is_loading_save = value
		print("🌍 GLOBAL.is_loading_save = ", value)

var current_game_mode: GameMode = GameMode.NEW_GAME
var is_game_over: bool = false
var score: int = 0
var credits: int = 1
var health: int = 100
var current_level: int = 1
var ammo: int = 10
var axis: Vector2
var player_lives: int = 1

var global_money: int = 0:
	set(value):
		global_money = max(value, 0)
		money_updated.emit(global_money)
	get:
		return global_money

var map_system: MapSystem
var player_reference: Node3D
var objectives: Array = []
var pause_menu_loaded: bool = false
var datos_fps: Dictionary = {}
var datos_cocina: Dictionary = {}
var datos_entrega: Dictionary = {}

const MAX_STACK_SIZE: int = 64
var INGREDIENT_STACKS: Dictionary = {}

var bucle_states: Dictionary = {
	"fps": {},
	"cocina": {},
	"entrega": {}
}

var bucle_earnings: Dictionary = {
	"fps": 0,
	"cocina": 0,
	"entrega": 0
}

var is_respawning: bool = false
var current_checkpoint_position: Vector3
var current_level_path: String = "res://Resource/Maps/presentacion/nivelnieve.tscn"

var last_death_money_loss: int = 0

func _ready():
	instance = self
	print("🌍 GLOBAL Manager inicializado - Modo dificultad: ", difficulty_mode)
	money_updated.connect(_on_global_money_updated)

# ===== SISTEMA DE STACKS =====
func agregar_ingrediente(ingrediente: String, cantidad: int = 1) -> bool:
	if ingrediente == null or ingrediente.strip_edges().is_empty() or cantidad <= 0:
		return false
	
	if ingrediente in INGREDIENT_STACKS:
		var stack_actual = INGREDIENT_STACKS[ingrediente]
		var nuevo_total = stack_actual + cantidad
		
		if nuevo_total > MAX_STACK_SIZE:
			INGREDIENT_STACKS[ingrediente] = MAX_STACK_SIZE
			return false
		else:
			INGREDIENT_STACKS[ingrediente] = nuevo_total
			return true
	else:
		if cantidad > MAX_STACK_SIZE:
			INGREDIENT_STACKS[ingrediente] = MAX_STACK_SIZE
			return true
		else:
			INGREDIENT_STACKS[ingrediente] = cantidad
			return true

func usar_ingrediente(ingrediente: String, cantidad: int = 1) -> bool:
	if not tiene_ingrediente(ingrediente, cantidad):
		return false
	
	var stack_actual = INGREDIENT_STACKS[ingrediente]
	var nuevo_total = stack_actual - cantidad
	
	if nuevo_total <= 0:
		INGREDIENT_STACKS.erase(ingrediente)
	else:
		INGREDIENT_STACKS[ingrediente] = nuevo_total
	
	return true

func tiene_ingrediente(ingrediente: String, cantidad: int = 1) -> bool:
	return ingrediente in INGREDIENT_STACKS and INGREDIENT_STACKS[ingrediente] >= cantidad

func get_cantidad_ingrediente(ingrediente: String) -> int:
	return INGREDIENT_STACKS.get(ingrediente, 0)

# ===== CONTROL DE MOUSE =====
func set_mouse_for_gameplay():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func set_mouse_for_ui():
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func set_mouse_for_main_menu():
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func set_mouse_for_kitchen_gameplay():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func set_mouse_for_kitchen_ui():
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func set_mouse_for_kitchen_minigames():
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func set_mouse_for_kitchen_default():
	set_mouse_for_kitchen_gameplay()

# ===== SISTEMA DE MAPA =====
func register_map_system(map_instance: MapSystem):
	map_system = map_instance
	if player_reference and map_system:
		map_system.set_player_reference(player_reference)

func register_player(player: Node3D):
	player_reference = player
	if map_system:
		map_system.set_player_reference(player_reference)

func add_map_objective(world_position: Vector3, objective_name: String):
	var objective_data = {
		"position": world_position,
		"name": objective_name
	}
	objectives.append(objective_data)
	
	if map_system:
		var objective_texture = preload("res://icon.svg")
		map_system.add_objective_marker(world_position, objective_texture)

func clear_map_objectives():
	objectives.clear()
	if map_system:
		map_system.clear_objective_markers()

# ===== RESETEO GENERAL =====
func resetear_todo():
	datos_fps.clear()
	datos_cocina.clear()
	INGREDIENT_STACKS.clear()
	score = 0
	credits = 1
	health = 100
	current_level = 1
	ammo = 10
	player_lives = 1
	global_money = 0
	objectives.clear()

# ===== SISTEMA DE DINERO =====
func add_money_global(amount: int, source: String = "unknown"):
	if amount <= 0:
		return
	
	global_money += amount
	
	match source.to_lower():
		"fps", "combate", "enemigo":
			bucle_earnings["fps"] += amount
		"cocina", "cocina_dia", "cocina_platillo":
			bucle_earnings["cocina"] += amount
		"entrega", "delivery", "pedido":
			bucle_earnings["entrega"] += amount

func get_global_money() -> int:
	return global_money

func set_global_money(amount: int):
	global_money = amount

func spend_global_money(amount: int) -> bool:
	if global_money >= amount:
		global_money -= amount
		return true
	return false

# ===== COSTOS DE BUCLES =====
func pay_bucle_entry_cost(bucle_destino: String) -> bool:
	var cost = get_bucle_entry_cost(bucle_destino)
	return spend_global_money(cost)

func pay_bucle_exit_cost(bucle_origen: String) -> bool:
	var cost = get_bucle_exit_cost(bucle_origen)
	return spend_global_money(cost)

func get_bucle_entry_cost(bucle: String) -> int:
	var costs = {
		"fps": 1,
		"cocina": 1,
		"entrega": 1
	}
	return costs.get(bucle.to_lower(), 1)

func get_bucle_exit_cost(bucle: String) -> int:
	var costs = {
		"fps": 1,
		"cocina": 1,
		"entrega": 1
	}
	return costs.get(bucle.to_lower(), 1)

# ===== ESTADOS DE BUCLES =====
func save_bucle_state(bucle_name: String, state_data: Dictionary):
	bucle_states[bucle_name] = state_data.duplicate(true)

func load_bucle_state(bucle_name: String) -> Dictionary:
	return bucle_states.get(bucle_name, {}).duplicate(true)

# ===== SISTEMA DE RESPAWN =====
func set_is_respawning(value: bool):
	is_respawning = value

func set_checkpoint(pos: Vector3, level_path: String):
	current_checkpoint_position = pos
	current_level_path = level_path

# ===== SISTEMA DE MUERTE =====
func set_last_death_money_loss(amount: int):
	last_death_money_loss = amount
	print("💰 GLOBAL: Dinero perdido guardado: ", amount)

func get_last_death_money_loss() -> int:
	return last_death_money_loss

# ===== FUNCIONES DE CARGA =====
func set_is_loading_save(value: bool):
	is_loading_save = value

func _on_global_money_updated(amount: int):
	pass

# ===== RESETEO DE ESTADO DE JUEGO =====
func reset_game_state():
	"""Reinicia el estado del juego para una partida nueva"""
	resetear_todo()
	print("🔄 GLOBAL: Estado de juego reiniciado")

# ===== FUNCIÓN PARA RESET COMPLETO EN HARDCORE =====
func hardcore_full_reset():
	"""Reset completo para modo Hardcore"""
	print("💀 GLOBAL: Hardcore full reset")
	
	# Resetear dinero
	global_money = 0
	
	# Resetear flags
	is_game_over = false
	is_respawning = false
	is_loading_save = false
	
	# Resetear modo de juego
	current_game_mode = GameMode.NEW_GAME
	
	# Resetear todo lo demás
	resetear_todo()
	
	print("✅ GLOBAL: Hardcore reset completado")
