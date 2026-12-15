extends RefCounted
## Reglas del Laboratorio: comprar mejoras con puntos de mando y pedir refuerzos con botín.
## Trabaja con el ejército de un país (ver Juego.ejercito) y devuelve uno nuevo; no cambia el original.
## Si la compra no se puede hacer, devuelve {}.

## Lo que cuesta subir una mejora al siguiente nivel (nivel 1 = costo, nivel 2 = el doble...).
static func costo_mejora(mejora: Dictionary, nivel_actual: int) -> int:
	return int(mejora.get("costo", 1)) * (nivel_actual + 1)


static func nivel(ejercito: Dictionary, mejora: Dictionary) -> int:
	return int(ejercito.get("mejoras", {}).get(mejora.get("id", ""), 0))


## Lo que hace una mejora en cada nivel: lista de {"campo", "suma"}. Una mejora puede tener
## una sola («campo» y «suma») o varias en «efectos», también restando (un tanque más blindado
## pero más lento: +1 de defensa y -1 de movimiento).
static func efectos(mejora: Dictionary) -> Array:
	if mejora.has("efectos"):
		return mejora["efectos"]
	if mejora.has("campo"):
		return [{"campo": mejora["campo"], "suma": int(mejora.get("suma", 0))}]
	return []


## Las mejoras que hay que tener antes (al menos en nivel 1): «requiere» es un id o una lista.
static func requisitos(mejora: Dictionary) -> Array:
	var r: Variant = mejora.get("requiere", [])
	return [r] if r is String else r


## Los requisitos que todavía faltan (ids).
static func requisitos_que_faltan(ejercito: Dictionary, mejora: Dictionary) -> Array:
	return requisitos(mejora).filter(func(id: String) -> bool:
		return int(ejercito.get("mejoras", {}).get(id, 0)) < 1)


## Se puede comprar el próximo nivel: existe en la fecha (si se da), tiene sus requisitos,
## no está completa y alcanzan los puntos de mando.
static func puede_mejorar(ejercito: Dictionary, mejora: Dictionary, fecha: String = "") -> bool:
	var actual := nivel(ejercito, mejora)
	return actual < int(mejora.get("niveles", 1)) \
		and disponible(mejora, fecha) \
		and requisitos_que_faltan(ejercito, mejora).is_empty() \
		and int(ejercito.get("mando", 0)) >= costo_mejora(mejora, actual)


static func mejorar(ejercito: Dictionary, mejora: Dictionary, fecha: String = "") -> Dictionary:
	if not puede_mejorar(ejercito, mejora, fecha):
		return {}
	var resultado := ejercito.duplicate(true)
	var actual := nivel(ejercito, mejora)
	resultado["mando"] = int(resultado.get("mando", 0)) - costo_mejora(mejora, actual)
	var mejoras: Dictionary = resultado.get("mejoras", {})
	mejoras[mejora.get("id", "")] = actual + 1
	resultado["mejoras"] = mejoras
	return resultado


## Refuerzos pedidos que esperan la próxima batalla de ese país: tipo -> cantidad.
static func refuerzos_pedidos(ejercito: Dictionary) -> int:
	var total := 0
	for tipo: String in ejercito.get("refuerzos", {}):
		total += int(ejercito["refuerzos"][tipo])
	return total


static func puede_pedir(ejercito: Dictionary, refuerzo: Dictionary, maximo: int) -> bool:
	return refuerzos_pedidos(ejercito) < maximo and int(ejercito.get("botin", 0)) >= int(refuerzo.get("costo", 1))


static func pedir(ejercito: Dictionary, refuerzo: Dictionary, maximo: int) -> Dictionary:
	if not puede_pedir(ejercito, refuerzo, maximo):
		return {}
	var resultado := ejercito.duplicate(true)
	resultado["botin"] = int(resultado.get("botin", 0)) - int(refuerzo.get("costo", 1))
	var refuerzos: Dictionary = resultado.get("refuerzos", {})
	var tipo: String = refuerzo.get("tipo", "")
	refuerzos[tipo] = int(refuerzos.get(tipo, 0)) + 1
	resultado["refuerzos"] = refuerzos
	return resultado


## Los valores de un tipo de unidad con las mejoras y la experiencia del país sumadas.
## La experiencia da +1 de vida por nivel.
static func tipo_mejorado(tipo: Dictionary, ejercito: Dictionary, mejoras: Array, nivel_experiencia: int) -> Dictionary:
	var resultado := tipo.duplicate()
	for m: Dictionary in mejoras:
		if m.get("tipo", "") == tipo.get("id", ""):
			for e: Dictionary in efectos(m):
				var campo: String = e.get("campo", "")
				resultado[campo] = int(resultado.get(campo, 0)) + int(e.get("suma", 0)) * nivel(ejercito, m)
	resultado["vida"] = int(resultado.get("vida", 0)) + nivel_experiencia
	# Lo que una mejora resta nunca deja un valor en cero: una unidad siempre se mueve y pega algo.
	for campo: String in ["ataque", "defensa", "movimiento", "vida"]:
		if resultado.has(campo):
			resultado[campo] = maxi(1, int(resultado[campo]))
	return resultado


## Cuánto investigó un país: niveles comprados de los que ya existen en la fecha,
## cuántas mejoras existen y la próxima que llega (la de «desde» más cercana después de la fecha).
static func progreso(ejercito: Dictionary, lista: Array, fecha: String) -> Dictionary:
	var comprados := 0
	var posibles := 0
	var existen := 0
	var proxima: Dictionary = {}
	for m: Dictionary in lista:
		if disponible(m, fecha):
			existen += 1
			comprados += nivel(ejercito, m)
			posibles += int(m.get("niveles", 1))
		elif proxima.is_empty() or str(m.get("desde", "")) < str(proxima.get("desde", "")):
			proxima = m
	return {"comprados": comprados, "posibles": posibles, "existen": existen,
		"por_llegar": lista.size() - existen, "proxima": proxima}


## Las mejoras de un país: las que tienen su «pais» (y las generales, sin país).
static func mejoras_de(todas: Array, id_pais: String) -> Array:
	return todas.filter(func(m: Dictionary) -> bool: return m.get("pais", "") in ["", id_pais])


## Una mejora con fecha «desde» ("AAAA-MM-DD") no existe antes de esa fecha.
## Las fechas se comparan como texto: funciona porque van de año a día.
static func disponible(mejora: Dictionary, fecha: String) -> bool:
	var desde: String = mejora.get("desde", "")
	return desde.is_empty() or fecha.is_empty() or desde <= fecha


## La fecha en la que está la guerra para un país: la de su próxima batalla sin ganar
## (así puede comprar antes lo que ya existe en esa batalla), o, si ya las ganó todas, la de la última.
## «batallas»: lista de {"id", "jugador", "fecha_inicio"} en el orden de la campaña.
static func fecha_del_pais(id_pais: String, batallas: Array, ganadas: Dictionary) -> String:
	var ultima := ""
	for b: Dictionary in batallas:
		if b.get("jugador", "") != id_pais:
			continue
		ultima = b.get("fecha_inicio", "")
		if not ganadas.has(b.get("id", "")):
			return ultima
	return ultima
