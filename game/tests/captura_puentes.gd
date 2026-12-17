extends SceneTree
## Los puentes y los ríos de las batallas que los tienen: cada mapa entero al empezar, sin
## el cartel del objetivo, para ver que el agua pasa bajo cada puente y no queda cortada.
## Usa un guardado de prueba (no toca tu partida). Necesita ventana (no --headless).
## godot --path game --script res://tests/captura_puentes.gd -- <carpeta> [batalla ...]

const BATALLAS := ["marco-polo", "sihang", "taierzhuang", "saumur", "puente-pegaso", "urano",
	"arras", "dunkerque", "saint-valery", "prokhorovka", "yelnya", "mlawa", "eben-emael"]

var _carpeta: String = ""


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	var lista: Array = argumentos.slice(1) if argumentos.size() > 1 else BATALLAS
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://captura_puentes.json")
	juego.call("borrar_guardado")
	for visto in ["vio_bienvenida", "vio_introduccion", "vio_tutorial"]:
		juego.set(visto, true)
	juego.set("fecha_noticias", "1945-12-31")
	for id: String in lista:
		juego.set("batalla", id)
		change_scene_to_file("res://scenes/batalla/batalla.tscn")
		await _segundos(1.4)
		var batalla: Node = current_scene
		batalla.get("_objetivo").call("minimizar")
		batalla.get("camara").call("poner_zoom", 0.5)
		await _segundos(2.0)
		_foto(id)
		# De cerca, sobre el primer puente (o sobre el mapa si no tiene).
		var mapa: Node = batalla.get("mapa")
		var cruces: Dictionary = mapa.get("_cruces")
		if not cruces.is_empty():
			var camara: Node = batalla.get("camara")
			camara.call("poner_zoom", 1.2)
			camara.call("seguir", mapa.call("centro_de", cruces.keys()[0]))
			await _segundos(1.5)
			_foto(id + "_cerca")
	juego.call("borrar_guardado")
	quit()


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/puentes_%s.png" % [_carpeta, nombre])
