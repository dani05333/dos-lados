extends SceneTree
## Las figuras propias de cada país (hojas de Gemini del 2026-12-16): barcos británicos,
## franceses, italianos y alemanes; soldados italianos, griegos, británicos y franceses; y el
## Laboratorio de Reino Unido, Francia y Grecia con las láminas de la hoja 5.
## Usa un guardado de prueba (no toca tu partida). Necesita ventana (no --headless). Correr con:
## godot --path game --script res://tests/captura_fichas.gd -- <carpeta>

const BATALLAS := {"mers-el-kebir": 0.7, "matapan": 0.7, "elaia-kalamas": 0.6, "dunkerque": 0.55, "drobak": 0.7, "arras": 0.6}

var _carpeta: String = ""


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://captura_fichas.json")
	juego.call("borrar_guardado")
	juego.set("vio_bienvenida", true)
	juego.set("vio_introduccion", true)
	for pais: String in ["gb", "fr", "gr"]:
		juego.call("sumar_recompensa", pais, {"mando": 30, "botin": 5, "experiencia": {}})
	juego.call("guardar")
	for id: String in BATALLAS:
		juego.set("batalla", id)
		change_scene_to_file("res://scenes/batalla/batalla.tscn")
		await _segundos(1.4)
		var batalla: Node = current_scene
		batalla.get("_objetivo").call("minimizar")
		batalla.get("camara").call("poner_zoom", BATALLAS[id])
		await _segundos(2.5)
		_foto(id)
	change_scene_to_file("res://scenes/laboratorio.tscn")
	await _segundos(0.8)
	var lab: Node = current_scene
	for pais: String in ["gb", "fr", "gr"]:
		lab.call("_elegir_pais", pais)
		await _segundos(0.6)
		_foto("lab_%s" % pais)
	juego.call("borrar_guardado")
	quit()


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/fichas_%s.png" % [_carpeta, nombre])
