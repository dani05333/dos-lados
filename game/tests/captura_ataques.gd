extends SceneTree
## Muestra la animación de ataque de cada arma en la batalla 2D y guarda fotos durante el ataque:
## el disparo, el golpe (con el daño) y, al final, cómo desaparece una unidad destruida.
## Pone a cada atacante junto a un enemigo (a 2 casillas la artillería).
## Necesita ventana (no usar --headless). Correr con:
## godot --path game --script res://tests/captura_ataques.gd -- <carpeta>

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
	change_scene_to_file("res://scenes/batalla/batalla.tscn")
	await _segundos(3.5)
	var escena: Node = current_scene
	var tutorial: Node = escena.get("_tutorial")
	if tutorial != null:
		tutorial.call("terminar")
	var jugador: String = escena.get("jugador")
	var mapa: Node2D = escena.get("mapa")
	var camara: Camera2D = escena.get("camara")
	camara.call("poner_zoom", 1.3)
	# Atacante de cada tipo (la caballería es polaca: ataca a una unidad tuya).
	for id: String in ["tanque", "artilleria", "infanteria", "caballeria"]:
		var atacante: Node2D = null
		for u: Node2D in escena.get("unidades"):
			if u.get("tipo").get("id") == id and (atacante == null or u.get("bando") == jugador):
				atacante = u
		if atacante == null:
			continue
		var blanco: Node2D = null
		for u: Node2D in escena.get("unidades"):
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
		camara.position = (atacante.position + blanco.position) * 0.5
		await _segundos(0.4)
		_golpe.call_deferred(atacante, blanco)
		var t := 0.0
		for espera in [0.05, 0.12, 0.15, 0.2, 0.3]:
			await _segundos(espera)
			t += espera
			_foto("%s_%.2f" % [id, t])
		await _segundos(1.0)
	# Una unidad destruida.
	var ultima: Node2D = escena.get("unidades")[0]
	camara.position = ultima.position
	ultima.call("recibir", 99)
	ultima.call("morir")
	await _segundos(0.25)
	_foto("muere_0.25")
	await _segundos(1.0)
	quit()


func _golpe(atacante: Node2D, blanco: Node2D) -> void:
	await atacante.call("embestir", blanco.position)
	blanco.call("recibir", 2)


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/ataque_%s.png" % [_carpeta, nombre])
