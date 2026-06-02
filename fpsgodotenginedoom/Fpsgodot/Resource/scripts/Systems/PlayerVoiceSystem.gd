extends Node
class_name PlayerVoiceSystem

enum VoiceType {
	KILL,           # Mató enemigo
	DAMAGE,         # Recibió daño
	LOW_HEALTH,     # Poca salud
	HEAL,           # Se curó
	RELOAD,         # Recargando
	OUT_OF_AMMO,    # Sin munición
	JUMP,           # Saltando
	DASH,           # Dasheando
	LAND,           # Aterrizando
	RESPAWN,        # Reapareció
	LEVEL_UP,       # Subió de nivel
	SHOP_BUY,       # Compró en tienda
}

var voice_cooldown: float = 0.0
var voice_cooldown_time: float = 4.0

func try_play_voice(voice_type: VoiceType, priority: int = 0):
	if voice_cooldown > 0:
		return
	
	var sound_name = get_voice_sound(voice_type)
	if sound_name == "":
		return
	
	AudioManager.play_sound(sound_name, 0.0)
	voice_cooldown = voice_cooldown_time

func get_voice_sound(voice_type: VoiceType) -> String:
	match voice_type:
		VoiceType.KILL:
			return "player_voice_kill_%d" % (randi() % 3 + 1)
		VoiceType.DAMAGE:
			return "player_voice_hurt_%d" % (randi() % 3 + 1)
		VoiceType.LOW_HEALTH:
			return "player_voice_low_health_1"
		VoiceType.HEAL:
			return "player_voice_heal_1"
		VoiceType.RELOAD:
			return "player_voice_reload_%d" % (randi() % 2 + 1)
		VoiceType.JUMP:
			return "player_voice_jump_%d" % (randi() % 2 + 1)
		VoiceType.RESPAWN:
			return "player_voice_respawn_1"
		VoiceType.LEVEL_UP:
			return "player_voice_level_up_1"
		_:
			return ""
