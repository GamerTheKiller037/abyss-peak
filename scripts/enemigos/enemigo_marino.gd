# enemigo_marino.gd
# Enemigo marino humanizado. Se configura solo con su id (ver catalogo_enemigos.gd).
# - Pertenece al grupo "enemigos" y expone recibir_dano(cantidad), como pide el resto del juego.
# - Capa fisica 4 "Enemigos (damage)" (valor 8): el personaje lo detecta con su HitboxDamage y su AreaAtaque.
# - Usa InGameData: escucha personaje_hurt y daña al jugador con danar_jugador().
class_name EnemigoMarino
extends CharacterBody2D

signal derrotado(enemigo: EnemigoMarino)

const POCION_VIDA: PackedScene = preload("res://escenas/objetos/consumible_vida/consumible_vida.tscn")
const POCION_ESENCIA: PackedScene = preload("res://escenas/objetos/consumible_esencia/consumible_esencia.tscn")

enum Estado { PATRULLA, AVISO, EMBISTE, ATAQUE, RECUPERA, MUERTO }

@export var id_enemigo: String = "gusano_abisal"

var datos: Dictionary = {}
## Jefes y minijefes: 75% de la vida del catalogo (pedido del 1-dic). El dano del jugador no cambia.
const MULT_VIDA_JEFES: float = 0.75
var vida: int = 20
var vida_max: int = 20
var comp: int = 0
var vel: float = 30.0
var escala: float = 1.0
var caja: Vector2 = Vector2(16, 20)
var danio: int = 10
var vision: float = 100.0
var cadencia: float = 0.0
var flotante: bool = false
var resistente: bool = false # los jefes no se aturden al recibir golpes

var estado: Estado = Estado.PATRULLA
var cara: float = -1.0
var jugador: PersonajeWorm = null
var titere: TitereMarino
var _visual: Node2D

var _t_estado: float = 0.0
var _cd_ataque: float = 0.0
var _cd_disparo: float = 1.0
var _golpe_hecho: bool = false
var _aturdido: float = 0.0
var _t_flot: float = 0.0
var _ancla: Vector2 = Vector2.ZERO
var _barra_fondo: ColorRect
var _barra: ColorRect
var _ancho_barra: float = 20.0


func _ready() -> void:
	datos = CatalogoEnemigos.datos(id_enemigo)
	vida_max = int(datos["vida"])
	if self is MiniJefe:
		vida_max = roundi(vida_max * MULT_VIDA_JEFES) # jefes y minijefes un poco menos resistentes
	vida = vida_max
	comp = int(datos["comp"])
	vel = float(datos["vel"])
	escala = float(datos["escala"])
	caja = datos["caja"]
	danio = int(datos["dano"])
	vision = float(datos["vision"])
	cadencia = float(datos.get("cadencia", 0.0))
	flotante = bool(datos.get("flota", false))

	add_to_group("enemigos")
	collision_layer = 8 # Enemigos (damage)
	collision_mask = 1  # Suelo
	if flotante:
		motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	var forma_col: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = caja * escala
	forma_col.shape = rect
	forma_col.position = Vector2(0, -caja.y * escala * 0.5)
	add_child(forma_col)

	_visual = Node2D.new()
	_visual.z_index = 5
	_visual.scale = Vector2(cara * escala, escala)
	add_child(_visual)
	titere = TitereMarino.new()
	_visual.add_child(titere)
	titere.construir(String(datos["forma"]), datos["c1"], datos["c2"], datos["ojos"], String(datos["arma"]), hash(id_enemigo))
	flotante = flotante or titere.flotante

	_crear_barra()
	if bool(datos.get("luz", false)):
		_crear_luz()

	_ancla = global_position
	InGameData.personaje_hurt.connect(_on_jugador_herido)


func _physics_process(delta: float) -> void:
	if estado == Estado.MUERTO:
		return
	_t_flot += delta
	_cd_ataque = maxf(0.0, _cd_ataque - delta)
	_cd_disparo = maxf(0.0, _cd_disparo - delta)

	if jugador == null or not is_instance_valid(jugador):
		jugador = get_tree().get_first_node_in_group("personajes") as PersonajeWorm

	if not flotante and not is_on_floor():
		velocity += get_gravity() * delta

	if _aturdido > 0.0:
		_aturdido -= delta
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
	else:
		_ia(delta)

	move_and_slide()

	_visual.scale = Vector2(cara * escala, escala)
	titere.animar(delta, absf(velocity.x) > 6.0 and (is_on_floor() or flotante))


# ---------- IA ----------

func _ia(delta: float) -> void:
	match comp:
		CatalogoEnemigos.Comp.PATRULLA: _ia_patrulla(delta)
		CatalogoEnemigos.Comp.EMBESTIDA: _ia_embestida(delta)
		CatalogoEnemigos.Comp.FLOTANTE: _ia_flotante(delta)
		CatalogoEnemigos.Comp.TIRADOR: _ia_tirador(delta)
		CatalogoEnemigos.Comp.SALTADOR: _ia_saltador(delta)


func _ia_patrulla(delta: float) -> void:
	if estado == Estado.ATAQUE:
		_fase_ataque(delta)
		return
	var v: float = vel
	if _ve_jugador():
		if absf(_dx()) > 2.0:
			cara = signf(_dx())
		if absf(_dx()) <= _alcance_melee() and absf(_dy()) < caja.y * escala and _cd_ataque <= 0.0:
			_iniciar_ataque()
			return
		v = vel * 1.6
		if not _hay_suelo_adelante():
			v = 0.0
	elif is_on_wall() or not _hay_suelo_adelante():
		cara = -cara
	velocity.x = cara * v


func _iniciar_ataque() -> void:
	estado = Estado.ATAQUE
	_t_estado = 0.0
	_golpe_hecho = false
	velocity.x = 0.0
	titere.golpe(0.5)


func _fase_ataque(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
	_t_estado += delta
	if not _golpe_hecho and _t_estado >= 0.3:
		_golpe_hecho = true
		_golpear_si_cerca(_alcance_melee() + 8.0)
	if _t_estado >= 0.75:
		estado = Estado.PATRULLA
		_cd_ataque = 1.0


func _ia_embestida(delta: float) -> void:
	match estado:
		Estado.PATRULLA:
			if _ve_jugador() and _cd_ataque <= 0.0 and (is_on_floor() or flotante):
				cara = signf(_dx()) if absf(_dx()) > 2.0 else cara
				estado = Estado.AVISO
				_t_estado = 0.0
				velocity.x = 0.0
				titere.aviso()
				return
			if is_on_wall() or not _hay_suelo_adelante():
				cara = -cara
			velocity.x = cara * vel * 0.6
		Estado.AVISO:
			velocity.x = 0.0
			_t_estado += delta
			if _t_estado >= 0.45:
				estado = Estado.EMBISTE
				_t_estado = 0.0
		Estado.EMBISTE:
			velocity.x = cara * vel * 4.5
			_t_estado += delta
			_golpear_si_cerca(caja.x * escala * 0.5 + 8.0)
			if _t_estado >= 0.55 or is_on_wall() or not _hay_suelo_adelante():
				estado = Estado.RECUPERA
				_t_estado = 0.0
				velocity.x = 0.0
		Estado.RECUPERA:
			velocity.x = 0.0
			_t_estado += delta
			if _t_estado >= 0.8:
				estado = Estado.PATRULLA
				_cd_ataque = 1.6
		_:
			estado = Estado.PATRULLA


func _ia_flotante(delta: float) -> void:
	var objetivo: Vector2 = Vector2.ZERO
	if _ve_jugador():
		var hacia: Vector2 = _centro_jugador() - _centro()
		var dist: float = hacia.length()
		if absf(hacia.x) > 4.0:
			cara = signf(hacia.x)
		var dir: Vector2 = hacia.normalized()
		if dist > 70.0:
			objetivo = dir * vel * 1.3
		elif dist < 45.0:
			objetivo = -dir * vel
		else:
			objetivo = Vector2(-dir.y, dir.x) * vel * 0.6
		if cadencia > 0.0 and _cd_disparo <= 0.0:
			titere.aviso()
			_cd_disparo = cadencia
			get_tree().create_timer(0.35).timeout.connect(_disparar_a_jugador)
	else:
		objetivo = Vector2(cara * vel * 0.5, sin(_t_flot * 1.6) * 14.0)
		if is_on_wall():
			cara = -cara
		if global_position.distance_to(_ancla) > 90.0:
			cara = signf(_ancla.x - global_position.x) if absf(_ancla.x - global_position.x) > 4.0 else cara
			objetivo += (_ancla - global_position).normalized() * 18.0
	objetivo.y += sin(_t_flot * 3.0) * 6.0
	velocity = velocity.lerp(objetivo, minf(1.0, 4.0 * delta))


func _ia_tirador(delta: float) -> void:
	if not _ve_jugador():
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		return
	if absf(_dx()) > 2.0:
		cara = signf(_dx())
	var dist: float = absf(_dx())
	if dist < 70.0 and not is_on_wall():
		velocity.x = -cara * vel
	elif dist > vision * 0.8 and _hay_suelo_adelante():
		velocity.x = cara * vel * 0.6
	else:
		velocity.x = 0.0
	if cadencia > 0.0 and _cd_disparo <= 0.0:
		_cd_disparo = cadencia
		titere.aviso()
		get_tree().create_timer(0.35).timeout.connect(_disparar_a_jugador)


func _ia_saltador(delta: float) -> void:
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		if _ve_jugador() and _cd_disparo <= 0.0:
			cara = signf(_dx()) if absf(_dx()) > 2.0 else cara
			velocity.y = -float(datos.get("salto", 260.0))
			velocity.x = cara * vel * 3.0
			_cd_disparo = 1.3
			titere.aviso()
	else:
		_golpear_si_cerca(caja.x * escala * 0.5 + 6.0)


# ---------- Utilidades de IA ----------

func _centro() -> Vector2:
	return global_position + Vector2(0, -caja.y * escala * 0.5)


func _centro_jugador() -> Vector2:
	return jugador.global_position + Vector2(-2, 12)


func _dx() -> float:
	return _centro_jugador().x - global_position.x


func _dy() -> float:
	return _centro_jugador().y - _centro().y


func _alcance_melee() -> float:
	return caja.x * escala * 0.5 + 14.0


func _ve_jugador() -> bool:
	if jugador == null or not is_instance_valid(jugador) or jugador._muerto:
		return false
	if (_centro_jugador() - _centro()).length() > vision:
		return false
	var q: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(_centro(), _centro_jugador(), 1)
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _hay_suelo_adelante() -> bool:
	if flotante:
		return true
	var origen: Vector2 = global_position + Vector2(cara * (caja.x * escala * 0.5 + 3.0), -4.0)
	var q: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(origen, origen + Vector2(0, 22.0), 1)
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _golpear_si_cerca(alcance: float) -> void:
	if jugador == null or not is_instance_valid(jugador):
		return
	var d: Vector2 = _centro_jugador() - _centro()
	var enfrente: bool = absf(d.x) < 8.0 or signf(d.x) == cara
	if enfrente and absf(d.x) <= alcance and absf(d.y) <= caja.y * escala * 0.5 + 12.0:
		danar_jugador(jugador, danio)


func _disparar_a_jugador() -> void:
	if estado == Estado.MUERTO or jugador == null or not is_instance_valid(jugador):
		return
	_disparar((_centro_jugador() - _centro()).normalized())


func _disparar(dir: Vector2, velocidad: float = 110.0) -> void:
	var b: ProyectilEnemigo = ProyectilEnemigo.new()
	b.direccion = dir
	b.dano = danio
	b.velocidad = velocidad
	b.color = datos["c2"]
	get_parent().add_child(b)
	b.global_position = _centro() + dir * 8.0


## Daño al jugador usando SU propio sistema (cooldown de golpe, muerte, personaje_hurt).
## El personaje resta 10 por golpe; si el ataque es mas fuerte, se resta la diferencia aparte.
static func danar_jugador(j: PersonajeWorm, cantidad: int) -> void:
	if j == null or not is_instance_valid(j) or j._muerto or not j._can_damage_jugador:
		return
	var extra: int = maxi(0, cantidad - PersonajeWorm.DANO_ENEMIGO)
	if extra > 0:
		InGameData.cambiar_vida(-extra)
	j.damage_jugador(j)


func _on_jugador_herido() -> void:
	# Cuando el jugador recibe un golpe, los enemigos cercanos retroceden un instante.
	if estado == Estado.MUERTO or flotante or jugador == null or resistente:
		return
	if (_centro_jugador() - _centro()).length() < 40.0:
		velocity.x = -signf(_dx()) * 70.0
		_aturdido = maxf(_aturdido, 0.12)


# ---------- Dano recibido / muerte ----------

func recibir_dano(cantidad: int) -> void:
	if estado == Estado.MUERTO:
		return
	vida -= cantidad
	titere.destellar()
	# Chispas en la direccion del golpe + destello breve con el color del enemigo
	var dir_golpe: Vector2 = Vector2.UP
	if jugador != null and is_instance_valid(jugador):
		dir_golpe = (_centro() - _centro_jugador()).normalized()
	Juice.chispas(get_parent(), _centro(), dir_golpe, datos["c2"])
	Juice.destello(get_parent(), _centro(), datos["c2"], 1.2, 0.8)
	# Juice opcional (se desactiva en Opciones > Accesibilidad)
	EfectosCamara.sacudir(get_tree(), 1.2, 0.10)
	EfectosCamara.pausa_golpe(get_tree(), 0.04)
	_actualizar_barra()
	if not resistente and jugador != null and is_instance_valid(jugador):
		velocity.x = signf(global_position.x - jugador.global_position.x) * 90.0
		_aturdido = 0.18
		if estado != Estado.ATAQUE:
			estado = Estado.PATRULLA
	if vida <= 0:
		_morir()


func _morir() -> void:
	estado = Estado.MUERTO
	Sonidos.reproducir(&"muerte_enemigo", -3.0)
	if resistente:
		EfectosCamara.sacudir(get_tree(), 4.0, 0.6)
		EfectosCamara.pausa_golpe(get_tree(), 0.12)
	else:
		EfectosCamara.sacudir(get_tree(), 2.0, 0.18)
	set_deferred("collision_layer", 0)
	velocity = Vector2.ZERO
	derrotado.emit(self)
	_soltar_botin()
	_particulas_muerte()
	titere.morir_visual()
	get_tree().create_timer(0.7).timeout.connect(queue_free)


func _soltar_botin() -> void:
	# Fragmentos de luz (la moneda): mas cuanto mas fuerte es el enemigo
	var valor: int = int(datos["vida"]) * (3 if resistente else 1)
	OrbeLuz.regar(get_parent(), _centro(), valor)
	# Frascos y objetos (van al inventario al recogerlos). Menos frecuentes que las antiguas pociones.
	var botin: Array[Dictionary] = []
	var azar: float = randf()
	if resistente:
		botin = [{"t": Consumible.Tipo.VIDA}, {"t": Consumible.Tipo.ESENCIA},
			{"t": Consumible.Tipo.OBJETO, "id": Inventario.ORDEN_OBJETOS.pick_random()}]
	elif azar < 0.14:
		botin = [{"t": Consumible.Tipo.VIDA}]
	elif azar < 0.22:
		botin = [{"t": Consumible.Tipo.ESENCIA}]
	elif azar < 0.36:
		botin = [{"t": Consumible.Tipo.OBJETO, "id": ["cuchillo_coral", "cuchillo_coral", "bomba_tinta", "alga_curativa", "perla_aliento"].pick_random()}]
	var k: int = 0
	for b in botin:
		var escena: PackedScene = POCION_ESENCIA if b["t"] == Consumible.Tipo.ESENCIA else POCION_VIDA
		var p: Consumible = escena.instantiate() as Consumible
		p.tipo = b["t"]
		p.id_objeto = String(b.get("id", "cuchillo_coral"))
		get_parent().add_child.call_deferred(p)
		p.set.call_deferred("global_position", _centro() + Vector2(float(k) * 14.0 - 7.0, -6.0))
		k += 1


func _particulas_muerte() -> void:
	Juice.destello(get_parent(), _centro(), datos["c2"], 3.0 if resistente else 2.0, 1.6)
	Juice.burbujas(get_parent(), _centro(), 8 if resistente else 4)
	var p: CPUParticles2D = CPUParticles2D.new()
	p.texture = GeneradorTiles.textura_luz()
	p.amount = 16
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 110.0
	p.gravity = Vector2(0, 220)
	p.scale_amount_min = 0.05
	p.scale_amount_max = 0.11
	p.color = datos["c2"]
	p.z_index = 8
	get_parent().add_child.call_deferred(p)
	p.set.call_deferred("global_position", _centro())
	p.set.call_deferred("emitting", true)
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


# ---------- Barra de vida y luz ----------

func _crear_barra() -> void:
	_ancho_barra = maxf(20.0, caja.x * escala)
	var y: float = -caja.y * escala - 14.0 * maxf(1.0, escala * 0.8)
	_barra_fondo = ColorRect.new()
	_barra_fondo.size = Vector2(_ancho_barra, 2.0)
	_barra_fondo.position = Vector2(-_ancho_barra * 0.5, y)
	_barra_fondo.color = Color(0.08, 0.08, 0.1, 0.9)
	_barra_fondo.z_index = 20
	_barra_fondo.visible = false
	add_child(_barra_fondo)
	_barra = ColorRect.new()
	_barra.size = Vector2(_ancho_barra, 2.0)
	_barra.position = _barra_fondo.position
	_barra.color = Color(1.0, 0.3, 0.3)
	_barra.z_index = 21
	_barra.visible = false
	add_child(_barra)


func _actualizar_barra() -> void:
	_barra_fondo.visible = true
	_barra.visible = true
	_barra.size.x = _ancho_barra * clampf(float(vida) / float(vida_max), 0.0, 1.0)


func _crear_luz() -> void:
	var luz: PointLight2D = PointLight2D.new()
	luz.texture = GeneradorTiles.textura_luz()
	luz.color = datos["c2"]
	luz.energy = 1.3
	luz.texture_scale = 2.4
	luz.position = Vector2(6.0 * escala, -caja.y * escala)
	add_child(luz)
