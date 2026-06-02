extends CanvasLayer
class_name PlayerUI

@onready var health_label: Label = $HealthLabel
@onready var shield_label: Label = $ShieldLabel  
@onready var stamina_label: Label = $StaminaLabel
@onready var ammo_label: Label = $AmmoLabel
@onready var reserve_ammo_label: Label = $GunBase/ReserveAmmoLabel
@onready var weapon_name_label: Label = $WeaponNameLabel
@onready var damage_label: Label = $DamageLabel
@onready var level_label: Label = $LevelLabel
@onready var experience_bar: ProgressBar = $ExperienceBar

@onready var timer_label: Label = $TimerLabel
@onready var enemies_label: Label = $EnemiesLabel
@onready var wave_label: Label = $WaveLabel

@onready var health_bar: ProgressBar = $HealthBar
@onready var shield_bar: ProgressBar = $ShieldBar
@onready var stamina_bar: ProgressBar = $StaminaBar
@onready var ui_container: Control = $UIContainer

@onready var health_bar_delay: ProgressBar = $HealthBarDelay
@onready var stamina_bar_delay: ProgressBar = $StaminaBarDelay

@onready var money_label: Label = $MoneyLabel
@onready var level_up_label: Label = $LevelUpLabel
@onready var level_up_timer: Timer = $GunBase/LevelUpTimer

@onready var target_panel: Panel = $GunBase/TargetPanel
@onready var target_name_label: Label = $GunBase/TargetPanel/TargetNameLabel
@onready var target_health_bar: ProgressBar = $GunBase/TargetPanel/TargetHealthBar
@onready var target_health_label: Label = $GunBase/TargetPanel/TargetHealthLabel

@onready var item_prompt_container: Panel = $GunBase/ItemPrompt
@onready var item_name_label: Label = $GunBase/ItemPrompt/ItemName
@onready var item_description_label: Label = $GunBase/ItemPrompt/ItemDescription
@onready var item_can_pickup_label: Label = $GunBase/ItemPrompt/CanPickup

@onready var item_type_label: Label = $GunBase/ItemPrompt/ItemType
@onready var item_damage_label: Label = $GunBase/ItemPrompt/ItemDamage
@onready var item_accuracy_label: Label = $GunBase/ItemPrompt/ItemAccuracy
@onready var item_fire_rate_label: Label = $GunBase/ItemPrompt/ItemFireRate
@onready var item_dps_label: Label = $GunBase/ItemPrompt/ItemDPS
@onready var item_ammo_label: Label = $GunBase/ItemPrompt/ItemAmmo
@onready var item_effects_label: Label = $GunBase/ItemPrompt/ItemEffects
@onready var item_value_label: Label = $GunBase/ItemPrompt/ItemValue
@onready var item_icon: TextureRect = $GunBase/ItemPrompt/ItemIcon

@onready var experience_gain_label: Label = $GunBase/ExperienceGainLabel
@onready var money_gain_label: Label = $GunBase/MoneyGainLabel
@onready var experience_timer: Timer = $GunBase/ExperienceTimer
@onready var money_timer: Timer = $GunBase/MoneyTimer
@export var delay_follow_speed: float = 8.0
var player_node: Node = null
var weapon_level_system: Node = null
var current_weapon_data: Dictionary = {}
var current_reserve_ammo: int = 0
var respawn_menu_visible: bool = false

var current_target_health: int = 0
var current_target_max_health: int = 0

var current_weapon_level: int = 1
var current_weapon_exp: int = 0
var current_weapon_required_exp: int = 100
var is_showing_level_up: bool = false
var is_showing_money_gain: bool = false

var health_delay_value: float = 100.0
var stamina_delay_value: float = 100.0
var max_stamina: float = 100.0
var max_health: float = 100.0

var death_overlay: ColorRect
var death_message_label: Label
var is_death_effect_active: bool = false
var last_reserve_ammo: int = 0 


# Variables para efectos juicy
var tween_health_bar: Tween
var tween_shield_bar: Tween
var tween_stamina_bar: Tween
var tween_experience_bar: Tween
var last_ammo_value: int = 0
var last_health_value: int = 0
var last_shield_value: int = 0
var last_stamina_value: float = 0.0

func _ready():
	add_to_group("PlayerUI")
	add_to_group("player_ui")
	add_to_group("gui")
	
	prepare_death_resources()
	obtain_basic_references()
	call_deferred("initialize_ui")
	if item_prompt_container:
		item_prompt_container.z_index = 200
	
	# Inicializar valores anteriores
	last_health_value = 100
	last_shield_value = 0
	last_stamina_value = 100
	last_ammo_value = 0

func prepare_death_resources():
	pass

func obtain_basic_references():
	health_label = %HealthLabel
	shield_label = %ShieldLabel  
	stamina_label = %StaminaLabel
	ammo_label = %AmmoLabel
	reserve_ammo_label = $GunBase/ReserveAmmoLabel
	weapon_name_label = $WeaponNameLabel
	damage_label = $DamageLabel
	level_label = $LevelLabel
	experience_bar = $ExperienceBar
	
	health_bar = $HealthBar
	shield_bar = $ShieldBar
	stamina_bar = $StaminaBar
	
	health_bar_delay = $HealthBarDelay
	stamina_bar_delay = $StaminaBarDelay
	
	money_label = $MoneyLabel
	level_up_label = $LevelUpLabel
	level_up_timer = $GunBase/LevelUpTimer

	target_panel = $GunBase/TargetPanel
	if target_panel:
		target_name_label = $GunBase/TargetPanel/TargetNameLabel
		target_health_bar = $GunBase/TargetPanel/TargetHealthBar
		target_health_label = $GunBase/TargetPanel/TargetHealthLabel

	item_prompt_container = $GunBase/ItemPrompt
	if item_prompt_container:
		item_name_label = $GunBase/ItemPrompt/ItemName
		item_description_label = $GunBase/ItemPrompt/ItemDescription
		item_can_pickup_label = $GunBase/ItemPrompt/CanPickup
		
		item_type_label = $GunBase/ItemPrompt/ItemType
		item_damage_label = $GunBase/ItemPrompt/ItemDamage
		item_accuracy_label = $GunBase/ItemPrompt/ItemAccuracy
		item_fire_rate_label = $GunBase/ItemPrompt/ItemFireRate
		item_dps_label = $GunBase/ItemPrompt/ItemDPS
		item_ammo_label = $GunBase/ItemPrompt/ItemAmmo
		item_effects_label = $GunBase/ItemPrompt/ItemEffects
		item_value_label = $GunBase/ItemPrompt/ItemValue
		item_icon = $GunBase/ItemPrompt/ItemIcon

	experience_gain_label = $GunBase/ExperienceGainLabel
	money_gain_label = $GunBase/MoneyGainLabel
	experience_timer = $GunBase/ExperienceTimer
	money_timer = $GunBase/MoneyTimer

func initialize_ui():
	find_player_and_systems()
	connect_all_signals()
	setup_ui_elements()
	setup_crosshair()
	force_initial_update()

func find_player_and_systems():
	player_node = get_tree().get_first_node_in_group("Player")
	if player_node:
		connect_to_player_for_damage()
	
	weapon_level_system = get_tree().get_first_node_in_group("WeaponLevelSystem")
	if not weapon_level_system and player_node and player_node.has_method("get_weapon_level_system"):
		weapon_level_system = player_node.get_weapon_level_system()

func connect_all_signals():
	if not player_node:
		return
	
	var signals_to_connect = [
		["health_updated", "_on_health_updated"],
		["shield_updated", "_on_shield_updated"],
		["money_updated", "_on_money_updated"],
		["stamina_used", "_on_stamina_used"],
		["player_damage_updated", "_on_damage_updated"],
		["weapon_switched", "_on_weapon_changed"],
		["weapon_changed", "_on_weapon_changed"],
		["ammo_updated", "_on_ammo_updated"],
		["reserve_ammo_updated", "_on_reserve_ammo_updated"],
		["weapon_level_up", "_on_weapon_level_up"],
		["weapon_experience_gained", "_on_weapon_experience_gained"],
		["target_acquired", "_on_target_acquired"],
		["target_updated", "_on_target_updated"],
		["target_lost", "_on_target_lost"],
		["item_nearby_detected", "_on_item_nearby_detected"],
		["item_nearby_lost", "_on_item_nearby_lost"]
	]
	
	for signal_data in signals_to_connect:
		var signal_name = signal_data[0]
		var callback_name = signal_data[1]
		
		if not player_node.has_signal(signal_name):
			continue
		
		if not has_method(callback_name):
			continue
		
		var callable_instance = Callable(self, callback_name)
		
		if player_node.is_connected(signal_name, callable_instance):
			player_node.disconnect(signal_name, callable_instance)
		
		player_node.connect(signal_name, callable_instance)
	
	connect_targeting_system_signals()
	connect_global_signals()
	connect_ui_internal_signals()

func connect_targeting_system_signals():
	var targeting_system = get_node("/root/TargetingSystem")
	if not targeting_system:
		targeting_system = get_tree().get_first_node_in_group("TargetingSystem")
	
	if not targeting_system:
		return
	
	if targeting_system.has_signal("target_acquired") and not targeting_system.target_acquired.is_connected(_on_target_acquired):
		targeting_system.target_acquired.connect(_on_target_acquired)
	
	if targeting_system.has_signal("target_updated") and not targeting_system.target_updated.is_connected(_on_target_updated):
		targeting_system.target_updated.connect(_on_target_updated)
	
	if targeting_system.has_signal("target_lost") and not targeting_system.target_lost.is_connected(_on_target_lost):
		targeting_system.target_lost.connect(_on_target_lost)
	
	if targeting_system.has_signal("pickup_detected") and not targeting_system.pickup_detected.is_connected(_on_pickup_detected):
		targeting_system.pickup_detected.connect(_on_pickup_detected)
	
	if targeting_system.has_signal("pickup_lost") and not targeting_system.pickup_lost.is_connected(_on_pickup_lost):
		targeting_system.pickup_lost.connect(_on_pickup_lost)

func connect_global_signals():
	if GLOBAL and GLOBAL.has_signal("money_updated"):
		if not GLOBAL.money_updated.is_connected(_on_global_money_updated):
			GLOBAL.money_updated.connect(_on_global_money_updated)
	
	if PlayerState and PlayerState.has_signal("stats_updated"):
		if not PlayerState.stats_updated.is_connected(_on_player_stats_updated):
			PlayerState.stats_updated.connect(_on_player_stats_updated)

func connect_ui_internal_signals():
	if level_up_timer and not level_up_timer.timeout.is_connected(_hide_level_up_label):
		level_up_timer.timeout.connect(_hide_level_up_label)
	
	if experience_timer and not experience_timer.timeout.is_connected(_hide_experience_gain):
		experience_timer.timeout.connect(_hide_experience_gain)
	
	if money_timer and not money_timer.timeout.is_connected(_hide_money_gain):
		money_timer.timeout.connect(_hide_money_gain)

func setup_ui_elements():
	if target_panel:
		target_panel.hide()
	
	if item_prompt_container:
		item_prompt_container.hide()
		_hide_advanced_stats()
	
	if level_up_label:
		level_up_label.hide()
	
	if experience_gain_label:
		experience_gain_label.hide()
	
	if money_gain_label:
		money_gain_label.hide()
	
	if health_bar:
		health_bar.max_value = 100
		health_bar.value = 100
	
	if shield_bar:
		shield_bar.max_value = 100
		shield_bar.value = 0
	
	if stamina_bar:
		stamina_bar.max_value = max_stamina
		stamina_bar.value = max_stamina
	
	if health_bar_delay:
		health_bar_delay.max_value = 100
		health_bar_delay.value = 100
		health_bar_delay.modulate = Color(1, 0.3, 0.3, 0.5)
	
	if stamina_bar_delay:
		stamina_bar_delay.max_value = max_stamina
		stamina_bar_delay.value = max_stamina
		stamina_bar_delay.modulate = Color(0.3, 0.8, 1.0, 0.4)
	
	if experience_bar:
		experience_bar.max_value = 100
		experience_bar.value = 0
	
	if health_label:
		health_label.text = "100"
	
	if shield_label:
		shield_label.text = "0"
	
	if stamina_label:
		stamina_label.text = "100/100"
	
	if ammo_label:
		ammo_label.text = "0/0"
	
	if reserve_ammo_label:
		reserve_ammo_label.hide()
	
	if weapon_name_label:
		weapon_name_label.text = "Sin arma"
	
	if damage_label:
		damage_label.text = "Daño: 0"
	
	if level_label:
		level_label.text = "Nvl 1"
	
	if money_label:
		money_label.text = "$0"
	
	if timer_label:
		timer_label.text = "Tiempo: --s"
		timer_label.modulate = Color.WHITE
	
	if enemies_label:
		enemies_label.text = "Enemigos: 0 / 0"
	
	if wave_label:
		wave_label.text = "Oleada: -- (Ciclo --)"
	
	health_delay_value = 100.0
	stamina_delay_value = max_stamina

func force_initial_update():
	if player_node:
		if player_node.has_method("get_health"):
			_on_health_updated(player_node.get_health())
		
		if player_node.has_method("get_shield"):
			_on_shield_updated(player_node.get_shield())
		
		if player_node.has_method("get_current_weapon"):
			var weapon = player_node.get_current_weapon()
			if not weapon.is_empty():
				_on_weapon_changed(0, weapon)
				
				if player_node.has_method("get_current_ammo"):
					var current_ammo = player_node.get_current_ammo()
					var current_ammo_max = weapon.get("max_ammo", 0)
					_on_ammo_updated(current_ammo, current_ammo_max)
				
				if player_node.has_method("get_reserve_ammo"):
					var reserve = player_node.get_reserve_ammo()
					var weapon_type = weapon.get("weapon_type", 0)
					_on_reserve_ammo_updated(reserve, weapon_type)
		
		if player_node.has_method("get_total_damage"):
			_on_damage_updated(player_node.get_total_damage())
	
	if GLOBAL and GLOBAL.has_method("get_global_money"):
		_on_global_money_updated(GLOBAL.get_global_money())
	
	update_experience_display()

func update_values_from_state():
	if not PlayerState:
		return
	
	var current_health = PlayerState.health
	max_health = PlayerState.max_health
	
	if health_bar:
		health_bar.value = current_health
		health_bar.max_value = max_health
	
	var current_stamina = PlayerState.stamina
	max_stamina = PlayerState.max_stamina
	
	if stamina_bar:
		stamina_bar.value = current_stamina
		stamina_bar.max_value = max_stamina
	
	if health_label:
		health_label.text = str(current_health)
	
	if stamina_label:
		stamina_label.text = "%d/%d" % [current_stamina, max_stamina]

func update_delay_bars(delta):
	if health_bar_delay and health_bar:
		if health_delay_value > health_bar.value:
			health_delay_value = max(health_bar.value, health_delay_value - delay_follow_speed * delta * 60)
		elif health_delay_value < health_bar.value:
			health_delay_value = min(health_bar.value, health_delay_value + delay_follow_speed * delta * 60)
		
		health_bar_delay.value = health_delay_value
		health_bar_delay.max_value = max_health
	
	if stamina_bar_delay and stamina_bar:
		if stamina_delay_value > stamina_bar.value:
			stamina_delay_value = max(stamina_bar.value, stamina_delay_value - delay_follow_speed * delta * 60)
		elif stamina_delay_value < stamina_bar.value:
			stamina_delay_value = min(stamina_bar.value, stamina_delay_value + delay_follow_speed * delta * 60)
		
		stamina_bar_delay.value = stamina_delay_value
		stamina_bar_delay.max_value = max_stamina

func _process(delta):
	update_values_from_state()
	update_delay_bars(delta)

# ==================== EFECTOS JUICY PARA BARRAS ====================

func animate_bar_change(bar: ProgressBar, old_value: float, new_value: float, color_effect: bool = true):
	if not bar:
		return
	
	# Matar tweens anteriores para evitar conflictos
	if bar == health_bar and tween_health_bar:
		tween_health_bar.kill()
	elif bar == shield_bar and tween_shield_bar:
		tween_shield_bar.kill()
	elif bar == stamina_bar and tween_stamina_bar:
		tween_stamina_bar.kill()
	elif bar == experience_bar and tween_experience_bar:
		tween_experience_bar.kill()
	
	# ✅ Mantener solo el efecto de color (sin animación de escala)
	if color_effect:
		var original_color = bar.modulate
		var flash_color: Color
		
		if bar == health_bar:
			flash_color = Color(1, 0.2, 0.2, 1)
		elif bar == shield_bar:
			flash_color = Color(0.2, 0.8, 1, 1)
		elif bar == stamina_bar:
			flash_color = Color(0.3, 1, 0.3, 1)
		else:
			flash_color = Color.YELLOW
		
		var tween_color = create_tween()
		tween_color.tween_property(bar, "modulate", flash_color, 0.05)
		tween_color.tween_property(bar, "modulate", original_color, 0.2)
	
	# ✅ Animar el valor suavemente
	var tween_value = create_tween()
	tween_value.set_ease(Tween.EASE_OUT)
	tween_value.set_trans(Tween.TRANS_QUINT)
	tween_value.tween_property(bar, "value", new_value, 0.3)
	
	if bar == health_bar:
		tween_health_bar = tween_value
	elif bar == shield_bar:
		tween_shield_bar = tween_value
	elif bar == stamina_bar:
		tween_stamina_bar = tween_value
	elif bar == experience_bar:
		tween_experience_bar = tween_value
# ==================== MÉTODO CORREGIDO ====================

# ==================== MÉTODO CORREGIDO (SIN set_delay) ====================

# ==================== MÉTODO DEFINITIVAMENTE CORREGIDO ====================

func animate_label_change(label: Label, old_text: String, new_text: String, color: Color = Color.WHITE):
	if not label:
		return
	
	# ✅ Guardar la escala ORIGINAL
	var original_scale = label.scale
	
	# ✅ MATAR TODOS los tweens existentes en este label
	# (Usamos un array para manejar múltiples tweens)
	var tweens = label.get_meta("active_tweens", [])
	for t in tweens:
		if t and t.is_valid():
			t.kill()
	tweens.clear()
	
	# ✅ PRIMERA ANIMACIÓN: Escalar hacia arriba
	var tween_up = create_tween()
	tween_up.set_ease(Tween.EASE_OUT)
	tween_up.set_trans(Tween.TRANS_BACK)
	tween_up.tween_property(label, "scale", original_scale * Vector2(1.2, 1.2), 0.08)
	
	# ✅ SEGUNDA ANIMACIÓN: Volver a escala original (encadenada automáticamente)
	var tween_down = create_tween()
	tween_down.set_ease(Tween.EASE_OUT)
	tween_down.set_trans(Tween.TRANS_BACK)
	tween_down.tween_property(label, "scale", original_scale, 0.12)
	
	# ✅ Guardar referencia de AMBOS tweens
	label.set_meta("active_tweens", [tween_up, tween_down])
	
	# ✅ Cuando termine TODO, limpiar la metadata
	tween_down.finished.connect(func():
		if label and is_instance_valid(label):
			# Asegurar que la escala es exactamente la original
			label.scale = original_scale
			label.set_meta("active_tweens", [])
	)
	
	# ✅ Efecto de color (independiente)
	var tween_color = create_tween()
	var original_color = label.modulate
	tween_color.tween_property(label, "modulate", color, 0.05)
	tween_color.tween_property(label, "modulate", original_color, 0.2)
	
	# ✅ Cambiar texto inmediatamente
	label.text = new_text

# ==================== FUNCIONES DE SEÑALES MEJORADAS ====================

func _on_health_updated(health_value: int):
	if health_label:
		animate_label_change(health_label, health_label.text, str(health_value), Color(1, 0.3, 0.3))
	
	if health_bar and health_bar.value != health_value:
		animate_bar_change(health_bar, health_bar.value, health_value, true)
	
	if health_value < health_delay_value:
		pass
	elif health_value > health_delay_value:
		health_delay_value = health_value
	
	update_health_color(health_value)
	
	if health_value <= 25 and health_value != last_health_value:
		screen_shake_effect(2)
		show_floating_effect("¡Peligro!", Color.RED)
	
	last_health_value = health_value

func _on_shield_updated(shield_value: int):
	if shield_label:
		animate_label_change(shield_label, shield_label.text, str(shield_value), Color(0.3, 0.8, 1))
	
	if shield_bar and shield_bar.value != shield_value:
		animate_bar_change(shield_bar, shield_bar.value, shield_value, true)
	
	update_shield_color(shield_value)
	last_shield_value = shield_value

func _on_stamina_used(amount: float):
	if stamina_bar:
		var new_stamina = max(0, stamina_bar.value - amount)
		animate_bar_change(stamina_bar, stamina_bar.value, new_stamina, true)
		
		var tween = create_tween()
		tween.set_loops(2)
		tween.tween_property(stamina_bar, "modulate", Color(1, 1, 1), 0.05)
		tween.tween_property(stamina_bar, "modulate", Color(0.3, 0.8, 1.0), 0.05)
		
		show_floating_number("-%.0f" % amount, Vector2(stamina_bar.global_position.x, stamina_bar.global_position.y), Color(0.3, 0.8, 1))
	
	flash_stamina_bar()

func _on_money_updated(amount: int):
	if money_label:
		money_label.text = "$%d" % amount

func _on_global_money_updated(amount: int):
	if money_label:
		var old_amount = int(money_label.text.trim_prefix("$"))
		var new_text = "$%d" % amount
		
		if amount > old_amount:
			animate_label_change(money_label, money_label.text, new_text, Color.YELLOW)
			show_floating_number("+%d" % (amount - old_amount), money_label.global_position, Color.YELLOW)
		elif amount < old_amount:
			animate_label_change(money_label, money_label.text, new_text, Color.RED)
			show_floating_number("-%d" % (old_amount - amount), money_label.global_position, Color.RED)
		else:
			money_label.text = new_text

func _on_damage_updated(total_damage: int):
	if damage_label:
		animate_label_change(damage_label, damage_label.text, "Daño: %d" % total_damage, Color(1, 0.5, 0))
		
		var tween = create_tween()
		tween.set_loops(3)
		tween.tween_property(damage_label, "modulate", Color(1, 1, 0, 1), 0.1)
		tween.tween_property(damage_label, "modulate", Color(1, 0.5, 0, 1), 0.1)

func _on_weapon_changed(slot: int, weapon_data: Dictionary):
	current_weapon_data = weapon_data
	
	if weapon_name_label:
		var weapon_name = weapon_data.get("name", "Sin arma")
		var weapon_level = weapon_data.get("level", 1)
		var new_text = "%s (Nvl %d)" % [weapon_name, weapon_level]
		
		animate_label_change(weapon_name_label, weapon_name_label.text, new_text, Color.CYAN)
		
		var original_scale = weapon_name_label.scale
		var tween = create_tween()
		tween.tween_property(weapon_name_label, "scale", original_scale * Vector2(1.3, 1.3), 0.1)
		tween.tween_property(weapon_name_label, "scale", original_scale, 0.2)
	
	if player_node:
		if player_node.has_method("get_current_ammo"):
			var current_ammo = player_node.get_current_ammo()
			var max_ammo = weapon_data.get("max_ammo", 0)
			_on_ammo_updated(current_ammo, max_ammo)
		
		if player_node.has_method("get_reserve_ammo"):
			var reserve = player_node.get_reserve_ammo()
			_on_reserve_ammo_updated(reserve, weapon_data.get("weapon_type", 0))
	
	update_experience_display()

func _on_ammo_updated(ammo_value: int, max_ammo_value: int):
	var new_text = "%d/%d" % [ammo_value, current_reserve_ammo]
	
	if ammo_label:
		# ✅ SOLO animar si el valor CAMBIÓ
		if ammo_value != last_ammo_value:
			var flash_color = Color.WHITE
			
			if ammo_value < last_ammo_value:
				flash_color = Color.YELLOW
				recoil_effect_on_ammo()
			elif ammo_value > last_ammo_value:
				flash_color = Color.GREEN
				show_floating_effect("¡RECARGADO!", Color.GREEN, ammo_label.global_position)
			
			animate_label_change(ammo_label, ammo_label.text, new_text, flash_color)
		else:
			# Sin cambio, solo actualizar texto
			ammo_label.text = new_text
		
		update_ammo_color(ammo_value, max_ammo_value)
	
	last_ammo_value = ammo_value

func _on_reserve_ammo_updated(reserve_ammo_value: int, weapon_type: int):
	print("🔫 RESERVA ACTUALIZADA: ", reserve_ammo_value, " (anterior: ", last_reserve_ammo, ")")
	
	current_reserve_ammo = reserve_ammo_value
	
	if ammo_label and player_node and player_node.has_method("get_current_ammo"):
		var current_ammo = player_node.get_current_ammo()
		var new_text = "%d/%d" % [current_ammo, reserve_ammo_value]
		
		# ✅ Solo animar si cambió
		if reserve_ammo_value != last_reserve_ammo:
			animate_label_change(ammo_label, ammo_label.text, new_text, Color.CYAN)
		else:
			ammo_label.text = new_text
		
		update_ammo_color(current_ammo, current_weapon_data.get("max_ammo", 100))
	
	if reserve_ammo_label:
		reserve_ammo_label.hide()
	
	update_reserve_ammo_color(reserve_ammo_value)
	last_reserve_ammo = reserve_ammo_value

func _on_weapon_level_up(weapon_id: int, new_level: int):
	var current_weapon_id = current_weapon_data.get("weapon_type", -1)
	
	if current_weapon_id == weapon_id or current_weapon_id == -1:
		if not is_showing_level_up:
			show_enhanced_level_up_effect(new_level)
			update_experience_display()
			
			if weapon_name_label:
				var weapon_name = current_weapon_data.get("name", "Sin arma")
				var new_text = "%s (Nvl %d)" % [weapon_name, new_level]
				animate_label_change(weapon_name_label, weapon_name_label.text, new_text, Color.YELLOW)

func _on_weapon_experience_gained(weapon_id: int, exp_gained: int):
	var current_weapon_id = _get_current_weapon_id()
	
	if current_weapon_id == weapon_id:
		if exp_gained > 0:
			show_experience_gain(exp_gained)
			update_experience_display()

func _get_current_weapon_id() -> int:
	if not current_weapon_data.is_empty():
		return current_weapon_data.get("weapon_type", -1)
	
	if player_node and player_node.has_method("get_current_weapon"):
		var weapon = player_node.get_current_weapon()
		if not weapon.is_empty():
			return weapon.get("weapon_type", -1)
	
	return -1

func update_experience_display():
	if not weapon_level_system or not is_instance_valid(weapon_level_system):
		set_default_experience_display()
		return
	
	var weapon_id = _get_current_weapon_id()
	if weapon_id == -1:
		set_default_experience_display()
		return
	
	var stats = weapon_level_system.get_weapon_stats(weapon_id)
	
	var level = stats.get("level", 1)
	var experience = stats.get("experience", 0)
	var required_exp = stats.get("required_exp", 100)
	
	if experience_bar and experience_bar.value != experience:
		animate_bar_change(experience_bar, experience_bar.value, experience, true)
		experience_bar.max_value = required_exp
		update_experience_color_enhanced(float(experience) / float(required_exp))
		
		if experience > current_weapon_exp:
			var exp_gained = experience - current_weapon_exp
			show_floating_number("+%d" % exp_gained, Vector2(experience_bar.global_position.x, experience_bar.global_position.y - 20), Color.GREEN)
	
	if level_label and level != current_weapon_level:
		animate_label_change(level_label, level_label.text, "Nvl %d" % level, Color.YELLOW)
		
		if level > current_weapon_level:
			play_level_up_effect_on_bar()
	
	current_weapon_level = level
	current_weapon_exp = experience
	current_weapon_required_exp = required_exp

func set_default_experience_display():
	if experience_bar:
		experience_bar.value = 0
		experience_bar.max_value = 100
		experience_bar.modulate = Color.GRAY
	if level_label:
		level_label.text = "Nvl 1"

func update_experience_color_enhanced(progress: float):
	if not experience_bar:
		return
	
	if progress < 0.25:
		experience_bar.modulate = Color.RED
	elif progress < 0.5:
		experience_bar.modulate = Color(1, 0.5, 0)
	elif progress < 0.75:
		experience_bar.modulate = Color.YELLOW
	elif progress < 0.9:
		experience_bar.modulate = Color(0, 1, 0)
	else:
		experience_bar.modulate = Color(0, 1, 1)

func update_health_color(health_value: int):
	if health_bar:
		if health_value <= 25:
			health_bar.modulate = Color.RED
		elif health_value <= 50:
			health_bar.modulate = Color.YELLOW
		else:
			health_bar.modulate = Color.GREEN

func update_shield_color(shield_value: int):
	if shield_bar:
		if shield_value <= 0:
			shield_bar.modulate = Color.GRAY
		else:
			shield_bar.modulate = Color.CYAN

func update_ammo_color(ammo_value: int, max_ammo_value: int):
	if ammo_label:
		if ammo_value <= 0:
			ammo_label.modulate = Color.RED
		elif ammo_value <= max_ammo_value * 0.3:
			ammo_label.modulate = Color.YELLOW
		else:
			ammo_label.modulate = Color.WHITE

func update_reserve_ammo_color(reserve_ammo_value: int):
	if reserve_ammo_label:
		if reserve_ammo_value <= 0:
			reserve_ammo_label.modulate = Color.RED
		elif reserve_ammo_value <= 30:
			reserve_ammo_label.modulate = Color.YELLOW
		else:
			reserve_ammo_label.modulate = Color.WHITE

func flash_stamina_bar() -> void:
	if not stamina_bar:
		return
	
	var tween = create_tween()
	var original_color = stamina_bar.modulate
	
	tween.tween_property(stamina_bar, "modulate", Color.RED, 0.1)
	tween.tween_property(stamina_bar, "modulate", original_color, 0.1)
	tween.tween_property(stamina_bar, "modulate", Color.RED, 0.1)
	tween.tween_property(stamina_bar, "modulate", original_color, 0.1)

# ==================== NUEVOS EFECTOS JUICY ====================

func recoil_effect_on_ammo():
	if ammo_label:
		var original_position = ammo_label.position
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(ammo_label, "position", original_position + Vector2(5, 0), 0.05)
		tween.tween_property(ammo_label, "position", original_position, 0.1)
		
		for i in range(2):
			tween.tween_property(ammo_label, "position", original_position + Vector2(-2, 0), 0.02)
			tween.tween_property(ammo_label, "position", original_position + Vector2(2, 0), 0.02)
		tween.tween_property(ammo_label, "position", original_position, 0.05)

func screen_shake_effect(intensity: float = 5):
	if ui_container:
		var original_position = ui_container.position
		var tween = create_tween()
		for i in range(intensity):
			var offset_x = randf_range(-3, 3)
			var offset_y = randf_range(-2, 2)
			tween.tween_property(ui_container, "position", original_position + Vector2(offset_x, offset_y), 0.02)
		tween.tween_property(ui_container, "position", original_position, 0.1)

func show_floating_number(text: String, position: Vector2, color: Color):
	var floating_label = Label.new()
	floating_label.text = text
	floating_label.add_theme_font_size_override("font_size", 32)
	floating_label.add_theme_color_override("font_color", color)
	floating_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	floating_label.add_theme_constant_override("shadow_offset_x", 2)
	floating_label.add_theme_constant_override("shadow_offset_y", 2)
	floating_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	floating_label.position = position - Vector2(50, 0)
	floating_label.size = Vector2(100, 40)
	floating_label.z_index = 150
	
	add_child(floating_label)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(floating_label, "position", floating_label.position + Vector2(0, -50), 1.0)
	tween.tween_property(floating_label, "modulate:a", 0, 1.0)
	tween.tween_callback(floating_label.queue_free)

func show_floating_effect(text: String, color: Color, position: Vector2 = Vector2.ZERO):
	var effect_label = Label.new()
	effect_label.text = text
	effect_label.add_theme_font_size_override("font_size", 28)
	effect_label.add_theme_color_override("font_color", color)
	effect_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	effect_label.add_theme_constant_override("shadow_offset_x", 2)
	effect_label.add_theme_constant_override("shadow_offset_y", 2)
	effect_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	var target_pos = position if position != Vector2.ZERO else get_viewport().get_visible_rect().size / 2
	effect_label.position = target_pos - Vector2(100, 0)
	effect_label.size = Vector2(200, 50)
	effect_label.z_index = 150
	
	add_child(effect_label)
	
	var tween = create_tween()
	tween.set_parallel(true)
	effect_label.scale = Vector2(0.5, 0.5)
	tween.tween_property(effect_label, "scale", Vector2(1.2, 1.2), 0.2)
	tween.tween_property(effect_label, "scale", Vector2(1.0, 1.0), 0.1)
	tween.tween_property(effect_label, "position", effect_label.position + Vector2(0, -30), 0.5)
	tween.tween_property(effect_label, "modulate:a", 0, 1.0)
	tween.tween_callback(effect_label.queue_free)

func play_level_up_effect_on_bar():
	if experience_bar:
		var original_color = experience_bar.modulate
		var tween = create_tween()
		tween.set_loops(4)
		tween.tween_property(experience_bar, "modulate", Color(1, 1, 0, 1), 0.1)
		tween.tween_property(experience_bar, "modulate", original_color, 0.1)
		
		for i in range(5):
			await get_tree().create_timer(0.05).timeout
			show_floating_effect("✨", Color.YELLOW, experience_bar.global_position)

func show_enhanced_level_up_effect(new_level: int):
	is_showing_level_up = true
	
	screen_shake_effect(3)
	
	if level_up_label:
		level_up_label.text = "¡NIVEL %d!" % new_level
		level_up_label.show()
		
		var tween = create_tween()
		tween.set_parallel(true)
		
		level_up_label.scale = Vector2(0.5, 0.5)
		tween.tween_property(level_up_label, "scale", Vector2(1.5, 1.5), 0.2)
		tween.tween_property(level_up_label, "scale", Vector2(1.0, 1.0), 0.1)
		
		level_up_label.modulate = Color(1, 1, 1, 0)
		tween.tween_property(level_up_label, "modulate", Color(1, 1, 0, 1), 0.2)
		tween.tween_interval(1.5)
		tween.tween_property(level_up_label, "modulate", Color(1, 1, 0, 0), 0.3)
		tween.tween_callback(_hide_level_up_label)
		
		for i in range(8):
			var angle = i * PI * 2 / 8
			var offset = Vector2(cos(angle), sin(angle)) * 50
			show_floating_effect("⭐", Color.YELLOW, level_up_label.global_position + offset)
	
	if level_label:
		var original_color = level_label.modulate
		var tween = create_tween()
		tween.set_loops(3)
		tween.tween_property(level_label, "modulate", Color(1, 1, 0, 1), 0.1)
		tween.tween_property(level_label, "modulate", original_color, 0.1)

func _hide_level_up_label():
	if level_up_label:
		level_up_label.hide()
		is_showing_level_up = false

func show_experience_gain(exp_gained: int):
	if experience_gain_label:
		experience_gain_label.text = "+%d EXP" % exp_gained
		experience_gain_label.show()
		
		var tween = create_tween()
		experience_gain_label.modulate = Color(1, 1, 1, 0)
		tween.tween_property(experience_gain_label, "modulate", Color(0, 1, 0, 1), 0.3)
		tween.tween_interval(2.0)
		tween.tween_property(experience_gain_label, "modulate", Color(0, 1, 0, 0), 0.5)
		tween.tween_callback(_hide_experience_gain)
		
		if experience_timer:
			experience_timer.start(3.0)

func _hide_experience_gain():
	if experience_gain_label:
		experience_gain_label.hide()

func _on_money_gained(amount: int):
	if money_gain_label:
		money_gain_label.text = "+$%d" % amount
		money_gain_label.show()
		is_showing_money_gain = true
		
		var tween = create_tween()
		money_gain_label.modulate = Color(1, 1, 1, 0)
		tween.tween_property(money_gain_label, "modulate", Color(1, 1, 0, 1), 0.3)
		tween.tween_interval(2.0)
		tween.tween_property(money_gain_label, "modulate", Color(1, 1, 0, 0), 0.5)
		tween.tween_callback(_hide_money_gain)
		
		if money_timer:
			money_timer.start(3.0)

func _hide_money_gain():
	if money_gain_label:
		money_gain_label.hide()
		is_showing_money_gain = false

func force_experience_update():
	update_experience_display()

func force_complete_ui_update():
	force_initial_update()

func debug_ui_status():
	print("\n=== 🎮 DEBUG PLAYER UI ===")
	print("Player conectado: ", player_node != null)
	print("WeaponLevelSystem: ", weapon_level_system != null)
	print("Arma actual: ", current_weapon_data.get("name", "Ninguna"))
	if PlayerState:
		print("Stamina actual: ", PlayerState.stamina, "/", PlayerState.max_stamina)
	print("==========================\n")

func debug_weapon_levels():
	if not weapon_level_system:
		return
	
	print("\n=== 📊 NIVELES DE ARMAS ===")
	var all_stats = weapon_level_system.get_all_weapon_stats()
	for weapon_id in all_stats:
		var stats = all_stats[weapon_id]
		print("   🔫 Arma ", weapon_id, ": Nvl ", stats.level)
	print("==========================\n")

func show_damage_feedback(damage: int):
	if ui_container:
		var original_color = ui_container.modulate
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(ui_container, "modulate", Color(1, 0.3, 0.3, 1), 0.05)
		tween.tween_property(ui_container, "modulate", original_color, 0.2)
	
	if health_bar:
		animate_bar_change(health_bar, health_bar.value, health_bar.value - damage, true)
		screen_shake_effect(2)
	
	_show_simple_damage_number(damage)
	
	if health_bar_delay:
		var tween = create_tween()
		tween.tween_property(health_bar_delay, "modulate", Color(1, 0, 0, 0.8), 0.1)
		tween.tween_property(health_bar_delay, "modulate", Color(1, 0.3, 0.3, 0.5), 0.3)

func show_damage_from_effects(damage: int):
	show_damage_feedback(damage)

func _show_simple_damage_number(damage: int):
	var damage_label_node = Label.new()
	damage_label_node.text = "-%d" % damage
	damage_label_node.add_theme_font_size_override("font_size", 48)
	damage_label_node.add_theme_color_override("font_color", Color(1, 0, 0, 1))
	damage_label_node.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
	damage_label_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	if health_bar:
		var health_bar_pos = health_bar.global_position
		damage_label_node.position = Vector2(health_bar_pos.x + 100, health_bar_pos.y - 30)
	else:
		damage_label_node.position = Vector2(100, 100)
	
	damage_label_node.size = Vector2(100, 50)
	damage_label_node.z_index = 100
	add_child(damage_label_node)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(damage_label_node, "position", damage_label_node.position + Vector2(0, -50), 1.0)
	tween.tween_property(damage_label_node, "modulate:a", 0, 1.0)
	tween.tween_callback(damage_label_node.queue_free)

func show_healing_feedback(amount: int):
	_flash_ui_green()
	_show_healing_number(amount)
	_flash_health_bar_green()
	
	if health_bar_delay:
		var tween = create_tween()
		tween.tween_property(health_bar_delay, "modulate", Color(0.3, 1, 0.3, 0.8), 0.1)
		tween.tween_property(health_bar_delay, "modulate", Color(1, 0.3, 0.3, 0.5), 0.3)

func show_healing_from_effects(amount: int):
	show_healing_feedback(amount)

func _flash_ui_green():
	if ui_container:
		var original_color = ui_container.modulate
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(ui_container, "modulate", Color(0.5, 1, 0.5, 1), 0.1)
		tween.tween_property(ui_container, "modulate", original_color, 0.3)

func _show_healing_number(amount: int):
	var heal_label_node = Label.new()
	heal_label_node.text = "+%d" % amount
	heal_label_node.add_theme_font_size_override("font_size", 48)
	heal_label_node.add_theme_color_override("font_color", Color(0.3, 1, 0.3, 1))
	heal_label_node.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
	heal_label_node.add_theme_constant_override("shadow_offset_x", 3)
	heal_label_node.add_theme_constant_override("shadow_offset_y", 3)
	heal_label_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	if health_bar:
		var health_bar_pos = health_bar.global_position
		heal_label_node.position = Vector2(health_bar_pos.x + 100, health_bar_pos.y - 40)
	else:
		heal_label_node.position = Vector2(100, 100)
	
	heal_label_node.size = Vector2(100, 50)
	heal_label_node.z_index = 100
	add_child(heal_label_node)
	
	heal_label_node.scale = Vector2(0.5, 0.5)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(heal_label_node, "scale", Vector2(1.2, 1.2), 0.1)
	tween.tween_property(heal_label_node, "scale", Vector2(1.0, 1.0), 0.1)
	tween.tween_property(heal_label_node, "position", heal_label_node.position + Vector2(0, -60), 1.0)
	tween.tween_property(heal_label_node, "modulate:a", 0, 1.0)
	tween.tween_callback(heal_label_node.queue_free)

func _flash_health_bar_green():
	if health_bar:
		var original_color = health_bar.modulate
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(health_bar, "modulate", Color(0.3, 1, 0.3, 1), 0.1)
		tween.tween_property(health_bar, "modulate", original_color, 0.3)

func connect_to_player_for_damage():
	if not player_node:
		find_player_and_systems()
	
	if player_node and player_node.has_signal("player_damage_updated"):
		if not player_node.player_damage_updated.is_connected(_on_player_damage_updated):
			player_node.player_damage_updated.connect(_on_player_damage_updated)

func _on_player_damage_updated(damage: int):
	show_damage_feedback(damage)

func _on_player_stats_updated():
	force_initial_update()

func _on_target_acquired(target_name: String, target_health: int, max_health: int):
	if target_panel:
		target_name_label.text = target_name
		current_target_health = target_health
		current_target_max_health = max_health
		
		target_health_bar.max_value = max_health
		target_health_bar.value = target_health
		target_health_label.text = "%d/%d" % [target_health, max_health]
		
		target_health_bar.modulate = Color.RED
		
		_show_target_panel_with_effect()
		
		await get_tree().create_timer(0.15).timeout
		_pulse_target_panel()

func _on_target_updated(target_health: int):
	if target_panel:
		current_target_health = target_health
		target_health_bar.value = target_health
		target_health_label.text = "%d/%d" % [target_health, current_target_max_health]
		
		if target_health < current_target_max_health * 0.3:
			var tween = create_tween()
			tween.tween_property(target_health_bar, "modulate", Color(1.0, 0.3, 0.3), 0.2)
			tween.tween_property(target_health_bar, "modulate", Color.RED, 0.2)

func _on_target_lost():
	if target_panel and target_panel.visible:
		_hide_target_panel_with_effect()
		current_target_health = 0
		current_target_max_health = 0

func update_wave_timer(time_left: float, total_time: float):
	if timer_label:
		var time_int = int(time_left)
		var new_text = "Tiempo: " + str(time_int) + "s"
		
		if time_left <= 10 and time_left > 0:
			animate_label_change(timer_label, timer_label.text, new_text, Color.RED)
			if int(time_left) % 2 == 0:
				screen_shake_effect(1)
		else:
			timer_label.text = new_text
			timer_label.modulate = Color.WHITE

func update_wave_enemies(remaining: int, total: int):
	if enemies_label:
		var new_text = "Enemigos: " + str(remaining) + " / " + str(total)
		
		if remaining <= 3 and remaining > 0:
			animate_label_change(enemies_label, enemies_label.text, new_text, Color.RED)
		else:
			enemies_label.text = new_text

func update_wave_number(wave: int, cycle: int):
	if wave_label:
		wave_label.text = "Oleada: " + str(wave) + " (Ciclo " + str(cycle) + ")"

func setup_crosshair():
	if not player_node:
		find_player_and_systems()
		await get_tree().process_frame
	
	if player_node and player_node.has_signal("crosshair_color_changed"):
		if not player_node.crosshair_color_changed.is_connected(_on_crosshair_color_changed):
			player_node.crosshair_color_changed.connect(_on_crosshair_color_changed)
	
	_find_crosshair_node()

func _find_crosshair_node():
	var crosshair = get_node_or_null("GunBase/Mira")
	
	if not crosshair:
		crosshair = find_child("Mira", true, false)
	
	if crosshair:
		set_meta("crosshair_node", crosshair)

func _on_crosshair_color_changed(color: Color):
	var crosshair = get_meta("crosshair_node", null)
	
	if not crosshair:
		_find_crosshair_node()
		crosshair = get_meta("crosshair_node", null)
	
	if crosshair:
		if crosshair is TextureRect:
			crosshair.modulate = color
		elif crosshair is Sprite2D:
			crosshair.modulate = color
		elif crosshair is Control:
			crosshair.self_modulate = color

func show_death_effect():
	if is_death_effect_active:
		return
	
	is_death_effect_active = true
	
	death_overlay = ColorRect.new()
	death_overlay.color = Color(0.8, 0, 0, 0)
	death_overlay.size = get_viewport().get_visible_rect().size
	death_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	death_overlay.z_index = 100
	add_child(death_overlay)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(death_overlay, "color", Color(0.8, 0, 0, 0.5), 0.1)
	tween.tween_property(death_overlay, "color", Color(0.8, 0, 0, 0), 0.3)
	tween.tween_property(death_overlay, "color", Color(0.8, 0, 0, 0.3), 0.1)
	tween.tween_property(death_overlay, "color", Color(0.8, 0, 0, 0), 0.5)
	
	if health_bar_delay:
		var original_health_color = health_bar_delay.modulate
		var health_tween = create_tween()
		health_tween.tween_property(health_bar_delay, "modulate", Color(1, 0, 0, 0.8), 0.2)
		health_tween.tween_property(health_bar_delay, "modulate", original_health_color, 1.0)

func show_death_message(text: String = "YOU DIED"):
	death_message_label = Label.new()
	death_message_label.text = text
	death_message_label.add_theme_font_size_override("font_size", 96)
	death_message_label.add_theme_color_override("font_color", Color(1, 0, 0, 0))
	death_message_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	death_message_label.add_theme_constant_override("shadow_offset_x", 4)
	death_message_label.add_theme_constant_override("shadow_offset_y", 4)
	death_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	var viewport_size = get_viewport().get_visible_rect().size
	death_message_label.position = Vector2(viewport_size.x / 2 - 300, viewport_size.y / 2 - 100)
	death_message_label.size = Vector2(600, 100)
	death_message_label.z_index = 101
	
	add_child(death_message_label)
	_animate_death_message_letter_by_letter(text)
	_pause_delay_bars_temporarily()

func _animate_death_message_letter_by_letter(full_text: String):
	death_message_label.text = ""
	var tween = create_tween()
	tween.set_parallel(false)
	
	for i in range(full_text.length() + 1):
		var current_text = full_text.substr(0, i)
		tween.tween_callback(func(): death_message_label.text = current_text)
		tween.tween_interval(0.05)
	
	tween.tween_interval(2.0)
	tween.tween_property(death_message_label, "modulate:a", 0, 0.5)
	tween.tween_callback(func(): 
		if death_message_label:
			death_message_label.queue_free()
		is_death_effect_active = false
	)

func _pause_delay_bars_temporarily():
	var original_speed = delay_follow_speed
	delay_follow_speed = 0
	await get_tree().create_timer(1.0).timeout
	delay_follow_speed = original_speed

func show_money_loss(amount: int):
	if amount <= 0:
		return
	
	var money_loss_label = Label.new()
	money_loss_label.text = "-$%d" % amount
	money_loss_label.add_theme_font_size_override("font_size", 48)
	money_loss_label.add_theme_color_override("font_color", Color(1, 0.8, 0, 1))
	money_loss_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	money_loss_label.add_theme_constant_override("shadow_offset_x", 3)
	money_loss_label.add_theme_constant_override("shadow_offset_y", 3)
	money_loss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	money_loss_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	money_loss_label.z_index = 102
	
	var viewport_size = get_viewport().get_visible_rect().size
	money_loss_label.position = Vector2(viewport_size.x / 2 - 200, viewport_size.y / 2 + 50)
	money_loss_label.size = Vector2(400, 100)
	
	add_child(money_loss_label)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(money_loss_label, "position", money_loss_label.position + Vector2(0, -100), 1.5)
	tween.tween_property(money_loss_label, "modulate:a", 0, 1.5)
	tween.tween_callback(money_loss_label.queue_free)

func is_respawn_menu_visible() -> bool:
	return respawn_menu_visible

func _respawn_player():
	GLOBAL.current_game_mode = GLOBAL.GameMode.RESPAWN
	if BucleManager: 
		BucleManager.set_respawning(true)
	get_tree().current_scene.respawn_player()

func _load_saved_game():
	GLOBAL.current_game_mode = GLOBAL.GameMode.LOADED_GAME
	SaveSystem.quick_load()

func show_respawn_effect():
	var white_overlay = ColorRect.new()
	white_overlay.color = Color(1, 1, 1, 0)
	white_overlay.size = get_viewport().get_visible_rect().size
	add_child(white_overlay)
	
	var tween = create_tween()
	tween.tween_property(white_overlay, "color", Color(1, 1, 1, 0.8), 0.1)
	tween.tween_property(white_overlay, "color", Color(1, 1, 1, 0), 0.3)
	tween.tween_callback(white_overlay.queue_free)

func start_invincibility_flash(duration: float):
	if has_node("InvincibilityFlash"):
		var flash = $InvincibilityFlash
		flash.modulate.a = 0.3
		var tween = create_tween()
		tween.set_loops()
		tween.tween_property(flash, "modulate:a", 0.7, 0.2)
		tween.tween_property(flash, "modulate:a", 0.3, 0.2)
		await get_tree().create_timer(duration).timeout
		tween.kill()
		flash.modulate.a = 0.0

func stop_invincibility_flash():
	if has_node("InvincibilityFlash"):
		$InvincibilityFlash.modulate.a = 0.0

func clear_death_effects():
	Engine.time_scale = 1.0
	if has_node("DeathMessage"):
		$DeathMessage.hide()

func trigger_death_delay_bars_effect():
	if health_bar_delay and health_bar:
		var target_value = 0.0
		var tween = create_tween()
		tween.set_parallel(false)
		tween.tween_property(self, "health_delay_value", target_value, 2.0)
		tween.tween_callback(func():
			if health_bar_delay:
				health_bar_delay.modulate = Color(1, 1, 1, 1)
				var flash_tween = create_tween()
				flash_tween.tween_property(health_bar_delay, "modulate", Color(1, 0.3, 0.3, 0.5), 0.2)
		)
	
	if stamina_bar_delay and stamina_bar:
		var target_value = 0.0
		var tween = create_tween()
		tween.set_parallel(false)
		tween.tween_property(self, "stamina_delay_value", target_value, 2.0)

func show_item_prompt(item_data: Dictionary, can_pickup: bool = false, position_offset: Vector2 = Vector2.ZERO):
	if not item_prompt_container:
		return
	
	item_prompt_container.show()
	item_prompt_container.visible = true
	item_prompt_container.z_index = 200
	
	_display_item_from_data(item_data, can_pickup)
	_animate_item_prompt()
	
	item_prompt_container.modulate.a = 1.0

func hide_item_prompt():
	if item_prompt_container and item_prompt_container.visible:
		item_prompt_container.hide()

func is_item_prompt_visible() -> bool:
	return item_prompt_container and item_prompt_container.visible

func update_item_prompt_position(new_position: Vector2):
	if item_prompt_container and item_prompt_container.visible:
		var viewport_size = get_viewport().get_visible_rect().size
		var prompt_size = item_prompt_container.size
		
		var x = clamp(new_position.x + 20, 0, viewport_size.x - prompt_size.x)
		var y = clamp(new_position.y + 20, 0, viewport_size.y - prompt_size.y)
		
		item_prompt_container.position = Vector2(x, y)

func _display_item_from_data(item_data: Dictionary, can_pickup: bool):
	if not item_prompt_container:
		return
	
	item_name_label.text = item_data.get("name", "Objeto desconocido")
	
	var item_type = item_data.get("type", "unknown")
	if item_type_label:
		item_type_label.text = "%s %s" % [_get_type_icon(item_type), _get_type_display_name(item_type)]
		item_type_label.show()
	
	if item_type == "weapon":
		_show_weapon_stats_in_prompt(item_data)
	elif item_type == "consumable":
		_show_consumable_stats_in_prompt(item_data)
	else:
		_hide_advanced_stats()
		item_description_label.text = item_data.get("description", "")
		item_description_label.show()
	
	var value = item_data.get("value", 0)
	if item_value_label and value > 0:
		item_value_label.text = "$%d" % value
		item_value_label.show()
	elif item_value_label:
		item_value_label.hide()
	
	var texture_path = item_data.get("texture", "")
	if item_icon and texture_path and ResourceLoader.exists(texture_path):
		var texture = load(texture_path)
		if texture:
			item_icon.texture = texture
			item_icon.show()
	elif item_icon:
		item_icon.hide()
	
	if can_pickup:
		item_can_pickup_label.text = "[E] RECOGER"
		item_can_pickup_label.modulate = Color.GREEN
	elif item_data.get("from_inventory", false):
		item_can_pickup_label.text = "[Click] USAR / EQUIPAR"
		item_can_pickup_label.modulate = Color.YELLOW
	else:
		item_can_pickup_label.text = "[No disponible]"
		item_can_pickup_label.modulate = Color.RED
	
	item_prompt_container.show()

func _show_target_panel_with_effect():
	if not target_panel:
		return
	
	target_panel.show()
	target_panel.visible = true
	
	var tween = create_tween()
	tween.set_parallel(true)
	
	target_panel.scale = Vector2(0.8, 0.8)
	tween.tween_property(target_panel, "scale", Vector2(1.0, 1.0), 0.15)
	
	target_panel.modulate.a = 0
	tween.tween_property(target_panel, "modulate:a", 1.0, 0.1)

func _hide_target_panel_with_effect():
	if not target_panel or not target_panel.visible:
		return
	
	var tween = create_tween()
	tween.set_parallel(true)
	
	tween.tween_property(target_panel, "scale", Vector2(0.8, 0.8), 0.15)
	tween.tween_property(target_panel, "modulate:a", 0, 0.1)
	
	tween.tween_callback(func():
		if target_panel:
			target_panel.hide()
			target_panel.visible = false
			target_panel.modulate.a = 1.0
			target_panel.scale = Vector2(1.0, 1.0)
	)

func _pulse_target_panel():
	if not target_panel or not target_panel.visible:
		return
	
	var tween = create_tween()
	tween.set_parallel(true)
	
	var original_scale = target_panel.scale
	tween.tween_property(target_panel, "scale", original_scale * 1.05, 0.1)
	tween.tween_property(target_panel, "scale", original_scale, 0.1)
	
	var original_color = target_panel.modulate
	target_panel.modulate = Color(1, 1, 0.5, 1)
	tween.tween_property(target_panel, "modulate", original_color, 0.2)

func _on_pickup_detected(item_name: String, item_description: String, can_pickup: bool):
	if not item_prompt_container:
		return
	
	var item_id = _find_item_id_by_name(item_name)
	var item_data = {}
	
	if item_id != -1:
		item_data = _get_item_data_from_database(item_id)
	
	item_name_label.text = item_name
	
	if not item_data.is_empty():
		var item_type = item_data.get("type", "unknown")
		
		if item_type_label:
			item_type_label.text = "%s %s" % [_get_type_icon(item_type), _get_type_display_name(item_type)]
			item_type_label.show()
		
		if item_type == "weapon":
			_show_weapon_stats_in_prompt(item_data)
		else:
			_show_consumable_stats_in_prompt(item_data)
		
		var value = item_data.get("value", 0)
		if item_value_label and value > 0:
			item_value_label.text = "$%d" % value
			item_value_label.show()
		
		_set_item_icon_in_prompt(item_data)
	else:
		_hide_advanced_stats()
		item_description_label.text = item_description
		item_description_label.show()
	
	if can_pickup:
		item_can_pickup_label.text = "[E] RECOGER"
		item_can_pickup_label.modulate = Color.GREEN
	else:
		item_can_pickup_label.text = "[No disponible]"
		item_can_pickup_label.modulate = Color.RED
	
	item_prompt_container.show()
	_animate_item_prompt()

func _on_pickup_lost():
	if item_prompt_container:
		item_prompt_container.hide()

# ==================== FUNCIONES EXISTENTES DE ITEMS ====================

func _on_item_nearby_detected(item_name: String, item_description: String, can_pickup: bool):
	if not item_prompt_container:
		return
	
	var item_id = _find_item_id_by_name(item_name)
	var item_data = {}
	
	if item_id != -1:
		item_data = _get_item_data_from_database(item_id)
	
	item_name_label.text = item_name
	
	if not item_data.is_empty():
		var item_type = item_data.get("type", "unknown")
		
		if item_type_label:
			item_type_label.text = "%s %s" % [_get_type_icon(item_type), _get_type_display_name(item_type)]
			item_type_label.show()
		
		if item_type == "weapon":
			_show_weapon_stats_in_prompt(item_data)
		else:
			_show_consumable_stats_in_prompt(item_data)
		
		var value = item_data.get("value", 0)
		if item_value_label and value > 0:
			item_value_label.text = "$%d" % value
			item_value_label.show()
		elif item_value_label:
			item_value_label.hide()
		
		_set_item_icon_in_prompt(item_data)
	else:
		_hide_advanced_stats()
		item_description_label.text = item_description
		item_description_label.show()
	
	if can_pickup:
		item_can_pickup_label.text = "[E] RECOGER"
		item_can_pickup_label.modulate = Color.GREEN
	else:
		item_can_pickup_label.text = "[No disponible]"
		item_can_pickup_label.modulate = Color.RED
	
	item_prompt_container.show()
	_animate_item_prompt()

func _on_item_nearby_lost():
	if item_prompt_container:
		item_prompt_container.hide()

func _find_item_id_by_name(item_name: String) -> int:
	var item_db = _get_item_database_reference()
	if not item_db:
		return -1
	
	if item_db.has_method("find_item_id_by_name"):
		return item_db.find_item_id_by_name(item_name)
	
	if "ITEM_DATA" in item_db:
		for id in item_db.ITEM_DATA:
			if item_db.ITEM_DATA[id].get("name") == item_name:
				return id
	
	return -1

func _get_item_data_from_database(item_id: int) -> Dictionary:
	var item_db = _get_item_database_reference()
	if not item_db:
		return {}
	
	if item_db.has_method("get_item_data"):
		return item_db.get_item_data(item_id)
	
	if "ITEM_DATA" in item_db:
		var data = item_db.ITEM_DATA.get(item_id, {})
		if not data.is_empty():
			return data.duplicate()
	
	return {}

func _get_item_database_reference():
	var item_db = get_node_or_null("/root/ItemDatabase")
	if item_db:
		return item_db
	
	item_db = get_tree().get_first_node_in_group("ItemDatabase")
	if item_db:
		return item_db
	
	item_db = get_tree().root.find_child("ItemDatabase", true, false)
	if item_db:
		return item_db
	
	var item_db_path = "res://Resource/scripts/Systems/ItemDatabase.gd"
	if ResourceLoader.exists(item_db_path):
		var script = load(item_db_path)
		if script:
			return script.new()
	
	return null

func _get_type_icon(item_type: String) -> String:
	var icons = {
		"weapon": "🔫",
		"consumable": "💊",
		"weapon_upgrade": "⚡"
	}
	return icons.get(item_type, "❓")

func _get_type_display_name(item_type: String) -> String:
	var names = {
		"weapon": "ARMA",
		"consumable": "CONSUMIBLE",
		"weapon_upgrade": "MEJORA"
	}
	return names.get(item_type, item_type.to_upper())

func _show_weapon_stats_in_prompt(item_data: Dictionary):
	var damage = item_data.get("damage", 0)
	var pellets = item_data.get("pellets", 1)
	var fire_rate = item_data.get("fire_rate", 0.0)
	var max_ammo = item_data.get("max_ammo", 0)
	var accuracy = item_data.get("accuracy", 0.9) * 100
	
	var dps = damage * (1.0 / fire_rate) if fire_rate > 0 else damage
	if pellets > 1:
		dps *= pellets
	
	if item_damage_label:
		if pellets > 1:
			item_damage_label.text = "⚔️ %d x %d" % [damage, pellets]
		else:
			item_damage_label.text = "⚔️ Daño: %d" % damage
		item_damage_label.show()
	
	if item_accuracy_label:
		item_accuracy_label.text = "🎯 Precisión: %.0f%%" % accuracy
		item_accuracy_label.show()
	
	if item_fire_rate_label:
		if fire_rate > 0:
			var shots_per_sec = 1.0 / fire_rate
			item_fire_rate_label.text = "⚡ Cadencia: %.1f/s" % shots_per_sec
		else:
			item_fire_rate_label.text = "⚡ Cadencia: N/A"
		item_fire_rate_label.show()
	
	if item_dps_label:
		item_dps_label.text = "📊 DPS: %d" % dps
		item_dps_label.show()
	
	if item_ammo_label:
		if max_ammo > 0:
			item_ammo_label.text = "📦 %d balas" % max_ammo
		else:
			item_ammo_label.text = "📦 Ilimitada"
		item_ammo_label.show()
	
	if item_effects_label:
		var effects_text = _get_weapon_effects_text(item_data)
		if effects_text != "":
			item_effects_label.text = effects_text
			item_effects_label.show()
		else:
			item_effects_label.hide()
	
	item_description_label.hide()

func _show_consumable_stats_in_prompt(item_data: Dictionary):
	var heal_amount = item_data.get("heal_amount", 0)
	var shield_amount = item_data.get("shield_amount", 0)
	var ammo_amount = item_data.get("ammo_amount", 0)
	
	if item_damage_label:
		if heal_amount > 0:
			item_damage_label.text = "❤️ Cura: +%d HP" % heal_amount
		elif shield_amount > 0:
			item_damage_label.text = "🛡️ Escudo: +%d" % shield_amount
		elif ammo_amount > 0:
			item_damage_label.text = "🎯 Munición: +%d" % ammo_amount
		item_damage_label.show()
	
	if item_accuracy_label: item_accuracy_label.hide()
	if item_fire_rate_label: item_fire_rate_label.hide()
	if item_dps_label: item_dps_label.hide()
	if item_ammo_label: item_ammo_label.hide()
	
	item_description_label.hide()

func _get_weapon_effects_text(item_data: Dictionary) -> String:
	var effects = []
	
	if item_data.get("can_crit", false):
		var crit_chance = item_data.get("crit_chance", 0.20) * 100
		effects.append("✨ %d%% crítico" % crit_chance)
	
	if item_data.get("ricochet", false):
		effects.append("💫 Ricochete")
	
	if item_data.get("amp_shield", false):
		effects.append("🛡️ Amp Shield")
	
	var healing_effects = item_data.get("healing_effects", [])
	for effect in healing_effects:
		var effect_name = effect.get("name", "")
		if effect_name != "":
			effects.append("🩸 %s" % effect_name)
	
	return "\n".join(effects)

func _set_item_icon_in_prompt(item_data: Dictionary):
	if not item_icon:
		return
	
	var texture_path = item_data.get("texture", "")
	if texture_path and ResourceLoader.exists(texture_path):
		var texture = load(texture_path)
		if texture:
			item_icon.texture = texture
			item_icon.show()
			return
	
	item_icon.hide()


func _hide_advanced_stats():
	if item_type_label: item_type_label.hide()
	if item_damage_label: item_damage_label.hide()
	if item_accuracy_label: item_accuracy_label.hide()
	if item_fire_rate_label: item_fire_rate_label.hide()
	if item_dps_label: item_dps_label.hide()
	if item_ammo_label: item_ammo_label.hide()
	if item_effects_label: item_effects_label.hide()
	if item_value_label: item_value_label.hide()
	if item_icon: item_icon.hide()
	item_description_label.show()


func _animate_item_prompt():
	var tween = create_tween()
	tween.set_parallel(true)
	
	item_prompt_container.scale = Vector2(0.8, 0.8)
	tween.tween_property(item_prompt_container, "scale", Vector2(1.0, 1.0), 0.15)
	
	item_prompt_container.modulate.a = 0
	tween.tween_property(item_prompt_container, "modulate:a", 1.0, 0.1)
