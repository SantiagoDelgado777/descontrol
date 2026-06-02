extends GridContainer

func _ready():
	# Nos aseguramos programáticamente de que el grid no bloquee el mouse
	mouse_filter = Control.MOUSE_FILTER_IGNORE 

func update_grid(inventory_data: Array):
	var slots = get_children()
	for i in range(slots.size()):
		if i < inventory_data.size():
			# Cada slot se encarga de pintarse a sí mismo
			slots[i].set_item_data(inventory_data[i])
		else:
			slots[i].set_item_data({}) # Limpiar si no hay datos
