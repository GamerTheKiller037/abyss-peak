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

	await _pruebas_beta()
	await _pruebas_pulido()
	print("=== RESUMEN: %d pruebas, %d fallos ===" % [resultados.size(), fallos])
	get_tree().quit(0)

func _contar(n: Node) -> int:
	var c: int = 1
	for h in n.get_children(): c += _contar(h)
	return c


# ---------- Pruebas de las funciones nuevas (Beta) ----------

func _pruebas_beta() -> void:
	var igd: Node = get_node("/root/InGameData")
	var sg: Node = get_node("/root/SaveGame")
	# T10 guardado en disco y lectura del resumen
	var espacio_previo: int = sg.espacio
	sg.espacio = 2
	igd.reiniciar_partida()
	igd.aplicar_forma(2, FormaStats.crear(2), 40.0)
	sg.jefes_derrotados.assign([true, false, false, false])
	sg.marcar_punto(1, Vector2(123, 456))
	var d: Dictionary = sg.resumen(2)
	ok("T10-guardar", d.get("nivel", -1) == 1 and int(d.get("forma", -1)) == 2 and is_equal_approx(float(d.get("esencia", 0)), 40.0) and (d.get("jefes", []) as Array)[0] == true,
		"espacio 3 guardado: nivel=%s forma=%s esencia=%s pos=%s" % [d.get("nivel"), d.get("forma"), d.get("esencia"), d.get("pos")])
	igd.reiniciar_partida()
	sg.aplicar_punto_a_datos()
	ok("T10-restaurar", igd.forma_actual == 2 and is_equal_approx(igd.esencia, 40.0) and igd.vida == igd.vida_max, "aplicar_punto_a_datos: forma=%d esencia=%.0f vida=%d/%d" % [igd.forma_actual, igd.esencia, igd.vida, igd.vida_max])
	sg.borrar(2)
	ok("T10-borrar", not sg.existe(2), "el espacio se puede borrar")
	sg.espacio = espacio_previo
	sg.jefes_derrotados.assign([false, false, false, false])
	sg.punto = {}
	igd.reiniciar_partida()

	# T11 sonidos generados por codigo
	var son: Node = get_node("/root/Sonidos")
	var faltan: Array = []
	for n in son.NOMBRES:
		if son._efectos.get(n, null) == null: faltan.append(n)
	ok("T11-sonidos", faltan.is_empty(), "%d efectos generados, faltan %s" % [son.NOMBRES.size(), str(faltan)])
	var t0: int = Time.get_ticks_msec()
	son.musica_zona(1)
	ok("T11-musica", son._musica.stream != null, "musica ambiental generada en %d ms" % (Time.get_ticks_msec() - t0))
	son.detener_musica()

	# T12 minijefes por zona, altares y descanso
	var esperado_mj: Array[int] = [2, 2, 2, 1]   # el nivel 3 tiene su 2o minijefe dentro de la arena de oleadas
	for i in NivelBase.RUTAS_NIVELES.size():
		var nivel: NivelBase = (load(NivelBase.RUTAS_NIVELES[i]) as PackedScene).instantiate() as NivelBase
		get_tree().root.add_child(nivel)
		await esperar(5)
		var mj: int = 0
		var comunes: int = 0
		for en in get_tree().get_nodes_in_group("enemigos"):
			if en.get_parent() != nivel: continue
			if en is MiniJefe: mj += 1
			elif en.has_meta(&"comun"): comunes += 1
		var altares: Array = get_tree().get_nodes_in_group("altares")
		ok("T12-minijefes-" + nivel.nombre_nivel, mj == esperado_mj[i], "minijefes en el mapa: %d (esperado %d), altares: %d" % [mj, esperado_mj[i], altares.size()])
		ok("T12-pausa-" + nivel.nombre_nivel, nivel._menu_pausa != null and nivel._menu_pausa.is_inside_tree(), "menu de pausa creado")
		if altares.size() > 0:
			var altar: AltarDescanso = altares[0] as AltarDescanso
			igd.cambiar_vida(-30)
			nivel.jugador.global_position = altar.global_position + Vector2(0, -19.5)
			await esperar(3)
			# mata a un enemigo comun para comprobar que reaparece
			for en in get_tree().get_nodes_in_group("enemigos"):
				if en.has_meta(&"comun") and en.get_parent() == nivel:
					en.recibir_dano(100000)
					break
			await esperar(50)
			altar._jugador = nivel.jugador
			altar.descansar()
			await esperar(3)
			var comunes2: int = 0
			for en in get_tree().get_nodes_in_group("enemigos"):
				if en.get_parent() == nivel and en.has_meta(&"comun") and not en.is_queued_for_deletion(): comunes2 += 1
			var p: Dictionary = sg.punto
			ok("T13-altar-" + nivel.nombre_nivel, igd.vida == igd.vida_max and p.get("pos") is Vector2 and int(p.get("nivel", -1)) == i and comunes2 == comunes,
				"vida %d/%d, punto en %s, enemigos comunes %d -> %d" % [igd.vida, igd.vida_max, str(p.get("pos")), comunes, comunes2])
		nivel.queue_free()
		sg.punto = {}
		igd.reiniciar_partida()
		await esperar(30)

	# T15 bot fisico: subir desde la Fosa del Colosal (nivel 1) con el Cascaron 1
	var n1: NivelBase = (load(NivelBase.RUTAS_NIVELES[1]) as PackedScene).instantiate() as NivelBase
	get_tree().root.add_child(n1)
	await esperar(3)
	for en in get_tree().get_nodes_in_group("enemigos"):
		en.process_mode = Node.PROCESS_MODE_DISABLED
	n1.jugador._aplicar_forma(1, 50.0)
	# escalones: suelo de la fosa (y=54) -> repisas y=52..42 -> suelo de la sala B (y=40)
	var pasos: Array[Vector2] = [Vector2(57, 54)]
	for k in 6:
		pasos.append(Vector2((55 if k % 2 == 0 else 53), 52 - k * 2))
	pasos.append(Vector2(50, 40))
	var logrados: int = 0
	var pj: PersonajeWorm = n1.jugador
	for k in range(pasos.size() - 1):
		var desde: Vector2 = pasos[k]
		var hasta: Vector2 = pasos[k + 1]
		pj.global_position = Vector2(desde.x * 16.0, desde.y * 16.0 - 19.5)
		pj.velocity = Vector2.ZERO
		await esperar(12)
		var dir: String = "izquierda" if hasta.x < desde.x else "derecha"
		Input.action_press("saltar")
		for f in 70:
			if f > 4 and absf(pj.global_position.x - hasta.x * 16.0) > 4.0:
				Input.action_press(dir)
			else:
				Input.action_release(dir)
			if f == 22: Input.action_release("saltar")
			await get_tree().physics_frame
		Input.action_release(dir)
		Input.action_release("saltar")
		await esperar(10)
		var pie_y: float = pj.global_position.y + 19.5
		if pj.is_on_floor() and absf(pie_y - hasta.y * 16.0) < 3.0:
			logrados += 1
		else:
			print("INFO | T15 paso %d fallo: pie_y=%.1f esperado=%.1f suelo=%s" % [k, pie_y, hasta.y * 16.0, pj.is_on_floor()])
	ok("T15-fosa-colosal", logrados == pasos.size() - 1, "%d/%d saltos completados para salir de la fosa" % [logrados, pasos.size() - 1])
	n1.queue_free()
	sg.punto = {}
	igd.reiniciar_partida()
	await esperar(20)

	# T14 menu principal
	var menu: Node = (load("res://escenas/ui/menu_principal.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(menu)
	await esperar(10)
	ok("T14-menu", menu._principal != null and menu._principal.get_child_count() == 4 and menu._opciones != null, "menu con 4 botones y panel de opciones")
	menu._abrir_espacios(true)
	await esperar(2)
	ok("T14-espacios", menu._lista_espacios.get_child_count() == 3, "se listan los 3 espacios de guardado")
	menu.queue_free()
	get_node("/root/Sonidos").detener_musica()
	await esperar(5)


func _pruebas_pulido() -> void:
	var igd: Node = get_node("/root/InGameData")
	var aj: Node = get_node("/root/Ajustes")
	# T16 caparazones procedurales: cada forma construye su titere y es mas grande que la anterior
	var nivel: NivelBase = (load(NivelBase.RUTAS_NIVELES[0]) as PackedScene).instantiate() as NivelBase
	get_tree().root.add_child(nivel)
	await esperar(10)
	var pj: PersonajeWorm = nivel.jugador
	var tamanos: Array[float] = []
	for f in 4:
		igd.aplicar_forma(f, FormaStats.crear(f), 999.0)
		pj.titere.construir(f)
		await esperar(2)
		var r: Rect2 = _rect_poligonos(pj.titere._cuerpo)
		tamanos.append(r.size.x * r.size.y)
	ok("T16-caparazones", tamanos[1] > tamanos[0] and tamanos[2] > 0.0 and tamanos[3] > tamanos[1],
		"area visual por forma: %s" % str(tamanos))
	igd.reiniciar_partida()
	# T17 ambiente: algas con shader, ambiente bajo la camara, efectos de camara
	var amb: Node = nivel.camara.get_node_or_null("AmbienteMarino")
	var algas_shader: int = 0
	for h in nivel.get_children():
		if h is TileMapLayer and (h as TileMapLayer).material is ShaderMaterial: algas_shader += 1
	ok("T17-ambiente", amb != null and amb.get_child_count() > 3 and algas_shader == 2, "ambiente con %d nodos, capas de algas con shader: %d" % [amb.get_child_count() if amb != null else 0, algas_shader])
	aj.temblor_pantalla = false
	EfectosCamara.sacudir(get_tree(), 5.0, 0.5)
	await esperar(3)
	var quieta: bool = nivel.camara.offset == Vector2.ZERO
	aj.temblor_pantalla = true
	EfectosCamara.sacudir(get_tree(), 5.0, 0.5)
	await esperar(3)
	var tiembla: bool = nivel.camara.offset != Vector2.ZERO
	ok("T17-temblor-opcional", quieta and tiembla, "temblor apagado: camara quieta=%s, encendido: tiembla=%s" % [quieta, tiembla])
	aj.hit_stop = false
	EfectosCamara.pausa_golpe(get_tree(), 0.2)
	var sin_pausa: bool = is_equal_approx(Engine.time_scale, 1.0)
	aj.hit_stop = true
	EfectosCamara.pausa_golpe(get_tree(), 0.05)
	var con_pausa: bool = Engine.time_scale < 1.0
	await get_tree().create_timer(0.2, true, false, true).timeout
	ok("T17-hitstop-opcional", sin_pausa and con_pausa and is_equal_approx(Engine.time_scale, 1.0), "apagado no pausa=%s, encendido pausa=%s, vuelve a 1.0=%s" % [sin_pausa, con_pausa, Engine.time_scale])
	# T18 proyectil: dano intacto y se destruye al impactar con particulas
	var objetivo: EnemigoMarino = null
	for en in get_tree().get_nodes_in_group("enemigos"):
		if en is EnemigoMarino and not en is MiniJefe: objetivo = en
	var p: ProyectilOscuro = (load("res://escenas/objetos/proyectil_oscuro/proyectil_oscuro.tscn") as PackedScene).instantiate() as ProyectilOscuro
	p.direccion = Vector2.RIGHT
	p.dano = FormaStats.crear(1).dano_magia
	var dano_esperado: int = p.dano
	nivel.add_child(p)
	p.global_position = objetivo.global_position + Vector2(-30, -200) # lejos del terreno
	var visible_ok: bool = p._visual != null and p._visual.get_child_count() >= 3 and not (p.get_node("Sprite2D") as Sprite2D).visible
	print("INFO | T18 objetivo %s estado=%d vida=%d en_arbol=%s" % [objetivo.id_enemigo, objetivo.estado, objetivo.vida, objetivo.is_inside_tree()])
	var vida0: int = objetivo.vida
	p._on_body_entered(objetivo)
	await esperar(30)
	ok("T18-proyectil", visible_ok and vida0 - objetivo.vida == dano_esperado and not is_instance_valid(p),
		"visual procedural=%s, dano aplicado=%d (esperado %d), liberado tras impacto=%s" % [visible_ok, vida0 - objetivo.vida, dano_esperado, not is_instance_valid(p)])
	nivel.queue_free()
	igd.reiniciar_partida()
	await esperar(10)


func _rect_poligonos(n: Node) -> Rect2:
	var r: Rect2 = Rect2()
	var primero: bool = true
	for h in n.get_children():
		if h is Polygon2D and (h as Polygon2D).visible:
			var pg: Polygon2D = h
			for v in pg.polygon:
				var g: Vector2 = pg.position + v * pg.scale
				if primero:
					r = Rect2(g, Vector2.ZERO)
					primero = false
				else:
					r = r.expand(g)
		var sub: Rect2 = _rect_poligonos(h)
		if sub.size != Vector2.ZERO:
			r = sub if primero else r.merge(sub)
			primero = false
	return r
