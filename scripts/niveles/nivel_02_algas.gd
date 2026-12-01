# nivel_02_algas.gd
# NIVEL 2 - Bosque de Algas. Plataformeo tecnico: primero saltos normales, luego (con el Cascaron 2 a mitad
# del nivel) doble salto + dash, una chimenea de salto de pared, corrientes ascendentes y repisas con combate.
class_name Nivel02Algas
extends NivelBase


func _configurar() -> void:
	forma_cascaron_nivel = FormaStats.Forma.CASCARON_2   # el unico cascaron del nivel (lore)
	minijefe_nivel = "barbaro_sargazo"        # va en la arena del centro del nivel
	nombre_nivel = "Bosque de Algas"
	indice_nivel = 2
	ancho = 96
	alto = 80
	semilla = 37
	color_antorchas = Color(0.6, 1.0, 0.65)
	estilo_fondo = "algas"
	con_burbujas = true
	color_oscuridad = Color(0.50, 0.72, 0.52)
	tinte_ascii = Color(0.9, 1.12, 0.9)
	paleta = {
		"base": Color(0.30, 0.42, 0.26), "claro": Color(0.72, 0.78, 0.38), "oscuro": Color(0.08, 0.16, 0.09),
		"acento": Color(0.92, 0.78, 0.22), "vegetal": Color(0.25, 0.72, 0.30), "brillo": Color(0.82, 1.0, 0.5),
	}


func _disenar(m: MapaNivel) -> void:
	m.borde(T.MUSGO, 2)
	m.rellenar(2, 76, 92, 2, T.ARENA)

	# Seccion 1: salto normal (se puede hacer con el Cascaron 1)
	m.rellenar(8, 75, 3, 1, T.CORAL)   # pedestal del cascaron 1
	m.plataforma(14, 74, 4)
	m.plataforma(20, 72, 4)
	m.plataforma(26, 72, 3)
	m.plataforma(31, 70, 4)
	m.plataforma(37, 70, 3)
	m.plataforma(42, 68, 4)
	m.plataforma(48, 66, 4)
	m.rellenar(53, 66, 8, 2, T.MUSGO)  # isla con el Cascaron 2

	# Seccion 2: doble salto + dash (saltos de 4 de alto y huecos de 3 a 4)
	m.plataforma(64, 62, 3)
	m.plataforma(70, 58, 3)
	m.plataforma(77, 58, 3)
	m.plataforma(84, 54, 3)
	m.plataforma(80, 52, 3)

	# Seccion 3: chimenea de salto de pared (hueco de 3 bloques, muros escalables)
	m.rellenar(78, 24, 2, 26, T.MUSGO)
	m.rellenar(83, 24, 2, 26, T.MUSGO)

	# Seccion 4: repisas pequenas con combate, hacia la izquierda y arriba
	m.plataforma(73, 21, 2)
	m.plataforma(68, 18, 2)
	m.plataforma(62, 16, 3)
	m.plataforma(56, 14, 3)
	m.plataforma(50, 12, 3)
	m.plataforma(44, 10, 3)
	m.plataforma(38, 8, 3)
	m.rellenar(8, 10, 29, 3, T.MUSGO)   # plataforma del guardian (superficie en y=10)

	m.mezclar(T.MUSGO, T.PIEDRA, 0.2)
	m.mezclar(T.ARENA, T.CORAL, 0.05)
	for c in [Vector2i(81, 30), Vector2i(82, 40), Vector2i(60, 66), Vector2i(20, 10)]:
		m.poner(c.x, c.y, T.CRISTAL)

	# --- Entidades ---
	m.spawn_jugador(5, 75)
	m.cascaron(9, 74, FormaStats.Forma.CASCARON_1)
	m.cascaron(56, 65, FormaStats.Forma.CASCARON_2)
	m.consumible(54, 65, true)
	m.consumible(58, 65, false)

	m.enemigo(21, 71, "lancero_sargazo")
	m.enemigo(32, 69, "lancero_sargazo")
	m.enemigo(43, 67, "calamar_saltador")
	m.enemigo(50, 65, "lancero_sargazo")
	m.enemigo(59, 65, "barbaro_sargazo")   # minijefe que custodia el Cascaron 2
	m.enemigo(71, 57, "lancero_sargazo")
	m.enemigo(40, 60, "medusa_votiva")
	m.consumible(28, 71, false)

	m.corriente(67, 50, 3, 12)

	m.enemigo(63, 15, "lancero_sargazo")
	m.enemigo(51, 11, "tortuga_acorazada")
	m.enemigo(45, 9, "calamar_saltador")
	m.consumible(57, 13, false)
	m.consumible(69, 17, true)
	m.altar(81, 51)                        # altar al pie de la chimenea
	m.altar(39, 7)                         # altar antes del Guardian del Kelp
	# Sala del jefe: se cierra la plataforma del guardian (muro y relleno por debajo a la
	# izquierda) y se entra por la niebla junto al altar de la repisa
	m.rellenar(2, 10, 6, 3, T.MUSGO)
	m.rellenar(37, 2, 1, 4, T.MUSGO)
	m.niebla(37, 6, 1, 4, Vector2i(-1, 0))
	m.jefe(24, 9, "guardian_kelp")
	m.portal(10, 9)

	# --- Luz: verde y amarilla, bioluminiscente ---
	var verde: Color = Color(0.6, 1.0, 0.5)
	var ambar: Color = Color(1.0, 0.85, 0.4)
	for p in [Vector2i(16, 70), Vector2i(40, 64), Vector2i(56, 62), Vector2i(74, 52), Vector2i(81, 36), Vector2i(81, 28),
			Vector2i(65, 12), Vector2i(48, 6), Vector2i(20, 6), Vector2i(66, 58), Vector2i(87, 50)]:
		m.luz(p.x, p.y, verde, 1.0, 3.5)
	for p in [Vector2i(35, 74), Vector2i(60, 70), Vector2i(12, 7), Vector2i(30, 7)]:
		m.luz(p.x, p.y, ambar, 1.0, 3.5)
	m.antorcha(54, 65, ambar, 1.2, 3.5)

	# --- Pistas ---
	m.pista(4, 70, 8, 6, "Bosque de Algas: plataformas finas. Mantener Espacio salta mas alto.")
	m.pista(78, 48, 6, 6, "Chimenea: pegate a un muro y salta (Espacio) hacia el otro. Gasta estamina.")
	m.pista(66, 46, 6, 4, "Las corrientes de agua te empujan hacia arriba.")
