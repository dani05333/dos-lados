extends RefCounted
## Lo que gana un país al vencer una batalla. Se guarda por país (ver Juego.ejercitos).
## - Puntos de mando: por ganar bien. 3 por ganar, +1 por cada turno que sobró, +2 si no perdiste unidades.
##   Se gastan en mejoras.
## - Botín de guerra: material capturado. 1 por cada unidad enemiga destruida. Se gasta en refuerzos.
## - Experiencia: por tipo de unidad. +1 por cada enemigo que destruye ese tipo y +1 por cada
##   unidad de ese tipo que sobrevive. Cada 5 puntos sube un nivel (máximo 3). No se gasta.

# La división entera de nivel_de_experiencia es a propósito.
@warning_ignore_start("integer_division")

const EXPERIENCIA_POR_NIVEL := 5
const NIVEL_MAXIMO := 3


## «destruidas_por_tipo» y «vivas_por_tipo»: tipo de unidad -> cantidad (solo las del jugador).
static func calcular(turnos_sobrantes: int, perdidas: int,
		destruidas_por_tipo: Dictionary, vivas_por_tipo: Dictionary) -> Dictionary:
	var experiencia: Dictionary = {}
	var destruidas := 0
	for tipo: String in destruidas_por_tipo:
		experiencia[tipo] = experiencia.get(tipo, 0) + int(destruidas_por_tipo[tipo])
		destruidas += int(destruidas_por_tipo[tipo])
	for tipo: String in vivas_por_tipo:
		experiencia[tipo] = experiencia.get(tipo, 0) + int(vivas_por_tipo[tipo])
	return {
		"mando": 3 + maxi(0, turnos_sobrantes) + (2 if perdidas == 0 else 0),
		"botin": destruidas,
		"experiencia": experiencia,
	}


## Suma lo ganado al ejército guardado de un país. No cambia los diccionarios que recibe.
static func sumar(ejercito: Dictionary, ganado: Dictionary) -> Dictionary:
	var resultado := ejercito.duplicate(true)
	resultado["mando"] = int(resultado.get("mando", 0)) + int(ganado.get("mando", 0))
	resultado["botin"] = int(resultado.get("botin", 0)) + int(ganado.get("botin", 0))
	var experiencia: Dictionary = resultado.get("experiencia", {})
	var nueva: Dictionary = ganado.get("experiencia", {})
	for tipo: String in nueva:
		experiencia[tipo] = int(experiencia.get(tipo, 0)) + int(nueva[tipo])
	resultado["experiencia"] = experiencia
	return resultado


static func nivel_de_experiencia(puntos: int) -> int:
	return mini(NIVEL_MAXIMO, puntos / EXPERIENCIA_POR_NIVEL)


## Para repetir batallas sin abusar: solo se gana lo que supera el mejor resultado anterior
## en esa batalla (campo por campo, y por tipo en la experiencia).
static func lo_que_mejora(mejor: Dictionary, nuevo: Dictionary) -> Dictionary:
	var experiencia: Dictionary = {}
	var mejor_exp: Dictionary = mejor.get("experiencia", {})
	var nueva_exp: Dictionary = nuevo.get("experiencia", {})
	for tipo: String in nueva_exp:
		var extra := int(nueva_exp[tipo]) - int(mejor_exp.get(tipo, 0))
		if extra > 0:
			experiencia[tipo] = extra
	return {
		"mando": maxi(0, int(nuevo.get("mando", 0)) - int(mejor.get("mando", 0))),
		"botin": maxi(0, int(nuevo.get("botin", 0)) - int(mejor.get("botin", 0))),
		"experiencia": experiencia,
	}


## El nuevo mejor resultado de una batalla: lo más alto de cada campo.
static func el_mejor(mejor: Dictionary, nuevo: Dictionary) -> Dictionary:
	var experiencia: Dictionary = mejor.get("experiencia", {}).duplicate()
	var nueva_exp: Dictionary = nuevo.get("experiencia", {})
	for tipo: String in nueva_exp:
		experiencia[tipo] = maxi(int(experiencia.get(tipo, 0)), int(nueva_exp[tipo]))
	return {
		"mando": maxi(int(mejor.get("mando", 0)), int(nuevo.get("mando", 0))),
		"botin": maxi(int(mejor.get("botin", 0)), int(nuevo.get("botin", 0))),
		"experiencia": experiencia,
	}


static func esta_vacia(recompensa: Dictionary) -> bool:
	return int(recompensa.get("mando", 0)) == 0 and int(recompensa.get("botin", 0)) == 0 \
		and recompensa.get("experiencia", {}).is_empty()
