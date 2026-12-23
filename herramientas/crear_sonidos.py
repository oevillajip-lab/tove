#!/usr/bin/env python3
"""Sonidos fabricados (no hay grabación): tropel de animales, terremoto y vendaval. Se repiten sin corte.
Uso: python3 herramientas/crear_sonidos.py [nombres]   -> sonidos/<nombre>.ogg"""
import os
import subprocess
import sys

import numpy as np

T = 32000
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
az = np.random.default_rng(5)


def ruido(n, f0, f1):
    """Ruido entre dos frecuencias, que empalma solo (se arma en el espectro)."""
    f = np.fft.rfftfreq(n, 1 / T)
    e = np.exp(1j * az.uniform(0, 2 * np.pi, len(f))) / np.maximum(f, 20) ** 0.5
    e *= 1 / (1 + (f0 / np.maximum(f, 1)) ** 4) / (1 + (f / f1) ** 4)
    s = np.fft.irfft(e, n)
    return s / np.abs(s).max()


def vaiven(n, veces, piso):
    """Una envolvente lenta que vuelve a donde empezó."""
    t = np.arange(n) / n * 2 * np.pi
    s = sum(np.sin(t * k + az.uniform(0, 6)) / k ** 0.5 for k in range(1, veces + 1))
    s = (s - s.min()) / (s.max() - s.min())
    return piso + (1 - piso) * s


def golpes(n, cuantos, f0, f1, dura, grano):
    s = np.zeros(n)
    m = int(T * dura * 5)
    t = np.arange(m) / T
    for _ in range(cuantos):
        g = np.sin(2 * np.pi * az.uniform(f0, f1) * t * np.exp(-t * 3)) + grano * az.normal(0, 1, m) * np.exp(-t / dura * 2)
        g *= np.exp(-t / (dura * az.uniform(0.6, 1.3))) * az.uniform(0.15, 1) ** 1.5
        s[(az.integers(n) + np.arange(m)) % n] += g
    return s / np.abs(s).max()


def tropel():
    n = T * 9
    return (golpes(n, 420, 48, 95, 0.05, 0.35) + 0.35 * golpes(n, 260, 120, 220, 0.02, 0.8) + 0.25 * ruido(n, 40, 160)) * vaiven(n, 7, 0.6)


def terremoto():
    n = T * 11
    return ruido(n, 24, 85) * vaiven(n, 6, 0.45) * 1.6 + 0.5 * golpes(n, 60, 35, 70, 0.16, 0.25) + 0.16 * ruido(n, 200, 900) * vaiven(n, 9, 0.1)


def vendaval():
    n = T * 12
    return 0.8 * ruido(n, 90, 320) * vaiven(n, 4, 0.5) + 0.5 * ruido(n, 380, 700) * vaiven(n, 6, 0.15) + 0.2 * ruido(n, 900, 2200) * vaiven(n, 8, 0.05)


for nombre in sys.argv[1:] or ["tropel", "terremoto", "vendaval"]:
    s = globals()[nombre]()
    s = np.tanh(s / np.sqrt((s ** 2).mean()) * 0.32)          # mismo volumen para todos, sin saturar
    datos = (s * 30000).astype(np.int16).tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(T), "-ac", "1", "-i", "-", "-c:a", "libvorbis",
                    "-q:a", "3", os.path.join(RAIZ, "sonidos", nombre + ".ogg")], input=datos, check=True)
    print(nombre, round(len(s) / T, 1), "s")
