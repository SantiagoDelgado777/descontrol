extends Area3D
class_name Shop

# ===== SEÑALES =====
signal shop_opened()
signal shop_closed()
signal transaction_completed(success: bool, message: String)

# ===== REFERENCIAS A NODOS =====
@onready var interaction_prompt: Node3D = $InteractionPrompt
@onready var audio_player: AudioStreamPlayer3D = $AudioStreamPlayer3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
# ===== VARIABLES PARA TIENDAS TEMPORALES (WAVE) =====

var is_temporary_shop: bool = false
var temporary_shop_timer: Timer = null
var shop_lifetime: float = 10.0
var temporary_effect_ring: MeshInstance3D = null
# ===== VARIABLES =====
var shop_ui: ShopUI = null
var player_in_range: bool = false
var player_node: Node = null
var shop_open: bool = false



# ===== VARIABLE PARA TIENDA FINAL =====
var is_final_shop: bool = false

# ===== CONFIGURACIÓN DE LA TIENDA =====
@export var shop_items: Array = [
	{"id": 3, "type": "weapon", "stock": -1},
	{"id": 4, "type": "weapon", "stock": 2},
	{"id": 5, "type": "weapon", "stock": 3},
	{"id": 9, "type": "weapon", "stock": 1},
	{"id": 10, "type": "weapon", "stock": 1},
	{"id": 11, "type": "weapon", "stock": 1},
	{"id": 20, "type": "weapon", "stock": 1},
	{"id": 0, "type": "consumable", "stock": 10},
	{"id": 1, "type": "consumable", "stock": 8},
	{"id": 2, "type": "consumable", "stock": 15},
	{"id": 100, "type": "weapon_upgrade", "stock": 5},
	{"id": 101, "type": "weapon_upgrade", "stock": 5}
]

@export var item_prices: Dictionary = {
	3: {"buy": 500, "sell": 250},
	4: {"buy": 1200, "sell": 600},
	5: {"buy": 800, "sell": 400},
	7: {"buy": 1000, "sell": 500},
	9: {"buy": 2000, "sell": 1000},
	10: {"buy": 1500, "sell": 750},
	11: {"buy": 1800, "sell": 900},
	20: {"buy": 2500, "sell": 1250},
	0: {"buy": 100, "sell": 50},
	1: {"buy": 150, "sell": 75},
	2: {"buy": 200, "sell": 100},
	100: {"buy": 300, "sell": 150},
	101: {"buy": 400, "sell": 200}
}

@export var ammo_prices: Dictionary = {
	3: 50,
	4: 80,
	5: 60,
	9: 120,
	10: 70,
	11: 100,
	20: 90
}

# ===== INICIALIZACIÓN =====
func _ready():
	# 🔥 PREVENIR DUPLICADOS - Eliminar tiendas permanentes si ya hay una temporal en la wave 5
	_cleanup_duplicate_shops()
	
	add_to_group("Shop")
	add_to_group("ShopArea")
	
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	if interaction_prompt:
		interaction_prompt.visible = false
	
	call_deferred("find_shop_ui")
	
	if not is_temporary_shop:
		print("🏪 [Shop] Tienda PERMANENTE inicializada en: ", global_position)
	else:
		if is_final_shop:
			print("👑 [Shop] TIENDA FINAL inicializada en: ", global_position)
		else:
			print("🌊 [Shop] Tienda TEMPORAL inicializada en: ", global_position, " - Durará: ", shop_lifetime, " segundos")

func _cleanup_duplicate_shops():
	"""Eliminar tiendas permanentes cuando hay una temporal activa"""
	
	# Si esta tienda es temporal, eliminar permanentes cercanas
	if is_temporary_shop:
		var all_shops = get_tree().get_nodes_in_group("Shop")
		for shop in all_shops:
			if shop != self and is_instance_valid(shop):
				if not shop.is_temporary_shop:  # Es permanente
					var distance = global_position.distance_to(shop.global_position)
					if distance < 10.0:  # Muy cerca
						print("🗑️ [Shop] Eliminando tienda PERMANENTE duplicada a ", distance, "m")
						shop.queue_free()
	
	# Si esta tienda es permanente, verificar si ya hay una temporal activa
	else:
		var wave_manager = get_tree().get_first_node_in_group("WaveManager")
		if wave_manager and wave_manager.has_method("is_wave_5_active"):
			if wave_manager.is_wave_5_active():
				print("⚠️ [Shop] Wave 5 activa - Eliminando tienda PERMANENTE")
				queue_free()
				return
		
		# También verificar si hay una tienda temporal cerca
		var all_shops = get_tree().get_nodes_in_group("Shop")
		for shop in all_shops:
			if shop != self and is_instance_valid(shop):
				if shop.is_temporary_shop:
					var distance = global_position.distance_to(shop.global_position)
					if distance < 15.0:
						print("🗑️ [Shop] Tienda TEMPORAL cerca - Eliminando PERMANENTE")
						queue_free()
						return

func find_shop_ui():
	var ui_nodes = get_tree().get_nodes_in_group("ShopUI")
	if ui_nodes.size() > 0:
		shop_ui = ui_nodes[0] as ShopUI
		print("✅ ShopUI encontrada: ", shop_ui.name)

# ===== CONFIGURACIÓN DE TIENDA TEMPORAL (PARA WAVE SYSTEM) =====
func setup_as_temporary_shop(duration: float = 10.0):
	"""Configurar esta tienda como TEMPORAL (instanciada por wave)"""
	is_temporary_shop = true
	shop_lifetime = duration
	is_final_shop = false
	
	print("🌊 [Shop] Configurada como TIENDA TEMPORAL - Durará: ", duration, " segundos")
	
	# Crear timer para auto-destrucción
	temporary_shop_timer = Timer.new()
	temporary_shop_timer.wait_time = duration
	temporary_shop_timer.one_shot = true
	temporary_shop_timer.timeout.connect(_on_temporary_shop_timeout)
	add_child(temporary_shop_timer)
	temporary_shop_timer.start()
	
	# Mostrar efecto visual de que es temporal
	_show_temporary_effect()

# ===== NUEVA FUNCIÓN: Configurar como TIENDA FINAL =====
func setup_as_final_shop(duration: float = 0.0):
	"""Configurar esta tienda como FINAL (no se cierra automáticamente)"""
	is_temporary_shop = true  # Sigue siendo temporal en el sentido de que es creada por wave
	shop_lifetime = duration
	is_final_shop = true
	
	print("👑 [Shop] Configurada como TIENDA FINAL")
	
	# NO crear timer de auto-destrucción para la tienda final
	
	# Mostrar efecto especial (anillo dorado)
	_show_final_effect()

func _show_final_effect():
	"""Mostrar un efecto visual especial para la tienda final"""
	_remove_temporary_effect()
	
	# Crear un anillo dorado brillante
	var ring = MeshInstance3D.new()
	var cylinder_mesh = CylinderMesh.new()
	cylinder_mesh.top_radius = 2.5
	cylinder_mesh.bottom_radius = 2.5
	cylinder_mesh.height = 0.15
	ring.mesh = cylinder_mesh
	
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(1, 0.8, 0.2, 0.6)  # Dorado semitransparente
	material.emission_enabled = true
	material.emission = Color(1, 0.6, 0)
	material.emission_energy_multiplier = 0.5
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = material
	
	ring.position = Vector3(0, 0.15, 0)
	add_child(ring)
	ring.name = "FinalEffectRing"
	temporary_effect_ring = ring
	
	# Animación del anillo (más rápida y brillante)
	var tween = create_tween()
	tween.set_loops()
	tween.tween_property(ring, "scale", Vector3(1.3, 1, 1.3), 0.4)
	tween.tween_property(ring, "scale", Vector3(1, 1, 1), 0.4)
	
	# También añadir partículas de luz
	var particles = GPUParticles3D.new()
	var particle_material = ParticleProcessMaterial.new()
	particle_material.particle_flag_align_y_to_velocity = true
	particle_material.gravity = Vector3(0, 0.5, 0)
	particle_material.initial_velocity_min = 1.0
	particle_material.initial_velocity_max = 2.0
	particle_material.scale_min = 0.1
	particle_material.scale_max = 0.3
	particles.process_material = particle_material
	particles.emitting = true
	particles.amount = 30
	particles.lifetime = 1.0
	particles.one_shot = false
	particles.position = Vector3(0, 1.5, 0)
	add_child(particles)
	particles.name = "FinalParticles"
func setup_as_permanent():
	"""Configurar esta tienda como PERMANENTE (colocada en el nivel manualmente)"""
	is_temporary_shop = false
	is_final_shop = false
	
	# Eliminar timer temporal si existe
	if temporary_shop_timer:
		temporary_shop_timer.queue_free()
		temporary_shop_timer = null
	
	# Eliminar efecto visual temporal
	_remove_temporary_effect()
	
	print("🏪 [Shop] Configurada como TIENDA PERMANENTE")

func _show_temporary_effect():
	"""Mostrar un efecto visual que indique que la tienda es temporal"""
	_remove_temporary_effect()
	
	# Crear un anillo brillante alrededor de la tienda
	var ring = MeshInstance3D.new()
	var cylinder_mesh = CylinderMesh.new()
	cylinder_mesh.top_radius = 2.0
	cylinder_mesh.bottom_radius = 2.0
	cylinder_mesh.height = 0.1
	ring.mesh = cylinder_mesh
	
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(1, 0.5, 0, 0.5)  # Naranja semitransparente
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = material
	
	ring.position = Vector3(0, 0.1, 0)
	add_child(ring)
	ring.name = "TemporaryEffectRing"
	temporary_effect_ring = ring
	
	# Animación del anillo
	var tween = create_tween()
	tween.set_loops()
	tween.tween_property(ring, "scale", Vector3(1.2, 1, 1.2), 0.5)
	tween.tween_property(ring, "scale", Vector3(1, 1, 1), 0.5)

func _remove_temporary_effect():
	if temporary_effect_ring and is_instance_valid(temporary_effect_ring):
		temporary_effect_ring.queue_free()
		temporary_effect_ring = null
	
	# También buscar por nombre por si acaso
	var effect = get_node_or_null("TemporaryEffectRing")
	if effect:
		effect.queue_free()
	
	var particles = get_node_or_null("FinalParticles")
	if particles:
		particles.queue_free()

func _on_temporary_shop_timeout():
	print("⏰ [Shop] TIEMPO AGOTADO - Eliminando tienda temporal")
	
	# Si la tienda está abierta, cerrarla primero
	if shop_open:
		close_shop()
		await get_tree().create_timer(0.5).timeout
	
	# Notificar al WaveManager que la tienda temporal se cerró
	_notify_wave_manager_shop_closed()
	
	# Efecto de desaparición
	if interaction_prompt:
		interaction_prompt.visible = false
	
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector3.ZERO, 0.3)
	await tween.finished
	
	# Eliminar la tienda
	queue_free()
# ===== NUEVA FUNCIÓN: Notificar al WaveManager =====
func _notify_wave_manager_shop_closed():
	var wave_manager = get_tree().get_first_node_in_group("WaveManager")
	if wave_manager and wave_manager.has_method("close_shop_manually"):
		print("📢 [Shop] Notificando a WaveManager que la tienda se cerró")
		wave_manager.close_shop_manually()

# ===== DETECCIÓN DE JUGADOR =====
func _on_body_entered(body: Node):
	if body.is_in_group("Player"):
		player_node = body
		player_in_range = true
		show_prompt(true)
		
		# Si es tienda final, mostrar mensaje especial
		if is_final_shop:
			_show_final_shop_prompt()
		# Si es tienda temporal, mostrar tiempo restante
		elif is_temporary_shop and temporary_shop_timer and not temporary_shop_timer.is_stopped():
			_show_remaining_time()

func _show_final_shop_prompt():
	"""Mostrar un mensaje especial para la tienda final"""
	var label = Label3D.new()
	label.text = "👑 TIENDA FINAL 👑\nCompra antes de terminar"
	label.font_size = 0.25
	label.pixel_size = 0.01
	label.position = Vector3(0, 2.8, 0)
	label.modulate = Color(1, 0.8, 0.2)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)
	label.name = "FinalShopPrompt"
	
	# Animación de entrada
	var tween = create_tween()
	tween.tween_property(label, "modulate:a", 1, 0.3).from(0)
	
	# Desaparecer después de 3 segundos
	await get_tree().create_timer(3.0).timeout
	if is_instance_valid(label):
		tween = create_tween()
		tween.tween_property(label, "modulate:a", 0, 0.5)
		await tween.finished
		label.queue_free()

func _on_body_exited(body: Node):
	if body.is_in_group("Player"):
		player_in_range = false
		show_prompt(false)
		if shop_open:
			close_shop()
		player_node = null

func _show_remaining_time():
	if not is_temporary_shop or not temporary_shop_timer:
		return
	
	var remaining = int(temporary_shop_timer.time_left)
	
	# Crear un label 3D temporal para mostrar el tiempo
	var label = Label3D.new()
	label.text = "⏰ " + str(remaining) + "s"
	label.font_size = 0.3
	label.pixel_size = 0.01
	label.position = Vector3(0, 2.5, 0)
	label.modulate = Color(1, 0.5, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)
	label.name = "TimeRemainingLabel"
	
	# Animación y eliminación
	var tween = create_tween()
	tween.tween_property(label, "modulate:a", 0, 1.0)
	tween.tween_callback(label.queue_free)

func show_prompt(show: bool):
	if not interaction_prompt:
		return
	
	if show:
		interaction_prompt.visible = true
		var tween = create_tween()
		tween.tween_property(interaction_prompt, "scale", Vector3(1, 1, 1), 0.3).from(Vector3(0, 0, 0))
	else:
		var tween = create_tween()
		tween.tween_property(interaction_prompt, "scale", Vector3(0, 0, 0), 0.2)
		await tween.finished
		interaction_prompt.visible = false

# ===== INTERACCIÓN =====
func _input(event):
	if not player_in_range or shop_open:
		return
	
	if event.is_action_pressed("interact"):
		open_shop()
		get_viewport().set_input_as_handled()

# ===== APERTURA/CIERRE =====
func open_shop():
	if not player_node:
		print("❌ No hay jugador en rango")
		return
	
	# Si es tienda temporal (no final), PAUSAR el timer mientras está abierta
	if is_temporary_shop and not is_final_shop and temporary_shop_timer and not temporary_shop_timer.is_stopped():
		temporary_shop_timer.paused = true
		print("⏸️ [Shop] Timer de tienda temporal PAUSADO - Tienda abierta")
	
	print("🛒 Abriendo tienda - Jugador: ", player_node.name)
	
	if not shop_ui or not is_instance_valid(shop_ui):
		shop_ui = find_or_create_shop_ui()
	
	if not shop_ui:
		print("❌ No se pudo crear/obtener ShopUI")
		return
	
	shop_open = true
	sync_money()
	
	# DEBUG: Verificar shop_items
	print("📦 shop_items en shop: ", shop_items)
	for item in shop_items:
		print("   - ", item)
	
	shop_ui.initialize(self, player_node, shop_items)
	shop_ui.open_with_animation()
	
	if player_node.has_method("set_shop_interaction"):
		player_node.set_shop_interaction(true)
	
	shop_opened.emit()
	play_sound("open")

func close_shop():
	if not shop_open:
		return
	
	print("🛒 Cerrando tienda")
	shop_open = false
	
	# Si es tienda temporal (no final), REANUDAR el timer
	if is_temporary_shop and not is_final_shop and temporary_shop_timer and temporary_shop_timer.paused:
		temporary_shop_timer.paused = false
		print("▶️ [Shop] Timer de tienda temporal REANUDADO - ", round(temporary_shop_timer.time_left), " segundos restantes")
		
		# Mostrar tiempo restante al jugador si está cerca
		if player_in_range:
			_show_remaining_time()
	
	# 🔥 SI ES LA TIENDA FINAL, NOTIFICAR AL WAVEMANAGER
	if is_final_shop:
		print("👑 [Shop] Tienda FINAL cerrada - Notificando al WaveManager")
		_notify_wave_manager_shop_closed()
	
	if shop_ui and is_instance_valid(shop_ui):
		shop_ui.close_with_animation()
	
	if player_node and is_instance_valid(player_node) and player_node.has_method("set_shop_interaction"):
		player_node.set_shop_interaction(false)
	
	shop_closed.emit()
	play_sound("close")

func find_or_create_shop_ui() -> ShopUI:
	var existing = get_tree().get_first_node_in_group("ShopUI")
	if existing and existing is ShopUI:
		return existing
	
	var scene_path = "res://Resource/scenes/shop/ShopUI.tscn"
	if not ResourceLoader.exists(scene_path):
		print("❌ No se encontró la escena ShopUI en: ", scene_path)
		return null
	
	var scene = load(scene_path)
	var ui = scene.instantiate()
	get_tree().current_scene.add_child(ui)
	return ui

func sync_money():
	if GLOBAL:
		var global_money = GLOBAL.get_global_money()
		if player_node and player_node.has_method("sync_money_with_global"):
			player_node.sync_money_with_global()
		else:
			PlayerState.money = global_money
		print("💰 Dinero sincronizado: $", global_money)

# ===== MÉTODOS DE PRECIOS =====
func get_buy_price(item_id: int) -> int:
	if item_prices.has(item_id):
		return item_prices[item_id]["buy"]
	
	var item_data = ItemDatabase.ITEM_DATA.get(item_id, {})
	var base_value = item_data.get("value", 0)
	if base_value > 0:
		if item_data.get("type") == "weapon":
			return base_value * 5
		return base_value
	
	print("⚠️ Precio de compra no encontrado para item: ", item_id)
	return 0

func get_sell_price(item_id: int) -> int:
	if item_prices.has(item_id):
		return item_prices[item_id]["sell"]
	
	var item_data = ItemDatabase.ITEM_DATA.get(item_id, {})
	var base_value = item_data.get("value", 0)
	if base_value > 0:
		return int(base_value * 0.5)
	
	print("⚠️ Precio de venta no encontrado para item: ", item_id)
	return 0

func get_ammo_price(weapon_id: int) -> int:
	if ammo_prices.has(weapon_id):
		return ammo_prices[weapon_id]
	
	var weapon_data = ItemDatabase.ITEM_DATA.get(weapon_id, {})
	var max_ammo = weapon_data.get("max_ammo", 30)
	return max_ammo * 2

# ===== MÉTODOS DE ITEMS =====
func get_shop_items() -> Array:
	return shop_items.duplicate(true)

func find_item_in_shop(item_id: int) -> Dictionary:
	for item in shop_items:
		if item["id"] == item_id:
			return item
	return {}

# ===== TRANSACCIONES =====
func buy_item(item_id: int, item_type: String) -> bool:
	print("🏪 [Shop] Procesando compra - Item: ", item_id, " Tipo: ", item_type)
	
	var item_data = find_item_in_shop(item_id)
	if not item_data:
		print("❌ Item no encontrado en tienda: ", item_id)
		transaction_completed.emit(false, "Item no disponible")
		return false
	
	if item_data["stock"] == 0:
		print("❌ Item agotado: ", item_id)
		transaction_completed.emit(false, "Item agotado")
		return false
	
	var price = get_buy_price(item_id)
	if price <= 0:
		print("❌ Precio inválido: ", item_id)
		transaction_completed.emit(false, "Error de precio")
		return false
	
	if not GLOBAL.spend_global_money(price):
		print("❌ Dinero insuficiente - Necesita: $", price)
		transaction_completed.emit(false, "Dinero insuficiente")
		return false
	
	var success = false
	
	match item_type:
		"weapon":
			success = process_weapon_purchase(item_id)
		"consumable", "weapon_upgrade":
			success = process_item_purchase(item_id)
	
	if success:
		if item_data["stock"] > 0:
			item_data["stock"] -= 1
		
		if player_node:
			player_node.add_money(0, "shop_buy")
		
		play_sound("buy")
		transaction_completed.emit(true, "¡Compra exitosa!")
		print("✅ Compra exitosa: ", item_id)
		return true
	else:
		GLOBAL.add_money_global(price, "refund")
		play_sound("error")
		transaction_completed.emit(false, "Error en la compra")
		return false

func sell_item(item_id: int, item_type: String) -> bool:
	print("🏪 [Shop] Procesando venta - Item: ", item_id, " Tipo: ", item_type)
	
	if not player_node:
		print("❌ No hay jugador")
		transaction_completed.emit(false, "Error del sistema")
		return false
	
	var price = get_sell_price(item_id)
	if price <= 0:
		print("❌ Precio de venta inválido: ", item_id)
		transaction_completed.emit(false, "Error de precio")
		return false
	
	var success = false
	
	match item_type:
		"weapon":
			success = process_weapon_sale(item_id)
		"consumable", "weapon_upgrade":
			success = process_item_sale(item_id)
	
	if success:
		GLOBAL.add_money_global(price, "shop_sell")
		
		if player_node:
			player_node.add_money(0, "shop_sell")
		
		play_sound("sell")
		transaction_completed.emit(true, "¡Venta exitosa! +$%d" % price)
		print("✅ Venta exitosa: ", item_id, " +$", price)
		return true
	else:
		print("❌ Error en venta - No se pudo procesar")
		play_sound("error")
		transaction_completed.emit(false, "Error en la venta")
		return false

func reload_ammo(weapon_id: int) -> bool:
	print("🏪 [Shop] Procesando recarga - Arma: ", weapon_id)
	
	if not player_node:
		print("❌ No hay jugador")
		transaction_completed.emit(false, "Error del sistema")
		return false
	
	var price = get_ammo_price(weapon_id)
	if price <= 0:
		print("❌ Precio de recarga inválido")
		transaction_completed.emit(false, "Error de precio")
		return false
	
	if not GLOBAL.spend_global_money(price):
		print("❌ Dinero insuficiente para recarga")
		transaction_completed.emit(false, "Dinero insuficiente")
		return false
	
	var weapon_data = ItemDatabase.ITEM_DATA.get(weapon_id, {})
	var ammo_amount = weapon_data.get("max_ammo", 30)
	
	add_ammo_to_player(weapon_id, ammo_amount)
	
	if player_node:
		player_node.add_money(0, "shop_reload")
	
	play_sound("reload")
	transaction_completed.emit(true, "¡Recarga exitosa! +%d balas" % ammo_amount)
	print("✅ Recarga exitosa para arma ", weapon_id)
	return true

# ===== PROCESAMIENTO DE TRANSACCIONES =====
func process_weapon_purchase(weapon_id: int) -> bool:
	if not player_node or not player_node.has_method("equip_weapon_from_pickup"):
		print("❌ player_node no tiene método equip_weapon_from_pickup")
		return false
	
	var success = player_node.equip_weapon_from_pickup(weapon_id)
	print("📦 Resultado equip_weapon_from_pickup: ", success)
	return success

func process_item_purchase(item_id: int) -> bool:
	if not player_node or not player_node.has_method("add_item_to_inventory"):
		print("❌ player_node no tiene método add_item_to_inventory")
		return false
	
	var success = player_node.add_item_to_inventory(item_id)
	print("📦 Resultado add_item_to_inventory: ", success)
	return success

func process_weapon_sale(weapon_id: int) -> bool:
	print("🔫 Procesando venta de arma: ", weapon_id)
	
	if not player_node:
		print("❌ player_node es null")
		return false
	
	if player_node.has_method("unequip_weapon_by_type"):
		var success = player_node.unequip_weapon_by_type(weapon_id)
		print("📦 Resultado unequip_weapon_by_type: ", success)
		return success
	
	print("❌ player_node no tiene método unequip_weapon_by_type")
	return false

func process_item_sale(item_id: int) -> bool:
	print("📦 Procesando venta de item: ", item_id)
	
	if not player_node or not player_node.has_method("remove_item_from_inventory"):
		print("❌ player_node no tiene método remove_item_from_inventory")
		return false
	
	var success = player_node.remove_item_from_inventory(item_id)
	print("📦 Resultado remove_item_from_inventory: ", success)
	return success

func add_ammo_to_player(weapon_id: int, amount: int):
	if player_node.has_method("add_ammo"):
		player_node.add_ammo(amount, weapon_id)
	elif player_node.has_node("WeaponManager"):
		var weapon_manager = player_node.weapon_manager
		if weapon_manager and weapon_manager.has_method("add_ammo"):
			weapon_manager.add_ammo(amount)

# ===== AUDIO =====
func play_sound(sound_type: String):
	if not audio_player:
		return
	
	var pitch = 1.0
	match sound_type:
		"open": pitch = 0.9
		"close": pitch = 0.8
		"buy": pitch = 1.1
		"sell": pitch = 1.2
		"reload": pitch = 0.8
		"error": pitch = 0.7
	
	audio_player.pitch_scale = pitch + randf_range(-0.05, 0.05)
	audio_player.play()

# ===== MÉTODOS DE UTILIDAD =====
func get_time_remaining() -> float:
	"""Obtener tiempo restante si es tienda temporal"""
	if is_temporary_shop and temporary_shop_timer and not temporary_shop_timer.is_stopped():
		return temporary_shop_timer.time_left
	return -1.0

func is_temporary() -> bool:
	"""Verificar si la tienda es temporal"""
	return is_temporary_shop

func is_final() -> bool:
	"""Verificar si la tienda es la final"""
	return is_final_shop

func extend_lifetime(extra_seconds: float):
	"""Extender la vida de una tienda temporal"""
	if is_temporary_shop and not is_final_shop and temporary_shop_timer:
		var current_time = temporary_shop_timer.time_left
		temporary_shop_timer.wait_time = current_time + extra_seconds
		temporary_shop_timer.start(temporary_shop_timer.wait_time)
		print("➕ [Shop] Vida extendida +", extra_seconds, "s. Total restante: ", round(temporary_shop_timer.wait_time), "s")
