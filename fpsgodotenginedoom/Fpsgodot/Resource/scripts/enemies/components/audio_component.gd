extends Node
class_name AudioComponent

var audio_player: AudioStreamPlayer3D
var hit_sounds: Array = []
var death_sounds: Array = []
var attack_sounds: Array = []

func _ready():
	setup_audio()

func setup_audio():
	hit_sounds = [
		preload("res://Resource/assets/Sounds/Player/hit_sounds.wav"),
	]
	death_sounds = [
		preload("res://Resource/assets/Sounds/Impacts/punch_heavy.wav"),
	]
	attack_sounds = [
		preload("res://Resource/assets/Sounds/Melee/punch_impact.wav"),
	]

func play_hit():
	if hit_sounds.size() > 0 and audio_player:
		audio_player.stream = hit_sounds[randi() % hit_sounds.size()]
		audio_player.play()

func play_death():
	if death_sounds.size() > 0 and audio_player:
		audio_player.stream = death_sounds[randi() % death_sounds.size()]
		audio_player.play()

func play_attack():
	if attack_sounds.size() > 0 and audio_player:
		audio_player.stream = attack_sounds[randi() % attack_sounds.size()]
		audio_player.play()
