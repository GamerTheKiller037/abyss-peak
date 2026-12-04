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
	var g3: bool = igd.gastar_estamina(10.0)
	ok("T04-estamina-gasto", g1 and g2 and not g3 and is_equal_approx(igd.estamina, 0.0), "estilo Dark Souls: con 40 se puede gastar 60 (queda 0) y con 0 se rechaza")
	# Recuperacion: normal vs agotada (agotada un poco mas lenta)
	igd.estamina = 50.0
	igd.gastar_estamina(10.0)
	await get_tree().create_timer(1.0).timeout
	var normal: float = igd.estamina - 40.0
	igd.estamina = 10.0
	igd.gastar_estamina(10.0)
	await get_tree().create_timer(1.0).timeout
	var agotada: float = igd.estamina
	ok("T04-estamina-regen", normal > 30.0 and agotada > 20.0 and agotada < normal, "en 1 s recupera %.1f (normal) y %.1f (tras agotarla)" % [normal, agotada])
	igd.aplicar_forma(1, FormaStats.crear(1), 0.0)
	igd.iniciar_cooldown_dash()
	await get_tree().create_timer(0.7).timeout
	ok("T04-dash-cooldown", igd.can_dash, "dash listo de nuevo en %.2f s" % igd.dash_cooldown)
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
	ok("T07-cooldown-dano", v_tras == 60 and igd.vida == 60, "golpe resta 10 y hay %.1f s de invulnerabilidad (vida %d)" % [PersonajeWorm.COOLDOWN_DANO, igd.vida])
	igd.vida = 5
	await get_tree().create_timer(PersonajeWorm.COOLDOWN_DANO + 0.15).timeout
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
		var id_jefe: String = ""
		for e in nivel.mapa.entidades:
			if String(e["t"]) == "jefe": id_jefe = String(e["id"])
		var jefe: EnemigoMarino = null
		for en in get_tree().get_nodes_in_group("enemigos"):
			if en is MiniJefe and en.get_parent() == nivel and en.estado != EnemigoMarino.Estado.MUERTO and en.id_enemigo == id_jefe: jefe = en
		var nieblas: int = get_tree().get_nodes_in_group("puertas_niebla").size()
		var n_jefes: int = 0
		for en in get_tree().get_nodes_in_group("enemigos"):
			if en is MiniJefe: n_jefes += 1
		print("INFO | %s | minijefes en escena: %d" % [nivel.nombre_nivel, n_jefes])
		if jefe != null and nivel.portal_nodo != null:
			var nombre_jefe: String = jefe.id_enemigo
			jefe.recibir_dano(100000)
			await esperar(2)
			await esperar(150)
			var nieblas_despues: int = 0
			for n in get_tree().get_nodes_in_group("puertas_niebla"):
				if is_instance_valid(n) and not n.is_queued_for_deletion(): nieblas_despues += 1
			ok("T09-portal-" + nivel.nombre_nivel, not nivel.portal_nodo.bloqueado and nieblas == 1 and nieblas_despues == 0,
				"al morir '%s' el portal se abre y la niebla (%d) se disipa (quedan %d)" % [nombre_jefe, nieblas, nieblas_despues])
		nivel.queue_free()
		igd.reiniciar_partida()
		await esperar(60)

	await _pruebas_beta()
	await _pruebas_pulido()
	await _pruebas_tramos()
	await _pruebas_inventario()
	await _pruebas_lore()
	await _pruebas_detalles()
	await _pruebas_r7()
	await _pruebas_r8()
	await _pruebas_r10()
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
	var tiempos: Array[int] = []
	var distintas: bool = true
	var menu_w: AudioStreamWAV = son.generar_musica_ya(-1)
	var firmas: Array = [menu_w.data.slice(20000, 20064)]
	for z in [0, 1, 2, 3, 100, 101, 102, 103]:
		var t0: int = Time.get_ticks_msec()
		var w: AudioStreamWAV = son.generar_musica_ya(z)
		tiempos.append(Time.get_ticks_msec() - t0)
		var firma: PackedByteArray = w.data.slice(20000, 20064)
		if firmas.has(firma): distintas = false
		firmas.append(firma)
	ok("T11-musica", distintas, "menu + 8 pistas de nivel (pieza y ambiente por nivel) todas distintas; generacion (en segundo plano) %s ms" % str(tiempos))
	son.detener_musica()

	# T12 minijefes por zona, altares y descanso
	var esperado_mj: Array[int] = [2, 2, 2, 2]   # jefe + el minijefe de la arena del centro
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
	for k in pasos.size():
		pasos[k].x += n1.desplazamiento_x   # el diseno original se movio a la derecha (niveles x3)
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


## T19: los niveles miden 6 veces el diseno original (ronda 5: el doble que antes) y se puede ir (y volver) del inicio nuevo a la camara original.
func _pruebas_tramos() -> void:
	for i in NivelBase.RUTAS_NIVELES.size():
		var nivel: NivelBase = (load(NivelBase.RUTAS_NIVELES[i]) as PackedScene).instantiate() as NivelBase
		nivel.set_process(false)
		get_tree().root.add_child(nivel)
		await esperar(2)
		var m: MapaNivel = nivel.mapa
		var ancho_orig: int = m.ancho - nivel.desplazamiento_x
		var inicio: Vector2i = Vector2i(-1, -1)
		for e in m.entidades:
			if String(e["t"]) == "jugador":
				inicio = Vector2i(int(e["x"]), int(e["y"]))
		var meta_x: int = nivel.desplazamiento_x + 2
		var ida: bool = _alcanzable(m, inicio, func(c: Vector2i) -> bool: return c.x >= meta_x)
		# vuelta: desde la entrada del diseno original hasta el inicio nuevo
		var entrada: Vector2i = _primera_pisable(m, meta_x + 3)
		var vuelta: bool = entrada.x >= 0 and _alcanzable(m, entrada, func(c: Vector2i) -> bool: return c.x <= inicio.x + 1)
		var enemigos_tramo: int = 0
		for e in m.entidades:
			if String(e["t"]) == "enemigo" and int(e["x"]) < nivel.desplazamiento_x: enemigos_tramo += 1
		ok("T19-largo-" + nivel.nombre_nivel, m.ancho == ancho_orig * 6 and ida and vuelta and enemigos_tramo > 0,
			"ancho %d -> %d celdas, se llega a la parte original=%s, se puede volver=%s, enemigos en tramos nuevos=%d" % [ancho_orig, m.ancho, ida, vuelta, enemigos_tramo])
		nivel.queue_free()
		await esperar(3)


func _pisable(m: MapaNivel, c: Vector2i) -> bool:
	return not m.solidos.has(c) and not m.solidos.has(c + Vector2i(0, -1)) and m.solidos.has(c + Vector2i(0, 1))


func _primera_pisable(m: MapaNivel, x: int) -> Vector2i:
	for y in range(m.alto - 2, 0, -1):
		var c: Vector2i = Vector2i(x, y)
		if _pisable(m, c):
			return c
	return Vector2i(-1, -1)


## Busqueda en anchura sobre celdas "de pie" con saltos de hasta 2 bloques hacia arriba y 3 de lado
## (Cascaron 1). Las plataformas delgadas se atraviesan desde abajo.
func _alcanzable(m: MapaNivel, desde: Vector2i, meta: Callable) -> bool:
	var vistos: Dictionary = {desde: true}
	var cola: Array[Vector2i] = [desde]
	var mas_lejos: Vector2i = desde
	while not cola.is_empty():
		var c: Vector2i = cola.pop_front()
		if c.x > mas_lejos.x: mas_lejos = c
		if meta.call(c):
			return true
		for dxx in range(-3, 4):
			for dyy in range(-2, 12):
				var d: Vector2i = c + Vector2i(dxx, dyy)
				if vistos.has(d) or d.x < 0 or d.x >= m.ancho or not _pisable(m, d):
					continue
				# camino libre aproximado: la columna de destino y la de origen sin roca maciza entre medias
				var libre: bool = true
				var y_top: int = mini(c.y, d.y) - 1
				for yy in range(y_top, c.y + 1):
					var cc: Vector2i = Vector2i(c.x, yy)
					if m.solidos.has(cc) and int(m.solidos[cc]) != GeneradorTiles.T.PLATAFORMA:
						libre = false
				for yy in range(y_top, d.y + 1):
					var cd: Vector2i = Vector2i(d.x, yy)
					if m.solidos.has(cd) and int(m.solidos[cd]) != GeneradorTiles.T.PLATAFORMA:
						libre = false
				if not libre:
					continue
				vistos[d] = true
				cola.append(d)
	print("INFO | busqueda desde %s llego como maximo a %s (%d celdas visitadas)" % [desde, mas_lejos, vistos.size()])
	return false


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


## T20-T22: frascos, objetos, fragmentos de luz y remanente.
func _pruebas_inventario() -> void:
	var igd: Node = get_node("/root/InGameData")
	var inv: Node = get_node("/root/Inventario")
	inv.reiniciar()
	igd.reiniciar_partida()
	var nivel: NivelBase = (load(NivelBase.RUTAS_NIVELES[0]) as PackedScene).instantiate() as NivelBase
	get_tree().root.add_child(nivel)
	await esperar(5)
	for en in get_tree().get_nodes_in_group("enemigos"):
		en.process_mode = Node.PROCESS_MODE_DISABLED
	var pj: PersonajeWorm = nivel.jugador
	pj._aplicar_forma(1, 0.0)
	# T20 frascos: maximos 5 / 2 y no se recogen de mas
	var agregados_v: int = 0
	for k in 8:
		if inv.agregar_frasco(false): agregados_v += 1
	var agregados_e: int = 0
	for k in 4:
		if inv.agregar_frasco(true): agregados_e += 1
	ok("T20-frascos-max", inv.frascos_vida == 5 and inv.frascos_esencia == 2, "tras intentar sumar 8 y 4: vida %d/5, esencia %d/2" % [inv.frascos_vida, inv.frascos_esencia])
	igd.vida = 40
	igd.updateUI.emit()
	pj._beber(false)
	var no_ataca: bool = pj._bebiendo > 0.0
	await get_tree().create_timer(1.3).timeout
	ok("T20-beber-vida", igd.vida == mini(40 + inv.CURA_FRASCO_VIDA, igd.vida_max) and inv.frascos_vida == 4 and no_ataca,
		"vida 40 -> %d (cura %d), quedan %d frascos" % [igd.vida, inv.CURA_FRASCO_VIDA, inv.frascos_vida])
	igd.vida = igd.vida_max
	var antes: int = inv.frascos_vida
	pj._beber(false)
	ok("T20-no-desperdicia", inv.frascos_vida == antes, "con la vida llena no se gasta el frasco")
	igd.esencia = 0.0
	pj._bebiendo = 0.0
	pj._beber(true)
	await get_tree().create_timer(1.3).timeout
	ok("T20-beber-esencia", is_equal_approx(igd.esencia, inv.RECARGA_FRASCO_ESENCIA) and inv.frascos_esencia == 1, "esencia 0 -> %.0f, quedan %d" % [igd.esencia, inv.frascos_esencia])
	# T21 objetos rapidos
	inv.objetos = {}
	inv.agregar_objeto("bomba_tinta", 2)
	inv.agregar_objeto("perla_aliento")
	inv.seleccion = inv.ORDEN_OBJETOS.find("bomba_tinta")
	var usado: bool = pj.usar_objeto()
	await esperar(2)
	var bombas: int = 0
	for h in nivel.get_children():
		if h is Arrojable: bombas += 1
	inv.ciclar(1)
	var sel: String = inv.objeto_seleccionado()
	pj._enfriamiento_objeto = 0.0
	igd.estamina = 10.0
	pj.usar_objeto()
	ok("T21-objetos", usado and bombas == 1 and inv.cantidad("bomba_tinta") == 1 and sel == "perla_aliento" and igd.bonus_regen > 0.0 and is_equal_approx(igd.estamina, 100.0),
		"bomba lanzada=%s (quedan %d), Tab -> %s, perla: estamina llena y regeneracion rapida %.0f s" % [usado, inv.cantidad("bomba_tinta"), sel, igd.bonus_regen])
	# T22 fragmentos: los orbes se atraen y suman
	inv.fragmentos = 0
	OrbeLuz.regar(nivel, pj.global_position + Vector2(10, 10), 60)
	await get_tree().create_timer(2.0).timeout
	ok("T22-fragmentos", inv.fragmentos == 60, "60 fragmentos regados cerca -> recogidos %d" % inv.fragmentos)
	# Al morir quedan en un remanente; al golpearlo se recuperan
	inv.dejar_remanente(nivel.indice_nivel, pj.global_position + Vector2(40, 0))
	var perdidos: bool = inv.fragmentos == 0 and int(inv.remanente.get("cantidad", 0)) == 60
	nivel._crear_remanente()
	await esperar(3)
	var rem: RemanenteLuz = null
	for h in nivel.get_children():
		if h is RemanenteLuz: rem = h
	var golpes: int = rem.golpes if rem != null else -1
	if rem != null:
		rem.recibir_dano(10)
	await esperar(5)
	ok("T22-remanente", perdidos and golpes == 1 and inv.fragmentos == 60 and inv.remanente.is_empty(),
		"al morir se pierden (remanente con 60), orbe pequeno de %d golpe(s), al golpearlo vuelven: %d" % [golpes, inv.fragmentos])
	var r2: RemanenteLuz = RemanenteLuz.new()
	r2.configurar(2000)
	var r3: RemanenteLuz = RemanenteLuz.new()
	r3.configurar(500)
	ok("T22-tamanos", r2.golpes == 3 and r3.golpes == 2 and r2.vel_huida > r3.vel_huida, "500 -> %d golpes, 2000 -> %d golpes y huye mas rapido" % [r3.golpes, r2.golpes])
	r2.free()
	r3.free()
	ok("T22-hud", nivel.get_children().any(func(h: Node) -> bool: return h is HudInventario), "HUD de inventario presente")
	# T23 soltar el cascaron: un toque de E no lo suelta, mantenerla 0.6 s si
	pj.cascaron_cercano = null
	pj.altar_cercano = null
	pj._aplicar_forma(1, 0.0)
	Input.action_press("interactuar")
	await esperar(2)
	Input.action_release("interactuar")
	await esperar(30)
	var sigue_tras_toque: bool = pj.forma == FormaStats.Forma.CASCARON_1
	Input.action_press("interactuar")
	await esperar(2)
	await get_tree().create_timer(0.8).timeout
	Input.action_release("interactuar")
	await esperar(2)
	ok("T23-soltar-mantener", sigue_tras_toque and pj.forma == FormaStats.Forma.BASE,
		"toque de E: sigue con cascaron=%s; mantener 0.6 s: queda como parasito=%s" % [sigue_tras_toque, pj.forma == FormaStats.Forma.BASE])
	ok("T23-pantalla-completa", InputMap.has_action("pantalla_completa") and InputMap.action_get_events("pantalla_completa").size() == 2, "F11 y Alt+Enter alternan pantalla completa")
	nivel.queue_free()
	inv.reiniciar()
	igd.reiniciar_partida()
	await esperar(10)


## T24-T31: posesion, un cascaron por nivel, mercader, descanso con fundido, niebla del jefe,
## borrar partida y cinematicas.
func _pruebas_lore() -> void:
	var igd: Node = get_node("/root/InGameData")
	var inv: Node = get_node("/root/Inventario")
	var sg: Node = get_node("/root/SaveGame")
	inv.reiniciar()
	igd.reiniciar_partida()
	# T25 reglas del mapa en los 4 niveles
	for i in NivelBase.RUTAS_NIVELES.size():
		var n: NivelBase = (load(NivelBase.RUTAS_NIVELES[i]) as PackedScene).instantiate() as NivelBase
		n.set_process(false)
		get_tree().root.add_child(n)
		await esperar(2)
		var cuenta: Dictionary = {}
		var vida: int = 0
		var esencia: int = 0
		var casc_recompensa: int = 0
		for e in n.mapa.entidades:
			var t: String = String(e["t"])
			cuenta[t] = int(cuenta.get(t, 0)) + 1
			if t == "consumible":
				if bool(e["esencia"]): esencia += 1
				else: vida += 1
			if t == "arena":
				for r in e["recompensa"]:
					if String(r["t"]) == "cascaron": casc_recompensa += 1
		ok("T25-lore-" + n.nombre_nivel, int(cuenta.get("cascaron", 0)) == 1 and casc_recompensa == 0 and vida <= 1 and esencia <= 1
			and int(cuenta.get("objeto", 0)) == 0 and int(cuenta.get("mercader", 0)) == 1 and int(cuenta.get("niebla", 0)) == 1,
			"cascarones %d (+%d en arenas), frascos en el mapa %d vida / %d esencia, objetos %d, mercaderes %d, nieblas %d" % [
			int(cuenta.get("cascaron", 0)), casc_recompensa, vida, esencia, int(cuenta.get("objeto", 0)), int(cuenta.get("mercader", 0)), int(cuenta.get("niebla", 0))])
		# El minijefe esta hacia el centro (lejos del jefe)
		var x_mj: int = -1
		var x_jefe: int = -1
		for e in n.mapa.entidades:
			if String(e["t"]) == "jefe": x_jefe = int(e["x"])
			if String(e["t"]) == "enemigo" and CatalogoEnemigos.datos(String(e["id"])).has("patron"): x_mj = int(e["x"])
		var centro: int = n.mapa.ancho / 2
		ok("T25-minijefe-centro-" + n.nombre_nivel, x_mj > 0 and absi(x_mj - centro) < n.mapa.ancho / 6 and absi(x_mj - x_jefe) > n.mapa.ancho / 4,
			"minijefe en x=%d (centro %d), jefe en x=%d, ancho %d" % [x_mj, centro, x_jefe, n.mapa.ancho])
		n.queue_free()
		await esperar(3)

	var nivel: NivelBase = (load(NivelBase.RUTAS_NIVELES[0]) as PackedScene).instantiate() as NivelBase
	get_tree().root.add_child(nivel)
	await esperar(5)
	for en in get_tree().get_nodes_in_group("enemigos"):
		en.process_mode = Node.PROCESS_MODE_DISABLED
	var pj: PersonajeWorm = nivel.jugador
	# T24 posesion: E junto al cascaron -> el gusano se mete dentro y toma la forma
	var pick: CascaronPickup = null
	for c in get_tree().get_nodes_in_group("cascarones"):
		if c.get_parent() == nivel: pick = c
	var forma_pick: int = int(pick.forma) if pick != null else -1
	pj.global_position = pick.global_position + Vector2(-8, 10)
	await esperar(4)
	var cerca: bool = pj.cascaron_cercano == pick
	pj._interactuar()
	await esperar(3)
	var poseyendo: bool = pj._poseyendo
	var hay_efecto: bool = nivel.get_children().any(func(h: Node) -> bool: return h is EfectoPosesion)
	await get_tree().create_timer(0.8).timeout
	ok("T24-posesion", cerca and poseyendo and hay_efecto and int(pj.forma) == forma_pick and not is_instance_valid(pick) and not pj._poseyendo,
		"cerca=%s, animacion de posesion=%s, efecto=%s, forma final=%d (esperada %d)" % [cerca, poseyendo, hay_efecto, int(pj.forma), forma_pick])
	# T26 los enemigos no sueltan frascos ni objetos
	var antes: int = 0
	for h in nivel.get_children():
		if h is Consumible: antes += 1
	var matados: int = 0
	for en in get_tree().get_nodes_in_group("enemigos"):
		if en.get_parent() == nivel and en.has_meta(&"comun") and matados < 6:
			en.process_mode = Node.PROCESS_MODE_INHERIT
			en.recibir_dano(100000)
			matados += 1
	await esperar(10)
	var despues: int = 0
	for h in nivel.get_children():
		if h is Consumible: despues += 1
	ok("T26-sin-drops", matados == 6 and despues == antes, "%d enemigos muertos: consumibles en el suelo %d -> %d" % [matados, antes, despues])
	# T27 mercader
	var merc: Mercader = null
	for m in get_tree().get_nodes_in_group("mercaderes"):
		if m.get_parent() == nivel: merc = m
	inv.fragmentos = 1000
	inv.frascos_vida = 2
	var tienda: Tienda = Tienda.new()
	tienda.mercader = merc
	nivel.add_child(tienda)
	await esperar(2)
	var pausado: bool = get_tree().paused
	var precio: int = merc.precio("frasco_vida")
	var compra: bool = tienda.comprar(0)
	var tras: int = inv.fragmentos
	inv.fragmentos = 10
	var sin_dinero: bool = not tienda.comprar(3)
	tienda.cerrar()
	await esperar(2)
	ok("T27-mercader", merc != null and pausado and compra and tras == 1000 - precio and inv.frascos_vida == 3 and sin_dinero and not get_tree().paused,
		"pausa=%s, frasco de vida por %d: fragmentos 1000 -> %d, frascos 2 -> %d; sin dinero rechaza=%s" % [pausado, precio, tras, inv.frascos_vida, sin_dinero])
	# T28 altar: con enemigos cerca no; sin enemigos, pantalla negra y descanso
	var altar: AltarDescanso = null
	for a in get_tree().get_nodes_in_group("altares"):
		if a.get_parent() == nivel and altar == null: altar = a
	pj.global_position = altar.global_position + Vector2(0, -19.5)
	await esperar(3)
	var enemigo: EnemigoMarino = CatalogoEnemigos.crear("gusano_abisal")
	enemigo.process_mode = Node.PROCESS_MODE_DISABLED
	nivel.add_child(enemigo)
	enemigo.global_position = altar.global_position + Vector2(60, -10)
	igd.cambiar_vida(-30)
	var vida0: int = igd.vida
	altar.intentar_descansar()
	await esperar(5)
	var rechazado: bool = igd.vida == vida0 and not pj.bloqueado
	enemigo.queue_free()
	for en in get_tree().get_nodes_in_group("enemigos"):
		if en.global_position.distance_to(altar.global_position) < AltarDescanso.RADIO_ENEMIGOS + 20.0: en.queue_free()
	await esperar(2)
	var jugador_en_altar: bool = altar._jugador == pj
	altar.intentar_descansar()
	await get_tree().create_timer(0.3).timeout
	var bloqueado: bool = pj.bloqueado
	var negro: bool = false
	await get_tree().create_timer(0.4).timeout
	for f in get_tree().get_nodes_in_group("fundido"):
		if (f as Fundido)._rect.color.a > 0.95: negro = true
	await get_tree().create_timer(1.6).timeout
	var fundidos: int = get_tree().get_nodes_in_group("fundido").size()
	ok("T28-descanso", rechazado and bloqueado and negro and igd.vida == igd.vida_max and not pj.bloqueado and fundidos == 0,
		"jugador en el altar=%s; con enemigo a 60 px no descansa=%s; sin enemigos: bloqueado=%s, pantalla negra=%s, vida %d/%d, fundido retirado=%s" % [jugador_en_altar, rechazado, bloqueado, negro, igd.vida, igd.vida_max, fundidos == 0])
	# T29 niebla del jefe: se cruza desde fuera con E y desde dentro no se puede salir
	var niebla: PuertaNiebla = null
	for nb in get_tree().get_nodes_in_group("puertas_niebla"):
		if nb.get_parent() == nivel: niebla = nb
	pj.global_position = Vector2(niebla.global_position.x + 40.0, niebla.global_position.y + 48.0 - 19.5)
	pj.velocity = Vector2.ZERO
	await esperar(3)
	var fuera: bool = niebla._jugador_fuera(pj)
	niebla.interactuar(pj)
	await get_tree().create_timer(1.3).timeout
	var dentro: bool = not niebla._jugador_fuera(pj)
	var y_dentro: float = pj.global_position.y
	niebla.interactuar(pj)
	await get_tree().create_timer(1.2).timeout
	var sigue_dentro: bool = not niebla._jugador_fuera(pj)
	ok("T29-niebla", fuera and dentro and sigue_dentro and not pj.bloqueado and niebla.collision_layer == 3,
		"fuera=%s -> dentro=%s (y=%.0f, niebla y=%.0f), desde dentro no sale=%s, solida otra vez=%s" % [fuera, dentro, y_dentro, niebla.global_position.y, sigue_dentro, niebla.collision_layer == 3])
	# T33 el jefe no sale por la niebla (barrera solo para enemigos) y aparece su barra de vida
	var barrera: bool = false
	for h in niebla.get_children():
		if h is StaticBody2D and (h as StaticBody2D).collision_layer == PuertaNiebla.CAPA_BARRERA_ENEMIGOS: barrera = true
	var jefe_n: EnemigoMarino = nivel._jefe
	var mascara_ok: bool = jefe_n != null and (jefe_n.collision_mask & PuertaNiebla.CAPA_BARRERA_ENEMIGOS) != 0
	var jugador_pasa: bool = (pj.collision_mask & PuertaNiebla.CAPA_BARRERA_ENEMIGOS) == 0
	var barras: int = get_tree().get_nodes_in_group("barra_jefe").size()
	ok("T33-jefe-encerrado", barrera and mascara_ok and jugador_pasa and barras == 1,
		"barrera de niebla para enemigos=%s, el jefe la choca=%s, el jugador no=%s, barra de vida del jefe tras cruzar=%d" % [barrera, mascara_ok, jugador_pasa, barras])
	# Red de seguridad: si el jefe cae muy abajo vuelve a su sitio
	if jefe_n != null:
		jefe_n.global_position = nivel._pie_jefe + Vector2(0, 400)
		await esperar(3)
		var volvio: bool = jefe_n.global_position.distance_to(nivel._pie_jefe) < 40.0
		ok("T33-jefe-vuelve", volvio, "jefe empujado 400 px abajo -> vuelve a su sala=%s" % volvio)
	nivel.queue_free()
	await esperar(5)
	# T30 borrar partida
	sg.espacio = 2
	sg.punto = {"nivel": 0, "forma": 0, "esencia": 0.0, "pos": null}
	sg.guardar()
	var existia: bool = sg.existe(2)
	sg.borrar(2)
	ok("T30-borrar-partida", existia and not sg.existe(2) and sg.espacio == -1, "existia=%s, tras borrar existe=%s, espacio activo=%d" % [existia, sg.existe(2), sg.espacio])
	sg.punto = {}
	# T31 cinematica de inicio (partida nueva) y final
	inv.reiniciar()
	igd.reiniciar_partida()
	sg.intro_vista = false
	var n0: NivelBase = (load(NivelBase.RUTAS_NIVELES[0]) as PackedScene).instantiate() as NivelBase
	get_tree().root.add_child(n0)
	await esperar(5)
	var cine: Node = null
	for h in n0.get_children():
		if h is CinematicaInicio: cine = h
	var bloq: bool = n0.jugador.bloqueado
	var hubo: bool = cine != null
	var enemigos_quietos: bool = true
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.can_process(): enemigos_quietos = false
	await get_tree().create_timer(5.0).timeout
	var sin_tocar: bool = n0.jugador.bloqueado
	await get_tree().create_timer(6.5).timeout
	var enemigos_activos: bool = true
	for e in get_tree().get_nodes_in_group("enemigos"):
		if not e.can_process() and not e.has_meta(&"dormido"): enemigos_activos = false   # los lejanos duermen (rendimiento)
	ok("T31-cinematica-inicio", hubo and bloq and sin_tocar and not n0.jugador.bloqueado and sg.intro_vista and not is_instance_valid(cine),
		"cinematica=%s, jugador quieto durante ella=%s, al terminar se mueve=%s, marcada como vista=%s" % [hubo, bloq and sin_tocar, not n0.jugador.bloqueado, sg.intro_vista])
	ok("T32-cinematica-enemigos-quietos", enemigos_quietos and enemigos_activos,
		"durante la cinematica los enemigos estan congelados=%s; al terminar vuelven a moverse=%s" % [enemigos_quietos, enemigos_activos])
	n0.queue_free()
	await esperar(5)
	var fin: Node = (load("res://escenas/cinematicas/final.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(fin)
	await get_tree().create_timer(9.5).timeout
	var arde: bool = fin._brasas.emitting and fin._sol.scale.x > 100.0
	ok("T31-cinematica-final", arde, "a los 9.5 s el sol mide %.0f px y el gusano arde=%s" % [fin._sol.scale.x, fin._brasas.emitting])
	fin.set_process(false)
	fin.queue_free()
	await esperar(5)
	inv.reiniciar()
	igd.reiniciar_partida()


## T34: con S se baja de una plataforma delgada; T35: el remanente huye mas rapido.
func _pruebas_detalles() -> void:
	var nivel: NivelBase = (load(NivelBase.RUTAS_NIVELES[0]) as PackedScene).instantiate() as NivelBase
	get_tree().root.add_child(nivel)
	await esperar(5)
	var m: MapaNivel = nivel.mapa
	var pj: PersonajeWorm = nivel.jugador
	var celda: Vector2i = Vector2i(-1, -1)
	for c in m.solidos.keys():
		var p: Vector2i = c
		if int(m.solidos[p]) != GeneradorTiles.T.PLATAFORMA or p.x < 20:
			continue
		var libre: bool = true
		for dy in range(-3, 4):
			if dy != 0 and m.solidos.has(p + Vector2i(0, dy)): libre = false
			if m.solidos.has(p + Vector2i(1, dy)) and dy != 0: libre = false
		if libre and m.solidos.has(p + Vector2i(1, 0)):
			celda = p
			break
	var sobre: bool = false
	var bajo: bool = false
	var y0: float = 0.0
	if celda.x >= 0:
		pj.global_position = Vector2(celda.x * 16 + 16, celda.y * 16 - 19.5 - 1.0)
		pj.velocity = Vector2.ZERO
		await esperar(20)
		sobre = pj.is_on_floor() and pj.sobre_plataforma()
		y0 = pj.global_position.y
		Input.action_press("abajo")
		await esperar(2)
		Input.action_release("abajo")
		await get_tree().create_timer(0.35).timeout
		bajo = pj.global_position.y > y0 + 12.0
	ok("T34-bajar-plataforma", sobre and bajo,
		"plataforma en %s: de pie sobre ella=%s; con S baja=%s (y %.0f -> %.0f)" % [celda, sobre, bajo, y0, pj.global_position.y])
	nivel.queue_free()
	await esperar(5)
	var r: RemanenteLuz = RemanenteLuz.new()
	r.configurar(100)
	var v1: float = r.vel_huida
	r.configurar(2000)
	var v3: float = r.vel_huida
	r.free()
	ok("T35-remanente-rapido", v1 >= 15.0 and v3 >= 34.0, "velocidad de huida: pequeno %.0f, grande %.0f" % [v1, v3])


## Ronda 7: diversidad de enemigos, cuartos secretos y cofres, fauna, anti-atasco,
## barreras de la arena, barras de enemigos fuera del ASCII, texto centrado y fondo de la superficie.
func _pruebas_r7() -> void:
	for i in NivelBase.RUTAS_NIVELES.size():
		var n: NivelBase = (load(NivelBase.RUTAS_NIVELES[i]) as PackedScene).instantiate() as NivelBase
		get_tree().root.add_child(n)
		await esperar(3)
		var tipos: Dictionary = {}
		var total: int = 0
		var secretos: int = 0
		var cofres: int = 0
		var fauna: int = 0
		for e in n.mapa.entidades:
			match String(e["t"]):
				"enemigo":
					tipos[String(e["id"])] = int(tipos.get(String(e["id"]), 0)) + 1
					total += 1
				"secreto": secretos += 1
				"cofre": cofres += 1
				"fauna": fauna += 1
		var max_un_tipo: int = 0
		for k in tipos: max_un_tipo = maxi(max_un_tipo, int(tipos[k]))
		var nuevos: int = 0
		for k in CatalogoEnemigos.ZONAS[i]:
			if tipos.has(String(k)): nuevos += 1
		ok("T36-diversidad-N%d" % i, tipos.size() >= 5 and float(max_un_tipo) <= float(total) * 0.45,
			"%d enemigos de %d tipos (el mas repetido: %d); de la lista de la zona aparecen %d" % [total, tipos.size(), max_un_tipo, nuevos])
		ok("T37-secretos-N%d" % i, secretos >= 1 and cofres >= secretos and fauna >= 4,
			"cuartos secretos=%d, cofres=%d, grupos de fauna=%d" % [secretos, cofres, fauna])
		if i == 1:
			# Entrar al cuarto secreto lo revela; abrir el cofre suelta luz
			var sec: Dictionary = {}
			for e in n.mapa.entidades:
				if String(e["t"]) == "secreto": sec = e; break
			var r: Array = sec["rects"][1]
			n.jugador.global_position = Vector2((int(r[0]) + 3) * 16.0, (int(r[1]) + int(r[3])) * 16.0 - 19.5)
			n.jugador.velocity = Vector2.ZERO
			await esperar(20)
			ok("T38-secreto-revelado", n.secretos_encontrados == 1, "al entrar en la camara: secretos_encontrados=%d" % n.secretos_encontrados)
			var cofre: CofreTesoro = null
			for c in n.get_children():
				if c is CofreTesoro: cofre = c; break
			cofre.interactuar(n.jugador)
			await esperar(5)
			var orbes: int = 0
			for c in n.get_children():
				if c is OrbeLuz: orbes += 1
			ok("T38-cofre", cofre._abierto and orbes > 0, "cofre abierto=%s, orbes de luz sueltos=%d" % [cofre._abierto, orbes])
		if i == 3:
			# Fondo de la superficie: en un salto (la camara sube 40 px en 0.4 s) el fondo casi no se mueve
			var h: HorizonteSuperficie = null
			for c in n.find_children("*", "HorizonteSuperficie", true, false): h = c
			var y0: float = h.global_position.y
			n.jugador.global_position.y -= 40.0
			n.camara.reset_smoothing()
			await get_tree().create_timer(0.4).timeout
			var dy: float = absf(h.global_position.y - y0)
			ok("T39-fondo-no-salta", h != null and dy < 12.0, "la camara sube 40 px y el fondo se mueve %.1f px en 0.4 s" % dy)
			# Anti-atasco: metido en la roca -> cuenta regresiva -> reaparece en el altar
			var celda: Vector2i = Vector2i(-1, -1)
			for c in n.mapa.solidos.keys():
				var p: Vector2i = c
				var lleno: bool = true
				for dx in range(-2, 3):
					for dy2 in range(-3, 3):
						if not n.mapa.es_solido(p.x + dx, p.y + dy2) or int(n.mapa.solidos.get(Vector2i(p.x + dx, p.y + dy2), 0)) == GeneradorTiles.T.PLATAFORMA:
							lleno = false
				if lleno and p.x > 30: celda = p; break
			n.jugador.global_position = Vector2(celda.x * 16 + 8, celda.y * 16)
			n.jugador.velocity = Vector2.ZERO
			await esperar(3)
			var embebido: bool = n.embebido_en_roca()
			n._atasco_seg = NivelBase.SEG_ATASCO - 1
			await get_tree().create_timer(1.3).timeout
			var cuenta: bool = n._cuenta > 0.0
			await get_tree().create_timer(NivelBase.SEG_CUENTA + 1.6).timeout
			var vuelta: bool = n.jugador.global_position.distance_to(n._punto_inicio) < 24.0
			ok("T40-anti-atasco", embebido and cuenta and vuelta,
				"metido en la roca=%s, cuenta regresiva=%s, reaparecio en el altar=%s" % [embebido, cuenta, vuelta])
		n.queue_free()
		await esperar(5)
	# Arena: si la barrera aparece encima del jugador, lo empuja hacia adentro; reiniciar la abre
	var mundo: Node2D = Node2D.new()
	get_tree().root.add_child(mundo)
	var pj: PersonajeWorm = (load("res://escenas/personajes/personaje_worm/personaje.tscn") as PackedScene).instantiate() as PersonajeWorm
	mundo.add_child(pj)
	pj.global_position = Vector2(104, 100)
	var arena: ArenaOleadas = ArenaOleadas.new()
	var barreras: Array[Rect2] = [Rect2(96, 0, 16, 160), Rect2(400, 0, 16, 160)]
	arena.configurar(Rect2(96, 0, 320, 160), [[["medusa_kelp", 15, 8]]], barreras)
	mundo.add_child(arena)
	await esperar(2)
	arena._jugador = pj
	arena._activa = true
	arena._iniciar()
	await esperar(4)
	var fuera: bool = pj.global_position.x >= 112.0 + 11.0
	var enemigos: int = arena._enemigos.size()
	arena.reiniciar()
	await esperar(4)
	ok("T41-arena-barrera", fuera and enemigos == 1 and not arena._activa and arena._cuerpos.is_empty(),
		"jugador en x=104 -> empujado a x=%.0f; oleada=%d; tras reiniciar: activa=%s, barreras=%d" % [pj.global_position.x, enemigos, arena._activa, arena._cuerpos.size()])
	# Barras de enemigos: se dibujan en una capa encima del ASCII (capa 3), no en el mundo
	var en: EnemigoMarino = CatalogoEnemigos.crear("cangrejo_ciego")
	en.position = Vector2(250, 140)
	mundo.add_child(en)
	await esperar(2)
	en._actualizar_barra()
	var barras: Node = get_tree().get_first_node_in_group(&"barras_enemigos")
	var capa_ok: bool = barras != null and (barras.get_parent() as CanvasLayer).layer == 3 and (barras as BarrasEnemigos)._lista.has(en)
	ok("T42-barras-fuera-ascii", capa_ok, "barra registrada en CanvasLayer 3 (encima del filtro ASCII)=%s" % capa_ok)
	# Texto del mundo: queda centrado sobre su objeto aunque el texto sea largo
	var ancla: Node2D = Node2D.new()
	ancla.position = Vector2(200, 100)
	mundo.add_child(ancla)
	var lb: Label = Label.new()
	lb.size = Vector2(40, 10)
	lb.position = Vector2(-20, -30)
	ancla.add_child(lb)
	lb.text = "E: atravesar la niebla del guardian"
	TextoMundo.elevar(lb, Vector2(0, -25))
	await esperar(3)
	var centro: float = lb.position.x + lb.size.x * 0.5
	var esperado: float = (ancla.get_global_transform_with_canvas() * Vector2(0, -25)).x
	ok("T43-texto-centrado", absf(centro - esperado) <= 1.5, "centro del texto %.1f vs objeto %.1f" % [centro, esperado])
	mundo.queue_free()
	await esperar(5)


## Ronda 8: frames de invulnerabilidad mas largos y dash invulnerable.
func _pruebas_r8() -> void:
	var igd: Node = get_node("/root/InGameData")
	igd.reiniciar_partida()
	var mundo: Node2D = Node2D.new()
	get_tree().root.add_child(mundo)
	var pj: PersonajeWorm = (load("res://escenas/personajes/personaje_worm/personaje.tscn") as PackedScene).instantiate() as PersonajeWorm
	mundo.add_child(pj)
	pj.global_position = Vector2(100, 100)
	await esperar(3)
	var v0: int = igd.vida
	EnemigoMarino.danar_jugador(pj, 10)
	var v1: int = igd.vida
	await get_tree().create_timer(0.6).timeout
	EnemigoMarino.danar_jugador(pj, 10)
	var v2: int = igd.vida
	var parpadea: bool = pj.titere.modulate.a < 1.0 or pj.titere.modulate.r > 1.05
	await get_tree().create_timer(0.6).timeout
	EnemigoMarino.danar_jugador(pj, 10)
	var v3: int = igd.vida
	ok("T44-frames-invulnerabilidad", v1 == v0 - 10 and v2 == v1 and v3 == v1 - 10 and parpadea,
		"vida %d -> golpe %d -> a los 0.6 s sigue %d (parpadea=%s) -> a los 1.2 s %d" % [v0, v1, v2, parpadea, v3])
	await get_tree().create_timer(1.1).timeout
	var antes: int = igd.vida
	pj.dashing = true
	EnemigoMarino.danar_jugador(pj, 25)
	pj.damage_jugador(null)
	var b: ProyectilEnemigo = ProyectilEnemigo.new()
	b.direccion = Vector2.LEFT
	b.dano = 15
	mundo.add_child(b)
	b._on_body_entered(pj)
	await esperar(2)
	var sigue: bool = is_instance_valid(b) and not b.is_queued_for_deletion()
	pj.dashing = false
	ok("T45-dash-invulnerable", igd.vida == antes and sigue,
		"durante el dash: vida %d -> %d (golpe, contacto y proyectil); el proyectil lo atraviesa=%s" % [antes, igd.vida, sigue])
	mundo.queue_free()
	igd.reiniciar_partida()
	await esperar(5)


## Ronda 10: hechizos W/S + Shift, efectos de objetos, fondo anclado del nivel 3 y menus adornados.
func _pruebas_r10() -> void:
	var igd: Node = get_node("/root/InGameData")
	igd.reiniciar_partida()
	var mundo: Node2D = Node2D.new()
	get_tree().root.add_child(mundo)
	var suelo: StaticBody2D = StaticBody2D.new()
	suelo.collision_layer = 1
	var forma: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(2000, 32)
	forma.shape = rect
	suelo.add_child(forma)
	mundo.add_child(suelo)
	suelo.global_position = Vector2(0, 216)
	var pj: PersonajeWorm = (load("res://escenas/personajes/personaje_worm/personaje.tscn") as PackedScene).instantiate() as PersonajeWorm
	mundo.add_child(pj)
	pj.global_position = Vector2(0, 160)
	pj._aplicar_forma(1 as FormaStats.Forma, 999.0)
	await esperar(20)
	# --- T46: W + Shift (aullido) dana al enemigo de ARRIBA y no al de al lado ---
	var arriba: EnemigoMarino = CatalogoEnemigos.crear(String(CatalogoEnemigos.DATOS.keys()[0]))
	var lado: EnemigoMarino = CatalogoEnemigos.crear(String(CatalogoEnemigos.DATOS.keys()[0]))
	mundo.add_child(arriba)
	mundo.add_child(lado)
	arriba.vida = 999
	lado.vida = 999
	arriba.global_position = pj.global_position + Vector2(0, -50)
	lado.global_position = pj.global_position + Vector2(90, 0)
	arriba.process_mode = Node.PROCESS_MODE_PAUSABLE
	await esperar(2)
	arriba.global_position = pj.global_position + Vector2(0, -50)
	lado.global_position = pj.global_position + Vector2(90, 0)
	igd.esencia = 100.0
	igd.estamina = 100.0
	var esencia0: float = igd.esencia
	Input.action_press("arriba")
	pj._intentar_magia()
	Input.action_release("arriba")
	await get_tree().create_timer(0.3).timeout
	ok("T46-aullido-arriba", arriba.vida < 999 and lado.vida == 999 and igd.esencia < esencia0,
		"enemigo arriba %d (dos golpes), enemigo al lado %d, esencia %.0f -> %.0f" % [arriba.vida, lado.vida, esencia0, igd.esencia])
	arriba.queue_free()
	lado.queue_free()
	await esperar(3)
	# --- T47: S + Shift en el aire: picada invulnerable y onda en area al aterrizar ---
	pj.global_position = Vector2(0, 60)
	pj.velocity = Vector2.ZERO
	await esperar(2)
	var cerca: EnemigoMarino = CatalogoEnemigos.crear(String(CatalogoEnemigos.DATOS.keys()[0]))
	mundo.add_child(cerca)
	cerca.vida = 999
	await esperar(1)
	cerca.global_position = Vector2(36, 199)
	igd.esencia = 100.0
	igd.estamina = 100.0
	var vida_pj: int = igd.vida
	Input.action_press("abajo")
	pj._intentar_magia()
	Input.action_release("abajo")
	var picando: bool = pj.descendiendo
	EnemigoMarino.danar_jugador(pj, 10)
	var invul: bool = igd.vida == vida_pj
	var cuadros: int = 0
	while pj.descendiendo and cuadros < 120:
		await esperar(1)
		cuadros += 1
		cerca.global_position = Vector2(36, 199)
	await esperar(2)
	ok("T47-descenso-area", picando and invul and not pj.descendiendo and pj.is_on_floor() and cerca.vida < 999,
		"picada=%s invulnerable=%s aterrizo en %d cuadros, enemigo a 36 px: vida %d" % [picando, invul, cuadros, cerca.vida])
	cerca.queue_free()
	# --- T48: efectos de alga, perla y bomba de tinta ---
	igd.vida = maxi(1, igd.vida_max - 30)
	pj._alga_restante = 0.0
	pj._enfriamiento_objeto = 0.0
	EfectoAura.aplicar(pj, "alga", 1.0, pj.centro_cuerpo)
	EfectoAura.aplicar(pj, "alga", 1.0, pj.centro_cuerpo)   # reusar: solo reinicia el tiempo
	EfectoAura.aplicar(pj, "perla", 1.0, pj.centro_cuerpo)
	await esperar(2)
	var auras: int = 0
	for h in pj.get_children():
		if h is EfectoAura:
			auras += 1
	var bomba: Arrojable = Arrojable.crear("bomba_tinta", Vector2.RIGHT)
	mundo.add_child(bomba)
	bomba.global_position = Vector2(0, 190)
	bomba._explotar()
	await esperar(3)
	var charco: bool = false
	for h in mundo.get_children():
		if h is Polygon2D and (h as Polygon2D).color.r < 0.1 and (h as Polygon2D).z_index == 5:
			charco = true
	await get_tree().create_timer(2.6).timeout
	var quedan: int = 0
	for h in pj.get_children():
		if h is EfectoAura:
			quedan += 1
	ok("T48-efectos-objetos", auras == 2 and quedan == 0 and charco,
		"auras activas %d (alga reusada + perla), se borran solas (quedan %d), charco de tinta=%s" % [auras, quedan, charco])
	mundo.queue_free()
	igd.reiniciar_partida()
	await esperar(3)
	# --- T49: fondo ASCII anclado a pantalla (parpadeo del nivel 3) ---
	var ascii: AsciiPost = (load("res://escenas/efectos/ascii_post.tscn") as PackedScene).instantiate() as AsciiPost
	get_tree().root.add_child(ascii)
	await esperar(2)
	ascii.fondo_anclado_pantalla = true
	var mat_ok: bool = false
	for n in ascii.find_children("*", "CanvasItem", true, false):
		var m: ShaderMaterial = (n as CanvasItem).material as ShaderMaterial
		if m != null and m.get_shader_parameter("fondo_anclado_pantalla") == true:
			mat_ok = true
	var n3: Script = load("res://scripts/niveles/nivel_03_superficie.gd") as Script
	var src_ok: bool = n3.source_code.contains("fondo_ascii_pantalla = true")
	ok("T49-fondo-anclado-n3", mat_ok and src_ok, "uniform en el shader=%s, el nivel 3 lo activa=%s" % [mat_ok, src_ok])
	ascii.queue_free()
	# --- T50: menus con adornos (marco, separador, consejo de pausa) ---
	var pausa: MenuPausa = MenuPausa.new()
	get_tree().root.add_child(pausa)
	await esperar(2)
	pausa.abrir()
	await esperar(2)
	var marcos: int = 0
	for n2 in pausa.find_children("*", "Control", true, false):
		if n2 is MarcoAbisal:
			marcos += 1
	var consejo: bool = pausa._consejo.text.begins_with("Consejo:")
	pausa.cerrar()
	pausa.queue_free()
	await esperar(2)
	ok("T50-menus-adornados", marcos >= 3 and consejo and not get_tree().paused,
		"marcos/separadores en pausa+opciones=%d, consejo=%s" % [marcos, consejo])
