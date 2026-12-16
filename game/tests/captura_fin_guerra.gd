extends SceneTree
## Las batallas del final de la guerra (el castillo de Itter y Mudanjiang en Manchuria):
## el mapa de inicio cuando toca cada una (tiene que abrir en su frente), su tarjeta, cada
## batalla al empezar, con el mapa entero, y la tarjeta final al ganar. Usa un guardado de prueba (no toca tu partida).
## Necesita ventana (no --headless). Correr con:
## godot --path game --script res://tests/captura_fin_guerra.gd -- <carpeta>

const NUEVAS := ["itter", "mudanjiang"]
const FRENTES := {"itter": "europa", "mudanjiang": "asia"}

var _carpeta: String = ""
var _fallas: Array[String] = []


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	var contenido: Node = root.get_node("Contenido")
	juego.set("ruta_guardado", "user://captura_fin_guerra.json")
	juego.call("borrar_guardado")
	for visto in ["vio_bienvenida", "vio_introduccion", "vio_tutorial"]:
		juego.set(visto, true)
	# Ganadas todas las de antes: toca Itter.
	var mejores := {}
	for b: Dictionary in contenido.call("campana"):
		if b["id"] == NUEVAS[0]:
			break
		mejores[b["id"]] = {"mando": 1}
	for id: String in NUEVAS:
		juego.set("mejores", mejores.duplicate())
		juego.set("fecha_noticias", "1945-08-16")
		juego.call("guardar")
		change_scene_to_file("res://scenes/inicio.tscn")
		await _segundos(1.2)
		var frente: String = current_scene.get("_frente")
		print("Toca %s: el mapa abre en %s" % [id, frente])
		if frente != FRENTES[id]:
			_fallas.append("con %s el mapa abrió en «%s» y debía abrir en «%s»" % [id, frente, FRENTES[id]])
		_foto("inicio_%s_mapa" % id)
		current_scene.call("_elegir_batalla", id)
		await _segundos(0.6)
		_foto("inicio_%s_tarjeta" % id)
		mejores[id] = {"mando": 1}

	# Ganadas todas: la crónica llega al fin de la guerra (rendición de Japón, 2/09/1945).
	juego.set("mejores", mejores.duplicate())
	juego.set("fecha_noticias", "1945-08-16")
	juego.call("guardar")
	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(3.0)
	var fecha: String = current_scene.get("_fecha_guerra")
	print("Ganadas todas: la campaña llega al %s" % fecha)
	if fecha != "1945-09-02":
		_fallas.append("con todas ganadas la campaña llegó al «%s» y debía llegar al 1945-09-02" % fecha)
	_foto("inicio_fin_noticias")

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
		batalla.call("_terminar", true)
		await _segundos(1.0)
		_foto("%s_c_final" % id)
	juego.call("borrar_guardado")
	if _fallas.is_empty():
		print("Fin de la guerra: todo bien")
	else:
		for f in _fallas:
			print("FALLA: ", f)
	quit()


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/a45_%s.png" % [_carpeta, nombre])
