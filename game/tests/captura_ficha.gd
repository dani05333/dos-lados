extends SceneTree
## Revisa que la ficha de la unidad (abajo) no estorbe en la batalla de Sedán:
## al tocar una unidad que quedó debajo de la ficha, el mapa sube para mostrarla;
## los toques sobre la ficha llegan al mapa; y el mapa se puede subir hasta que su
## última fila quede por encima de la ficha. Guarda imágenes y escribe «Ficha: todo bien».
## Necesita ventana (no usar --headless). Correr con:
## godot --path game --script res://tests/captura_ficha.gd -- <carpeta> [alto, 1560 si no se dice]

const BATALLA := "res://scenes/batalla/batalla.tscn"

var _carpeta: String = ""
var _fallas: Array[String] = []


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	# Alto de la pantalla (el iPhone es más largo que 1280: el juego estira a lo alto).
	var alto := int(argumentos[1]) if argumentos.size() > 1 else 1560
	root.size = Vector2i(720, alto)
	root.get_node("Juego").set("batalla", "sedan")
	change_scene_to_file(BATALLA)
	await _segundos(2.5)
	var batalla: Node = current_scene
	var camara: Camera2D = batalla.get("camara")
	var mapa: Node2D = batalla.get("mapa")
	var ficha: Control = batalla.get("_ficha")
	_foto("a_inicio")

	# Como en el iPhone: el mapa acercado y llevado hasta abajo, con la ficha a la vista.
	var unidades: Array = batalla.get("unidades")
	var mas_abajo: Node2D = null
	for u: Node2D in unidades:
		if mas_abajo == null or u.position.y > mas_abajo.position.y:
			mas_abajo = u
	camara.call("poner_zoom", 1.8)
	camara.position = Vector2(mas_abajo.position.x, mapa.call("tamano").y)
	camara.call("_mover", Vector2.ZERO)
	batalla.call("_mostrar_ficha", unidades[0])
	await _segundos(0.8)
	var tope := ficha.get_global_rect().position.y
	var donde: Vector2 = camara.call("mapa_a_pantalla", mas_abajo.position)
	print("tope ficha: ", tope, "  unidad de más abajo en y=", donde.y)
	_foto("b_ficha_tapando")
	if donde.y < tope:
		_fallas.append("la prueba no armó el caso: la unidad no quedó debajo de la ficha")

	# Tocarla a través de la ficha: el toque llega y el mapa la sube por encima de la ficha.
	var toques := [0]
	camara.connect("tocado", func(_p: Vector2) -> void: toques[0] += 1)
	_tocar_en(donde)
	await _segundos(0.9)
	var y: float = camara.call("mapa_a_pantalla", mas_abajo.position).y
	print("toques que llegaron al mapa: ", toques[0], "  unidad ahora en y=", y)
	_foto("c_unidad_subida")
	if toques[0] != 1:
		_fallas.append("el toque sobre la ficha no llegó al mapa")
	if y > tope - 40.0:
		_fallas.append("la unidad sigue debajo de la ficha")

	# Y a mano, el mapa se puede arrastrar hasta que la última fila quede encima de la ficha.
	camara.call("_mover", Vector2(0, -5000))
	await _segundos(0.3)
	var borde: float = camara.call("mapa_a_pantalla", Vector2(0, mapa.call("tamano").y)).y
	print("borde de abajo del mapa en y=", borde, "  tope ficha: ", tope)
	_foto("d_mapa_subido")
	if borde > tope + 1.0:
		_fallas.append("la última fila no se puede subir sobre la ficha")

	print("Ficha: todo bien" if _fallas.is_empty() else "Ficha: fallas " + str(_fallas))
	quit()


## Un toque con el dedo (como en el celular).
func _tocar_en(punto: Vector2) -> void:
	for apretado in [true, false]:
		var toque := InputEventScreenTouch.new()
		toque.index = 0
		toque.pressed = apretado
		toque.position = punto
		root.push_input(toque)


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/ficha_%s.png" % [_carpeta, nombre])
