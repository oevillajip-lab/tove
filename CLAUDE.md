# Tové — instrucciones para Claude (leer completo antes de tocar nada)

**Edición en Godot (19/12/2026).** La posición y el tamaño de las piezas de
`mundo.tscn` ya incluyen el apoyo. Respetalos al jugar, también en sólidos y
árboles. Las instrucciones históricas de hundir y apoyar automáticamente solo
se aplican a piezas generadas sin posición manual. No vuelvas a ejecutar los
generadores sobre mundos editados. Verificá con `herramientas/probar_posiciones.gd`.

Este archivo es la memoria compartida del proyecto. Lo escribió la sesión de Claude que viene
trabajando el juego desde el principio con Oscar (Ozz). Cualquier sesión nueva (la de la notebook,
la web o el teléfono) arranca acá. **Si acordás algo nuevo con Oscar, agregalo a este archivo y
subilo**, así la próxima sesión lo sabe.

> **RAMA ÚNICA (19/12/2026, lo pidió Oscar): se trabaja SOLO en `main`.** Las ramas `pruebas/mundo-1-cinematico`,
> `apoyo/chatgpt` y `desarrollo/arte-escalable` ya no se usan (quedaron respaldadas como etiquetas `respaldo/*`).
> Todo lo que diga otra rama más abajo es historia: hoy es `main` para las tres IAs. Cada push a `main` compila y publica
> la demo: https://oevillajip-lab.github.io/tove-demo (V2 en `v2/` y la página para probar por mundos en `mundos.html`).

## Con quién trabajás y cómo

- **Equipo (tres IAs, nombres que eligió Oscar):** vos sos **Don Claudio** (Claude: código y juego, rama
  `pruebas/mundo-1-cinematico`); **Don Arandú** es ChatGPT/Codex (textos, prompts, documentación, revisión, coordina el
  arte; rama `apoyo/chatgpt`, su guía es `AGENTS.md`); **Don Germán** es Gemini (solo consulta y revisión, no edita; `GEMINI.md`).
  Oscar les da órdenes por un bot de Telegram (`/gemini` llama a Don Germán, `/todos` consulta a los tres); el bot y
  Tové Sync viven en su Windows (carpetas `tove-claudio` y `tove-arandu`), no en este repo.
- **Memoria común:** esta rama tiene la versión al día de `CLAUDE.md`, `COORDINACION.md`, `AGENTS.md`, `GEMINI.md` y
  `documentacion/` (también `ocho-mundos.md` y `correcciones-02-03.md`). Al empezar, `git pull`; si Don Arandú subió
  documentos nuevos a `apoyo/chatgpt`, traé solo esos archivos de su zona. Lo que acuerdes con Oscar, anotalo acá y subilo.
- **Trabajamos en paralelo con Don Arandú: leé `COORDINACION.md` antes de cada tarea.**
  Regla de oro: cada archivo tiene un solo dueño; solo su dueño lo cambia. Si Oscar te pide algo de la zona de
  ChatGPT (textos, prompts, documentación, revisión), no lo hagas: avisale y anotalo en el Tablero de tareas.
  ChatGPT trabaja en la rama `apoyo/chatgpt`; vos la integrás solo cuando Oscar lo pida, revisando que no toque tu zona.

- Oscar escribe en español con voseo (Paraguay). Respondé siempre en español, con voseo.
- **Un cambio → subirlo (push) → compilar → parar y avisar.** No sigas de largo con lo siguiente.
- **Decidí el enfoque con él antes de programar.** Nada de construir varias versiones mientras se discute.
- Si algo falla: un intento más; si vuelve a fallar, avisá. Nunca insistas solo.
- Si algo va a tardar, decilo y pará. No lo dejes esperando sin noticias.
- Preguntas puntuales: respuesta corta y directa.
- Si le pasás un texto o un prompt para usar, dáselo **completo** para copiar y pegar.
- Si lo guiás dentro de un programa (Godot, GitHub): **un solo paso corto por mensaje**, sin saltear nada, y esperá que confirme.
- **Antes de pedirle arte nuevo, revisá lo que ya hay** en el repo y en `fuentes/`. Se molesta (con razón) cuando se le pide algo que ya pasó.
- Él también edita `mundo.tscn` en el editor de Godot. **Antes de editar, `git pull`**; si él tiene cambios sin subir, no los pises: pedile que los suba primero.
- Nunca reemplaces `project.godot` por uno que venga de un ZIP suyo (le cambia el nombre al juego y le saca el renderer gl_compatibility). De sus ZIPs se toma `mundo.tscn`, y hay que revisar texturas rotas (SubResource CompressedTexture2D, scale inf).

## Reglas que NUNCA se rompen (ya se discutieron mil veces)

1. **Nada flota.** Toda planta, piedra, tronco, árbol y animal se apoya en el suelo real.
   - No pongas `y` a mano en decorado ni árboles: dejá que `Escena._apoyo()` / `terreno.altura_en()` calcule el apoyo (toma lo más bajo debajo del ancho del objeto, así en una loma no queda un lado en el aire; si cae en un pozo devuelve NAN y no se pone).
   - El pie de cada pieza se hunde un poco en el pasto (`hundir`, 0.1 del alto por defecto). Patas de animales y piernas del niño quedan tapadas por el pasto de la base 1, que va **delante** de personajes y luces.
   - Las plantas del camino van con z delante del niño.
   - **Verificalo mirando capturas** (ver «Cómo probar») de cada tramo nuevo antes de subir. Si no lo miraste, no está terminado.
2. **Todo se adapta al salto real del niño.** El niño salta poco (15–20 % de su altura) y nunca salta más para trepar o agarrarse. Lo que no se alcanza con el salto no se trepa.
3. **Nada decorativo sin sentido** (tocones, tronquitos sueltos). Si está, es obstáculo (al menos hace trastabillar) y va metido entre arbustos.
4. **Bordes de pozos, paredes y suelo irregulares**, nunca rectos. Nunca nada que aparezca de la nada en pantalla.
5. **Cuando un mito entra en acción, el control se desactiva**, y vuelve cuando el mito se va.
6. Los animales aparecen de a uno; la escena no se llena. Borde del camino con pocas plantas: matitas chicas repetidas y plantas grandes solo cada tanto.
7. Estilo: base 1 (camino), niño, decorado del camino y capas del frente **siempre negros**. Solo lo de atrás cambia con la hora (siesta cálida → tarde gris → noche azul con luna y niebla baja).
8. Viento sutil en todo (pasto, hojas, copas, arbustos; no troncos), con ráfagas ocasionales.
9. **Solo siluetas plenas**: negro macizo, sin líneas internas de detalle, grietas, anillos ni grises.
   Para limpiar arte nuevo: `python3 herramientas/rellenar_lineas.py --macizar <carpeta>` (rocas y troncos: `--cerrar=6 --ancho=16`).
10. Los animales se esconden en las matas: la base del camino (`escenas/base.json`, `matas_camino`) tapa
   patas y gran parte del cuerpo, así no hace falta animar perfecto las patas. En el agua solo asoma el lomo.
11. Código: archivos cortos (nunca más de 200–300 líneas), nada duplicado, todo reutilizable, sin parches. Cada cosa en su carpeta (personajes, animales, mitos, escenas, objetos, vegetación).

12. **ÁRBOLES REALES, SIEMPRE (Oscar lo pidió muchas veces; no se discute).** Todo árbol que se trepa o forma camino
   usa el ARTE de árboles de Oscar (`vegetacion/arboles/*.png`, con sus ramas en `<pieza>.json`): las ramas del dibujo
   son el camino. Prohibido dibujar ramas con polígonos, palos, barras o tablas lisas (eso hace hoy `ArbolAlto._palo`:
   NO usarlo en tramos nuevos). Prohibido poner ramas a alturas parejas (140, 280, 420…): eso es una escalera.
   Si ningún árbol del arte sirve para la altura que hace falta, se cambia el tramo o se le pide el árbol a Oscar.

13. **Objetos y árboles bien metidos en la base (Oscar, 19/12).** Ningún objeto deja hueco entre su base y el suelo:
   se hunde en la tierra y parte de él queda tapada por matorrales. Los árboles igual: TODAS sus raíces metidas en la
   tierra, nunca flotando.
   Ya lo hace el juego solo: todo lo puesto a mano en `Plantas` baja a la base que tiene debajo (`Escena.decorar`, hasta
   ~120 px o su alto; más arriba se respeta) y se hunde al menos 0,1. No baja lo colgante (`colgantes`).
14. **Si el árbol del arte no alcanza, no se inventa otro.** Se usa el árbol del arte de Oscar con sus ramas tal cual;
   si con el salto real del niño no se llega a una rama, se agregan lianas, rocas o escalones de roca para llegar.
15b. **Se usan TODOS los árboles del arte (Oscar, 19/12).** Además de `trepar_1..5` y `gigante`, están cortados los 120 de
   flora (árboles grandes `a01_1…a18_6` y chicos `p01_1…p18_6`, 6 dibujos por especie) en `vegetacion/arboles/`
   (`herramientas/cortar_flora_arboles.py`). Sus `.json` traen las ramas vacías: se marcan al usarlos para trepar. Si las
   ramas quedan lejos o no cuadran, se pasa de árbol a árbol con lianas, piedras, cerros, troncos caídos o árboles caídos
   bien ubicados. Los árboles nunca son un impedimento.
15c. **Animaciones con sentido (Oscar, 19/12).** Cada movimiento (caminar, correr, saltar, sentado, aullar…) pasa su
   secuencia entera, en orden, con su ritmo. Nunca alternar cuadros sueltos de movimientos distintos: los cambios de
   estado llevan margen (histéresis) para no saltar de una animación a otra a cada cuadro, y un animal quieto se queda
   quieto (no gira ni repite su vuelta a toda velocidad).
15d. **Todo árbol de la línea jugable se trepa (Oscar, 19/12).** Solo puede no ser trepable un árbol decorativo con las
   ramas muy altas. Los que sirven para pasar charcos, subir a otro nivel o huir tienen que tener forma de subir,
   combinando lianas, rocas, troncos y terreno deformado (ej.: roca baja `roca_escalon_*` bajo la primera rama en el mundo 4).
   Comprobar con `python3 herramientas/alcance_ramas.py <pieza> <alto>`: dice qué ramas se alcanzan desde el suelo y
   de rama en rama (la rama tiene que quedar entre 95 y ~205 px sobre los pies, con las x encimadas).
15e. **Arbustos y matorrales de flora:** 20 especies cortadas en `vegetacion/flora/<id>/1..6.png` (mismo script). Cada mundo
   las suma a sus matas del camino con `"flora": [...]` en su escena.json (mundo 2, 3 y 4 tienen 6–7 cada uno; el mundo 1
   conserva sus plantas). Una especie va en un solo mundo.
15. **Gastar poco.** Pasos mínimos, nada de pruebas o capturas de más: probar solo lo que cambió y lo que puede trabar.

## Pendientes que pidió Oscar (17/12/2026, todavía sin hacer: aplicar antes de seguir sumando tramos)

1. **Las lianas tienen que costar.** Nada de "saltar y listo": el niño salta poco, así que el truco es arriesgarse
   a saltar desde el borde mismo. Mantener esa dificultad en todas.
2. **La base manda sobre todo, también sobre el niño colgado.** Balanceándose en una liana no puede atravesar el
   suelo ni los bordes del acantilado: si el vaivén lo lleva contra la roca, choca (frena/rebota), nunca la
   atraviesa. No dejar que se agarre tan abajo que el vaivén lo meta en la base.
3. **Nada recto ni cuadrado.** Ni barras, ni ramas, ni bordes, ni bloques que parezcan tablas o bases hechas a mano:
   protuberancias, curvas, ramitas, raíces, plantas y matas que tapen lo recto. Decorar todo.
4. **Lugares empinados** (ya acordado para el Mundo 2): con sigilo se sube lento; corriendo o saltando, resbalás
   hasta abajo.

## Lista de cambios pedida por Oscar (18/12/2026) — HECHA el 18/12 (cada punto en su commit; reglas que quedan abajo)

A. Lo que traba
1. Mundo 1: pasando el árbol hasta donde baja el terreno ya no se puede volver (no alcanza la rama baja, queda trabado). Siempre se tiene que poder volver.
2. Mundo 3: hay un punto desde el que no se puede seguir subiendo (no se agarra de nada ni del borde).
3. Pecarí: con el niño arriba de la rama no hace daño. Solo si cuelga con los pies a su alcance, o si está sobre algo muy bajo y lo toca con la cabeza levantada.
4. Yacaré: nunca salta; solo intenta morder levantando la cabeza.
5. Liana sobre el yacaré: más alta, que parezca que no te alcanza por poco (hoy pasa a través del yacaré).

B. Juego
6. El tronco de la foto 2 (mundo 1) se pasa solo con sigilo, no saltando.
7. Con la leña el sigilo se activa demasiado fácil y no deja correr: agarrar la leña no pone en sigilo.
8. Encender la leña: el niño camina normal (sin deslizarse) hasta su lugar frente a la fogata, mirando a ella, y la punta de la leña coincide con donde nace el fuego.
9. Pombero: se levanta, se acerca, hace el gesto agachándose, se queda quieto unos segundos mirando al niño y recién ahí gira y se va.
14. Salto en el lugar con la leña: hoy es rígido. Armarlo en Blender con el cuerpo del salto parado normal + el brazo de la leña (el salto corriendo con leña está bien).
15. Morir con la leña: la suelta y se usa la muerte que ya existe.
16. Caída de muy alto: al tocar el suelo queda muerto directo, sin levantarse.
22. Si morís en una zona que pedía la leña (espinal, pecaríes), reaparecés frente a la fogata del Pombero, sin leña. El Pombero aparece solo la primera vez.
23. Regla de diseño: los pecaríes solo se ponen donde haya algo a qué subir para esperar que se vayan, o donde se pueda tener la leña. Nunca un obstáculo imposible.

C. Cómo se ve
10. Mundo 3: nada de bordes cuadrados ni terreno como edificio (ni bloques como tablas): cerro y monte de bordes irregulares, rocas, raíces y matas.
11. Las matas grandes se mueven un poco cuando el niño pasa justo por ellas (todas).
12. Espinal: un solo fuego como el de la fogata pero grande, que arranca chiquito y crece (no llamitas sueltas).
17. Abismo: abajo oscuridad total; el niño (y la llama de la leña) se pierden en lo negro, no caen al infinito.
18. Lluvia en dos capas: la principal cae hasta el terreno y salpica (no atraviesa nada); una capa frontal con pocas gotas grandes y desenfocadas junto a los árboles de adelante.
19. La lluvia apaga la llama poco a poco (se achica, titila, brasa humeando), con sonido de lluvia.
20. Leña tirada al agua: se apaga al instante, con humo.
21. Si llovió y volvés, la fogata del Pombero está apagada y humeando; ya no se enciende. Regla: después de la lluvia no puede haber pecaríes ni espinales salvo que haya otra fogata seca más adelante.
24. Bloque que cae (mundo 3, tramos 2 y 10): al acercarte da un indicio de que está a medio caer (caen particulitas de piedra de la cuña, cada tanto).
25. Pedreras: en un claro sin matas, bien visibles (que no se agarren por accidente). Regla para todo objeto que se usa: nunca escondido entre matas.

## Reglas nuevas (18/12/2026)

- Una rama baja de costado no es pared: el niño pasa por debajo (`Nino._rama_de_costado`).
- Escalones de roca que se trepan: ~130 px de alto, sin aleros (si la roca de arriba sobresale, el niño queda debajo y no se agarra).
- Acantilados hondos: rectos solo los primeros ~280 px; después talud (`generar_mundo_03.gd` `_organico`). Techos y aleros pegados al cerro, nunca cajas flotando.
- Fogata con `zona_lena`: muriendo ahí se reaparece frente a esa fogata. Después de la lluvia no puede haber pecaríes ni espinales salvo otra fogata seca adelante.
- Pecaríes: miden contra el más cercano; pies a más de 95 px sobre él = a salvo.
- Saltos con leña: `antorcha_salto` (corriendo) y `antorcha_salto_quieto` (Standing Torch Jump).
- La oscuridad de los pozos (`Terreno._profundidad`, desde y 950) va delante de todo.

## Teju Jagua (hecho el 18/12/2026)

- Los mitos nunca hacen daño: asustan y con un gesto muestran el camino o qué hacer.
- Está en C14–C15: el niño llega por la terraza, se corta el control, la cámara se abre, el Teju Jagua asoma en la cima,
  mira, empuja una roca que queda trabada en el árbol alto y se va (`evento_teju_jagua.gd`). Con 2 piedras (pedrera en el
  claro) la roca cae al pie del árbol y es el escalón a la primera rama; el paredón no se trepa. Si morís, no vuelve a aparecer.
- Esqueleto y animaciones (asomar, mirar, empujar, irse) en `herramientas/rig_teju_jagua.py` y `animar_teju_jagua.py`,
  cuadros en `mitos/teju_jagua/`. El modelo tiene 6 cabezas (falta la 7.ª si Oscar la pide). El GLB grande (113 MB) no está
  en el repo; sí `fuentes/3d/teju_jagua/teju_jagua_rig_tripo.fbx` (esqueleto de Tripo, para movimientos más grandes).

## Reglas y criterios acordados el 18/12/2026 (usarlos en TODOS los mundos)

**Forma del mundo**
- Nada recto ni cuadrado: paredones con bultos de roca, bordes irregulares. Nada flotando: si un techo, saliente o
  plataforma no se apoya en algo, se saca. Nada decorativo sin sentido (si no sirve, se borra).
- Árboles para trepar (`ArbolAlto`): nunca escalera; cada rama con su largo, curva e inclinación, ramitas y hojas
  pegadas a lo largo (no manojos sueltos en la punta). Si hace falta precisión, `alturas` exactas.
- Animales en los árboles: metidos entre hojas (manojo delante que tapa patas y cola), nunca flotando.
- Todas las plantas que se mecen se mueven cuando el niño pasa (`MatasAlPaso`, camino y decorado).

**Agua**
- Charcos y estanques llenos hasta el fondo: el agua va DETRÁS de la base sólida, más ancha y honda que el pozo
  (las orillas la recortan). En los de yacarés, al nivel de la orilla; el yacaré detrás del agua (solo asoma el lomo).

**Lianas**
- Arte de Oscar (`vegetacion/lianas`, `herramientas/cortar_lianas.py`): inicio aferrado a la rama + tramos al azar + punta.
- Se agarran solo si las MANOS llegan al tallo que se ve (25 px, con su curva). Cerca, el niño estira los brazos
  (`agarrarse`). Colgado, la liana se tensa (queda derecha) y las manos van sobre el tallo.
- Toda liana tiene que alcanzarse saltando desde el borde mismo, y su vaivén llegar al otro lado. Probarlo con
  saltar a varios cuadros y ver que se cuelga; soltar y ver dónde cae.
- Una liana frágil (trampa) siempre tiene salida: después de caer se puede volver a subir y hay otra que sí sirve.

**Puzles y objetos**
- Lo que se usa se ve: pedreras en un claro sin matas ni pasto (±260 px), con piedritas que caen cada tanto y se amontonan.
- Tirar apuntando: con algo en la mano, dedo apoyado y deslizado hacia el blanco: va justo ahí (`Lanzar.hacia`).
- Ka'i (C8): sacuden la rama si trepás a la vista; se espantan a pedradas (3 pedradas y se va toda la tropa).
  La primera vez gritan todos con los carayás (aullido de Oscar, `sonidos/caraya_aullido.ogg`, boca abierta lo que dura).
- Monos (ka'i y carayás): cada uno con su propia rutina y su ritmo (`MonoRutina`: sentado, come, camina un poco por
  la rama, salta, grita/aúlla), nunca sincronizados. Cuando sacuden, se sacude el ÁRBOL (`Arbol.sacudir`), no el mono.
  Carayá más grande que el ka'i. El tiro apuntado llega hasta ~550 px arriba de la mano (`Lanzar.FUERZA` 1500).
- Nada de pistas con objetos de tamaño irreal (una fruta de 3 cm en el juego son 3–4 px: no sirve de pista).

**Animales y personajes (láminas)**
- Al cortar una lámina, cada fila se iguala por el tamaño de la CABEZA (`herramientas/cortar_lamina_animal.py`):
  el animal mide lo mismo sentado, caminando o saltando. Un solo dibujo por especie (no mezclar láminas).
- Pombero: 1 s "quieto" (animación Standing W Briefcase Idle) entre todos sus movimientos.
- Eventos que aparecen sobre algo (búhos sobre troncos): tienen que estar ahí antes de que eso entre en pantalla.

**Forma de trabajo con Oscar**
- Cambio puntual: cambiar, revisar que importe y subir enseguida; probar a fondo solo lo que puede trabar el paso.
- Si algo no se ve igual que lo que subí, puede ser la caché del navegador: decirle que recargue sin caché.

## Cueva larga, chorro y ka'i (19/12/2026, pedido de Oscar)

- Mundo 3: la Gruta A se alargó 1800 px (todo lo que venía después se corrió +1800: los ka'i ahora están en C10).
  Es negra del todo (`gruta` con `"oscura"`): solo la leña encendida alumbra un poco a su alrededor (`LuzDeLena`).
  Tiene 3 grietas sin fondo (125–130 px, se saltan corriendo con la leña) y 2 colonias `"a_oscuras"`: sin la leña en la
  mano bajan aunque vayas en sigilo; con la leña no se acercan. Muriendo en la cueva se vuelve a la fogata (`zona_lena`).
- Al salir, una cascada pequeña (`chorro`, agua continua de un arroyito) brota arriba de la roca grande (C9), se junta en un desnivel, se desliza a la grieta de la izquierda, cae recto dentro de ella sobre la ladera de la roca de la izquierda, se desliza hasta su punta y desde ahí cae recta (x 7404, física: nunca corre por debajo de un alero) a la salida de la cueva: al niño solo lo salpica, y abajo el agua se filtra por una rendija del suelo y sigue hacia abajo; la leña que la cruza (en la mano o por el aire, al instante) se
  apaga. Nadie llega con fuego a los monos: hay que descubrir las piedras.
- Ka'i: cada tanto uno sacude el árbol al azar. Espantados no desaparecen: escapan hacia atrás por la repisa del peñasco
  que solo ellos alcanzan (`huida` en escena.json, `KaiHuida`) y se van por arriba, fuera de pantalla.
- Prueba: `--espantar=N` (3 pedradas a los ka'i en el cuadro N).

## Editor y lianas trepables (19/12/2026, Oscar arma los mundos en Godot)

- En el editor el pasto queda quieto (`pasto_quieto.gdshader`, sin TIME): no redibuja todo el tiempo. En el juego se mece.
- Una imagen arrastrada al grupo `Plantas` o `Arboles` se vuelve PiezaPlanta / PiezaArbol sola (`MundoEditable._volver_piezas`).
- Liana con `trepable` (PiezaLiana): colgado, mantener arriba sube y mantener abajo baja (75 px/s); un toque corto se
  suelta como en las otras. Las lianas viejas no son trepables (no cambia la dificultad). Falta la animación
  `trepar_liana` (Rope Climb de Mixamo, en el lugar, 40 px/s): se queda en esa pose hasta soltarse. Llegaron también Climbing, Free Hang Hop Left/Right y Freehang Drop (en `fuentes/3d/nino`).
- **Paredes escalables** (Oscar eligió esta opción): `escalable` en PiezaSuelo, en PiezaPlanta sólida (roca) o en
  PiezaPlanta sin sólido (liana sobre la pared: capa `Nino.CAPA_ESCALAR`, se sigue pero no se pisa). `NinoEscalar`:
  saltando contra ella se agarra; mantener arriba/abajo sube/baja (trepar_liana, 40 px/s); arriba de todo pasa el borde
  con `escalar_arriba` (Climbing, vía `NinoTrepar.agarrar(dir, anim)`); toque arriba = salta hacia atrás; toque abajo =
  se suelta (cerca del suelo con `soltar_pared`, Freehang Drop). **Oscar: nada de Spider-Man** — se escala por
  PRESAS (piedritas, raíces, lianas sobre la pared con Escalable, sin Sólido): pasa a la siguiente si queda al alcance de
  la mano (`NinoEscalar.ALCANCE`, de 50 px arriba de las manos a 60 abajo); más separadas, no sigue. Los Free Hang Hop no se usan: son de costado al
  personaje y con la cámara de lado no se ven. `render_3d.py lista destino [nombres]` renderiza solo esas.

## Marcadores temporales (18/12/2026)

- `scripts/juego/marcadores.gd` (`Marcadores.ACTIVOS`): carteles cada 1000 px (A = mundo 1, B = mundo 2, C = mundo 3; A1, A2…)
  en cada piso, y arriba a la izquierda el tramo y la x/y del niño. Oscar los usa para decir dónde hay un problema
  ("B32" = mundo 2, x 31000–32000). Sacarlos (ACTIVOS = false) cuando Oscar lo pida.

## Cómo probar (obligatorio antes de subir)

Godot 4.8, renderer GL Compatibility. En esta notebook: `C:\Users\Lenovo\Godot\Godot_v4.8-stable_win64.exe`.

1. Importar: `godot --headless --path . --editor --quit` (sin errores).
2. Capturas del juego en el tamaño del teléfono (780x360):
   ```
   godot --path . --resolution 780x360 --fixed-fps 60 -- --captura=C:/tmp/c.png --x=<x> --y=<y> --sin_eventos --cuadros=<n> --fotos=<lista>
   ```
   Otras opciones: `--solo=<tipo de evento>`, `--derecha`, `--izquierda`, `--desde`/`--hasta` (segundos), `--sigilo`, `--arriba=<lista>`, `--registro=N`.
   **Mirá las imágenes**: apoyo de cada objeto, nada flotando, nada cortado.
3. Subir: commit + push a `main` (rama única). GitHub Actions (`.github/workflows/compilar.yml`) compila en ~1–2 min:
   - APK en **Releases** (la última «Prueba N»).
   - Versión web en el repo público `oevillajip-lab/tove-demo` → https://oevillajip-lab.github.io/tove-demo (usa el secreto `TOKEN_DEMO`).
   - Revisá con `gh run list -L 1` que haya salido bien.

## Cómo está armado

- Cada mundo es una escena **editable** en el editor: `escenas/mundo_XX/mundo.tscn`, con grupos `Suelo` (PiezaSuelo, polígonos), `Arboles`, `Plantas` (con opciones sólido / resbala / solo_arriba), `Lianas`, `Eventos` (PiezaEvento con PiezaMarca hijas) y `Puntos` (Control, Inicio, Prueba, Luz). `Escena.cargar` lee eso. Scripts del editor en `scripts/editor/`.
- El terreno, su borde rugoso y el pasto se dibujan con `scripts/escena/terreno.gd` (también se ve en el editor).
- Niño: `scripts/personajes/nino.gd` + módulos (NinoTrepar, NinoRamas, NinoLiana, NinoBordes, NinoSuelo, NinoAnim, NinoManos).
- Animaciones: una carpeta por movimiento con cuadros `00.png…` y `anim.json` (fps, bucle, ancla, escala).
- Modelos 3D (Tripo + Mixamo) → siluetas con Blender por Python (`pip install bpy`): `herramientas/render_3d.py` (niño), `render_jasy.py` (Jasy con vara), `render_antorcha.py` (niño con la leña y Pombero). Cámara de costado fija, `PX_M 240`.
- Sonidos: `herramientas/preparar_sonidos.py` (ffmpeg: limpia, recorta silencio, normaliza) → `sonidos/*.ogg`.

## Mundo 1 (terminado y pulido; no romperlo)

- **Apertura:** hombres en silueta solo en la primera tierra, hasta el primer barranco (marca `retirada_x`). Nunca saltan ni trepan. Persiguen en grupo; si te alcanzan (a medio cuerpo) **no pegan**: te rodean de pie, se corta el control y **el juego reinicia desde el principio** (se pierden los puntos de control). Si saltás el barranco, se quedan en el borde mirando ~6 s, giran y salen de pantalla; si volvés a su tierra, reaparecen y persiguen. Otras muertes reaparecen en el último punto de control.
- Charco de pecaríes: más rápidos que el niño; se pasa con sigilo, subiendo al árbol y cruzando por la rama. Si colgás bajo de la rama te alcanzan (miden por los pies del niño).
- Árbol gigante que cae y queda de rampa; liana con balanceo chico (justo para llegar al otro borde).
- **Final:** mientras está colgado de la liana no aparece el jaguar. Al aterrizar suena el rugido sin verse; al moverse, el jaguar salta el barranco de atrás y persigue (más rápido que el niño). Si lo alcanza salta, cae y queda echado encima tapándolo. Si llega al **Jasy Jateré**: está agachado en el pasto → silba → se levanta → el jaguar frena, mira y huye → el Jasy camina 6 pasos hacia el niño → pausa → gira y se va corriendo con una risa de niño (`sonidos/jasy_risa.ogg`, todavía no existe) → vuelve el control.
- **Urutau** frente a la luna: canta una vez al pasar, con el pico abierto todo lo que dura el canto grabado por Oscar; vuelve a cantar solo si retrocedés más de 1500 px y volvés.
- Una vez que oscurece, retroceder no vuelve a la siesta.

## Mundo 2 (en diseño; lo acordado con Oscar)

Reutiliza base, pasto, arbustos, troncos y piedras. Es de noche. Contenido acordado:
- Troncos como obstáculos, árboles frondosos para trepar, más charcos.
- **Yacarés** (cocodrilos): el agua es mortal; se cruza saltando entre ramas o con lianas.
- **Lianas** para cruzar (2D; lo nuevo es la animación del niño al agarrarse, de Mixamo).
- **Escalar** = camino muy empinado: con sigilo se sube lento; si corrés o saltás, resbalás hasta abajo.
- **Murciélagos:** si no pasás en sigilo te atacan y el niño corre solo hacia atrás hasta un punto.
- Búhos y animales desenfocados en primer plano.
- **La leña encendida** (NO es una antorcha con trapo: es una raja de leña de la fogata):
  - El niño la levanta; con ella en la mano salta pero **no trepa ni se agarra de bordes**. Puede lanzarla hacia arriba, trepar sin ella y volver a tomarla.
  - Con el golpe de la leña espanta **murciélagos y pecaríes**. Los pecaríes bloquean el paso y el jugador aprende solo que con el fuego huyen.
  - Animaciones ya hechas en `personajes/nino/animaciones/antorcha_*` (quieto, caminar, sigilo, correr, salto, golpe, encender, lanzar). Cada `anim.json` trae `"punta"`: dónde va la llama en cada cuadro.
- **El Pombero** junto a la fogata: está acostado; al acercarte se levanta (`levantarse`), junto al fuego hace **solo el gesto** de mostrar qué hacer, sin nada en la mano (`mostrar`), gira y se va **caminando lento**, sin correr (`caminar`), hasta salir de escena. Recién ahí vuelve el control y el niño enciende su leña en la fogata (`antorcha_encender`). Cuadros en `personajes/pombero/`, FBX en `fuentes/3d/pombero/`.
- **Fuego:** llama con shader + chispas y humo con partículas + halo de luz que titila. Sonido: `fuentes/sonidos/fuego.mp3` (falta pasarlo a .ogg en bucle). Pendiente: Oscar todavía no decidió si el fuego va en naranja (lo único con color) o en negro.
- Assets que se le pidieron a Oscar (prompts ya dados): árbol frondoso para trepar, tronco caído, árboles de primer plano, yacaré (8 cuadros), murciélago (6), búho (8), animales que cruzan en primer plano (carpincho, tapir, ciervo de los pantanos), fogata. Revisá `fuentes/` antes de volver a pedirlos.
- **Ojo:** el commit 433eaca («Mundo 2 (la noche), fogata…») lo hizo otra sesión sin este contexto y Oscar no quedó conforme (objetos flotando). Revisalo con él antes de seguir encima.

## Acordado con Oscar (17/12/2026, rama `pruebas/mundo-1-cinematico`)

- (Historia: antes se trabajaba en `pruebas/mundo-1-cinematico`; desde el 19/12 todo va en `main`.)
- Los mundos van de corrido, sin pausa ni fundido: `Recorrido` (scripts/escena/recorrido.gd) junta todos los
  mundos de `Juego.MUNDOS` en un solo recorrido (cada uno empieza donde termina el suelo del anterior; se saca
  la pared final y, si las alturas no coinciden, se agrega una loma suave). Fondo y capas: las del mundo 1.
  Pruebas: `--mundo=2 --x=5150` = x dentro del mundo 2. Para editar, cada mundo sigue en su propio mundo.tscn.
- Fondo: 6 capas superpuestas en gris (el juego les pone el color de la hora) con bruma entre capas:
  cielo 0,02 · montañas 0,08 · lomas 0,16 · bosque lejano 0,28 · medio 0,42 · cercano 0,60.
  Siesta amarillenta, después se oscurece. Sin luces pintadas: sol/luna, rayos y niebla los hace Godot.
- Luz por shaders (no Light2D): sol que baja con la hora, capas más lavadas cerca del sol, rayos entre
  capas 3–5, y **claros** (marcas en mundo.tscn) con haz al suelo; el niño adentro recibe el mismo
  borde de luz (contraluz) que junto al fuego. De noche, luz de luna.
- Fogata normal: con la llama le llega a la rodilla al niño (~30–35 % de su alto), delante del pasto.
- Plantas nuevas (ZIP ARBOLES-ARBUSTOS): una carpeta por especie, cada especie en un solo mundo;
  si faltan, se toman del mundo N±4 (1↔5, 2↔6, 3↔7, 4↔8). El mundo 1 conserva sus plantas.

## Mundo 2: lo que ya está hecho (17/12/2026)

- Eventos en `mundo.tscn` (grupo Eventos, nombres `noche_*`), puestos con `herramientas/poblar_mundo_02.gd`
  (se puede volver a correr; después se mueven a mano): ñakurutú sobre rocas/tocones que ulula y se va
  (`buho`), yacarés en los charcos 1 y 4 con liana encima (`yacare`), carpincho que huye, 3 colonias de
  murciélagos (`murcielagos`: sin sigilo bajan y el niño corre solo hasta `retroceso_x`), Pombero
  (`pombero`), pecaríes que bloquean el charco 3 y huyen del fuego, animales que cruzan.
- La fogata se movió a x 18150 (mitad del mundo) para que la leña sirva en este mundo. La leña se pierde
  en el pozo de la liana de 32525 (con la leña no se agarra: hay que lanzarla o dejarla).
- Leña: `scripts/personajes/nino_lena.gd`. Tocar junto a la fogata = encender; tocar con leña = golpe
  (espanta todo lo del grupo `miedo_fuego`); mantener y soltar = la lanza hacia arriba; tocar cerca = recogerla.
  Prueba: `--lena` arranca con la leña encendida.
- Biblioteca de animales (siluetas de Oscar, `fuentes/animales/fauna_1..4.png`, una fila por animal) →
  `herramientas/importar_fauna.py` (escala y animaciones de cada uno ahí): tucán, carpincho, oso hormiguero,
  coatí, yacaré, murciélago, búho (ñakurutú), grulla, mono, mono capuchino, picaflor, polilla, grillo, rana,
  sapo, serpiente, águila, alacrán, araña, cascabel; más jaguar/agachado y tapir/correr. Garza en `animales/garza`.
  Para sumar una lámina nueva: guardarla en fuentes/animales y agregar sus filas en FAUNA.

## Base general (17/12/2026)

- `escenas/base.json`: lo que un mundo no define en su escena.json lo toma de ahí (hoy: `matas_camino`,
  matas negras de 55–120 px delante de personajes y animales, en todo el suelo menos pozos y agua).
  Para sacarlas en un mundo: `"matas_camino": {}` en su escena.json. `hundir_solidos` (0.25; el mundo 1 queda en 0.1):
  rocas/tocones/troncos se apoyan en lo más bajo bajo todo su ancho y se meten ese tanto en la base. Código: `BaseCamino` + `Matas` (compartido con la base lejana).
- Obstáculos del Mundo 2 agrandados ~45 % (`herramientas/agrandar_obstaculos.gd`, tope 165 px). Las rocas planas
  quedan en 118 px: más altas, por su borde redondo, el niño no las trepa. Probado que se pasan todos.

## Sistemas para mundos que suben (17/12/2026, para el Mundo 3)

- **Cámara vertical:** sube hasta lo más alto del mundo (`arriba`, lo calcula Recorrido); trepando o colgado deja
  al niño al 62 % de la pantalla. Arriba de todo, el cielo es el color de la hora (nunca un vacío).
- **Varios pisos:** sólidos, matas (`BaseCamino` siembra por cada borde de suelo), fogata, búho y Pombero se
  apoyan en el piso de abajo de donde se ponen (`y` en su cfg).
- **Eventos por lugar:** un PiezaEvento puesto a una altura (y ≠ 0) se dispara al llegar cerca (`radio`, 450).
  **Guardar** (PiezaPunto): punto de control que vale al tocarlo parado (el último tocado).
- **Piedras:** `pedrera` en "objetos" (tocar = sacar una piedra; mantener y soltar = tirar, siempre el mismo
  arco: ~180 px de alto y la cima a ~233 px adelante del niño). Las piedras chocan con paredes, golpean
  "blancos" y hacen ruido (grupo `oyentes`, `oir(pos, fuerza)`). Módulo: `scripts/juego/objetos_mundo.gd`.
- **PiezaQueCae** (`scripts/objetos/pieza_que_cae.gd`, tipo "cae" en objetos): se pisa siempre, avisa (tiembla,
  polvo) y cae a su destino; queda caída aunque el niño muera. Disparo "golpe" (cuña) o "pisar".
- **ArbolAlto** (`scripts/objetos/arbol_alto.gd`, editor: grupo `ArbolesAltos`, `PiezaArbolAlto`): árbol para
  trepar del alto que haga falta, ramas a los lados cada `paso` (≤150).
- **Arte del Mundo 3** (láminas de Oscar en `fuentes/mundo3_arte/`, una fila por lámina) → `herramientas/importar_mundo3.py`:
  piedras (`objetos/piedras`, una al azar), cuña y bloque (`objetos/bloque`: cuna, sostenido, cayendo, asentado),
  rama que se quiebra (`objetos/rama`), frutas (`objetos/frutas`), lianas rotas y raíces (`vegetacion/colgantes`),
  grava (pedrera) y animaciones nuevas: `aguila/picado`, `mono_capuchino/sacudir`, `mono/aullar` (carayá).
- **Prototipo del Mundo 3 (tramos 1–3):** `herramientas/generar_mundo_03.gd` + `escenas/mundo_03/escena.json`.
  Probado: rama → terraza; piedra desde la pedrera (x 1757) → la cuña suelta el bloque → bloque → primera rama;
  cima del pilar → liana saltando justo en el borde → cerro de enfrente. Prueba: `--mundo=3 --x=... --y=...`.
