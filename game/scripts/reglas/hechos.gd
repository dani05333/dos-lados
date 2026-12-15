extends RefCounted
## Los hechos de la guerra que se cuentan en el mapa de inicio (data/hechos.json): cada uno
## aparece cuando la campaña llega a su fecha, nunca antes, y una sola vez.

const TIPOS := ["capitulacion", "hecho"]


## Los hechos con fecha después de «desde» y hasta «hasta» (incluida), en orden de fecha.
## «desde» vacío: desde el principio.
static func nuevos(hechos: Array, desde: String, hasta: String) -> Array:
	var lista: Array = []
	for h: Variant in hechos:
		if not h is Dictionary:
			continue
		var fecha := str((h as Dictionary).get("fecha", ""))
		if fecha > desde and fecha <= hasta:
			lista.append(h)
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("fecha", "")) < str(b.get("fecha", "")))
	return lista


## Lo que está mal en data/hechos.json. «fecha_valida»: Callable(fecha) -> bool.
static func problemas(datos: Dictionary, paises_conocidos: Dictionary, fecha_valida: Callable) -> Array[String]:
	var lista: Array[String] = []
	var hechos: Variant = datos.get("hechos")
	if not hechos is Array:
		lista.append("hechos.json: falta «hechos» (una lista)")
		return lista
	var vistos: Dictionary = {}
	var anterior := ""
	for i in (hechos as Array).size():
		var h: Variant = hechos[i]
		if not h is Dictionary:
			lista.append("hechos.json: el hecho %d no es un objeto" % (i + 1))
			continue
		var id := str(h.get("id", ""))
		var nombre := "«%s»" % id if not id.is_empty() else "el hecho %d" % (i + 1)
		if id.is_empty():
			lista.append("hechos.json: %s no tiene id" % nombre)
		elif vistos.has(id):
			lista.append("hechos.json: id repetido %s" % nombre)
		vistos[id] = true
		var fecha := str(h.get("fecha", ""))
		if not fecha_valida.call(fecha):
			lista.append("hechos.json: %s tiene una fecha que no es AAAA-MM-DD: «%s»" % [nombre, fecha])
		elif fecha < anterior:
			lista.append("hechos.json: %s está fuera de orden (va antes que el anterior)" % nombre)
		else:
			anterior = fecha
		if not paises_conocidos.has(str(h.get("pais", ""))):
			lista.append("hechos.json: país desconocido en %s: %s" % [nombre, h.get("pais", "")])
		if not str(h.get("tipo", "")) in TIPOS:
			lista.append("hechos.json: «tipo» de %s debe ser %s" % [nombre, " o ".join(TIPOS)])
		if not h.get("texto") is String or str(h.get("texto")).strip_edges().is_empty():
			lista.append("hechos.json: a %s le falta «texto»" % nombre)
		if not h.get("fuentes") is Array or (h.get("fuentes") as Array).is_empty():
			lista.append("hechos.json: a %s le falta «fuentes»" % nombre)
		if not h.has("verificado"):
			lista.append("hechos.json: a %s le falta «verificado»" % nombre)
	return lista
