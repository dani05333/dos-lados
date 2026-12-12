extends SceneTree
## Recorre la bienvenida como alguien nuevo y guarda una foto por página,
## más la pantalla de inicio con el saludo y la hoja de «Información».
## Usa un guardado de prueba: no toca tu partida. Necesita ventana (no usar --headless).
## godot --path game --script res://tests/captura_bienvenida.gd -- <carpeta>

var _carpeta: String = ""


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://prueba_bienvenida.json")
	juego.call("borrar_guardado")
	juego.set("nombre", "")
	juego.set("vio_bienvenida", false)

	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(1.0)
	var bienvenida: Node = current_scene.get_child(current_scene.get_child_count() - 1)
	var paginas: int = (bienvenida.get("_paginas") as Array).size()
	for i in paginas:
		if i == 0:
			(bienvenida.get("_campo_nombre") as LineEdit).text = "Ana"
		_foto("pagina_%d" % (i + 1))
		bienvenida.call("_ir_a", 1)
		await _segundos(0.6)
	_foto("z_inicio_con_saludo")
	current_scene.call("_abrir_info")
	await _segundos(0.8)
	_foto("z_info")
	juego.call("borrar_guardado")
	quit()


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/bienvenida_%s.png" % [_carpeta, nombre])
