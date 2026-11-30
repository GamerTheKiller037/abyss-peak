# menu_estilo.gd
# Fabrica de controles con el estilo comun de los menus (texto nitido, bordes cian, fondo oscuro).
class_name MenuEstilo
extends RefCounted

const CIAN: Color = Color(0.7, 1.0, 1.0)
const TEXTO: Color = Color(0.88, 0.92, 1.0)
const FONDO: Color = Color(0.02, 0.04, 0.08, 0.86)


static func caja() -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = FONDO
	s.border_color = Color(0.45, 0.85, 0.95, 0.8)
	s.set_border_width_all(1)
	s.set_corner_radius_all(2)
	s.set_content_margin_all(8)
	return s


static func titulo(texto: String, tam: int = 22) -> Label:
	var l: Label = Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", CIAN)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.05, 0.1))
	return l


static func subtitulo(texto: String) -> Label:
	var l: Label = etiqueta(texto)
	l.add_theme_color_override("font_color", Color(0.55, 0.85, 0.95))
	l.add_theme_font_size_override("font_size", 9)
	return l


static func etiqueta(texto: String, tam: int = 8) -> Label:
	var l: Label = Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", TEXTO)
	return l


static func boton(texto: String, tam: int = 10) -> Button:
	var b: Button = Button.new()
	b.text = texto
	b.add_theme_font_size_override("font_size", tam)
	b.custom_minimum_size = Vector2(120, 16)
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color(0.03, 0.08, 0.14, 0.75)
	normal.border_color = Color(0.3, 0.6, 0.7, 0.6)
	normal.set_border_width_all(1)
	normal.set_content_margin_all(2)
	var foco: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	foco.bg_color = Color(0.1, 0.25, 0.32, 0.9)
	foco.border_color = CIAN
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", foco)
	b.add_theme_stylebox_override("focus", foco)
	b.add_theme_stylebox_override("pressed", foco)
	b.add_theme_color_override("font_color", TEXTO)
	b.add_theme_color_override("font_focus_color", CIAN)
	b.add_theme_color_override("font_hover_color", CIAN)
	b.focus_entered.connect(func() -> void: Sonidos.reproducir(&"ui_mover", -10.0, 0.0))
	return b
