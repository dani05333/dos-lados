extends SceneTree
## El arte nuevo de las hojas de Gemini del 2026-12-16: las fichas de EE. UU., Japón, la URSS
## y China, los barcos, las casillas de desierto, los búnkeres y lomas, y los aviones del apoyo
## aéreo. Saca cada batalla con el mapa entero y, en algunas, los aviones pasando.
## Usa un guardado de prueba (no toca tu partida). Necesita ventana (no --headless). Correr con:
## godot --path game --script res://tests/captura_gemini.gd -- <carpeta>

const BATALLAS := ["midway", "samar", "iwo-jima", "khalkhin-gol", "mudanjiang", "changsha",
	"el-alamein", "bir-hakeim", "thala", "pointe-du-hoc", "eben-emael", "kohima",
	"casa-de-pavlov", "sedan"]
const CON_AVIONES := ["midway", "bir-hakeim", "sedan"]

var _carpeta: String = ""


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://captura_gemini.json")
	juego.call("borrar_guardado")
	juego.set("vio_bienvenida", true)
	juego.set("vio_introduccion", true)
	juego.set("vio_tutorial", true)
	juego.call("guardar")
	for id: String in BATALLAS:
		juego.set("batalla", id)
		change_scene_to_file("res://scenes/batalla/batalla.tscn")
		await _segundos(1.4)
		var batalla: Node = current_scene
		batalla.get("_objetivo").call("minimizar")
		batalla.get("camara").call("poner_zoom", 0.55)
		await _segundos(2.2)
		_foto("%s_mapa" % id)
		# De cerca, para ver las fichas y los objetos.
		batalla.get("camara").call("poner_zoom", 1.3)
		batalla.get("camara").call("seguir", batalla.get("mapa").call("centro_de", _una_propia(batalla)))
		await _segundos(0.8)
		_foto("%s_cerca" % id)
		if id in CON_AVIONES and batalla.has_method("llamar_aviones"):
			batalla.get("camara").call("poner_zoom", 0.8)
			var blanco := _un_enemigo(batalla)
			batalla.get("camara").call("seguir", batalla.get("mapa").call("centro_de", blanco))
			await _segundos(0.6)
			batalla.call("llamar_aviones", blanco)
			await _segundos(0.75)
			_foto("%s_aviones" % id)
			await _segundos(3.0)
	juego.call("borrar_guardado")
	quit()


func _una_propia(batalla: Node) -> Vector2i:
	var jugador: String = batalla.get("jugador")
	for u in batalla.get("unidades"):
		if u.get("bando") == jugador:
			return u.get("casilla")
	return Vector2i(5, 5)


func _un_enemigo(batalla: Node) -> Vector2i:
	var jugador: String = batalla.get("jugador")
	for u in batalla.get("unidades"):
		if u.get("bando") != jugador:
			return u.get("casilla")
	return Vector2i(5, 5)


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [_carpeta, nombre])
