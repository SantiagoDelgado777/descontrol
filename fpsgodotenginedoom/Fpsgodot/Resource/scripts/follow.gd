extends CharacterBody3D

signal enemy_died()
signal enemy_hit(damage: int)
signal enemy_killed(experience: int)
signal enemy_special_action(type: String, action: String)


var outline_material: StandardMaterial3D = null
var original_materials: Dictionary = {}
var health: int = 300
var max_health: int = 300
var is_dead: bool = false
var experience_value: int = 25
var enemy_type: String = "basic"
var damage: int = 10
var gravity_scale: float = 1.0

enum EnemyState { 
	IDLE, PATROLLING, INVESTIGATING, CHASING, ATTACKING, 
	DODGING, HIT, FLEEING, DEAD, AIMING, THROWING, HEALING, 
	PLACING_TURRET, CHARGING, BERSERK, STEALTH, COMMANDING 
}
var current_state: EnemyState = EnemyState.IDLE
var previous_state: EnemyState = EnemyState.IDLE

var enemy_resources: Dictionary = {}

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var animated_sprite: AnimatedSprite3D = $AnimatedSprite3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var audio_player: AudioStreamPlayer3D = $AudioStreamPlayer3D

var hit_sounds: Array = []
var death_sounds: Array = []
var attack_sounds: Array = []

var distance_to_player: float = 9999.0
var lod_level: int = 0
var lod_update_timer: float = 0.0
var LOD_UPDATE_INTERVAL: float = 0.5

var physics_accumulator: float = 0.0
var PHYSICS_INTERVAL: float = 0.1

var inactivity_timer: float = 0.0
var rotation_timer: float = 0.0

var player: Node3D
var target: Node3D
var move_speed: float = 6.0
var attack_range: float = 2.0
var attack_cooldown: float = 2.0
var last_attack_time: float = 0.0

var vision_range: float = 30.0
var chase_range: float = 25.0
var lose_range: float = 35.0
var vision_angle: float = 120.0

var patrol_points: Array = []
var current_patrol_index: int = 0
var patrol_speed: float = 2.0
var wait_time_at_point: float = 3.0
var wait_timer: float = 0.0
var is_waiting: bool = false

var dodge_force: float = 10.0
var dodge_cooldown: float = 4.0
var last_dodge_time: float = 0.0
var can_dodge: bool = true
var dodge_chance: float = 0.3

var flee_health_threshold: float = 0.3
var flee_duration: float = 5.0
var flee_timer: float = 0.0
var flee_speed_multiplier: float = 1.3

var last_known_player_position: Vector3
var investigation_timer: float = 0.0
var max_investigation_time: float = 8.0

var jump_force: float = 30.0
var can_jump: bool = true
var jump_cooldown: float = 2.0
var last_jump_time: float = 0.0
var obstacle_check_timer: float = 0.0

var blood_effect_scene: PackedScene
var has_dropped_ingredient: bool = false

var is_aiming: bool = false
var aim_time: float = 1.5
var current_aim_time: float = 0.0
var preferred_distance: float = 20.0

var grenade_cooldown: float = 4.0
var last_grenade_time: float = 0.0
var grenade_arc_height: float = 5.0

var heal_cooldown: float = 8.0
var last_heal_time: float = 0.0
var heal_range: float = 15.0
var heal_amount: int = 30
var ally_target: CharacterBody3D = null

var turret_cooldown: float = 10.0
var last_turret_time: float = 0.0
var max_turrets: int = 2
var active_turrets: Array = []
var buff_cooldown: float = 10.0
var last_buff_time: float = 0.0
var turret_scene = preload("res://Resource/scenes/infiernolaboral/auto_turret.tscn")

var is_camouflaged: bool = false
var camouflage_cooldown: float = 6.0
var last_camouflage_time: float = 0.0
var backstab_multiplier: float = 2.5
var camouflage_duration: float = 4.0

var is_berserk: bool = false
var berserk_health_threshold: float = 0.3
var berserk_speed_multiplier: float = 1.75
var berserk_damage_multiplier: float = 1.75
var berserk_attack_speed_multiplier: float = 1.5

var command_cooldown: float = 12.0
var last_command_time: float = 0.0
var buff_range: float = 20.0
var ally_buff_damage: float = 1.15
var ally_buff_speed: float = 1.10
var buffed_allies: Array = []

var charge_cooldown: float = 10.0
var last_charge_time: float = 0.0
var charge_damage: int = 40
var charge_speed_multiplier: float = 2.5
var is_charging: bool = false
var charge_target_position: Vector3
var charge_duration: float = 1.5
var charge_timer: float = 0.0
var damage_reduction: float = 0.3

var last_wall_check_time: float = 0.0
var wall_check_interval: float = 0.3

func _ready():
	add_to_group("Enemigo")
	add_to_group("Enemy")
	await get_tree().process_frame
	initialize_enemy_resources()
	find_player()
	if not player and target:
		player = target
	blood_effect_scene = preload("res://Resource/scenes/blood.tscn")
	setup_audio_system()
	setup_enemy_type()
	setup_enemy_visuals()
	generate_patrol_points()
	var current_time = Time.get_unix_time_from_system()
	last_attack_time = current_time
	last_dodge_time = current_time
	last_jump_time = current_time
	call_deferred("setup_outline")
	active_turrets = []
	match enemy_type:
		"technician":
			last_turret_time = current_time - (turret_cooldown * 0.5)
			last_buff_time = current_time
		"commander":
			last_command_time = current_time
		"medic":
			last_heal_time = current_time
		"grenadier":
			last_grenade_time = current_time
		"tank":
			last_charge_time = current_time
	lod_level = 0

func setup_enemy_visuals():
	if not animated_sprite:
		return
	if not animated_sprite.sprite_frames:
		return
	apply_enemy_visual_properties()
	play_initial_animation()

func apply_enemy_visual_properties():
	if not animated_sprite:
		return
	match enemy_type:
		"basic":
			animated_sprite.scale = Vector3.ONE
			animated_sprite.modulate = Color.WHITE
		"sniper":
			animated_sprite.scale = Vector3(1.0, 1.0, 1.0)
			animated_sprite.modulate = Color(0.8, 0.8, 1.0)
		"tank":
			animated_sprite.scale = Vector3(1.3, 1.3, 1.3)
			animated_sprite.modulate = Color(0.5, 0.5, 0.5)
		"rusher":
			animated_sprite.scale = Vector3(0.9, 0.9, 0.9)
			animated_sprite.modulate = Color(1.0, 0.7, 0.7)
		"grenadier":
			animated_sprite.scale = Vector3.ONE
			animated_sprite.modulate = Color(1.0, 0.8, 0.3)
		"medic":
			animated_sprite.scale = Vector3.ONE
			animated_sprite.modulate = Color(0.7, 1.0, 0.7)
		"stalker":
			animated_sprite.scale = Vector3(0.95, 0.95, 0.95)
			animated_sprite.modulate = Color(0.4, 0.4, 0.4)
		"technician":
			animated_sprite.scale = Vector3.ONE
			animated_sprite.modulate = Color(0.7, 0.7, 1.0)
		"berserker":
			animated_sprite.scale = Vector3(1.1, 1.1, 1.1)
			animated_sprite.modulate = Color(1.0, 0.3, 0.3)
		"commander":
			animated_sprite.scale = Vector3(1.2, 1.2, 1.2)
			animated_sprite.modulate = Color(1.0, 1.0, 0.7)
		"fast":
			animated_sprite.scale = Vector3(0.9, 0.9, 0.9)
			animated_sprite.modulate = Color(0.8, 1.0, 0.8)
		_:
			animated_sprite.scale = Vector3.ONE
			animated_sprite.modulate = Color.WHITE

func play_initial_animation():
	if not animated_sprite:
		return
	var idle_anim = "%s_idle" % enemy_type
	if animated_sprite.sprite_frames.has_animation(idle_anim):
		animated_sprite.play(idle_anim)
		return
	var animations = animated_sprite.sprite_frames.get_animation_names()
	for anim in animations:
		if anim.begins_with(enemy_type + "_"):
			animated_sprite.play(anim)
			return
	if animations.size() > 0:
		animated_sprite.play(animations[0])

func get_animation_for_state(state: EnemyState) -> String:
	match state:
		EnemyState.IDLE:
			return "%s_idle" % enemy_type
		EnemyState.PATROLLING, EnemyState.INVESTIGATING, EnemyState.CHASING:
			return "%s_walk" % enemy_type
		EnemyState.ATTACKING:
			return "%s_attack" % enemy_type
		EnemyState.DODGING:
			return "%s_dodge" % enemy_type
		EnemyState.HIT:
			return "%s_hit" % enemy_type
		EnemyState.FLEEING:
			return "%s_run" % enemy_type
		EnemyState.DEAD:
			return "%s_die" % enemy_type
		EnemyState.AIMING:
			return "%s_aim" % enemy_type
		EnemyState.THROWING:
			return "%s_throw" % enemy_type
		EnemyState.HEALING:
			return "%s_heal" % enemy_type
		EnemyState.PLACING_TURRET:
			return "%s_deploy" % enemy_type
		EnemyState.CHARGING:
			return "%s_charge" % enemy_type
		EnemyState.BERSERK:
			return "%s_berserk" % enemy_type
		EnemyState.STEALTH:
			return "%s_sneak" % enemy_type
		EnemyState.COMMANDING:
			return "%s_command" % enemy_type
		_:
			return "%s_idle" % enemy_type

func play_animation_for_state(state: EnemyState):
	if not animated_sprite or is_dead:
		return
	if lod_level == 2 and state not in [EnemyState.IDLE, EnemyState.PATROLLING]:
		state = EnemyState.IDLE
	var anim_name = get_animation_for_state(state)
	if animated_sprite.sprite_frames.has_animation(anim_name):
		if animated_sprite.animation != anim_name:
			animated_sprite.play(anim_name)
		return
	var fallback_anim = get_fallback_animation(anim_name)
	if animated_sprite.sprite_frames.has_animation(fallback_anim):
		if animated_sprite.animation != fallback_anim:
			animated_sprite.play(fallback_anim)
		return
	var idle_name = "%s_idle" % enemy_type
	if animated_sprite.sprite_frames.has_animation(idle_name):
		if animated_sprite.animation != idle_name:
			animated_sprite.play(idle_name)
		return
	var animations = animated_sprite.sprite_frames.get_animation_names()
	if animations.size() > 0:
		if animated_sprite.animation != animations[0]:
			animated_sprite.play(animations[0])

func get_fallback_animation(original_anim: String) -> String:
	var parts = original_anim.split("_")
	if parts.size() < 2:
		return "basic_idle"
	var enemy_type_part = parts[0]
	var state = parts[1]
	var fallback_map = {
		"walk": "idle",
		"run": "walk",
		"attack": "idle",
		"dodge": "walk",
		"hit": "idle",
		"die": "idle",
		"aim": "idle",
		"shoot": "attack",
		"throw": "attack",
		"heal": "idle",
		"deploy": "idle",
		"charge": "walk",
		"berserk": "attack",
		"sneak": "walk",
		"command": "idle"
	}
	var fallback_state = fallback_map.get(state, "idle")
	return "%s_%s" % [enemy_type_part, fallback_state]

func initialize_enemy_resources():
	enemy_resources = {
		"basic": {
			"stats": {
				"health": 100,
				"damage": 15,
				"experience": 25,
				"speed": 5.0,
				"attack_range": 3.0,
				"dodge_chance": 0.3,
				"vision_range": 20.0
			}
		},
		"sniper": {
			"stats": {
				"health": 70,
				"damage": 40,
				"experience": 40,
				"speed": 3.5,
				"attack_range": 25.0,
				"dodge_chance": 0.4,
				"vision_range": 35.0,
				"preferred_distance": 20.0
			}
		},
		"tank": {
			"stats": {
				"health": 300,
				"damage": 25,
				"experience": 60,
				"speed": 2.5,
				"attack_range": 4.0,
				"dodge_chance": 0.1,
				"vision_range": 20.0,
				"damage_reduction": 0.3
			}
		},
		"rusher": {
			"stats": {
				"health": 60,
				"damage": 10,
				"experience": 20,
				"speed": 8.0,
				"attack_range": 2.0,
				"dodge_chance": 0.7,
				"vision_range": 25.0
			}
		},
		"grenadier": {
			"stats": {
				"health": 120,
				"damage": 30,
				"experience": 35,
				"speed": 4.0,
				"attack_range": 15.0,
				"dodge_chance": 0.2,
				"vision_range": 25.0
			}
		},
		"medic": {
			"stats": {
				"health": 80,
				"damage": 5,
				"experience": 30,
				"speed": 4.5,
				"attack_range": 20.0,
				"dodge_chance": 0.5,
				"vision_range": 25.0,
				"heal_amount": 30,
				"heal_range": 15.0
			}
		},
		"stalker": {
			"stats": {
				"health": 90,
				"damage": 35,
				"experience": 45,
				"speed": 6.0,
				"attack_range": 2.5,
				"dodge_chance": 0.6,
				"vision_range": 20.0,
				"backstab_multiplier": 2.5
			}
		},
		"technician": {
			"stats": {
				"health": 100,
				"damage": 10,
				"experience": 35,
				"speed": 4.0,
				"attack_range": 10.0,
				"dodge_chance": 0.3,
				"vision_range": 20.0,
				"max_turrets": 2,
				"turret_cooldown": 10.0,
				"buff_cooldown": 10.0
			}
		},
		"berserker": {
			"stats": {
				"health": 150,
				"damage": 20,
				"experience": 50,
				"speed": 4.0,
				"attack_range": 3.0,
				"dodge_chance": 0.4,
				"vision_range": 25.0,
				"berserk_threshold": 0.3
			}
		},
		"commander": {
			"stats": {
				"health": 180,
				"damage": 20,
				"experience": 75,
				"speed": 3.5,
				"attack_range": 5.0,
				"dodge_chance": 0.3,
				"vision_range": 30.0,
				"buff_range": 20.0
			}
		},
		"fast": {
			"stats": {
				"health": 75,
				"damage": 8,
				"experience": 35,
				"speed": 8.0,
				"attack_range": 2.0,
				"dodge_chance": 0.6,
				"vision_range": 25.0
			}
		}
	}

func setup_enemy_type():
	if not enemy_type in enemy_resources:
		enemy_type = "basic"
	var resources = enemy_resources[enemy_type]
	var stats = resources["stats"]
	health = stats.get("health", 100)
	max_health = health
	damage = stats.get("damage", 10)
	experience_value = stats.get("experience", 20)
	move_speed = stats.get("speed", 4.0)
	attack_range = stats.get("attack_range", 2.0)
	dodge_chance = stats.get("dodge_chance", 0.3)
	vision_range = stats.get("vision_range", 20.0)
	chase_range = 25.0
	lose_range = 35.0
	patrol_speed = move_speed * 0.5
	attack_cooldown = 2.0
	if enemy_type in ["sniper", "technician", "commander", "medic"]:
		LOD_UPDATE_INTERVAL = 0.6
		PHYSICS_INTERVAL = 0.15
	else:
		LOD_UPDATE_INTERVAL = 0.4
		PHYSICS_INTERVAL = 0.1
	match enemy_type:
		"sniper":
			preferred_distance = stats.get("preferred_distance", 20.0)
			attack_cooldown = 3.0
			chase_range = 15.0
			lose_range = 40.0
		"tank":
			damage_reduction = stats.get("damage_reduction", 0.3)
			attack_cooldown = 2.5
			flee_health_threshold = 0.15
			charge_damage = 40
			charge_speed_multiplier = 2.5
			LOD_UPDATE_INTERVAL = 0.8
		"rusher", "fast":
			attack_cooldown = 1.0
			patrol_speed = move_speed * 0.6
			flee_health_threshold = 0.2
			LOD_UPDATE_INTERVAL = 0.3
		"grenadier":
			attack_cooldown = 3.0
			grenade_cooldown = stats.get("grenade_cooldown", 4.0)
			grenade_arc_height = 5.0
		"medic":
			heal_amount = stats.get("heal_amount", 30)
			heal_range = stats.get("heal_range", 15.0)
			heal_cooldown = 8.0
			attack_cooldown = 2.0
		"stalker":
			backstab_multiplier = stats.get("backstab_multiplier", 2.5)
			camouflage_cooldown = 6.0
			camouflage_duration = 4.0
			attack_cooldown = 1.5
		"technician":
			max_turrets = stats.get("max_turrets", 2)
			turret_cooldown = stats.get("turret_cooldown", 10.0)
			buff_cooldown = stats.get("buff_cooldown", 10.0)
			attack_cooldown = 2.0
		"berserker":
			berserk_health_threshold = stats.get("berserk_threshold", 0.3)
			berserk_speed_multiplier = 1.75
			berserk_damage_multiplier = 1.75
			berserk_attack_speed_multiplier = 1.5
			attack_cooldown = 1.5
		"commander":
			buff_range = stats.get("buff_range", 20.0)
			command_cooldown = 12.0
			ally_buff_damage = 1.15
			ally_buff_speed = 1.10
			attack_cooldown = 2.5

func _physics_process(delta):
	if is_dead:
		return
	
	if not is_on_floor():
		velocity.y -= 50.0 * delta
	else:
		if velocity.y < 0:
			velocity.y = 0
		var space_state = get_world_3d().direct_space_state
		var ray = PhysicsRayQueryParameters3D.create(
			global_position + Vector3(0, 0.1, 0),
			global_position + Vector3(0, -1.0, 0),
			1
		)
		ray.exclude = [self]
		var result = space_state.intersect_ray(ray)
		if not result:
			velocity.y -= 50.0 * delta
		else:
			var ground_height = result.position.y
			if global_position.y > ground_height + 0.2:
				global_position.y = ground_height + 0.1
	
	if not player or not is_instance_valid(player):
		find_player()
		if not player and current_state != EnemyState.PATROLLING:
			current_state = EnemyState.PATROLLING
			move_and_slide()
			return
	
	if player and is_instance_valid(player):
		distance_to_player = global_position.distance_to(player.global_position)
		lod_update_timer += delta
		if lod_update_timer >= LOD_UPDATE_INTERVAL:
			lod_update_timer = 0.0
			update_lod_level()
		if distance_to_player < 30.0:
			lod_level = 0
	
	match lod_level:
		0:
			process_full_behavior(delta)
		1:
			process_reduced_behavior(delta)
		2:
			process_minimal_behavior(delta)
	
	play_animation_for_state(current_state)
	move_and_slide()

func update_lod_level():
	if not player or not is_instance_valid(player):
		lod_level = 2
		return
	if distance_to_player < 30.0:
		lod_level = 0
	elif distance_to_player < 60.0:
		lod_level = 1
	else:
		lod_level = 2

func process_full_behavior(delta):
	physics_accumulator += delta
	obstacle_check_timer += delta
	last_wall_check_time += delta
	if physics_accumulator >= PHYSICS_INTERVAL:
		physics_accumulator = 0.0
		if obstacle_check_timer >= 0.5 and velocity.length_squared() > 0.1:
			obstacle_check_timer = 0.0
			check_for_obstacles()
		if last_wall_check_time >= 0.3 and (current_state == EnemyState.ATTACKING or current_state == EnemyState.CHASING):
			last_wall_check_time = 0.0
			if player:
				check_walls_between_player()
	if player and is_instance_valid(player):
		match enemy_type:
			"sniper":
				sniper_behavior(delta)
			"grenadier":
				grenadier_behavior(delta)
			"medic":
				medic_behavior(delta)
			"technician":
				technician_behavior(delta)
			"stalker":
				stalker_behavior(delta)
			"berserker":
				berserker_behavior(delta)
			"commander":
				commander_behavior(delta)
			"tank":
				tank_behavior(delta)
	match current_state:
		EnemyState.IDLE:
			state_idle(delta)
		EnemyState.PATROLLING:
			state_patrolling(delta)
		EnemyState.INVESTIGATING:
			state_investigating(delta)
		EnemyState.CHASING:
			state_chasing(delta)
		EnemyState.ATTACKING:
			state_attacking(delta)
		EnemyState.DODGING:
			state_dodging(delta)
		EnemyState.HIT:
			state_hit(delta)
		EnemyState.FLEEING:
			state_fleeing(delta)
		EnemyState.AIMING:
			state_aiming(delta)
		EnemyState.THROWING:
			state_throwing(delta)
		EnemyState.HEALING:
			state_healing(delta)
		EnemyState.PLACING_TURRET:
			state_placing_turret(delta)
		EnemyState.CHARGING:
			state_charging(delta)
		EnemyState.BERSERK:
			state_berserk(delta)
		EnemyState.STEALTH:
			state_stealth(delta)
		EnemyState.COMMANDING:
			state_commanding(delta)
		EnemyState.DEAD:
			state_dead(delta)

func process_reduced_behavior(delta):
	physics_accumulator += delta
	if physics_accumulator >= 1.0:
		physics_accumulator = 0.0
		if player and is_instance_valid(player):
			var can_see = can_see_player_simple()
			if can_see and current_state in [EnemyState.IDLE, EnemyState.PATROLLING]:
				current_state = EnemyState.CHASING
	match current_state:
		EnemyState.CHASING, EnemyState.ATTACKING:
			if player and is_instance_valid(player):
				var direction = (player.global_position - global_position).normalized()
				direction.y = 0
				velocity.x = direction.x * move_speed * 0.7
				velocity.z = direction.z * move_speed * 0.7
		EnemyState.PATROLLING:
			if not patrol_points.is_empty():
				var target_point = patrol_points[current_patrol_index]
				var direction = (target_point - global_position).normalized()
				direction.y = 0
				velocity = direction * patrol_speed * 0.5
				if global_position.distance_to(target_point) < 1.0:
					current_patrol_index = (current_patrol_index + 1) % patrol_points.size()
		EnemyState.IDLE:
			velocity = Vector3.ZERO

func process_minimal_behavior(delta):
	if velocity.length_squared() < 0.1 and is_on_floor():
		inactivity_timer += delta
		if inactivity_timer > 5.0 and distance_to_player > 80.0:
			set_physics_process(false)
			return
	else:
		inactivity_timer = 0.0
	if current_state == EnemyState.PATROLLING and not patrol_points.is_empty():
		var target_point = patrol_points[current_patrol_index]
		var direction = (target_point - global_position).normalized()
		direction.y = 0
		velocity = direction * patrol_speed * 0.3
		if global_position.distance_to(target_point) < 2.0:
			current_patrol_index = (current_patrol_index + 1) % patrol_points.size()

func find_player():
	player = get_tree().get_first_node_in_group("Player")
	if not player:
		player = get_tree().get_first_node_in_group("player")
	if not player and target:
		player = target
	if not player:
		player = get_node_or_null("/root/Game/Player")

func generate_patrol_points():
	var base_position = global_position
	patrol_points = [
		base_position + Vector3(5, 0, 0),
		base_position + Vector3(0, 0, 5),
		base_position + Vector3(-5, 0, 0),
		base_position + Vector3(0, 0, -5)
	]

func can_see_player_simple() -> bool:
	if not player or not is_instance_valid(player):
		return false
	var distance = global_position.distance_to(player.global_position)
	if distance > vision_range * 0.7:
		return false
	var direction_to_player = (player.global_position - global_position).normalized()
	var forward = -transform.basis.z
	var dot = forward.dot(direction_to_player)
	return dot > 0.3

func check_walls_between_player():
	if not player:
		return false
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(
		global_position + Vector3(0, 1, 0),
		player.global_position + Vector3(0, 1, 0),
		1
	)
	query.exclude = [self, player]
	var result = space_state.intersect_ray(query)
	if result:
		var collider = result.collider
		if is_wall_or_obstacle(collider):
			var wall_distance = global_position.distance_to(result.position)
			var player_distance = global_position.distance_to(player.global_position)
			if wall_distance < player_distance:
				if current_state == EnemyState.ATTACKING:
					current_state = EnemyState.CHASING
				return true
	return false

func is_wall_or_obstacle(collider) -> bool:
	if collider is StaticBody3D:
		return true
	if collider is MeshInstance3D and collider.get_parent() is StaticBody3D:
		return true
	if collider is CollisionObject3D:
		if collider.collision_layer & 1:
			return true
	return false

func can_attack_player() -> bool:
	if not player:
		return false
	var distance_to_player = global_position.distance_to(player.global_position)
	if distance_to_player > attack_range:
		return false
	if not has_line_of_sight():
		return false
	if check_walls_between_player():
		return false
	var current_time = Time.get_unix_time_from_system()
	if current_time - last_attack_time < attack_cooldown:
		return false
	return true

func has_line_of_sight() -> bool:
	if not player or not is_instance_valid(player):
		return false
	if lod_level > 0:
		return can_see_player_simple()
	var space_state = get_world_3d().direct_space_state
	var check_points = [
		global_position + Vector3(0, 1, 0),
		global_position + Vector3(0, 0.5, 0)
	]
	var player_check_points = [
		player.global_position + Vector3(0, 1, 0),
		player.global_position + Vector3(0, 0.5, 0)
	]
	for i in range(check_points.size()):
		var query = PhysicsRayQueryParameters3D.create(
			check_points[i],
			player_check_points[i],
			1
		)
		query.exclude = [self]
		var result = space_state.intersect_ray(query)
		if not result or result.collider == player:
			return true
	return false

func can_see_player() -> bool:
	if not player or not is_instance_valid(player):
		return false
	var distance = global_position.distance_to(player.global_position)
	if distance > vision_range:
		return false
	if lod_level > 0:
		return can_see_player_simple()
	var direction_to_player = (player.global_position - global_position).normalized()
	var forward = -transform.basis.z
	var angle_to_player = rad_to_deg(forward.angle_to(direction_to_player))
	if abs(angle_to_player) > vision_angle / 2:
		return false
	return has_line_of_sight()

func check_for_obstacles():
	if not is_on_floor() or velocity.length_squared() < 0.5:
		return false
	if player and distance_to_player > 15.0:
		return false
	var space_state = get_world_3d().direct_space_state
	var forward_position = global_position + -global_transform.basis.z * 1.5
	var query = PhysicsRayQueryParameters3D.create(
		global_position + Vector3(0, 0.3, 0),
		forward_position + Vector3(0, 0.3, 0),
		1
	)
	query.exclude = [self]
	var result = space_state.intersect_ray(query)
	if result and result.collider != player:
		if player and global_position.distance_to(player.global_position) < 8.0:
			try_jump_over_obstacle()
			return true
	return false

func try_jump_over_obstacle():
	var current_time = Time.get_unix_time_from_system()
	if can_jump and current_time - last_jump_time >= jump_cooldown and is_on_floor():
		velocity.y = jump_force * 0.7
		can_jump = false
		last_jump_time = current_time
		await get_tree().create_timer(jump_cooldown).timeout
		can_jump = true

func state_idle(delta):
	if can_see_player():
		current_state = EnemyState.CHASING
	elif randf() < 0.01:
		current_state = EnemyState.PATROLLING

func state_patrolling(delta):
	if not patrol_points.is_empty():
		if is_waiting:
			wait_timer += delta
			if wait_timer >= wait_time_at_point:
				is_waiting = false
				wait_timer = 0.0
				current_patrol_index = (current_patrol_index + 1) % patrol_points.size()
		else:
			var target_point = patrol_points[current_patrol_index]
			var direction = (target_point - global_position).normalized()
			direction.y = 0
			velocity = direction * patrol_speed
			look_at(Vector3(target_point.x, global_position.y, target_point.z), Vector3.UP)
			if global_position.distance_to(target_point) < 1.0:
				is_waiting = true
	if can_see_player():
		current_state = EnemyState.CHASING

func state_investigating(delta):
	var direction = (last_known_player_position - global_position).normalized()
	direction.y = 0
	velocity = direction * move_speed * 0.7
	look_at(Vector3(last_known_player_position.x, global_position.y, last_known_player_position.z), Vector3.UP)
	investigation_timer += delta
	if can_see_player():
		current_state = EnemyState.CHASING
		return
	if global_position.distance_to(last_known_player_position) < 2.0 or investigation_timer >= max_investigation_time:
		current_state = EnemyState.PATROLLING
		investigation_timer = 0.0

func state_chasing(delta):
	if not player or not is_instance_valid(player):
		current_state = EnemyState.PATROLLING
		return
	var distance_to_player = global_position.distance_to(player.global_position)
	if distance_to_player > lose_range or not has_line_of_sight():
		last_known_player_position = player.global_position
		current_state = EnemyState.INVESTIGATING
		investigation_timer = 0.0
		return
	if should_flee():
		previous_state = current_state
		current_state = EnemyState.FLEEING
		flee_timer = 0.0
		return
	var direction = (player.global_position - global_position).normalized()
	direction.y = 0
	velocity.x = direction.x * move_speed
	velocity.z = direction.z * move_speed
	look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z), Vector3.UP)
	if distance_to_player <= attack_range and can_attack_player():
		current_state = EnemyState.ATTACKING
	if can_dodge and randf() < dodge_chance * delta and distance_to_player < 8.0:
		try_dodge()

func state_attacking(delta):
	if not player or not is_instance_valid(player):
		current_state = EnemyState.PATROLLING
		return
	if player.has_method("is_dead") and player.is_dead():
		current_state = EnemyState.PATROLLING
		return
	if player.has_method("get_health") and player.get_health() <= 0:
		current_state = EnemyState.PATROLLING
		return
	var distance_to_player = global_position.distance_to(player.global_position)
	if check_walls_between_player():
		current_state = EnemyState.CHASING
		return
	if distance_to_player > attack_range or not has_line_of_sight():
		current_state = EnemyState.CHASING
		return
	velocity = Vector3.ZERO
	var current_time = Time.get_unix_time_from_system()
	if current_time - last_attack_time >= attack_cooldown:
		attack_player()
		last_attack_time = current_time
	if can_dodge and randf() < dodge_chance * 0.5:
		try_dodge()

func state_dodging(delta):
	velocity = velocity * 0.95
	await get_tree().create_timer(0.8).timeout
	if not is_dead:
		current_state = previous_state

func state_hit(delta):
	await get_tree().create_timer(0.5).timeout
	if not is_dead:
		if should_flee():
			current_state = EnemyState.FLEEING
			flee_timer = 0.0
		else:
			current_state = EnemyState.CHASING

func state_fleeing(delta):
	var direction_away = (global_position - player.global_position).normalized()
	direction_away.y = 0
	velocity = direction_away * move_speed * flee_speed_multiplier
	look_at(Vector3(global_position.x + direction_away.x, global_position.y, global_position.z + direction_away.z), Vector3.UP)
	flee_timer += delta
	if flee_timer >= flee_duration or health > max_health * 0.5:
		current_state = EnemyState.CHASING
		flee_timer = 0.0

func state_aiming(delta):
	if not player:
		current_state = EnemyState.CHASING
		return
	velocity = Vector3.ZERO
	current_aim_time += delta
	look_at(player.global_position, Vector3.UP)
	if current_aim_time >= aim_time:
		shoot_sniper_bullet()
		current_aim_time = 0.0
		current_state = EnemyState.CHASING

func state_throwing(delta):
	if not player:
		current_state = EnemyState.CHASING
		return
	velocity = Vector3.ZERO
	throw_grenade()
	current_state = EnemyState.CHASING

func state_healing(delta):
	if not ally_target or not is_instance_valid(ally_target):
		current_state = EnemyState.CHASING
		return
	velocity = Vector3.ZERO
	look_at(ally_target.global_position, Vector3.UP)
	heal_ally(ally_target)
	current_state = EnemyState.CHASING

func state_placing_turret(delta):
	velocity = Vector3.ZERO
	place_turret()
	await get_tree().create_timer(0.3).timeout
	if not is_dead:
		current_state = EnemyState.CHASING

func state_charging(delta):
	if not is_charging:
		current_state = previous_state
		return
	charge_timer += delta
	var direction = (charge_target_position - global_position).normalized()
	velocity = direction * move_speed * charge_speed_multiplier
	look_at(charge_target_position, Vector3.UP)
	if charge_timer >= charge_duration or global_position.distance_to(charge_target_position) < 1.0:
		is_charging = false
		charge_timer = 0.0
		current_state = previous_state
		if player and global_position.distance_to(player.global_position) < 3.0:
			player.take_damage(charge_damage)

func state_berserk(delta):
	if player and can_see_player():
		var direction = (player.global_position - global_position).normalized()
		velocity = direction * move_speed
		look_at(player.global_position, Vector3.UP)
		if global_position.distance_to(player.global_position) <= attack_range:
			attack_player()

func state_stealth(delta):
	if is_camouflaged:
		animated_sprite.modulate = Color(0.3, 0.3, 0.3, 0.5)
		var distance_to_player = global_position.distance_to(player.global_position)
		if distance_to_player < 5.0 and is_behind_target(player):
			current_state = EnemyState.ATTACKING
			is_camouflaged = false
			animated_sprite.modulate = Color.WHITE
		else:
			var direction = (player.global_position - global_position).normalized()
			velocity = direction * move_speed * 0.7

func state_commanding(delta):
	velocity = Vector3.ZERO
	give_command()
	current_state = EnemyState.CHASING

func state_dead(delta):
	pass

func sniper_behavior(delta):
	if current_state == EnemyState.CHASING:
		var distance_to_player = global_position.distance_to(player.global_position)
		if physics_accumulator >= 0.4:
			physics_accumulator = 0.0
			if distance_to_player < preferred_distance - 5.0:
				var direction_away = (global_position - player.global_position).normalized()
				velocity.x = direction_away.x * move_speed * 0.8
				velocity.z = direction_away.z * move_speed * 0.8
			elif distance_to_player > preferred_distance + 5.0:
				var direction_toward = (player.global_position - global_position).normalized()
				velocity.x = direction_toward.x * move_speed * 0.6
				velocity.z = direction_toward.z * move_speed * 0.6
			if abs(distance_to_player - preferred_distance) < 2.0 and has_line_of_sight() and not check_walls_between_player():
				current_state = EnemyState.AIMING

func grenadier_behavior(delta):
	var current_time = Time.get_unix_time_from_system()
	var distance_to_player = global_position.distance_to(player.global_position)
	if current_time - last_grenade_time >= grenade_cooldown and distance_to_player <= attack_range * 1.5:
		if has_line_of_sight() and not check_walls_between_player():
			current_state = EnemyState.THROWING
			last_grenade_time = current_time

func medic_behavior(delta):
	var current_time = Time.get_unix_time_from_system()
	if current_time - last_heal_time >= heal_cooldown:
		ally_target = find_injured_ally_simple()
		if ally_target and global_position.distance_to(ally_target.global_position) <= heal_range:
			current_state = EnemyState.HEALING
			last_heal_time = current_time

func technician_behavior(delta):
	var current_time = Time.get_unix_time_from_system()
	cleanup_destroyed_turrets()
	if can_place_turret(current_time):
		if has_line_of_sight_to_ground() and global_position.distance_to(player.global_position) > 6.0:
			current_state = EnemyState.PLACING_TURRET
			last_turret_time = current_time
	if current_time - last_buff_time >= buff_cooldown:
		apply_buff_to_allies_simple()
		last_buff_time = current_time

func can_place_turret(current_time: float) -> bool:
	if current_time - last_turret_time < turret_cooldown:
		return false
	if active_turrets.size() >= max_turrets:
		return false
	if current_state in [EnemyState.ATTACKING, EnemyState.DODGING, EnemyState.HIT, EnemyState.FLEEING]:
		return false
	return true

func stalker_behavior(delta):
	var current_time = Time.get_unix_time_from_system()
	if not is_camouflaged and current_time - last_camouflage_time >= camouflage_cooldown:
		if velocity.length() < 0.1:
			activate_camouflage()
			last_camouflage_time = current_time

func berserker_behavior(delta):
	if not is_berserk and float(health) / float(max_health) <= berserk_health_threshold:
		activate_berserk()

func commander_behavior(delta):
	var current_time = Time.get_unix_time_from_system()
	if current_time - last_command_time >= command_cooldown:
		current_state = EnemyState.COMMANDING
		last_command_time = current_time

func tank_behavior(delta):
	if not is_charging:
		var current_time = Time.get_unix_time_from_system()
		var distance_to_player = global_position.distance_to(player.global_position)
		if current_time - last_charge_time >= charge_cooldown and distance_to_player < 10.0:
			if has_line_of_sight() and not check_walls_between_player():
				start_charge(player.global_position)
				last_charge_time = current_time

func shoot_sniper_bullet():
	if player:
		player.take_damage(damage)
	play_attack_sound()

func throw_grenade():
	if not player or not is_instance_valid(player):
		current_state = EnemyState.CHASING
		return
	var grenade_scene = preload("res://Resource/scenes/infiernolaboral/grenade.tscn")
	var grenade = grenade_scene.instantiate()
	get_parent().add_child(grenade)
	var throw_position = global_position + Vector3(0, 1.5, 0) + -global_transform.basis.z * 1.0
	grenade.global_position = throw_position
	var target_position = player.global_position + Vector3(0, 1.0, 0)
	calculate_grenade_throw(grenade, target_position)
	play_attack_sound()

func calculate_grenade_throw(grenade: RigidBody3D, target_position: Vector3):
	var launch_position = grenade.global_position
	var to_target = target_position - launch_position
	var horizontal_distance = Vector3(to_target.x, 0, to_target.z).length()
	var vertical_difference = to_target.y
	var gravity = 9.8 * gravity_scale
	var launch_speed = 18.0
	var angle = calculate_optimal_angle(horizontal_distance, vertical_difference, launch_speed, gravity)
	if angle == null:
		angle = deg_to_rad(45.0)
	var horizontal_velocity = launch_speed * cos(angle)
	var vertical_velocity = launch_speed * sin(angle)
	var horizontal_direction = Vector3(to_target.x, 0, to_target.z).normalized()
	var launch_velocity = horizontal_direction * horizontal_velocity
	launch_velocity.y = vertical_velocity
	grenade.linear_velocity = launch_velocity
	var spin_force = 3.0
	grenade.angular_velocity = Vector3(
		randf_range(-spin_force, spin_force),
		randf_range(-spin_force, spin_force),
		randf_range(-spin_force, spin_force)
	)

func calculate_optimal_angle(distance: float, height: float, speed: float, gravity: float):
	var term = pow(speed, 4) - gravity * (gravity * distance * distance + 2 * height * speed * speed)
	if term < 0:
		return null
	var sqrt_term = sqrt(term)
	var angle1 = atan((speed * speed + sqrt_term) / (gravity * distance))
	var angle2 = atan((speed * speed - sqrt_term) / (gravity * distance))
	return min(angle1, angle2)

func place_turret():
	if active_turrets.size() >= max_turrets:
		return
	if not turret_scene:
		return
	var turret = turret_scene.instantiate()
	if not turret:
		return
	var placement_position = find_turret_placement_position()
	if placement_position == Vector3.ZERO:
		return
	get_parent().add_child(turret)
	turret.global_position = placement_position
	if turret.has_method("setup"):
		turret.setup({
			"health": 80,
			"damage": 15,
			"range": 20.0,
			"fire_rate": 1.2,
			"owner": self
		})
	if turret.has_signal("turret_destroyed"):
		turret.turret_destroyed.connect(_on_turret_destroyed)
	if turret.global_position.y < 0.1:
		turret.global_position.y = 0.2
	active_turrets.append(turret)
	play_attack_sound()
	spawn_turret_effect(placement_position)

func _on_turret_destroyed(turret):
	if turret in active_turrets:
		active_turrets.erase(turret)

func find_turret_placement_position() -> Vector3:
	var space_state = get_world_3d().direct_space_state
	var positions_to_try = []
	for i in range(8):
		var angle = (i * 45.0) * PI / 180.0
		var distance = 2.0 + randf() * 2.0
		var pos = Vector3(
			cos(angle) * distance,
			0,
			sin(angle) * distance
		)
		positions_to_try.append(pos)
	positions_to_try.shuffle()
	for offset in positions_to_try:
		var check_pos = global_position + offset
		var ray_start = check_pos + Vector3(0, 10.0, 0)
		var ray_end = check_pos + Vector3(0, -10.0, 0)
		var query = PhysicsRayQueryParameters3D.create(ray_start, ray_end, 1)
		query.exclude = [self]
		var result = space_state.intersect_ray(query)
		if result:
			var ground_pos = result.position
			if ground_pos.y > -1.0 and ground_pos.y < 5.0:
				var distance_to_player = ground_pos.distance_to(player.global_position) if player else 999
				var too_close_to_other_turret = false
				for turret in active_turrets:
					if is_instance_valid(turret):
						if ground_pos.distance_to(turret.global_position) < 3.0:
							too_close_to_other_turret = true
							break
				if distance_to_player > 4.0 and not too_close_to_other_turret:
					return ground_pos + Vector3(0, 0.2, 0)
	return Vector3.ZERO

func cleanup_destroyed_turrets():
	if active_turrets.size() == 0:
		return
	var alive_turrets = []
	var destroyed_count = 0
	for turret in active_turrets:
		if is_instance_valid(turret):
			if turret.is_inside_tree():
				if turret.has_method("is_alive"):
					if turret.is_alive():
						alive_turrets.append(turret)
					else:
						destroyed_count += 1
				else:
					alive_turrets.append(turret)
			else:
				destroyed_count += 1
		else:
			destroyed_count += 1
	if destroyed_count > 0 or active_turrets.size() != alive_turrets.size():
		active_turrets = alive_turrets

func spawn_turret_effect(position: Vector3):
	var effect_light = OmniLight3D.new()
	effect_light.light_color = Color(0.3, 0.3, 1.0)
	effect_light.omni_range = 5.0
	effect_light.light_energy = 3.0
	get_parent().add_child(effect_light)
	effect_light.global_position = position + Vector3(0, 1.0, 0)
	var tween = create_tween()
	tween.tween_property(effect_light, "light_energy", 0.0, 0.5)
	tween.tween_callback(effect_light.queue_free)

func heal_ally(ally: CharacterBody3D):
	if not ally or not is_instance_valid(ally):
		return
	if ally.has_method("take_healing"):
		ally.take_healing(heal_amount)
	play_attack_sound()

func give_command():
	var allies = get_tree().get_nodes_in_group("Enemy")
	var buffed_allies = []
	for ally in allies:
		if ally == self or not is_instance_valid(ally):
			continue
		var distance = global_position.distance_to(ally.global_position)
		if distance <= buff_range:
			if ally.has_method("apply_buff"):
				if ally.enemy_type in ["basic", "rusher", "fast"]:
					ally.apply_buff("speed_boost", 1.25, 8.0)
					buffed_allies.append(ally)
				elif ally.enemy_type in ["sniper", "tank", "berserker"]:
					ally.apply_buff("damage_boost", 1.3, 8.0)
					buffed_allies.append(ally)
				elif ally.enemy_type in ["medic", "technician"]:
					ally.apply_buff("cooldown_reduction", 0.7, 8.0)
					buffed_allies.append(ally)
	apply_buff("damage_boost", 1.2, 12.0)
	play_attack_sound()

func apply_buff_to_allies_simple():
	var allies = get_tree().get_nodes_in_group("Enemy")
	var count = 0
	for ally in allies:
		if ally == self or not is_instance_valid(ally):
			continue
		var distance = global_position.distance_to(ally.global_position)
		if distance <= 15.0 and count < 3:
			if ally.has_method("apply_buff"):
				ally.apply_buff("damage_boost", 1.2, 10.0)
				count += 1

func apply_buff(buff_type: String, multiplier: float, duration: float):
	match buff_type:
		"damage_boost":
			damage = int(damage * multiplier)
			await get_tree().create_timer(duration).timeout
			if not is_dead:
				damage = int(damage / multiplier)
		"speed_boost":
			move_speed = move_speed * multiplier
			await get_tree().create_timer(duration).timeout
			if not is_dead:
				move_speed = move_speed / multiplier
		"cooldown_reduction":
			attack_cooldown = attack_cooldown * multiplier
			await get_tree().create_timer(duration).timeout
			if not is_dead:
				attack_cooldown = attack_cooldown / multiplier
		"health_regen":
			var heal_amount = int(max_health * 0.15)
			health = min(health + heal_amount, max_health)
			spawn_heal_effect()

func spawn_heal_effect():
	var heal_text = Label3D.new()
	heal_text.text = "❤️"
	heal_text.font_size = 36
	heal_text.modulate = Color.GREEN
	heal_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	heal_text.position = Vector3(0, 2, 0)
	add_child(heal_text)
	var tween = create_tween()
	tween.tween_property(heal_text, "position:y", heal_text.position.y + 1.0, 1.0)
	tween.tween_property(heal_text, "modulate:a", 0.0, 1.0)
	tween.tween_callback(heal_text.queue_free)

func has_line_of_sight_to_ground() -> bool:
	if enemy_type != "technician":
		return false
	var space_state = get_world_3d().direct_space_state
	var check_position = global_position + Vector3(0, 0.5, 0)
	var query = PhysicsRayQueryParameters3D.create(
		check_position,
		check_position + Vector3(0, -20, 0),
		1
	)
	query.exclude = [self]
	var result = space_state.intersect_ray(query)
	if result:
		var distance = check_position.distance_to(result.position)
		if distance < 15.0:
			return true
	return false

func activate_camouflage():
	is_camouflaged = true
	animated_sprite.modulate = Color(0.3, 0.3, 0.3, 0.5)
	previous_state = current_state
	current_state = EnemyState.STEALTH
	await get_tree().create_timer(camouflage_duration).timeout
	if not is_dead:
		is_camouflaged = false
		animated_sprite.modulate = Color.WHITE
		current_state = previous_state

func activate_berserk():
	is_berserk = true
	animated_sprite.modulate = Color.RED
	move_speed *= berserk_speed_multiplier
	damage = int(damage * berserk_damage_multiplier)
	attack_cooldown /= berserk_attack_speed_multiplier
	previous_state = current_state
	current_state = EnemyState.BERSERK

func start_charge(target_position: Vector3):
	is_charging = true
	charge_target_position = target_position
	charge_timer = 0.0
	previous_state = current_state
	current_state = EnemyState.CHARGING

func should_flee() -> bool:
	return float(health) / float(max_health) <= flee_health_threshold

func try_dodge():
	var current_time = Time.get_unix_time_from_system()
	if can_dodge and current_time - last_dodge_time >= dodge_cooldown:
		var dodge_direction = Vector3.RIGHT if randf() > 0.5 else Vector3.LEFT
		dodge_direction = transform.basis * dodge_direction
		velocity += dodge_direction * dodge_force
		last_dodge_time = current_time
		previous_state = current_state
		current_state = EnemyState.DODGING

func is_behind_target(target_node: Node3D) -> bool:
	if not target_node:
		return false
	var to_target = (target_node.global_position - global_position).normalized()
	var target_forward = -target_node.global_transform.basis.z
	var angle = rad_to_deg(to_target.angle_to(target_forward))
	return abs(angle) < 45.0

func find_injured_ally_simple() -> CharacterBody3D:
	var allies = get_tree().get_nodes_in_group("Enemy")
	for ally in allies:
		if ally == self or not is_instance_valid(ally):
			continue
		if ally.has_method("get_health_percentage"):
			var health_percent = ally.get_health_percentage()
			if health_percent < 0.7:
				var distance = global_position.distance_to(ally.global_position)
				if distance <= heal_range:
					return ally
	return null

func setup_audio_system():
	hit_sounds = [
		preload("res://Resource/Maps/presentacion/alienscream.ogg"),
	]
	death_sounds = [
		preload("res://Resource/Maps/presentacion/alienscream.ogg"),
	]
	attack_sounds = [
		preload("res://Resource/Maps/presentacion/alienscream.ogg"),
	]

func play_hit_sound():
	if hit_sounds.size() > 0:
		var random_sound = hit_sounds[randi() % hit_sounds.size()]
		audio_player.stream = random_sound
		audio_player.play()

func play_death_sound():
	if death_sounds.size() > 0:
		var random_sound = death_sounds[randi() % death_sounds.size()]
		audio_player.stream = random_sound
		audio_player.play()

func play_attack_sound():
	if attack_sounds.size() > 0:
		var random_sound = attack_sounds[randi() % attack_sounds.size()]
		audio_player.stream = random_sound
		audio_player.play()

func attack_player():
	if not player or not is_instance_valid(player):
		return
	if player.has_method("is_dead") and player.is_dead():
		current_state = EnemyState.PATROLLING
		return
	if player.has_method("get_health") and player.get_health() <= 0:
		current_state = EnemyState.PATROLLING
		return
	if player.has_method("take_damage"):
		var final_damage = damage
		if enemy_type == "stalker" and is_behind_target(player):
			final_damage = int(damage * backstab_multiplier)
		player.take_damage(final_damage)
		play_attack_sound()

func take_damage(damage_amount: int):
	if is_dead:
		return
	if enemy_type == "tank" and not is_charging:
		damage_amount = int(damage_amount * (1.0 - damage_reduction))
	health -= damage_amount
	enemy_hit.emit(damage_amount)
	spawn_blood_effect()
	play_hit_sound()
	match enemy_type:
		"berserker":
			if not is_berserk and float(health) / float(max_health) <= berserk_health_threshold:
				activate_berserk()
		"stalker":
			if is_camouflaged:
				is_camouflaged = false
				animated_sprite.modulate = Color.WHITE
	previous_state = current_state
	current_state = EnemyState.HIT
	if health <= 0:
		die()
	else:
		await get_tree().create_timer(0.3).timeout
		if not is_dead:
			current_state = previous_state

func die():
	print("💀 [ENEMIGO] die() llamado para: ", name)
	
	if is_dead:
		print("   ⚠️ Ya estaba muerto")
		return
	
	print("   ✅ Enemigo muriendo...")
	is_dead = true
	current_state = EnemyState.DEAD
	
	if not has_dropped_ingredient:
		drop_cebolla()
		has_dropped_ingredient = true
	
	play_death_sound()
	
	print("   📢 Emitiendo enemy_died.emit()")
	enemy_died.emit()
	
	print("   📢 Emitiendo enemy_killed.emit() con experiencia: ", experience_value)
	print("   🔍 Verificando conexiones de enemy_killed: ", enemy_killed.get_connections())
	enemy_killed.emit(experience_value)
	
	if collision_shape:
		collision_shape.disabled = true
	
	await get_tree().create_timer(3.0).timeout
	queue_free()

func spawn_blood_effect():
	if blood_effect_scene:
		var blood_effect = blood_effect_scene.instantiate()
		get_parent().add_child(blood_effect)
		blood_effect.global_position = global_position + Vector3(0, 1, 0)

func drop_cebolla():
	spawn_efecto_recoleccion()

func spawn_efecto_recoleccion():
	var texto_flotante = Label3D.new()
	texto_flotante.text = "🧅 +1"
	texto_flotante.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	texto_flotante.modulate = Color.GREEN
	texto_flotante.position = Vector3(0, 2, 0)
	get_parent().add_child(texto_flotante)
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(texto_flotante, "position:y", texto_flotante.position.y + 1.0, 1.0)
	tween.tween_property(texto_flotante, "modulate:a", 0.0, 1.0)
	tween.tween_callback(texto_flotante.queue_free).set_delay(1.0)

func get_enemy_type() -> String:
	return enemy_type

func set_enemy_type(type: String):
	enemy_type = type
	setup_enemy_type()
	setup_enemy_visuals()

func get_health() -> int:
	return health

func get_max_health() -> int:
	return max_health

func get_health_percentage() -> float:
	return float(health) / float(max_health)

func is_enemy_dead() -> bool:
	return is_dead

func is_alive() -> bool:
	return not is_dead

func print_available_animations():
	if animated_sprite and animated_sprite.sprite_frames:
		var animations = animated_sprite.sprite_frames.get_animation_names()
		for anim in animations:
			print("  - ", anim)

func apply_knockback(force_vector: Vector3, strength: float = 1.0):
	if is_dead:
		return
	velocity += force_vector

func setup_outline():
	var mesh_instance = find_child("*", true, false)
	while mesh_instance and not (mesh_instance is MeshInstance3D):
		mesh_instance = mesh_instance.find_child("*", true, false)
	if not mesh_instance:
		push_warning("No se encontró MeshInstance3D para outline")
		return
	outline_material = StandardMaterial3D.new()
	outline_material.albedo_color = Color(1, 0, 0, 0.8)
	outline_material.emission = Color(1, 0, 0)
	outline_material.emission_energy_multiplier = 2.0
	outline_material.params_grow = true
	outline_material.params_grow_amount = 0.02
	outline_material.params_cull_mode = StandardMaterial3D.CULL_FRONT
	outline_material.params_blend_mode = StandardMaterial3D.BLEND_MODE_ADD
	set_meta("outline_mesh", mesh_instance)
	set_meta("outline_material", outline_material)

func set_outline_enabled(enabled: bool):
	if not has_meta("outline_mesh"):
		setup_outline()
		await get_tree().process_frame
	var mesh = get_meta("outline_mesh") if has_meta("outline_mesh") else null
	var material = get_meta("outline_material") if has_meta("outline_material") else null
	if not mesh or not material:
		return
	if enabled:
		mesh.material_overlay = material
	else:
		mesh.material_overlay = null
