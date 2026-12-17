"""Una lámina por especie para las cuarenta asignadas a Gemini."""
import json
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

from generar import base, fichas, tabla, tipos


def lamina(codigo):
    rasgo, *formas = tabla[codigo]
    assert len(set(formas)) == 6
    posiciones = ['Arriba izquierda', 'Arriba centro', 'Arriba derecha',
                  'Abajo izquierda', 'Abajo centro', 'Abajo derecha']
    lista = '\n'.join(f'{p} — {v}.' for p, v in zip(posiciones, formas))
    return (
        "Generá UNA imagen horizontal 3:2 con SEIS siluetas separadas de la misma especie. "
        "Dos filas de tres, una figura completa en cada celda cuadrada invisible. "
        "Dejá un margen blanco del 10 % dentro de cada celda. Ninguna figura se toca ni se corta.\n"
        f"Cada figura es un {tipos[codigo[0]]}. {rasgo} "
        "Conservá el tipo de hoja. Cambiá la estructura desde la base, sin clonar ni reflejar.\n"
        f"{lista}\n"
        "Vista lateral 2D. Negro puro opaco sobre blanco puro. Bordes de follaje detallados, "
        "huecos naturales solo entre hojas, ramas o tallos. Sin vetas, grises, sombras, "
        "suelo, paisaje, texto, números ni líneas divisorias. Máxima resolución."
    )


def exportar(destino):
    datos = [[k, nombre, lat, lamina(k)] for k, nombre, lat, _ in fichas()]
    assert len(datos) == len({d[3] for d in datos}) == 40
    pagina = (base/'seis.html').read_text().replace('/*FICHAS*/[]', json.dumps(datos, ensure_ascii=False))
    (destino/'Tove-Seis.html').write_text(pagina)
    with ZipFile(destino/'Tove-Seis.zip', 'w', ZIP_DEFLATED) as z:
        z.writestr('Tove-Seis.html', pagina)
        z.writestr('Indice.txt', '\n'.join(f'{k} · {n} ({lat})' for k,n,lat,_ in datos))
        for k, _, _, texto in datos:
            z.writestr(f'{k}.txt', texto)


if __name__ == '__main__':
    exportar(Path.cwd())
