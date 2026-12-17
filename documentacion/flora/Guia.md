# Flora de Tové · Referencia de trabajo v1.1

Propuesta para revisión del director. Para cada generación en ChatGPT o Gemini, adjuntar la misma lámina de su grupo y pegar la tanda completa. Reutilizar los originales como patrón en cada sesión para evitar que se acumule la deriva entre generaciones.

## Láminas de referencia

Orden de lectura por filas en `vegetacion/monte/`. Montar dos columnas sobre marfil #F5EEDC con aire entre ejemplares.
- Tove-Arboles.png reúne arbol_01, arbol_06, arbol_04 y arbol_05. El 01 marca el detalle, el 06 el porte alto, el 04 la copa compacta y el 05 la excepción de humedal.
- Tove-Sotobosque.png reúne planta_03, planta_08, planta_06 y planta_01. Marcan masa arbustiva, hoja ancha, tallos y frondas.

## Bloque común

TOVÉ · Silueta botánica recortada · v1.1
Usá la lámina adjunta como referencia de lenguaje gráfico. Antes de entregar revisá cada cuadrante. Si una hoja o raíz toca el borde, reducí la pieza entera. Rehacé cualquier tronco con cortes, perforaciones, trazos claros o zonas translúcidas. El fondo marfil solo sirve para ver los recortes. Conservá la contundencia del negro, la escala del detalle y el ritmo de los vacíos. Inventá el contorno de cada ejemplar según su especie.

Perfil lateral 2D. Dibujá primero la forma que se reconoce de lejos, después las ramas y al final pequeños grupos de hojas. Negro puro #000000 opaco. Borde nítido con suavizado mínimo solo en el perímetro. Los claros son huecos reales entre ramas, hojas o tallos. Sin grises, vetas, brillos, rayado, volumen, humo, pincel seco, ruido, hojas sueltas flotando ni copas de aspecto algodonoso. El juego añade luz, color, viento y desenfoque.

## Árboles

Tronco de peso visible, irregular y continuo hasta el pie. Las ramas se afinan al dividirse en horquillas desiguales. Agrupá la copa en masas asimétricas conectadas por ramas visibles. Alterná zonas densas, ventanas grandes y pequeños huecos en el borde. Evitá la nube redonda uniforme y el puntillismo. Variá porte, inclinación, altura de bifurcación y ancho de copa según la especie. En tierra firme, base ensanchada con raíces cortas. Reservá las raíces largas de la referencia inferior derecha para especies de zonas inundadas.

## Sotobosque

Respetá el porte propio de cada planta. En arbustos agrupá el follaje en masas desiguales con ramillas visibles entre ellas. En pastos, helechos y hierbas dejá respirar los espacios entre hojas y alterná largos e inclinaciones. Cada tallo debe llegar a una base común o a un punto de apoyo visible. Conservá las formas propias de las especies acuáticas.

## Formato

Entregá una lámina PNG cuadrada de 4096 × 4096 o la máxima resolución disponible. Cuadrícula invisible 2 × 2. Un ejemplar entero por celda, con el pie centrado cerca del borde inferior y un margen libre del 10 % en cada lado. Nada cortado, superpuesto, clonado o espejado. Sin suelo, agua dibujada, sombras, paisaje, letras ni divisiones. Fondo transparente alfa real. Si no es posible, fondo blanco plano para recortar, nunca damero simulado.

## Control antes de integrar

1. Comparar un árbol a 180 px de alto con el 01 y un arbusto a 64 px con la planta 03. Deben seguir leyéndose el porte, las ramas principales y los claros.
2. Revisar a tamaño real sobre blanco y color. Descartar halos, fragmentos flotantes, grises interiores, vetas artificiales y recortes de bordes.
3. Probar la base contra el terreno a 780 × 360. El hundimiento depende del contacto visible de la pieza. Revisar también el personaje y los peligros detrás del follaje.
4. Mantener cada PNG independiente de los efectos. Verificar la forma botánica antes de aceptar cada especie.

## Control de la V2

Los modelos 02 y 03 están fuera del montaje. El 02 incluye un fragmento en el borde derecho y la copa del 03 tiene un corte a la izquierda. Los originales se conservan para revisión. Los cuatro modelos de la lámina se renderizan con el shader de Godot sobre marfil. El ajuste de fisuras solo se usa en Monte, con troncos centrados. Volver a comprobar el eje al sustituir los dibujos.

Con Godot 4.8 y pantalla disponible, ejecutar desde la raíz
`godot --script herramientas/revisar_arboles.gd -- /tmp/arboles.png`.
El control falla si un árbol individual de Monte conserva cobertura en el borde del PNG. Revisar visualmente la lámina para detectar marcas internas y huecos que el control de borde no evalúa.
