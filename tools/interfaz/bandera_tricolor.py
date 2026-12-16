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

# Unión Soviética (bandera de 1936): rojo, con la hoz y el martillo dorados y una estrella de borde
# dorado en la esquina de arriba, junto al asta. Se dibujan grandes y se achican a la tela.
from PIL import ImageDraw
import math
ESCALA = 8
lienzo = Image.new("L", (ancho * ESCALA, alto * ESCALA), 0)
dibujo = ImageDraw.Draw(lienzo)
A, H = ancho * ESCALA, alto * ESCALA
# Estrella: cinco puntas, solo el borde.
cx, cy, r = 0.2 * A, 0.17 * H, 0.085 * H
puntas = []
for i in range(10):
    ang = -math.pi / 2 + i * math.pi / 5
    rr = r if i % 2 == 0 else r * 0.42
    puntas.append((cx + rr * math.cos(ang), cy + rr * math.sin(ang)))
dibujo.polygon(puntas, outline=255, width=max(2, int(0.018 * H)))
# Hoz: un arco grueso abierto hacia arriba a la derecha, con su mango.
hx, hy, hr = 0.2 * A, 0.46 * H, 0.16 * H
dibujo.arc([hx - hr, hy - hr, hx + hr, hy + hr], start=-60, end=200, fill=255, width=int(0.055 * H))
dibujo.line([(hx - 0.1 * H, hy + 0.11 * H), (hx - 0.2 * H, hy + 0.21 * H)], fill=255, width=int(0.05 * H))
# Martillo: mango en diagonal y cabeza cruzada.
dibujo.line([(hx - 0.12 * H, hy - 0.1 * H), (hx + 0.16 * H, hy + 0.2 * H)], fill=255, width=int(0.05 * H))
cabeza = [(-0.17, -0.06), (-0.05, -0.18), (-0.01, -0.14), (-0.13, -0.02)]
dibujo.polygon([(hx + a * H, hy + b * H) for a, b in cabeza], fill=255)
mascara = np.asarray(lienzo.resize((ancho, alto), Image.LANCZOS)).astype(float) / 255.0
rojo_su = np.array([204, 0, 0], float)
dorado = np.array([250, 205, 40], float)
union = np.empty(rgb.shape, float)
union[...] = rojo_su
m = np.zeros(lum.shape)
m[y0:y1 + 1, x0:x1 + 1] = mascara
union = union * (1 - m[..., None]) + dorado * m[..., None]
guardar(union, "bandera_su.png")
