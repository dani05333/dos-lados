extends SceneTree
## Muestra la tarjeta del final de una batalla real (por defecto el corredor): victoria con
## recompensas y derrota. Guarda en un archivo de prueba, así no cambia la partida real.
## Necesita ventana (no usar --headless). Correr con:
## godot --path game --script res://tests/captura_final.gd -- <carpeta> [id de batalla]

var _carpeta: String = ""
var _id: String = "corredor"


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	if argumentos.size() > 1:
		_id = argumentos[1]
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://captura_partida.json")
	juego.call("borrar_guardado")
	juego.set("de_prueba", false)
	# Sin el tutorial de la primera batalla, que taparía la tarjeta.
	juego.set("vio_tutorial", true)
	for victoria in [true, false]:
		juego.set("batalla", _id)
		change_scene_to_file("res://scenes/batalla/batalla.tscn")
		await _segundos(1.2)
		var batalla: Node = current_scene
		# Una partida inventada: turno 7, una baja propia, siete enemigos destruidos.
		batalla.set("turno", 7)
		batalla.set("_perdidas", 1)
		batalla.set("_destruidas_por_tipo", {"infanteria": 4, "tanque": 2, "artilleria": 1})
		batalla.call("_terminar", victoria)
		await _segundos(1.0)
		_foto("victoria" if victoria else "derrota")
	juego.call("borrar_guardado")
	quit()


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/final_%s.png" % [_carpeta, nombre])
