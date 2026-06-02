extends Node
class_name EnemyFactory

static var stats_data: Dictionary = {
	"basic": {
		"health": 50, "damage": 15, "speed": 10.0, 
		"attack_range": 10, "experience": 25, "vision_range": 20.0,
		"attack_cooldown": 10.0, "vision_angle": 120.0,
		"fight_or_flight_enabled": true,
		"fight_chance": 0.1,
		"flee_threshold": 0.8,
		"flee_speed_multiplier": 1.5,
		"fight_to_death": false,
		"dodge_chance": 0.3,
		#"render_system": 0,
		
	},
	"sniper": {
		"health": 70, "damage": 40, "speed": 3.5, 
		"attack_range": 25.0, "experience": 40, "vision_range": 35.0,
		"attack_cooldown": 0.1, "vision_angle": 100.0,
		"preferred_distance": 20.0, "aim_time": 0.5,
		"fight_or_flight_enabled": true,
		"fight_chance": 0.3,
		"flee_threshold": 0.25,
		"flee_speed_multiplier": 1.5,
		"fight_to_death": false,
		
	},
	"tank": {
		"health": 300,
		"damage": 25,
		"speed": 2.5,
		"attack_range": 4.0,
		"experience": 60,
		"vision_range": 50.0,
		"attack_cooldown": 2.5,
		"vision_angle": 90.0,
		"damage_reduction": 0.3,
		"charge_damage": 40,
		"charge_cooldown": 10.0,
		"charge_speed_multiplier": 2.5,
		"gravity": 30.0,
		"fight_or_flight_enabled": true,
		"fight_chance": 0.9,
		"flee_threshold": 0.2,
		"flee_speed_multiplier": 1.3,
		"fight_to_death": true
	},	
	"medic": {
		"health": 80, "damage": 1, "speed": 4.5, 
		"attack_range": 2.0, "experience": 30, "vision_range": 25.0,
		"attack_cooldown": 2.0, "vision_angle": 110.0,
		"heal_amount": 25,      # ✅ Asegúrate que sea > 0
		"heal_range": 15.0,     # ✅ Suficiente para alcanzar aliados
		"heal_cooldown": 2.0,   # ✅ Tiempo entre curaciones
		"fight_or_flight_enabled": true,
		"fight_chance": 0.1,
		"flee_threshold": 0.35,
		"flee_speed_multiplier": 1.4,
		"fight_to_death": false
	},
	"stalker": {
		"health": 90, "damage": 35, "speed": 6.0, 
		"attack_range": 2.5, "experience": 45, "vision_range": 20.0,
		"attack_cooldown": 1.5, "vision_angle": 130.0,
		"camouflage_cooldown": 6.0, "camouflage_duration": 4.0, 
		"backstab_multiplier": 2.5,
		"fight_or_flight_enabled": true,
		"fight_chance": 0.4,
		"flee_threshold": 0.35,
		"flee_speed_multiplier": 1.6,
		"fight_to_death": false
	},
	"berserker": {
		"health": 150, "damage": 20, "speed": 4.0,
		"attack_range": 3.0, "experience": 50, "vision_range": 25.0,
		"attack_cooldown": 1.5, "vision_angle": 130.0,
		"berserk_threshold": 0.3, "berserk_speed_multiplier": 1.75,
		"berserk_damage_multiplier": 1.75, "berserk_attack_speed_multiplier": 1.5,
		"fight_or_flight_enabled": true,
		"fight_chance": 1.0,
		"flee_threshold": 0.0,
		"fight_to_death": true
	},
	"commander": {
		"health": 180, "damage": 20, "speed": 3.5,
		"attack_range": 5.0, "experience": 75, "vision_range": 30.0,
		"attack_cooldown": 2.5, "vision_angle": 120.0,
		"command_cooldown": 12.0, "buff_range": 20.0,
		"fight_or_flight_enabled": true,
		"fight_chance": 0.7,
		"flee_threshold": 0.25,
		"flee_speed_multiplier": 1.3,
		"fight_to_death": true
	},
	"rusher": {
		"health": 60, "damage": 10, "speed": 8.0,
		"attack_range": 2.0, "experience": 20, "vision_range": 25.0,
		"attack_cooldown": 1.0, "vision_angle": 140.0,
		"dodge_chance": 0.7,
		"fight_or_flight_enabled": true,
		"fight_chance": 0.5,
		"flee_threshold": 0.3,
		"flee_speed_multiplier": 1.5,
		"fight_to_death": false
	},
	"fast": {
		"health": 75, "damage": 8, "speed": 1.0,
		"attack_range": 2.0, "experience": 35, "vision_range": 25.0,
		"attack_cooldown": 1.0, "vision_angle": 130.0,
		"fight_or_flight_enabled": true,
		"fight_chance": 0.5,
		"flee_threshold": 0.3,
		"flee_speed_multiplier": 1.5,
		"fight_to_death": false
	},
	"technician": {
		"health": 100, "damage": 10, "speed": 4.0, 
		"attack_range": 10.0, "experience": 35, "vision_range": 20.0,
		"attack_cooldown": 2.0, "vision_angle": 100.0,
		"max_turrets": 2, "turret_cooldown": 10.0, "buff_cooldown": 10.0,
		"fight_or_flight_enabled": true,
		"fight_chance": 0.4,
		"flee_threshold": 0.3,
		"flee_speed_multiplier": 1.4,
		"fight_to_death": false
	},
	"grenadier": {
		"health": 120, "damage": 30, "speed": 4.0,
		"attack_range": 15.0, "experience": 35, "vision_range": 25.0,
		"attack_cooldown": 3.0, "vision_angle": 100.0,
		"grenade_cooldown": 4.0,
		"min_grenade_distance": 8.0,
		"max_grenade_distance": 20.0,
		"preferred_grenade_distance": 14.0, 
		"fight_or_flight_enabled": true,
		"fight_chance": 0.5,
		"flee_threshold": 0.3,
		"flee_speed_multiplier": 1.4,
		"fight_to_death": false
	},
		"npc": {
		"health": 100, "damage": 0, "speed": 0.0,
		"attack_range": 0.0, "experience": 0, "vision_range": 0.0,
		"attack_cooldown": 0.0, "vision_angle": 0.0,
		"fight_or_flight_enabled": false,
		"fight_chance": 0.0,
		"flee_threshold": 0.0,
		"flee_speed_multiplier": 1.0,
		"fight_to_death": false
	},
		"civil": {
		"health": 50, "damage": 1, "speed": 2.5,
		"attack_range": 0, "experience": 10, "vision_range": 0.0,
		"attack_cooldown": 0, "vision_angle": 0.0,
		"fight_or_flight_enabled": false,
		"fight_chance": 0.0,
		"flee_threshold": 0.0,
		"flee_speed_multiplier": 1.5,
		"fight_to_death": false,
		"dodge_chance": 0.0,
		"is_civilian": true
	}
}

static func create_enemy(enemy_type: String, position: Vector3 = Vector3.ZERO) -> BaseEnemy:
	var enemy: BaseEnemy
	var stats = load_stats_for_type(enemy_type)
	
	match enemy_type:
		"basic":
			enemy = BasicEnemy.new()
		"sniper":
			enemy = SniperEnemy.new()
		"tank":
			enemy = TankEnemy.new()
		"medic":
			enemy = MedicEnemy.new()
		"technician":
			enemy = TechnicianEnemy.new()
		"stalker":
			enemy = StalkerEnemy.new()
		"grenadier":
			enemy = GrenadierEnemy.new()
		"berserker":
			enemy = BerserkerEnemy.new()
		"commander":
			enemy = CommanderEnemy.new()
		"rusher":
			enemy = RusherEnemy.new()
		"fast":
			enemy = FastEnemy.new()
		"npc":
			enemy = NPCInofensivo.new()
		"civil":
			enemy = CivilEnemy.new()
		_:
			enemy = BasicEnemy.new()
			enemy_type = "basic"
	
	if not enemy:
		push_error("EnemyFactory: No se pudo crear enemigo de tipo ", enemy_type)
		return null
	
	enemy.enemy_type = enemy_type
	enemy.stats_resource = stats
	
	if position != Vector3.ZERO:
		enemy.global_position = position
	
	# 🔥 IMPORTANTE: NO usar await aquí - llamar a una función async después de devolver el enemigo
	# En lugar de eso, configuramos después en el lugar donde se crea el enemigo
	
	return enemy

# 🔥 NUEVA FUNCIÓN: Configuración asíncrona del enemigo
static func setup_enemy_async(enemy: BaseEnemy, enemy_type: String) -> void:
	await Engine.get_main_loop().process_frame
	
	# 🔥 CONFIGURACIÓN ESPECÍFICA PARA CIVILES
	if enemy_type == "civil":
		if enemy.has_method("change_behavior"):
			enemy.change_behavior("civil")
		if enemy.animation_component:
			if enemy.animation_component.has_method("set_render_system"):
				enemy.animation_component.set_render_system(1)
			enemy.animation_component.set_facing_mode(enemy.animation_component.FacingMode.MOVEMENT)
			enemy.animation_component.set_combat_mode(false)
		print("🚶 [Factory] Civil configurado correctamente")
	
	# 🔥 CONFIGURACIÓN PARA EL RESTO DE ENEMIGOS
	else:
		if enemy.animation_component and enemy.animation_component.has_method("set_render_system"):
			if enemy_type in ["basic", "medic", "rusher", "fast", "technician", "npc"]:
				enemy.animation_component.set_render_system(1)
				print("🐺 [Factory] ", enemy_type, " usa sistema WOLFENSTEIN")
			else:
				enemy.animation_component.set_render_system(0)
				print("😈 [Factory] ", enemy_type, " usa sistema DOOM")

static func load_stats_for_type(enemy_type: String) -> EnemyStats:
	var stats = EnemyStats.new()
	var data = stats_data.get(enemy_type, stats_data["basic"])
	
	stats.max_health = data.get("health", 100)
	stats.damage = data.get("damage", 15)
	stats.speed = data.get("speed", 5.0)
	stats.attack_range = data.get("attack_range", 3.0)
	stats.attack_cooldown = data.get("attack_cooldown", 2.0)
	stats.vision_range = data.get("vision_range", 20.0)
	stats.vision_angle = data.get("vision_angle", 120.0)
	stats.experience_value = data.get("experience", 25)
	
	if data.has("damage_reduction"):
		stats.damage_reduction = data["damage_reduction"]
	if data.has("preferred_distance"):
		stats.preferred_distance = data["preferred_distance"]
	if data.has("aim_time"):
		stats.aim_time = data["aim_time"]
	if data.has("charge_damage"):
		stats.charge_damage = data["charge_damage"]
	if data.has("charge_cooldown"):
		stats.charge_cooldown = data["charge_cooldown"]
	if data.has("charge_speed_multiplier"):
		stats.charge_speed_multiplier = data["charge_speed_multiplier"]
	if data.has("heal_amount"):
		stats.heal_amount = data["heal_amount"]
	if data.has("heal_range"):
		stats.heal_range = data["heal_range"]
	if data.has("heal_cooldown"):
		stats.heal_cooldown = data["heal_cooldown"]
	if data.has("max_turrets"):
		stats.max_turrets = data["max_turrets"]
	if data.has("turret_cooldown"):
		stats.turret_cooldown = data["turret_cooldown"]
	if data.has("buff_cooldown"):
		stats.buff_cooldown = data["buff_cooldown"]
	if data.has("camouflage_cooldown"):
		stats.camouflage_cooldown = data["camouflage_cooldown"]
	if data.has("camouflage_duration"):
		stats.camouflage_duration = data["camouflage_duration"]
	if data.has("backstab_multiplier"):
		stats.backstab_multiplier = data["backstab_multiplier"]
	if data.has("grenade_cooldown"):
		stats.grenade_cooldown = data["grenade_cooldown"]
	if data.has("berserk_threshold"):
		stats.berserk_threshold = data["berserk_threshold"]
	if data.has("berserk_speed_multiplier"):
		stats.berserk_speed_multiplier = data["berserk_speed_multiplier"]
	if data.has("berserk_damage_multiplier"):
		stats.berserk_damage_multiplier = data["berserk_damage_multiplier"]
	if data.has("berserk_attack_speed_multiplier"):
		stats.berserk_attack_speed_multiplier = data["berserk_attack_speed_multiplier"]
	if data.has("command_cooldown"):
		stats.command_cooldown = data["command_cooldown"]
	if data.has("buff_range"):
		stats.buff_range = data["buff_range"]
	if data.has("dodge_chance"):
		stats.dodge_chance = data["dodge_chance"]
	if data.has("min_grenade_distance"):
		stats.min_grenade_distance = data["min_grenade_distance"]
	if data.has("max_grenade_distance"):
		stats.max_grenade_distance = data["max_grenade_distance"]
	if data.has("preferred_grenade_distance"):
		stats.preferred_grenade_distance = data["preferred_grenade_distance"]
	
	return stats

static func get_available_types() -> Array[String]:
	var types: Array[String] = []
	for key in stats_data.keys():
		types.append(key)
	return types

static func get_stats_for_type(enemy_type: String) -> Dictionary:
	return stats_data.get(enemy_type, stats_data["basic"]).duplicate()

static func create_random_enemy(position: Vector3 = Vector3.ZERO) -> BaseEnemy:
	var types = get_available_types()
	var random_type = types[randi() % types.size()]
	return create_enemy(random_type, position)

static func create_passive_enemy(position: Vector3 = Vector3.ZERO) -> BaseEnemy:
	var enemy = BasicEnemy.new()
	enemy.enemy_type = "basic"
	enemy.global_position = position
	
	var stats = EnemyStats.new()
	stats.max_health = 100
	stats.damage = 0
	stats.speed = 0.0
	stats.attack_range = 0.0
	stats.attack_cooldown = 0.0
	stats.vision_range = 0.0
	stats.vision_angle = 0.0
	stats.experience_value = 0
	
	stats.is_passive = true
	stats.fight_or_flight_enabled = false
	stats.fight_chance = 0.0
	stats.flee_threshold = 0.0
	stats.spawn_position = position
	
	enemy.stats_resource = stats
	
	return enemy

static func create_passive_sniper(position: Vector3 = Vector3.ZERO) -> BaseEnemy:
	var enemy = SniperEnemy.new()
	enemy.enemy_type = "sniper"
	enemy.global_position = position
	
	var stats = load_stats_for_type("sniper")
	stats.is_passive = true
	stats.fight_chance = 0.0
	stats.flee_threshold = 0.0
	stats.damage = 0
	stats.speed = 0.0
	stats.attack_range = 0.0
	stats.experience_value = 0
	stats.spawn_position = position
	
	enemy.stats_resource = stats
	
	return enemy

static func create_npc(position: Vector3 = Vector3.ZERO) -> BaseEnemy:
	var npc = NPCInofensivo.new()
	npc.global_position = position
	
	var stats = EnemyStats.new()
	stats.max_health = 100
	stats.damage = 0
	stats.speed = 0.0
	stats.attack_range = 0.0
	stats.attack_cooldown = 0.0
	stats.vision_range = 0.0
	stats.vision_angle = 0.0
	stats.experience_value = 0
	stats.is_passive = true
	stats.fight_or_flight_enabled = false
	
	npc.stats_resource = stats
	
	return npc

static func create_wave_enemy(wave_number: int, position: Vector3 = Vector3.ZERO) -> BaseEnemy:
	var enemy_type = "basic"
	
	if wave_number <= 3:
		var random = randf()
		if random < 0.6:
			enemy_type = "basic"
		elif random < 0.8:
			enemy_type = "stalker"
		elif random < 0.9:
			enemy_type = "rusher"
		else:
			enemy_type = "sniper"
	elif wave_number <= 7:
		var random = randf()
		if random < 0.3:
			enemy_type = "basic"
		elif random < 0.45:
			enemy_type = "stalker"
		elif random < 0.6:
			enemy_type = "sniper"
		elif random < 0.7:
			enemy_type = "medic"
		elif random < 0.8:
			enemy_type = "rusher"
		elif random < 0.9:
			enemy_type = "grenadier"
		else:
			enemy_type = "tank"
	else:
		var random = randf()
		if random < 0.2:
			enemy_type = "tank"
		elif random < 0.35:
			enemy_type = "technician"
		elif random < 0.5:
			enemy_type = "berserker"
		elif random < 0.65:
			enemy_type = "commander"
		elif random < 0.8:
			enemy_type = "grenadier"
		else:
			enemy_type = "sniper"
	
	var enemy = create_enemy(enemy_type, position)
	
	if enemy and wave_number > 5:
		var multiplier = 1.0 + (wave_number - 5) * 0.1
		enemy.enemy_stats.max_health = int(enemy.enemy_stats.max_health * multiplier)
		enemy.enemy_stats.damage = int(enemy.enemy_stats.damage * multiplier)
	
	return enemy
