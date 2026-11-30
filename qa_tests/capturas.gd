extends Node
var salida: String = "user://capturas_qa/"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(salida)
	_run.call_deferred()

func _ascii(nivel: Node, on: bool) -> void:
	for n in nivel.find_children("*", "CanvasLayer", true, false):
		if n.get_script() != null and String(n.get_script().resource_path).ends_with("ascii_post.gd"):
			n.visible = on
			for h in n.get_children(): if h is CanvasItem: h.visible = on

func _run() -> void:
	var menu: Node = (load("res://escenas/ui/menu_principal.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(menu)
	for k in 90: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(salida + "menu.png")
	menu._abrir_opciones()
	for k in 5: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(salida + "menu_opciones.png")
	menu.queue_free()
	for k in 5: await get_tree().process_frame
	var i: int = 0
	for ruta in NivelBase.RUTAS_NIVELES:
		var nivel: NivelBase = (load(ruta) as PackedScene).instantiate() as NivelBase
		get_tree().root.add_child(nivel)
		for k in 150: await get_tree().process_frame
		var fps_acum: float = 0.0
		var t0: int = Time.get_ticks_usec()
		var frames: int = 0
		for k in 120:
			await get_tree().process_frame
			frames += 1
		var dt: float = float(Time.get_ticks_usec() - t0) / 1e6
		print("FPS | %s | ascii on | %.1f fps (lavapipe/CPU)" % [nivel.nombre_nivel, frames / dt])
		get_viewport().get_texture().get_image().save_png(salida + "nivel%d_ascii.png" % i)
		for sv in nivel.find_children("Mascara*", "SubViewport", true, false):
			(sv as SubViewport).get_texture().get_image().save_png(salida + "nivel%d_%s.png" % [i, sv.name])
		_ascii(nivel, false)
		for k in 5: await get_tree().process_frame
		t0 = Time.get_ticks_usec()
		for k in 120: await get_tree().process_frame
		dt = float(Time.get_ticks_usec() - t0) / 1e6
		print("FPS | %s | ascii off | %.1f fps (lavapipe/CPU)" % [nivel.nombre_nivel, 120.0 / dt])
		get_viewport().get_texture().get_image().save_png(salida + "nivel%d_sin_ascii.png" % i)
		nivel.queue_free()
		get_node("/root/InGameData").reiniciar_partida()
		for k in 10: await get_tree().process_frame
		i += 1
	get_tree().quit(0)
