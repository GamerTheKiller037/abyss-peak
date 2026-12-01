# mapa_nivel.gd
# Cuadricula logica de un nivel: bloques solidos, decoracion y entidades (jugador, enemigos, objetos).
# Las coordenadas son en CELDAS de 16 px. (0,0) es la esquina superior izquierda; Y crece hacia abajo.
class_name MapaNivel
extends RefCounted

const T = GeneradorTiles.T

var ancho: int
var alto: int
var solidos: Dictionary = {}  # Vector2i -> int (indice de bloque)
var fondo: Dictionary = {}    # decoracion detras del terreno
var frente: Dictionary = {}   # decoracion delante del jugador
var entidades: Array[Dictionary] = []
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(w: int, h: int, semilla: int = 1) -> void:
	ancho = w
	alto = h
	rng.seed = semilla


# ---------- Terreno ----------

func rellenar(x: int, y: int, w: int, h: int, tile: int) -> void:
	for j in range(h):
		for i in range(w):
			poner(x + i, y + j, tile)


func vaciar(x: int, y: int, w: int, h: int) -> void:
	for j in range(h):
		for i in range(w):
			solidos.erase(Vector2i(x + i, y + j))


func poner(x: int, y: int, tile: int) -> void:
	if x < 0 or y < 0 or x >= ancho or y >= alto:
		return
	solidos[Vector2i(x, y)] = tile


func es_solido(x: int, y: int) -> bool:
	return solidos.has(Vector2i(x, y))


func borde(tile: int, grosor: int = 2) -> void:
	rellenar(0, 0, ancho, grosor, tile)
	rellenar(0, alto - grosor, ancho, grosor, tile)
	rellenar(0, 0, grosor, alto, tile)
	rellenar(ancho - grosor, 0, grosor, alto, tile)


## Cambia al azar una fraccion de los bloques "base" por otro tipo (da variedad).
func mezclar(base: int, otro: int, prob: float) -> void:
	for celda in solidos.keys():
		if solidos[celda] == base and rng.randf() < prob:
			solidos[celda] = otro


func plataforma(x: int, y: int, largo: int, tile: int = T.PLATAFORMA) -> void:
	for i in range(largo):
		poner(x + i, y, tile)


## Sube en zigzag desde y_ini hasta y_fin con plataformas delgadas (se atraviesan desde abajo).
## Garantia: el salto vertical es de 'paso' celdas y el hueco horizontal <= 2 celdas, asi que
## cualquier forma con salto normal (2.8 celdas) puede subir si paso <= 2.
func escalera_zigzag(x0: int, x1: int, y_ini: int, y_fin: int, paso: int, largo: int) -> Array[Vector2i]:
	var res: Array[Vector2i] = []
	var y: int = y_ini - paso
	var x: int = x0
	var dir: int = 1
	var max_x: int = x1 - largo + 1
	while y >= y_fin:
		plataforma(x, y, largo)
		res.append(Vector2i(x, y))
		var sig: int = x + dir * (largo + rng.randi_range(0, 2))
		if sig > max_x or sig < x0:
			dir = -dir
			sig = clampi(x + dir * (largo + rng.randi_range(0, 2)), x0, max_x)
		x = sig
		y -= paso
	return res


## Plataformas a la misma altura (hueco maximo de 2 celdas) desde x_desde (borde izquierdo de la
## ultima plataforma) hasta x_hasta; la ultima plataforma queda exactamente en x_hasta.
func puente(x_desde: int, x_hasta: int, y: int, largo: int) -> void:
	var dir: int = 1 if x_hasta > x_desde else -1
	var cur: int = x_desde
	while true:
		var sig: int = cur + dir * (largo + 2)
		if (dir > 0 and sig >= x_hasta) or (dir < 0 and sig <= x_hasta):
			break
		plataforma(sig, y, largo)
		cur = sig
	plataforma(x_hasta, y, largo)


# ---------- Decoracion ----------

func columna_fondo(x: int, y0: int, y1: int) -> void:
	for y in range(y0, y1 + 1):
		if not es_solido(x, y):
			fondo[Vector2i(x, y)] = T.COLUMNA


## Cubre una abertura con bloques falsos: parece pared, pero se puede atravesar (secreto).
func pared_falsa(x: int, y: int, w: int, h: int) -> void:
	for j in range(h):
		for i in range(w):
			frente[Vector2i(x + i, y + j)] = T.FALSA


# ---------- Entidades ----------

func _ent(tipo: String, x: int, y: int, extra: Dictionary = {}) -> void:
	var e: Dictionary = {"t": tipo, "x": x, "y": y}
	e.merge(extra)
	entidades.append(e)


func spawn_jugador(x: int, y: int) -> void:
	_ent("jugador", x, y)


func cascaron(x: int, y: int, forma: int) -> void:
	_ent("cascaron", x, y, {"forma": forma})


func consumible(x: int, y: int, esencia: bool) -> void:
	_ent("consumible", x, y, {"esencia": esencia})


## Objeto rapido tirado en el suelo (va al inventario): cuchillo_coral, bomba_tinta, alga_curativa, perla_aliento.
func objeto(x: int, y: int, id: String) -> void:
	_ent("objeto", x, y, {"id": id})


func enemigo(x: int, y: int, id: String) -> void:
	_ent("enemigo", x, y, {"id": id})


func jefe(x: int, y: int, id: String) -> void:
	_ent("jefe", x, y, {"id": id})


func antorcha(x: int, y: int, color: Color, energia: float = 1.0, escala: float = 3.0) -> void:
	_ent("antorcha", x, y, {"color": color, "energia": energia, "escala": escala})


func luz(x: int, y: int, color: Color, energia: float = 1.0, escala: float = 3.0) -> void:
	_ent("luz", x, y, {"color": color, "energia": energia, "escala": escala})


## Punto de descanso (altar / geiser): cura, guarda y reaparecen los enemigos comunes.
func altar(x: int, y: int) -> void:
	_ent("altar", x, y)


func portal(x: int, y: int) -> void:
	_ent("portal", x, y)


func pista(x: int, y: int, w: int, h: int, texto: String) -> void:
	_ent("pista", x, y, {"w": w, "h": h, "texto": texto})


func corriente(x: int, y: int, w: int, h: int, fuerza: float = 1100.0) -> void:
	_ent("corriente", x, y, {"w": w, "h": h, "fuerza": fuerza})


## oleadas: Array de oleadas; cada oleada es un Array de [id, x, y].
## barreras: Array[Rect2i] (celdas) que se cierran durante el combate.
## recompensa: Array[Dictionary] de entidades que aparecen al terminar.
func arena(x: int, y: int, w: int, h: int, oleadas: Array, barreras: Array[Rect2i], recompensa: Array[Dictionary] = []) -> void:
	_ent("arena", x, y, {"w": w, "h": h, "oleadas": oleadas, "barreras": barreras, "recompensa": recompensa})


## Mercader del nivel (vende frascos y objetos por fragmentos de luz).
func mercader(x: int, y: int) -> void:
	_ent("mercader", x, y)


## Puerta de niebla de la sala del jefe (rectangulo de celdas). dir = hacia donde queda el
## INTERIOR de la sala (p. ej. Vector2i(-1, 0) si la sala esta a la izquierda).
func niebla(x: int, y: int, w: int, h: int, dir: Vector2i) -> void:
	_ent("niebla", x, y, {"w": w, "h": h, "dir": dir})


## Adorno especial dibujado por DecoracionNivel (bandera, alfombra, ventanal, estalactita...).
## ancho: en celdas (para alfombras y similares).
func deco(x: int, y: int, tipo: String, ancho: int = 1) -> void:
	_ent("deco", x, y, {"tipo": tipo, "ancho": ancho})


## Geiser: chorro que te lanza hacia arriba (Bosque de Algas).
func geiser(x: int, y: int) -> void:
	_ent("geiser", x, y)


## Cuarto secreto: rectangulos (celdas) tapados por una "roca" falsa hasta que entras en alguno.
## destello: celda donde brillan unas motas que delatan la entrada.
func secreto(rects: Array[Rect2i], destello: Vector2i) -> void:
	var lista: Array = []
	for r in rects:
		lista.append([r.position.x, r.position.y, r.size.x, r.size.y])
	_ent("secreto", destello.x, destello.y, {"rects": lista})


## Cofre (almeja) con fragmentos de luz y, opcionalmente, un objeto.
func cofre(x: int, y: int, fragmentos: int, objeto_id: String = "") -> void:
	_ent("cofre", x, y, {"frag": fragmentos, "obj": objeto_id})


## Fauna inofensiva de ambiente ("peces", "cangrejos" o "medusas"); x,y = centro, ancho en celdas.
func fauna(x: int, y: int, tipo: String, ancho: int, color: Color) -> void:
	_ent("fauna", x, y, {"tipo": tipo, "ancho": ancho, "color": color})
