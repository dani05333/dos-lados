extends SceneTree
## Mide la dificultad de las batallas: un «jugador robot» juega cada una muchas veces
## con las mismas reglas del juego (combate, movimiento, inteligencia enemiga).
## Correr con:
## godot --headless --path game --script res://tests/simular_dificultad.gd
## Opcional, después de «--»: nombres de batallas (por defecto, las cuatro de la campaña).
##
## Dos robots:
## - «novato»: va derecho al objetivo y solo ataca lo que le queda al alcance.
## - «cuidadoso»: primero ataca lo que pueda (al más débil) y después avanza.
## En las batallas de «resistir» (defender la casilla objetivo):
## - «novato»: se junta alrededor del objetivo y ataca lo que tenga al alcance.
## - «cuidadoso»: ataca si puede; si no, se queda cerca del objetivo en casillas que protejan.
## No usa mejoras ni refuerzos de la campaña: es la batalla «pelada», como la primera vez.

const Hex = preload("res://scripts/reglas/hex.gd")
const Movimiento = preload("res://scripts/reglas/movimiento.gd")
const Combate = preload("res://scripts/reglas/combate.gd")
const Enemigo = preload("res://scripts/reglas/enemigo.gd")

const PARTIDAS := 300
const BATALLAS := ["marco-polo", "sihang", "taierzhuang", "khalkhin-gol", "corredor", "mlawa", "westerplatte", "varsovia", "bzura", "kock", "suomussalmi", "tolvajarvi", "drobak", "eben-emael", "sedan", "arras", "dunkerque", "narvik", "saint-valery", "saumur", "pont-saint-louis", "mers-el-kebir", "elaia-kalamas", "matapan", "rupel", "creta", "brest", "yelnya", "tula", "ed-duda", "wake", "klin", "quinauan", "bir-hakeim", "midway", "loma-de-edson", "casa-de-pavlov", "el-alamein", "urano", "iskra", "thala", "prokhorovka", "tarawa", "kohima", "monte-cassino", "puente-pegaso", "pointe-du-hoc", "gesiowka", "puente-arnhem", "samar", "bastogne", "iwo-jima", "meiktila", "remagen", "reichstag", "itter", "mudanjiang", "wanjialing", "kunlun", "shanggao", "changsha"]

var _tipos: Dictionary = {}
var _terrenos: Dictionary = {}  # letra -> terreno

# Estado de una partida.
var _datos: Dictionary
var _jugador: String
var _objetivo: Vector2i
var _resistir: bool
var _costos: Dictionary
var _defensas: Dictionary
var _distancia_objetivo: Dictionary
var _unidades: Array = []  # de diccionarios
var _por_llegar: Array = []


func _init() -> void:
	for t: Dictionary in _leer("res://data/unidades.json")["unidades"]:
		_tipos[t["id"]] = t
	for t: Dictionary in _leer("res://data/terrenos.json")["terrenos"]:
		_terrenos[t["letra"]] = t
	var nombres: Array = OS.get_cmdline_user_args()
	if nombres.is_empty():
		nombres = BATALLAS
	print("Batalla      | Robot      | Gana  | Turno medio al ganar | Pérdidas medias")
	for nombre: String in nombres:
		for robot: String in ["novato", "cuidadoso"]:
			var ganadas := 0
			var suma_turnos := 0
			var suma_perdidas := 0
			for i in PARTIDAS:
				seed(i)
				var r := _jugar(nombre, robot)
				suma_perdidas += r["perdidas"]
				if r["gano"]:
					ganadas += 1
					suma_turnos += r["turno"]
			print("%-12s | %-10s | %3d %% | %20s | %.1f de %d" % [nombre, robot,
				roundi(100.0 * ganadas / PARTIDAS),
				"-" if ganadas == 0 else "%.1f de %d" % [float(suma_turnos) / ganadas, _datos["objetivo"]["turnos"]],
				float(suma_perdidas) / PARTIDAS, _contar_propias_total()])
	quit()


func _leer(ruta: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(ruta))


func _contar_propias_total() -> int:
	return _datos["unidades"].filter(func(u: Dictionary) -> bool: return u["bando"] == _jugador).size()


# --- Preparar -----------------------------------------------------------------

func _preparar(nombre: String) -> void:
	# Un nombre con «/» es la ruta de un archivo (para probar variantes sin tocar los datos).
	_datos = _leer(nombre if "/" in nombre else "res://data/batallas/%s.json" % nombre)
	_jugador = _datos["jugador"]
	var o: Array = _datos["objetivo"]["casilla"]
	_objetivo = Vector2i(int(o[0]), int(o[1]))
	_resistir = _datos["objetivo"].get("tipo", "") == "resistir"
	_costos = {}
	_defensas = {}
	var filas: Array = _datos["filas"]
	for y in filas.size():
		var fila: String = filas[y]
		for x in fila.length():
			var t: Dictionary = _terrenos.get(fila[x], {})
			_costos[Vector2i(x, y)] = int(t.get("movimiento", 0))
			_defensas[Vector2i(x, y)] = int(t.get("defensa", 0))
	_distancia_objetivo = _costo_hasta(_objetivo)
	_unidades = []
	_por_llegar = []
	for u: Dictionary in _datos["unidades"]:
		if int(u.get("llega", 1)) > 1:
			_por_llegar.append(u)
		else:
			_unidades.append(_nueva(u, _casilla(u)))


func _casilla(u: Dictionary) -> Vector2i:
	return Vector2i(int(u["casilla"][0]), int(u["casilla"][1]))


func _nueva(u: Dictionary, casilla: Vector2i) -> Dictionary:
	var tipo: Dictionary = _tipos[u["tipo"]]
	return {"tipo": tipo, "bando": u["bando"], "casilla": casilla, "vida": int(tipo["vida"]),
		"defiende": u.get("defiende", false), "fija": u.get("fija", false), "movida": false, "ataco": false}


## Costo de movimiento de cada casilla hasta el objetivo (sin contar unidades).
func _costo_hasta(destino: Vector2i) -> Dictionary:
	var dist: Dictionary = {destino: 0}
	var pendientes: Array[Vector2i] = [destino]
	while not pendientes.is_empty():
		var mejor := 0
		for i in pendientes.size():
			if dist[pendientes[i]] < dist[pendientes[mejor]]:
				mejor = i
		var actual: Vector2i = pendientes.pop_at(mejor)
		for v in Hex.vecinos(actual):
			if int(_costos.get(v, 0)) <= 0:
				continue
			# Para ir de v a actual se paga la entrada a actual.
			var c: int = dist[actual] + maxi(1, int(_costos.get(actual, 1)))
			if not dist.has(v) or c < dist[v]:
				dist[v] = c
				if not v in pendientes:
					pendientes.append(v)
	return dist


# --- Partida ------------------------------------------------------------------

func _jugar(nombre: String, robot: String) -> Dictionary:
	_preparar(nombre)
	var turnos: int = int(_datos["objetivo"]["turnos"])
	var propias_inicio := _contar_propias_total()
	for turno in range(1, turnos + 1):
		_llegadas(turno)
		for u: Dictionary in _unidades:
			u["movida"] = false
			u["ataco"] = false
		if _turno_jugador(robot):
			return {"gano": true, "turno": turno, "perdidas": propias_inicio - _de(_jugador).size()}
		if _turno_enemigo():
			break
		if _de(_jugador).is_empty():
			break
	var aguanto := _resistir and not _de(_jugador).is_empty() and not _tomado()
	return {"gano": aguanto, "turno": turnos, "perdidas": propias_inicio - _de(_jugador).size()}


## Al resistir: el enemigo está en la casilla que defiendes.
func _tomado() -> bool:
	var en := _en(_objetivo)
	return not en.is_empty() and en["bando"] != _jugador


func _de(bando: String) -> Array:
	return _unidades.filter(func(u: Dictionary) -> bool: return u["bando"] == bando)


func _enemigas_de(unidad: Dictionary) -> Array:
	return _unidades.filter(func(u: Dictionary) -> bool: return u["bando"] != unidad["bando"])


func _en(casilla: Vector2i) -> Dictionary:
	for u: Dictionary in _unidades:
		if u["casilla"] == casilla:
			return u
	return {}


func _llegadas(turno: int) -> void:
	for u: Dictionary in _por_llegar.duplicate():
		if int(u.get("llega", 1)) != turno:
			continue
		_por_llegar.erase(u)
		var casilla := _casilla(u)
		if not _en(casilla).is_empty():
			var ocupadas: Dictionary = {}
			var contrarias: Array[Vector2i] = []
			for otra: Dictionary in _unidades:
				ocupadas[otra["casilla"]] = true
				if otra["bando"] != u["bando"]:
					contrarias.append(otra["casilla"])
			var libres := Movimiento.casillas_libres_cerca([casilla] as Array[Vector2i], 1, _costos,
				ocupadas, Movimiento.alrededor(contrarias))
			if libres.is_empty():
				continue
			casilla = libres[0]
		_unidades.append(_nueva(u, casilla))


## Igual que en batalla.gd: no pasa por enemigos, se detiene junto a ellos, no termina sobre nadie.
func _alcance(unidad: Dictionary) -> Dictionary:
	var enemigas: Array[Vector2i] = []
	var bloqueadas: Dictionary = {}
	for u: Dictionary in _enemigas_de(unidad):
		enemigas.append(u["casilla"])
		bloqueadas[u["casilla"]] = true
	var costos := Movimiento.para_barcos(_costos) if unidad["tipo"].get("navega", false) else _costos
	var pasos := 0 if unidad.get("fija", false) else int(unidad["tipo"]["movimiento"])
	var alcance := Movimiento.alcanzables(unidad["casilla"], pasos, costos,
		bloqueadas, Movimiento.alrededor(enemigas))
	for u: Dictionary in _unidades:
		if u != unidad:
			alcance.erase(u["casilla"])
	return alcance


func _blancos(unidad: Dictionary, desde: Vector2i) -> Array:
	return _enemigas_de(unidad).filter(func(u: Dictionary) -> bool:
		return Combate.a_su_alcance(desde, u["casilla"], int(unidad["tipo"]["alcance"])))


func _mas_debil(lista: Array) -> Dictionary:
	var elegido: Dictionary = {}
	for u: Dictionary in lista:
		if elegido.is_empty() or u["vida"] < elegido["vida"]:
			elegido = u
	return elegido


func _atacar(a: Dictionary, d: Dictionary) -> void:
	var dano := Combate.dano(int(a["tipo"]["ataque"]), a["vida"], int(a["tipo"]["vida"]),
		int(d["tipo"]["defensa"]), int(_defensas.get(d["casilla"], 0)), randi_range(-1, 1))
	d["vida"] -= dano
	if d["vida"] <= 0:
		_unidades.erase(d)
	elif Combate.a_su_alcance(d["casilla"], a["casilla"], int(d["tipo"]["alcance"])):
		var resp := Combate.contraataque(int(d["tipo"]["ataque"]), d["vida"], int(d["tipo"]["vida"]),
			int(a["tipo"]["defensa"]), int(_defensas.get(a["casilla"], 0)), randi_range(-1, 1))
		a["vida"] -= resp
		if a["vida"] <= 0:
			_unidades.erase(a)
	a["ataco"] = true


func _gano() -> bool:
	var en := _en(_objetivo)
	if not _resistir and not en.is_empty() and en["bando"] == _jugador:
		return true
	return _unidades.all(func(u: Dictionary) -> bool: return u["bando"] == _jugador) \
		and _por_llegar.all(func(u: Dictionary) -> bool: return u["bando"] == _jugador)


## Devuelve true si gana durante su turno.
func _turno_jugador(robot: String) -> bool:
	var propias := _de(_jugador)
	# Primero la artillería (dispara de lejos), después las más cercanas al objetivo.
	propias.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var aa := int(a["tipo"]["alcance"]) > 1
		var bb := int(b["tipo"]["alcance"]) > 1
		if aa != bb:
			return aa
		return int(_distancia_objetivo.get(a["casilla"], 999)) < int(_distancia_objetivo.get(b["casilla"], 999)))
	for u: Dictionary in propias:
		if not u in _unidades:
			continue
		# Cuidadoso: si ya tiene a quién atacar, ataca antes de moverse.
		if robot == "cuidadoso":
			var antes := _blancos(u, u["casilla"])
			if not antes.is_empty():
				_atacar(u, _mas_debil(antes))
				if _gano():
					return true
				continue
		_mover(u, robot)
		if _gano():
			return true
		if u in _unidades:
			var despues := _blancos(u, u["casilla"])
			if not despues.is_empty():
				_atacar(u, _mas_debil(despues))
				if _gano():
					return true
	return false


func _mover(u: Dictionary, robot: String) -> void:
	if _resistir:
		_mover_resistiendo(u, robot)
		return
	var alcance := _alcance(u)
	if alcance.has(_objetivo):
		u["casilla"] = _objetivo
		return
	var mejor: Vector2i = u["casilla"]
	var mejor_puntaje := -INF
	for c: Vector2i in alcance:
		# Los barcos no tienen camino por tierra: se acercan en línea recta por el agua.
		var lejos := float(Hex.distancia(c, _objetivo)) if u["tipo"].get("navega", false) \
			else float(_distancia_objetivo.get(c, 999))
		var puntaje := -lejos + 0.3 * float(_defensas.get(c, 0))
		if robot == "cuidadoso":
			# Le gusta terminar con alguien a su alcance (sobre todo si está débil).
			var blancos := _blancos(u, c)
			if not blancos.is_empty():
				puntaje += 4.0 - 0.3 * float(_mas_debil(blancos)["vida"])
		if puntaje > mejor_puntaje:
			mejor_puntaje = puntaje
			mejor = c
	u["casilla"] = mejor


## Al resistir, el novato va lo más cerca posible del objetivo. El cuidadoso no se aleja más
## de 2 del objetivo, y busca casillas con defensa desde donde pueda atacar.
func _mover_resistiendo(u: Dictionary, robot: String) -> void:
	if robot == "novato":
		if u["casilla"] == _objetivo:
			return
		var cerca: Vector2i = u["casilla"]
		for c: Vector2i in _alcance(u):
			if Hex.distancia(c, _objetivo) < Hex.distancia(cerca, _objetivo):
				cerca = c
		u["casilla"] = cerca
		return
	var mejor: Vector2i = u["casilla"]
	var mejor_puntaje := -INF
	var alcance := _alcance(u)
	alcance[u["casilla"]] = true
	for c: Vector2i in alcance:
		var lejos := Hex.distancia(c, _objetivo)
		var puntaje := -float(maxi(0, lejos - 2)) * 10.0 + float(_defensas.get(c, 0))
		var blancos := _blancos(u, c)
		if not blancos.is_empty():
			puntaje += 4.0 - 0.3 * float(_mas_debil(blancos)["vida"])
		if puntaje > mejor_puntaje:
			mejor_puntaje = puntaje
			mejor = c
	u["casilla"] = mejor


## Igual que _jugar_enemigo de batalla.gd. Devuelve true si (al resistir) el enemigo tomó el objetivo.
func _turno_enemigo() -> bool:
	for u: Dictionary in _unidades.duplicate():
		if not u in _unidades or u["bando"] == _jugador:
			continue
		var tuyas := _de(_jugador)
		if tuyas.is_empty():
			return false
		var casillas: Array = tuyas.map(func(t: Dictionary) -> Vector2i: return t["casilla"])
		if not u["defiende"]:
			var alcance := _alcance(u)
			if _resistir:
				u["casilla"] = Enemigo.destino_para_tomar(u["casilla"], alcance.keys(), _objetivo, casillas,
					int(u["tipo"]["alcance"]), _defensas)
				if u["casilla"] == _objetivo:
					return true
			else:
				u["casilla"] = Enemigo.mejor_destino(u["casilla"], alcance.keys(), casillas,
					int(u["tipo"]["alcance"]), _defensas)
		var candidatos: Array = tuyas.map(func(t: Dictionary) -> Dictionary:
			return {"casilla": t["casilla"], "vida": t["vida"]})
		var elegido := Enemigo.elegir_objetivo(u["casilla"], int(u["tipo"]["alcance"]), candidatos)
		if elegido >= 0:
			_atacar(u, tuyas[elegido])
	return false
