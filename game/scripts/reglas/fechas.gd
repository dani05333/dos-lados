extends RefCounted
## Fechas del juego, escritas como texto "AAAA-MM-DD" (por ejemplo "1939-09-09").
## Hecho a mano (sin el reloj del sistema) para que funcione igual con fechas antiguas.

const DIAS_POR_MES: Array[int] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]


static func bisiesto(anio: int) -> bool:
	return (anio % 4 == 0 and anio % 100 != 0) or anio % 400 == 0


static func dias_del_mes(anio: int, mes: int) -> int:
	if mes == 2 and bisiesto(anio):
		return 29
	return DIAS_POR_MES[mes - 1]


## Suma días (también negativos) a una fecha. Devuelve "" si la fecha está mal escrita.
static func sumar_dias(fecha: String, dias: int) -> String:
	var partes := fecha.split("-")
	if partes.size() != 3:
		return ""
	var anio := int(partes[0])
	var mes := int(partes[1])
	var dia := int(partes[2])
	if mes < 1 or mes > 12 or dia < 1 or dia > dias_del_mes(anio, mes):
		return ""
	dia += dias
	while dia > dias_del_mes(anio, mes):
		dia -= dias_del_mes(anio, mes)
		mes += 1
		if mes > 12:
			mes = 1
			anio += 1
	while dia < 1:
		mes -= 1
		if mes < 1:
			mes = 12
			anio -= 1
		dia += dias_del_mes(anio, mes)
	return "%04d-%02d-%02d" % [anio, mes, dia]


## La fecha en palabras con una plantilla, por ejemplo "{dia} de {mes}" -> "9 de septiembre".
## «meses» trae los 12 nombres. Se puede usar {anio} también.
static func en_palabras(fecha: String, plantilla: String, meses: Array) -> String:
	var partes := fecha.split("-")
	if partes.size() != 3 or meses.size() != 12:
		return ""
	return plantilla.format({"dia": int(partes[2]), "mes": meses[int(partes[1]) - 1], "anio": int(partes[0])})


## La fecha de un turno. Con «turnos_por_dia» 2, los turnos 1 y 2 son el mismo día (mañana y tarde).
static func del_turno(inicio: String, turno: int, dias_por_turno: int, turnos_por_dia: int) -> String:
	if inicio.is_empty():
		return ""
	@warning_ignore("integer_division")
	var dias := (turno - 1) / maxi(1, turnos_por_dia) * maxi(1, dias_por_turno)
	return sumar_dias(inicio, dias)


## Qué parte del día es un turno: 0 = mañana, 1 = tarde... o -1 si hay un solo turno por día.
static func parte_del_dia(turno: int, turnos_por_dia: int) -> int:
	if turnos_por_dia <= 1:
		return -1
	return (turno - 1) % turnos_por_dia
