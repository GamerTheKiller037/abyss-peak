# puerta_niebla.gd
# Puerta de niebla de la sala del jefe (estilo Dark Souls). Es un muro solido de bruma gris que
# se mueve. Desde FUERA, con E, la atraviesas despacio; desde DENTRO no se puede salir hasta
# vencer al jefe (entonces se disipa). Colision, senales, visual y luz se crean por codigo.
class_name PuertaNiebla
extends StaticBody2D

signal atravesada

## Capa 7 "Barrera enemigos": la tocan los enemigos (mascara) pero no el jugador.
const CAPA_BARRERA_ENEMIGOS: int = 64

## Tamano en pixeles (la posicion del nodo es la esquina superior izquierda).
var tam: Vector2 = Vector2(16, 64)
## Hacia donde queda el interior de la sala (unitario: (+-1,0) o (0,+-1)).
var dir: Vector2 = Vector2.LEFT

var _zona: Area2D
var _jugador: PersonajeWorm = null
var _texto: Label
var _manchas: Array[Polygon2D] = []
var _fases: Array[float] = []
var _t: float = 0.0
var _cruzando: bool = false
var _disipando: bool = false


func _ready() -> void:
	add_to_group("puertas_niebla")
	collision_layer = 1 | 2   # Suelo + Pared: bloquea igual que la roca
	collision_mask = 0
	var forma: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = tam
	forma.shape = rect
	forma.position = tam * 0.5
	add_child(forma)
	# Barrera solo para enemigos (capa 7): el jefe nunca sale de su sala, ni siquiera mientras
	# el jugador cruza la niebla (entonces la colision normal se apaga un segundo).
	var barrera: StaticBody2D = StaticBody2D.new()
	barrera.collision_layer = CAPA_BARRERA_ENEMIGOS
	barrera.collision_mask = 0
	var fb: CollisionShape2D = CollisionShape2D.new()
	var rb: RectangleShape2D = RectangleShape2D.new()
	rb.size = tam
	fb.shape = rb
	fb.position = tam * 0.5
	barrera.add_child(fb)
	add_child(barrera)
	# Zona para detectar al jugador a los lados
	_zona = Area2D.new()
	_zona.collision_layer = 0
	_zona.collision_mask = 32
	var fz: CollisionShape2D = CollisionShape2D.new()
	var rz: RectangleShape2D = RectangleShape2D.new()
	rz.size = tam + Vector2(abs(dir.x), abs(dir.y)) * 48.0 + Vector2(abs(dir.y), abs(dir.x)) * 8.0
	fz.shape = rz
	fz.position = tam * 0.5
	_zona.add_child(fz)
	add_child(_zona)
	_zona.body_entered.connect(_on_entra)
	_zona.body_exited.connect(_on_sale)
	_crear_visual()


func _crear_visual() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(position.x * 7.0 + position.y)
	var n: int = clampi(int(tam.x * tam.y / 90.0), 6, 40)
	for i in n:
		var p: Polygon2D = Polygon2D.new()
		var r: float = rng.randf_range(5.0, 10.0)
		var pts: PackedVector2Array = PackedVector2Array()
		for k in 10:
			var a: float = TAU * k / 10.0
			pts.append(Vector2(cos(a), sin(a)) * r * rng.randf_range(0.75, 1.1))
		p.polygon = pts
		p.color = Color(0.78, 0.8, 0.86, rng.randf_range(0.25, 0.45))
		p.position = Vector2(rng.randf_range(0.0, tam.x), rng.randf_range(0.0, tam.y))
		p.set_meta(&"base", p.position)
		add_child(p)
		_manchas.append(p)
		_fases.append(rng.randf() * TAU)
	# Velo de fondo (mas opaco en el centro) para que no se vea a traves
	var velo: Polygon2D = Polygon2D.new()
	velo.polygon = PackedVector2Array([Vector2(0, 0), Vector2(tam.x, 0), tam, Vector2(0, tam.y)])
	velo.color = Color(0.55, 0.58, 0.66, 0.55)
	velo.z_index = -1
	add_child(velo)
	# Volutas que se escapan de la niebla
	var p2: CPUParticles2D = CPUParticles2D.new()
	p2.amount = clampi(int((tam.x + tam.y) / 6.0), 6, 30)
	p2.lifetime = 2.2
	p2.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p2.emission_rect_extents = tam * 0.5
	p2.position = tam * 0.5
	p2.direction = -dir
	p2.spread = 60.0
	p2.gravity = Vector2(0, -4)
	p2.initial_velocity_min = 3.0
	p2.initial_velocity_max = 9.0
	p2.scale_amount_min = 1.5
	p2.scale_amount_max = 3.5
	var g: Gradient = Gradient.new()
	g.set_color(0, Color(0.85, 0.87, 0.92, 0.0))
	g.add_point(0.3, Color(0.85, 0.87, 0.92, 0.5))
	g.set_color(1, Color(0.85, 0.87, 0.92, 0.0))
	p2.color_ramp = g
	add_child(p2)
	var luz: PointLight2D = PointLight2D.new()
	luz.texture = GeneradorTiles.textura_luz()
	luz.color = Color(0.8, 0.85, 1.0)
	luz.energy = 0.7
	luz.texture_scale = maxf(tam.x, tam.y) / 40.0 + 1.0
	luz.position = tam * 0.5
	add_child(luz)
	_texto = Label.new()
	_texto.text = "E: atravesar la niebla"
	_texto.size = Vector2(90, 10)
	_texto.position = tam * 0.5 - Vector2(45, 0) - dir * 30.0 + Vector2(0, -6)
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.add_theme_font_size_override("font_size", 7)
	_texto.add_theme_constant_override("outline_size", 3)
	_texto.add_theme_color_override("font_outline_color", Color.BLACK)
	_texto.visible = false
	_texto.z_index = 20
	add_child(_texto)
	TextoMundo.elevar(_texto, _texto.position + Vector2(45, 5))   # sin filtro ASCII


func _process(delta: float) -> void:
	_t += delta
	for i in _manchas.size():
		var m: Polygon2D = _manchas[i]
		var base: Vector2 = m.get_meta(&"base")
		var f: float = _fases[i]
		m.position = base + Vector2(sin(_t * 0.7 + f) * 3.0, cos(_t * 0.5 + f * 1.3) * 3.0)
		m.rotation = _t * 0.2 + f
		m.scale = Vector2.ONE * (1.0 + sin(_t * 0.9 + f) * 0.15)


## true si el jugador esta del lado de FUERA (solo desde ahi se puede cruzar).
func _jugador_fuera(j: PersonajeWorm) -> bool:
	var centro: Vector2 = global_position + tam * 0.5
	return (j.global_position + j.centro_cuerpo - centro).dot(dir) < 0.0


func _on_entra(body: Node2D) -> void:
	var j: PersonajeWorm = body as PersonajeWorm
	if j == null or _disipando:
		return
	_jugador = j
	if _jugador_fuera(j):
		j.interactuable_cercano = self
		_texto.visible = true


func _on_sale(body: Node2D) -> void:
	if body == _jugador:
		if _jugador.interactuable_cercano == self:
			_jugador.interactuable_cercano = null
		_jugador = null
		_texto.visible = false


## Lo llama el jugador con E. El cruce dura ~1 s y no se puede interrumpir.
func interactuar(j: PersonajeWorm) -> void:
	if _cruzando or _disipando or not _jugador_fuera(j):
		return
	_cruzando = true
	_texto.visible = false
	j.interactuable_cercano = null
	j.bloqueado = true
	j.velocity = Vector2.ZERO
	Sonidos.reproducir(&"magia", -8.0, 0.0)
	# Destino: justo al otro lado de la niebla, alineado con donde estaba el jugador
	var pie: Vector2 = j.global_position + Vector2(0, 19.5)
	var destino_pie: Vector2 = pie
	if dir.x != 0.0:
		destino_pie.x = global_position.x + (tam.x + 14.0 if dir.x > 0.0 else -14.0)
	else:
		destino_pie.x = clampf(pie.x, global_position.x + 8.0, global_position.x + tam.x - 8.0)
		destino_pie.y = global_position.y - 1.0 if dir.y < 0.0 else global_position.y + tam.y + 24.0
	var destino: Vector2 = destino_pie - Vector2(0, 19.5)
	collision_layer = 0
	j.gravedad_on = false
	var tw: Tween = create_tween()
	tw.tween_property(j, "global_position", destino, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var tw2: Tween = create_tween()
	tw2.tween_property(j, "modulate", Color(0.6, 0.62, 0.7, 0.45), 0.5)
	tw2.tween_property(j, "modulate", Color.WHITE, 0.5)
	await tw.finished
	collision_layer = 1 | 2
	if is_instance_valid(j):
		j.gravedad_on = true
		j.bloqueado = false
	_cruzando = false
	Juice.polvo(get_parent(), destino_pie, 1.0, Color(0.85, 0.87, 0.92, 0.6))
	atravesada.emit()


## Al vencer al jefe la niebla se disipa y se borra.
func disipar() -> void:
	if _disipando:
		return
	_disipando = true
	collision_layer = 0
	_texto.visible = false
	if _jugador != null and _jugador.interactuable_cercano == self:
		_jugador.interactuable_cercano = null
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 2.0)
	tw.tween_callback(queue_free)
