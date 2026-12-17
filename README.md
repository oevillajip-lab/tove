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
- `python3 herramientas/render_3d.py fuentes/3d/nino/animaciones.json personajes/nino/animaciones`: el niño viene de un modelo 3D (Tripo) animado en Mixamo. Cada FBX ("With Skin", 30 fps) se fotografía de costado en silueta negra, siempre con la misma cámara: mismo tamaño en todas las animaciones. Qué cuadros usar y el ancla (suelo, pies o manos) están en `animaciones.json`. Necesita `pip install bpy`.
- `python3 herramientas/igualar_tamano.py personajes/nino`: mide la cabeza en cada animación y ajusta la escala, así el personaje mide siempre lo mismo (correr, saltar, colgarse). Correrlo cada vez que se agrega una hoja nueva.
- `python3 herramientas/rellenar_huecos.py personajes/hombre_machete`: cierra las rendijas transparentes dentro de una silueta (el borde claro del machete sobre la pierna).
- `godot --path . --script res://herramientas/silueta_3d.gd -- <modelo.glb> <salida.png> [alto] [elevación]`: silueta negra de costado de un modelo 3D, sin Blender (así se hizo `objetos/fogata/base.png` desde `fuentes/3d/fogata/lena.glb`, alto 400, elevación 5).
- `herramientas/prueba_fogata.tscn` (F6): la fogata de siesta y de noche. R ráfaga, E apagar/prender, A avivar.

## Luz y colores (estilo)

- **Siempre negros:** la base 1 (el camino), el niño, el decorado del camino y todas las capas del frente.
- **Cambia con la hora:** todo lo de atrás (cielo, monte, árboles, base 2, animales lejanos, niebla). Los colores salen de `escenas/paleta.json` (siesta cálida y clara → tarde gris → noche azul con luna).
- Cada mundo dice en su `escena.json` cómo avanza la hora: `"hora": [[x, hora], ...]`.
- **Base 2** (`scripts/escena/base_lejana.gd`): suelo lejano con pasto cruzado y matas que se arman solas a partir de las plantas; ahí caminan los animales con `"capa": "lejos"`.
- **Evento `luna`** (`scripts/juego/evento_luna.gd`): un árbol seco del frente con algo posado (el urutau) que queda delante de la luna cuando el niño pasa por `encuentro_x`, y ahí hace su animación una vez.

## Controles (sin botones, como en Limbo)

| Gesto | Qué hace |
|---|---|
| Deslizar a un lado y mantener | Correr hacia ese lado |
| Otro dedo apoyado mientras corrés | Sigilo |
| Un dedo quieto apoyado | Agacharse (sin objeto) / apuntar (con objeto: al soltar, lanza) |
| Con objeto: deslizar dos veces y mantener | Sigilo |
| Deslizar arriba | Saltar (siempre igual); si en el salto las manos llegan a un borde o una rama, se agarra y sube |
| Deslizar abajo y mantener | Bajar un borde o bajarse de una rama (sin ruido) |
| Tocar | Agarrar o soltar |

Teclado (para probar): flechas/AD correr, Espacio/W saltar, S bajar, Shift sigilo, E tocar, Q apuntar.
Si al empezar no se toca nada por 8 segundos, aparece una vez el trazo tenue de un dedo.

## Reglas del niño

- Un solo salto: un tercio de su altura, con gravedad un 20 % menor. No hay salto especial para trepar: se trepa solo lo que las manos alcanzan en ese salto (bordes y ramas hasta ~200 px sobre los pies).
- Nunca queda parado sostenido por un dedo: si se detiene con el pie fuera del borde, da un pasito atrás.
- Chocar corriendo algo bajo (un tronco) lo hace trastabillar.
- Sin pistas en pantalla: los controles se descubren jugando.
- Agarrar, soltar y lanzar tienen su gesto (se agacha, lo deja, lo tira); el objeto va en la mano cuadro a cuadro.
- Viento (`scripts/efectos/viento.gd`): casi siempre calmo, cada tanto una ráfaga mueve todo más fuerte (valor global de shader "rafaga") y suena.
- Al colgarse de una rama, la rama cede y la copa se sacude.
- La linterna apunta al niño (parado) o derecho (agachado); si lo alcanza, le ilumina el borde.
- Los pecaríes galopan con saltitos, saltan los pozos y, al alcanzarte, muerden una vez y se quedan quietos.
- El urutau canta una sola vez en todo el juego (ahora queda para el mundo 2, de noche).
- Mundo 1 de 25.000 px, de siesta cálida hasta el Jasy Jateré (después la noche no vuelve): tronco gigante que resbala si corrés, liana para cruzar un abismo, venado cazado por el jaguar a lo lejos (los otros animales huyen al verlo), una palmera talada, y el final: silbido lejano, el jaguar te persigue (si te alcanza salta desde lejos), en el centro vuelve el silbido y el niño se queda quieto mirando al Jasy Jateré; el jaguar huye, el Jasy se acerca, mira y se va. Después un árbol gigante cae a centímetros de la pared y su tronco es la rampa para subir. Oscurece y canta el urutau con la luna.
- Sonido: solo ambiente, siesta y noche distintas y mezcladas; voces de los hombres en estéreo, bajitas. Las linternas se prenden solo de noche.
- Pruebas: `--solo=tipo` corre un solo evento (por ejemplo `--solo=arbol_cae`).
- Pecaríes: se van a comer a otro lugar y te tapan el regreso; si te quedás cerca 30 s se van del juego; nunca caen a un pozo.
- Si en 2 minutos no avanzás, vuelven los hombres (a 1:30 se ve su linterna); si te atrapan, el juego empieza de nuevo.
- Los pies de cada cuadro se apoyan exacto en el suelo o la rama (Animado.pies_en).
- Nada flota: las plantas se apoyan en lo más bajo del suelo debajo de ellas.
- Caídas: hasta 180 px normal; 180–420 aterriza fuerte y trastabilla; más alto, el monte lo devuelve.
- Ruido: quieto 0, sigilo 0,35, corriendo 1, corriendo en el agua 1,4, chapuzón 3.

## Partes nuevas

- `scripts/juego/gestos.gd`: gestos → acciones (las mismas que el teclado).
- `scripts/personajes/nino_anim.gd`, `nino_ramas.gd`: animaciones y ramas (plataformas de un solo sentido).
- `scripts/juego/apertura.gd` + `scripts/personajes/persona.gd`: los hombres de la apertura.
- `scripts/animales/manada.gd` + `pecari.gd`: la manada del charco (cada uno distinto, crías, algunos no siguen).
- `scripts/juego/captura.gd`: cuando te alcanzan (rodean, alboroto de agua u hojas, lavado a gris).
- `scripts/escena/agua.gd` + `shaders/agua.gdshader`: charcos con reflejo y ondas.
- `scripts/objetos/arbol.gd`: árboles para trepar (ramas sacadas de la imagen por `herramientas/preparar_arte.py`).
- `scripts/efectos/`: hojitas, gotas y salpicaduras; hojas que caen en el frente; todo sale de una bolsa sin repetir.

## Editar el mundo a mano (en Godot)

Abrí `escenas/mundo_01/mundo.tscn`. Ahí está el mundo 1 visible:
- **Suelo**: cada pedazo es un polígono negro. Seleccionalo y arrastrá sus puntos (clic sobre una línea agrega un punto). Los celestes son colisión invisible; los marrones resbalan.
- **Arboles**: arrastralos; el punto del nodo es la base del tronco. En el Inspector: `alto`, `espejo`, `ramas`.
- **Plantas**: plantas, rocas y troncos; el punto es la base (bajalo para hundirlo). `alto`, `ancho`, `viento`, y `Z Index` (7 = delante del niño).
- **Lianas**: el punto naranja es de donde cuelga; `largo` hasta dónde llega.
- **Eventos**: cada uno es una línea roja con su nombre (jaguar, tala, manada...): el niño la pasa y empieza. Arrastrala. Sus marcas naranjas son los lugares que usa (dónde espera el Jasy, el árbol que cae y su pared, el árbol del urutau, el bebedero...): arrastralas. El resto de los valores, en `ajustes` en el Inspector.
- **Puntos**: azules = puntos de control (donde reaparecés); verde = inicio; violeta = **Prueba**: marcá `activo` y al apretar F5 arrancás ahí (desmarcalo antes de subir); amarillas = luz (desde ahí la hora va llegando a `valor`: 0 siesta, 1 noche).
Guardá (Ctrl+S) y F5: el juego usa lo que ves.

## Mundo 2 (la noche)

- Sigue al mundo 1: al llegar al final (después del canto del urutau) hay un fundido a negro y empieza `escenas/mundo_02/`. Para probarlo directo: `-- --captura=a.png --mundo=2 --x=1200`.
- 110.000 px de noche (unos 10 minutos jugando): lomas, escalones para trepar, pozos para saltar, abismos con liana, charcos, piedras y troncos sólidos, árboles para trepar, puntos de control cada ~2.600 px.
- Lo arma `godot --headless --path . --script res://herramientas/generar_mundo_02.gd` (siempre igual, semilla fija). Después se edita a mano en `escenas/mundo_02/mundo.tscn`, como el mundo 1; volver a correr el generador pisa lo editado.
- Venados en el camino (evento `animal` con `"modo": "huir"`): pastan quietos y, cuando el niño se acerca, salen corriendo. Lo oyen desde más lejos cuanto más ruido hace: en sigilo se llega más cerca.
- Al final, la fogata del Pombero (`"fogatas"` en `escena.json`). La escena del Pombero y agarrar la leña son la etapa siguiente.
