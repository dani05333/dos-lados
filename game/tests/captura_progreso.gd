extends SceneTree
## El botón para volver a la batalla que toca y la barra de avance de la guerra, en la
## pantalla de inicio. Juega como si hubieras ganado hasta Dunkerque, se va a otro frente y a
## otra batalla (como quien se pierde mirando el mapa) y toca «Mi batalla».
## Revisa también la barra al empezar la campaña y con todas ganadas.
## Usa un guardado de prueba (no toca tu partida). Necesita ventana (no --headless). Correr con:
## godot --path game --script res://tests/captura_progreso.gd -- <carpeta>

var _carpeta: String = ""
var _fallos: int = 0


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://captura_progreso.json")
	var contenido: Node = root.get_node("Contenido")
	var ids: Array = contenido.call("campana").map(func(b: Dictionary) -> String: return b.get("id", ""))
	var hasta := ids.find("dunkerque")

	# Al empezar: nada ganado.
	await _abrir(juego, {})
	_foto("1_al_empezar")

	# A mitad: ganadas todas hasta Dunkerque; toca Narvik.
	var ganadas := {}
	for i in hasta + 1:
		ganadas[ids[i]] = {}
	await _abrir(juego, ganadas)
	_foto("2_toca_narvik")
	var inicio: Node = current_scene
	# Se pierde: cambia al frente de Asia y elige otra batalla.
	inicio.call("_cambiar_frente", "asia")
	inicio.call("_elegir_batalla", "taierzhuang")
	await _segundos(0.8)
	_foto("3_perdido_en_asia")
	if inicio.has_method("_ir_a_mi_batalla"):
		inicio.call("_ir_a_mi_batalla")
		await _segundos(1.2)
		_foto("4_mi_batalla")
		_ver(inicio.get("_elegida") == "narvik", "«Mi batalla» elige Narvik")
		_ver(inicio.get("_frente") == contenido.call("frente_de_batalla", "narvik"), "«Mi batalla» vuelve al frente de Narvik")

	# Con todas ganadas.
	var todas := {}
	for id: String in ids:
		todas[id] = {}
	await _abrir(juego, todas)
	_foto("5_todas_ganadas")

	juego.call("borrar_guardado")
	print("Progreso: %s" % ("todo bien" if _fallos == 0 else "%d fallaron" % _fallos))
	quit(0 if _fallos == 0 else 1)


func _abrir(juego: Node, ganadas: Dictionary) -> void:
	juego.call("borrar_guardado")
	juego.set("vio_bienvenida", true)
	juego.set("vio_introduccion", true)
	juego.set("vio_tutorial", true)
	juego.set("mejores", ganadas)
	# Las noticias ya leídas, para que no tapen la pantalla.
	juego.set("fecha_noticias", "1945-12-31")
	juego.call("guardar")
	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(2.4)


func _ver(bien: bool, que: String) -> void:
	print("  %s  %s" % ["ok" if bien else "MAL", que])
	if not bien:
		_fallos += 1


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/progreso_%s.png" % [_carpeta, nombre])
