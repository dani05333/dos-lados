"""Hace assets/interfaz/bandera_cn.png (República de China: cielo azul, sol blanco y tierra roja) y
bandera_jp.png (Japón: el sol rojo sobre blanco) y bandera_us.png (Estados Unidos en 1941:
13 franjas y 48 estrellas) a partir del banderín polaco (bandera_pl.png):
mismo marco de bronce y textura de tela.
Uso: python3 tools/interfaz/bandera_asia.py"""
from pathlib import Path
import numpy as np
from PIL import Image

CARPETA = Path(__file__).resolve().parents[2] / "game" / "assets" / "interfaz"

im = np.asarray(Image.open(CARPETA / "bandera_pl.png").convert("RGBA")).astype(float)
rgb = im[..., :3]
r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
blanco = (r > 170) & (g > 170) & (b > 160) & (np.abs(r - b) < 45)
rojo = (r > 140) & (g < 110) & (b < 110)
tela = blanco | rojo
lum = rgb.mean(axis=2)
sombra = np.ones_like(lum)
sombra[blanco] = lum[blanco] / lum[blanco].mean()
sombra[rojo] = lum[rojo] / lum[rojo].mean()

ys, xs = np.nonzero(tela)
x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
ancho, alto = x1 - x0 + 1, y1 - y0 + 1
yy, xx = np.mgrid[0:im.shape[0], 0:im.shape[1]]
# Coordenadas de 0 a 1 sobre la tela.
u = (xx - x0) / ancho
v = (yy - y0) / alto


def guardar(color: np.ndarray, nombre: str) -> None:
    salida = im.copy()
    color = color * sombra[..., None]
    salida[..., :3][tela] = np.clip(color[tela], 0, 255)
    Image.fromarray(salida.astype(np.uint8), "RGBA").save(CARPETA / nombre)
    print(nombre, ancho, alto)


import math
from PIL import ImageDraw

BLANCO = np.array([240, 238, 230], float)
ESCALA = 8
A, H = ancho * ESCALA, alto * ESCALA


def mascara_de(dibujar) -> np.ndarray:
    """Dibuja en grande con «dibujar(dibujo)», achica a la tela y devuelve 0..1 del tamaño de la imagen."""
    lienzo = Image.new("L", (A, H), 0)
    dibujar(ImageDraw.Draw(lienzo))
    chica = np.asarray(lienzo.resize((ancho, alto), Image.LANCZOS)).astype(float) / 255.0
    m = np.zeros(lum.shape)
    m[y0:y1 + 1, x0:x1 + 1] = chica
    return m[..., None]


def pintar(fondo: np.ndarray, color, m: np.ndarray) -> np.ndarray:
    return fondo * (1 - m) + np.array(color, float) * m


# República de China (1928–1949): campo rojo con el cantón azul arriba junto al asta, y en él
# un sol blanco de doce puntas con un anillo azul.
china = np.empty(rgb.shape, float)
china[...] = np.array([200, 16, 30], float)
canton = mascara_de(lambda d: d.rectangle([0, 0, A * 0.5, H * 0.5], fill=255))
china = pintar(china, [0, 40, 120], canton)
cx, cy = A * 0.25, H * 0.25
r_fuera, r_dentro = H * 0.19, H * 0.11


def sol(d):
    puntas = []
    for i in range(24):
        ang = -math.pi / 2 + i * math.pi / 12
        rr = r_fuera if i % 2 == 0 else r_dentro
        puntas.append((cx + rr * math.cos(ang), cy + rr * math.sin(ang)))
    d.polygon(puntas, fill=255)


china = pintar(china, BLANCO, mascara_de(sol))
anillo = H * 0.1
china = pintar(china, [0, 40, 120], mascara_de(lambda d: d.ellipse([cx - anillo, cy - anillo, cx + anillo, cy + anillo], fill=255)))
disco = H * 0.085
china = pintar(china, BLANCO, mascara_de(lambda d: d.ellipse([cx - disco, cy - disco, cx + disco, cy + disco], fill=255)))
guardar(china, "bandera_cn.png")

# Japón: disco rojo al centro sobre blanco.
japon = np.empty(rgb.shape, float)
japon[...] = BLANCO
rj = H * 0.22
japon = pintar(japon, [188, 0, 45], mascara_de(lambda d: d.ellipse([A / 2 - rj, H / 2 - rj, A / 2 + rj, H / 2 + rj], fill=255)))
guardar(japon, "bandera_jp.png")

# Estados Unidos (1912–1959): 13 franjas rojas y blancas, y el cantón azul con 48 estrellas
# (6 filas de 8). A este tamaño las estrellas son puntos blancos.
eeuu = np.empty(rgb.shape, float)
eeuu[...] = BLANCO
franja = H / 13
for i in range(0, 13, 2):
    eeuu = pintar(eeuu, [178, 34, 52], mascara_de(lambda d, i=i: d.rectangle([0, i * franja, A, (i + 1) * franja - 1], fill=255)))
alto_canton = franja * 7
ancho_canton = A * 0.4
eeuu = pintar(eeuu, [38, 44, 112], mascara_de(lambda d: d.rectangle([0, 0, ancho_canton, alto_canton], fill=255)))


def estrellas(d):
    re = alto_canton * 0.028
    for fila in range(6):
        for col in range(8):
            x = ancho_canton * (col + 0.5) / 8
            y = alto_canton * (fila + 0.5) / 6
            d.ellipse([x - re, y - re, x + re, y + re], fill=255)


eeuu = pintar(eeuu, BLANCO, mascara_de(estrellas))
guardar(eeuu, "bandera_us.png")
