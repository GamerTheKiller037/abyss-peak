# panel_opciones.gd
# Panel de Opciones construido por codigo (lo usan el menu principal y el menu de pausa).
# Audio: Maestro / Musica / Efectos. Video: pantalla completa, ASCII on/off, tamano de caracteres.
# Accesibilidad: temblor de pantalla y hit-stop.
class_name PanelOpciones
extends PanelContainer

signal cerrado

var _iniciando: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_stylebox_override("panel", MenuEstilo.caja())
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	add_child(vb)
	vb.add_child(MenuEstilo.titulo("OPCIONES", 12))
	vb.add_child(MarcoAbisal.separador(200.0))
	MarcoAbisal.enmarcar(self)
	var columnas: HBoxContainer = HBoxContainer.new()
	columnas.add_theme_constant_override("separation", 12)
	vb.add_child(columnas)
	var izq: VBoxContainer = VBoxContainer.new()
	izq.add_theme_constant_override("separation", 1)
	columnas.add_child(izq)
	var der: VBoxContainer = VBoxContainer.new()
	der.add_theme_constant_override("separation", 1)
	columnas.add_child(der)

	izq.add_child(MenuEstilo.subtitulo("Audio"))
	_deslizador(izq, "Maestro", Ajustes.vol_maestro, func(v: float) -> void: Ajustes.vol_maestro = v)
	_deslizador(izq, "Musica", Ajustes.vol_musica, func(v: float) -> void: Ajustes.vol_musica = v)
	_deslizador(izq, "Efectos", Ajustes.vol_efectos, func(v: float) -> void: Ajustes.vol_efectos = v)
	izq.add_child(MenuEstilo.subtitulo("Accesibilidad"))
	_casilla(izq, "Temblor de pantalla", Ajustes.temblor_pantalla, func(b: bool) -> void: Ajustes.temblor_pantalla = b)
	_casilla(izq, "Pausa breve al golpear", Ajustes.hit_stop, func(b: bool) -> void: Ajustes.hit_stop = b)

	der.add_child(MenuEstilo.subtitulo("Video"))
	_casilla(der, "Pantalla completa (F11)", Ajustes.pantalla_completa, func(b: bool) -> void: Ajustes.pantalla_completa = b)
	_casilla(der, "Efecto ASCII (F9)", Ajustes.ascii_activo, func(b: bool) -> void: Ajustes.ascii_activo = b)
	der.add_child(MenuEstilo.etiqueta("Tamano de caracteres ASCII"))
	var mn: float = Ajustes.ESCALA_MIN
	var mx: float = Ajustes.ESCALA_MAX
	_deslizador(der, "Entidades", inverse_lerp(mn, mx, Ajustes.escala_entidad),
		func(v: float) -> void: Ajustes.escala_entidad = lerpf(mn, mx, v))
	_deslizador(der, "Terreno", inverse_lerp(mn, mx, Ajustes.escala_terreno),
		func(v: float) -> void: Ajustes.escala_terreno = lerpf(mn, mx, v))
	_deslizador(der, "Fondo", inverse_lerp(mn, mx, Ajustes.escala_fondo),
		func(v: float) -> void: Ajustes.escala_fondo = lerpf(mn, mx, v))

	var volver: Button = MenuEstilo.boton("Volver")
	volver.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	volver.pressed.connect(_cerrar)
	vb.add_child(volver)
	_iniciando = false


func enfocar() -> void:
	var primero: Control = _primer_enfocable(self)
	if primero != null:
		primero.grab_focus()


func _primer_enfocable(n: Node) -> Control:
	for h in n.get_children():
		var c: Control = h as Control
		if c != null and c.focus_mode != Control.FOCUS_NONE and (c is Slider or c is BaseButton):
			return c
		var r: Control = _primer_enfocable(h)
		if r != null:
			return r
	return null


func _deslizador(padre: Control, texto: String, valor: float, al_cambiar: Callable) -> void:
	var fila: HBoxContainer = HBoxContainer.new()
	if texto != "":
		var et: Label = MenuEstilo.etiqueta(texto)
		et.custom_minimum_size = Vector2(44, 0)
		fila.add_child(et)
	var s: HSlider = HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = valor
	s.custom_minimum_size = Vector2(80, 10)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(func(v: float) -> void:
		al_cambiar.call(v)
		_aplicar())
	fila.add_child(s)
	padre.add_child(fila)


func _casilla(padre: Control, texto: String, valor: bool, al_cambiar: Callable) -> void:
	var c: CheckBox = CheckBox.new()
	c.text = texto
	c.button_pressed = valor
	c.add_theme_font_size_override("font_size", 8)
	c.add_theme_constant_override("h_separation", 2)
	c.custom_minimum_size = Vector2(0, 12)
	c.toggled.connect(func(b: bool) -> void:
		al_cambiar.call(b)
		_aplicar())
	padre.add_child(c)


func _aplicar() -> void:
	if _iniciando:
		return
	Ajustes.aplicar()
	Ajustes.guardar()
	Sonidos.reproducir(&"ui_mover", -8.0, 0.0)


func _cerrar() -> void:
	Sonidos.reproducir(&"ui_aceptar", -4.0, 0.0)
	cerrado.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cerrar()
