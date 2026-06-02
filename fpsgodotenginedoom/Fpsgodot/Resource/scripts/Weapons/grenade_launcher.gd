# grenade_launcher.gd - VERSIÓN CORREGIDA (usa WeaponManager para munición)
extends Node3D

# Señales
signal grenade_launched(position: Vector3)
signal ammo_updated(current: int, max: int)
signal reload_started()
signal reload_finished()

@export var grenade_player_force: float = 20.0
@export var grenade_player_upward_force: float = 10.0
@onready var trajectory_line = $GrenadeSpawn/TrajectoryLine
@export var show_trajectory: bool = true

# Nodos
@onready var grenade_spawn = $GrenadeSpawn
@onready var audio_player = $AudioStreamPlayer3D

# ========== CONFIGURACIÓN DE GRANADA ==========
@export var grenade_damage: int = 1
@export var grenade_splash_damage: int = 50
@export var grenade_explosion_radius: float = 6.0
@export var grenade_explosion_force: float = 30.0
@export var grenade_upward_force: float = 15.0
@export var grenade_fire_rate: float = 0.8
@export var grenade_max_ammo: int = 5  # 🔥 CAMBIADO: ahora es 5 (coincide con max_ammo del arma)
@export var grenade_speed: float = 55.0
@export var grenade_gravity: float = 10.0
@export var grenade_bounce_factor: float = 0.6
@export var grenade_max_bounces: int = 3
@export var grenade_fuse_time: float = 2.5
@export var grenade_arm_time: float = 0.2
@export var grenade_reload_time: float = 3.0

# ========== CONFIGURACIONES DE DETONACIÓN ==========
@export var detonate_on_collision: bool = true
@export var grenade_max_lifetime: float = 10.0
@export var collision_detonation_delay: float = 0.1

# ========== ESCENAS ==========
@export var grenade_projectile_scene: PackedScene = preload("res://Resource/scenes/projectiles/QuakeGrenade.tscn")
@export var explosion_effect_scene: PackedScene
@export var muzzle_flash_scene: PackedScene
@export var bounce_effect_scene: PackedScene

# ========== SONIDOS ==========
@export var launch_sound: AudioStream
@export var bounce_sound: AudioStream
@export var explosion_sound: AudioStream
@export var empty_sound: AudioStream
@export var reload_sound: AudioStream

# ========== ESTADO INTERNO ==========
var current_ammo: int = 0  # 🔥 INICIALIZADO EN 0
var reserve_ammo: int = 0  # 🔥 INICIALIZADO EN 0
var is_reloading: bool = false
var can_fire: bool = true
var fire_delay_timer: float = 0.0
var player: Node
var camera: Camera3D
var weapon_manager: Node = null  # 🔥 NUEVO: referencia al WeaponManager

func _ready():
	print("💣 [LANZAGRANADAS] Inicializando...")
	
	# Buscar al jugador y al WeaponManager
	player = get_parent()
	while player and not player is CharacterBody3D:
		player = player.get_parent()
	
	if player:
		# 🔥 OBTENER REFERENCIA AL WEAPONMANAGER
		if player.has_node("WeaponManager"):
			weapon_manager = player.get_node("WeaponManager")
			print("   ✅ WeaponManager encontrado")
			
			# 🔥 SINCronizar munición con el sistema REAL
			_sync_ammo_from_weapon_manager()
		else:
			print("   ⚠️ WeaponManager NO encontrado, usando valores por defecto")
			current_ammo = grenade_max_ammo
			reserve_ammo = grenade_max_ammo * 3
	
	print("   - Granadas: ", current_ammo, "/", grenade_max_ammo)
	print("   - Reserva: ", reserve_ammo)
	
	# Crear AudioStreamPlayer3D si no existe
	if not audio_player:
		audio_player = AudioStreamPlayer3D.new()
		audio_player.name = "AudioStreamPlayer3D"
		add_child(audio_player)
		print("   ✅ AudioPlayer creado")
	
	# Buscar cámara
	if player and player.has_node("Head/Camera3D"):
		camera = player.get_node("Head/Camera3D")
		print("   ✅ Cámara encontrada")

func _sync_ammo_from_weapon_manager() -> void:
	"""Sincroniza la munición desde el WeaponManager real"""
	if not weapon_manager:
		return
	
	# Obtener el ammo_system
	var ammo_system = weapon_manager.get_node_or_null("WeaponAmmoSystem")
	if not ammo_system:
		print("   ⚠️ AmmoSystem no encontrado")
		return
	
	# Obtener el slot actual del arma
	var current_slot = weapon_manager.current_slot
	if current_slot >= 0:
		# Leer la munición REAL del slot
		var weapon_ammo_by_slot = ammo_system.get_weapon_ammo_by_slot()
		if current_slot < weapon_ammo_by_slot.size():
			current_ammo = weapon_ammo_by_slot[current_slot]
			if current_ammo < 0:
				current_ammo = 0
			
			# Obtener reserva para el tipo de arma 11
			var weapon_type = 11
			reserve_ammo = ammo_system.get_reserve_ammo_for_weapon(weapon_type)
			
			print("   🔄 Sincronizado con WeaponManager:")
			print("      → Cargador: ", current_ammo, "/", grenade_max_ammo)
			print("      → Reserva: ", reserve_ammo)
		else:
			print("   ⚠️ Slot fuera de rango")
	else:
		print("   ⚠️ No hay slot actual")

func _update_ammo_in_weapon_manager() -> void:
	"""Actualiza la munición en el WeaponManager después de cambios"""
	if not weapon_manager:
		return
	
	var ammo_system = weapon_manager.get_node_or_null("WeaponAmmoSystem")
	if not ammo_system:
		return
	
	var current_slot = weapon_manager.current_slot
	if current_slot >= 0:
		# Actualizar el slot con la munición actual
		var weapon_ammo_by_slot = ammo_system.get_weapon_ammo_by_slot()
		if current_slot < weapon_ammo_by_slot.size():
			weapon_ammo_by_slot[current_slot] = current_ammo
			ammo_system.ammo = current_ammo
			ammo_system.ammo_updated.emit(current_ammo, grenade_max_ammo)
			
			# Actualizar reserva
			var weapon_type = 11
			ammo_system.reserve_ammo[weapon_type] = reserve_ammo
			ammo_system.reserve_ammo_updated.emit(reserve_ammo, weapon_type)

func _process(delta):
	if fire_delay_timer > 0:
		fire_delay_timer -= delta
		if fire_delay_timer <= 0:
			can_fire = true

func fire_grenade() -> bool:
	"""Lanza una granada"""
	
	if is_reloading:
		print("❌ No se puede disparar: recargando")
		return false
	
	if not can_fire:
		print("❌ No se puede disparar: cadencia de fuego")
		return false
	
	# 🔥 USAR LA MUNICIÓN REAL
	if current_ammo <= 0:
		print("❌ Sin munición (", current_ammo, "/", grenade_max_ammo, ")")
		play_sound(empty_sound)
		
		if reserve_ammo > 0 and not is_reloading:
			start_reload()
		return false
	
	if not grenade_projectile_scene:
		print("❌ Escena de granada no asignada")
		return false
	
	# Consumir granada
	current_ammo -= 1
	print("✅ Granada consumida. Quedan: ", current_ammo, "/", grenade_max_ammo)
	
	# 🔥 Sincronizar con WeaponManager
	_update_ammo_in_weapon_manager()
	
	# Actualizar UI
	ammo_updated.emit(current_ammo, grenade_max_ammo)
	if weapon_manager:
		weapon_manager.ammo_updated.emit(current_ammo, grenade_max_ammo)
		weapon_manager.reserve_ammo_updated.emit(reserve_ammo, 11)
	
	# Activar cadencia de fuego
	can_fire = false
	fire_delay_timer = grenade_fire_rate
	
	# ========== INSTANCIAR GRANADA ==========
	var grenade = grenade_projectile_scene.instantiate()
	get_tree().root.add_child(grenade)
	
	var spawn_pos = grenade_spawn.global_position
	grenade.global_position = spawn_pos
	
	var launch_dir = get_shoot_direction()
	grenade.linear_velocity = launch_dir * grenade_speed
	
	# Configurar granada
	setup_grenade(grenade)
	
	# Conectar señales
	if grenade.has_signal("exploded"):
		grenade.exploded.connect(_on_grenade_exploded.bind(grenade))
	if grenade.has_signal("bounced"):
		grenade.bounced.connect(_on_grenade_bounced.bind(grenade))
	
	# ========== EFECTOS ==========
	play_sound(launch_sound)
	spawn_muzzle_flash()
	
	# Notificar
	grenade_launched.emit(spawn_pos)
	
	print("🚀 Granada lanzada!")
	return true

func setup_grenade(grenade: Node):
	"""Configura todas las propiedades de la granada"""
	if grenade.has_method("setup"):
		var props = {
			"damage": grenade_damage,
			"splash_damage": grenade_splash_damage,
			"explosion_radius": grenade_explosion_radius,
			"explosion_force": grenade_explosion_force,
			"upward_force": grenade_upward_force,
			"player_force": grenade_player_force,
			"player_upward_force": grenade_player_upward_force,
			"fuse_time": grenade_fuse_time,
			"arm_time": grenade_arm_time,
			"max_bounces": grenade_max_bounces,
			"bounce_factor": grenade_bounce_factor,
			"gravity": grenade_gravity,
			"owner": player,
			"detonate_on_collision": detonate_on_collision,
			"max_lifetime": grenade_max_lifetime,
			"collision_detonation_delay": collision_detonation_delay,
			"bounce_sound": bounce_sound,
			"explosion_sound": explosion_sound
		}
		grenade.setup(props)
	else:
		# Fallback
		grenade.set("damage", grenade_damage)
		grenade.set("splash_damage", grenade_splash_damage)
		grenade.set("explosion_radius", grenade_explosion_radius)
		grenade.set("explosion_force", grenade_explosion_force)
		grenade.set("upward_force", grenade_upward_force)
		grenade.set("player_force", grenade_player_force)
		grenade.set("player_upward_force", grenade_player_upward_force)
		grenade.set("fuse_time", grenade_fuse_time)
		grenade.set("arm_time", grenade_arm_time)
		grenade.set("max_bounces", grenade_max_bounces)
		grenade.set("bounce_factor", grenade_bounce_factor)
		grenade.set("gravity", grenade_gravity)
		grenade.set("owner_node", player)
		grenade.set("detonate_on_collision", detonate_on_collision)
		grenade.set("max_lifetime", grenade_max_lifetime)
		grenade.set("collision_detonation_delay", collision_detonation_delay)
	
	if grenade.has_method("set_sounds"):
		grenade.set_sounds(bounce_sound, explosion_sound)
	
	if grenade.has_method("set_bounce_effect"):
		grenade.set_bounce_effect(bounce_effect_scene)

func start_reload():
	"""Inicia la recarga"""
	if is_reloading or current_ammo == grenade_max_ammo:
		return
	
	if reserve_ammo <= 0:
		print("❌ Sin munición en reserva (", reserve_ammo, ")")
		return
	
	print("🔄 Iniciando recarga...")
	is_reloading = true
	reload_started.emit()
	play_sound(reload_sound)
	
	var timer = get_tree().create_timer(grenade_reload_time)
	timer.timeout.connect(_on_reload_finished)

func _on_reload_finished():
	"""Completa la recarga"""
	var ammo_needed = grenade_max_ammo - current_ammo
	var ammo_to_reload = min(ammo_needed, reserve_ammo)
	
	current_ammo += ammo_to_reload
	reserve_ammo -= ammo_to_reload
	is_reloading = false
	
	print("✅ Recarga completada: +", ammo_to_reload, " granadas")
	print("   - Cargador: ", current_ammo, "/", grenade_max_ammo)
	print("   - Reserva: ", reserve_ammo)
	
	# 🔥 Sincronizar con WeaponManager
	_update_ammo_in_weapon_manager()
	
	# Actualizar UI
	ammo_updated.emit(current_ammo, grenade_max_ammo)
	if weapon_manager:
		weapon_manager.ammo_updated.emit(current_ammo, grenade_max_ammo)
		weapon_manager.reserve_ammo_updated.emit(reserve_ammo, 11)
	
	reload_finished.emit()

func get_shoot_direction() -> Vector3:
	if camera:
		return -camera.global_transform.basis.z
	return -global_transform.basis.z

func _on_grenade_exploded(grenade: Node):
	print("💥 Granada explotó en: ", grenade.global_position)
	
	if explosion_effect_scene:
		var explosion = explosion_effect_scene.instantiate()
		get_tree().root.add_child(explosion)
		explosion.global_position = grenade.global_position
	
	play_sound(explosion_sound)

func _on_grenade_bounced(grenade: Node):
	print("🔊 Granada rebotó")
	play_sound(bounce_sound)
	
	if bounce_effect_scene and grenade:
		var effect = bounce_effect_scene.instantiate()
		get_tree().root.add_child(effect)
		effect.global_position = grenade.global_position

func spawn_muzzle_flash():
	if muzzle_flash_scene and grenade_spawn:
		var flash = muzzle_flash_scene.instantiate()
		grenade_spawn.add_child(flash)
		await get_tree().create_timer(0.1).timeout
		if is_instance_valid(flash):
			flash.queue_free()

func play_sound(sound: AudioStream):
	if sound and audio_player:
		audio_player.stream = sound
		audio_player.play()

func get_current_ammo() -> Dictionary:
	return {
		"normal": current_ammo,
		"max": grenade_max_ammo,
		"reserve": reserve_ammo
	}

func add_ammo(amount: int):
	reserve_ammo += amount
	print("📦 +", amount, " granadas a reserva. Total: ", reserve_ammo)
	ammo_updated.emit(current_ammo, grenade_max_ammo)
	
	if weapon_manager:
		weapon_manager.reserve_ammo_updated.emit(reserve_ammo, 11)
