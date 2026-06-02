extends Resource
class_name EnemyStats

@export var max_health: int = 100
@export var damage: int = 15
@export var speed: float = 5.0
@export var attack_range: float = 3.0
@export var attack_cooldown: float = 2.0
@export var vision_range: float = 20.0
@export var vision_angle: float = 120.0
@export var experience_value: int = 25
@export var launch_resistance: float = 1.0
@export var fall_damage_multiplier: float = 1.0
@export var gravity_multiplier: float = 1.0
@export var gravity: float = 30.0
@export var preferred_distance: float = 0.0
@export var aim_time: float = 0.0

@export var damage_reduction: float = 0.0
@export var charge_damage: int = 40
@export var charge_cooldown: float = 10.0
@export var charge_speed_multiplier: float = 2.5

@export var heal_amount: int = 0
@export var heal_range: float = 0.0
@export var heal_cooldown: float = 0.0

@export var max_turrets: int = 0
@export var turret_cooldown: float = 0.0
@export var buff_cooldown: float = 0.0

@export var camouflage_cooldown: float = 0.0
@export var camouflage_duration: float = 0.0
@export var backstab_multiplier: float = 1.0

@export var patrol_speed: float = 0.0
@export var patrol_wait_time: float = 3.0

@export var lose_range: float = 35.0
@export var investigate_time: float = 8.0

@export var dodge_chance: float = 0.0
@export var dodge_cooldown: float = 0.0
@export var dodge_force: float = 10.0

@export var flee_threshold: float = 0.3
@export var flee_duration: float = 5.0
@export var flee_speed_multiplier: float = 1.3

@export var jump_force: float = 0.0

@export var grenade_cooldown: float = 0.0

@export var berserk_threshold: float = 0.3
@export var berserk_speed_multiplier: float = 1.75
@export var berserk_damage_multiplier: float = 1.75
@export var berserk_attack_speed_multiplier: float = 1.5

@export var command_cooldown: float = 0.0
@export var buff_range: float = 0.0
@export var ally_buff_damage: float = 1.15
@export var ally_buff_speed: float = 1.10

@export var is_passive: bool = false
@export var fight_chance: float = 0.5
@export var flee_chance: float = 0.5
@export var spawn_position: Vector3 = Vector3.ZERO

@export var fight_or_flight_enabled: bool = true
@export var fight_to_death: bool = true

var min_grenade_distance: float = 8.0
var max_grenade_distance: float = 20.0
var preferred_grenade_distance: float = 14.0

func get_stat(key: String, default_value = null):
	if key in self:
		return get(key)
	return default_value

func has_stat(key: String) -> bool:
	return key in self
