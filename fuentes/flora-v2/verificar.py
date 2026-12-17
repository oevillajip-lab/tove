"""Revisar el reparto y señalar errores de formato en las láminas entregadas."""
import csv
import hashlib
from collections import Counter, defaultdict
from pathlib import Path

from PIL import Image

BASE = Path(__file__).resolve().parent
REFERENCIAS = BASE.parents[1] / "documentacion" / "flora"


def exigir(condicion, mensaje):
    if not condicion:
        raise ValueError(mensaje)


def revisar_png(ruta):
    with Image.open(ruta) as im:
        exigir(im.format == "PNG" and im.mode == "RGBA", f"Falta PNG RGBA en {ruta}")
        ancho, alto = im.size
        exigir(abs(ancho / alto - .75) < .02, f"Revisar proporciones en {ruta}")
        alfa = im.getchannel("A").point(lambda a: 255 if a >= 102 else 0)
        limites = alfa.getbbox()
        exigir(limites, f"Lámina vacía en {ruta}")
        x, y, derecha, abajo = limites
        exigir(x and y and derecha < ancho and abajo < alto, f"Revisar borde en {ruta}")
        # Detectar celdas vacías sin exigir que el follaje respete una división exacta.
        for fila in range(4):
            for col in range(3):
                caja = (col * ancho // 3, fila * alto // 4,
                        (col + 1) * ancho // 3, (fila + 1) * alto // 4)
                ocupacion = alfa.crop(caja).histogram()[255] * 12 / (ancho * alto)
                exigir(.01 < ocupacion < .85, f"Revisar {ruta} fila {fila+1} col {col+1}")
        return hashlib.sha256(alfa.tobytes()).hexdigest()


def verificar():
    with (BASE / "Especies.csv").open(encoding="utf-8-sig") as archivo:
        filas = list(csv.DictReader(archivo, delimiter=";"))
    ids = {f"{g}{n:02}" for g in "ABMP" for n in range(1, 21)}
    exigir(len(filas) == 80 and {r["ID"] for r in filas} == ids, "Revisar códigos")
    nombres = {r["Nombre científico"].strip().casefold() for r in filas}
    exigir(len(nombres) == 80, "Hay especies repetidas")
    grupos = Counter((r["ID"][0], r["Responsable"]) for r in filas)
    autores = ["ChatGPT", "Gemini"]
    exigir(grupos == {(g, a): 10 for g in "ABMP" for a in autores}, "Revisar reparto")
    plantilla = (BASE / "Plantilla.txt").read_text(encoding="utf8")
    pares = defaultdict(list)
    for r in filas:
        pares[BASE / r["Responsable"] / r["Lámina"]].append(r)
    vistas = set()
    total = Counter()
    for ruta, par in pares.items():
        exigir("-".join(r["ID"] for r in par) == ruta.name and len(par) == 2, ruta)
        txt = ruta.with_suffix(".txt").read_text(encoding="utf8")
        datos = []
        for r in par:
            exigir((REFERENCIAS / r["Referencia"]).is_file(), r["Referencia"])
            datos.append("{Nombre común} ({Nombre científico}), {Rasgo}".format_map(r))
        grupo = txt.split("\n\n")[1].splitlines()[0]
        exigir(plantilla.format(grupo=grupo, a=datos[0], b=datos[1]) == txt, ruta)
        png = ruta.with_suffix(".png")
        if png.exists():
            firma = revisar_png(png)
            exigir(firma not in vistas, f"Máscara repetida en {png}")
            vistas.add(firma)
            total[ruta.parent.name] += 1
    for autor in autores:
        for png in (BASE / autor).glob("*.png"):
            exigir(png.with_suffix("") in pares, f"PNG sin asignar en {png}")
        print(f"{autor} · {total[autor]}/20 láminas recibidas")
    print("80 especies distintas · 40 prompts · 480 códigos de variante")


if __name__ == "__main__":
    verificar()
