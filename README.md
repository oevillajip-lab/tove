# Tové

Juego de plataformas en silueta, ambientado en el monte paraguayo y en la mitología guaraní. Hecho en Godot 4.8.

Juego desarrollado por Ozz.

## Cómo se prueba

- **Android:** cada cambio subido a `main` genera un APK en la pestaña **Releases** (la última "Prueba N").
- Controles en teclado: flechas o A/D para moverse (manteniendo, corre), espacio/W para saltar, E para agarrar o soltar.

## Dónde está cada cosa

```
personajes/nino/animaciones/<movimiento>/   cuadros 00.png, 01.png… + anim.json
personajes/persona_lamento/                 silueta
animales/<animal>/                          animal.json + caminar/, correr/ (cuadros)
mitos/<mito>/                               silueta y, más adelante, animaciones
escenas/mundo_01/                           escena.json, fondo_total.jpg, arboles.png, terreno.svg
vegetacion/plantas/  suelo/  frente/  pasto/   piezas sueltas, se reutilizan en cualquier mundo
objetos/                                    objetos que se pueden agarrar
sonidos/                                    sonidos .ogg
fuentes/                                    arte original de Gemini (no entra al juego)
scripts/  shaders/                          código
herramientas/                               scripts para preparar arte y terreno
```

## Cómo cambiar algo

Todo se carga por nombre de archivo. Para cambiar un dibujo, se reemplaza el archivo por otro con el mismo nombre.

- **Siluetas** (plantas, árboles, frente, animales, el niño): PNG con fondo transparente. El color no importa: el juego usa solo la forma y le pone el color y el desenfoque de su capa.
- **Fondo total:** imagen en grises. El tono de la hora (siesta cálida → tarde → noche) lo pone el juego.
- **Animaciones:** una carpeta por movimiento con los cuadros numerados y un `anim.json` (velocidad, si se repite, punto de apoyo).
- **Un mundo:** `escenas/<mundo>/escena.json` define capas, terreno, decorado, frente, zonas de sigilo, puntos de control, objetos y eventos (animales y siluetas que aparecen).
- **Terreno:** `terreno.svg`, polígonos con `data-colision="1"`. Se genera con `herramientas/generar_terreno.py`.

## Herramientas

- `python3 herramientas/preparar_arte.py`: toma las imágenes de `fuentes/` y genera los archivos del juego (separa hojas de animación y de plantas, escala, alinea).
- `python3 herramientas/generar_terreno.py`: genera el terreno del mundo 1.

## Luz y colores (estilo)

- **Siempre negros:** la base 1 (el camino), el niño, el decorado del camino y todas las capas del frente.
- **Cambia con la hora:** todo lo de atrás (cielo, monte, árboles, base 2, animales lejanos, niebla). Los colores salen de `escenas/paleta.json` (siesta cálida y clara → tarde gris → noche azul con luna).
- Cada mundo dice en su `escena.json` cómo avanza la hora: `"hora": [[x, hora], ...]`.
- **Base 2** (`scripts/escena/base_lejana.gd`): suelo lejano con pasto cruzado y matas que se arman solas a partir de las plantas; ahí caminan los animales con `"capa": "lejos"`.
- **Evento `luna`** (`scripts/juego/evento_luna.gd`): un árbol seco del frente con algo posado (el urutau) que queda delante de la luna cuando el niño pasa por `encuentro_x`, y ahí hace su animación una vez.
