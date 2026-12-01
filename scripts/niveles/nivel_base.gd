# nivel_base.gd
# Clase base de los 4 niveles. Cada nivel solo define _configurar() y _disenar(mapa); aqui se
# construyen por codigo los TileMapLayer (con colisiones y capas), la decoracion con profundidad
# (fondo lejano con parallax, fondo, terreno, frente), luces, enemigos, objetos, HUD y el shader ASCII.
class_name NivelBase
extends Node2D

const T = GeneradorTiles.T
const TAM: int = 16
const FACTOR_LUZ: float = 1.6 # las texturas son claras: la oscuridad la pone el CanvasModulate

const PERSONAJE: PackedScene = preload("res://escenas/personajes/personaje_worm/personaje.tscn")
const PICKUP: PackedScene = preload("res://escenas/objetos/cascaron_pickup/cascaron_pickup.tscn")
const POCION_VIDA: PackedScene = preload("res://escenas/objetos/consumible_vida/consumible_vida.tscn")
const POCION_ESENCIA: PackedScene = preload("res://escenas/objetos/consumible_esencia/consumible_esencia.tscn")
const ASCII: PackedScene = preload("res://escenas/efectos/ascii_post.tscn")
const SHADER_ALGAS: Shader = preload("res://shaders/algas_vaiven.gdshader")
const BURBUJAS: PackedScene = preload("res://escenas/efectos/burbujas_ambiente.tscn")
const HUD: PackedScene = preload("res://escenas/ui/hud_ascii.tscn")

const RUTAS_NIVELES: Array[String] = [
	"res://escenas/niveles/nivel_00_tutorial.tscn",
	"res://escenas/niveles/nivel_01_abismo.tscn",
	"res://escenas/niveles/nivel_02_algas.tscn",
	"res://escenas/niveles/nivel_03_superficie.tscn",
]

# --- Configuracion (la rellena cada nivel en _configurar) ---
var nombre_nivel: String = "Nivel"
var indice_nivel: int = 0
var ancho: int = 64
var alto: int = 48
var paleta: Dictionary = {}
var color_oscuridad: Color = Color(0.4, 0.4, 0.5)
var tinte_ascii: Color = Color.WHITE
var semilla: int = 1
var estilo_fondo: String = "ruinas" # ruinas | abismo | algas | superficie
var con_burbujas: bool = false
## Si es true, el nivel se alarga x3 con tramos generados (ver GeneradorTramos).
var extender_nivel: bool = true
## Celdas que se desplazo el diseno original hacia la derecha (0 si no se extendio).
var desplazamiento_x: int = 0
## Color de las antorchas de los tramos generados.
var color_antorchas: Color = Color(1.0, 0.7, 0.35)
## El UNICO cascaron del nivel (lore): espera en la sala de inicio. -1 = el del diseno original.
var forma_cascaron_nivel: int = -1
## Minijefe del nivel: se muda a una arena hacia el centro del nivel, lejos del jefe.
var minijefe_nivel: String = ""
## Zona de CUEVA al principio del nivel (solo El Abismo): otra paleta de bloques (tonos cafe) y,
## mientras el jugador esta en ella, la oscuridad y el tinte ASCII cambian a tonos calidos.
var paleta_cueva: Dictionary = {}
var oscuridad_cueva: Color = Color(0.3, 0.22, 0.16)
var tinte_cueva: Color = Color(1.15, 0.95, 0.75)
var x_cueva: int = -1
var _modulo: CanvasModulate
var _ascii: AsciiPost
var _k_cueva: float = -1.0

var mapa: MapaNivel
var tileset: TileSet
var jugador: PersonajeWorm
var camara: Camera2D
var portal_nodo: PortalNivel
var tiene_jefe: bool = false

var _luces: Array[Dictionary] = []
var _enemigos_comunes: Array[Dictionary] = [] # para reaparecerlos al descansar en un altar
var _menu_pausa: MenuPausa
var _t: float = 0.0
var _punto_inicio: Vector2 = Vector2.ZERO
var _etiqueta: Label
var _jefe: EnemigoMarino = null
var _pie_jefe: Vector2 = Vector2.ZERO
var _tween_texto: Tween


# ---------- Para sobrescribir ----------

func _configurar() -> void:
	pass


func _disenar(_m: MapaNivel) -> void:
	pass


# ---------- Construccion ----------

func _ready() -> void:
	_configurar()
	mapa = MapaNivel.new(ancho, alto, semilla)
	_disenar(mapa)
	if extender_nivel:
		# Peticion 1-dic: niveles 3 veces mas largos (2 tramos nuevos antes del diseno original)
		var r: Dictionary = GeneradorTramos.extender(mapa, semilla, estilo_fondo, indice_nivel, color_antorchas,
				forma_cascaron_nivel, minijefe_nivel)
		mapa = r["mapa"]
		desplazamiento_x = int(r["dx"])
		if not paleta_cueva.is_empty():
			x_cueva = int(r.get("x_cueva", -1))
		ancho = mapa.ancho
	_decorar()
	_construir_geometria()
	_crear_capa_texto()
	for e in mapa.entidades:
		if String(e["t"]) == "jefe":
			tiene_jefe = true
	for e in mapa.entidades:
		_crear_entidad(e)
	_crear_ambiente()
	_aplicar_punto_control()
	_crear_remanente()
	if indice_nivel == 0 and not SaveGame.intro_vista and jugador != null:
		# Partida nueva: cinematica del despertar (el mensaje del nivel sale al terminar)
		var cine: CinematicaInicio = CinematicaInicio.new()
		cine.nivel = self
		add_child(cine)
	else:
		_mostrar_mensaje("NIVEL %d  -  %s" % [indice_nivel, nombre_nivel], 3.5)


func _decorar() -> void:
	var rng: RandomNumberGenerator = mapa.rng
	for y in range(alto):
		for x in range(ancho):
			var c: Vector2i = Vector2i(x, y)
			if mapa.solidos.has(c) or mapa.fondo.has(c):
				continue
			match estilo_fondo:
				"ruinas":
					mapa.fondo[c] = T.FONDO_LADRILLO if rng.randf() < 0.88 else T.FONDO_PIEDRA
				"abismo":
					if rng.randf() < 0.82:
						mapa.fondo[c] = T.FONDO_PIEDRA
				"algas":
					if rng.randf() < 0.06:
						mapa.fondo[c] = T.FONDO_PIEDRA

	if estilo_fondo == "algas":
		for x in range(4, ancho - 4, 5):
			var y0: int = alto - 1
			while y0 > 0 and mapa.solidos.has(Vector2i(x, y0)):
				y0 -= 1
			var h: int = rng.randi_range(10, 26)
			for k in range(h):
				var c2: Vector2i = Vector2i(x, y0 - k)
				if not mapa.solidos.has(c2):
					mapa.fondo[c2] = T.ALGA_LARGA
	elif estilo_fondo == "superficie":
		for x in range(6, ancho - 6, 9):
			for y in range(alto):
				var c3: Vector2i = Vector2i(x, y)
				if not mapa.solidos.has(c3):
					mapa.fondo[c3] = T.RAYO_LUZ

	var p_suelo: float = 0.0
	var tile_suelo: int = T.ALGA
	var p_techo: float = 0.0
	var tile_techo: int = T.ESTALACTITA
	match estilo_fondo:
		"ruinas":
			p_techo = 0.10
			tile_techo = T.CADENA
		"abismo":
			p_suelo = 0.06
			tile_suelo = T.CORAL_DECOR
			p_techo = 0.25
		"algas":
			p_suelo = 0.35
			tile_suelo = T.ALGA
			p_techo = 0.10
			tile_techo = T.ALGA
		"superficie":
			p_suelo = 0.12
			tile_suelo = T.CORAL_DECOR

	for c4 in mapa.solidos.keys():
		var v: Vector2i = c4
		var tile: int = mapa.solidos[v]
		var arriba: Vector2i = v + Vector2i(0, -1)
		var abajo: Vector2i = v + Vector2i(0, 1)
		if not mapa.solidos.has(arriba) and not mapa.frente.has(arriba) and rng.randf() < p_suelo:
			mapa.frente[arriba] = tile_suelo
		if tile != T.PLATAFORMA and not mapa.solidos.has(abajo) and not mapa.frente.has(abajo) \
				and rng.randf() < p_techo:
			mapa.frente[abajo] = tile_techo


func _nueva_capa(z: int, con_colision: bool) -> TileMapLayer:
	var capa: TileMapLayer = TileMapLayer.new()
	capa.tile_set = tileset
	capa.z_index = z
	capa.collision_enabled = con_colision
	add_child(capa)
	if con_colision:
		# El terreno se dibuja tambien en la mascara de terreno del ASCII (glifos medianos + borde "=")
		AsciiPost.marcar(capa, AsciiPost.CAPA_TERRENO)
	return capa


func _separar_algas(datos: Dictionary) -> Dictionary:
	var algas: Dictionary = {}
	for c in datos.keys():
		var t: int = int(datos[c])
		if t == T.ALGA or t == T.ALGA_LARGA:
			algas[c] = t
	for c in algas.keys():
		datos.erase(c)
	return algas


func _separar_cueva(datos: Dictionary) -> Dictionary:
	var r: Dictionary = {}
	for c in datos.keys():
		if (c as Vector2i).x < x_cueva:
			r[c] = datos[c]
	return r


func _sin_cueva(datos: Dictionary) -> Dictionary:
	var r: Dictionary = {}
	for c in datos.keys():
		if (c as Vector2i).x >= x_cueva:
			r[c] = datos[c]
	return r


func _capa_algas(z: int) -> TileMapLayer:
	var capa: TileMapLayer = _nueva_capa(z, false)
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SHADER_ALGAS
	capa.material = mat
	return capa


func _volcar(capa: TileMapLayer, datos: Dictionary) -> void:
	for c in datos.keys():
		var celda: Vector2i = c
		capa.set_cell(celda, 0, Vector2i(int(datos[celda]), 0))


func _construir_geometria() -> void:
	tileset = GeneradorTiles.crear_tileset(paleta)
	_crear_fondo_lejano()
	# Las algas van en capas propias con un shader que las mece (peticion 5)
	var fondo_algas: Dictionary = _separar_algas(mapa.fondo)
	var frente_algas: Dictionary = _separar_algas(mapa.frente)
	var fondo: Dictionary = mapa.fondo
	var solidos: Dictionary = mapa.solidos
	var frente: Dictionary = mapa.frente
	if x_cueva > 0:
		# La cueva del principio usa su propia paleta (bloques cafe y negros)
		var ts_normal: TileSet = tileset
		tileset = GeneradorTiles.crear_tileset(paleta_cueva)
		var f2: Dictionary = _separar_cueva(fondo)
		var s2: Dictionary = _separar_cueva(solidos)
		var fr2: Dictionary = _separar_cueva(frente)
		_volcar(_nueva_capa(-5, false), f2)
		_volcar(_nueva_capa(0, true), s2)
		_volcar(_nueva_capa(11, false), fr2)
		tileset = ts_normal
		fondo = _sin_cueva(fondo)
		solidos = _sin_cueva(solidos)
		frente = _sin_cueva(frente)
	_volcar(_nueva_capa(-5, false), fondo)
	_volcar(_capa_algas(-5), fondo_algas)
	_volcar(_nueva_capa(0, true), solidos)
	_volcar(_nueva_capa(11, false), frente)
	_volcar(_capa_algas(11), frente_algas)
	# Mas ambientacion: adornos procedurales por zona (un nodo por trozo de mapa)
	DecoracionNivel.crear(self, mapa, estilo_fondo, paleta, color_oscuridad, semilla)
	# Borde brillante en la cara superior de todo lo pisable (peticion 2: caminos legibles)
	var borde: BordePisable = BordePisable.new()
	borde.name = "BordePisable"
	borde.z_index = 1
	add_child(borde)
	borde.configurar(mapa.solidos, tinte_ascii, color_oscuridad)


## El Abismo: dentro de la cueva del principio todo se tine de tonos cafe; al salir, vuelve el azul.
func _actualizar_cueva(delta: float) -> void:
	if x_cueva < 0 or jugador == null or not is_instance_valid(jugador) or _modulo == null:
		return
	var objetivo: float = 1.0 if jugador.global_position.x < float(x_cueva * TAM) else 0.0
	_k_cueva = objetivo if _k_cueva < 0.0 else move_toward(_k_cueva, objetivo, delta * 0.5)
	_modulo.color = color_oscuridad.lerp(oscuridad_cueva, _k_cueva)
	if _ascii != null:
		_ascii.tinte = tinte_ascii.lerp(tinte_cueva, _k_cueva)


func _crear_fondo_lejano() -> void:
	var paralaje: Parallax2D = Parallax2D.new()
	paralaje.scroll_scale = Vector2(0.5, 0.5)
	paralaje.z_index = -20
	add_child(paralaje)
	var capa: TileMapLayer = TileMapLayer.new()
	capa.tile_set = tileset
	capa.collision_enabled = false
	capa.modulate = Color(0.55, 0.55, 0.65)
	paralaje.add_child(capa)

	var ruido: FastNoiseLite = FastNoiseLite.new()
	ruido.seed = semilla
	ruido.frequency = 0.07
	var x0: int = -(ancho >> 1)
	var x1: int = ancho + (ancho >> 1)
	var y0: int = -int(alto / 3.0)
	var y1: int = alto + int(alto / 3.0)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = semilla + 7
	for x in range(x0, x1):
		for y in range(y0, y1):
			var n: float = ruido.get_noise_2d(float(x), float(y))
			var c: Vector2i = Vector2i(x, y)
			match estilo_fondo:
				"ruinas":
					if n > 0.25 and y > alto / 2:
						capa.set_cell(c, 0, Vector2i(T.FONDO_LADRILLO, 0))
				"abismo":
					if n > 0.05:
						capa.set_cell(c, 0, Vector2i(T.FONDO_PIEDRA, 0))
				"superficie":
					# solo roca lejana muy abajo: arriba se ve el mar y el cielo del horizonte
					if n > 0.3 and y > int(alto * 0.85):
						capa.set_cell(c, 0, Vector2i(T.FONDO_PIEDRA, 0))
	match estilo_fondo:
		"ruinas":
			for x in range(x0, x1):
				if x % 7 == 0:
					var tope: int = rng.randi_range(int(alto * 0.15), int(alto * 0.45))
					for y in range(tope, y1):
						capa.set_cell(Vector2i(x, y), 0, Vector2i(T.COLUMNA, 0))
					for k in range(1, 7):
						capa.set_cell(Vector2i(x + k, tope), 0, Vector2i(T.FONDO_PIEDRA, 0))
		"algas":
			for x in range(x0, x1, 3):
				var h: int = rng.randi_range(14, 40)
				for k in range(h):
					capa.set_cell(Vector2i(x, y1 - k), 0, Vector2i(T.ALGA_LARGA, 0))
		"superficie":
			_crear_horizonte()


## La Superficie: cielo, sol, el mar a lo lejos con destellos, islas y nubes (paralaje muy lento).
func _crear_horizonte() -> void:
	var p: Parallax2D = Parallax2D.new()
	p.scroll_scale = Vector2(0.12, 0.12)
	p.z_index = -30
	p.set_meta(&"ascii_excluir", true)
	add_child(p)
	var ancho_px: float = float(ancho * TAM) * 0.5 + 900.0
	var horizonte: float = 150.0
	var cielo: Polygon2D = Polygon2D.new()
	cielo.polygon = PackedVector2Array([Vector2(-400, -600), Vector2(ancho_px, -600), Vector2(ancho_px, horizonte), Vector2(-400, horizonte)])
	var arriba: Color = Color(0.35, 0.6, 0.95)
	var abajo: Color = Color(1.0, 0.8, 0.55)
	cielo.vertex_colors = PackedColorArray([arriba, arriba, abajo, abajo])
	p.add_child(cielo)
	var sol: Polygon2D = Polygon2D.new()
	sol.polygon = TitereMarino.elipse(16, 16, 24)
	sol.color = Color(1.0, 0.97, 0.85)
	sol.position = Vector2(260, horizonte - 50)
	p.add_child(sol)
	for k in 3:
		var halo: Polygon2D = Polygon2D.new()
		halo.polygon = TitereMarino.elipse(26 + k * 14, 26 + k * 14, 24)
		halo.color = Color(1.0, 0.9, 0.6, 0.15 - k * 0.04)
		halo.position = sol.position
		p.add_child(halo)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = semilla + 99
	for k in 14:
		var nube: Polygon2D = Polygon2D.new()
		var w: float = rng.randf_range(40, 110)
		nube.polygon = PackedVector2Array([Vector2(0, 0), Vector2(w * 0.3, -6), Vector2(w * 0.7, -8), Vector2(w, 0)])
		nube.color = Color(1.0, 0.95, 0.9, 0.55)
		nube.position = Vector2(rng.randf_range(-300, ancho_px), rng.randf_range(-250, horizonte - 30))
		p.add_child(nube)
	for k in 6:
		var isla: Polygon2D = Polygon2D.new()
		var iw: float = rng.randf_range(50, 140)
		var ih: float = rng.randf_range(8, 26)
		isla.polygon = PackedVector2Array([Vector2(0, 0), Vector2(iw * 0.25, -ih * 0.7), Vector2(iw * 0.5, -ih), Vector2(iw * 0.8, -ih * 0.5), Vector2(iw, 0)])
		isla.color = Color(0.35, 0.42, 0.55, 0.85)
		isla.position = Vector2(rng.randf_range(-300, ancho_px), horizonte)
		p.add_child(isla)
	var mar: Polygon2D = Polygon2D.new()
	mar.polygon = PackedVector2Array([Vector2(-400, horizonte), Vector2(ancho_px, horizonte), Vector2(ancho_px, horizonte + 900), Vector2(-400, horizonte + 900)])
	var lejos: Color = Color(0.3, 0.55, 0.75)
	var cerca: Color = Color(0.05, 0.2, 0.35)
	mar.vertex_colors = PackedColorArray([lejos, lejos, cerca, cerca])
	p.add_child(mar)
	var destellos: CPUParticles2D = CPUParticles2D.new()
	destellos.amount = 40
	destellos.lifetime = 1.6
	destellos.position = Vector2(ancho_px * 0.5, horizonte + 20)
	destellos.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	destellos.emission_rect_extents = Vector2(ancho_px * 0.5, 18)
	destellos.gravity = Vector2.ZERO
	destellos.initial_velocity_min = 0.0
	destellos.initial_velocity_max = 2.0
	destellos.scale_amount_min = 1.0
	destellos.scale_amount_max = 2.5
	var g: Gradient = Gradient.new()
	g.set_color(0, Color(1, 1, 0.9, 0.0))
	g.add_point(0.5, Color(1, 1, 0.9, 0.9))
	g.set_color(1, Color(1, 1, 0.9, 0.0))
	destellos.color_ramp = g
	p.add_child(destellos)
	# El horizonte no recibe las luces del nivel (si no, las antorchas dibujan circulos sobre el mar)
	var sin_luz: CanvasItemMaterial = CanvasItemMaterial.new()
	sin_luz.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for h in p.get_children():
		(h as CanvasItem).material = sin_luz


# ---------- Entidades ----------

func _pie(e: Dictionary) -> Vector2:
	return Vector2(float(int(e["x"])) * TAM + TAM * 0.5, float(int(e["y"]) + 1) * TAM)


func _crear_entidad(e: Dictionary) -> void:
	var pie: Vector2 = _pie(e)
	match String(e["t"]):
		"jugador":
			_crear_jugador(pie)
		"cascaron":
			_crear_cascaron(pie, int(e["forma"]))
		"consumible":
			var pocion: Node2D = (POCION_ESENCIA if bool(e["esencia"]) else POCION_VIDA).instantiate() as Node2D
			pocion.position = pie + Vector2(0, -TAM * 0.5)
			add_child(pocion)
		"objeto":
			var obj: Consumible = POCION_VIDA.instantiate() as Consumible
			obj.tipo = Consumible.Tipo.OBJETO
			obj.id_objeto = String(e["id"])
			obj.position = pie + Vector2(0, -TAM * 0.5)
			add_child(obj)
		"enemigo", "jefe":
			var es_jefe: bool = String(e["t"]) == "jefe"
			if es_jefe and SaveGame.jefes_derrotados[clampi(indice_nivel, 0, 3)]:
				return # ya lo venciste en esta partida
			var enemigo: EnemigoMarino = CatalogoEnemigos.crear(String(e["id"]))
			enemigo.position = pie
			add_child(enemigo)
			if es_jefe:
				enemigo.derrotado.connect(_on_jefe_derrotado)
				_jefe = enemigo
				_pie_jefe = pie
			elif not (enemigo is MiniJefe):
				enemigo.set_meta(&"comun", true)
				_enemigos_comunes.append({"id": String(e["id"]), "pie": pie})
		"altar":
			var altar: AltarDescanso = AltarDescanso.new()
			altar.position = pie
			altar.z_index = 2
			add_child(altar)
			altar.descansado.connect(_on_descanso)
		"antorcha":
			_crear_antorcha(pie + Vector2(0, -TAM * 0.5), e["color"], float(e["energia"]), float(e["escala"]), true)
		"luz":
			_crear_antorcha(pie + Vector2(0, -TAM * 0.5), e["color"], float(e["energia"]), float(e["escala"]), false)
		"portal":
			portal_nodo = PortalNivel.new()
			portal_nodo.position = pie
			portal_nodo.bloqueado = tiene_jefe and not SaveGame.jefes_derrotados[clampi(indice_nivel, 0, 3)]
			var sig: int = indice_nivel + 1
			portal_nodo.ruta_siguiente = RUTAS_NIVELES[sig] if sig < RUTAS_NIVELES.size() else ""
			add_child(portal_nodo)
		"pista":
			_crear_pista(e)
		"corriente":
			var cor: CorrienteAgua = CorrienteAgua.new()
			cor.tam = Vector2(float(e["w"]) * TAM, float(e["h"]) * TAM)
			cor.fuerza = float(e["fuerza"])
			cor.position = Vector2(float(int(e["x"])) * TAM, float(int(e["y"])) * TAM)
			add_child(cor)
		"arena":
			_crear_arena(e)
		"mercader":
			var merc: Mercader = Mercader.new()
			merc.indice_nivel = indice_nivel
			merc.position = pie
			merc.z_index = 2
			add_child(merc)
		"geiser":
			var g: Geiser = Geiser.new()
			g.position = pie
			add_child(g)
		"niebla":
			if tiene_jefe and not SaveGame.jefes_derrotados[clampi(indice_nivel, 0, 3)]:
				var niebla: PuertaNiebla = PuertaNiebla.new()
				var d: Vector2i = e["dir"]
				niebla.dir = Vector2(d)
				niebla.tam = Vector2(float(int(e["w"])) * TAM, float(int(e["h"])) * TAM)
				niebla.position = Vector2(float(int(e["x"])) * TAM, float(int(e["y"])) * TAM)
				niebla.z_index = 6
				add_child(niebla)
				niebla.atravesada.connect(_on_niebla_atravesada)


func _crear_jugador(pie: Vector2) -> void:
	jugador = PERSONAJE.instantiate() as PersonajeWorm
	jugador.position = pie + Vector2(0, -19.5)
	_punto_inicio = jugador.position
	add_child(jugador)
	camara = Camera2D.new()
	camara.position = Vector2(-2, 6)
	camara.position_smoothing_enabled = true
	camara.position_smoothing_speed = 7.0
	camara.limit_left = 0
	camara.limit_top = 0
	camara.limit_right = ancho * TAM
	camara.limit_bottom = alto * TAM
	jugador.add_child(camara)
	camara.add_child(EfectosCamara.new())
	jugador.personaje_muerto.connect(_on_jugador_muerto)


func _crear_cascaron(pie: Vector2, forma: int) -> void:
	var pick: CascaronPickup = PICKUP.instantiate() as CascaronPickup
	pick.forma = forma as FormaStats.Forma
	pick.position = Vector2(pie.x - 9.0, pie.y - 29.0)
	add_child(pick)


func _crear_antorcha(pos: Vector2, color: Color, energia_base: float, escala_base: float, con_llama: bool) -> void:
	var energia: float = energia_base * FACTOR_LUZ
	var escala: float = escala_base * 0.6
	var raiz: Node2D = Node2D.new()
	raiz.position = pos
	raiz.z_index = 3
	add_child(raiz)
	var llama: Polygon2D = null
	if con_llama:
		var soporte: Polygon2D = Polygon2D.new()
		soporte.polygon = TitereMarino.caja(-2, 2, 4, 6)
		soporte.color = Color(0.25, 0.2, 0.18)
		raiz.add_child(soporte)
		llama = Polygon2D.new()
		llama.polygon = TitereMarino.pts([0, -8, 3.5, -1, 2.5, 3, -2.5, 3, -3.5, -1])
		llama.color = color.lightened(0.35)
		raiz.add_child(llama)
		var nucleo: Polygon2D = Polygon2D.new()
		nucleo.polygon = TitereMarino.pts([0, -4, 1.6, 0, 0.8, 2, -0.8, 2, -1.6, 0])
		nucleo.color = Color(1, 1, 0.9)
		raiz.add_child(nucleo)
	var luz: PointLight2D = PointLight2D.new()
	luz.texture = GeneradorTiles.textura_luz()
	luz.color = color
	luz.energy = energia
	luz.texture_scale = escala
	raiz.add_child(luz)
	_luces.append({"luz": luz, "base": energia, "fase": randf() * TAU, "llama": llama})


func _crear_area(rect: Rect2, mascara: int) -> Area2D:
	var area: Area2D = Area2D.new()
	area.collision_layer = 0
	area.collision_mask = mascara
	var forma: CollisionShape2D = CollisionShape2D.new()
	var r: RectangleShape2D = RectangleShape2D.new()
	r.size = rect.size
	forma.shape = r
	forma.position = rect.size * 0.5
	area.position = rect.position
	area.add_child(forma)
	add_child(area)
	return area


func _crear_pista(e: Dictionary) -> void:
	var rect: Rect2 = Rect2(float(int(e["x"])) * TAM, float(int(e["y"])) * TAM, float(e["w"]) * TAM, float(e["h"]) * TAM)
	var area: Area2D = _crear_area(rect, 32)
	var texto: String = String(e["texto"])
	area.body_entered.connect(func(body: Node2D) -> void:
		if body is PersonajeWorm:
			_mostrar_mensaje(texto, 5.0))


func _crear_arena(e: Dictionary) -> void:
	var arena: ArenaOleadas = ArenaOleadas.new()
	var rect: Rect2 = Rect2(float(int(e["x"])) * TAM, float(int(e["y"])) * TAM, float(e["w"]) * TAM, float(e["h"]) * TAM)
	var barreras: Array[Rect2] = []
	for b in e["barreras"]:
		var r: Rect2i = b
		barreras.append(Rect2(float(r.position.x) * TAM, float(r.position.y) * TAM, float(r.size.x) * TAM, float(r.size.y) * TAM))
	arena.configurar(rect, e["oleadas"], barreras)
	add_child(arena)
	var recompensa: Array = e["recompensa"]
	arena.completada.connect(func() -> void:
		_mostrar_mensaje("Zona despejada", 3.0)
		for r in recompensa:
			_crear_entidad(r))


# ---------- Ambiente / UI ----------

func _crear_ambiente() -> void:
	# Color de fondo donde no hay tiles: casi negro con el tono de la zona (antes era el gris del motor)
	RenderingServer.set_default_clear_color(Color(0.015, 0.015, 0.03).lerp(tinte_ascii * 0.08, 0.5))
	var modulo: CanvasModulate = CanvasModulate.new()
	modulo.color = color_oscuridad
	add_child(modulo)
	_modulo = modulo
	var ascii: AsciiPost = ASCII.instantiate() as AsciiPost
	ascii.tinte = tinte_ascii
	add_child(ascii)
	_ascii = ascii
	add_child(HUD.instantiate())
	add_child(HudInventario.new())
	_menu_pausa = MenuPausa.new()
	add_child(_menu_pausa)
	Sonidos.musica_zona(indice_nivel)
	if con_burbujas and camara != null:
		var b: Node2D = BURBUJAS.instantiate() as Node2D
		b.position = Vector2(0, 125)
		b.set_meta(&"ascii_excluir", true)
		camara.add_child(b)
	if camara != null:
		# Peticion 5: plancton, rayos de luz, niebla y bancos de peces lejanos (sigue a la camara)
		var amb: AmbienteMarino = AmbienteMarino.new()
		amb.configurar(estilo_fondo, tinte_ascii)
		camara.add_child(amb)


func _crear_capa_texto() -> void:
	var capa: CanvasLayer = CanvasLayer.new()
	capa.layer = 3 # por encima del ASCII y del HUD: el texto queda nitido
	add_child(capa)
	_etiqueta = Label.new()
	_etiqueta.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_etiqueta.offset_top = -52.0
	_etiqueta.offset_bottom = -16.0
	_etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_etiqueta.add_theme_font_size_override("font_size", 10)
	_etiqueta.add_theme_constant_override("outline_size", 4)
	_etiqueta.add_theme_color_override("font_outline_color", Color.BLACK)
	_etiqueta.modulate.a = 0.0
	_etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_etiqueta)


func _mostrar_mensaje(texto: String, duracion: float) -> void:
	if _etiqueta == null:
		return
	_etiqueta.text = texto
	if _tween_texto != null:
		_tween_texto.kill()
	_etiqueta.modulate.a = 1.0
	_tween_texto = create_tween()
	_tween_texto.tween_interval(duracion)
	_tween_texto.tween_property(_etiqueta, "modulate:a", 0.0, 1.0)


# ---------- Eventos ----------

func _on_jefe_derrotado(_enemigo: EnemigoMarino) -> void:
	for n in get_tree().get_nodes_in_group("puertas_niebla"):
		(n as PuertaNiebla).disipar()
	if portal_nodo != null:
		portal_nodo.desbloquear()
	SaveGame.jefe_derrotado(indice_nivel)
	_mostrar_mensaje("El portal se ha abierto", 4.0)


func _on_niebla_atravesada() -> void:
	EfectosCamara.sacudir(get_tree(), 1.5, 0.4)
	Sonidos.reproducir(&"explosion", -14.0, 0.0)
	# Al entrar a la sala aparece la barra de vida del jefe con su nombre
	if _jefe != null and is_instance_valid(_jefe):
		BarraJefe.mostrar(self, _jefe)


func _on_jugador_muerto() -> void:
	# Los fragmentos de luz quedan en un Remanente donde caiste (se guarda en la partida)
	if jugador != null and Inventario.fragmentos > 0:
		Inventario.dejar_remanente(indice_nivel, jugador.global_position + Vector2(0, 8))
	SaveGame.guardar()
	_mostrar_mensaje("Tu cascaron se ha roto...", 3.0)
	await get_tree().create_timer(1.6).timeout
	# Reaparece en el ultimo punto de control (entrada del nivel o ultimo altar) con la forma de ese momento
	if SaveGame.punto.is_empty() or int(SaveGame.punto.get("nivel", -1)) != indice_nivel:
		SaveGame.marcar_punto(indice_nivel, null)
	SaveGame.aplicar_punto_a_datos()
	get_tree().reload_current_scene()


# ---------- Guardado / puntos de control ----------

func _aplicar_punto_control() -> void:
	var p: Dictionary = SaveGame.punto
	if not p.is_empty() and int(p.get("nivel", -1)) == indice_nivel:
		# Recarga tras morir o partida cargada: aparece en el altar donde descanso
		var pos: Variant = p.get("pos", null)
		if pos is Vector2 and jugador != null:
			jugador.global_position = pos
			_punto_inicio = pos
	else:
		# Entrada nueva al nivel: autoguardado
		SaveGame.marcar_punto(indice_nivel, null)


func _crear_remanente() -> void:
	var r: Dictionary = Inventario.remanente
	if r.is_empty() or int(r.get("nivel", -1)) != indice_nivel:
		return
	var rem: RemanenteLuz = RemanenteLuz.new()
	rem.configurar(int(r["cantidad"]))
	rem.position = r["pos"]
	add_child(rem)


func _on_descanso(altar: AltarDescanso) -> void:
	Inventario.rellenar_en_altar()
	var pos: Vector2 = altar.global_position + Vector2(0, -19.5)
	_punto_inicio = pos
	SaveGame.marcar_punto(indice_nivel, pos)
	_reaparecer_enemigos()
	_mostrar_mensaje("Descansas junto al altar. Vida restaurada y partida guardada.", 3.5)


func _reaparecer_enemigos() -> void:
	for n in get_children():
		if n is EnemigoMarino and n.has_meta(&"comun"):
			n.queue_free()
	for d in _enemigos_comunes:
		var enemigo: EnemigoMarino = CatalogoEnemigos.crear(String(d["id"]))
		enemigo.position = d["pie"]
		enemigo.set_meta(&"comun", true)
		add_child(enemigo)


func _process(delta: float) -> void:
	_t += delta
	_actualizar_cueva(delta)
	_mirar_adelante(delta)
	for d in _luces:
		var luz: PointLight2D = d["luz"] as PointLight2D
		if not is_instance_valid(luz):
			continue
		var f: float = float(d["fase"])
		luz.energy = float(d["base"]) * (1.0 + 0.10 * sin(_t * 9.0 + f) + 0.06 * sin(_t * 23.0 + f * 2.0))
		var llama: Polygon2D = d["llama"] as Polygon2D
		if llama != null:
			llama.scale = Vector2(1.0 + 0.08 * sin(_t * 13.0 + f), 1.0 + 0.15 * sin(_t * 17.0 + f))


## La camara se adelanta un poco hacia donde mira el jugador y baja al caer rapido
## (se ve lo que viene, como en Hollow Knight).
func _mirar_adelante(delta: float) -> void:
	if camara == null or jugador == null or not is_instance_valid(jugador):
		return
	var objetivo: Vector2 = Vector2(-2.0 + jugador._mirada_x * 22.0, 6.0)
	if jugador.velocity.y > 260.0 and not jugador.is_on_floor():
		objetivo.y += 34.0
	camara.position = camara.position.lerp(objetivo, clampf(delta * 1.8, 0.0, 1.0))


func _physics_process(_delta: float) -> void:
	# Si el jugador cae fuera del mapa, reaparece al inicio con un pequeno castigo
	if jugador != null and jugador.global_position.y > float(alto * TAM) + 96.0:
		jugador.global_position = _punto_inicio
		jugador.velocity = Vector2.ZERO
		InGameData.cambiar_vida(-10)
	# Red de seguridad: si el jefe acaba muy por debajo de su sala (se cayo), vuelve a su sitio
	if _jefe != null and is_instance_valid(_jefe) and _jefe.global_position.y > _pie_jefe.y + 160.0:
		_jefe.global_position = _pie_jefe
		_jefe.velocity = Vector2.ZERO
		Juice.burbujas(self, _pie_jefe, 10)


func _unhandled_key_input(event: InputEvent) -> void:
	# Atajos de desarrollo: F1..F4 saltan entre niveles (solo en builds de depuracion)
	var tecla: InputEventKey = event as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo or not OS.is_debug_build():
		return
	var i: int = int(tecla.keycode) - int(KEY_F1)
	if i >= 0 and i < RUTAS_NIVELES.size():
		get_tree().change_scene_to_file(RUTAS_NIVELES[i])
