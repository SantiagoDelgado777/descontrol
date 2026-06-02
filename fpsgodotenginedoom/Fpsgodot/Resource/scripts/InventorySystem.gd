extends Node

# Señales
signal inventory_updated()
signal item_added(item_type: int, slot: int)
signal item_removed(item_type: int, slot: int)
signal quick_item_used(item_type: int)

# Referencias
var player: Node
var inventory_ui: Control

# Variables del sistema
var quick_items: Dictionary = {}  # Items de acceso rápido
var max_quick_slots: int = 4
func _ready():
	print("InventorySystem inicializado")
	initialize_quick_items()

func initialize(player_ref: Node):
	self.player = player_ref

func initialize_quick_items():
	# Inicializar slots de items rápidos
	for i in range(max_quick_slots):
		quick_items[str(i)] = null

func use_quick_item(slot: String):
	if slot in quick_items and quick_items[slot] != null:
		var item_type = quick_items[slot]
		use_item(item_type)
		quick_item_used.emit(item_type)
	else:
		print("❌ Slot rápido ", slot, " vacío")

func set_quick_item(slot: String, item_type: int):
	if slot in quick_items:
		quick_items[slot] = item_type
		print("✅ Item rápido asignado: slot ", slot, " -> ", get_item_name(item_type))

func use_item(item_type: int):
	if not player:
		return
	
	# Lógica de uso de items según tipo
	match item_type:
		0:  # HEALTH_POTION
			if player.has_method("heal"):
				player.heal(50)
				print("🧪 Poción de vida usada")
		1:  # SHIELD_POTION
			if player.has_method("recharge_shield"):
				player.recharge_shield(25)
				print("🛡️ Poción de escudo usada")
		2:  # AMMO_PACK
			if player.has_method("add_ammo"):
				player.add_ammo(30)
				print("🎯 Paquete de munición usado")
		_:
			print("❌ Tipo de item no reconocido: ", item_type)

func get_item_name(item_type: int) -> String:
	var item_data = get_item_data(item_type)
	return item_data.get("name", "Desconocido") if item_data else "Desconocido"

func get_item_data(item_type: int) -> Dictionary:
	if player and player.has_method("get_item_data"):
		return player.get_item_data(item_type)
	return {}

func get_quick_items() -> Dictionary:
	return quick_items.duplicate()

func clear_quick_slot(slot: String):
	if slot in quick_items:
		quick_items[slot] = null
		print("🗑️ Slot rápido ", slot, " limpiado")

func swap_quick_items(slot1: String, slot2: String):
	if slot1 in quick_items and slot2 in quick_items:
		var temp = quick_items[slot1]
		quick_items[slot1] = quick_items[slot2]
		quick_items[slot2] = temp
		print("🔄 Items rápidos intercambiados: ", slot1, " <-> ", slot2)

func has_quick_item(item_type: int) -> bool:
	for slot in quick_items:
		if quick_items[slot] == item_type:
			return true
	return false

func get_quick_slot_for_item(item_type: int) -> String:
	for slot in quick_items:
		if quick_items[slot] == item_type:
			return slot
	return ""

func print_quick_items():
	print("=== ITEMS RÁPIDOS ===")
	for slot in quick_items:
		var item_type = quick_items[slot]
		if item_type != null:
			print("Slot ", slot, ": ", get_item_name(item_type))
		else:
			print("Slot ", slot, ": Vacío")
	print("====================")
