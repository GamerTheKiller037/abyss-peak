# consumible.gd
# Escena: Area2D. Objetos que se recogen del suelo y van al INVENTARIO (ya no se usan al tocarlos):
#   VIDA     -> Frasco de vida (max 5, se bebe con Q)
#   ESENCIA  -> Frasco de esencia (max 2, se bebe con R)
#   OBJETO   -> objeto rapido (id_objeto: cuchillo_coral, bomba_tinta, alga_curativa, perla_aliento)
# Si ya llevas el maximo, se queda en el suelo. Se recoge solo al tocarlo.
class_name Consumible
extends Area2D

enum Tipo { VIDA, ESENCIA, OBJETO }

@export var tipo: Tipo = Tipo.VIDA
## Sin uso desde que hay frascos (se conserva para no romper las escenas).
@export var cantidad: int = 25
@export var id_objeto: String = "cuchillo_coral"

var _visual: Node2D
var _t: float = 0.0
var _luz: PointLight2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	add_to_group("ascii_entidad")
	var viejo: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
	if viejo != null:
		viejo.visible = false # se conserva el nodo; el dibujo ahora es procedural
	match tipo:
		Tipo.VIDA: _visual = IconosObjetos.frasco(false)
		Tipo.ESENCIA: _visual = IconosObjetos.frasco(true)
		_: _visual = IconosObjetos.objeto(id_objeto)
	_visual.z_index = 6
	add_child(_visual)
	_luz = PointLight2D.new()
	_luz.texture = GeneradorTiles.textura_luz()
	_luz.texture_scale = 0.9
	_luz.energy = 0.7
	_luz.color = IconosObjetos.COLOR_ESENCIA if tipo == Tipo.ESENCIA else (IconosObjetos.COLOR_VIDA if tipo == Tipo.VIDA else Color(0.8, 0.95, 1.0))
	add_child(_luz)
	_t = randf() * TAU
	# Destellos que suben del objeto (se ve desde lejos que hay algo que recoger)
	var brillo: CPUParticles2D = CPUParticles2D.new()
	brillo.amount = 5
	brillo.lifetime = 1.2
	brillo.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	brillo.emission_sphere_radius = 5.0
	brillo.direction = Vector2(0, -1)
	brillo.spread = 30.0
	brillo.initial_velocity_min = 4.0
	brillo.initial_velocity_max = 10.0
	brillo.gravity = Vector2.ZERO
	var rg: Gradient = Gradient.new()
	rg.set_color(0, Color(_luz.color, 0.0))
	rg.add_point(0.3, Color(_luz.color.lerp(Color.WHITE, 0.5), 0.9))
	rg.set_color(1, Color(_luz.color, 0.0))
	brillo.color_ramp = rg
	brillo.z_index = 7
	add_child(brillo)


func _process(delta: float) -> void:
	_t += delta
	_visual.position.y = sin(_t * 2.2) * 1.5
	_luz.energy = 0.6 + 0.15 * sin(_t * 2.2)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("personajes"):
		return
	var ok: bool = false
	var texto: String = ""
	match tipo:
		Tipo.VIDA:
			ok = Inventario.agregar_frasco(false)
			texto = "Frasco de vida"
		Tipo.ESENCIA:
			ok = Inventario.agregar_frasco(true)
			texto = "Frasco de esencia"
		Tipo.OBJETO:
			ok = Inventario.agregar_objeto(id_objeto)
			texto = String((Inventario.OBJETOS.get(id_objeto, {}) as Dictionary).get("nombre", id_objeto))
	if not ok:
		return # lleno: se queda en el suelo
	Inventario.aviso.emit("+1 " + texto)
	Sonidos.reproducir(&"recoger", -4.0)
	set_deferred("monitoring", false)
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(_visual, "position:y", _visual.position.y - 10.0, 0.25)
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.chain().tween_callback(queue_free)
