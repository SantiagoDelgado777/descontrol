extends Node2D

const SPEED = 50

@onready var explosion : bool = false


# Called when the node enters the scene tree for the first time.
#func _ready() -> void:
#	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta) -> void:
	
	match explosion:
		false: global_position.x -= SPEED * delta  # Cambiado de Y a X y de + a -


func explosion_ctrl() -> void:
	explosion = true
	$Area2D.queue_free()
	$Explosion.play("Explosion")
	$Explosion/Audio.play()

func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	queue_free()

func _on_area_2d_body_entered(body) -> void:
	#pass
	if body is Player2D:
		explosion_ctrl()
	#	body.queue_free()
	#	GLOBAL.credits -= 1

func _on_area_2d_area_entered(area: Area2D) -> void:
	if area.is_in_group("Shot"):
		explosion_ctrl()
		GLOBAL.score += 100

func _on_audio_stream_player_2d_finished() -> void:
	queue_free()
	
	if GLOBAL.credits <= 0:
		get_tree().change_scene_to_file("res://Resource/scenes/game_over.tscn")
