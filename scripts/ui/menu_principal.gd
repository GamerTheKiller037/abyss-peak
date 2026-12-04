# menu_principal.gd
# Menu principal de Abyss Peak, construido por codigo:
#  - Fondo animado del oceano (rayos de luz, algas, plancton y siluetas lejanas) que SI pasa por el ASCII.
#  - Titulo y botones nitidos encima (CanvasLayer 5, sin ASCII).
#  - Nuevo juego / Cargar partida (3 espacios) / Opciones / Salir.
extends Node2D

const NOMBRES_NIVEL: Array[String] = ["Refugio en Ruinas", "El Abismo", "Bosque de Algas", "La Superficie"]
const NOMBRES_FORMA: Array[String] = ["Parasito", "Cascaron 1", "Cascaron 2", "Cascaron 3"]
const ASCII: PackedScene = preload("res://escenas/efectos/ascii_post.tscn")

var _ui: Control
var _principal: VBoxContainer
var _espacios: PanelContainer
var _lista_espacios: VBoxContainer
var _titulo_espacios: Label
var _opciones: PanelOpciones
var _cabecera: Array[Control] = []
var _modo_nuevo: bool = true
var _confirmar: int = -1
var _borrar_pendiente: int = -1   # espacio que se va a borrar (pide confirmacion)
var _boton_cargar: Button

var _rayos: Array[Polygon2D] = []
var _algas: Array[Line2D] = []
var _siluetas: Array[Polygon2D] = []
var _t: float = 0.0
var _titulo: Label
var _halo: Label
var _leviatan: Node2D


func _ready() -> void:
	get_tree().paused = false
	RenderingServer.set_default_clear_color(Color(0.01, 0.02, 0.05))
	_crear_oceano()
	var ascii: AsciiPost = ASCII.instantiate() as AsciiPost
	ascii.tinte = Color(0.85, 0.95, 1.15)
	add_child(ascii)
	_crear_ui()
	Sonidos.musica_zona(-1)


# ---------- Fondo animado ----------

func _crear_oceano() -> void:
	var fondo: Polygon2D = Polygon2D.new()
	fondo.polygon = PackedVector2Array([Vector2(0, 0), Vector2(426, 0), Vector2(426, 240), Vector2(0, 240)])
	fondo.vertex_colors = PackedColorArray([Color(0.12, 0.3, 0.45), Color(0.12, 0.3, 0.45),
		Color(0.01, 0.03, 0.08), Color(0.01, 0.03, 0.08)])
	add_child(fondo)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4
	for i in 6:
		var r: Polygon2D = Polygon2D.new()
		var x: float = 30.0 + i * 70.0 + rng.randf_range(-15, 15)
		r.polygon = PackedVector2Array([Vector2(x - 6, -10), Vector2(x + 10, -10), Vector2(x + 60, 250), Vector2(x + 20, 250)])
		r.color = Color(0.6, 0.9, 1.0, 0.10)
		add_child(r)
		_rayos.append(r)
	for i in 9:
		var s: Polygon2D = Polygon2D.new()
		s.polygon = TitereMarino.pts([0, 0, 10, -3, 18, 0, 10, 3, 0, 0, -6, -4, -6, 4])
		s.color = Color(0.05, 0.12, 0.2, 0.9)
		s.position = Vector2(rng.randf_range(0, 426), rng.randf_range(40, 170))
		s.scale = Vector2.ONE * rng.randf_range(0.6, 1.6)
		s.set_meta(&"vel", rng.randf_range(6.0, 16.0))
		add_child(s)
		_siluetas.append(s)
	for i in 14:
		var a: Line2D = Line2D.new()
		var x2: float = rng.randf_range(0, 426)
		var alto: float = rng.randf_range(50, 120)
		var pts: PackedVector2Array = PackedVector2Array()
		for k in 8:
			pts.append(Vector2(0, -alto * k / 7.0))
		a.points = pts
		a.position = Vector2(x2, 242)
		a.width = rng.randf_range(2.0, 4.0)
		a.default_color = Color(0.1, rng.randf_range(0.35, 0.55), 0.3)
		a.set_meta(&"fase", rng.randf() * TAU)
		add_child(a)
		_algas.append(a)
	var plancton: CPUParticles2D = CPUParticles2D.new()
	plancton.amount = 70
	plancton.lifetime = 9.0
	plancton.preprocess = 9.0
	plancton.position = Vector2(213, 250)
	plancton.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	plancton.emission_rect_extents = Vector2(230, 10)
	plancton.direction = Vector2(0, -1)
	plancton.spread = 25.0
	plancton.gravity = Vector2(0, -3)
	plancton.initial_velocity_min = 6.0
	plancton.initial_velocity_max = 20.0
	plancton.scale_amount_min = 1.0
	plancton.scale_amount_max = 2.0
	plancton.color = Color(0.75, 0.95, 1.0, 0.7)
	add_child(plancton)
	# Burbujas grandes que suben bamboleandose
	var burbujas: CPUParticles2D = CPUParticles2D.new()
	burbujas.amount = 26
	burbujas.lifetime = 7.0
	burbujas.preprocess = 7.0
	burbujas.position = Vector2(213, 250)
	burbujas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	burbujas.emission_rect_extents = Vector2(220, 4)
	burbujas.direction = Vector2(0, -1)
	burbujas.spread = 8.0
	burbujas.gravity = Vector2(0, -6)
	burbujas.initial_velocity_min = 18.0
	burbujas.initial_velocity_max = 40.0
	burbujas.tangential_accel_min = -10.0
	burbujas.tangential_accel_max = 10.0
	burbujas.scale_amount_min = 1.5
	burbujas.scale_amount_max = 4.0
	var gb: Gradient = Gradient.new()
	gb.set_color(0, Color(0.85, 0.97, 1.0, 0.0))
	gb.add_point(0.15, Color(0.85, 0.97, 1.0, 0.75))
	gb.set_color(1, Color(0.85, 0.97, 1.0, 0.0))
	burbujas.color_ramp = gb
	add_child(burbujas)
	# Motas que brillan (bioluminiscencia) y nieve marina que cae despacio
	var motas: CPUParticles2D = CPUParticles2D.new()
	motas.amount = 40
	motas.lifetime = 6.0
	motas.preprocess = 6.0
	motas.position = Vector2(213, 120)
	motas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motas.emission_rect_extents = Vector2(220, 120)
	motas.gravity = Vector2(0, 2)
	motas.initial_velocity_min = 1.0
	motas.initial_velocity_max = 5.0
	motas.spread = 180.0
	motas.scale_amount_min = 1.0
	motas.scale_amount_max = 2.0
	var gm: Gradient = Gradient.new()
	gm.set_color(0, Color(0.4, 1.0, 0.9, 0.0))
	gm.add_point(0.5, Color(0.5, 1.0, 0.9, 0.9))
	gm.set_color(1, Color(0.4, 1.0, 0.9, 0.0))
	motas.color_ramp = gm
	add_child(motas)
	# Un banco de peces pequenos que cruza de vez en cuando
	for i in 12:
		var pez: Polygon2D = Polygon2D.new()
		pez.polygon = TitereMarino.pts([0, 0, 4, -1.5, 7, 0, 4, 1.5, 0, 0, -2, -1.5, -2, 1.5])
		pez.color = Color(0.55, 0.8, 0.9, 0.7)
		pez.position = Vector2(-60.0 - rng.randf_range(0, 50), 150.0 + rng.randf_range(-16, 16))
		pez.set_meta(&"vel", 30.0)
		pez.set_meta(&"banco", true)
		add_child(pez)
		_siluetas.append(pez)
	_crear_leviatan()
	var luz: PointLight2D = PointLight2D.new()
	luz.texture = GeneradorTiles.textura_luz()
	luz.position = Vector2(213, 20)
	luz.texture_scale = 8.0
	luz.energy = 0.8
	luz.color = Color(0.6, 0.9, 1.0)
	add_child(luz)


## Silueta enorme y lejana que cruza el fondo muy despacio cada minuto (le da escala al abismo).
func _crear_leviatan() -> void:
	_leviatan = Node2D.new()
	var cuerpo: Polygon2D = Polygon2D.new()
	var pts: PackedVector2Array = PackedVector2Array()
	for i in 17:
		var t: float = float(i) / 16.0
		pts.append(Vector2(lerpf(-150, 150, t), -sin(PI * pow(t, 0.7)) * 26.0))
	for i in range(16, -1, -1):
		var t2: float = float(i) / 16.0
		pts.append(Vector2(lerpf(-150, 150, t2), sin(PI * pow(t2, 0.7)) * 18.0))
	cuerpo.polygon = pts
	cuerpo.color = Color(0.02, 0.06, 0.11, 0.85)
	_leviatan.add_child(cuerpo)
	var cola: Polygon2D = Polygon2D.new()
	cola.polygon = TitereMarino.pts([-145, 0, -185, -26, -175, 0, -185, 22])
	cola.color = cuerpo.color
	_leviatan.add_child(cola)
	var aleta: Polygon2D = Polygon2D.new()
	aleta.polygon = TitereMarino.pts([20, -20, -10, -46, -30, -18])
	aleta.color = cuerpo.color
	_leviatan.add_child(aleta)
	var ojo: Polygon2D = Polygon2D.new()
	ojo.polygon = TitereMarino.elipse(2.0, 1.4, 8, Vector2(118, -6))
	ojo.color = Color(0.6, 1.0, 0.9, 0.55)
	_leviatan.add_child(ojo)
	_leviatan.position = Vector2(-260, 110)
	_leviatan.scale = Vector2(0.8, 0.8)
	add_child(_leviatan)
	# Va detras de rayos, peces y algas
	move_child(_leviatan, 1)


func _process(delta: float) -> void:
	_t += delta
	if _leviatan != null:
		_leviatan.position.x += 9.0 * delta
		_leviatan.position.y = 110.0 + sin(_t * 0.25) * 10.0
		_leviatan.rotation = sin(_t * 0.25 + 1.2) * 0.03
		if _leviatan.position.x > 720.0:
			_leviatan.position.x = -300.0
	if _titulo != null:
		# Titulo que flota y un halo que respira detras
		_titulo.position.y = 22.0 + sin(_t * 1.1) * 1.5
		_halo.position.y = _titulo.position.y
		_halo.modulate.a = 0.35 + 0.25 * sin(_t * 1.7)
	for i in _rayos.size():
		_rayos[i].color.a = 0.07 + 0.05 * sin(_t * 0.6 + i * 1.7)
	for s in _siluetas:
		s.position.x += float(s.get_meta(&"vel")) * delta
		s.position.y += sin(_t + s.position.x * 0.02) * 0.05
		if s.position.x > 450.0:
			s.position.x = -30.0 if not s.has_meta(&"banco") else -200.0 - randf_range(0, 40)
	for a in _algas:
		var f: float = float(a.get_meta(&"fase"))
		var pts: PackedVector2Array = a.points
		for k in pts.size():
			var alto: float = pts[k].y
			pts[k].x = sin(_t * 1.2 + f + alto * 0.04) * (k * 1.2)
		a.points = pts


# ---------- Interfaz ----------

func _crear_ui() -> void:
	var capa: CanvasLayer = CanvasLayer.new()
	capa.layer = 5
	add_child(capa)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.add_child(_ui)

	# Halo: el mismo titulo con un contorno grueso y difuso detras
	_halo = MenuEstilo.titulo("ABYSS PEAK", 30)
	_halo.add_theme_color_override("font_color", Color(0.3, 0.9, 1.0, 0.0))
	_halo.add_theme_constant_override("outline_size", 14)
	_halo.add_theme_color_override("font_outline_color", Color(0.15, 0.7, 0.85, 0.35))
	_halo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	_halo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_halo.position = Vector2(-120, 22)
	_halo.size = Vector2(240, 40)
	_ui.add_child(_halo)
	var titulo: Label = MenuEstilo.titulo("ABYSS PEAK", 30)
	titulo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	titulo.position = Vector2(-120, 22)
	titulo.size = Vector2(240, 40)
	_ui.add_child(titulo)
	_titulo = titulo
	var lema: Label = MenuEstilo.etiqueta("Asciende desde la fosa. Reclama la luz.", 8)
	lema.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lema.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	lema.offset_top = 60.0
	lema.offset_bottom = 72.0
	_ui.add_child(lema)
	var sep: MarcoAbisal = MarcoAbisal.separador(200.0)
	sep.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sep.position = Vector2(-100, 73)
	sep.size = Vector2(200, 7)
	_ui.add_child(sep)
	_cabecera = [titulo, lema, _halo, sep]

	_principal = VBoxContainer.new()
	_principal.add_theme_constant_override("separation", 4)
	_principal.set_anchors_preset(Control.PRESET_CENTER)
	_principal.position = Vector2(-60, -18)
	_ui.add_child(_principal)
	var hay_partidas: bool = SaveGame.existe(0) or SaveGame.existe(1) or SaveGame.existe(2)
	_agregar_boton(_principal, "Nuevo juego", func() -> void: _abrir_espacios(true))
	var cargar: Button = _agregar_boton(_principal, "Cargar partida", func() -> void: _abrir_espacios(false))
	cargar.disabled = not hay_partidas
	_boton_cargar = cargar
	_agregar_boton(_principal, "Opciones", _abrir_opciones)
	_agregar_boton(_principal, "Salir", func() -> void: get_tree().quit())
	# Marco ornamentado alrededor de los botones (sigue al VBox y se oculta con el)
	var marco: MarcoAbisal = MarcoAbisal.new()
	marco.objetivo = _principal
	marco.margen = 8.0
	_ui.add_child(marco)
	var beta: Label = MenuEstilo.etiqueta("beta  -  v0.10", 7)
	beta.add_theme_color_override("font_color", Color(0.5, 0.75, 0.85, 0.7))
	beta.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	beta.offset_left = 4.0
	beta.offset_top = -12.0
	beta.offset_bottom = -2.0
	_ui.add_child(beta)

	_espacios = PanelContainer.new()
	_espacios.add_theme_stylebox_override("panel", MenuEstilo.caja())
	_espacios.set_anchors_preset(Control.PRESET_CENTER)
	_espacios.position = Vector2(-146, -45)
	_espacios.visible = false
	_ui.add_child(_espacios)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	_espacios.add_child(vb)
	_titulo_espacios = MenuEstilo.titulo("NUEVO JUEGO", 12)
	vb.add_child(_titulo_espacios)
	vb.add_child(MarcoAbisal.separador(180.0))
	MarcoAbisal.enmarcar(_espacios)
	_lista_espacios = VBoxContainer.new()
	_lista_espacios.add_theme_constant_override("separation", 3)
	vb.add_child(_lista_espacios)
	_agregar_boton(vb, "Volver", _volver_principal)

	_opciones = PanelOpciones.new()
	_opciones.set_anchors_preset(Control.PRESET_CENTER)
	_opciones.position = Vector2(-150, -75)
	_opciones.visible = false
	_opciones.cerrado.connect(_volver_principal)
	_ui.add_child(_opciones)

	var ayuda: Label = MenuEstilo.etiqueta("Flechas / raton para elegir   Enter: aceptar   Esc: volver", 7)
	ayuda.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	ayuda.offset_top = -14.0
	ayuda.offset_bottom = -4.0
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ui.add_child(ayuda)

	(_principal.get_child(0) as Button).grab_focus.call_deferred()


func _agregar_boton(padre: Control, texto: String, accion: Callable) -> Button:
	var b: Button = MenuEstilo.boton(texto)
	b.pressed.connect(func() -> void:
		Sonidos.reproducir(&"ui_aceptar", -4.0, 0.0)
		accion.call())
	padre.add_child(b)
	return b


func _abrir_espacios(nuevo: bool) -> void:
	_modo_nuevo = nuevo
	_confirmar = -1
	_borrar_pendiente = -1
	_titulo_espacios.text = "NUEVO JUEGO" if nuevo else "CARGAR PARTIDA"
	_principal.visible = false
	_espacios.visible = true
	for c in _cabecera: c.visible = true
	_refrescar_espacios()


func _refrescar_espacios() -> void:
	for h in _lista_espacios.get_children():
		h.queue_free()
	if _borrar_pendiente >= 0:
		_mostrar_confirmar_borrado(_borrar_pendiente)
		return
	var primero: Button = null
	for i in SaveGame.NUM_ESPACIOS:
		var d: Dictionary = SaveGame.resumen(i)
		var texto: String = "Espacio %d  -  Vacio" % (i + 1)
		if not d.is_empty():
			var min_jugados: int = int(float(d.get("tiempo", 0.0)) / 60.0)
			texto = "Espacio %d  -  %s  -  %s  -  %d min" % [i + 1,
				NOMBRES_NIVEL[clampi(int(d.get("nivel", 0)), 0, 3)],
				NOMBRES_FORMA[clampi(int(d.get("forma", 0)), 0, 3)], min_jugados]
		if _confirmar == i:
			texto = "Pulsa otra vez para SOBRESCRIBIR el espacio %d" % (i + 1)
		var fila: HBoxContainer = HBoxContainer.new()
		fila.add_theme_constant_override("separation", 3)
		var b: Button = MenuEstilo.boton(texto, 8)
		b.custom_minimum_size = Vector2(230, 18)
		b.disabled = not _modo_nuevo and d.is_empty()
		b.pressed.connect(_elegir_espacio.bind(i, d.is_empty()))
		fila.add_child(b)
		# Boton para borrar la partida (pide confirmacion)
		var borrar: Button = MenuEstilo.boton("Borrar", 8)
		borrar.custom_minimum_size = Vector2(44, 18)
		borrar.add_theme_color_override("font_color", Color(1.0, 0.55, 0.5))
		borrar.add_theme_color_override("font_focus_color", Color(1.0, 0.7, 0.6))
		borrar.add_theme_color_override("font_hover_color", Color(1.0, 0.7, 0.6))
		borrar.disabled = d.is_empty()
		borrar.focus_mode = Control.FOCUS_NONE if d.is_empty() else Control.FOCUS_ALL
		borrar.pressed.connect(_pedir_borrado.bind(i))
		fila.add_child(borrar)
		_lista_espacios.add_child(fila)
		if primero == null and not b.disabled:
			primero = b
	if primero != null:
		primero.grab_focus.call_deferred()


func _pedir_borrado(i: int) -> void:
	Sonidos.reproducir(&"ui_aceptar", -4.0, 0.0)
	_confirmar = -1
	_borrar_pendiente = i
	_refrescar_espacios()


## Panel de confirmacion dentro de la lista de espacios: "Borrar" / "Cancelar" (Cancelar enfocado).
func _mostrar_confirmar_borrado(i: int) -> void:
	var aviso: Label = MenuEstilo.etiqueta("Borrar la partida del Espacio %d?" % (i + 1), 9)
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.custom_minimum_size = Vector2(277, 12)
	aviso.add_theme_color_override("font_color", Color(1.0, 0.7, 0.6))
	_lista_espacios.add_child(aviso)
	var sub: Label = MenuEstilo.etiqueta("Se pierde para siempre. No se puede deshacer.", 7)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.custom_minimum_size = Vector2(277, 10)
	_lista_espacios.add_child(sub)
	var fila: HBoxContainer = HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 8)
	var si: Button = MenuEstilo.boton("Borrar", 9)
	si.custom_minimum_size = Vector2(90, 18)
	si.add_theme_color_override("font_color", Color(1.0, 0.55, 0.5))
	si.add_theme_color_override("font_focus_color", Color(1.0, 0.75, 0.65))
	si.pressed.connect(_confirmar_borrado.bind(i))
	fila.add_child(si)
	var no: Button = MenuEstilo.boton("Cancelar", 9)
	no.custom_minimum_size = Vector2(90, 18)
	no.pressed.connect(_cancelar_borrado)
	fila.add_child(no)
	_lista_espacios.add_child(fila)
	no.grab_focus.call_deferred()


func _confirmar_borrado(i: int) -> void:
	SaveGame.borrar(i)
	Sonidos.reproducir(&"remanente", -6.0, 0.0)
	_borrar_pendiente = -1
	var hay_partidas: bool = SaveGame.existe(0) or SaveGame.existe(1) or SaveGame.existe(2)
	if _boton_cargar != null:
		_boton_cargar.disabled = not hay_partidas
	if not _modo_nuevo and not hay_partidas:
		_volver_principal()
		return
	_refrescar_espacios()


func _cancelar_borrado() -> void:
	Sonidos.reproducir(&"ui_aceptar", -6.0, 0.0)
	_borrar_pendiente = -1
	_refrescar_espacios()


func _elegir_espacio(i: int, vacio: bool) -> void:
	Sonidos.reproducir(&"ui_aceptar", -4.0, 0.0)
	if _modo_nuevo:
		if not vacio and _confirmar != i:
			_confirmar = i
			_refrescar_espacios()
			return
		Sonidos.detener_musica()
		SaveGame.nueva_partida(i)
	else:
		Sonidos.detener_musica()
		SaveGame.cargar_partida(i)


func _abrir_opciones() -> void:
	_principal.visible = false
	_opciones.visible = true
	for c in _cabecera: c.visible = false
	_opciones.enfocar.call_deferred()


func _volver_principal() -> void:
	_espacios.visible = false
	_opciones.visible = false
	_principal.visible = true
	for c in _cabecera: c.visible = true
	(_principal.get_child(0) as Button).grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _espacios.visible:
		get_viewport().set_input_as_handled()
		if _borrar_pendiente >= 0:
			_cancelar_borrado()
		else:
			_volver_principal()
