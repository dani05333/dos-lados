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
## Si el destino ya trae su «camino» guardado (porque se borraron casillas de paso), usa ese.
static func ruta(alcance: Dictionary, destino: Vector2i) -> Array[Vector2i]:
	var camino: Array[Vector2i] = []
	if not alcance.has(destino):
		return camino
	if alcance[destino].has("camino"):
		camino.assign(alcance[destino]["camino"])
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


## Los costos para un barco: solo navega por el agua (las casillas que en tierra no se
## pueden pisar, como los lagos y el mar) y no puede subir a tierra.
static func para_barcos(costos: Dictionary) -> Dictionary:
	var resultado: Dictionary = {}
	for c: Vector2i in costos:
		resultado[c] = 1 if int(costos[c]) <= 0 else 0
	return resultado


## Casillas libres cerca de las «propias», para poner refuerzos: se busca en anillos
## alrededor (primero las vecinas, después las de 2 pasos...). Sirven las casillas
## que se pueden pisar y no tienen unidad; se prefieren las de costo 1 (llano, ciudad).
## Nunca junto a un enemigo («zona»), para que no lleguen ya peleando.
static func casillas_libres_cerca(propias: Array[Vector2i], cantidad: int, costos: Dictionary,
		ocupadas: Dictionary, zona: Dictionary) -> Array[Vector2i]:
	var elegidas: Array[Vector2i] = []
	var vistas: Dictionary = {}
	var anillo: Array[Vector2i] = propias.duplicate()
	for c in propias:
		vistas[c] = true
	while elegidas.size() < cantidad and not anillo.is_empty():
		var siguiente: Array[Vector2i] = []
		for c in anillo:
			for v in Hex.vecinos(c):
				if vistas.has(v) or not costos.has(v):
					continue
				vistas[v] = true
				siguiente.append(v)
		# Primero las fáciles de pisar, después las demás.
		for preferir_llano in [true, false]:
			for v in siguiente:
				var costo: int = costos[v]
				if elegidas.size() >= cantidad or costo <= 0 or ocupadas.has(v) or zona.has(v) or v in elegidas:
					continue
				if preferir_llano and costo != 1:
					continue
				elegidas.append(v)
		anillo = siguiente
	return elegidas
