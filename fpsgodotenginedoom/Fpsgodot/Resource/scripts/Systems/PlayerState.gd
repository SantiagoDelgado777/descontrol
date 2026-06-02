# res://Resource/scripts/Systems/PlayerState.gd
# Autoload (Singleton) que maneja todo el estado del jugador
# VERSIÓN COMPLETA CON SISTEMA DE REGENERACIÓN DE STAMINA MEJORADO
extends Node

# ========== SEÑALES ==========
signal health_updated(health_value, max_health)
signal shield_updated(shield_value, max_shield)
signal stamina_updated(stamina_value, max_stamina)
signal money_updated(amount)
signal player_died
signal god_mode_changed(is_active)
signal stamina_phase_changed(phase: String)  # NUEVA: Para UI avanzada

var position: Vector3 = Vector3.ZERO  # Posición del jugador
var rotation: Vector3 = Vector3.ZERO  # Rotación del jugador
var head_rotation: Vector3 = Vector3.ZERO  # Rotación de la cabeza

# ========== ESTADO DEL JUGADOR ==========
var health: int = 100:
	set(value):
		var old_value = health
		health = clamp(value, 0, max_health)
		if old_value != health:
			health_updated.emit(health, max_health)
			if health <= 0 and old_value > 0:
				die()

var max_health: int = 100:
	set(value):
		max_health = max(value, 1)
		health = min(health, max_health)
		health_updated.emit(health, max_health)

var shield: int = 0:
	set(value):
		var old_value = shield
		shield = clamp(value, 0, max_shield)
		if old_value != shield:
			shield_updated.emit(shield, max_shield)

var max_shield: int = 100:
	set(value):
		max_shield = max(value, 0)
		shield = min(shield, max_shield)
		shield_updated.emit(shield, max_shield)

var stamina: float = 100.0:
	set(value):
		var old_value = stamina
		stamina = clamp(value, 0.0, max_stamina)
		if old_value != stamina:
			stamina_updated.emit(stamina, max_stamina)

var max_stamina: float = 100.0:
	set(value):
		max_stamina = max(value, 1.0)
		stamina = min(stamina, max_stamina)
		stamina_updated.emit(stamina, max_stamina)

var money: int = 0:
	set(value):
		money = max(value, 0)
		money_updated.emit(money)

var god_mode: bool = false:
	set(value):
		god_mode = value
		god_mode_changed.emit(god_mode)

var died: bool = false

# ========== ESTADÍSTICAS DE COMBATE ==========
var air_control: float = 0.5
var critical_chance: float = 0.05
var critical_multiplier: float = 2.0
var invincibility_frames: float = 0.5
var damage_reduction: float = 0.0

# ========== SISTEMA DE REGENERACIÓN BASE ==========
var health_regen_rate: float = 0.5  # Por segundo
var shield_regen_rate: float = 0.3   # Por segundo
var stamina_regen_rate: float = 20.0 # Por segundo (tasa base)
var stamina_drain_rate: float = 25.0 # Por segundo al correr  <
var is_stamina_depleted: bool = false

# Timers para regeneración
var health_regen_timer: float = 0.0
var shield_regen_timer: float = 0.0
var stamina_regen_timer: float = 0.0

# ========== SISTEMA DE REGENERACIÓN DE STAMINA MEJORADO ==========

# Configuración de fases
enum StaminaPhase {
	NORMAL,     # Regeneración normal
	COMBAT,     # En combate - regeneración más lenta
	EXHAUSTED,  # Agotado - regeneración muy lenta
	RESTING     # Descansando - regeneración rápida
}

var current_stamina_phase: StaminaPhase = StaminaPhase.NORMAL:
	set(value):
		if current_stamina_phase != value:
			current_stamina_phase = value
			# Emitir señal con nombre de fase para UI
			var phase_name = ""
			match value:
				StaminaPhase.NORMAL:
					phase_name = "normal"
				StaminaPhase.COMBAT:
					phase_name = "combat"
				StaminaPhase.EXHAUSTED:
					phase_name = "exhausted"
				StaminaPhase.RESTING:
					phase_name = "resting"
			stamina_phase_changed.emit(phase_name)

# Tasas de regeneración por fase
@export var stamina_regen_rates: Dictionary = {
	StaminaPhase.NORMAL: 20.0,
	StaminaPhase.COMBAT: 10.0,
	StaminaPhase.EXHAUSTED: 5.0,
	StaminaPhase.RESTING: 40.0
}

# Duración de las fases
@export var combat_phase_duration: float = 3.0    # 3 segundos después de un ataque
@export var exhausted_phase_duration: float = 2.0 # 2 segundos después de quedar sin stamina
@export var stamina_regen_delay: float = 1.0      # Tiempo de espera antes de regenerar

var phase_timer: float = 0.0

# Sistema de bloqueo de regeneración
var stamina_regen_blocked: bool = false
var stamina_block_timer: float = 0.0

# Sistema de multiplicadores temporales
var stamina_regen_multiplier: float = 1.0
var stamina_regen_multiplier_timer: float = 0.0

# Sistema de ítems y buffs
var has_stamina_regen_buff: bool = false
var stamina_regen_buff_multiplier: float = 1.5
var stamina_regen_buff_timer: float = 0.0

# Sistema de peso del equipo
var equipment_weight: float = 0.0
var max_equipment_weight: float = 100.0
var weight_penalty: float = 0.0  # 0 = sin penalización, 1 = 100% penalización

# Sistema de descanso
var is_resting: bool = false

# Timestamp del último uso de stamina (para estadísticas)
var last_stamina_use_time: float = 0.0

# ========== ESTADOS DE MOVIMIENTO ==========
var is_sprinting: bool = false
var is_crouching: bool = false
var is_dashing: bool = false
var is_swimming: bool = false
var is_on_floor: bool = true

# ========== REFERENCIAS ==========
var player_node: Node = null

# ========== INICIALIZACIÓN ==========
func _ready():
	# Registrar como autoload
	name = "PlayerState"
	print("✅ PlayerState inicializado")

func initialize(player: Node) -> void:
	"""Vincula este estado con un nodo Player específico"""
	player_node = player
	print("🔗 PlayerState vinculado a: ", player.name)

# ========== MÉTODOS DE SALUD ==========
func take_damage(damage: int) -> void:
	if god_mode or died:
		return
	
	var damage_to_shield = min(damage, shield)
	var damage_to_health = damage - damage_to_shield
	
	shield -= damage_to_shield
	health -= damage_to_health
	
	# Activar regeneración después de recibir daño
	health_regen_timer = 3.0
	shield_regen_timer = 2.0

func heal(amount: int) -> void:
	if died:
		print("❌ No se puede curar - jugador muerto")
		return
	
	var old_health = health
	health += amount
	var healed_amount = health - old_health
	print("💚 +", healed_amount, " salud (", old_health, " -> ", health, ")")

func add_shield(amount: int) -> void:
	if died:
		return
	shield += amount

func die() -> void:
	if god_mode or died:
		return
	
	died = true
	player_died.emit()
	print("💀 Player murió")

# ========== MÉTODOS DE STAMINA MEJORADOS ==========
func drain_stamina(amount: float) -> void:
	"""Consume stamina y actualiza la fase correspondiente"""
	if stamina <= 0 or god_mode:
		is_stamina_depleted = true
		return
	
	# Registrar momento del uso
	last_stamina_use_time = Time.get_unix_time_from_system()
	
	# Resetear timer de regeneración
	stamina_regen_timer = stamina_regen_delay
	
	# Consumir stamina
	stamina -= amount
	
	# Cambiar a fase de COMBAT
	if stamina > 0:
		current_stamina_phase = StaminaPhase.COMBAT
		phase_timer = combat_phase_duration
	
	# Si quedó sin stamina, ir a fase EXHAUSTED
	if stamina <= 0:
		stamina = 0
		is_stamina_depleted = true
		current_stamina_phase = StaminaPhase.EXHAUSTED
		phase_timer = exhausted_phase_duration
		print("⚡ Stamina AGOTADA!")

func regen_stamina(amount: float) -> void:
	"""Regenera stamina manualmente (para pociones)"""
	if died:
		return
	stamina += amount
	
	if stamina >= 30.0:
		is_stamina_depleted = false

func can_sprint() -> bool:
	"""Verifica si se puede sprintar basado en la stamina"""
	return not is_stamina_depleted and stamina > 10.0

# ========== SISTEMA DE REGENERACIÓN MEJORADO ==========
func _process(delta: float) -> void:
	_process_timers(delta)
	_process_regen(delta)
	_update_phase(delta)
	_process_buffs(delta)
	_update_weight_penalty()

func _process_timers(delta: float) -> void:
	"""Procesa todos los timers"""
	# Timers de regeneración base
	if health_regen_timer > 0:
		health_regen_timer -= delta
	if shield_regen_timer > 0:
		shield_regen_timer -= delta
	if stamina_regen_timer > 0:
		stamina_regen_timer -= delta
	
	# Timer de bloqueo de regeneración
	if stamina_block_timer > 0:
		stamina_block_timer -= delta
		if stamina_block_timer <= 0:
			stamina_regen_blocked = false
	
	# Timer de multiplicador
	if stamina_regen_multiplier_timer > 0:
		stamina_regen_multiplier_timer -= delta
		if stamina_regen_multiplier_timer <= 0:
			stamina_regen_multiplier = 1.0

func _process_regen(delta: float) -> void:
	"""Procesa toda la regeneración"""
	
	# ========== REGENERACIÓN DE SALUD ==========
	if health_regen_timer <= 0 and health < max_health and not died:
		health = min(health + health_regen_rate * delta, max_health)
	
	# ========== REGENERACIÓN DE ESCUDO ==========
	if shield_regen_timer <= 0 and shield < max_shield and not died:
		shield = min(shield + shield_regen_rate * delta, max_shield)
	
	# ========== REGENERACIÓN DE STAMINA ==========
	if stamina_regen_blocked or stamina >= max_stamina or died:
		return
	
	# Solo regenerar si el timer de espera terminó
	if stamina_regen_timer <= 0:
		var regen_rate = _get_current_stamina_regen_rate()
		stamina = min(stamina + regen_rate * delta, max_stamina)
		
		# Si llegó al máximo y estaba en RESTING, volver a NORMAL
		if stamina >= max_stamina and current_stamina_phase == StaminaPhase.RESTING:
			current_stamina_phase = StaminaPhase.NORMAL

func _get_current_stamina_regen_rate() -> float:
	"""Calcula la tasa de regeneración actual con todos los modificadores"""
	
	# Tasa base según fase
	var base_rate = stamina_regen_rates.get(current_stamina_phase, stamina_regen_rate)
	
	# Aplicar penalización por peso
	base_rate *= (1.0 - weight_penalty)
	
	# Aplicar buff de ítem
	if has_stamina_regen_buff and stamina_regen_buff_timer > 0:
		base_rate *= stamina_regen_buff_multiplier
	
	# Aplicar multiplicador temporal
	base_rate *= stamina_regen_multiplier
	
	# Bonus por descansar
	if is_resting and current_stamina_phase != StaminaPhase.RESTING:
		base_rate *= stamina_regen_rates[StaminaPhase.RESTING] / stamina_regen_rates[StaminaPhase.NORMAL]
	
	return base_rate

func _update_phase(delta: float) -> void:
	"""Actualiza la fase de stamina basada en el tiempo"""
	if phase_timer > 0:
		phase_timer -= delta
	
	# Solo cambiar si no estamos en fases especiales
	if phase_timer <= 0 and not is_resting:
		if current_stamina_phase == StaminaPhase.COMBAT:
			current_stamina_phase = StaminaPhase.NORMAL
		elif current_stamina_phase == StaminaPhase.EXHAUSTED and stamina > 30.0:
			current_stamina_phase = StaminaPhase.NORMAL

func _process_buffs(delta: float) -> void:
	"""Procesa buffs temporales"""
	if stamina_regen_buff_timer > 0:
		stamina_regen_buff_timer -= delta
		if stamina_regen_buff_timer <= 0:
			has_stamina_regen_buff = false

func _update_weight_penalty() -> void:
	"""Actualiza la penalización por peso"""
	if max_equipment_weight > 0:
		var weight_ratio = equipment_weight / max_equipment_weight
		weight_penalty = clamp(weight_ratio * 0.3, 0.0, 0.3)  # Máximo 30% de penalización

# ========== FUNCIONES DE STAMINA (PÚBLICAS) ==========

func apply_stamina_buff(multiplier: float, duration: float) -> void:
	"""Aplica un buff temporal de regeneración"""
	has_stamina_regen_buff = true
	stamina_regen_buff_multiplier = multiplier
	stamina_regen_buff_timer = duration
	print("⚡ Buff de stamina aplicado: x", multiplier, " por ", duration, "s")

func block_stamina_regen(duration: float) -> void:
	"""Bloquea la regeneración temporalmente"""
	stamina_regen_blocked = true
	stamina_block_timer = duration
	print("⚡ Regeneración bloqueada por ", duration, "s")

func set_temporary_regen_multiplier(multiplier: float, duration: float) -> void:
	"""Establece un multiplicador temporal de regeneración"""
	stamina_regen_multiplier = multiplier
	stamina_regen_multiplier_timer = duration

func use_stamina_potion(instant_amount: float, buff_duration: float = 0.0) -> void:
	"""Usa una poción de stamina"""
	stamina = min(stamina + instant_amount, max_stamina)
	
	if buff_duration > 0:
		apply_stamina_buff(1.5, buff_duration)
	
	print("🧪 Poción de stamina usada: +", instant_amount)

func start_resting() -> void:
	"""El jugador comienza a descansar"""
	is_resting = true
	current_stamina_phase = StaminaPhase.RESTING
	print("💤 Comenzó a descansar - Regeneración rápida")

func stop_resting() -> void:
	"""El jugador deja de descansar"""
	is_resting = false
	if current_stamina_phase == StaminaPhase.RESTING:
		current_stamina_phase = StaminaPhase.NORMAL
	print("💤 Dejó de descansar")

func update_equipment_weight(new_weight: float) -> void:
	"""Actualiza el peso del equipo equipado"""
	equipment_weight = new_weight
	_update_weight_penalty()

# ========== MÉTODOS DE DINERO ==========
func add_money(amount: int, source: String = "unknown") -> void:
	money += amount
	print("💰 +", amount, " (", source, ") - Total: ", money)

func spend_money(amount: int) -> bool:
	if money >= amount:
		money -= amount
		print("💸 -", amount, " - Total: ", money)
		return true
	return false

# ========== GETTERS Y UTILIDADES ==========
func get_health_percentage() -> float:
	return float(health) / max_health if max_health > 0 else 0.0

func get_shield_percentage() -> float:
	return float(shield) / max_shield if max_shield > 0 else 0.0

func get_stamina_percentage() -> float:
	return stamina / max_stamina if max_stamina > 0 else 0.0

func is_alive() -> bool:
	return not died

func can_take_damage() -> bool:
	return not god_mode and not died

# ========== FUNCIONES DE INFORMACIÓN DE STAMINA ==========

func get_stamina_phase_name() -> String:
	"""Devuelve el nombre de la fase actual para UI"""
	match current_stamina_phase:
		StaminaPhase.NORMAL:
			return "NORMAL"
		StaminaPhase.COMBAT:
			return "COMBATE"
		StaminaPhase.EXHAUSTED:
			return "AGOTADO"
		StaminaPhase.RESTING:
			return "DESCANSO"
	return "NORMAL"

func get_stamina_regen_rate_display() -> float:
	"""Devuelve la tasa de regeneración actual para UI"""
	return _get_current_stamina_regen_rate()

func get_stamina_info() -> Dictionary:
	"""Devuelve toda la información de stamina para UI avanzada"""
	return {
		"current": stamina,
		"max": max_stamina,
		"percentage": get_stamina_percentage(),
		"phase": get_stamina_phase_name(),
		"phase_value": current_stamina_phase,
		"regen_rate": _get_current_stamina_regen_rate(),
		"time_to_regen": max(0, stamina_regen_timer),
		"is_depleted": is_stamina_depleted,
		"is_blocked": stamina_regen_blocked,
		"has_buff": has_stamina_regen_buff,
		"weight_penalty": weight_penalty * 100,  # Porcentaje
		"time_since_last_use": Time.get_unix_time_from_system() - last_stamina_use_time
	}

# ========== RESET ==========
func reset() -> void:
	"""Reinicia el estado a valores por defecto"""
	health = 100
	max_health = 100
	shield = 0
	max_shield = 100
	stamina = 100.0
	max_stamina = 100.0
	money = 0
	god_mode = false
	died = false
	is_stamina_depleted = false
	
	health_regen_timer = 0.0
	shield_regen_timer = 0.0
	stamina_regen_timer = 0.0
	
	# Resetear sistema de stamina mejorado
	current_stamina_phase = StaminaPhase.NORMAL
	phase_timer = 0.0
	stamina_regen_blocked = false
	stamina_block_timer = 0.0
	stamina_regen_multiplier = 1.0
	stamina_regen_multiplier_timer = 0.0
	has_stamina_regen_buff = false
	stamina_regen_buff_timer = 0.0
	equipment_weight = 0.0
	weight_penalty = 0.0
	is_resting = false
	
	print("🔄 PlayerState reiniciado")

# ========== CONFIGURACIÓN ==========
func apply_config(config: PlayerConfig) -> void:
	"""Aplica configuración desde PlayerConfig"""
	if not config:
		return
	
	max_health = config.max_health
	max_shield = config.max_shield
	max_stamina = config.max_stamina
	
	health_regen_rate = config.health_regen_rate
	shield_regen_rate = config.shield_regen_rate
	stamina_regen_rate = config.stamina_regen_rate
	stamina_drain_rate = config.stamina_drain_rate
	
	# Configurar tasas de fases
	stamina_regen_rates[StaminaPhase.NORMAL] = stamina_regen_rate
	stamina_regen_rates[StaminaPhase.COMBAT] = stamina_regen_rate * 0.5
	stamina_regen_rates[StaminaPhase.EXHAUSTED] = stamina_regen_rate * 0.25
	stamina_regen_rates[StaminaPhase.RESTING] = stamina_regen_rate * 2.0
	
	# Estadísticas de combate
	air_control = config.air_control
	critical_chance = config.critical_chance
	critical_multiplier = config.critical_multiplier
	invincibility_frames = config.invincibility_frames
	damage_reduction = config.damage_reduction
	
	god_mode = config.god_mode
	
	# Mantener porcentajes actuales si ya había valores
	var health_percentage = get_health_percentage()
	var shield_percentage = get_shield_percentage()
	var stamina_percentage = get_stamina_percentage()
	
	health = int(max_health * health_percentage)
	shield = int(max_shield * shield_percentage)
	stamina = max_stamina * stamina_percentage
	
	print("⚙️ Configuración aplicada a PlayerState")

# ========== GUARDADO/CARGA ==========
func get_save_data() -> Dictionary:
	"""Retorna un diccionario con todo el estado para guardar"""
	return {
		"health": health,
		"max_health": max_health,
		"shield": shield,
		"max_shield": max_shield,
		"stamina": stamina,
		"max_stamina": max_stamina,
		"money": money,
		"god_mode": god_mode,
		"died": died,
		# Nuevos datos de stamina
		"stamina_phase": current_stamina_phase,
		"equipment_weight": equipment_weight,
		"is_resting": is_resting
	}

func load_save_data(data: Dictionary) -> void:
	"""Carga el estado desde un diccionario guardado"""
	if data.has("health"):
		max_health = data.get("max_health", 100)
		health = min(data.health, max_health)
	
	if data.has("shield"):
		max_shield = data.get("max_shield", 100)
		shield = min(data.shield, max_shield)
	
	if data.has("stamina"):
		max_stamina = data.get("max_stamina", 100.0)
		stamina = min(data.stamina, max_stamina)
	
	if data.has("money"):
		money = data.money
	
	if data.has("god_mode"):
		god_mode = data.god_mode
	
	if data.has("died"):
		died = data.died
	
	# Cargar datos de stamina mejorados
	if data.has("stamina_phase"):
		current_stamina_phase = data.stamina_phase
	
	if data.has("equipment_weight"):
		equipment_weight = data.equipment_weight
		_update_weight_penalty()
	
	if data.has("is_resting"):
		is_resting = data.is_resting
	
	print("📂 Datos cargados en PlayerState")

func notify_headbob_manager_state() -> void:
	if not player_node:
		return
	
	var headbob_manager = player_node.get_node_or_null("HeadBobManager")
	if headbob_manager and headbob_manager.has_method("update_player_state_headbob"):
		var health_percentage = get_health_percentage()
		var in_combat = _is_in_combat()
		var special_state = _get_special_state()
		
		headbob_manager.update_player_state_headbob(health_percentage, in_combat, special_state)

func _is_in_combat() -> bool:
	var time_since_last_attack = Time.get_unix_time_from_system() - last_stamina_use_time
	return time_since_last_attack < 5.0

func _get_special_state() -> String:
	if has_meta("berserk_mode") and get_meta("berserk_mode"):
		return "berserk"
	if has_meta("stealth_mode") and get_meta("stealth_mode"):
		return "stealth"
	return ""

func set_berserk_mode(active: bool) -> void:
	set_meta("berserk_mode", active)
	notify_headbob_manager_state()

func set_stealth_mode(active: bool) -> void:
	set_meta("stealth_mode", active)
	notify_headbob_manager_state()
