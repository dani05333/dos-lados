extends SceneTree
## Las fronteras del Pacífico de 1941 a 1945: el mapa de inicio cuando toca cada batalla del Pacífico de
## esos años (tiene que mostrar la foto de fronteras que corresponde) y, al final, cada foto de
## data/fronteras_pacifico.json una por una. Usa un guardado de prueba (no toca tu partida).
## Necesita ventana (no --headless). Correr con:
## godot --path game --script res://tests/captura_fronteras_pacifico.gd -- <carpeta>

## Batalla → nombre de la foto de fronteras que tiene que verse cuando toca ("" = ganadas todas).
const ESPERADAS := {
	"wake": "10 de diciembre de 1941",
	"quinauan": "25 de diciembre de 1941",
	"midway": "28 de mayo de 1942",
	"loma-de-edson": "7 de junio de 1942",
	"tarawa": "16 de septiembre de 1943",
	"samar": "10 de agosto de 1944",
	"iwo-jima": "11 de noviembre de 1944",
	"": "2 de septiembre de 1945",
}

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
	juego.set("ruta_guardado", "user://captura_fronteras_pacifico.json")
	juego.call("borrar_guardado")
	for visto in ["vio_bienvenida", "vio_introduccion", "vio_tutorial"]:
		juego.set(visto, true)
	var orden: Array = []
	for b: Dictionary in contenido.call("campana"):
		orden.append(b["id"])
	for id: String in ESPERADAS:
		# Ganadas todas las de antes de «id» (todas, si «id» es "").
		var mejores := {}
		for otra: String in orden:
			if otra == id:
				break
			mejores[otra] = {"mando": 1}
		juego.set("mejores", mejores)
		juego.set("fecha_noticias", "1945-09-02")
		juego.set("fecha_mapa", "")
		juego.call("guardar")
		change_scene_to_file("res://scenes/inicio.tscn")
		await _segundos(1.2)
		var mapa: Node = current_scene.get("_mapa")
		if id.is_empty():
			current_scene.call("_cambiar_frente", "pacifico")
			await _segundos(1.0)
			mapa = current_scene.get("_mapa")
		var frente: String = current_scene.get("_frente")
		var foto: String = mapa.call("nombre_de_la_foto")
		print("Toca %s: el mapa abre en %s, foto «%s»" % [id if id else "(ganadas todas)", frente, foto])
		if frente == "pacifico" and foto != ESPERADAS[id]:
			_fallas.append("con %s se ve la foto «%s» y debía ser «%s»" % [id, foto, ESPERADAS[id]])
		elif frente != "pacifico" and not id.is_empty():
			_fallas.append("con %s el mapa abrió en «%s» y debía abrir en «pacifico»" % [id, frente])
		_foto("toca_%s" % (id if id else "fin"))

	# Cada foto del Pacífico, una por una, en el mapa que quedó abierto.
	var mapa_pacifico: Node = current_scene.get("_mapa")
	if current_scene.get("_frente") == "pacifico":
		var fechas: Array = mapa_pacifico.call("fechas_de_fotos")
		for i in fechas.size():
			mapa_pacifico.call("mostrar_foto", i)
			await _segundos(0.4)
			_foto("foto_%02d_%s" % [i, fechas[i]])
	else:
		_fallas.append("al ganar todas el mapa no quedó en «pacifico»: no se sacaron las fotos una por una")
	juego.call("borrar_guardado")
	if _fallas.is_empty():
		print("Fronteras del Pacífico 1941-1945: todo bien")
	else:
		for f in _fallas:
			print("FALLA: ", f)
	quit()


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/fp_%s.png" % [_carpeta, nombre])
