# generador_tramos.gd
# Hace cada nivel 3 VECES MAS LARGO (pedido del 1-dic) sin tocar el diseno original:
#  1. El mapa disenado a mano se desplaza a la derecha.
#  2. A su izquierda se generan 2 tramos nuevos (cada uno del ancho del nivel original) con
#     salas encadenadas, subidas con plataformas cada 2 bloques, enemigos de la zona, antorchas,
#     un altar con el MERCADER al empezar el segundo tramo y la arena del MINIJEFE hacia el
#     centro del nivel (lejos del jefe).
#  3. El ultimo tramo desemboca, por un tunel, en la camara de inicio original.
# Reglas de lore (peticion del 1-dic): UN solo cascaron por nivel (en la sala de inicio), los
# enemigos no sueltan frascos y en el mapa quedan como mucho 1 frasco de vida y 1 de esencia.
# El jugador empieza en el primer tramo. Todo es determinista (misma semilla = mismo mapa).
class_name GeneradorTramos
extends RefCounted

const T = GeneradorTiles.T
const NUM_TRAMOS: int = 2


## Devuelve un MapaNivel nuevo, 3 veces mas ancho. "dx" (celdas) queda en el diccionario de salida.
## forma_unica: el unico cascaron del nivel (-1 = el primero del diseno original).
## minijefe: id del minijefe que va en la arena del centro ("" = ninguno).
static func extender(orig: MapaNivel, semilla: int, estilo: String, indice: int, color_luz: Color,
		forma_unica: int = -1, minijefe: String = "") -> Dictionary:
	var w0: int = orig.ancho
	var dx: int = w0 * NUM_TRAMOS
	var m: MapaNivel = MapaNivel.new(w0 + dx, orig.alto, semilla + 101)
	var roca: int = _tile_comun(orig)
	m.rellenar(0, 0, dx, orig.alto, roca)
	# Copia desplazada del nivel original
	for c in orig.solidos.keys():
		m.solidos[c + Vector2i(dx, 0)] = orig.solidos[c]
	for c in orig.fondo.keys():
		m.fondo[c + Vector2i(dx, 0)] = orig.fondo[c]
	for c in orig.frente.keys():
		m.frente[c + Vector2i(dx, 0)] = orig.frente[c]
	var spawn: Vector2i = Vector2i(5, orig.alto - 3)
	var forma_inicio: int = -1   # el cascaron que el nivel original ofrecia al empezar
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
			# Un solo cascaron por nivel: los del diseno original se quitan (se pone uno al inicio)
			if forma_inicio < 0:
				forma_inicio = int(e2["forma"])
			continue
		if tipo == "objeto":
			continue
		if tipo == "consumible":
			# Escasez: como mucho 1 frasco de vida y 1 de esencia en todo el mapa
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
					continue   # el minijefe se muda a la arena del centro del nivel
			elif not pool.has(id):
				pool.append(id)
		if tipo == "arena":
			# Las recompensas de las arenas tampoco dan cascarones
			var rec: Array[Dictionary] = []
			for r in e2["recompensa"]:
				if String((r as Dictionary)["t"]) != "cascaron":
					rec.append(r)
			e2["recompensa"] = rec
		m.entidades.append(e2)
	if forma_unica >= 0:
		forma_inicio = forma_unica
	if pool.is_empty():
		pool = ["gusano_abisal"]

	# Tunel desde el borde izquierdo del nivel original hasta su camara de inicio
	var piso_salida: int = spawn.y + 1
	var x_tunel: int = dx - 3
	var x_fin: int = spawn.x
	m.vaciar(x_tunel, piso_salida - 4, x_fin - x_tunel, 4)
	m.rellenar(x_tunel, piso_salida, x_fin - x_tunel, 1, roca)

	# Genera las salas de los tramos (de izquierda a derecha)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = semilla * 31 + 7
	var salas: Array[Rect2i] = []   # posicion = esquina superior izquierda del hueco; y+h = piso
	var x: int = 3
	var piso: int = clampi(orig.alto - 6 - rng.randi_range(0, orig.alto / 3), 14, orig.alto - 3)
	var centro: int = int(w0 * 1.5)        # el minijefe va hacia el centro del nivel completo
	var i_centro: int = -1
	while x < x_tunel - 16:
		var w: int = mini(rng.randi_range(13, 22), x_tunel - 6 - x)
		var h: int = rng.randi_range(7, 11)
		if salas.is_empty():
			w = 22   # sala de inicio amplia (en el nivel 0 es el templo donde despiertas)
			h = 10
		elif i_centro < 0 and minijefe != "" and x + 30 >= centro and x + 30 < x_tunel - 6:
			# Arena del minijefe: sala grande y alta
			i_centro = salas.size()
			w = 30
			h = 12
		salas.append(Rect2i(x, piso - h, w, h))
		m.vaciar(x, piso - h, w, h)
		x += w + rng.randi_range(3, 5)
		var cambio: int = rng.randi_range(-12, 10)
		var siguiente: int = clampi(piso + cambio, 14, orig.alto - 3)
		# En el ultimo tercio el camino se va acercando a la altura de la salida
		if x > x_tunel * 0.7:
			siguiente = int(lerpf(siguiente, piso_salida, 0.6))
		piso = siguiente
	# Ultima "sala": el tunel hacia el nivel original (se conecta igual que las demas)
	var n_salas: int = salas.size()
	salas.append(Rect2i(x_tunel, piso_salida - 4, 3, 4))
	# Conexiones entre salas consecutivas (con plataformas en ambos sentidos)
	for i in range(salas.size() - 1):
		_conectar(m, salas[i], salas[i + 1], rng)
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
	# Interior de cada sala y contenido
	var altar_puesto: bool = false
	for i in n_salas:
		var s: Rect2i = salas[i]
		var py: int = s.position.y + s.size.y   # fila del piso
		if i != 0 and i != i_centro:
			_amueblar(m, s, rng)
		m.antorcha(s.position.x + s.size.x / 2, s.position.y + 2, color_luz, 1.0, 3.2)
		if i == 0:
			_sala_inicio(m, s, indice, forma_inicio, color_luz)
			continue
		if i == i_centro:
			# Arena del minijefe: sin obstaculos, dos antorchas mas y el minijefe en el centro
			m.antorcha(s.position.x + 3, s.position.y + 3, color_luz, 1.2, 3.5)
			m.antorcha(s.position.x + s.size.x - 4, s.position.y + 3, color_luz, 1.2, 3.5)
			m.enemigo(s.position.x + s.size.x / 2, py - 1, minijefe)
			continue
		if not altar_puesto and s.position.x >= w0 * 0.85:
			m.altar(s.position.x + 3, py - 1)
			m.mercader(s.position.x + s.size.x - 4, py - 1)   # el mercader, junto al altar
			altar_puesto = true
			continue
		# Enemigos de la zona (1 a 3 por sala, lejos de la entrada)
		var n: int = rng.randi_range(1, 3)
		for k in n:
			var ex: int = s.position.x + rng.randi_range(4, maxi(5, s.size.x - 2))
			m.enemigo(ex, py - 1, pool[rng.randi_range(0, pool.size() - 1)])
	return {"mapa": m, "dx": dx}


## Sala donde empieza el nivel. En el nivel 0 es el templo donde despierta el gusano: un altar de
## piedra con escalones a la izquierda y, en la entrada (lado derecho), el cascaron de quien lo
## desperto. En los demas niveles el cascaron tambien espera en la sala de inicio.
static func _sala_inicio(m: MapaNivel, s: Rect2i, indice: int, forma: int, color_luz: Color) -> void:
	var py: int = s.position.y + s.size.y
	var x0: int = s.position.x
	var roca: int = _tile_comun(m)
	# Altar (pedestal de 1 bloque con escalon) donde aparece el jugador
	m.rellenar(x0 + 1, py - 1, 4, 1, roca)
	m.spawn_jugador(x0 + 2, py - 2)
	# Columnas del templo al fondo
	for cx in [x0 + 7, x0 + 12, x0 + 17]:
		m.columna_fondo(cx, s.position.y + 1, py - 1)
	m.antorcha(x0 + 5, py - 3, color_luz, 0.9, 2.6)
	if forma >= 0:
		m.cascaron(x0 + s.size.x - 3, py - 1, forma)   # en la entrada de la sala
	if indice == 0:
		m.pista(x0 + 6, py - 4, 8, 4, "Q: frasco de vida   R: frasco de esencia   F: usar objeto   Tab: cambiar objeto")
		m.pista(x0 + s.size.x - 7, py - 4, 6, 4, "E: poseer el cascaron.  Manten E: abandonarlo")
	elif indice == 2:
		m.pista(x0 + s.size.x - 7, py - 4, 6, 4, "Cascaron 2: doble salto (Espacio en el aire) y pegarse a las paredes (hacia el muro).")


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


## Une dos salas: abre un pasillo entre ellas y, si hay desnivel, pone plataformas cada 2 bloques.
static func _conectar(m: MapaNivel, a: Rect2i, b: Rect2i, rng: RandomNumberGenerator) -> void:
	var piso_a: int = a.position.y + a.size.y
	var piso_b: int = b.position.y + b.size.y
	var x0: int = a.position.x + a.size.x - 3
	var x1: int = b.position.x + 3
	var alto_piso: int = mini(piso_a, piso_b)   # el piso mas alto (y menor)
	var bajo_piso: int = maxi(piso_a, piso_b)
	# Hueco del pasillo: desde 4 bloques sobre el piso mas alto hasta el piso mas bajo
	m.vaciar(x0, alto_piso - 4, x1 - x0, bajo_piso - (alto_piso - 4))
	m.rellenar(x0, bajo_piso, x1 - x0, 1, _tile_comun(m))
	if bajo_piso - alto_piso <= 1:
		return
	# Plataformas de ida y vuelta, cada 2 filas, alternando entre dos columnas pegadas.
	# La de arriba queda junto al borde del piso alto: desde ella se sube con un salto de 2.
	var sube_derecha: bool = piso_b < piso_a
	var cerca: int = (x1 - 3) if sube_derecha else x0
	var lejos: int = (x1 - 6) if sube_derecha else (x0 + 3)
	var r: int = alto_piso + 2
	var k: int = 0
	while r < bajo_piso:
		m.plataforma(cerca if k % 2 == 0 else lejos, r, 3)
		r += 2
		k += 1


## Pequenas variaciones dentro de una sala: repisas, rocas y plataformas flotantes.
static func _amueblar(m: MapaNivel, s: Rect2i, rng: RandomNumberGenerator) -> void:
	var piso: int = s.position.y + s.size.y
	var roca: int = _tile_comun(m)
	# Plataforma flotante a 2-3 bloques del piso (alcanzable) en salas anchas
	if s.size.x >= 15 and s.size.y >= 8:
		var px: int = s.position.x + rng.randi_range(4, s.size.x - 8)
		m.plataforma(px, piso - 3, rng.randi_range(3, 5))
		if rng.randf() < 0.5:
			m.plataforma(px + rng.randi_range(3, 5), piso - 5, 3)
	# Rocas bajas de 1 bloque (se saltan con cualquier forma)
	for k in rng.randi_range(0, 2):
		var rx: int = s.position.x + rng.randi_range(5, maxi(6, s.size.x - 4))
		var rw: int = rng.randi_range(1, 2)
		# Nunca debajo de una plataforma: dejaria un hueco de 1 bloque por el que no se pasa
		var libre: bool = true
		for cx in range(rx - 1, rx + rw + 1):
			for cy in range(piso - 6, piso - 1):
				if m.es_solido(cx, cy):
					libre = false
		if libre:
			m.rellenar(rx, piso - 1, rw, 1, roca)
	# Columnas que cuelgan del techo (no bloquean el paso)
	if s.size.y >= 9 and rng.randf() < 0.5:
		var cx: int = s.position.x + rng.randi_range(3, s.size.x - 3)
		m.rellenar(cx, s.position.y, 2, rng.randi_range(1, 3), roca)
