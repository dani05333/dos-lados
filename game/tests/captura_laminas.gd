extends SceneTree
## Revisa que cada mejora tenga su lámina y captura el Laboratorio de cada país,
## bajando de a una pantalla (en un archivo de partida aparte, no en tu partida).
## Necesita ventana (no usar --headless). Correr con:
## godot --path game --script res://tests/captura_laminas.gd -- <carpeta>

const ALTO := 1560
var _carpeta: String = ""
var _errores: Array[String] = []


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, ALTO)
	for mejora: Dictionary in root.get_node("Contenido").call("mejoras").get("mejoras", []):
		var ruta := "res://assets/interfaz/mejora_%s.png" % mejora.get("id", "")
		if not ResourceLoader.exists(ruta):
			_errores.append("falta la lámina de " + str(mejora.get("id", "")))
	for nombre in ["cofre", "candado", "figura_fi_infanteria"]:
		if not ResourceLoader.exists("res://assets/interfaz/%s.png" % nombre):
			_errores.append("falta " + nombre)
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://captura_partida.json")
	juego.call("sumar_recompensa", "de", {"mando": 11, "botin": 3, "experiencia": {"infanteria": 7, "tanque": 2}})
	juego.call("sumar_recompensa", "fi", {"mando": 4, "botin": 1, "experiencia": {"infanteria": 3}})
	juego.call("guardar")
	change_scene_to_file("res://scenes/laboratorio.tscn")
	await _segundos(0.8)
	var lab: Node = current_scene
	for pais in ["de", "pl", "fi"]:
		lab.call("_elegir_pais", pais)
		await _segundos(0.4)
		var desplazable: ScrollContainer = lab.find_children("*", "ScrollContainer", true, false)[0]
		var paso := 0
		while true:
			desplazable.scroll_vertical = paso * 1100
			await _segundos(0.3)
			_foto("%s_%d" % [pais, paso])
			if desplazable.scroll_vertical < paso * 1100 or paso >= 6:
				break
			paso += 1
	juego.call("borrar_guardado")
	if _errores.is_empty():
		print("Láminas: todo bien")
	else:
		for error in _errores:
			push_error(error)
	quit()


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/laminas_%s.png" % [_carpeta, nombre])
