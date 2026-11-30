# mini_jefe.gd
# Minijefe de zona. Repite un patron de acciones (definido en el catalogo) y se vuelve mas agresivo
# al bajar del 50% de vida. Al morir emite "derrotado" (el nivel abre el portal).
class_name MiniJefe
extends EnemigoMarino

var _fase: int = 1
var _patron: Array = []
var _paso: int = 0
var _accion: String = "espera"
var _t: float = 0.0
var _marca: bool = false
var _salto_hecho: bool = false
var _disparados: int = 0
var _dir_embestida: Vector2 = Vector2.RIGHT


func _ready() -> void:
	super._ready()
	resistente = true
	_patron = datos.get("patron", ["embestir"])
	_barra_fondo.visible = true
	_barra.visible = true
	_barra_fondo.size.x = _ancho_barra
	_barra.size.x = _ancho_barra


func _ia(delta: float) -> void:
	if jugador == null or not is_instance_valid(jugador):
		return
	if _fase == 1 and vida * 2 <= vida_max:
		_fase = 2
		vel *= 1.25
		titere.aviso()
	_t += delta
	match _accion:
		"espera": _a_espera(delta)
		"embestir": _a_embestir(delta)
		"saltar": _a_saltar(delta)
		"rafaga": _a_rafaga(delta)
		"radial": _a_radial(delta)
		_: _volver_a_espera()


func _volver_a_espera() -> void:
	_accion = "espera"
	_t = 0.0
	_marca = false
	_salto_hecho = false
	_disparados = 0
	velocity.x = 0.0


func _elegir_accion() -> void:
	_accion = String(_patron[_paso % _patron.size()])
	_paso += 1
	_t = 0.0
	_marca = false
	_salto_hecho = false
	_disparados = 0


func _a_espera(delta: float) -> void:
	if absf(_dx()) > 2.0:
		cara = signf(_dx())
	if flotante:
		var lado: float = -cara
		var meta: Vector2 = _centro_jugador() + Vector2(lado * 80.0, -55.0)
		velocity = velocity.lerp((meta - _centro()).limit_length(vel * 1.5), minf(1.0, 3.0 * delta))
	else:
		velocity.x = cara * vel * 0.5 if absf(_dx()) > 70.0 else 0.0
	if _t >= (1.1 if _fase == 1 else 0.7):
		_elegir_accion()


func _a_embestir(_delta: float) -> void:
	if _t < 0.6:
		velocity = Vector2.ZERO
		if not _marca:
			_marca = true
			titere.aviso()
		cara = signf(_dx()) if absf(_dx()) > 2.0 else cara
		_dir_embestida = (_centro_jugador() - _centro()).normalized() if flotante else Vector2(cara, 0)
	elif _t < 1.5:
		var rapidez: float = (190.0 if _fase == 1 else 240.0)
		velocity = _dir_embestida * rapidez if flotante else Vector2(cara * rapidez, velocity.y)
		_golpear_si_cerca(caja.x * escala * 0.5 + 12.0)
		if is_on_wall():
			_t = 1.5
	else:
		_volver_a_espera()


func _a_saltar(_delta: float) -> void:
	if flotante:
		_a_radial(_delta)
		return
	if _t < 0.5:
		velocity.x = 0.0
		if not _marca:
			_marca = true
			titere.aviso()
	elif not _salto_hecho:
		_salto_hecho = true
		var dx: float = _dx()
		cara = signf(dx) if absf(dx) > 2.0 else cara
		velocity.y = -340.0
		velocity.x = clampf(dx * 1.1, -170.0, 170.0)
	elif is_on_floor() and _t > 0.8:
		_onda_suelo()
		_golpear_si_cerca(40.0)
		_volver_a_espera()


func _onda_suelo() -> void:
	for lado in [-1.0, 1.0]:
		var o: ProyectilEnemigo = ProyectilEnemigo.new()
		o.direccion = Vector2(lado, 0)
		o.dano = danio
		o.velocidad = 150.0
		o.duracion = 1.6
		o.onda = true
		o.color = datos["c2"]
		get_parent().add_child(o)
		o.global_position = global_position + Vector2(lado * 14.0, -4.0)


func _a_rafaga(_delta: float) -> void:
	var total: int = 3 if _fase == 1 else 5
	if _t < 0.4:
		velocity.x = 0.0
		cara = signf(_dx()) if absf(_dx()) > 2.0 else cara
		if not _marca:
			_marca = true
			titere.aviso()
		return
	while _disparados < total and _t >= 0.4 + float(_disparados) * 0.22:
		_disparar((_centro_jugador() - _centro()).normalized(), 130.0)
		_disparados += 1
	if _disparados >= total and _t > 0.4 + float(total) * 0.22 + 0.3:
		_volver_a_espera()


func _a_radial(_delta: float) -> void:
	var total: int = 8 if _fase == 1 else 12
	if not flotante:
		velocity.x = 0.0
	if _t < 0.5:
		if not _marca:
			_marca = true
			titere.aviso()
		return
	if _disparados == 0:
		_disparados = 1
		var desfase: float = randf() * TAU
		for k in range(total):
			var a: float = desfase + TAU * float(k) / float(total)
			_disparar(Vector2(cos(a), sin(a)), 95.0)
	if _t > 1.1:
		_volver_a_espera()
