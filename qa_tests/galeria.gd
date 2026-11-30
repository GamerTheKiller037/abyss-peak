extends Node2D
# Galeria visual: las 4 formas del jugador y todos los enemigos del catalogo, con y sin ASCII.
# Ejecutar con F6 sobre galeria.tscn (o en xvfb) para revisar siluetas.
var salida: String = "user://capturas_qa/"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(salida)
	RenderingServer.set_default_clear_color(Color(0.05, 0.06, 0.1))
	var cam: Camera2D = Camera2D.new()
	cam.position = Vector2(213, 120)
	add_child(cam)
	var suelo: Polygon2D = Polygon2D.new()
	suelo.polygon = PackedVector2Array([Vector2(-200, 0), Vector2(800, 0), Vector2(800, 6), Vector2(-200, 6)])
	suelo.color = Color(0.3, 0.32, 0.4)
	for y in [60.0, 130.0, 220.0]:
		var s2: Polygon2D = suelo.duplicate() as Polygon2D
		s2.position.y = y
		add_child(s2)
	var luz: PointLight2D = PointLight2D.new()
	luz.texture = GeneradorTiles.textura_luz()
	luz.texture_scale = 12.0
	luz.position = Vector2(213, 100)
	add_child(luz)
	# formas del jugador (titeres sin fisica)
	for f in 4:
		var raiz: Node2D = TitereJugador.crear_visual_cascaron(f)
		raiz.position = Vector2(40 + f * 50, 60)
		raiz.scale = Vector2.ONE
		add_child(raiz)
		raiz.add_to_group("ascii_entidad")
	# enemigos
	var ids: Array = CatalogoEnemigos.DATOS.keys()
	for i in ids.size():
		var e: EnemigoMarino = CatalogoEnemigos.crear(String(ids[i]))
		var fila: int = 0 if i < 10 else 1
		e.position = Vector2(20 + (i % 10) * 42, 130.0 if fila == 0 else 220.0)
		e.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(e)
	var ascii: AsciiPost = (load("res://escenas/efectos/ascii_post.tscn") as PackedScene).instantiate() as AsciiPost
	add_child(ascii)
	_capturar.call_deferred()

func _capturar() -> void:
	for k in 30: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(salida + "galeria_ascii.png")
	AsciiPost.activo_global = false
	for k in 5: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(salida + "galeria_sin_ascii.png")
	AsciiPost.activo_global = true
	if DisplayServer.get_name() != "headless" and OS.has_feature("editor") == false:
		get_tree().quit()
