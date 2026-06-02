extends Panel
class_name InventoryItem

# ===== SEÑALES =====
signal action_requested(item_id: int, action: String)
signal slot_clicked(slot_index: int, slot_type: String, item_data: Dictionary, button: int)
signal drag_started(slot_index: int, slot_type: String, item_data: Dictionary)
signal drag_ended(slot_index: int, slot_type: String, item_data: Dictionary)
signal mouse_entered_slot(slot: InventoryItem)
signal mouse_exited_slot(slot: InventoryItem)

# ===== CONSTANTES =====
const COLOR_NORMAL = Color(0.2, 0.2, 0.25, 0.8)
const COLOR_SELECTED = Color(0.3, 0.5, 0.8, 0.3)
const COLOR_UNAFFORDABLE = Color(0.3, 0.2, 0.2, 0.6)
const COLOR_OUT_OF_STOCK = Color(0.3, 0.2, 0.2, 0.8)
const COLOR_WEAPON_SLOT = Color(0.3, 0.1, 0.1, 1.0)
const COLOR_EMPTY = Color(0.15, 0.15, 0.15, 1.0)

const RARITY_COLORS = {
	"common": Color.TRANSPARENT,
	"rare": Color(1, 0.5, 0, 0.2),
	"legendary": Color(1, 0.8, 0, 0.3),
	"epic": Color(0.5, 0, 1, 0.2)
}

# ===== EXPORT VARIABLES =====
@export var slot_index: int = 0
@export_enum("inventory", "weapon", "shop") var slot_type: String = "inventory"
@export var enable_drag: bool = true
@export var enable_debug_logs: bool = true

# ===== REFERENCIAS A NODOS =====
@onready var background: ColorRect = $Background
@onready var highlight: ColorRect = $Highlight
@onready var glow_effect: ColorRect = $GlowEffect
@onready var hbox_container: HBoxContainer = $HBoxContainer
@onready var item_icon = $HBoxContainer/ItemIcon
@onready var vbox_container: VBoxContainer = $HBoxContainer/VBoxContainer
@onready var item_name_label: Label = $HBoxContainer/VBoxContainer/ItemNameLabel
@onready var item_description_label: Label = $HBoxContainer/VBoxContainer/ItemDescriptionLabel
@onready var item_price_label: Label = $HBoxContainer/VBoxContainer/ItemPriceLabel
@onready var item_stock_label: Label = $HBoxContainer/VBoxContainer/ItemStockLabel
@onready var action_button: Button = $HBoxContainer/ActionButton
@onready var hover_sound: AudioStreamPlayer = $HoverSound
@onready var click_sound: AudioStreamPlayer = $ClickSound
@onready var pulse_animation: AnimationPlayer = $PulseAnimation

# ===== VARIABLES DE ESTADO =====
var item_id: int = -1
var current_tab: String = "buy"
var item_data: Dictionary = {}
var shop_node: Node = null
var player_node: Node = null

var is_selected: bool = false:
	set(value):
		if is_selected == value:
			return
		is_selected = value
		_update_selection_state()

var can_afford: bool = false:
	set(value):
		if can_afford == value:
			return
		can_afford = value
		_update_affordability_state()

var is_available: bool = true:
	set(value):
		if is_available == value:
			return
		is_available = value
		_update_availability_state()

var is_dragging: bool = false

# ===== INICIALIZACIÓN =====
func _ready():
	_setup_connections()
	_setup_initial_style()
	mouse_filter = Control.MOUSE_FILTER_STOP

func _setup_connections():
	if action_button:
		action_button.pressed.connect(_on_action_button_pressed)
	
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	focus_entered.connect(_on_focus_entered)
	focus_exited.connect(_on_focus_exited)

func _setup_initial_style():
	if highlight:
		highlight.modulate = Color.TRANSPARENT
	if glow_effect:
		glow_effect.modulate = Color.TRANSPARENT
	if background:
		background.color = COLOR_NORMAL

# ===== CONFIGURACIÓN SEGÚN MODO =====
func setup_shop(id: int, data: Dictionary, tab: String, shop: Node, player: Node) -> void:
	item_id = id
	item_data = data
	current_tab = tab
	shop_node = shop
	player_node = player
	slot_type = "shop"
	
	_debug_log("Configurando ShopItem - ID: %d, Pestaña: %s" % [item_id, tab])
	
	_show_shop_elements()
	update_display()
	check_availability()
	check_affordability()
	_update_visual_state()

func setup_inventory(index: int, data: Dictionary, type: String, player: Node) -> void:
	slot_index = index
	item_data = data
	slot_type = type
	player_node = player
	item_id = data.get("weapon_type", data.get("id", -1))
	
	_debug_log("Configurando InventoryItem - Index: %d, Tipo: %s" % [slot_index, slot_type])
	
	_hide_shop_elements()
	_update_inventory_appearance()

func _show_shop_elements():
	custom_minimum_size = Vector2(300, 80)
	size = Vector2(300, 80)
	
	if item_price_label:
		item_price_label.show()
	if item_stock_label:
		item_stock_label.show()
	if action_button:
		action_button.show()
	if item_description_label:
		item_description_label.show()

func _hide_shop_elements():
	custom_minimum_size = Vector2(64, 64)
	size = Vector2(64, 64)
	
	if item_price_label:
		item_price_label.hide()
	if item_stock_label:
		item_stock_label.hide()
	if action_button:
		action_button.hide()
	if item_description_label:
		item_description_label.hide()

# ===== ACTUALIZACIÓN DE APARIENCIA =====
func _update_inventory_appearance():
	if item_data.is_empty() or item_data.get("empty", false):
		_apply_empty_appearance()
	else:
		_apply_item_appearance()
	
	_update_rarity_glow()
	_update_selection_state()

func _apply_empty_appearance():
	if item_icon is Label:
		item_icon.text = "⚫"
		item_icon.add_theme_color_override("font_color", Color(0.3, 0.3, 0.3, 1))
	
	if item_name_label:
		item_name_label.text = "Vacío"
		item_name_label.hide()
	
	#tooltip_text = "Slot vacío"
	
	if slot_type == "weapon":
		background.color = COLOR_WEAPON_SLOT * 0.5
	else:
		background.color = COLOR_EMPTY

func _apply_item_appearance():
	if item_icon is Label:
		item_icon.text = item_data.get("icon", "📦")
		item_icon.add_theme_color_override("font_color", Color(1, 1, 0, 1))
	
	if item_name_label:
		item_name_label.text = item_data.get("name", "Item")
		item_name_label.show()
	
	if slot_type == "weapon":
		background.color = COLOR_WEAPON_SLOT
	else:
		background.color = COLOR_NORMAL
	
	_build_tooltip()

# ===== MÉTODOS DE SHOP =====
func update_display():
	if item_name_label:
		item_name_label.text = item_data.get("name", "Desconocido")
	
	if item_description_label:
		item_description_label.text = item_data.get("description", "")
	
	_update_icon()
	
	match current_tab:
		"buy":
			_setup_buy_display()
		"sell":
			_setup_sell_display()
		"ammo":
			_setup_ammo_display()

func _update_icon():
	if not item_icon:
		return
	
	var icon_data = item_data.get("icon", "?")
	var texture_path = item_data.get("texture", "")
	
	if item_icon is Label:
		item_icon.text = icon_data if icon_data is String else "?"
	elif item_icon is TextureRect and texture_path and ResourceLoader.exists(texture_path):
		item_icon.texture = load(texture_path)

func _setup_buy_display():
	var price = get_buy_price()
	
	if item_price_label:
		if price > 0:
			item_price_label.text = "Precio: $%d" % price
		else:
			item_price_label.text = "Precio: N/A"
	
	if item_stock_label:
		var stock = item_data.get("stock", -1)
		if stock == -1:
			item_stock_label.text = "Stock: Ilimitado"
		else:
			item_stock_label.text = "Stock: %d" % stock
	
	action_button.text = "COMPRAR"

func _setup_sell_display():
	var price = get_sell_price()
	
	if item_price_label:
		item_price_label.text = "Venta: $%d" % price
	
	if item_stock_label:
		item_stock_label.text = ""
	
	action_button.text = "VENDER"

func _setup_ammo_display():
	if item_data.get("type") != "weapon":
		hide()
		return
	
	var price = get_ammo_price()
	
	if item_price_label:
		item_price_label.text = "Recarga: $%d" % price
	
	if item_stock_label:
		item_stock_label.text = ""
	
	action_button.text = "RECARGAR"

func get_buy_price() -> int:
	if shop_node and shop_node.has_method("get_buy_price"):
		return shop_node.get_buy_price(item_id)
	
	var base_value = item_data.get("value", 0)
	if base_value > 0:
		if item_data.get("type") == "weapon":
			return base_value * 5
		return base_value
	return 0

func get_sell_price() -> int:
	if shop_node and shop_node.has_method("get_sell_price"):
		return shop_node.get_sell_price(item_id)
	
	var base_value = item_data.get("value", 0)
	if base_value > 0:
		return int(base_value * 0.5)
	return 0

func get_ammo_price() -> int:
	if shop_node and shop_node.has_method("get_ammo_price"):
		return shop_node.get_ammo_price(item_id)
	
	var max_ammo = item_data.get("max_ammo", 30)
	return max_ammo * 2

func check_availability():
	if current_tab == "buy":
		var stock = item_data.get("stock", -1)
		is_available = stock != 0
	else:
		is_available = true

func check_affordability():
	if current_tab != "buy":
		can_afford = true
		return
	
	var price = get_buy_price()
	var player_money = _get_player_money()
	can_afford = player_money >= price
	
	if item_price_label:
		item_price_label.modulate = Color.GREEN if can_afford else Color.RED

func _get_player_money() -> int:
	if GLOBAL:
		return GLOBAL.get_global_money()
	elif player_node and player_node.has_method("get_money"):
		return player_node.get_money()
	return 0

func update_button_state():
	if current_tab == "buy":
		action_button.disabled = not is_available or not can_afford
		if not is_available:
			action_button.text = "AGOTADO"
	else:
		action_button.disabled = false

func _update_affordability_state():
	update_button_state()
	_update_visual_state()

func _update_availability_state():
	update_button_state()
	_update_visual_state()

func _update_visual_state():
	if not background:
		return
	
	if not is_available:
		background.color = COLOR_OUT_OF_STOCK
	elif not can_afford and current_tab == "buy":
		background.color = COLOR_UNAFFORDABLE
	else:
		background.color = COLOR_NORMAL

# ===== ACTUALIZACIONES COMUNES =====
func _build_tooltip():
	var name_str = item_data.get("name", "Item")
	var desc_str = item_data.get("description", "")
	var type_str = item_data.get("type", "")
	
	var tooltip = "[b]" + name_str + "[/b]\n" + desc_str
	
	match type_str:
		"weapon":
			var damage = item_data.get("damage", 0)
			var fire_rate = item_data.get("fire_rate", 0.3)
			var ammo = item_data.get("max_ammo", 0)
			tooltip += "\n\n[b]Estadísticas:[/b]"
			tooltip += "\n   • Daño: %d" % damage
			tooltip += "\n   • Cadencia: %.1fs" % fire_rate
			tooltip += "\n   • Cargador: %d" % ammo
		
		"consumable":
			var heal = item_data.get("heal_amount", 0)
			var shield = item_data.get("shield_amount", 0)
			if heal > 0:
				tooltip += "\n\n❤️ Cura: %d HP" % heal
			if shield > 0:
				tooltip += "\n\n🛡️ Escudo: +%d" % shield
	
	tooltip_text = tooltip

func _update_rarity_glow():
	if item_data.is_empty() or item_data.get("empty", false):
		if glow_effect:
			glow_effect.modulate = Color.TRANSPARENT
		return
	
	var rarity = item_data.get("rarity", "common")
	if glow_effect:
		glow_effect.modulate = RARITY_COLORS.get(rarity, Color.TRANSPARENT)

func _update_selection_state():
	var tween = create_tween()
	tween.set_parallel(true)
	
	if is_selected:
		if highlight:
			tween.tween_property(highlight, "modulate", Color(1, 1, 1, 0.2), 0.1)
		tween.tween_property(self, "scale", Vector2(1.02, 1.02), 0.1)
	else:
		if highlight:
			tween.tween_property(highlight, "modulate", Color.TRANSPARENT, 0.1)
		tween.tween_property(self, "scale", Vector2.ONE, 0.1)

# ===== EVENTOS DE MOUSE =====
func _on_mouse_entered():
	if hover_sound:
		hover_sound.play()
	is_selected = true
	mouse_entered_slot.emit(self)

func _on_mouse_exited():
	if not is_dragging:
		is_selected = false
		mouse_exited_slot.emit(self)

func _on_focus_entered():
	is_selected = true

func _on_focus_exited():
	is_selected = false

func _on_action_button_pressed():
	if click_sound:
		click_sound.play()
	
	if slot_type == "shop":
		action_requested.emit(item_id, current_tab)
	else:
		slot_clicked.emit(slot_index, slot_type, item_data, MOUSE_BUTTON_LEFT)

# ===== DRAG & DROP (GODOT 4 NATIVO) =====
func _gui_input(event):
	if slot_type == "shop":
		return
	
	if item_data.is_empty() or item_data.get("empty", false):
		return
	
	if event is InputEventMouseButton and event.pressed:
		_handle_mouse_click(event)

func _handle_mouse_click(event: InputEventMouseButton):
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			slot_clicked.emit(slot_index, slot_type, item_data, event.button_index)
		MOUSE_BUTTON_RIGHT:
			slot_clicked.emit(slot_index, slot_type, item_data, event.button_index)

func _get_drag_data(at_position: Vector2):
	if not enable_drag or slot_type == "shop" or item_data.is_empty() or item_data.get("empty", false):
		return null
	
	is_dragging = true
	
	var preview = Label.new()
	preview.text = item_icon.text if item_icon is Label else "📦"
	preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	preview.add_theme_font_size_override("font_size", 32)
	preview.add_theme_color_override("font_color", Color(1, 1, 0, 1))
	preview.size = Vector2(64, 64)
	set_drag_preview(preview)
	
	modulate = Color(1, 1, 1, 0.3)
	
	drag_started.emit(slot_index, slot_type, item_data)
	
	_debug_log("Drag iniciado - Slot: %d, Item: %s" % [slot_index, item_data.get("name", "?")])
	
	return {
		"slot_index": slot_index,
		"slot_type": slot_type,
		"item_data": item_data,
		"source_control": self
	}

func _can_drop_data(at_position: Vector2, data) -> bool:
	if typeof(data) != TYPE_DICTIONARY:
		return false
	
	if slot_type == "shop":
		return false
	
	if data.has("slot_index") and data.slot_index == slot_index and data.slot_type == slot_type:
		return false
	
	return true

func _drop_data(at_position: Vector2, data) -> void:
	if not _can_drop_data(at_position, data):
		return
	
	_debug_log("Drop recibido en slot %d desde slot %d" % [slot_index, data.slot_index])
	
	var temp_data = item_data.duplicate()
	set_item_data(data.item_data)
	
	if data.source_control and is_instance_valid(data.source_control):
		data.source_control.set_item_data(temp_data)
	
	if click_sound:
		click_sound.play()

func _notification(what):
	if what == NOTIFICATION_DRAG_END:
		_end_drag()

func _end_drag():
	if is_dragging:
		is_dragging = false
		modulate = Color.WHITE
		drag_ended.emit(slot_index, slot_type, item_data)
		_debug_log("Drag finalizado")

# ===== CANCELACIÓN =====
func cancel_drag():
	if is_dragging:
		is_dragging = false
		modulate = Color.WHITE

# ===== ANIMACIONES =====
func play_use_animation():
	if pulse_animation and pulse_animation.has_animation("use"):
		pulse_animation.play("use")
	else:
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(self, "scale", Vector2(0.8, 0.8), 0.1)
		tween.tween_property(self, "modulate", Color(1, 1, 1, 0.5), 0.1)
		tween.tween_property(self, "scale", Vector2.ONE, 0.1).set_delay(0.1)
		tween.tween_property(self, "modulate", Color.WHITE, 0.1).set_delay(0.1)

func play_error_animation():
	var tween = create_tween()
	var original_pos = position
	tween.tween_property(self, "position", original_pos + Vector2(5, 0), 0.02)
	tween.tween_property(self, "position", original_pos - Vector2(5, 0), 0.02)
	tween.tween_property(self, "position", original_pos + Vector2(3, 0), 0.02)
	tween.tween_property(self, "position", original_pos - Vector2(3, 0), 0.02)
	tween.tween_property(self, "position", original_pos, 0.02)

# ===== GETTERS Y SETTERS =====
func set_item_data(new_data: Dictionary):
	item_data = new_data.duplicate() if new_data and not new_data.is_empty() else {}
	_update_inventory_appearance()

func get_item_id() -> int:
	return item_id

func get_item_name() -> String:
	return item_data.get("name", "Desconocido")

func get_item_type() -> String:
	return item_data.get("type", "")

func get_tab() -> String:
	return current_tab

func is_interactable() -> bool:
	if current_tab == "buy":
		return is_available and can_afford
	return true

func get_item_data() -> Dictionary:
	return item_data.duplicate()

func is_empty() -> bool:
	return item_data.is_empty() or item_data.get("empty", false)

# ===== UTILIDADES =====
func _debug_log(message: String) -> void:
	if enable_debug_logs:
		print("🛍️ [InventoryItem] %s" % message)
