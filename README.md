# Tové

Juego de plataformas en silueta, ambientado en el monte paraguayo y en la mitología guaraní. Hecho en Godot 4.8.

Juego desarrollado por Ozz.

## Cómo se prueba

- **Android:** cada cambio subido a `main` genera un APK. Está en la pestaña **Releases** del repositorio (la última "Prueba N").
- **Web:** la versión web de prueba se publica aparte, en el repositorio público de pruebas.

Controles en teclado: flechas o A/D para moverse, espacio/W para saltar, E para agarrar o soltar.

## Estructura

```
tramos/tramo_01/        un tramo del recorrido
  tramo.json            largo, tonos, puntos de control, objetos y eventos
  fondo_lejano.svg      capa del fondo, se mueve muy poco
  fondo_medio.svg       árboles intermedios
  carril.svg            el suelo donde camina el niño (con colisiones)
  primer_plano.svg      árboles y pasto por delante del niño
siluetas/               siluetas que aparecen en primer plano (eventos)
objetos/                objetos que el niño puede agarrar
personajes/nino/        piezas del niño y su nino.json
sonidos/                sonidos .ogg (opcional, por nombre)
scripts/  shaders/      código
herramientas/           generador del arte provisorio
```

## Cómo cambiar el arte

Todo se carga desde los archivos al iniciar el juego. Para cambiar algo, se reemplaza el archivo por otro con el mismo nombre.

**Medidas de las capas** (alto siempre 1080 px). El ancho depende del largo del tramo y del paralaje:

`ancho = 2600 + (largo − 2600) × paralaje`

| Capa | Paralaje | Ancho para un tramo de 8000 px |
| --- | --- | --- |
| fondo_lejano | 0.15 | 3500 px |
| fondo_medio | 0.5 | 5400 px |
| carril | 1 | 8000 px |
| primer_plano | 1.4 | 10200 px |

**Reglas para `carril.svg`:**

- Lo que el niño pisa son polígonos con `data-colision="1"`, por ejemplo: `<polygon data-colision="1" points="0,900 500,880 500,1120 0,1120" fill="#000"/>`
- Coordenadas absolutas, sin `transform`.
- Todo lo demás del SVG es decoración.

**Colores:** las siluetas en negro puro. Los fondos en grises. El juego pasa todo a grises, salvo los colores con saturación (el dorado del bastón, la llama de la vela): esos se mantienen como acento.

**Eventos de primer plano** (`tramo.json` → `eventos`):

| Campo | Qué hace |
| --- | --- |
| `silueta` | nombre del archivo en `siluetas/` sin `.svg` |
| `disparo_x` | posición del niño que lo dispara |
| `modo` | `aparecer` (se ve y se va) o `cruzar` (atraviesa la pantalla) |
| `pos` | posición en pantalla, tomando 1920×1080 como referencia |
| `escala`, `duracion`, `direccion` | tamaño, segundos, 1 = hacia la derecha, -1 = hacia la izquierda |
| `sonido` | archivo en `sonidos/` (opcional) |

**Tono del juego:** `tono_inicio` y `tono_fin` van de 0 (negro siniestro) a 1 (todo blanco, final del juego).

## Arte provisorio

`python3 herramientas/generar_arte.py` vuelve a generar el arte de prueba. Ojo: pisa los SVG de `tramos/tramo_01`, `siluetas`, `objetos` y `personajes/nino`.
