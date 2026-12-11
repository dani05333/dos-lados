---
name: godot4
description: Reglas de Godot 4 y GDScript para este proyecto. Léela antes de escribir o revisar cualquier archivo .gd, .tscn o .tres, para no mezclar APIs de Godot 3.
---

# Godot 4 en este proyecto

## Godot 3 → Godot 4 (no uses la columna izquierda)
| Godot 3 | Godot 4 |
|---|---|
| `export var x = 1` | `@export var x: int = 1` |
| `onready var n = $Nodo` | `@onready var n: Label = $Nodo` |
| `yield(obj, "senal")` | `await obj.senal` |
| `connect("pressed", self, "_f")` | `boton.pressed.connect(_f)` |
| `emit_signal("x", a)` | `x.emit(a)` |
| `KinematicBody2D` | `CharacterBody2D` |
| `tool` | `@tool` |
| `File.new()` | `FileAccess.open(ruta, FileAccess.READ)` |
| `parse_json(t)` | `JSON.parse_string(t)` |
| `rect_min_size` | `custom_minimum_size` |
| `instance()` | `instantiate()` |
| `get_tree().change_scene("...")` | `get_tree().change_scene_to_file("...")` |

## Convenciones
- Tipado estático: `var recursos: Dictionary = {}`, `func cerrar_mes() -> void:`, `var lista: Array[String] = []`.
- Señales declaradas arriba: `signal mes_cerrado(numero: int)`.
- Interfaz con nodos `Control` (`VBoxContainer`, `MarginContainer`, `ScrollContainer`, `RichTextLabel`). Para texto largo: `Label` con `autowrap_mode = TextServer.AUTOWRAP_WORD_SMART`.
- Botones táctiles: `custom_minimum_size.y >= 88`.
- Colores y fuentes desde el `Theme`, no repetidos en cada nodo.
- Guardar: `FileAccess.open("user://partida.json", FileAccess.WRITE)` con `JSON.stringify(datos)`.
- Leer datos: `FileAccess.get_file_as_string("res://data/de/prologo.json")` y `JSON.parse_string()`. Comprueba que no sea `null`.
- Pruebas sin ventana: un script que `extends SceneTree`, hace sus comprobaciones en `_init()` y termina con `quit(codigo)`.

## Exportar a Android (más adelante)
Hace falta el JDK 17 y el SDK de Android, y las plantillas de exportación de la misma versión de Godot. Verlo cuando llegue la etapa 4.

## Si dudas
Consulta la documentación oficial de la versión instalada (https://docs.godotengine.org/en/stable/) antes que tu memoria.
