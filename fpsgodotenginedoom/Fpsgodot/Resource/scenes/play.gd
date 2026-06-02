
extends CharacterBody3D
class_name Player



@export var player_config: PlayerConfig
signal ui_ready
signal crosshair_color_changed(color: Color)
signal health_updated(health_value)
signal shield_updated(shield_value)
signal money_updated(amount)
signal player_died
signal weapon_switched(weapon_data: Dictionary)
signal player_state_changed(state: String)
signal stamina_used(amount: float)
signal target_acquired(target_name: String, target_health: int, max_health: int)
signal target_updated(target_health: int)
signal target_lost()
signal ammo_updated(ammo_value: int, max_ammo_value: int)
signal reserve_ammo_updated(reserve_ammo_value: int, weapon_type: int)
signal weapon_changed(slot: int, weapon_data: Dictionary)
signal weapon_level_up(weapon_id: int, new_level: int)
signal weapon_experience_gained(weapon_id: int, exp_gained: int)
signal player_damage_updated(total_damage)
signal item_nearby_detected(item_name, item_description, can_pickup)
signal item_nearby_lost()
# 🔥 NUEVAS SEÑALES PARA INVENTARIO
signal inventory_updated(inventory_data: Array)
signal equipped_weapons_updated(weapons_data: Array)
#@onready var invincibility_component: InvincibilityComponent = $InvincibilityComponent
@onready var head = $Head
@onready var camera = $Head/Camera3D
@onready var gun = $Head/Gun
@onready var ray = $Head/Camera3D/RayCast3D
@onready var gun2d = $PlayerUI/GunBase/Gun
@onready var kick2d = $PlayerUI/GunBase/KickAnimations
@onready var guics16 = $PlayerUI
@onready var bloodanim = $ScreenBlood
@onready var shieldanim = $AnimationShield
@onready var collision_shape = $CollisionShape3D
@onready var weapon_manager: WeaponManager
@onready var movement_controller: MovementController
@onready var combat_system: CombatSystem
@onready var inventory_manager = $InventoryManager 
@onready var weapon_visuals: WeaponVisuals
@onready var targeting_system: TargetingSystem
@onready var head_bob_manager: Node
@onready var melee_ray = $Head/Camera3D/HitBox
@onready var healing_manager: HealingManager
@export var base_speed: float = 12.0
@export var current_speed_multiplier: float = 1.0
@export var SPEED: float = 6.0
@export var GRAVITY: float = 30.0
@export var JUMP_VELOCITY: float = 13.0
@export var mouse_sensitivity: float = 0.005
@export var gamepad_sensitivity: float = 2.0
@export var gamepad_deadzone: float = 0.2
var camera_original_position: Vector3
var camera_shake_trauma: float = 0.0
@export var camera_shake_decay: float = 2.0
@export var camera_shake_max_offset: float = 0.5

enum PlayerGameState {
	NORMAL,
	INVENTORY,
	SHOP,
	DEAD,
	CUTSCENE,
	PAUSED
}
var _initialization_phase: String = "STARTING"
var _initialization_complete: bool = false
var _has_pending_save_load: bool = false
var current_state: PlayerGameState = PlayerGameState.NORMAL
var is_switching_weapon: bool = false
var inventory_open: bool = false
var in_shop: bool = false
var BASE_SPEED: float = 0.0
var weapon_level_system: WeaponLevelSystem
var weapon_upgrade_system: Node
var _enemy_cache: Array = []
var _enemy_cache_timer: float = 0.0
var ultra_low_mode: bool = false
var blood_effects_enabled: bool = true
var particles_enabled: bool = true
var god_mode: bool = false
var voice_cooldown: float = 0.0
var voice_system: Node
const ENEMY_CACHE_INTERVAL: float = 0.5

func _ready():
	add_to_group("Player")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	# 🔥 NUEVO: Variables de control de inicialización
	var _initialization_phase = "STARTING"
	var _initialization_complete = false
	
	print("🎮 Player: Iniciando fase ", _initialization_phase)
	
	# Fase 1: Inicialización básica
	_initialization_phase = "BASIC_REFS"
	initialize_basic_references()
	
	# Fase 2: Todos los sistemas (tu código original)
	_initialization_phase = "ALL_SYSTEMS"
	initialize_all_systems()
	
	# Fase 3: Configuración del jugador
	_initialization_phase = "LOAD_CONFIG"
	load_player_configuration()
	
	# Fase 4: Configuración base
	BASE_SPEED = SPEED
	camera_original_position = camera.position if camera else Vector3.ZERO
	
	# Fase 5: UI inicial
	_initialization_phase = "FIRST_UI"
	force_first_ui_update()
	
	# 🔥 NUEVO: Marcar como completa ANTES de conectar sistemas de guardado
	_initialization_phase = "COMPLETE"
	_initialization_complete = true
	set_meta("initialization_complete", true)
	print("✅ Player: Inicialización completa - Listo para recoger items")
	
	# Fase 6: Sistemas diferidos (conexiones que pueden esperar)
	_initialization_phase = "DEFERRED_SYSTEMS"
	await connect_save_systems()  # Tu función original
	call_deferred("connect_enemy_signals")
	await get_tree().process_frame
	_detect_gamepads()           # ✅ AHORA SÍ, BIEN INDENTADA (1 tab)
	# 🔥 NUEVO: Forzar reconexión después de un tiempo
	await get_tree().create_timer(1.0).timeout
	call_deferred("connect_enemy_signals")
	print("🔄 [PLAYER] Reconexión forzada de señales de enemigos programada")

func connect_enemy_signals():
	print("🔄 [PLAYER] Conectando señales de enemigos...")
	
	var enemies = get_tree().get_nodes_in_group("Enemy")
	print("   Enemigos encontrados: ", enemies.size())
	
	for enemy in enemies:
		_connect_single_enemy(enemy)
	
	if not get_tree().node_added.is_connected(_on_enemy_node_added):
		get_tree().node_added.connect(_on_enemy_node_added)
		print("   ✅ Conectada señal node_added")


func _connect_single_enemy(enemy: Node):
	print("   🔌 [PLAYER] Intentando conectar enemigo: ", enemy.name)
	
	if not is_instance_valid(enemy):
		print("      ❌ Enemigo inválido")
		return
	
	await enemy.ready
	
	if not is_instance_valid(enemy):
		print("      ❌ Enemigo ya no existe después del await")
		return
	
	if not enemy.has_signal("enemy_killed"):
		print("      ❌ Enemigo NO tiene señal enemy_killed")
		return
	
	if enemy.enemy_killed.is_connected(_on_any_enemy_killed):
		print("      ✅ Ya estaba conectado")
		return
	
	print("      🔗 Conectando señal...")
	var result = enemy.enemy_killed.connect(_on_any_enemy_killed.bind(enemy))
	
	if result == OK:
		print("   ✅ [PLAYER] Conectado: ", enemy.name, " (enemy_killed)")
		# Verificar la conexión inmediatamente
		var connections = enemy.enemy_killed.get_connections()
		print("      📊 Conexiones después: ", connections.size())
	else:
		print("   ❌ Falló conexión para: ", enemy.name)

func _on_enemy_node_added(node: Node):
	# ✅ ESPERAR UN FRAME Y VERIFICAR VALIDEZ
	await get_tree().process_frame
	
	# Verificar si el nodo sigue siendo válido
	if not is_instance_valid(node):
		return
	
	# Verificar si está en el árbol
	if not node.is_inside_tree():
		return
	
	# Verificar si es un enemigo
	if node.is_in_group("Enemy"):
		_connect_single_enemy(node)

func _on_any_enemy_killed(experience: int, enemy: Node):
	print("🔥🔥🔥 [Player] _on_any_enemy_killed EJECUTADO! EXP: ", experience)
	if not is_instance_valid(enemy):
		print("   ❌ Enemy no válido")
		return
	
	var enemy_type = "unknown"
	if enemy.has_method("get_enemy_type"):
		enemy_type = enemy.get_enemy_type()
	elif "enemy_type" in enemy:
		enemy_type = enemy.enemy_type
	
	print("💀 [Player] _on_any_enemy_killed - Enemigo: ", enemy_type, " EXP: ", experience)
	
	# 🎤 VOZ - Mató a un enemigo
	if voice_system and voice_system.has_method("try_play_voice"):
		voice_system.try_play_voice(voice_system.VoiceType.KILL)
	
	# 🔥 AÑADIR DINERO
	var money_earned = experience * 2
	print("💰 [Player] Añadiendo dinero: ", money_earned)
	
	if GLOBAL and GLOBAL.has_method("add_money_global"):
		GLOBAL.add_money_global(money_earned, "enemy_kill")
		print("   ✅ Dinero añadido vía GLOBAL")
	else:
		PlayerState.add_money(money_earned)
		print("   ✅ Dinero añadido vía PlayerState")
	
	print("   🔍 weapon_manager existe? ", weapon_manager != null)
	
	if weapon_manager and weapon_manager.has_method("_process_enemy_kill"):
		print("   ✅ Llamando a weapon_manager._process_enemy_kill()")
		weapon_manager._process_enemy_kill(enemy_type, experience)
	else:
		print("   ❌ weapon_manager no disponible o no tiene el método")

func _on_reserve_ammo_updated_from_weapon(reserve_ammo_value: int, weapon_type: int):
	reserve_ammo_updated.emit(reserve_ammo_value, weapon_type)

func initialize_basic_references():
	camera_original_position = camera.position if camera else Vector3.ZERO
	if ray:
		ray.enabled = true
		ray.add_exception(self)
		ray.collision_mask = 3
		ray.target_position = Vector3(0, 0, -50)
		ray.hit_from_inside = true

func initialize_all_systems():
	# 🔥🔥🔥 1. PRIMERO HEALING MANAGER (para que WeaponManager lo encuentre)
	var healing_manager = load("res://Resource/scripts/Systems/Healing/HealingManager.gd").new()
	healing_manager.name = "HealingManager"
	add_child(healing_manager)
	healing_manager.initialize(self)
	self.healing_manager = healing_manager
	
	# 2. WEAPON MANAGER (necesita HealingManager)
	weapon_manager = load("res://Resource/scripts/Systems/WeaponManager.gd").new()
	weapon_manager.name = "WeaponManager"
	add_child(weapon_manager)
	weapon_manager.initialize(self)
	
	# Conexiones básicas de combate
	weapon_manager.weapon_changed.connect(_on_weapon_changed)
	weapon_manager.weapon_fired.connect(_on_weapon_fired)
	weapon_manager.weapon_reloaded.connect(_on_weapon_reloaded)
	weapon_manager.ammo_updated.connect(_on_ammo_updated)
	
	if weapon_manager.has_signal("reserve_ammo_updated") and has_method("_on_reserve_ammo_updated_from_weapon"):
		weapon_manager.reserve_ammo_updated.connect(_on_reserve_ammo_updated_from_weapon)
	
	# 3. MOVEMENT CONTROLLER
	movement_controller = load("res://Resource/scripts/Systems/MovementController.gd").new()
	movement_controller.name = "MovementController"
	add_child(movement_controller)
	movement_controller.initialize(self)
	movement_controller.force_standing_state()
	# Conexiones del movement_controller
	if movement_controller.has_signal("stamina_used"):
		movement_controller.stamina_used.connect(_on_stamina_used_from_system)
	
	if movement_controller.has_signal("movement_state_changed") and has_method("_on_movement_state_changed"):
		movement_controller.movement_state_changed.connect(_on_movement_state_changed)
	
	if movement_controller.has_signal("crouch_state_changed"):
		movement_controller.crouch_state_changed.connect(_on_crouch_state_changed)
	
	# 4. COMBAT SYSTEM
	combat_system = load("res://Resource/scripts/Systems/CombatSystem.gd").new()
	combat_system.name = "CombatSystem"
	add_child(combat_system)
	combat_system.initialize(self)
	
	if combat_system.has_signal("stamina_used"):
		combat_system.stamina_used.connect(_on_stamina_used_from_system)
	
	if combat_system.has_signal("enemy_killed"):
		combat_system.enemy_killed.connect(_on_melee_enemy_killed)
	
	# 5. INVENTORY MANAGER
	inventory_manager = load("res://Resource/scripts/Systems/Inventory/InventoryManager.gd").new()
	inventory_manager.name = "InventoryManager"
	add_child(inventory_manager)
	inventory_manager.initialize(self)
	
	inventory_manager.inventory_toggled.connect(_on_inventory_toggled)
	
	if inventory_manager.has_signal("inventory_updated"):
		inventory_manager.inventory_updated.connect(func(data):
			inventory_updated.emit(data)
			print("📦 UI Sync: Inventario actualizado")
		)
	
	if inventory_manager.has_signal("equipped_weapons_updated"):
		inventory_manager.equipped_weapons_updated.connect(func(data):
			equipped_weapons_updated.emit(data)
			print("🔫 UI Sync: Armas equipadas actualizadas")
		)
	
	if inventory_manager.has_signal("item_nearby_detected") and has_method("_on_item_nearby_detected"):
		inventory_manager.item_nearby_detected.connect(_on_item_nearby_detected)
	if inventory_manager.has_signal("item_nearby_lost") and has_method("_on_item_nearby_lost"):
		inventory_manager.item_nearby_lost.connect(_on_item_nearby_lost)
	
	# 6. WEAPON VISUALS - ESPERAR A QUE LA UI EXISTA ANTES DE PASAR REFERENCIAS
	weapon_visuals = load("res://Resource/scripts/Systems/WeaponVisuals.gd").new()
	weapon_visuals.name = "WeaponVisuals"
	add_child(weapon_visuals)
	
	# 🔥 ESPERAR UN FRAME PARA QUE LA UI ESTÉ LISTA
	await get_tree().process_frame
	
	# 🔥 AHORA SÍ, PASAR LAS REFERENCIAS (DESPUÉS DE QUE LA UI EXISTE)
	if has_node("PlayerUI/GunBase/Gun"):
		var gun_node = $PlayerUI/GunBase/Gun
		weapon_visuals.gun2d = gun_node
		gun_node.add_to_group("WeaponSprite")
		print("   ✅ gun2d asignado a WeaponVisuals y añadido al grupo WeaponSprite")
	else:
		print("   ❌ No se encontró Gun en PlayerUI/GunBase/Gun")
	
	if has_node("PlayerUI/GunBase/KickAnimations"):
		weapon_visuals.kick2d = $PlayerUI/GunBase/KickAnimations
		print("   ✅ kick2d asignado a WeaponVisuals")
	
	if has_node("PlayerUI/GunBase/weaponitem"):
		weapon_visuals.weaponitem = $PlayerUI/GunBase/weaponitem
	if has_node("PlayerUI/GunBase/Mira"):
		weapon_visuals.mira = $PlayerUI/GunBase/Mira
	
	# ESPERAR UNOS FRAMES MÁS PARA QUE LA UI ESTÉ COMPLETAMENTE LISTA
	await get_tree().process_frame
	await get_tree().create_timer(0.1).timeout
	
	# Ahora inicializar WeaponVisuals
	weapon_visuals.initialize(self)
	print("✅ WeaponVisuals creado y asignado - Tipo: ", weapon_visuals.get_class())
	print("   Tiene set_melee_attacking? ", weapon_visuals.has_method("set_melee_attacking"))
	print("   gun2d pasado: ", weapon_visuals.gun2d != null)
	print("   kick2d pasado: ", weapon_visuals.kick2d != null)
	
	# 7. TARGETING SYSTEM
	targeting_system = load("res://Resource/scripts/Systems/TargetingSystem.gd").new()
	targeting_system.name = "TargetingSystem"
	add_child(targeting_system)
	targeting_system.initialize(self)

	targeting_system.target_acquired.connect(_on_target_acquired_from_system)
	targeting_system.target_updated.connect(_on_target_updated_from_system)
	targeting_system.target_lost.connect(_on_target_lost_from_system)
	targeting_system.pickup_detected.connect(_on_pickup_detected)
	targeting_system.pickup_lost.connect(_on_pickup_lost)
	targeting_system.shop_detected.connect(_on_shop_detected)
	targeting_system.shop_lost.connect(_on_shop_lost)
	targeting_system.target_acquired.connect(_on_target_acquired_for_crosshair)
	targeting_system.target_lost.connect(_on_target_lost_for_crosshair)
	
	# 🔥🔥🔥 8. PROXIMITY SOUND SYSTEM (NUEVO)
	var proximity_sound_system = load("res://Resource/scripts/Systems/ProximitySoundSystem.gd").new()
	proximity_sound_system.name = "ProximitySoundSystem"
	add_child(proximity_sound_system)
	# No necesita initialize, el _ready se encarga
	
	# 9. HEADBOB & EFECTOS
	initialize_headbob_manager()
	_connect_headbob_signals()
	_connect_headbob_action_signals()
	
	# 10. SISTEMA DE NIVELES Y EXPERIENCIA
	weapon_level_system = get_node_or_null("/root/WeaponLevelSystem")
	if not weapon_level_system:
		weapon_level_system = get_tree().get_first_node_in_group("WeaponLevelSystem")
	
	if weapon_level_system:
		if weapon_level_system.has_signal("weapon_level_up") and not weapon_level_system.weapon_level_up.is_connected(_on_weapon_level_up_from_system):
			weapon_level_system.weapon_level_up.connect(_on_weapon_level_up_from_system)
		
		if weapon_level_system.has_signal("weapon_experience_gained") and not weapon_level_system.weapon_experience_gained.is_connected(_on_weapon_experience_gained_from_system):
			weapon_level_system.weapon_experience_gained.connect(_on_weapon_experience_gained_from_system)
	
	# 11. PLAYER STATE & EFFECTS
	if not PlayerState.health_updated.is_connected(_on_player_state_health_updated):
		PlayerState.health_updated.connect(_on_player_state_health_updated)
	if not PlayerState.shield_updated.is_connected(_on_player_state_shield_updated):
		PlayerState.shield_updated.connect(_on_player_state_shield_updated)
	if not PlayerState.money_updated.is_connected(_on_player_state_money_updated):
		PlayerState.money_updated.connect(_on_player_state_money_updated)
	
	var player_effects = load("res://Resource/scripts/Effects/PlayerEffects.gd").new()
	player_effects.name = "PlayerEffects"
	add_child(player_effects)
	player_effects.initialize(self)
	player_effects.add_to_group("PlayerEffects")
	
	# 12. PLAYER VOICE SYSTEM (NUEVO)
	voice_system = load("res://Resource/scripts/Systems/PlayerVoiceSystem.gd").new()
	voice_system.name = "PlayerVoiceSystem"
	add_child(voice_system)
	print("✅ PlayerVoiceSystem inicializado")
	
	print("✅ Todos los sistemas inicializados y sincronizados con la UI")
	_connect_effect_nodes()
	print("✅ Todos los sistemas inicializados y sincronizados con la UI")
	await get_tree().process_frame
	ui_ready.emit()
	print("✅ Player: Señal ui_ready emitida")



func _connect_blood_node():
	"""Conecta el nodo Blood para efectos de daño"""
	# Buscar el nodo Blood
	var blood_node = get_node_or_null("../Head/Camera3D/Blood")
	if not blood_node:
		blood_node = $Head/Camera3D/Blood if has_node("Head/Camera3D/Blood") else null
	
	if blood_node:
		print("✅ Nodo Blood encontrado: ", blood_node.name)
		# Guardar referencia para usarlo en take_damage
		set_meta("blood_node", blood_node)
	else:
		print("⚠️ Nodo Blood no encontrado en Head/Camera3D/Blood")


func _on_stamina_used_from_system(amount: float):
	stamina_used.emit(amount)

func _on_weapon_level_up_from_system(weapon_id: int, new_level: int):
	weapon_level_up.emit(weapon_id, new_level)
	var player_ui = get_tree().get_first_node_in_group("PlayerUI")
	if player_ui and player_ui.has_method("_on_weapon_level_up"):
		player_ui._on_weapon_level_up(weapon_id, new_level)

func _on_weapon_experience_gained_from_system(weapon_id: int, exp_gained: int):
	weapon_experience_gained.emit(weapon_id, exp_gained)
	var player_ui = get_tree().get_first_node_in_group("PlayerUI")
	if player_ui and player_ui.has_method("_on_weapon_experience_gained"):
		player_ui._on_weapon_experience_gained(weapon_id, exp_gained)

func _on_target_acquired_from_system(target_name: String, health: int, max_health: int):
	target_acquired.emit(target_name, health, max_health)

func _on_target_updated_from_system(health: int):
	target_updated.emit(health)

func _on_target_lost_from_system():
	target_lost.emit()

func initialize_headbob_manager():
	if has_node("HeadBobManager"):
		head_bob_manager = $HeadBobManager
	else:
		var headbob_script = load("res://Resource/scripts/Systems/HeadBobManager.gd")
		if headbob_script:
			head_bob_manager = Node.new()
			head_bob_manager.set_script(headbob_script)
			head_bob_manager.name = "HeadBobManager"
			add_child(head_bob_manager)
	
	if head_bob_manager and head_bob_manager.has_method("connect_to_movement_controller") and movement_controller:
		head_bob_manager.connect_to_movement_controller(movement_controller)
	
	if head_bob_manager and head_bob_manager.has_method("set_head_reference") and head:
		head_bob_manager.set_head_reference(head)

func ensure_inventory_manager_exists():
	if has_node("InventoryManager"):
		return
	
	var inventory_manager = Node.new()
	inventory_manager.name = "InventoryManager"
	inventory_manager.set_script(preload("res://Resource/scripts/Systems/Inventory/InventoryManager.gd"))
	add_child(inventory_manager)
	inventory_manager.initialize(self)

func load_player_configuration():
	if player_config:
		apply_config(player_config)
	else:
		# 🔥 VERIFICAR SI ES CARGA (USA LA MISMA BANDERA)
		var is_loading = SaveSystem and SaveSystem.is_loading
		
		if is_loading:
			print("🎮 Cargando partida - Preservando estado del jugador")
			# NO resetear nada - SaveSystem ya aplicó los datos
			return
		else:
			# Partida nueva - reiniciar todo
			print("🎮 Partida NUEVA - Inicializando estado por defecto")
			PlayerState.health = 100
			PlayerState.max_health = 100
			PlayerState.shield = 0
			PlayerState.max_shield = 100
			PlayerState.stamina = 100
			PlayerState.max_stamina = 100
			PlayerState.money = 0
			
			if weapon_manager:
				weapon_manager.initialize_default_state()
				print("⚙️ Player: Inicializando estado por defecto")
			
			if inventory_manager:
				inventory_manager.reset_inventory()

func apply_config(config: PlayerConfig):
	SPEED = config.base_speed
	BASE_SPEED = config.base_speed
	GRAVITY = config.gravity
	JUMP_VELOCITY = config.jump_velocity
	mouse_sensitivity = config.mouse_sensitivity
	
	if movement_controller:
		movement_controller.base_speed = config.base_speed
		movement_controller.sprint_speed_multiplier = config.sprint_multiplier
		movement_controller.dash_stamina_cost = config.dash_stamina_cost
	
	if combat_system:
		combat_system.base_melee_damage = config.base_damage
		combat_system.base_kick_damage = config.base_damage * 2
		combat_system.critical_chance = config.critical_chance
		combat_system.critical_multiplier = config.critical_multiplier
	
	PlayerState.apply_config(config)

# ===== FUNCIÓN CORREGIDA DE CONEXIÓN CON SAVE SYSTEM =====

func connect_save_systems():
	await get_tree().process_frame
	
	# 🔥 DETECTAR MODO HARDCORE
	var is_hardcore = false
	var difficulty_manager = get_tree().get_first_node_in_group("DifficultyManager")
	if difficulty_manager:
		is_hardcore = difficulty_manager.current_mode == difficulty_manager.DifficultyMode.HARDCORE
		print("🎮 Modo de dificultad detectado: ", difficulty_manager.get_mode_name())
	
	# 🔥 SI ES HARDCORE, FORZAR RESET COMPLETO
	if is_hardcore:
		print("💀 MODO HARDCORE - Forzando reset completo del jugador")
		force_hardcore_reset()
		return
	
	var is_loading_game = SaveSystem and SaveSystem.is_loading
	
	if not is_in_group("Bot"):
		if is_loading_game:
			print("🎮 Detectada CARGA de partida - Preservando datos")
			return
		
		# Resto del código para partida NUEVA...
		print("🎮 Partida NUEVA - Inicializando...")
		
		var has_pending_data = false
		if GLOBAL and GLOBAL.has_method("get_pending_load_data"):
			var pending = GLOBAL.get_pending_load_data()
			if not pending.is_empty():
				has_pending_data = true
		
		var has_autosave = SaveSystem and SaveSystem.autosave_exists()
		
		if has_pending_data or has_autosave:
			print("🎮 Hay datos para cargar - Esperando carga...")
			return
		
		print("🎮 Partida NUEVA - Inicializando estado por defecto")
		
		if weapon_manager:
			var has_weapons = false
			for i in range(weapon_manager.weapon_slots.size()):
				if weapon_manager.weapon_slots[i] != null and weapon_manager.weapon_slots[i] != -1:
					has_weapons = true
					break
			
			if not has_weapons:
				weapon_manager.initialize_default_state()
				print("🔫 Inicializando armas por defecto para partida nueva")

func _process(delta):
	# 🔥 SI EL INVENTARIO ESTÁ ABIERTO, NO PROCESAR NADA
	if current_state in [PlayerGameState.INVENTORY, PlayerGameState.SHOP, PlayerGameState.PAUSED]:
		return
	
	if current_state == PlayerGameState.DEAD:
		return
	
	process_camera_shake(delta)
	_process_gamepad_input(delta)
	if current_state == PlayerGameState.NORMAL:
		update_enemy_cache(delta)
		update_player_state()

func _physics_process(delta):
	if current_state == PlayerGameState.DEAD:
		return
	
	# 🔥 SI EL INVENTARIO ESTÁ ABIERTO, DEJAR QUE MOVEMENTCONTROLLER MANEJE LA PAUSA
	if current_state in [PlayerGameState.INVENTORY, PlayerGameState.SHOP, PlayerGameState.PAUSED]:
		if movement_controller:
			movement_controller.process_movement(delta)  # Él sabe si está pausado
		move_and_slide()
		return
	
	if movement_controller:
		movement_controller.process_movement(delta)
	
	if not is_switching_weapon:
		if weapon_manager:
			weapon_manager.process(delta)
		
		if combat_system:
			combat_system.process_combat(delta)
	
	if weapon_visuals:
		weapon_visuals.process(delta)
	
	if inventory_manager:
		inventory_manager.process_item_detection(delta)
	
	if targeting_system:
		targeting_system.process_targeting(delta)
	
	move_and_slide()
	
	if movement_controller and movement_controller.enable_quake_step_up:
		movement_controller.try_step_up()
	
	update_player_state()

func process_camera_shake(delta):
	if not camera:
		return
	if camera_shake_trauma > 0:
		var shake = camera_shake_trauma * camera_shake_trauma
		var offset = Vector3(
			randf_range(-shake, shake) * camera_shake_max_offset,
			randf_range(-shake, shake) * camera_shake_max_offset,
			randf_range(-shake, shake) * camera_shake_max_offset * 0.5
		)
		camera.position = camera_original_position + offset
		camera_shake_trauma = max(camera_shake_trauma - camera_shake_decay * delta, 0.0)
	else:
		camera.position = camera_original_position

func add_camera_shake(trauma: float):
	camera_shake_trauma = min(camera_shake_trauma + trauma, 1.0)

func update_enemy_cache(delta: float):
	_enemy_cache_timer -= delta
	if _enemy_cache_timer <= 0:
		_enemy_cache = get_tree().get_nodes_in_group("Enemy")
		_enemy_cache_timer = ENEMY_CACHE_INTERVAL

func update_player_state():
	if PlayerState.has_method("set_position"):
		PlayerState.position = global_position
		PlayerState.rotation = rotation
		if head:
			PlayerState.head_rotation = head.rotation

func _input(event):
	if current_state == PlayerGameState.DEAD:
		return
	
	var is_portal_gun = weapon_manager and not weapon_manager.current_weapon.is_empty() and weapon_manager.current_weapon.get("portal_mode", false)
	
	# ===== MANEJO DE INVENTARIO - PRIORIDAD MÁXIMA =====
	if event.is_action_pressed("inventory"):
		if inventory_manager:
			inventory_manager.toggle_inventory()
		get_viewport().set_input_as_handled()
		return
	
	# ===== SI EL INVENTARIO ESTÁ ABIERTO, IGNORAR CASI TODO =====
	if current_state == PlayerGameState.INVENTORY:
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT:
				return
		
		if event is InputEventMouseMotion:
			return
		
		if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or \
		   event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or \
		   event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_select"):
			return
		
		if event.is_action_pressed("ui_cancel"):
			if inventory_manager:
				inventory_manager.toggle_inventory()
			get_viewport().set_input_as_handled()
			return
		
		get_viewport().set_input_as_handled()
		return
	
	# ===== MANEJO DE TECLA ESC (CANCELAR) =====
	if event.is_action_pressed("ui_cancel"):
		if current_state == PlayerGameState.SHOP:
			var shop_ui = get_tree().get_first_node_in_group("ShopUI")
			if shop_ui and shop_ui.has_method("close_with_animation"):
				shop_ui.close_with_animation()
			var shop = get_tree().get_first_node_in_group("Shop")
			if shop and shop.has_method("close_shop"):
				shop.close_shop()
			get_viewport().set_input_as_handled()
			return
		
		if current_state == PlayerGameState.NORMAL:
			return
	
	# ===== MANEJO DE CAMBIO A CÁMARA DE BOTS =====
	if event.is_action_pressed("ui_focus_next") or (event is InputEventKey and event.keycode == KEY_TAB and event.pressed):
		var bots = get_tree().get_nodes_in_group("Bot")
		if bots.size() > 0:
			if not has_meta("current_bot_index"):
				set_meta("current_bot_index", 0)
			
			var current_index = get_meta("current_bot_index")
			current_index = (current_index + 1) % bots.size()
			set_meta("current_bot_index", current_index)
			
			bots[current_index].toggle_camera_mode()
			get_viewport().set_input_as_handled()
			return
	
	# ===== MANEJO DE TECLA X (MELEE MODE) =====
	if event.is_action_pressed("weapon_slot_melee") or (event is InputEventKey and event.keycode == KEY_X and event.pressed):
		if weapon_manager:
			if weapon_manager.is_melee_mode():
				var last_weapon = get_last_used_weapon()
				if last_weapon != -1:
					weapon_manager.switch_weapon(last_weapon)
			else:
				weapon_manager.switch_to_melee()
			
			if combat_system:
				combat_system.is_melee_attacking = false
				combat_system.can_melee_attack = true
			
			get_viewport().set_input_as_handled()
			return
	
	# ===== MANEJO DE INPUT CUANDO ESTÁ EN SHOP =====
	if current_state == PlayerGameState.SHOP:
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT:
				return
		
		if event is InputEventMouseMotion:
			return
		
		if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or \
		   event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or \
		   event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_select"):
			return
		
		if event.is_action_pressed("ui_cancel"):
			var shop_ui = get_tree().get_first_node_in_group("ShopUI")
			if shop_ui and shop_ui.has_method("close_with_animation"):
				shop_ui.close_with_animation()
			var shop = get_tree().get_first_node_in_group("Shop")
			if shop and shop.has_method("close_shop"):
				shop.close_shop()
			get_viewport().set_input_as_handled()
			return
		
		get_viewport().set_input_as_handled()
		return
	
	# ===== MANEJO CUANDO EL JUEGO ESTÁ PAUSADO =====
	if get_tree().paused:
		if event.is_action_pressed("ui_cancel"):
			return
		get_viewport().set_input_as_handled()
		return
	
	# ===== MANEJO DE MOVIMIENTO DEL MOUSE (SOLO EN ESTADO NORMAL) =====
	if event is InputEventMouseMotion and current_state == PlayerGameState.NORMAL:
		process_mouse_motion(event)
	
	# ===== MANEJO DE PORTAL GUN (disparos especiales) =====
	if is_portal_gun and event is InputEventMouseButton and event.pressed and current_state == PlayerGameState.NORMAL:
		if event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT:
			weapon_manager.try_fire()
			get_viewport().set_input_as_handled()
			return
	
	# ===== MANEJO DE INPUTS DE DEBUG =====
	if handle_debug_inputs(event):
		return
	
	# ===== MANEJO DE INPUTS DE SISTEMA =====
	if handle_system_inputs(event):
		return
	
	# ===== MANEJO DE INTERACCIÓN =====
	if await handle_interaction_inputs(event):
		return
	
	# ===== MANEJO DE INPUTS DE GAMEPLAY =====
	handle_gameplay_inputs(event)

func get_last_used_weapon() -> int:
	if not weapon_manager:
		return -1
	
	var last_slot = -1
	for i in range(weapon_manager.weapon_slots.size()):
		if weapon_manager.weapon_slots[i] != null and weapon_manager.weapon_slots[i] != -1:
			if i != weapon_manager.current_slot:
				last_slot = i
				break
	
	if last_slot == -1:
		for i in range(weapon_manager.weapon_slots.size()):
			if weapon_manager.weapon_slots[i] != null and weapon_manager.weapon_slots[i] != -1:
				last_slot = i
				break
	
	return last_slot

func process_mouse_motion(event):
	var new_rotation_y = rotation.y - event.relative.x * mouse_sensitivity
	var new_rotation_x = head.rotation.x - event.relative.y * mouse_sensitivity
	new_rotation_x = clamp(new_rotation_x, -PI/2, PI/2)
	rotation.y = new_rotation_y
	head.rotation.x = new_rotation_x
	
	if head_bob_manager and head_bob_manager.has_method("update_mouse_rotation"):
		head_bob_manager.update_mouse_rotation(new_rotation_y)

func set_shop_interaction(active: bool):
	if active:
		current_state = PlayerGameState.SHOP
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		current_state = PlayerGameState.NORMAL
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func handle_debug_inputs(event) -> bool:
	if event.is_action_pressed("quick_save"):
		SaveSystem.quick_save()
		SubtitleManager.display("Partida guardada", 2.0)
		return true
	if event.is_action_pressed("quick_load"):
		var data = SaveSystem.quick_load()
		if not data.is_empty():
			SaveSystem.apply_save_data_to_player(data)
			SubtitleManager.display("Partida cargada", 2.0)
		return true
	return false

func handle_system_inputs(event) -> bool:
	# 🔥 Verificar si la consola está abierta
	var console = get_node("/root/DebugConsole")
	if console and console.has_method("is_console_open") and console.is_console_open():
		# Consola abierta - no procesar otros inputs
		return false
	
	# Debug console (F1)
	if event.is_action_pressed("debug_console"):
		toggle_debug_console()
		return true
	
	# Inventario
	if event.is_action_pressed("inventory") and inventory_manager:
		if current_state == PlayerGameState.NORMAL:
			inventory_manager.toggle_inventory()
		return true
	
	return false

func try_pickup_item() -> bool:
	if has_meta("closest_item"):
		var item = get_meta("closest_item")
		if is_instance_valid(item) and item.has_method("pickup"):
			var success = item.pickup(self)
			if success:
				remove_meta("closest_item")
				# 🔥 FORZAR ACTUALIZACIÓN INMEDIATA
				if inventory_manager:
					var data = inventory_manager.get_inventory()
					inventory_updated.emit(data)
				return true
	return false

func handle_interaction_inputs(event) -> bool:
	if event.is_action_pressed("interact") and current_state == PlayerGameState.NORMAL:
		# Primero intentar recoger items normales
		if inventory_manager and inventory_manager.try_pickup_item():
			return true
		
		# Luego intentar recoger armas
		var weapon_pickup = get_closest_weapon_pickup()
		if weapon_pickup and weapon_pickup.has_method("try_pickup"):
			print("🔫 Intentando recoger arma: ", weapon_pickup.get_weapon_name())
			# 🔥 IMPORTANTE: Usar await aquí también
			var success = await weapon_pickup.try_pickup(self)
			if success:
				return true
		
		# Luego intentar abrir cofres
		var chests = get_tree().get_nodes_in_group("Chest")
		for chest in chests:
			if chest and is_instance_valid(chest):
				if global_position.distance_to(chest.global_position) <= 3.0:
					if chest.has_method("open_chest"):
						chest.open_chest()
						return true
		
		# Luego intentar abrir tiendas
		var shops = get_tree().get_nodes_in_group("Shop")
		for shop in shops:
			if shop and is_instance_valid(shop):
				if global_position.distance_to(shop.global_position) <= 3.0:
					if shop.has_method("open_shop"):
						shop.open_shop()
						return true
	return false

func get_closest_weapon_pickup():
	"""Obtiene el pickup de arma más cercano"""
	var weapon_pickups = get_tree().get_nodes_in_group("WeaponPickup")
	var closest = null
	var closest_distance = 3.0  # Distancia máxima
	
	for pickup in weapon_pickups:
		if is_instance_valid(pickup):
			var distance = global_position.distance_to(pickup.global_position)
			if distance < closest_distance:
				closest_distance = distance
				closest = pickup
	
	return closest

func get_weapon_manager() -> WeaponManager:
	return weapon_manager

func handle_gameplay_inputs(event):
	# 🔥 NUEVO: GLORY KILL (tecla F o la que configures)
	if event.is_action_pressed("glory_kill"):
		if combat_system and combat_system.has_method("execute_glory_kill"):
			combat_system.execute_glory_kill()
		return
	
	if event.is_action_pressed("dash") and movement_controller:
		movement_controller.try_dash()
		return
	
	if event.is_action_pressed("crouch") and movement_controller:
		movement_controller.handle_crouch_input()
		return
	
	if handle_weapon_switching(event):
		return
	
	if event.is_action_pressed("melee_kick") and combat_system:
		combat_system.try_kick()
		return
	
	# 🔥 NUEVO: ATAQUE CARGADO CON TECLA R
	if event.is_action_pressed("reload"):
		if weapon_manager and weapon_manager.is_melee_mode():
			# En modo melee, la R es ataque cargado
			combat_system.start_charged_attack()
		else:
			# En modo arma, la R es recargar
			if weapon_manager and weapon_manager.has_method("reload"):
				weapon_manager.reload()
		get_viewport().set_input_as_handled()
		return
	
	if event.is_action_released("reload"):
		if combat_system and combat_system.is_charging_attack:
			combat_system.execute_charged_attack()
			get_viewport().set_input_as_handled()
		return
	
	# Manejo normal de Fire (clicks)
	if (event.is_action_pressed("Fire") or event.is_action_pressed("secondary_fire")) and weapon_manager:
		if weapon_manager.is_melee_mode():
			var side = "left" if event.is_action_pressed("Fire") else "right"
			combat_system.try_melee_attack(side)
		else:
			weapon_manager.try_fire()
		get_viewport().set_input_as_handled()

func handle_weapon_switching(event) -> bool:
	if event.is_action_pressed("weapon_slot_1"):
		return change_weapon_slot(0)
	elif event.is_action_pressed("weapon_slot_2"):
		return change_weapon_slot(1)
	elif event.is_action_pressed("weapon_slot_3"):
		return change_weapon_slot(2)
	elif event.is_action_pressed("weapon_slot_4"):
		return change_weapon_slot(3)
	elif event.is_action_pressed("toggle_melee"):
		return toggle_melee_mode()
	return false

func change_weapon_slot(slot: int) -> bool:
	if not weapon_manager:
		return false
	
	# ✅ No hacer nada si ya estamos en ese slot
	if slot == weapon_manager.current_slot:
		return false
	
	# ✅ VERIFICAR que el slot existe
	if slot < 0 or slot >= weapon_manager.weapon_slots.size():
		return false
	
	# 🔥 IMPORTANTE: Verificar si el slot tiene un arma
	var weapon_in_slot = weapon_manager.weapon_slots[slot]
	
	if weapon_in_slot == null or weapon_in_slot == -1:
		# Slot vacío - NO activar modo fists, solo mostrar mensaje
		print("⚠️ Slot ", slot, " vacío - No hay arma para equipar")
		SubtitleManager.display("Slot vacío", 1.0)
		return false
	
	# ✅ Cambiar al arma del slot
	var success = weapon_manager.switch_weapon(slot)
	if success:
		is_switching_weapon = true
		if weapon_visuals:
			weapon_visuals.set_weapon_switching(true)
		get_tree().create_timer(0.5).timeout.connect(func(): 
			is_switching_weapon = false
			if weapon_visuals:
				weapon_visuals.set_weapon_switching(false)
		)
	return success

func toggle_melee_mode() -> bool:
	if not weapon_manager or not combat_system:
		return false
	
	# Si estamos en modo melee, cambiar al primer arma disponible
	if weapon_manager.is_melee_mode():
		for i in range(weapon_manager.weapon_slots.size()):
			if weapon_manager.weapon_slots[i] != null and weapon_manager.weapon_slots[i] != -1:
				return weapon_manager.switch_weapon(i)
		return false
	else:
		# Si no estamos en modo melee, cambiar a puños
		return weapon_manager._activate_fists_mode()

func take_damage(damage: int, source: Node = null):
	if current_state == PlayerGameState.DEAD:
		return
	
	if has_meta("invincible") and get_meta("invincible"):
		return
	
	PlayerState.take_damage(damage)
	
	# 🔥 EFECTOS VISUALES
	add_camera_shake(0.3)
	
	# 🎤 VOZ - Recibió daño (si es significativo)
	if voice_system and voice_system.has_method("try_play_voice"):
		if damage > 10:
			voice_system.try_play_voice(voice_system.VoiceType.DAMAGE)
		elif PlayerState.health < PlayerState.max_health * 0.25:
			voice_system.try_play_voice(voice_system.VoiceType.LOW_HEALTH)
	
	# 🔥 USAR EL NODO BLOOD EXISTENTE
	var blood_node = get_meta("blood_node", null)
	if blood_node and blood_node is TextureRect:
		blood_node.show()
		blood_node.modulate = Color(1, 1, 1, 1)
		
		var tween = create_tween()
		tween.tween_property(blood_node, "modulate", Color(1, 1, 1, 0), 0.5)
		tween.tween_callback(blood_node.hide)
		print("🩸 Efecto de sangre activado en nodo Blood")
	else:
		print("⚠️ Nodo Blood no disponible")
	
	# 🔥 LLAMAR A LOS EFECTOS DEL PLAYER
	var player_effects = get_node_or_null("PlayerEffects")
	if player_effects and player_effects.has_method("on_damage_taken"):
		player_effects.on_damage_taken(damage)
	
	# 🔥 REPRODUCIR SONIDO
	if AudioManager and AudioManager.has_method("play_sound"):
		AudioManager.play_sound("hit")
	
	if PlayerState.health <= 0:
		die()

func heal(amount: int):
	print("💚 Player.heal() llamado con cantidad: ", amount)
	
	# Aplicar curación
	PlayerState.heal(amount)
	
	# 🎤 VOZ - Se curó (solo si la curación es significativa)
	if voice_system and voice_system.has_method("try_play_voice"):
		if amount >= 20:
			voice_system.try_play_voice(voice_system.VoiceType.HEAL)
	
	# 🔥 EFECTO VISUAL CON NODO HEALTH
	var health_node = get_meta("health_node", null)
	if health_node and health_node is TextureRect:
		health_node.show()
		health_node.modulate = Color(1, 1, 1, 1)
		
		var tween = create_tween()
		tween.tween_property(health_node, "modulate", Color(1, 1, 1, 0), 0.5)
		tween.tween_callback(health_node.hide)
		print("💚 Efecto de curación activado en nodo Health")
	else:
		print("⚠️ Nodo Health no disponible")
	
	# 🔥 NOTIFICAR A PLAYEREFFECTS
	var player_effects = get_node_or_null("PlayerEffects")
	if player_effects and player_effects.has_method("on_heal"):
		player_effects.on_heal(amount)
	
	# 🔥 SONIDO DE CURACIÓN (opcional)
	if AudioManager and AudioManager.has_method("play_sound"):
		AudioManager.play_sound("heal")


func add_shield(amount: int):
	PlayerState.add_shield(amount)

func die():
	if current_state == PlayerGameState.DEAD:
		return
	
	print("💀 Player murió - INICIANDO PROCESO DE MUERTE")
	
	current_state = PlayerGameState.DEAD
	PlayerState.died = true
	
	# 🔥 IMPORTANTE: NO desactivamos procesos manualmente
	# Solo detenemos el movimiento del jugador
	velocity = Vector3.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	player_died.emit()
	
	# Efectos visuales
	_trigger_death_effects()
	
	# Penalización de dinero
	var money_before = 0
	if GLOBAL:
		money_before = GLOBAL.get_global_money()
	
	var money_lost = _apply_global_money_penalty()
	
	if GLOBAL:
		GLOBAL.set_last_death_money_loss(money_lost)
		print("💰 Dinero antes: ", money_before, " | Perdido: ", money_lost, " | Después: ", GLOBAL.get_global_money())
	
	# Mostrar mensaje
	_show_death_message_ui()
	
	print("   ⏰ Esperando 2.5 segundos antes de mostrar menú...")
	await get_tree().create_timer(2.5).timeout
	
	if current_state == PlayerGameState.DEAD:
		print("   ✅ Jugador sigue muerto, mostrando menú...")
		show_death_menu()

func show_death_menu():
	print("📋 ===== SHOW DEATH MENU CALLED =====")
	print("   Buscando GameOverMenu en grupo...")
	var game_over_menu = get_tree().get_first_node_in_group("GameOverMenu")
	print("   Resultado: ", game_over_menu)
	
	if not game_over_menu:
		print("   No encontrado, creando nuevo...")
		var path = "res://Resource/scenes/game_over.tscn"
		print("   Cargando desde: ", path)
		
		if ResourceLoader.exists(path):
			print("   ✅ La escena existe")
			var menu_scene = load(path)
			if menu_scene:
				print("   ✅ Escena cargada: ", menu_scene)
				game_over_menu = menu_scene.instantiate()
				print("   ✅ Menú instanciado: ", game_over_menu)
				game_over_menu.add_to_group("GameOverMenu")
				print("   ✅ Añadido al grupo")
				get_tree().current_scene.add_child(game_over_menu)
				print("   ✅ Añadido a la escena: ", get_tree().current_scene.name)
			else:
				print("   ❌ No se pudo cargar la escena")
		else:
			print("   ❌ La escena NO existe")
	
	if game_over_menu:
		print("   ✅ Menú encontrado/creado. Conectando señales...")
		
		if not game_over_menu.respawn_selected.is_connected(_on_respawn_selected):
			game_over_menu.respawn_selected.connect(_on_respawn_selected)
			print("      ✅ Conectada respawn_selected")
		
		if not game_over_menu.quit_selected.is_connected(_on_quit_selected):
			game_over_menu.quit_selected.connect(_on_quit_selected)
			print("      ✅ Conectada quit_selected")
		
		if GLOBAL and GLOBAL.has_method("get_last_death_money_loss"):
			var money_lost = GLOBAL.get_last_death_money_loss()
			print("      💰 Dinero perdido: ", money_lost)
			if game_over_menu.has_method("set_money_lost"):
				game_over_menu.set_money_lost(money_lost)
				print("      ✅ set_money_lost ejecutado")
		
		print("   ▶️ Llamando a game_over_menu.show_menu()")
		game_over_menu.show_menu()
		print("   ✅ show_menu() ejecutado")
	else:
		print("   ❌ game_over_menu es NULL después de todo")
	
	print("📋 ===== FIN SHOW DEATH MENU =====\n")

func debug_check_game_over_paths():
	var paths = [
		"res://Resource/scenes/game_over.tscn",
		"res://scenes/ui/game_over.tscn",
		"res://ui/game_over.tscn",
		"res://game_over.tscn",
		"res://Resource/scenes/ui/game_over.tscn",
        "res://scenes/menus/game_over.tscn"
	]
	
	for path in paths:
		var exists = ResourceLoader.exists(path)
		print("   ", path, " -> ", "✅ EXISTE" if exists else "❌ NO EXISTE")

func _on_respawn_selected():
	print("🎯 Player._on_respawn_selected() RECIBIDO")
	
	# Primero intentar con LevelManager
	var level_manager = get_tree().get_first_node_in_group("LevelManager")
	if level_manager and level_manager.has_method("respawn_player"):
		print("   ✅ LevelManager encontrado, llamando respawn_player()")
		level_manager.respawn_player()
	else:
		print("   ⚠️ LevelManager no encontrado, usando respawn directo")
		respawn_at_spawn_point()

func respawn_at_spawn_point():
	print("📍 Respawneando en punto de spawn...")
	
	# Buscar spawn point en la escena actual
	var spawn_point = null
	
	# Buscar por grupo
	spawn_point = get_tree().get_first_node_in_group("SpawnPoint")
	if spawn_point:
		print("   ✅ SpawnPoint encontrado por grupo: ", spawn_point.name)
	
	# Buscar por nombre si no se encontró
	if not spawn_point:
		spawn_point = get_tree().root.find_child("DefaultSpawn", true, false)
		if spawn_point:
			print("   ✅ DefaultSpawn encontrado por nombre")
	
	# Buscar cualquier nodo que tenga "spawn" en el nombre
	if not spawn_point:
		var all_nodes = get_tree().get_nodes_in_group("")
		for node in all_nodes:
			if node.name.to_lower().contains("spawn"):
				spawn_point = node
				print("   ✅ Nodo con 'spawn' encontrado: ", node.name)
				break
	
	if spawn_point:
		print("   📍 Posición del spawn: ", spawn_point.global_position)
		global_position = spawn_point.global_position
		rotation = spawn_point.rotation
		
		if head:
			head.rotation = Vector3.ZERO
	else:
		print("   ❌ No se encontró spawn point, usando posición por defecto")
		global_position = Vector3(0, 2, 0)
		rotation = Vector3.ZERO
	
	# Restaurar estado normal
	restore_normal_state()
	
	# 🎤 VOZ - Reapareció
	if voice_system and voice_system.has_method("try_play_voice"):
		voice_system.try_play_voice(voice_system.VoiceType.RESPAWN)
	
	# Llamar a on_respawn en PlayerEffects
	var player_effects = get_node_or_null("PlayerEffects")
	if player_effects and player_effects.has_method("on_respawn"):
		player_effects.on_respawn()
		print("   ✅ Efectos de respawn activados")
	
	print("✅ Respawn completado")

func _on_quit_selected():
	go_to_main_menu()

func _trigger_death_effects():
	print("   💀 Activando efectos de muerte...")
	
	# Buscar PlayerEffects
	var player_effects = get_node_or_null("PlayerEffects")
	if not player_effects:
		player_effects = get_tree().get_first_node_in_group("PlayerEffects")
	
	if player_effects and player_effects.has_method("on_death"):
		player_effects.on_death()
		print("      ✅ Efectos de muerte activados desde PlayerEffects")
	else:
		print("      ⚠️ PlayerEffects no encontrado, usando efectos por defecto")
		# Fallback a los efectos antiguos
		Engine.time_scale = 0.2
		var player_ui = get_tree().get_first_node_in_group("PlayerUI")
		if player_ui and player_ui.has_method("show_death_effect"):
			player_ui.show_death_effect()
		
		add_camera_shake(1.0)
		
		if AudioManager and AudioManager.has_method("play_sound"):
			AudioManager.play_sound("player_death")
			AudioManager.play_sound("you_died")

func _apply_global_money_penalty() -> int:
	if not GLOBAL:
		return 0
	
	var current_money = GLOBAL.get_global_money()
	
	# 🔥 SI YA TIENE 0, NO HAY PENALIZACIÓN
	if current_money <= 0:
		print("💰 Jugador ya tiene 0 dinero - Sin penalización")
		return 0
	
	var money_to_lose = int(current_money * 0.1)
	
	# 🔥 ASEGURAR QUE NO SEA MENOR QUE 1
	if money_to_lose <= 0:
		money_to_lose = 1  # Perder al menos 1 si tiene dinero positivo
	
	var money_lost = 0
	# 🔥 CORREGIDO: Usar spend_global_money en lugar de spend_money
	if GLOBAL.spend_global_money(money_to_lose):
		money_lost = money_to_lose
		print("💰 Penalización aplicada: -", money_lost)
	else:
		print("⚠️ No se pudo aplicar penalización")
	
	PlayerState.money = GLOBAL.get_global_money()
	
	return money_lost

func _show_death_message_ui():
	print("   📢 Mostrando mensaje YOU DIED...")
	var player_effects = get_node_or_null("PlayerEffects")
	if player_effects and player_effects.has_method("show_death_message"):
		player_effects.show_death_message("YOU DIED")
		print("      ✅ Mensaje enviado a PlayerEffects")
	else:
		print("      ⚠️ PlayerEffects no encontrado, usando PlayerUI")
		var player_ui = get_tree().get_first_node_in_group("PlayerUI")
		if player_ui and player_ui.has_method("show_death_message"):
			player_ui.show_death_message("YOU DIED")
			print("      ✅ Mensaje enviado a PlayerUI")
		else:
			print("      ❌ No se pudo mostrar mensaje - ningún sistema disponible")

func go_to_main_menu():
	var paths = [
		"res://Resource/scenes/game_over.tscn",
		"res://scenes/menus/MainMenu.tscn",
		"res://MainMenu.tscn"
	]
	for path in paths:
		if ResourceLoader.exists(path):
			get_tree().change_scene_to_file(path)
			return
	get_tree().quit()

func toggle_debug_console():
	# 🔥 Buscar la consola en el lugar correcto
	var console = get_node("/root/DebugConsole")
	
	if not console:
		console = get_tree().root.get_node_or_null("DebugConsole")
	
	if not console:
		console = get_tree().get_first_node_in_group("DebugConsole")
	
	if console and console.has_method("toggle_console"):
		console.toggle_console()
	else:
		# 🔥 Mostrar error en lugar de crear duplicado
		printerr("❌ DebugConsole no encontrada. Verifica que está en Autoload.")
		print("   Solución: Agrega 'res://addons/player_inspector/debug_console.gd' en Project Settings > Autoload")

func _create_debug_console_fallback():
	"""Crea la consola por código si no existe"""
	var console_scene = load("res://addons/player_inspector/debug_console.gd")
	if console_scene:
		var console_instance = console_scene.new()
		console_instance.name = "DebugConsole"
		get_tree().root.add_child(console_instance)
		console_instance.toggle_console()
		print("✅ Consola creada por código (fallback)")

func _on_weapon_changed(slot: int, weapon_data: Dictionary):
	weapon_switched.emit(weapon_data)
	weapon_changed.emit(slot, weapon_data)
	
	if weapon_visuals and weapon_visuals.has_method("update_weapon_sprite"):
		weapon_visuals.update_weapon_sprite(weapon_data)
	
	if weapon_visuals:
		weapon_visuals.trigger_weapon_switch_effect()
	
	var player_ui = get_tree().get_first_node_in_group("PlayerUI")
	if player_ui and player_ui.has_method("_on_weapon_changed"):
		player_ui._on_weapon_changed(slot, weapon_data)

func _on_weapon_fired(slot: int, current_ammo: int, max_ammo: int):
	add_camera_shake(0.1)
	
	if weapon_visuals:
		weapon_visuals.trigger_fire_effect()

func _on_weapon_reloaded(slot: int):
	if voice_system and voice_system.has_method("try_play_voice"):
		voice_system.try_play_voice(voice_system.VoiceType.RELOAD)

func _on_ammo_updated(ammo_value: int, max_ammo_value: int):
	ammo_updated.emit(ammo_value, max_ammo_value)
	
	var current_weapon_type = -1
	
	if weapon_manager and weapon_manager.current_weapon and not weapon_manager.current_weapon.is_empty():
		current_weapon_type = weapon_manager.current_weapon.get("weapon_type", -1)
	
	if current_weapon_type != -1 and weapon_manager and weapon_manager.reserve_ammo.has(current_weapon_type):
		var reserve_amount = weapon_manager.reserve_ammo[current_weapon_type]
		reserve_ammo_updated.emit(reserve_amount, current_weapon_type)
		
		var player_ui = get_tree().get_first_node_in_group("PlayerUI")
		if player_ui and player_ui.has_method("_on_reserve_ammo_updated"):
			player_ui._on_reserve_ammo_updated(reserve_amount, current_weapon_type)

func emit_reserve_ammo_update(weapon_type: int, reserve_amount: int):
	reserve_ammo_updated.emit(reserve_amount, weapon_type)

func _on_movement_state_changed(is_moving: bool):
	if weapon_visuals:
		weapon_visuals._on_movement_state_changed(is_moving)

# ===== FUNCIÓN CORREGIDA DE TOGGLE INVENTARIO =====

func _on_inventory_toggled(is_open: bool):
	# 🔥 AHORA USA LA FUNCIÓN CENTRALIZADA
	set_inventory_open(is_open)
	
	# 🔥 IMPORTANTE: Forzar refresco de UI cuando se abre
	if is_open and inventory_manager:
		# Llamar después de un frame para asegurar que la UI está visible
		await get_tree().process_frame
		inventory_manager.force_refresh_ui()
		print("🎮 Player: Inventario abierto, UI refrescada")
	
	# 🔥 FORZAR REFRESCO AL CERRAR también
	if not is_open and inventory_manager:
		inventory_manager.force_refresh_ui()
		print("🎮 Player: Inventario cerrado, UI refrescada")

# 🔥 NUEVOS HANDLERS PARA SEÑALES DE INVENTARIO

func _on_inventory_updated(inventory_data: Array):
	print("📦 Player: Recibida actualización de inventario, enviando a UI...")
	inventory_updated.emit(inventory_data)

func _on_equipped_weapons_updated(weapons_data: Array):
	print("🔫 Player: Recibida actualización de armas equipadas, enviando a UI...")
	equipped_weapons_updated.emit(weapons_data)

func force_first_ui_update():
	if not PlayerState.health_updated.is_connected(_on_player_state_health_updated):
		PlayerState.health_updated.connect(_on_player_state_health_updated)
	if not PlayerState.shield_updated.is_connected(_on_player_state_shield_updated):
		PlayerState.shield_updated.connect(_on_player_state_shield_updated)
	if not PlayerState.money_updated.is_connected(_on_player_state_money_updated):
		PlayerState.money_updated.connect(_on_player_state_money_updated)
	
	PlayerState.health_updated.emit(PlayerState.health, PlayerState.max_health)
	PlayerState.shield_updated.emit(PlayerState.shield, PlayerState.max_shield)
	PlayerState.money_updated.emit(PlayerState.money)
	
	if weapon_manager and not weapon_manager.current_weapon.is_empty():
		weapon_manager.weapon_changed.emit(weapon_manager.current_slot, weapon_manager.current_weapon)
		weapon_manager.ammo_updated.emit(weapon_manager.ammo, weapon_manager.max_ammo)

func _on_player_state_health_updated(health_value: int, max_health_value: int):
	health_updated.emit(health_value)

func _on_player_state_shield_updated(shield_value: int, max_shield_value: int):
	shield_updated.emit(shield_value)

func _on_player_state_money_updated(amount: int):
	money_updated.emit(amount)

func verify_ammo_after_load() -> void:
	if not weapon_manager:
		return
	
	var problemas = 0
	for i in range(weapon_manager.weapon_ammo_by_slot.size()):
		var weapon_type = weapon_manager.weapon_slots[i]
		var current_ammo = weapon_manager.weapon_ammo_by_slot[i]
		
		if weapon_type != null:
			var weapon_data = ItemDatabase.ITEM_DATA.get(weapon_type, {})
			var max_ammo = weapon_data.get("max_ammo", 0)
			
			if current_ammo < 0:
				weapon_manager.weapon_ammo_by_slot[i] = 0
				problemas += 1
			elif current_ammo > max_ammo:
				weapon_manager.weapon_ammo_by_slot[i] = max_ammo
				problemas += 1
		else:
			if current_ammo != -1:
				weapon_manager.weapon_ammo_by_slot[i] = -1
				problemas += 1

func auto_reload_on_load() -> void:
	if not weapon_manager:
		return
	
	for i in range(weapon_manager.weapon_slots.size()):
		var weapon_type = weapon_manager.weapon_slots[i]
		if weapon_type != null:
			var current_ammo = weapon_manager.weapon_ammo_by_slot[i]
			var weapon_data = ItemDatabase.ITEM_DATA.get(weapon_type, {})
			var max_ammo = weapon_data.get("max_ammo", 0)
			var weapon_int = int(weapon_type)
			
			if current_ammo < max_ammo and weapon_manager.reserve_ammo.has(weapon_int) and weapon_manager.reserve_ammo[weapon_int] > 0:
				var ammo_needed = max_ammo - current_ammo
				var ammo_available = weapon_manager.reserve_ammo[weapon_int]
				var ammo_to_reload = min(ammo_needed, ammo_available)
				
				weapon_manager.weapon_ammo_by_slot[i] += ammo_to_reload
				weapon_manager.reserve_ammo[weapon_int] -= ammo_to_reload

func verify_reserve_ammo_integrity():
	if not weapon_manager:
		return
	
	for weapon_type in weapon_manager.reserve_ammo.keys():
		var ammo_count = weapon_manager.reserve_ammo[weapon_type]
		if ammo_count < 0:
			weapon_manager.reserve_ammo[weapon_type] = 0
		
		var max_ammo = weapon_manager.get_max_ammo_for_weapon(weapon_type)
		var max_reserve = max_ammo * 5
		if ammo_count > max_reserve:
			weapon_manager.reserve_ammo[weapon_type] = max_reserve

func get_health() -> int:
	return PlayerState.health

func get_shield() -> int:
	return PlayerState.shield

func get_money() -> int:
	"""Devuelve el dinero actual (usa GLOBAL como fuente de verdad)"""
	if GLOBAL:
		# Asegurar que PlayerState está sincronizado
		if PlayerState.money != GLOBAL.get_global_money():
			PlayerState.money = GLOBAL.get_global_money()
		return PlayerState.money
	return PlayerState.money

func get_equipped_weapons() -> Array:
	return weapon_manager.get_equipped_weapons() if weapon_manager else [-1, -1, -1, -1]

func get_player_inventory() -> Array:
	if inventory_manager:
		var inv = inventory_manager.get_inventory()
		print("🎮 Player: get_player_inventory() = ", inv)
		return inv
	print("🎮 Player: inventory_manager null, retornando []")
	return []

func get_item_data() -> Dictionary:
	return ItemDatabase.ITEM_DATA.duplicate()

func get_weapon_level_system():
	return weapon_level_system

func get_weapon_upgrade_system() -> Node:
	return weapon_upgrade_system

func is_dead() -> bool:
	return current_state == PlayerGameState.DEAD

func is_in_shop() -> bool:
	return current_state == PlayerGameState.SHOP

func add_money(amount: int, source: String = "player"):
	if GLOBAL and GLOBAL.has_method("add_money_global"):
		GLOBAL.add_money_global(amount, source)
	else:
		PlayerState.add_money(amount)

func spend_money(amount: int) -> bool:
	if GLOBAL and GLOBAL.has_method("spend_global_money"):
		return GLOBAL.spend_global_money(amount)
	else:
		return PlayerState.spend_money(amount)

func get_enemy_cache() -> Array:
	return _enemy_cache

func update_experience_display() -> void:
	if not weapon_level_system or not weapon_manager:
		return
	
	var weapon_id = -1
	if weapon_manager.current_slot >= 0:
		weapon_id = weapon_manager.weapon_slots[weapon_manager.current_slot]
	
	if weapon_id == null or weapon_id == -1:
		return
	
	var stats = weapon_level_system.get_weapon_stats(weapon_id)
	
	var player_ui = get_tree().get_first_node_in_group("PlayerUI")
	if player_ui and player_ui.has_method("update_experience_display"):
		player_ui.current_weapon_level = stats.level
		player_ui.current_weapon_exp = stats.experience
		player_ui.current_weapon_required_exp = stats.required_exp
		player_ui.update_experience_display()

func handle_portal_fire(portal_mode: int) -> bool:
	return weapon_manager.try_fire() if weapon_manager else false

func equip_portal_gun() -> bool:
	return weapon_manager.equip_weapon_to_slot(1, 7) if weapon_manager else false

func clear_portals() -> void:
	if weapon_manager:
		weapon_manager._clear_portals()

func enter_shop(shop_node: Node):
	current_state = PlayerGameState.SHOP
	in_shop = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func exit_shop():
	current_state = PlayerGameState.NORMAL
	in_shop = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func start_cutscene():
	current_state = PlayerGameState.CUTSCENE
	set_process_input(false)

func end_cutscene():
	current_state = PlayerGameState.NORMAL
	set_process_input(true)

func debug_system_connections():
	print("=== VERIFICACIÓN SISTEMAS ===")
	print("   - SaveSystem: ", SaveSystem != null)
	print("   - GLOBAL: ", GLOBAL != null)
	print("   - PlayerState: ", PlayerState != null)
	print("   - ItemDatabase: ", ItemDatabase != null)
	print("   - WeaponManager: ", weapon_manager != null)
	print("   - MovementController: ", movement_controller != null)
	print("   - CombatSystem: ", combat_system != null)
	print("   - InventoryManager: ", inventory_manager != null)
	print("   - WeaponVisuals: ", weapon_visuals != null)
	print("   - TargetingSystem: ", targeting_system != null)
	print("   - HeadBobManager: ", head_bob_manager != null)

func print_player_status():
	print("=== ESTADO DEL JUGADOR ===")
	print("❤️ Salud: ", PlayerState.health, "/", PlayerState.max_health)
	print("🛡️ Escudo: ", PlayerState.shield, "/", PlayerState.max_shield)
	print("⚡ Stamina: ", PlayerState.stamina, "/", PlayerState.max_stamina)
	print("💰 Dinero: ", PlayerState.money)
	print("📍 Posición: ", global_position)
	print("🔫 Modo: ", "Melee" if weapon_manager and weapon_manager.is_melee_mode() else "Ranged")
	
	if weapon_manager:
		var weapon_data = weapon_manager.get_current_weapon()
		print("🔫 Arma actual: ", weapon_data.get("name", "Ninguna"))
		print("📦 Munición: ", weapon_manager.ammo, "/", weapon_manager.max_ammo)
	
	if inventory_manager:
		print("🎒 Items en inventario: ", inventory_manager.get_item_count())


func _unhandled_input(event):
	# Tecla F6 para debug de curación
	if event.is_action_pressed("debug_healing"):
		pass#debug_healing_system()
	
	# Tecla F7 para debug de integración
	if event.is_action_pressed("debug_healing_registration") or (event is InputEventKey and event.keycode == KEY_F7 and event.pressed):
		if weapon_manager and weapon_manager.has_method("debug_healing_integration"):
			weapon_manager.debug_healing_integration()
		else:
			print("❌ weapon_manager no tiene método debug_healing_integration")
	
	# Tecla F8 para forzar recarga de efectos
	if event is InputEventKey and event.keycode == KEY_F8 and event.pressed:
		force_reload_weapon_effects()
	
	# Tecla F9 para debug de interacción (NUEVO)
	if event is InputEventKey and event.keycode == KEY_F9 and event.pressed:
		debug_interaction()
	
	# Tecla F10 para debug de animación
	if event is InputEventKey and event.keycode == KEY_F10 and event.pressed:
		debug_animation_state()
	
	# Tecla F11 para debug de rutas de WeaponVisuals
	if event is InputEventKey and event.keycode == KEY_F11 and event.pressed:
		debug_weapon_visuals_path()
	
	# Tecla F12 para forzar recuperación manual
	if event is InputEventKey and event.keycode == KEY_F12 and event.pressed:
		print("🔧 Forzando recuperación manual de weapon_visuals...")
		if weapon_visuals and weapon_visuals.has_method("force_return_to_idle_immediate"):
			weapon_visuals.force_return_to_idle_immediate()
			print("   ✅ Recuperación forzada ejecutada")

func force_reload_weapon_effects():
	"""Fuerza la recarga de efectos del arma actual"""
	print("\n🔄 FORZANDO RECARGA DE EFECTOS")
	
	if not weapon_manager or not weapon_manager.current_weapon:
		print("❌ No hay arma actual")
		return
	
	var weapon_id = weapon_manager.current_weapon.get("weapon_type", -1)
	var slot = weapon_manager.current_slot
	
	if slot < 0:
		print("❌ Slot inválido")
		return
	
	print("📝 Recargando efectos para arma ", weapon_id, " en slot ", slot)
	
	# Limpiar efectos actuales
	if healing_manager:
		healing_manager.remove_weapon_triggers(slot)
	
	# Volver a equipar con curación
	var success = weapon_manager.equip_weapon_with_healing(weapon_id, slot)
	print("✅ Resultado: ", success)

func debug_healing_system():
	print("\n🧪 === DEBUG SISTEMA DE CURACIÓN ===")
	print("1. Verificando HealingManager...")
	
	if has_node("HealingManager"):
		var heal_mgr = $HealingManager
		print("   ✅ HealingManager encontrado")
		
		# Mostrar triggers registrados
		print("\n2. Triggers registrados:")
		heal_mgr.debug_status()
		
		# Mostrar efectos activos
		print("\n3. Efectos activos:")
		var effects = heal_mgr.get_active_effects_info()
		if effects.size() > 0:
			for effect in effects:
				print("   - ", effect)
		else:
			print("   ❌ No hay efectos activos")
		
		# Verificar arma actual
		print("\n4. Arma actual:")
		if weapon_manager and weapon_manager.current_weapon:
			var weapon = weapon_manager.current_weapon
			print("   Nombre: ", weapon.get("name", "Desconocida"))
			print("   ID: ", weapon.get("weapon_type", -1))
			if weapon.has("healing_effects"):
				print("   Efectos curativos: ", weapon.healing_effects.size())
				for effect in weapon.healing_effects:
					print("     - ", effect.get("name", "Desconocido"))
			else:
				print("   ❌ No tiene efectos curativos")
	else:
		print("   ❌ HealingManager NO encontrado")
	
	print("\n5. Salud actual: ", PlayerState.health)
	print("==============================\n")

func initialize_inventory_system():
	if not has_node("InventoryManager"):
		var inventory_manager = Node.new()
		inventory_manager.name = "InventoryManager"
		inventory_manager.set_script(preload("res://Resource/scripts/Systems/Inventory/InventoryManager.gd"))
		add_child(inventory_manager)
		inventory_manager.initialize(self)

func debug_check_managers():
	print("=== VERIFICANDO MANAGERS ===")
	print("Hijos del Player:")
	for child in get_children():
		print("  - ", child.name, " (", child.get_class(), ")")
		if child.name == "InventoryManager":
			print("    InventoryManager ENCONTRADO!")
	
	print("Buscando por tipo InventoryManager:")
	var inventory_managers = find_children("*", "InventoryManager", true, false)
	for im in inventory_managers:
		print("  - Encontrado: ", im.name, " en ", im.get_path())

func _on_item_nearby_detected(item_name: String, item_description: String, can_pickup: bool):
	var player_ui = get_tree().get_first_node_in_group("PlayerUI")
	if player_ui and player_ui.has_method("_on_item_nearby_detected"):
		player_ui._on_item_nearby_detected(item_name, item_description, can_pickup)
	
	# También guardar referencia al item más cercano para recogerlo
	var items = get_tree().get_nodes_in_group("PickupItem")
	var closest_item = null
	var closest_distance = 3.0  # Distancia máxima
	
	for item in items:
		if is_instance_valid(item):
			var distance = global_position.distance_to(item.global_position)
			if distance < closest_distance:
				closest_distance = distance
				closest_item = item
	
	if closest_item:
		set_meta("closest_item", closest_item)

func try_pickup_weapon(weapon_id: int) -> bool:
	"""Intenta recoger un arma del suelo y equiparla en el PRIMER slot disponible (empieza desde 0)"""
	
	# Verificar inicialización
	if not _initialization_complete:
		print("⏳ Player: Inicialización en curso - Esperando para recoger arma ", weapon_id)
		await get_tree().process_frame
		if not _initialization_complete:
			await get_tree().create_timer(0.5).timeout
		print("✅ Player: Continuando con recogida de arma ", weapon_id)
	
	if not weapon_manager:
		print("❌ Player: WeaponManager no disponible")
		if SubtitleManager:
			SubtitleManager.display("Error al recoger arma", 2.0)
		return false
	
	print("\n🔫 Player.try_pickup_weapon() - ID: ", weapon_id)
	
	# 🔥 PASO 1: VERIFICAR ESPACIO EN WEAPON SLOTS (BUSCA DESDE SLOT 0)
	var target_slot = -1
	for i in range(weapon_manager.weapon_slots.size()):
		# ✅ Verificar si el slot está vacío (null o -1)
		if weapon_manager.weapon_slots[i] == null or weapon_manager.weapon_slots[i] == -1:
			target_slot = i
			print("   ✅ Slot de arma vacío encontrado: ", i)
			break
	
	if target_slot == -1:
		print("❌ No hay slots disponibles - Todos los slots están ocupados")
		if SubtitleManager:
			SubtitleManager.display("No hay espacio para más armas", 2.0)
		if AudioManager:
			AudioManager.play_sound("error")
		return false
	
	# 🔥 PASO 2: VERIFICAR ESPACIO EN INVENTARIO (solo por si acaso)
	if not inventory_manager:
		print("❌ InventoryManager no disponible")
		return false
	
	var empty_inventory_slot = inventory_manager.find_empty_slot()
	if empty_inventory_slot == -1:
		print("❌ No hay espacio en el inventario")
		if SubtitleManager:
			SubtitleManager.display("Inventario lleno", 2.0)
		if AudioManager:
			AudioManager.play_sound("error")
		return false
	
	# Verificar datos del arma
	var weapon_data = ItemDatabase.ITEM_DATA.get(weapon_id, {})
	if weapon_data.is_empty():
		print("❌ Arma con ID ", weapon_id, " no encontrada en ItemDatabase")
		return false
	
	# 🔥 PASO 3: AÑADIR AL INVENTARIO PRIMERO
	inventory_manager.player_inventory[empty_inventory_slot] = weapon_id
	print("   📦 Arma añadida al inventario en slot ", empty_inventory_slot)
	
	# 🔥 PASO 4: EQUIPAR EL ARMA EN EL SLOT ENCONTRADO (target_slot)
	var success = false
	
	# Mostrar información del slot donde se va a equipar
	print("   🔫 Equipando arma en slot: ", target_slot)
	
	if weapon_data.has("healing_effects"):
		print("   🩸 Arma con efectos curativos detectada")
		success = weapon_manager.equip_weapon_with_healing(weapon_id, target_slot)
		print("   🔫 Resultado equip_weapon_with_healing: ", success)
	else:
		print("   🔫 Arma sin efectos curativos")
		success = weapon_manager.equip_weapon_to_slot(weapon_id, target_slot)
		print("   🔫 Resultado equip_weapon_to_slot: ", success)
	
	if success:
		print("   ✅ Arma equipada correctamente en slot ", target_slot)
		
		# Configurar reserva de munición si no existe
		if not weapon_manager.reserve_ammo.has(weapon_id):
			var base_ammo = weapon_data.get("max_ammo", 0)
			var reserve_multiplier = weapon_data.get("reserve_multiplier", 3)
			weapon_manager.reserve_ammo[weapon_id] = base_ammo * reserve_multiplier
			print("   📦 Reserva de munición creada: ", base_ammo * reserve_multiplier)
		
		# Verificar WeaponLevelSystem
		if weapon_level_system and not weapon_level_system.has_weapon(weapon_id):
			print("   📊 Arma registrada en WeaponLevelSystem")
			weapon_level_system.add_weapon(weapon_id)
		
		# Mensaje de éxito
		if SubtitleManager:
			SubtitleManager.display("+" + weapon_data.get("name", "Arma"), 1.5)
		
		# Sonido
		if AudioManager and AudioManager.has_method("play_sound"):
			AudioManager.play_sound("weapon_pickup")
		
		# Actualizar UI
		if inventory_manager.has_signal("inventory_updated"):
			inventory_manager.inventory_updated.emit(inventory_manager.player_inventory)
		inventory_manager.update_inventory_ui()
		
		if has_signal("equipped_weapons_updated"):
			equipped_weapons_updated.emit(weapon_manager.get_equipped_weapons())
		
		print("   ✅ Proceso de recogida completado")
		return true
	else:
		print("   ❌ Error al equipar el arma - Revirtiendo inventario")
		# Revertir: quitar del inventario
		inventory_manager.player_inventory[empty_inventory_slot] = -1
		if SubtitleManager:
			SubtitleManager.display("No se pudo equipar el arma", 2.0)
		if AudioManager:
			AudioManager.play_sound("error")
		return false

func _on_item_nearby_lost():
	var player_ui = get_tree().get_first_node_in_group("PlayerUI")
	if player_ui and player_ui.has_method("_on_item_nearby_lost"):
		player_ui._on_item_nearby_lost()

func _on_melee_enemy_killed(enemy_type: String, experience: int):
	print("👊 [Player] _on_melee_enemy_killed - Enemigo: ", enemy_type, " EXP: ", experience)
	
	if weapon_manager and weapon_manager.has_method("_process_enemy_kill"):
		weapon_manager._process_enemy_kill(enemy_type, experience)
	
	var money_earned = experience * 2
	if GLOBAL and GLOBAL.has_method("add_money_global"):
		GLOBAL.add_money_global(money_earned, "melee_kill")
		print("💰 [Player] Dinero añadido por melee: ", money_earned)

func restore_normal_state():
	print("🔄 Restaurando estado normal del jugador...")
	
	current_state = PlayerGameState.NORMAL
	PlayerState.died = false
	PlayerState.health = PlayerState.max_health
	PlayerState.shield = 0
	if movement_controller:
		movement_controller.force_standing_state()
		movement_controller.is_crouching = false
	
	
	# Reactivar procesamiento
	set_process(true)
	set_physics_process(true)
	set_process_input(true)
	
	# Reactivar subsistemas
	if weapon_manager:
		weapon_manager.set_process(true)
		weapon_manager.set_physics_process(true)
	if movement_controller:
		movement_controller.set_process(true)
		movement_controller.set_physics_process(true)
	if combat_system:
		combat_system.set_process(true)
		combat_system.set_physics_process(true)
	
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Engine.time_scale = 1.0
	
	# Feedback visual
	add_camera_shake(0.2)
	
	# Período de invencibilidad
	_start_invincibility(2.0)
	
	print("✅ Jugador restaurado a estado normal")

func _start_invincibility(duration: float):
	set_meta("invincible", true)
	
	var player_ui = get_tree().get_first_node_in_group("PlayerUI")
	if player_ui and player_ui.has_method("start_invincibility_flash"):
		player_ui.start_invincibility_flash(duration)
	
	await get_tree().create_timer(duration).timeout
	if is_instance_valid(self):
		set_meta("invincible", false)
		
		if player_ui and player_ui.has_method("stop_invincibility_flash"):
			player_ui.stop_invincibility_flash()

func debug_weapon_levels():
	print("\n=== 🔫 DEBUG NIVELES DE ARMAS ===")
	if weapon_level_system:
		weapon_level_system.print_detailed_stats()
	else:
		print("❌ WeaponLevelSystem no disponible")
	print("================================\n")

func _on_crouch_state_changed(is_crouching: bool):
	pass

# Añadir esta función al final de Player.gd (antes del último '}')
func sync_money_with_global() -> void:
	"""Sincroniza el dinero del PlayerState con GLOBAL (GLOBAL es la fuente de verdad)"""
	if GLOBAL:
		var global_money = GLOBAL.get_global_money()
		if PlayerState.money != global_money:
			print("💰 Sincronizando dinero - Player: $", PlayerState.money, " -> GLOBAL: $", global_money)
			PlayerState.money = global_money
			money_updated.emit(global_money)

# ===== MÉTODOS PARA COMPRA/VENTA EN TIENDA =====

func add_item_to_inventory(item_id: int) -> bool:
	"""Añade un item al inventario (para compras de items)"""
	print("📦 [Player] Añadiendo item al inventario: ", item_id)
	
	if not inventory_manager:
		print("❌ inventory_manager no disponible")
		return false
	
	var success = inventory_manager.add_item(item_id)
	print("📦 Resultado add_item_to_inventory: ", success)
	return success

func remove_item_from_inventory(item_id: int) -> bool:
	"""Remueve un item del inventario (para ventas de items)"""
	print("🗑️ [Player] Removiendo item del inventario: ", item_id)
	
	if not inventory_manager:
		print("❌ inventory_manager no disponible")
		return false
	
	var success = inventory_manager.remove_item(item_id)
	print("📦 Resultado remove_item_from_inventory: ", success)
	return success

func equip_weapon_from_pickup(weapon_id: int) -> bool:
	"""Equipa un arma (para compras de armas)"""
	print("🔫 [Player] Equipando arma: ", weapon_id)
	
	if not weapon_manager:
		print("❌ weapon_manager no disponible")
		return false
	
	# Buscar slot vacío
	var target_slot = -1
	for i in range(weapon_manager.weapon_slots.size()):
		if weapon_manager.weapon_slots[i] == null or weapon_manager.weapon_slots[i] == -1:
			target_slot = i
			break
	
	if target_slot == -1:
		print("❌ No hay slots disponibles")
		return false
	
	# 🔥 IMPORTANTE: Usar equip_weapon_with_healing para armas con efectos curativos
	var weapon_data = ItemDatabase.ITEM_DATA.get(weapon_id, {})
	if weapon_data.has("healing_effects"):
		var success = weapon_manager.equip_weapon_with_healing(weapon_id, target_slot)
		print("🔫 Resultado equip_weapon_with_healing: ", success)
		return success
	else:
		var success = weapon_manager.equip_weapon_to_slot(weapon_id, target_slot)
		print("🔫 Resultado equip_weapon_to_slot: ", success)
		return success

func unequip_weapon_by_type(weapon_id: int) -> bool:
	"""Desequipa un arma por su ID (para ventas de armas)"""
	print("🔫 [Player] Desequipando arma: ", weapon_id)
	
	if not weapon_manager:
		print("❌ weapon_manager no disponible")
		return false
	
	# Buscar en qué slot está el arma
	var slot_index = -1
	for i in range(weapon_manager.weapon_slots.size()):
		if weapon_manager.weapon_slots[i] == weapon_id:
			slot_index = i
			break
	
	if slot_index == -1:
		print("❌ Arma no encontrada en slots")
		return false
	
	# Obtener inventario actual
	var inventory = inventory_manager.get_inventory() if inventory_manager else []
	
	# ✅ IMPORTANTE: Usar unequip_weapon_from_slot, NO remove_item_from_inventory
	var success = weapon_manager.unequip_weapon_from_slot(slot_index, inventory)
	
	if success and inventory_manager:
		# Actualizar inventario
		inventory_manager.player_inventory = inventory
		inventory_manager.inventory_updated.emit(inventory)
		print("✅ Arma desequipada y movida al inventario")
	
	print("🔫 Resultado unequip_weapon_from_slot: ", success)
	return success

func is_weapon_already_equipped(weapon_id: int) -> bool:
	"""Verifica si un arma ya está equipada"""
	if not weapon_manager:
		return false
	
	for i in range(weapon_manager.weapon_slots.size()):
		if weapon_manager.weapon_slots[i] == weapon_id:
			return true
	return false

func can_equip_weapon() -> bool:
	"""Verifica si hay espacio para equipar un arma"""
	if not weapon_manager:
		return false
	
	for i in range(weapon_manager.weapon_slots.size()):
		if weapon_manager.weapon_slots[i] == null or weapon_manager.weapon_slots[i] == -1:
			return true
	return false

func is_item_in_inventory(item_id: int) -> bool:
	"""Verifica si un item está en el inventario"""
	if not inventory_manager:
		return false
	
	var inventory = inventory_manager.get_inventory()
	return item_id in inventory

func set_inventory_open(opened: bool):
	"""Abre o cierra el inventario y pausa el movimiento a través del MovementController"""
	inventory_open = opened
	
	if opened:
		current_state = PlayerGameState.INVENTORY
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		
		# PAUSAR MOVIMIENTO
		if movement_controller:
			movement_controller.pause_movement()
		
		print("🎮 Player: Inventario ABIERTO - Movimiento PAUSADO")
	else:
		current_state = PlayerGameState.NORMAL
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		
		# REANUDAR MOVIMIENTO
		if movement_controller:
			movement_controller.resume_movement()
		
		print("🎮 Player: Inventario CERRADO - Movimiento REANUDADO")


func debug_weapon_equip_flow():
	"""Debug para verificar el flujo de equipamiento de armas curativas"""
	print("\n🧪 === DEBUG FLUJO DE EQUIPAMIENTO ===")
	
	# 1. Verificar WeaponManager
	print("1. WeaponManager existe: ", weapon_manager != null)
	if not weapon_manager:
		return
	
	# 2. Verificar HealingManager en WeaponManager
	print("2. healing_manager en WeaponManager: ", weapon_manager.healing_manager != null)
	
	# 3. Verificar WeaponHealingIntegration
	var healing_integration = null
	for child in weapon_manager.get_children():
		if child is WeaponHealingIntegration:
			healing_integration = child
			print("3. WeaponHealingIntegration encontrado: ", child.name)
			break
	
	if not healing_integration:
		print("❌ No se encontró WeaponHealingIntegration")
		return
	
	# 4. Verificar estado actual
	print("\n4. Estado actual:")
	print("   Arma actual: ", weapon_manager.current_weapon.get("name", "Ninguna"))
	print("   Slot actual: ", weapon_manager.current_slot)
	
	# 5. Mostrar efectos registrados en el integration
	print("\n5. Efectos en WeaponHealingIntegration:")
	if "slot_effects" in healing_integration:
		print("   slot_effects: ", healing_integration.slot_effects.keys())
		for slot in healing_integration.slot_effects.keys():
			print("     Slot ", slot, ":")
			for effect in healing_integration.slot_effects[slot]:
				print("       - ", effect.effect_name, " (", effect.get_class(), ")")
	
	# 6. Mostrar triggers en el integration
	print("\n6. Triggers en WeaponHealingIntegration:")
	if "slot_triggers" in healing_integration:
		print("   slot_triggers: ", healing_integration.slot_triggers.keys())
	
	# 7. Verificar HealingManager
	print("\n7. Estado de HealingManager:")
	if healing_manager:
		print("   active_effects.size() = ", healing_manager.active_effects.size())
		print("   active_triggers.keys() = ", healing_manager.active_triggers.keys())
	else:
		print("   ❌ healing_manager no disponible")
	
	print("====================================\n")

func debug_interaction() -> void:
	print("\n=== 🔍 DEBUG INTERACCIÓN ===")
	print("Estado actual: ", current_state)
	print("Items cercanos:")
	
	var weapon_pickups = get_tree().get_nodes_in_group("WeaponPickup")
	for pickup in weapon_pickups:
		if is_instance_valid(pickup):
			var distance = global_position.distance_to(pickup.global_position)
			print("  - ", pickup.get_weapon_name(), " a ", distance, "m")
	
	var closest = get_closest_weapon_pickup()
	if closest:
		print("✅ Arma más cercana: ", closest.get_weapon_name())
	else:
		print("❌ No hay armas cercanas")
	print("===========================\n")

# AÑADIR AL FINAL DE Player.gd
func _notification(what):
	match what:
		NOTIFICATION_ENTER_TREE:
			# Si estamos cargando una partida, restaurar datos
			if SaveSystem and SaveSystem.is_loading:
				print("🎮 Player entrando al árbol durante carga - Datos serán restaurados por SaveSystem")
		
		NOTIFICATION_READY:
			# Ya estás usando _ready() para esto
			pass

func _connect_effect_nodes():
	"""Conecta los nodos Blood y Health para efectos visuales"""
	
	# Nodo Blood (daño) - Rojo
	var blood_node = get_node_or_null("../Head/Camera3D/Blood")
	if not blood_node:
		blood_node = $Head/Camera3D/Blood if has_node("Head/Camera3D/Blood") else null
	
	if blood_node:
		print("✅ Nodo Blood encontrado: ", blood_node.name)
		set_meta("blood_node", blood_node)
	else:
		print("⚠️ Nodo Blood no encontrado en Head/Camera3D/Blood")
	
	# Nodo Health (curación) - Verde
	var health_node = get_node_or_null("../Head/Camera3D/Health")
	if not health_node:
		health_node = $Head/Camera3D/Health if has_node("Head/Camera3D/Health") else null
	
	if health_node:
		print("✅ Nodo Health encontrado: ", health_node.name)
		
		# 🔥 VERIFICAR QUE ES UN COLORRECT O TIENE COLOR VISIBLE
		if health_node is ColorRect:
			print("   ✅ Es ColorRect - Color: ", health_node.color)
			# Asegurar que el color tiene alpha visible
			var current_color = health_node.color
			if current_color.a < 0.5:
				print("   ⚠️ Color con alpha muy bajo - ajustando a 0.7")
				health_node.color = Color(current_color.r, current_color.g, current_color.b, 0.7)
		elif health_node is TextureRect:
			print("   ✅ Es TextureRect - Texture: ", health_node.texture)
			if not health_node.texture:
				print("   ⚠️ TextureRect sin textura - considera usar ColorRect")
		
		set_meta("health_node", health_node)
	else:
		print("⚠️ Nodo Health no encontrado en Head/Camera3D/Health")

# ===== HANDLERS PARA TARGETING SYSTEM (Items y Tiendas) =====

func _on_pickup_detected(item_name: String, item_description: String, can_pickup: bool):
	print("📦 Player: Item detectado - ", item_name)
	item_nearby_detected.emit(item_name, item_description, can_pickup)

func _on_pickup_lost():
	print("📦 Player: Item perdido de vista")
	item_nearby_lost.emit()

func _on_shop_detected(shop_name: String):
	print("🛒 Player: Tienda detectada - ", shop_name)
	item_nearby_detected.emit(shop_name, "Presiona E para abrir tienda", true)

func _on_shop_lost():
	print("🛒 Player: Tienda perdida de vista")
	item_nearby_lost.emit()

# ===== MIRA ROJA =====

func _on_target_acquired_for_crosshair(target_name: String, target_health: int, max_health: int):
	crosshair_color_changed.emit(Color(1, 0.2, 0.2, 1))
	print("🎯 Mira ROJA activada - Apuntando a: ", target_name)

func _on_target_lost_for_crosshair():
	crosshair_color_changed.emit(Color(1, 1, 1, 1))
	#print("🎯 Mira BLANCA restaurada")

# ===== RESET COMPLETO PARA HARDCORE =====
func force_hardcore_reset():
	"""Fuerza un reset completo del jugador para modo Hardcore"""
	print("💀 [HARDCORE] Forzando reset completo del jugador")
	
	# Resetear estadísticas básicas
	PlayerState.health = PlayerState.max_health
	PlayerState.shield = 0
	PlayerState.stamina = PlayerState.max_stamina
	PlayerState.money = 0
	PlayerState.died = false
	
	# Resetear velocidad y gravedad
	SPEED = base_speed
	BASE_SPEED = base_speed
	GRAVITY = 30.0
	JUMP_VELOCITY = 13.0
	velocity = Vector3.ZERO
	
	# Resetear armas
	if weapon_manager:
		weapon_manager.weapon_slots = [6, null, null, null]
		weapon_manager.current_slot = 0
		weapon_manager.reserve_ammo = {3: 60, 4: 24, 5: 90}
		weapon_manager.weapon_ammo_by_slot = [-1, -1, -1, -1]
		
		# Equipar arma inicial
		weapon_manager.equip_weapon_to_slot(6, 0)
		weapon_manager.current_weapon = {}
		weapon_manager.ammo = 0
		weapon_manager.max_ammo = 0
	
	# Resetear inventario
	if inventory_manager:
		inventory_manager.reset_inventory()
	
	# Resetear movimiento
	if movement_controller:
		movement_controller.velocity = Vector3.ZERO
		movement_controller.is_sprinting = false
		movement_controller.is_crouching = false
	
	# Resetear posición (si hay spawn point)
	var default_spawn = get_tree().get_first_node_in_group("SpawnPoint")
	if default_spawn:
		global_position = default_spawn.global_position
		rotation = default_spawn.rotation
		if head:
			head.rotation = Vector3.ZERO
	
	print("✅ [HARDCORE] Jugador reseteado completamente")

func _on_health_updated_for_headbob(health_value: int, max_health_value: int):
	var health_percentage = health_value / float(max_health_value)
	if head_bob_manager and head_bob_manager.has_method("update_player_state_headbob"):
		head_bob_manager.update_player_state_headbob(health_percentage, false, "")

func _on_stamina_phase_changed_for_headbob(phase: String):
	if not head_bob_manager:
		return
	
	match phase:
		"exhausted":
			head_bob_manager.set_walk_headbob_intensity(0.02, 5.0)
		"normal":
			head_bob_manager.set_walk_headbob_intensity(0.05, 10.0)
			head_bob_manager.set_run_headbob_intensity(0.08, 14.0)
		"combat":
			head_bob_manager.set_walk_headbob_intensity(0.07, 12.0)
			head_bob_manager.set_run_headbob_intensity(0.10, 16.0)
		"resting":
			head_bob_manager.set_walk_headbob_intensity(0.03, 8.0)

func trigger_landing_headbob(fall_distance: float):
	if head_bob_manager and head_bob_manager.has_method("trigger_fall_impact_headbob"):
		head_bob_manager.trigger_fall_impact_headbob(fall_distance)

func trigger_dash_headbob():
	if head_bob_manager and head_bob_manager.has_method("trigger_action_headbob"):
		head_bob_manager.trigger_action_headbob("dash")

func trigger_melee_headbob():
	if head_bob_manager and head_bob_manager.has_method("trigger_action_headbob"):
		head_bob_manager.trigger_action_headbob("melee")

func trigger_jump_headbob():
	if head_bob_manager and head_bob_manager.has_method("trigger_action_headbob"):
		head_bob_manager.trigger_action_headbob("jump")

func trigger_damage_headbob(damage_amount: int, damage_type: String = "normal"):
	if head_bob_manager and head_bob_manager.has_method("trigger_damage_headbob"):
		head_bob_manager.trigger_damage_headbob(damage_amount, damage_type)

# En Player.gd, dentro de initialize_all_systems(), después de initialize_headbob_manager()
func _connect_headbob_signals():
	if not head_bob_manager or not movement_controller:
		print("❌ No se pueden conectar señales - head_bob_manager o movement_controller null")
		return
	
	# Conectar señales de movimiento
	if movement_controller.has_signal("movement_state_changed") and head_bob_manager.has_method("_on_movement_state_changed"):
		if not movement_controller.movement_state_changed.is_connected(head_bob_manager._on_movement_state_changed):
			movement_controller.movement_state_changed.connect(head_bob_manager._on_movement_state_changed)
			print("✅ Conectada movement_state_changed a HeadBobManager")
	
	if movement_controller.has_signal("sprint_state_changed") and head_bob_manager.has_method("_on_sprint_state_changed"):
		if not movement_controller.sprint_state_changed.is_connected(head_bob_manager._on_sprint_state_changed):
			movement_controller.sprint_state_changed.connect(head_bob_manager._on_sprint_state_changed)
			print("✅ Conectada sprint_state_changed a HeadBobManager")
	
	if movement_controller.has_signal("crouch_state_changed") and head_bob_manager.has_method("_on_crouch_state_changed"):
		if not movement_controller.crouch_state_changed.is_connected(head_bob_manager._on_crouch_state_changed):
			movement_controller.crouch_state_changed.connect(head_bob_manager._on_crouch_state_changed)
			print("✅ Conectada crouch_state_changed a HeadBobManager")
	
	if movement_controller.has_signal("movement_direction_changed") and head_bob_manager.has_method("_on_movement_direction_changed"):
		if not movement_controller.movement_direction_changed.is_connected(head_bob_manager._on_movement_direction_changed):
			movement_controller.movement_direction_changed.connect(head_bob_manager._on_movement_direction_changed)
			print("✅ Conectada movement_direction_changed a HeadBobManager")
	
	# También conectar señales de PlayerState para efectos por estado
	if not PlayerState.health_updated.is_connected(_on_health_updated_for_headbob):
		PlayerState.health_updated.connect(_on_health_updated_for_headbob)
		print("✅ Conectada health_updated a HeadBobManager")
	
	if not PlayerState.stamina_phase_changed.is_connected(_on_stamina_phase_changed_for_headbob):
		PlayerState.stamina_phase_changed.connect(_on_stamina_phase_changed_for_headbob)
		print("✅ Conectada stamina_phase_changed a HeadBobManager")

func _connect_headbob_action_signals():
	if not head_bob_manager or not movement_controller:
		print("❌ No se pueden conectar señales de acción - head_bob_manager o movement_controller null")
		return
	
	# Conectar señal de dash
	if movement_controller.has_signal("dash_state_changed") and head_bob_manager.has_method("trigger_action_headbob"):
		if not movement_controller.dash_state_changed.is_connected(_on_dash_state_changed_for_headbob):
			movement_controller.dash_state_changed.connect(_on_dash_state_changed_for_headbob)
			print("✅ Conectada dash_state_changed para headbob")
	
	# Conectar señal de cambio de estado de aire (salto/aterrizaje)
	if movement_controller.has_signal("air_state_changed") and head_bob_manager.has_method("trigger_action_headbob"):
		if not movement_controller.air_state_changed.is_connected(_on_air_state_changed_for_headbob):
			movement_controller.air_state_changed.connect(_on_air_state_changed_for_headbob)
			print("✅ Conectada air_state_changed para headbob")

func _on_dash_state_changed_for_headbob(is_dashing: bool):
	if is_dashing and head_bob_manager:
		head_bob_manager.trigger_action_headbob("dash")

func _on_air_state_changed_for_headbob(is_in_air: bool):
	if not head_bob_manager:
		return
	
	if is_in_air:
		# Al saltar
		head_bob_manager.trigger_action_headbob("jump")
	else:
		# Al aterrizar
		head_bob_manager.trigger_action_headbob("land")

func _process_gamepad_input(delta: float):
	if current_state != PlayerGameState.NORMAL:
		return
	
	# TEMPORAL: Usar stick izquierdo para probar la cámara
	var gamepad_id = -1
	for i in range(4):
		if Input.is_joy_known(i):
			gamepad_id = i
			break
	
	if gamepad_id == -1:
		return
	
	# Leer stick izquierdo (temporal para pruebas)
	var look_x = Input.get_joy_axis(gamepad_id, JOY_AXIS_LEFT_X)
	var look_y = Input.get_joy_axis(gamepad_id, JOY_AXIS_LEFT_Y)
	
	if abs(look_x) > 0.1 or abs(look_y) > 0.1:
		if abs(look_x) < gamepad_deadzone:
			look_x = 0.0
		if abs(look_y) < gamepad_deadzone:
			look_y = 0.0
		
		if look_x != 0 or look_y != 0:
			var rotation_speed = gamepad_sensitivity * delta * 3.0
			rotation.y -= look_x * rotation_speed
			var new_rotation_x = head.rotation.x - look_y * rotation_speed
			new_rotation_x = clamp(new_rotation_x, -PI/2, PI/2)
			head.rotation.x = new_rotation_x
			print("🎮 Stick izquierdo controlando cámara - X:", look_x, " Y:", look_y)

func get_first_equipped_weapon() -> int:
	"""Obtiene la primera arma equipada que no sean las manos"""
	if weapon_manager:
		return weapon_manager.get_first_equipped_weapon()
	return -1

func _detect_gamepads():
	print("🔍 Buscando gamepads...")
	var connected = Input.get_connected_joypads()
	print("   Gamepads conectados según Godot: ", connected)
	
	if connected.is_empty():
		print("   ❌ No se detectaron gamepads nativamente")
		print("   💡 Los botones funcionan porque Windows traduce el gamepad a teclado")
		print("   💡 Para usar el stick derecho, necesitas:")
		print("      1. Cerrar Steam (si está abierto)")
		print("      2. Desactivar cualquier software de mapeo (JoyToKey, reWASD, etc.)")
		print("      3. Conectar el gamepad ANTES de abrir Godot")
		print("      4. Reiniciar el juego")
	else:
		print("   ✅ Gamepad detectado: ", Input.get_joy_name(connected[0]))

func set_blood_effects_enabled(enabled: bool):
	blood_effects_enabled = enabled
	var blood_node = get_meta("blood_node", null)
	if blood_node and blood_node is TextureRect:
		blood_node.visible = enabled
	print("🩸 Efectos de sangre: ", "Activados" if enabled else "Desactivados")

func set_particles_enabled(enabled: bool):
	particles_enabled = enabled
	for particle in get_tree().get_nodes_in_group("Particles"):
		particle.visible = enabled
		if not enabled:
			particle.emitting = false
	print("✨ Partículas: ", "Activadas" if enabled else "Desactivadas")

func set_ultra_low_mode(enabled: bool):
	ultra_low_mode = enabled
	if enabled:
		set_blood_effects_enabled(false)
		set_particles_enabled(false)
		# Reducir calidad de efectos visuales
		ProjectSettings.set_setting("rendering/particles/collision/decay_time", 0.5)
		print("👤 Modo Ultra-Low activado en Player")
	else:
		set_blood_effects_enabled(true)
		set_particles_enabled(true)
		print("👤 Modo Ultra-Low desactivado en Player")

func debug_animation_state() -> void:
	"""Función de diagnóstico para verificar el estado de animación"""
	print("\n=== 🔍 DIAGNÓSTICO DE ANIMACIONES ===")
	
	if weapon_visuals:
		print("WeaponVisuals:")
		print("  - current_animation: ", weapon_visuals.current_animation)
		print("  - current_priority: ", weapon_visuals.current_priority)
		print("  - is_melee_attacking: ", weapon_visuals.is_melee_attacking)
		print("  - is_kicking: ", weapon_visuals.is_kicking)
		print("  - is_moving: ", weapon_visuals.is_moving)
	
	if combat_system:
		print("\nCombatSystem:")
		print("  - is_melee_attacking: ", combat_system.is_melee_attacking)
		print("  - can_melee_attack: ", combat_system.can_melee_attack)
		print("  - melee_combo_count: ", combat_system.melee_combo_count)
	
	# Verificar animación actual en gun2d
	if gun2d and gun2d.sprite_frames:
		print("\nGun2D:")
		print("  - Current animation: ", gun2d.animation)
		print("  - Is playing: ", gun2d.is_playing())
		print("  - Frame: ", gun2d.frame, "/", gun2d.sprite_frames.get_frame_count(gun2d.animation) if gun2d.animation else 0)
	
	print("================================\n")

func debug_weapon_visuals_path() -> void:
	"""Diagnóstico para verificar las rutas de WeaponVisuals"""
	print("\n=== 🔍 DIAGNÓSTICO WEAPONVISUALS ===")
	
	# Verificar si weapon_visuals existe
	print("1. weapon_visuals existe: ", weapon_visuals != null)
	
	if weapon_visuals:
		print("2. gun2d en weapon_visuals: ", weapon_visuals.gun2d != null)
		print("3. player_node en weapon_visuals: ", weapon_visuals.player_node != null)
		
		if weapon_visuals.player_node:
			print("4. Buscando Gun en player_node:")
			
			# Probar diferentes rutas
			var test_paths = [
				"PlayerUI/GunBase/Gun",
				"PlayerUI/Gun",
				"Gun",
                "/root/PlayerUI/GunBase/Gun"
			]
			
			for path in test_paths:
				var node = weapon_visuals.player_node.get_node_or_null(path)
				if node:
					print("   ✅ Encontrado en: ", path, " - Tipo: ", node.get_class())
				else:
					print("   ❌ No encontrado en: ", path)
	
	print("================================\n")

func process_voice_cooldown(delta: float):
	if voice_cooldown > 0:
		voice_cooldown -= delta

func play_voice(sound_base: String, variations: int = 3):
	if voice_cooldown > 0:
		return
	
	var variant = randi() % variations + 1
	var sound_name = sound_base + "_" + str(variant)
	
	if AudioManager and AudioManager.has_method("play_sound"):
		AudioManager.play_sound(sound_name, 0.0)
		voice_cooldown = 4.0
