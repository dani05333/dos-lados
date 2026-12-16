"""Hace assets/interfaz/bandera_fr.png (Francia), bandera_it.png (Reino de Italia, con el escudo
de Saboya) y bandera_gr.png (Grecia, la cruz blanca sobre azul) a partir del banderín polaco (bandera_pl.png): mismo marco de bronce y textura de tela.
Uso: python3 tools/interfaz/bandera_tricolor.py"""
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


def tricolor(c1, c2, c3) -> np.ndarray:
    color = np.empty(rgb.shape, float)
    color[...] = c2
    color[u < 1 / 3] = c1
    color[u >= 2 / 3] = c3
    return color


BLANCO = np.array([240, 238, 230], float)
# Francia: azul, blanco y rojo.
guardar(tricolor(np.array([0, 38, 120], float), BLANCO, np.array([206, 17, 38], float)), "bandera_fr.png")
# Reino de Italia (1861–1946): verde, blanco y rojo, con el escudo de Saboya en el centro
# (rojo con cruz blanca y borde azul; sin la corona, que a este tamaño no se ve).
italia = tricolor(np.array([0, 140, 69], float), BLANCO, np.array([205, 33, 42], float))
cu, cv = (u - 0.5) * ancho, (v - 0.5) * alto
medio_ancho, medio_alto = 0.12 * ancho, 0.2 * alto
# Escudo: rectángulo arriba y punta redondeada abajo.
dentro = (np.abs(cu) <= medio_ancho) & (cv >= -medio_alto) & (
    (cv <= medio_alto * 0.3) | ((cu / medio_ancho) ** 2 + ((cv - medio_alto * 0.3) / (medio_alto * 0.7)) ** 2 <= 1))
borde = 0.022 * ancho
dentro_rojo = (np.abs(cu) <= medio_ancho - borde) & (cv >= -medio_alto + borde) & (
    (cv <= medio_alto * 0.3) | ((cu / (medio_ancho - borde)) ** 2 + ((cv - medio_alto * 0.3) / (medio_alto * 0.7 - borde)) ** 2 <= 1))
italia[dentro] = np.array([30, 60, 150], float)
italia[dentro_rojo] = np.array([205, 33, 42], float)
cruz = dentro_rojo & ((np.abs(cu) < 0.03 * ancho) | (np.abs(cv + medio_alto * 0.1) < 0.06 * alto))
italia[cruz] = BLANCO
guardar(italia, "bandera_it.png")

# Grecia: cruz blanca sobre azul, la versión de tierra de la bandera griega (la de franjas se usaba en el mar).
grecia = np.empty(rgb.shape, float)
grecia[...] = np.array([13, 94, 175], float)
cruz_gr = (np.abs(u - 0.5) * ancho < 0.1 * alto) | (np.abs(v - 0.5) < 0.1)
grecia[cruz_gr] = BLANCO
guardar(grecia, "bandera_gr.png")
