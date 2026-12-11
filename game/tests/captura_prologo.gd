extends SceneTree
## Recorre el prólogo de un país y guarda una imagen PNG de cada paso.
## Necesita ventana (no usar --headless). No toca tu partida guardada. Correr con:
## godot --path game --script res://tests/captura_prologo.gd -- <carpeta> [país]

const ESCENA := "res://scenes/escena.tscn"
const MAXIMO_PASOS := 60


func _init() -> void:
	_recorrer.call_deferred()


func _recorrer() -> void:
	var argumentos := OS.get_cmdline_user_args()
	var carpeta: String = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	var pais: String = argumentos[1] if argumentos.size() > 1 else "de"
	root.size = Vector2i(720, 1280)

	var juego: Node = root.get_node("Juego")
	juego.ruta_guardado = "user://captura_partida.json"
	juego.nueva_partida(pais)
	change_scene_to_file(ESCENA)

	for numero in MAXIMO_PASOS:
		await _esperar(20)  # deja terminar la aparición suave del texto
		var ruta := "%s/prologo_%s_%02d.png" % [carpeta, pais, numero]
		root.get_texture().get_image().save_png(ruta)
		print("Guardé ", ruta)
		# Si el texto no cabe, otra imagen con el texto deslizado hasta abajo.
		var scroll: ScrollContainer = current_scene.get("_scroll")
		if scroll != null and scroll.get_v_scroll_bar().max_value > scroll.size.y:
			scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
			await _esperar(3)
			root.get_texture().get_image().save_png(ruta.replace(".png", "_abajo.png"))
		var paso: Dictionary = root.get_node("Contenido").paso(pais, juego.paso)
		if paso.is_empty() or paso.get("tipo", "") == "fin":
			break
		current_scene.call("_continuar")

	juego.borrar_guardado()
	quit()


func _esperar(cuadros: int) -> void:
	for i in cuadros:
		await process_frame
	await RenderingServer.frame_post_draw
