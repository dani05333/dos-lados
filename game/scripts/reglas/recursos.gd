extends RefCounted
## Reglas de los recursos del acto «mes a mes». Sin nodos: se puede probar sin ventana.

const LIMITADOS: Array[String] = ["salud", "comida", "dinero", "peligro"]
const MAXIMO := 10


## Aplica efectos ({"dinero": -3, "peligro": 2}) y devuelve los recursos nuevos.
static func aplicar(recursos: Dictionary, efectos: Dictionary) -> Dictionary:
	var nuevos: Dictionary = recursos.duplicate()
	for clave: String in efectos:
		nuevos[clave] = int(nuevos.get(clave, 0)) + int(efectos[clave])
	for clave: String in nuevos:
		if clave in LIMITADOS:
			nuevos[clave] = clampi(nuevos[clave], 0, MAXIMO)
		else:
			nuevos[clave] = maxi(nuevos[clave], 0)
	return nuevos
