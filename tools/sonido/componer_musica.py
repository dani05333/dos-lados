"""Compone la música del juego con numpy: marchas militares de banda (metales y tambores).

Todo es original (melodías escritas aquí, sonidos sintetizados): se puede usar libremente (CC0).
Escribe archivos .ogg en game/assets/sonido/musica/ (hace falta ffmpeg con libvorbis):

    inicio.ogg       marcha en si bemol mayor, para el inicio y el mapa (se repite sin corte)
    batalla.ogg      marcha en re menor, más rápida y con más tambor
    laboratorio.ogg  pieza tranquila, metales suaves y un redoble lejano
    victoria.ogg     fanfarria corta
    derrota.ogg      frase corta y triste

Correr:  python3 tools/sonido/componer_musica.py   (tarda alrededor de un minuto)
"""

import os
import subprocess
import tempfile
import wave

import numpy as np

SR = 44100
AZAR = np.random.default_rng(1939)
CARPETA = os.path.join(os.path.dirname(__file__), "..", "..", "game", "assets", "sonido", "musica")

NOTAS = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6,
         "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


# --- Notas y acordes -------------------------------------------------------------------

def midi(nombre):
    """«Bb4» → 70."""
    letra = nombre[:-1]
    return 12 * (int(nombre[-1]) + 1) + NOTAS[letra]


def hz(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


def frase(texto):
    """«Bb4:1 D5:.75 r:.5» → [(midi o None, pulsos), ...]."""
    salida = []
    for parte in texto.split():
        nota, dur = parte.split(":")
        salida.append((None if nota == "r" else midi(nota), float(dur)))
    return salida


def acorde(nombre):
    """«Bb», «Gm», «F7», «Cm7» → (raíz midi en octava 2, [intervalos])."""
    raiz = nombre[0] + (nombre[1] if len(nombre) > 1 and nombre[1] in "b#" else "")
    resto = nombre[len(raiz):]
    terceras = [0, 3, 7] if resto.startswith("m") else [0, 4, 7]
    if resto.endswith("7"):
        terceras = terceras + [10]
    return 12 * 3 + NOTAS[raiz], terceras


# --- Instrumentos ----------------------------------------------------------------------

def metal(f, dur, fuerza=0.8, brillo=1.0, ataque=0.025, salida=0.09, vibrato=0.004, voces=3):
    """Un metal (trompeta, corno o tuba): armónicos que se encienden más cuanto más fuerte suena."""
    n = int((dur + salida) * SR)
    t = np.arange(n) / SR
    env = np.ones(n)
    a = max(1, int(ataque * SR))
    env[:a] = np.linspace(0, 1, a) ** 1.5
    # El «golpe» de lengua al empezar: un poco más fuerte y después se asienta.
    env *= 1.0 + 0.25 * np.exp(-np.maximum(t - ataque, 0) / 0.06) * (t >= ataque)
    corte = int(dur * SR)
    if corte < n:
        env[corte:] *= np.exp(-(t[corte:] - dur) / (salida / 3.0))
    env *= fuerza
    vib = 1.0 + vibrato * np.sin(2 * np.pi * 5.2 * t) * np.clip((t - 0.25) / 0.3, 0, 1)
    out = np.zeros(n)
    for v in range(voces):
        desafine = 2 ** ((v - (voces - 1) / 2) * 5 / 1200.0)
        fase = 2 * np.pi * np.cumsum(f * desafine * vib) / SR + AZAR.uniform(0, 6.28)
        k = 1
        while f * k < 9000 and k <= 24:
            # Los armónicos altos aparecen solo cuando la nota suena fuerte (como un metal real).
            amp = (1.0 / k) * np.clip(env / max(fuerza, 1e-3), 0, 1.3) ** (0.4 + 0.32 * (k - 1) / brillo)
            out += amp * np.sin(k * fase)
            k += 1
    return out * env / voces


def tambor(golpe=1.0, cuerpo=185.0):
    """Redoblante: ruido brillante (bordonas) y un golpe de cuero."""
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    ruido = filtrar(AZAR.normal(0, 1, n), 1200, 9000) * np.exp(-t / 0.085)
    piel = np.sin(2 * np.pi * cuerpo * t * (1 + 0.3 * np.exp(-t / 0.01))) * np.exp(-t / 0.045)
    return golpe * (0.75 * ruido / (np.abs(ruido).max() + 1e-9) + 0.55 * piel)


def bombo(golpe=1.0):
    n = int(0.6 * SR)
    t = np.arange(n) / SR
    f = 52 + 45 * np.exp(-t / 0.04)
    cuerpo = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.28)
    golpe_ruido = filtrar(AZAR.normal(0, 1, n), 100, 1500) * np.exp(-t / 0.015) * 0.08
    return golpe * (cuerpo + golpe_ruido)


def platillo(golpe=1.0, largo=1.6):
    n = int(largo * SR)
    t = np.arange(n) / SR
    ruido = filtrar(AZAR.normal(0, 1, n), 3500, 15000)
    ruido /= np.abs(ruido).max() + 1e-9
    metalico = sum(np.sin(2 * np.pi * f * t + AZAR.uniform(0, 6)) for f in (527, 811, 1293, 1977, 3011)) / 5
    return golpe * (0.8 * ruido + 0.25 * metalico) * np.exp(-t / (largo / 4.0))


def timbal(f, golpe=1.0):
    n = int(1.2 * SR)
    t = np.arange(n) / SR
    s = np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 1.5 * t) * np.exp(-t / 0.2)
    return golpe * s * np.exp(-t / 0.45)


# --- Ayudas de sonido ------------------------------------------------------------------

def filtrar(x, bajo, alto):
    """Filtro de banda por FFT (con relleno de ceros para que no se dé la vuelta)."""
    largo = 1 << int(np.ceil(np.log2(2 * len(x))))
    espectro = np.fft.rfft(x, largo)
    f = np.fft.rfftfreq(largo, 1 / SR)
    curva = 1 / (1 + (bajo / np.maximum(f, 1)) ** 4) / (1 + (f / alto) ** 4)
    return np.fft.irfft(espectro * curva, largo)[: len(x)]


def poner(buf, x, inicio_seg, vol=1.0):
    """Suma «x» en «buf» desde «inicio_seg». Lo que se pasa del final da la vuelta al
    principio, para que la pieza se pueda repetir sin corte."""
    i = int(round(inicio_seg * SR)) % len(buf)
    fin = min(len(buf), i + len(x))
    buf[i:fin] += vol * x[: fin - i]
    resto = x[fin - i:]
    while len(resto):
        m = min(len(resto), len(buf))
        buf[:m] += vol * resto[:m]
        resto = resto[m:]


def sala(x, mojado=0.22, largo=1.8, circular=True):
    """Reverberación de sala: el sonido rebota y se apaga despacio."""
    n = int(largo * SR)
    t = np.arange(n) / SR
    ir = AZAR.normal(0, 1, n) * np.exp(-t / (largo / 5.5))
    ir = filtrar(ir, 120, 6000)
    ir[: int(0.012 * SR)] = 0
    ir /= np.sqrt(np.sum(ir ** 2))
    largo_fft = 1 << int(np.ceil(np.log2(len(x) + n)))
    cola = np.fft.irfft(np.fft.rfft(x, largo_fft) * np.fft.rfft(ir, largo_fft), largo_fft)[: len(x) + n]
    if circular:
        humedo = cola[: len(x)].copy()
        humedo[: n] += cola[len(x): len(x) + n]
    else:
        humedo = cola
        x = np.concatenate([x, np.zeros(n)])
    return x + mojado * humedo * 1.2


def terminar(x, pico=0.89):
    x = x - np.mean(x)
    x = np.tanh(1.3 * x / (np.abs(x).max() + 1e-9)) / np.tanh(1.3)
    return x * pico


def guardar_ogg(nombre, x, calidad=3):
    os.makedirs(CARPETA, exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        ruta_wav = tmp.name
    with wave.open(ruta_wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())
    destino = os.path.join(CARPETA, nombre + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", ruta_wav, "-c:a", "libvorbis",
                    "-q:a", str(calidad), destino], check=True)
    os.remove(ruta_wav)
    print(f"{nombre}.ogg: {len(x) / SR:.1f} s, {os.path.getsize(destino) / 1024:.0f} KB")


# --- La banda --------------------------------------------------------------------------

class Banda:
    """Va armando una pieza compás por compás."""

    def __init__(self, tempo, pulsos_por_compas, compases):
        self.pulso = 60.0 / tempo
        self.ppc = pulsos_por_compas
        self.buf = np.zeros(int(compases * pulsos_por_compas * self.pulso * SR))
        self.metales = np.zeros_like(self.buf)
        self.tambores = np.zeros_like(self.buf)

    def seg(self, compas, pulso=0.0):
        return (compas * self.ppc + pulso) * self.pulso

    def melodia(self, compas, notas, octava=0, fuerza=0.8, brillo=1.2, picado=0.82, voces=3):
        p = 0.0
        for m, d in notas:
            if m is not None:
                largo = d * self.pulso * (picado if d < 1 else 0.93)
                x = metal(hz(m + 12 * octava), largo, fuerza * AZAR.uniform(0.92, 1.05), brillo, voces=voces)
                poner(self.metales, x, self.seg(compas, p) + AZAR.normal(0, 0.004))
            p += d

    def oompah(self, compas, nombre, fuerza=0.5, contratiempo=True):
        """Tuba en el pulso (raíz y quinta) y cornos en el contratiempo («um-pa»)."""
        raiz, inter = acorde(nombre)
        for pulso in range(self.ppc):
            bajo = raiz - 12 + (7 if pulso % 2 else 0)
            x = metal(hz(bajo), self.pulso * 0.55, fuerza, brillo=0.7, voces=2, vibrato=0)
            poner(self.metales, x, self.seg(compas, pulso), 1.0)
            if contratiempo:
                for i in inter[:3]:
                    nota = raiz + 12 + i
                    while nota < 55:
                        nota += 12
                    x = metal(hz(nota), self.pulso * 0.32, fuerza * 0.45, brillo=0.6, voces=2, vibrato=0)
                    poner(self.metales, x, self.seg(compas, pulso + 0.5), 1.0)

    def colchon(self, compas, nombre, pulsos, fuerza=0.35):
        """Acorde largo y suave de cornos (para la pieza tranquila)."""
        raiz, inter = acorde(nombre)
        notas = [raiz - 12] + [raiz + 12 + i for i in inter[:3]]
        for nota in notas:
            x = metal(hz(nota), pulsos * self.pulso * 0.98, fuerza, brillo=0.45, ataque=0.35,
                      salida=0.6, vibrato=0.002, voces=3)
            poner(self.metales, x, self.seg(compas), 0.6 if nota < raiz else 1.0)

    def redoble(self, compas, golpes, fuerza=0.6, acentos=()):
        """«golpes»: pulsos del compás donde suena el redoblante."""
        for g in golpes:
            acento = 1.35 if g in acentos else 1.0
            poner(self.tambores, tambor(fuerza * acento * AZAR.uniform(0.85, 1.05)),
                  self.seg(compas, g) + AZAR.normal(0, 0.003))

    def rulo(self, compas, desde, hasta, fuerza=0.5, crecer=True):
        """Redoble rápido (fusas), que crece hasta el final."""
        n = int((hasta - desde) * 8)
        for i in range(n):
            vol = fuerza * (0.4 + 0.8 * i / max(n - 1, 1) if crecer else 1.0)
            poner(self.tambores, tambor(vol * AZAR.uniform(0.8, 1.0)), self.seg(compas, desde + i / 8))

    def golpe_bajo(self, compas, pulsos, fuerza=0.7, platillos=0.0):
        for p in pulsos:
            poner(self.tambores, bombo(fuerza), self.seg(compas, p))
            if platillos:
                poner(self.tambores, platillo(platillos, 0.7), self.seg(compas, p))

    def choque(self, compas, fuerza=0.5):
        poner(self.tambores, platillo(fuerza, 2.2), self.seg(compas))

    def mezclar(self, metales=1.0, tambores=0.55, mojado=0.22, largo_sala=1.8):
        mezcla = metales * self.metales / (np.abs(self.metales).max() + 1e-9)
        mezcla += tambores * self.tambores / (np.abs(self.tambores).max() + 1e-9)
        return terminar(sala(mezcla, mojado, largo_sala))


# --- Las piezas ------------------------------------------------------------------------

def marcha_inicio():
    """Marcha en si bemol mayor (2/4): A A' B A' y un trío más suave en mi bemol."""
    a = frase("Bb4:1 D5:.75 C5:.25 Bb4:.5 F4:.5 D4:.5 F4:.5 G4:.75 A4:.25 Bb4:.5 C5:.5 D5:1.5 r:.5 "
              "Eb5:1 D5:.75 C5:.25 Bb4:.5 G4:.5 Eb5:.5 D5:.5 C5:.75 Bb4:.25 A4:.5 C5:.5 F5:1.5 r:.5")
    a2 = frase("Bb4:1 D5:.75 C5:.25 Bb4:.5 F4:.5 D4:.5 F4:.5 G4:.75 A4:.25 Bb4:.5 C5:.5 D5:1.5 r:.5 "
               "Eb5:1 G5:.75 F5:.25 D5:.5 Bb4:.5 G4:.5 Eb5:.5 D5:.75 C5:.25 F4:.5 A4:.5 Bb4:1.5 r:.5")
    b = frase("G5:1 F5:.5 Eb5:.5 D5:1 C5:.5 Bb4:.5 A4:.5 Bb4:.5 C5:.5 D5:.5 Eb5:1.5 r:.5 "
              "F5:1 Eb5:.5 D5:.5 C5:1 Bb4:.5 A4:.5 G4:.5 A4:.5 Bb4:.5 C5:.5 F4:1.5 r:.5")
    trio = frase("G4:1.5 Ab4:.5 Bb4:1 Eb5:1 D5:.5 C5:.5 Bb4:.5 Ab4:.5 G4:2 "
                 "F4:1.5 G4:.5 Ab4:1 C5:1 Bb4:.5 Ab4:.5 G4:.5 F4:.5 Bb4:2 "
                 "G4:1.5 Ab4:.5 Bb4:1 Eb5:1 D5:.5 C5:.5 Bb4:.5 Ab4:.5 G4:2 "
                 "F4:1.5 G4:.5 Ab4:1 D5:1 C5:.5 Bb4:.5 Ab4:.5 F4:.5 Eb4:2")
    acordes_a = ["Bb", "Bb", "Cm", "Gm", "Eb", "Eb", "F", "F"]
    acordes_a2 = ["Bb", "Bb", "Cm", "Gm", "Eb", "Eb", "F7", "Bb"]
    acordes_b = ["Eb", "Bb", "F", "Cm", "Bb", "F", "Cm", "F"]
    acordes_trio = ["Eb", "Eb", "Bb", "Eb", "Bb7", "Ab", "Bb7", "Bb",
                    "Eb", "Eb", "Bb", "Eb", "Bb7", "Bb7", "Fm", "Eb"]
    partes = [(a, acordes_a, 0.85), (a2, acordes_a2, 0.85), (b, acordes_b, 0.9), (a2, acordes_a2, 0.95)]
    banda = Banda(tempo=112, pulsos_por_compas=2, compases=32 + 16)
    c = 0
    for mel, acs, fuerza in partes:
        banda.melodia(c, mel, fuerza=fuerza)
        if mel is b:
            banda.melodia(c, mel, octava=-1, fuerza=0.5, brillo=0.8, voces=2)
        banda.choque(c, 0.45)
        for i, ac in enumerate(acs):
            banda.oompah(c + i, ac, 0.5)
            banda.golpe_bajo(c + i, [0, 1], 0.6, platillos=0.06)
            if i % 4 == 3:
                banda.redoble(c + i, [0, 0.5], 0.55, acentos=(0,))
                banda.rulo(c + i, 1.0, 2.0, 0.5)
            else:
                banda.redoble(c + i, [0, 0.5, 0.75, 1.0, 1.5], 0.5, acentos=(0, 1.0))
        c += 8
    # Trío: melodía legato de cornos, más suave; el tambor solo marca.
    banda.melodia(c, trio, fuerza=0.65, brillo=0.8, picado=0.95)
    banda.melodia(c, trio, octava=-1, fuerza=0.3, brillo=0.6, voces=2)
    banda.choque(c, 0.3)
    for i, ac in enumerate(acordes_trio):
        banda.oompah(c + i, ac, 0.35)
        banda.golpe_bajo(c + i, [0], 0.45)
        banda.redoble(c + i, [1.0] if i % 4 != 3 else [], 0.3)
        if i % 8 == 7:
            banda.rulo(c + i, 0, 2.0, 0.45)
    return banda.mezclar(tambores=0.55)


def marcha_batalla():
    """Marcha en re menor, más rápida, con redoblante en semicorcheas y timbales."""
    a = frase("D4:.5 A4:.5 A4:.75 A4:.25 Bb4:.5 A4:.5 G4:.5 F4:.5 E4:.75 F4:.25 G4:.5 A4:.5 D4:1.5 r:.5 "
              "D5:.5 C5:.5 Bb4:.75 A4:.25 G4:.5 Bb4:.5 D5:.5 G4:.5 A4:.75 G4:.25 F4:.5 E4:.5 A4:1.5 r:.5")
    a2 = frase("D4:.5 A4:.5 A4:.75 A4:.25 Bb4:.5 A4:.5 G4:.5 F4:.5 E4:.75 F4:.25 G4:.5 A4:.5 D4:1.5 r:.5 "
               "D5:.5 F5:.5 E5:.75 D5:.25 C#5:.5 A4:.5 E5:.5 C#5:.5 D5:.75 E5:.25 F5:.5 E5:.5 D5:1.5 r:.5")
    b = frase("F5:1 C5:1 A4:.5 C5:.5 F5:.5 E5:.5 D5:1 Bb4:1 G4:.5 Bb4:.5 D5:.5 C5:.5 "
              "A4:1 F5:1 E5:.5 D5:.5 C#5:.5 B4:.5 A4:.5 B4:.5 C#5:.5 D5:.5 E5:1.5 r:.5")
    acordes_a = ["Dm", "Gm", "A7", "Dm", "Bb", "Gm", "A", "A"]
    acordes_a2 = ["Dm", "Gm", "A7", "Dm", "Dm", "A", "Dm", "Dm"]
    acordes_b = ["F", "F", "Bb", "Gm", "F", "A", "A", "A7"]
    banda = Banda(tempo=124, pulsos_por_compas=2, compases=64)
    c = 0
    for vuelta in range(2):
        for mel, acs in [(a, acordes_a), (a2, acordes_a2), (b, acordes_b), (a2, acordes_a2)]:
            octava = 1 if (vuelta == 1 and mel is b) else 0
            banda.melodia(c, mel, octava=octava, fuerza=0.9, brillo=1.4)
            banda.melodia(c, mel, octava=-1, fuerza=0.55, brillo=0.9, voces=2)
            banda.choque(c, 0.55)
            for i, ac in enumerate(acs):
                banda.oompah(c + i, ac, 0.6, contratiempo=(vuelta == 1 or mel is b))
                banda.golpe_bajo(c + i, [0, 1], 0.75)
                raiz, _ = acorde(ac)
                poner(banda.tambores, timbal(hz(raiz - 12 + 12), 0.5), banda.seg(c + i))
                if i % 4 == 3:
                    banda.rulo(c + i, 0.0, 2.0, 0.55)
                else:
                    banda.redoble(c + i, [0, .25, .5, .75, 1.0, 1.25, 1.5, 1.75], 0.45, acentos=(0, 0.75, 1.0, 1.5))
            c += 8
    return banda.mezclar(tambores=0.62, mojado=0.18)


def tranquila_laboratorio():
    """Pieza lenta (4/4): acordes suaves de cornos, una melodía de fliscorno y un redoble lejano."""
    acordes = ["Bb", "Gm", "Eb", "F", "Bb", "Eb", "Cm", "F7"]
    mel = frase("D5:2 C5:1 Bb4:1 Bb4:3 r:1 G4:2 Bb4:1 Eb5:1 C5:3 r:1 "
                "D5:2 F5:1 D5:1 Eb5:3 r:1 C5:1.5 Bb4:.5 A4:1 G4:1 F4:3 r:1")
    banda = Banda(tempo=70, pulsos_por_compas=4, compases=16)
    for vuelta in range(2):
        c = vuelta * 8
        for i, ac in enumerate(acordes):
            banda.colchon(c + i, ac, 4, 0.32)
            banda.golpe_bajo(c + i, [0], 0.25)
            if i % 2 == 1:
                banda.redoble(c + i, [3.0], 0.12)
        if vuelta == 1:
            banda.melodia(c, mel, fuerza=0.45, brillo=0.7, picado=0.95, voces=2)
        banda.rulo(c + 7, 2.0, 4.0, 0.12)
    return banda.mezclar(tambores=0.3, mojado=0.38, largo_sala=2.6)


def corta(notas_mel, acordes_pulsos, tempo, metales_fuerza, tambores_fn):
    """Pieza corta que no se repite: la sala se deja sonar al final."""
    pulso = 60.0 / tempo
    largo = sum(d for _, d in notas_mel)
    banda = Banda(tempo=tempo, pulsos_por_compas=1, compases=int(np.ceil(largo)) + 3)
    banda.melodia(0, notas_mel, fuerza=metales_fuerza, brillo=1.3, picado=0.9)
    for nombre, desde, durante in acordes_pulsos:
        raiz, inter = acorde(nombre)
        for nota in [raiz - 12] + [raiz + 12 + i for i in inter[:3]]:
            x = metal(hz(nota), durante * pulso, metales_fuerza * 0.5, brillo=0.8, voces=2)
            poner(banda.metales, x, desde * pulso)
    tambores_fn(banda)
    mezcla = banda.metales / np.abs(banda.metales).max() + 0.5 * banda.tambores / (np.abs(banda.tambores).max() + 1e-9)
    x = sala(mezcla, 0.25, 2.0, circular=False)
    # Se recorta el silencio del final.
    vivo = np.where(np.abs(x) > 0.002 * np.abs(x).max())[0]
    x = x[: vivo[-1] + 1]
    x[-int(0.3 * SR):] *= np.linspace(1, 0, int(0.3 * SR))
    return terminar(x)


def victoria():
    mel = frase("Bb4:.33 Bb4:.33 Bb4:.34 D5:1 Bb4:.33 D5:.33 F5:.34 Bb5:2.5")
    def tambores(b):
        b.rulo(0, 0, 1.0, 0.5)
        b.golpe_bajo(1, [0], 0.8)
        b.choque(2.0, 0.6)
        b.golpe_bajo(2, [0], 0.9)
        b.rulo(2, 0.5, 4.0, 0.35, crecer=False)
    return corta(mel, [("Bb", 0, 1), ("Eb", 1, 1), ("Bb", 2, 3)], 96, 0.9, tambores)


def derrota():
    mel = frase("A4:1 G4:.5 F4:.5 E4:1 F4:.5 E4:.5 D4:3")
    def tambores(b):
        b.redoble(0, [0], 0.3)
        b.redoble(2, [0], 0.25)
        b.golpe_bajo(4, [0], 0.5)
        poner(b.tambores, timbal(hz(38), 0.6), b.seg(4))
    return corta(mel, [("Dm", 0, 2), ("A7", 2, 2), ("Dm", 4, 3)], 66, 0.55, tambores)


if __name__ == "__main__":
    guardar_ogg("inicio", marcha_inicio())
    guardar_ogg("batalla", marcha_batalla())
    guardar_ogg("laboratorio", tranquila_laboratorio())
    guardar_ogg("victoria", victoria(), calidad=4)
    guardar_ogg("derrota", derrota(), calidad=4)
