extends SceneTree
## La tarjeta de abajo del inicio, con cada batalla de la campaña: el botón JUGAR tiene que quedar
## entero dentro de la pantalla y la tarjeta no puede tapar los botones redondos del costado.
## (En el iPhone, con «Batalla del puente Marco Polo», la tarjeta crecía y JUGAR quedaba bajo la barra de Safari.)
## Revisa también que la tarjeta no se salga por la derecha con una fecha larga (Sihang).
## Lo revisa en el alto de diseño y en pantallas más altas. Saca fotos de los nombres más largos.
## Usa un guardado de prueba (no toca tu partida). Necesita ventana (no --headless). Correr con:
## godot --path game --script res://tests/captura_tarjeta_inicio.gd -- <carpeta>

const TAMANOS: Array[Vector2i] = [Vector2i(720, 1280), Vector2i(720, 1456), Vector2i(820, 1280)]
const FOTOS: Array[String] = ["marco-polo", "sihang", "matapan", "creta"]

var _carpeta: String = ""
var _fallos: int = 0


func _init() -> void:
	_revisar.call_deferred()


func _revisar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://captura_tarjeta_inicio.json")
	var ids: Array = root.get_node("Contenido").call("campana").map(func(b: Dictionary) -> String: return b.get("id", ""))
	for tamano in TAMANOS:
		root.size = tamano
		juego.call("borrar_guardado")
		juego.set("vio_bienvenida", true)
		juego.set("vio_introduccion", true)
		juego.set("vio_tutorial", true)
		# Las noticias ya leídas, para que no tapen la pantalla.
		juego.set("fecha_noticias", "1945-12-31")
		juego.call("guardar")
		change_scene_to_file("res://scenes/inicio.tscn")
		await _segundos(2.4)
		var inicio: Node = current_scene
		var tarjeta: Control = inicio.get("_tarjeta")
		var boton: Control = inicio.get("_boton_jugar")
		var alto_pantalla: float = inicio.get_viewport_rect().size.y
		var ancho_pantalla: float = inicio.get_viewport_rect().size.x
		var malas: Array[String] = []
		for id: String in ids:
			inicio.call("_elegir_batalla", id)
			# Espera el saltito de la tarjeta (se agranda un poco al elegir).
			await _segundos(0.3)
			var abajo := boton.get_global_rect().end.y
			var tapa := false
			for icono: Control in inicio.get("_iconos"):
				if icono.visible and icono.get_global_rect().end.y > tarjeta.get_global_rect().position.y + 1.0:
					tapa = true
			var derecha := tarjeta.get_global_rect().end.x
			if abajo > alto_pantalla - 4.0 or tarjeta.get_global_rect().end.y > alto_pantalla or tapa:
				malas.append("%s (JUGAR termina en %d de %d)" % [id, abajo, alto_pantalla])
			elif derecha > ancho_pantalla:
				malas.append("%s (la tarjeta termina en x=%d de %d)" % [id, derecha, ancho_pantalla])
			if tamano == TAMANOS[0] and id in FOTOS:
				await _segundos(0.4)
				_foto("%s_%dx%d" % [id, tamano.x, tamano.y])
		if tamano != TAMANOS[0]:
			inicio.call("_elegir_batalla", "marco-polo")
			await _segundos(0.4)
			_foto("marco-polo_%dx%d" % [tamano.x, tamano.y])
		_ver(malas.is_empty(), "%dx%d: tarjeta dentro de la pantalla, JUGAR entero y sin tapar los botones en las %d batallas %s" % [tamano.x, tamano.y, ids.size(), "" if malas.is_empty() else str(malas)])
	juego.call("borrar_guardado")
	print("Tarjeta del inicio: %s" % ("todo bien" if _fallos == 0 else "%d fallaron" % _fallos))
	quit(0 if _fallos == 0 else 1)


func _ver(bien: bool, que: String) -> void:
	print("  %s  %s" % ["ok" if bien else "MAL", que])
	if not bien:
		_fallos += 1


func _cuadros(cuantos: int) -> void:
	for i in cuantos:
		await process_frame


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/tarjeta_%s.png" % [_carpeta, nombre])
