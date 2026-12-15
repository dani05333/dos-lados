extends RefCounted
## El libro de la guerra (data/libro.json): qué ciudades y personas ya se pueden leer.
## Cada entrada se suma cuando ganas su batalla; lo que falta no se muestra (no es spoiler).

const ROLES := ["militar", "civil"]
const CAMPOS_CIUDAD := ["id", "batalla", "nombre", "pais", "historia", "poblacion", "idioma", "oficios"]
const CAMPOS_PERSONA := ["id", "batalla", "nombre", "pais", "rol", "cargo", "texto"]


## Las entradas («ciudades» o «personas») de batallas ganadas, en el orden de la campaña.
static func desbloqueadas(entradas: Array, orden_campana: Array, ganadas: Dictionary) -> Array:
	var lista: Array = []
	for id: String in orden_campana:
		if not ganadas.has(id):
			continue
		for e: Variant in entradas:
			if e is Dictionary and str((e as Dictionary).get("batalla", "")) == id:
				lista.append(e)
	return lista


## Cuántas entradas quedan por descubrir (de batallas de la campaña todavía sin ganar).
static func faltan(entradas: Array, orden_campana: Array, ganadas: Dictionary) -> int:
	var n := 0
	for e: Variant in entradas:
		if not e is Dictionary:
			continue
		var batalla := str((e as Dictionary).get("batalla", ""))
		if batalla in orden_campana and not ganadas.has(batalla):
			n += 1
	return n


## Lo que está mal en data/libro.json.
static func problemas(datos: Dictionary, batallas: Array, paises_conocidos: Dictionary) -> Array[String]:
	var lista: Array[String] = []
	var vistos: Dictionary = {}
	for seccion: String in ["ciudades", "personas"]:
		var entradas: Variant = datos.get(seccion)
		if not entradas is Array:
			lista.append("libro.json: falta «%s» (una lista)" % seccion)
			continue
		var campos: Array = CAMPOS_CIUDAD if seccion == "ciudades" else CAMPOS_PERSONA
		for i in (entradas as Array).size():
			var e: Variant = entradas[i]
			if not e is Dictionary:
				lista.append("libro.json: %s %d no es un objeto" % [seccion, i + 1])
				continue
			var id := str(e.get("id", ""))
			var nombre := "«%s»" % id if not id.is_empty() else "%s %d" % [seccion, i + 1]
			for campo: String in campos:
				if str(e.get(campo, "")).strip_edges().is_empty():
					lista.append("libro.json: a %s le falta «%s»" % [nombre, campo])
			if not id.is_empty():
				if vistos.has(id):
					lista.append("libro.json: id repetido %s" % nombre)
				vistos[id] = true
			if not str(e.get("batalla", "")) in batallas:
				lista.append("libro.json: %s es de una batalla que no existe: %s" % [nombre, e.get("batalla", "")])
			if not paises_conocidos.has(str(e.get("pais", ""))):
				lista.append("libro.json: país desconocido en %s: %s" % [nombre, e.get("pais", "")])
			if seccion == "personas" and not str(e.get("rol", "")) in ROLES:
				lista.append("libro.json: «rol» de %s debe ser %s" % [nombre, " o ".join(ROLES)])
			if not e.get("fuentes") is Array or (e.get("fuentes") as Array).is_empty():
				lista.append("libro.json: a %s le falta «fuentes»" % nombre)
			if e.has("fecha") and not _es_fecha(str(e.get("fecha", ""))):
				lista.append("libro.json: «fecha» de %s debe ser AAAA-MM-DD: %s" % [nombre, e.get("fecha", "")])
			if e.has("retrato"):
				var retrato: Variant = e.get("retrato")
				if not retrato is Dictionary or str(retrato.get("archivo", "")).is_empty() or str(retrato.get("fuente", "")).is_empty() or str(retrato.get("licencia", "")).is_empty() or str(retrato.get("autor", "")).is_empty():
					lista.append("libro.json: el «retrato» de %s necesita archivo, fuente, autor y licencia" % nombre)
				elif not ResourceLoader.exists("res://assets/retratos/%s" % retrato.get("archivo", "")):
					lista.append("libro.json: no existe el retrato de %s: %s" % [nombre, retrato.get("archivo", "")])
			if not e.has("verificado"):
				lista.append("libro.json: a %s le falta «verificado»" % nombre)
	return lista


static func _es_fecha(texto: String) -> bool:
	var partes := texto.split("-")
	return partes.size() == 3 and partes[0].length() == 4 and partes[1].length() == 2 and partes[2].length() == 2 \
		and partes[0].is_valid_int() and partes[1].is_valid_int() and partes[2].is_valid_int()
