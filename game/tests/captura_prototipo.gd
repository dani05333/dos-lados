extends SceneTree
## Recorre el prototipo animado tocando la pantalla y guarda imágenes en varios momentos.
## Necesita ventana (no usar --headless). Correr con:
## godot --path game --script res://tests/captura_prototipo.gd -- <carpeta> [opción 0 o 1]

const PROTOTIPO := "res://scenes/prototipo/escena_animada.tscn"

var _carpeta: String = ""


func _init() -> void:
	_recorrer.call_deferred()


func _recorrer() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	var opcion: int = int(argumentos[1]) if argumentos.size() > 1 else 0
	root.size = Vector2i(720, 1280)
	change_scene_to_file(PROTOTIPO)

	await _segundos(1.2)
	_foto("a_tren_llegando")
	await _segundos(3.0)
	_foto("b_primer_parrafo_escribiendo")

	# Toca hasta que aparezca el volante (máximo 20 toques).
	for i in 20:
		if current_scene.get("_estado") == 3:  # ELIGIENDO
			break
		_tocar()
		await _segundos(0.4)
	await _segundos(0.25)
	_foto("c_volante_en_vuelo")
	await _segundos(1.6)
	_foto("d_volante_y_opciones")

	var opciones: Array = current_scene.get("_datos").get("volante", {}).get("opciones", [])
	current_scene.call("_elegir", opciones[opcion])
	await _segundos(0.3)
	_foto("e_volante_saliendo_%d" % opcion)
	await _segundos(4.0)
	_foto("f_final_%d" % opcion)
	quit()


func _tocar() -> void:
	var toque := InputEventMouseButton.new()
	toque.button_index = MOUSE_BUTTON_LEFT
	toque.pressed = true
	toque.position = Vector2(360, 900)
	current_scene.call("_input", toque)


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	var ruta := "%s/proto_%s.png" % [_carpeta, nombre]
	root.get_texture().get_image().save_png(ruta)
	print("Guardé ", ruta)
