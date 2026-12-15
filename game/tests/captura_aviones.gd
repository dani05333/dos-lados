extends SceneTree
## El apoyo aéreo en las batallas: el botón del avión, la marca de dónde atacar, los aviones
## pasando con las bombas y el daño. Revisa también que se use una sola vez por turno, que no
## aparezca en una batalla sin aviones y que avise cuando todavía no llegan.
## Usa un guardado de prueba (no toca tu partida). Necesita ventana (no --headless). Correr con:
## godot --path game --script res://tests/captura_aviones.gd -- <carpeta>

var _carpeta: String = ""
var _fallos: int = 0


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://captura_aviones.json")
	juego.call("borrar_guardado")
	juego.set("vio_bienvenida", true)
	juego.set("vio_introduccion", true)
	juego.set("vio_tutorial", true)
	juego.call("guardar")

	# Sedán: los Stukas, desde el primer turno.
	juego.set("batalla", "sedan")
	change_scene_to_file("res://scenes/batalla/batalla.tscn")
	await _segundos(2.2)
	var batalla: Node = current_scene
	batalla.get("_objetivo").call("minimizar")
	await _segundos(0.6)
	var boton: Button = batalla.get("_boton_aviones")
	_ver(boton != null and boton.visible, "Sedán tiene el botón del avión")
	_foto("1_boton")
	boton.emit_signal("pressed")
	await _segundos(0.5)
	_ver(batalla.get("apuntando_aviones"), "al tocar el avión, se elige dónde atacan")
	var objetivo := _enemigo_con_vecinos(batalla)
	batalla.get("camara").call("seguir", batalla.get("mapa").call("centro_de", objetivo))
	await _segundos(0.6)
	_foto("2_apuntar")
	var vida_antes := _vida_enemiga(batalla)
	var ataque: Variant = batalla.call("llamar_aviones", objetivo)
	await _segundos(1.0)
	_foto("3_aviones")
	await _segundos(1.6)
	_foto("4_despues")
	await _segundos(1.5)
	_ver(_vida_enemiga(batalla) < vida_antes, "los aviones bajan vida al enemigo")
	_ver(int(batalla.get("usos_aereos")) == 1, "se gastó un uso")
	_ver(not batalla.call("puede_llamar_aviones"), "una sola vez por turno")

	# Corredor: los aviones llegan recién en el turno 6.
	juego.set("batalla", "corredor")
	change_scene_to_file("res://scenes/batalla/batalla.tscn")
	await _segundos(2.0)
	batalla = current_scene
	_ver(batalla.get("_boton_aviones") != null, "el corredor tiene aviones")
	_ver(not batalla.call("puede_llamar_aviones"), "en el corredor, el turno 1 todavía no hay aviones")

	# Arras: los británicos no tuvieron aviones atacando en tierra.
	juego.set("batalla", "arras")
	change_scene_to_file("res://scenes/batalla/batalla.tscn")
	await _segundos(1.6)
	_ver(current_scene.get("_boton_aviones") == null, "Arras no tiene el botón del avión")

	juego.call("borrar_guardado")
	print("Aviones: %s" % ("todo bien" if _fallos == 0 else "%d fallaron" % _fallos))
	quit(0 if _fallos == 0 else 1)


## Un enemigo con otros enemigos cerca (para que se vea el ataque a varias casillas).
func _enemigo_con_vecinos(batalla: Node) -> Vector2i:
	var jugador: String = batalla.get("jugador")
	var mejor := Vector2i(-1, -1)
	var mas := -1
	for u in batalla.get("unidades"):
		if u.bando == jugador:
			continue
		var cerca := 0
		for otra in batalla.get("unidades"):
			if otra.bando != jugador and otra != u and Vector2(otra.casilla - u.casilla).length() <= 1.5:
				cerca += 1
		if cerca > mas:
			mas = cerca
			mejor = u.casilla
	return mejor


func _vida_enemiga(batalla: Node) -> int:
	var total := 0
	for u in batalla.get("unidades"):
		if u.bando != batalla.get("jugador"):
			total += int(u.vida)
	return total


func _ver(condicion: bool, que: String) -> void:
	print("  %s %s" % ["ok" if condicion else "FALLA", que])
	if not condicion:
		_fallos += 1


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/aviones_%s.png" % [_carpeta, nombre])
