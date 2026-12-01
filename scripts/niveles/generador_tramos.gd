# generador_tramos.gd
# Alarga cada nivel sin tocar el diseno hecho a mano (pedidos del 1-dic):
#  1. El mapa original se desplaza a la derecha.
#  2. A su izquierda se generan NUM_TRAMOS tramos nuevos (cada uno del ancho del original), con
#     salas encadenadas cuya ARQUITECTURA DEPENDE DE LA ZONA:
#       ruinas      templo majestuoso: salones anchos de suelo plano, escalinatas, columnas,
#                   alfombras, estandartes, ventanales y candelabros
#       abismo      primero una CUEVA (tonos cafe, estalactitas y estalagmitas) y luego el abismo:
#                   cavernas altas con islas flotantes y cristales
#       algas       parkour: fosos, pilares, geiseres que te lanzan, corrientes y plataformas
#       superficie  sin techos: colinas al aire libre, ruinas y restos de naufragios
#  3. Salas especiales: santuarios con altar, la arena del MINIJEFE en el centro del nivel y el
#     MERCADER escondido en un nicho elevado (recompensa por explorar).
#  4. El ultimo tramo desemboca, por un tunel, en la camara de inicio original.
# Reglas de lore: UN solo cascaron por nivel (en la sala de inicio), los enemigos no sueltan
# frascos y en el mapa quedan como mucho 1 frasco de vida y 1 de esencia.
# Todo es determinista (misma semilla = mismo mapa).
class_name GeneradorTramos
extends RefCounted

const T = GeneradorTiles.T
const NUM_TRAMOS: int = 5     # nivel = 6 veces el original (el doble que antes)


## Devuelve {"mapa", "dx", "x_cueva"}: el MapaNivel nuevo, las celdas que se desplazo el original
## y (solo abismo) hasta que columna llega la cueva de tonos cafe (-1 si no hay).
## forma_unica: el unico cascaron del nivel (-1 = el primero del diseno original).
## minijefe: id del minijefe que va en la arena del centro ("" = ninguno).
static func extender(orig: MapaNivel, semilla: int, estilo: String, indice: int, color_luz: Color,
		forma_unica: int = -1, minijefe: String = "") -> Dictionary:
	var w0: int = orig.ancho
	var dx: int = w0 * NUM_TRAMOS
	var alto: int = orig.alto
	var m: MapaNivel = MapaNivel.new(w0 + dx, alto, semilla + 101)
	var roca: int = _tile_comun(orig)
	m.rellenar(0, 0, dx, alto, roca)
	# Copia desplazada del nivel original
	for c in orig.solidos.keys():
		m.solidos[c + Vector2i(dx, 0)] = orig.solidos[c]
	for c in orig.fondo.keys():
		m.fondo[c + Vector2i(dx, 0)] = orig.fondo[c]
	for c in orig.frente.keys():
		m.frente[c + Vector2i(dx, 0)] = orig.frente[c]
	var spawn: Vector2i = Vector2i(5, alto - 3)
	var forma_inicio: int = -1
	var pool: Array[String] = []
	var hay_vida: bool = false
	var hay_esencia: bool = false
	for e in orig.entidades:
		var e2: Dictionary = _trasladar(e, dx)
		var tipo: String = String(e2["t"])
		if tipo == "jugador":
			spawn = Vector2i(int(e2["x"]), int(e2["y"]))
			continue
		if tipo == "cascaron":
			if forma_inicio < 0:
				forma_inicio = int(e2["forma"])
			continue
		if tipo == "objeto":
			continue
		if tipo == "consumible":
			var es_esencia: bool = bool(e2["esencia"])
			if (es_esencia and hay_esencia) or (not es_esencia and hay_vida):
				continue
			if es_esencia:
				hay_esencia = true
			else:
				hay_vida = true
		if tipo == "enemigo":
			var id: String = String(e2["id"])
			if CatalogoEnemigos.datos(id).has("patron"):
				if minijefe != "":
					continue
			elif not pool.has(id):
				pool.append(id)
		if tipo == "arena":
			var rec: Array[Dictionary] = []
			for r in e2["recompensa"]:
				if String((r as Dictionary)["t"]) != "cascaron":
					rec.append(r)
			e2["recompensa"] = rec
		m.entidades.append(e2)
	if forma_unica >= 0:
		forma_inicio = forma_unica
	# Todos los enemigos comunes de la zona (antes solo los del diseno original: en la superficie
	# casi todo era el mismo cangrejo)
	if indice >= 0 and indice < CatalogoEnemigos.ZONAS.size():
		for id in CatalogoEnemigos.ZONAS[indice]:
			if not pool.has(String(id)):
				pool.append(String(id))
	if pool.is_empty():
		pool = ["gusano_abisal"]

	# Tunel desde el borde izquierdo del nivel original hasta su camara de inicio
	var piso_salida: int = spawn.y + 1
	var x_tunel: int = dx - 3
	m.vaciar(x_tunel, piso_salida - 4, spawn.x - x_tunel, 4)
	m.rellenar(x_tunel, piso_salida, spawn.x - x_tunel, 1, roca)

	# ---------- Salas ----------
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = semilla * 31 + 7
	var salas: Array[Rect2i] = []   # posicion = esquina superior izquierda del hueco; y+h = piso
	var tipos: Array[String] = []   # "inicio" | "normal" | "santuario" | "arena" | "mercader"
	var centro: int = (dx + w0) / 2
	var objetivos: Array = [   # [tipo, x minima]
		["santuario", int(w0 * 1.1)], ["mercader", int(w0 * 2.2)], ["arena", centro - 15],
		["santuario", int(w0 * 3.9)]]
	if minijefe == "":
		objetivos.remove_at(2)
	var x: int = 3
	var piso_min: int = 14
	if estilo == "superficie":
		piso_min = maxi(14, int(alto * 0.42))
	var piso: int = clampi(alto - 6 - rng.randi_range(0, alto / 3), piso_min, alto - 3)
	var x_cueva: int = int(x_tunel * 0.45) if estilo == "abismo" else -1
	while x < x_tunel - 16:
		var tipo_sala: String = "normal"
		var w: int = 0
		var h: int = 0
		if salas.is_empty():
			tipo_sala = "inicio"
			w = 30 if estilo == "ruinas" else 22
			h = 12 if estilo == "ruinas" else 10
		elif not objetivos.is_empty() and x >= int(objetivos[0][1]):
			tipo_sala = String(objetivos[0][0])
			objetivos.remove_at(0)
			match tipo_sala:
				"santuario":
					w = 16
					h = 9
				"arena":
					w = 30
					h = 12
				"mercader":
					w = 18
					h = 11
		else:
			var dim: Vector2i = _dimensiones(estilo, rng, x < x_cueva)
			w = dim.x
			h = dim.y
		w = mini(w, x_tunel - 6 - x)
		if estilo == "superficie":
			h = piso - 2            # sin techo: la sala llega hasta el cielo
		h = mini(h, piso - 2)
		salas.append(Rect2i(x, piso - h, w, h))
		tipos.append(tipo_sala)
		m.vaciar(x, piso - h, w, h)
		x += w + rng.randi_range(3, 5)
		var cambio: int = _cambio_piso(estilo, rng)
		var siguiente: int = clampi(piso + cambio, piso_min, alto - 3)
		if x > x_tunel * 0.8:
			siguiente = int(lerpf(siguiente, piso_salida, 0.6))
		piso = siguiente
	var n_salas: int = salas.size()
	salas.append(Rect2i(x_tunel, piso_salida - 4, 3, 4))   # el tunel, se conecta como una sala
	for i in range(salas.size() - 1):
		if estilo == "ruinas":
			_conectar_escalinata(m, salas[i], salas[i + 1], rng)
		else:
			_conectar(m, salas[i], salas[i + 1], rng)
		if estilo == "superficie":
			# Cielo abierto tambien entre salas (quedan colinas, no techos)
			var a: Rect2i = salas[i]
			var b: Rect2i = salas[i + 1]
			var tope: int = mini(a.position.y + a.size.y, b.position.y + b.size.y) - 5
			if tope > 2 and i + 1 < n_salas:
				m.vaciar(a.position.x + a.size.x, 2, b.position.x - (a.position.x + a.size.x), tope - 2)
	# Variedad de bloques en la roca nueva (misma mezcla que el nivel original)
	var muestra: Array[int] = []
	for c in orig.solidos.keys():
		var t: int = int(orig.solidos[c])
		if t != T.PLATAFORMA and t != T.FALSA and muestra.size() < 600:
			muestra.append(t)
	if not muestra.is_empty():
		for c in m.solidos.keys():
			var cel: Vector2i = c
			if cel.x < dx - 3 and int(m.solidos[cel]) == roca:
				m.solidos[cel] = muestra[rng.randi_range(0, muestra.size() - 1)]

	# ---------- Contenido de cada sala ----------
	var n_pista: int = 0
	for i in n_salas:
		var s: Rect2i = salas[i]
		var py: int = s.position.y + s.size.y
		var tipo_sala: String = tipos[i]
		match tipo_sala:
			"inicio":
				_sala_inicio(m, s, indice, forma_inicio, color_luz, estilo)
				continue
			"santuario":
				_santuario(m, s, color_luz, estilo)
				continue
			"arena":
				m.antorcha(s.position.x + 3, s.position.y + 3, color_luz, 1.2, 3.5)
				m.antorcha(s.position.x + s.size.x - 4, s.position.y + 3, color_luz, 1.2, 3.5)
				_adornar(m, s, estilo, rng, x_cueva, false)
				m.enemigo(s.position.x + s.size.x / 2, py - 1, minijefe)
				continue
			"mercader":
				_nicho_mercader(m, s, color_luz, estilo)
		# Sala normal (o la del mercader): arquitectura de la zona, adornos y enemigos
		_amueblar(m, s, rng, estilo, s.position.x < x_cueva)
		_adornar(m, s, estilo, rng, x_cueva, true)
		var luz_sala: Color = Color(1.0, 0.62, 0.3) if s.position.x < x_cueva else color_luz   # cueva: fuego
		m.antorcha(s.position.x + s.size.x / 2, s.position.y + 2 if estilo != "superficie" else py - 5, luz_sala, 1.0, 3.2)
		_poblar_sala(m, s, rng, pool, float(s.position.x) / float(maxi(dx, 1)), i)
		_poner_fauna(m, s, rng, estilo, color_luz)
		# Pistas del tutorial en las primeras salas
		var textos: Array[String] = _pistas_tutorial(indice)
		if n_pista < textos.size():
			m.pista(s.position.x, py - 5, 6, 5, textos[n_pista])
			n_pista += 1
	# ---------- Cuartos secretos bajo el suelo de algunas salas ----------
	var secretos: int = 0
	var objetos_cofre: Array[String] = ["perla_aliento", "bomba_tinta", "alga_curativa", "cuchillo_coral"]
	for i in range(2, n_salas):
		if secretos >= 3:
			break
		if tipos[i] != "normal" or i % 2 == 1:
			continue
		if _cuarto_secreto(m, salas[i], rng, 120 + 60 * indice + 40 * secretos, objetos_cofre[(indice + secretos) % objetos_cofre.size()]):
			secretos += 1
	return {"mapa": m, "dx": dx, "x_cueva": x_cueva}


## Vida de ambiente que no hace dano: un cardumen en el aire de la sala, cangrejitos en el suelo
## o medusitas. Se elige uno o dos por sala para que ninguna sala se sienta vacia.
static func _poner_fauna(m: MapaNivel, s: Rect2i, rng: RandomNumberGenerator, estilo: String, color_luz: Color) -> void:
	if s.size.x < 12:
		return
	var py: int = s.position.y + s.size.y
	var cx: int = s.position.x + s.size.x / 2
	var paleta: Dictionary = {"ruinas": Color(0.95, 0.8, 0.55), "abismo": Color(0.55, 0.8, 1.0),
		"algas": Color(0.6, 1.0, 0.7), "superficie": Color(0.85, 1.0, 1.0)}
	var c: Color = paleta.get(estilo, color_luz)
	var r: float = rng.randf()
	if r < 0.55:
		m.fauna(cx + rng.randi_range(-3, 3), s.position.y + maxi(3, s.size.y / 2 - 1), "peces", mini(s.size.x - 4, 14), c)
	elif r < 0.8:
		m.fauna(cx, s.position.y + maxi(3, s.size.y / 2), "medusas", mini(s.size.x - 4, 10), c.lerp(Color(1.0, 0.6, 0.9), 0.4))
	if not m.es_solido(cx, py - 1) and m.es_solido(cx, py) and rng.randf() < 0.6:
		m.fauna(cx, py - 1, "cangrejos", mini(s.size.x - 6, 10), Color(0.9, 0.45, 0.3))


## Cuarto secreto bajo el suelo de una sala: un tramo del suelo es en realidad una losa delgada
## (se atraviesa con S) tapada por roca falsa; debajo hay un pozo con losas para volver a subir
## y una camara con un cofre. Unas motas doradas delatan el sitio. false si no cabe.
static func _cuarto_secreto(m: MapaNivel, s: Rect2i, rng: RandomNumberGenerator, frag: int, objeto: String) -> bool:
	var py: int = s.position.y + s.size.y      # fila del suelo (solida)
	if s.size.x < 16 or py + 10 >= m.alto - 1:
		return false
	var sx: int = s.position.x + rng.randi_range(4, s.size.x - 14)
	var cx: int = sx - 2
	var cw: int = 13
	# Todo el bloque bajo el suelo debe ser roca (sin otras salas, pasillos ni fosos)
	for yy in range(py, py + 10):
		for xx in range(cx - 1, cx + cw + 1):
			if not m.es_solido(xx, yy):
				return false
	# El suelo encima del pozo debe estar libre (que se pueda pisar y no haya un pilar)
	for xx in range(sx, sx + 3):
		if m.es_solido(xx, py - 1) or m.es_solido(xx, py - 2):
			return false
	var roca: int = int(m.solidos[Vector2i(sx, py)])
	m.vaciar(sx, py, 3, 3)                     # pozo bajo el suelo
	m.vaciar(cx, py + 3, cw, 5)                # camara (de pie en la fila py+7)
	for r in [py, py + 2, py + 4, py + 6]:
		m.plataforma(sx, r, 3)
	m.rellenar(cx, py + 8, cw, 1, roca)
	m.cofre(cx + cw - 4, py + 7, frag, objeto)
	m.luz(cx + cw / 2, py + 4, Color(1.0, 0.85, 0.55), 0.9, 2.6)
	m.deco(cx + 2, py + 7, "cristal_grande")
	m.deco(cx + 7, py + 7, "hongo_gigante")
	m.secreto([Rect2i(sx, py + 1, 3, 2), Rect2i(cx, py + 3, cw, 6)], Vector2i(sx + 1, py))   # la losa del suelo se ve: es la pista
	return true


# ---------- Forma de las salas por zona ----------

static func _dimensiones(estilo: String, rng: RandomNumberGenerator, en_cueva: bool) -> Vector2i:
	match estilo:
		"ruinas":
			return Vector2i(rng.randi_range(20, 30), rng.randi_range(9, 12))
		"abismo":
			if en_cueva:
				return Vector2i(rng.randi_range(12, 20), rng.randi_range(7, 10))
			return Vector2i(rng.randi_range(16, 26), rng.randi_range(11, 15))
		"algas":
			return Vector2i(rng.randi_range(18, 28), rng.randi_range(10, 13))
		_:
			return Vector2i(rng.randi_range(20, 30), 10)


static func _cambio_piso(estilo: String, rng: RandomNumberGenerator) -> int:
	match estilo:
		"ruinas":
			return rng.randi_range(-4, 4)        # escalinatas suaves
		"algas":
			return rng.randi_range(-10, 8)
		"superficie":
			return rng.randi_range(-6, 6)        # colinas
		_:
			return rng.randi_range(-12, 10)


static func _pistas_tutorial(indice: int) -> Array[String]:
	match indice:
		0:
			return ["A / D: moverse     Espacio: saltar (mantenlo para saltar mas)     Clic derecho: dash",
				"Clic izquierdo: espada. W / S cambian la direccion del golpe.     Shift: magia oscura",
				"Golpe hacia abajo en el aire sobre un enemigo: rebotas (pogo) y recuperas el doble salto y el dash.",
				"Q: frasco de vida   R: frasco de esencia   F: usar objeto   Tab: cambiar objeto",
				"Descansa en los altares para guardar. Busca al mercader: se esconde en lugares altos."]
		1:
			return ["El Abismo: una cueva primero... luego, la oscuridad. Sigue los cristales."]
		2:
			return ["Bosque de Algas: los geiseres te lanzan hacia arriba. Mantener Espacio salta mas alto."]
		3:
			return ["La Superficie: la luz esta cerca."]
	return []


# ---------- Salas especiales ----------

## Sala donde empieza el nivel. En el nivel 0 es el gran salon del templo donde despierta el gusano
## (altar con escalones, columnas, alfombra, estandartes y ventanales); el cascaron de quien lo
## desperto espera en la entrada (lado derecho).
static func _sala_inicio(m: MapaNivel, s: Rect2i, indice: int, forma: int, color_luz: Color, estilo: String) -> void:
	var py: int = s.position.y + s.size.y
	var x0: int = s.position.x
	var roca: int = _tile_comun(m)
	m.rellenar(x0 + 1, py - 1, 4, 1, roca)
	m.spawn_jugador(x0 + 2, py - 2)
	for cx in range(x0 + 7, x0 + s.size.x - 3, 5):
		m.columna_fondo(cx, s.position.y + 1, py - 1)
	m.antorcha(x0 + 5, py - 3, color_luz, 0.9, 2.6)
	m.antorcha(x0 + s.size.x - 6, py - 3, color_luz, 0.9, 2.6)
	if estilo == "ruinas":
		m.deco(x0 + 6, py - 1, "alfombra", s.size.x - 10)
		for bx in range(x0 + 9, x0 + s.size.x - 4, 5):
			m.deco(bx, s.position.y, "bandera")
		m.deco(x0 + s.size.x / 2, s.position.y + 2, "ventanal")
		m.deco(x0 + 2, py - 2, "altar_templo")
		m.deco(x0 + s.size.x / 2 + 5, s.position.y, "candelabro")
	if forma >= 0:
		m.cascaron(x0 + s.size.x - 3, py - 1, forma)
	if indice == 0:
		m.pista(x0 + s.size.x - 7, py - 4, 6, 4, "E: poseer el cascaron.  Manten E: abandonarlo")
	elif indice == 2:
		m.pista(x0 + s.size.x - 7, py - 4, 6, 4, "Cascaron 2: doble salto (Espacio en el aire) y pegarse a las paredes (hacia el muro).")


## Santuario: sala pequena y tranquila (sin enemigos) con el altar en el centro, sobre un estrado,
## entre dos antorchas y columnas.
static func _santuario(m: MapaNivel, s: Rect2i, color_luz: Color, estilo: String) -> void:
	var py: int = s.position.y + s.size.y
	var cx: int = s.position.x + s.size.x / 2
	var roca: int = _tile_comun(m)
	m.rellenar(cx - 3, py - 1, 7, 1, roca)     # estrado
	m.altar(cx, py - 2)
	m.antorcha(cx - 4, py - 3, color_luz, 1.1, 3.0)
	m.antorcha(cx + 4, py - 3, color_luz, 1.1, 3.0)
	m.columna_fondo(cx - 6, s.position.y + 1, py - 1)
	m.columna_fondo(cx + 6, s.position.y + 1, py - 1)
	m.deco(cx, py - 2, "arco_santuario")
	if estilo == "ruinas":
		m.deco(cx - 5, py - 1, "alfombra", 11)
		m.deco(cx - 7, s.position.y, "bandera")
		m.deco(cx + 7, s.position.y, "bandera")


## Nicho del mercader: se abre ENCIMA de la sala (o, si no cabe, en una repisa alta dentro de
## ella) y se sube con plataformas. Recompensa por explorar: no esta en el camino principal.
static func _nicho_mercader(m: MapaNivel, s: Rect2i, color_luz: Color, estilo: String) -> void:
	var py: int = s.position.y + s.size.y
	var ax: int = s.position.x + s.size.x - 14
	var roca: int = _tile_comun(m)
	var suelo_nicho: int = s.position.y - 1      # fila de roca entre la sala y el nicho
	if suelo_nicho - 5 < 2 or estilo == "superficie":
		# No cabe encima: repisa alta de roca dentro de la sala
		suelo_nicho = py - 7
		m.rellenar(ax + 4, suelo_nicho, 9, 1, roca)
		m.plataforma(ax + 1, suelo_nicho, 3)
	else:
		m.vaciar(ax, suelo_nicho - 5, 12, 5)
		m.vaciar(ax + 1, suelo_nicho, 3, 1)
		m.plataforma(ax + 1, suelo_nicho, 3)    # entrada: se atraviesa desde abajo
	# Escalera de plataformas (cada 2 filas) desde el suelo de la sala hasta la entrada
	var r: int = suelo_nicho + 2
	var k: int = 0
	var ultimo: int = r
	while r <= py - 2:
		m.plataforma(ax + (1 if k % 2 == 0 else 4), r, 3)
		ultimo = r
		r += 2
		k += 1
	if ultimo == py - 3:
		m.rellenar(ax + (4 if (k - 1) % 2 == 0 else 1), py - 1, 3, 1, roca)   # escalon al lado
	m.mercader(ax + 9, suelo_nicho - 1)
	m.antorcha(ax + 6, suelo_nicho - 4, Color(1.0, 0.8, 0.45), 1.2, 2.8)
	m.deco(ax + 5, suelo_nicho - 1, "alfombra", 6)
	m.deco(ax + 11, suelo_nicho - 1, "fardos")
	m.deco(ax + 7, suelo_nicho - 5, "farolillos", 6)


# ---------- Arquitectura por zona ----------

static func _amueblar(m: MapaNivel, s: Rect2i, rng: RandomNumberGenerator, estilo: String, en_cueva: bool) -> void:
	var piso: int = s.position.y + s.size.y
	var roca: int = _tile_comun(m)
	match estilo:
		"ruinas":
			# Balcones a los lados y columnas de fondo cada 5
			if s.size.y >= 10:
				m.plataforma(s.position.x + 1, piso - 4, 3)
				m.plataforma(s.position.x + s.size.x - 4, piso - 4, 3)
			for cx in range(s.position.x + 3, s.position.x + s.size.x - 2, 5):
				m.columna_fondo(cx, s.position.y + 1, piso - 1)
			if s.size.x >= 24:
				var px: int = s.position.x + s.size.x / 2 - 2
				m.plataforma(px, piso - 3, 5)
		"abismo":
			if en_cueva:
				# Estalactitas (cuelgan del techo) y estalagmitas bajas (se saltan)
				for k in rng.randi_range(3, 6):
					var cx2: int = s.position.x + rng.randi_range(1, s.size.x - 2)
					var largo: int = rng.randi_range(1, mini(3, s.size.y - 5))
					m.rellenar(cx2, s.position.y, 1, largo, roca)
					m.deco(cx2, s.position.y + largo, "estalactita")
				_rocas_bajas(m, s, rng, "estalagmita")
			else:
				# Caverna alta con islas flotantes
				if s.size.y >= 11:
					var ix: int = s.position.x + rng.randi_range(3, maxi(4, s.size.x - 9))
					m.plataforma(ix, piso - 3, rng.randi_range(4, 6))
					m.plataforma(ix + rng.randi_range(3, 6), piso - 5, 4)
					m.plataforma(ix + rng.randi_range(-2, 2), piso - 7, 3)
				_rocas_bajas(m, s, rng, "cristales")
		"algas":
			_parkour(m, s, rng)
		"superficie":
			# Colinas: una loma de 1 bloque lejos de las entradas (no tapa el paso entre salas),
			# ruinas sueltas y una plataforma de madera
			if rng.randf() < 0.7:
				var px2: int = s.position.x + rng.randi_range(8, maxi(9, s.size.x - 8))
				m.plataforma(px2, piso - 3, 4)
				if rng.randf() < 0.5:
					m.plataforma(px2 + 3, piso - 5, 3)
			if s.size.x >= 16:
				var lw: int = rng.randi_range(3, 5)
				var lado: int = s.position.x + rng.randi_range(6, maxi(7, s.size.x - 6 - lw))
				if _libre_encima(m, lado, lw, piso):
					m.rellenar(lado, piso - 1, lw, 1, roca)
		_:
			_rocas_bajas(m, s, rng, "")


## Rocas de 1 bloque en el suelo (nunca debajo de una plataforma: dejaria un hueco de 1 bloque).
static func _rocas_bajas(m: MapaNivel, s: Rect2i, rng: RandomNumberGenerator, deco_tipo: String) -> void:
	var piso: int = s.position.y + s.size.y
	var roca: int = _tile_comun(m)
	for k in rng.randi_range(1, 3):
		var rx: int = s.position.x + rng.randi_range(5, maxi(6, s.size.x - 5))
		var rw: int = rng.randi_range(1, 2)
		if _libre_encima(m, rx, rw, piso):
			m.rellenar(rx, piso - 1, rw, 1, roca)
			if deco_tipo != "":
				m.deco(rx, piso - 2, deco_tipo)


static func _libre_encima(m: MapaNivel, x: int, w: int, piso: int) -> bool:
	for cx in range(x - 1, x + w + 1):
		for cy in range(piso - 6, piso - 1):
			if m.es_solido(cx, cy):
				return false
	return true


## Bosque de algas: fosos de 2 de ancho, pilares de 2, plataformas y un geiser que te lanza.
static func _parkour(m: MapaNivel, s: Rect2i, rng: RandomNumberGenerator) -> void:
	var piso: int = s.position.y + s.size.y
	var roca: int = _tile_comun(m)
	var x: int = s.position.x + 5
	var fin: int = s.position.x + s.size.x - 5
	while x < fin - 3:
		var r: float = rng.randf()
		if r < 0.35:
			# Foso (2 de ancho, 2 de hondo): se salta
			m.vaciar(x, piso, 2, 2)
			m.deco(x, piso + 1, "pasto_foso")
			x += 2 + rng.randi_range(3, 5)
		elif r < 0.6 and _libre_encima(m, x, 1, piso):
			# Pilar de coral de 2 de alto
			m.rellenar(x, piso - 2, 1, 2, T.CORAL)
			m.deco(x, piso - 3, "coral_grande")
			x += rng.randi_range(4, 6)
		elif r < 0.75:
			# Geiser: te lanza hacia arriba hasta las plataformas
			m.geiser(x, piso - 1)
			m.plataforma(x - 1, piso - 6, 3)
			x += rng.randi_range(5, 7)
		else:
			if _hueco_libre(m, x, piso - 3, 3):   # no pegarla a otra plataforma (hacia un muro doble)
				m.plataforma(x, piso - 3, 3)
			x += rng.randi_range(4, 6)
	if s.size.y >= 11:
		m.plataforma(s.position.x + s.size.x / 2 - 2, piso - 7, 4)


## Adornos especiales de cada zona (los dibuja DecoracionNivel).
static func _adornar(m: MapaNivel, s: Rect2i, estilo: String, rng: RandomNumberGenerator, x_cueva: int, con_suelo: bool) -> void:
	var piso: int = s.position.y + s.size.y
	match estilo:
		"ruinas":
			if con_suelo:
				m.deco(s.position.x + 2, piso - 1, "alfombra", s.size.x - 4)
			for bx in range(s.position.x + 5, s.position.x + s.size.x - 3, 5):
				if rng.randf() < 0.7:
					m.deco(bx, s.position.y, "bandera")
			if s.size.y >= 10:
				m.deco(s.position.x + s.size.x / 2, s.position.y + 2, "ventanal")
			m.deco(s.position.x + rng.randi_range(4, s.size.x - 4), s.position.y, "candelabro")
		"abismo":
			if s.position.x < x_cueva:
				for k in 3:
					m.deco(s.position.x + rng.randi_range(2, s.size.x - 2), s.position.y, "estalactita")
			else:
				m.deco(s.position.x + rng.randi_range(2, s.size.x - 2), piso - 1, "cristal_grande")
				m.deco(s.position.x + rng.randi_range(2, s.size.x - 2), piso - 1, "hongo_gigante")
		"algas":
			for k in 3:
				m.deco(s.position.x + rng.randi_range(1, s.size.x - 1), piso - 1, "alga_gigante")
			m.deco(s.position.x + rng.randi_range(2, s.size.x - 2), piso - 1, "anemona")
			m.deco(s.position.x + rng.randi_range(2, s.size.x - 2), piso - 1, "coral_grande")
		"superficie":
			m.deco(s.position.x + rng.randi_range(3, s.size.x - 3), piso - 1, ["naufragio", "palmera", "ruina_arco"][rng.randi_range(0, 2)])
			m.deco(s.position.x + rng.randi_range(2, s.size.x - 2), piso - 1, "palmera")


# ---------- Utilidades ----------

static func _tile_comun(m: MapaNivel) -> int:
	var cuenta: Dictionary = {}
	for c in m.solidos.keys():
		var t: int = int(m.solidos[c])
		cuenta[t] = int(cuenta.get(t, 0)) + 1
	var mejor: int = T.PIEDRA
	var maxv: int = -1
	for t in cuenta.keys():
		if int(cuenta[t]) > maxv and int(t) != T.PLATAFORMA:
			maxv = int(cuenta[t])
			mejor = int(t)
	return mejor


## Copia una entidad desplazando todas sus coordenadas de celda.
static func _trasladar(e: Dictionary, dx: int) -> Dictionary:
	var e2: Dictionary = e.duplicate(true)
	if e2.has("x"):
		e2["x"] = int(e2["x"]) + dx
	if e2.has("oleadas"):
		var oleadas: Array = []
		for ola in e2["oleadas"]:
			var nueva: Array = []
			for en in ola:
				var a: Array = (en as Array).duplicate()
				a[1] = int(a[1]) + dx
				nueva.append(a)
			oleadas.append(nueva)
		e2["oleadas"] = oleadas
	if e2.has("barreras"):
		var bs: Array[Rect2i] = []
		for b in e2["barreras"]:
			var r: Rect2i = b
			bs.append(Rect2i(r.position + Vector2i(dx, 0), r.size))
		e2["barreras"] = bs
	if e2.has("recompensa"):
		var rs: Array[Dictionary] = []
		for r2 in e2["recompensa"]:
			rs.append(_trasladar(r2, dx))
		e2["recompensa"] = rs
	return e2


## true si no hay nada solido justo encima, en o debajo de la franja (x..x+largo-1, y): evita dos
## plataformas pegadas en filas vecinas, que forman un "muro" que no se puede cruzar por abajo.
static func _hueco_libre(m: MapaNivel, x: int, y: int, largo: int) -> bool:
	for xx in range(x - 1, x + largo + 1):
		for yy in [y - 1, y + 1]:
			var c: Vector2i = Vector2i(xx, yy)
			if m.solidos.has(c) and int(m.solidos[c]) == T.PLATAFORMA:
				return false
	return true


## Une dos salas: abre un pasillo entre ellas y, si hay desnivel, pone plataformas cada 2 bloques.
static func _conectar(m: MapaNivel, a: Rect2i, b: Rect2i, _rng: RandomNumberGenerator) -> void:
	var piso_a: int = a.position.y + a.size.y
	var piso_b: int = b.position.y + b.size.y
	var x0: int = a.position.x + a.size.x - 3
	var x1: int = b.position.x + 3
	var alto_piso: int = mini(piso_a, piso_b)
	var bajo_piso: int = maxi(piso_a, piso_b)
	m.vaciar(x0, alto_piso - 4, x1 - x0, bajo_piso - (alto_piso - 4))
	m.rellenar(x0, bajo_piso, x1 - x0, 1, _tile_comun(m))
	if bajo_piso - alto_piso <= 1:
		return
	var sube_derecha: bool = piso_b < piso_a
	var cerca: int = (x1 - 3) if sube_derecha else x0
	var lejos: int = (x1 - 6) if sube_derecha else (x0 + 3)
	var r: int = alto_piso + 2
	var k: int = 0
	while r < bajo_piso:
		var px: int = cerca if k % 2 == 0 else lejos
		if _hueco_libre(m, px, r, 3):
			m.plataforma(px, r, 3)
		r += 2
		k += 1


## Templo: escalinata de piedra (escalones de 1) entre dos salones; si el desnivel es mayor que el
## pasillo, se usan plataformas como en las demas zonas.
static func _conectar_escalinata(m: MapaNivel, a: Rect2i, b: Rect2i, rng: RandomNumberGenerator) -> void:
	var piso_a: int = a.position.y + a.size.y
	var piso_b: int = b.position.y + b.size.y
	var x0: int = a.position.x + a.size.x - 3
	var x1: int = b.position.x + 3
	var dif: int = absi(piso_a - piso_b)
	var largo: int = x1 - x0
	if dif <= 1 or dif > largo - 2:
		_conectar(m, a, b, rng)
		return
	var alto_piso: int = mini(piso_a, piso_b)
	var bajo_piso: int = maxi(piso_a, piso_b)
	m.vaciar(x0, alto_piso - 4, largo, bajo_piso - (alto_piso - 4))
	var roca: int = _tile_comun(m)
	m.rellenar(x0, bajo_piso, largo, 1, roca)
	var sube_derecha: bool = piso_b < piso_a
	for j in largo:
		var col: int = x0 + j if sube_derecha else x1 - 1 - j
		var h: int = mini(dif, int(ceil(float(j + 1) * float(dif) / float(largo - 1))))
		if h > 0:
			m.rellenar(col, bajo_piso - h, 1, h, roca)



## Reparte los enemigos de una sala como un "encuentro" pensado, no al azar:
##  - cuantos mas avanzas en el nivel, mas enemigos (1-2 al principio, hasta 4 al final),
##  - se van turnando todos los tipos de la zona (asi aparecen todos),
##  - los voladores quedan a media altura, los tiradores en lo alto de una plataforma (o al fondo
##    de la sala) y los de suelo repartidos a lo ancho, nunca pegados a la entrada.
static func _poblar_sala(m: MapaNivel, s: Rect2i, rng: RandomNumberGenerator, pool: Array[String], progreso: float, indice_sala: int) -> void:
	var py: int = s.position.y + s.size.y
	var n: int = clampi(1 + int(round(progreso * 2.5)) + rng.randi_range(0, 1), 1, 4)
	if s.size.x < 14:
		n = mini(n, 2)
	var plataformas: Array[Vector2i] = []
	for y in range(s.position.y + 1, py - 2):
		for x in range(s.position.x + 2, s.position.x + s.size.x - 2):
			var c: Vector2i = Vector2i(x, y)
			if m.solidos.has(c) and int(m.solidos[c]) == T.PLATAFORMA and not m.es_solido(x, y - 1) and not m.es_solido(x, y - 2):
				plataformas.append(Vector2i(x, y - 1))
	var usados: Array[int] = []
	for k in n:
		var id: String = pool[(indice_sala * 2 + k) % pool.size()]
		var comp: int = int(CatalogoEnemigos.datos(id)["comp"])
		var ex: int = s.position.x + 5 + int(float(k + 1) / float(n + 1) * float(maxi(1, s.size.x - 8)))
		ex += rng.randi_range(-1, 1)
		var ey: int = py - 1
		if comp == CatalogoEnemigos.Comp.FLOTANTE:
			ey = py - 1 - rng.randi_range(3, maxi(3, mini(6, s.size.y - 3)))
		elif comp == CatalogoEnemigos.Comp.TIRADOR and not plataformas.is_empty():
			var p: Vector2i = plataformas[rng.randi_range(0, plataformas.size() - 1)]
			ex = p.x
			ey = p.y
		elif comp == CatalogoEnemigos.Comp.TIRADOR:
			ex = s.position.x + s.size.x - 3
		while ey > s.position.y and m.es_solido(ex, ey):
			ey -= 1
		if usados.has(ex):
			ex += 2
		usados.append(ex)
		m.enemigo(ex, ey, id)
