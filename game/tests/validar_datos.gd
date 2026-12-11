extends SceneTree
## Revisa que los JSON de res://data/ sigan el formato de docs/datos.md. Correr con:
## godot --headless --path game --script res://tests/validar_datos.gd

const TIPOS: Array[String] = ["escena", "repartir", "tanque", "enigma", "batalla", "fin"]

var errores: Array[String] = []


func _init() -> void:
	var paises: Variant = _leer("res://data/paises.json")
	if paises is Dictionary:
		for pais: Dictionary in paises.get("paises", []):
			for campo in ["id", "nombre", "lema", "colores"]:
				if not pais.has(campo):
					errores.append("paises.json: falta «%s» en %s" % [campo, pais])
			var ruta := "res://data/%s/prologo.json" % pais.get("id", "")
			if FileAccess.file_exists(ruta):
				_validar_prologo(ruta)

	if errores.is_empty():
		print("Datos: todo bien")
	else:
		for e in errores:
			print("  ", e)
		print("Datos: %d problemas" % errores.size())
	quit(0 if errores.is_empty() else 1)


func _leer(ruta: String) -> Variant:
	var texto := FileAccess.get_file_as_string(ruta)
	if texto.is_empty():
		errores.append("No se pudo leer %s" % ruta)
		return null
	var datos: Variant = JSON.parse_string(texto)
	if datos == null:
		errores.append("JSON inválido en %s" % ruta)
	return datos


func _validar_prologo(ruta: String) -> void:
	var datos: Variant = _leer(ruta)
	if not datos is Dictionary:
		return
	var vistos: Dictionary = {}
	for paso: Dictionary in datos.get("pasos", []):
		var id: String = paso.get("id", "")
		if id.is_empty():
			errores.append("%s: un paso no tiene id" % ruta)
		elif vistos.has(id):
			errores.append("%s: id repetido «%s»" % [ruta, id])
		vistos[id] = true
		if not paso.get("tipo", "") in TIPOS:
			errores.append("%s: tipo desconocido en «%s»" % [ruta, id])
		if paso.get("tipo", "") == "escena":
			for campo in ["lugar", "titulo", "parrafos"]:
				if not paso.has(campo):
					errores.append("%s: falta «%s» en «%s»" % [ruta, campo, id])
		if paso.get("tipo", "") == "repartir":
			if not paso.get("puntos") is float:
				errores.append("%s: falta «puntos» en «%s»" % [ruta, id])
			var opciones: Array = paso.get("opciones", [])
			if opciones.is_empty():
				errores.append("%s: «%s» no tiene opciones" % [ruta, id])
			for opcion: Dictionary in opciones:
				for campo in ["texto", "costo", "maximo"]:
					if not opcion.has(campo):
						errores.append("%s: falta «%s» en una opción de «%s»" % [ruta, campo, id])
		if paso.get("tipo", "") == "batalla":
			var rondas: Array = paso.get("rondas", [])
			if rondas.is_empty():
				errores.append("%s: «%s» no tiene rondas" % [ruta, id])
			for ronda: Dictionary in rondas:
				if not ronda.has("texto") or ronda.get("opciones", []).size() < 2:
					errores.append("%s: una ronda de «%s» necesita texto y al menos 2 opciones" % [ruta, id])
		if not paso.has("verificado"):
			errores.append("%s: falta «verificado» en «%s»" % [ruta, id])
