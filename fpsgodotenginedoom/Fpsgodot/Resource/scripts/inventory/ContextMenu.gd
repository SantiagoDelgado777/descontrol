#"res://Resource/scripts/inventory/ContextMenu.gd"
extends Panel

signal option_selected(option: String)

@onready var option_list = $VBoxContainer

var is_setting_up: bool = false

func _ready():
	# Asegurar que el panel esté por encima de otros elementos
	z_index = 100
	hide()  # Ocultar inicialmente
	# No procesar inputs durante la configuración
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func setup_options(slot_type: String, item_data: Dictionary):
	is_setting_up = true
	
	# Limpiar opciones anteriores
	for child in option_list.get_children():
		child.queue_free()
	
	print("🎯 Configurando menú contextual para slot tipo: ", slot_type)
	print("   Item data: ", item_data)
	
	# VERIFICACIÓN SIMPLIFICADA Y ROBUSTA
	var has_valid_item = false
	var item_type = ""
	
	# Verificación más simple y robusta
	if item_data and not item_data.is_empty():
		if item_data.has("name") and item_data["name"] != "Vacío" and item_data["name"] != "Desconocido":
			has_valid_item = true
			item_type = item_data.get("type", "")
	
	print("   Tiene item válido: ", has_valid_item)
	print("   Tipo de item: ", item_type)
	
	if has_valid_item:
		match slot_type:
			"weapon":
				# Para armas equipadas - solo desequipar
				add_option("Desequipar (Q)", "unequip")
				add_option("Inspeccionar (F)", "inspect")
			
			"inventory":
				# Para items del inventario
				match item_type:
					"weapon":
						add_option("Equipar (E)", "equip")
						add_option("Inspeccionar (F)", "inspect")
						add_option("Tirar (R)", "drop")
					"consumable":
						add_option("Usar (U)", "use")
						add_option("Inspeccionar (F)", "inspect")
						add_option("Tirar (R)", "drop")
					"weapon_upgrade":
						add_option("Aplicar Mejora (A)", "upgrade")
						add_option("Inspeccionar (F)", "inspect")
						add_option("Tirar (R)", "drop")
					_:
						# Opciones por defecto para tipos desconocidos
						add_option("Inspeccionar (F)", "inspect")
						add_option("Tirar (R)", "drop")
	else:
		print("   📭 Slot vacío - solo mostrar cancelar")
	
	add_option("Cancelar (TAB)", "cancel")
	
	# Mostrar el menú después de configurar
	if option_list.get_child_count() > 0:
		show()
		# Cambiar a procesar inputs después de mostrar
		mouse_filter = Control.MOUSE_FILTER_STOP
		# Pequeño delay para evitar cierre inmediato
		await get_tree().create_timer(0.05).timeout  # Reducido a 0.05s
		is_setting_up = false
	else:
		print("   ❌ No hay opciones para mostrar")
		queue_free()

func add_option(text: String, value: String):
	var button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(150, 30)
	button.pressed.connect(_on_option_pressed.bind(value))
	option_list.add_child(button)

func _on_option_pressed(option: String):
	print("🎯 Opción seleccionada: ", option)
	option_selected.emit(option)
	queue_free()

func _input(event):
	if is_setting_up:
		return
		
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_E:
				option_selected.emit("equip")
				queue_free()
			KEY_Q:
				option_selected.emit("unequip")
				queue_free()
			KEY_U:
				option_selected.emit("use")
				queue_free()
			KEY_A:
				option_selected.emit("upgrade")
				queue_free()
			KEY_F:
				option_selected.emit("inspect")
				queue_free()
			KEY_R:
				option_selected.emit("drop")
				queue_free()
			KEY_TAB:
				option_selected.emit("cancel")
				queue_free()
	
	# Cerrar menú si se hace click fuera de él - SOLO si no está en configuración
	if event is InputEventMouseButton and event.pressed and not is_setting_up:
		if not get_global_rect().has_point(event.position):
			option_selected.emit("cancel")
			queue_free()
