extends RefCounted
## Reglas del Laboratorio: comprar mejoras con puntos de mando y pedir refuerzos con botín.
## Trabaja con el ejército de un país (ver Juego.ejercito) y devuelve uno nuevo; no cambia el original.
## Si la compra no se puede hacer, devuelve {}.

## Lo que cuesta subir una mejora al siguiente nivel (nivel 1 = costo, nivel 2 = el doble...).
static func costo_mejora(mejora: Dictionary, nivel_actual: int) -> int:
	return int(mejora.get("costo", 1)) * (nivel_actual + 1)


static func nivel(ejercito: Dictionary, mejora: Dictionary) -> int:
	return int(ejercito.get("mejoras", {}).get(mejora.get("id", ""), 0))


static func puede_mejorar(ejercito: Dictionary, mejora: Dictionary) -> bool:
	var actual := nivel(ejercito, mejora)
	return actual < int(mejora.get("niveles", 1)) \
		and int(ejercito.get("mando", 0)) >= costo_mejora(mejora, actual)


static func mejorar(ejercito: Dictionary, mejora: Dictionary) -> Dictionary:
	if not puede_mejorar(ejercito, mejora):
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
			var campo: String = m.get("campo", "")
			resultado[campo] = int(resultado.get(campo, 0)) + int(m.get("suma", 0)) * nivel(ejercito, m)
	resultado["vida"] = int(resultado.get("vida", 0)) + nivel_experiencia
	return resultado


## Las mejoras de un país: las que tienen su «pais» (y las generales, sin país).
static func mejoras_de(todas: Array, id_pais: String) -> Array:
	return todas.filter(func(m: Dictionary) -> bool: return m.get("pais", "") in ["", id_pais])


## Una mejora con fecha «desde» ("AAAA-MM-DD") no existe antes de esa fecha.
## Las fechas se comparan como texto: funciona porque van de año a día.
static func disponible(mejora: Dictionary, fecha: String) -> bool:
	var desde: String = mejora.get("desde", "")
	return desde.is_empty() or fecha.is_empty() or desde <= fecha


## La fecha en la que está la guerra para un país: la de su batalla ganada más reciente,
## o, si todavía no ganó ninguna, la de su primera batalla en la campaña.
## «batallas»: lista de {"id", "jugador", "fecha_inicio"} en el orden de la campaña.
static func fecha_del_pais(id_pais: String, batallas: Array, ganadas: Dictionary) -> String:
	var primera := ""
	var ultima_ganada := ""
	for b: Dictionary in batallas:
		if b.get("jugador", "") != id_pais:
			continue
		var fecha: String = b.get("fecha_inicio", "")
		if primera.is_empty():
			primera = fecha
		if ganadas.has(b.get("id", "")) and fecha > ultima_ganada:
			ultima_ganada = fecha
	return ultima_ganada if not ultima_ganada.is_empty() else primera
