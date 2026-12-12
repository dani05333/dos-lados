extends RefCounted
## Qué foto de Europa (data/fronteras.json) muestra el mapa según cómo va la campaña.
## El mapa está en la fecha de la próxima batalla sin ganar: así, al ganar, avanza la guerra.
## Si ganaste todas, muestra la última foto.

const FIN := "9999-12-31"


## «batallas»: lista de {"id", "fecha_inicio"} en el orden de la campaña. «ganadas»: id → lo que sea.
static func fecha_de_la_guerra(batallas: Array, ganadas: Dictionary) -> String:
	for b: Dictionary in batallas:
		if not ganadas.has(b.get("id", "")):
			return b.get("fecha_inicio", "")
	return FIN


## «fechas»: las fechas de las fotos, de la más vieja a la más nueva ("AAAA-MM-DD").
## Devuelve el índice de la última foto que no es posterior a «fecha» (0 si todas lo son).
static func foto_para(fechas: Array, fecha: String) -> int:
	var elegida := 0
	for i in fechas.size():
		if fechas[i] <= fecha:
			elegida = i
	return elegida
