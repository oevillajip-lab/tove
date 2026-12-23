#!/usr/bin/env python3
"""Prepara los sonidos del juego desde fuentes/sonidos/ hacia sonidos/ (ogg, mono).

Todo queda unificado: mismo formato, ruido limpiado, volumen controlado por tipo
(fondos bajos, golpes más presentes) y sin silencios largos al principio o al final.
Los pasos se cortan solos en golpes sueltos (paso_tierra_1, _2, ...) para que nunca
suenen iguales seguidos.

Uso: python3 herramientas/preparar_sonidos.py
"""
import os
import subprocess

import numpy as np

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FUENTE = os.path.join(RAIZ, "fuentes/sonidos")
DESTINO = os.path.join(RAIZ, "sonidos")
TASA = 32000

# nombre: (archivo fuente, filtros extra, sonoridad objetivo LUFS, recorte [desde, duración] o None)
SUELTOS = {
    "jaguar_rugido": ("730f35f1-jaguar-1.mp3", "highpass=f=60", -15, None),
    "arbol_cae": ("37715daa-nematoki-falling-tree-in-woods-390782.mp3", "highpass=f=40", -15, None),
    "motosierra_lejos": ("37d3e541-freesound_community-chain-saw-1-27480.mp3", "highpass=f=200,lowpass=f=2500", -27, [2, 12]),
    "chapuzon": ("9ad8959a-freesound_community-27-chapuzon-agua-splashdown-46950.mp3", "highpass=f=80,afade=t=out:st=0.9:d=0.5", -17, [0, 1.4]),   # solo el golpe: después no queda sonando
    "urutau_canto": ("urutau_canto_2.m4a", "highpass=f=120,afade=t=in:d=0.05", -16, None),   # el canto que grabó Oscar, entero
    "ave_1": ("f9bd69f8-FDownload.app-967281269583615-320kbps.mp3", "highpass=f=300", -20, [0, 10]),
    "ave_2": ("08e18130-pirincho.mp3", "highpass=f=300", -20, None),
    "caraya_aullido": ("caraya_aullido.m4a", "highpass=f=70,afade=t=in:d=0.1,afade=t=out:st=5.4:d=0.6", -15, None),   # el que mandó Oscar
    "hojas": ("5137f1af-tanweraman-leaves-rustling-2-329002.mp3", "highpass=f=150", -22, None),
}
FONDOS = {   # se repiten sin corte (el juego sube y baja su volumen)
    "selva_noche": ("6b113a62-freesound_community-night-ambience-17064.mp3", "highpass=f=80", -24, [20, 64]),
    "aves": ("a5e9d555-dany_photo-forestbirds-319791.mp3", "highpass=f=200", -25, [0, 60]),
}
GOLPES = {   # se cortan en golpes sueltos
    "paso_tierra": ("3e29f80e-freesound_community-footsteps-forest-67357.mp3", "highpass=f=90,lowpass=f=8000", 8, 0.32),
    "paso_agua": ("ccfab38e-freesound_community-walking-on-a-wet-surface-41742.mp3", "highpass=f=90", 6, 0.38),
    "pecari_grunido": ("62fc718e-magiaz-porco1-326305.mp3", "asetrate=44100*0.86,aresample=44100,highpass=f=70", 3, 0.9),
    "pecari_alarma": ("d3b3066d-kuzu420-oink-oink-228771.mp3", "asetrate=44100*0.9,aresample=44100,highpass=f=90", 4, 0.8),
}


def ffmpeg(*args):
    subprocess.run(["ffmpeg", "-v", "error", "-y", *args], check=True)


def ogg(entrada, salida, filtros, lufs, recorte=None, extra=""):
    antes = ["-ss", str(recorte[0]), "-t", str(recorte[1])] if recorte else []
    cadena = f"{filtros},afftdn=nf=-42,silenceremove=start_periods=1:start_threshold=-50dB,areverse,silenceremove=start_periods=1:start_threshold=-50dB,areverse,loudnorm=I={lufs}:TP=-2{extra}"
    ffmpeg(*antes, "-i", entrada, "-ac", "1", "-ar", str(TASA), "-af", cadena, "/tmp/_snd.wav")
    pico = subprocess.run(["ffmpeg", "-i", "/tmp/_snd.wav", "-af", "volumedetect", "-f", "null", "-"],
                          capture_output=True, text=True).stderr
    maximo = float(pico.split("max_volume:")[1].split("dB")[0])
    baja = min(0.0, -2.0 - maximo)   # nunca satura: el pico queda en -2 dB como mucho
    ffmpeg("-i", "/tmp/_snd.wav", "-af", f"volume={baja}dB", "-c:a", "libvorbis", "-q:a", "4", salida)


def leer(archivo, filtros):
    crudo = subprocess.run(["ffmpeg", "-v", "error", "-i", archivo, "-ac", "1", "-ar", str(TASA), "-af", filtros,
                            "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(crudo, np.float32)


def golpes(nombre, archivo, filtros, cuantos, largo):
    """Busca los golpes más claros (picos de energía separados) y guarda cada uno suelto."""
    x = leer(archivo, filtros)
    ventana = int(TASA * 0.02)
    energia = np.sqrt(np.convolve(x * x, np.ones(ventana) / ventana, mode="same"))
    sep = int(TASA * max(0.25, largo * 0.8))
    picos = []
    for i in np.argsort(energia)[::-1]:
        if all(abs(i - p) > sep for p in picos):
            picos.append(i)
        if len(picos) >= cuantos:
            break
    for k, p in enumerate(sorted(picos), 1):
        ini = max(0, p - int(TASA * 0.06))
        pedazo = x[ini:ini + int(TASA * largo)].copy()
        n = len(pedazo)
        caida = np.ones(n)
        f = int(TASA * 0.012)
        caida[:f] = np.linspace(0, 1, f)
        caida[-int(n * 0.4):] = np.linspace(1, 0, int(n * 0.4)) ** 1.5
        pedazo *= caida
        pedazo *= 0.5 / max(1e-6, np.abs(pedazo).max())   # todos al mismo volumen
        tmp = f"/tmp/{nombre}_{k}.f32"
        pedazo.astype(np.float32).tofile(tmp)
        ffmpeg("-f", "f32le", "-ar", str(TASA), "-ac", "1", "-i", tmp, "-af", "afftdn=nf=-40",
               "-c:a", "libvorbis", "-q:a", "4", os.path.join(DESTINO, f"{nombre}_{k}.ogg"))
        os.remove(tmp)
    print(f"{nombre}: {len(picos)} golpes")


VOCES = {   # las voces de los hombres: el archivo dice cuándo suenan
    "hombres_lejos": "88a80fbb-Cuando_lo_ve_de_lejos.m4a",
    "hombres_encuentran": "c5cd676e-Cuando_le_encuentra_y_se_acerca.m4a",
    "hombres_se_quedan": "505cf53b-Cuando_se_acercan_y_luego_se_quedan.m4a",
    "hombres_se_pierde": "44255996-Como_se_va_a_perder_de_nosotros_aqu_.m4a",
    "hombres_que_le_pasa": "91302648-Que_le_pasa_a_este_ni_o.m4a",
}


def voces():
    """Limpias, con cuerpo y bajos, un poco más graves (no suenan a una voz grabada en el
    teléfono), en estéreo abierto y con el eco del monte. Quedan bajas: se notan con auriculares."""
    for nombre, archivo in VOCES.items():
        cadena = (
            "[0]highpass=f=85,afftdn=nf=-40:nr=18,"
            "asetrate=44100*0.93,aresample=44100,atempo=1.075,"            # un poco más grave, mismo ritmo
            "equalizer=f=140:t=q:w=1:g=4,equalizer=f=320:t=q:w=1.4:g=-2,"   # cuerpo y bajos, sin barro
            "equalizer=f=2800:t=q:w=1.2:g=1.5,lowpass=f=7000,"
            "acompressor=threshold=-24dB:ratio=3:attack=10:release=150,"
            "silenceremove=start_periods=1:start_threshold=-48dB,areverse,silenceremove=start_periods=1:start_threshold=-48dB,areverse,"
            "asplit=2[a][b];"
            "[b]adelay=14,equalizer=f=1200:t=q:w=1:g=-2[b2];"                 # el otro oído, apenas corrido: estéreo
            "[a][b2]join=inputs=2:channel_layout=stereo,"
            "aecho=0.8:0.45:110|240:0.2|0.12,"                               # el eco del monte
            "afade=t=in:d=0.03,areverse,afade=t=in:d=0.25,areverse,"
            "loudnorm=I=-21:TP=-3"
        )
        ffmpeg("-i", os.path.join(FUENTE, archivo), "-filter_complex", cadena, "-ar", "44100",
               "-c:a", "libvorbis", "-q:a", "5", os.path.join(DESTINO, nombre + ".ogg"))
        print(nombre, "(estéreo)")


def inventados():
    """Los que faltan, armados con lo que hay."""
    hojas = os.path.join(DESTINO, "hojas.ogg")
    arbol = os.path.join(FUENTE, "37715daa-nematoki-falling-tree-in-woods-390782.mp3")
    # rama que cede: el crujido del principio del árbol que cae, corto y más agudo
    ffmpeg("-t", "1.4", "-i", arbol, "-ac", "1", "-ar", str(TASA),
           "-af", "asetrate=32000*1.25,aresample=32000,highpass=f=300,afade=t=out:st=0.9:d=0.5,loudnorm=I=-22:TP=-3",
           "-c:a", "libvorbis", "-q:a", "4", os.path.join(DESTINO, "rama_cruje.ogg"))
    # liana: el mismo crujido, más lento y grave
    ffmpeg("-t", "1.6", "-i", arbol, "-ac", "1", "-ar", str(TASA),
           "-af", "asetrate=32000*0.8,aresample=32000,highpass=f=150,lowpass=f=3000,afade=t=out:st=1.0:d=0.6,loudnorm=I=-24:TP=-3",
           "-c:a", "libvorbis", "-q:a", "4", os.path.join(DESTINO, "liana.ogg"))
    # aterrizar: hojas cortas con un golpe grave debajo
    ffmpeg("-i", hojas, "-f", "lavfi", "-t", "0.25", "-i", "sine=f=55:sample_rate=32000",
           "-filter_complex", "[1]afade=t=out:d=0.25,volume=0.6[g];[0]atrim=0:0.6[h];[h][g]amix=inputs=2:normalize=0,loudnorm=I=-20:TP=-3",
           "-ac", "1", "-c:a", "libvorbis", "-q:a", "4", os.path.join(DESTINO, "aterrizar.ogg"))
    # captura: la selva al revés, ahogada y con eco (el lavado gris)
    ffmpeg("-t", "4", "-i", os.path.join(DESTINO, "selva_siesta.ogg"), "-ac", "1",
           "-af", "areverse,lowpass=f=900,aecho=0.8:0.7:400|700:0.4|0.3,afade=t=in:d=1.2,afade=t=out:st=2.6:d=1.4,loudnorm=I=-20:TP=-3",
           "-c:a", "libvorbis", "-q:a", "4", os.path.join(DESTINO, "captura.ogg"))
    print("inventados: rama_cruje, liana, aterrizar, captura")


def gritos_de_mitos():
    """Los mitos gigantes, armados con animales de verdad mucho más graves y lentos."""
    pirincho, jaguar, caraya = (os.path.join(FUENTE, f) for f in
                                ("08e18130-pirincho.mp3", "730f35f1-jaguar-1.mp3", "caraya_aullido.m4a"))
    fin = "alimiter=limit=0.8,loudnorm=I=-16:TP=-2[s]"
    # Mbói Tu'ĩ, cabeza de loro: dos gritos de pirincho, con el mismo una octava más abajo y un gruñido debajo
    ffmpeg("-ss", "1.35", "-t", "1.5", "-i", pirincho, "-ss", "0.3", "-t", "1.2", "-i", jaguar, "-filter_complex",
           "[0]aformat=channel_layouts=mono,aresample=44100,highpass=f=900,asplit[a][b];"
           "[a]asetrate=44100*0.42,aresample=32000,atempo=1.3[a2];"
           "[b]asetrate=44100*0.21,aresample=32000,atempo=2.0,atempo=1.3,volume=1.5[b2];"
           "[1]aformat=channel_layouts=mono,aresample=44100,asetrate=44100*0.5,aresample=32000,volume=1.1[c];"
           "[a2][b2][c]amix=inputs=3:normalize=0:duration=longest,lowpass=f=5000,aecho=0.8:0.5:170|330:0.25|0.14,"
           "afade=t=in:d=0.03," + fin,
           "-map", "[s]", "-ar", str(TASA), "-c:a", "libvorbis", "-q:a", "4", os.path.join(DESTINO, "mboi_grito.ogg"))
    # Moñái: rugido de jaguar a media velocidad y el aullido del carayá muy grave, con el eco de la cueva
    ffmpeg("-ss", "0.3", "-t", "1.5", "-i", jaguar, "-ss", "0.5", "-t", "1.35", "-i", caraya, "-filter_complex",
           "[0]aformat=channel_layouts=mono,aresample=44100,asplit[a][b];[a]asetrate=44100*0.6,aresample=32000[a2];"
           "[b]asetrate=44100*0.36,aresample=32000,atempo=1.6,volume=1.6[b2];"
           "[1]aformat=channel_layouts=mono,aresample=44100,asetrate=44100*0.55,aresample=32000,volume=0.9[c];"
           "[a2][b2][c]amix=inputs=3:normalize=0:duration=longest,equalizer=f=110:t=q:w=1:g=5,lowpass=f=4200,"
           "afade=t=in:d=0.12,afade=t=out:st=2.0:d=0.6,apad=pad_dur=1.6,aecho=0.8:0.6:210|430|760:0.35|0.24|0.15," + fin,
           "-map", "[s]", "-ar", str(TASA), "-c:a", "libvorbis", "-q:a", "4", os.path.join(DESTINO, "monai_rugido.ogg"))
    print("mboi_grito, monai_rugido")


def main():
    os.makedirs(DESTINO, exist_ok=True)
    for n, (f, filt, lufs, rec) in SUELTOS.items():
        ogg(os.path.join(FUENTE, f), os.path.join(DESTINO, n + ".ogg"), filt, lufs, rec)
        print(n)
    for n, (f, filt, lufs, rec) in FONDOS.items():
        ogg(os.path.join(FUENTE, f), os.path.join(DESTINO, n + ".ogg"), filt, lufs, rec, ",afade=t=in:d=3,afade=t=out:st=%d:d=3" % (rec[1] - 3))
        print(n)
    for n, (f, filt, cuantos, largo) in GOLPES.items():
        golpes(n, os.path.join(FUENTE, f), filt, cuantos, largo)
    inventados()
    gritos_de_mitos()
    voces()


if __name__ == "__main__":
    main()
