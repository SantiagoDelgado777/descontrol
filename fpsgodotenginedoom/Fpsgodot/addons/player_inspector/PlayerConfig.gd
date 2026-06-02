@tool
extends Resource
class_name PlayerConfig

# ========== CATEGORÍAS ORGANIZADAS ==========

@export_category("💖 Salud y Escudo")
@export var max_health: int = 100
@export_range(0, 10, 0.1) var health_regen_rate: float = 0.5
@export var max_shield: int = 100
@export_range(0, 5, 0.1) var shield_regen_rate: float = 0.3

@export_category("🏃‍♂️ Movimiento")
@export_range(1.0, 20.0, 0.5) var base_speed: float = 6.0
@export_range(1.1, 3.0, 0.1) var sprint_multiplier: float = 1.5
@export_range(0.3, 0.9, 0.1) var crouch_speed_multiplier: float = 0.6
@export_range(5.0, 30.0, 0.5) var jump_velocity: float = 13.0
@export_range(0.0, 1.0, 0.1) var air_control: float = 0.5
@export_range(10.0, 50.0, 1.0) var gravity: float = 30.0
@export_range(0.001, 0.01, 0.001) var mouse_sensitivity: float = 0.005

@export_category("💨 Dash")
@export_range(2.0, 10.0, 0.5) var dash_speed_multiplier: float = 5.0
@export_range(0.05, 1.0, 0.05) var dash_duration: float = 0.15
@export_range(0.5, 5.0, 0.1) var dash_cooldown: float = 1.0
@export_range(10.0, 50.0, 1.0) var dash_stamina_cost: float = 25.0

@export_category("🛡️ Defensas")
@export var god_mode: bool = false
@export_range(0.0, 2.0, 0.1) var invincibility_frames: float = 0.5
@export_range(0.0, 0.9, 0.1) var damage_reduction: float = 0.0

@export_category("🎯 Armas y Disparo")
@export_range(5, 50, 1) var base_damage: int = 10
@export_range(0.0, 1.0, 0.01) var critical_chance: float = 0.05
@export_range(1.0, 5.0, 0.1) var critical_multiplier: float = 2.0

@export_category("⚡ Stamina")
@export_range(50, 200, 10) var max_stamina: int = 100
@export_range(10.0, 50.0, 1.0) var stamina_drain_rate: float = 25.0
@export_range(10.0, 50.0, 1.0) var stamina_regen_rate: float = 20.0

@export_category("🎬 Head Bobbing")
@export_range(0.0, 2.0, 0.1) var headbob_intensity: float = 1.0
@export_range(0.0, 0.2, 0.01) var headbob_walk_intensity: float = 0.05
@export_range(5.0, 20.0, 0.5) var headbob_walk_speed: float = 10.0
@export_range(0.0, 0.3, 0.01) var headbob_run_intensity: float = 0.08
@export_range(5.0, 20.0, 0.5) var headbob_run_speed: float = 14.0
@export_range(0.0, 0.2, 0.01) var headbob_crouch_intensity: float = 0.03
@export_range(5.0, 20.0, 0.5) var headbob_crouch_speed: float = 8.0

@export_category("🔫 Movimientos de Arma")
@export_range(0.0, 0.1, 0.005) var weapon_bob_intensity: float = 0.05
@export_range(5.0, 20.0, 0.5) var weapon_bob_speed: float = 10.0
@export_range(0.0, 0.1, 0.005) var weapon_sway_intensity: float = 0.03
@export_range(4.0, 12.0, 0.5) var weapon_sway_speed: float = 8.0
@export_range(20.0, 100.0, 5.0) var weapon_lower_amount: float = 50.0
@export_range(3.0, 10.0, 0.5) var weapon_raise_speed: float = 5.0

@export_category("📷 Camera Shake")
@export_range(0.1, 1.0, 0.1) var camera_shake_intensity: float = 0.5
@export_range(1.0, 5.0, 0.5) var camera_shake_decay: float = 2.0

@export_category("🔊 Sonidos")
@export_range(0.0, 1.0, 0.1) var master_volume: float = 1.0
@export_range(0.0, 1.0, 0.1) var sfx_volume: float = 0.8
@export_range(0.0, 1.0, 0.1) var music_volume: float = 0.6
@export_range(0.0, 1.0, 0.1) var footstep_volume: float = 0.7

@export_category("🖼️ Gráficos y Efectos")
@export_range(10.0, 60.0, 5.0) var decal_lifetime: float = 25.0
@export_range(5, 30, 1) var max_decals: int = 15
@export var enable_decals: bool = true
@export var enable_particles: bool = true
@export var enable_blood_effects: bool = true

@export_category("🧗 Sistema de Escalada")
@export var enable_borderlands_climbing: bool = true
@export_range(1.0, 3.0, 0.1) var auto_climb_range: float = 1.5
@export_range(0.5, 2.0, 0.1) var auto_climb_check_height: float = 1.0
@export_range(0.1, 0.5, 0.1) var auto_climb_min_height: float = 0.3
@export_range(2.0, 8.0, 0.5) var auto_climb_speed: float = 4.0
@export_range(0.1, 0.3, 0.05) var auto_climb_headbob_intensity: float = 0.15
@export_range(5.0, 15.0, 0.5) var auto_climb_headbob_speed: float = 8.0

@export_category("👊 Sistema de Melee")
@export_range(0.2, 1.0, 0.1) var melee_combo_window: float = 1.5
@export_range(0.5, 3.0, 0.1) var max_charge_time: float = 1.5
@export_range(0.5, 2.0, 0.1) var kick_cooldown: float = 0.8
@export_range(15.0, 50.0, 5.0) var air_kick_dash_force: float = 25.0
@export_range(0.2, 1.0, 0.1) var air_kick_dash_duration: float = 0.4
@export_range(0.5, 3.0, 0.5) var air_kick_cooldown: float = 1.5
@export_range(0.5, 2.0, 0.1) var slide_duration: float = 0.8
@export_range(1.5, 5.0, 0.5) var slide_speed_multiplier: float = 2.5
@export_range(1.0, 5.0, 0.5) var slide_cooldown: float = 2.0

@export_category("🎒 Sistema de Inventario")
@export_range(8, 32, 1) var inventory_size: int = 16
@export var starting_health_potions: int = 1
@export var starting_shield_potions: int = 1
@export var starting_ammo_packs: int = 1

@export_category("⚙️ Sistema")
@export var auto_save_enabled: bool = true
@export_range(30.0, 300.0, 10.0) var auto_save_interval: float = 60.0
@export var debug_mode: bool = false
@export var show_fps: bool = false
@export var show_debug_info: bool = false

# 🔥 MUNICIÓN INICIAL POR TIPO DE ARMA
@export_category("📦 Munición Inicial")
@export_range(0, 999, 10) var pistol_starting_ammo: int = 60
@export_range(0, 999, 5) var shotgun_starting_ammo: int = 24
@export_range(0, 999, 10) var smg_starting_ammo: int = 90

# 🔥 CONFIGURACIÓN DE SLOTS INICIALES
@export_category("🔫 Slots Iniciales")
@export var slot_0_weapon: int = 3    # 6 = Puños
@export var slot_1_weapon: int = 3    # 3 = Pistola
@export var slot_2_weapon: int = -1   # -1 = Vacío
@export var slot_3_weapon: int = -1   # -1 = Vacío
