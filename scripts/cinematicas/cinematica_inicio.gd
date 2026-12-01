# cinematica_inicio.gd
# Cinematica del DESPERTAR (partida nueva, nivel 0). Un gusano abisal despierta sobre el altar de
# un templo en ruinas, mira a su alrededor y ve, en la entrada, el cuerpo (cascaron) de quien lo
# desperto. Al terminar puedes poseer ese cascaron con E.
# Es una linea de tiempo en _process (no awaits), asi "Manten Enter" la salta en cualquier momento.
class_name CinematicaInicio
extends Node

var nivel: NivelBase

const DURACION: float = 11.0
const TIEMPO_SALTAR: float = 0.8

var _t: float = 0.0
var _capa: CanvasLayer
var _negro: ColorRect
var _banda_arriba: ColorRect
var _banda_abajo: ColorRect
var _subtitulo: Label
var _saltar: Label
var _barra_saltar: ColorRect
var _mantener: float = 0.0
var _cam: Camera2D
var _desde: Vector2
var _hacia: Vector2
var _cascaron: CascaronPickup
var _hechos: Dictionary = {}
var _terminada: bool = false
var _congelados: Array[Node] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var j: PersonajeWorm = nivel.jugador
	j.bloqueado = true
	# Los enemigos se quedan quietos mientras dura la cinematica (no se ven caminar de fondo)
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.process_mode != Node.PROCESS_MODE_DISABLED:
			e.process_mode = Node.PROCESS_MODE_DISABLED
			_congelados.append(e)
	if j.animacion != null:
		j.animacion.flip_h = false
	if j.titere != null:
		j.titere.rotation = -1.35   # tumbado sobre el altar
		j.titere.scale = Vector2(1.0, 0.7)
	# El cascaron de la entrada (el mas cercano al jugador)
	var mejor: float = INF
	for n in get_tree().get_nodes_in_group("cascarones"):
		var c: CascaronPickup = n as CascaronPickup
		if c != null and c.global_position.distance_to(j.global_position) < mejor:
			mejor = c.global_position.distance_to(j.global_position)
			_cascaron = c
	# Camara propia de la cinematica (copia los limites de la del jugador)
	_cam = Camera2D.new()
	if nivel.camara != null:
		_cam.limit_left = nivel.camara.limit_left
		_cam.limit_top = nivel.camara.limit_top
		_cam.limit_right = nivel.camara.limit_right
		_cam.limit_bottom = nivel.camara.limit_bottom
		_desde = nivel.camara.global_position
	else:
		_desde = j.global_position
	_hacia = _desde
	if _cascaron != null:
		_hacia = Vector2(_cascaron.global_position.x + 20.0, _desde.y)
	nivel.add_child(_cam)
	_cam.global_position = _desde
	_cam.make_current()
	_crear_capa()


func _crear_capa() -> void:
	_capa = CanvasLayer.new()
	_capa.layer = 30
	add_child(_capa)
	_negro = ColorRect.new()
	_negro.color = Color.BLACK
	_negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa.add_child(_negro)
	_banda_arriba = ColorRect.new()
	_banda_arriba.color = Color.BLACK
	_banda_arriba.position = Vector2.ZERO
	_banda_arriba.size = Vector2(426, 26)
	_capa.add_child(_banda_arriba)
	_banda_abajo = ColorRect.new()
	_banda_abajo.color = Color.BLACK
	_banda_abajo.position = Vector2(0, 240 - 26)
	_banda_abajo.size = Vector2(426, 26)
	_capa.add_child(_banda_abajo)
	_subtitulo = Label.new()
	_subtitulo.position = Vector2(20, 240 - 22)
	_subtitulo.size = Vector2(386, 14)
	_subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitulo.add_theme_font_size_override("font_size", 8)
	_subtitulo.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
	_subtitulo.modulate.a = 0.0
	_capa.add_child(_subtitulo)
	_saltar = Label.new()
	_saltar.text = "Manten Enter: saltar"
	_saltar.position = Vector2(426 - 96, 6)
	_saltar.size = Vector2(90, 10)
	_saltar.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_saltar.add_theme_font_size_override("font_size", 6)
	_saltar.add_theme_color_override("font_color", Color(0.6, 0.65, 0.75))
	_capa.add_child(_saltar)
	_barra_saltar = ColorRect.new()
	_barra_saltar.color = Color(0.7, 1.0, 1.0, 0.8)
	_barra_saltar.position = Vector2(426 - 96, 17)
	_barra_saltar.size = Vector2(0, 1)
	_capa.add_child(_barra_saltar)


## Ejecuta algo una sola vez cuando la linea de tiempo pasa por "en".
func _una_vez(clave: String, en: float) -> bool:
	if _t >= en and not _hechos.has(clave):
		_hechos[clave] = true
		return true
	return false


func _suave(a: float, b: float) -> float:
	return smoothstep(a, b, _t)


func _process(delta: float) -> void:
	if _terminada:
		return
	# Saltar: mantener Enter (o Espacio)
	if Input.is_action_pressed("ui_accept"):
		_mantener += delta
	else:
		_mantener = maxf(0.0, _mantener - delta * 2.0)
	_barra_saltar.size.x = 90.0 * clampf(_mantener / TIEMPO_SALTAR, 0.0, 1.0)
	if _mantener >= TIEMPO_SALTAR:
		_terminar()
		return
	_t += delta
	var j: PersonajeWorm = nivel.jugador
	if j == null or not is_instance_valid(j):
		_terminar()
		return
	var pie: Vector2 = j.global_position + Vector2(0, 19.5)

	# 0.0 - 2.0: se abre la oscuridad
	_negro.color.a = 1.0 - _suave(0.4, 2.2)
	if _una_vez("sub1", 1.2):
		_mostrar_sub("...")
	# 2.0 - 3.6: espasmos y el gusano se incorpora
	if j.titere != null:
		var espasmo: float = 0.0
		if _t > 2.0 and _t < 3.2:
			espasmo = sin(_t * 38.0) * 0.12 * (1.0 - _suave(2.0, 3.2))
		var k_arriba: float = _suave(3.0, 3.8)
		j.titere.rotation = lerpf(-1.35, 0.0, k_arriba) + espasmo
		j.titere.scale = Vector2(1.0, lerpf(0.7, 1.0, k_arriba)) * (1.0 + absf(espasmo))
	if _una_vez("burbujas1", 2.1):
		Juice.burbujas(nivel, pie + Vector2(0, -6), 6)
		Sonidos.reproducir(&"dano", -16.0, 0.0)
	if _una_vez("burbujas2", 2.8):
		Juice.burbujas(nivel, pie + Vector2(4, -8), 8)
	if _una_vez("arriba", 3.8):
		Juice.polvo(nivel, pie, 0.8)
		Sonidos.reproducir(&"salto", -10.0, 0.0)
	# 4.0 - 5.2: mira a un lado y a otro
	if j.animacion != null:
		if _t > 4.0 and _t < 4.6:
			j.animacion.flip_h = true
		elif _t >= 4.6:
			j.animacion.flip_h = false
	# 5.2 - 7.0: la camara va hacia la entrada y el cascaron brilla
	var k_ida: float = _suave(5.2, 7.0)
	var k_vuelta: float = _suave(9.0, 10.2)
	_cam.global_position = _desde.lerp(_hacia, k_ida - k_vuelta)
	if _una_vez("brillo", 6.6) and _cascaron != null and is_instance_valid(_cascaron):
		Juice.destello(nivel, _cascaron.global_position + Vector2(9, 14), Color(0.7, 0.5, 1.0), 2.6, 1.6)
		Juice.burbujas(nivel, _cascaron.global_position + Vector2(9, 20), 6)
		Sonidos.reproducir(&"cascaron", -10.0, 0.0)
	if _una_vez("sub2", 6.8):
		_mostrar_sub("En la entrada yace el cuerpo de quien te desperto.")
	if _una_vez("sub3", 8.6):
		_mostrar_sub("Su cascaron aun esta vacio...")
	# 10.2 - 11: las bandas se retiran
	var k_bandas: float = _suave(10.2, 11.0)
	_banda_arriba.position.y = -26.0 * k_bandas
	_banda_abajo.position.y = 240.0 - 26.0 + 26.0 * k_bandas
	if _t >= DURACION:
		_terminar()


func _mostrar_sub(texto: String) -> void:
	_subtitulo.text = texto
	var tw: Tween = create_tween()
	tw.tween_property(_subtitulo, "modulate:a", 1.0, 0.4)
	tw.tween_interval(1.5)
	tw.tween_property(_subtitulo, "modulate:a", 0.0, 0.4)


func _terminar() -> void:
	if _terminada:
		return
	_terminada = true
	SaveGame.intro_vista = true
	SaveGame.guardar()
	_descongelar()
	var j: PersonajeWorm = nivel.jugador
	if j != null and is_instance_valid(j):
		j.bloqueado = false
		if j.titere != null:
			j.titere.rotation = 0.0
			j.titere.scale = Vector2.ONE
		if j.animacion != null:
			j.animacion.flip_h = false
	if nivel.camara != null:
		nivel.camara.make_current()
		nivel.camara.reset_smoothing()
	if _cam != null:
		_cam.queue_free()
	nivel._mostrar_mensaje("E: poseer el cascaron de la entrada", 5.0)
	queue_free()


func _descongelar() -> void:
	for e in _congelados:
		if is_instance_valid(e):
			e.process_mode = Node.PROCESS_MODE_INHERIT
	_congelados.clear()


func _exit_tree() -> void:
	_descongelar()
