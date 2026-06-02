# item_prompt_ui.gd - Nodo: GunBase/ItemPrompt
extends Panel
class_name ItemPromptUI

# Dependencias inyectadas
var formatter: ItemPromptFormatter
var data_provider: ItemPromptData

# Referencias UI
@onready var name_label: Label = $ItemName
@onready var type_label: Label = $ItemType
@onready var stats_container: VBoxContainer = $StatsContainer
@onready var icon_texture: TextureRect = $ItemIcon
@onready var pickup_label: Label = $CanPickup
@onready var animation_player: AnimationPlayer = $AnimationPlayer

# Estado interno
var current_item_id: int = -1
var is_visible: bool = false

func _ready():
	# Inicializar dependencias
	formatter = ItemPromptFormatter.new()
	data_provider = ItemPromptData.new()
	
	# Conectar al Event Bus
	_setup_event_bus_connection()
	
	# Configuración inicial
	hide()
	set_process(false)

func _setup_event_bus_connection():
	"""Conecta las señales del Event Bus de manera segura"""
	# Buscar UIEventBus
	var event_bus = get_node("/root/UIEventBus")
	if not event_bus:
		event_bus = get_tree().get_first_node_in_group("UIEventBus")
	
	if not event_bus:
		# Crear Event Bus si no existe
		event_bus = load("res://ui/ui_event_bus.gd").new()
		event_bus.name = "UIEventBus"
		get_tree().root.add_child(event_bus)
		print("✅ UIEventBus creado automáticamente")
	
	# Conectar señales
	if not event_bus.item_detected.is_connected(_on_item_detected):
		event_bus.item_detected.connect(_on_item_detected)
	if not event_bus.item_lost.is_connected(_on_item_lost):
		event_bus.item_lost.connect(_on_item_lost)
	if not event_bus.item_picked_up.is_connected(_on_item_picked_up):
		event_bus.item_picked_up.connect(_on_item_picked_up)

# ========== MANEJADORES DE SEÑALES ==========

func _on_item_detected(item_id: int, position: Vector2, can_pickup: bool):
	print("📦 ItemPrompt: Item detectado - ID: ", item_id)
	
	current_item_id = item_id
	
	# 1. Obtener datos
	var item_data = data_provider.get_item_data(item_id)
	if item_data.is_empty():
		print("⚠️ ItemPrompt: No se pudieron obtener datos para item ", item_id)
		return
	
	# 2. Actualizar UI
	_update_visuals(item_data, can_pickup)
	
	# 3. Posicionar cerca del item
	global_position = position + Vector2(20, -50)
	
	# 4. Mostrar con animación
	_show_with_animation()
	
	# 5. Notificar que el componente está listo
	var event_bus = get_node("/root/UIEventBus")
	if event_bus:
		event_bus.ui_component_ready.emit("item_prompt", self)

func _on_item_lost():
	print("📦 ItemPrompt: Item perdido de vista")
	_hide_with_animation()

func _on_item_picked_up(item_id: int):
	if current_item_id == item_id:
		print("📦 ItemPrompt: Item recogido - ", item_id)
		_hide_with_animation()

# ========== MÉTODOS DE UI ==========

func _update_visuals(item_data: Dictionary, can_pickup: bool):
	"""Actualiza todos los elementos visuales del prompt"""
	
	# Nombre y tipo
	name_label.text = formatter.format_name(item_data)
	type_label.text = formatter.format_type(item_data)
	
	# Limpiar y reconstruir estadísticas
	_clear_stats_container()
	_build_stats_display(item_data)
	
	# Icono
	_set_item_icon(item_data)
	
	# Label de recogida
	pickup_label.text = formatter.format_pickup_text(can_pickup)
	pickup_label.modulate = Color.GREEN if can_pickup else Color.RED
	
	# Color según rareza
	var rarity_color = formatter.get_rarity_color(item_data)
	self_modulate = rarity_color

func _set_item_icon(item_data: Dictionary):
	"""Configura el icono del item"""
	var texture_path = item_data.get("texture", "")
	
	if texture_path and ResourceLoader.exists(texture_path):
		var texture = load(texture_path)
		if texture:
			icon_texture.texture = texture
			return
	
	# Icono por defecto según tipo
	var item_type = item_data.get("type", "unknown")
	var default_icons = {
		"weapon": preload("res://Resource/assets/SPRITES/Items/pistol.png"),
		"consumable": preload("res://Resource/assets/SPRITES/Items/health_potion.png"),
		"weapon_upgrade": preload("res://Resource/assets/SPRITES/Items/shield_potion.png")
	}
	
	if default_icons.has(item_type):
		icon_texture.texture = default_icons[item_type]
	else:
		icon_texture.texture = null

func _build_stats_display(item_data: Dictionary):
	"""Construye dinámicamente las estadísticas según el tipo de item"""
	var stats_list = formatter.get_formatted_stats(item_data)
	
	for stat in stats_list:
		var stat_label = _create_stat_label(stat)
		stats_container.add_child(stat_label)

func _create_stat_label(stat) -> Label:
	"""Crea una label para una estadística"""
	var label = Label.new()
	label.text = stat.text
	label.add_theme_color_override("font_color", stat.color)
	label.add_theme_font_size_override("font_size", stat.font_size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label

func _clear_stats_container():
	"""Limpia el contenedor de estadísticas"""
	for child in stats_container.get_children():
		stats_container.remove_child(child)
		child.queue_free()

# ========== ANIMACIONES ==========

func _show_with_animation():
	"""Muestra el prompt con animación"""
	if animation_player and animation_player.has_animation("show"):
		animation_player.play("show")
	else:
		# Fallback animation
		show()
		scale = Vector2(0.8, 0.8)
		var tween = create_tween()
		tween.tween_property(self, "scale", Vector2.ONE, 0.15)
		tween.tween_property(self, "modulate:a", 1.0, 0.1)
	
	is_visible = true

func _hide_with_animation():
	"""Oculta el prompt con animación"""
	if animation_player and animation_player.has_animation("hide"):
		animation_player.play("hide")
	else:
		var tween = create_tween()
		tween.tween_property(self, "scale", Vector2(0.8, 0.8), 0.1)
		tween.tween_property(self, "modulate:a", 0.0, 0.1)
		tween.tween_callback(hide)
	
	is_visible = false
	current_item_id = -1

# ========== API PÚBLICA ==========

func force_hide():
	"""Fuerza el ocultamiento del prompt"""
	_on_item_lost()

func is_showing() -> bool:
	"""Retorna si el prompt está visible"""
	return is_visible

func set_item_database(database: Node):
	"""Inyecta la base de datos de items"""
	if data_provider:
		data_provider.set_item_database(database)
		print("✅ ItemPrompt: Database inyectada")

func get_current_item_id() -> int:
	"""Retorna el ID del item actualmente mostrado"""
	return current_item_id
