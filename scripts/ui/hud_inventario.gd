# hud_inventario.gd
# HUD de inventario al estilo Dark Souls, siempre visible y nitido (por encima del ASCII):
#  - Abajo a la izquierda: Frasco de vida (Q), Frasco de esencia (R) y el objeto rapido (F, Tab cambia).
#  - Abajo a la derecha: contador de Fragmentos de luz, con el "+N" que se suma como las almas.
#  - Avisos al recoger cosas ("+1 Frasco de vida").
# Lo crea NivelBase por codigo; no hay que tocar ninguna escena.
class_name HudInventario
extends CanvasLayer

const TAM_RANURA: float = 22.0
const BASE: Vector2 = Vector2(426, 240)

var _raiz: Control
var _ranura_vida: Control
var _ranura_esencia: Control
var _ranura_objeto: Control
var _icono_vida: Node2D
var _icono_esencia: Node2D
var _icono_objeto: Node2D
var _num_vida: Label
var _num_esencia: Label
var _num_objeto: Label
var _nombre_objeto: Label
var _contador: Label
var _suma: Label
var _avisos: VBoxContainer
var _mostrado: float = 0.0
var _suma_pendiente: int = 0
var _suma_t: float = 0.0
var _orbe: Node2D
var _t: float = 0.0
var _vida_antes: int = -1
var _esencia_antes: int = -1
var _vineta: TextureRect


func _ready() -> void:
	layer = 2
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_raiz)

	var y: float = BASE.y - TAM_RANURA - 8.0
	_ranura_vida = _ranura(Vector2(6, y), "Q")
	_ranura_esencia = _ranura(Vector2(6 + TAM_RANURA + 4, y), "R")
	_ranura_objeto = _ranura(Vector2(6 + (TAM_RANURA + 4) * 2, y), "F")
	_num_vida = _numero(_ranura_vida)
	_num_esencia = _numero(_ranura_esencia)
	_num_objeto = _numero(_ranura_objeto)
	_nombre_objeto = _etiqueta(7, Color(0.85, 0.85, 0.8))
	_nombre_objeto.position = _ranura_objeto.position + Vector2(TAM_RANURA + 4, 6)
	_raiz.add_child(_nombre_objeto)
	var tab: Label = _etiqueta(6, Color(0.6, 0.6, 0.6))
	tab.text = "Tab: cambiar"
	tab.position = _ranura_objeto.position + Vector2(TAM_RANURA + 4, -4)
	_raiz.add_child(tab)

	# Contador de fragmentos (abajo a la derecha)
	_orbe = IconosObjetos.orbe_luz(3.0)
	_orbe.position = Vector2(BASE.x - 62, BASE.y - 14)
	_raiz.add_child(_orbe)
	_contador = _etiqueta(10, Color(1.0, 0.95, 0.8))
	_contador.position = Vector2(BASE.x - 54, BASE.y - 22)
	_contador.size = Vector2(48, 14)
	_contador.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_raiz.add_child(_contador)
	_suma = _etiqueta(8, Color(1.0, 0.85, 0.45))
	_suma.position = Vector2(BASE.x - 54, BASE.y - 34)
	_suma.size = Vector2(48, 12)
	_suma.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_suma.modulate.a = 0.0
	_raiz.add_child(_suma)

	_avisos = VBoxContainer.new()
	_avisos.position = Vector2(6, y - 46)
	_avisos.size = Vector2(160, 40)
	_avisos.alignment = BoxContainer.ALIGNMENT_END
	_avisos.add_theme_constant_override("separation", 0)
	_avisos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(_avisos)

	# Vinieta roja que late cuando queda poca vida (por debajo del 30%)
	var g: Gradient = Gradient.new()
	g.set_color(0, Color(0.6, 0.0, 0.05, 0.0))
	g.add_point(0.78, Color(0.6, 0.0, 0.05, 0.0))
	g.set_color(1, Color(0.6, 0.0, 0.05, 0.38))   # mas discreta: solo los bordes
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.05, 0.5)
	tex.width = 128
	tex.height = 72
	_vineta = TextureRect.new()
	_vineta.texture = tex
	_vineta.stretch_mode = TextureRect.STRETCH_SCALE
	_vineta.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vineta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vineta.modulate.a = 0.0
	_raiz.add_child(_vineta)
	_raiz.move_child(_vineta, 0)

	_mostrado = float(Inventario.fragmentos)
	Inventario.cambiado.connect(_refrescar)
	Inventario.fragmentos_cambiados.connect(_on_fragmentos)
	Inventario.aviso.connect(avisar)
	InGameData.forma_cambiada.connect(func(_f: FormaStats.Forma) -> void: _refrescar())
	_refrescar()


# ---------- Construccion ----------

func _etiqueta(tam: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _ranura(pos: Vector2, tecla: String) -> Control:
	var p: Panel = Panel.new()
	var caja: StyleBoxFlat = StyleBoxFlat.new()
	caja.bg_color = Color(0.03, 0.03, 0.06, 0.72)
	caja.border_color = Color(0.72, 0.62, 0.4, 0.9)   # marco dorado apagado
	caja.set_border_width_all(1)
	caja.set_corner_radius_all(2)
	p.add_theme_stylebox_override("panel", caja)
	p.position = pos
	p.size = Vector2(TAM_RANURA, TAM_RANURA)
	p.pivot_offset = p.size * 0.5
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(p)
	var t: Label = _etiqueta(6, Color(0.95, 0.9, 0.7))
	t.text = tecla
	t.position = Vector2(1, -3)
	p.add_child(t)
	return p


func _numero(ranura: Control) -> Label:
	var n: Label = _etiqueta(8, Color.WHITE)
	n.position = Vector2(TAM_RANURA - 9, TAM_RANURA - 12)
	n.size = Vector2(9, 10)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ranura.add_child(n)
	return n


func _poner_icono(ranura: Control, viejo: Node2D, nuevo: Node2D) -> Node2D:
	if viejo != null:
		viejo.queue_free()
	nuevo.position = Vector2(TAM_RANURA * 0.5, TAM_RANURA * 0.5 + 1)
	ranura.add_child(nuevo)
	ranura.move_child(nuevo, 0)
	return nuevo


# ---------- Actualizacion ----------

func _refrescar() -> void:
	var fv: int = Inventario.frascos_vida
	var fe: int = Inventario.frascos_esencia
	_icono_vida = _poner_icono(_ranura_vida, _icono_vida, IconosObjetos.frasco(false, fv <= 0))
	_icono_esencia = _poner_icono(_ranura_esencia, _icono_esencia, IconosObjetos.frasco(true, fe <= 0))
	_num_vida.text = str(fv)
	_num_esencia.text = str(fe)
	# El parasito no tiene esencia: su frasco se ve apagado
	_ranura_esencia.modulate = Color(1, 1, 1, 0.45) if InGameData.esencia_max <= 0.0 else Color.WHITE
	var id: String = Inventario.objeto_seleccionado()
	var n: int = Inventario.cantidad(id)
	if n > 0:
		_icono_objeto = _poner_icono(_ranura_objeto, _icono_objeto, IconosObjetos.objeto(id))
		_num_objeto.text = str(n)
		_nombre_objeto.text = String((Inventario.OBJETOS[id] as Dictionary)["nombre"])
	else:
		if _icono_objeto != null:
			_icono_objeto.queue_free()
			_icono_objeto = null
		_num_objeto.text = ""
		_nombre_objeto.text = "(sin objetos)"
	if _vida_antes >= 0 and fv != _vida_antes:
		_pulso(_ranura_vida)
	if _esencia_antes >= 0 and fe != _esencia_antes:
		_pulso(_ranura_esencia)
	_vida_antes = fv
	_esencia_antes = fe


func _pulso(c: Control) -> void:
	c.scale = Vector2(1.3, 1.3)
	create_tween().tween_property(c, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_fragmentos(total: int, delta: int) -> void:
	if delta > 0:
		# Como las almas: el "+N" se acumula arriba y luego se suma al total
		_suma_pendiente += delta
		_suma.text = "+%d" % _suma_pendiente
		_suma.modulate.a = 1.0
		_suma_t = 1.0
	elif delta < 0 or total == 0:
		_mostrado = float(total)
		_suma_pendiente = 0
		_suma.modulate.a = 0.0
	_pulso_orbe()


func _pulso_orbe() -> void:
	_orbe.scale = Vector2(1.6, 1.6)
	create_tween().tween_property(_orbe, "scale", Vector2.ONE, 0.3)


func avisar(texto: String) -> void:
	var l: Label = _etiqueta(7, Color(1.0, 0.95, 0.8))
	l.text = texto
	_avisos.add_child(l)
	while _avisos.get_child_count() > 3:
		_avisos.get_child(0).free()
	var tw: Tween = l.create_tween()
	tw.tween_interval(1.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)


func _process(delta: float) -> void:
	_t += delta
	_orbe.rotation = 0.0
	_orbe.modulate = Color(1, 1, 1, 0.85 + 0.15 * sin(_t * 2.0))
	if _suma_t > 0.0:
		_suma_t -= delta
		if _suma_t <= 0.0:
			_suma_pendiente = 0
			create_tween().tween_property(_suma, "modulate:a", 0.0, 0.3)
	# El total sube contando, no de golpe
	var real: float = float(Inventario.fragmentos)
	if _suma_t <= 0.0 or real < _mostrado:
		_mostrado = move_toward(_mostrado, real, maxf(40.0, absf(real - _mostrado) * 4.0) * delta)
	_contador.text = str(int(round(_mostrado)))
	var poca: bool = InGameData.vida > 0 and float(InGameData.vida) <= float(InGameData.vida_max) * 0.25
	var objetivo: float = (0.4 + 0.15 * sin(_t * 2.5)) if poca else 0.0
	_vineta.modulate.a = move_toward(_vineta.modulate.a, objetivo, delta * 2.0)
