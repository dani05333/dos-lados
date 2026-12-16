extends SceneTree
## Capturas del mapa de inicio con zoom y arrastre, y de la hoja de frentes.
## Revisa que acercar no estire las letras (se vuelve a proyectar), que un arrastre no elija
## el marcador donde empezó y que el doble toque acerque y después vuelva a mostrar todo.
## godot --path game --script res://tests/captura_zoom.gd -- <carpeta>   (necesita ventana)
## Dice «Zoom: todo bien» si todo cuadra.

var _carpeta: String = ""
var _fallas: Array[String] = []
var _ultimo: Dictionary = {}


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.call("cargar")
	for visto in ["vio_bienvenida", "vio_introduccion", "vio_tutorial"]:
		juego.set(visto, true)
	juego.call("guardar")
	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(1.2)
	var inicio: Node = current_scene
	var mapa: Control = inicio.get("_mapa")
	_foto("a_normal")

	# Pellizco con dos dedos sobre Polonia: se abren de 120 a 300 px.
	var centro: Vector2 = mapa.get_global_rect().get_center() + Vector2(120, 40)
	var elegida_antes: String = inicio.get("_elegida")
	_tocar(0, centro - Vector2(60, 0), true)
	_tocar(1, centro + Vector2(60, 0), true)
	for paso in range(1, 7):
		var abierto := 60.0 + paso * 15.0
		_arrastrar(0, centro - Vector2(abierto, 0))
		_arrastrar(1, centro + Vector2(abierto, 0))
		await process_frame
	_tocar(0, centro - Vector2(150, 0), false)
	_tocar(1, centro + Vector2(150, 0), false)
	await _segundos(0.6)
	var zoom: float = mapa.get("zoom")
	if zoom < 2.0:
		_fallas.append("el pellizco no acercó (zoom %.2f)" % zoom)
	_foto("b_pellizco")

	# Arrastre con un dedo: el mapa se mueve y no se elige nada.
	var desde: Vector2 = mapa.get_global_rect().get_center()
	_tocar(0, desde, true)
	for paso in range(1, 9):
		_arrastrar(0, desde + Vector2(-25 * paso, -10 * paso))
		await process_frame
	_tocar(0, desde + Vector2(-200, -80), false)
	await _segundos(0.6)
	if inicio.get("_elegida") != elegida_antes:
		_fallas.append("el arrastre eligió otra batalla")
	_foto("c_arrastre")

	# Doble toque: vuelve a verse todo.
	mapa.call("alejar_todo")
	await _segundos(0.4)
	var punto: Vector2 = mapa.get_global_rect().get_center()
	for vez in 2:
		var boton := InputEventMouseButton.new()
		boton.button_index = MOUSE_BUTTON_LEFT
		boton.position = punto
		boton.global_position = punto
		boton.pressed = true
		boton.double_click = vez == 1
		root.push_input(boton)
		var suelta := boton.duplicate() as InputEventMouseButton
		suelta.pressed = false
		suelta.double_click = false
		root.push_input(suelta)
		await process_frame
	await _segundos(0.4)
	if absf(float(mapa.get("zoom")) - 2.0) > 0.01:
		_fallas.append("el doble toque no acercó al doble (zoom %.2f)" % float(mapa.get("zoom")))
	_foto("d_doble_toque")
	mapa.call("alejar_todo")
	await _segundos(0.4)

	# Un toque corto sobre un marcador sigue eligiendo esa batalla.
	var marcadores: Array = mapa.get("_marcadores")
	var otro: Control = null
	for m: Control in marcadores:
		if m.get("id") != inicio.get("_elegida") and m.visible and mapa.get_global_rect().has_point(m.get_global_rect().get_center()):
			otro = m
			break
	if otro != null:
		_tocar(0, otro.get_global_rect().get_center(), true)
		_tocar(0, otro.get_global_rect().get_center(), false)
		await _segundos(0.4)
		# Algunos marcadores se tapan entre sí: vale cualquiera que no sea la elegida de antes.
		if inicio.get("_elegida") == elegida_antes:
			_fallas.append("un toque corto no eligió el marcador")

	inicio.call("_abrir_frentes")
	await _segundos(0.8)
	_foto("e_frentes")

	print("Zoom: todo bien" if _fallas.is_empty() else "Zoom: fallas " + str(_fallas))
	quit()


func _tocar(indice: int, punto: Vector2, apretado: bool) -> void:
	var toque := InputEventScreenTouch.new()
	toque.index = indice
	toque.pressed = apretado
	_ultimo[indice] = punto
	toque.position = punto
	Input.parse_input_event(toque)   # como el celular: también llega el «mouse» que imita el dedo


func _arrastrar(indice: int, punto: Vector2) -> void:
	var dedo := InputEventScreenDrag.new()
	dedo.index = indice
	dedo.position = punto
	dedo.relative = punto - _ultimo.get(indice, punto)
	_ultimo[indice] = punto
	Input.parse_input_event(dedo)


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/zoom_%s.png" % [_carpeta, nombre])
