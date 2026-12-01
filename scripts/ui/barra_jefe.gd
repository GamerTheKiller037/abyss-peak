# barra_jefe.gd
# Barra de vida del jefe abajo de la pantalla (estilo Dark Souls / Hollow Knight):
#  - aparece al cruzar la niebla con el nombre del jefe que se desvanece hacia dentro,
#  - marco biselado, relleno rojo con brillo y "rastro" claro del dano que baja con retraso,
#  - tiembla un poco con cada golpe y, al vencerlo, destello + "VENCIDO" y se desvanece.
# Se crea por codigo desde nivel_base.gd (BarraJefe.mostrar). Va en una CanvasLayer sobre el ASCII.
class_name BarraJefe
extends CanvasLayer

const ANCHO: float = 250.0
const ALTO: float = 5.0
const Y: float = 229.0

var jefe: EnemigoMarino
var _lienzo: Control
var _nombre: Label
var _vencido: Label
var _t: float = 0.0
var _rastro: float = 1.0
var _espera: float = 0.0
var _vida_ant: int = -1
var _temblor: float = 0.0
var _destello: float = 0.0
var _terminando: bool = false


## Crea la barra para `j` como hija de `padre` (el nivel). Si ya hay una, no hace nada.
static func mostrar(padre: Node, j: EnemigoMarino) -> BarraJefe:
	if j == null or not is_instance_valid(j):
		return null
	for n in padre.get_tree().get_nodes_in_group("barra_jefe"):
		return n as BarraJefe
	var b: BarraJefe = BarraJefe.new()
	b.jefe = j
	padre.add_child(b)
	return b


func _ready() -> void:
	add_to_group("barra_jefe")
	layer = 3   # por encima del ASCII: nitida
	_lienzo = Control.new()
	_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lienzo.draw.connect(_dibujar)
	_lienzo.modulate.a = 0.0
	add_child(_lienzo)
	var vista: Vector2 = Vector2(426, 240)
	_nombre = _etiqueta(String(jefe.datos.get("nombre", "Guardian")).to_upper(), 9, Color(0.95, 0.9, 0.8))
	_nombre.position = Vector2((vista.x - ANCHO) * 0.5, Y - 12.0)
	_lienzo.add_child(_nombre)
	_vencido = _etiqueta("ENEMIGO VENCIDO", 16, Color(1.0, 0.85, 0.5))
	_vencido.size = Vector2(vista.x, 24)
	_vencido.position = Vector2(0, 96)
	_vencido.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vencido.modulate.a = 0.0
	_vencido.pivot_offset = _vencido.size * 0.5
	add_child(_vencido)
	_vida_ant = jefe.vida
	_rastro = _fraccion()
	jefe.derrotado.connect(_on_derrotado)
	# Entrada: fundido de la barra y el nombre se "cierra" desde letras separadas
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(_lienzo, "modulate:a", 1.0, 0.8)
	tw.tween_method(_espaciar, 6.0, 1.0, 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _espaciar(v: float) -> void:
	if _nombre == null:
		return
	var f: Font = _nombre.get_theme_font("font")
	var fv: FontVariation = FontVariation.new()
	fv.base_font = f if not (f is FontVariation) else (f as FontVariation).base_font
	fv.spacing_glyph = int(round(v))
	_nombre.add_theme_font_override("font", fv)


func _etiqueta(texto: String, tam: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _fraccion() -> float:
	if jefe == null or not is_instance_valid(jefe) or jefe.vida_max <= 0:
		return 0.0
	return clampf(float(jefe.vida) / float(jefe.vida_max), 0.0, 1.0)


func _process(delta: float) -> void:
	_t += delta
	var f: float = _fraccion()
	if jefe != null and is_instance_valid(jefe) and jefe.vida != _vida_ant:
		if jefe.vida < _vida_ant:
			_temblor = 0.18
			_espera = 0.45
		_vida_ant = jefe.vida
	if _espera > 0.0:
		_espera -= delta
	elif _rastro > f:
		_rastro = maxf(f, _rastro - delta * 0.6)
	if _rastro < f:
		_rastro = f
	_temblor = maxf(0.0, _temblor - delta)
	_destello = maxf(0.0, _destello - delta * 1.5)
	_lienzo.queue_redraw()


func _dibujar() -> void:
	var x0: float = (426.0 - ANCHO) * 0.5
	var sac: Vector2 = Vector2.ZERO
	if _temblor > 0.0:
		sac = Vector2(randf_range(-1.0, 1.0), randf_range(-0.6, 0.6)) * (_temblor / 0.18) * 1.5
	var r: Rect2 = Rect2(Vector2(x0, Y) + sac, Vector2(ANCHO, ALTO))
	# Marco biselado con puntas
	_lienzo.draw_rect(r.grow(2.0), Color(0.08, 0.07, 0.07, 0.9))
	_lienzo.draw_rect(r.grow(1.0), Color(0.55, 0.5, 0.42), false, 1.0)
	for lado in [-1.0, 1.0]:
		var cx: float = r.position.x - 4.0 if lado < 0.0 else r.end.x + 4.0
		var cy: float = r.position.y + ALTO * 0.5
		_lienzo.draw_colored_polygon(PackedVector2Array([
			Vector2(cx - 3.0 * lado, cy - 3.0), Vector2(cx + 2.0 * lado, cy), Vector2(cx - 3.0 * lado, cy + 3.0)]),
			Color(0.7, 0.62, 0.48))
	_lienzo.draw_rect(r, Color(0.16, 0.04, 0.05))
	var f: float = _fraccion()
	# Rastro del dano (claro) y relleno (rojo con brillo arriba)
	if _rastro > f:
		_lienzo.draw_rect(Rect2(r.position, Vector2(ANCHO * _rastro, ALTO)), Color(1.0, 0.85, 0.6, 0.85))
	if f > 0.0:
		var pulso: float = 0.08 * sin(_t * 3.0)
		_lienzo.draw_rect(Rect2(r.position, Vector2(ANCHO * f, ALTO)), Color(0.72 + pulso, 0.1, 0.12))
		_lienzo.draw_rect(Rect2(r.position, Vector2(ANCHO * f, 1.5)), Color(1.0, 0.5, 0.4, 0.75))
		# Brillo que recorre la barra
		var bx: float = fmod(_t * 60.0, ANCHO * 1.5)
		if bx < ANCHO * f:
			_lienzo.draw_rect(Rect2(r.position + Vector2(bx, 0), Vector2(minf(10.0, ANCHO * f - bx), ALTO)), Color(1, 0.8, 0.7, 0.18))
	if _destello > 0.0:
		_lienzo.draw_rect(r.grow(3.0), Color(1.0, 0.95, 0.8, _destello * 0.8))


func _on_derrotado(_e: EnemigoMarino) -> void:
	if _terminando:
		return
	_terminando = true
	_destello = 1.0
	_rastro = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(_vencido, "modulate:a", 1.0, 0.6).set_delay(0.6)
	tw.parallel().tween_property(_vencido, "scale", Vector2.ONE, 0.6).from(Vector2(1.15, 1.15)).set_delay(0.6)
	tw.tween_interval(1.8)
	tw.tween_property(_vencido, "modulate:a", 0.0, 1.0)
	tw.parallel().tween_property(_lienzo, "modulate:a", 0.0, 1.0)
	tw.tween_callback(queue_free)
