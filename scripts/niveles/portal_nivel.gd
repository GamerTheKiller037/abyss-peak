# portal_nivel.gd
# Salida de un nivel. Esta sellado mientras el jefe de la zona siga vivo.
class_name PortalNivel
extends Area2D

var ruta_siguiente: String = ""
var bloqueado: bool = false

var _arco: Polygon2D
var _vortice: Polygon2D
var _luz: PointLight2D
var _t: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 32 # Jugador
	var forma: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(22, 38)
	forma.shape = rect
	forma.position = Vector2(0, -19)
	add_child(forma)

	_arco = Polygon2D.new()
	_arco.polygon = TitereMarino.pts([-13, 0, -13, -30, -8, -40, 0, -44, 8, -40, 13, -30, 13, 0, 9, 0, 9, -29, 6, -35, 0, -38, -6, -35, -9, -29, -9, 0])
	_arco.z_index = 4
	add_child(_arco)
	_vortice = Polygon2D.new()
	_vortice.polygon = TitereMarino.elipse(8, 18, 12, Vector2(0, -20))
	_vortice.z_index = 3
	add_child(_vortice)
	_luz = PointLight2D.new()
	_luz.texture = GeneradorTiles.textura_luz()
	_luz.position = Vector2(0, -20)
	_luz.texture_scale = 3.0
	add_child(_luz)

	body_entered.connect(_on_body_entered)
	_actualizar_visual()


func desbloquear() -> void:
	bloqueado = false
	_actualizar_visual()


func _actualizar_visual() -> void:
	if bloqueado:
		_arco.color = Color(0.55, 0.25, 0.25)
		_vortice.color = Color(0.35, 0.05, 0.08, 0.85)
		_luz.color = Color(1.0, 0.25, 0.2)
		_luz.energy = 0.6
	else:
		_arco.color = Color(0.7, 0.95, 1.0)
		_vortice.color = Color(0.4, 0.9, 1.0, 0.85)
		_luz.color = Color(0.5, 0.95, 1.0)
		_luz.energy = 1.8


func _process(delta: float) -> void:
	_t += delta
	_vortice.scale = Vector2(1.0 + sin(_t * 3.0) * 0.08, 1.0 + cos(_t * 2.3) * 0.05)
	_luz.energy = (0.6 if bloqueado else 1.8) + sin(_t * 4.0) * 0.15


func _on_body_entered(body: Node2D) -> void:
	if bloqueado or not (body is PersonajeWorm):
		return
	call_deferred("_viajar")


func _viajar() -> void:
	Sonidos.reproducir(&"portal", -2.0, 0.0)
	if ruta_siguiente == "":
		# Fin del juego: vuelve al menu principal (la partida queda guardada en el ultimo nivel)
		InGameData.reiniciar_partida()
		get_tree().change_scene_to_file("res://escenas/ui/menu_principal.tscn")
	else:
		get_tree().change_scene_to_file(ruta_siguiente)
