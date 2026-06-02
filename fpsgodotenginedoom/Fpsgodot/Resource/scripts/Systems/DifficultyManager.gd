extends Node
class_name DifficultyManager

enum DifficultyMode {
	CASUAL,
	NORMAL,
	HARDCORE,
	PEACEFUL  # 🕊️ NUEVO MODO PASIVO
}

signal mode_changed(new_mode: DifficultyMode)
signal player_died(mode: DifficultyMode, wave: int, cycle: int)
signal checkpoint_saved(wave: int, cycle: int)

var current_mode: DifficultyMode = DifficultyMode.NORMAL
var checkpoint_wave: int = 1
var checkpoint_cycle: int = 1

var current_run_stats = {
	"waves_completed": 0,
	"cycles_completed": 0,
	"enemies_killed": 0,
	"damage_dealt": 0,
	"money_earned": 0,
	"play_time": 0.0
}

var permanent_stats = {
	"total_essence": 0,
	"unlocked_weapons": [],
	"damage_boost": 0,
	"health_boost": 0,
	"money_boost": 0,
	"lifesteal_boost": 0
}

var mode_settings = {
	DifficultyMode.CASUAL: {
		"name": "MODO CASUAL",
		"icon": "🛡️",
		"color": Color(0.3, 0.8, 0.3),
		"description": "Mejoras permanentes + Checkpoints",
		"money_loss_percent": 0.3,
		"has_checkpoints": true,
		"has_meta_progression": true,
		"keep_weapons_on_death": true,
		"keep_consumables_on_death": true,
		"respawn_at_checkpoint": true,
		"essence_gain_multiplier": 1.0,
		"wave_system_enabled": true,  # 🆕
		"enemy_spawning_enabled": true  # 🆕
	},
	DifficultyMode.NORMAL: {
		"name": "MODO NORMAL",
		"icon": "⚔️",
		"color": Color(0.8, 0.8, 0.3),
		"description": "Checkpoints por ciclo",
		"money_loss_percent": 0.5,
		"has_checkpoints": true,
		"has_meta_progression": false,
		"keep_weapons_on_death": false,
		"keep_consumables_on_death": false,
		"respawn_at_checkpoint": true,
		"essence_gain_multiplier": 1.5,
		"wave_system_enabled": true,  # 🆕
		"enemy_spawning_enabled": true  # 🆕
	},
	DifficultyMode.HARDCORE: {
		"name": "MODO HARDCORE",
		"icon": "💀",
		"color": Color(0.8, 0.3, 0.3),
		"description": "Sin checkpoints - Reinicio completo",
		"money_loss_percent": 1.0,
		"has_checkpoints": false,
		"has_meta_progression": false,
		"keep_weapons_on_death": false,
		"keep_consumables_on_death": false,
		"respawn_at_checkpoint": false,
		"essence_gain_multiplier": 2.0,
		"wave_system_enabled": true,  # 🆕
		"enemy_spawning_enabled": true  # 🆕
	},
	DifficultyMode.PEACEFUL: {  # 🕊️ NUEVO MODO
		"name": "MODO PASIVO",
		"icon": "🕊️",
		"color": Color(0.3, 0.6, 0.9),
		"description": "Explora sin combate - Sin enemigos ni oleadas",
		"money_loss_percent": 0.0,
		"has_checkpoints": false,
		"has_meta_progression": false,
		"keep_weapons_on_death": false,
		"keep_consumables_on_death": false,
		"respawn_at_checkpoint": false,
		"essence_gain_multiplier": 0.0,
		"wave_system_enabled": false,  # 🆕 DESACTIVAR OLEADAS
		"enemy_spawning_enabled": false  # 🆕 DESACTIVAR ENEMIGOS
	}
}

func _ready():
	add_to_group("DifficultyManager")
	print("🎮 DifficultyManager inicializado - Modo: ", get_mode_name())

func set_mode(mode: DifficultyMode):
	current_mode = mode
	print("🎮 Modo cambiado a: ", get_mode_name())
	mode_changed.emit(mode)
	if GLOBAL:
		GLOBAL.difficulty_mode = mode

func get_mode_name() -> String:
	return mode_settings[current_mode]["name"]

func get_mode_icon() -> String:
	return mode_settings[current_mode]["icon"]

func get_mode_color() -> Color:
	return mode_settings[current_mode]["color"]

# 🆕 FUNCIONES NUEVAS PARA MODO PASIVO
func is_wave_system_enabled() -> bool:
	return mode_settings[current_mode]["wave_system_enabled"]

func is_enemy_spawning_enabled() -> bool:
	return mode_settings[current_mode]["enemy_spawning_enabled"]

func is_peaceful_mode() -> bool:
	return current_mode == DifficultyMode.PEACEFUL

func on_player_died(wave: int, cycle: int):
	# Si es modo pasivo, no hacer nada
	if is_peaceful_mode():
		print("🕊️ [Modo Pasivo] Muerte ignorada - No hay consecuencias")
		return
	
	print("💀 [DifficultyManager] Jugador murió en oleada ", wave, " ciclo ", cycle)
	var essence_gained = calculate_essence_gain(wave, cycle)
	player_died.emit(current_mode, wave, cycle)
	match current_mode:
		DifficultyMode.CASUAL:
			add_permanent_essence(essence_gained)
			print("   🏆 Esencias ganadas: ", essence_gained)
			print("   💰 Pierde 30% del dinero")
		DifficultyMode.NORMAL:
			print("   📍 Volviendo a checkpoint - Oleada ", checkpoint_wave)
			print("   💰 Pierde 50% del dinero")
		DifficultyMode.HARDCORE:
			print("   🔄 Reinicio completo del juego")
			print("   💀 Todo se pierde")

func on_wave_completed(wave: int, cycle: int):
	# No guardar checkpoints en modo pasivo
	if is_peaceful_mode():
		return
	
	if mode_settings[current_mode]["has_checkpoints"]:
		save_checkpoint(wave, cycle)
		print("💾 Checkpoint guardado - Oleada ", wave, " ciclo ", cycle)

func save_checkpoint(wave: int, cycle: int):
	checkpoint_wave = wave
	checkpoint_cycle = cycle
	checkpoint_saved.emit(wave, cycle)

func get_checkpoint() -> Dictionary:
	return {
		"wave": checkpoint_wave,
		"cycle": checkpoint_cycle
	}

func calculate_essence_gain(wave: int, cycle: int) -> int:
	# Modo pasivo no gana esencias
	if is_peaceful_mode():
		return 0
	
	var base_essence = 10
	var wave_bonus = wave * 5
	var cycle_bonus = cycle * 20
	var multiplier = mode_settings[current_mode]["essence_gain_multiplier"]
	return int((base_essence + wave_bonus + cycle_bonus) * multiplier)

func add_permanent_essence(amount: int):
	# Modo pasivo no acumula esencias
	if is_peaceful_mode():
		return
	
	permanent_stats.total_essence += amount
	print("   💎 Esencias totales: ", permanent_stats.total_essence)

func spend_essence(amount: int) -> bool:
	# Modo pasivo no puede gastar esencias
	if is_peaceful_mode():
		return false
	
	if permanent_stats.total_essence >= amount:
		permanent_stats.total_essence -= amount
		return true
	return false

func apply_permanent_upgrades():
	if current_mode != DifficultyMode.CASUAL:
		return
	var player = get_tree().get_first_node_in_group("Player")
	if not player:
		return
	if player.has_method("apply_permanent_damage_boost"):
		player.apply_permanent_damage_boost(permanent_stats.damage_boost)
	if player.has_method("apply_permanent_health_boost"):
		player.apply_permanent_health_boost(permanent_stats.health_boost)
	print("✨ Mejoras permanentes aplicadas:")
	print("   +", permanent_stats.damage_boost, "% daño")
	print("   +", permanent_stats.health_boost, " vida")
