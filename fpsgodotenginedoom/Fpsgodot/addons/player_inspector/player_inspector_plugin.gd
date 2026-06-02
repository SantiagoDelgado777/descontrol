# res://addons/player_inspector/player_inspector_plugin.gd
@tool
extends EditorInspectorPlugin

const PLAYER_SCRIPT_PATH = "res://Resource/scenes/play.gd"

# Grupos de propiedades organizadas
var property_groups = {
	"❤️ Salud y Escudo": [
		"health", "max_health", "shield", "max_shield",
		"health_regen_rate", "shield_regen_rate", "invincibility_frames", "damage_reduction"
	],
	
	"⚡ Stamina": [
		"stamina", "max_stamina", "stamina_drain_rate", "stamina_regen_rate",
		"is_stamina_depleted"
	],
	
	"🏃‍♂️ Movimiento": [
		"SPEED", "BASE_SPEED", "current_speed_multiplier", "sprint_speed_multiplier",
		"crouch_speed_multiplier", "crouch_height", "standing_height", "air_control"
	],
	
	"🌍 Física": [
		"GRAVITY", "JUMP_VELOCITY", "mouse_sensitivity"
	],
	
	"💨 Dash": [
		"can_dash", "is_dashing", "dash_timer", "dash_duration",
		"dash_cooldown", "dash_speed_multiplier", "dash_direction", "dash_stamina_cost"
	],
	
	"🔫 Sistema de Armas": [
		"current_weapon", "current_slot", "weapon_slots", "ammo", "max_ammo",
		"is_reloading", "gundelay", "weapon_ammo_by_slot", "base_damage",
		"reserve_ammo", "current_weapon_name", "weapon_switch_time", "weapon_switch_duration"
	],
	
	"🎯 Disparo": [
		"critical_chance", "critical_multiplier", "is_firing", "is_weapon_switching"
	],
	
	"👊 Sistema Melee": [
		"is_melee_mode()", "is_melee_attacking", "melee_attack_type", "melee_attack_duration",
		"melee_combo_timer", "melee_combo_window", "melee_combo_count", "melee_combo_chain",
		"last_melee_attack", "can_melee_attack"
	],
	
	"👟 Sistema de Patadas": [
		"is_kicking", "current_kick_type", "kick_duration", "kick_progress",
		"can_kick", "kick_cooldown", "is_sliding", "slide_timer", "slide_duration",
		"slide_speed_multiplier", "can_slide", "air_kick_dash_force", "air_kick_dash_duration",
		"can_air_kick"
	],
	
	"🧗 Sistema de Escalada": [
		"enable_borderlands_climbing", "is_auto_climbing", "auto_climb_progress",
		"auto_climb_target", "auto_climb_start", "auto_climb_duration",
		"auto_climb_range", "auto_climb_check_height", "auto_climb_min_height",
		"auto_climb_speed", "is_climbing"
	],
	
	"👀 Cámara y HeadBob": [
		"camera_shake_trauma", "camera_shake_decay", "camera_shake_max_offset",
		"camera_original_position", "head_original_position",
		"enable_headbob_fire", "enable_walk_headbob", "walk_headbob_intensity",
		"walk_headbob_speed", "run_headbob_intensity", "run_headbob_speed",
		"crouch_headbob_intensity", "crouch_headbob_speed", "head_bobbing_intensity",
		"head_bobbing_speed", "is_sprinting"
	],
	
	"🎮 Movimientos de Arma": [
		"enable_weapon_movements", "weapon_move_intensity", "vertical_move_amount",
		"horizontal_move_amount", "mouse_sway_amount", "weapon_bob_intensity",
		"weapon_bob_speed", "weapon_sway_intensity", "weapon_sway_speed",
		"weapon_lower_amount", "weapon_raise_speed", "weapon_bob_time",
		"weapon_original_position", "weapon_target_position", "is_weapon_lowered"
	],
	
	"🎒 Inventario": [
		"INVENTORY_SIZE", "player_inventory", "equipped_weapons",
		"inventory_open", "player_config", "has_inventory_space()"
	],
	
	"💰 Economía": [
		"get_money()", "money_updated", "money_gained"
	],
	
	"🎯 Targeting": [
		"current_target", "target_update_cooldown", "target_update_rate",
		"is_targeting_enemy()", "get_current_target()"
	],
	
	"📦 Items Cercanos": [
		"nearby_items", "current_nearby_item", "item_detection_range",
		"item_detection_cooldown", "item_detection_rate"
	],
	
	"🎬 Animaciones": [
		"is_moving", "is_in_air", "is_crouching", "was_crouching",
		"is_starting_to_move", "is_stopping", "move_start_timer",
		"stop_timer", "move_start_duration", "stop_duration"
	],
	
	"💀 Estado": [
		"died", "god_mode", "in_shop", "can_shoot", "can_move",
		"is_dead()", "get_health()", "get_shield()"
	],
	
	"⚙️ Sistema": [
		"footstep_cooldown", "footstep_delay", "was_in_air",
		"temporary_damage_multiplier", "temporary_multiplier_timer",
		"is_temporary_multiplier_active", "pending_save_data",
		"is_loading_save", "decal_enabled", "max_decals", "decal_lifetime"
	]
}

func _can_handle(object):
	# Detectar si es nuestro script Player
	return object.get_script() and object.get_script().resource_path == PLAYER_SCRIPT_PATH

func _parse_begin(object):
	# Agregar encabezado personalizado
	add_custom_control(create_header("🎮 PLAYER INSPECTOR", Color(0.2, 0.6, 1.0), 16))
	
	# Botones rápidos
	add_custom_control(create_quick_actions(object))

func _parse_property(object, type, name, hint_type, hint_string, usage_flags, wide):
	# Reorganizar propiedades en grupos
	for group_name in property_groups.keys():
		if name in property_groups[group_name]:
			# Agregar encabezado de grupo si es la primera propiedad del grupo
			if is_first_in_group(name, group_name):
				add_custom_control(create_group_header(group_name))
			# Procesar propiedad normalmente
			return false
	
	# Propiedades que queremos ocultar del inspector estándar
	var hidden_properties = [
		"ITEM_DATA", "GRAVITY", "JUMP_VELOCITY", "INVENTORY_SIZE", 
		"EMPTY_SLOT", "ITEM_DATA", "weapon_level_system",
		"weapon_upgrade_system", "inventory_ui"
	]
	
	if name in hidden_properties:
		# Ocultar estas propiedades del inspector estándar
		return true
	
	return false

func create_header(text: String, color: Color = Color(0.2, 0.6, 1.0), font_size: int = 16) -> Control:
	var container = HBoxContainer.new()
	container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	var label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	
	container.add_child(label)
	return container

func create_group_header(group_name: String) -> Control:
	var container = MarginContainer.new()
	container.add_theme_constant_override("margin_top", 10)
	container.add_theme_constant_override("margin_bottom", 5)
	
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", create_panel_stylebox(Color(0.1, 0.1, 0.1, 0.8)))
	
	var label = Label.new()
	label.text = "   " + group_name
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.2))
	
	panel.add_child(label)
	container.add_child(panel)
	return container

func create_quick_actions(object) -> Control:
	var container = HBoxContainer.new()
	container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	# Botón de salud máxima
	var health_btn = Button.new()
	health_btn.text = "❤️ Salud Máx"
	health_btn.tooltip_text = "Restaurar salud y escudo al máximo"
	health_btn.pressed.connect(func():
		if object.has_method("heal"):
			object.heal(999)
		if object.has_method("add_shield"):
			object.add_shield(999)
		notify_property_list_changed()
	)
	container.add_child(health_btn)
	
	# Botón de munición
	var ammo_btn = Button.new()
	ammo_btn.text = "🎯 Recargar"
	ammo_btn.tooltip_text = "Recargar todas las armas y rellenar reserva"
	ammo_btn.pressed.connect(func():
		if object.has_method("add_ammo"):
			object.add_ammo(999)
		notify_property_list_changed()
	)
	container.add_child(ammo_btn)
	
	# Botón de god mode
	var god_btn = Button.new()
	god_btn.text = "👑 God Mode"
	god_btn.tooltip_text = "Alternar modo invencible"
	god_btn.pressed.connect(func():
		if object.has("god_mode"):
			object.god_mode = !object.god_mode
		notify_property_list_changed()
	)
	container.add_child(god_btn)
	
	# Botón de debug
	var debug_btn = Button.new()
	debug_btn.text = "🐛 Debug"
	debug_btn.tooltip_text = "Mostrar información de debug"
	debug_btn.pressed.connect(func():
		if object.has_method("debug_player_state"):
			object.debug_player_state()
	)
	container.add_child(debug_btn)
	
	return container

func create_panel_stylebox(color: Color) -> StyleBoxFlat:
	var stylebox = StyleBoxFlat.new()
	stylebox.bg_color = color
	stylebox.border_color = Color(0.3, 0.3, 0.3)
	stylebox.border_width_bottom = 1
	stylebox.border_width_top = 1
	stylebox.border_width_left = 1
	stylebox.border_width_right = 1
	stylebox.corner_radius_top_left = 5
	stylebox.corner_radius_top_right = 5
	stylebox.corner_radius_bottom_left = 5
	stylebox.corner_radius_bottom_right = 5
	stylebox.content_margin_left = 10
	stylebox.content_margin_right = 10
	stylebox.content_margin_top = 5
	stylebox.content_margin_bottom = 5
	return stylebox

func is_first_in_group(property_name: String, group_name: String) -> bool:
	# Verificar si es la primera propiedad del grupo que aparece
	var group_properties = property_groups[group_name]
	return group_properties[0] == property_name
