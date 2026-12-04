# nivel_03_superficie.gd
# NIVEL 3 - La Superficie. Acantilados y arenas de combate verticales: oleadas de cascarones corruptos.
# Arena A -> Arena B (recompensa: Cascaron 3) -> Sala del Rey Cascaron Corrupto (jefe final).
class_name Nivel03Superficie
extends NivelBase


func _configurar() -> void:
	forma_cascaron_nivel = FormaStats.Forma.CASCARON_3   # el unico cascaron del nivel (lore)
	minijefe_nivel = "hechicera_marea"        # va en la arena del centro del nivel
	nombre_nivel = "La Superficie"
	indice_nivel = 3
	ancho = 88
	alto = 72
	semilla = 53
	color_antorchas = Color(1.0, 0.85, 0.55)
	estilo_fondo = "superficie"
	con_burbujas = true                       # aun bajo el agua, a punto de salir
	color_oscuridad = Color(0.56, 0.68, 0.7)  # luz filtrada por el agua (turquesa claro)
	tinte_ascii = Color(1.0, 1.06, 1.08)
	fondo_ascii_pantalla = true               # el horizonte sigue a la camara: sin parpadeo
	paleta = {
		"base": Color(0.42, 0.38, 0.30), "claro": Color(0.70, 0.64, 0.50), "oscuro": Color(0.28, 0.38, 0.44),
		"acento": Color(1.0, 0.5, 0.45), "vegetal": Color(0.2, 0.72, 0.6), "brillo": Color(1.0, 1.0, 0.85),
	}


func _disenar(m: MapaNivel) -> void:
	m.rellenar(0, 0, ancho, alto, T.PIEDRA)

	m.vaciar(3, 50, 44, 12)   # Arena A (suelo y=62)
	m.vaciar(40, 36, 7, 14)   # pozo S1
	m.vaciar(10, 24, 60, 12)  # Arena B (suelo y=36)
	m.vaciar(60, 16, 7, 8)    # pozo S2
	m.vaciar(8, 4, 72, 12)    # Sala del jefe final (suelo y=16)

	m.rellenar(8, 61, 3, 1, T.CORAL)   # pedestal del cascaron 2
	m.escalera_zigzag(40, 46, 62, 38, 2, 3)
	m.plataforma(40, 36, 7)   # pisos delgados sobre los pozos: las arenas quedan continuas
	m.escalera_zigzag(60, 66, 36, 18, 2, 3)
	m.plataforma(60, 16, 7)
	# Repisas dentro de las arenas (para saltar y esquivar)
	m.plataforma(16, 57, 5)
	m.plataforma(28, 54, 5)
	m.plataforma(18, 31, 5)
	m.plataforma(30, 28, 6)
	m.plataforma(46, 30, 5)
	m.plataforma(20, 11, 6)
	m.plataforma(50, 11, 6)

	m.mezclar(T.PIEDRA, T.ARENA, 0.5)
	m.mezclar(T.PIEDRA, T.CORAL, 0.06)
	m.mezclar(T.PIEDRA, T.CRISTAL, 0.02)

	# --- Entidades ---
	m.spawn_jugador(5, 61)
	m.cascaron(9, 60, FormaStats.Forma.CASCARON_2)

	var recompensa_a: Array[Dictionary] = [
		{"t": "consumible", "x": 30, "y": 61, "esencia": false},
		{"t": "consumible", "x": 32, "y": 61, "esencia": true},
	]
	m.arena(14, 50, 32, 12, [
		[["cascaron_corrupto", 24, 61], ["cascaron_corrupto", 34, 61]],
		[["cascaron_corrupto", 20, 61], ["arquero_coral", 36, 61], ["arquero_coral", 44, 61]],
		[["medusa_solar", 24, 55], ["medusa_solar", 34, 55], ["cascaron_corrupto", 30, 61]],
	], [Rect2i(40, 49, 7, 1)], recompensa_a)

	var recompensa_b: Array[Dictionary] = [
		{"t": "cascaron", "x": 14, "y": 35, "forma": FormaStats.Forma.CASCARON_3},
		{"t": "consumible", "x": 18, "y": 35, "esencia": false},
		{"t": "consumible", "x": 20, "y": 35, "esencia": true},
	]
	m.arena(12, 24, 56, 12, [
		[["arquero_coral", 20, 35], ["arquero_coral", 56, 35], ["cascaron_corrupto", 38, 35]],
		[["medusa_solar", 25, 30], ["medusa_solar", 52, 30], ["cascaron_corrupto", 30, 35], ["cascaron_corrupto", 46, 35]],
		[["cascaron_corrupto", 38, 35], ["arquero_coral", 18, 35], ["arquero_coral", 58, 35]],
	], [Rect2i(40, 36, 7, 1), Rect2i(60, 23, 7, 1)], recompensa_b)

	m.enemigo(30, 15, "cascaron_corrupto")
	m.consumible(14, 15, false)
	m.consumible(16, 15, true)
	m.altar(64, 15)                        # altar antes del Rey Cascaron Corrupto
	# Sala del jefe: muro entre el altar y el trono, con la puerta de niebla a ras del suelo
	m.rellenar(58, 4, 1, 8, T.PIEDRA)
	m.niebla(58, 12, 1, 4, Vector2i(-1, 0))
	m.jefe(48, 15, "rey_cascaron")
	m.portal(11, 15)

	# --- Luz: sol y reflejos dorados ---
	var oro: Color = Color(1.0, 0.9, 0.55)
	var cielo: Color = Color(0.7, 0.95, 1.0)
	for x in [10, 24, 38]:
		m.luz(x, 53, oro, 1.1, 4.0)
	for x in [18, 40, 58]:
		m.luz(x, 27, oro, 1.2, 4.5)
	for x in [20, 36, 52, 68]:
		m.luz(x, 7, Color(1.0, 0.95, 0.7), 1.5, 6.0)
	m.luz(43, 46, cielo, 1.0, 3.5)
	m.luz(63, 20, cielo, 1.0, 3.5)

	# --- Pistas ---
	m.pista(14, 52, 8, 10, "Los cascarones corruptos guardan la salida. Derrota todas las oleadas.")
	m.pista(12, 26, 8, 10, "Arena B: derrota todas las oleadas para abrir el paso.")
	m.pista(58, 6, 8, 10, "El Rey Cascaron Corrupto guarda la luz del exterior.")
