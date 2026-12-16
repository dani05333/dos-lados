extends SceneTree
## Perfiles y guardado en la nube, contra un Supabase de mentira (no toca tus perfiles ni internet).
## 1) python3 tools/nube/supabase_falso.py 8765
## 2) godot --headless --path game --script res://tests/probar_nube.gd -- http://127.0.0.1:8765
## Dice «Nube: todo bien» si todo cuadra.

const CuentaScript = preload("res://scripts/autoload/cuenta.gd")
const BASE := "user://prueba_nube/"

var _fallos: int = 0
var _url: String = ""


func _init() -> void:
	_probar.call_deferred()


func _probar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_url = argumentos[0] if argumentos.size() > 0 else "http://127.0.0.1:8765"
	_probar_retorno()
	await _vaciar_nube()

	_borrar_carpeta(BASE)
	DirAccess.make_dir_recursive_absolute(BASE)
	var juego: Node = root.get_node("Juego")
	# Una partida «de antes de los perfiles», con dos batallas ganadas.
	_escribir(BASE + "partida_vieja.json", {"version": 1, "nombre": "Ana", "vio_bienvenida": true,
			"mejores": {"corredor": {"mando": 1}, "bzura": {"mando": 2}}})

	var cuenta: Node = CuentaScript.new()
	cuenta.base = BASE
	cuenta.ruta_vieja = BASE + "partida_vieja.json"
	cuenta.config = {"supabase_url": _url, "clave_publica": "clave-de-prueba"}
	root.add_child(cuenta)   # _ready no hace nada: Juego ya apunta a otro archivo
	juego.set("ruta_guardado", BASE + "nada.json")
	cuenta.iniciar()

	# 1. La partida vieja pasa al primer perfil.
	_igual(cuenta.perfiles.size(), 1, "hay un perfil al empezar")
	_igual(cuenta.perfil_activo().get("nombre"), "Ana", "el primer perfil toma el nombre de la partida vieja")
	_igual(cuenta.perfil_activo().get("ganadas"), 2, "y sus batallas ganadas")
	_igual(juego.get("nombre"), "Ana", "Juego carga la partida del perfil")
	_igual(cuenta.conectado(), false, "sin sesión todavía")

	# 2. Un perfil nuevo empieza desde cero; el otro no se pierde.
	var id_nuevo: String = await cuenta.crear_perfil("Usuario 1")
	_igual(id_nuevo.begins_with("local-"), true, "sin sesión el perfil nuevo queda en este aparato")
	cuenta.elegir(id_nuevo)
	_igual(juego.get("nombre"), "Usuario 1", "el perfil nuevo trae su nombre")
	_igual((juego.get("mejores") as Dictionary).size(), 0, "y ninguna batalla ganada")
	_igual(juego.get("vio_bienvenida"), false, "y ve la bienvenida otra vez")
	var nombres: Array = cuenta.perfiles.map(func(p: Dictionary) -> String: return p["nombre"])
	_igual(nombres, ["Ana", "Usuario 1"], "los dos perfiles siguen en la lista")
	_igual(await cuenta.crear_perfil("   "), "", "no se crea un perfil sin nombre")

	# 3. Al entrar por primera vez, los perfiles de este aparato suben a la cuenta.
	#    Si la nube rechaza uno, se ve el porqué en vez de decir «Todo guardado».
	cuenta.sesion = {"access_token": "pase-1", "refresh_token": "refresco-bueno",
			"expira": int(Time.get_unix_time_from_system()) + 3600}
	await _fallar(403, {"code": "42501", "message": "new row violates row-level security policy"})
	await cuenta.sincronizar()
	_igual(cuenta.estado, CuentaScript.Estado.ERROR_NUBE, "si la nube rechaza un perfil, queda el error a la vista")
	_igual(str(cuenta.ultimo_error).contains("403") and str(cuenta.ultimo_error).contains("row-level security"), true,
			"con lo que dijo la nube: " + str(cuenta.ultimo_error))
	_igual((await _filas()).size(), 1, "el otro perfil sí subió")
	var id_ana_local := ""
	for p: Dictionary in cuenta.perfiles:
		if not p["nube"]:
			id_ana_local = p["id"]
	# La nube lo guarda pero la respuesta se pierde: el segundo intento no lo duplica.
	await _fallar(502, {"message": "Bad gateway"}, true)
	_igual(await cuenta.subir_a_la_cuenta(id_ana_local), false, "si la respuesta se pierde, avisa que falló")
	_igual(str(cuenta.ultimo_error).contains("502"), true, "y dice por qué")
	_igual(await cuenta.subir_a_la_cuenta(id_ana_local), true, "«Subir a mi cuenta» de nuevo funciona")
	_igual((await _filas()).size(), 2, "sin quedar repetido en la nube")
	_igual(cuenta.estado, CuentaScript.Estado.AL_DIA, "y vuelve a decir que está todo guardado")
	_igual(cuenta.ultimo_error, "", "sin error a la vista")
	# Un perfil nuevo cuya respuesta se perdió: al sincronizar se reconoce, no queda doble.
	await _fallar(502, {"message": "Bad gateway"}, true)
	var id_perdido: String = await cuenta.crear_perfil("Primo")
	_igual(bool(cuenta._buscar(id_perdido).get("nube")), false, "si la nube no contesta, el perfil nuevo queda aquí")
	await cuenta.sincronizar()
	var primos: Array = cuenta.perfiles.filter(func(p: Dictionary) -> bool: return p["nombre"] == "Primo")
	_igual(primos.size(), 1, "al sincronizar no aparece repetido")
	_igual(primos[0]["nube"], true, "y queda como perfil de la cuenta")
	_igual(primos[0]["pendiente"], false, "con lo de este aparato ya subido")
	_igual(await cuenta.borrar_perfil(primos[0]["id"]), true, "(se borra para seguir como antes)")
	_igual(cuenta.perfiles.filter(func(p: Dictionary) -> bool: return p["nube"]).size(), 2, "los dos perfiles quedan en la cuenta")
	var filas: Array = await _filas()
	_igual(filas.size(), 2, "la nube tiene dos perfiles")
	_igual(juego.get("ruta_guardado"), cuenta.ruta_de(cuenta.activo), "Juego guarda en el perfil ya subido")
	_igual(str(cuenta.activo).begins_with("local-"), false, "el perfil activo cambió al id de la nube")

	# 4. Guardar sube la partida sola (un par de segundos después).
	juego.get("mejores")["corredor"] = {"mando": 3}
	juego.call("guardar")
	_igual(cuenta.perfil_activo().get("pendiente"), true, "al guardar queda pendiente de subir")
	await _segundos(CuentaScript.ESPERA_SUBIDA + 1.5)
	_igual(cuenta.perfil_activo().get("pendiente"), false, "y después se sube")
	filas = await _filas()
	var activa: Dictionary = _fila(filas, cuenta.activo)
	_igual((activa.get("partida", {}) as Dictionary).get("mejores", {}).has("corredor"), true, "la nube tiene la batalla ganada")
	_igual(cuenta.perfil_activo().get("ganadas"), 1, "la lista cuenta la batalla ganada")

	# 5. Lo que se jugó en otro aparato llega al sincronizar.
	var id_ana := ""
	for p: Dictionary in cuenta.perfiles:
		if p["nombre"] == "Ana":
			id_ana = p["id"]
	await _editar_en_otro_aparato(id_ana, {"version": 1, "nombre": "Ana", "mejores": {"a": {}, "b": {}, "c": {}}})
	await cuenta.sincronizar()
	_igual(_leer(cuenta.ruta_de(id_ana)).get("mejores", {}).size(), 3, "la partida de otro aparato se baja")

	# 6. Con el pase vencido, se renueva solo y sigue.
	cuenta.sesion["access_token"] = "vencido"
	var id_dani: String = await cuenta.crear_perfil("Dani")
	_igual(str(cuenta.sesion.get("access_token")), "pase-2", "el pase vencido se renueva")
	_igual(bool(cuenta._buscar(id_dani).get("nube")), true, "con sesión, el perfil nuevo se crea en la cuenta")
	_igual((await _filas()).size(), 3, "la nube tiene tres perfiles")

	# 7. Borrar un perfil lo quita también de la nube (no se puede borrar el que estás usando).
	_igual(await cuenta.borrar_perfil(cuenta.activo), false, "no se borra el perfil que estás usando")
	_igual(await cuenta.borrar_perfil(id_dani), true, "se borra otro perfil")
	_igual((await _filas()).size(), 2, "y desaparece de la nube")

	# 8. Sin internet: se guarda aquí y queda pendiente.
	cuenta.config = {"supabase_url": "http://127.0.0.1:9", "clave_publica": "clave-de-prueba"}
	juego.call("guardar")
	await _segundos(CuentaScript.ESPERA_SUBIDA + 1.5)
	_igual(cuenta.perfil_activo().get("pendiente"), true, "sin internet queda pendiente")
	_igual(cuenta.estado, CuentaScript.Estado.SIN_CONEXION, "y avisa que no hay conexión")
	_igual(cuenta.conectado(), true, "sin internet la sesión no se pierde")
	cuenta.config = {"supabase_url": _url, "clave_publica": "clave-de-prueba"}
	await cuenta.sincronizar()
	_igual(cuenta.perfil_activo().get("pendiente"), false, "al volver internet, lo pendiente se sube")

	# 9. Al salir, los perfiles de la cuenta se van de este aparato y se empieza uno nuevo.
	await cuenta.salir()
	_igual(cuenta.conectado(), false, "salir cierra la sesión")
	_igual(cuenta.perfiles.size(), 1, "queda un perfil de este aparato")
	_igual(cuenta.perfil_activo().get("nube"), false, "que no es de la cuenta")
	_igual(cuenta.perfil_activo().get("ganadas"), 0, "y empieza desde cero (no vuelve la partida vieja)")
	_igual(FileAccess.file_exists(BASE + "sesion.json"), false, "la sesión se borra de este aparato")

	# 10. Un pase que ya no sirve cierra la sesión y avisa.
	cuenta.sesion = {"access_token": "vencido", "refresh_token": "otro", "expira": 0}
	await cuenta.sincronizar()
	_igual(cuenta.conectado(), false, "un pase sin arreglo cierra la sesión")
	_igual(cuenta.estado, CuentaScript.Estado.SESION_VENCIDA, "y avisa que hay que entrar de nuevo")

	_borrar_carpeta(BASE)
	print("Nube: %s" % ("todo bien" if _fallos == 0 else "%d fallaron" % _fallos))
	quit(0 if _fallos == 0 else 1)


func _probar_retorno() -> void:
	var d: Dictionary = CuentaScript.leer_retorno("https://x.github.io/dos-lados/#access_token=abc.def&expires_in=3600&refresh_token=r1&token_type=bearer")
	_igual(d.get("access_token"), "abc.def", "lee el pase que deja Google en la dirección")
	_igual(d.get("refresh_token"), "r1", "y el de renovar")
	d = CuentaScript.leer_retorno("https://x.github.io/dos-lados/?error=access_denied&error_description=No+quiso")
	_igual(d.get("error_description"), "No quiso", "lee un error de Google")
	_igual(CuentaScript.leer_retorno("https://x.github.io/dos-lados/").is_empty(), true, "sin nada en la dirección no hay sesión")


## Hace que la próxima escritura en la nube de mentira falle con ese código.
func _fallar(codigo: int, cuerpo: Dictionary, despues: bool = false) -> void:
	var http := HTTPRequest.new()
	root.add_child(http)
	http.request(_url + "/__prueba/fallar", ["Content-Type: application/json"], HTTPClient.METHOD_POST,
			JSON.stringify({"codigo": codigo, "cuerpo": cuerpo, "despues": despues}))
	await http.request_completed
	http.queue_free()


## Deja la nube de mentira sin perfiles, para empezar siempre igual.
func _vaciar_nube() -> void:
	var http := HTTPRequest.new()
	root.add_child(http)
	http.request(_url + "/__prueba/vaciar", [], HTTPClient.METHOD_POST, "")
	await http.request_completed
	http.queue_free()


func _filas() -> Array:
	var http := HTTPRequest.new()
	root.add_child(http)
	http.request(_url + "/__prueba/filas")
	var r: Array = await http.request_completed
	http.queue_free()
	var datos: Variant = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
	return datos if datos is Array else []


func _fila(filas: Array, id: String) -> Dictionary:
	for f: Dictionary in filas:
		if f["id"] == id:
			return f
	return {}


func _editar_en_otro_aparato(id: String, partida: Dictionary) -> void:
	var http := HTTPRequest.new()
	root.add_child(http)
	http.request(_url + "/__prueba/editar", ["Content-Type: application/json"], HTTPClient.METHOD_POST,
			JSON.stringify({"id": id, "partida": partida}))
	await http.request_completed
	http.queue_free()


func _segundos(s: float) -> void:
	await create_timer(s).timeout


func _escribir(ruta: String, datos: Dictionary) -> void:
	var f := FileAccess.open(ruta, FileAccess.WRITE)
	f.store_string(JSON.stringify(datos))
	f.close()


func _leer(ruta: String) -> Dictionary:
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	return datos if datos is Dictionary else {}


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
	if que.is_empty():
		return
	if obtenido == esperado:
		print("  ok  ", que)
	else:
		_fallos += 1
		print("  MAL ", que, ": esperaba ", esperado, " y salió ", obtenido)
