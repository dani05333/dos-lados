"""Recorta las hojas de figuras de Gemini (fondo magenta) en fichas de batalla por país.

Uso:  python tools/interfaz/recortar_hoja_fichas.py soldados <hoja.jpeg>
      python tools/interfaz/recortar_hoja_fichas.py barcos <hoja.jpeg>
Escribe en game/assets/batalla/ «figura_<nombre>.png» (238 × 259, como las demás fichas) y su
máscara «figura_<nombre>_base.png» vacía (estas figuras traen sus propios colores y no se
tiñen). Para el laboratorio escribe además «figura_<país>_<tipo>.png» en game/assets/interfaz/.
Las cajas son las de las hojas del 2026-12-16 (2048 × 2048 px). Cada caja se recorta solo con
la figura que la toca más (los barcos van en diagonal y se cruzan con los vecinos).
Necesita Pillow y numpy.
"""
import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image

from recortar_hoja import MAGENTA, SALIDA as INTERFAZ, recortar

BATALLA = Path(__file__).resolve().parents[2] / "game" / "assets" / "batalla"
ANCHO, ALTO = 238, 259
PIE = 222        # donde apoya la figura (la base hexagonal va debajo)
CENTRO_X = 119
MAXIMO = {"soldados": (176, 146), "barcos": (214, 120)}

# nombre: (x0, y0, x1, y1). Todas miran a la derecha salvo el submarino.
HOJAS = {
    "soldados": {
        "it_infanteria": (94, 154, 663, 625),
        "it_tanque": (701, 182, 1347, 629),
        "it_artilleria": (1378, 219, 1985, 607),
        "gb_infanteria": (90, 807, 659, 1278),
        "gb_tanque": (696, 771, 1349, 1271),
        "gb_artilleria": (1400, 865, 1997, 1251),
        "gr_infanteria": (90, 1440, 667, 1923),
        "gr_artilleria": (738, 1437, 1336, 1897),
        "fr_infanteria": (1425, 1445, 1998, 1922),
    },
    "barcos": {
        "gb_acorazado": (96, 192, 768, 648),
        "gb_crucero": (736, 224, 1376, 640),
        "gb_destructor": (1384, 328, 1928, 632),
        "gb_portaaviones": (80, 840, 784, 1248),
        "fr_acorazado": (688, 816, 1384, 1240),
        "it_crucero": (1320, 824, 1952, 1240),
        "it_destructor": (112, 1472, 672, 1816),
        "de_acorazado": (640, 1384, 1416, 1856),
        "de_submarino": (1328, 1504, 1944, 1824),
    },
}
# Las que también reemplazan la figura de su tipo en el laboratorio (países que se juegan).
LABORATORIO = ["gb_infanteria", "gb_tanque", "gb_artilleria", "gr_infanteria", "gr_artilleria", "fr_infanteria"]


def figuras(hoja: np.ndarray) -> np.ndarray:
    """Etiqueta cada figura de la hoja (en una grilla de 8 px, para que los mástiles finos sigan unidos)."""
    d = np.sqrt(((hoja.astype(float) - MAGENTA) ** 2).sum(2))
    alto, ancho = d.shape
    k = 8
    chico = (d[: alto // k * k, : ancho // k * k] > 110).reshape(alto // k, k, ancho // k, k).any((1, 3))
    etiqueta = np.zeros(chico.shape, int)
    n = 0
    for y, x in zip(*np.nonzero(chico)):
        if etiqueta[y, x]:
            continue
        n += 1
        etiqueta[y, x] = n
        cola = deque([(y, x)])
        while cola:
            cy, cx = cola.popleft()
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    yy, xx = cy + dy, cx + dx
                    if 0 <= yy < chico.shape[0] and 0 <= xx < chico.shape[1] and chico[yy, xx] and not etiqueta[yy, xx]:
                        etiqueta[yy, xx] = n
                        cola.append((yy, xx))
    grande = np.zeros((alto, ancho), int)
    grande[: alto // k * k, : ancho // k * k] = np.repeat(np.repeat(etiqueta, k, 0), k, 1)
    return grande


def sola(hoja: np.ndarray, etiquetas: np.ndarray, caja) -> np.ndarray:
    """La hoja con todo lo que no es la figura principal de la caja pintado de magenta."""
    x0, y0, x1, y1 = caja
    zona = etiquetas[y0:y1, x0:x1]
    valores, cuentas = np.unique(zona[zona > 0], return_counts=True)
    principal = valores[cuentas.argmax()]
    limpia = hoja.copy()
    limpia[etiquetas != principal] = MAGENTA.astype(hoja.dtype)
    return limpia


def sombra(img: Image.Image) -> Image.Image:
    """La sombra de la hoja es magenta oscurecido: la pasa a negro semitransparente."""
    a = np.array(img).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    violeta = (np.abs(r - b) < 50) & (r - g > 35) & (b - g > 35)
    oscuridad = 1.0 - np.maximum(r, b)[violeta] / 255.0
    a[violeta, :3] = 0
    a[violeta, 3] = np.minimum(a[violeta, 3], np.clip(80 + oscuridad * 200, 0, 170))
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def ficha(img: Image.Image, maximo) -> Image.Image:
    escala = min(maximo[0] / img.width, maximo[1] / img.height)
    img = img.resize((round(img.width * escala), round(img.height * escala)), Image.LANCZOS)
    lienzo = Image.new("RGBA", (ANCHO, ALTO), (0, 0, 0, 0))
    lienzo.paste(img, (CENTRO_X - img.width // 2, PIE - img.height), img)
    return lienzo


def main():
    cual, ruta = sys.argv[1], sys.argv[2]
    hoja = np.array(Image.open(ruta).convert("RGB"))
    etiquetas = figuras(hoja)
    for nombre, caja in HOJAS[cual].items():
        img = sombra(recortar(sola(hoja, etiquetas, caja), caja, 1.0))
        f = ficha(img, MAXIMO[cual])
        f.save(BATALLA / f"figura_{nombre}.png")
        Image.new("L", (ANCHO, ALTO), 0).save(BATALLA / f"figura_{nombre}_base.png")
        print(nombre, img.size)
        if nombre in LABORATORIO:
            img.resize((round(img.width * 0.42), round(img.height * 0.42)), Image.LANCZOS).save(INTERFAZ / f"figura_{nombre}.png")


if __name__ == "__main__":
    main()
