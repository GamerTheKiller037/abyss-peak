extends Node
# Plan de pruebas automatizado (alfa). Ejecutar: godot --headless --path . res://qa_tests/runner.tscn

var resultados: Array[String] = []
var fallos: int = 0

func ok(id: String, cond: bool, detalle: String) -> void:
	var s: String = ("PASS" if cond else "FAIL")
	if not cond: fallos += 1
	resultados.append("%s | %s | %s" % [s, id, detalle])
	print("%s | %s | %s" % [s, id, detalle])

func esperar(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame

func _ready() -> void:
	_correr.call_deferred()

func _correr() -> void:
	var igd: Node = get_node("/root/InGameData")
	igd.reiniciar_partida()
	ok("T03-forma-0", igd.vida_max == 70 and igd.esencia_max == 0.0, "Parasito vida_max=%d esencia_max=%.0f" % [igd.vida_max, igd.esencia_max])
	var esperado: Dictionary = {1: [100, 50.0], 2: [130, 75.0], 3: [160, 100.0]}
	for f in [1, 2, 3]:
		var st: FormaStats = FormaStats.crear(f)
		igd.aplicar_forma(f, st, 999.0)
		ok("T03-forma-%d" % f, igd.vida_max == esperado[f][0] and igd.esencia == esperado[f][1], "vida_max=%d esencia=%.0f (pared=%s doble=%s)" % [igd.vida_max, igd.esencia, igd.pegarse_pared_unlock, igd.double_jump_unlock])
	igd.reiniciar_partida()
	ok("T03-reinicio", igd.forma_actual == 0 and igd.vida == 70, "reiniciar_partida vuelve a parasito con vida llena")
	igd.estamina = 100.0
	var g1: bool = igd.gastar_estamina(60.0)
	var g2: bool = igd.gastar_estamina(60.0)
	ok("T04-estamina-gasto", g1 and not g2 and is_equal_approx(igd.estamina, 40.0), "gasta 60 ok, segundo gasto de 60 rechazado, queda %.1f" % igd.estamina)
	await esperar(30)
	var e_tras: float = igd.estamina
	await esperar(90)
	ok("T04-estamina-regen", igd.estamina > e_tras, "regenera tras 0.8 s: %.1f -> %.1f" % [e_tras, igd.estamina])
	igd.cambiar_vida(-500)
	ok("T04-vida-clamp", igd.vida == 0, "cambiar_vida(-500) se recorta a 0")
	igd.reiniciar_partida()

	var mundo: Node2D = Node2D.new()
	get_tree().root.add_child(mundo)
	var ids: Array = CatalogoEnemigos.DATOS.keys()
	var total_ok: int = 0
	for id in ids:
		var e: EnemigoMarino = CatalogoEnemigos.crear(String(id))
		e.position = Vector2(2000, 2000)
		mundo.add_child(e)
		await esperar(2)
		var en_grupo: bool = e.is_in_group("enemigos")
		var v0: int = e.vida
		e.recibir_dano(5)
		var bajo: bool = e.vida == v0 - 5
		e.recibir_dano(100000)
		var muerto: bool = e.estado == EnemigoMarino.Estado.MUERTO
		if en_grupo and bajo and muerto: total_ok += 1
		else: ok("T05-" + String(id), false, "grupo=%s dano=%s muere=%s" % [en_grupo, bajo, muerto])
	ok("T05-catalogo", total_ok == ids.size(), "%d/%d enemigos: grupo 'enemigos', recibir_dano() resta vida y mueren" % [total_ok, ids.size()])
	await esperar(60)
	mundo.queue_free()
	await esperar(2)

	var pj: PersonajeWorm = (load("res://escenas/personajes/personaje_worm/personaje.tscn") as PackedScene).instantiate() as PersonajeWorm
	pj.position = Vector2(500, 500)
	get_tree().root.add_child(pj)
	await esperar(2)
	var cs: CollisionShape2D = pj.area_ataque.get_child(0) as CollisionShape2D
	ok("T06-hitbox-offset", cs.position == Vector2.ZERO, "CollisionShape2D de AreaAtaque en %s (esperado (0,0))" % str(cs.position))
	pj.area_ataque.position = pj.centro_cuerpo + Vector2(20, 0)
	pj.area_ataque.rotation = 0.0
	var c1: Vector2 = pj.area_ataque.to_global(cs.position) - pj.global_position
	ok("T06-golpe-derecha", c1.distance_to(pj.centro_cuerpo + Vector2(20, 0)) < 1.0, "centro real %s, esperado %s" % [str(c1), str(pj.centro_cuerpo + Vector2(20, 0))])
	pj.area_ataque.position = pj.centro_cuerpo + Vector2(0, -20)
	pj.area_ataque.rotation = Vector2.UP.angle()
	var c2: Vector2 = pj.area_ataque.to_global(cs.position) - pj.global_position
	ok("T06-golpe-arriba", c2.distance_to(pj.centro_cuerpo + Vector2(0, -20)) < 1.0, "centro real %s, esperado %s" % [str(c2), str(pj.centro_cuerpo + Vector2(0, -20))])
	pj.area_ataque.rotation = 0.0
	igd.reiniciar_partida()
	var murio: Array = [false]
	pj.personaje_muerto.connect(func() -> void: murio[0] = true)
	pj.damage_jugador(null)
	var v_tras: int = igd.vida
	pj.damage_jugador(null)
	ok("T07-cooldown-dano", v_tras == 60 and igd.vida == 60, "golpe resta 10 y hay 0.5 s de invulnerabilidad (vida %d)" % igd.vida)
	igd.vida = 5
	await esperar(40)
	pj.damage_jugador(null)
	ok("T07-muerte", murio[0] and pj._muerto, "con vida 5 el golpe emite personaje_muerto")
	pj.queue_free()
	igd.reiniciar_partida()
	await esperar(2)

	for ruta in NivelBase.RUTAS_NIVELES:
		var t0: int = Time.get_ticks_msec()
		var nivel: NivelBase = (load(ruta) as PackedScene).instantiate() as NivelBase
		get_tree().root.add_child(nivel)
		var t_carga: int = Time.get_ticks_msec() - t0
		var n_enem: int = get_tree().get_nodes_in_group("enemigos").size()
		var tiene_pj: bool = nivel.jugador != null
		var sellado: bool = nivel.portal_nodo != null and nivel.portal_nodo.bloqueado == nivel.tiene_jefe
		await esperar(600)
		var vivo: bool = nivel.jugador != null and is_instance_valid(nivel.jugador)
		ok("T08-" + nivel.nombre_nivel, tiene_pj and vivo and sellado and n_enem > 0, "carga %d ms, %d enemigos, %d nodos, portal sellado=%s, vida jugador tras 10 s=%d" % [t_carga, n_enem, _contar(nivel), sellado, igd.vida])
		var jefe: EnemigoMarino = null
		for en in get_tree().get_nodes_in_group("enemigos"):
			if en is MiniJefe and en.get_parent() == nivel and en.estado != EnemigoMarino.Estado.MUERTO: jefe = en
		var n_jefes: int = 0
		for en in get_tree().get_nodes_in_group("enemigos"):
			if en is MiniJefe: n_jefes += 1
		print("INFO | %s | minijefes en escena: %d" % [nivel.nombre_nivel, n_jefes])
		if jefe != null and nivel.portal_nodo != null:
			jefe.recibir_dano(100000)
			await esperar(2)
			ok("T09-portal-" + nivel.nombre_nivel, not nivel.portal_nodo.bloqueado, "al morir '%s' el portal se abre" % jefe.id_enemigo)
		nivel.queue_free()
		igd.reiniciar_partida()
		await esperar(60)

	print("=== RESUMEN: %d pruebas, %d fallos ===" % [resultados.size(), fallos])
	get_tree().quit(0)

func _contar(n: Node) -> int:
	var c: int = 1
	for h in n.get_children(): c += _contar(h)
	return c
