extends SceneTree
## Muestra el diario de batalla con anotaciones de una partida inventada (por defecto el
## corredor): fechas, unidades destruidas y perdidas, notas históricas y la conclusión.
## También prueba que la lista se deslice con el dedo empezando sobre una placa.
## Necesita ventana (no usar --headless). Correr con:
## godot --path game --script res://tests/captura_diario.gd -- <carpeta> [id de batalla] [ganar|perder] [ancho]

const Diario = preload("res://scripts/reglas/diario.gd")

var _carpeta: String = ""
var _id: String = "corredor"
var _ganar: bool = true
var _ancho: int = 720


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	if argumentos.size() > 1:
		_id = argumentos[1]
	if argumentos.size() > 2:
		_ganar = argumentos[2] != "perder"
	if argumentos.size() > 3:
		_ancho = int(argumentos[3])
	root.size = Vector2i(_ancho, 1280)
	var juego: Node = root.get_node("Juego")
	juego.set("ruta_guardado", "user://captura_partida.json")
	juego.call("borrar_guardado")
	juego.set("de_prueba", false)
	juego.set("vio_tutorial", true)
	juego.set("batalla", _id)
	change_scene_to_file("res://scenes/batalla/batalla.tscn")
	await _segundos(1.2)
	var batalla: Node = current_scene
	var avisos: Dictionary = batalla.get("_textos_generales").get("avisos", {})
	var destruida: String = avisos.get("enemiga_destruida", "")
	var perdida: String = avisos.get("propia_destruida", "")
	# Una partida inventada, turno por turno, con las notas reales de cada turno.
	var hechos := {
		2: [[destruida, "Infantería", Diario.DESTRUIDA]],
		4: [[destruida, "Caballería", Diario.DESTRUIDA], [perdida, "Infantería", Diario.PERDIDA]],
		5: [[destruida, "Artillería", Diario.DESTRUIDA]],
		6: [[perdida, "Tanques", Diario.PERDIDA]],
		7: [[destruida, "Infantería", Diario.DESTRUIDA]],
	}
	for t in range(2, 8):
		batalla.set("turno", t)
		batalla.call("_anotar_notas_del_turno")
		for h: Array in hechos.get(t, []):
			batalla.call("_anotar", str(h[0]).format({"nombre": h[1]}), "", h[2])
	batalla.call("_terminar", _ganar)
	await _segundos(1.0)
	var panel: Node = batalla.get("_panel_diario")
	panel.call("abrir")
	await _segundos(0.8)
	var tarjeta: Control = panel.get("_tarjeta")
	print("Diario: ancho ", tarjeta.size.x, " × escala ", tarjeta.scale.x, ", de ", tarjeta.position.x, " a ",
		tarjeta.position.x + tarjeta.size.x * tarjeta.scale.x, " en una pantalla de ", panel.get("size").x)
	_foto("arriba")

	# Un dedo que empieza sobre una placa y arrastra hacia arriba: la lista tiene que bajar.
	var lista: ScrollContainer = panel.get("_desplazable")
	var placa: Control = null
	for hijo in panel.get("_lista").get_children():
		if hijo is PanelContainer and (hijo as PanelContainer).size_flags_horizontal == Control.SIZE_SHRINK_BEGIN:
			placa = hijo
			break
	var desde := placa.get_global_rect().get_center() if placa != null else Vector2(360, 700)
	var antes := lista.scroll_vertical
	await _arrastrar(desde, Vector2(0, -500))
	print("Deslizar sobre una placa: ", antes, " → ", lista.scroll_vertical)
	await _segundos(0.6)
	lista.scroll_vertical = 100000
	await _segundos(0.4)
	_foto("abajo")
	juego.call("borrar_guardado")
	quit()


func _arrastrar(desde: Vector2, cuanto: Vector2) -> void:
	var toque := InputEventScreenTouch.new()
	toque.position = desde
	toque.pressed = true
	Input.parse_input_event(toque)
	await process_frame
	var pasos := 12
	for i in pasos:
		var mover := InputEventScreenDrag.new()
		mover.position = desde + cuanto * float(i + 1) / pasos
		mover.relative = cuanto / pasos
		Input.parse_input_event(mover)
		await process_frame
	var soltar := InputEventScreenTouch.new()
	soltar.position = desde + cuanto
	soltar.pressed = false
	Input.parse_input_event(soltar)
	await process_frame


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/diario_%s_%s_%d_%s.png" % [_carpeta, _id, "gana" if _ganar else "pierde", _ancho, nombre])
