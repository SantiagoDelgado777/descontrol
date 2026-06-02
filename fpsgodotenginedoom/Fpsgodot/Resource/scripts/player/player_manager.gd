extends Node
class_name PlayerManager

# Señales del sistema
signal health_updated(health_value)
signal shield_updated(shield_value)
signal player_died()
signal weapon_changed(weapon_name)

# Referencias a los componentes
@onready var movement_component = $MovementComponent
@onready var health_component = $HealthComponent
@onready var combat_component = $CombatComponent
@onready var animation_component = $AnimationComponent

# Variables del juego
var coins_collected = 0
var is_in_goal = false
var died: bool = false

func _ready():
	# Conectar señales entre componentes
	movement_component.movement_started.connect(animation_component._on_movement_started)
	movement_component.movement_stopped.connect(animation_component._on_movement_stopped)
	
	combat_component.shot_fired.connect(health_component._on_shot_fired)
	combat_component.melee_attack.connect(animation_component._on_melee_attack)

func _physics_process(delta):
	if died:
		return
	
	movement_component.handle_movement(delta)
	combat_component.handle_combat_input()

func take_damage(damage: int):
	if died: return
	health_component.take_damage(damage)
	if health_component.health <= 0:
		_die()

func _die():
	died = true
	emit_signal("player_died")
	# Aquí manejarías la lógica de muerte

func heal(amount: int):
	health_component.heal(amount)

func recharge_shield(amount: int):
	health_component.recharge_shield(amount)
