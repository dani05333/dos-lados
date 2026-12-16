extends SceneTree
## Las batallas del final de la guerra (el castillo de Itter y Mudanjiang en Manchuria):
## el mapa de inicio cuando toca cada una (tiene que abrir en su frente), su tarjeta, cada
## batalla al empezar, con el mapa entero, y la tarjeta final al ganar. Usa un guardado de prueba (no toca tu partida).
## Necesita ventana (no --headless). Correr con:
## godot --path game --script res://tests/captura_fin_guerra.gd -- <carpeta>

const NUEVAS := ["wanjialing", "kunlun", "shanggao", "changsha"]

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
	juego.set("ruta_guardado", "user://captura_china.json")
	juego.call("borrar_guardado")
	for visto in ["vio_bienvenida", "vio_introduccion", "vio_tutorial"]:
		juego.set(visto, true)
	# Para cada batalla nueva: ganadas todas las de antes, toca esa.
	var orden: Array = []
	for b: Dictionary in contenido.call("campana"):
		orden.append(b["id"])
	for id: String in NUEVAS:
		var mejores := {}
		for otra: String in orden:
			if otra == id:
				break
			mejores[otra] = {"mando": 1}
		juego.set("mejores", mejores)
		juego.set("fecha_noticias", "1945-09-02")
		juego.call("guardar")
		change_scene_to_file("res://scenes/inicio.tscn")
		await _segundos(1.2)
		var frente: String = current_scene.get("_frente")
		var fecha: String = current_scene.get("_fecha_guerra")
		print("Toca %s (%s): el mapa abre en %s" % [id, fecha, frente])
		if frente != "asia":
			_fallas.append("con %s el mapa abrió en «%s» y debía abrir en «asia»" % [id, frente])
		_foto("inicio_%s_mapa" % id)
		current_scene.call("_elegir_batalla", id)
		await _segundos(0.6)
		_foto("inicio_%s_tarjeta" % id)

	# Noticias de octubre de 1938: Cantón y Wuhan, después de ganar Wanjialing.
	var antes := {}
	for otra: String in orden:
		antes[otra] = {"mando": 1}
		if otra == "wanjialing":
			break
	juego.set("mejores", antes)
	juego.set("fecha_noticias", "1938-10-10")
	juego.call("guardar")
	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(3.0)
	_foto("inicio_noticias_1938")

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
		print("China 1938-1941: todo bien")
	else:
		for f in _fallas:
			print("FALLA: ", f)
	quit()


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/cn_%s.png" % [_carpeta, nombre])
