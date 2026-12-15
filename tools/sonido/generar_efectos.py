"""Genera los efectos de sonido de dos-lados con numpy (sin grabaciones de nadie).

Cada efecto se arma con ruido filtrado, senos y envolventes, así que son nuestros y se
pueden usar libremente (CC0). Se guardan como WAV mono de 16 bits en
game/assets/sonido/efectos/. Correr desde la raíz del repo:

    python3 tools/sonido/generar_efectos.py

La semilla es fija: correrlo de nuevo da exactamente los mismos archivos.
"""

from pathlib import Path
import wave

import numpy as np

FRECUENCIA = 44100
CARPETA = Path(__file__).resolve().parents[2] / "game" / "assets" / "sonido" / "efectos"
azar = np.random.default_rng(1939)


# --- Piezas ---------------------------------------------------------------------------

def tiempo(segundos):
    return np.arange(int(segundos * FRECUENCIA)) / FRECUENCIA


def ruido(segundos):
    return azar.uniform(-1.0, 1.0, int(segundos * FRECUENCIA))


def filtrar(senal, bajo=0.0, alto=None, pendiente=2.0):
    """Deja pasar de «bajo» a «alto» Hz, con bordes suaves (filtro en frecuencia)."""
    # Con relleno de ceros: si no, el filtro «da la vuelta» y el comienzo suena al final.
    largo = len(senal)
    n = 1 << int(np.ceil(np.log2(largo * 2 + 1)))
    espectro = np.fft.rfft(senal, n)
    f = np.fft.rfftfreq(n, 1.0 / FRECUENCIA)
    ganancia = np.ones_like(f)
    if bajo > 0:
        ganancia *= 1.0 / (1.0 + (bajo / np.maximum(f, 1.0)) ** (2 * pendiente))
    if alto is not None:
        ganancia *= 1.0 / (1.0 + (f / alto) ** (2 * pendiente))
    return np.fft.irfft(espectro * ganancia, n)[:largo]


def caida(segundos, duracion, ataque=0.002):
    """Envolvente: sube en «ataque» y cae exponencialmente (a 1/1000 en «duracion»)."""
    t = tiempo(segundos)
    subida = np.clip(t / max(ataque, 1e-6), 0.0, 1.0)
    return subida * np.exp(-t * 6.9 / duracion)


def barrido(segundos, desde, hasta, curva=1.0):
    """Un seno que va de «desde» a «hasta» Hz."""
    t = tiempo(segundos)
    p = (t / segundos) ** curva
    f = desde + (hasta - desde) * p
    return np.sin(2 * np.pi * np.cumsum(f) / FRECUENCIA)


def mezclar(*partes, largo=None):
    largo = largo or max(len(p) for p in partes)
    salida = np.zeros(largo)
    for p in partes:
        salida[: len(p)] += p[:largo]
    return salida


def en(segundo, senal, largo):
    """Pone «senal» empezando en «segundo» dentro de un silencio de «largo» muestras."""
    salida = np.zeros(largo)
    i = max(0, int(segundo * FRECUENCIA))
    n = min(len(senal), largo - i)
    if n > 0:
        salida[i : i + n] = senal[:n]
    return salida


def eco(senal, segundos=0.6, fuerza=0.25):
    """Una cola de ambiente: el sonido repetido muchas veces, cada vez más bajo y opaco."""
    largo = len(senal) + int(segundos * FRECUENCIA)
    salida = np.zeros(largo)
    salida[: len(senal)] += senal
    for k, retardo in enumerate([0.031, 0.047, 0.071, 0.097, 0.13, 0.17, 0.23]):
        i = int(retardo * FRECUENCIA)
        copia = filtrar(senal, alto=2500 / (1 + k * 0.4)) * fuerza * (0.75 ** k)
        salida[i : i + len(copia)] += copia
    return salida


def saturar(senal, cuanto=2.0):
    return np.tanh(senal * cuanto) / np.tanh(cuanto)


def guardar(nombre, senal, pico=0.89):
    senal = senal - np.mean(senal)
    # Unos milisegundos de entrada y salida suaves, para que no haga clic.
    borde = int(0.004 * FRECUENCIA)
    senal[:borde] *= np.linspace(0, 1, borde)
    senal[-borde * 4:] *= np.linspace(1, 0, borde * 4)
    senal = senal / (np.max(np.abs(senal)) + 1e-9) * pico
    # Fuera la cola que ya no se oye (bajo -60 dB), dejando 50 ms.
    oye = np.nonzero(np.abs(senal) > 0.001)[0]
    if len(oye):
        fin = min(len(senal), oye[-1] + int(0.05 * FRECUENCIA))
        senal = senal[:fin] * np.concatenate([np.ones(max(0, fin - borde * 4)), np.linspace(1, 0, min(fin, borde * 4))])
    datos = (senal * 32767).astype("<i2")
    CARPETA.mkdir(parents=True, exist_ok=True)
    with wave.open(str(CARPETA / f"{nombre}.wav"), "wb") as archivo:
        archivo.setnchannels(1)
        archivo.setsampwidth(2)
        archivo.setframerate(FRECUENCIA)
        archivo.writeframes(datos.tobytes())
    print(f"{nombre}.wav  {len(senal) / FRECUENCIA:.2f} s")


# --- Efectos --------------------------------------------------------------------------

def fusil():
    """Un disparo de fusil: chasquido seco, golpe grave corto y eco de campo."""
    d = 0.35
    chasquido = filtrar(ruido(d), 900, 7000) * caida(d, 0.05, 0.0005)
    golpe = barrido(d, 180, 70, 0.5) * caida(d, 0.09) * 0.8
    cuerpo = filtrar(ruido(d), 150, 1200) * caida(d, 0.16) * 0.5
    return eco(saturar(mezclar(chasquido, golpe, cuerpo), 2.5), 0.7, 0.3)


def canon():
    """Cañón de tanque: estampido grave con chasquido y retumbo."""
    d = 1.2
    chasquido = filtrar(ruido(d), 600, 5000) * caida(d, 0.06, 0.0005) * 0.8
    estampido = barrido(d, 120, 38, 0.4) * caida(d, 0.45) * 1.3
    retumbo = filtrar(ruido(d), 30, 420) * caida(d, 0.9, 0.01) * 1.6
    return eco(saturar(mezclar(chasquido, estampido, retumbo), 3.0), 0.9, 0.35)


def obus():
    """Obús de artillería al disparar: más grande y más largo que el cañón."""
    d = 1.8
    chasquido = filtrar(ruido(d), 400, 4000) * caida(d, 0.09, 0.0005)
    estampido = barrido(d, 95, 30, 0.35) * caida(d, 0.7) * 1.5
    retumbo = filtrar(ruido(d), 25, 300) * caida(d, 1.4, 0.02) * 2.0
    return eco(saturar(mezclar(chasquido, estampido, retumbo), 3.0), 1.2, 0.4)


def silbido():
    """El proyectil de artillería en el aire: un silbido que baja."""
    d = 0.5
    t = tiempo(d)
    vibrato = 1.0 + 0.012 * np.sin(2 * np.pi * 9 * t)
    tono = np.sin(2 * np.pi * np.cumsum((1900 - 900 * (t / d) ** 1.3) * vibrato) / FRECUENCIA)
    aire = filtrar(ruido(d), 1500, 5000) * 0.15
    envolvente = np.clip(t / 0.12, 0, 1) * np.clip((d - t) / 0.03, 0, 1)
    return (tono * 0.5 + aire) * envolvente


def explosion(grande=False):
    """Explosión: golpe, retumbo largo y tierra que cae (chasquiditos)."""
    d = 2.2 if grande else 1.4
    golpe = filtrar(ruido(d), 40, 3000) * caida(d, 0.12, 0.001) * 1.2
    grave = barrido(d, 70 if grande else 90, 28, 0.5) * caida(d, 0.8 if grande else 0.5) * 1.4
    retumbo = filtrar(ruido(d), 20, 500 if grande else 700) * caida(d, 1.6 if grande else 1.0, 0.015) * 2.2
    tierra = np.zeros(int(d * FRECUENCIA))
    for _ in range(60 if grande else 35):
        inicio = azar.uniform(0.08, d * 0.7)
        trozo = filtrar(ruido(0.03), 1500, 6000) * caida(0.03, 0.02, 0.0003) * azar.uniform(0.05, 0.2)
        tierra += en(inicio, trozo, len(tierra)) * np.exp(-inicio * 2.2)
    return eco(saturar(mezclar(golpe, grave, retumbo, tierra), 2.5), 1.0, 0.35)


def destruida():
    """Una unidad destruida: explosión con metal que cruje y se apaga."""
    base = explosion(False)
    d = 1.4
    crujido = np.zeros(int(d * FRECUENCIA))
    for f in [310, 467, 733, 1090]:
        crujido += barrido(d, f, f * 0.82, 1.0) * caida(d, 0.9, 0.02) * 0.12
    return mezclar(base, en(0.12, crujido, len(base)))


def galope():
    """Caballería al galope: cascos en grupos de tres sobre tierra."""
    d = 0.9
    largo = int(d * FRECUENCIA)
    salida = np.zeros(largo)
    for grupo in range(4):
        for k, separacion in enumerate([0.0, 0.07, 0.13]):
            inicio = grupo * 0.21 + separacion + azar.uniform(-0.008, 0.008)
            casco = filtrar(ruido(0.08), 90, 1400) * caida(0.08, 0.05, 0.001)
            casco += barrido(0.08, 160, 90) * caida(0.08, 0.04) * 0.7
            salida += en(inicio, casco * (0.8 + 0.2 * (k == 0)), largo)
    return eco(salida, 0.3, 0.2)


def sable():
    """Choque de metal (sables, lanzas): golpe agudo con resonancias que no son armónicas."""
    d = 0.9
    golpe = filtrar(ruido(d), 2000, 9000) * caida(d, 0.02, 0.0003)
    resonancia = np.zeros(int(d * FRECUENCIA))
    for f, fuerza, dura in [(1180, 1.0, 0.6), (1873, 0.7, 0.45), (2647, 0.5, 0.35), (3911, 0.35, 0.25), (5230, 0.2, 0.15)]:
        resonancia += np.sin(2 * np.pi * f * tiempo(d)) * caida(d, dura, 0.0005) * fuerza
    return eco(mezclar(golpe, resonancia * 0.5), 0.5, 0.2)


def pasos():
    """Infantería marchando una casilla: botas sobre tierra."""
    d = 0.6
    largo = int(d * FRECUENCIA)
    salida = np.zeros(largo)
    for k in range(4):
        inicio = k * 0.15 + azar.uniform(-0.01, 0.01)
        paso = filtrar(ruido(0.1), 120, 2500) * caida(0.1, 0.07, 0.002)
        paso += filtrar(ruido(0.1), 2500, 6000) * caida(0.1, 0.03, 0.001) * 0.25
        salida += en(inicio, paso * (1.0 if k % 2 == 0 else 0.8), largo)
    return salida


def orugas():
    """Tanque o artillería moviéndose una casilla: motor y orugas que traquetean."""
    d = 0.7
    t = tiempo(d)
    motor = filtrar(ruido(d), 30, 220) * (1.0 + 0.4 * np.sin(2 * np.pi * 23 * t)) * 1.5
    motor += np.sin(2 * np.pi * 46 * t + 0.6 * np.sin(2 * np.pi * 3 * t)) * 0.35
    traqueteo = np.zeros(len(t))
    for k in range(int(d / 0.045)):
        clac = filtrar(ruido(0.03), 800, 4000) * caida(0.03, 0.015, 0.0005) * azar.uniform(0.15, 0.3)
        traqueteo += en(k * 0.045, clac, len(t))
    envolvente = np.clip(t / 0.08, 0, 1) * np.clip((d - t) / 0.12, 0, 1)
    return saturar(motor + traqueteo, 1.5) * envolvente


def clic():
    """Botón de la interfaz: un clic metálico corto."""
    d = 0.08
    golpe = filtrar(ruido(d), 1500, 7000) * caida(d, 0.012, 0.0003)
    tono = np.sin(2 * np.pi * 1450 * tiempo(d)) * caida(d, 0.03, 0.0005) * 0.4
    return mezclar(golpe, tono)


def impacto():
    """Un tiro que pega cerca: polvo y tierra levantada."""
    d = 0.4
    golpe = filtrar(ruido(d), 100, 2500) * caida(d, 0.1, 0.001)
    grave = barrido(d, 110, 60) * caida(d, 0.12) * 0.6
    return eco(mezclar(golpe, grave), 0.3, 0.2)


def aviones():
    """Una escuadrilla que pasa en picada: motores que suben y bajan, y un silbido que cae."""
    d = 2.4
    t = tiempo(d)
    # Cerca de la mitad pasan por encima: más fuerte y el tono baja (efecto Doppler).
    cerca = np.exp(-((t - 1.1) / 0.55) ** 2)
    tono = 1.0 + 0.18 * np.tanh((1.1 - t) / 0.3)
    motores = np.zeros(len(t))
    for base in (88.0, 93.0, 97.5):
        fase = 2 * np.pi * np.cumsum(base * tono) / FRECUENCIA
        motores += np.sign(np.sin(fase)) * 0.25 + np.sin(2 * fase) * 0.2
    motores = filtrar(motores, 60, 900)
    rumor = filtrar(ruido(d), 80, 1200) * 0.6
    picada = barrido(d, 900, 420, 1.3) * np.clip((t - 0.5) / 0.4, 0, 1) * np.clip((1.9 - t) / 0.4, 0, 1) * 0.18
    envolvente = (0.25 + 0.75 * cerca) * np.clip(t / 0.3, 0, 1) * np.clip((d - t) / 0.5, 0, 1)
    return saturar((motores + rumor) * envolvente + picada, 1.4)


if __name__ == "__main__":
    guardar("fusil", fusil())
    guardar("canon", canon())
    guardar("obus", obus())
    guardar("silbido", silbido(), 0.6)
    guardar("explosion", explosion(False))
    guardar("explosion_grande", explosion(True))
    guardar("destruida", destruida())
    guardar("galope", galope())
    guardar("sable", sable(), 0.6)
    guardar("pasos", pasos(), 0.55)
    guardar("orugas", orugas(), 0.6)
    guardar("clic", clic(), 0.5)
    guardar("impacto", impacto(), 0.7)
    guardar("aviones", aviones(), 0.6)
