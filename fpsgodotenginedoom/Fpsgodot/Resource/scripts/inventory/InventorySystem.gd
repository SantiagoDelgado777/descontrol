# inventory_system.gd (MODIFICADO - Versión bridge)
extends CanvasLayer
class_name InventorySystem

# AHORA ESTE SISTEMA SOLO ES UN BRIDGE HACIA INVENTORYMANAGER
var inventory_manager: InventoryManager

func _ready():
	# Buscar el InventoryManager real
	var player = get_tree().get_first_node_in_group("Player")
	if player and player.has_node("InventoryManager"):
		inventory_manager = player.inventory_manager
		print("✅ InventorySystem conectado a InventoryManager")
		
		# Ocultar inmediatamente
		hide_ui_safely()
	else:
		print("❌ InventorySystem: No se encontró InventoryManager")
		queue_free()  # Autodestruirse si no hay manager

# Redirigir todas las funciones al manager real
func toggle_inventory():
	if inventory_manager:
		inventory_manager.toggle_inventory()

func add_item(item) -> bool:
	# Convertir del formato antiguo al nuevo si es necesario
	if inventory_manager:
		var item_type = convert_to_item_type(item)
		return inventory_manager.add_item(item_type)
	return false

func convert_to_item_type(old_item) -> int:
	# Convertir del sistema antiguo al nuevo
	if not old_item:
		return -1
	
	match old_item.name:
		"Poción de Vida":
			return 0
		"Poción de Escudo":
			return 1
		"Paquete de Munición":
			return 2
		"Escopeta":
			return 4
		"Lanzagranadas":
			return 7
		_:
			return -1
