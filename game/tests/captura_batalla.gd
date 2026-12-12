extends SceneTree
## Juega solo un poco de la batalla de prueba y guarda imágenes:
## elige el tanque, lo lleva junto a la ciudad, ataca, termina el turno (juega el enemigo)
## y al final muestra las pantallas de victoria y de derrota.
## Necesita ventana (no usar --headless). Correr con:
## godot --path game --script res://tests/captura_batalla.gd -- <carpeta>

const BATALLA := "res://scenes/batalla/batalla.tscn"
const Hex = preload("res://scripts/reglas/hex.gd")

var _carpeta: String = ""


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	change_scene_to_file(BATALLA)
	await _segundos(0.5)
	var batalla: Node = current_scene
	_foto("a_inicio")
	await _segundos(0.6)
	_foto("a2_aviso_inicio")

	_tocar_casilla(batalla, Vector2i(2, 10))
	await _segundos(0.3)
	# Busca una casilla alcanzable junto a la ciudad (6, 6).
	var destino := Vector2i(-1, -1)
	for c: Vector2i in batalla.get("_alcance"):
		if Hex.distancia(c, Vector2i(6, 6)) == 1:
			destino = c
	print("destino junto a la ciudad: ", destino)
	_tocar_casilla(batalla, destino)
	await _segundos(1.2)
	_foto("b_listo_para_atacar")
	print("blancos: ", batalla.get("_blancos").keys())

	_tocar_casilla(batalla, Vector2i(6, 6))
	await _segundos(0.5)
	_foto("c_atacando")
	await _segundos(1.0)
	var defensor: Node = batalla.call("unidad_en", Vector2i(6, 6))
	var tanque: Node = batalla.call("unidad_en", destino)
	print("vida defensor: ", defensor.get("vida") if defensor else "muerto", "  vida tanque: ", tanque.get("vida") if tanque else "muerto")

	batalla.call("_terminar_turno")
	await _segundos(0.6)
	_foto("d_turno_enemigo")
	await _segundos(4.6)
	print("turno: ", batalla.get("turno"), "  unidades: ", batalla.get("unidades").size())
	_foto("e_tu_turno")

	batalla.get("_panel_diario").call("abrir")
	await _segundos(0.6)
	_foto("g_diario")
	batalla.get("_panel_diario").call("cerrar_hoja")
	await _segundos(0.4)
	batalla.call("_terminar", true)
	await _segundos(0.6)
	_foto("f_victoria")
	quit()


## Simula un clic del ratón sobre el centro de una casilla.
func _tocar_casilla(batalla: Node, casilla: Vector2i) -> void:
	var mapa: Node2D = batalla.get("mapa")
	var camara: Camera2D = batalla.get("camara")
	var en_pantalla: Vector2 = camara.call("mapa_a_pantalla", mapa.call("centro_de", casilla))
	for apretado in [true, false]:
		var boton := InputEventMouseButton.new()
		boton.button_index = MOUSE_BUTTON_LEFT
		boton.pressed = apretado
		boton.position = en_pantalla
		root.push_input(boton)


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	var ruta := "%s/batalla_%s.png" % [_carpeta, nombre]
	root.get_texture().get_image().save_png(ruta)
