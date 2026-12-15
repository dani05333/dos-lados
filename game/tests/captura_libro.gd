extends SceneTree
## El libro de la guerra, con guardados de prueba (no toca tu partida):
## sin batallas ganadas está vacío; con el corredor y el Bzura ganados muestra solo lo de esas
## dos batallas; con todas, las cuatro. Guarda una captura por sección y dice
## «Libro: todo bien» si todo cuadra. Necesita ventana (no --headless).
## godot --path game --script res://tests/captura_libro.gd -- <carpeta>

const POLONIA := ["corredor", "mlawa", "westerplatte", "varsovia", "bzura", "kock"]
const TODAS := ["corredor", "mlawa", "westerplatte", "varsovia", "bzura", "kock", "suomussalmi", "sedan"]

var _carpeta: String = ""
var _fallos: int = 0


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://prueba_libro.json")

	# Sin nada ganado.
	_preparar(juego, [], "")
	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(1.0)
	_igual(_boton_libro() != null, true, "el mapa tiene el botón del libro")
	_foto("00_mapa")
	current_scene.call("_abrir_libro")
	await _segundos(0.6)
	_igual(_fichas(), 0, "sin batallas ganadas no hay fichas")
	_foto("0_vacio")

	# Polonia 1939 ganada entera: solo sus ciudades y personas.
	_preparar(juego, POLONIA, "1939-12-11")
	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(1.0)
	current_scene.call("_cerrar_hojas")
	for seccion: String in ["batallas", "ciudades", "personas", "cronica"]:
		current_scene.call("_abrir_libro", seccion)
		await _segundos(0.6)
		var nombres := _nombres()
		match seccion:
			"batallas":
				_igual(_fichas(), POLONIA.size(), "las seis batallas de Polonia, seis fichas")
			"ciudades":
				_igual(nombres.has("Chojnice") and nombres.has("Sochaczew") and nombres.has("Varsovia"), true, "Chojnice, Sochaczew y Varsovia")
				_igual(nombres.has("Sedán") or nombres.has("Suomussalmi"), false, "nada de batallas sin ganar")
				_igual(_abiertas(), 0, "las ciudades empiezan cerradas, solo con el nombre")
				_foto("1_dos_ciudades_cerradas")
				_tocar(0)
				await _segundos(0.3)
				_igual(_abiertas(), 1, "al tocar la primera ciudad se abre su ficha")
			"personas":
				_igual(nombres.has("Tadeusz Kutrzeba"), true, "Kutrzeba está")
				_igual(nombres.has("Henryk Sucharski"), true, "Sucharski está")
				_igual(nombres.has("Hjalmar Siilasvuo"), false, "Siilasvuo todavía no")
				_igual(nombres.has("1 de septiembre de 1939"), true, "cada persona dice la fecha")
				_igual(_abiertas(), 0, "las personas empiezan cerradas")
				_igual(_retratos_con_foto(), _personas_con_retrato(["corredor", "bzura"]), "quien tiene retrato en los datos se ve con su foto")
				_tocar(1)
				await _segundos(0.3)
				_igual(_nombres().any(func(t: String) -> bool: return t.begins_with("Foto: ")), true, "la ficha abierta dice de quién es la foto y su licencia")
				_foto("1_dos_personas_abierta")
				_tocar(1)
				await _segundos(0.3)
			"cronica":
				_igual(_fichas(), 5, "la crónica trae los cinco hechos ya contados hasta el 11 de diciembre")
		_foto("1_dos_%s" % seccion)
		current_scene.call("_cerrar_hojas")
		await _segundos(0.2)

	# Todo ganado: las personas de Suomussalmi, con la civil.
	_preparar(juego, TODAS, "1940-05-17")
	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(1.0)
	current_scene.call("_cerrar_hojas")
	current_scene.call("_abrir_libro", "personas")
	await _segundos(0.6)
	_igual(_nombres().has("Lempi"), true, "Lempi, la civil de Suomussalmi, aparece al final")
	_foto("2_todas_personas")
	_tocar(6)
	await _segundos(0.3)
	_igual(_abiertas(), 1, "al tocar a Lempi se abre su ficha")
	var libro: Node = current_scene.get("_capa_hojas").get_child(-1)
	var desplazable: ScrollContainer = libro.get("_desplazable")
	desplazable.scroll_vertical = 500
	await _segundos(0.3)
	_foto("2_todas_personas_lempi")
	current_scene.call("_cerrar_hojas")
	current_scene.call("_abrir_libro", "ciudades")
	await _segundos(0.6)
	_tocar(3)
	await _segundos(0.3)
	(current_scene.get("_capa_hojas").get_child(-1).get("_desplazable") as ScrollContainer).scroll_vertical = 1900
	await _segundos(0.3)
	_foto("3_todas_ciudades")

	juego.call("borrar_guardado")
	print("Libro: todo bien" if _fallos == 0 else "Libro: %d fallos" % _fallos)
	quit(0 if _fallos == 0 else 1)


func _preparar(juego: Node, ganadas: Array, fecha_noticias: String) -> void:
	juego.call("borrar_guardado")
	juego.set("vio_bienvenida", true)
	juego.set("vio_introduccion", true)
	var mejores: Dictionary = {}
	for id: String in ganadas:
		mejores[id] = {}
	juego.set("mejores", mejores)
	juego.set("fecha_noticias", fecha_noticias)
	juego.call("guardar")


func _boton_libro() -> Node:
	var iconos: Array = current_scene.get("_iconos")
	return iconos[4] if iconos.size() > 4 else null


func _lista() -> Node:
	var capa: Node = current_scene.get("_capa_hojas")
	for hijo in capa.get_children():
		if hijo.get("_lista") != null and not hijo.is_queued_for_deletion():
			return hijo.get("_lista")
	return null


func _fichas_en_lista() -> Array:
	var lista := _lista()
	if lista == null:
		return []
	return lista.get_children().filter(func(n: Node) -> bool: return n is PanelContainer and not n.is_queued_for_deletion())


func _abiertas() -> int:
	return _fichas_en_lista().filter(func(n: Node) -> bool: return n.has_meta("cuerpo") and (n.get_meta("cuerpo") as Control).visible).size()


## Toca la fila de arriba de la ficha n como lo haría un dedo: aprieta y suelta en el mismo punto.
func _tocar(n: int) -> void:
	var ficha: Control = _fichas_en_lista()[n]
	var cabeza: Control = ficha.get_child(0).get_child(0)
	var punto := cabeza.get_global_rect().get_center()
	for apretado: bool in [true, false]:
		var toque := InputEventMouseButton.new()
		toque.button_index = MOUSE_BUTTON_LEFT
		toque.pressed = apretado
		toque.position = punto
		toque.global_position = punto
		root.push_input(toque)
		await process_frame


## Cuántas personas de esas batallas tienen «retrato» en libro.json.
func _personas_con_retrato(batallas: Array) -> int:
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/libro.json"))
	return (datos.get("personas", []) as Array).filter(func(p: Dictionary) -> bool: return batallas.has(p.get("batalla", "")) and p.has("retrato")).size()


## Cuántos retratos de la lista muestran una foto (no la silueta).
func _retratos_con_foto() -> int:
	var cuantos := 0
	for ficha: Node in _fichas_en_lista():
		for nodo: Node in ficha.find_children("*", "Control", true, false):
			if nodo.get("foto") != null:
				cuantos += 1
	return cuantos


func _fichas() -> int:
	var lista := _lista()
	if lista == null:
		return -1
	return lista.get_children().filter(func(n: Node) -> bool: return n is PanelContainer and not n.is_queued_for_deletion()).size()


func _nombres() -> Array:
	var nombres: Array = []
	var lista := _lista()
	if lista != null:
		_juntar_textos(lista, nombres)
	return nombres


func _juntar_textos(nodo: Node, nombres: Array) -> void:
	for hijo in nodo.get_children():
		if hijo.is_queued_for_deletion():
			continue
		if hijo is Label:
			nombres.append((hijo as Label).text)
		_juntar_textos(hijo, nombres)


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
	root.get_texture().get_image().save_png("%s/libro_%s.png" % [_carpeta, nombre])
