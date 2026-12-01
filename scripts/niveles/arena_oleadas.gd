# arena_oleadas.gd
# Arena de combate: al entrar el jugador se cierran las barreras y salen oleadas de enemigos.
# Al derrotar la ultima oleada las barreras se abren y se emite "completada".
class_name ArenaOleadas
extends Node2D

signal completada

var rect_px: Rect2 = Rect2()
var oleadas: Array = []                # Array de oleadas; cada oleada: Array de [id, x, y] (celdas)
var barreras_px: Array[Rect2] = []

var _activa: bool = false
var _terminada: bool = false
var _indice: int = -1
var _vivos: int = 0
var _cuerpos: Array[Node] = []
var _jugador: PersonajeWorm = null
var _enemigos: Array[EnemigoMarino] = []


func configurar(rect: Rect2, lista_oleadas: Array, barreras: Array[Rect2]) -> void:
	rect_px = rect
	oleadas = lista_oleadas
	barreras_px = barreras


func _ready() -> void:
	add_to_group("arenas")
	var area: Area2D = Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 32
	var forma: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = rect_px.size
	forma.shape = rect
	forma.position = rect_px.position + rect_px.size * 0.5
	area.add_child(forma)
	area.body_entered.connect(_on_entrar)
	add_child(area)


func _on_entrar(body: Node2D) -> void:
	if body is PersonajeWorm and not _activa and not _terminada:
		_jugador = body as PersonajeWorm
		_activa = true
		call_deferred("_iniciar")


func _iniciar() -> void:
	_cerrar_barreras()
	_siguiente_oleada()


func _siguiente_oleada() -> void:
	if _terminada or not _activa:
		return
	_indice += 1
	if _indice >= oleadas.size():
		_terminar()
		return
	_vivos = 0
	for item in oleadas[_indice]:
		var e: EnemigoMarino = CatalogoEnemigos.crear(String(item[0]))
		e.position = Vector2(float(item[1]) * 16.0 + 8.0, float(int(item[2]) + 1) * 16.0)
		get_parent().add_child(e)
		e.derrotado.connect(_on_enemigo_derrotado)
		_enemigos.append(e)
		Juice.burbujas(get_parent(), e.position + Vector2(0, -8), 6)
		_vivos += 1


func _on_enemigo_derrotado(_e: EnemigoMarino) -> void:
	_vivos -= 1
	if _vivos <= 0 and not _terminada:
		get_tree().create_timer(1.2).timeout.connect(_siguiente_oleada)


func _terminar() -> void:
	_terminada = true
	_activa = false
	for c in _cuerpos:
		if is_instance_valid(c):
			c.queue_free()
	_cuerpos.clear()
	completada.emit()


## Reinicia la arena (el jugador reaparecio en un altar): abre las barreras, quita la oleada
## en curso y vuelve a esperar a que entre.
func reiniciar() -> void:
	if _terminada or not _activa:
		return
	_activa = false
	_indice = -1
	_vivos = 0
	for e in _enemigos:
		if is_instance_valid(e):
			e.queue_free()
	_enemigos.clear()
	for c in _cuerpos:
		if is_instance_valid(c):
			c.queue_free()
	_cuerpos.clear()


## Si la barrera aparece encima del jugador, lo empuja hacia dentro de la arena (antes se quedaba
## trabado dentro de la pared).
func _sacar_jugador_de_barreras() -> void:
	if _jugador == null or not is_instance_valid(_jugador):
		return
	var centro_x: float = rect_px.position.x + rect_px.size.x * 0.5
	var min_x: float = rect_px.position.x
	var max_x: float = rect_px.end.x
	for r in barreras_px:
		if r.size.y < r.size.x:
			continue   # barreras horizontales (techo/suelo): no limitan el ancho
		if r.position.x + r.size.x * 0.5 < centro_x:
			min_x = maxf(min_x, r.end.x + 12.0)
		else:
			max_x = minf(max_x, r.position.x - 12.0)
	var p: Vector2 = _jugador.global_position
	var x: float = clampf(p.x, min_x, max_x)
	if absf(x - p.x) > 0.5:
		_jugador.global_position = Vector2(x, p.y)
		_jugador.velocity.x = 0.0
		Juice.polvo(get_parent(), _jugador.global_position + Vector2(0, 19.5), 0.6)


func _cerrar_barreras() -> void:
	_sacar_jugador_de_barreras()
	for r in barreras_px:
		var cuerpo: StaticBody2D = StaticBody2D.new()
		cuerpo.collision_layer = 3 # Suelo + Pared
		cuerpo.collision_mask = 0
		var forma: CollisionShape2D = CollisionShape2D.new()
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = r.size
		forma.shape = rect
		cuerpo.position = r.position + r.size * 0.5
		cuerpo.add_child(forma)
		var velo: Polygon2D = Polygon2D.new()
		velo.polygon = TitereMarino.caja(-r.size.x * 0.5, -r.size.y * 0.5, r.size.x, r.size.y)
		velo.color = Color(0.4, 0.9, 1.0, 0.55)
		velo.z_index = 9
		cuerpo.add_child(velo)
		var luz: PointLight2D = PointLight2D.new()
		luz.texture = GeneradorTiles.textura_luz()
		luz.color = Color(0.4, 0.9, 1.0)
		luz.energy = 1.2
		luz.texture_scale = 2.0
		cuerpo.add_child(luz)
		add_child(cuerpo)
		_cuerpos.append(cuerpo)
