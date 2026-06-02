# stamina_bar_component.gd
extends Control
class_name StaminaBarComponent

# UI References
@onready var stamina_bar: ProgressBar = $StaminaBar
@onready var stamina_label: Label = $StaminaLabel
@onready var delay_bar: ProgressBar = $StaminaBarDelay

# Dependencias
var player_node: Node
var current_stamina: float = 100.0
var max_stamina: float = 100.0
var delay_value: float = 100.0

# Configuración
@export var delay_follow_speed: float = 8.0
@export var low_stamina_threshold: float = 30.0
@export var critical_stamina_threshold: float = 15.0

# Estado
var is_regenerating: bool = false
var regeneration_timer: float = 0.0
var regeneration_delay: float = 1.0  # Tiempo antes de empezar a regenerar
var regeneration_rate: float = 25.0  # Por segundo

func _ready():
	# Configurar visuales
	if stamina_bar:
		stamina_bar.max_value = max_stamina
		stamina_bar.value = max_stamina
	
	if delay_bar:
		delay_bar.max_value = max_stamina
		delay_bar.value = max_stamina
		delay_bar.modulate = Color(0.3, 0.8, 1.0, 0.4)
	
	if stamina_label:
		stamina_label.text = "%d/%d" % [max_stamina, max_stamina]

func _process(delta):
	if not player_node:
		return
	
	# Actualizar desde PlayerState en tiempo real
	_update_from_player()
	
	# Manejar regeneración
	_handle_regeneration(delta)
	
	# Actualizar barra de retraso
	_update_delay_bar(delta)

func setup(player: Node):
	player_node = player
	_update_from_player()
	
	# Conectar señales del jugador
	if player_node.has_signal("stamina_used"):
		if not player_node.stamina_used.is_connected(_on_stamina_used):
			player_node.stamina_used.connect(_on_stamina_used)
	
	if player_node.has_signal("stamina_regenerated"):
		if not player_node.stamina_regenerated.is_connected(_on_stamina_regenerated):
			player_node.stamina_regenerated.connect(_on_stamina_regenerated)

func update_player(player: Node):
	player_node = player
	_update_from_player()

func _update_from_player():
	if not player_node:
		return
	
	# Obtener valores actuales
	if player_node.has_method("get_stamina"):
		current_stamina = player_node.get_stamina()
	
	if player_node.has_method("get_max_stamina"):
		max_stamina = player_node.get_max_stamina()
	
	# Actualizar barras
	if stamina_bar:
		stamina_bar.max_value = max_stamina
		stamina_bar.value = current_stamina
	
	if stamina_label:
		stamina_label.text = "%d/%d" % [current_stamina, max_stamina]
	
	# Actualizar color según nivel
	_update_stamina_color()

func _update_stamina_color():
	if not stamina_bar:
		return
	
	var percentage = current_stamina / max_stamina
	
	if percentage <= 0:
		stamina_bar.modulate = Color(0.5, 0, 0)
	elif percentage <= (critical_stamina_threshold / 100):
		stamina_bar.modulate = Color(1, 0, 0)
	elif percentage <= (low_stamina_threshold / 100):
		stamina_bar.modulate = Color(1, 0.5, 0)
	else:
		stamina_bar.modulate = Color(0.3, 0.8, 1.0)

func _update_delay_bar(delta):
	if not delay_bar or not stamina_bar:
		return
	
	# La barra de retraso sigue a la principal suavemente
	if delay_value > stamina_bar.value:
		delay_value = max(stamina_bar.value, delay_value - delay_follow_speed * delta * 60)
	elif delay_value < stamina_bar.value:
		delay_value = min(stamina_bar.value, delay_value + delay_follow_speed * delta * 60)
	
	delay_bar.value = delay_value
	delay_bar.max_value = max_stamina
	
	# Efecto cuando alcanza
	if abs(delay_value - stamina_bar.value) < 0.5:
		if delay_bar.modulate.a < 0.5:
			var tween = create_tween()
			tween.tween_property(delay_bar, "modulate:a", 0.6, 0.2)
			tween.tween_property(delay_bar, "modulate:a", 0.4, 0.2)

func _handle_regeneration(delta):
	if not player_node:
		return
	
	# Si la stamina no está llena y no se está usando
	if current_stamina < max_stamina:
		if is_regenerating:
			# Regenerar
			var regen_amount = regeneration_rate * delta
			var new_stamina = min(max_stamina, current_stamina + regen_amount)
			
			if player_node.has_method("set_stamina"):
				player_node.set_stamina(new_stamina)
			
			# Efecto visual de regeneración
			if stamina_bar and new_stamina > current_stamina:
				var tween = create_tween()
				tween.tween_property(stamina_bar, "modulate", Color(0.5, 1, 0.5), 0.1)
				tween.tween_property(stamina_bar, "modulate", Color(0.3, 0.8, 1.0), 0.3)
		else:
			# Esperar antes de regenerar
			regeneration_timer += delta
			if regeneration_timer >= regeneration_delay:
				is_regenerating = true
				regeneration_timer = 0.0
	else:
		# Stamina llena, resetear regeneración
		is_regenerating = false
		regeneration_timer = 0.0

func _on_stamina_used(amount: float):
	# Resetear regeneración
	is_regenerating = false
	regeneration_timer = 0.0
	
	# Actualizar delay bar (se queda donde estaba)
	delay_value = max(delay_value, current_stamina + amount)
	
	# Efecto visual de uso
	_flash_stamina_usage()
	
	# Actualizar inmediatamente
	_update_from_player()
	
	# Emitir señal para UI de efectos
	if get_node("/root/UIEventBus"):
		UIEventBus.stamina_used.emit(amount)

func _on_stamina_regenerated(amount: float):
	# Efecto visual de regeneración
	_flash_stamina_regeneration()
	
	# Emitir señal
	if get_node("/root/UIEventBus"):
		UIEventBus.stamina_regenerated.emit(amount)

func _flash_stamina_usage():
	if not stamina_bar:
		return
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(stamina_bar, "modulate", Color(1, 0.5, 0.5), 0.1)
	tween.tween_property(stamina_bar, "modulate", Color(0.3, 0.8, 1.0), 0.3)
	
	# También hacer vibrar la barra
	var original_position = stamina_bar.position
	var shake_tween = create_tween()
	for i in range(3):
		var offset = Vector2(randf_range(-3, 3), 0)
		shake_tween.tween_property(stamina_bar, "position", original_position + offset, 0.05)
	shake_tween.tween_property(stamina_bar, "position", original_position, 0.05)

func _flash_stamina_regeneration():
	if not stamina_bar:
		return
	
	var tween = create_tween()
	tween.tween_property(stamina_bar, "modulate", Color(0.5, 1, 0.5), 0.2)
	tween.tween_property(stamina_bar, "modulate", Color(0.3, 0.8, 1.0), 0.3)

# API Pública
func use_stamina(amount: float) -> bool:
	if current_stamina >= amount:
		if player_node and player_node.has_method("use_stamina"):
			return player_node.use_stamina(amount)
		return true
	return false

func get_stamina_percentage() -> float:
	return current_stamina / max_stamina if max_stamina > 0 else 0

func is_low_stamina() -> bool:
	return current_stamina <= low_stamina_threshold

func is_critical_stamina() -> bool:
	return current_stamina <= critical_stamina_threshold

func force_update():
	_update_from_player()
