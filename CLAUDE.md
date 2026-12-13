# Dos lados del frente

Juego narrativo de estrategia sobre la Segunda Guerra Mundial, para celular (vertical), hecho en **Godot 4 con GDScript**.
Eliges un país y vives su historia desde 1918: contexto real, misiones propias de ese país y decisiones personales.
La historia está en el centro. **Nunca hay preguntas tipo examen.**

## Cómo hablar con el usuario
- Siempre en español neutro, tuteando. El usuario escribe sin la letra «q» (su teclado no la tiene): «ue» = «que», «uiero» = «quiero».
- Explica en simple: está aprendiendo a programar. Antes de algo grande, propone un plan corto.
- Le gusta avanzar «de a poco»: entregas pequeñas que se puedan probar.

## Dónde está cada cosa (lee solo lo que necesites para la tarea)
| Necesitas... | Lee |
|---|---|
| Qué es el juego, mecánicas, actos | `docs/diseno.md` |
| Reglas históricas y de tono | `docs/historia/reglas.md` |
| Personajes inventados y su arco | `docs/historia/personajes.md` |
| Línea de tiempo ya usada en el juego | `docs/historia/cronologia.md` |
| Colores, fuentes, aspecto | `docs/estilo-visual.md` |
| Cómo escribir textos del juego | `docs/estilo-escritura.md` |
| Estructura del código Godot | `docs/arquitectura.md` |
| Formato de los datos (JSON) | `docs/datos.md` |
| Qué sigue | `docs/hoja-de-ruta.md` |
| Decisiones ya tomadas y por qué | `docs/decisiones.md` |

## Reglas de trabajo
- **El contenido va en `game/data/*.json`, no en el código.** Los textos de la historia, misiones, noticias y meses son datos. El código solo los muestra.
- Godot **4.x**: no mezcles APIs de Godot 3 (`KinematicBody2D`, `yield`, `onready var` sin `@`, `export var`). Usa tipado estático. Ver skill `godot4`.
- Renderer **Compatibility** (la PC del usuario tiene gráficos Intel HD 520 y 8 GB de RAM; también es el mejor para celulares).
- Pantalla base 720×1280, vertical. Botones de al menos 88 px de alto. Texto de al menos 26 px.
- Cada hecho histórico nuevo pasa por el agente `historiador` antes de quedar en los datos.
- Después de cambiar código, corre las pruebas (ver «Comandos»). Si no puedes, dilo.
- Cuando tomes una decisión de diseño importante, anótala en `docs/decisiones.md` (una línea con fecha y motivo).
- Mantén este archivo corto. Los detalles van en `docs/`.

## Agentes (en `.claude/agents/`)
- `historiador`: verifica hechos y fechas con fuentes y escribe contenido histórico en los JSON.
- `guionista`: escribe escenas, noticias y decisiones con el estilo del juego.
- `godot-dev`: programa en GDScript y escenas `.tscn`.
- `probador`: corre el juego y las pruebas, y reporta problemas. Barato: úsalo seguido.

## Herramientas para gastar menos
- Hechos históricos: primero **Wikidata** con la skill `wikidata` (`tools/wikidata.ps1`), que devuelve tablas cortas. Después confirma en una fuente de texto. No escribas historia de memoria.
- Delega búsquedas largas a un agente: solo vuelve el resumen.
- Lee archivos por partes y solo los que pide la tabla de arriba.

## Comandos
- Abrir el editor: `godot -e --path game`
- Correr el juego: `godot --path game`
- Pruebas: `godot --headless --path game --script res://tests/correr_pruebas.gd`
- Validar los datos: `godot --headless --path game --script res://tests/validar_datos.gd`
- Medir la dificultad de las batallas (tarda ~1,5 min): `godot --headless --path game --script res://tests/simular_dificultad.gd` (después de `--` se pueden dar nombres de batallas)

(Si `godot` no está en el PATH, la ruta está en `docs/arquitectura.md`, sección «Instalación».)

## Prototipo anterior
La versión web del juego es un artefacto de Claude: https://claude.ai/artifact/SaZAx6UEYZfZPLktysuVTk (slug `cf23d65b-61c1-48f9-af3d-68f3f6450f7f`).
Léelo con la herramienta `read_artifact` solo cuando haga falta migrar contenido: es largo (unas 700 líneas).
