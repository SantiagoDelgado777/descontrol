class_name EnemyState
extends RefCounted

var state_name: String = ""

func _init(p_name: String):
	state_name = p_name

func enter():
	pass

func update(delta: float):
	pass

func exit():
	pass

func get_name() -> String:
	return state_name
