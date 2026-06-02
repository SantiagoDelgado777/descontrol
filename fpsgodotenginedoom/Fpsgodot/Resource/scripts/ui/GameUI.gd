# GameUI.gd
extends CanvasLayer

@onready var time_label = $TimeLabel
@onready var coins_label = $CoinsLabel
@onready var level_complete_panel = $LevelCompletePanel
@onready var level_time_label = $LevelCompletePanel/LevelTimeLabel
@onready var coins_collected_label = $LevelCompletePanel/CoinsCollectedLabel

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	if has_node("/root/GameManager"):
		var game_manager = get_node("/root/GameManager")
		game_manager.time_updated.connect(update_time)
		game_manager.coins_updated.connect(update_coins)
		game_manager.level_finished.connect(show_level_complete)
	
	level_complete_panel.visible = false

func update_time(time):
	time_label.text = "Tiempo: %.2f s" % time

func update_coins(coins):
	coins_label.text = "Monedas: %d" % coins

func show_level_complete(time, coins):
	level_complete_panel.visible = true
	level_time_label.text = "Tiempo: %.2f segundos" % time
	coins_collected_label.text = "Monedas recolectadas: %d" % coins
	get_tree().paused = true
