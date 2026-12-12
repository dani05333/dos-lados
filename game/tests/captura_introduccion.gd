extends SceneTree
## Abre la pantalla de inicio como alguien que ya vio la bienvenida pero no la introducción,
## y guarda una foto por tarjeta y otra del mapa al terminar.
## Usa un guardado de prueba: no toca tu partida. Necesita ventana (no usar --headless).
## godot --path game --script res://tests/captura_introduccion.gd -- <carpeta>

var _carpeta: String = ""


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://prueba_introduccion.json")
	juego.call("borrar_guardado")
	juego.set("vio_bienvenida", true)
	juego.set("vio_introduccion", false)
	juego.call("guardar")

	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(1.6)
	var intro: Node = current_scene.get_child(current_scene.get_child_count() - 1)
	var tarjetas: int = (intro.get("_tarjetas") as Array).size()
	for i in tarjetas:
		_foto("tarjeta_%d" % (i + 1))
		if i < tarjetas - 1:
			intro.call("_ir_a", 1)
			await _segundos(1.2)
	# Salta (no empieza la batalla) para ver el mapa de vuelta en su lugar.
	intro.call("_terminar", false)
	await _segundos(1.6)
	_foto("z_fin")
	juego.call("borrar_guardado")
	quit()


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/intro_%s.png" % [_carpeta, nombre])
