# Tové · Herbario de Siesta

**Actualización para Gemini** · Usar los [prompts individuales](Individuales/README.md) para los dibujos pendientes. El formato de láminas queda como registro de la primera tanda.
[Guía visual](../../documentacion/flora/Guia.md) · [Reparto por especie](Especies.csv) · [Prompt compartido](Plantilla.txt) · [Visor local](Herbario.html)

Esta serie sustituye el reparto inicial de tandas. Para estas hojas de variación se usa una grilla vertical de tres columnas por cuatro filas. La grilla de la guía se reserva para las referencias.

Cada carpeta contiene los prompts completos de su responsable. Adjuntar siempre el original de [árboles](../../documentacion/flora/Tove-Arboles.png) para A y P, o el de [sotobosque](../../documentacion/flora/Tove-Sotobosque.png) para B y M. Evitar usar una generación como referencia de la siguiente. Guardar cada PNG con el mismo nombre del TXT.

| Serie | Porte | ChatGPT | Gemini |
| --- | --- | --- | --- |
| A | Árboles grandes | 10 | 10 |
| B | Arbustos individuales | 10 | 10 |
| M | Matorrales de una especie | 10 | 10 |
| P | Árboles de porte pequeño | 10 | 10 |

Cada lámina agrupa dos especies. Las filas 1 y 2 son de la primera, las filas 3 y 4 de la segunda. Numerar cada par de filas desde la izquierda.

| Fila del par | Izquierda | Centro | Derecha |
| --- | --- | --- | --- |
| Primera | V01 natural | V02 alta | V03 ancha |
| Segunda | V04 inclinada a izquierda | V05 extendida a derecha | V06 densa |

Por ejemplo, la esquina inferior derecha de A01-A02 corresponde a A02-V06. Al rehacer una variante conservar su código. Los nombres identifican el objetivo del dibujo y requieren revisión botánica. Las categorías describen el uso visual de cada ejemplar en el juego.

## Revisión

Las láminas son originales de trabajo. Fuentes queda fuera de la importación de Godot. Abrir Herbario.html junto a la carpeta ChatGPT para alternar entre el original y una simulación del negro del juego. La simulación usa una rampa lineal de alfa entre 0,40 y 0,56. El shader usa una curva suave. Las marcas de retoque se guardan localmente cuando el navegador lo permite.

Antes de integrar, verificar cada contorno y su apoyo por separado. El espaciado generado puede variar respecto de la grilla. Evitar cortar a intervalos fijos. Controlar las transparencias residuales del original, la continuidad del fuste y las hojas aisladas. Para trepa priorizar copas frondosas y asimétricas con ramas de apoyo legibles. Conservar los claros naturales de la copa.

Con Python 3 y Pillow, ejecutar `python3 fuentes/flora-v2/verificar.py` desde la raíz. Comprueba la plantilla, el reparto y las máscaras de las entregas presentes. Acepta tandas parciales. El control de ocupación detecta celdas vacías o saturadas, pero no certifica la forma ni la fidelidad botánica.
