# ascii_post.gd
# CanvasLayer con un ColorRect a pantalla completa que aplica el shader ASCII (res://shaders/ascii_post.gdshader).
# Se agrega UNA vez en la escena principal; el HUD debe estar en un CanvasLayer con layer mayor para quedar nitido.
class_name AsciiPost
extends CanvasLayer

## Tamano de cada celda en pixeles de pantalla (6 = 2 pixeles del juego, con la ventana 1280x720).
@export_range(4.0, 16.0, 1.0) var tamano_celda: float = 6.0:
	set(value):
		tamano_celda = value
		_aplicar_parametro(&"cell_size", value)

## 0 = imagen original, 1 = ASCII completo.
@export_range(0.0, 1.0, 0.01) var intensidad: float = 1.0:
	set(value):
		intensidad = value
		_aplicar_parametro(&"ascii_strength", value)

## Tinte global. Cambialo por nivel: azul abismo, verde algas, dorado superficie.
@export var tinte: Color = Color.WHITE:
	set(value):
		tinte = value
		_aplicar_parametro(&"tint", value)

## Tecla para activar/desactivar el efecto mientras pruebas.
@export var tecla_alternar: Key = KEY_F9

@onready var pantalla: ColorRect = $Pantalla


func _ready() -> void:
	_aplicar_parametro(&"cell_size", tamano_celda)
	_aplicar_parametro(&"ascii_strength", intensidad)
	_aplicar_parametro(&"tint", tinte)


func alternar() -> void:
	pantalla.visible = not pantalla.visible


func _unhandled_key_input(event: InputEvent) -> void:
	var tecla: InputEventKey = event as InputEventKey
	if tecla != null and tecla.pressed and not tecla.echo and tecla.keycode == tecla_alternar:
		alternar()


func _aplicar_parametro(nombre: StringName, valor: Variant) -> void:
	if pantalla == null:
		return # los setters corren antes de que el nodo este listo
	var material_ascii: ShaderMaterial = pantalla.material as ShaderMaterial
	if material_ascii != null:
		material_ascii.set_shader_parameter(nombre, valor)
