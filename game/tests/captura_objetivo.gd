extends SceneTree
## La marca del objetivo en la batalla: el alfiler dorado que flota sobre la casilla y el aro que
## late, aunque haya una unidad encima. Una batalla de tomar (Sedán) y una de resistir (Bastogne),
## de cerca y con el mapa entero. Usa un guardado de prueba (no toca tu partida).
## Necesita ventana (no --headless). Correr con:
## godot --path game --script res://tests/captura_objetivo.gd -- <carpeta>

const BATALLAS := ["sedan", "bastogne"]

var _carpeta: String = ""


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://captura_objetivo.json")
	juego.call("borrar_guardado")
	for visto in ["vio_bienvenida", "vio_introduccion", "vio_tutorial"]:
		juego.set(visto, true)
	for id: String in BATALLAS:
		juego.set("batalla", id)
		change_scene_to_file("res://scenes/batalla/batalla.tscn")
		await _segundos(1.4)
		var batalla: Node = current_scene
		batalla.get("_objetivo").call("minimizar")
		var mapa: Node = batalla.get("mapa")
		var objetivo: Vector2i = mapa.get("objetivo")
		var encima := false
		for u: Node in batalla.get("unidades"):
			if u.get("casilla") == objetivo:
				encima = true
		print("%s: objetivo %s, unidad encima: %s" % [id, objetivo, encima])
		batalla.get("camara").call("poner_zoom", 1.0)
		await _segundos(1.0)
		var centro: Vector2 = mapa.call("centro_de", objetivo)
		batalla.get("camara").call("seguir", centro)
		await _segundos(1.2)
		_foto("%s_cerca" % id)
		batalla.get("camara").call("poner_zoom", 0.55)
		await _segundos(2.0)
		_foto("%s_entero" % id)
	juego.call("borrar_guardado")
	quit()


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/objetivo_%s.png" % [_carpeta, nombre])
