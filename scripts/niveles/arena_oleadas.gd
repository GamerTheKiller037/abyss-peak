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


func configurar(rect: Rect2, lista_oleadas: Array, barreras: Array[Rect2]) -> void:
	rect_px = rect
	oleadas = lista_oleadas
	barreras_px = barreras


func _ready() -> void:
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
		_activa = true
		call_deferred("_iniciar")


func _iniciar() -> void:
	_cerrar_barreras()
	_siguiente_oleada()


func _siguiente_oleada() -> void:
	if _terminada:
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


func _cerrar_barreras() -> void:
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
