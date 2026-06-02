# core/ShopItem.gd
extends Panel
#class_name ShopItem

# Señales
signal action_requested(item_data: ShopData, action_type: String)
signal focus_changed(has_focus: bool)

# Referencias UI
@onready var item_icon: Control = $HBoxContainer/ItemIcon
@onready var item_name_label: Label = $HBoxContainer/VBoxContainer/ItemNameLabel
@onready var item_description_label: Label = $HBoxContainer/VBoxContainer/ItemDescriptionLabel
@onready var item_price_label: Label = $HBoxContainer/VBoxContainer/ItemPriceLabel
@onready var item_stock_label: Label = $HBoxContainer/VBoxContainer/ItemStockLabel
@onready var action_button: Button = $HBoxContainer/ActionButton
@onready var hover_sound: AudioStreamPlayer = $HoverSound
@onready var click_sound: AudioStreamPlayer = $ClickSound

# Estado visual
var shop_data: ShopData = null
var action_type: String = "buy"
var is_selected: bool = false
var can_afford: bool = false

# Referencias a servicios (inyectadas)
var price_calculator: IPriceCalculator = null
var focus_manager: FocusManager = null

func _ready():
	setup_connections()
	setup_visual_style()

func setup_connections():
	if action_button:
		action_button.pressed.connect(_on_action_pressed)
		action_button.mouse_entered.connect(_on_button_hover)
		action_button.mouse_exited.connect(_on_button_hover_end)
	
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	focus_entered.connect(_on_focus_entered)
	focus_exited.connect(_on_focus_exited)

func setup_visual_style():
	# Configurar estilos base
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.15, 0.15, 0.2, 0.9)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_right = 8
	style.corner_radius_bottom_left = 8
	add_theme_stylebox_override("panel", style)

func setup(data: ShopData, action: String, price_calc: IPriceCalculator = null):
	shop_data = data
	action_type = action
	price_calculator = price_calc
	
	update_display()

func update_display():
	if not shop_data:
		return
	
	# Actualizar UI básica
	item_name_label.text = shop_data.name
	item_description_label.text = shop_data.description
	
	# Actualizar icono
	if item_icon is Label:
		item_icon.text = shop_data.icon if shop_data.icon is String else "?"
	elif item_icon is TextureRect and shop_data.icon is Texture2D:
		item_icon.texture = shop_data.icon
	
	# Actualizar precio
	update_price()
	
	# Actualizar stock
	update_stock()
	
	# Actualizar botón
	update_button()

func update_price():
	if not item_price_label or not price_calculator:
		return
	
	var price = price_calculator.get_price(shop_data.id, action_type)
	can_afford = price_calculator.can_afford(shop_data.id, action_type)
	
	if price > 0:
		item_price_label.text = "%s: $%d" % [_get_price_label(), price]
		item_price_label.modulate = Color.GREEN if can_afford else Color.RED
	else:
		item_price_label.text = "%s: N/A" % _get_price_label()
		item_price_label.modulate = Color.GRAY

func _get_price_label() -> String:
	match action_type:
		"buy": return "Precio"
		"sell": return "Venta"
		"ammo": return "Recarga"
		_: return "Precio"

func update_stock():
	if not item_stock_label or action_type != "buy":
		item_stock_label.text = ""
		return
	
	if shop_data.stock == -1:
		item_stock_label.text = "Stock: Ilimitado"
		item_stock_label.modulate = Color.GREEN
	else:
		item_stock_label.text = "Stock: %d" % shop_data.stock
		item_stock_label.modulate = Color.YELLOW if shop_data.stock <= 2 else Color.WHITE

func update_button():
	if not action_button:
		return
	
	action_button.text = action_type.to_upper()
	action_button.disabled = not _can_perform_action()

func _can_perform_action() -> bool:
	if action_type == "buy" and shop_data.stock == 0:
		return false
	if action_type == "buy" and not can_afford:
		return false
	return true

func set_selected(selected: bool):
	if is_selected == selected:
		return
	
	is_selected = selected
	var tween = create_tween()
	tween.set_parallel(true)
	
	if selected:
		tween.tween_property(self, "scale", Vector2(1.02, 1.02), 0.1)
		tween.tween_property(self, "modulate", Color(1, 1, 1, 1), 0.1)
		action_button.grab_focus()
	else:
		tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.1)
		tween.tween_property(self, "modulate", Color(1, 1, 1, 0.9), 0.1)
	
	focus_changed.emit(selected)

# Event Handlers
func _on_mouse_entered():
	if hover_sound:
		hover_sound.play()
	set_selected(true)

func _on_mouse_exited():
	if not has_focus():
		set_selected(false)

func _on_focus_entered():
	set_selected(true)

func _on_focus_exited():
	set_selected(false)

func _on_button_hover():
	if hover_sound:
		hover_sound.play()

func _on_button_hover_end():
	pass

func _on_action_pressed():
	if click_sound:
		click_sound.play()
	
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(0.95, 0.95), 0.05)
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.05)
	
	action_requested.emit(shop_data, action_type)
