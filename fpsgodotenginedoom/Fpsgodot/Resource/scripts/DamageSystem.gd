extends Node
"res://Resource/scenes/infiernolaboral/enemy_basic.tscn"


# Señales compatibles
signal health_updated(health_value)
signal shield_updated(shield_value)
signal player_died
signal damage_taken(amount: int)
signal healing_received(amount: int)
signal shield_recharged(amount: int)

# Variables originales
var health : int = 100
var max_health : int = 100
var shield : int = 0
var max_shield : int = 100
var died : bool = false
var god_mode : bool = false

# Sistema de regeneración
var shield_regen_timer: float = 0.0
var shield_regen_delay: float = 3.0  # Segundos después del daño para regenerar
var shield_regen_rate: float = 5.0   # Escudo por segundo

# Referencias
var player: CharacterBody3D

func _ready():
	print("DamageSystem inicializado")

func initialize(player_ref: CharacterBody3D):
	self.player = player_ref

func _process(delta):
	if died or god_mode:
		return
	
	# Regeneración de escudo
	process_shield_regeneration(delta)

func process_shield_regeneration(delta: float):
	if shield_regen_timer > 0:
		shield_regen_timer -= delta
	elif shield < max_shield:
		var regen_amount = int(shield_regen_rate * delta)
		if regen_amount > 0:
			shield = min(shield + regen_amount, max_shield)
			shield_updated.emit(shield)

func take_damage(damage: int):
	if god_mode or died:
		return
	
	# Reiniciar timer de regeneración
	shield_regen_timer = shield_regen_delay
	
	var damage_to_shield = min(damage, shield)
	var damage_to_health = damage - damage_to_shield
	
	shield -= damage_to_shield
	health -= damage_to_health
	
	health_updated.emit(health)
	shield_updated.emit(shield)
	damage_taken.emit(damage)
	
	print("💔 Daño recibido: ", damage, " (Escudo: -", damage_to_shield, ", Salud: -", damage_to_health, ")")
	
	if health <= 0:
		die()

func heal(amount: int):
	if died:
		return
	
	var new_health = health + amount
	health = min(new_health, max_health)
	health_updated.emit(health)
	healing_received.emit(amount)
	
	print("❤️ Salud recuperada: +", amount, " (Total: ", health, ")")

func recharge_shield(amount: int):
	if died:
		return
	
	var new_shield = shield + amount
	shield = min(new_shield, max_shield)
	shield_updated.emit(shield)
	shield_recharged.emit(amount)
	
	print("🛡️ Escudo recargado: +", amount, " (Total: ", shield, ")")

func die():
	if died:
		return
	
	died = true
	player_died.emit()
	print("💀 Jugador muerto")

func revive(health_amount: int = 50, shield_amount: int = 0):
	if not died:
		return
	
	died = false
	health = health_amount
	shield = shield_amount
	
	health_updated.emit(health)
	shield_updated.emit(shield)
	
	print("✨ Jugador revivido")

func set_god_mode(enabled: bool):
	god_mode = enabled
	print("🔒 Modo Dios: ", "ACTIVADO" if enabled else "DESACTIVADO")

func get_health() -> int:
	return health

func get_shield() -> int:
	return shield

func get_max_health() -> int:
	return max_health

func get_max_shield() -> int:
	return max_shield

func is_dead() -> bool:
	return died

func get_health_percentage() -> float:
	return float(health) / float(max_health)

func get_shield_percentage() -> float:
	return float(shield) / float(max_shield)

func set_max_health(new_max: int):
	max_health = new_max
	health = min(health, max_health)
	health_updated.emit(health)

func set_max_shield(new_max: int):
	max_shield = new_max
	shield = min(shield, max_shield)
	shield_updated.emit(shield)

func set_shield_regen_rate(rate: float):
	shield_regen_rate = rate

func set_shield_regen_delay(delay: float):
	shield_regen_delay = delay
