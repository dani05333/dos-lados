"""Hace assets/interfaz/bandera_no.png a partir del banderín polaco (bandera_pl.png):
mismo marco de bronce y textura de tela, con la bandera nacional de Noruega
(cruz azul con borde blanco sobre rojo). Uso: python3 tools/interfaz/bandera_finlandia.py"""
from pathlib import Path
import numpy as np
from PIL import Image

CARPETA = Path(__file__).resolve().parents[2] / "game" / "assets" / "interfaz"
BLANCO = np.array([240, 238, 230], float)
AZUL = np.array([0, 40, 104], float)
ROJO = np.array([186, 12, 47], float)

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
# Proporciones de la bandera noruega (22 × 16): cruz blanca de 4 con cruz azul de 2 adentro.
cx, cy = x0 + ancho * 8 / 22, y0 + alto * 0.45
blanca = (np.abs(xx - cx) < ancho * 2 / 22) | (np.abs(yy - cy) < ancho * 2 / 22)
azul = (np.abs(xx - cx) < ancho * 1 / 22) | (np.abs(yy - cy) < ancho * 1 / 22)

salida = im.copy()
color = np.where(azul[..., None], AZUL, np.where(blanca[..., None], BLANCO, ROJO)) * sombra[..., None]
salida[..., :3][tela] = np.clip(color[tela], 0, 255)
Image.fromarray(salida.astype(np.uint8), "RGBA").save(CARPETA / "bandera_no.png")
print("bandera_no.png", ancho, alto)
