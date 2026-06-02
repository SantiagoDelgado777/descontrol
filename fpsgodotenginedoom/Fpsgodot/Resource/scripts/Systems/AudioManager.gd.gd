extends Node


const SOUNDS = {
	"shoot": "res://Resource/assets/Sounds/Weapons/pistol_shot.mp3",
	"reload": "res://Resource/assets/Sounds/Weapons/pistol_reload.ogg", 
	"weapon_switch": "res://Resource/assets/Sounds/Weapons/weapon_switch.ogg",
	"empty": "res://Resource/assets/Sounds/Weapons/empty_click.wav",
	"pistol_shoot": "res://Resource/assets/Sounds/Weapons/pistol_shot.mp3",
	"pistol_reload": "res://Resource/assets/Sounds/Weapons/pistol_reload.ogg",
	"pistol_empty": "res://Resource/assets/Sounds/Weapons/empty_click.wav",
	"shotgun_shoot": "res://Resource/assets/Sounds/Weapons/shotgun_shot.mp3",
	"shotgun_reload": "res://Resource/assets/Sounds/Weapons/shotgun_reload.mp3",
	"shotgun_pump": "res://Resource/assets/Sounds/Weapons/shotgun_pump.wav",
	"shotgun_empty": "res://Resource/assets/Sounds/Weapons/empty_click.wav",
	"smg_shoot": "res://Resource/assets/Sounds/Weapons/smg_shot.wav",
	"smg_reload": "res://Resource/assets/Sounds/Weapons/smg_reload.ogg",
	"smg_empty": "res://Resource/assets/Sounds/Weapons/empty_click.wav",
	"jab_1": "res://Resource/assets/Sounds/Melee/Jab/jab_1.wav",
	"jab_2": "res://Resource/assets/Sounds/Melee/Jab/jab_2.wav",
	"jab_3": "res://Resource/assets/Sounds/Melee/Jab/jab_3.wav",
	"jab_4": "res://Resource/assets/Sounds/Melee/Jab/jab_4.wav",
	"hook_1": "res://Resource/assets/Sounds/Melee/Hook/hook_1.wav",
	"hook_2": "res://Resource/assets/Sounds/Melee/Hook/hook_2.wav",
	"hook_3": "res://Resource/assets/Sounds/Melee/Hook/hook_3.wav",
	"hook_4": "res://Resource/assets/Sounds/Melee/Hook/hook_4.wav",
	"uppercut_1": "res://Resource/assets/Sounds/Melee/Uppercut/uppercut_1.wav",
	"uppercut_2": "res://Resource/assets/Sounds/Melee/Uppercut/uppercut_2.wav",
	"uppercut_3": "res://Resource/assets/Sounds/Melee/Uppercut/uppercut_3.wav",
	"uppercut_4": "res://Resource/assets/Sounds/Melee/Uppercut/uppercut_4.wav",
	"backhand_1": "res://Resource/assets/Sounds/Melee/Backhand/backhand_1.wav",
	"backhand_2": "res://Resource/assets/Sounds/Melee/Backhand/backhand_2.wav",
	"backhand_3": "res://Resource/assets/Sounds/Melee/Backhand/backhand_3.wav",
	"backhand_4": "res://Resource/assets/Sounds/Melee/Backhand/backhand_4.wav",
	"charged_1": "res://Resource/assets/Sounds/Melee/Charged/charged_1.wav",
	"charged_2": "res://Resource/assets/Sounds/Melee/Charged/charged_2.wav",
	"charged_3": "res://Resource/assets/Sounds/Melee/Charged/charged_3.wav",
	"charged_4": "res://Resource/assets/Sounds/Melee/Charged/charged_4.wav",
	"kick_1": "res://Resource/assets/Sounds/Kicks/kick_1.wav",
	"kick_2": "res://Resource/assets/Sounds/Kicks/kick_2.wav",
	"kick_3": "res://Resource/assets/Sounds/Kicks/kick_3.wav",
	"kick_4": "res://Resource/assets/Sounds/Kicks/kick_4.wav",
	"slide_kick_1": "res://Resource/assets/Sounds/Kicks/slide_kick_1.wav",
	"slide_kick_2": "res://Resource/assets/Sounds/Kicks/slide_kick_2.wav",
	"slide_kick_3": "res://Resource/assets/Sounds/Kicks/slide_kick_3.wav",
	"slide_kick_4": "res://Resource/assets/Sounds/Kicks/slide_kick_4.wav",
	"air_kick_1": "res://Resource/assets/Sounds/Kicks/air_kick_1.wav",
	"air_kick_2": "res://Resource/assets/Sounds/Kicks/air_kick_2.wav",
	"air_kick_3": "res://Resource/assets/Sounds/Kicks/air_kick_3.wav",
	"air_kick_4": "res://Resource/assets/Sounds/Kicks/air_kick_4.wav",
	"air_kick_down_1": "res://Resource/assets/Sounds/Kicks/air_kick_down_1.wav",
	"air_kick_down_2": "res://Resource/assets/Sounds/Kicks/air_kick_down_2.wav",
	"air_kick_down_3": "res://Resource/assets/Sounds/Kicks/air_kick_down_3.wav",
	"air_kick_down_4": "res://Resource/assets/Sounds/Kicks/air_kick_down_4.wav",
	"melee_finisher": "res://Resource/assets/Sounds/Melee/finisher.wav",
	"portal_shoot": "res://Resource/assets/Sounds/Portal/portal_place.wav",
	"portal_teleport": "res://Resource/assets/Sounds/Portal/teleport.wav",
	"spawner_shoot": "res://Resource/assets/Sounds/Weapons/spawner_fire.wav",
	"spawner_reload": "res://Resource/assets/Sounds/Weapons/reload.wav",
	"rocket_shoot": "res://Resource/assets/Sounds/Weapons/rocket_launch.wav",
	"rocket_reload": "res://Resource/assets/Sounds/Weapons/rocket_reload.ogg",
	"sniper_shoot": "res://Resource/assets/Sounds/Weapons/rifle_shot.wav",
	"sniper_reload": "res://Resource/assets/Sounds/Weapons/rifle_reload.ogg",
	"sniper_bolt": "res://Resource/assets/Sounds/Weapons/bolt_action.wav",
	"grenade_shoot": "res://Resource/assets/Sounds/Weapons/grenade_launch.wav",
	"grenade_explosion": "res://Resource/assets/Sounds/Impacts/explosion.wav",
	"turret_shoot": "res://Resource/assets/Sounds/Weapons/turret_place.wav",
	"turret_place": "res://Resource/assets/Sounds/Portal/portal_place.wav",
	"vampire_shoot": "res://Resource/assets/Sounds/Weapons/rifle_shot.wav",
	"vampire_reload": "res://Resource/assets/Sounds/Weapons/rifle_reload.ogg",
	"vampire_lifesteal": "res://Resource/assets/Sounds/Player/hit_sounds.wav",
	"consumable_health": "res://Resource/assets/Sounds/Pickup/health_pickup.wav",
	"consumable_shield": "res://Resource/assets/Sounds/Pickup/shield_pickup.wav",
	"consumable_ammo": "res://Resource/assets/Sounds/Pickup/ammo_pickup.wav",
	"consumable_error": "res://Resource/assets/Sounds/UI/error.wav",
	"upgrade_apply": "res://Resource/assets/Sounds/UI/upgrade.wav",
	"upgrade_magazine": "res://Resource/assets/Sounds/UI/magazine_upgrade.wav",
	"upgrade_barrel": "res://Resource/assets/Sounds/UI/barrel_upgrade.wav",
	"upgrade_reload": "res://Resource/assets/Sounds/UI/reload_upgrade.wav",
	"sprint_step": "res://Resource/assets/Sounds/Player/footstep_run.ogg",
	"crouch_step": "res://Resource/assets/Sounds/Player/footstep_crouch.ogg",
	"jump": "res://Resource/assets/Sounds/Player/jump.wav",
	"land": "res://Resource/assets/Sounds/Player/land.ogg",
	"player_hit": "res://Resource/assets/Sounds/Player/hit_sounds.wav",
	"player_death": "res://Resource/assets/Sounds/Player/death.wav",
	"dash": "res://Resource/assets/Sounds/Player/Voice/dash_1.wav",
	"dash_end": "res://Resource/assets/Sounds/Player/Voice/dash_1.wav",
	"bullet_impact": "res://Resource/assets/Sounds/Impacts/bullet_impact.wav",
	"bullet_impact_enemy": "res://Resource/assets/Sounds/Impacts/hitenemy.wav",
	"explosion": "res://Resource/assets/Sounds/Impacts/explosion.wav",
	"level_up": "res://Resource/assets/Sounds/Impacts/bullet_impact_enemy.ogg",
	"error": "res://Resource/assets/Sounds/UI/error.wav",
	"combo_lost": "res://Resource/assets/Sounds/UI/combo_lost.wav",
	"crouch_down": "res://Resource/assets/Sounds/Player/crouch_down.wav",
	"crouch_up": "res://Resource/assets/Sounds/Player/crouch_up.wav",
	"step_up": "res://Resource/assets/Sounds/Player/step_up.wav",
	"item_pickup": "res://Resource/assets/Sounds/Pickup/item_pickup.wav",
	"item_hum": "res://Resource/assets/Sounds/Pickup/item_hum.ogg",
	"item_glow": "res://Resource/assets/Sounds/Pickup/item_glow.ogg",
	"item_ambient": "res://Resource/assets/Sounds/Pickup/item_ambient.ogg",
	"ammo_pistol": "res://Resource/assets/Sounds/Pickup/ammo_pickup.wav",
	"ammo_shotgun": "res://Resource/assets/Sounds/Pickup/ammo_pickup.wav",
	"ammo_smg": "res://Resource/assets/Sounds/Pickup/ammo_pickup.wav",
	"ammo_sniper": "res://Resource/assets/Sounds/Pickup/ammo_pickup.wav",
	"ammo_grenade": "res://Resource/assets/Sounds/Pickup/ammo_pickup.wav",
	"ammo_turret": "res://Resource/assets/Sounds/UI/upgrade.wav",
	"ammo_generic": "res://Resource/assets/Sounds/Pickup/item_pickup.wav",
	"medic_cast": "res://Resource/assets/Sounds/Medic/heal_cast.mp3",
	"medic_heal": "res://Resource/assets/Sounds/Medic/heal_success.mp3",
	"medic_healed": "res://Resource/assets/Sounds/Medic/received_heal.mp3",
	"melee_hit": "res://Resource/assets/Sounds/Melee/punch_impact.wav",
	"melee_hit_1": "res://Resource/assets/Sounds/Melee/punch_impact.wav",
	"melee_hit_2": "res://Resource/assets/Sounds/Melee/punch_impact.wav",
	"melee_hit_3": "res://Resource/assets/Sounds/Melee/punch_impact.wav",
	"melee_hit_4": "res://Resource/assets/Sounds/Melee/punch_impact.wav",
	
	"melee_attack": "res://Resource/assets/Sounds/Weapons/empty_click.ogg",
	"melee_attack_1": "res://Resource/assets/Sounds/Player/Voice/dash_1.wav",
	"melee_attack_2": "res://Resource/assets/Sounds/Player/Voice/dash_1.wav",
	"melee_attack_3": "res://Resource/assets/Sounds/Player/Voice/dash_1.wav",
	"melee_attack_4": "res://Resource/assets/Sounds/Player/Voice/dash_1.wav",
	"kick_impact_1": "res://Resource/assets/Sounds/Melee/punch_impact.wav",
	"kick_impact_2": "res://Resource/assets/Sounds/Melee/punch_impact.wav",
	"kick_impact_3": "res://Resource/assets/Sounds/Melee/punch_impact.wav",
	"kick_impact_4": "res://Resource/assets/Sounds/Melee/punch_impact.wav",
		# ===== VOICE LINES DEL JUGADOR =====
	"player_voice_kill_1": "res://Resource/assets/Sounds/Player/Voice/kill_1.wav",
	"player_voice_kill_2": "res://Resource/assets/Sounds/Player/Voice/kill_2.wav",
	"player_voice_kill_3": "res://Resource/assets/Sounds/Player/Voice/kill_3.wav",
	
	"player_voice_hurt_1": "res://Resource/assets/Sounds/Player/Voice/hurt_1.wav",
	"player_voice_hurt_2": "res://Resource/assets/Sounds/Player/Voice/hurt_2.wav",
	"player_voice_hurt_3": "res://Resource/assets/Sounds/Player/Voice/hurt_3.wav",
	
	"player_voice_low_health_1": "res://Resource/assets/Sounds/Player/Voice/low_health_1.wav",
	
	"player_voice_heal_1": "res://Resource/assets/Sounds/Player/Voice/heal_1.wav",
	
	"player_voice_reload_1": "res://Resource/assets/Sounds/Player/Voice/reload_1.wav",
	"player_voice_reload_2": "res://Resource/assets/Sounds/Player/Voice/reload_2.wav",
	
	"player_voice_jump_1": "res://Resource/assets/Sounds/Player/Voice/jump_1.wav",
	"player_voice_jump_2": "res://Resource/assets/Sounds/Player/Voice/jump_2.wav",
	
	"player_voice_respawn_1": "res://Resource/assets/Sounds/Player/Voice/respawn_1.wav",
	
	"player_voice_level_up_1": "res://Resource/assets/Sounds/Player/Voice/level_up_1.wav",
	
	"player_voice_dash_1": "res://Resource/assets/Sounds/Player/Voice/dash_1.wav",
	"player_voice_land_1": "res://Resource/assets/Sounds/Player/Voice/land_1.wav",
	"player_voice_shop_buy_1": "res://Resource/assets/Sounds/Player/Voice/shop_buy_1.wav",
}


const WEAPON_SOUNDS = {
	3: {
		"shoot": {"sound": "pistol_shoot", "volume": -2.0, "pitch": 1.0},
		"reload": {"sound": "pistol_reload", "volume": 0.0, "pitch": 1.0},
		"empty": {"sound": "pistol_empty", "volume": -5.0, "pitch": 1.0},
	},
	4: {
		"shoot": {"sound": "shotgun_shoot", "volume": -1.0, "pitch": 0.9},
		"reload": {"sound": "shotgun_reload", "volume": 0.0, "pitch": 1.0},
		"empty": {"sound": "shotgun_empty", "volume": -5.0, "pitch": 1.0},
		"pump": {"sound": "shotgun_pump", "volume": -2.0, "pitch": 1.0},
	},
	5: {
		"shoot": {"sound": "smg_shoot", "volume": -3.0, "pitch": 1.1},
		"reload": {"sound": "smg_reload", "volume": 0.0, "pitch": 1.0},
		"empty": {"sound": "smg_empty", "volume": -5.0, "pitch": 1.0},
	},
	6: {
		"shoot": {"sound": "melee_attack", "volume": 0.0, "pitch": 1.0},
		"hit": {"sound": "melee_hit", "volume": -2.0, "pitch": 1.0},
		"heavy": {"sound": "melee_heavy", "volume": 0.0, "pitch": 0.9},
		"slash": {"sound": "melee_slash", "volume": -2.0, "pitch": 1.2},
		"kick": {"sound": "melee_kick", "volume": 0.0, "pitch": 1.0},
		"kick_heavy": {"sound": "melee_kick_heavy", "volume": 0.0, "pitch": 0.9},
		"air_kick": {"sound": "melee_air_kick", "volume": 0.0, "pitch": 1.0},
		"air_kick_whoosh": {"sound": "melee_air_kick_whoosh", "volume": -3.0, "pitch": 1.0},
		"air_kick_impact": {"sound": "melee_air_kick_impact", "volume": -2.0, "pitch": 1.0},
		"finisher": {"sound": "melee_finisher", "volume": 0.0, "pitch": 1.0},
	},
	7: {
		"shoot": {"sound": "portal_shoot", "volume": 0.0, "pitch": 1.0},
		"teleport": {"sound": "portal_teleport", "volume": 0.0, "pitch": 1.0},
	},
	8: {
		"shoot": {"sound": "spawner_shoot", "volume": 0.0, "pitch": 1.0},
		"reload": {"sound": "spawner_reload", "volume": 0.0, "pitch": 1.0},
	},
	9: {
		"shoot": {"sound": "rocket_shoot", "volume": 0.0, "pitch": 0.8},
		"reload": {"sound": "rocket_reload", "volume": 0.0, "pitch": 1.0},
		"empty": {"sound": "empty", "volume": -5.0, "pitch": 1.0},
	},
	10: {
		"shoot": {"sound": "sniper_shoot", "volume": -1.0, "pitch": 0.85},
		"reload": {"sound": "sniper_reload", "volume": 0.0, "pitch": 1.0},
		"empty": {"sound": "empty", "volume": -5.0, "pitch": 1.0},
		"bolt_action": {"sound": "sniper_bolt", "volume": -3.0, "pitch": 1.2},
	},
	11: {
		"shoot": {"sound": "grenade_shoot", "volume": 0.0, "pitch": 0.9},
		"reload": {"sound": "reload", "volume": 0.0, "pitch": 1.0},
		"explosion": {"sound": "grenade_explosion", "volume": 10.0, "pitch": 1.0},
	},
	12: {
		"shoot": {"sound": "turret_shoot", "volume": 0.0, "pitch": 1.0},
		"reload": {"sound": "reload", "volume": 0.0, "pitch": 1.0},
		"place": {"sound": "turret_place", "volume": -3.0, "pitch": 1.1},
	},
	20: {
		"shoot": {"sound": "vampire_shoot", "volume": -2.0, "pitch": 1.05},
		"reload": {"sound": "vampire_reload", "volume": 0.0, "pitch": 1.0},
		"empty": {"sound": "empty", "volume": -5.0, "pitch": 1.0},
		"lifesteal": {"sound": "vampire_lifesteal", "volume": -3.0, "pitch": 1.2},
	},
}

const CONSUMABLE_SOUNDS = {
	0: {"sound": "consumable_health", "volume": 0.0},
	1: {"sound": "consumable_shield", "volume": 0.0},
	2: {"sound": "consumable_ammo", "volume": 0.0},
}

const UPGRADE_SOUNDS = {
	0: {"sound": "upgrade_magazine", "volume": 0.0},
	5: {"sound": "upgrade_barrel", "volume": 0.0},
	6: {"sound": "upgrade_reload", "volume": 0.0},
}

const ATTACK_SOUND_CONFIG = {
	"jab": {"base": "jab", "variations": 4, "volume": -2.0, "type": "random"},
	"hook": {"base": "hook", "variations": 4, "volume": -1.0, "type": "random"},
	"uppercut": {"base": "uppercut", "variations": 4, "volume": 0.0, "type": "random"},
	"backhand": {"base": "backhand", "variations": 4, "volume": 0.0, "type": "random"},
	"charged_attack": {"base": "charged", "variations": 4, "volume": 2.0, "type": "sequential"},
	"kick": {"base": "kick", "variations": 4, "volume": -1.0, "type": "random"},
	"slide_kick": {"base": "slide_kick", "variations": 4, "volume": 0.0, "type": "random"},
	"air_kick": {"base": "air_kick", "variations": 4, "volume": -1.0, "type": "hybrid"},
	"air_kick_down": {"base": "air_kick_down", "variations": 4, "volume": 0.0, "type": "hybrid"},
}

var audio_players_2d: Array = []
var audio_players_3d: Array = []
var muted: bool = false
var sound_index_counter: Dictionary = {}

func _ready():
	for i in range(10):
		var player = AudioStreamPlayer.new()
		add_child(player)
		audio_players_2d.append(player)
	
	for i in range(15):
		var player = AudioStreamPlayer3D.new()
		player.max_distance = 30.0
		add_child(player)
		audio_players_3d.append(player)
	
	print("✅ AudioManager inicializado con ", audio_players_2d.size(), " reproductores 2D y ", audio_players_3d.size(), " reproductores 3D")

func play_sound(sound_name: String, volume: float = 0.0):
	if muted:
		return
	
	if not SOUNDS.has(sound_name):
		return
	
	var sound_path = SOUNDS[sound_name]
	if not ResourceLoader.exists(sound_path):
		return
	
	var stream = load(sound_path)
	if not stream:
		return
	
	for player in audio_players_2d:
		if not player.playing:
			player.stream = stream
			player.volume_db = volume
			player.pitch_scale = 1.0
			player.play()
			return
	
	var temp_player = AudioStreamPlayer.new()
	temp_player.stream = stream
	temp_player.volume_db = volume
	add_child(temp_player)
	temp_player.play()
	await temp_player.finished
	if is_instance_valid(temp_player):
		temp_player.queue_free()

func play_sound_3d(sound_name: String, position: Vector3, volume: float = 0.0, pitch: float = 1.0):
	if muted:
		return
	
	if not SOUNDS.has(sound_name):
		return
	
	var sound_path = SOUNDS[sound_name]
	if not ResourceLoader.exists(sound_path):
		return
	
	var stream = load(sound_path)
	if not stream:
		return
	
	for player in audio_players_3d:
		if not player.playing:
			player.stream = stream
			player.volume_db = volume
			player.pitch_scale = pitch
			player.global_position = position
			player.play()
			return
	
	var temp_player = AudioStreamPlayer3D.new()
	temp_player.stream = stream
	temp_player.volume_db = volume
	temp_player.pitch_scale = pitch
	temp_player.global_position = position
	add_child(temp_player)
	temp_player.play()
	await temp_player.finished
	if is_instance_valid(temp_player):
		temp_player.queue_free()

func play_sound_with_pitch(sound_name: String, volume: float = 0.0, pitch: float = 1.0):
	if muted:
		return
	
	if not SOUNDS.has(sound_name):
		return
	
	var sound_path = SOUNDS[sound_name]
	if not ResourceLoader.exists(sound_path):
		return
	
	var stream = load(sound_path)
	if not stream:
		return
	
	for player in audio_players_2d:
		if not player.playing:
			player.stream = stream
			player.volume_db = volume
			player.pitch_scale = pitch
			player.play()
			return
	
	var temp_player = AudioStreamPlayer.new()
	temp_player.stream = stream
	temp_player.volume_db = volume
	temp_player.pitch_scale = pitch
	add_child(temp_player)
	temp_player.play()
	await temp_player.finished
	if is_instance_valid(temp_player):
		temp_player.queue_free()

func play_sound_at_position(sound_name: String, position: Vector3, volume: float = 0.0):
	play_sound_3d(sound_name, position, volume, 1.0)

func play_sound_at_position_with_pitch(sound_name: String, position: Vector3, volume: float = 0.0, pitch: float = 1.0):
	play_sound_3d(sound_name, position, volume, pitch)

func play_sound_with_config(config: Dictionary, custom_volume: Variant = null, custom_pitch: Variant = null):
	var sound_name = config.get("sound", "")
	var volume = custom_volume if custom_volume != null else config.get("volume", 0.0)
	var pitch = custom_pitch if custom_pitch != null else config.get("pitch", 1.0)
	
	if sound_name.is_empty():
		return
	
	play_sound_with_pitch(sound_name, volume, pitch)

func play_weapon_sound(weapon_type: int, action: String, custom_volume: Variant = null, custom_pitch: Variant = null):
	if muted:
		return
	
	if not WEAPON_SOUNDS.has(weapon_type):
		match action:
			"shoot": play_sound("shoot")
			"reload": play_sound("reload")
			"empty": play_sound("empty")
		return
	
	var weapon_config = WEAPON_SOUNDS[weapon_type]
	
	if not weapon_config.has(action):
		if action == "shoot" and weapon_config.has("shoot"):
			play_sound_with_config(weapon_config["shoot"], custom_volume, custom_pitch)
		elif action == "reload" and weapon_config.has("reload"):
			play_sound_with_config(weapon_config["reload"], custom_volume, custom_pitch)
		elif action == "empty" and weapon_config.has("empty"):
			play_sound_with_config(weapon_config["empty"], custom_volume, custom_pitch)
		return
	
	play_sound_with_config(weapon_config[action], custom_volume, custom_pitch)

func play_random_variant(sound_base: String, variations: int, volume: float = 0.0):
	if muted:
		return
	
	var variant = randi() % variations + 1
	var sound_name = sound_base + "_" + str(variant)
	
	print("🔊 Intentando reproducir: ", sound_name)
	
	if not SOUNDS.has(sound_name):
		print("❌ No existe: ", sound_name)
		match sound_base:
			"melee_hit":
				sound_name = "melee_hit"
			"melee_attack":
				sound_name = "melee_attack"
			_:
				if SOUNDS.has(sound_base):
					sound_name = sound_base
				else:
					print("❌ Fallback falló para: ", sound_base)
					return
	
	print("✅ Reproduciendo: ", sound_name)
	play_sound(sound_name, volume)

func play_sequential_variant(sound_base: String, variations: int, volume: float = 0.0):
	if muted:
		return
	
	if not sound_index_counter.has(sound_base):
		sound_index_counter[sound_base] = 0
	
	sound_index_counter[sound_base] = (sound_index_counter[sound_base] % variations) + 1
	var variant = sound_index_counter[sound_base]
	var sound_name = sound_base + "_" + str(variant)
	
	if not SOUNDS.has(sound_name):
		if SOUNDS.has(sound_base):
			sound_name = sound_base
		else:
			return
	
	play_sound(sound_name, volume)

func play_dynamic_variant(sound_base: String, variations: int, volume: float = 0.0, pitch_variation: float = 0.15):
	if muted:
		return
	
	var variant = randi() % variations + 1
	var sound_name = sound_base + "_" + str(variant)
	
	if not SOUNDS.has(sound_name):
		if SOUNDS.has(sound_base):
			sound_name = sound_base
		else:
			return
	
	var pitch = 1.0 + randf_range(-pitch_variation, pitch_variation)
	play_sound_with_pitch(sound_name, volume, pitch)

func play_attack_sound(attack_type: String, combo_count: int = 0):
	if muted:
		return
	
	if not ATTACK_SOUND_CONFIG.has(attack_type):
		play_random_variant("melee_attack", 4, -2.0)
		return
	
	var config = ATTACK_SOUND_CONFIG[attack_type]
	var base_name = config["base"]
	var variations = config["variations"]
	var volume = config["volume"]
	
	var final_volume = volume + min(combo_count * 1.5, 6.0)
	
	match config["type"]:
		"random":
			play_random_variant(base_name, variations, final_volume)
		"sequential":
			play_sequential_variant(base_name, variations, final_volume)
		"hybrid":
			play_dynamic_variant(base_name, variations, final_volume, 0.12)
		_:
			play_random_variant(base_name, variations, final_volume)

func play_melee_attack():
	play_random_variant("melee_attack", 4, 0.0)

func play_melee_hit():
	play_random_variant("melee_hit", 4, -2.0)

func play_melee_heavy():
	play_sequential_variant("melee_heavy", 3, 0.0)

func play_melee_slash():
	play_random_variant("melee_slash", 4, -2.0)

func play_kick():
	play_random_variant("kick", 4, 0.0)

func play_kick_heavy():
	play_sequential_variant("kick_heavy", 3, 0.0)

func play_air_kick():
	play_dynamic_variant("air_kick", 4, 0.0, 0.12)

func play_air_kick_whoosh():
	play_dynamic_variant("air_kick_whoosh", 4, -3.0, 0.15)

func play_air_kick_impact():
	play_random_variant("air_kick_impact", 4, -2.0)

func play_finishing_move():
	play_sound("melee_finisher", 0.0)

func play_shoot():
	play_sound("shoot")

func play_reload():
	play_sound("reload")

func play_weapon_switch():
	play_sound("weapon_switch")

func play_empty():
	play_sound("empty")

func play_jump():
	play_sound("jump", -3.0)

func play_land():
	play_sound("land", -5.0)

func play_dash():
	play_sound("dash")

func play_dash_end():
	play_sound("dash_end")

func play_hit():
	play_sound("player_hit", -3.0)

func play_error():
	play_sound("error")

func play_level_up():
	play_sound("level_up")

func play_explosion():
	play_sound("explosion", 10.0)

func play_bullet_impact():
	play_sound("bullet_impact", 5.0)

func play_item_pickup():
	play_sound("item_pickup", -5.0)

func play_sprint_step():
	play_sound("sprint_step", -3.0)

func play_crouch_step():
	play_sound("crouch_step", -8.0)

func stop_all_sounds():
	for player in audio_players_2d:
		player.stop()
	for player in audio_players_3d:
		player.stop()

func set_muted(value: bool):
	muted = value
	if muted:
		stop_all_sounds()

func play_kick_impact():
	play_random_variant("kick_impact", 4, -2.0)
