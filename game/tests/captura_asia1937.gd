extends SceneTree
## Las batallas de 1937 a 1939 en China y Mongolia (Marco Polo, Sihang, Taierzhuang, Khalkhin Gol):
## el mapa de inicio de alguien que empieza (abre en el frente de Asia), la tarjeta de cada una, cada batalla al empezar, con el mapa entero, y
## la tarjeta final al ganar. En Khalkhin Gol, también los aviones soviéticos apuntando.
## Usa un guardado de prueba (no toca tu partida).
## Necesita ventana (no --headless). Correr con:
## godot --path game --script res://tests/captura_asia1937.gd -- <carpeta>

const NUEVAS := ["marco-polo", "sihang", "taierzhuang", "khalkhin-gol"]

var _carpeta: String = ""


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://captura_asia1937.json")
	juego.call("borrar_guardado")
	juego.set("vio_bienvenida", true)
	juego.set("vio_introduccion", true)
	# Nadie ganó nada todavía: el mapa tiene que abrir en el frente de Asia, en Marco Polo.
	juego.set("mejores", {})
	juego.set("fecha_noticias", "1937-07-01")
	juego.call("guardar")

	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(1.2)
	_foto("inicio_mapa")
	print("Frente al entrar: ", current_scene.get("_frente"))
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
		if id == "khalkhin-gol":
			print("Khalkhin Gol: aviones disponibles: ", batalla.call("puede_llamar_aviones"))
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
	root.get_texture().get_image().save_png("%s/asia1937_%s.png" % [_carpeta, nombre])
