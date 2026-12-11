# Empieza aquí

Guía para ti (no para Claude). Pasos para trabajar el juego en Visual Studio Code con Claude Code.

## 1. Programas (ya instalados)
- **Godot 4.8**: el motor del juego, en `C:\Users\jdani\Godot\`.
- **Git**: guarda cada versión del proyecto para poder volver atrás si algo se rompe.
- **Node.js**: para conectar Claude con el editor de Godot (paso 5).

Cierra y vuelve a abrir PowerShell, y comprueba que funciona: `godot --version` (debe decir 4.8).

## 2. Abrir el proyecto en Visual Studio Code
```powershell
code "C:\Users\jdani\Downloads\Historia\dos-lados"
```
VS Code te ofrecerá instalar dos extensiones recomendadas: **godot-tools** (colores y ayuda para GDScript) y **Claude Code**. Acepta las dos.

## 3. Ver el juego
```powershell
godot --path "C:\Users\jdani\Downloads\Historia\dos-lados\game"
```
Por ahora solo muestra la pantalla de elegir país. Es el punto de partida.

## 4. Trabajar con Claude Code
Abre Claude Code en esa carpeta (desde VS Code o desde la app de escritorio). Claude lee `CLAUDE.md` solo y sabe qué es el juego, el estilo y las reglas.

Atajos que ya existen (escríbelos en el chat):
- `/probar`: corre las pruebas y te dice si algo está roto.
- `/nuevo-mes enero de 1941`: agrega un mes nuevo con historia verificada.
- `/verificar-historia`: revisa fechas y cifras con fuentes, de a poco.

Y puedes pedir cosas normales: «sigamos con la etapa 1 de la hoja de ruta».

## 5. Conectar Claude con el editor de Godot
El conector `godot-mcp` (de la comunidad, licencia MIT, versión 0.1.1) deja a Claude abrir el editor, correr el juego y leer sus errores. Por seguridad, conectarlo lo decides tú. En PowerShell, dentro de la carpeta del proyecto:

```powershell
claude mcp add --scope project godot -e GODOT_PATH=C:\Users\jdani\Godot\Godot_v4.8-stable_win64.exe -- npx -y @coding-solo/godot-mcp@0.1.1
```
Si el comando `claude` no existe en tu PowerShell, ábrelo desde la terminal de VS Code con la extensión de Claude Code instalada. La primera vez que abras Claude en el proyecto te preguntará si confías en el conector «godot».

## 6. Historia con datos reales
Claude ya sabe consultar **Wikidata** (datos libres de fechas, lugares y batallas) con `tools/wikidata.ps1`, mediante la skill `wikidata`. El `historiador` la usa primero y después confirma en fuentes de texto (Museo del Holocausto de EE. UU., Avalon Project de Yale). Así no escribe historia de memoria y gasta menos.

## Consejos para gastar menos
- Una tarea por conversación. Al terminar, empieza una nueva (o usa `/clear`): Claude vuelve a leer `CLAUDE.md` y no arrastra todo lo anterior.
- Pide cosas concretas: «haz la pantalla de escena del prólogo» rinde más que «mejora el juego».
- Para trabajo de rutina usa Sonnet; deja Opus para diseño y problemas difíciles.
- Los agentes `probador` (con Haiku, barato) e `historiador` trabajan aparte y solo devuelven un resumen.
- Haz un commit en Git cada vez que algo funcione: si después se rompe, vuelves atrás.

## Qué hay en la carpeta
- `CLAUDE.md`: las reglas que Claude lee siempre (corto a propósito).
- `docs/`: la memoria del proyecto (diseño, historia, estilo, decisiones, hoja de ruta).
- `.claude/agents/`: los ayudantes especializados.
- `.claude/skills/`: los atajos `/probar`, `/nuevo-mes`, `/verificar-historia` y las reglas de Godot 4.
- `game/`: el juego en Godot. El contenido está en `game/data/`.
