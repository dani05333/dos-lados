# Sonidos del juego

Todos los sonidos y la música de esta carpeta los hicimos nosotros con programas, sin grabaciones
de nadie más. Son de uso libre (CC0): se pueden usar, cambiar y compartir sin pedir permiso.

| Carpeta | Qué hay | Cómo se hizo |
|---|---|---|
| `efectos/` | Disparos, cañón, obús, explosiones, pasos, orugas, galope, sable, clic, aviones | `tools/sonido/generar_efectos.py` |
| `musica/` | Marcha del inicio, marcha de batalla, pieza tranquila del laboratorio, victoria y derrota | `tools/sonido/componer_musica.py` |
| `musica/batalla_de.ogg`, `batalla_fi.ogg`, `batalla_pl.ogg` | Marcha de batalla de cada país | `tools/sonido/componer_marchas.py` |

## Agregar música bajada de internet

1. Usa solo música con licencia libre para juegos (CC0, CC-BY o la licencia de Pixabay) y
   melodías de dominio público. Nada de canciones del régimen nazi.
2. Pásala a OGG y ponla en `musica/` con uno de estos nombres:
   - `inicio.ogg`, `batalla.ogg`, `laboratorio.ogg`, `victoria.ogg`, `derrota.ogg`
   - Música de batalla de un país: `batalla_de.ogg` (Alemania), `batalla_pl.ogg` (Polonia),
     `batalla_fi.ogg` (Finlandia)... Si no existe, suena `batalla.ogg`.
3. Anota abajo de dónde salió, quién la hizo y su licencia.

## Música y sonidos de otras personas

No hay grabaciones de nadie más en el juego.

Las marchas de cada país las compusimos nosotros. Para el tempo, el compás y el tono escuchamos
grabaciones de estas marchas, que no están en el juego:

| País | Marcha de referencia | Qué se tomó |
|---|---|---|
| Alemania (`batalla_de`) | *Alte Kameraden*, Carl Teike (1889), dominio público | Tempo (117), marcha de dos tiempos en si bemol, trío con glockenspiel |
| Finlandia (`batalla_fi`) | *Porilaisten marssi*, melodía del siglo XVIII, dominio público | Tempo (98), carácter solemne, si bemol mayor, ritmo con puntillo |
| Polonia (`batalla_pl`) | *My, Pierwsza Brygada*, melodía de comienzos del siglo XX, dominio público | Tempo (112), do menor, y la primera frase de la melodía (re do mi♭ re, mi♭ re si…) |

El resto de las melodías son nuevas. Francia todavía no es un país jugable, así que no tiene marcha.
