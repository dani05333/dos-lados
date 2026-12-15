"""Recorta la hoja de interfaz de Gemini (fondo magenta) en imágenes sueltas.

Uso:  python tools/interfaz/recortar_hoja.py <hoja.jpeg>
Escribe en game/assets/interfaz/. Necesita Pillow y numpy.
Las cajas de PIEZAS son las de la hoja del 2026-12-15 (1449 × 2576 px).
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

SALIDA = Path(__file__).resolve().parents[2] / "game" / "assets" / "interfaz"
MAGENTA = np.array([255.0, 0.0, 255.0])

# nombre: (x0, y0, x1, y1, escala)
PIEZAS = {
    "panel": (60, 60, 1390, 732, 0.5),
    "banderin": (90, 775, 1360, 1013, 0.5),
    "boton_cuadrado": (274, 1060, 549, 1333, 0.4),
    "boton_cuadrado_apretado": (902, 1060, 1176, 1333, 0.4),
    "boton_dorado": (92, 1378, 699, 1607, 0.5),
    "boton_dorado_apretado": (750, 1378, 1358, 1607, 0.5),
    "cartel": (162, 1654, 629, 1792, 0.5),
    "cartel_oscuro": (820, 1654, 1288, 1792, 0.5),
    "icono_espadas": (142, 1845, 325, 2040, 0.5),
    "icono_escudo": (476, 1845, 647, 2040, 0.5),
    "icono_corazon": (799, 1845, 979, 2040, 0.5),
    "icono_bota": (1112, 1845, 1310, 2040, 0.5),
    "icono_brujula": (125, 2069, 342, 2288, 0.5),
    "icono_libro": (454, 2069, 669, 2288, 0.5),
    "icono_reloj": (819, 2069, 959, 2288, 0.5),
    "icono_visto": (1124, 2069, 1309, 2288, 0.5),
    "icono_volver": (138, 2316, 329, 2513, 0.5),
    "bandera_pl": (799, 2316, 978, 2513, 0.5),
}


def recortar(hoja: np.ndarray, caja, escala: float) -> Image.Image:
    x0, y0, x1, y1 = caja
    c = hoja[y0:y1, x0:x1].astype(float)
    d = np.sqrt(((c - MAGENTA) ** 2).sum(2))
    a = np.clip((d - 70.0) / 90.0, 0.0, 1.0)
    # Quita el tinte magenta de los bordes semitransparentes (c = a·color + (1-a)·magenta).
    seguro = np.maximum(a, 0.05)[..., None]
    color = np.clip((c - (1.0 - seguro) * MAGENTA) / seguro, 0, 255)
    # En la orilla (hasta 3 px del fondo) queda tinte violeta: se baja el rojo y el azul.
    fondo = a < 0.5
    cerca = fondo.copy()
    for _ in range(3):
        cerca = cerca | np.roll(cerca, 1, 0) | np.roll(cerca, -1, 0) | np.roll(cerca, 1, 1) | np.roll(cerca, -1, 1)
    violeta = cerca & (color[..., 0] - color[..., 1] > 25) & (color[..., 2] - color[..., 1] > 25)
    tope = color[..., 1] + 25
    color[..., 0] = np.where(violeta, np.minimum(color[..., 0], tope), color[..., 0])
    color[..., 2] = np.where(violeta, np.minimum(color[..., 2], tope), color[..., 2])
    rgba = np.dstack([color, a * 255.0]).astype(np.uint8)
    img = Image.fromarray(rgba, "RGBA")
    caja_util = img.getbbox()
    img = img.crop(caja_util)
    return img.resize((max(1, round(img.width * escala)), max(1, round(img.height * escala))), Image.LANCZOS)


def escudo_aleman(img: Image.Image) -> Image.Image:
    """Toma el banderín polaco y cambia la tela por gris campaña con la Cruz de Hierro.
    (La bandera alemana de la hoja copiaba la de guerra de 1938-45: no se usa.)"""
    a = np.array(img).astype(float)
    alto, ancho = a.shape[:2]
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    rojo = (r > 120) & (g < 100) & (b < 100)
    blanco = (r > 165) & (g > 160) & (b > 150) & (np.abs(r - b) < 45)
    tela = (rojo | blanco) & (a[..., 3] > 200)
    filas, cols = np.nonzero(tela)
    y0, y1, x0, x1 = filas.min(), filas.max(), cols.min(), cols.max()
    yy, _ = np.mgrid[0:alto, 0:ancho]
    # Cambia la tela conservando sus manchas (luz relativa de cada pixel).
    luz = a[..., :3].mean(2)
    luz = np.where(rojo, luz / 110.0, luz / 215.0)
    campo = np.array([122.0, 128.0, 108.0])
    a[tela, :3] = np.clip(campo[None, :] * luz[tela][:, None], 0, 255)
    salida = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
    dib = ImageDraw.Draw(salida)
    cx, cy = (x0 + x1) / 2.0, y0 + 0.44 * (y1 - y0)
    largo = 0.27 * (x1 - x0)
    for borde, tinta in ((largo * 0.16, (236, 232, 220, 255)), (0.0, (24, 22, 20, 255))):
        L = largo + borde
        for vuelta in range(4):
            def girar(px, py, k=vuelta):
                for _ in range(k):
                    px, py = -py, px
                return (cx + px, cy + py)
            ancho_dentro = largo * 0.16 + borde
            ancho_fuera = largo * 0.48 + borde
            dib.polygon([girar(-ancho_dentro, 0), girar(ancho_dentro, 0), girar(ancho_fuera, -L), girar(-ancho_fuera, -L)], fill=tinta)
    return salida


def main():
    hoja = np.array(Image.open(sys.argv[1]).convert("RGB"))
    SALIDA.mkdir(parents=True, exist_ok=True)
    for nombre, (x0, y0, x1, y1, escala) in PIEZAS.items():
        img = recortar(hoja, (x0, y0, x1, y1), escala)
        img.save(SALIDA / f"{nombre}.png")
        print(nombre, img.size)
        if nombre == "bandera_pl":
            grande = recortar(hoja, (x0, y0, x1, y1), 1.0)
            de = escudo_aleman(grande).resize(img.size, Image.LANCZOS)
            de.save(SALIDA / "bandera_de.png")


if __name__ == "__main__":
    main()
