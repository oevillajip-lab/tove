#!/usr/bin/env python3
"""Gorgoteo manso del río ("glu, glu, glu") hecho por código -> sonidos/rio_manso.ogg, en bucle.

Un rumor de agua muy bajo y, cada tanto, una tanda de burbujas que suben de tono.
Uso: python3 herramientas/crear_rio_manso.py   (necesita numpy y ffmpeg)
"""
import subprocess

import numpy as np

SR, DURA = 44100, 16
N = SR * DURA
rng = np.random.default_rng(7)
t = np.arange(N) / SR


def rumor(bajo, alto):
    f = np.fft.rfft(rng.normal(size=N))
    fr = np.maximum(np.fft.rfftfreq(N, 1 / SR), 1)
    f *= np.exp(-((np.log(fr) - np.log((bajo * alto) ** 0.5)) / np.log((alto / bajo) ** 0.5)) ** 2)
    y = np.fft.irfft(f, N)
    return y / np.abs(y).max()


x = 0.10 * rumor(180, 700) * (0.7 + 0.3 * np.sin(2 * np.pi * t * 3 / DURA))
x += 0.035 * rumor(900, 2600) * (0.6 + 0.4 * np.sin(2 * np.pi * t * 5 / DURA + 1))
cuando = 0.0
while cuando < DURA:
    for k in range(rng.integers(2, 6)):          # una tanda: glu, glu, glu
        dura = rng.uniform(0.05, 0.12)
        s = np.arange(int(dura * SR)) / SR
        tono = rng.uniform(260, 620) * (1 + rng.uniform(0.5, 1.1) * (s / dura) ** 1.5)
        b = np.sin(2 * np.pi * np.cumsum(tono) / SR) * np.exp(-s / (dura * 0.35)) * np.minimum(1, s / 0.004)
        i = (int((cuando + k * rng.uniform(0.10, 0.17)) * SR) + np.arange(len(s))) % N
        x[i] += b * rng.uniform(0.10, 0.30)
    cuando += rng.uniform(0.5, 1.5)
for d, g in ((0.031, 0.3), (0.067, 0.2), (0.113, 0.12)):   # eco corto (circular: el bucle no se nota)
    x += g * np.roll(x, int(d * SR))
x = (x / np.abs(x).max() * 0.6 * 32767).astype("<i2")
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
                "-c:a", "libvorbis", "-q:a", "3", "sonidos/rio_manso.ogg"], input=x.tobytes(), check=True)
