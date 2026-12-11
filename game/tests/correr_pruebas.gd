extends SceneTree
## Pruebas de reglas. Correr con:
## godot --headless --path game --script res://tests/correr_pruebas.gd

const Recursos = preload("res://scripts/reglas/recursos.gd")

var _fallos: int = 0


func _init() -> void:
	var r: Dictionary = Recursos.aplicar({"peligro": 9, "dinero": 1}, {"peligro": 5, "dinero": -4})
	_igual(r["peligro"], 10, "el peligro no pasa de 10")
	_igual(r["dinero"], 0, "el dinero no baja de 0")
	r = Recursos.aplicar({"red": 2}, {"red": 3})
	_igual(r["red"], 5, "la red no tiene tope")

	print("Pruebas: %s" % ("todo bien" if _fallos == 0 else "%d fallaron" % _fallos))
	quit(0 if _fallos == 0 else 1)


func _igual(obtenido: Variant, esperado: Variant, que: String) -> void:
	if obtenido == esperado:
		print("  ok  ", que)
	else:
		_fallos += 1
		print("  MAL ", que, ": esperaba ", esperado, " y salió ", obtenido)
