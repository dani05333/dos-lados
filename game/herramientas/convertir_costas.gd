extends SceneTree
## Convierte las costas de Natural Earth (dominio público, naturalearthdata.com) en
## data/mapa_europa.json: solo Europa, recortada y simplificada. Se corre una sola vez:
## godot --headless --path game --script res://herramientas/convertir_costas.gd -- <ne_50m_land.geojson>

## Lo que se ve de Europa: longitud y latitud mínimas y máximas.
const OESTE := -12.0
const SUR := 34.0
const ESTE := 42.0
const NORTE := 71.0
## Se saltan los puntos a menos de esta distancia (en grados) del anterior.
const PASO_MINIMO := 0.08
## Islas más chicas que esto (grados cuadrados) no se dibujan.
const AREA_MINIMA := 0.02


func _init() -> void:
	var argumentos := OS.get_cmdline_user_args()
	if argumentos.is_empty():
		print("Falta la ruta del archivo .geojson")
		quit(1)
		return
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(argumentos[0]))
	var caja := PackedVector2Array([Vector2(OESTE, SUR), Vector2(ESTE, SUR), Vector2(ESTE, NORTE), Vector2(OESTE, NORTE)])
	var tierras: Array = []
	var puntos_totales := 0
	for rasgo: Dictionary in datos["features"]:
		var geometria: Dictionary = rasgo["geometry"]
		var poligonos: Array = [geometria["coordinates"]] if geometria["type"] == "Polygon" else geometria["coordinates"]
		for poligono: Array in poligonos:
			var anillo := PackedVector2Array()
			for p: Array in poligono[0]:  # solo el borde de afuera
				anillo.append(Vector2(p[0], p[1]))
			for recortado in Geometry2D.intersect_polygons(anillo, caja):
				var simple := _simplificar(recortado)
				if simple.size() < 3 or absf(_area(simple)) < AREA_MINIMA:
					continue
				var plano: Array = []
				for v in simple:
					plano.append(snappedf(v.x, 0.01))
					plano.append(snappedf(v.y, 0.01))
				tierras.append(plano)
				puntos_totales += simple.size()
	var salida := {
		"fuente": "Natural Earth 1:50m, dominio público (naturalearthdata.com)",
		"limites": [OESTE, SUR, ESTE, NORTE],
		"tierras": tierras,
	}
	var archivo := FileAccess.open("res://data/mapa_europa.json", FileAccess.WRITE)
	archivo.store_string(JSON.stringify(salida))
	print("Listo: %d tierras, %d puntos" % [tierras.size(), puntos_totales])
	quit()


func _simplificar(puntos: PackedVector2Array) -> PackedVector2Array:
	var resultado := PackedVector2Array()
	for p in puntos:
		if resultado.is_empty() or p.distance_to(resultado[-1]) >= PASO_MINIMO:
			resultado.append(p)
	return resultado


func _area(puntos: PackedVector2Array) -> float:
	var suma := 0.0
	for i in puntos.size():
		var a := puntos[i]
		var b := puntos[(i + 1) % puntos.size()]
		suma += a.x * b.y - b.x * a.y
	return suma / 2.0
