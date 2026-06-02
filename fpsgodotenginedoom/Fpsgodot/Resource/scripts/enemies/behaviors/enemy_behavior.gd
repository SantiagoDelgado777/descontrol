class_name EnemyBehavior
extends Node

var enemy: BaseEnemy

func initialize(enemy_instance: BaseEnemy) -> void:
	enemy = enemy_instance

func enter() -> void:
	pass

func update(delta: float) -> void:
	pass

func exit() -> void:
	pass

func get_state_name() -> String:
	return "base"
