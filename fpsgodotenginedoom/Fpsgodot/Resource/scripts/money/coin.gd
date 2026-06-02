# Coin.gd
extends Area3D

@onready var animation_player = $AnimationPlayer
var collected = false

func _ready():
	body_entered.connect(_on_body_entered)
	#animation_player.play("rotate")

func _on_body_entered(body):
	if body.is_in_group("player") and not collected:
		collected = true
		body.collect_coin()
		collect()

func collect():
	#animation_player.play("collect")
	#await animation_player.animation_finished
	queue_free()
