"""Recorta la hoja de la pantalla de inicio de Gemini (fondo magenta) en imágenes sueltas.

Uso:  python tools/interfaz/recortar_hoja_inicio.py <hoja.jpeg>
Escribe en game/assets/interfaz/. Necesita Pillow y numpy.
Las cajas de PIEZAS son las de la hoja del 2026-12-15 para el inicio (1449 × 2576 px).
"""
import sys

import numpy as np
from PIL import Image

from recortar_hoja import SALIDA, recortar

# nombre: (x0, y0, x1, y1, escala)
PIEZAS = {
    "placa_titulo": (40, 75, 1410, 475, 0.52),
    "cinta_oscura": (75, 550, 1375, 765, 0.5),
    "cinta_clara": (75, 815, 1375, 1035, 0.5),
    "boton_redondo": (62, 1085, 474, 1498, 0.24),
    "icono_matraz": (78, 1570, 280, 1792, 0.3),
    "icono_info": (340, 1570, 562, 1792, 0.3),
    "icono_engranaje": (617, 1566, 840, 1792, 0.3),
    "icono_mira": (878, 1566, 1113, 1798, 0.3),
    "icono_calendario": (76, 1857, 278, 2070, 0.22),
    "estrella_llena": (337, 1853, 564, 2075, 0.18),
    "estrella_vacia": (613, 1853, 839, 2075, 0.18),
    "icono_avanzar": (890, 1872, 1105, 2056, 0.25),
}


def main():
    hoja = np.array(Image.open(sys.argv[1]).convert("RGB"))
    SALIDA.mkdir(parents=True, exist_ok=True)
    for nombre, (x0, y0, x1, y1, escala) in PIEZAS.items():
        img = recortar(hoja, (x0, y0, x1, y1), escala)
        img.save(SALIDA / f"{nombre}.png")
        print(nombre, img.size)


if __name__ == "__main__":
    main()
