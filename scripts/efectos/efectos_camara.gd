# efectos_camara.gd
# "Juice" de camara: temblor de pantalla (screen shake) y pausa breve al golpear (hit-stop).
# Ambos respetan las opciones de accesibilidad (Ajustes.temblor_pantalla / Ajustes.hit_stop).
# Se agrega como hijo de la Camera2D del nivel. Desde cualquier script:
#     EfectosCamara.sacudir(get_tree(), 2.0, 0.15)
#     EfectosCamara.pausa_golpe(get_tree(), 0.05)
class_name EfectosCamara
extends Node

var camara: Camera2D
var _intensidad: float = 0.0
var _duracion: float = 0.0
var _restante: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
static var _en_pausa: bool = false


func _ready() -> void:
	add_to_group("efectos_camara")
	process_mode = Node.PROCESS_MODE_ALWAYS
	camara = get_parent() as Camera2D


func _process(delta: float) -> void:
	if camara == null:
		return
	if _restante > 0.0:
		_restante -= delta
		var k: float = clampf(_restante / maxf(_duracion, 0.001), 0.0, 1.0)
		var a: float = _intensidad * k * k
		camara.offset = Vector2(_rng.randf_range(-a, a), _rng.randf_range(-a, a))
	elif camara.offset != Vector2.ZERO:
		camara.offset = Vector2.ZERO


func iniciar_temblor(intensidad: float, duracion: float) -> void:
	if not _opcion(&"temblor_pantalla"):
		return
	if intensidad >= _intensidad * (_restante / maxf(_duracion, 0.001)):
		_intensidad = intensidad
		_duracion = duracion
		_restante = duracion


func _opcion(nombre: StringName) -> bool:
	var ajustes: Node = get_node_or_null("/root/Ajustes")
	return ajustes == null or bool(ajustes.get(nombre))


static func sacudir(arbol: SceneTree, intensidad: float, duracion: float) -> void:
	if arbol == null:
		return
	for n in arbol.get_nodes_in_group("efectos_camara"):
		(n as EfectosCamara).iniciar_temblor(intensidad, duracion)


## Congela el juego un instante (en segundos reales) para que el golpe "pese".
static func pausa_golpe(arbol: SceneTree, duracion: float) -> void:
	if arbol == null or _en_pausa:
		return
	var ajustes: Node = arbol.root.get_node_or_null("Ajustes")
	if ajustes != null and not bool(ajustes.get(&"hit_stop")):
		return
	_en_pausa = true
	Engine.time_scale = 0.05
	await arbol.create_timer(duracion, true, false, true).timeout
	Engine.time_scale = 1.0
	_en_pausa = false
