extends RefCounted
## Hasta dónde puede llegar una unidad y por qué camino.
## Reglas:
## - Cada casilla cuesta lo que diga su terreno (llano 1, bosque 2...). Costo 0 = no se puede entrar.
## - No se puede pasar por casillas con enemigos.
## - Al entrar a una casilla junto a un enemigo, la unidad se detiene («zona de control»).

const Hex = preload("res://scripts/reglas/hex.gd")


## Devuelve un diccionario casilla -> {"costo": int, "desde": Vector2i}.
## Incluye la casilla de origen (costo 0). «costos» trae el costo de cada casilla del mapa.
## «bloqueadas» y «zona» son diccionarios casilla -> true.
static func alcanzables(origen: Vector2i, puntos: int, costos: Dictionary,
		bloqueadas: Dictionary, zona: Dictionary) -> Dictionary:
	var resultado: Dictionary = {origen: {"costo": 0, "desde": origen}}
	var pendientes: Array[Vector2i] = [origen]
	while not pendientes.is_empty():
		# Sigue siempre por la casilla más barata (algoritmo de Dijkstra).
		var mejor := 0
		for i in pendientes.size():
			if resultado[pendientes[i]]["costo"] < resultado[pendientes[mejor]]["costo"]:
				mejor = i
		var actual: Vector2i = pendientes.pop_at(mejor)
		if actual != origen and zona.has(actual):
			continue  # se detiene junto al enemigo
		for vecina in Hex.vecinos(actual):
			var paso: int = costos.get(vecina, 0)
			if paso <= 0 or bloqueadas.has(vecina):
				continue
			var costo: int = resultado[actual]["costo"] + paso
			if costo > puntos:
				continue
			if not resultado.has(vecina) or costo < resultado[vecina]["costo"]:
				resultado[vecina] = {"costo": costo, "desde": actual}
				if not vecina in pendientes:
					pendientes.append(vecina)
	return resultado


## Las casillas que hay que recorrer para llegar a «destino», sin contar el origen.
static func ruta(alcance: Dictionary, destino: Vector2i) -> Array[Vector2i]:
	var camino: Array[Vector2i] = []
	if not alcance.has(destino):
		return camino
	var actual := destino
	while alcance[actual]["desde"] != actual:
		camino.push_front(actual)
		actual = alcance[actual]["desde"]
	return camino


## Las casillas vecinas a alguna de las casillas dadas (para armar la zona de control).
static func alrededor(casillas: Array[Vector2i]) -> Dictionary:
	var zona: Dictionary = {}
	for c in casillas:
		for v in Hex.vecinos(c):
			zona[v] = true
	return zona
