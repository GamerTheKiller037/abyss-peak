# cinematica_final.gd
# Cinematica FINAL (al cruzar el ultimo portal). Camara detras del gusano: sale a la superficie,
# levanta la cabeza y ve el sol, hermoso. De repente el sol crece hasta llenar la pantalla de
# blanco y el gusano arde. Luego "ABYSS PEAK - Fin" y vuelta al menu principal.
# Todo se dibuja por codigo (Polygon2D, Line2D y particulas) a 426x240. Manten Enter para saltar.
extends Node2D

const MENU: String = "res://escenas/ui/menu_principal.tscn"
const ANCHO: float = 426.0
const ALTO: float = 240.0
const HORIZONTE: float = 150.0
const DURACION: float = 19.0

var _t: float = 0.0
var _sol: Polygon2D
var _halo: Array[Polygon2D] = []
var _rayos: Node2D
var _reflejos: Array[Line2D] = []
var _gusano: Node2D
var _cabeza: Node2D
var _brasas: CPUParticles2D
var _ceniza: CPUParticles2D
var _capa: CanvasLayer
var _blanco: ColorRect
var _negro: ColorRect
var _titulo: Label
var _fin: Label
var _gracias: Label
var _sub: Label
var _saltar: Label
var _mantener: float = 0.0
var _hechos: Dictionary = {}
var _saliendo: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	get_tree().paused = false
	Sonidos.detener_musica()
	RenderingServer.set_default_clear_color(Color.BLACK)
	var cam: Camera2D = Camera2D.new()
	cam.position = Vector2(ANCHO, ALTO) * 0.5
	cam.name = "Camara"
	add_child(cam)
	cam.make_current()
	_crear_cielo()
	_crear_mar()
	_crear_gusano()
	_crear_capa()
	# Mismo filtro ASCII que el resto del juego (los textos van encima, nitidos)
	var ascii: AsciiPost = (load("res://escenas/efectos/ascii_post.tscn") as PackedScene).instantiate() as AsciiPost
	ascii.tinte = Color(1.1, 1.0, 0.92)
	add_child(ascii)
	_gusano.add_to_group("ascii_entidad")
	AsciiPost.marcar(_gusano, AsciiPost.CAPA_ENTIDAD)


static func _circulo(r: float, lados: int = 28) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in lados:
		var a: float = TAU * float(i) / float(lados)
		pts.append(Vector2(cos(a), sin(a)) * r)
	return pts


func _crear_cielo() -> void:
	var cielo: Polygon2D = Polygon2D.new()
	cielo.polygon = PackedVector2Array([Vector2(0, 0), Vector2(ANCHO, 0), Vector2(ANCHO, HORIZONTE), Vector2(0, HORIZONTE)])
	var arriba: Color = Color(0.12, 0.22, 0.48)
	var abajo: Color = Color(1.0, 0.62, 0.38)
	cielo.vertex_colors = PackedColorArray([arriba, arriba, abajo, abajo])
	add_child(cielo)
	# Nubes finas
	for i in 5:
		var nube: Polygon2D = Polygon2D.new()
		var y: float = 30.0 + i * 18.0
		var x: float = fmod(i * 97.0, ANCHO)
		nube.polygon = PackedVector2Array([Vector2(0, 0), Vector2(60, -3), Vector2(110, 0), Vector2(70, 3)])
		nube.color = Color(1.0, 0.85, 0.75, 0.25)
		nube.position = Vector2(x, y)
		nube.set_meta(&"vel", 3.0 + i)
		nube.name = "Nube%d" % i
		add_child(nube)
	_rayos = Node2D.new()
	_rayos.position = Vector2(ANCHO * 0.5, HORIZONTE - 40.0)
	add_child(_rayos)
	for i in 12:
		var r: Polygon2D = Polygon2D.new()
		var a: float = TAU * float(i) / 12.0
		var d1: Vector2 = Vector2(cos(a - 0.05), sin(a - 0.05))
		var d2: Vector2 = Vector2(cos(a + 0.05), sin(a + 0.05))
		r.polygon = PackedVector2Array([d1 * 18.0, d1 * 140.0, d2 * 140.0, d2 * 18.0])
		r.color = Color(1.0, 0.95, 0.75, 0.10)
		_rayos.add_child(r)
	for k in 3:
		var h: Polygon2D = Polygon2D.new()
		h.polygon = _circulo(20.0 + k * 10.0)
		h.color = Color(1.0, 0.9, 0.6, 0.16 - k * 0.04)
		h.position = _rayos.position
		add_child(h)
		_halo.append(h)
	_sol = Polygon2D.new()
	_sol.polygon = _circulo(1.0, 40)
	_sol.scale = Vector2.ONE * 14.0
	_sol.color = Color(1.0, 0.96, 0.82)
	_sol.position = _rayos.position
	add_child(_sol)


func _crear_mar() -> void:
	var mar: Polygon2D = Polygon2D.new()
	mar.polygon = PackedVector2Array([Vector2(0, HORIZONTE), Vector2(ANCHO, HORIZONTE), Vector2(ANCHO, ALTO), Vector2(0, ALTO)])
	var lejos: Color = Color(0.32, 0.36, 0.55)
	var cerca: Color = Color(0.04, 0.08, 0.18)
	mar.vertex_colors = PackedColorArray([lejos, lejos, cerca, cerca])
	add_child(mar)
	# Camino de luz del sol sobre el agua
	_rng.seed = 7
	for i in 26:
		var l: Line2D = Line2D.new()
		var y: float = HORIZONTE + 3.0 + pow(float(i) / 26.0, 1.6) * (ALTO - HORIZONTE - 6.0)
		var ancho: float = 6.0 + float(i) * 1.6
		l.points = PackedVector2Array([Vector2(-ancho, 0), Vector2(ancho, 0)])
		l.width = 1.0
		l.default_color = Color(1.0, 0.9, 0.6, 0.6)
		l.position = Vector2(ANCHO * 0.5 + _rng.randf_range(-6.0, 6.0), y)
		l.set_meta(&"fase", _rng.randf() * TAU)
		add_child(l)
		_reflejos.append(l)


func _crear_gusano() -> void:
	# Roca en primer plano y el gusano de espaldas (silueta con borde de luz calida)
	var roca: Polygon2D = Polygon2D.new()
	roca.polygon = PackedVector2Array([Vector2(130, ALTO), Vector2(150, 214), Vector2(185, 204), Vector2(240, 202),
		Vector2(275, 210), Vector2(300, ALTO)])
	roca.color = Color(0.03, 0.03, 0.05)
	add_child(roca)
	_gusano = Node2D.new()
	_gusano.position = Vector2(ANCHO * 0.5, 206)
	add_child(_gusano)
	var oscuro: Color = Color(0.06, 0.05, 0.09)
	var borde: Color = Color(1.0, 0.6, 0.3, 0.9)
	var segmentos: Array[Vector2] = [Vector2(0, 0), Vector2(0, -9), Vector2(0, -17)]
	var radios: Array[float] = [13.0, 11.0, 9.5]
	for i in segmentos.size():
		var b: Polygon2D = Polygon2D.new()
		b.polygon = _circulo(radios[i] + 1.0)
		b.color = borde
		b.position = segmentos[i]
		_gusano.add_child(b)
		var c: Polygon2D = Polygon2D.new()
		c.polygon = _circulo(radios[i])
		c.color = oscuro
		c.position = segmentos[i] + Vector2(0, 0.8)
		_gusano.add_child(c)
	_cabeza = Node2D.new()
	_cabeza.position = Vector2(0, -26)
	_gusano.add_child(_cabeza)
	var hb: Polygon2D = Polygon2D.new()
	hb.polygon = _circulo(9.0)
	hb.color = borde
	_cabeza.add_child(hb)
	var hc: Polygon2D = Polygon2D.new()
	hc.polygon = _circulo(8.0)
	hc.color = oscuro
	hc.position = Vector2(0, 0.8)
	_cabeza.add_child(hc)
	# Tentaculos de la cabeza
	for k in 4:
		var t: Line2D = Line2D.new()
		var x: float = -6.0 + k * 4.0
		t.points = PackedVector2Array([Vector2(x, -5), Vector2(x * 1.4, -11), Vector2(x * 1.9, -14)])
		t.width = 1.5
		t.default_color = oscuro
		t.name = "Tentaculo%d" % k
		_cabeza.add_child(t)
	# Brasas y ceniza (se encienden al quemarse)
	_brasas = CPUParticles2D.new()
	_brasas.emitting = false
	_brasas.amount = 70
	_brasas.lifetime = 1.6
	_brasas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_brasas.emission_rect_extents = Vector2(12, 20)
	_brasas.position = Vector2(0, -12)
	_brasas.direction = Vector2(0, -1)
	_brasas.spread = 40.0
	_brasas.gravity = Vector2(0, -50)
	_brasas.initial_velocity_min = 20.0
	_brasas.initial_velocity_max = 60.0
	_brasas.scale_amount_min = 1.0
	_brasas.scale_amount_max = 2.5
	var g: Gradient = Gradient.new()
	g.set_color(0, Color(1.0, 1.0, 0.8))
	g.add_point(0.35, Color(1.0, 0.5, 0.1))
	g.set_color(1, Color(0.4, 0.1, 0.05, 0.0))
	_brasas.color_ramp = g
	_gusano.add_child(_brasas)
	_ceniza = CPUParticles2D.new()
	_ceniza.emitting = false
	_ceniza.one_shot = true
	_ceniza.explosiveness = 0.7
	_ceniza.amount = 90
	_ceniza.lifetime = 3.5
	_ceniza.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_ceniza.emission_rect_extents = Vector2(12, 20)
	_ceniza.position = Vector2(0, -12)
	_ceniza.direction = Vector2(0.4, -1)
	_ceniza.spread = 50.0
	_ceniza.gravity = Vector2(6, -10)
	_ceniza.initial_velocity_min = 10.0
	_ceniza.initial_velocity_max = 35.0
	_ceniza.scale_amount_min = 1.0
	_ceniza.scale_amount_max = 2.0
	var g2: Gradient = Gradient.new()
	g2.set_color(0, Color(0.45, 0.42, 0.4, 0.9))
	g2.set_color(1, Color(0.2, 0.2, 0.2, 0.0))
	_ceniza.color_ramp = g2
	_gusano.add_child(_ceniza)


func _crear_capa() -> void:
	_capa = CanvasLayer.new()
	_capa.layer = 20
	add_child(_capa)
	_blanco = ColorRect.new()
	_blanco.color = Color(1, 1, 1, 0)
	_blanco.size = Vector2(ANCHO, ALTO)
	_capa.add_child(_blanco)
	_negro = ColorRect.new()
	_negro.color = Color(0, 0, 0, 1)
	_negro.size = Vector2(ANCHO, ALTO)
	_capa.add_child(_negro)
	_sub = _etiqueta("", 8, Vector2(0, ALTO - 20), Color(1.0, 0.95, 0.85))
	_titulo = _etiqueta("ABYSS PEAK", 22, Vector2(0, 86), Color(0.85, 0.95, 1.0))
	_fin = _etiqueta("Fin", 11, Vector2(0, 118), Color(0.75, 0.8, 0.9))
	_gracias = _etiqueta("Gracias por jugar", 8, Vector2(0, 150), Color(0.6, 0.65, 0.75))
	for l in [_titulo, _fin, _gracias]:
		(l as Label).modulate.a = 0.0
	_saltar = _etiqueta("Manten Enter: saltar", 6, Vector2(0, 4), Color(0.6, 0.6, 0.7))
	_saltar.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_saltar.size.x = ANCHO - 6.0


func _etiqueta(texto: String, tam: int, pos: Vector2, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = texto
	l.position = pos
	l.size = Vector2(ANCHO, tam + 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	_capa.add_child(l)
	return l


func _una_vez(clave: String, en: float) -> bool:
	if _t >= en and not _hechos.has(clave):
		_hechos[clave] = true
		return true
	return false


func _s(a: float, b: float) -> float:
	return smoothstep(a, b, _t)


func _process(delta: float) -> void:
	if _saliendo:
		return
	if Input.is_action_pressed("ui_accept"):
		_mantener += delta
		if _mantener >= 0.8:
			_salir()
			return
	else:
		_mantener = 0.0
	_t += delta

	# Agua, nubes y rayos siempre vivos
	for l in _reflejos:
		var f: float = float(l.get_meta(&"fase"))
		l.modulate.a = 0.35 + 0.65 * absf(sin(_t * 2.0 + f))
		l.position.x = ANCHO * 0.5 + sin(_t * 1.3 + f) * 4.0
	for i in 5:
		var n: Node2D = get_node_or_null("Nube%d" % i) as Node2D
		if n != null:
			n.position.x = fmod(n.position.x + float(n.get_meta(&"vel")) * delta + 120.0, ANCHO + 120.0) - 120.0
	_rayos.rotation = _t * 0.05

	# 0 - 2.5: se abre la imagen
	_negro.color.a = 1.0 - _s(0.3, 2.5)
	if _una_vez("sub1", 1.0):
		_subtitulo("La superficie.")
		Sonidos.reproducir(&"altar", -6.0, 0.0)
	# 2.5 - 4.5: levanta la cabeza hacia el cielo
	var k_mira: float = _s(2.5, 4.5)
	_cabeza.position = Vector2(0, -26.0 - 5.0 * k_mira)
	_cabeza.scale = Vector2(1.0, 1.0 - 0.15 * k_mira)   # de espaldas: la cabeza "se inclina" hacia arriba
	for k in 4:
		var t: Line2D = _cabeza.get_node("Tentaculo%d" % k) as Line2D
		t.rotation = sin(_t * 2.0 + k) * 0.15
	if _una_vez("sub2", 4.6):
		_subtitulo("Luz. Por fin, luz.")
	# 4.5 - 7: calma; el sol late un poco
	var latido: float = 1.0 + sin(_t * 1.6) * 0.04
	# 7.5 - 10.5: el sol crece hasta tapar todo
	var k_crece: float = pow(_s(7.5, 10.5), 2.2)
	_sol.scale = Vector2.ONE * lerpf(14.0, 420.0, k_crece) * latido
	_sol.color = Color(1.0, 0.96, 0.82).lerp(Color.WHITE, k_crece)
	for h in _halo.size():
		_halo[h].scale = Vector2.ONE * (1.0 + k_crece * 12.0) * latido
	var cam: Camera2D = get_node("Camara") as Camera2D
	if _t > 7.5 and _t < 11.5:
		var a: float = 3.0 * _s(7.5, 9.5) * (1.0 - _s(10.5, 11.5))
		cam.offset = Vector2(_rng.randf_range(-a, a), _rng.randf_range(-a, a))
	else:
		cam.offset = Vector2.ZERO
	if _una_vez("ruido", 7.6):
		Sonidos.reproducir(&"magia", -4.0, 0.0)
	# 8.5 - 10.5: el gusano arde (rojo -> incandescente) y se deshace en ceniza
	var k_arde: float = _s(8.5, 10.0)
	_gusano.modulate = Color.WHITE.lerp(Color(3.0, 1.4, 0.6), k_arde)
	if _una_vez("brasas", 8.6):
		_brasas.emitting = true
		Sonidos.reproducir(&"dano", -6.0, 0.0)
	if _una_vez("ceniza", 10.0):
		_brasas.emitting = false
		_ceniza.emitting = true
		Sonidos.reproducir(&"explosion", -4.0, 0.0)
		var tw: Tween = create_tween()
		tw.tween_property(_gusano, "scale", Vector2(1.1, 0.0), 0.6).set_ease(Tween.EASE_IN)
	_blanco.color.a = _s(9.0, 10.6) * (1.0 - _s(12.5, 14.0))
	# 12.5 - 14: del blanco al negro, y aparece el titulo
	if _t > 12.5:
		_negro.color.a = _s(12.5, 14.0)
	_titulo.modulate.a = _s(14.0, 15.2)
	_fin.modulate.a = _s(15.0, 16.0)
	_gracias.modulate.a = _s(16.0, 17.0)
	if _t >= DURACION:
		_salir()


func _subtitulo(texto: String) -> void:
	_sub.text = texto
	_sub.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(_sub, "modulate:a", 1.0, 0.5)
	tw.tween_interval(1.6)
	tw.tween_property(_sub, "modulate:a", 0.0, 0.5)


func _salir() -> void:
	if _saliendo:
		return
	_saliendo = true
	InGameData.reiniciar_partida()
	get_tree().change_scene_to_file(MENU)
