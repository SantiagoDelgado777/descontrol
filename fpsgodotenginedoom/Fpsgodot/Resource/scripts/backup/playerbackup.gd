# res://Resource/scripts/Systems/WeaponManager.gd
# Sistema completo de gestión de armas, disparos, recargas, portales y experiencia
extends Node
#class_name WeaponManager

# ========== SEÑALES ==========
signal weapon_changed(slot, weapon_data)
signal weapon_fired(slot, current_ammo, max_ammo)
signal weapon_reloaded(slot)
signal ammo_updated(ammo_value, max_ammo_value)
signal reserve_ammo_updated(reserve_ammo_value, weapon_type)
signal player_damage_updated(total_damage)
signal weapon_level_up(weapon_id: int, new_level: int)
signal weapon_experience_gained(weapon_id: int, exp_gained: int)

# ========== SISTEMA DE PORTALES ==========
var portal_mode_active: bool = false
var portal_entrance: Node3D = null
var portal_exit: Node3D = null
var portal_scene: PackedScene = preload("res://Resource/scenes/portal.tscn")

# ========== VARIABLES DE ARMAS ==========
var current_weapon: Dictionary = {}
var current_slot: int = 0
var weapon_slots: Array = [null, null, null, null]
var ammo: int = 0
var max_ammo: int = 0
var reserve_ammo: Dictionary = {}
var weapon_ammo_by_slot: Array = [0, 0, 0, 0]
var equipped_weapons: Array = [-1, -1, -1, -1]
var base_damage: int = 10
var is_reloading: bool = false
var gundelay: float = 0.0
var current_weapon_name: String = "pistol"

# ========== SISTEMA DE PRESERVACIÓN DE MUNICIÓN ==========
var weapon_ammo_memory: Dictionary = {}
var weapon_ammo_preservation: Dictionary = {}  # {weapon_type: ammo_count}

# ========== SISTEMA DE EXPERIENCIA ==========
var weapon_level_system: WeaponLevelSystem
var weapon_upgrade_system: Node

# ========== REFERENCIAS ==========
var player_node: Node
var head: Node3D
var camera: Camera3D
var ray: RayCast3D
var gun2d: AnimatedSprite2D
var kick2d: AnimatedSprite2D

# ========== SISTEMA DE DECALS ==========
var decal_scene: PackedScene = preload("res://Resource/scenes/decal/bullet_decal.tscn")
var max_decals: int = 15
var decal_lifetime: float = 25.0
var spawned_decals: Array = []
var decal_enabled: bool = true

# ========== INICIALIZACIÓN ==========
func initialize(player: Node) -> void:
	"""Vincula este manager con un nodo Player específico"""
	player_node = player
	
	# Obtener referencias necesarias del jugador
	if player.has_node("Head"):
		head = player.head
	if player.has_node("Head/Camera3D"):
		camera = player.camera
	if player.has_node("Head/Camera3D/RayCast3D"):
		ray = player.ray
	if player.has_node("PlayerUI/GunBase/Gun"):
		gun2d = player.gun2d
	if player.has_node("PlayerUI/GunBase/KickAnimations"):
		kick2d = player.kick2d
	
	# Buscar sistemas de experiencia
	weapon_level_system = player.get_node_or_null("WeaponLevelSystem")
	if not weapon_level_system:
		weapon_level_system = get_tree().get_first_node_in_group("WeaponLevelSystem")
	
	weapon_upgrade_system = player.get_node_or_null("WeaponUpgradeSystem")
	
	# Conectar señales de experiencia si existen
	_connect_experience_signals()
	
	print("🔫 WeaponManager inicializado y vinculado a: ", player.name)

func _connect_experience_signals() -> void:
	"""Conecta las señales del sistema de experiencia"""
	if weapon_level_system:
		if weapon_level_system.has_signal("weapon_level_up"):
			if not weapon_level_system.weapon_level_up.is_connected(_on_weapon_level_up):
				weapon_level_system.weapon_level_up.connect(_on_weapon_level_up)
		
		if weapon_level_system.has_signal("weapon_experience_gained"):
			if not weapon_level_system.weapon_experience_gained.is_connected(_on_weapon_experience_gained):
				weapon_level_system.weapon_experience_gained.connect(_on_weapon_experience_gained)

func initialize_default_state() -> void:
	"""Inicializa estado por defecto de armas (con puños)"""
	weapon_slots = [6, null, null, null]  # ID 6 = Puños
	weapon_ammo_by_slot = [0, -1, -1, -1]
	reserve_ammo = {3: 60, 4: 24, 5: 90}
	equipped_weapons = [6, -1, -1, -1]
	current_slot = 0
	
	if weapon_slots[0] != null and weapon_slots[0] in ItemDatabase.ITEM_DATA:
		current_weapon = ItemDatabase.ITEM_DATA[weapon_slots[0]].duplicate()
		ammo = weapon_ammo_by_slot[0]
		max_ammo = current_weapon.get("max_ammo", 0)
		current_weapon_name = current_weapon.get("animation_base", "fists")
	
	print("🔫 Estado de armas por defecto inicializado")

# ========== ACTUALIZACIÓN POR FRAME ==========
func process(delta: float) -> void:
	"""Procesa el manager en cada frame"""
	update_gundelay(delta)
	
	if _can_shoot() and Input.is_action_pressed("Fire") and gundelay <= 0:
		try_fire()
	
	if Input.is_action_just_pressed("reload") and can_reload():
		start_reload()

func update_gundelay(delta: float) -> void:
	"""Actualiza el delay entre disparos"""
	if gundelay > 0:
		gundelay -= delta

# ========== SISTEMA DE DISPARO ==========
func try_fire() -> bool:
	"""Maneja todos los tipos de disparo"""
	if is_reloading or current_weapon.is_empty() or _is_weapon_switching() or _is_in_shop():
		return false
	
	if gundelay > 0:
		return false
	
	var weapon_id = current_weapon.get("weapon_type", -1)
	var is_left_click = Input.is_action_just_pressed("Fire")
	var is_right_click = Input.is_action_just_pressed("secondary_fire")
	
	# ============================================
	# 🌀 PORTAL GUN (ID 7)
	# ============================================
	if weapon_id == 7:
		if is_left_click:
			print("🔵 [PORTAL GUN] Click IZQUIERDO - Portal AZUL")
			return _handle_portal_fire(0)
		elif is_right_click:
			print("🟠 [PORTAL GUN] Click DERECHO - Portal NARANJA")
			return _handle_portal_fire(1)
		return false
	
	# ============================================
	# 🎲 GENERADOR DE ARMAS (ID 8)
	# ============================================
	if weapon_id == 8:
		if is_left_click and gundelay <= 0:
			print("🎲 [GENERADOR] Click IZQUIERDO - Generando arma")
			return _handle_weapon_spawner_fire()
		return false
	
	# ============================================
	# 💣 LANZAGRANADAS (ID 11)
	# ============================================
	if weapon_id == 11:
		if is_left_click:
			print("💣 [LANZAGRANADAS] Click IZQUIERDO - Lanzando granada")
			return _handle_grenade_launcher_fire()
		return false
	
	# ============================================
	# 🔫 ARMAS NORMALES (IDs: 3, 4, 5, 9, 10)
	# ============================================
	if is_left_click and gundelay <= 0:
		if ammo <= 0:
			if reserve_ammo.has(weapon_id) and reserve_ammo[weapon_id] > 0:
				print("🔄 Sin munición - Iniciando recarga automática...")
				start_reload()
			else:
				AudioManager.play_sound("empty")
				print("🔇 ¡Sin munición!")
			return false
		
		# Consumir munición
		ammo -= 1
		gundelay = current_weapon.get("effective_fire_rate", current_weapon.get("fire_rate", 0.3))
		
		# Guardar en array de munición por slot
		weapon_ammo_by_slot[current_slot] = ammo
		
		# Procesar el disparo
		_process_shot()
		
		# Emitir señales
		ammo_updated.emit(ammo, max_ammo)
		weapon_fired.emit(current_slot, ammo, max_ammo)
		
		print("🔫 Disparo normal - Munición: ", ammo, "/", max_ammo)
		
		if ammo <= 0:
			var weapon_type = weapon_slots[current_slot]
			if weapon_type != null and reserve_ammo.has(weapon_type) and reserve_ammo[weapon_type] > 0:
				print("🔄 Cargador vacío - Iniciando recarga...")
				start_reload()
		
		return true
	
	return false

func _process_shot() -> void:
	"""Procesa el disparo (raycast, daño, etc.)"""
	if not ray:
		return
	
	ray.force_raycast_update()
	
	if ray.is_colliding():
		var collision_point = ray.get_collision_point()
		var collision_normal = ray.get_collision_normal()
		var collider = ray.get_collider()
		
		_handle_shot_collision(collider, collision_point, collision_normal)

func _handle_shot_collision(collider: Object, position: Vector3, normal: Vector3) -> void:
	"""Maneja la colisión de un disparo"""
	if not is_instance_valid(collider):
		return
	
	if collider.is_in_group("Enemy"):
		var damage_amount = get_total_damage()
		
		if collider.has_method("take_damage"):
			collider.take_damage(damage_amount)
			
			if collider.has_method("is_dead") and collider.is_dead():
				var enemy_type = collider.name
				var experience = 25
				_process_enemy_kill(enemy_type, experience)
	else:
		_spawn_bullet_decal(position, normal)

# ========== SISTEMA DE RECARGA ==========
func can_reload() -> bool:
	"""Verifica si se puede recargar"""
	if is_reloading or current_weapon.is_empty() or ammo == max_ammo:
		return false
	
	var weapon_type = weapon_slots[current_slot]
	if weapon_type == null:
		return false
	
	return reserve_ammo.has(weapon_type) and reserve_ammo[weapon_type] > 0

func start_reload() -> void:
	"""Inicia la recarga del arma actual"""
	if is_reloading or current_weapon.is_empty() or ammo == max_ammo or _is_weapon_switching() or _is_in_shop():
		return
	
	var weapon_type = weapon_slots[current_slot]
	if weapon_type == null:
		return
	
	# Arma combinada (ID 11)
	if weapon_type == 11:
		var grenade_launcher = player_node.get_node_or_null("Head/GrenadeLauncher")
		if grenade_launcher and grenade_launcher.has_method("start_reload"):
			grenade_launcher.start_reload("normal")
			return
	
	# Armas normales
	if not reserve_ammo.has(weapon_type) or reserve_ammo[weapon_type] <= 0:
		print("❌ Sin munición de reserva para recargar")
		return
	
	is_reloading = true
	_set_reloading_state(true)
	AudioManager.play_sound("reload")
	
	var reload_time = current_weapon.get("effective_reload_time", current_weapon.get("reload_time", 2.0))
	print("🔄 Recargando... (", reload_time, " segundos)")
	
	var current_slot_before_reload = current_slot
	var weapon_type_before_reload = weapon_type
	
	await player_node.get_tree().create_timer(reload_time).timeout
	
	if (current_slot == current_slot_before_reload and 
		weapon_slots[current_slot] == weapon_type_before_reload and
		not current_weapon.is_empty()):
		
		var ammo_needed = max_ammo - ammo
		var ammo_available = reserve_ammo[weapon_type]
		var ammo_to_reload = min(ammo_needed, ammo_available)
		
		ammo += ammo_to_reload
		reserve_ammo[weapon_type] -= ammo_to_reload
		
		weapon_ammo_by_slot[current_slot] = ammo
		
		is_reloading = false
		_set_reloading_state(false)
		weapon_reloaded.emit(current_slot)
		ammo_updated.emit(ammo, max_ammo)
		reserve_ammo_updated.emit(reserve_ammo[weapon_type], weapon_type)
		
		print("✅ Recargado: +", ammo_to_reload, " balas (", ammo, "/", max_ammo, ") - Reserva: ", reserve_ammo[weapon_type])
	else:
		is_reloading = false
		_set_reloading_state(false)
		print("❌ Recarga cancelada - Arma cambiada durante la recarga")

# ========== SISTEMA DE CAMBIO DE ARMAS ==========
func switch_weapon(slot: int) -> bool:
	"""Cambia al arma en el slot especificado"""
	print("🔫 [SWITCH_WEAPON] Iniciando cambio a slot: ", slot)
	
	if slot < 0 or slot >= weapon_slots.size():
		print("❌ Slot inválido: ", slot)
		return false
	
	var weapon_type = weapon_slots[slot]
	
	if weapon_type == null:
		print("🎯 Slot vacío - Activando modo puños")
		return _activate_fists_mode()
	
	if is_reloading:
		print("🔄 Cancelando recarga previa al cambiar de arma")
		is_reloading = false
	
	if weapon_type != 7 and weapon_type != 8:
		_clear_portals()
	
	if weapon_type in ItemDatabase.ITEM_DATA:
		current_weapon = ItemDatabase.ITEM_DATA[weapon_type].duplicate()
		
		# Guardar munición del arma actual
		if current_slot >= 0 and current_slot < weapon_slots.size() and weapon_slots[current_slot] != null:
			weapon_ammo_by_slot[current_slot] = ammo
		
		current_slot = slot
		current_weapon = ItemDatabase.ITEM_DATA[weapon_type].duplicate()
		
		var weapon_id = current_weapon.get("weapon_type", -1)
		if weapon_id != -1:
			_apply_weapon_bonuses(weapon_id, current_weapon)
		
		var animation_base = current_weapon.get("animation_base", "pistol")
		current_weapon_name = animation_base
		
		portal_mode_active = current_weapon.get("portal_mode", false)
		
		max_ammo = current_weapon.get("effective_ammo", current_weapon.get("max_ammo", 0))
		if max_ammo <= 0:
			max_ammo = current_weapon.get("max_ammo", 12)
		
		var saved_ammo = weapon_ammo_by_slot[slot]
		if saved_ammo >= 0:
			ammo = saved_ammo
		else:
			if weapon_type == 7:
				ammo = 2
			else:
				ammo = max_ammo
			weapon_ammo_by_slot[slot] = ammo
		
		# Emitir señales
		ammo_updated.emit(ammo, max_ammo)
		weapon_changed.emit(slot, current_weapon)
		
		var total_damage = get_total_damage()
		player_damage_updated.emit(total_damage)
		
		var weapon_type_int = int(weapon_type)
		if reserve_ammo.has(weapon_type_int):
			reserve_ammo_updated.emit(reserve_ammo[weapon_type_int], weapon_type)
		
		print("✅ [SWITCH_WEAPON] Cambio completado exitosamente")
		return true
	
	print("❌ [SWITCH_WEAPON] Arma no encontrada en ItemDatabase.ITEM_DATA: ", weapon_type)
	return false

func equip_weapon_to_slot(slot: int, weapon_id: int) -> bool:
	"""Equipa un arma en un slot específico"""
	print("🎯 [EQUIP] Equipando arma en slot ", slot, " - Tipo: ", weapon_id)
	
	if slot < 0 or slot >= weapon_slots.size():
		print("❌ Slot inválido: ", slot)
		return false
	
	if weapon_id not in ItemDatabase.ITEM_DATA:
		print("❌ ID de arma inválido: ", weapon_id)
		return false
	
	var weapon_data = ItemDatabase.ITEM_DATA[weapon_id]
	
	# Manejo especial para puños
	if weapon_id == 6:
		return _equip_fists_to_slot(slot)
	
	var max_ammo_for_weapon = weapon_data.get("max_ammo", 12)
	
	# Verificar si el arma ya está equipada en otro slot
	var existing_slot = -1
	for i in range(weapon_slots.size()):
		if weapon_slots[i] == weapon_id:
			existing_slot = i
			break
	
	if existing_slot != -1:
		print("🔄 Arma ya equipada en slot ", existing_slot, ", intercambiando...")
		return _swap_weapon_slots_with_ammo_preservation(existing_slot, slot)
	
	# Preservar munición del slot actual
	var current_weapon_in_slot = weapon_slots[slot]
	if current_weapon_in_slot != null:
		var current_ammo_in_slot = weapon_ammo_by_slot[slot]
		if current_ammo_in_slot > 0:
			_preserve_weapon_ammo_for_type(current_weapon_in_slot, current_ammo_in_slot)
	
	# Equipar nueva arma
	weapon_slots[slot] = weapon_id
	equipped_weapons[slot] = weapon_id
	
	# Determinar munición inicial
	var initial_ammo = _get_preserved_ammo_for_type(weapon_id)
	if initial_ammo == -1:
		initial_ammo = max_ammo_for_weapon
	
	weapon_ammo_by_slot[slot] = initial_ammo
	
	# Inicializar reserva si no existe
	if not reserve_ammo.has(weapon_id):
		reserve_ammo[weapon_id] = max_ammo_for_weapon * 5
	
	# Si es el slot actual, cambiar inmediatamente
	if slot == current_slot:
		switch_weapon(slot)
	
	# Registrar en sistema de experiencia
	if weapon_level_system and weapon_level_system.has_method("add_weapon"):
		if not weapon_level_system.has_weapon(weapon_id):
			weapon_level_system.add_weapon(weapon_id)
	
	print("✅ Arma normal equipada exitosamente: ", weapon_data.get("name", "Desconocida"), " con ", initial_ammo, " balas")
	return true

func unequip_weapon_from_slot(slot_index: int, inventory: Array) -> bool:
	"""Desequipa un arma de un slot y la mueve al inventario"""
	if slot_index < 0 or slot_index >= weapon_slots.size():
		return false
	
	var weapon_type = weapon_slots[slot_index]
	if weapon_type == null:
		return false
	
	print("🔫 Desequipando arma del slot ", slot_index, " - Tipo: ", weapon_type)
	
	# Buscar espacio en inventario
	var empty_inventory_slot = -1
	for i in range(inventory.size()):
		if inventory[i] == -1:
			empty_inventory_slot = i
			break
	
	if empty_inventory_slot == -1:
		print("❌ No hay espacio en el inventario")
		return false
	
	# Preservar munición
	var current_ammo = weapon_ammo_by_slot[slot_index]
	_preserve_weapon_ammo_for_type(weapon_type, current_ammo)
	
	# Mover al inventario
	inventory[empty_inventory_slot] = weapon_type
	
	# Limpiar slot
	weapon_slots[slot_index] = null
	equipped_weapons[slot_index] = -1
	weapon_ammo_by_slot[slot_index] = -1
	
	print("✅ Arma desequipada y movida al inventario")
	return true

# ========== FUNCIONES DE MUNICIÓN ==========
func add_ammo(amount: int, weapon_type: int = -1) -> void:
	"""Añade munición a la reserva"""
	if amount <= 0:
		return
	
	if weapon_type == -1:
		for wt in reserve_ammo:
			reserve_ammo[wt] += amount
			reserve_ammo_updated.emit(reserve_ammo[wt], wt)
	else:
		var weapon_type_int = int(weapon_type)
		if reserve_ammo.has(weapon_type_int):
			reserve_ammo[weapon_type_int] += amount
			reserve_ammo_updated.emit(reserve_ammo[weapon_type_int], weapon_type_int)
		else:
			reserve_ammo[weapon_type_int] = amount
			reserve_ammo_updated.emit(reserve_ammo[weapon_type_int], weapon_type_int)

func get_ammo_info() -> Dictionary:
	"""Obtiene información de la munición actual"""
	var weapon_type = weapon_slots[current_slot]
	var reserve = reserve_ammo.get(weapon_type, 0) if weapon_type != null else 0
	
	return {
		"current_ammo": ammo,
		"max_ammo": max_ammo,
		"reserve_ammo": reserve,
		"total_ammo": ammo + reserve,
		"weapon_type": weapon_type
	}

func get_current_reserve_ammo() -> int:
	"""Obtiene la munición de reserva del arma actual"""
	var weapon_type = weapon_slots[current_slot]
	if weapon_type != null and reserve_ammo.has(weapon_type):
		return reserve_ammo[weapon_type]
	return 0

func get_total_damage() -> int:
	"""Obtiene el daño total del arma actual"""
	if not current_weapon.is_empty():
		return current_weapon.get("effective_damage", current_weapon.get("damage", 10))
	return base_damage

# ========== SISTEMA DE EXPERIENCIA ==========
func _process_enemy_kill(enemy_type: String, experience: int = 25) -> void:
	"""Procesa la muerte de un enemigo para experiencia"""
	if not weapon_level_system:
		return
	
	var weapon_id = -1
	if not current_weapon.is_empty():
		weapon_id = current_weapon.get("weapon_type", -1)
	else:
		if current_slot >= 0 and current_slot < weapon_slots.size():
			weapon_id = weapon_slots[current_slot]
	
	if weapon_id != null and weapon_id != -1:
		if not weapon_level_system.has_weapon(weapon_id):
			weapon_level_system.add_weapon(weapon_id)
		
		var leveled_up = weapon_level_system.add_experience(weapon_id, experience)
		
		var money_earned = experience * 2
		if GLOBAL and GLOBAL.has_method("add_money_global"):
			GLOBAL.add_money_global(money_earned, "fps_enemigo")

func _on_weapon_level_up(weapon_id: int, new_level: int) -> void:
	"""Callback cuando un arma sube de nivel"""
	print("🎯 WeaponManager - weapon_level_up: ", weapon_id, " -> Nivel ", new_level)
	
	weapon_level_up.emit(weapon_id, new_level)
	
	if current_weapon.get("weapon_type", -1) == weapon_id:
		print("🎯 Aplicando mejoras al arma actual...")
		_apply_weapon_bonuses(weapon_id, current_weapon)
		weapon_changed.emit(current_slot, current_weapon)
		
		AudioManager.play_sound("level_up")

func _on_weapon_experience_gained(weapon_id: int, exp_gained: int) -> void:
	"""Callback cuando un arma gana experiencia"""
	print("🎯 WeaponManager - weapon_experience_gained: ", weapon_id, " +", exp_gained, " EXP")
	
	weapon_experience_gained.emit(weapon_id, exp_gained)

# ========== SISTEMA DE PORTALES ==========
func _handle_portal_fire(portal_mode: int) -> bool:
	"""Maneja el disparo de la Portal Gun"""
	if not ray:
		return false
	
	ray.force_raycast_update()
	if not ray.is_colliding():
		AudioManager.play_sound("error")
		return false
	
	if ammo <= 0:
		AudioManager.play_sound("empty")
		return false
	
	var collision_point = ray.get_collision_point()
	var collision_normal = ray.get_collision_normal()
	
	var portal_path = "res://Resource/scenes/portal.tscn"
	if not ResourceLoader.exists(portal_path):
		return false
	
	var portal_scene = load(portal_path)
	if not portal_scene:
		return false
	
	var portal = portal_scene.instantiate()
	var root = player_node.get_tree().current_scene
	if not root:
		root = player_node.get_tree().root
	
	root.add_child(portal)
	portal.global_position = collision_point + collision_normal * 0.2
	portal.visible = true
	
	# Consumir munición
	ammo -= 1
	weapon_ammo_by_slot[current_slot] = ammo
	ammo_updated.emit(ammo, max_ammo)
	
	if portal_mode == 0:
		if portal_entrance and is_instance_valid(portal_entrance):
			portal_entrance.queue_free()
		portal.is_entrance = true
		portal.portal_color = Color(0, 0.8, 1)
		portal_entrance = portal
	else:
		if portal_exit and is_instance_valid(portal_exit):
			portal_exit.queue_free()
		portal.is_entrance = false
		portal.portal_color = Color(1, 0.5, 0)
		portal_exit = portal
	
	if portal_entrance and portal_exit:
		_connect_portals()
	
	AudioManager.play_sound("portal_place")
	return true

func _connect_portals() -> void:
	"""Conecta los portales entre sí"""
	if not portal_entrance or not portal_exit:
		return
	
	if portal_entrance.has_method("set_other_portal"):
		portal_entrance.set_other_portal(portal_exit)
	
	if portal_exit.has_method("set_other_portal"):
		portal_exit.set_other_portal(portal_entrance)
	
	if "other_portal_node" in portal_entrance:
		portal_entrance.other_portal_node = portal_exit
	
	if "other_portal_node" in portal_exit:
		portal_exit.other_portal_node = portal_entrance
	
	print("✅ Portales conectados")

func _clear_portals() -> void:
	"""Elimina todos los portales activos"""
	if portal_entrance and is_instance_valid(portal_entrance):
		portal_entrance.queue_free()
		portal_entrance = null
	
	if portal_exit and is_instance_valid(portal_exit):
		portal_exit.queue_free()
		portal_exit = null

# ========== ARMAS ESPECIALES ==========
func _handle_weapon_spawner_fire() -> bool:
	"""Maneja el disparo del generador de armas"""
	if ammo <= 0:
		AudioManager.play_sound("empty")
		return false
	
	var weapon_spawner = player_node.get_node_or_null("WeaponSpawnerInstance")
	if not weapon_spawner:
		var spawner_scene = load("res://Resource/scenes/weapons/WeaponSpawner.tscn")
		if spawner_scene:
			weapon_spawner = spawner_scene.instantiate()
			weapon_spawner.name = "WeaponSpawnerInstance"
			player_node.add_child(weapon_spawner)
		else:
			return false
	
	var spawner_data = current_weapon.get("spawner_data", {})
	if weapon_spawner.has_method("setup"):
		weapon_spawner.setup(spawner_data)
	
	if weapon_spawner.has_method("fire"):
		var success = weapon_spawner.fire(ray, head)
		
		if success:
			ammo -= 1
			weapon_ammo_by_slot[current_slot] = ammo
			ammo_updated.emit(ammo, max_ammo)
			gundelay = current_weapon.get("fire_rate", 0.8)
			AudioManager.play_sound("spawner_fire")
			return true
	
	return false

func _handle_grenade_launcher_fire() -> bool:
	"""Maneja el disparo del lanzagranadas"""
	var grenade_launcher = player_node.get_node_or_null("Head/GrenadeLauncher")
	
	if not grenade_launcher:
		grenade_launcher = _load_grenade_launcher()
	
	if grenade_launcher and grenade_launcher.has_method("fire_grenade"):
		var success = grenade_launcher.fire_grenade()
		
		if success:
			gundelay = current_weapon.get("fire_rate", 0.8)
			ammo_updated.emit(ammo, max_ammo)
			weapon_fired.emit(current_slot, ammo, max_ammo)
			return true
		else:
			if grenade_launcher.has_method("start_reload"):
				grenade_launcher.start_reload()
			return false
	
	return false

func _load_grenade_launcher() -> Node:
	"""Carga el lanzagranadas"""
	if head:
		var existing = head.get_node_or_null("GrenadeLauncher")
		if existing:
			return existing
	
	var scene_path = "res://Resource/scenes/weapons/GrenadeLauncher.tscn"
	if ResourceLoader.exists(scene_path) and head:
		var scene = load(scene_path)
		var instance = scene.instantiate()
		instance.name = "GrenadeLauncher"
		head.add_child(instance)
		return instance
	
	return null

# ========== FUNCIONES DE UTILIDAD ==========
func get_current_weapon() -> Dictionary:
	"""Obtiene el arma actual"""
	return current_weapon.duplicate()

func get_weapon_slots() -> Array:
	"""Obtiene los slots de armas"""
	return weapon_slots.duplicate()

func get_equipped_weapons() -> Array:
	"""Obtiene las armas equipadas"""
	return equipped_weapons.duplicate()

func get_weapon_ammo_by_slot() -> Array:
	"""Obtiene la munición por slot"""
	return weapon_ammo_by_slot.duplicate()

func get_reserve_ammo() -> Dictionary:
	"""Obtiene la munición de reserva"""
	return reserve_ammo.duplicate()

func get_max_ammo_for_weapon(weapon_id: int) -> int:
	"""Obtiene la munición máxima para un arma"""
	match weapon_id:
		3: return 12  # Pistola
		4: return 6   # Escopeta
		5: return 30  # Subfusil
		7: return 2   # Portal Gun
		8: return 10  # Generador
		11: return 5  # Lanzagranadas
		_: return 12

func is_melee_mode() -> bool:
	"""Verifica si está en modo melee (puños)"""
	return current_slot == -1

func can_fire() -> bool:
	"""Verifica si se puede disparar"""
	return not is_reloading and not current_weapon.is_empty() and not _is_weapon_switching() and not _is_in_shop()

# ========== SISTEMA DE PRESERVACIÓN DE MUNICIÓN ==========
func _preserve_weapon_ammo_for_type(weapon_type: int, ammo_count: int) -> void:
	"""Preserva munición para un tipo de arma"""
	weapon_ammo_preservation[weapon_type] = ammo_count

func _get_preserved_ammo_for_type(weapon_type: int) -> int:
	"""Obtiene munición preservada"""
	return weapon_ammo_preservation.get(weapon_type, -1)

func _get_preserved_ammo(weapon_type: int) -> int:
	"""Obtiene munición preservada de memoria"""
	return weapon_ammo_memory.get(weapon_type, -1)

func _clear_preserved_ammo(weapon_type: int) -> void:
	"""Limpia munición preservada"""
	if weapon_ammo_memory.has(weapon_type):
		weapon_ammo_memory.erase(weapon_type)

# ========== FUNCIONES PRIVADAS ==========
func _can_shoot() -> bool:
	"""Verifica si se puede disparar en el estado actual del jugador"""
	if not player_node:
		return true
	
	if player_node.has_method("is_firing_blocked"):
		return not player_node.is_firing_blocked()
	
	return true

func _is_weapon_switching() -> bool:
	"""Verifica si el jugador está cambiando de arma"""
	return player_node.has_method("is_weapon_switching") and player_node.is_weapon_switching

func _is_in_shop() -> bool:
	"""Verifica si el jugador está en una tienda"""
	return player_node.has_method("is_in_shop") and player_node.in_shop

func _set_reloading_state(reloading: bool) -> void:
	"""Establece el estado de recarga en el jugador"""
	if player_node.has_method("set_reloading_state"):
		player_node.set_reloading_state(reloading)

func _apply_weapon_bonuses(weapon_id: int, weapon_data: Dictionary) -> void:
	"""Aplica bonificaciones al arma basadas en nivel y mejoras"""
	if not weapon_level_system or not weapon_upgrade_system:
		return
	
	if not weapon_level_system.has_method("get_weapon_level") or not weapon_upgrade_system.has_method("calculate_weapon_bonuses"):
		return
	
	var weapon_level = weapon_level_system.get_weapon_level(weapon_id)
	var level_bonus_damage = weapon_level_system.get_weapon_damage(weapon_id, weapon_data.get("damage", 10))
	var upgrade_bonuses = weapon_upgrade_system.calculate_weapon_bonuses(weapon_id)
	
	var base_damage = weapon_data.get("damage", 10)
	var base_fire_rate = weapon_data.get("fire_rate", 0.3)
	var base_ammo = weapon_data.get("max_ammo", 12)
	var base_reload_time = weapon_data.get("reload_time", 2.0)
	
	var level_scale = 1.0 + (weapon_level * 0.08)
	var damage_scale = 1.0 + (weapon_level * 0.12)
	var fire_rate_scale = 1.0 + (weapon_level * 0.06)
	
	weapon_data["effective_damage"] = int(level_bonus_damage * upgrade_bonuses.get("damage_multiplier", 1.0) * damage_scale)
	weapon_data["effective_fire_rate"] = max(base_fire_rate * upgrade_bonuses.get("fire_rate_multiplier", 1.0) * (1.0 / fire_rate_scale), 0.05)
	weapon_data["effective_ammo"] = int(base_ammo * upgrade_bonuses.get("ammo_multiplier", 1.0) * level_scale)
	weapon_data["effective_reload_time"] = max(base_reload_time * upgrade_bonuses.get("reload_multiplier", 1.0) * (1.0 / level_scale), 0.5)

func _equip_fists_to_slot(slot: int) -> bool:
	"""Equipa puños en un slot (solo una instancia)"""
	print("👊 Verificando duplicados de puños...")
	
	var existing_fists_slot = -1
	for i in range(weapon_slots.size()):
		if weapon_slots[i] == 6:
			existing_fists_slot = i
			break
	
	if existing_fists_slot != -1:
		if slot != existing_fists_slot:
			print("🔄 Moviendo puños del slot ", existing_fists_slot, " al slot ", slot)
			
			weapon_slots[existing_fists_slot] = null
			equipped_weapons[existing_fists_slot] = -1
			weapon_ammo_by_slot[existing_fists_slot] = -1
			
			weapon_slots[slot] = 6
			equipped_weapons[slot] = 6
			weapon_ammo_by_slot[slot] = 0
			
			if slot == current_slot:
				switch_weapon(slot)
			
			return true
		else:
			print("✅ Puños ya están en este slot")
			return false
	
	# Equipar puños por primera vez
	weapon_slots[slot] = 6
	equipped_weapons[slot] = 6
	weapon_ammo_by_slot[slot] = 0
	
	if slot == current_slot:
		switch_weapon(slot)
	
	return true

func _activate_fists_mode() -> bool:
	"""Activa el modo puños (slot -1)"""
	current_slot = -1
	current_weapon = {
		"name": "Puños",
		"damage": 10,
		"is_melee": true,
		"animation_base": "fists",
		"weapon_type": -1
	}
	current_weapon_name = "fists"
	ammo = 0
	max_ammo = 0
	
	weapon_changed.emit(-1, current_weapon)
	ammo_updated.emit(0, 0)
	player_damage_updated.emit(get_total_damage())
	reserve_ammo_updated.emit(0, 6)
	
	return true

func _swap_weapon_slots_with_ammo_preservation(slot_a: int, slot_b: int) -> bool:
	"""Intercambia armas entre slots preservando munición específica"""
	var weapon_a = weapon_slots[slot_a]
	var weapon_b = weapon_slots[slot_b]
	var ammo_a = weapon_ammo_by_slot[slot_a]
	var ammo_b = weapon_ammo_by_slot[slot_b]
	
	# Preservar munición actual
	if weapon_a != null:
		_preserve_weapon_ammo_for_type(weapon_a, ammo_a)
	
	if weapon_b != null:
		_preserve_weapon_ammo_for_type(weapon_b, ammo_b)
	
	# Intercambiar armas
	weapon_slots[slot_a] = weapon_b
	weapon_slots[slot_b] = weapon_a
	
	equipped_weapons[slot_a] = weapon_b if weapon_b != null else -1
	equipped_weapons[slot_b] = weapon_a if weapon_a != null else -1
	
	# Restaurar munición específica
	if weapon_slots[slot_a] != null:
		var preserved_ammo_a = _get_preserved_ammo_for_type(weapon_slots[slot_a])
		if preserved_ammo_a != -1:
			weapon_ammo_by_slot[slot_a] = preserved_ammo_a
	
	if weapon_slots[slot_b] != null:
		var preserved_ammo_b = _get_preserved_ammo_for_type(weapon_slots[slot_b])
		if preserved_ammo_b != -1:
			weapon_ammo_by_slot[slot_b] = preserved_ammo_b
	
	return true

# ========== SISTEMA DE DECALS ==========
func _spawn_bullet_decal(position: Vector3, normal: Vector3) -> void:
	"""Crea una marca de bala en la superficie"""
	if not decal_enabled or not decal_scene:
		return
	
	var decal_instance = decal_scene.instantiate()
	player_node.get_tree().current_scene.add_child(decal_instance)
	
	decal_instance.global_position = position + normal * 0.02
	decal_instance.look_at(position + normal, Vector3.UP)
	
	if decal_instance.has_method("set_lifetime"):
		decal_instance.set_lifetime(decal_lifetime)
	
	_manage_decal_limit(decal_instance)

func _manage_decal_limit(new_decal: Node3D) -> void:
	"""Mantiene un límite de marcas activas"""
	spawned_decals.append(new_decal)
	
	if spawned_decals.size() > max_decals:
		var oldest_decal = spawned_decals.pop_front()
		if is_instance_valid(oldest_decal):
			oldest_decal.queue_free()

# ========== MÉTODOS DE GUARDADO ==========
func get_save_data() -> Dictionary:
	"""Obtiene datos para guardar"""
	return {
		"current_slot": current_slot,
		"weapon_slots": weapon_slots.duplicate(),
		"weapon_ammo_by_slot": weapon_ammo_by_slot.duplicate(),
		"reserve_ammo": reserve_ammo.duplicate(),
		"equipped_weapons": equipped_weapons.duplicate()
	}

func load_save_data(data: Dictionary) -> void:
	"""Carga datos guardados"""
	if data.has("current_slot"):
		current_slot = data.current_slot
	
	if data.has("weapon_slots"):
		weapon_slots = data.weapon_slots.duplicate()
	
	if data.has("weapon_ammo_by_slot"):
		weapon_ammo_by_slot = data.weapon_ammo_by_slot.duplicate()
	
	if data.has("reserve_ammo"):
		reserve_ammo = data.reserve_ammo.duplicate()
	
	if data.has("equipped_weapons"):
		equipped_weapons = data.equipped_weapons.duplicate()

# ========== VERIFICACIÓN Y MANTENIMIENTO ==========
func verify_ammo_integrity() -> int:
	"""Verifica y corrige problemas de munición"""
	var problemas_corregidos = 0
	
	for i in range(weapon_ammo_by_slot.size()):
		var weapon_type = weapon_slots[i]
		var current_ammo = weapon_ammo_by_slot[i]
		
		if weapon_type != null:
			var max_ammo_for_weapon = get_max_ammo_for_weapon(weapon_type)
			
			if current_ammo < 0:
				weapon_ammo_by_slot[i] = 0
				problemas_corregidos += 1
			elif current_ammo > max_ammo_for_weapon:
				weapon_ammo_by_slot[i] = max_ammo_for_weapon
				problemas_corregidos += 1
		else:
			if weapon_ammo_by_slot[i] != -1:
				weapon_ammo_by_slot[i] = -1
				problemas_corregidos += 1
	
	return problemas_corregidos

func has_fists_equipped() -> bool:
	"""Verifica si ya hay puños equipados"""
	for i in range(weapon_slots.size()):
		if weapon_slots[i] == 6:
			return true
	return false

func get_fists_slot() -> int:
	"""Devuelve el slot donde están los puños"""
	for i in range(weapon_slots.size()):
		if weapon_slots[i] == 6:
			return i
	return -1

# ========== DEBUG ==========
func debug_status() -> void:
	"""Muestra el estado actual del sistema de armas"""
	print("=== 🔫 DEBUG WEAPON MANAGER ===")
	print("Slot actual: ", current_slot)
	print("Arma actual: ", current_weapon.get("name", "Ninguna"))
	print("Munición: ", ammo, "/", max_ammo)
	print("Slots: ", weapon_slots)
	print("Munición por slot: ", weapon_ammo_by_slot)
	print("Reserva: ", reserve_ammo)
	print("Portal Gun activa: ", portal_mode_active)
	print("===============================")
