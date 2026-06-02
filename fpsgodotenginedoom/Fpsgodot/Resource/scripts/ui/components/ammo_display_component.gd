# ammo_display_component.gd
extends Control
class_name AmmoDisplayComponent

# UI References
@onready var current_ammo_label: Label = $CurrentAmmoLabel
@onready var reserve_ammo_label: Label = $ReserveAmmoLabel
@onready var weapon_name_label: Label = $WeaponNameLabel
@onready var ammo_progress_bar: ProgressBar = $AmmoProgressBar
@onready var weapon_icon: TextureRect = $WeaponIcon

# Dependencias
var player_node: Node
var current_weapon_data: Dictionary = {}
var current_ammo: int = 0
var max_ammo: int = 0
var reserve_ammo: int = 0

# Configuración
@export var low_ammo_threshold: float = 0.3  # 30%
@export var critical_ammo_threshold: float = 0.1  # 10%
@export var show_reserve_warning: bool = true

# Efectos
var reloading_effect_active: bool = false

func _ready():
	# Configuración inicial
	if ammo_progress_bar:
		ammo_progress_bar.max_value = 100
		ammo_progress_bar.value = 0
	
	# Ocultar hasta tener arma
	_hide_ammo_display()

func setup(player: Node):
	player_node = player
	
	# Conectar señales del jugador
	if player_node.has_signal("weapon_changed"):
		if not player_node.weapon_changed.is_connected(_on_weapon_changed):
			player_node.weapon_changed.connect(_on_weapon_changed)
	
	if player_node.has_signal("ammo_updated"):
		if not player_node.ammo_updated.is_connected(_on_ammo_updated):
			player_node.ammo_updated.connect(_on_ammo_updated)
	
	if player_node.has_signal("reserve_ammo_updated"):
		if not player_node.reserve_ammo_updated.is_connected(_on_reserve_ammo_updated):
			player_node.reserve_ammo_updated.connect(_on_reserve_ammo_updated)
	
	if player_node.has_signal("reload_started"):
		if not player_node.reload_started.is_connected(_on_reload_started):
			player_node.reload_started.connect(_on_reload_started)
	
	if player_node.has_signal("reload_finished"):
		if not player_node.reload_finished.is_connected(_on_reload_finished):
			player_node.reload_finished.connect(_on_reload_finished)
	
	if player_node.has_signal("weapon_fired"):
		if not player_node.weapon_fired.is_connected(_on_weapon_fired):
			player_node.weapon_fired.connect(_on_weapon_fired)
	
	# Obtener arma actual
	_update_from_player()

func update_player(player: Node):
	player_node = player
	_update_from_player()

func _update_from_player():
	if not player_node:
		return
	
	# Obtener arma actual
	if player_node.has_method("get_current_weapon"):
		current_weapon_data = player_node.get_current_weapon()
		_update_weapon_display()
	
	# Obtener munición actual
	if player_node.has_method("get_current_ammo"):
		current_ammo = player_node.get_current_ammo()
		max_ammo = player_node.get_max_ammo()
		_update_ammo_display()
	
	# Obtener reserva
	if player_node.has_method("get_reserve_ammo"):
		reserve_ammo = player_node.get_reserve_ammo()
		_update_reserve_display()

func _on_weapon_changed(slot: int, weapon_data: Dictionary):
	current_weapon_data = weapon_data
	_update_weapon_display()
	
	# Efecto de cambio de arma
	_animate_weapon_switch()

func _on_ammo_updated(ammo: int, max_ammo_value: int):
	current_ammo = ammo
	max_ammo = max_ammo_value
	_update_ammo_display()

func _on_reserve_ammo_updated(reserve: int, weapon_type: int):
	reserve_ammo = reserve
	_update_reserve_display()

func _on_reload_started():
	reloading_effect_active = true
	_show_reload_effect()

func _on_reload_finished():
	reloading_effect_active = false
	_hide_reload_effect()
	
	# Flash verde al recargar
	_flash_reload_complete()

func _on_weapon_fired():
	# Efecto de disparo en la UI
	_flash_on_fire()

func _update_weapon_display():
	if not current_weapon_data.is_empty():
		_show_ammo_display()
		
		# Nombre del arma
		if weapon_name_label:
			var weapon_name = current_weapon_data.get("name", "Sin arma")
			var weapon_level = current_weapon_data.get("level", 1)
			weapon_name_label.text = "%s (Nvl %d)" % [weapon_name, weapon_level]
		
		# Icono del arma
		if weapon_icon:
			var icon_path = current_weapon_data.get("icon_texture", "")
			if icon_path and ResourceLoader.exists(icon_path):
				weapon_icon.texture = load(icon_path)
			else:
				weapon_icon.texture = null
	else:
		_hide_ammo_display()

func _update_ammo_display():
	if current_ammo_label:
		current_ammo_label.text = "%d / %d" % [current_ammo, max_ammo]
		
		# Color según cantidad
		var percentage = float(current_ammo) / float(max_ammo) if max_ammo > 0 else 0
		
		if percentage <= critical_ammo_threshold:
			current_ammo_label.modulate = Color(1, 0, 0)
			_pulse_ammo_label()
		elif percentage <= low_ammo_threshold:
			current_ammo_label.modulate = Color(1, 0.5, 0)
		else:
			current_ammo_label.modulate = Color.WHITE
	
	# Barra de progreso
	if ammo_progress_bar and max_ammo > 0:
		var progress_percentage = (float(current_ammo) / float(max_ammo)) * 100
		ammo_progress_bar.value = progress_percentage
		
		# Color de la barra
		if progress_percentage <= critical_ammo_threshold * 100:
			ammo_progress_bar.modulate = Color(1, 0, 0)
		elif progress_percentage <= low_ammo_threshold * 100:
			ammo_progress_bar.modulate = Color(1, 0.5, 0)
		else:
			ammo_progress_bar.modulate = Color(0.3, 0.8, 0.3)

func _update_reserve_display():
	if reserve_ammo_label:
		reserve_ammo_label.text = "🔸 %d" % reserve_ammo
		
		# Advertencia si poca reserva
		if show_reserve_warning and reserve_ammo <= 0:
			reserve_ammo_label.modulate = Color(1, 0, 0)
			_warn_no_reserve()
		elif reserve_ammo <= 30:
			reserve_ammo_label.modulate = Color(1, 0.5, 0)
		else:
			reserve_ammo_label.modulate = Color(0.8, 0.8, 0.8)

func _animate_weapon_switch():
	if not weapon_name_label:
		return
	
	var tween = create_tween()
	tween.set_parallel(true)
	
	# Efecto de deslizamiento
	weapon_name_label.position.x -= 20
	tween.tween_property(weapon_name_label, "position:x", weapon_name_label.position.x + 20, 0.15)
	
	# Efecto de fade
	weapon_name_label.modulate = Color(1, 1, 0, 0)
	tween.tween_property(weapon_name_label, "modulate", Color.WHITE, 0.15)

func _show_reload_effect():
	if not ammo_progress_bar:
		return
	
	# Mostrar animación de recarga circular
	var tween = create_tween()
	tween.set_loops()
	tween.tween_property(ammo_progress_bar, "modulate", Color(0.5, 0.5, 1, 1), 0.2)
	tween.tween_property(ammo_progress_bar, "modulate", Color(0.3, 0.3, 0.8, 1), 0.2)

func _hide_reload_effect():
	if not ammo_progress_bar:
		return
	
	var tween = create_tween()
	tween.tween_property(ammo_progress_bar, "modulate", Color(0.3, 0.8, 0.3, 1), 0.2)

func _flash_reload_complete():
	if not current_ammo_label:
		return
	
	var original_color = current_ammo_label.modulate
	var tween = create_tween()
	tween.tween_property(current_ammo_label, "modulate", Color(0, 1, 0), 0.1)
	tween.tween_property(current_ammo_label, "modulate", original_color, 0.3)

func _flash_on_fire():
	if not current_ammo_label:
		return
	
	var tween = create_tween()
	tween.tween_property(current_ammo_label, "scale", Vector2(1.1, 1.1), 0.05)
	tween.tween_property(current_ammo_label, "scale", Vector2(1.0, 1.0), 0.1)

func _pulse_ammo_label():
	if not current_ammo_label:
		return
	
	var tween = create_tween()
	tween.set_loops(3)
	tween.tween_property(current_ammo_label, "modulate:a", 0.5, 0.2)
	tween.tween_property(current_ammo_label, "modulate:a", 1.0, 0.2)

func _warn_no_reserve():
	if not reserve_ammo_label:
		return
	
	var tween = create_tween()
	tween.set_loops()
	tween.tween_property(reserve_ammo_label, "modulate", Color(1, 0.5, 0.5), 0.3)
	tween.tween_property(reserve_ammo_label, "modulate", Color(1, 0, 0), 0.3)

func _show_ammo_display():
	visible = true
	if ammo_progress_bar:
		ammo_progress_bar.visible = true
	if current_ammo_label:
		current_ammo_label.visible = true
	if reserve_ammo_label:
		reserve_ammo_label.visible = true

func _hide_ammo_display():
	visible = false

# API Pública
func get_ammo_percentage() -> float:
	return float(current_ammo) / float(max_ammo) if max_ammo > 0 else 0

func is_low_ammo() -> bool:
	return get_ammo_percentage() <= low_ammo_threshold

func is_critical_ammo() -> bool:
	return get_ammo_percentage() <= critical_ammo_threshold

func can_fire() -> bool:
	return current_ammo > 0 and not reloading_effect_active

func force_update():
	_update_from_player()
