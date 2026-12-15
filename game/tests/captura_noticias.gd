extends SceneTree
## Las «Noticias del frente» del mapa de inicio, con guardados de prueba (no toca tu partida):
## 1) Solo ganaste el corredor: se cuenta solo lo que pasó antes del Bzura.
## 2) Ganaste todas: llega hasta el final de Sedán (17 de mayo de 1940) y no más allá,
##    y el mapa queda en la foto de abril de 1940.
## 3) Al volver a entrar no se repiten.
## Guarda capturas y dice «Noticias: todo bien» si todo cuadra. Necesita ventana (no --headless).
## godot --path game --script res://tests/captura_noticias.gd -- <carpeta>

const TODAS := ["corredor", "bzura", "suomussalmi", "sedan"]

var _carpeta: String = ""
var _fallos: int = 0


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://prueba_noticias.json")

	# 1) Solo el corredor ganado.
	_preparar(juego, ["corredor"], "")
	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(2.0)
	var fechas := _fechas_de(_noticias())
	_igual(fechas, ["1939-09-03"], "con el corredor ganado, solo la declaración de guerra del 3 de septiembre")
	_foto("1_tras_el_corredor")

	# 2) Todas ganadas, viniendo del mapa de septiembre: primero cambia la foto, después las noticias.
	_preparar(juego, TODAS, "1939-09-03")
	juego.set("fecha_mapa", "1939-09-01")
	juego.call("guardar")
	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(1.5)
	_igual(_noticias() == null, true, "mientras el mapa cambia de foto, todavía no salen")
	await _segundos(2.2)
	var tarjeta: Node = _noticias()
	fechas = _fechas_de(tarjeta)
	_igual(fechas.has("1939-09-03"), false, "lo ya contado no se repite")
	_igual(fechas.back() if not fechas.is_empty() else "", "1940-05-15", "la última es la capitulación de los Países Bajos")
	for f: String in fechas:
		if f > "1940-05-17":
			_igual(f, "<= 1940-05-17", "nada después del final de Sedán")
	_igual(juego.get("fecha_mapa"), "1940-04-30", "el mapa queda en la foto de abril de 1940, no en la de julio")
	_foto("2_todas_ganadas")
	if tarjeta != null:
		var desplazable := _buscar(tarjeta, "ScrollContainer") as ScrollContainer
		if desplazable != null:
			desplazable.scroll_vertical = 100000
			await _segundos(0.3)
			_foto("3_todas_ganadas_abajo")
		tarjeta.call("_cerrar")
		await _segundos(0.6)
	_igual(juego.get("fecha_noticias"), "1940-05-17", "al cerrar queda guardado hasta dónde se contó")
	_foto("4_mapa_al_cerrar")

	# 3) Al volver a entrar no hay noticias nuevas.
	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(1.5)
	_igual(_noticias() == null, true, "al volver a entrar no aparecen de nuevo")

	juego.call("borrar_guardado")
	print("Noticias: todo bien" if _fallos == 0 else "Noticias: %d fallos" % _fallos)
	quit(0 if _fallos == 0 else 1)


func _preparar(juego: Node, ganadas: Array, fecha_noticias: String) -> void:
	juego.call("borrar_guardado")
	juego.set("vio_bienvenida", true)
	juego.set("vio_introduccion", true)
	var mejores: Dictionary = {}
	for id: String in ganadas:
		mejores[id] = {"estrellas": 1}
	juego.set("mejores", mejores)
	juego.set("fecha_noticias", fecha_noticias)
	juego.call("guardar")


func _noticias() -> Node:
	var capa: Node = current_scene.get("_capa_hojas")
	for hijo in capa.get_children():
		if hijo.has_signal("terminada") and not hijo.is_queued_for_deletion():
			return hijo
	return null


func _fechas_de(tarjeta: Node) -> Array:
	if tarjeta == null:
		return []
	return (tarjeta.get("hechos") as Array).map(func(h: Dictionary) -> String: return str(h.get("fecha", "")))


func _buscar(nodo: Node, clase: String) -> Node:
	for hijo in nodo.get_children():
		if hijo.is_class(clase):
			return hijo
		var dentro := _buscar(hijo, clase)
		if dentro != null:
			return dentro
	return null


func _igual(obtenido: Variant, esperado: Variant, que: String) -> void:
	if obtenido == esperado:
		print("  ok  ", que)
	else:
		_fallos += 1
		print("  MAL ", que, ": esperaba ", esperado, " y salió ", obtenido)


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/noticias_%s.png" % [_carpeta, nombre])
