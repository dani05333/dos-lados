extends SceneTree
## Muestra la tarjeta del objetivo y los avisos flotantes en Suomussalmi, con pantalla de iPhone:
## la tarjeta abierta al empezar, achicada sola, los avisos debajo, y abierta de nuevo al tocar.
## Revisa que al achicarse ocupe poco y que los avisos no se monten encima de ella.
## Necesita ventana (no usar --headless). Correr con:
## godot --path game --script res://tests/captura_avisos.gd -- <carpeta> [batalla]

const BATALLA := "res://scenes/batalla/batalla.tscn"

var _carpeta: String = ""
var _fallas: Array[String] = []


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	var id := argumentos[1] if argumentos.size() > 1 else "suomussalmi"
	root.size = Vector2i(720, 1560)
	root.get_node("Juego").set("batalla", id)
	change_scene_to_file(BATALLA)
	await _segundos(1.4)
	var batalla: Node = current_scene
	var objetivo: Control = batalla.get("_objetivo")
	_foto("a_objetivo_abierto")
	if not objetivo.call("esta_abierta"):
		_fallas.append("la tarjeta del objetivo no se abrió al empezar")
	var abierta_hasta: float = objetivo.call("borde_abajo")

	batalla.call("_avisar", "enemiga_destruida", {"nombre": "Infantería"}, batalla.get("COLOR_AVISO_BUENO"))
	batalla.call("_avisar", "propia_destruida", {"nombre": "Artillería"}, batalla.get("COLOR_AVISO_MALO"))
	await _segundos(0.6)
	_foto("b_avisos_bajo_tarjeta")
	_revisar_que_no_se_monten(objetivo, batalla)

	await _segundos(7.0)
	var achicada_hasta: float = objetivo.call("borde_abajo")
	print("tarjeta abierta hasta y=", abierta_hasta, "  achicada hasta y=", achicada_hasta)
	if objetivo.call("esta_abierta"):
		_fallas.append("la tarjeta no se achicó sola")
	if achicada_hasta > 330.0:
		_fallas.append("achicada ocupa demasiado")
	batalla.call("_avisar", "turno_enemigo", {}, batalla.get("COLOR_AVISO_MALO"))
	batalla.call("_avisar", "turno_fecha", {"fecha": "12 de diciembre"})
	batalla.call("_avisar", "refuerzo", {"nombre": "Esquiadores"}, batalla.get("COLOR_AVISO_BUENO"))
	await _segundos(0.6)
	_foto("c_achicada_con_avisos")
	_revisar_que_no_se_monten(objetivo, batalla)

	# Tocar la plaquita la vuelve a abrir.
	var plaquita: Button = objetivo.get("_plaquita")
	plaquita.emit_signal("pressed")
	await _segundos(0.6)
	_foto("d_abierta_otra_vez")
	if not objetivo.call("esta_abierta"):
		_fallas.append("tocar la plaquita no abrió la tarjeta")

	print("Avisos: todo bien" if _fallas.is_empty() else "Avisos: fallas " + str(_fallas))
	quit()


func _revisar_que_no_se_monten(objetivo: Control, batalla: Node) -> void:
	var borde: float = objetivo.call("borde_abajo")
	for placa: Control in batalla.get("_avisos").get("_activas"):
		if placa.position.y < borde:
			_fallas.append("un aviso quedó encima de la tarjeta (y=%d, tarjeta hasta %d)" % [placa.position.y, borde])


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/avisos_%s.png" % [_carpeta, nombre])
