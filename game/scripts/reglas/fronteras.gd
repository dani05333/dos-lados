extends RefCounted
## Qué foto de Europa (data/fronteras.json) muestra el mapa según cómo va la campaña.
## El mapa está en la fecha de la próxima batalla sin ganar: así, al ganar, avanza la guerra.
## Si ganaste todas, queda en el día en que terminó la última («fecha_fin»), no más allá:
## lo que pasó después se cuenta cuando la campaña llegue ahí.

const FIN := "9999-12-31"


## «batallas»: lista de {"id", "fecha_inicio"} en el orden de la campaña. «ganadas»: id → lo que sea.
## «fin_de_la_guerra»: si ganaste todas, la campaña llega hasta ese día (para contar el final
## de la guerra aunque pase después de la última batalla).
static func fecha_de_la_guerra(batallas: Array, ganadas: Dictionary, fin_de_la_guerra: String = "") -> String:
	for b: Dictionary in batallas:
		if not ganadas.has(b.get("id", "")):
			return b.get("fecha_inicio", "")
	if not batallas.is_empty():
		var fin: String = str((batallas[-1] as Dictionary).get("fecha_fin", ""))
		if not fin.is_empty():
			return fin_de_la_guerra if fin_de_la_guerra > fin else fin
	return FIN


## «fechas»: las fechas de las fotos, de la más vieja a la más nueva ("AAAA-MM-DD").
## Devuelve el índice de la última foto que no es posterior a «fecha» (0 si todas lo son).
static func foto_para(fechas: Array, fecha: String) -> int:
	var elegida := 0
	for i in fechas.size():
		if fechas[i] <= fecha:
			elegida = i
	return elegida
