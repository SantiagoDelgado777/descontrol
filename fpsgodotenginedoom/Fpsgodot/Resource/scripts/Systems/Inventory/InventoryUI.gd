extends CanvasLayer
class_name InventoryUI

# ===== SEÑALES =====
signal inventory_closed()
signal weapon_equipped(weapon_slot: int, item_data: Dictionary)
signal weapon_unequipped(weapon_slot: int, item_data: Dictionary)
signal item_dropped(slot_index: int, item_data: Dictionary)

# ===== CONSTANTES =====
const WEAPON_SLOTS_COUNT: int = 4
const INVENTORY_SLOTS_COUNT: int = 16
const HOVER_DELAY: float = 0.1
const ANIMATION_DURATION: float = 0.2
const SCALE_POP: Vector2 = Vector2(1.05, 1.05)
const SCALE_NORMAL: Vector2 = Vector2.ONE

const EMPTY_SLOT: Dictionary = {
	"name": "Vacío", 
	"description": "", 
	"icon": "⚫", 
	"type": "empty", 
	"value": 0, 
	"empty": true
}

# ===== REFERENCIAS A NODOS =====
@onready var background: ColorRect = $Background
@onready var inventory_panel: Panel = $InventoryPanel
@onready var close_button: Button = $InventoryPanel/MarginContainer/HBoxContainer/CenterArea/Header/CloseButton
@onready var weapon_slots_container: HBoxContainer = $InventoryPanel/MarginContainer/HBoxContainer/CenterArea/WeaponsSection/WeaponSlots
@onready var inventory_grid: GridContainer = $InventoryPanel/MarginContainer/HBoxContainer/CenterArea/InventorySection/InventoryGrid
@onready var item_details_panel: Panel = $ItemDetailsPanel
@onready var item_name_label: Label = $ItemDetailsPanel/MarginContainer/VBoxContainer/ItemNameLabel
@onready var item_description_label: Label = $ItemDetailsPanel/MarginContainer/VBoxContainer/ItemDescriptionLabel
@onready var item_stats_label: Label = $ItemDetailsPanel/MarginContainer/VBoxContainer/ItemStatsLabel

# ===== AUDIO =====
@onready var select_sound: AudioStreamPlayer = $SelectSound if has_node("SelectSound") else null
@onready var open_sound: AudioStreamPlayer = $OpenSound if has_node("OpenSound") else null
@onready var close_sound: AudioStreamPlayer = $CloseSound if has_node("CloseSound") else null
@onready var equip_sound: AudioStreamPlayer = $EquipSound if has_node("EquipSound") else null
@onready var hover_sound: AudioStreamPlayer = $HoverSound if has_node("HoverSound") else null

# ===== REFERENCIAS A STATS =====
@onready var stats_section: Control = $InventoryPanel/MarginContainer/HBoxContainer/StatsSection
@onready var health_label: Label = $InventoryPanel/MarginContainer/HBoxContainer/StatsSection/HealthLabel
@onready var shield_label: Label = $InventoryPanel/MarginContainer/HBoxContainer/StatsSection/ShieldLabel
@onready var damage_label: Label = $InventoryPanel/MarginContainer/HBoxContainer/StatsSection/DamageLabel
@onready var header_stats: Label = $InventoryPanel/MarginContainer/HBoxContainer/StatsSection/HeaderStats
@onready var hseparator: HSeparator = $InventoryPanel/MarginContainer/HBoxContainer/StatsSection/HSeparator

# ===== ARRAYS DE SLOTS =====
var weapon_slots: Array = []
var inventory_slots: Array = []

# ===== DATOS DEL JUGADOR =====
var player_node: Node = null
var weapon_manager: WeaponManager = null
var player_weapons_data: Array = []
var player_inventory_data: Array = []

# ===== ESTADO DE UI =====
var is_processing_action: bool = false

# ===== VARIABLES PARA SELECCIÓN =====
var selected_slot_index: int = -1
var selected_slot_type: String = ""
var selected_item_data: Dictionary = {}

# ===== HOVER SYSTEM =====
var hover_timer: Timer
var current_hover_slot = null
var current_hover_index: int = -1
var current_hover_type: String = ""

# 🔥 Referencia al PlayerUI para el ItemPrompt
var player_ui: Node = null

# ===== INICIALIZACIÓN =====
func _ready():
	add_to_group("InventoryUI")
	
	_setup_ui()
	_setup_hover_timer()
	_get_existing_slots()
	_connect_signals()
	_hide_immediately()
	_find_player_ui()
	
	if item_details_panel:
		print("✅ ItemDetailsPanel encontrado")
	else:
		print("❌ ItemDetailsPanel NO encontrado")
	
	print("✅ InventoryUI inicializada correctamente")

# 🔥 Encontrar PlayerUI
func _find_player_ui():
	player_ui = get_tree().get_first_node_in_group("PlayerUI")
	if not player_ui:
		player_ui = get_tree().get_first_node_in_group("player_ui")
	
	if player_ui:
		print("✅ InventoryUI: PlayerUI encontrado para ItemPrompt")
	else:
		print("⚠️ InventoryUI: No se encontró PlayerUI")

func _get_existing_slots():
	print("\n🔌 ===== CONECTANDO SLOTS =====")
	
	weapon_slots.clear()
	var weapon_children = weapon_slots_container.get_children()
	print("   Encontrados ", weapon_children.size(), " hijos en weapon_slots_container")
	
	for child in weapon_children:
		if child is InventorySlot:
			print("   ✅ Slot arma encontrado: ", child.name, " Index: ", child.slot_index)
			weapon_slots.append(child)
			_connect_slot_signals(child)
		else:
			print("   ⚠️ No es InventorySlot: ", child.name)
	
	inventory_slots.clear()
	var inventory_children = inventory_grid.get_children()
	print("   Encontrados ", inventory_children.size(), " hijos en inventory_grid")
	
	for child in inventory_children:
		if child is InventorySlot:
			print("   ✅ Slot inventario encontrado: ", child.name, " Index: ", child.slot_index)
			inventory_slots.append(child)
			_connect_slot_signals(child)
		else:
			print("   ⚠️ No es InventorySlot: ", child.name)
	
	print("✅ Slots cargados: ", weapon_slots.size(), " armas, ", inventory_slots.size(), " inventario")
	print("🔌 ===== FIN CONEXIÓN SLOTS =====\n")

func _setup_ui():
	inventory_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	inventory_panel.custom_minimum_size = Vector2(800, 600)

func _setup_hover_timer():
	hover_timer = Timer.new()
	hover_timer.one_shot = true
	hover_timer.wait_time = HOVER_DELAY
	hover_timer.timeout.connect(_on_hover_timer_timeout)
	add_child(hover_timer)

func _connect_slot_signals(slot):
	print("   🔗 Conectando slot ", slot.slot_index, " (", slot.slot_type, ")")
	
	if slot.slot_clicked.is_connected(_on_slot_clicked):
		slot.slot_clicked.disconnect(_on_slot_clicked)
	if slot.mouse_entered.is_connected(_on_slot_mouse_entered):
		slot.mouse_entered.disconnect(_on_slot_mouse_entered)
	if slot.mouse_exited.is_connected(_on_slot_mouse_exited):
		slot.mouse_exited.disconnect(_on_slot_mouse_exited)
	
	slot.slot_clicked.connect(_on_slot_clicked)
	slot.mouse_entered.connect(_on_slot_mouse_entered.bind(slot))
	slot.mouse_exited.connect(_on_slot_mouse_exited.bind(slot))
	print("      ✅ Todas las señales conectadas")

func _connect_signals():
	if close_button:
		close_button.pressed.connect(_on_close_pressed)
		close_button.mouse_entered.connect(_on_button_hover.bind(close_button))
		close_button.mouse_exited.connect(_on_button_hover_exit.bind(close_button))
	
	call_deferred("_connect_to_player")

func _connect_to_player():
	player_node = get_tree().get_first_node_in_group("Player")
	if player_node:
		print("🎯 InventoryUI: Conectado a: ", player_node.name)
		
		if player_node.has_signal("inventory_updated"):
			player_node.inventory_updated.connect(_on_inventory_updated)
		
		if player_node.has_signal("equipped_weapons_updated"):
			player_node.equipped_weapons_updated.connect(_on_weapons_updated)
		
		if player_node.has_signal("health_updated"):
			player_node.health_updated.connect(_on_player_health_updated)
		
		if player_node.has_signal("shield_updated"):
			player_node.shield_updated.connect(_on_player_shield_updated)
		
		if player_node.has_signal("weapon_changed"):
			player_node.weapon_changed.connect(_on_player_weapon_changed)
		
		_refresh_player_data()
	else:
		print("⚠️ InventoryUI: Jugador no encontrado")
		await get_tree().create_timer(0.5).timeout
		_connect_to_player()

# ===== HANDLERS PARA STATS =====
func _on_player_health_updated(health_value: int):
	if inventory_panel.visible:
		update_player_stats()

func _on_player_shield_updated(shield_value: int):
	if inventory_panel.visible:
		update_player_stats()

func _on_player_weapon_changed(slot: int, weapon_data: Dictionary):
	if inventory_panel.visible:
		update_player_stats()

func _hide_immediately():
	inventory_panel.hide()
	item_details_panel.hide()
	background.modulate = Color.TRANSPARENT

# ===== MANEJO DE DATOS =====
func _refresh_player_data():
	if not player_node:
		return
	
	weapon_manager = player_node.weapon_manager if player_node.has_node("WeaponManager") else null
	
	if player_node.has_method("get_equipped_weapons"):
		player_weapons_data = player_node.get_equipped_weapons()
	
	if player_node.has_method("get_player_inventory"):
		player_inventory_data = player_node.get_player_inventory()
	
	print("📊 Datos: Equipadas: ", player_weapons_data, " Bolsa: ", player_inventory_data)


func get_slot_data(index: int, type: String) -> Dictionary:
	print("🔍 [InventoryUI] get_slot_data - Index: ", index, " Type: ", type)
	print("   player_weapons_data: ", player_weapons_data)
	print("   player_inventory_data: ", player_inventory_data)
	
	if type == "weapon" and index < player_weapons_data.size():
		var weapon_type = player_weapons_data[index]
		print("   weapon_type encontrado: ", weapon_type)
		if weapon_type != -1 and ItemDatabase.ITEM_DATA.has(weapon_type):
			var data = ItemDatabase.ITEM_DATA[weapon_type].duplicate()
			data["empty"] = false  # 🔥 AÑADIR ESTO
			print("   ✅ Datos del arma: ", data.get("name", "?"))
			return data
		else:
			print("   ❌ Arma no válida o no encontrada en DB")
	
	elif type == "inventory" and index < player_inventory_data.size():
		var item_type = player_inventory_data[index]
		print("   item_type encontrado: ", item_type)
		if item_type != -1 and ItemDatabase.ITEM_DATA.has(item_type):
			var data = ItemDatabase.ITEM_DATA[item_type].duplicate()
			data["empty"] = false  # 🔥 AÑADIR ESTO
			print("   ✅ Datos del item: ", data.get("name", "?"))
			return data
		else:
			print("   ❌ Item no válido o no encontrado en DB")
	
	print("   ❌ Retornando EMPTY_SLOT")
	var empty = EMPTY_SLOT.duplicate()
	empty["empty"] = true  # 🔥 ASEGURAR QUE TENGA "empty": true
	return empty

func load_inventory(weapons: Array, inventory: Array):
	print("\n🎯 ===== CARGANDO INVENTARIO =====")
	print("   weapons recibido: ", weapons)
	print("   inventory recibido: ", inventory)
	
	player_weapons_data = weapons.duplicate()
	player_inventory_data = inventory.duplicate()
	
	print("   player_weapons_data guardado: ", player_weapons_data)
	print("   player_inventory_data guardado: ", player_inventory_data)
	
	_update_weapons_display()
	_update_inventory_display()
	_clear_all_selections()
	
	print("✅ InventoryUI cargada")

func _update_weapons_display():
	for i in range(weapon_slots.size()):
		var data = get_slot_data(i, "weapon")
		weapon_slots[i].set_item_data(data)

func _update_inventory_display():
	for i in range(inventory_slots.size()):
		var data = get_slot_data(i, "inventory")
		inventory_slots[i].set_item_data(data)

# ===== MANEJO DE CLICS =====
func _on_slot_clicked(index: int, type: String, item_data: Dictionary, button: int):
	if item_data.is_empty() or item_data.get("empty", true) or is_processing_action:
		return
	
	is_processing_action = true
	
	if select_sound:
		select_sound.play()
	
	if button == MOUSE_BUTTON_LEFT:
		_handle_left_click(index, type, item_data)
	
	await get_tree().create_timer(0.1).timeout
	is_processing_action = false

func _handle_left_click(index: int, type: String, item_data: Dictionary):
	if selected_slot_index == -1:
		selected_slot_index = index
		selected_slot_type = type
		selected_item_data = item_data
		
		_clear_all_selections()
		_set_slot_selected(index, type, true)
		
		if equip_sound:
			equip_sound.play()
	
	elif selected_slot_index != index or selected_slot_type != type:
		_process_swap(selected_slot_index, selected_slot_type, selected_item_data,
					 index, type, item_data)
		
		_clear_all_selections()
		selected_slot_index = -1
		selected_slot_type = ""
		selected_item_data = {}
	
	else:
		_clear_all_selections()
		selected_slot_index = -1
		selected_slot_type = ""
		selected_item_data = {}

func _process_swap(index_a: int, type_a: String, data_a: Dictionary,
				  index_b: int, type_b: String, data_b: Dictionary):
	
	var a_is_weapon = type_a == "weapon"
	var b_is_weapon = type_b == "weapon"
	
	var a_is_active = type_a == "weapon" and index_a < weapon_slots.size()
	var b_is_active = type_b == "weapon" and index_b < weapon_slots.size()
	
	if a_is_weapon and b_is_weapon:
		if a_is_active and b_is_active:
			weapon_unequipped.emit(index_a, data_a)
			weapon_unequipped.emit(index_b, data_b)
			weapon_equipped.emit(index_a, data_b)
			weapon_equipped.emit(index_b, data_a)
			
		elif a_is_active and not b_is_active:
			weapon_unequipped.emit(index_a, data_a)
			weapon_equipped.emit(index_a, data_b)
			
		elif not a_is_active and b_is_active:
			weapon_equipped.emit(index_b, data_a)
			weapon_unequipped.emit(index_b, data_b)
	
	_play_equip_animation(index_a, type_a)
	_play_equip_animation(index_b, type_b)

func _clear_all_selections():
	for slot in weapon_slots:
		slot.set_selected(false)
	for slot in inventory_slots:
		slot.set_selected(false)

func _set_slot_selected(index: int, type: String, selected: bool):
	var slot = get_slot(index, type)
	if slot:
		slot.set_selected(selected)

func get_slot(index: int, type: String):
	if type == "weapon" and index < weapon_slots.size():
		return weapon_slots[index]
	elif type == "inventory" and index < inventory_slots.size():
		return inventory_slots[index]
	return null

# ===== ANIMACIONES =====
func _play_equip_animation(index: int, type: String):
	var slot = get_slot(index, type)
	if slot:
		slot.play_equip_animation()

# ===== 🔥 HOVER Y PROMPT - USANDO PlayerUI =====
func _on_slot_mouse_entered(slot):
	print("🖱️ [InventoryUI] MOUSE ENTERED - Slot: ", slot.slot_index, " Tipo: ", slot.slot_type)
	current_hover_slot = slot
	current_hover_index = slot.slot_index
	current_hover_type = slot.slot_type
	hover_timer.start()

func _on_slot_mouse_exited(slot):
	print("🖱️ [InventoryUI] MOUSE EXITED - Slot: ", slot.slot_index)
	hover_timer.stop()
	_hide_item_prompt()
	current_hover_slot = null

func _on_hover_timer_timeout():
	print("⏰ [InventoryUI] Hover timer timeout - Mostrando prompt para slot ", current_hover_index)
	if not current_hover_slot:
		return
	
	var item_data = get_slot_data(current_hover_index, current_hover_type)
	print("   item_data recibido: ", item_data)
	print("   item_data empty? ", item_data.is_empty())
	print("   item_data.get('empty'): ", item_data.get("empty", "NO KEY"))
	
	if not item_data.is_empty() and not item_data.get("empty", true):
		print("   ✅ Mostrando prompt para: ", item_data.get("name", "?"))
		_show_item_prompt(item_data)
	else:
		print("   ❌ Item vacío o no encontrado")

# 🔥 Mostrar el ItemPrompt usando PlayerUI
func _show_item_prompt(item_data: Dictionary):
	if not player_ui or not player_ui.has_method("show_item_prompt"):
		_find_player_ui()
		if not player_ui or not player_ui.has_method("show_item_prompt"):
			print("⚠️ InventoryUI: No se puede mostrar prompt - PlayerUI no disponible")
			return
	
	var display_data = item_data.duplicate()
	display_data["from_inventory"] = true
	
	# Obtener posición del slot
	var slot_rect = current_hover_slot.get_global_rect()
	var prompt_position = Vector2(slot_rect.position.x + slot_rect.size.x + 10, slot_rect.position.y)
	
	player_ui.show_item_prompt(display_data, true, prompt_position)
	print("   ✅ ItemPrompt mostrado para: ", item_data.get("name", "?"))

# 🔥 Ocultar el ItemPrompt
func _hide_item_prompt():
	if player_ui and player_ui.has_method("hide_item_prompt"):
		player_ui.hide_item_prompt()
		print("   🔥 ItemPrompt ocultado")

# ===== HOVER DE BOTONES =====
func _on_button_hover(button: Button):
	if hover_sound:
		hover_sound.play()
	var tween = create_tween()
	tween.tween_property(button, "scale", SCALE_POP, 0.1)

func _on_button_hover_exit(button: Button):
	var tween = create_tween()
	tween.tween_property(button, "scale", SCALE_NORMAL, 0.1)

# ===== APERTURA/CIERRE =====
func show_inventory():
	print("\n🎯 InventoryUI.show_inventory()")
	
	if open_sound:
		open_sound.play()
	
	_refresh_player_data()
	load_inventory(player_weapons_data, player_inventory_data)
	
	update_player_stats()
	
	inventory_panel.show()
	background.show()
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(background, "modulate", Color(0, 0, 0, 0.8), ANIMATION_DURATION)
	tween.tween_property(inventory_panel, "scale", Vector2.ONE, ANIMATION_DURATION).from(Vector2(0.9, 0.9))

func _on_weapons_updated(weapons_data: Array):
	player_weapons_data = weapons_data
	if inventory_panel.visible:
		_update_weapons_display()
		update_player_stats()

func hide_inventory():
	print("\n🎯 InventoryUI.hide_inventory()")
	
	if close_sound:
		close_sound.play()
	
	_hide_item_prompt()
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(background, "modulate", Color.TRANSPARENT, ANIMATION_DURATION)
	tween.tween_property(inventory_panel, "scale", Vector2(0.9, 0.9), ANIMATION_DURATION)
	
	await tween.finished
	
	inventory_panel.hide()
	item_details_panel.hide()
	inventory_closed.emit()

func _on_close_pressed():
	hide_inventory()

# ===== HANDLERS DE SEÑALES EXTERNAS =====
func _on_inventory_updated(inventory_data: Array):
	player_inventory_data = inventory_data
	if inventory_panel.visible:
		_update_inventory_display()

# ===== UTILIDADES =====
func is_open() -> bool:
	return inventory_panel.visible

# ===== INPUT =====
func _input(event):
	if not visible or not inventory_panel.visible:
		return
	
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("inventory"):
		_on_close_pressed()
		get_viewport().set_input_as_handled()

# ===== ACTUALIZACIÓN DE ESTADÍSTICAS =====
func update_player_stats():
	if not player_node:
		return
	
	var health = 0
	var max_health = 100
	var shield = 0
	var max_shield = 100
	var damage = 0
	
	if player_node.has_method("get_health"):
		health = player_node.get_health()
	elif PlayerState:
		health = PlayerState.health
		max_health = PlayerState.max_health
	
	if player_node.has_method("get_shield"):
		shield = player_node.get_shield()
	elif PlayerState:
		shield = PlayerState.shield
		max_shield = PlayerState.max_shield
	
	if weapon_manager and weapon_manager.current_weapon:
		damage = weapon_manager.current_weapon.get("damage", 0)
		
		var weapon_id = weapon_manager.current_weapon.get("weapon_type", -1)
		if weapon_id != -1 and has_node("/root/WeaponLevelSystem"):
			var level_system = get_node("/root/WeaponLevelSystem")
			if level_system and level_system.has_method("get_weapon_stats"):
				var stats = level_system.get_weapon_stats(weapon_id)
				damage += stats.get("damage_bonus", 0)
	
	if health_label:
		health_label.text = "❤️ SALUD: %d/%d" % [health, max_health]
	
	if shield_label:
		shield_label.text = "🛡️ ESCUDO: %d/%d" % [shield, max_shield]
	
	if damage_label:
		damage_label.text = "💥 DAÑO: %d" % damage
