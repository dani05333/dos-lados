extends SceneTree
## Capturas de la hoja «Perfiles», contra el Supabase de mentira (no toca tus perfiles):
## sin cuenta, con cuenta y tres perfiles, y la bienvenida de un perfil nuevo.
## 1) python3 tools/nube/supabase_falso.py 8765
## 2) godot --path game --script res://tests/captura_perfiles.gd -- <carpeta> http://127.0.0.1:8765
## Necesita ventana (no --headless). Dice «Perfiles: todo bien» si todo cuadra.

const BASE := "user://captura_perfiles/"

var _carpeta: String = ""
var _fallos: int = 0


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	var url: String = argumentos[1] if argumentos.size() > 1 else "http://127.0.0.1:8765"
	root.size = Vector2i(720, 1280)
	_borrar_carpeta(BASE)
	var vaciar := HTTPRequest.new()
	root.add_child(vaciar)
	vaciar.request(url + "/__prueba/vaciar", [], HTTPClient.METHOD_POST, "")
	await vaciar.request_completed
	vaciar.queue_free()
	var cuenta: Node = root.get_node("Cuenta")
	cuenta.set("base", BASE)
	cuenta.set("ruta_vieja", BASE + "no_hay.json")
	cuenta.set("config", {"supabase_url": url, "clave_publica": "clave-de-prueba"})
	cuenta.set("como_en_la_web", true)
	cuenta.set("perfiles", [])
	cuenta.set("sesion", {})
	cuenta.call("iniciar")
	var juego: Node = root.get_node("Juego")
	juego.set("vio_bienvenida", true)
	juego.set("vio_introduccion", true)
	juego.set("vio_tutorial", true)
	juego.call("poner_nombre", "Dani")
	juego.set("mejores", {"corredor": {"mando": 3}, "mlawa": {"mando": 2}})
	juego.call("guardar")

	# Sin cuenta.
	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(1.0)
	_foto("a_inicio")
	current_scene.call("_abrir_perfiles")
	await _segundos(0.8)
	_igual(_hay_boton("Entrar con Google"), true, "sin cuenta se ve «Entrar con Google»")
	_foto("b_sin_cuenta")

	# Con cuenta: el perfil sube solo y se agregan dos más.
	cuenta.set("sesion", {"access_token": "pase-1", "refresh_token": "refresco-bueno",
			"email": "dani@ejemplo.cl", "expira": int(Time.get_unix_time_from_system()) + 3600})
	await cuenta.call("sincronizar")
	await cuenta.call("crear_perfil", "Usuario 1")
	cuenta.set("sesion", {})
	await cuenta.call("crear_perfil", "Hermano")      # queda solo en este aparato
	cuenta.set("sesion", {"access_token": "pase-1", "refresh_token": "refresco-bueno",
			"email": "dani@ejemplo.cl", "expira": int(Time.get_unix_time_from_system()) + 3600})
	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(1.0)
	current_scene.call("_abrir_perfiles")
	await _segundos(0.8)
	_igual(_hay_boton("Salir de la cuenta"), true, "con cuenta se ve «Salir de la cuenta»")
	_igual(_hay_boton("Subir a mi cuenta"), true, "el perfil de este aparato se puede subir")
	_igual(_hay_boton("Crear perfil nuevo"), true, "en la web el perfil nuevo se pide con un botón (el teclado ya no lo tapa)")
	_foto("c_con_cuenta")

	# Si la nube rechaza la subida, la hoja dice qué respondió en vez de quedarse callada.
	var fallar := HTTPRequest.new()
	root.add_child(fallar)
	fallar.request(url + "/__prueba/fallar", ["Content-Type: application/json"], HTTPClient.METHOD_POST,
			JSON.stringify({"codigo": 403, "cuerpo": {"code": "42501", "message": "new row violates row-level security policy for table \"perfiles\""}}))
	await fallar.request_completed
	fallar.queue_free()
	_buscar_boton("Subir a mi cuenta").emit_signal("pressed")
	await _segundos(1.5)
	_igual(_hay_texto("La nube respondió 403"), true, "el error de la nube se ve en la hoja")
	_igual(_hay_texto("No se pudo. Arriba dice qué respondió la nube."), true, "y un aviso arriba")
	_foto("e_error_nube")

	# Un perfil nuevo: empieza con la bienvenida y su nombre ya puesto.
	var id: String = await cuenta.call("crear_perfil", "Usuario 2")
	cuenta.call("elegir", id)
	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(1.2)
	_igual(juego.get("nombre"), "Usuario 2", "el perfil nuevo trae su nombre")
	_igual(juego.get("mejores").size(), 0, "y empieza desde cero")
	_foto("d_perfil_nuevo")

	_borrar_carpeta(BASE)
	print("Perfiles: %s" % ("todo bien" if _fallos == 0 else "%d fallaron" % _fallos))
	quit(0 if _fallos == 0 else 1)


func _buscar_boton(texto: String, nodo: Node = null) -> Button:
	if nodo == null:
		nodo = current_scene
	if nodo is Button and (nodo as Button).text.to_lower() == texto.to_lower():
		return nodo
	for hijo in nodo.get_children():
		var hallado := _buscar_boton(texto, hijo)
		if hallado != null:
			return hallado
	return null


func _hay_texto(texto: String, nodo: Node = null) -> bool:
	if nodo == null:
		nodo = current_scene
	if nodo is Label and (nodo as Label).text.contains(texto) and (nodo as Label).is_visible_in_tree():
		return true
	for hijo in nodo.get_children():
		if _hay_texto(texto, hijo):
			return true
	return false


func _hay_boton(texto: String, nodo: Node = null) -> bool:
	if nodo == null:
		nodo = current_scene
	if nodo is Button and (nodo as Button).text.to_lower() == texto.to_lower():
		return true
	for hijo in nodo.get_children():
		if _hay_boton(texto, hijo):
			return true
	return false


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/perfiles_%s.png" % [_carpeta, nombre])


func _borrar_carpeta(ruta: String) -> void:
	var dir := DirAccess.open(ruta)
	if dir == null:
		return
	for sub in dir.get_directories():
		_borrar_carpeta(ruta + sub + "/")
	for archivo in dir.get_files():
		dir.remove(archivo)
	DirAccess.remove_absolute(ruta)


func _igual(obtenido: Variant, esperado: Variant, que: String) -> void:
	if obtenido == esperado:
		print("  ok  ", que)
	else:
		_fallos += 1
		print("  MAL ", que, ": esperaba ", esperado, " y salió ", obtenido)
