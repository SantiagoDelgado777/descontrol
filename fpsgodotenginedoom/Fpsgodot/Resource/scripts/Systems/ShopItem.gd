extends Panel
class_name ShopItem

# Señales
signal action_requested(item_id: int, action: String)

# Referencias a nodos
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

# Variables
var item_id: int = -1
var item_data: Dictionary = {}
var current_tab: String = "buy"
var shop_node: Node
var player_node: Node
var player_ui: Node = null

# ===== INICIALIZACIÓN =====
func _ready():
	# 🔥 IMPORTANTE: Asegurar que el Panel recibe eventos de mouse
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	
	# Conectar señales de mouse
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	
	# También conectar para los hijos si es necesario
	if action_button:
		action_button.mouse_entered.connect(_on_mouse_entered)
		action_button.mouse_exited.connect(_on_mouse_exited)
	
	call_deferred("_find_player_ui")
	
	print("✅ ShopItem._ready - ID pendiente, mouse conectado")

func _find_player_ui():
	player_ui = get_tree().get_first_node_in_group("PlayerUI")
	if not player_ui:
		player_ui = get_tree().get_first_node_in_group("player_ui")
	if not player_ui:
		player_ui = get_tree().root.find_child("PlayerUI", true, false)
	
	if player_ui:
		print("✅ ShopItem: PlayerUI encontrado")
	else:
		print("⚠️ ShopItem: No se encontró PlayerUI")

func setup_shop(id: int, data: Dictionary, tab: String, shop: Node, player: Node):
	item_id = id
	item_data = data
	current_tab = tab
	shop_node = shop
	player_node = player
	
	print("🎯 ShopItem.setup_shop - ID: ", id, " Tab: ", tab)
	update_display()
	connect_signals()

# ===== DISPLAY =====
func update_display():
	if item_name_label:
		item_name_label.text = item_data.get("name", "Item")
	
	if item_description_label:
		item_description_label.text = item_data.get("description", "")
	
	# Configurar icono
	if item_icon:
		var icon_text = item_data.get("icon", "📦")
		if item_icon is Label:
			item_icon.text = icon_text
		elif item_icon is TextureRect:
			var texture_path = item_data.get("texture", "")
			if texture_path and ResourceLoader.exists(texture_path):
				item_icon.texture = load(texture_path)
	
	# Configurar según pestaña
	match current_tab:
		"buy":
			setup_buy_display()
		"sell":
			setup_sell_display()
		"ammo":
			setup_ammo_display()

func setup_buy_display():
	var price = get_buy_price()
	if item_price_label:
		item_price_label.text = "Precio: $" + str(price)
		item_price_label.show()
	
	var stock = item_data.get("stock", -1)
	if item_stock_label:
		if stock == -1:
			item_stock_label.text = "Stock: Ilimitado"
		else:
			item_stock_label.text = "Stock: " + str(stock)
		item_stock_label.show()
	
	if action_button:
		action_button.text = "COMPRAR"
		action_button.show()

func setup_sell_display():
	var price = get_sell_price()
	if item_price_label:
		item_price_label.text = "Venta: $" + str(price)
		item_price_label.show()
	
	if item_stock_label:
		item_stock_label.hide()
	
	if action_button:
		action_button.text = "VENDER"
		action_button.show()

func setup_ammo_display():
	if item_data.get("type") != "weapon":
		hide()
		return
	
	var price = get_ammo_price()
	if item_price_label:
		item_price_label.text = "Recarga: $" + str(price)
		item_price_label.show()
	
	if item_stock_label:
		item_stock_label.hide()
	
	if action_button:
		action_button.text = "RECARGAR"
		action_button.show()

# ===== PRECIOS =====
func get_buy_price() -> int:
	if shop_node and shop_node.has_method("get_buy_price"):
		return shop_node.get_buy_price(item_id)
	
	var base_value = item_data.get("value", 0)
	if base_value > 0:
		if item_data.get("type") == "weapon":
			return base_value * 5
		return base_value
	return 100

func get_sell_price() -> int:
	if shop_node and shop_node.has_method("get_sell_price"):
		return shop_node.get_sell_price(item_id)
	
	var base_value = item_data.get("value", 0)
	if base_value > 0:
		return int(base_value * 0.5)
	return 50

func get_ammo_price() -> int:
	if shop_node and shop_node.has_method("get_ammo_price"):
		return shop_node.get_ammo_price(item_id)
	
	var max_ammo = item_data.get("max_ammo", 30)
	return max_ammo * 2

# ===== SEÑALES =====
func connect_signals():
	if action_button:
		if not action_button.pressed.is_connected(_on_action_button_pressed):
			action_button.pressed.connect(_on_action_button_pressed)

func _on_action_button_pressed():
	print("🛒 Botón presionado para item: ", item_id, " acción: ", current_tab)
	if click_sound:
		click_sound.play()
	action_requested.emit(item_id, current_tab)

# ===== HOVER - MOSTRAR ITEM PROMPT =====
func _on_mouse_entered():
	print("🖱️ [ShopItem] MOUSE ENTERED - Item: ", item_data.get("name", "?"), " Tab: ", current_tab)
	
	if hover_sound:
		hover_sound.play()
	
	if highlight:
		highlight.show()
	
	_show_item_prompt()

func _on_mouse_exited():
	print("🖱️ [ShopItem] MOUSE EXITED - Item: ", item_data.get("name", "?"))
	
	if highlight:
		highlight.hide()
	
	_hide_item_prompt()

func _show_item_prompt():
	if not player_ui:
		_find_player_ui()
		if not player_ui:
			print("⚠️ [ShopItem] No PlayerUI")
			return
	
	print("🔥🔥🔥 [ShopItem] Llamando a PlayerUI.show_item_prompt")
	
	# Crear datos para mostrar
	var display_data = item_data.duplicate()
	display_data["id"] = item_id
	display_data["name"] = item_data.get("name", "Item")
	display_data["type"] = item_data.get("type", "weapon")
	
	if current_tab == "buy":
		display_data["value"] = get_buy_price()
		display_data["description"] = "Precio: $" + str(get_buy_price())
	elif current_tab == "sell":
		display_data["value"] = get_sell_price()
		display_data["description"] = "Venta: $" + str(get_sell_price())
	elif current_tab == "ammo":
		display_data["value"] = get_ammo_price()
		display_data["description"] = "Recarga: $" + str(get_ammo_price())
	
	# Llamar directamente
	player_ui.show_item_prompt(display_data, true, Vector2.ZERO)
func _hide_item_prompt():
	if player_ui and player_ui.has_method("hide_item_prompt"):
		player_ui.hide_item_prompt()
