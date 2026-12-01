# tienda.gd
# Panel de compra del mercader. Pausa el juego mientras esta abierto.
# Flechas / W-S para elegir, Enter / Espacio para comprar, Esc para salir.
class_name Tienda
extends CanvasLayer

var mercader: Mercader
var frase: String = ""

const ARTICULOS: Array[String] = ["frasco_vida", "frasco_esencia", "cuchillo_coral", "bomba_tinta",
	"alga_curativa", "perla_aliento"]

var _botones: Array[Button] = []
var _desc: Label
var _saldo: Label
var _foco: int = 0


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	var fondo: ColorRect = ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.55)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var caja: PanelContainer = PanelContainer.new()
	var estilo: StyleBoxFlat = MenuEstilo.caja()
	estilo.border_color = Color(1.0, 0.8, 0.45, 0.8)
	caja.add_theme_stylebox_override("panel", estilo)
	caja.position = Vector2(83, 22)
	caja.custom_minimum_size = Vector2(260, 0)
	add_child(caja)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	caja.add_child(v)
	var t: Label = MenuEstilo.titulo("MERCADER", 12)
	t.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	v.add_child(t)
	var f: Label = MenuEstilo.etiqueta("\"" + frase + "\"", 7)
	f.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	f.add_theme_color_override("font_color", Color(0.75, 0.75, 0.85))
	v.add_child(f)
	for i in ARTICULOS.size():
		var b: Button = MenuEstilo.boton("", 8)
		b.custom_minimum_size = Vector2(244, 13)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var idx: int = i
		b.pressed.connect(func() -> void: comprar(idx))
		b.focus_entered.connect(func() -> void:
			_foco = idx
			_actualizar())
		v.add_child(b)
		_botones.append(b)
	var salir: Button = MenuEstilo.boton("Salir (Esc)", 8)
	salir.custom_minimum_size = Vector2(244, 13)
	salir.pressed.connect(cerrar)
	v.add_child(salir)
	_desc = MenuEstilo.etiqueta("", 7)
	_desc.custom_minimum_size = Vector2(244, 10)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_desc)
	_saldo = MenuEstilo.etiqueta("", 8)
	_saldo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_saldo.add_theme_color_override("font_color", IconosObjetos.COLOR_LUZ)
	v.add_child(_saldo)
	_actualizar()
	_botones[0].grab_focus.call_deferred()


func _nombre(clave: String) -> String:
	if clave == "frasco_vida":
		return "Frasco de vida"
	if clave == "frasco_esencia":
		return "Frasco de esencia"
	return String((Inventario.OBJETOS[clave] as Dictionary)["nombre"])


func _tiene(clave: String) -> String:
	if clave == "frasco_vida":
		return "%d/%d" % [Inventario.frascos_vida, Inventario.MAX_FRASCOS_VIDA]
	if clave == "frasco_esencia":
		return "%d/%d" % [Inventario.frascos_esencia, Inventario.MAX_FRASCOS_ESENCIA]
	return "%d/%d" % [Inventario.cantidad(clave), int((Inventario.OBJETOS[clave] as Dictionary)["max"])]


func _actualizar() -> void:
	for i in ARTICULOS.size():
		var c: String = ARTICULOS[i]
		var p: int = mercader.precio(c) if mercader != null else 0
		_botones[i].text = "%-20s %6s   %5d luz" % [_nombre(c), _tiene(c), p]
		_botones[i].modulate = Color.WHITE if Inventario.fragmentos >= p else Color(0.6, 0.6, 0.65)
	var clave: String = ARTICULOS[clampi(_foco, 0, ARTICULOS.size() - 1)]
	if clave == "frasco_vida":
		_desc.text = "Cura %d de vida. Se rellena en los altares (minimo %d)." % [Inventario.CURA_FRASCO_VIDA, Inventario.MINIMO_ALTAR_VIDA]
	elif clave == "frasco_esencia":
		_desc.text = "Recupera %d de esencia del cascaron." % int(Inventario.RECARGA_FRASCO_ESENCIA)
	else:
		_desc.text = String((Inventario.OBJETOS[clave] as Dictionary)["desc"])
	_saldo.text = "Fragmentos de luz: %d" % Inventario.fragmentos


func comprar(i: int) -> bool:
	var clave: String = ARTICULOS[i]
	var p: int = mercader.precio(clave) if mercader != null else 0
	if Inventario.fragmentos < p:
		_rechazo("No te alcanza la luz.")
		return false
	var ok: bool = false
	if clave == "frasco_vida" or clave == "frasco_esencia":
		ok = Inventario.agregar_frasco(clave == "frasco_esencia")
	else:
		ok = Inventario.agregar_objeto(clave, 1)
	if not ok:
		_rechazo("Ya llevas el maximo.")
		return false
	Inventario.gastar_fragmentos(p)
	Sonidos.reproducir(&"fragmento", -4.0, 0.0)
	_actualizar()
	_desc.text = "Comprado: " + _nombre(clave)
	return true


func _rechazo(texto: String) -> void:
	Sonidos.reproducir(&"ui_mover", -2.0, 0.0)
	_desc.text = texto
	var tw: Tween = create_tween()
	tw.tween_property(_saldo, "modulate", Color(1, 0.3, 0.3), 0.06)
	tw.tween_property(_saldo, "modulate", Color.WHITE, 0.4)


func cerrar() -> void:
	get_tree().paused = false
	queue_free()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		cerrar()
