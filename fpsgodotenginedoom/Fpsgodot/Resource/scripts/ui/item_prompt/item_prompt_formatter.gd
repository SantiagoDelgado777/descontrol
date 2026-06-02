# item_prompt_formatter.gd
extends RefCounted
class_name ItemPromptFormatter

# Clase para datos de estadística
class StatLine:
	var text: String
	var color: Color
	var font_size: int
	
	func _init(p_text: String, p_color: Color = Color.WHITE, p_font_size: int = 16):
		text = p_text
		color = p_color
		font_size = p_font_size

func format_name(item_data: Dictionary) -> String:
	var name = item_data.get("name", "Item Desconocido")
	var level = item_data.get("level", 1)
	
	if item_data.get("type") == "weapon":
		return "%s (Nvl %d)" % [name, level]
	return name

func format_type(item_data: Dictionary) -> String:
	var type_icons = {
		"weapon": "🔫",
		"consumable": "💊",
		"weapon_upgrade": "⚡",
		"empty": "⚫"
	}
	
	var item_type = item_data.get("type", "unknown")
	var icon = type_icons.get(item_type, "❓")
	var type_name = item_type.capitalize()
	
	# Subtipo para armas
	if item_type == "weapon":
		var category = item_data.get("weapon_category", "")
		if category:
			type_name = "%s - %s" % [type_name, category.capitalize()]
	
	return "%s %s" % [icon, type_name]

func get_formatted_stats(item_data: Dictionary) -> Array[StatLine]:
	var stats: Array[StatLine] = []
	
	if item_data.get("type") == "weapon":
		stats.append_array(_format_weapon_stats(item_data))
	else:
		stats.append_array(_format_consumable_stats(item_data))
	
	return stats

func _format_weapon_stats(item_data: Dictionary) -> Array[StatLine]:
	var stats: Array[StatLine] = []
	
	# Datos básicos
	var damage = item_data.get("damage", 0)
	var pellets = item_data.get("pellets", 1)
	var fire_rate = item_data.get("fire_rate", 0.0)
	var max_ammo = item_data.get("max_ammo", 0)
	var reload_time = item_data.get("reload_time", 0.0)
	var accuracy = item_data.get("accuracy", 0.9)
	
	# Calcular DPS
	var dps = damage * (1.0 / fire_rate) if fire_rate > 0 else damage
	if pellets > 1:
		dps *= pellets
	
	# 1. Daño (estilo imagen: "232k x 5")
	if pellets > 1:
		stats.append(StatLine.new(
			"⚔️ %d x %d" % [damage, pellets],
			Color(1, 0.5, 0)
		))
	else:
		stats.append(StatLine.new(
			"⚔️ Daño: %d" % damage,
			Color(1, 0.5, 0)
		))
	
	# 2. DPS
	stats.append(StatLine.new(
		"📊 DPS: %d" % dps,
		Color(0.3, 1, 0.3)
	))
	
	# 3. Precisión
	var accuracy_percent = accuracy * 100
	var accuracy_color = Color.GREEN if accuracy_percent > 80 else Color.YELLOW if accuracy_percent > 60 else Color.RED
	stats.append(StatLine.new(
		"🎯 Precisión: %.0f%%" % accuracy_percent,
		accuracy_color
	))
	
	# 4. Cadencia
	var fire_rate_text = _format_fire_rate(fire_rate)
	stats.append(StatLine.new(
		"⚡ %s" % fire_rate_text,
		Color.CYAN
	))
	
	# 5. Recarga
	stats.append(StatLine.new(
		"🔄 Recarga: %.1fs" % reload_time,
		Color(0.8, 0.8, 1)
	))
	
	# 6. Munición
	if max_ammo > 0:
		var reserve_mult = item_data.get("reserve_multiplier", 5)
		stats.append(StatLine.new(
			"📦 %d/%d" % [max_ammo, max_ammo * reserve_mult],
			Color.YELLOW
		))
	else:
		stats.append(StatLine.new(
			"📦 ∞ Ilimitada",
			Color.YELLOW
		))
	
	# 7. Crítico (si tiene)
	var can_crit = item_data.get("can_crit", false)
	if can_crit:
		var crit_chance = item_data.get("crit_chance", 0.20)
		var crit_mult = item_data.get("crit_multiplier", 2.0)
		stats.append(StatLine.new(
			"⭐ Crítico: %.0f%% (x%.1f)" % [crit_chance * 100, crit_mult],
			Color(1, 0.8, 0)
		))
	
	# 8. Efectos especiales (como en la imagen)
	var effects = _get_special_effects(item_data)
	for effect in effects:
		stats.append(StatLine.new(
			effect.text,
			effect.color,
			14  # Fuente más pequeña para efectos
		))
	
	return stats

func _format_fire_rate(fire_rate: float) -> String:
	var shots_per_second = 1.0 / fire_rate if fire_rate > 0 else 0
	
	if shots_per_second >= 10:
		return "%.0f/s (MUY RÁPIDA)" % shots_per_second
	elif shots_per_second >= 5:
		return "%.1f/s (RÁPIDA)" % shots_per_second
	elif shots_per_second >= 2:
		return "%.1f/s (MEDIA)" % shots_per_second
	else:
		return "%.1f/s (LENTA)" % shots_per_second

func _get_special_effects(item_data: Dictionary) -> Array[StatLine]:
	var effects: Array[StatLine] = []
	
	# Efectos específicos del arma (como en la imagen)
	if item_data.get("weapon_type") == 4:  # Escopeta
		var spread = item_data.get("spread", 0.3)
		var penetration = item_data.get("penetration", 1)
		effects.append(StatLine.new(
			"💥 Dispersión: %.1f° | Penetración: %d" % [spread * 10, penetration],
			Color(0.7, 0.5, 1),
			12
		))
	
	# Efectos de habilidades (Stalker, All-Arounder, etc)
	var skills = item_data.get("skills", [])
	for skill in skills:
		effects.append(StatLine.new(
			"✨ %s" % skill,
			Color(0.5, 1, 0.8),
			12
		))
	
	return effects

func _format_consumable_stats(item_data: Dictionary) -> Array[StatLine]:
	var stats: Array[StatLine] = []
	
	var heal_amount = item_data.get("heal_amount", 0)
	var shield_amount = item_data.get("shield_amount", 0)
	var ammo_amount = item_data.get("ammo_amount", 0)
	
	if heal_amount > 0:
		stats.append(StatLine.new("❤️ Cura: +%d HP" % heal_amount, Color.GREEN))
	if shield_amount > 0:
		stats.append(StatLine.new("🛡️ Escudo: +%d" % shield_amount, Color.CYAN))
	if ammo_amount > 0:
		stats.append(StatLine.new("🎯 Munición: +%d" % ammo_amount, Color.YELLOW))
	
	var stackable = item_data.get("stackable", false)
	if stackable:
		var max_stack = item_data.get("max_stack", 1)
		stats.append(StatLine.new("📦 Apilable: %d" % max_stack, Color.GRAY, 12))
	
	return stats

func format_pickup_text(can_pickup: bool) -> String:
	"""Formatea el texto de recogida"""
	return "[E] RECOGER" if can_pickup else "[No disponible]"

func get_rarity_color(item_data: Dictionary) -> Color:
	var rarity = item_data.get("rarity", "common")
	var colors = {
		"common": Color(0.7, 0.7, 0.7),
		"rare": Color(0.2, 0.5, 1.0),
		"epic": Color(0.7, 0.2, 1.0),
		"legendary": Color(1.0, 0.6, 0.1)
	}
	return colors.get(rarity, Color.WHITE)
