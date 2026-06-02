extends Node
class_name DropComponent

enum EnemyType {
	BASIC,
	SNIPER,
	GRENADIER,
	TECHNICIAN,
	MELEE,
	BOSS
}

var drop_chance: float = 0.5
var ammo_drop_scene: PackedScene = preload("res://Resource/scenes/items/AmmoPickup.tscn")
var enemy_type: EnemyType = EnemyType.BASIC

func try_drop(position: Vector3) -> void:
	if randf() <= drop_chance and ammo_drop_scene:
		spawn_drop(position)

func spawn_drop(position: Vector3) -> void:
	var ammo_drop = ammo_drop_scene.instantiate()
	get_tree().current_scene.add_child(ammo_drop)
	ammo_drop.global_position = position + Vector3(0, 0.5, 0)
	configure_drop_by_enemy_type(ammo_drop)

func configure_drop_by_enemy_type(ammo_drop: Node) -> void:
	match enemy_type:
		EnemyType.BASIC:
			ammo_drop.weapon_type = 3
			ammo_drop.ammo_amount = 30
			ammo_drop.setup_visuals_for_type(3)
		EnemyType.SNIPER:
			ammo_drop.weapon_type = 10
			ammo_drop.ammo_amount = 10
			ammo_drop.setup_visuals_for_type(10)
		EnemyType.GRENADIER:
			ammo_drop.weapon_type = 11
			ammo_drop.ammo_amount = 2
			ammo_drop.setup_visuals_for_type(11)
		EnemyType.TECHNICIAN:
			ammo_drop.weapon_type = 12
			ammo_drop.ammo_amount = 1
			ammo_drop.setup_visuals_for_type(12)
		EnemyType.MELEE:
			ammo_drop.weapon_type = 4
			ammo_drop.ammo_amount = 6
			ammo_drop.setup_visuals_for_type(4)
		EnemyType.BOSS:
			ammo_drop.weapon_type = -1
			ammo_drop.ammo_amount = 50
			ammo_drop.setup_visuals_for_type(-1)

func set_enemy_type(type: EnemyType) -> void:
	enemy_type = type

func set_drop_scene(scene: PackedScene) -> void:
	ammo_drop_scene = scene

func set_drop_chance(chance: float) -> void:
	drop_chance = clamp(chance, 0.0, 1.0)
