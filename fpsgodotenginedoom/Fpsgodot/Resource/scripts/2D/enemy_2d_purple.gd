extends Node2D

const SPEED = 2
const AMPLITUDE = 150
const FREQUENCY = 20.0

var time = 0.0
var direction = 1  # 1 para derecha, -1 para izquierda
@onready var explosion : bool = false


# Called when the node enters the scene tree for the first time.
#func _ready() -> void:
#	pass # Replace with function body.



const ORBIT_SPEED = 1.5
const ORBIT_RADIUS = 5
const APPROACH_SPEED = -10

var angle = 0.0
var center_position = Vector2.ZERO
var has_reached_center = false

func _ready():
	center_position = Vector2(get_viewport_rect().size.x / 2, 10)

func _process(delta):
	if explosion: return
	
	if not has_reached_center:
		# Acercarse al centro
		global_position = global_position.move_toward(center_position, APPROACH_SPEED * delta)
		if global_position.distance_to(center_position) < 5:
			has_reached_center = true
	else:
		# Movimiento circular
		angle += ORBIT_SPEED * delta
		global_position.x = center_position.x + cos(angle) * ORBIT_RADIUS
		global_position.y = center_position.y + sin(angle) * ORBIT_RADIUS
		
		# Disparar cada cierto tiempo (implementar lógica de disparo)
		if fmod(angle, PI/2) < 0.1:
			shoot_pattern()

func shoot_pattern():
	# Implementa aquí tu lógica de disparo en patrón
	pass
	

func explosion_ctrl() -> void:
	explosion = true
	$Area2D.queue_free()
	$Explosion.play("Explosion")
	$Explosion/Audio.play()

func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	queue_free()

func _on_area_2d_body_entered(body) -> void:
	if body is Player2D:
		explosion_ctrl()
		body.queue_free()
		GLOBAL.credits -=1

func _on_area_2d_area_entered(area: Area2D) -> void:
	if area.is_in_group("Shot"):
		explosion_ctrl()
		GLOBAL.score +=100


func _on_audio_stream_player_2d_finished() -> void:
	queue_free()
	
	if GLOBAL.credits <= 0:
		get_tree().change_scene_to_file("res://Resource/scenes/game_over.tscn")
