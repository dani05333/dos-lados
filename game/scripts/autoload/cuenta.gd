extends Node
## Perfiles y cuenta (autoload «Cuenta»).
##
## Cada perfil tiene su propia partida: user://perfiles/<id>.json. Juego guarda siempre en el
## archivo del perfil elegido, así que el resto del juego no sabe nada de perfiles.
##
## Sin sesión, los perfiles viven solo en este aparato. Al entrar con Google (Supabase), los
## perfiles de tu cuenta se guardan también en la nube (tabla «perfiles», ver docs/nube.md) y se
## ven desde cualquier aparato. Si no hay internet, se guarda aquí y se sube la próxima vez.
## La dirección del proyecto y la clave pública están en data/nube.json.

## Cambió la sesión, la lista de perfiles o el estado de la nube.
signal cambio
## Llegó de la nube una partida más nueva del perfil que estás usando (se jugó en otro aparato).
signal partida_recargada

const JuegoScript = preload("res://scripts/autoload/juego.gd")
const RUTA_CONFIG := "res://data/nube.json"
const MAX_PERFILES := 8
## Segundos que espera después de guardar antes de subir (si guardas seguido, sube una vez).
const ESPERA_SUBIDA := 2.0

## Qué está pasando con la nube. Los textos para cada uno están en textos_inicio.json.
enum Estado { SOLO_AQUI, CONECTANDO, AL_DIA, SUBIENDO, SIN_CONEXION, SESION_VENCIDA, ERROR_GOOGLE, ERROR_NUBE }

## Carpeta base. Las pruebas la cambian para no tocar tus perfiles de verdad.
var base: String = "user://"
## La partida de antes de los perfiles (se copia al primer perfil).
var ruta_vieja: String = "user://partida.json"
var config: Dictionary = {}
## Lista de perfiles: {"id", "nombre", "nube": bool, "ganadas": int, "pendiente": bool, "actualizado": String}
## Un perfil de este aparato que ya intentó subir guarda también "nube_id": el id con que se sube,
## así un segundo intento no lo duplica en la nube.
var perfiles: Array = []
var activo: String = ""
## {"access_token", "refresh_token", "expira" (unix), "email", "usuario"}
var sesion: Dictionary = {}
var estado: Estado = Estado.SOLO_AQUI
## Qué dijo la nube la última vez que algo falló (se muestra en la hoja de perfiles).
var ultimo_error: String = ""
## Solo para las capturas de prueba: muestra «Entrar con Google» aunque no sea la versión web.
var como_en_la_web: bool = false

## El autoload «Juego» (se busca así para que las pruebas puedan cargar este script solo).
var juego: JuegoScript
var _temporizador: Timer
var _subiendo: bool = false


func _ready() -> void:
	_temporizador = Timer.new()
	_temporizador.one_shot = true
	_temporizador.timeout.connect(_subir_activo)
	add_child(_temporizador)
	if juego == null:
		juego = get_node("/root/Juego") as JuegoScript
	# En las pruebas Juego ya apunta a otro archivo: entonces no se toca nada.
	if juego.ruta_guardado != JuegoScript.RUTA_GUARDADO:
		return
	iniciar()


## Lee perfiles y sesión, pasa la partida vieja al primer perfil y deja elegido el último usado.
func iniciar() -> void:
	if config.is_empty():
		config = _leer_json(RUTA_CONFIG)
	var indice := _leer_json(base + "perfiles.json")
	perfiles = indice.get("perfiles", [])
	activo = str(indice.get("activo", ""))
	sesion = _leer_json(base + "sesion.json")
	if perfiles.is_empty():
		_primer_perfil(not indice.get("migrada", false))
	if _buscar(activo).is_empty():
		activo = str(perfiles[0]["id"])
	if not juego.guardada.is_connected(_al_guardar):
		juego.guardada.connect(_al_guardar)
	_usar(activo)
	_guardar_indice()
	estado = Estado.AL_DIA if conectado() else Estado.SOLO_AQUI
	_al_empezar_en_la_web()


func configurado() -> bool:
	return not str(config.get("supabase_url", "")).is_empty() and not str(config.get("clave_publica", "")).is_empty()


func conectado() -> bool:
	return not str(sesion.get("access_token", "")).is_empty()


## Entrar con Google solo funciona en la versión web (la que se publica en GitHub Pages).
func puede_entrar() -> bool:
	return configurado() and (OS.has_feature("web") or como_en_la_web)


func email() -> String:
	return str(sesion.get("email", ""))


func perfil_activo() -> Dictionary:
	return _buscar(activo)


func ruta_de(id: String) -> String:
	return base + "perfiles/" + id + ".json"


# --- Perfiles ---------------------------------------------------------------

## Crea un perfil nuevo con ese nombre y una partida desde cero. Devuelve su id ("" si no se pudo).
## Con sesión lo crea en tu cuenta; si la nube no responde, lo deja en este aparato.
func crear_perfil(nombre: String) -> String:
	nombre = nombre.strip_edges().left(JuegoScript.LARGO_NOMBRE).strip_edges()
	if nombre.is_empty() or perfiles.size() >= MAX_PERFILES:
		return ""
	var partida := {"version": JuegoScript.VERSION, "nombre": nombre}
	var perfil := {"id": _id_local(), "nombre": nombre, "nube": false, "ganadas": 0, "pendiente": false, "actualizado": ""}
	if conectado():
		var id_nube := nuevo_uuid()
		var r := await _pedir(HTTPClient.METHOD_POST, "/rest/v1/perfiles?select=id,actualizado",
				{"id": id_nube, "nombre": nombre, "partida": partida}, ["Prefer: return=representation"])
		if _fila_de(r).is_empty():
			perfil["nube_id"] = id_nube   # queda aquí; «Subir a mi cuenta» lo intenta de nuevo
			_anotar_error(r)
		else:
			perfil["id"] = str(_fila_de(r)["id"])
			perfil["nube"] = true
			perfil["actualizado"] = str(_fila_de(r).get("actualizado", ""))
			_anotar_bien()
	_escribir_json(ruta_de(perfil["id"]), partida)
	perfiles.append(perfil)
	_guardar_indice()
	cambio.emit()
	return perfil["id"]


## Cambia al perfil «id»: Juego queda con su partida cargada.
func elegir(id: String) -> void:
	if _buscar(id).is_empty():
		return
	activo = id
	_usar(id)
	_guardar_indice()
	cambio.emit()


## Borra un perfil (no el que estás usando). Si está en tu cuenta, también se borra de la nube.
## Devuelve false si no se pudo (por ejemplo, sin internet).
func borrar_perfil(id: String) -> bool:
	var perfil := _buscar(id)
	if perfil.is_empty() or id == activo:
		return false
	if perfil.get("nube", false):
		if not conectado():
			return false
		var r := await _pedir(HTTPClient.METHOD_DELETE, "/rest/v1/perfiles?id=eq." + id.uri_encode())
		if not r["ok"]:
			_anotar_error(r)
			return false
	_borrar_archivo(ruta_de(id))
	perfiles.erase(perfil)
	_guardar_indice()
	cambio.emit()
	return true


## Sube a tu cuenta un perfil que estaba solo en este aparato.
func subir_a_la_cuenta(id: String) -> bool:
	var perfil := _buscar(id)
	if perfil.is_empty() or perfil.get("nube", false) or not conectado():
		return false
	# El id en la nube se elige aquí y se guarda antes de pedir: si la respuesta se pierde pero la
	# nube sí lo guardó, el segundo intento cambia esa misma fila en vez de crear otra.
	if str(perfil.get("nube_id", "")).is_empty():
		perfil["nube_id"] = nuevo_uuid()
		_guardar_indice()
	var r := await _pedir(HTTPClient.METHOD_POST, "/rest/v1/perfiles?on_conflict=id&select=id,actualizado",
			{"id": perfil["nube_id"], "nombre": perfil["nombre"], "partida": _leer_json(ruta_de(id))},
			["Prefer: return=representation,resolution=merge-duplicates"])
	var fila := _fila_de(r)
	if fila.is_empty():
		_anotar_error(r)
		return false
	var nuevo := str(fila["id"])
	_escribir_json(ruta_de(nuevo), _leer_json(ruta_de(id)))
	_borrar_archivo(ruta_de(id))
	perfil["id"] = nuevo
	perfil.erase("nube_id")
	perfil["nube"] = true
	perfil["pendiente"] = false
	perfil["actualizado"] = str(fila.get("actualizado", ""))
	if activo == id:
		activo = nuevo
		juego.ruta_guardado = ruta_de(nuevo)
	_guardar_indice()
	_anotar_bien()
	return true


## El nombre para mostrar de un perfil y cuántas batallas ganó.
static func resumen(partida: Dictionary) -> Dictionary:
	var mejores: Variant = partida.get("mejores", {})
	return {
		"nombre": str(partida.get("nombre", "")),
		"ganadas": (mejores as Dictionary).size() if mejores is Dictionary else 0,
	}


# --- Sesión con Google --------------------------------------------------------

## Va a la página de Google (a través de Supabase). Al volver, el juego se abre de nuevo y
## _al_empezar_en_la_web() lee la sesión que viene en la dirección.
func entrar_con_google() -> void:
	if not puede_entrar():
		return
	estado = Estado.CONECTANDO
	cambio.emit()
	# Da tiempo a que lo último guardado llegue al almacenamiento del navegador.
	await get_tree().create_timer(0.8).timeout
	var volver_a := str(JavaScriptBridge.eval("window.location.origin + window.location.pathname", true))
	var url := _url() + "/auth/v1/authorize?provider=google&redirect_to=" + volver_a.uri_encode()
	JavaScriptBridge.eval("window.location.assign(%s)" % JSON.stringify(url), true)


## Cierra la sesión. Los perfiles de la cuenta se quitan de este aparato (siguen en la nube);
## si alguno no alcanzó a subir, se queda aquí como perfil local para no perder nada.
func salir() -> void:
	if not conectado():
		return
	for perfil: Dictionary in perfiles:
		if perfil.get("nube", false) and perfil.get("pendiente", false):
			await _subir(perfil["id"])
	_pedir(HTTPClient.METHOD_POST, "/auth/v1/logout", {})   # sin esperar: da igual si falla
	for perfil: Dictionary in perfiles.duplicate():
		if not perfil.get("nube", false):
			continue
		if perfil.get("pendiente", false):
			perfil["nube"] = false
			perfil["actualizado"] = ""
		else:
			_borrar_archivo(ruta_de(perfil["id"]))
			perfiles.erase(perfil)
	_cerrar_sesion_local(Estado.SOLO_AQUI)


## Pide a la nube la lista de perfiles de la cuenta y deja este aparato al día.
## La primera vez que entras (cuenta sin perfiles), sube los perfiles de este aparato.
func sincronizar() -> void:
	if not conectado():
		return
	var r := await _pedir(HTTPClient.METHOD_GET, "/rest/v1/perfiles?select=id,nombre,partida,actualizado&order=creado.asc")
	if not r["ok"] or not r["datos"] is Array:
		if conectado():
			_anotar_error(r)
		return
	var filas: Array = r["datos"]
	if filas.is_empty():
		# Si uno no sube, ese error queda a la vista aunque los siguientes sí suban.
		var primer_error := ""
		var estado_error := estado
		for perfil: Dictionary in perfiles.duplicate():
			if not perfil.get("nube", false) and not await subir_a_la_cuenta(perfil["id"]) and primer_error.is_empty():
				primer_error = ultimo_error
				estado_error = estado
		if primer_error.is_empty():
			_anotar_bien()
		else:
			ultimo_error = primer_error
			estado = estado_error
			cambio.emit()
		return
	var en_nube: Dictionary = {}
	var recargar := false
	for fila: Dictionary in filas:
		var id := str(fila["id"])
		en_nube[id] = true
		var perfil := _buscar(id)
		if perfil.is_empty():
			perfil = _adoptar(id)
		if perfil.is_empty():
			perfil = {"id": id, "nube": true, "pendiente": false, "actualizado": ""}
			perfiles.append(perfil)
		if perfil.get("pendiente", false):
			continue   # lo de este aparato es más nuevo: se sube abajo
		if str(fila.get("actualizado", "")) != str(perfil.get("actualizado", "")) or not FileAccess.file_exists(ruta_de(id)):
			var partida: Dictionary = fila.get("partida", {}) if fila.get("partida") is Dictionary else {}
			_escribir_json(ruta_de(id), partida)
			perfil["actualizado"] = str(fila.get("actualizado", ""))
			if id == activo:
				recargar = true
		perfil["nombre"] = str(fila.get("nombre", ""))
		perfil["ganadas"] = resumen(_leer_json(ruta_de(id)))["ganadas"]
	# Los que se borraron desde otro aparato también se van de aquí (menos el que estás usando).
	for perfil: Dictionary in perfiles.duplicate():
		if perfil.get("nube", false) and not en_nube.has(perfil["id"]) and not perfil.get("pendiente", false) and perfil["id"] != activo:
			_borrar_archivo(ruta_de(perfil["id"]))
			perfiles.erase(perfil)
	_guardar_indice()
	estado = Estado.AL_DIA
	ultimo_error = ""
	if recargar:
		_usar(activo)
		partida_recargada.emit()
	for perfil: Dictionary in perfiles:
		if perfil.get("nube", false) and perfil.get("pendiente", false):
			await _subir(perfil["id"])
	cambio.emit()


## Lee la sesión que Supabase deja en la dirección al volver de Google:
## «#access_token=...&refresh_token=...&expires_in=3600» (o «#error=...»).
static func leer_retorno(direccion: String) -> Dictionary:
	var resultado := {}
	var partes := direccion.split("#", false, 1)
	var texto := partes[1] if partes.size() > 1 else ""
	if texto.is_empty():
		partes = direccion.split("?", false, 1)
		texto = partes[1] if partes.size() > 1 else ""
	for par in texto.split("&", false):
		var kv := par.split("=", true, 1)
		if kv.size() == 2:
			resultado[kv[0].uri_decode()] = kv[1].replace("+", " ").uri_decode()
	return resultado


# --- Por dentro -------------------------------------------------------------

func _al_empezar_en_la_web() -> void:
	if not OS.has_feature("web") or not configurado():
		return
	var direccion := str(JavaScriptBridge.eval("window.location.href", true))
	var datos := leer_retorno(direccion)
	if datos.has("access_token") or datos.has("error"):
		# Se quita de la dirección para que no quede a la vista ni se use dos veces.
		JavaScriptBridge.eval("history.replaceState(null, '', window.location.pathname)", true)
	if datos.has("error"):
		estado = Estado.ERROR_GOOGLE
		cambio.emit()
		return
	if datos.has("access_token"):
		sesion = {
			"access_token": str(datos["access_token"]),
			"refresh_token": str(datos.get("refresh_token", "")),
			"expira": int(Time.get_unix_time_from_system()) + int(datos.get("expires_in", 3600)),
		}
		_guardar_sesion()
		var usuario := await _pedir(HTTPClient.METHOD_GET, "/auth/v1/user")
		if usuario["ok"] and usuario["datos"] is Dictionary:
			sesion["email"] = str(usuario["datos"].get("email", ""))
			sesion["usuario"] = str(usuario["datos"].get("id", ""))
			_guardar_sesion()
	if conectado():
		await sincronizar()


func _al_guardar() -> void:
	var perfil := _buscar(activo)
	if perfil.is_empty() or juego.ruta_guardado != ruta_de(activo):
		return
	if not juego.nombre.is_empty():
		perfil["nombre"] = juego.nombre
	perfil["ganadas"] = juego.mejores.size()
	if perfil.get("nube", false) and conectado():
		perfil["pendiente"] = true
		_temporizador.start(ESPERA_SUBIDA)
	_guardar_indice()


func _subir_activo() -> void:
	if _subiendo:
		_temporizador.start(ESPERA_SUBIDA)
		return
	await _subir(activo)


## Manda a la nube la partida guardada en este aparato de un perfil de la cuenta.
func _subir(id: String) -> bool:
	var perfil := _buscar(id)
	if perfil.is_empty() or not perfil.get("nube", false) or not conectado():
		return false
	_subiendo = true
	estado = Estado.SUBIENDO
	cambio.emit()
	var r := await _pedir(HTTPClient.METHOD_PATCH, "/rest/v1/perfiles?id=eq." + id.uri_encode() + "&select=id,actualizado",
			{"nombre": perfil["nombre"], "partida": _leer_json(ruta_de(id))}, ["Prefer: return=representation"])
	_subiendo = false
	if not r["ok"] or not r["datos"] is Array:
		if conectado():
			_anotar_error(r)
		else:
			cambio.emit()
		return false
	if r["datos"] is Array and (r["datos"] as Array).is_empty():
		# Ya no está en la nube (se borró desde otro aparato): queda como perfil de este aparato.
		perfil["nube"] = false
		perfil["actualizado"] = ""
	elif r["datos"] is Array:
		perfil["actualizado"] = str(r["datos"][0].get("actualizado", ""))
	perfil["pendiente"] = false
	_guardar_indice()
	_anotar_bien()
	return true


## Pide algo a Supabase. Devuelve {"ok", "codigo", "datos"}.
## Si la sesión venció, la renueva una vez y vuelve a intentar.
func _pedir(metodo: int, camino: String, cuerpo: Variant = null, extra: Array = [], reintento: bool = false) -> Dictionary:
	if not configurado():
		return {"ok": false, "codigo": 0, "datos": null, "resultado": -1}
	if conectado() and not reintento and int(sesion.get("expira", 0)) - 60 < int(Time.get_unix_time_from_system()) \
			and not camino.begins_with("/auth/v1/token"):
		await _renovar()
	var cabeceras := PackedStringArray(["apikey: " + str(config["clave_publica"]), "Content-Type: application/json"])
	if conectado():
		cabeceras.append("Authorization: Bearer " + str(sesion["access_token"]))
	for c: String in extra:
		cabeceras.append(c)
	var http := HTTPRequest.new()
	http.timeout = 15.0
	# En la web el navegador ya descomprime la respuesta: si Godot también lo intenta, la rompe.
	http.accept_gzip = false
	add_child(http)
	var texto := "" if cuerpo == null else JSON.stringify(cuerpo)
	var pedido := http.request(_url() + camino, cabeceras, metodo, texto)
	if pedido != OK:
		http.queue_free()
		return {"ok": false, "codigo": 0, "datos": null, "resultado": -pedido}
	var respuesta: Array = await http.request_completed
	http.queue_free()
	var codigo: int = respuesta[1]
	var cuerpo_respuesta: PackedByteArray = respuesta[3]
	var datos: Variant = null
	if not cuerpo_respuesta.is_empty():
		datos = JSON.parse_string(cuerpo_respuesta.get_string_from_utf8())
	if codigo == 401 and conectado() and not reintento and not camino.begins_with("/auth/v1/"):
		if await _renovar():
			return await _pedir(metodo, camino, cuerpo, extra, true)
	return {"ok": respuesta[0] == HTTPRequest.RESULT_SUCCESS and codigo >= 200 and codigo < 300,
			"codigo": codigo, "datos": datos, "resultado": respuesta[0]}


## La primera fila que devolvió la nube al crear o cambiar algo ({} si no vino ninguna).
static func _fila_de(r: Dictionary) -> Dictionary:
	if not r.get("ok", false) or not r.get("datos") is Array or (r["datos"] as Array).is_empty():
		return {}
	return r["datos"][0] if r["datos"][0] is Dictionary else {}


## Explica en una línea por qué falló un pedido a la nube, con lo que dijo Supabase.
static func detalle_de(r: Dictionary) -> String:
	var codigo := int(r.get("codigo", 0))
	if codigo == 0:
		return "No hubo respuesta de la nube (error %d)." % int(r.get("resultado", -1))
	var datos: Variant = r.get("datos")
	var mensaje := ""
	if datos is Dictionary:
		for clave in ["message", "msg", "error_description", "error"]:
			if not str(datos.get(clave, "")).is_empty():
				mensaje = str(datos[clave])
				break
		if not str(datos.get("code", "")).is_empty():
			mensaje = "%s (%s)" % [mensaje, datos["code"]]
	if mensaje.is_empty():
		mensaje = "respuesta inesperada" if r.get("ok", false) else "sin más detalle"
	return "La nube respondió %d: %s" % [codigo, mensaje.left(160)]


func _anotar_error(r: Dictionary) -> void:
	ultimo_error = detalle_de(r)
	push_warning("Cuenta: " + ultimo_error)
	if conectado():
		estado = Estado.SIN_CONEXION if int(r.get("codigo", 0)) == 0 else Estado.ERROR_NUBE
	cambio.emit()


func _anotar_bien() -> void:
	ultimo_error = ""
	if conectado():
		estado = Estado.AL_DIA
	cambio.emit()


## Un id nuevo para una fila de la nube (uuid versión 4).
static func nuevo_uuid() -> String:
	var b := Crypto.new().generate_random_bytes(16)
	b[6] = (b[6] & 0x0f) | 0x40
	b[8] = (b[8] & 0x3f) | 0x80
	var h := b.hex_encode()
	return "%s-%s-%s-%s-%s" % [h.substr(0, 8), h.substr(8, 4), h.substr(12, 4), h.substr(16, 4), h.substr(20, 12)]


## Pide un pase nuevo con el refresh_token. Si Supabase lo rechaza, la sesión se cierra aquí.
func _renovar() -> bool:
	var refresco := str(sesion.get("refresh_token", ""))
	if refresco.is_empty():
		_cerrar_sesion_local(Estado.SESION_VENCIDA)
		return false
	var http := HTTPRequest.new()
	http.timeout = 15.0
	# En la web el navegador ya descomprime la respuesta: si Godot también lo intenta, la rompe.
	http.accept_gzip = false
	add_child(http)
	var cabeceras := PackedStringArray(["apikey: " + str(config["clave_publica"]), "Content-Type: application/json"])
	http.request(_url() + "/auth/v1/token?grant_type=refresh_token", cabeceras, HTTPClient.METHOD_POST,
			JSON.stringify({"refresh_token": refresco}))
	var respuesta: Array = await http.request_completed
	http.queue_free()
	var codigo: int = respuesta[1]
	if respuesta[0] != HTTPRequest.RESULT_SUCCESS or codigo == 0 or codigo >= 500:
		return false   # sin internet: la sesión sigue, se intenta después
	var datos: Variant = JSON.parse_string((respuesta[3] as PackedByteArray).get_string_from_utf8())
	if codigo != 200 or not datos is Dictionary or not (datos as Dictionary).has("access_token"):
		_cerrar_sesion_local(Estado.SESION_VENCIDA)
		return false
	sesion["access_token"] = str(datos["access_token"])
	sesion["refresh_token"] = str(datos.get("refresh_token", refresco))
	sesion["expira"] = int(Time.get_unix_time_from_system()) + int(datos.get("expires_in", 3600))
	_guardar_sesion()
	return true


## Olvida la sesión en este aparato. Si el perfil activo era de la cuenta y ya no está, elige otro.
func _cerrar_sesion_local(nuevo_estado: Estado) -> void:
	sesion = {}
	_borrar_archivo(base + "sesion.json")
	if nuevo_estado == Estado.SOLO_AQUI:
		if perfiles.is_empty():
			_primer_perfil(false)
		if _buscar(activo).is_empty():
			activo = str(perfiles[0]["id"])
			_usar(activo)
			partida_recargada.emit()
	_guardar_indice()
	estado = nuevo_estado
	cambio.emit()


## El primer perfil: con la partida que había antes de los perfiles, si había una
## (solo la primera vez; después empieza desde cero).
func _primer_perfil(con_partida_vieja: bool) -> void:
	var partida := _leer_json(ruta_vieja) if con_partida_vieja else {}
	var nombre := str(partida.get("nombre", ""))
	var id := _id_local()
	_escribir_json(ruta_de(id), partida if not partida.is_empty() else {"version": JuegoScript.VERSION})
	perfiles.append({"id": id, "nombre": nombre if not nombre.is_empty() else "Partida 1", "nube": false,
			"ganadas": resumen(partida)["ganadas"], "pendiente": false, "actualizado": ""})
	activo = id


func _usar(id: String) -> void:
	juego.ruta_guardado = ruta_de(id)
	juego.reiniciar()
	juego.cargar()


## Un perfil de este aparato que sí llegó a la nube aunque la respuesta se perdió: pasa a ser
## ese perfil de la cuenta, y lo de este aparato se vuelve a subir. {} si no hay ninguno.
func _adoptar(id_nube: String) -> Dictionary:
	for perfil: Dictionary in perfiles:
		if perfil.get("nube", false) or str(perfil.get("nube_id", "")) != id_nube:
			continue
		var viejo := str(perfil["id"])
		_escribir_json(ruta_de(id_nube), _leer_json(ruta_de(viejo)))
		_borrar_archivo(ruta_de(viejo))
		perfil["id"] = id_nube
		perfil.erase("nube_id")
		perfil["nube"] = true
		perfil["pendiente"] = true
		if activo == viejo:
			activo = id_nube
			juego.ruta_guardado = ruta_de(id_nube)
		return perfil
	return {}


func _buscar(id: String) -> Dictionary:
	for perfil: Dictionary in perfiles:
		if str(perfil.get("id", "")) == id:
			return perfil
	return {}


func _id_local() -> String:
	return "local-%d-%d" % [int(Time.get_unix_time_from_system()), randi() % 100000]


func _url() -> String:
	return str(config.get("supabase_url", "")).trim_suffix("/")


func _guardar_indice() -> void:
	_escribir_json(base + "perfiles.json", {"version": 1, "migrada": true, "activo": activo, "perfiles": perfiles})


func _guardar_sesion() -> void:
	_escribir_json(base + "sesion.json", sesion)


func _leer_json(ruta: String) -> Dictionary:
	if not FileAccess.file_exists(ruta):
		return {}
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	return datos if datos is Dictionary else {}


func _escribir_json(ruta: String, datos: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(ruta.get_base_dir())
	var archivo := FileAccess.open(ruta, FileAccess.WRITE)
	if archivo == null:
		push_error("No se pudo escribir %s" % ruta)
		return
	archivo.store_string(JSON.stringify(datos, "\t"))
	archivo.close()


func _borrar_archivo(ruta: String) -> void:
	if FileAccess.file_exists(ruta):
		DirAccess.remove_absolute(ruta)
