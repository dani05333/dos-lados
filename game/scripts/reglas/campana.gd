extends RefCounted
## Reglas de la campaña: las batallas se juegan en orden.
## - «ganada»: ya la ganaste (puedes volver a jugarla).
## - «actual»: la primera que todavía no ganaste. Es la que toca.
## - «bloqueada»: viene después; se abre al ganar la anterior.

const GANADA := "ganada"
const ACTUAL := "actual"
const BLOQUEADA := "bloqueada"


## «ids»: las batallas en el orden de la campaña. «ganadas»: id → lo que sea (solo importa que esté).
## Devuelve id → estado.
static func estados(ids: Array, ganadas: Dictionary) -> Dictionary:
	var resultado := {}
	var hay_actual := false
	for id: String in ids:
		if ganadas.has(id):
			resultado[id] = GANADA
		elif not hay_actual:
			resultado[id] = ACTUAL
			hay_actual = true
		else:
			resultado[id] = BLOQUEADA
	return resultado


## La batalla que toca jugar; si ya ganaste todas, la última.
static func la_que_toca(ids: Array, ganadas: Dictionary) -> String:
	var lista := estados(ids, ganadas)
	for id: String in ids:
		if lista[id] == ACTUAL:
			return id
	return ids[-1] if not ids.is_empty() else ""


## La batalla que hay que ganar para abrir «id» (la anterior en la campaña), o "".
static func anterior(ids: Array, id: String) -> String:
	var i := ids.find(id)
	return ids[i - 1] if i > 0 else ""
