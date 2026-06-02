extends RefCounted
class_name InventoryUIService

var _player: Node
var _inventory_storage: ItemStorage
var _weapon_manager: WeaponManager
var _ui_root: CanvasLayer
var _item_repo: ItemRepository

func _init(player: Node, inventory_storage: ItemStorage, weapon_manager: WeaponManager):
	_player = player
	_inventory_storage = inventory_storage
	_weapon_manager = weapon_manager
	_item_repo = ItemRepository.new()

func load_or_create_ui():
	_ui_root = _find_existing_ui()
	if not _ui_root:
		_ui_root = _create_ui()
	if _ui_root:
		_ui_root.hide()

func _find_existing_ui() -> CanvasLayer:
	var possible_uis = [
		_player.get_node_or_null("InventoryUI"),
		_player.get_node_or_null("InventorySystem"),
		_player.get_tree().root.find_child("InventoryUI", true, false),
		_player.get_tree().root.find_child("InventorySystem", true, false)
	]
	for ui in possible_uis:
		if ui and ui is CanvasLayer:
			return ui
	return null

func _create_ui() -> CanvasLayer:
	var scene_path = "res://Resource/scenes/inventory/InventoryUI.tscn"
	if ResourceLoader.exists(scene_path):
		var scene = load(scene_path)
		if scene:
			var ui = scene.instantiate()
			_player.add_child(ui)
			return ui
	return _player.get_node_or_null("InventoryUI")

func show():
	if _ui_root:
		_ui_root.show()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func hide():
	if _ui_root:
		_ui_root.hide()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func toggle():
	if _ui_root and _ui_root.visible:
		hide()
	else:
		show()

func is_visible() -> bool:
	return _ui_root and _ui_root.visible
