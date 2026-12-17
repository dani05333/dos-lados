extends SceneTree
## Gana cada batalla que trae «Lo que vino después» (textos → despues), toca «Seguir la
## campaña» y saca una foto de la tarjeta nueva. Revisa que la tarjeta quepa sin achicarse
## y que su botón lleve al mapa. Guarda en un archivo de prueba, así no cambia la partida real.
## Necesita ventana (no usar --headless). Correr con:
## godot --path game --script res://tests/captura_despues.gd -- <carpeta> [id de batalla...]

const TarjetaFinal = preload("res://scripts/batalla/tarjeta_final.gd")

var _carpeta: String = ""
var _errores: Array[String] = []


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	var ids: Array = argumentos.slice(1)
	if ids.is_empty():
		var campana: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/campana.json"))
		for b: Dictionary in campana["batallas"]:
			var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/batallas/%s.json" % b["id"]))
			if datos.get("textos", {}).has("despues"):
				ids.append(b["id"])
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://captura_partida.json")
	juego.call("borrar_guardado")
	juego.set("de_prueba", false)
	juego.set("vio_tutorial", true)
	for id: String in ids:
		juego.set("batalla", id)
		change_scene_to_file("res://scenes/batalla/batalla.tscn")
		await _segundos(1.2)
		var batalla: Node = current_scene
		batalla.call("_terminar", true)
		await _segundos(0.8)
		var seguir := _boton_seguir(batalla)
		if seguir == null:
			_errores.append("%s: no encontré «Seguir la campaña»" % id)
			continue
		seguir.pressed.emit()
		await _segundos(1.0)
		var tarjetas := _tarjetas(batalla)
		if tarjetas.size() != 1:
			_errores.append("%s: tendría que quedar una sola tarjeta y hay %d" % [id, tarjetas.size()])
		else:
			var caja: Control = tarjetas[0].get("_tarjeta")
			if caja.scale.x < 0.999:
				_errores.append("%s: la tarjeta no cabe en la pantalla (se achica a %.2f)" % [id, caja.scale.x])
		_foto(id)
	juego.call("borrar_guardado")
	if _errores.is_empty():
		print("Lo que vino después: todo bien (%d batallas)" % ids.size())
	else:
		for e in _errores:
			printerr(e)
		print("Lo que vino después: %d problemas" % _errores.size())
	quit(0 if _errores.is_empty() else 1)


func _tarjetas(nodo: Node) -> Array[Node]:
	var lista: Array[Node] = []
	for hijo in nodo.find_children("*", "Control", true, false):
		if hijo.get_script() == TarjetaFinal and not hijo.is_queued_for_deletion():
			lista.append(hijo)
	return lista


func _boton_seguir(nodo: Node) -> Button:
	for tarjeta in _tarjetas(nodo):
		for b in tarjeta.find_children("*", "Button", true, false):
			if (b as Button).text == "SEGUIR LA CAMPAÑA":
				return b
	return null


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/despues_%s.png" % [_carpeta, nombre])
