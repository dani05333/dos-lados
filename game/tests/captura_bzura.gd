extends SceneTree
## Abre una batalla real (por defecto el Bzura) y guarda imágenes: el comienzo, el mapa alejado y el diario.
## Necesita ventana (no usar --headless). Correr con:
## godot --path game --script res://tests/captura_bzura.gd -- <carpeta> [id de batalla]

var _carpeta: String = ""
var _id: String = "bzura"


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	if argumentos.size() > 1:
		_id = argumentos[1]
	root.get_node("Juego").set("batalla", _id)
	# Guarda en un archivo de prueba: así no cambia la partida real.
	root.get_node("Juego").set("ruta_guardado", "user://captura_partida.json")
	change_scene_to_file("res://scenes/batalla/batalla.tscn")
	await _segundos(1.2)
	_foto("a_inicio")
	var batalla: Node = current_scene
	var camara: Camera2D = batalla.get("camara")
	camara.call("poner_zoom", 0.55)
	await _segundos(3.0)
	_foto("b_mapa_entero")
	batalla.call("_terminar_turno")
	while batalla.get("_ocupado"):
		await _segundos(0.2)
	await _segundos(0.3)
	_foto("b2_segundo_dia")
	batalla.get("_panel_diario").call("abrir")
	await _segundos(0.6)
	_foto("c_diario")
	batalla.get("_panel_diario").call("cerrar_hoja")
	await _segundos(0.4)
	batalla.call("_terminar", true)
	await _segundos(0.8)
	_foto("d_victoria")
	print("recompensa: ", batalla.get("recompensa"))
	root.get_node("Juego").call("borrar_guardado")
	quit()


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_carpeta, _id, nombre])
