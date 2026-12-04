# titere_jugador.gd
# Apariencia PROCEDURAL del jugador (sin spritesheets). Cambia segun la forma:
#   0 Parasito          : mancha de sombra con tentaculos y ojos de luz blanca.
#   1 Cascaron 1        : cangrejo robusto (ancho, pinzas grandes).
#   2 Cascaron 2        : langosta agil (erguida, antenas largas, cola segmentada).
#   3 Cascaron 3        : cangrejo ermitano con concha espiral (el mas grande e imponente).
# Cada cascaron es mas grande y mas blindado que el anterior. Los ojos del parasito brillan
# dentro del cascaron. Las animaciones (respirar, caminar, saltar, dash, pared, ataque, dano)
# se calculan por codigo leyendo el estado del PersonajeWorm padre.
# La colision del personaje NO cambia: solo es visual (asi las rutas de los niveles siguen igual).
class_name TitereJugador
extends Node2D

const COLORES: Array[Color] = [
	Color(0.10, 0.07, 0.16),   # parasito
	Color(0.42, 0.72, 0.52),   # cangrejo robusto (verde musgo)
	Color(0.92, 0.74, 0.34),   # langosta (dorado)
	Color(0.85, 0.48, 0.85),   # ermitano (perla magenta)
]

var jugador: PersonajeWorm
var forma: int = -1

var _cuerpo: Node2D            # todo lo que se voltea
var _patas: Array[Line2D] = []
var _tentaculos: Array[Line2D] = []
var _pinza: Node2D             # brazo de ataque
var _ojos: Array[Polygon2D] = []
var _tajo: Polygon2D
var _estela: CPUParticles2D
var _t: float = 0.0
var _destello: float = 0.0
var _brillo_t: float = 0.0
var _brillo_color: Color = Color.WHITE
var _tajo_t: float = 0.0
var _dir_ataque: Vector2 = Vector2.RIGHT
var _estaba_atacando: bool = false


func _ready() -> void:
	jugador = get_parent() as PersonajeWorm
	_tajo = Polygon2D.new()
	_tajo.polygon = _media_luna(15.0, 2.4)
	_tajo.color = Color(0.85, 1.0, 1.0, 0.0)
	_tajo.z_index = 2
	add_child(_tajo)
	_estela = CPUParticles2D.new()
	_estela.emitting = false
	_estela.amount = 24
	_estela.lifetime = 0.35
	_estela.local_coords = false
	_estela.position = Vector2(0, -8)
	_estela.direction = Vector2(-1, 0)
	_estela.spread = 30.0
	_estela.initial_velocity_min = 10.0
	_estela.initial_velocity_max = 30.0
	_estela.gravity = Vector2.ZERO
	_estela.scale_amount_min = 1.5
	_estela.scale_amount_max = 3.0
	_estela.color = Color(0.45, 0.3, 0.75, 0.6)
	add_child(_estela)
	if InGameData.has_signal("personaje_hurt"):
		InGameData.personaje_hurt.connect(func() -> void: _destello = PersonajeWorm.COOLDOWN_DANO)
	construir(int(InGameData.forma_actual))


## Reconstruye la figura para la forma indicada (0..3).
func construir(nueva: int) -> void:
	if nueva == forma and _cuerpo != null:
		return
	forma = nueva
	if _cuerpo != null:
		_cuerpo.queue_free()
	_patas.clear()
	_tentaculos.clear()
	_ojos.clear()
	_cuerpo = Node2D.new()
	add_child(_cuerpo)
	move_child(_cuerpo, 0)
	var c: Color = COLORES[clampi(forma, 0, 3)]
	match forma:
		0: _armar_parasito(c)
		1: _armar_cangrejo(c)
		2: _armar_langosta(c)
		_: _armar_ermitano(c)
	Acabado.aplicar(_cuerpo)   # sombreado, esquinas redondeadas y contorno (menos plano)


# ---------- Piezas ----------

func _poly(padre: Node, puntos: Array, color: Color, pos: Vector2 = Vector2.ZERO) -> Polygon2D:
	var p: Polygon2D = Polygon2D.new()
	p.polygon = TitereMarino.pts(puntos)
	p.color = color
	p.position = pos
	padre.add_child(p)
	return p


func _linea(padre: Node, puntos: Array[Vector2], ancho: float, color: Color) -> Line2D:
	var l: Line2D = Line2D.new()
	l.points = PackedVector2Array(puntos)
	l.width = ancho
	l.default_color = color
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	l.end_cap_mode = Line2D.LINE_CAP_ROUND
	padre.add_child(l)
	return l


func _ojos_parasito(pos: Vector2, sep: float, tam: float) -> void:
	for k in 2:
		var o: Polygon2D = _poly(_cuerpo, [0, -tam, tam * 0.8, 0, 0, tam, -tam * 0.8, 0], Color(1, 1, 1),
			pos + Vector2(k * sep, 0))
		o.z_index = 3
		_ojos.append(o)


func _armar_parasito(c: Color) -> void:
	for k in 3:
		var l: Line2D = _linea(_cuerpo, [Vector2(-2 + k * 2, -3), Vector2(-5 + k * 2, 0), Vector2(-8 + k * 3, 1)], 1.5, c.lightened(0.15))
		_tentaculos.append(l)
	_poly(_cuerpo, [-6, 0, -7, -5, -4, -10, 1, -11, 5, -8, 7, -3, 6, 0], c)
	_poly(_cuerpo, [-5, -6, -2, -10, 1, -10, -1, -7], c.lightened(0.25))
	_ojos_parasito(Vector2(1.5, -6.5), 2.6, 1.2)
	_pinza = Node2D.new()
	_cuerpo.add_child(_pinza)


func _armar_cangrejo(c: Color) -> void:
	var oscuro: Color = c.darkened(0.45)
	for k in 3:
		var x: float = -6.0 + k * 5.0
		_patas.append(_linea(_cuerpo, [Vector2(x, -5), Vector2(x - 3, -2), Vector2(x - 4, 0)], 1.6, oscuro))
	# caparazon ancho con puas
	_poly(_cuerpo, [-11, -5, -12, -9, -9, -13, -4, -15, 4, -15, 9, -13, 12, -9, 11, -5, 6, -3, -6, -3], c)
	_poly(_cuerpo, [-9, -12, -7, -16, -5, -13], c.lightened(0.2))
	_poly(_cuerpo, [5, -13, 7, -16, 9, -12], c.lightened(0.2))
	_poly(_cuerpo, [-6, -8, -3, -13, 3, -13, 6, -8, 0, -6], c.lightened(0.3))     # placa central
	_poly(_cuerpo, [-2, -9, 4, -9, 5, -7, -1, -6], Color(0.05, 0.04, 0.08))       # visor
	_ojos_parasito(Vector2(0.5, -7.8), 2.6, 1.0)
	_linea(_cuerpo, [Vector2(6, -14), Vector2(7, -18)], 1.2, oscuro)
	_linea(_cuerpo, [Vector2(9, -13), Vector2(11, -17)], 1.2, oscuro)
	_pinza = Node2D.new()
	_pinza.position = Vector2(10, -8)
	_cuerpo.add_child(_pinza)
	_poly(_pinza, [0, -2, 6, -5, 10, -4, 9, -1, 5, -1, 9, 1, 10, 3, 5, 3, 0, 2], c.lightened(0.1))


func _armar_langosta(c: Color) -> void:
	var oscuro: Color = c.darkened(0.45)
	for k in 2:
		var x: float = -2.0 + k * 4.0
		_patas.append(_linea(_cuerpo, [Vector2(x, -7), Vector2(x - 2, -3), Vector2(x - 1, 0)], 1.5, oscuro))
	# cola segmentada detras (erguida, postura de guerrero)
	for k in 3:
		_poly(_cuerpo, [-4 - k * 3, -8 + k * 2, -8 - k * 3, -6 + k * 2, -7 - k * 3, -3 + k * 2, -3 - k * 3, -4 + k * 2], c.darkened(0.1 + k * 0.08))
	_poly(_cuerpo, [-15, -1, -12, -3, -11, 1], c.lightened(0.15))    # abanico de la cola
	# torso vertical de placas
	for k in 4:
		var y: float = -7.0 - k * 3.6
		_poly(_cuerpo, [-4, y, -3.5, y - 3.8, 3.5, y - 3.8, 4.5, y], c.lightened(0.05 * k))
	_poly(_cuerpo, [-3, -21, -1, -25, 4, -24, 6, -21, 2, -19], c.lightened(0.25))  # cabeza / yelmo
	_poly(_cuerpo, [0, -23, 5, -23, 5, -21, 0, -20], Color(0.05, 0.04, 0.08))
	_ojos_parasito(Vector2(1.6, -21.6), 2.4, 0.9)
	_linea(_cuerpo, [Vector2(3, -25), Vector2(9, -31), Vector2(16, -30)], 0.9, c.lightened(0.3))
	_linea(_cuerpo, [Vector2(1, -25), Vector2(4, -33), Vector2(11, -36)], 0.9, c.lightened(0.3))
	_pinza = Node2D.new()
	_pinza.position = Vector2(4, -15)
	_cuerpo.add_child(_pinza)
	_poly(_pinza, [0, -1, 5, -2, 9, -4, 12, -3, 9, -1, 12, 1, 9, 2, 5, 1, 0, 1], c.lightened(0.1))


func _armar_ermitano(c: Color) -> void:
	var oscuro: Color = c.darkened(0.5)
	for k in 3:
		var x: float = -3.0 + k * 5.0
		_patas.append(_linea(_cuerpo, [Vector2(x, -6), Vector2(x - 3, -3), Vector2(x - 3, 0)], 2.0, oscuro))
	# concha espiral grande sobre la espalda
	var concha: Array = []
	for i in 22:
		var a: float = float(i) / 21.0 * TAU * 1.05
		var r: float = 12.0 - float(i) * 0.25
		concha.append_array([-5.0 + cos(a) * r, -15.0 + sin(a) * r * 0.95])
	_poly(_cuerpo, concha, Color(0.92, 0.85, 0.78).lerp(c, 0.35))
	_poly(_cuerpo, [-5, -15, -1, -21, -9, -24, -15, -17, -11, -9, -6, -11], Color(0.8, 0.7, 0.66).lerp(c, 0.5))
	for k in 3:
		_poly(_cuerpo, [-12 + k * 5, -24 + k, -10 + k * 5, -29 + k, -8 + k * 5, -24 + k], Color(0.95, 0.9, 0.85))   # puas
	# cuerpo frontal blindado
	_poly(_cuerpo, [2, -4, 1, -12, 5, -16, 10, -15, 12, -10, 10, -4], c)
	_poly(_cuerpo, [4, -12, 7, -15, 10, -13, 9, -10], Color(0.05, 0.04, 0.08))
	_ojos_parasito(Vector2(6.3, -12.6), 2.4, 1.0)
	_linea(_cuerpo, [Vector2(7, -16), Vector2(9, -21)], 1.3, oscuro)
	_linea(_cuerpo, [Vector2(9, -15), Vector2(13, -19)], 1.3, oscuro)
	_pinza = Node2D.new()
	_pinza.position = Vector2(11, -9)
	_cuerpo.add_child(_pinza)
	_poly(_pinza, [0, -3, 7, -7, 13, -6, 14, -2, 8, -2, 13, 1, 13, 4, 6, 4, 0, 3], c.lightened(0.12))
	_poly(_pinza, [5, -5, 9, -6, 8, -3], c.lightened(0.35))


## Media luna fina con las puntas afiladas (estilo Hollow Knight): el grosor es maximo en el
## centro y 0 en los extremos.
static func _media_luna(radio: float, grosor: float) -> PackedVector2Array:
	var p: PackedVector2Array = PackedVector2Array()
	var n: int = 18
	for i in n + 1:
		var a: float = lerpf(-1.3, 1.3, float(i) / n)
		p.append(Vector2(cos(a), sin(a)) * radio)
	for i in range(n - 1, 0, -1):
		var t: float = float(i) / n
		var a2: float = lerpf(-1.3, 1.3, t)
		p.append(Vector2(cos(a2), sin(a2)) * (radio - grosor * pow(sin(t * PI), 0.8)))
	return p


# ---------- Animacion ----------

func _process(delta: float) -> void:
	if jugador == null:
		return
	_t += delta
	if int(InGameData.forma_actual) != forma:
		construir(int(InGameData.forma_actual))
	var mirada: float = -1.0 if jugador.animacion != null and jugador.animacion.flip_h else 1.0

	var en_suelo: bool = jugador.is_on_floor()
	var vel: Vector2 = jugador.velocity
	var caminando: bool = en_suelo and absf(vel.x) > 1.0
	var escala: Vector2 = Vector2.ONE
	var rot: float = 0.0
	var dy: float = 0.0

	if jugador._muerto:
		rot = lerpf(_cuerpo.rotation, -1.4 * mirada, delta * 6.0)
		modulate.a = maxf(0.25, modulate.a - delta)
	elif jugador.dashing:
		escala = Vector2(1.35, 0.75)
		rot = 0.12 * mirada
	elif jugador.pegado_pared:
		rot = -0.35 * mirada * signf(jugador.direccion_pared * mirada)
		dy = sin(_t * 3.0) * 0.4
	elif not en_suelo:
		var s: float = clampf(-vel.y / 300.0, -0.6, 0.6)
		escala = Vector2(1.0 - s * 0.18, 1.0 + s * 0.22)
	elif caminando:
		dy = -absf(sin(_t * 14.0)) * 1.2
		rot = 0.07 * mirada + sin(_t * 14.0) * 0.03   # se inclina hacia donde camina
		escala = Vector2(1.0 + absf(sin(_t * 14.0)) * 0.04, 1.0 - absf(sin(_t * 14.0)) * 0.05)
	else:
		# Respiracion + leve balanceo de la cabeza en reposo
		escala = Vector2(1.0 + sin(_t * 2.5) * 0.045, 1.0 - sin(_t * 2.5) * 0.055)
		rot = sin(_t * 1.1) * 0.04

	# Transiciones suaves entre poses (antes saltaba de una a otra); el dash es instantaneo
	var k_pose: float = 1.0 if jugador.dashing else 1.0 - exp(-16.0 * delta)
	_cuerpo.rotation = lerp_angle(_cuerpo.rotation, rot, k_pose)
	var esc_act: Vector2 = Vector2(absf(_cuerpo.scale.x), _cuerpo.scale.y)
	if signf(_cuerpo.scale.x) != signf(mirada):
		esc_act = escala   # al voltear no se interpola (evita que se aplaste a 0)
	var esc: Vector2 = esc_act.lerp(escala, k_pose)
	_cuerpo.scale = Vector2(esc.x * mirada, esc.y)
	_cuerpo.position.y = lerpf(_cuerpo.position.y, dy, k_pose)

	# Patas y tentaculos
	for i in _patas.size():
		var l: Line2D = _patas[i]
		var fase: float = _t * 14.0 + i * 2.1
		var paso: float = sin(fase) * 2.0 if caminando else sin(_t * 2.0 + i) * 0.3
		var pts: PackedVector2Array = l.points
		pts[2].x = pts[0].x - 4.0 + paso
		pts[2].y = 0.0 if en_suelo else -1.5
		l.points = pts
	for i in _tentaculos.size():
		var l2: Line2D = _tentaculos[i]
		var pts2: PackedVector2Array = l2.points
		pts2[1].y = sin(_t * 6.0 + i * 1.7) * 1.2
		pts2[2].y = 1.0 + sin(_t * 7.0 + i * 1.3) * 2.0
		pts2[2].x = -8.0 + i * 3.0 + (cos(_t * 5.0 + i) * 1.5 if not caminando else -3.0)
		l2.points = pts2

	# Ojos: parpadeo ocasional
	var parpadeo: bool = fmod(_t, 3.7) < 0.1
	for o in _ojos:
		o.scale.y = 0.15 if parpadeo else 1.0

	# Ataque: la pinza se extiende y aparece un tajo en la direccion del golpe
	if jugador.atacando and not _estaba_atacando:
		_tajo_t = 0.18
		_dir_ataque = Vector2.RIGHT.rotated(jugador.area_ataque.rotation)
	_estaba_atacando = jugador.atacando
	if _pinza != null:
		var extension: float = 0.0
		if _tajo_t > 0.0:
			extension = sin((0.18 - _tajo_t) / 0.18 * PI) * 5.0
		_pinza.rotation = (-0.25 if _tajo_t > 0.0 and _dir_ataque.y < -0.5 else (0.25 if _tajo_t > 0.0 and _dir_ataque.y > 0.5 else 0.0)) * 4.0
		_pinza.scale = Vector2(1.0 + extension * 0.08, 1.0)
	if _tajo_t > 0.0:
		_tajo_t -= delta
		var k: float = clampf(_tajo_t / 0.18, 0.0, 1.0)
		_tajo.position = jugador.area_ataque.position - position
		_tajo.rotation = _dir_ataque.angle() + lerpf(0.6, -0.6, k) * (1.0 if _dir_ataque.x >= 0.0 else -1.0)
		_tajo.color = Color(0.85, 1.0, 1.0, 0.0)   # el tajo visible lo dibuja Juice.tajo (antes salian dos)
		_tajo.scale = Vector2.ONE * (0.8 + (1.0 - k) * 0.5) * (1.0 + forma * 0.12)
	else:
		_tajo.color.a = 0.0

	# Dash: estela de sombra
	_estela.emitting = jugador.dashing
	_estela.direction = Vector2(-mirada, 0)

	# Dano: destello blanco
	# Dano: destello rojo-blanco y luego parpadeo translucido mientras duran los frames de invulnerabilidad
	if _destello > 0.0:
		_destello -= delta
		if _destello > PersonajeWorm.COOLDOWN_DANO - 0.12:
			modulate = Color(3.0, 1.6, 1.6, 1.0)
		else:
			var on: bool = fmod(_destello, 0.14) > 0.07
			modulate = Color(2.2, 2.2, 2.4, 0.4) if on else Color(1, 1, 1, 0.95)
	elif jugador.dashing:
		modulate = Color(1.35, 1.7, 1.9, 0.85)   # brillo cian: invulnerable durante el dash
	elif _brillo_t > 0.0:
		# Brillo suave al beber un frasco (sube y baja, sin parpadeo)
		_brillo_t -= delta
		var k: float = sin(clampf(_brillo_t / 0.7, 0.0, 1.0) * PI)
		modulate = Color.WHITE.lerp(_brillo_color * 2.2, k * 0.6)
	elif not jugador._muerto:
		modulate = Color.WHITE


func destello_color(c: Color) -> void:
	_brillo_color = c
	_brillo_t = 0.7


## Visual estatico de un cascaron (para los objetos que se recogen del suelo).
static func crear_visual_cascaron(f: int) -> Node2D:
	var t: TitereJugador = TitereJugador.new()
	t.set_process(false)
	var raiz: Node2D = Node2D.new()
	t._cuerpo = raiz
	t.forma = f
	var c: Color = COLORES[clampi(f, 0, 3)].darkened(0.15)
	match f:
		1: t._armar_cangrejo(c)
		2: t._armar_langosta(c)
		3: t._armar_ermitano(c)
		_: t._armar_parasito(c)
	for o in t._ojos:
		o.color = Color(0.15, 0.15, 0.2)   # cascaron vacio: sin ojos encendidos
	Acabado.aplicar(raiz)
	t.free()
	return raiz
