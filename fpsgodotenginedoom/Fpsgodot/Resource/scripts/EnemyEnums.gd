# res://scripts/enums/EnemyEnums.gd
extends Node

# Estados del enemigo - disponibles globalmente
enum EnemyState {
	SPAWNING,           # Apareciendo
	IDLE,               # Inactivo
	PATROLLING,         # Patrullando
	INVESTIGATING,      # Investigando ruido
	ALERT,              # Alerta pero sin ver jugador
	CHASING,            # Persiguiendo activamente
	COMBAT_MELEE,       # Combate cuerpo a cuerpo
	COMBAT_RANGED,      # Combate a distancia
	COMBAT_SPECIAL,     # Ataque especial
	FLEEING,            # Huyendo (baja salud)
	STUNNED,            # Aturdido
	DYING,              # Muriendo
	DEAD                # Muerto
}
