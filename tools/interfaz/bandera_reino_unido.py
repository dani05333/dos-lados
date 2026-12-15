"""Hace assets/interfaz/bandera_gb.png a partir del banderín polaco (bandera_pl.png):
mismo marco de bronce y textura de tela, con la bandera del Reino Unido (Union Jack).
Uso: python3 tools/interfaz/bandera_reino_unido.py"""
from pathlib import Path
import numpy as np
from PIL import Image

CARPETA = Path(__file__).resolve().parents[2] / "game" / "assets" / "interfaz"
BLANCO = np.array([240, 238, 230], float)
AZUL = np.array([1, 33, 105], float)
ROJO = np.array([200, 16, 46], float)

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
# Coordenadas de una bandera de 60 × 30 (las proporciones oficiales).
u = (xx - x0) / ancho * 60.0
v = (yy - y0) / alto * 30.0
# Distancia (en unidades de la bandera) a cada diagonal, con signo.
s1 = (v - u / 2.0) * 2.0 / np.sqrt(5.0)
s2 = (v - (30.0 - u / 2.0)) * 2.0 / np.sqrt(5.0)
aspa_blanca = (np.abs(s1) < 3.0) | (np.abs(s2) < 3.0)
# Aspa roja de 2, corrida hacia un lado en cada cuarto (contrachapada), como en la bandera real.
izquierda = u < 30
aspa_roja = ((s1 > 0) & (s1 < 2) & izquierda) | ((s1 < 0) & (s1 > -2) & ~izquierda) \
    | ((s2 < 0) & (s2 > -2) & izquierda) | ((s2 > 0) & (s2 < 2) & ~izquierda)
cruz_blanca = (np.abs(u - 30) < 5) | (np.abs(v - 15) < 5)
cruz_roja = (np.abs(u - 30) < 3) | (np.abs(v - 15) < 3)

color = np.broadcast_to(AZUL, rgb.shape).copy()
color[aspa_blanca] = BLANCO
color[aspa_roja] = ROJO
color[cruz_blanca] = BLANCO
color[cruz_roja] = ROJO
salida = im.copy()
color = color * sombra[..., None]
salida[..., :3][tela] = np.clip(color[tela], 0, 255)
Image.fromarray(salida.astype(np.uint8), "RGBA").save(CARPETA / "bandera_gb.png")
print("bandera_gb.png", ancho, alto)
