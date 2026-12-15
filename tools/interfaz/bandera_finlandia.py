"""Hace assets/interfaz/bandera_fi.png a partir del banderín polaco (bandera_pl.png):
mismo marco de bronce y textura de tela, con la bandera nacional de Finlandia
(cruz azul sobre blanco). Uso: python3 tools/interfaz/bandera_finlandia.py"""
from pathlib import Path
import numpy as np
from PIL import Image

CARPETA = Path(__file__).resolve().parents[2] / "game" / "assets" / "interfaz"
BLANCO = np.array([240, 238, 230], float)
AZUL = np.array([0, 47, 108], float)

im = np.asarray(Image.open(CARPETA / "bandera_pl.png").convert("RGBA")).astype(float)
rgb = im[..., :3]
r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
blanco = (r > 170) & (g > 170) & (b > 160) & (np.abs(r - b) < 45)
rojo = (r > 140) & (g < 110) & (b < 110)
tela = blanco | rojo
lum = rgb.mean(axis=2)
# Sombreado de la tela: luminancia relativa a la media de cada zona.
sombra = np.ones_like(lum)
sombra[blanco] = lum[blanco] / lum[blanco].mean()
sombra[rojo] = lum[rojo] / lum[rojo].mean()

ys, xs = np.nonzero(tela)
x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
ancho, alto = x1 - x0 + 1, y1 - y0 + 1
yy, xx = np.mgrid[0:im.shape[0], 0:im.shape[1]]
grosor = ancho * 0.2
vertical = np.abs(xx - (x0 + ancho * 0.38)) < grosor / 2
horizontal = np.abs(yy - (y0 + alto * 0.45)) < grosor / 2
cruz = vertical | horizontal

salida = im.copy()
color = np.where(cruz[..., None], AZUL, BLANCO) * sombra[..., None]
salida[..., :3][tela] = np.clip(color[tela], 0, 255)
Image.fromarray(salida.astype(np.uint8), "RGBA").save(CARPETA / "bandera_fi.png")
print("bandera_fi.png", ancho, alto)
