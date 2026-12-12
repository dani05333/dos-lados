extends SceneTree
## Juega solo el prototipo «tu red en Varsovia» y guarda imágenes en varios momentos.
## Necesita ventana (no usar --headless). Correr con:
## godot --path game --script res://tests/captura_base.gd -- <carpeta>

const BASE := "res://scenes/prototipo/base_red.tscn"

var _carpeta: String = ""


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	change_scene_to_file(BASE)
	await _segundos(0.8)
	var base: Node = current_scene
	_foto("a_inicio_mes")

	var wola: Array = base.get("_barrios")["wol"]["ranuras"]
	base.call("_al_tocar_lugar", wola[0])
	await _segundos(0.6)
	_foto("b_hoja_poner")
	var celula: Dictionary = base.get("_piezas")["cel"]
	base.call("_poner", wola[0], celula)
	await _segundos(1.5)
	_foto("c_preparando")

	await _segundos(7.0)
	_foto("d_burbujas")
	var tranvia: Array = base.get("_barrios")["sro"]["ranuras"]
	base.call("_al_tocar_lugar", tranvia[0])
	await _segundos(0.35)
	_foto("e_numero_volando")

	await _segundos(1.0)
	base.call("_al_tocar_lugar", wola[0])  # con la célula activa abre su hoja (o recoge)
	await _segundos(0.6)
	_foto("f_hoja_pieza")
	base.call("_cerrar_hoja")
	await _segundos(0.4)

	base.call("_decidir")
	await _segundos(0.6)
	_foto("g_decision")
	var opciones: Array = base.get("_datos")["meses"][0]["decision"]["opciones"]
	var hoja: Node = base.get("_hoja")
	var botones: Array = hoja.find_children("*", "Button", true, false)
	base.call("_elegir", opciones[0], botones[0].get_parent(), botones[0])
	await _segundos(0.5)
	_foto("h_resultado")
	base.call("_cerrar_hoja")
	await _segundos(0.4)

	# Un registro en Wola, para ver la animación.
	base.call("_detener_plano", true)
	base.call("_registro", "wol", wola[0])
	await _segundos(1.6)
	_foto("i_registro")
	await _segundos(1.5)
	base.call("_detener_plano", false)

	base.set("_tiempo_mes", 44.5)
	await _segundos(1.5)
	_foto("j_cierre_mes")
	quit()


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	var ruta := "%s/base_%s.png" % [_carpeta, nombre]
	root.get_texture().get_image().save_png(ruta)
	print("Guardé ", ruta)
