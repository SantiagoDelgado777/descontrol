# health_bar_component.gd
extends Control
class_name HealthBarComponent

# UI References
@onready var health_bar: ProgressBar = $HealthBar
@onready var health_label: Label = $HealthLabel
@onready var delay_bar: ProgressBar = $HealthBarDelay

# Dependencias
var player_node: Node
var current_health: float = 100.0
var max_health: float = 100.0
var delay_value: float = 100.0

func setup(player: Node):
	player_node = player
	_update_from_player()
	
	# Conectar a señales del jugador (SOLO las que necesita)
	if player_node.has_signal("health_updated"):
		player_node.health_updated.connect(_on_health_updated)

func _update_from_player():
	if player_node and player_node.has_method("get_health"):
		current_health = player_node.get_health()
		max_health = player_node.get_max_health()
		_update_bars()

func _on_health_updated(new_health: int):
	current_health = new_health
	_update_bars()
	
	# Efectos visuales
	if new_health < current_health:
		_flash_red()

func _update_bars():
	if health_bar:
		health_bar.value = current_health
		health_bar.max_value = max_health
	
	if health_label:
		health_label.text = "%d/%d" % [current_health, max_health]

func on_damage_taken(amount: int):
	# La barra de retraso se maneja aquí
	delay_value = max(delay_value, current_health + amount)
	
	# Efecto visual
	_flash_red()

func on_healing_received(amount: int):
	_flash_green()

func _flash_red():
	var tween = create_tween()
	tween.tween_property(health_bar, "modulate", Color.RED, 0.1)
	tween.tween_property(health_bar, "modulate", Color.WHITE, 0.3)

func _flash_green():
	var tween = create_tween()
	tween.tween_property(health_bar, "modulate", Color.GREEN, 0.1)
	tween.tween_property(health_bar, "modulate", Color.WHITE, 0.3)
