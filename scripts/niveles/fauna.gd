# fauna.gd
# Vida inofensiva en las salas (peticion: "que los niveles no se sientan vacios"):
#   "peces"     cardumen de pececillos que nadan en circulos y huyen si te acercas,
#   "cangrejos" cangrejitos que caminan por el suelo y corren a esconderse,
#   "medusas"   medusitas que suben y bajan latiendo.
# Todo es dibujo procedural. Solo se procesa cuando esta en pantalla (VisibleOnScreenEnabler2D).
class_name Fauna
extends Node2D

var tipo: String = "peces"
var color: Color = Color(0.7, 0.9, 1.0)
var ancho: float = 120.0          # zona por la que se mueven (px)
var semilla: int = 1

var _seres: Array[Node2D] = []
var _datos: Array[Dictionary] = []
var _t: float = 0.0


func _ready() -> void:
	z_index = 4
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = semilla
	var n: int = 5 if tipo == "peces" else (2 if tipo == "cangrejos" else 3)
	for i in n:
		var s: Node2D = Node2D.new()
		add_child(s)
		match tipo:
			"peces":
				_pez(s, rng)
				s.position = Vector2(rng.randf_range(-20, 20), rng.randf_range(-8, 8))
			"cangrejos":
				_cangrejo(s)
				s.position = Vector2(rng.randf_range(-ancho * 0.5, ancho * 0.5), 0)
			_:
				_medusa(s)
				s.position = Vector2(rng.randf_range(-ancho * 0.4, ancho * 0.4), rng.randf_range(-30, 0))
		_seres.append(s)
		_datos.append({"fase": rng.randf() * TAU, "vel": rng.randf_range(0.6, 1.2), "dir": 1.0 if rng.randf() < 0.5 else -1.0,
			"huida": 0.0, "base": s.position})
	var vis: VisibleOnScreenEnabler2D = VisibleOnScreenEnabler2D.new()
	vis.rect = Rect2(-ancho * 0.5 - 40.0, -80.0, ancho + 80.0, 110.0)
	add_child(vis)


func _pez(s: Node2D, rng: RandomNumberGenerator) -> void:
	var c: Color = color.lerp(Color.WHITE, rng.randf_range(0.0, 0.3))
	var cuerpo: Polygon2D = Polygon2D.new()
	cuerpo.polygon = PackedVector2Array([Vector2(3, 0), Vector2(0, -1.4), Vector2(-2.5, 0), Vector2(0, 1.4)])
	cuerpo.color = c
	s.add_child(cuerpo)
	var cola: Polygon2D = Polygon2D.new()
	cola.polygon = PackedVector2Array([Vector2(-2.2, 0), Vector2(-4.2, -1.5), Vector2(-4.2, 1.5)])
	cola.color = c.darkened(0.25)
	s.add_child(cola)


func _cangrejo(s: Node2D) -> void:
	var cuerpo: Polygon2D = Polygon2D.new()
	cuerpo.polygon = TitereMarino.elipse(3.0, 1.8, 8, Vector2(0, -2.2))
	cuerpo.color = color
	s.add_child(cuerpo)
	for lado in [-1.0, 1.0]:
		var pinza: Polygon2D = Polygon2D.new()
		pinza.polygon = TitereMarino.elipse(1.2, 0.9, 6, Vector2(lado * 3.8, -3.2))
		pinza.color = color.lightened(0.2)
		s.add_child(pinza)
		for k in 2:
			var pata: Line2D = Line2D.new()
			pata.points = PackedVector2Array([Vector2(lado * (1.0 + k), -1.5), Vector2(lado * (2.4 + k), 0)])
			pata.width = 0.6
			pata.default_color = color.darkened(0.3)
			s.add_child(pata)


func _medusa(s: Node2D) -> void:
	var campana: Polygon2D = Polygon2D.new()
	campana.polygon = PackedVector2Array([Vector2(-3, 0), Vector2(-2.5, -2.5), Vector2(0, -3.5), Vector2(2.5, -2.5), Vector2(3, 0)])
	campana.color = Color(color.r, color.g, color.b, 0.7)
	s.add_child(campana)
	for k in 3:
		var t: Line2D = Line2D.new()
		var x: float = -1.8 + k * 1.8
		t.points = PackedVector2Array([Vector2(x, 0), Vector2(x + 0.6, 3), Vector2(x - 0.4, 6)])
		t.width = 0.5
		t.default_color = Color(color.r, color.g, color.b, 0.5)
		s.add_child(t)


func _process(delta: float) -> void:
	_t += delta
	var jugador: Node2D = get_tree().get_first_node_in_group("personajes") as Node2D
	var pj: Vector2 = to_local(jugador.global_position + Vector2(0, 10)) if jugador != null else Vector2(99999, 0)
	for i in _seres.size():
		var s: Node2D = _seres[i]
		var d: Dictionary = _datos[i]
		var f: float = float(d["fase"])
		var v: float = float(d["vel"])
		var huida: float = maxf(0.0, float(d["huida"]) - delta)
		var lejos: Vector2 = s.position - pj
		if lejos.length() < 40.0:
			huida = 1.2
		d["huida"] = huida
		match tipo:
			"peces":
				# Cardumen: orbita lenta alrededor del centro; si te acercas, sale disparado
				var a: float = _t * 0.6 * v + f
				var obj: Vector2 = Vector2(cos(a) * ancho * 0.35, sin(a * 1.7) * 14.0)
				if huida > 0.0:
					obj = s.position + lejos.normalized() * 60.0
				var prev: Vector2 = s.position
				s.position = s.position.lerp(obj, delta * (4.0 if huida > 0.0 else 0.9))
				var mov: Vector2 = s.position - prev
				if absf(mov.x) > 0.01:
					s.scale.x = signf(mov.x)
				s.rotation = clampf(mov.y * 0.6, -0.5, 0.5) * s.scale.x
			"cangrejos":
				var dir: float = float(d["dir"])
				var rapidez: float = 6.0 * v
				if huida > 0.0:
					dir = signf(lejos.x) if absf(lejos.x) > 0.1 else dir
					rapidez = 40.0
				s.position.x += dir * rapidez * delta
				if absf(s.position.x) > ancho * 0.5:
					s.position.x = clampf(s.position.x, -ancho * 0.5, ancho * 0.5)
					dir = -dir
				if huida <= 0.0 and sin(_t * 0.7 + f) > 0.92:
					dir = -dir
				d["dir"] = dir
				s.position.y = -absf(sin(_t * 14.0 * v)) * 0.6
			_:
				var base: Vector2 = d["base"]
				var latido: float = sin(_t * 2.2 * v + f)
				s.position = base + Vector2(sin(_t * 0.4 + f) * 10.0, -latido * 4.0 + sin(_t * 0.3 + f) * 6.0)
				s.scale = Vector2(1.0 + 0.15 * latido, 1.0 - 0.12 * latido)
