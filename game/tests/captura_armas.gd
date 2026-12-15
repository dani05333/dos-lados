extends SceneTree
## Captura el Laboratorio con las armas por fecha: ramas por tipo de unidad, requisitos,
## armas que todavía no existen y el resumen de lo investigado. Usa una partida aparte.
## Necesita ventana (no usar --headless). Correr con:
## godot --path game --script res://tests/captura_armas.gd -- <carpeta>

const Reglas = preload("res://scripts/reglas/laboratorio.gd")

var _carpeta: String = ""
var _fallas: int = 0


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://captura_armas.json")
	# Alemania ganó todas sus batallas (la fecha queda en Sedán) y ya tiene algunas mejoras.
	juego.call("sumar_recompensa", "de", {"mando": 30, "botin": 2, "experiencia": {"infanteria": 7, "tanque": 4}})
	var mejores: Dictionary = juego.get("mejores")
	for id in ["corredor", "bzura", "eben-emael", "sedan"]:
		mejores[id] = {"mando": 5, "botin": 1}
	var ejercito: Dictionary = juego.call("ejercito", "de")
	ejercito["mejoras"] = {"de_mg34": 2, "de_panzer_iv": 1}
	juego.call("poner_ejercito", "de", ejercito)
	juego.call("sumar_recompensa", "gb", {"mando": 9, "botin": 1})
	juego.call("guardar")
	change_scene_to_file("res://scenes/laboratorio.tscn")
	await _segundos(0.8)
	var lab: Node = current_scene
	lab.call("_elegir_pais", "de")
	await _segundos(0.4)
	_foto("armas_a_arriba")
	var desplazable := _buscar_desplazable(lab)
	for i in range(1, 7):
		desplazable.scroll_vertical = 900 + (i - 1) * 1050
		await _segundos(0.3)
		_foto("armas_b_de_%d" % i)

	# Reglas con los datos reales: el Tiger pide el Panzer IV largo, que pide el Panzer IV.
	var todas: Array = root.get_node("Contenido").call("mejoras").get("mejoras", [])
	var tiger: Dictionary = todas.filter(func(m: Dictionary) -> bool: return m["id"] == "de_tiger")[0]
	_ver(Reglas.requisitos_que_faltan(juego.call("ejercito", "de"), tiger) == ["de_panzer_iv_largo"],
		"el Tiger pide el Panzer IV con cañón largo")
	_ver(not Reglas.disponible(tiger, "1940-05-13"), "el Tiger no existe en mayo de 1940")
	var matilda: Dictionary = todas.filter(func(m: Dictionary) -> bool: return m["id"] == "gb_matilda_ii")[0]
	var tanque: Dictionary = root.get_node("Contenido").call("tipos_de_unidad")["tanque"]
	var con_matilda := Reglas.tipo_mejorado(tanque, {"mejoras": {"gb_matilda_ii": 1}}, [matilda], 0)
	_ver(con_matilda["defensa"] == tanque["defensa"] + 2 and con_matilda["movimiento"] == tanque["movimiento"] - 1,
		"el Matilda II protege más pero es más lento")

	lab.call("_elegir_pais", "gb")
	await _segundos(0.4)
	desplazable = _buscar_desplazable(current_scene)
	desplazable.scroll_vertical = 1500
	await _segundos(0.3)
	_foto("armas_c_gb")
	lab.call("_elegir_pais", "fr")
	await _segundos(0.4)
	desplazable = _buscar_desplazable(current_scene)
	desplazable.scroll_vertical = 1500
	await _segundos(0.3)
	_foto("armas_d_fr")
	juego.call("borrar_guardado")
	print("Armas: todo bien" if _fallas == 0 else "Armas: %d fallas" % _fallas)
	quit()


func _ver(cumple: bool, texto: String) -> void:
	print(("  ok  " if cumple else "  FALLA  ") + texto)
	if not cumple:
		_fallas += 1


func _buscar_desplazable(nodo: Node) -> ScrollContainer:
	for hijo in nodo.get_children():
		if hijo is ScrollContainer:
			return hijo
	return null


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [_carpeta, nombre])
