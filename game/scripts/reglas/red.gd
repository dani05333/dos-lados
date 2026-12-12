extends RefCounted
## Reglas de la red clandestina (prototipo «construir y mejorar»). Sin nodos: se prueba sin ventana.

const NIVEL_MAXIMO := 3


## Lo que da una pieza cada vez que se recoge: lo de su ficha por su nivel.
static func produccion(pieza: Dictionary, nivel: int) -> Dictionary:
	var da: Dictionary = {}
	var produce: Dictionary = pieza.get("produce", {})
	for recurso: String in produce:
		da[recurso] = int(produce[recurso]) * nivel
	return da


## Riesgo de una pieza: el de su ficha, más 1 por cada nivel extra.
static func riesgo(pieza: Dictionary, nivel: int) -> int:
	var base := int(pieza.get("riesgo", 0))
	return 0 if base == 0 else base + nivel - 1


## Costo de mejorar al nivel siguiente: el costo de la pieza por el nivel nuevo.
static func costo_mejora(pieza: Dictionary, nivel_actual: int) -> int:
	return maxi(1, int(pieza.get("costo", 1))) * (nivel_actual + 1)


## Probabilidad de que haya un registro en un barrio al cerrar el mes.
## Sube con el riesgo del barrio y con el peligro general. Nunca llega a ser segura.
static func probabilidad_registro(riesgo_barrio: int, peligro: int) -> float:
	if riesgo_barrio <= 0:
		return 0.0
	return clampf(riesgo_barrio * 0.05 + peligro * 0.025, 0.0, 0.9)


## Lo que cambia al cerrar un mes: sueldo y raciones (de los datos),
## el peligro según el riesgo total de la red, y la salud según la comida.
static func cierre_de_mes(recursos: Dictionary, riesgo_total: int, fijo: Dictionary) -> Dictionary:
	var efectos: Dictionary = fijo.duplicate()
	var peligro := roundi(riesgo_total / 3.0) - 2
	if peligro != 0:
		efectos["peligro"] = int(efectos.get("peligro", 0)) + peligro
	var comida_final := int(recursos.get("comida", 0)) + int(efectos.get("comida", 0))
	if comida_final <= 0:
		efectos["salud"] = int(efectos.get("salud", 0)) - 1
	elif comida_final >= 6:
		efectos["salud"] = int(efectos.get("salud", 0)) + 1
	return efectos
