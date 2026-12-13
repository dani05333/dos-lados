extends SceneTree
## Muestra la animación de ataque de cada arma en la batalla 3D y guarda fotos durante el disparo.
## Pone a cada atacante junto a un enemigo (a 2 casillas la artillería). No aplica daño.
## Necesita ventana (no usar --headless). Correr con:
## godot --path game --script res://tests/captura_disparos.gd -- <carpeta>

const Hex = preload("res://scripts/reglas/hex.gd")

var _carpeta: String = ""


func _init() -> void:
	_sacar.call_deferred()


func _sacar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.set("batalla", "corredor")
	juego.set("ruta_guardado", "user://captura_partida.json")
	juego.set("de_prueba", true)
	change_scene_to_file("res://scenes/batalla3d/batalla_3d.tscn")
	await _segundos(3.5)
	var escena: Node = current_scene
	var tutorial: Node = escena.get("_tutorial")
	if tutorial != null:
		tutorial.call("terminar")
	var jugador: String = escena.get("jugador")
	var mapa: Node3D = escena.get("mapa")
	# Atacante de cada tipo (la caballería es polaca: ataca a una unidad tuya).
	for id: String in ["tanque", "artilleria", "infanteria", "caballeria"]:
		var atacante: Node3D = null
		for u: Node3D in escena.get("unidades"):
			if u.get("tipo").get("id") == id and (atacante == null or u.get("bando") == jugador):
				atacante = u
		if atacante == null:
			continue
		var blanco: Node3D = null
		for u: Node3D in escena.get("unidades"):
			if u.get("bando") != atacante.get("bando") and u.get("tipo").get("id") != "caballeria":
				blanco = u
				break
		# Lo pone al lado del blanco (o a 2 casillas, si es artillería), en una casilla libre.
		var lejos := 2 if id == "artilleria" else 1
		var c_blanco: Vector2i = blanco.get("casilla")
		for y in range(c_blanco.y - 2, c_blanco.y + 3):
			for x in range(c_blanco.x - 2, c_blanco.x + 3):
				var c := Vector2i(x, y)
				if Hex.distancia(c, c_blanco) == lejos and mapa.call("dentro", c) and escena.call("unidad_en", c) == null \
						and int(mapa.call("terreno", c).get("movimiento", 0)) > 0:
					atacante.set("casilla", c)
					atacante.position = mapa.call("centro_de", c)
		escena.call("mirar", (atacante.position + blanco.position) * 0.5, 8.0)
		await _segundos(0.4)
		atacante.call("embestir", blanco.position)
		for momento in [0.06, 0.2, 0.45, 0.75]:
			await _segundos(momento if momento == 0.06 else 0.15 if momento == 0.2 else 0.25 if momento == 0.45 else 0.3)
			_foto("%s_%.2f" % [id, momento])
		await _segundos(1.2)
	quit()


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/disparo_%s.png" % [_carpeta, nombre])
