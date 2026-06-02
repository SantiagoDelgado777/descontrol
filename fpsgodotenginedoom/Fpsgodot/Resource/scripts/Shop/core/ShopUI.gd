extends CanvasLayer
class_name ShopUI

# ===== REFERENCIAS A NODOS =====
@onready var shop_panel: Panel = $ShopPanel
@onready var background: ColorRect = $ShopPanel/Background
@onready var margin_container: MarginContainer = $ShopPanel/MarginContainer
@onready var vbox_container: VBoxContainer = $ShopPanel/MarginContainer/VBoxContainer

# Header
@onready var header: HBoxContainer = $ShopPanel/MarginContainer/VBoxContainer/Header
@onready var shop_title: Label = $ShopPanel/MarginContainer/VBoxContainer/Header/ShopTitle
@onready var player_money_container: HBoxContainer = $ShopPanel/MarginContainer/VBoxContainer/Header/PlayerMoneyContainer
@onready var player_money_label: Label = $ShopPanel/MarginContainer/VBoxContainer/Header/PlayerMoneyContainer/PlayerMoneyLabel
@onready var close_button: Button = $ShopPanel/MarginContainer/VBoxContainer/Header/CloseButton
@onready var spacer: Control = $ShopPanel/MarginContainer/VBoxContainer/Header/Spacer

# Tabs
@onready var tab_container: TabContainer = $ShopPanel/MarginContainer/VBoxContainer/TabContainer
@onready var buy_tab: Control = $ShopPanel/MarginContainer/VBoxContainer/TabContainer/Comprar
@onready var sell_tab: Control = $ShopPanel/MarginContainer/VBoxContainer/TabContainer/Vender
@onready var ammo_tab: Control = $ShopPanel/MarginContainer/VBoxContainer/TabContainer/Municion

# Items area
@onready var scroll_container: ScrollContainer = $ShopPanel/MarginContainer/VBoxContainer/ScrollContainer
@onready var items_container: VBoxContainer = $ShopPanel/MarginContainer/VBoxContainer/ScrollContainer/ItemsContainer

# Footer
@onready var footer: HBoxContainer = $ShopPanel/MarginContainer/VBoxContainer/Footer
@onready var message_label: Label = $ShopPanel/MarginContainer/VBoxContainer/Footer/MessageLabel

# Tooltip
@onready var tooltip_panel: Panel = $ShopPanel/TooltipPanel

# Animation and Audio
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var hover_sound: AudioStreamPlayer = $HoverSound
@onready var click_sound: AudioStreamPlayer = $ClickSound

# ===== VARIABLES =====
var shop_item_scene = preload("res://Resource/scenes/shop/ShopItem.tscn")
var current_tab: String = "buy"
var shop_node: Node
var player_node: Node
var items_list: Array = []
var shop_items_data: Array = []
var player_ui: Node = null

# ===== INICIALIZACIÓN =====
func _ready():
	add_to_group("ShopUI")
	setup_ui()
	hide()
	call_deferred("_find_player_ui")

func _find_player_ui():
	player_ui = get_tree().get_first_node_in_group("PlayerUI")
	if not player_ui:
		player_ui = get_tree().get_first_node_in_group("player_ui")

func setup_ui():
	shop_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	items_container.mouse_filter = Control.MOUSE_FILTER_STOP
	close_button.mouse_filter = Control.MOUSE_FILTER_STOP
	
	close_button.pressed.connect(_on_close_pressed)
	close_button.mouse_entered.connect(_on_button_hover.bind(close_button))
	close_button.mouse_exited.connect(_on_button_hover_exit.bind(close_button))
	tab_container.tab_changed.connect(_on_tab_changed)
	
	#tooltip_panel.hide()
	
	if not ResourceLoader.exists("res://Resource/scenes/shop/ShopItem.tscn"):
		print("❌ ERROR: No se encontró ShopItem.tscn")

# ===== INICIALIZAR TIENDA =====
func initialize(shop: Node, player: Node, items_data: Array):
	shop_node = shop
	player_node = player
	shop_items_data = items_data.duplicate(true)
	
	print("📦 ShopUI.initialize - Items recibidos: ", shop_items_data.size())
	for item in shop_items_data:
		print("   - Item ID: ", item.id, " Tipo: ", item.type, " Stock: ", item.stock)
	
	update_player_money()
	populate_current_tab()

# ===== POBLAR ITEMS =====
func populate_current_tab():
	print("\n=== POBLANDO PESTAÑA: ", current_tab, " ===")
	
	for child in items_container.get_children():
		child.queue_free()
	items_list.clear()
	
	await get_tree().process_frame
	
	var items_data = get_items_for_current_tab()
	print("📦 Items data obtenidos: ", items_data.size())
	
	for data in items_data:
		print("   Creando item: ", data.get("name", "?"))
		var item = shop_item_scene.instantiate()
		
		# 🔥 Asegurar que el item tiene tamaño para recibir eventos de mouse
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.custom_minimum_size = Vector2(0, 60)
		
		items_container.add_child(item)
		
		if item.has_method("setup_shop"):
			item.setup_shop(data.id, data, current_tab, shop_node, player_node)
		
		if item.has_signal("action_requested"):
			if not item.action_requested.is_connected(_on_item_action_requested):
				item.action_requested.connect(_on_item_action_requested)
		
		items_list.append(item)
	
	print("✅ Items poblados: ", items_list.size())
# ===== OBTENER ITEMS POR PESTAÑA =====
func get_items_for_current_tab() -> Array:
	match current_tab:
		"buy":
			return get_buy_items()
		"sell":
			return get_sell_items()
		"ammo":
			return get_ammo_items()
	return []

func get_buy_items() -> Array:
	var items = []
	print("📦 get_buy_items - shop_items_data: ", shop_items_data)
	
	for item in shop_items_data:
		var item_id = item.id if item.has("id") else item.get("id", -1)
		var item_type = item.type if item.has("type") else item.get("type", "")
		var item_stock = item.stock if item.has("stock") else item.get("stock", -1)
		
		print("   Procesando item ID: ", item_id, " Tipo: ", item_type)
		
		var data = ItemDatabase.ITEM_DATA.get(item_id, {}).duplicate()
		if not data.is_empty():
			data.id = item_id
			data.stock = item_stock
			data.type = item_type
			items.append(data)
			print("      ✅ Item añadido: ", data.get("name", "?"))
		else:
			print("      ❌ Item no encontrado en DB: ", item_id)
	
	print("📦 Total items para buy: ", items.size())
	return items

func get_sell_items() -> Array:
	var items = []
	
	if not player_node:
		print("⚠️ No hay player_node para obtener items de venta")
		return items
	
	# Armas equipadas
	if player_node.has_method("get_equipped_weapons"):
		var weapons = player_node.get_equipped_weapons()
		for weapon_id in weapons:
			if weapon_id != -1:
				var data = ItemDatabase.ITEM_DATA.get(weapon_id, {}).duplicate()
				if not data.is_empty():
					data.id = weapon_id
					data.type = "weapon"
					items.append(data)
	
	# Inventario
	if player_node.has_method("get_player_inventory"):
		var inventory = player_node.get_player_inventory()
		for item_id in inventory:
			if item_id != -1:
				var data = ItemDatabase.ITEM_DATA.get(item_id, {}).duplicate()
				if not data.is_empty() and data.get("type") != "weapon":
					data.id = item_id
					items.append(data)
	
	return items

func get_ammo_items() -> Array:
	var items = []
	for item in shop_items_data:
		if item.type == "weapon":
			var data = ItemDatabase.ITEM_DATA.get(item.id, {}).duplicate()
			if not data.is_empty():
				data.id = item.id
				data.stock = item.stock
				data.type = item.type
				items.append(data)
	return items

# ===== MANEJO DE ACCIONES =====
func _on_item_action_requested(item_id: int, action: String):
	print("🛒 Acción solicitada - Item: ", item_id, " Acción: ", action)
	match action:
		"buy":
			buy_item(item_id)
		"sell":
			sell_item(item_id)
		"ammo":
			reload_ammo(item_id)

func buy_item(item_id: int):
	if not shop_node:
		show_message("Error: Tienda no disponible", Color.RED)
		return
	
	if not shop_node.has_method("buy_item"):
		show_message("Error: Función no disponible", Color.RED)
		return
	
	var item_type = get_item_type(item_id)
	var success = shop_node.buy_item(item_id, item_type)
	
	if success:
		show_message("¡Compra exitosa!", Color.GREEN)
		update_player_money()
		await get_tree().create_timer(0.3).timeout
		populate_current_tab()
	else:
		show_message("No se pudo completar la compra", Color.RED)

func sell_item(item_id: int):
	if not shop_node:
		show_message("Error: Tienda no disponible", Color.RED)
		return
	
	if not shop_node.has_method("sell_item"):
		show_message("Error: Función no disponible", Color.RED)
		return
	
	var item_type = get_item_type(item_id)
	var success = shop_node.sell_item(item_id, item_type)
	
	if success:
		show_message("¡Venta exitosa!", Color.GREEN)
		update_player_money()
		await get_tree().create_timer(0.3).timeout
		populate_current_tab()
	else:
		show_message("No se pudo completar la venta", Color.RED)

func reload_ammo(weapon_id: int):
	if not shop_node:
		show_message("Error: Tienda no disponible", Color.RED)
		return
	
	if not shop_node.has_method("reload_ammo"):
		show_message("Error: Función no disponible", Color.RED)
		return
	
	var success = shop_node.reload_ammo(weapon_id)
	
	if success:
		show_message("¡Recarga exitosa!", Color.GREEN)
		update_player_money()

func get_item_type(item_id: int) -> String:
	var data = ItemDatabase.ITEM_DATA.get(item_id, {})
	return data.get("type", "")

# ===== UI UPDATES =====
func update_player_money():
	if player_money_label:
		var money = GLOBAL.get_global_money() if GLOBAL else 0
		player_money_label.text = "Dinero: $%d" % money

func show_message(text: String, color: Color = Color.WHITE):
	message_label.text = text
	message_label.modulate = color
	await get_tree().create_timer(3.0).timeout
	message_label.text = ""

func show_tooltip(text: String, position: Vector2):
	tooltip_panel.show()
	tooltip_panel.position = position

func hide_tooltip():
	tooltip_panel.hide()

# ===== EVENT HANDLERS =====
func _on_tab_changed(tab: int):
	match tab:
		0: 
			current_tab = "buy"
			shop_title.text = "TIENDA - COMPRAR"
		1: 
			current_tab = "sell"
			shop_title.text = "TIENDA - VENDER"
		2: 
			current_tab = "ammo"
			shop_title.text = "TIENDA - MUNICIÓN"
	populate_current_tab()

func _on_button_hover(button: Button):
	if hover_sound:
		hover_sound.play()
	var tween = create_tween()
	tween.tween_property(button, "scale", Vector2(1.05, 1.05), 0.1)

func _on_button_hover_exit(button: Button):
	var tween = create_tween()
	tween.tween_property(button, "scale", Vector2(1.0, 1.0), 0.1)

func _on_close_pressed():
	if click_sound:
		click_sound.play()
	close_with_animation()
	if shop_node and shop_node.has_method("close_shop"):
		shop_node.close_shop()

# ===== ANIMACIONES =====
func open_with_animation():
	show()
	if animation_player and animation_player.has_animation("open"):
		animation_player.play("open")
	else:
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(shop_panel, "scale", Vector2(1, 1), 0.3).from(Vector2(0.8, 0.8))
		tween.tween_property(shop_panel, "modulate", Color.WHITE, 0.3).from(Color.TRANSPARENT)
		tween.tween_property(background, "color", Color(0.1, 0.1, 0.1, 0.9), 0.3).from(Color(0.1, 0.1, 0.1, 0))

func close_with_animation():
	if animation_player and animation_player.has_animation("close"):
		animation_player.play("close")
		await animation_player.animation_finished
	else:
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(shop_panel, "scale", Vector2(0.8, 0.8), 0.2)
		tween.tween_property(shop_panel, "modulate", Color.TRANSPARENT, 0.2)
		tween.tween_property(background, "color", Color(0.1, 0.1, 0.1, 0), 0.2)
		await tween.finished
	hide()

# ===== INPUT =====
func _input(event):
	if not visible:
		return
	
	if event.is_action_pressed("ui_cancel"):
		_on_close_pressed()
		get_viewport().set_input_as_handled()

# ===== DEBUG =====
func debug_shop_state():
	print("\n=== 🔧 DEBUG SHOP UI ===")
	print("Visible: ", visible)
	print("Pestaña actual: ", current_tab)
	print("shop_node: ", shop_node)
	print("player_node: ", player_node)
	print("Items en lista: ", items_list.size())
	print("Items en container: ", items_container.get_child_count())
	print("shop_items_data: ", shop_items_data)
	print("========================\n")
