# nivel_01_abismo.gd
# NIVEL 1 - El Abismo. Cuevas profundas casi sin luz: exploracion, atajos, secretos y laberinto vertical.
# Mucha oscuridad: la luz del cascaron y los cristales/peces linterna son tu guia.
class_name Nivel01Abismo
extends NivelBase


func _configurar() -> void:
	forma_cascaron_nivel = FormaStats.Forma.CASCARON_1   # el unico cascaron del nivel (lore)
	minijefe_nivel = "colosal_tiburon"        # va en la arena del centro del nivel
	nombre_nivel = "El Abismo"
	indice_nivel = 1
	ancho = 88
	alto = 72
	semilla = 23
	color_antorchas = Color(0.5, 0.8, 1.0)
	estilo_fondo = "abismo"
	con_burbujas = true
	color_oscuridad = Color(0.15, 0.15, 0.25)
	tinte_ascii = Color(0.82, 0.88, 1.2)
	paleta = {
		"base": Color(0.34, 0.30, 0.50), "claro": Color(0.66, 0.60, 0.92), "oscuro": Color(0.12, 0.10, 0.20),
		"acento": Color(0.62, 0.26, 0.92), "vegetal": Color(0.18, 0.52, 0.62), "brillo": Color(0.5, 0.92, 1.0),
	}
	# La cueva del principio (al salir del templo): roca cafe y negra
	paleta_cueva = {
		"base": Color(0.36, 0.25, 0.17), "claro": Color(0.62, 0.46, 0.3), "oscuro": Color(0.09, 0.06, 0.05),
		"acento": Color(0.75, 0.45, 0.2), "vegetal": Color(0.35, 0.4, 0.2), "brillo": Color(1.0, 0.75, 0.45),
	}


func _disenar(m: MapaNivel) -> void:
	m.rellenar(0, 0, ancho, alto, T.ROCA_DENSA)

	m.vaciar(3, 60, 28, 10)   # A: camara de inicio (suelo y=70)
	m.vaciar(24, 40, 7, 20)   # S1: pozo
	m.vaciar(10, 30, 44, 10)  # B: gran sala oscura (suelo y=40)
	m.vaciar(48, 12, 7, 18)   # S2: pozo
	m.vaciar(30, 2, 50, 10)   # C: sala del jefe (suelo y=12)
	m.vaciar(3, 6, 28, 4)     # tunel oeste (atajo)
	m.vaciar(3, 10, 5, 50)    # caida directa hasta la camara A (atajo)
	m.vaciar(54, 31, 8, 5)    # secreto 1
	m.pared_falsa(54, 31, 1, 5)
	m.vaciar(52, 40, 4, 8)    # D: pozo hacia la Fosa del Colosal (opcional)
	m.vaciar(52, 44, 26, 10)  # D: Fosa del Colosal, sala de minijefe (suelo y=54)
	m.vaciar(80, 6, 6, 6)     # secreto 2
	m.pared_falsa(80, 6, 1, 6)

	# Camara A
	m.rellenar(9, 69, 3, 1, T.CRISTAL)       # pedestal
	m.rellenar(16, 68, 2, 2, T.ROCA_DENSA)
	m.rellenar(22, 68, 2, 2, T.ROCA_DENSA)
	var p1: Array[Vector2i] = m.escalera_zigzag(24, 30, 70, 42, 2, 3)
	m.plataforma(24, 40, 7)   # cierra la abertura del pozo con un piso delgado (se atraviesa desde abajo)
	# Sala B: estalactitas y piedras
	m.rellenar(28, 30, 2, 3, T.ROCA_DENSA)
	m.rellenar(38, 30, 3, 2, T.ROCA_DENSA)
	m.rellenar(20, 38, 2, 2, T.ROCA_DENSA)
	m.plataforma(13, 36, 5)
	m.plataforma(22, 34, 4)
	m.plataforma(33, 35, 5)
	var p2: Array[Vector2i] = m.escalera_zigzag(48, 53, 40, 14, 2, 3)
	m.plataforma(48, 12, 7)   # piso delgado sobre el pozo: la sala del jefe queda continua
	# Repisas para volver a subir desde la Fosa del Colosal
	for k in 6:   # cada 2 bloques (el Cascaron 1 salta ~2.9)
		m.plataforma(54 if k % 2 == 0 else 52, 52 - k * 2, 2)

	for c in [Vector2i(18, 29), Vector2i(34, 29), Vector2i(44, 29), Vector2i(60, 4), Vector2i(40, 1), Vector2i(70, 1)]:
		m.poner(c.x, c.y, T.CRISTAL)
	m.mezclar(T.ROCA_DENSA, T.PIEDRA, 0.25)
	m.mezclar(T.ROCA_DENSA, T.CRISTAL, 0.012)

	# --- Entidades ---
	m.spawn_jugador(5, 69)
	m.cascaron(10, 68, FormaStats.Forma.CASCARON_1)
	m.enemigo(20, 69, "calamar_sombra")
	m.enemigo(27, 69, "calamar_sombra")
	m.enemigo(14, 63, "pez_linterna")
	m.consumible(28, 69, false)

	m.enemigo(p1[4].x + 1, p1[4].y - 1, "calamar_sombra")
	m.enemigo(p1[9].x + 1, p1[9].y - 1, "pez_linterna")
	m.enemigo(36, 39, "calamar_sombra")
	m.enemigo(45, 39, "cazador_fosa")
	m.enemigo(30, 34, "pez_linterna")
	m.enemigo(16, 35, "calamar_sombra")
	m.consumible(24, 33, true)
	m.consumible(35, 34, false)
	m.enemigo(p2[3].x + 1, p2[3].y - 1, "pez_linterna")
	m.enemigo(p2[7].x + 1, p2[7].y - 1, "calamar_sombra")

	m.consumible(58, 35, false)   # secreto 1
	m.consumible(60, 35, true)
	m.consumible(82, 11, false)   # secreto 2
	m.consumible(84, 11, true)

	m.enemigo(40, 11, "cazador_fosa")
	m.enemigo(68, 11, "cazador_fosa")
	m.enemigo(45, 6, "pez_linterna")
	m.altar(12, 39)                        # altar en la gran sala oscura
	m.altar(32, 11)                        # altar antes de la Reina Anemona
	m.enemigo(68, 53, "colosal_tiburon")   # minijefe de la Fosa del Colosal
	m.consumible(75, 53, true)
	m.consumible(76, 53, false)
	m.luz(64, 47, Color(0.7, 0.35, 1.0), 1.0, 3.5)
	# Sala del jefe: muro a la derecha del pozo y puerta de niebla a ras del suelo
	m.rellenar(56, 2, 1, 6, T.ROCA_DENSA)
	m.niebla(56, 8, 1, 4, Vector2i(1, 0))
	m.jefe(62, 6, "reina_anemona")
	m.portal(76, 11)

	# --- Luz: poquisima, azul/violeta ---
	var cian: Color = Color(0.4, 0.9, 1.0)
	var violeta: Color = Color(0.7, 0.35, 1.0)
	m.luz(12, 65, cian, 1.0, 3.0)
	m.luz(27, 62, violeta, 1.0, 3.0)
	m.luz(27, 50, cian, 0.9, 3.0)
	m.luz(14, 35, cian, 1.0, 3.0)
	m.luz(24, 33, violeta, 1.0, 3.0)
	m.luz(33, 33, cian, 1.0, 3.0)
	m.luz(51, 35, violeta, 1.0, 3.0)
	m.luz(51, 22, cian, 1.0, 3.0)
	m.luz(58, 33, cian, 1.2, 3.0)
	m.luz(5, 30, violeta, 0.9, 3.0)
	for x in [38, 52, 66, 76]:
		m.luz(x, 4, violeta, 1.1, 4.0)
	m.luz(82, 9, cian, 1.2, 3.0)

	# --- Pistas ---
	m.pista(4, 66, 8, 4, "Casi no hay luz. Sigue los cristales y a los peces linterna.")
	m.pista(30, 36, 8, 4, "Hay muros falsos: algunos esconden secretos.")
