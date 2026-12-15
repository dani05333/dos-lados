extends SceneTree
## Muestra el botón de sonido en el inicio y en la batalla, y la ventanita de volumen
## (con los efectos silenciados, para ver el parlante tachado).
## Necesita ventana (no usar --headless). Correr con:
## godot --path game --script res://tests/captura_sonido.gd -- <carpeta>

## Se carga recién al correr: si se precarga, todavía no existen los autoloads (Contenido, Sonido).
const AJUSTES := "res://scripts/ajustes_sonido.gd"

var _carpeta: String = ""


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	var sonido: Node = root.get_node("Sonido")
	juego.set("ruta_guardado", "user://captura_partida.json")
	juego.call("borrar_guardado")
	juego.set("vio_tutorial", true)
	juego.set("vio_introduccion", true)
	juego.set("vio_bienvenida", true)
	juego.call("guardar")
	sonido.call("poner_volumen_musica", 0.7)
	sonido.call("poner_volumen_efectos", 0.9)

	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(1.5)
	print("Música en el inicio: ", sonido.call("pieza_actual"))
	_foto("inicio")
	current_scene.add_child(load(AJUSTES).new())
	await _segundos(0.6)
	_foto("inicio_ventana")

	juego.set("batalla", "corredor")
	change_scene_to_file("res://scenes/batalla/batalla.tscn")
	await _segundos(1.5)
	print("Música en la batalla: ", sonido.call("pieza_actual"))
	sonido.call("poner_volumen_efectos", 0.0)
	sonido.call("poner_volumen_musica", 0.0)
	await _segundos(0.3)
	_foto("batalla")
	current_scene.add_child(load(AJUSTES).new())
	await _segundos(0.6)
	_foto("batalla_ventana")
	sonido.call("poner_volumen_musica", 0.7)
	sonido.call("poner_volumen_efectos", 0.9)
	juego.call("borrar_guardado")
	quit()


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/sonido_%s.png" % [_carpeta, nombre])
