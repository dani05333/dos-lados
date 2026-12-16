extends SceneTree
## Las batallas de julio de 1940 a marzo de 1941 (Mers-el-Kébir, Elaia–Kalamas, Matapán):
## la tarjeta de cada una en el mapa de inicio, cada batalla al empezar, con el mapa entero, y
## la tarjeta final al ganar. En Matapán, también los aviones del Formidable apuntando.
## Usa un guardado de prueba (no toca tu partida).
## Necesita ventana (no --headless). Correr con:
## godot --path game --script res://tests/captura_tanda5.gd -- <carpeta>

const NUEVAS := ["mers-el-kebir", "elaia-kalamas", "matapan"]

var _carpeta: String = ""


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://captura_tanda5.json")
	juego.call("borrar_guardado")
	juego.set("vio_bienvenida", true)
	juego.set("vio_introduccion", true)
	# Todas abiertas: así se pueden elegir en el mapa.
	juego.set("mejores", {"corredor": {}, "mlawa": {}, "westerplatte": {}, "varsovia": {}, "bzura": {},
		"kock": {}, "suomussalmi": {}, "tolvajarvi": {}, "drobak": {}, "eben-emael": {}, "sedan": {},
		"arras": {}, "dunkerque": {}, "narvik": {}, "saint-valery": {}, "saumur": {},
		"pont-saint-louis": {}, "mers-el-kebir": {}, "elaia-kalamas": {}})
	juego.set("fecha_noticias", "1941-03-01")
	juego.call("guardar")

	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(1.2)
	_foto("inicio_mapa")
	for id: String in NUEVAS:
		current_scene.call("_elegir_batalla", id)
		await _segundos(0.6)
		_foto("inicio_%s" % id)

	for id: String in NUEVAS:
		juego.set("batalla", id)
		change_scene_to_file("res://scenes/batalla/batalla.tscn")
		await _segundos(1.4)
		_foto("%s_a_inicio" % id)
		var batalla: Node = current_scene
		batalla.get("_objetivo").call("minimizar")
		batalla.get("camara").call("poner_zoom", 0.55)
		await _segundos(2.5)
		_foto("%s_b_mapa" % id)
		if id == "matapan":
			print("Matapán: aviones disponibles: ", batalla.call("puede_llamar_aviones"))
			batalla.call("_tocar_boton_aviones")
			await _segundos(0.6)
			_foto("%s_d_aviones" % id)
			batalla.call("_dejar_de_apuntar")
		batalla.call("_terminar", true)
		await _segundos(1.0)
		_foto("%s_c_final" % id)
	juego.call("borrar_guardado")
	quit()


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/tanda5_%s.png" % [_carpeta, nombre])
