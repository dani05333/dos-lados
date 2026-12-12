extends RefCounted
## Los ejércitos que se ven sobre el mapa de inicio (data/ejercitos.json): uno por lugar y fecha.
## Aquí va lo que se puede probar sin ventana: qué ejércitos tiene una foto, el nombre y el color
## de cada país (sacados de data/fronteras.json) y la revisión del formato.

## Cuánto se oscurece el color del país en el fondo de la fichita (para que resalte sobre el mapa).
const OSCURECER := 0.42


## Los ejércitos de la foto con esa fecha ("AAAA-MM-DD"). Vacío si no hay.
static func de_la_fecha(datos: Dictionary, fecha: String) -> Array:
	var fotos: Variant = datos.get("fotos", {})
	if not fotos is Dictionary:
		return []
	var lista: Variant = (fotos as Dictionary).get(fecha, [])
	return lista if lista is Array else []


## Cada país que aparece en fronteras.json → {"nombre", "color"}. Se queda con la primera vez
## que aparece sin estar ocupado (así Francia es «Francia» y no «Francia ocupada»).
static func paises(fronteras: Dictionary) -> Dictionary:
	var resultado: Dictionary = {}
	var ocupados: Dictionary = {}
	for foto: Dictionary in fronteras.get("estados", []):
		for r: Dictionary in foto.get("regiones", []):
			var id: String = r.get("id", "")
			if id.is_empty():
				continue
			var ocupado: bool = bool(r.get("ocupado", false))
			if resultado.has(id) and not (ocupados.get(id, false) and not ocupado):
				continue
			resultado[id] = {"nombre": str(r.get("nombre", id)), "color": Color(str(r.get("color", "#8c99a6")))}
			ocupados[id] = ocupado
	return resultado


## El fondo de la fichita: el color del país, oscurecido.
static func color_de_ficha(color_pais: Color) -> Color:
	return color_pais.darkened(OSCURECER)


## Separa fichitas que se pisan. «puntos»: el centro de cada fichita (en píxeles); «tamano»: el
## rectángulo que ocupa cada una (con su margen). Hace unas «pasadas» de repulsión simple:
## - dos fichitas que se pisan se empujan, cada una la mitad, por el lado donde se pisan menos;
## - una fichita que pisa un «obstaculo» (marcador, rótulo, botón) sale entera por el lado más corto;
## - al final de cada pasada, la fichita vuelve adentro de «limites».
## Siempre da lo mismo con los mismos datos (si dos están en el mismo punto, la de índice menor
## sube y la otra baja).
static func separar(puntos: PackedVector2Array, tamano: Vector2, obstaculos: Array[Rect2], limites: Rect2, pasadas: int) -> PackedVector2Array:
	var p := puntos.duplicate()
	var mitad := tamano / 2.0
	for _pasada in pasadas:
		var se_movio := false
		for i in p.size():
			for j in range(i + 1, p.size()):
				var d := p[j] - p[i]
				var pisa := tamano - d.abs()
				if pisa.x <= 0.0 or pisa.y <= 0.0:
					continue
				se_movio = true
				var empuje := Vector2.ZERO
				if pisa.y <= pisa.x:
					empuje.y = (pisa.y / 2.0 + 0.25) * (1.0 if d.y >= 0.0 else -1.0)
				else:
					empuje.x = (pisa.x / 2.0 + 0.25) * (1.0 if d.x >= 0.0 else -1.0)
				p[i] -= empuje
				p[j] += empuje
		for i in p.size():
			for o in obstaculos:
				var caja := Rect2(p[i] - mitad, tamano)
				if not caja.intersects(o):
					continue
				se_movio = true
				var hacia := p[i] - o.get_center()
				var pisa := (mitad + o.size / 2.0) - hacia.abs()
				if pisa.y <= pisa.x:
					p[i].y += (pisa.y + 0.5) * (1.0 if hacia.y >= 0.0 else -1.0)
				else:
					p[i].x += (pisa.x + 0.5) * (1.0 if hacia.x >= 0.0 else -1.0)
		for i in p.size():
			var adentro := Vector2(
				clampf(p[i].x, limites.position.x + mitad.x, maxf(limites.end.x - mitad.x, limites.position.x + mitad.x)),
				clampf(p[i].y, limites.position.y + mitad.y, maxf(limites.end.y - mitad.y, limites.position.y + mitad.y)))
			if adentro != p[i]:
				se_movio = true
				p[i] = adentro
		if not se_movio:
			break
	return p


## Revisa el formato de ejercitos.json. Devuelve la lista de problemas (vacía si está bien).
## «fechas»: las fechas de fronteras.json. «paises»: los ids conocidos (como claves).
## «tipos»: los ids de data/unidades.json. «limites»: [oeste, sur, este, norte] del mapa.
static func problemas(datos: Dictionary, fechas: Array, paises_conocidos: Dictionary, tipos: Array, limites: Array) -> Array[String]:
	var lista: Array[String] = []
	var fotos: Variant = datos.get("fotos")
	if not fotos is Dictionary:
		lista.append("ejercitos.json: falta «fotos»")
		return lista
	for fecha: String in fotos:
		if not fecha in fechas:
			lista.append("ejercitos.json: la fecha «%s» no es ninguna foto de fronteras.json" % fecha)
		var ejercitos: Variant = fotos[fecha]
		if not ejercitos is Array:
			lista.append("ejercitos.json (%s): debe ser una lista" % fecha)
			continue
		var vistos: Dictionary = {}
		for i in (ejercitos as Array).size():
			var e: Variant = ejercitos[i]
			if not e is Dictionary:
				lista.append("ejercitos.json (%s): el ejército %d no es un objeto" % [fecha, i + 1])
				continue
			var id := str(e.get("id", ""))
			var nombre := "«%s»" % id if not id.is_empty() else "el ejército %d" % (i + 1)
			if id.is_empty():
				lista.append("ejercitos.json (%s): %s no tiene id" % [fecha, nombre])
			elif vistos.has(id):
				lista.append("ejercitos.json (%s): id repetido %s" % [fecha, nombre])
			vistos[id] = true
			if not paises_conocidos.has(str(e.get("pais", ""))):
				lista.append("ejercitos.json (%s): país desconocido en %s: %s" % [fecha, nombre, e.get("pais", "")])
			if not str(e.get("tipo", "")) in tipos:
				lista.append("ejercitos.json (%s): tipo desconocido en %s: %s" % [fecha, nombre, e.get("tipo", "")])
			for campo in ["nombre", "texto"]:
				if not e.get(campo) is String or str(e.get(campo)).strip_edges().is_empty():
					lista.append("ejercitos.json (%s): a %s le falta «%s»" % [fecha, nombre, campo])
			var lugar: Variant = e.get("lugar")
			if not _es_lugar(lugar):
				lista.append("ejercitos.json (%s): «lugar» de %s debe ser [latitud, longitud]" % [fecha, nombre])
			elif limites.size() == 4 and (float(lugar[1]) < float(limites[0]) or float(lugar[0]) < float(limites[1]) \
					or float(lugar[1]) > float(limites[2]) or float(lugar[0]) > float(limites[3])):
				lista.append("ejercitos.json (%s): %s está fuera del mapa" % [fecha, nombre])
			if not e.get("fuentes") is Array:
				lista.append("ejercitos.json (%s): a %s le falta «fuentes» (una lista)" % [fecha, nombre])
			if not e.get("verificado") is bool:
				lista.append("ejercitos.json (%s): a %s le falta «verificado» (true o false)" % [fecha, nombre])
	return lista


static func _es_lugar(lugar: Variant) -> bool:
	if not lugar is Array or (lugar as Array).size() != 2:
		return false
	for n: Variant in lugar:
		if not (n is float or n is int):
			return false
	return true
