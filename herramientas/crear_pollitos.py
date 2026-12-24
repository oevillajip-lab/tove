#!/usr/bin/env python3
"""El pío de un pollito -> sonidos/pollito_1..5.ogg. Hecho acá (no es una grabación): un silbido corto que sube de golpe y cae,
de unos 4 kHz a 2,9 kHz, con un poco de voz y un eco apenas. Si Oscar graba o pasa uno de verdad, reemplaza a estos.

    python3 herramientas/crear_pollitos.py
"""
import subprocess
import wave
from pathlib import Path

import numpy as np

SALE = Path(__file__).resolve().parent.parent / "sonidos"
TASA = 44100


def pio(r):
    dura = r.uniform(0.13, 0.19)
    t = np.linspace(0, 1, int(TASA * dura))
    alto, bajo = r.uniform(3900, 4400), r.uniform(2750, 3100)
    f = np.where(t < 0.16, 3300 + (alto - 3300) * (t / 0.16), alto + (bajo - alto) * np.clip((t - 0.16) / 0.84, 0, 1) ** 0.8)
    f = f * (1 + 0.012 * np.sin(2 * np.pi * 38 * t * dura))
    fase = 2 * np.pi * np.cumsum(f) / TASA
    s = np.sin(fase) + 0.22 * np.sin(2 * fase + 0.4) + 0.06 * np.sin(3 * fase)
    s *= np.minimum(1, t / 0.07) * (1 - t) ** 0.7 * (1 + 0.15 * np.sin(2 * np.pi * 55 * t * dura))
    out = np.zeros(int(TASA * 0.6))
    for atraso, cuanto in ((0, 1.0), (0.057, 0.13), (0.101, 0.07), (0.163, 0.035)):
        i = int(atraso * TASA)
        out[i:i + len(s)] += s * cuanto
    return out / np.abs(out).max() * 0.7


for k in range(5):
    tmp = Path(f"/tmp/pollito_{k + 1}.wav")
    with wave.open(str(tmp), "wb") as w:
        w.setnchannels(1), w.setsampwidth(2), w.setframerate(TASA)
        w.writeframes((pio(np.random.default_rng(70 + k)) * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(tmp), "-c:a", "libvorbis", "-q:a", "5", str(SALE / f"pollito_{k + 1}.ogg")], check=True)
    tmp.unlink()
