import csv, json
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

base = Path(__file__).resolve().parent
tabla = {k: v for k, *v in (s.split('|') for s in (base/'estructuras.txt').read_text().splitlines())}
estilo = ('Tové, vista lateral 2D. Silueta negra #000000 opaca sobre blanco puro. '
          'Solo huecos naturales entre hojas y ramas. Sin líneas interiores, grises, sombras, paisaje ni texto. '
          'Figura entera centrada con 12 % de margen libre por todos los lados.')
tipos = dict(A='árbol adulto grande', P='árbol pequeño', B='arbusto individual desde una sola base',
             M='matorral continuo de varios pies de la misma especie apoyados al mismo nivel')


def prompt(r, n):
    codigo = r['ID']
    rasgo, *variantes = tabla[codigo]
    return (f"Generá una sola imagen siguiendo esta descripción completa. Dibujá un {tipos[codigo[0]]}. {rasgo} "
            f"Para este ejemplar dibujá {variantes[n]}. {estilo}")


def fichas():
    with (base.parent/'Especies.csv').open(encoding='utf-8-sig') as f:
        for r in csv.DictReader(f, delimiter=';'):
            if r['Responsable'] == 'Gemini':
                yield [r['ID'], r['Nombre común'], r['Nombre científico'], [prompt(r, n) for n in range(6)]]


def exportar(destino):
    datos = list(fichas())
    textos = {f'{k}-V{i:02}': p for k, _, _, ps in datos for i, p in enumerate(ps, 1)}
    assert len(textos) == len(set(textos.values())) == 240
    pagina = (base/'selector.html').read_text().replace('/*FICHAS*/[]', json.dumps(datos, ensure_ascii=False))
    (destino/'Tove-Individuales.html').write_text(pagina)
    with ZipFile(destino/'Tove-Individuales.zip', 'w', ZIP_DEFLATED) as z:
        z.writestr('Tove-Individuales.html', pagina)
        z.writestr('Indice.txt', '\n'.join(f'{k} · {nombre} ({lat})' for k,nombre,lat,_ in datos))
        for codigo, texto in textos.items():
            z.writestr(f'{codigo[:3]}/{codigo}.txt', texto)


if __name__ == '__main__':
    exportar(Path.cwd())
