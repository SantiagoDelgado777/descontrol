extends Node
class_name WeaponGrenadeSystem

# ===== SEÑALES =====
signal ammo_updated(current: int, max: int)
signal reload_started()
signal reload_finished()

# ===== VARIABLES DE CONFIGURACIÓN =====
var reload_time: float = 3.0
var show_trajectory: bool = true

# ===== VARIABLES INTERNAS =====
var weapon_manager: WeaponManager
var player_node: Node
var head: Node3D
var grenade_launcher_instance: Node
var is_reloading: bool = false
var reload_timer: float = 0.0

# ===== ACCESO RÁPIDO AL SISTEMA DE MUNICIÓN =====
func _get_ammo_system():
	if not weapon_manager:
		return null
	return weapon_manager.get_node("WeaponAmmoSystem")

func _get_weapon_type() -> int:
	if not weapon_manager:
		return 11
	return weapon_manager.current_weapon.get("weapon_type", 11)

# ===== MUNICIÓN (CONSULTAS EN TIEMPO REAL) =====
func get_current_ammo() -> int:
	var ammo_sys = _get_ammo_system()
	return ammo_sys.ammo if ammo_sys else 0

func get_max_ammo() -> int:
	var ammo_sys = _get_ammo_system()
	return ammo_sys.max_ammo if ammo_sys else 5

func get_reserve_ammo() -> int:
	var ammo_sys = _get_ammo_system()
	var weapon_type = _get_weapon_type()
	return ammo_sys.reserve_ammo.get(weapon_type, 0) if ammo_sys else 0

# ===== INICIALIZACIÓN =====
func initialize(manager: WeaponManager) -> void:
	weapon_manager = manager
	player_node = manager.player_node
	head = manager.head
	
	# Conectar a señales de munición
	var ammo_sys = _get_ammo_system()
	if ammo_sys:
		# Escuchar cambios de munición para actualizar UI
		ammo_sys.ammo_updated.connect(_on_ammo_updated)
	
	print("💣 WeaponGrenadeSystem inicializado (unificado)")
	_print_ammo_status()

func _print_ammo_status() -> void:
	var current = get_current_ammo()
	var max_ammo = get_max_ammo()
	var reserve = get_reserve_ammo()
	print("   📊 Munición: ", current, "/", max_ammo)
	print("   📦 Reserva: ", reserve)

func _on_ammo_updated(ammo_value: int, max_ammo_value: int) -> void:
	"""Cuando la munición cambia, actualizar UI"""
	ammo_updated.emit(ammo_value, max_ammo_value)
	
	# Si estamos recargando y la munición llegó al máximo, terminar recarga
	if is_reloading and ammo_value >= max_ammo_value:
		_complete_reload()

# ===== DISPARAR GRANADA =====
func fire_grenade() -> bool:
	# Verificar sistema de munición
	var ammo_sys = _get_ammo_system()
	if not ammo_sys:
		print("❌ [GRENADE] AmmoSystem no disponible")
		return false
	
	# Verificar si está recargando
	if is_reloading:
		print("❌ [GRENADE] No se puede disparar: recargando")
		return false
	
	# Verificar munición REAL
	if ammo_sys.ammo <= 0:
		print("❌ [GRENADE] Sin munición (", ammo_sys.ammo, "/", ammo_sys.max_ammo, ")")
		# Intentar recargar automáticamente
		if ammo_sys.can_reload():
			start_reload()
		return false
	
	# Obtener o crear la instancia del lanzagranadas
	var grenade_launcher = _get_grenade_launcher()
	if not grenade_launcher:
		print("❌ [GRENADE] Lanzagranadas no disponible")
		return false
	
	if not grenade_launcher.has_method("fire_grenade"):
		print("❌ [GRENADE] Lanzagranadas no tiene método fire_grenade")
		return false
	
	# Configurar visibilidad de trayectoria
	if grenade_launcher.has_method("set_trajectory_visible"):
		grenade_launcher.set_trajectory_visible(show_trajectory)
	
	# Disparar
	var success = grenade_launcher.fire_grenade()
	
	if success:
		# ✅ CONSUMIR MUNICIÓN REAL
		var old_ammo = ammo_sys.ammo
		ammo_sys.use_ammo(1)
		
		print("💥 [GRENADE] Granada lanzada!")
		print("   → Munición: ", old_ammo, " → ", ammo_sys.ammo, "/", ammo_sys.max_ammo)
		
		# Actualizar UI
		ammo_updated.emit(ammo_sys.ammo, ammo_sys.max_ammo)
		
		# Notificar a WeaponManager para efectos
		if weapon_manager and weapon_manager.has_method("notify_weapon_fired"):
			weapon_manager.notify_weapon_fired()
		
		return true
	else:
		print("❌ [GRENADE] Error al lanzar granada")
		return false

# ===== OBTENER INSTANCIA DEL LANZAGRANADAS =====
func _get_grenade_launcher() -> Node:
	if not head:
		return null
	
	# Verificar si ya existe
	var existing = head.get_node_or_null("GrenadeLauncher")
	if existing:
		grenade_launcher_instance = existing
		return existing
	
	# Crear nueva instancia
	var scene_path = "res://Resource/scenes/weapons/GrenadeLauncher.tscn"
	if not ResourceLoader.exists(scene_path):
		print("❌ [GRENADE] No se encuentra la escena: ", scene_path)
		return null
	
	var scene = load(scene_path)
	var instance = scene.instantiate()
	instance.name = "GrenadeLauncher"
	head.add_child(instance)
	
	# Configurar parámetros desde WeaponManager
	_configure_grenade_launcher(instance)
	
	grenade_launcher_instance = instance
	print("✅ [GRENADE] Lanzagranadas creado e inicializado")
	return instance

func _configure_grenade_launcher(launcher: Node) -> void:
	"""Configura el lanzagranadas con los parámetros actuales"""
	if not launcher.has_method("setup"):
		return
	
	# Obtener valores actuales del arma
	var weapon_data = weapon_manager.current_weapon if weapon_manager else {}
	
	var config = {
		"damage": weapon_data.get("damage", 30),
		"splash_damage": weapon_data.get("splash_damage", 50),
		"explosion_radius": weapon_data.get("explosion_radius", 6.0),
		"explosion_force": weapon_data.get("explosion_force", 30.0),
		"upward_force": weapon_data.get("upward_force", 15.0),
		"player_force": weapon_data.get("player_force", 20.0),
		"player_upward_force": weapon_data.get("player_upward_force", 10.0),
		"fuse_time": weapon_data.get("fuse_time", 2.5),
		"arm_time": weapon_data.get("arm_time", 0.2),
		"max_bounces": weapon_data.get("max_bounces", 3),
		"bounce_factor": weapon_data.get("bounce_factor", 0.6),
		"gravity": weapon_data.get("gravity", 15.0),
		"max_lifetime": weapon_data.get("max_lifetime", 10.0),
		"detonate_on_collision": weapon_data.get("detonate_on_collision", true),
		"owner": player_node
	}
	
	launcher.setup(config)
	print("   ✅ Lanzagranadas configurado con parámetros actuales")

# ===== RECARGA =====
func start_reload() -> void:
	if is_reloading:
		print("💣 [GRENADE] Ya recargando...")
		return
	
	var ammo_sys = _get_ammo_system()
	if not ammo_sys:
		print("❌ [GRENADE] No se puede recargar: AmmoSystem no disponible")
		return
	
	if not ammo_sys.can_reload():
		print("❌ [GRENADE] No se puede recargar: ", 
			  "cargador lleno o sin reserva")
		return
	
	print("🔄 [GRENADE] Iniciando recarga...")
	is_reloading = true
	reload_timer = reload_time
	reload_started.emit()
	
	# Reproducir animación de recarga
	if weapon_manager and weapon_manager.has_method("play_reload_animation"):
		weapon_manager.play_reload_animation()
	
	# Iniciar temporizador
	get_tree().create_timer(reload_time).timeout.connect(_on_reload_timer_timeout, CONNECT_ONE_SHOT)

func _on_reload_timer_timeout() -> void:
	_complete_reload()

func _complete_reload() -> void:
	if not is_reloading:
		return
	
	var ammo_sys = _get_ammo_system()
	if not ammo_sys:
		is_reloading = false
		return
	
	var weapon_type = _get_weapon_type()
	var current = ammo_sys.ammo
	var max_ammo_val = ammo_sys.max_ammo
	var ammo_needed = max_ammo_val - current
	var available = ammo_sys.reserve_ammo.get(weapon_type, 0)
	
	var ammo_to_reload = min(ammo_needed, available)
	
	if ammo_to_reload > 0:
		# Recargar munición REAL
		ammo_sys.ammo += ammo_to_reload
		ammo_sys.reserve_ammo[weapon_type] -= ammo_to_reload
		
		print("✅ [GRENADE] Recarga completada!")
		print("   → +", ammo_to_reload, " granadas")
		print("   → Cargador: ", ammo_sys.ammo, "/", max_ammo_val)
		print("   → Reserva restante: ", ammo_sys.reserve_ammo[weapon_type])
		
		# Actualizar UI
		ammo_updated.emit(ammo_sys.ammo, max_ammo_val)
		
		# Notificar a WeaponManager
		if weapon_manager and weapon_manager.has_signal("weapon_reloaded"):
			weapon_manager.weapon_reloaded.emit(weapon_manager.current_slot)
	else:
		print("⚠️ [GRENADE] No hay munición suficiente en reserva para recargar")
		print("   → Necesitas: ", ammo_needed, ", Disponible: ", available)
	
	is_reloading = false
	reload_finished.emit()
	
	# Volver a animación idle
	if weapon_manager and weapon_manager.has_method("play_idle_animation"):
		weapon_manager.play_idle_animation()

# ===== CANCELAR RECARGA =====
func cancel_reload() -> void:
	if not is_reloading:
		return
	
	print("🛑 [GRENADE] Recarga cancelada")
	is_reloading = false
	reload_timer = 0.0
	reload_finished.emit()
	
	if weapon_manager and weapon_manager.has_method("play_idle_animation"):
		weapon_manager.play_idle_animation()

# ===== TRAYECTORIA =====
func set_trajectory_visible(visible: bool) -> void:
	show_trajectory = visible
	
	if grenade_launcher_instance and grenade_launcher_instance.has_method("set_trajectory_visible"):
		grenade_launcher_instance.set_trajectory_visible(visible)
		print("💣 [GRENADE] Trayectoria: ", "visible" if visible else "oculta")

# ===== PROCESAMIENTO =====
func process(delta: float) -> void:
	if is_reloading:
		reload_timer -= delta
		# El temporizador ya maneja la finalización, esto es solo para debug

# ===== UTILIDADES =====
func can_fire() -> bool:
	var ammo_sys = _get_ammo_system()
	return not is_reloading and ammo_sys and ammo_sys.ammo > 0

func can_reload() -> bool:
	var ammo_sys = _get_ammo_system()
	if not ammo_sys:
		return false
	return ammo_sys.can_reload()

func get_ammo_info() -> Dictionary:
	return {
		"current": get_current_ammo(),
		"max": get_max_ammo(),
		"reserve": get_reserve_ammo(),
		"is_reloading": is_reloading,
		"reload_progress": 1.0 - (reload_timer / reload_time) if is_reloading else 0.0
	}

# ===== DEBUG =====
func debug_status() -> void:
	print("\n=== 💣 GRENADE SYSTEM DEBUG ===")
	print("📊 MUNICIÓN (desde AmmoSystem):")
	print("   Actual: ", get_current_ammo())
	print("   Máximo: ", get_max_ammo())
	print("   Reserva: ", get_reserve_ammo())
	print("\n⚙️ ESTADO:")
	print("   Recargando: ", is_reloading)
	print("   Timer recarga: ", round(reload_timer * 10) / 10, "s")
	print("   Trayectoria: ", "ON" if show_trajectory else "OFF")
	print("   Lanzagranadas instanciado: ", grenade_launcher_instance != null)
	print("================================\n")
