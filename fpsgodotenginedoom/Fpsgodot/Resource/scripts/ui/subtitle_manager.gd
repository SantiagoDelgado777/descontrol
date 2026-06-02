extends CanvasLayer
class_name SubtitleManager

enum SpeakerType {
	SYSTEM,
	HOLOGRAM,
	ENEMY,
	REVELATION,
	ENDING,
	PLAYER,
	ITEM
}

static var instance: SubtitleManager

@onready var subtitle_container = $SubtitleContainer
@onready var subtitle_label = $SubtitleContainer/SubtitleLabel
@onready var combo_container = $ComboContainer
@onready var combo_label = $ComboContainer/ComboLabel
@onready var item_container = $ItemContainer
@onready var item_label = $ItemContainer/ItemLabel
@onready var enemy_container = $EnemyContainer
@onready var enemy_label = $EnemyContainer/EnemyLabel
@onready var subtitle_timer = $SubtitleTimer
@onready var combo_timer = $ComboTimer
@onready var item_timer = $ItemTimer
@onready var enemy_timer = $EnemyTimer
@onready var audio_player = $AudioStreamPlayer
@onready var hologram_sprite = $AnimatedSprite2D

var is_main_showing: bool = false
var main_queue = []
var is_combo_showing: bool = false
var combo_queue = []
var is_item_showing: bool = false
var item_queue = []
var is_enemy_showing: bool = false
var enemy_queue = []

var speaker_colors = {
	SpeakerType.SYSTEM: Color(0.3, 0.7, 1.0),
	SpeakerType.HOLOGRAM: Color(0.2, 1.0, 0.8),
	SpeakerType.ENEMY: Color(1.0, 0.3, 0.3),
	SpeakerType.REVELATION: Color(1.0, 0.8, 0.2),
	SpeakerType.ENDING: Color(0.8, 0.5, 1.0),
	SpeakerType.PLAYER: Color(0.2, 1.0, 0.4),
	SpeakerType.ITEM: Color(0.4, 0.8, 1.0)
}

var speaker_durations = {
	SpeakerType.SYSTEM: 3.0,
	SpeakerType.HOLOGRAM: 4.0,
	SpeakerType.ENEMY: 2.5,
	SpeakerType.REVELATION: 6.0,
	SpeakerType.ENDING: 8.0,
	SpeakerType.PLAYER: 1.5,
	SpeakerType.ITEM: 2.0
}

func _ready():
	if instance != null and instance != self:
		queue_free()
		return
	
	instance = self
	add_to_group("SubtitleManager")
	_setup_timers()
	_hide_all_channels()
	
	if hologram_sprite:
		hologram_sprite.hide()
		hologram_sprite.stop()
		hologram_sprite.scale = Vector2(2.5, 2.5)

func _setup_timers():
	if subtitle_timer:
		subtitle_timer.one_shot = true
		subtitle_timer.timeout.connect(_on_main_timer_timeout)
	if combo_timer:
		combo_timer.one_shot = true
		combo_timer.timeout.connect(_on_combo_timer_timeout)
	if item_timer:
		item_timer.one_shot = true
		item_timer.timeout.connect(_on_item_timer_timeout)
	if enemy_timer:
		enemy_timer.one_shot = true
		enemy_timer.timeout.connect(_on_enemy_timer_timeout)

func _hide_all_channels():
	if subtitle_container:
		subtitle_container.hide()
	if combo_container:
		combo_container.hide()
	if item_container:
		item_container.hide()
	if enemy_container:
		enemy_container.hide()

func _speaker_from_string(speaker_str: String) -> SpeakerType:
	match speaker_str.to_lower():
		"system": return SpeakerType.SYSTEM
		"hologram": return SpeakerType.HOLOGRAM
		"enemy": return SpeakerType.ENEMY
		"revelation": return SpeakerType.REVELATION
		"ending": return SpeakerType.ENDING
		"player": return SpeakerType.PLAYER
		"item": return SpeakerType.ITEM
	return SpeakerType.SYSTEM

func display_subtitle(text: String, duration: float = -1.0, sound: AudioStream = null, speaker = SpeakerType.SYSTEM):
	if typeof(speaker) == TYPE_STRING:
		speaker = _speaker_from_string(speaker)
	
	if duration <= 0:
		duration = speaker_durations.get(speaker, 3.0)
	
	_show_hologram_for_speaker(speaker)
	
	match speaker:
		SpeakerType.PLAYER:
			_show_on_combo_channel(text, duration, sound)
		SpeakerType.ITEM:
			_show_on_item_channel(text, duration, sound)
		SpeakerType.ENEMY:
			_show_on_enemy_channel(text, duration, sound)
		_:
			_show_on_main_channel(text, duration, sound, speaker)

func _show_on_main_channel(text: String, duration: float, sound: AudioStream, speaker: SpeakerType):
	if not subtitle_container or not subtitle_label:
		return
	
	main_queue.push_back({"text": text, "duration": duration, "sound": sound, "speaker": speaker})
	
	if sound:
		audio_player.stream = sound
		audio_player.play()
	
	_process_main_queue()

func _process_main_queue():
	if is_main_showing or main_queue.is_empty():
		return
	
	is_main_showing = true
	var next = main_queue.pop_front()
	var text = next["text"]
	var duration = next["duration"]
	var sound = next.get("sound", null)
	var speaker = next.get("speaker", SpeakerType.SYSTEM)
	
	if speaker_colors.has(speaker):
		subtitle_label.add_theme_color_override("font_color", speaker_colors[speaker])
	
	subtitle_label.text = text
	_animate_channel_show(subtitle_container, subtitle_label)
	
	if sound:
		audio_player.stream = sound
		audio_player.play()
	
	subtitle_timer.start(duration)

func _on_main_timer_timeout():
	_animate_channel_hide(subtitle_container, subtitle_label)
	_hide_hologram()
	is_main_showing = false
	await get_tree().create_timer(0.1).timeout
	_process_main_queue()

func _show_on_combo_channel(text: String, duration: float, sound: AudioStream):
	if not combo_container or not combo_label:
		return
	
	combo_queue.push_back({"text": text, "duration": duration, "sound": sound})
	
	if sound:
		audio_player.stream = sound
		audio_player.play()
	
	_process_combo_queue()

func _process_combo_queue():
	if is_combo_showing or combo_queue.is_empty():
		return
	
	is_combo_showing = true
	var next = combo_queue.pop_front()
	var text = next["text"]
	var duration = next["duration"]
	
	combo_label.text = text
	_animate_channel_show(combo_container, combo_label)
	combo_timer.start(duration)

func _on_combo_timer_timeout():
	_animate_channel_hide(combo_container, combo_label)
	is_combo_showing = false
	await get_tree().create_timer(0.1).timeout
	_process_combo_queue()

func _show_on_item_channel(text: String, duration: float, sound: AudioStream):
	if not item_container or not item_label:
		return
	
	item_queue.push_back({"text": text, "duration": duration, "sound": sound})
	
	if sound:
		audio_player.stream = sound
		audio_player.play()
	
	_process_item_queue()

func _process_item_queue():
	if is_item_showing or item_queue.is_empty():
		return
	
	is_item_showing = true
	var next = item_queue.pop_front()
	var text = next["text"]
	var duration = next["duration"]
	
	item_label.text = text
	_animate_channel_show(item_container, item_label)
	item_timer.start(duration)

func _on_item_timer_timeout():
	_animate_channel_hide(item_container, item_label)
	is_item_showing = false
	await get_tree().create_timer(0.1).timeout
	_process_item_queue()

func _show_on_enemy_channel(text: String, duration: float, sound: AudioStream):
	if not enemy_container or not enemy_label:
		return
	
	enemy_queue.push_back({"text": text, "duration": duration, "sound": sound})
	
	if sound:
		audio_player.stream = sound
		audio_player.play()
	
	_process_enemy_queue()

func _process_enemy_queue():
	if is_enemy_showing or enemy_queue.is_empty():
		return
	
	is_enemy_showing = true
	var next = enemy_queue.pop_front()
	var text = next["text"]
	var duration = next["duration"]
	
	enemy_label.text = text
	_animate_channel_show(enemy_container, enemy_label)
	enemy_timer.start(duration)

func _on_enemy_timer_timeout():
	_animate_channel_hide(enemy_container, enemy_label)
	is_enemy_showing = false
	await get_tree().create_timer(0.1).timeout
	_process_enemy_queue()

func _animate_channel_show(container: Control, label: Label):
	if not container:
		return
	
	container.show()
	label.show()
	label.modulate = Color(1, 1, 1, 0)
	container.modulate = Color(1, 1, 1, 0)
	container.scale = Vector2(0.9, 0.9)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	
	tween.tween_property(container, "scale", Vector2(1.0, 1.0), 0.2)
	tween.tween_property(container, "modulate:a", 1.0, 0.15)
	tween.tween_property(label, "modulate:a", 1.0, 0.15)

func _animate_channel_hide(container: Control, label: Label):
	if not container or not container.visible:
		return
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.set_ease(Tween.EASE_IN)
	tween.set_trans(Tween.TRANS_QUAD)
	
	tween.tween_property(container, "modulate:a", 0.0, 0.15)
	tween.tween_property(label, "modulate:a", 0.0, 0.15)
	tween.tween_property(container, "scale", Vector2(0.9, 0.9), 0.15)
	
	await tween.finished
	container.hide()
	label.hide()
	container.modulate = Color(1, 1, 1, 1)
	label.modulate = Color(1, 1, 1, 1)
	container.scale = Vector2(1.0, 1.0)

func _show_hologram_for_speaker(speaker: SpeakerType):
	if speaker in [SpeakerType.SYSTEM, SpeakerType.HOLOGRAM, SpeakerType.REVELATION]:
		_show_hologram()
	else:
		_hide_hologram()

func _show_hologram():
	if not hologram_sprite or hologram_sprite.visible:
		return
	
	var target_scale = Vector2(2.5, 2.5)
	var start_scale = Vector2(0.5, 0.5)
	
	hologram_sprite.modulate = Color(1, 1, 1, 0)
	hologram_sprite.scale = start_scale
	hologram_sprite.show()
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(hologram_sprite, "modulate", Color(1, 1, 1, 1), 0.2)
	tween.tween_property(hologram_sprite, "scale", target_scale, 0.2)
	
	if hologram_sprite.sprite_frames and hologram_sprite.sprite_frames.has_animation("talk"):
		await tween.finished
		hologram_sprite.play("talk")

func _hide_hologram():
	if not hologram_sprite or not hologram_sprite.visible:
		return
	
	var current_scale = hologram_sprite.scale
	var end_scale = current_scale * 0.7
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.set_ease(Tween.EASE_IN)
	tween.set_trans(Tween.TRANS_QUAD)
	tween.tween_property(hologram_sprite, "modulate", Color(1, 1, 1, 0), 0.15)
	tween.tween_property(hologram_sprite, "scale", end_scale, 0.15)
	
	await tween.finished
	hologram_sprite.hide()
	hologram_sprite.stop()
	hologram_sprite.scale = Vector2(2.5, 2.5)

static func display(text: String, duration: float = -1.0, sound: AudioStream = null, speaker = SpeakerType.SYSTEM):
	if instance:
		instance.display_subtitle(text, duration, sound, speaker)

static func clear():
	if instance:
		instance._clear_all()

func _clear_all():
	main_queue.clear()
	combo_queue.clear()
	item_queue.clear()
	enemy_queue.clear()
	
	is_main_showing = false
	is_combo_showing = false
	is_item_showing = false
	is_enemy_showing = false
	
	subtitle_timer.stop()
	combo_timer.stop()
	item_timer.stop()
	enemy_timer.stop()

static func is_active() -> bool:
	return instance != null

static func show_combo(combo_count: int, damage_multiplier: float):
	if not instance:
		return
	var bonus_percent = int((damage_multiplier - 1) * 100)
	var text = "⚡ COMBO x" + str(combo_count) + " - +" + str(bonus_percent) + "% DAÑO!"
	instance.display_subtitle(text, 1.5, null, SpeakerType.PLAYER)

static func show_item_pickup(item_name: String, quantity: int = 1):
	if not instance:
		return
	var text = "✨ +" + str(quantity) + " " + item_name
	instance.display_subtitle(text, 2.0, null, SpeakerType.ITEM)

static func show_enemy_speak(enemy_name: String, message: String):
	if not instance:
		return
	var text = "💬 " + enemy_name + ": \"" + message + "\""
	instance.display_subtitle(text, 2.5, null, SpeakerType.ENEMY)

static func show_system_message(message: String, duration: float = 3.0):
	if not instance:
		return
	instance.display_subtitle(message, duration, null, SpeakerType.SYSTEM)

static func show_hologram_message(message: String, duration: float = 4.0):
	if not instance:
		return
	instance.display_subtitle(message, duration, null, SpeakerType.HOLOGRAM)

static func show_revelation(message: String):
	if not instance:
		return
	instance.display_subtitle(message, 6.0, null, SpeakerType.REVELATION)
