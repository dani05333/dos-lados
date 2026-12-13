extends SceneTree
## Recorre el tutorial de la primera batalla y guarda una foto por paso.
## Usa un guardado de prueba: no toca tu partida. Necesita ventana (no usar --headless).
## godot --path game --script res://tests/captura_tutorial.gd -- <carpeta> [3d]
## Con «3d» usa la batalla en 3D (scenes/batalla3d/batalla_3d.tscn).

var _carpeta: String = ""
var _n: int = 0
var _prefijo: String = "tutorial"


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://prueba_tutorial.json")
	juego.call("borrar_guardado")
	juego.set("vio_tutorial", false)
	var campana: Array = root.get_node("Contenido").call("campana")
	juego.set("batalla", campana[0].get("id", ""))
	juego.set("de_prueba", true)
	var en_3d := argumentos.size() > 1 and argumentos[1] == "3d"
	if en_3d:
		_prefijo = "tutorial3d"
	change_scene_to_file("res://scenes/batalla3d/batalla_3d.tscn" if en_3d else "res://scenes/batalla/batalla.tscn")
	await _segundos(4.0)
	var batalla: Node = current_scene
	var tutorial: Node = batalla.get("_tutorial")
	if tutorial == null:
		push_error("No apareció el tutorial")
		quit(1)
		return
	await _foto("tuyas")
	(tutorial.get("_boton") as Button).pressed.emit()
	await _segundos(0.8)
	await _foto("elegir")
	# Elige la unidad señalada (la que el tutorial eligió) y la mueve hacia el objetivo.
	var unidad: Node = tutorial.call("_unidad_para_senalar")
	batalla.call("_elegir", unidad)
	await _segundos(0.6)
	await _foto("mover")
	var alcance: Dictionary = batalla.get("_alcance")
	var objetivo: Vector2i = batalla.get("mapa").get("objetivo")
	var destino: Vector2i = unidad.get("casilla")
	for c: Vector2i in alcance:
		if batalla.call("unidad_en", c) == null and Vector2(c).distance_to(Vector2(objetivo)) < Vector2(destino).distance_to(Vector2(objetivo)):
			destino = c
	# En la 2D, la cámara manda puntos del mapa; en la 3D, puntos de la pantalla.
	var punto: Variant = batalla.get("mapa").call("centro_de", destino)
	if en_3d:
		punto = (batalla.get("camara") as Camera3D).unproject_position(punto)
	batalla.call("_tocar", punto)
	await _segundos(1.6)
	await _foto("atacar_o_explicar")
	if (tutorial.get("_boton") as Button).visible:
		(tutorial.get("_boton") as Button).pressed.emit()
	else:
		batalla.call("_soltar")
		tutorial.call("_ir_a", int(tutorial.get("_actual")) + 1)
	await _segundos(1.0)
	await _foto("objetivo")
	(tutorial.get("_boton") as Button).pressed.emit()
	await _segundos(1.0)
	await _foto("terminar_turno")
	batalla.call("_terminar_turno")
	await _segundos(1.0)
	await _foto("turno_enemigo")
	while batalla.get("_ocupado"):
		await _segundos(0.3)
	await _segundos(0.8)
	await _foto("final")
	print("vio_tutorial antes de cerrar: ", juego.get("vio_tutorial"))
	(tutorial.get("_boton") as Button).pressed.emit()
	await _segundos(0.6)
	print("vio_tutorial al cerrar: ", juego.get("vio_tutorial"))
	juego.call("borrar_guardado")
	quit()


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	_n += 1
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_%d_%s.png" % [_carpeta, _prefijo, _n, nombre])
