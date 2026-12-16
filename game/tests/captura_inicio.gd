extends SceneTree
## Captura la pantalla de inicio, las hojas de pruebas e información, «Fuentes y créditos»
## y el acercamiento al jugar.
## Necesita ventana (no usar --headless). Correr con:
## godot --path game --script res://tests/captura_inicio.gd -- <carpeta>

var _carpeta: String = ""


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.call("cargar")
	for visto in ["vio_bienvenida", "vio_introduccion", "vio_tutorial"]:
		juego.set(visto, true)
	juego.call("guardar")
	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(1.0)
	_foto("a_inicio")
	var inicio: Node = current_scene
	inicio.call("_abrir_pruebas")
	await _segundos(0.8)
	_foto("b_pruebas")
	inicio.call("_cerrar_hojas")
	inicio.call("_abrir_info")
	await _segundos(0.8)
	_foto("b_info")
	inicio.call("_cerrar_hojas")
	inicio.call("_abrir_fuentes")
	await _segundos(0.8)
	_foto("c_fuentes")
	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(0.6)
	current_scene.call("_jugar")
	await _segundos(0.45)
	_foto("d_acercando")
	quit()


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/inicio_%s.png" % [_carpeta, nombre])
