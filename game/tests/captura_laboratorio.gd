extends SceneTree
## Captura el Laboratorio con un ejército alemán de prueba (en un archivo aparte, no en tu partida).
## Necesita ventana (no usar --headless). Correr con:
## godot --path game --script res://tests/captura_laboratorio.gd -- <carpeta>

var _carpeta: String = ""


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://captura_partida.json")
	juego.call("sumar_recompensa", "de", {"mando": 11, "botin": 3, "experiencia": {"infanteria": 7, "tanque": 2}})
	juego.call("guardar")
	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(0.8)
	_foto("a_inicio_con_punto")
	change_scene_to_file("res://scenes/laboratorio.tscn")
	await _segundos(0.8)
	_foto("b_laboratorio")
	var lab: Node = current_scene
	var mejoras: Array = Contenido_mejoras()
	lab.call("_mejorar", mejoras[2], "")
	lab.call("_pedir", {"tipo": "tanque", "costo": 4})
	lab.call("_pedir", {"tipo": "infanteria", "costo": 2})
	await _segundos(0.5)
	_foto("c_despues_de_comprar")
	print("ejército: ", juego.call("ejercito", "de"))
	lab.call("_elegir_pais", "pl")
	await _segundos(0.5)
	_foto("d_polonia")
	juego.call("borrar_guardado")
	quit()


func Contenido_mejoras() -> Array:
	return root.get_node("Contenido").call("mejoras").get("mejoras", [])


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/lab_%s.png" % [_carpeta, nombre])
