extends SceneTree
## Abre la prueba de batalla en 3D, juega un poco y guarda imágenes:
## el mapa entero, una unidad elegida (con adónde puede ir), después de moverse y después de atacar.
## Necesita ventana (no usar --headless). Correr con:
## godot --path game --script res://tests/captura_3d.gd -- <carpeta> [id de batalla] [ancho]
## «ancho»: ancho de la ventana (por defecto 720; 405 es como se ve en la PC).

var _carpeta: String = ""
var _id: String = "corredor"


func _init() -> void:
	_sacar.call_deferred()


func _sacar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	if argumentos.size() > 1:
		_id = argumentos[1]
	var ancho := int(argumentos[2]) if argumentos.size() > 2 else 720
	root.size = Vector2i(ancho, roundi(ancho * 1280.0 / 720.0))
	var juego: Node = root.get_node("Juego")
	juego.set("batalla", _id)
	# Guardado de prueba y sin recompensas: así no cambia la partida real.
	juego.set("ruta_guardado", "user://captura_partida.json")
	juego.set("de_prueba", true)
	juego.set("vio_tutorial", true)
	change_scene_to_file("res://scenes/batalla3d/batalla_3d.tscn")
	await _segundos(3.0)  # espera el aviso del comienzo
	_foto("3d_a_entero")
	var escena: Node = current_scene
	var jugador: String = escena.get("jugador")
	# Elige un tanque del jugador (o la primera unidad suya).
	var elegida: Node3D = null
	for u: Node3D in escena.get("unidades"):
		if u.get("bando") == jugador and (elegida == null or u.get("tipo").get("id") == "tanque"):
			elegida = u
	if elegida == null:
		quit(1)
		return
	escena.call("_elegir", elegida)
	await _segundos(0.8)
	_foto("3d_b_elegida")
	# Lo mueve a la casilla alcanzable más cercana a algún enemigo, para poder atacar.
	var alcance: Dictionary = escena.get("_alcance")
	var mejor := Vector2i(-1, -1)
	var mejor_distancia := 999
	for c: Vector2i in alcance:
		for u: Node3D in escena.get("unidades"):
			if u.get("bando") != jugador:
				var d := _distancia(c, u.get("casilla"))
				if d < mejor_distancia:
					mejor_distancia = d
					mejor = c
	if mejor.x >= 0:
		await escena.call("_mover_elegida", mejor)
		await _segundos(0.6)
		_foto("3d_c_movida")
	var blancos: Dictionary = escena.get("_blancos")
	if not blancos.is_empty() and escena.get("_elegida") != null:
		var defensor: Node3D = blancos.values()[0]
		escena.call("_soltar")
		escena.call("_atacar", elegida, defensor)
		await _segundos(0.5)
		_foto("3d_d_atacando")
		await _segundos(1.2)
		escena.call("_actualizar_listas")
		await _segundos(0.2)
		_foto("3d_e_despues")
	# Turno del enemigo (con la misma inteligencia que en la 2D).
	escena.call("_terminar_turno")
	await _segundos(0.5)
	while escena.get("_ocupado"):
		await _segundos(0.3)
	await _segundos(0.6)
	_foto("3d_f_turno_enemigo")
	# La pantalla final (forzada: aquí no se juega la batalla entera).
	escena.call("_terminar", true)
	await _segundos(1.0)
	_foto("3d_g_final")
	quit()


func _distancia(a: Vector2i, b: Vector2i) -> int:
	return preload("res://scripts/reglas/hex.gd").distancia(a, b)


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_carpeta, _id, nombre])
