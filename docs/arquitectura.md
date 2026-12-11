# Arquitectura (Godot 4)

## Instalación
- Instalado: **Godot 4.8 estable** (versión estándar, no .NET), en `C:\Users\jdani\Godot\`.
- Comando: `godot` (es `C:\Users\jdani\Godot\godot.cmd`, que llama a la versión de consola). Si una terminal vieja no lo encuentra, usa la ruta completa.
- Git en `C:\Program Files\Git\cmd\git.exe`. Node.js LTS en `C:\Program Files\nodejs\`.
- Renderer: **Compatibility** (OpenGL). Con la Intel HD 520 del usuario, Godot avisa que el driver OpenGL es flojo y usa ANGLE solo: es normal y funciona.
- Herramientas de datos: `tools/wikidata.ps1` (ver skill `wikidata`).

## Carpetas
```
dos-lados/
  CLAUDE.md            reglas para Claude
  docs/                memoria del proyecto (diseño, historia, estilo)
  .claude/             agentes, skills y permisos de Claude Code
  game/                el proyecto de Godot (abrir esta carpeta en Godot)
    project.godot
    data/              TODO el contenido en JSON (ver docs/datos.md)
    scenes/            escenas .tscn (pantallas y piezas)
    scripts/           código .gd
      autoload/        singletons: Juego (estado y guardado), Contenido (carga JSON)
    assets/            fuentes, imágenes, sonido
    tests/             pruebas que se corren sin ventana
```

## Piezas
- `Contenido` (autoload): lee `data/*.json` al iniciar y ofrece funciones como `pais("de")`, `paso("de", 3)`, `mes(5)`.
- `Juego` (autoload): estado de la partida (país, paso del prólogo, mes, recursos, marcas, red). Guarda en `user://partida.json`. Emite señales (`recursos_cambiaron`, `mes_cerrado`).
- Pantallas (escenas): `Inicio` (elegir país), `Escena` (ilustración + texto), una escena por tipo de misión (`MisionRepartir`, `MisionTanque`, `MisionEnigma`, `MisionBatalla`), `Mes` (con pestañas Mes, Noticias, Red, Vida) y `Final`.
- `Mapa`: dibuja Europa con polígonos por país y colores según la fecha (datos en `data/mapa.json`).
- Tema visual: `scripts/tema.gd` arma el `Theme` desde código con los colores de `data/paises.json` y las fuentes de `assets/fuentes/` (`Tema.crear(colores)`). Variaciones: `Titulo`, `Lugar`, `TextoSuave`, `Maquina` (Label) y `BotonSecundario` (Button). Muestra visual: `godot --path game --script res://tests/muestra_tema.gd -- <carpeta>` guarda un PNG por país. `tests/captura_prologo.gd -- <carpeta> [país]` recorre el prólogo y guarda un PNG por paso.

## Reglas de código
- GDScript con tipado estático (`var dinero: int = 0`, `func cerrar_mes() -> void:`).
- Nombres en español para el dominio del juego (`cerrar_mes`, `recursos`), en inglés solo lo que es de Godot.
- La lógica de reglas (cerrar un mes, calcular registros) va en clases sin nodos (`RefCounted`) para poder probarla sin ventana.
- Nada de textos de la historia dentro del código.
- Pantalla 720×1280, `stretch_mode = canvas_items`, `aspect = expand`.

## Pruebas
- `tests/correr_pruebas.gd`: prueba las reglas (por ejemplo, que el peligro nunca pase de 10).
- `tests/validar_datos.gd`: revisa que cada JSON tenga los campos que pide `docs/datos.md`.
