# titere_marino.gd
# "Sprite" procedural de una criatura marina humanizada (postura erguida de guerrero, al estilo Hollow Knight).
# Se arma con Polygon2D sobre un esqueleto de pivotes y se anima por codigo (caminar, golpe, aviso, dano, muerte).
# Origen (0,0) = pies. Mira hacia +X; el enemigo lo voltea con scale.x.
class_name TitereMarino
extends Node2D

var forma: String = "cangrejo"
var c1: Color = Color(0.6, 0.3, 0.3)
var c2: Color = Color(0.9, 0.7, 0.5)
var ojos: Color = Color(1, 1, 0.8)

var torso: Node2D
var cabeza: Node2D
var brazo_i: Node2D
var brazo_d: Node2D
var pierna_i: Node2D
var pierna_d: Node2D
var extras: Array[Node2D] = []
var golpeando: bool = false
var flotante: bool = false

var _t: float = 0.0
var _torso_y: float = -8.0
var _bases: Array[Vector2] = []
var _tw_mod: Tween

# --- Capa de horror (peticion 1: estilo Lovecraft) ---
## Si es false se ve como antes (caricaturesco).
static var horror_activo: bool = true
var _zarcillos: Array[Line2D] = []
var _zarcillos_base: Array[PackedVector2Array] = []
var _ojos_extra: Array[Polygon2D] = []
var _rng_h: RandomNumberGenerator = RandomNumberGenerator.new()
var _espasmo: float = 0.0
var _prox_espasmo: float = 2.0
var _dir_espasmo: float = 1.0
var _cabeza_base: Vector2 = Vector2.ZERO


# ---------- Utilidades de dibujo ----------

## Convierte [x1,y1,x2,y2,...] en un PackedVector2Array.
static func pts(v: Array) -> PackedVector2Array:
	var res: PackedVector2Array = PackedVector2Array()
	var i: int = 0
	while i + 1 < v.size():
		res.append(Vector2(float(v[i]), float(v[i + 1])))
		i += 2
	return res


static func elipse(rx: float, ry: float, n: int = 10, centro: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var res: PackedVector2Array = PackedVector2Array()
	for k in range(n):
		var a: float = TAU * float(k) / float(n)
		res.append(centro + Vector2(cos(a) * rx, sin(a) * ry))
	return res


static func caja(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])


func _pivote(padre: Node2D, pos: Vector2) -> Node2D:
	var n: Node2D = Node2D.new()
	n.position = pos
	padre.add_child(n)
	return n


func _poli(padre: Node2D, puntos: PackedVector2Array, color: Color, pos: Vector2 = Vector2.ZERO) -> Polygon2D:
	var p: Polygon2D = Polygon2D.new()
	p.polygon = puntos
	p.color = color
	p.position = pos
	if color.is_equal_approx(ojos):
		p.set_meta(&"sin_acabado", true)   # los ojos brillan planos (sin sombra ni contorno)
	padre.add_child(p)
	return p


func _tentaculo(padre: Node2D, largo: float, ancho: float, color: Color) -> void:
	_poli(padre, pts([-ancho, 0, ancho, 0, ancho * 0.5, largo * 0.7, -ancho * 0.3, largo]), color)


# ---------- Construccion ----------

func construir(f: String, color1: Color, color2: Color, color_ojos: Color, tipo_arma: String, semilla: int = 0) -> void:
	forma = f
	_rng_h.seed = semilla if semilla != 0 else hash(f)
	if horror_activo:
		# Paleta oscura y enferma: carne casi negra, hueso amarillento y ojos que brillan
		c1 = color1.darkened(0.5).lerp(Color(0.06, 0.04, 0.08), 0.25)
		c2 = color2.darkened(0.25).lerp(Color(0.75, 0.7, 0.55), 0.3)
		ojos = color_ojos.lightened(0.35)
		ojos = Color(minf(ojos.r * 1.4, 2.0), minf(ojos.g * 1.4, 2.0), minf(ojos.b * 1.2, 2.0))
	else:
		c1 = color1
		c2 = color2
		ojos = color_ojos
	match forma:
		"cangrejo": _cangrejo()
		"pez": _pez()
		"tiburon": _tiburon()
		"tortuga": _tortuga()
		"calamar": _calamar()
		"medusa": _medusa()
		"gusano": _gusano()
		_: _cangrejo()
	if brazo_d != null and tipo_arma != "ninguna":
		_poner_arma(tipo_arma)
	if horror_activo:
		_horror()
	if cabeza != null:
		_cabeza_base = cabeza.position
	Acabado.aplicar(self)   # sombreado, esquinas redondeadas y contorno (menos plano)


func _esqueleto(largo_pierna: float) -> void:
	pierna_i = _pivote(self, Vector2(-3.0, -largo_pierna))
	pierna_d = _pivote(self, Vector2(3.0, -largo_pierna))
	torso = _pivote(self, Vector2(0, -largo_pierna))
	_torso_y = -largo_pierna


func _cabeza_y_brazos(alto_t: float, ancho_t: float) -> void:
	cabeza = _pivote(torso, Vector2(0, -alto_t))
	brazo_i = _pivote(torso, Vector2(-ancho_t * 0.5 - 1.0, -alto_t + 3.0))
	brazo_d = _pivote(torso, Vector2(ancho_t * 0.5 + 1.0, -alto_t + 3.0))


func _cangrejo() -> void:
	_esqueleto(8.0)
	_poli(torso, pts([-8, -1, -6, -12, 6, -12, 8, -1, 5, 1, -5, 1]), c1)
	_poli(torso, pts([-4, -10, 4, -10, 3, -4, -3, -4]), c2)
	for sx in [-1.0, 1.0]:
		_poli(torso, pts([sx * 7, -11, sx * 10, -16, sx * 5, -12]), c2)
	_cabeza_y_brazos(12.0, 14.0)
	for sx in [-1.0, 1.0]:
		_poli(cabeza, caja(sx * 3.0 - 0.5, -7, 1, 7), c1)
		_poli(cabeza, elipse(2.2, 2.2, 8, Vector2(sx * 3.0, -8)), ojos)
		_poli(cabeza, elipse(0.9, 0.9, 6, Vector2(sx * 3.0 + 0.5, -8)), Color(0.05, 0.05, 0.08))
	for p in [pierna_i, pierna_d]:
		_poli(p, caja(-1.5, 0, 3, 8), c1)
		_poli(p, caja(-2.5, 7, 5, 2), c2)
	for b in [brazo_i, brazo_d]:
		_poli(b, caja(-1.5, 0, 3, 7), c1)
		_poli(b, pts([-1, 7, 4, 7, 6, 14, 1, 12]), c2)
		_poli(b, pts([-1, 7, -4, 10, -2, 14]), c2)


func _pez() -> void:
	_esqueleto(8.0)
	_poli(torso, caja(-5, -12, 10, 12), c1)
	_poli(torso, caja(-3, -9, 6, 8), c2)
	var cola: Node2D = _pivote(torso, Vector2(-5, -6))
	_poli(cola, pts([0, 0, -9, -6, -9, 6]), c2)
	extras.append(cola)
	_cabeza_y_brazos(12.0, 10.0)
	_poli(cabeza, elipse(6, 5, 10, Vector2(1, -4)), c1)
	_poli(cabeza, pts([4, -6, 11, -4, 4, -2]), c1)
	_poli(cabeza, pts([-2, -6, -1, -2, -4, -2]), c1.darkened(0.45))
	_poli(cabeza, pts([-4, -8, -1, -15, 3, -8]), c2)
	_poli(cabeza, elipse(1.7, 1.7, 8, Vector2(3, -5)), ojos)
	for p in [pierna_i, pierna_d]:
		_poli(p, caja(-1.5, 0, 3, 8), c1)
		_poli(p, pts([-2, 8, 4, 8, 2, 10, -2, 10]), c2)
	for b in [brazo_i, brazo_d]:
		_poli(b, caja(-1.5, 0, 3, 9), c1)


func _tiburon() -> void:
	_esqueleto(9.0)
	_poli(torso, caja(-8, -14, 16, 14), c1)
	_poli(torso, caja(-5, -10, 10, 9), c2)
	var aleta: Node2D = _pivote(torso, Vector2(-2, -13))
	_poli(aleta, pts([0, 0, -8, -12, 3, 0]), c1.darkened(0.25))
	extras.append(aleta)
	var cola: Node2D = _pivote(torso, Vector2(-8, -6))
	_poli(cola, pts([0, 0, -9, -5, -9, 5]), c1)
	extras.append(cola)
	_cabeza_y_brazos(14.0, 16.0)
	_poli(cabeza, pts([-5, -9, 4, -9, 12, -3, 5, -1, -5, -1]), c1)
	_poli(cabeza, pts([2, -1, 10, -2, 6, 3, -3, 2]), c2)
	_poli(cabeza, pts([4, -1, 5.5, 2, 7, -1.5]), Color(0.95, 0.95, 0.9))
	_poli(cabeza, pts([7.5, -1.5, 8.5, 1, 9.5, -2]), Color(0.95, 0.95, 0.9))
	_poli(cabeza, elipse(1.6, 1.6, 8, Vector2(3, -6)), ojos)
	for p in [pierna_i, pierna_d]:
		_poli(p, caja(-2, 0, 4, 9), c1)
	for b in [brazo_i, brazo_d]:
		_poli(b, caja(-2, 0, 4, 10), c1)
		_poli(b, elipse(2.6, 2.6, 8, Vector2(0, 11)), c2)


func _tortuga() -> void:
	_esqueleto(7.0)
	_poli(torso, elipse(11, 9, 12, Vector2(-4, -8)), c1)
	_poli(torso, elipse(4, 3, 8, Vector2(-4, -10)), c2)
	_poli(torso, elipse(3, 2.4, 8, Vector2(-9, -6)), c2)
	_poli(torso, elipse(3, 2.4, 8, Vector2(1, -6)), c2)
	_poli(torso, caja(-5, -11, 10, 11), c2.darkened(0.15))
	_cabeza_y_brazos(11.0, 12.0)
	_poli(cabeza, elipse(4.2, 4, 8, Vector2(2, -4)), c2)
	_poli(cabeza, pts([5, -4, 10, -3, 5, -1]), c1)
	_poli(cabeza, elipse(1.3, 1.3, 8, Vector2(3.5, -5)), ojos)
	for p in [pierna_i, pierna_d]:
		_poli(p, caja(-2.5, 0, 5, 7), c2)
		_poli(p, caja(-3, 6, 6, 2), c1)
	for b in [brazo_i, brazo_d]:
		_poli(b, caja(-2, 0, 4, 9), c2)
	_poli(brazo_i, elipse(5, 6, 10, Vector2(0, 9)), c1)
	_poli(brazo_i, elipse(2, 2.4, 8, Vector2(0, 9)), c2)


func _calamar() -> void:
	_esqueleto(6.0)
	_poli(torso, caja(-4, -10, 8, 10), c1)
	for sx in [-1.0, 1.0]:
		var t: Node2D = _pivote(torso, Vector2(sx * 1.5, 0))
		_tentaculo(t, 9.0, 1.4, c2)
		extras.append(t)
	_cabeza_y_brazos(10.0, 8.0)
	_poli(cabeza, pts([0, -16, 6, -6, 4, 2, -4, 2, -6, -6]), c1)
	_poli(cabeza, pts([0, -14, 2, -6, 0, 0, -2, -6]), c2)
	_poli(cabeza, pts([-6, -8, -12, -4, -6, -2]), c2)
	_poli(cabeza, pts([6, -8, 12, -4, 6, -2]), c2)
	for sx in [-1.0, 1.0]:
		_poli(cabeza, elipse(2.4, 2.6, 8, Vector2(sx * 3.0, -1)), ojos)
		_poli(cabeza, elipse(1.0, 1.4, 6, Vector2(sx * 3.0 + sx * 0.4, -1)), Color(0.05, 0.02, 0.1))
	for p in [pierna_i, pierna_d]:
		_tentaculo(p, 11.0, 1.8, c2)
		extras.append(p)
	for b in [brazo_i, brazo_d]:
		_tentaculo(b, 14.0, 1.5, c1)
		_poli(b, elipse(1.1, 1.1, 6, Vector2(0, 9)), c2)


func _medusa() -> void:
	flotante = true
	torso = _pivote(self, Vector2(0, -16))
	_torso_y = -16.0
	var arco: PackedVector2Array = PackedVector2Array()
	for k in range(13):
		var a: float = PI + PI * float(k) / 12.0
		arco.append(Vector2(cos(a) * 9.0, sin(a) * 9.0))
	var c_cuerpo: Color = c1
	c_cuerpo.a = 0.85
	_poli(torso, arco, c_cuerpo)
	var arco2: PackedVector2Array = PackedVector2Array()
	for k in range(13):
		var a2: float = PI + PI * float(k) / 12.0
		arco2.append(Vector2(cos(a2) * 5.5, sin(a2) * 5.5))
	var c_glow: Color = c2
	c_glow.a = 0.95
	cabeza = _pivote(torso, Vector2(0, 0))
	_poli(cabeza, arco2, c_glow)
	for sx in [-1.0, 1.0]:
		_poli(cabeza, elipse(1.4, 1.8, 6, Vector2(sx * 2.6, -3)), ojos)
	var posiciones: Array[float] = [-6.0, -2.0, 2.0, 6.0]
	var largos: Array[float] = [14.0, 10.0, 10.0, 14.0]
	var nodos: Array[Node2D] = []
	for k in range(4):
		var n: Node2D = _pivote(torso, Vector2(posiciones[k], 0))
		var cc: Color = c2
		cc.a = 0.8
		_tentaculo(n, largos[k], 1.2, cc)
		nodos.append(n)
	pierna_i = nodos[0]
	brazo_i = nodos[1]
	brazo_d = nodos[2]
	pierna_d = nodos[3]
	extras.append_array(nodos)


func _gusano() -> void:
	torso = _pivote(self, Vector2(0, 0))
	var posiciones: Array[Vector2] = [Vector2(8, -11), Vector2(4, -8), Vector2(0, -6),
			Vector2(-4, -4.5), Vector2(-8, -3.5), Vector2(-12, -2.5)]
	var radios: Array[float] = [5.0, 4.6, 4.1, 3.6, 3.0, 2.2]
	for k in range(posiciones.size()):
		var seg: Node2D = _pivote(torso, posiciones[k])
		_poli(seg, elipse(radios[k], radios[k], 10), c1 if k % 2 == 0 else c1.lightened(0.15))
		_poli(seg, elipse(radios[k] * 0.45, radios[k] * 0.45, 8, Vector2(0, -radios[k] * 0.3)), c2)
		extras.append(seg)
		_bases.append(posiciones[k])
	var cab: Node2D = extras[0]
	cabeza = cab
	_poli(cab, pts([3, 1, 8, 4, 4, 5]), c2)
	_poli(cab, pts([3, -2, 8, -4, 5, 0]), c2)
	_poli(cab, elipse(1.6, 1.6, 8, Vector2(1.5, -2.5)), ojos)


func _poner_arma(tipo: String) -> void:
	var filo: Color = c2.lightened(0.45)
	match tipo:
		"espada":
			_poli(brazo_d, pts([-1, 8, 1, 8, 1.6, 22, 0, 26, -1.6, 22]), filo)
			_poli(brazo_d, caja(-3, 7, 6, 2), c1.darkened(0.3))
		"lanza":
			_poli(brazo_d, pts([-0.7, 5, 0.7, 5, 0.7, 26, 2.6, 26, 0, 32, -2.6, 26, -0.7, 26]), filo)
		"tridente":
			_poli(brazo_d, pts([-0.7, 5, 0.7, 5, 0.7, 24, -0.7, 24]), filo)
			_poli(brazo_d, pts([-4, 22, 4, 22, 4, 30, 3, 30, 3, 25, 0.8, 25, 0.8, 32, -0.8, 32, -0.8, 25, -3, 25, -3, 30, -4, 30]), filo)


# ---------- Capa de horror ----------
# Todo es visual: no cambia la caja de colision, el dano, la vision ni la IA del enemigo.

func _r(a: float, b: float) -> float:
	return _rng_h.randf_range(a, b)


func _horror() -> void:
	var ancla: Node2D = cabeza if cabeza != null else torso
	var alto: float = absf(_torso_y) + 10.0
	var oscuro: Color = Color(0.02, 0.01, 0.03)
	# 1) Ojos de mas, asimetricos, que brillan
	var n_ojos: int = _rng_h.randi_range(3, 6)
	for k in n_ojos:
		var r: float = _r(0.6, 1.5)
		var pos: Vector2 = Vector2(_r(-5.0, 6.0), _r(-11.0, -1.0))
		var o: Polygon2D = _poli(ancla, elipse(r, r * _r(0.6, 1.1), 6, pos), ojos)
		o.z_index = 2
		_ojos_extra.append(o)
		_poli(ancla, elipse(r * 0.4, r * 0.4, 5, pos + Vector2(r * 0.25, 0)), oscuro).z_index = 3
	# 2) Boca con dientes irregulares
	if forma != "medusa":
		var boca_y: float = -1.5 if forma != "gusano" else 2.0
		_poli(ancla, pts([-1, boca_y, 8, boca_y - 1, 7, boca_y + 2.5, -1, boca_y + 2]), oscuro)
		for k in 5:
			var x: float = -0.5 + k * 1.7
			_poli(ancla, pts([x, boca_y - 0.5, x + 0.8, boca_y + _r(1.2, 2.4), x + 1.4, boca_y - 0.3]), Color(0.9, 0.85, 0.7))
	# 3) Zarcillos / tentaculos que cuelgan de la cara y la espalda
	var n_z: int = _rng_h.randi_range(2, 4)
	for k in n_z:
		var l: Line2D = Line2D.new()
		var base: Vector2 = Vector2(_r(-3.0, 5.0), _r(-2.0, 2.0))
		var largo: float = _r(7.0, 13.0)
		var puntos: PackedVector2Array = PackedVector2Array()
		for i in 6:
			puntos.append(base + Vector2(_r(-1.0, 1.0) - float(i) * 0.6, float(i) * largo / 5.0))
		l.points = puntos
		l.width = _r(0.8, 1.6)
		var grosor: Curve = Curve.new()
		grosor.add_point(Vector2(0, 1))
		grosor.add_point(Vector2(1, 0.15))
		l.width_curve = grosor
		l.default_color = c1.lightened(0.12)
		l.joint_mode = Line2D.LINE_JOINT_ROUND
		ancla.add_child(l)
		_zarcillos.append(l)
		_zarcillos_base.append(puntos)
	# 4) Esquirlas de hueso asimetricas en la espalda
	for k in _rng_h.randi_range(2, 4):
		var bx: float = _r(-7.0, 2.0)
		var by: float = _r(-alto * 0.6, -3.0)
		_poli(torso, pts([bx, by, bx - _r(2.0, 5.0), by - _r(4.0, 9.0), bx + 1.5, by - 1.0]), c2.lightened(0.15))
	# 5) Grietas oscuras y una herida que brilla (textura "rota")
	for k in 2:
		var g: Line2D = Line2D.new()
		var x0: float = _r(-5.0, 4.0)
		var y0: float = _r(-10.0, -3.0)
		g.points = PackedVector2Array([Vector2(x0, y0), Vector2(x0 + _r(-2, 2), y0 + 2.5),
			Vector2(x0 + _r(-2, 2), y0 + 4.5), Vector2(x0 + _r(-2, 2), y0 + 6.5)])
		g.width = 0.7
		g.default_color = oscuro
		torso.add_child(g)
	var herida: Polygon2D = _poli(torso, elipse(_r(1.2, 2.2), _r(2.0, 3.5), 7, Vector2(_r(-3.0, 3.0), _r(-9.0, -4.0))),
		ojos.lerp(Color(1.0, 0.3, 0.2), 0.4))
	herida.z_index = 1
	# 6) Extremidades largas y desproporcionadas (un brazo mas largo que el otro)
	if brazo_d != null and forma not in ["medusa", "gusano"]:
		brazo_d.scale = Vector2(1.0, _r(1.35, 1.7))
		if brazo_i != null:
			brazo_i.scale = Vector2(0.85, _r(0.9, 1.15))
	if torso != null and forma not in ["medusa", "gusano"]:
		torso.skew = _r(-0.12, 0.12)


func _animar_horror(delta: float) -> void:
	# Zarcillos: ondulan despacio, como si flotaran en el agua
	for i in _zarcillos.size():
		var base: PackedVector2Array = _zarcillos_base[i]
		var pts2: PackedVector2Array = PackedVector2Array()
		for k in base.size():
			var amp: float = float(k) * 0.55
			pts2.append(base[k] + Vector2(sin(_t * 1.7 + k * 0.8 + i * 2.0) * amp, cos(_t * 1.1 + k + i) * amp * 0.3))
		_zarcillos[i].points = pts2
	# Ojos extra: laten y parpadean a destiempo
	for i in _ojos_extra.size():
		var o: Polygon2D = _ojos_extra[i]
		var cerrado: bool = fmod(_t + i * 0.77, 4.0 + i * 0.6) < 0.12
		o.scale = Vector2(1.0, 0.1 if cerrado else 1.0 + sin(_t * 3.0 + i) * 0.08)
	# Espasmos: un tiron brusco de la cabeza y el torso cada pocos segundos
	_prox_espasmo -= delta
	if _prox_espasmo <= 0.0:
		_espasmo = 0.14
		_dir_espasmo = -_dir_espasmo
		_prox_espasmo = _r(1.6, 4.2)
	if _espasmo > 0.0:
		_espasmo -= delta
		var k2: float = _espasmo / 0.14
		if cabeza != null and cabeza != torso:
			cabeza.rotation = _dir_espasmo * 0.45 * k2
			cabeza.position = _cabeza_base + Vector2(_dir_espasmo * 1.2 * k2, 0)
		if torso != null:
			torso.rotation = _dir_espasmo * 0.08 * k2
	elif cabeza != null and cabeza != torso and not golpeando:
		cabeza.rotation = lerpf(cabeza.rotation, sin(_t * 0.7) * 0.12, 0.1)
		cabeza.position = cabeza.position.lerp(_cabeza_base, 0.2)


# ---------- Animacion ----------

var _semilla_anim: int = -1


func animar(delta: float, caminando: bool) -> void:
	if _semilla_anim < 0:
		_semilla_anim = randi() % 7   # cada enemigo respira a destiempo
	_t += delta
	if horror_activo:
		_animar_horror(delta)
	match forma:
		"gusano":
			_anim_gusano(caminando)
			return
		"medusa":
			_anim_medusa()
			return
	# Paso lento y pesado (arrastre) en el modo horror
	var s: float = sin(_t * (5.5 if horror_activo else 9.0))
	if caminando:
		pierna_i.rotation = s * 0.7
		pierna_d.rotation = -s * 0.7
		torso.position.y = _torso_y - absf(s) * 1.2
		if not golpeando:
			brazo_i.rotation = s * 0.5
			brazo_d.rotation = -s * 0.5
	else:
		pierna_i.rotation = lerpf(pierna_i.rotation, 0.0, 0.25)
		pierna_d.rotation = lerpf(pierna_d.rotation, 0.0, 0.25)
		torso.position.y = _torso_y + sin(_t * 2.5) * 0.6
		brazo_i.rotation = sin(_t * 2.5) * 0.1
		if not golpeando:
			brazo_d.rotation = lerpf(brazo_d.rotation, -sin(_t * 2.5) * 0.1, 0.25)
	# Respiracion y balanceo: nunca del todo quietos
	if torso != null:
		var resp: float = sin(_t * (3.2 if caminando else 2.0) + float(_semilla_anim))
		torso.scale = Vector2(1.0 + resp * 0.035, 1.0 - resp * 0.045)
		if _espasmo <= 0.0:
			torso.rotation = lerpf(torso.rotation, (s * 0.06 if caminando else sin(_t * 0.9) * 0.03), 0.2)
	if forma != "calamar":
		for k in range(extras.size()):
			extras[k].rotation = sin(_t * 5.0 + float(k)) * 0.3
	else:
		for k in range(extras.size()):
			extras[k].rotation = sin(_t * 6.0 + float(k) * 1.3) * 0.35


func _anim_gusano(caminando: bool) -> void:
	var amp: float = 1.8 if caminando else 0.8
	for k in range(extras.size()):
		var onda: float = sin(_t * 7.0 - float(k) * 0.9)
		extras[k].position = _bases[k] + Vector2(0, onda * amp * (0.4 + float(k) * 0.25))
	if golpeando:
		return
	extras[0].rotation = sin(_t * 3.0) * 0.12


func _anim_medusa() -> void:
	torso.position.y = _torso_y + sin(_t * 2.2) * 2.0
	var pulso: float = 1.0 + sin(_t * 4.0) * 0.06
	torso.scale = Vector2(pulso, 1.0 / pulso)
	for k in range(extras.size()):
		extras[k].rotation = sin(_t * 4.0 + float(k) * 0.9) * 0.28


# ---------- Efectos ----------

func golpe(dur: float = 0.4) -> void:
	golpeando = true
	var tw: Tween = create_tween()
	if brazo_d != null and forma != "medusa":
		tw.tween_property(brazo_d, "rotation", 2.4, dur * 0.45)
		tw.tween_property(brazo_d, "rotation", -1.5, dur * 0.2)
		tw.tween_property(brazo_d, "rotation", 0.0, dur * 0.35)
	else:
		tw.tween_property(self, "scale", Vector2(1.25, 0.8), dur * 0.4)
		tw.tween_property(self, "scale", Vector2.ONE, dur * 0.6)
	tw.tween_callback(func() -> void: golpeando = false)


func aviso() -> void:
	_flash(Color(1.8, 0.6, 0.5), 0.45)
	var tw: Tween = create_tween()
	tw.tween_property(self, "scale", Vector2(1.12, 0.85), 0.15)
	tw.tween_property(self, "scale", Vector2.ONE, 0.3)


func destellar() -> void:
	_flash(Color(3.0, 3.0, 3.0), 0.16)


func morir_visual() -> void:
	if _tw_mod != null:
		_tw_mod.kill()
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(self, "modulate", Color(2.0, 0.6, 0.6, 0.0), 0.55)
	tw.tween_property(self, "scale", Vector2(1.2, 0.2), 0.55)


func _flash(color: Color, dur: float) -> void:
	if _tw_mod != null:
		_tw_mod.kill()
	modulate = color
	_tw_mod = create_tween()
	_tw_mod.tween_property(self, "modulate", Color.WHITE, dur)
