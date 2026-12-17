"""Recorta las hojas del laboratorio de Gemini (fondo magenta) en láminas sueltas.

Uso:  python tools/interfaz/recortar_hoja_laboratorio.py <tanda 1|2|5|6> <hoja.jpeg>
Escribe en game/assets/interfaz/. Necesita Pillow y numpy.
Las cajas son las de las tandas del 2026-12-15 y 16 (1728 × 2304 px cada una).
Cada mejora con lámina se llama «mejora_<id de la mejora>»; una mejora sin lámina
sigue mostrando la figura de su ficha de batalla. «figura_<país>_<tipo>» reemplaza
la figura de ese tipo en el laboratorio.
"""
import sys

import numpy as np
from PIL import Image

from recortar_hoja import SALIDA, recortar

# nombre: (x0, y0, x1, y1, escala)
TANDAS = {
    "1": {
        "cofre": (217, 99, 738, 620, 0.3),
        "candado": (1073, 108, 1418, 605, 0.2),
        "mejora_de_radio": (172, 672, 774, 1148, 0.42),
        "mejora_de_panzer_iv": (946, 719, 1558, 1141, 0.42),
        "mejora_pl_7tp": (201, 1271, 756, 1666, 0.42),
        "mejora_pl_brigada_caballeria": (1059, 1182, 1449, 1690, 0.42),
        "mejora_fi_esquiadores": (195, 1790, 765, 2200, 0.42),
        "mejora_fi_motti": (953, 1760, 1543, 2206, 0.42),
    },
    "2": {
        "mejora_de_mg34": (60, 263, 570, 645, 0.42),
        "mejora_de_antitanque_37": (613, 290, 1116, 637, 0.42),
        "mejora_de_stug": (1150, 214, 1668, 645, 0.42),
        "mejora_de_flak88": (78, 906, 552, 1419, 0.42),
        "mejora_pl_ur": (592, 960, 1135, 1397, 0.42),
        "mejora_pl_bofors_37": (1155, 1020, 1668, 1373, 0.42),
        "mejora_fi_molotov": (141, 1625, 495, 2164, 0.42),
        "mejora_fi_suomi": (603, 1700, 1121, 2117, 0.42),
        "figura_fi_infanteria": (1300, 1629, 1528, 2166, 0.42),
    },
    # Hoja 5 (2026-12-16): Gran Bretaña, Francia y Grecia. Las antenas son finas: margen de 6 px.
    "5": {
        "mejora_gb_25_libras": (64, 307, 566, 641, 0.42),
        "mejora_gb_matilda_ii": (618, 241, 1112, 636, 0.42),
        "mejora_fr_fm2429": (1162, 263, 1665, 640, 0.42),
        "mejora_fr_75": (64, 1029, 568, 1378, 0.42),
        "mejora_fr_somua": (613, 994, 1115, 1378, 0.42),
        "mejora_fr_char_b1": (1159, 968, 1662, 1378, 0.42),
        "mejora_gr_mannlicher": (66, 1773, 569, 2102, 0.42),
        "mejora_gr_danglis": (612, 1774, 1117, 2115, 0.42),
    },
    # Hoja 6 (2026-12-17): China, URSS y Estados Unidos. Más grande (2496 × 1664), así que
    # la escala baja para que las láminas queden del mismo tamaño que las otras.
    "6": {
        "mejora_cn_zb26": (66, 182, 795, 730, 0.29),
        "mejora_su_mosin": (863, 169, 1670, 725, 0.29),
        "mejora_su_53k": (1709, 234, 2426, 719, 0.29),
        "mejora_su_bt7": (60, 1041, 794, 1558, 0.29),
        "mejora_us_garand": (876, 1004, 1617, 1533, 0.29),
    },
}

# Marcas que Gemini pintó y que no corresponden: (x0, y0, x1, y1, solo_beige).
# Con solo_beige se tapan los pixeles beige de la caja; si no, la caja entera,
# rellenada desde su borde.
TAPAR = {
    "1": [(452, 848, 525, 912, True)],  # garabato en la torreta del tanque con radio
    "2": [
        (1478, 360, 1513, 393, False),  # estrella en el costado del StuG
        (863, 352, 885, 376, False),  # marca en el escudo del cañón de 37 mm
        (846, 377, 868, 399, False),
    ],
}


def tapar(hoja: np.ndarray, x0, y0, x1, y1, solo_beige: bool) -> None:
    zona = hoja[y0:y1, x0:x1].astype(float)
    if solo_beige:
        r, b = zona[..., 0], zona[..., 2]
        malo = (r - b > 12) & (r > 100)
        for _ in range(3):
            malo = malo | np.roll(malo, 1, 0) | np.roll(malo, -1, 0) | np.roll(malo, 1, 1) | np.roll(malo, -1, 1)
    else:
        malo = np.zeros(zona.shape[:2], bool)
        malo[1:-1, 1:-1] = True
    malo[0, :] = malo[-1, :] = False
    malo[:, 0] = malo[:, -1] = False
    pendiente = malo.copy()
    vecinos = ((1, 0), (-1, 0), (0, 1), (0, -1))
    while pendiente.any():
        bien = ~pendiente
        suma = sum(np.roll(np.roll(zona * bien[..., None], dy, 0), dx, 1) for dy, dx in vecinos)
        cuenta = sum(np.roll(np.roll(bien.astype(float), dy, 0), dx, 1) for dy, dx in vecinos)
        llenar = pendiente & (cuenta > 0)
        zona[llenar] = suma[llenar] / cuenta[llenar][:, None]
        pendiente &= ~llenar
    # Suaviza el relleno para que no queden escalones.
    for _ in range(60):
        media = sum(np.roll(np.roll(zona, dy, 0), dx, 1) for dy, dx in vecinos) / 4.0
        zona[malo] = media[malo]
    hoja[y0:y1, x0:x1] = zona.astype(hoja.dtype)


def main():
    tanda, ruta = sys.argv[1], sys.argv[2]
    hoja = np.array(Image.open(ruta).convert("RGB"))
    for caja in TAPAR.get(tanda, []):
        tapar(hoja, *caja)
    SALIDA.mkdir(parents=True, exist_ok=True)
    for nombre, (x0, y0, x1, y1, escala) in TANDAS[tanda].items():
        img = recortar(hoja, (x0, y0, x1, y1), escala)
        img.save(SALIDA / f"{nombre}.png")
        print(nombre, img.size)


if __name__ == "__main__":
    main()
