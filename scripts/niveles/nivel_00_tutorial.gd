# nivel_00_tutorial.gd
# NIVEL 0 - Refugio en Ruinas (templo hundido, inspirado en el Refugio de los No Muertos).
# Nave baja con obstaculos de 1 y 2 bloques que ensenan salto, dash y cascaron; torre vertical hasta la
# Sala del Guardian. Solo se necesita el Cascaron 1 (salto de ~2.8 bloques).
class_name Nivel00Tutorial
extends NivelBase


func _configurar() -> void:
	forma_cascaron_nivel = FormaStats.Forma.CASCARON_1   # el unico cascaron del nivel (lore)
	minijefe_nivel = "sacerdote_abisal"        # va en la arena del centro del nivel
	nombre_nivel = "Refugio en Ruinas"
	indice_nivel = 0
	ancho = 80
	alto = 56
	semilla = 11
	estilo_fondo = "ruinas"
	color_oscuridad = Color(0.34, 0.37, 0.52)
	tinte_ascii = Color(0.92, 0.97, 1.1)
	paleta = {
		"base": Color(0.38, 0.42, 0.56), "claro": Color(0.72, 0.77, 0.88), "oscuro": Color(0.10, 0.12, 0.20),
		"acento": Color(0.92, 0.76, 0.32), "vegetal": Color(0.25, 0.48, 0.42), "brillo": Color(1.0, 0.92, 0.62),
	}


func _disenar(m: MapaNivel) -> void:
	m.rellenar(0, 0, ancho, alto, T.PIEDRA)

	# Espacios
	m.vaciar(3, 40, 48, 14)   # nave baja (suelo en y=54)
	m.vaciar(50, 48, 4, 6)    # paso hacia la torre
	m.vaciar(52, 14, 19, 40)  # torre vertical (x 52..70)
	m.vaciar(30, 4, 42, 10)   # sala del guardian (suelo en y=14)
	m.vaciar(46, 26, 6, 5)    # alcoba de descanso
	m.vaciar(30, 21, 16, 10)  # capilla del Sacerdote Abisal (minijefe opcional, suelo en y=31)

	# Obstaculos de aprendizaje (1 bloque = parasito; 2 bloques = hace falta el cascaron)
	m.rellenar(12, 53, 9, 1, T.LADRILLO)
	m.rellenar(15, 52, 3, 1, T.LADRILLO)
	m.rellenar(24, 53, 4, 1, T.LADRILLO)   # pedestal del cascaron
	m.poner(25, 54, T.CRISTAL)
	m.poner(26, 54, T.CRISTAL)
	m.rellenar(32, 52, 2, 2, T.LADRILLO)   # muro de 2 bloques
	# Reto opcional de dash: hueco de 4 bloques entre plataformas
	m.plataforma(35, 52, 3)
	m.plataforma(38, 50, 4)
	m.plataforma(46, 50, 4)

	# Torre: zigzag hacia arriba y puente hasta el suelo de la sala del guardian
	var plats: Array[Vector2i] = m.escalera_zigzag(53, 69, 54, 16, 2, 4)
	var ultima: Vector2i = plats[plats.size() - 1]
	m.puente(ultima.x, 53, ultima.y, 4)

	# Cristales incrustados (brillos para el shader ASCII)
	for c in [Vector2i(2, 45), Vector2i(2, 49), Vector2i(51, 43), Vector2i(51, 45), Vector2i(30, 3), Vector2i(72, 8)]:
		m.poner(c.x, c.y, T.CRISTAL)

	m.mezclar(T.PIEDRA, T.LADRILLO, 0.5)
	m.mezclar(T.PIEDRA, T.ROCA_DENSA, 0.15)
	m.mezclar(T.PIEDRA, T.MUSGO, 0.06)

	# Columnas de fondo
	for x in [6, 14, 22, 30, 38, 46]:
		m.columna_fondo(x, 40, 53)
	for x in [34, 44, 54, 64]:
		m.columna_fondo(x, 4, 13)

	# --- Entidades ---
	m.spawn_jugador(6, 53)
	m.cascaron(25, 52, FormaStats.Forma.CASCARON_1)

	m.enemigo(37, 53, "gusano_abisal")
	m.enemigo(44, 53, "cangrejo_centinela")
	m.enemigo(47, 53, "gusano_abisal")
	m.enemigo(44, 46, "medusa_votiva")
	m.consumible(40, 53, false)
	m.consumible(49, 49, true)
	m.consumible(47, 49, false)

	m.enemigo(plats[3].x + 1, plats[3].y - 1, "gusano_abisal")
	m.enemigo(plats[6].x + 1, plats[6].y - 1, "cangrejo_centinela")
	m.enemigo(plats[10].x + 1, plats[10].y - 1, "gusano_abisal")
	m.enemigo(plats[13].x + 1, plats[13].y - 1, "cangrejo_centinela")
	m.enemigo(60, 34, "medusa_votiva")
	m.enemigo(58, 22, "medusa_votiva")
	m.consumible(plats[8].x + 2, plats[8].y - 1, false)
	m.consumible(48, 30, false)
	m.consumible(49, 30, true)

	m.altar(47, 30)                      # altar de descanso en la alcoba
	m.enemigo(36, 30, "sacerdote_abisal") # minijefe opcional de la capilla
	m.consumible(31, 30, true)
	m.consumible(32, 30, false)
	m.antorcha(38, 24, Color(0.7, 0.5, 1.0), 1.0, 3.5)
	# Sala del jefe: la boca de la torre queda cerrada por la niebla (se entra desde abajo)
	m.niebla(52, 14, 19, 1, Vector2i(0, -1))
	m.jefe(42, 13, "guardian_hundido")
	m.portal(33, 13)

	# --- Luz ---
	var calido: Color = Color(1.0, 0.68, 0.32)
	for x in [10, 18, 26, 34, 42, 49]:
		m.antorcha(x, 46, calido, 1.1, 3.0)
	for p in [Vector2i(52, 44), Vector2i(70, 38), Vector2i(52, 32), Vector2i(70, 26), Vector2i(52, 20)]:
		m.antorcha(p.x, p.y, calido, 1.0, 3.0)
	m.antorcha(48, 29, calido, 1.2, 3.5)
	for x in [36, 46, 56, 66]:
		m.antorcha(x, 6, Color(1.0, 0.8, 0.45), 1.2, 4.0)
	m.antorcha(34, 13, Color(0.5, 0.85, 1.0), 1.0, 3.0)
	m.antorcha(48, 13, Color(0.5, 0.85, 1.0), 1.0, 3.0)

	# --- Pistas ---
	m.pista(4, 50, 10, 4, "A / D: moverse     Espacio: saltar     Clic derecho: dash")
	m.pista(34, 50, 8, 4, "Clic izquierdo: espada (W / S cambian la direccion)     Shift: magia oscura")
	m.pista(53, 50, 8, 4, "Sube por las plataformas. Los pisos delgados se atraviesan desde abajo.")
	m.pista(52, 10, 4, 4, "Derrota al Guardian Hundido para abrir el portal.")
