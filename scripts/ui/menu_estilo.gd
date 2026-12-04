# menu_estilo.gd
# Fabrica de controles con el estilo comun de los menus (texto nitido, bordes cian, fondo oscuro).
# Ronda 10: mas personalidad: paneles con resplandor, botones inclinados con barra de acento y
# un pulso al enfocarlos, titulos con sombra. Los marcos y separadores viven en MarcoAbisal.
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
	s.border_width_top = 2
	s.set_corner_radius_all(1)
	s.set_content_margin_all(8)
	s.shadow_color = Color(0.1, 0.7, 0.8, 0.14)
	s.shadow_size = 6
	s.anti_aliasing = false
	return s


static func titulo(texto: String, tam: int = 22) -> Label:
	var l: Label = Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", CIAN)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.05, 0.1))
	l.add_theme_color_override("font_shadow_color", Color(0.1, 0.5, 0.6, 0.6))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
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
	normal.border_width_left = 2
	normal.set_content_margin_all(2)
	normal.skew = Vector2(0.18, 0.0)          # botones inclinados, como placas de metal
	normal.anti_aliasing = false
	var foco: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	foco.bg_color = Color(0.08, 0.26, 0.33, 0.95)
	foco.border_color = CIAN
	foco.border_width_left = 5                 # barra de acento a la izquierda
	foco.shadow_color = Color(0.4, 1.0, 1.0, 0.25)
	foco.shadow_size = 3
	var apagado: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	apagado.bg_color = Color(0.03, 0.05, 0.08, 0.5)
	apagado.border_color = Color(0.25, 0.35, 0.4, 0.35)
	b.add_theme_stylebox_override("disabled", apagado)
	b.add_theme_color_override("font_disabled_color", Color(0.45, 0.5, 0.55, 0.7))
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", foco)
	b.add_theme_stylebox_override("focus", foco)
	b.add_theme_stylebox_override("pressed", foco)
	b.add_theme_color_override("font_color", TEXTO)
	b.add_theme_color_override("font_focus_color", CIAN)
	b.add_theme_color_override("font_hover_color", CIAN)
	b.focus_entered.connect(func() -> void:
		Sonidos.reproducir(&"ui_mover", -10.0, 0.0)
		# Pulso: el boton se aclara un instante al recibir el foco
		b.modulate = Color(1.6, 1.8, 1.8)
		var tw: Tween = b.create_tween()
		tw.tween_property(b, "modulate", Color.WHITE, 0.25))
	return b
