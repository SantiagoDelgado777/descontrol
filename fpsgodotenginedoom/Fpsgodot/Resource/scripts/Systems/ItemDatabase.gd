extends Node

const EMPTY_SLOT = {"name": "Vacío", "description": "Slot vacío", "icon": "⚫", "type": "empty", "value": 0, "damage": 0, "empty": true}

enum WeaponActionType {
	MANUAL,
	SEMI_AUTO,
	AUTO
}

const WEAPON_AMMO_CONFIG = {
	3: {
		"ammo_type_id": 3,
		"max_reserve": 180,
		"pickup_amount": 12,
		"reserve_start": 60
	},
	4: {
		"ammo_type_id": 4,
		"max_reserve": 60,
		"pickup_amount": 6,
		"reserve_start": 24
	},
	5: {
		"ammo_type_id": 5,
		"max_reserve": 300,
		"pickup_amount": 30,
		"reserve_start": 90
	},
	7: {
		"ammo_type_id": 7,
		"max_reserve": 6,
		"pickup_amount": 2,
		"reserve_start": 2
	},
	8: {
		"ammo_type_id": 8,
		"max_reserve": 12,
		"pickup_amount": 4,
		"reserve_start": 4
	},
	9: {
		"ammo_type_id": 9,
		"max_reserve": 12,
		"pickup_amount": 2,
		"reserve_start": 4
	},
	10: {
		"ammo_type_id": 10,
		"max_reserve": 30,
		"pickup_amount": 5,
		"reserve_start": 15
	},
	11: {
		"ammo_type_id": 11,
		"max_reserve": 20,
		"pickup_amount": 5,
		"reserve_start": 10
	},
	12: {
		"ammo_type_id": 12,
		"max_reserve": 12,
		"pickup_amount": 2,
		"reserve_start": 6
	},
	20: {
		"ammo_type_id": 20,
		"max_reserve": 200,
		"pickup_amount": 30,
		"reserve_start": 90
	},
	6: {
		"ammo_type_id": -1,
		"max_reserve": 0,
		"pickup_amount": 0,
		"reserve_start": 0
	}
}

const ITEM_DATA = {
	0: {
		"name": "Poción de Vida", 
		"description": "Restaura 50 HP", 
		"icon": "🩸", 
		"texture": "res://Resource/assets/Sprites/Items/health_potion.png", 
		"type": "consumable", 
		"value": 50,
		"heal_amount": 50,
		"color": Color(1, 0.2, 0.2),
		"stackable": true,
		"max_stack": 10
	},
	
	1: {
		"name": "Poción de Escudo", 
		"description": "Restaura 25 de escudo", 
		"icon": "🛡️", 
		"texture": "res://Resource/assets/Sprites/Items/shield_potion.png", 
		"type": "consumable", 
		"value": 25,
		"shield_amount": 25,
		"color": Color(0.2, 0.5, 1),
		"stackable": true,
		"max_stack": 10
	},
	
	2: {
		"name": "Paquete de Munición", 
		"description": "30 balas para armas", 
		"icon": "🎯", 
		"texture": "res://Resource/assets/Sprites/Items/ammo_pack.png", 
		"type": "consumable", 
		"value": 30,
		"ammo_amount": 30,
		"color": Color(1, 0.8, 0.2),
		"stackable": true,
		"max_stack": 20
	},
	
	3: {
		"name": "Pistola", 
		"description": "Arma semiautomática - Daño: 15, Cadencia media", 
		"icon": "🔫", 
		"texture": "res://Resource/assets/Sprites/Items/pistol.png", 
		"animation_base": "pistol", 
		"type": "weapon", 
		"value": 15, 
		"damage": 3, 
		"weapon_type": 3, 
		"ammo_type_id": 3,
		"action_type": WeaponActionType.SEMI_AUTO,
		"fire_rate": 0.1, 
		"max_ammo": 12, 
		"reload_time": 0.5,
		"color": Color(0.8, 0.8, 0.8),
		"reserve_multiplier": 5,
		"weapon_category": "pistol",
		"accuracy": 0.95,
		"range": 50.0,
		"bullet_speed": 100.0,
		"can_crit": true,
		"crit_multiplier": 2.0
	},
	
	4: {
		"name": "Escopeta", 
		"description": "Acción de bombeo - 8 perdigones con penetración", 
		"icon": "💥", 
		"texture": "res://Resource/assets/Sprites/Items/shotgun.png",
		"animation_base": "shotgun",
		"type": "weapon", 
		"value": 40,
		"damage": 300,
		"weapon_type": 4,
		"ammo_type_id": 4,
		"action_type": WeaponActionType.MANUAL,
		"fire_rate": 1.0, 
		"max_ammo": 6,
		"reload_time": 0.5,
		"manual_action_time": 0.4,
		"color": Color(1.0, 0.5, 0.0),
		"reserve_multiplier": 4,
		"weapon_category": "shotgun",
		"accuracy": 0.7,
		"range": 50.0,
		"can_crit": false,
		"pellets": 8,
		"spread": 0.3,
		"range_multiplier": 2.5,
		"penetration": 1
	},
	
	5: {
		"name": "Subfusil", 
		"description": "Automático - Cadencia rápida - Daño: 25", 
		"icon": "🔹", 
		"texture": "res://Resource/assets/Sprites/Items/rifle.png", 
		"animation_base": "smg", 
		"type": "weapon", 
		"value": 25, 
		"damage": 5, 
		"weapon_type": 5,
		"ammo_type_id": 5,
		"action_type": WeaponActionType.AUTO,
		"fire_rate": 0.1, 
		"max_ammo": 30, 
		"reload_time": 2.0,
		"color": Color(0.0, 0.7, 1.0),
		"reserve_multiplier": 6,
		"weapon_category": "smg",
		"accuracy": 0.85,
		"range": 40.0,
		"can_crit": true,
		"crit_multiplier": 1.8
	},
	
	6: {
		"name": "Manos", 
		"description": "Combate cuerpo a cuerpo - Sistema de combo Doom-style", 
		"icon": "👊", 
		"texture": "res://Resource/assets/Sprites/Items/fists.png", 
		"animation_base": "fists", 
		"type": "weapon", 
		"value": 10, 
		"damage": 1, 
		"weapon_type": 6,
		"ammo_type_id": -1,
		"action_type": WeaponActionType.MANUAL,
		"fire_rate": 0.6, 
		"max_ammo": 0, 
		"reload_time": 0.0, 
		"is_melee": true,
		"combo_system": true,
		"left_attack_damage": 12,
		"right_attack_damage": 15,
		"kick_damage": 20,
		"uppercut_damage": 25,
		"combo_multiplier": 1.5,
		"color": Color(0.9, 0.7, 0.3),
		"weapon_category": "melee",
		"combo_window": 1.5,
		"combo_max": 5,
		"special_moves": ["head_smash", "body_slam"]
	},
	
	7: {
		"name": "🌀 Portal Gun", 
		"description": "Crea portales de teletransporte - 2 disparos: entrada y salida", 
		"icon": "🌀", 
		"texture": "res://Resource/assets/Sprites/Items/portal_gun.png", 
		"animation_base": "portal", 
		"type": "weapon", 
		"value": 0,
		"damage": 0, 
		"weapon_type": 7,
		"ammo_type_id": 7,
		"action_type": WeaponActionType.SEMI_AUTO,
		"fire_rate": 0.5, 
		"max_ammo": 2,
		"reload_time": 0.0,
		"portal_mode": true,
		"is_special": true,
		"color": Color(0.5, 0.0, 1.0),
		"weapon_category": "special",
		"reserve_multiplier": 0,
		"portal_colors": {
			"entrance": Color(0, 0.8, 1),
			"exit": Color(1, 0.5, 0)
		},
		"portal_lifetime": 60.0,
		"max_portals": 2
	},
	
	8: {
		"name": "🎲 Generador de Armas", 
		"description": "Dispara para generar armas aleatorias en el suelo", 
		"icon": "🎲", 
		"texture": "res://Resource/assets/Sprites/Items/weapon_spawner.png", 
		"animation_base": "spawner", 
		"type": "weapon", 
		"value": 0, 
		"damage": 0, 
		"weapon_type": 8,
		"ammo_type_id": 8,
		"action_type": WeaponActionType.SEMI_AUTO,
		"fire_rate": 0.8, 
		"max_ammo": 4,
		"reload_time": 2.0,
		"is_spawner": true,
		"is_special": true,
		"color": Color(1, 1, 0),
		"weapon_category": "special",
		"reserve_multiplier": 3,
		"spawner_data": {
			"spawnable_weapons": [3, 4, 5],
			"spawn_force": 5.0,
			"spawn_angle_variation": 45.0,
			"pickup_lifetime": 45.0,
			"spawn_height_offset": 0.5,
			"spawn_chance_rare": 0.15,
			"spawn_chance_legendary": 0.05,
			"spawn_effect": "explosion",
			"spawn_sound": "spawner_fire"
		}
	},
	
	9: {
		"name": "Lanzacohetes", 
		"description": "Daño explosivo en área - Acción manual - Daño: 100", 
		"icon": "🚀", 
		"texture": "res://Resource/assets/Sprites/Items/rocket_launcher.png", 
		"animation_base": "rocket", 
		"type": "weapon", 
		"value": 100, 
		"damage": 10, 
		"weapon_type": 9,
		"ammo_type_id": 9,
		"action_type": WeaponActionType.MANUAL,
		"fire_rate": 1.5, 
		"max_ammo": 4, 
		"reload_time": 3.0,
		"manual_action_time": 0.8,
		"color": Color(1, 0.2, 0.2),
		"reserve_multiplier": 3,
		"weapon_category": "heavy",
		"explosion_radius": 5.0,
		"splash_damage": 50,
		"projectile_speed": 40.0,
		"can_damage_self": true
	},
	
	10: {
		"name": "Rifle de Francotirador", 
		"description": "Precisión letal - Acción de cerrojo - Daño: 150", 
		"icon": "🔭", 
		"texture": "res://Resource/assets/Sprites/Items/sniper.png", 
		"animation_base": "sniper", 
		"type": "weapon", 
		"value": 150, 
		"damage": 150, 
		"weapon_type": 10,
		"ammo_type_id": 10,
		"action_type": WeaponActionType.MANUAL,
		"fire_rate": 2.0, 
		"max_ammo": 5, 
		"reload_time": 3.5,
		"manual_action_time": 0.6,
		"color": Color(0.4, 0.4, 0.4),
		"reserve_multiplier": 2,
		"weapon_category": "precision",
		"accuracy": 0.99,
		"range": 100.0,
		"zoom_level": 2.0,
		"penetration": true,
		"penetration_power": 3
	},
	
	11: {
		"name": "💣 Lanzagranadas", 
		"description": "Lanza granadas explosivas - Acción manual", 
		"icon": "💣", 
		"texture": "res://Resource/assets/Sprites/Items/grenade_launcher.png", 
		"animation_base": "grenade_launcher", 
		"type": "weapon", 
		"value": 150, 
		"damage": 30,
		"weapon_type": 11,
		"ammo_type_id": 11,
		"action_type": WeaponActionType.MANUAL,
		"fire_rate": 5.0,
		"max_ammo": 5,
		"reload_time": 5.0,
		"manual_action_time": 0.1,
		"color": Color(0.8, 0.3, 0.1),
		"reserve_multiplier": 3,
		"weapon_category": "heavy",
		"explosion_radius": 6.0,
		"splash_damage": 50,
		"projectile_speed": 25.0,
		"can_damage_self": true
	},
	
	12: {
		"name": "Lanza Torretas",
		"description": "Coloca torretas automáticas que atacan a los enemigos",
		"icon": "🏗️",
		"texture": "res://Resource/assets/Sprites/Items/turret_launcher.png",
		"animation_base": "turret_launcher",
		"type": "weapon",
		"value": 200,
		"damage": 0,
		"weapon_type": 12,
		"ammo_type_id": 12,
		"action_type": WeaponActionType.MANUAL,
		"fire_rate": 0.5,
		"max_ammo": 6,
		"reload_time": 2.0,
		"manual_action_time": 0.3,
		"color": Color(0.3, 0.6, 1.0),
		"reserve_multiplier": 2,
		"weapon_category": "special",
		"is_turret_launcher": true,
		"turret_config": {
			"health": 80,
			"damage": 20,
			"fire_rate": 1.2,
			"range": 18.0,
			"max_turrets": 6,
			"placement_radius": 2.5
		}
	},
	
	20: {
		"name": "Vampire Rifle",
		"description": "Rifle automático que drena la vida de los enemigos - Daño: 25",
		"type": "weapon",
		"weapon_type": 20,
		"ammo_type_id": 20,
		"damage": 25,
		"max_ammo": 30,
		"fire_rate": 0.2,
		"reload_time": 2.0,
		"animation_base": "rifle",
		"action_type": WeaponActionType.AUTO,
		"icon": "🧛",
		"color": Color(0.8, 0.2, 0.8),
		"weapon_category": "rifle",
		"accuracy": 0.88,
		"range": 45.0,
		"can_crit": true,
		"crit_multiplier": 1.5,
		"healing_effects": [
			{
				"type": "lifesteal",
				"percentage": 0.3,
				"permanent": true,
				"trigger": "on_hit",
				"name": "Robo de Vida 30%"
			},
			{
				"type": "stacking",
				"initial": 30,
				"tick": 5,
				"interval": 1.0,
				"max_stacks": 5,
				"trigger": "on_kill",
				"name": "Sed de Sangre"
			},
			{
				"type": "over_time",
				"amount_per_sec": 10,
				"duration": 5.0,
				"trigger": "on_reload",
				"name": "Regeneración de Combate"
			}
		]
	},
	
	100: {
		"name": "Kit de Cargador Extendido", 
		"description": "Aumenta la capacidad de munición del arma en un 25%", 
		"icon": "📦", 
		"texture": "res://Resource/assets/Sprites/Items/magazine_upgrade.png", 
		"type": "weapon_upgrade", 
		"upgrade_type": 0,
		"value": 0,
		"ammo_multiplier": 1.25,
		"color": Color(0.6, 0.6, 0.6),
		"rarity": "common"
	},
	
	105: {
		"name": "Cañón Reforzado", 
		"description": "Aumenta el daño en un 20%", 
		"icon": "⚡", 
		"texture": "res://Resource/assets/Sprites/Items/barrel_upgrade.png", 
		"type": "weapon_upgrade", 
		"upgrade_type": 5,
		"value": 0,
		"damage_multiplier": 1.2,
		"color": Color(1, 0.5, 0),
		"rarity": "rare"
	},
	
	106: {
		"name": "Sistema de Recarga Rápida", 
		"description": "Reduce el tiempo de recarga en un 25%", 
		"icon": "⚡", 
		"texture": "res://Resource/assets/Sprites/Items/reload_upgrade.png", 
		"type": "weapon_upgrade", 
		"upgrade_type": 6,
		"value": 0,
		"reload_multiplier": 0.75,
		"color": Color(0.8, 0.8, 0),
		"rarity": "rare"
	}
}

func get_item_data(item_id: int) -> Dictionary:
	if item_id == -1:
		return EMPTY_SLOT.duplicate()
	
	var data = ITEM_DATA.get(item_id)
	if data == null:
		printerr("❌ ItemDatabase: ID de item inválido: ", item_id)
		return {
			"name": "Item Inválido",
			"description": "ID: " + str(item_id),
			"icon": "❌",
			"type": "error",
			"value": 0,
			"empty": true
		}
	return data.duplicate()

func is_valid_item(item_id: int) -> bool:
	if item_id == -1:
		return true
	return item_id in ITEM_DATA

func get_item_name(item_id: int) -> String:
	if item_id == -1:
		return "Vacío"
	var data = ITEM_DATA.get(item_id, {})
	return data.get("name", "Item Desconocido")

func get_item_description(item_id: int) -> String:
	if item_id == -1:
		return ""
	var data = ITEM_DATA.get(item_id, {})
	return data.get("description", "")

func get_item_icon(item_id: int) -> String:
	if item_id == -1:
		return "⚫"
	var data = ITEM_DATA.get(item_id, {})
	return data.get("icon", "❓")

func get_item_type(item_id: int) -> String:
	if item_id == -1:
		return "empty"
	var data = ITEM_DATA.get(item_id, {})
	return data.get("type", "unknown")

func get_item_value(item_id: int) -> int:
	if item_id == -1:
		return 0
	var data = ITEM_DATA.get(item_id, {})
	return data.get("value", 0)

func get_item_texture_path(item_id: int) -> String:
	if item_id == -1:
		return ""
	var data = ITEM_DATA.get(item_id, {})
	return data.get("texture", "")

func is_weapon(item_id: int) -> bool:
	return get_item_type(item_id) == "weapon"

func is_consumable(item_id: int) -> bool:
	return get_item_type(item_id) == "consumable"

func is_weapon_upgrade(item_id: int) -> bool:
	return get_item_type(item_id) == "weapon_upgrade"

func is_stackable(item_id: int) -> bool:
	if item_id == -1:
		return false
	var data = ITEM_DATA.get(item_id, {})
	return data.get("stackable", false)

func get_max_stack(item_id: int) -> int:
	if item_id == -1:
		return 1
	var data = ITEM_DATA.get(item_id, {})
	return data.get("max_stack", 1)

func get_weapon_action_type(item_id: int) -> int:
	if not is_weapon(item_id):
		return -1
	var data = ITEM_DATA.get(item_id, {})
	return data.get("action_type", WeaponActionType.SEMI_AUTO)

func is_weapon_manual(item_id: int) -> bool:
	return get_weapon_action_type(item_id) == WeaponActionType.MANUAL

func is_weapon_semi_auto(item_id: int) -> bool:
	return get_weapon_action_type(item_id) == WeaponActionType.SEMI_AUTO

func is_weapon_auto(item_id: int) -> bool:
	return get_weapon_action_type(item_id) == WeaponActionType.AUTO

func get_weapon_manual_action_time(item_id: int) -> float:
	if not is_weapon(item_id):
		return 0.0
	var data = ITEM_DATA.get(item_id, {})
	return data.get("manual_action_time", 0.5)

func get_weapon_animation_base(item_id: int) -> String:
	if not is_weapon(item_id):
		return ""
	var data = ITEM_DATA.get(item_id, {})
	return data.get("animation_base", "")

func get_weapon_damage(item_id: int) -> int:
	if not is_weapon(item_id):
		return 0
	var data = ITEM_DATA.get(item_id, {})
	return data.get("damage", 0)

func get_weapon_fire_rate(item_id: int) -> float:
	if not is_weapon(item_id):
		return 0.0
	var data = ITEM_DATA.get(item_id, {})
	return data.get("fire_rate", 0.3)

func get_weapon_max_ammo(item_id: int) -> int:
	if not is_weapon(item_id):
		return 0
	var data = ITEM_DATA.get(item_id, {})
	return data.get("max_ammo", 0)

func get_weapon_reload_time(item_id: int) -> float:
	if not is_weapon(item_id):
		return 0.0
	var data = ITEM_DATA.get(item_id, {})
	return data.get("reload_time", 2.0)

func find_item_id_by_name(item_name: String) -> int:
	for item_id in ITEM_DATA:
		if ITEM_DATA[item_id].get("name") == item_name:
			return item_id
	return -1

func find_items_by_type(item_type: String) -> Array:
	var result = []
	for item_id in ITEM_DATA:
		if ITEM_DATA[item_id].get("type") == item_type:
			result.append(item_id)
	return result

func get_all_weapon_ids() -> Array:
	return find_items_by_type("weapon")

func get_all_consumable_ids() -> Array:
	return find_items_by_type("consumable")

func get_weapon_ammo_config(weapon_id: int) -> Dictionary:
	return WEAPON_AMMO_CONFIG.get(weapon_id, {
		"ammo_type_id": -1,
		"max_reserve": 0,
		"pickup_amount": 0,
		"reserve_start": 0
	})
func get_ammo_type_id_for_weapon(weapon_id: int) -> int:
	return WEAPON_AMMO_CONFIG.get(weapon_id, {}).get("ammo_type_id", -1)

func get_max_reserve_for_weapon(weapon_id: int) -> int:
	return WEAPON_AMMO_CONFIG.get(weapon_id, {}).get("max_reserve", 0)

func get_pickup_amount_for_weapon(weapon_id: int) -> int:
	return WEAPON_AMMO_CONFIG.get(weapon_id, {}).get("pickup_amount", 10)

func get_reserve_start_for_weapon(weapon_id: int) -> int:
	return WEAPON_AMMO_CONFIG.get(weapon_id, {}).get("reserve_start", 0)
