extends SceneTree
## Abre el Bzura con un ejército alemán de prueba (mejoras, experiencia y refuerzos)
## guardado en un archivo aparte, y saca fotos. Necesita ventana. Correr con:
## godot --path game --script res://tests/captura_mejoras.gd -- <carpeta>

var _carpeta: String = ""


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://captura_partida.json")
	juego.call("poner_ejercito", "de", {"mando": 0, "botin": 0,
		"experiencia": {"infanteria": 10}, "mejoras": {"tanque_ataque": 2, "infanteria_defensa": 1},
		"refuerzos": {"tanque": 1, "infanteria": 1}})
	juego.call("guardar")
	juego.set("batalla", "bzura")
	change_scene_to_file("res://scenes/batalla/batalla.tscn")
	await _segundos(2.3)
	_foto("a_refuerzos_llegando")
	await _segundos(1.5)
	_foto("b_con_mejoras")
	var batalla: Node = current_scene
	for u: Node in batalla.get("unidades"):
		if u.get("bando") == "de":
			var t: Dictionary = u.get("tipo")
			print(t.get("id"), " ataque ", t.get("ataque"), " defensa ", t.get("defensa"), " vida ", u.get("vida"), " en ", u.get("casilla"))
	batalla.call("_terminar", true)
	await _segundos(0.5)
	print("refuerzos después de ganar: ", juego.call("ejercito", "de").get("refuerzos"))
	juego.call("borrar_guardado")
	quit()


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/mejoras_%s.png" % [_carpeta, nombre])
