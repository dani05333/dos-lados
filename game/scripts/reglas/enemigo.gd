extends RefCounted
## Cómo decide el enemigo (una inteligencia simple, a propósito).
## - Si tiene a alguien a su alcance, ataca al que tenga menos vida.
## - Si no, y hay alguien cerca, se acerca, prefiriendo terreno que proteja.
## - Si todos están lejos, se queda defendiendo su posición.

const Hex = preload("res://scripts/reglas/hex.gd")

## Más lejos que esto, el enemigo no sale a buscar a nadie.
const DISTANCIA_DE_ALERTA := 6


## «candidatos» es una lista de {"casilla": Vector2i, "vida": int}.
## Devuelve la posición en la lista del elegido, o -1 si nadie está a su alcance.
static func elegir_objetivo(desde: Vector2i, alcance: int, candidatos: Array) -> int:
	var elegido := -1
	for i in candidatos.size():
		var c: Dictionary = candidatos[i]
		var d := Hex.distancia(desde, c["casilla"])
		if d == 0 or d > alcance:
			continue
		if elegido == -1 or c["vida"] < candidatos[elegido]["vida"]:
			elegido = i
	return elegido


## La casilla más cercana a alguno de los «objetivos», entre las alcanzables.
## A igual distancia, la que tenga más defensa. Devuelve «desde» si conviene quedarse.
## «defensas» es casilla -> defensa del terreno.
static func mejor_destino(desde: Vector2i, alcanzables: Array, objetivos: Array,
		alcance: int, defensas: Dictionary) -> Vector2i:
	var cerca := DISTANCIA_DE_ALERTA + 1
	for o: Vector2i in objetivos:
		cerca = mini(cerca, Hex.distancia(desde, o))
	if cerca > DISTANCIA_DE_ALERTA:
		return desde
	var mejor := desde
	var mejor_puntaje := -INF
	for c: Vector2i in alcanzables:
		var distancia := 99
		for o: Vector2i in objetivos:
			distancia = mini(distancia, Hex.distancia(c, o))
		if distancia == 0:
			continue
		# Llegar a distancia de ataque es lo mejor; después, acercarse; después, protegerse.
		var puntaje: float = -float(maxi(0, distancia - alcance)) * 10.0 + float(defensas.get(c, 0))
		if puntaje > mejor_puntaje:
			mejor_puntaje = puntaje
			mejor = c
	return mejor


## En las batallas de «resistir» el enemigo ataca: va a tomar la «meta» (la casilla que defiendes)
## y no le importa la distancia. Si puede entrar a la meta (libre), entra. Si no, se acerca a ella,
## y entre casillas igual de cerca prefiere las que le dejan atacar a una unidad tuya, y después
## las que protegen. Devuelve «desde» si conviene quedarse.
static func destino_para_tomar(desde: Vector2i, alcanzables: Array, meta: Vector2i, objetivos: Array,
		alcance: int, defensas: Dictionary) -> Vector2i:
	if meta in alcanzables:
		return meta
	var mejor := desde
	var mejor_puntaje := _puntaje_para_tomar(desde, meta, objetivos, alcance, defensas)
	for c: Vector2i in alcanzables:
		var puntaje := _puntaje_para_tomar(c, meta, objetivos, alcance, defensas)
		if puntaje > mejor_puntaje:
			mejor_puntaje = puntaje
			mejor = c
	return mejor


static func _puntaje_para_tomar(c: Vector2i, meta: Vector2i, objetivos: Array, alcance: int,
		defensas: Dictionary) -> float:
	var puntaje := -float(Hex.distancia(c, meta)) * 10.0 + float(defensas.get(c, 0))
	for o: Vector2i in objetivos:
		if Hex.distancia(c, o) <= alcance:
			puntaje += 5.0
			break
	return puntaje
