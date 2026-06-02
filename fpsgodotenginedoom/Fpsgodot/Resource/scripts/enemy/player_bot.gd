extends CharacterBody3D
#class_name EnemyBot

# ========== SEÑALES ==========
signal enemy_died
signal enemy_damage_taken(current_health, max_health)

# ========== ESTADOS DEL BOT ==========
enum BotState { IDLE, PATROL, COMBAT, SEARCH, FLEE, RELOAD }

# ========== CONFIGURACIÓN EXPORTADA ==========
@export var difficulty: float = 1.0
@export var aggression: float = 0.7
@export var caution: float = 0.5
@export var curiosity: float = 0.6
@export var awareness_range: float = 30.0
@export var combat_range: float = 25.0
@export var accuracy: float = 0.8

# ========== SALUD DEL BOT ==========
var health: int = 100
var max_health: int = 100

# ========== REFERENCIAS DE NODOS ==========
@onready var head = $Head
@onready var camera = $Head/Camera3D
@onready var ray = $Head/Camera3D/RayCast3D
@onready var collision_shape = $CollisionShape3D

# Referencias para sistemas (deben existir en la escena)
@onready var gun2d = $PlayerUI/GunBase/Gun
@onready var kick2d = $PlayerUI/GunBase/KickAnimations
@onready var bloodanim = $ScreenBlood
@onready var shieldanim = $AnimationShield

# ========== SISTEMAS (COPIADOS DE PLAYER) ==========
var weapon_manager: WeaponManager
var movement_controller: MovementController
var combat_system: CombatSystem
var weapon_visuals: WeaponVisuals
var head_bob_manager: Node
var camera_manager: Node

# ========== NAVEGACIÓN ==========
@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D
@onready var vision_ray: RayCast3D = $Head/Camera3D/VisionRayCast
@onready var bot_state_timer: Timer = $BotStateTimer
@onready var decision_timer: Timer = $DecisionTimer

# ========== VARIABLES DE ESTADO DEL BOT ==========
var current_state: BotState = BotState.IDLE
var target_enemy: Node3D = null
var last_known_position: Vector3
var patrol_points: Array[Vector3] = []
var current_patrol_index: int = 0
var time_since_last_shot: float = 0.0
var is_strafing: bool = false
var strafe_direction: Vector3 = Vector3.RIGHT
var strafe_timer: float = 0.0
var is_moving_to_target: bool = false

# ========== MOVIMIENTO (COPIADO DE PLAYER) ==========
@export var base_speed: float = 8.0
@export var SPEED: float = 6.0
@export var GRAVITY: float = 30.0
@export var JUMP_VELOCITY: float = 13.0
var velocity_y: float = 0.0
var is_on_floor_flag: bool = true

# ========== INICIALIZACIÓN ==========
func _ready():
	add_to_group("Enemy")
	add_to_group("Bot")
	
	# Configurar nodos básicos
	ensure_bot_nodes()
	
	# Inicializar sistemas (COPIADOS DE PLAYER)
	initialize_weapon_manager()
	initialize_movement_controller()
	initialize_combat_system()
	initialize_weapon_visuals()
	initialize_headbob_manager()
	
	# Configurar bot
	setup_bot_config()
	find_patrol_points()
	change_state(BotState.PATROL)
	
	# Iniciar timers
	if bot_state_timer: bot_state_timer.start()
	if decision_timer: decision_timer.start()
	
	print("🤖 Bot inicializado - Salud: ", health)

func ensure_bot_nodes():
	"""Crea toda la estructura de nodos que el bot necesita (copia del player)"""
	
	# ========== DECLARAR VARIABLES LOCALES ==========
	var player_ui: CanvasLayer
	var gun_base: Node2D
	var kick_anim: AnimatedSprite2D
	var gun_sprite: AnimatedSprite2D
	var blood: AnimatedSprite2D
	var shield_anim: AnimatedSprite2D
	
	if has_node("PlayerUI"):
		$PlayerUI.visible = false
		$PlayerUI.set_process(false)
		$PlayerUI.set_process_input(false)
		if has_node("ScreenBlood"):
			pass
			#$ScreenBlood.visible = false
		if has_node("AnimationShield"):
			pass
			#$AnimationShield.visible = false
	# ========== 1. NODOS PRINCIPALES ==========
	if not has_node("Head"):
		var head_node = Node3D.new()
		head_node.name = "Head"
		add_child(head_node)
		head = head_node
	
	if not has_node("CollisionShape3D"):
		var col_shape = CollisionShape3D.new()
		col_shape.name = "CollisionShape3D"
		var shape = CapsuleShape3D.new()
		shape.height = 2.0
		shape.radius = 0.5
		col_shape.shape = shape
		add_child(col_shape)
		collision_shape = col_shape
	
	# ========== 2. CÁMARA Y RAYCASTS ==========
	if not has_node("Head/Camera3D"):
		var cam = Camera3D.new()
		cam.name = "Camera3D"
		head.add_child(cam)
		camera = cam
	
	if not has_node("Head/Camera3D/RayCast3D"):
		var rc = RayCast3D.new()
		rc.name = "RayCast3D"
		rc.enabled = true
		rc.collision_mask = 0b1111
		rc.target_position = Vector3(0, 0, -50)
		camera.add_child(rc)
		ray = rc
	
	if not has_node("Head/Camera3D/VisionRayCast"):
		var vrc = RayCast3D.new()
		vrc.name = "VisionRayCast"
		vrc.target_position = Vector3(0, 0, -awareness_range)
		vrc.collision_mask = 0b1111
		camera.add_child(vrc)
		vision_ray = vrc
	
	# ========== 3. AUDIO ==========
	if not has_node("AudioStreamPlayer3D"):
		var audio1 = AudioStreamPlayer3D.new()
		audio1.name = "AudioStreamPlayer3D"
		add_child(audio1)
	
	if not has_node("AudioStreamPlayer3D2"):
		var audio2 = AudioStreamPlayer3D.new()
		audio2.name = "AudioStreamPlayer3D2"
		add_child(audio2)
	
	if not has_node("AudioStreamPlayer3D3"):
		var audio3 = AudioStreamPlayer3D.new()
		audio3.name = "AudioStreamPlayer3D3"
		add_child(audio3)
	
	# ========== 4. ANIMACIONES ==========
	if not has_node("AnimationPlayer"):
		var anim_player = AnimationPlayer.new()
		anim_player.name = "AnimationPlayer"
		add_child(anim_player)
	
	if not has_node("Node3D"):
		var node3d = Node3D.new()
		node3d.name = "Node3D"
		add_child(node3d)
		
		if not node3d.has_node("AnimationHead"):
			var anim_head = Node3D.new()
			anim_head.name = "AnimationHead"
			node3d.add_child(anim_head)
		
		if not node3d.has_node("AnimationWeapone"):
			var anim_weap = Node3D.new()
			anim_weap.name = "AnimationWeapone"
			node3d.add_child(anim_weap)
	
	# ========== 5. PLAYER UI ==========
	if not has_node("PlayerUI"):
		player_ui = CanvasLayer.new()
		player_ui.name = "PlayerUI"
		add_child(player_ui)
		
		# GunBase
		gun_base = Node2D.new()
		gun_base.name = "GunBase"
		player_ui.add_child(gun_base)
		
		# Labels básicos
		var reserve_ammo_label = Label.new()
		reserve_ammo_label.name = "ReserveAmmoLabel"
		gun_base.add_child(reserve_ammo_label)
		
		# Target Panel
		var target_panel = Panel.new()
		target_panel.name = "TargetPanel"
		gun_base.add_child(target_panel)
		
		var target_name = Label.new()
		target_name.name = "TargetNameLabel"
		target_panel.add_child(target_name)
		
		var target_health_bar = ProgressBar.new()
		target_health_bar.name = "TargetHealthBar"
		target_panel.add_child(target_health_bar)
		
		var target_health_label = Label.new()
		target_health_label.name = "TargetHealthLabel"
		target_panel.add_child(target_health_label)
		
		# KickAnimations y Gun (importantes para WeaponManager)
		kick_anim = AnimatedSprite2D.new()
		kick_anim.name = "KickAnimations"
		gun_base.add_child(kick_anim)
		kick2d = kick_anim
		
		gun_sprite = AnimatedSprite2D.new()
		gun_sprite.name = "Gun"
		gun_base.add_child(gun_sprite)
		gun2d = gun_sprite
	
	# ========== 6. EFECTOS VISUALES ==========
	if not has_node("ScreenBlood"):
		blood = AnimatedSprite2D.new()
		blood.name = "ScreenBlood"
		blood.visible = false
		player_ui.add_child(blood)
		bloodanim = blood
	
	if not has_node("AnimationShield"):
		shield_anim = AnimatedSprite2D.new()
		shield_anim.name = "AnimationShield"
		shield_anim.visible = false
		player_ui.add_child(shield_anim)
		shieldanim = shield_anim
	
	# ========== 7. NAVEGACIÓN ==========
	if not has_node("NavigationAgent3D"):
		var nav = NavigationAgent3D.new()
		nav.name = "NavigationAgent3D"
		nav.path_desired_distance = 1.0
		nav.target_desired_distance = 1.5
		nav.radius = 0.5
		add_child(nav)
		navigation_agent = nav
	
	# ========== 8. TIMERS ==========
	if not has_node("BotStateTimer"):
		var timer = Timer.new()
		timer.name = "BotStateTimer"
		timer.wait_time = 0.5
		timer.timeout.connect(_on_state_timer)
		add_child(timer)
		bot_state_timer = timer
	
	if not has_node("DecisionTimer"):
		var timer = Timer.new()
		timer.name = "DecisionTimer"
		timer.wait_time = 0.1
		timer.timeout.connect(_on_decision_timer)
		add_child(timer)
		decision_timer = timer

# ========== INICIALIZAR SISTEMAS ==========
func initialize_weapon_manager():
	weapon_manager = load("res://Resource/scripts/Systems/WeaponManager.gd").new()
	weapon_manager.name = "WeaponManager"
	add_child(weapon_manager)
	weapon_manager.initialize(self)
	weapon_manager.initialize_default_state()

func initialize_movement_controller():
	movement_controller = load("res://Resource/scripts/Systems/MovementController.gd").new()
	movement_controller.name = "MovementController"
	add_child(movement_controller)
	movement_controller.initialize(self)

func initialize_combat_system():
	combat_system = load("res://Resource/scripts/Systems/CombatSystem.gd").new()
	combat_system.name = "CombatSystem"
	add_child(combat_system)
	combat_system.initialize(self)

func initialize_weapon_visuals():
	weapon_visuals = load("res://Resource/scripts/Systems/WeaponVisuals.gd").new()
	weapon_visuals.name = "WeaponVisuals"
	add_child(weapon_visuals)
	weapon_visuals.initialize(self)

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

# ========== CONFIGURACIÓN DEL BOT ==========
func setup_bot_config():
	accuracy = clamp(accuracy * difficulty, 0.3, 0.98)
	awareness_range *= difficulty
	combat_range *= difficulty
	aggression = clamp(aggression * difficulty, 0.3, 0.9)
	caution = clamp(caution / difficulty, 0.2, 0.8)

func find_patrol_points():
	var markers = get_tree().get_nodes_in_group("PatrolPoints")
	for marker in markers:
		patrol_points.append(marker.global_position)
	
	if patrol_points.is_empty():
		for i in range(4):
			var angle = i * PI/2
			var offset = Vector3(cos(angle) * 10, 0, sin(angle) * 10)
			patrol_points.append(global_position + offset)

# ========== FÍSICA Y MOVIMIENTO ==========
func _physics_process(delta):
	# Gravedad
	if not is_on_floor():
		velocity_y -= GRAVITY * delta
	else:
		velocity_y = -0.1
	
	# Movimiento del bot
	var move_dir = Vector3.ZERO
	
	if current_state == BotState.COMBAT and target_enemy:
		move_dir = get_combat_movement(delta)
	elif is_moving_to_target and navigation_agent:
		move_dir = get_navigation_movement(delta)
	
	# Aplicar movimiento
	var horizontal_velocity = move_dir * SPEED
	velocity.x = horizontal_velocity.x
	velocity.z = horizontal_velocity.z
	velocity.y = velocity_y
	
	move_and_slide()
	
	# Actualizar estado en el suelo
	is_on_floor_flag = is_on_floor()
	
	# Procesar combate y detección
	update_enemy_detection()
	
	if current_state == BotState.COMBAT:
		process_combat(delta)

func get_combat_movement(delta: float) -> Vector3:
	if not target_enemy or not is_instance_valid(target_enemy):
		return Vector3.ZERO
	
	if is_strafing:
		strafe_timer -= delta
		if strafe_timer <= 0:
			is_strafing = false
		return strafe_direction
	
	var to_enemy = (target_enemy.global_position - global_position).normalized()
	
	if randf() > 0.7:
		return to_enemy
	else:
		return Vector3(to_enemy.z, 0, -to_enemy.x) * (1 if randf() > 0.5 else -1)

func get_navigation_movement(delta: float) -> Vector3:
	if navigation_agent.is_navigation_finished():
		is_moving_to_target = false
		_on_path_completed()
		return Vector3.ZERO
	
	var next_pos = navigation_agent.get_next_path_position()
	return (next_pos - global_position).normalized()

# ========== SISTEMA DE DETECCIÓN ==========
func update_enemy_detection():
	var closest_enemy = null
	var closest_dist = awareness_range + 1
	
	# Buscar enemigos (jugadores humanos)
	var players = get_tree().get_nodes_in_group("Player")
	
	for player in players:
		if not is_instance_valid(player) or player == self:
			continue
		
		# Verificar si el jugador está vivo
		if player.has_method("is_dead") and player.is_dead():
			continue
		
		var dist = global_position.distance_to(player.global_position)
		if dist > awareness_range:
			continue
		
		if has_line_of_sight(player) and dist < closest_dist:
			closest_dist = dist
			closest_enemy = player
	
	if closest_enemy and not target_enemy:
		acquire_target(closest_enemy)
	elif not closest_enemy and target_enemy:
		lose_target()

func has_line_of_sight(target: Node3D) -> bool:
	if not vision_ray:
		return false
	
	vision_ray.target_position = to_local(target.global_position + Vector3(0, 1, 0))
	vision_ray.force_raycast_update()
	
	return not vision_ray.is_colliding() or vision_ray.get_collider() == target

func acquire_target(enemy: Node3D):
	target_enemy = enemy
	last_known_position = enemy.global_position
	
	var dist = global_position.distance_to(enemy.global_position)
	if dist <= combat_range:
		change_state(BotState.COMBAT)
	else:
		change_state(BotState.SEARCH)
		move_to_position(last_known_position)

func lose_target():
	if randf() > caution:
		change_state(BotState.SEARCH)
		move_to_position(last_known_position)
	else:
		change_state(BotState.PATROL)
	
	target_enemy = null

# ========== COMBATE ==========
func process_combat(delta: float):
	if not target_enemy or not is_instance_valid(target_enemy):
		lose_target()
		return
	
	aim_at_target(delta)
	
	if not is_strafing and randf() > 0.98:
		is_strafing = true
		strafe_direction = Vector3.RIGHT if randf() > 0.5 else Vector3.LEFT
		strafe_timer = 1.5
	
	if can_shoot():
		weapon_manager.try_fire()
		time_since_last_shot = 0.0
		
		if should_reload():
			change_state(BotState.RELOAD)

func aim_at_target(delta: float):
	if not target_enemy or not is_instance_valid(target_enemy):
		return
	
	var target_pos = target_enemy.global_position + Vector3(0, 1, 0)
	
	if accuracy < 1.0:
		var error = (1.0 - accuracy) * 3.0
		target_pos += Vector3(
			randf_range(-error, error),
			randf_range(-error/2, error/2),
			randf_range(-error, error)
		)
	
	var target_dir = (target_pos - head.global_position).normalized()
	var target_rot_y = atan2(-target_dir.x, -target_dir.z)
	var target_rot_x = asin(target_dir.y)
	
	head.rotation.y = lerp_angle(head.rotation.y, target_rot_y, 0.1)
	head.rotation.x = lerp_angle(head.rotation.x, target_rot_x, 0.1)

func can_shoot() -> bool:
	if not weapon_manager or weapon_manager.is_melee_mode():
		return false
	
	if weapon_manager.ammo <= 0:
		return false
	
	time_since_last_shot += get_process_delta_time()
	var fire_rate = 8.0
	
	if time_since_last_shot < 1.0 / fire_rate:
		return false
	
	return true

func should_reload() -> bool:
	if not weapon_manager or weapon_manager.is_melee_mode():
		return false
	
	var ammo_pct = float(weapon_manager.ammo) / weapon_manager.max_ammo
	return ammo_pct < 0.2

# ========== DAÑO Y MUERTE ==========
func take_damage(damage: int, source: Node = null):
	health -= damage
	enemy_damage_taken.emit(health, max_health)
	
	# Efecto visual
	if bloodanim and bloodanim.has_method("play"):
		bloodanim.play("blood_effect")
	
	if health <= 0:
		die()

func die():
	enemy_died.emit()
	queue_free()

# ========== NAVEGACIÓN ==========
func move_to_position(pos: Vector3):
	if navigation_agent:
		navigation_agent.target_position = pos
		is_moving_to_target = true

func _on_path_completed():
	match current_state:
		BotState.PATROL:
			next_patrol_point()
		BotState.SEARCH:
			if not target_enemy:
				change_state(BotState.PATROL)

func next_patrol_point():
	if patrol_points.size() > 0:
		current_patrol_index = (current_patrol_index + 1) % patrol_points.size()
		move_to_position(patrol_points[current_patrol_index])

# ========== CAMBIO DE ESTADO ==========
func change_state(new_state: BotState):
	if new_state == current_state:
		return
	
	current_state = new_state
	
	match new_state:
		BotState.PATROL:
			next_patrol_point()
		BotState.RELOAD:
			await get_tree().create_timer(2.0).timeout
			change_state(BotState.COMBAT if target_enemy else BotState.PATROL)

func evaluate_state():
	if health < 30:
		change_state(BotState.FLEE)
		return
	
	if target_enemy and is_instance_valid(target_enemy):
		var dist = global_position.distance_to(target_enemy.global_position)
		if dist <= combat_range:
			if current_state != BotState.COMBAT:
				change_state(BotState.COMBAT)
		else:
			if current_state != BotState.SEARCH:
				change_state(BotState.SEARCH)
	else:
		if current_state not in [BotState.IDLE, BotState.PATROL]:
			change_state(BotState.PATROL)

# ========== TIMERS ==========
func _on_state_timer():
	evaluate_state()

func _on_decision_timer():
	if current_state == BotState.COMBAT and target_enemy and randf() > aggression:
		var r = randi() % 3
		match r:
			0:
				is_strafing = true
				strafe_direction = Vector3.RIGHT if randf() > 0.5 else Vector3.LEFT
				strafe_timer = 1.5
			1:
				var to_enemy = (target_enemy.global_position - global_position).normalized()
				move_to_position(global_position + to_enemy * 5)
			2:
				move_to_position(global_position + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)))

# ========== MÉTODOS REQUERIDOS POR LOS SISTEMAS ==========

func is_dead() -> bool:
	"""Los sistemas esperan este método"""
	return health <= 0

func is_bot() -> bool:
	"""Para identificar que es un bot"""
	return true

func get_enemy_cache() -> Array:
	"""Para compatibilidad con sistemas que esperan este método"""
	return get_tree().get_nodes_in_group("Player")

func get_health() -> int:
	"""Obtiene la salud actual"""
	return health

func get_max_health() -> int:
	"""Obtiene la salud máxima"""
	return max_health

func get_equipped_weapons() -> Array:
	"""Retorna las armas equipadas"""
	if weapon_manager:
		return weapon_manager.get_equipped_weapons()
	return [-1, -1, -1, -1]

func get_player_inventory() -> Array:
	"""Los bots no tienen inventario"""
	return []

func get_item_data() -> Dictionary:
	"""Retorna los datos de items"""
	return ItemDatabase.ITEM_DATA.duplicate()

func add_money(amount: int, source: String = "bot"):
	"""Los bots no ganan dinero"""
	pass

func spend_money(amount: int) -> bool:
	"""Los bots no gastan dinero"""
	return false

# ========== DEBUG ==========
func debug_bot_state():
	print("=== 🤖 ESTADO DEL BOT ===")
	print("❤️ Salud: ", health, "/", max_health)
	print("📍 Posición: ", global_position)
	print("🎯 Estado: ", current_state)
	print("🔫 Arma actual: ", weapon_manager.current_weapon.get("name", "Ninguna") if weapon_manager else "Sin arma")
	print("📦 Munición: ", weapon_manager.ammo if weapon_manager else 0, "/", weapon_manager.max_ammo if weapon_manager else 0)
	print("🎯 Target: ", target_enemy.name if target_enemy else "Ninguno")

# ========== CAMBIO DE CÁMARA ==========
func toggle_camera_mode():
	"""Cambia entre la cámara del player y la del bot"""
	if health <= 0: return
	
	# Obtener todos los personajes (players y bots)
	var players = get_tree().get_nodes_in_group("Player")
	var bots = get_tree().get_nodes_in_group("Bot")
	var all_characters = players + bots
	
	if all_characters.size() == 0: return
	
	# Encontrar la cámara actual
	var current_camera = get_viewport().get_camera_3d()
	var current_index = -1
	
	for i in range(all_characters.size()):
		if all_characters[i].has_node("Head/Camera3D") and all_characters[i].get_node("Head/Camera3D") == current_camera:
			current_index = i
			break
	
	# Calcular siguiente personaje
	var next_index = (current_index + 1) % all_characters.size()
	
	# Desactivar todas las cámaras y ocultar todas las UIs
	for character in all_characters:
		if character.has_node("Head/Camera3D"):
			character.get_node("Head/Camera3D").current = false
		if character.has_node("PlayerUI"):
			character.get_node("PlayerUI").visible = false
	
	# Activar la cámara y UI del siguiente personaje
	var next_character = all_characters[next_index]
	if next_character.has_node("Head/Camera3D"):
		next_character.get_node("Head/Camera3D").current = true
		print("🎥 Cámara cambiada a: ", next_character.name)
	
	# Mostrar UI solo si es un personaje jugable (opcional)
	if next_character.has_node("PlayerUI") and next_character.is_in_group("Player"):
		next_character.get_node("PlayerUI").visible = true
