extends Node

# Referencias
var guics16: CanvasLayer
var inventory_ui: Control

# Cache de elementos UI
var health_label: Label
var shield_label: Label
var ammo_label: Label
var damage_label: Label
var money_label: Label
var weapon_slots: Array = []
var inventory_slots: Array = []
var level_up_label: Label

func _ready():
	print("UISync inicializado - Estilo Borderlands")

func initialize(ui_ref: CanvasLayer):
	self.guics16 = ui_ref
	cache_ui_elements()

func cache_ui_elements():
	# Labels básicos
	health_label = find_label("HealthLabel")
	shield_label = find_label("ShieldLabel")
	ammo_label = find_label("AmmoLabel")
	damage_label = find_label("DamageLabel")
	money_label = find_label("MoneyLabel")
	level_up_label = find_label("LevelUpLabel")
	
	# Si no existe LevelUpLabel, crearlo
	if not level_up_label:
		create_level_up_label()
	
	# Buscar slots de armas (1-4)
	for i in range(1, 5):
		var weapon_slot = guics16.find_child("WeaponSlot" + str(i), true, false)
		if weapon_slot:
			weapon_slots.append(weapon_slot)
	
	# Buscar slots de inventario (1-12 para Borderlands)
	for i in range(1, 13):
		var inv_slot = guics16.find_child("InventorySlot" + str(i), true, false)
		if inv_slot:
			inventory_slots.append(inv_slot)
	
	print("UI Elements encontrados:")
	print("  Salud: ", "OK" if health_label else "FALLO")
	print("  Escudo: ", "OK" if shield_label else "FALLO")
	print("  Munición: ", "OK" if ammo_label else "FALLO")
	print("  Daño: ", "OK" if damage_label else "FALLO")
	print("  Dinero: ", "OK" if money_label else "FALLO")
	print("  LevelUp: ", "OK" if level_up_label else "FALLO")
	print("  Slots de armas: ", weapon_slots.size())
	print("  Slots de inventario: ", inventory_slots.size())

func create_level_up_label():
	level_up_label = Label.new()
	level_up_label.name = "LevelUpLabel"
	level_up_label.text = ""
	level_up_label.modulate = Color.GREEN
	level_up_label.visible = false
	level_up_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_up_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	# Añadir al CanvasLayer
	guics16.add_child(level_up_label)
	level_up_label.position = Vector2(400, 100)  # Posición central
	print("✅ LevelUpLabel creado")

func update_health(value: int):
	if health_label:
		health_label.text = "SALUD: " + str(value)

func update_shield(value: int):
	if shield_label:
		shield_label.text = "ESCUDO: " + str(value)

func update_ammo(current: int, max_ammo: int):
	if ammo_label:
		ammo_label.text = "BALAS: " + str(current) + " / " + str(max_ammo)

func update_damage(total_damage: int):
	if damage_label:
		damage_label.text = "DAÑO: " + str(total_damage)

func update_money(amount: int):
	if money_label:
		money_label.text = "$ " + str(amount)

func show_level_up_message(weapon_id: int, new_level: int):
	if level_up_label:
		level_up_label.text = "¡ARMA NIVEL %d!" % new_level
		level_up_label.visible = true
		
		# Ocultar después de 3 segundos
		await get_tree().create_timer(3.0).timeout
		level_up_label.visible = false

func update_weapon_slot(slot: int, weapon_data: Dictionary):
	if slot < 0 or slot >= weapon_slots.size():
		return
	
	var weapon_slot = weapon_slots[slot]
	if weapon_slot and weapon_slot is ColorRect:
		if not weapon_data.get("empty", true):
			weapon_slot.color = weapon_data.get("icon_color", Color(0.5, 0.5, 0.5))
		else:
			weapon_slot.color = Color(0.2, 0.2, 0.2)

func update_inventory_slot(slot: int, item_data: Dictionary):
	if slot < 0 or slot >= inventory_slots.size():
		return
	
	var inv_slot = inventory_slots[slot]
	if inv_slot and inv_slot is ColorRect:
		if not item_data.get("empty", true):
			inv_slot.color = item_data.get("icon_color", Color(0.8, 0.8, 0.8))
		else:
			inv_slot.color = Color(0.3, 0.3, 0.3)

func update_all_weapon_slots(weapons_array: Array):
	for i in range(weapon_slots.size()):
		var weapon_data = {}
		if i < weapons_array.size() and weapons_array[i]:
			weapon_data = weapons_array[i]
		else:
			weapon_data = {"empty": true}
		update_weapon_slot(i, weapon_data)

func update_all_inventory_slots(inventory_array: Array):
	for i in range(inventory_slots.size()):
		var item_data = {}
		if i < inventory_array.size() and inventory_array[i]:
			item_data = inventory_array[i]
		else:
			item_data = {"empty": true}
		update_inventory_slot(i, item_data)

func find_label(label_name: String) -> Label:
	var label = guics16.find_child(label_name, true, false)
	return label as Label

func show_inventory():
	print("Mostrando inventario estilo Borderlands")

func hide_inventory():
	print("Ocultando inventario")
