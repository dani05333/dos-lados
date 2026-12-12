extends SceneTree
## Abre la pantalla de inicio y guarda una imagen por cada foto de Europa (data/fronteras.json)
## con sus ejércitos, otra a mitad del cambio de la primera a la segunda y otra con la ficha de
## un ejército abierta. Si data/ejercitos.json todavía no existe, usa tests/datos/ejercitos_ejemplo.json.
## Usa un guardado de prueba: no toca tu partida. Necesita ventana (no usar --headless).
## godot --path game --script res://tests/captura_fronteras.gd -- <carpeta>

const EJEMPLO := "res://tests/datos/ejercitos_ejemplo.json"

var _carpeta: String = ""


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://prueba_fronteras.json")
	juego.call("borrar_guardado")
	juego.set("vio_bienvenida", true)
	juego.set("vio_introduccion", true)
	juego.call("guardar")

	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(1.0)
	var mapa: Node = current_scene.get("_mapa")
	var ejercitos: Dictionary = root.get_node("Contenido").call("ejercitos")
	if ejercitos.is_empty():
		print("captura_fronteras: no hay data/ejercitos.json, uso el ejemplo de tests/datos")
		ejercitos = JSON.parse_string(FileAccess.get_file_as_string(EJEMPLO))
	mapa.call("cargar_ejercitos", ejercitos)
	var fechas: Array = mapa.call("fechas_de_fotos")
	for i in fechas.size():
		mapa.call("mostrar_foto", i)
		await _segundos(0.3)
		_foto("%d_%s" % [i + 1, fechas[i]])
	# A mitad del cambio: de la primera a la segunda.
	mapa.call("mostrar_foto", 0)
	mapa.call("mostrar_foto", 1, true)
	await _segundos(1.85)
	_foto("cambio_a_mitad")
	# La ficha del primer ejército de la primera foto, como si lo hubieras tocado.
	mapa.call("mostrar_foto", 0)
	await _segundos(0.2)
	var visibles: Array = mapa.call("ejercitos_visibles")
	if not visibles.is_empty():
		mapa.call("_al_tocar_ejercito", visibles[0].get("id"))
		await _segundos(0.5)
		_foto("ficha_ejercito")
	juego.call("borrar_guardado")
	quit()


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/fronteras_%s.png" % [_carpeta, nombre])
