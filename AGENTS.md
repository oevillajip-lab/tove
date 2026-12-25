# Tové · Guía de entrada para cualquier asistente

Oscar dirige Tové. Respondé breve, en español con voseo. Antes de intervenir, leé esta guía,
[el estado del equipo](COORDINACION.md) y [las reglas de juego y pruebas](CLAUDE.md).
Si ya leíste un archivo en esta sesión, no repitas el circuito. Para arte consultá [GEMINI.md](GEMINI.md).
Si Oscar solo pide mirar el repositorio, revisá el estado y resumilo sin cambiar archivos.

## Dirección de Oscar · Capas, recorrido y vida del monte

### Reglas innegociables · Estilo Limbo / Inside, 3D real y física con sentido

Aplica a **Gemini (Antigravity), Claude y Codex (GPT)** sin excepción:

- **Estilo *Limbo* / *Inside* (Playdead):** prohibido rellenar mundos con "correr → liana → barranco → liana" repetido. Cada tramo debe tener una idea propia, tensión, sorpresa física o acertijo natural legible sin texto.
- **Personaje principal y TODOS los mitos (Mundos 1 a 7) en 3D con esqueleto real:** todos los personajes que actúan (niño y mitos) se hacen con modelo 3D + esqueleto interno (Tripo / Mixamo / Blender) renderizado a silueta negra plena animada. **Nunca** poner un mito como una sola imagen estática moviéndose como cartón.
- **Física y causa real siempre (cero magia):**
  - Nunca caen piedras ni rocas de la nada: si algo cae, tiene que verse claramente el techo de roca, ladera, pendiente o tronco de donde se desprende y la causa (temblor, sacudida, impacto).
  - Respetar la gravedad y la inclinación: un tronco inclinado hacia la izquierda **nunca** cae hacia la derecha por vibración; un niño no mueve troncos gigantes.
  - Todo animal o personaje que camina, corre o salta necesita una base o apoyo real (nunca flotando).
- **Encuentro de Mbói Tu'ĩ (Mundo 5, con modelo 3D + esqueleto):** viene nadando con movimiento real de serpiente (cuerpo parcialmente oculto en el agua/matorrales), se acerca y se agacha mirando al niño, hace el gesto con la cabeza para que suba, el niño trepa automático a su cabeza/lomo, Mbói Tu'ĩ gira lentamente y lo cruza por el agua (~3–4 s), baja la cabeza para que el niño baje a la otra orilla, se levanta imponente y se sumerge o sigue su viaje.
- **Modelos acordados para ahorrar cuota:** Claude = **Opus en esfuerzo bajo** (`--model opus --effort low`); Codex = **modelo máximo en esfuerzo bajo** (`model_reasoning_effort="low"`); Antigravity = **Medium**.

### Capas de adelante hacia el fondo

Tomá como referencia seis o siete capas en total. Si el paisaje necesita más
profundidad, extendé el fondo hasta la octava o novena capa.

1. **Primerísimo plano.** Árboles, hojas que caen y animales pasan desenfocados
   frente a la cámara. Incluí cruces ocasionales de animales bien cerca del jugador
   para que se perciba la profundidad.
2. **Arbustos de la base.** Van delante del piso, del niño y de los animales.
   Tapan parcialmente los pies y las patas para disimular imperfecciones del movimiento.
3. **Piso y acción.** Acá están el terreno, los personajes, los obstáculos y el recorrido jugable.
4. **Fondo inmediato.** Detrás del terreno van elementos como el chorro de una cascada.
   El relieve debe ocultar el comienzo del chorro para que el agua parezca salir de la roca.
5. **Desde la quinta capa hacia el fondo.** Combiná distintos planos de monte con
   árboles, arbustos y escenas de fauna. Incluso en los planos más lejanos tiene
   que haber movimiento e interacción.

**Lluvia.** Ya está distribuida entre capas. Conservá su ubicación.

### Cómo armar y animar el fondo

- **Las referencias guían la composición.** Conservá la paleta de Tové, las siluetas
  realistas y los recursos del catálogo. Desde la capa 3 prolongá visualmente el suelo
  hacia el horizonte. Alterná orillas, cursos de agua, caminos y franjas de monte
  cada vez más frondoso. Dejá claros para ver los árboles pequeños a la distancia.
  Cada plano debe tener vida, aunque sea el movimiento del agua entre dos escenas.
- **Usá apoyos reales.** Los monos saltan entre ramas visibles. El carayá se agarra
  y aúlla desde el árbol. Alterná esos momentos con el vuelo de un búho o de garzas.
  Mantené la escala y el tono de cada plano también durante la animación.
- **La tala es parte de la historia.** En cada mundo caen dos o tres árboles grandes
  de fondo en momentos separados. Se oye el corte y la caída. Cada árbol gira desde
  su base y queda caído al retroceder. Conservá intactos los controles, las colisiones,
  el recorrido y las posiciones guardadas en Godot.
- En los mundos 1 a 4, `scripts/escena/fondo_vivo.gd` coordina los turnos y las talas
  (2, 3, 2 y 2). Revisá `orilla.gd` para el relieve y `fauna_fondo.gd` para los animales.
- **Primero el suelo.** En cada plano donde vaya a caminar fauna, construí una base
  continua bajo su recorrido. Apoyá ahí los árboles y arbustos del catálogo.
  Las patas deben seguir el relieve durante todo el cruce, incluso a lo lejos.
- **Un color por plano, sin transparencias.** Nunca uses transparencia (`modulate.a < 1`)
  en capas de escenografía: son planos opacos superpuestos de adelante hacia atrás con
  escalas decrecientes que dan profundidad real y dejan ver la luna. Los arbustos y árboles
  chicos de cada base reaccionan al paso de la fauna del fondo, y hay cruces ocasionales
  de fauna y aves desenfocadas en primerísimo plano.
  Todo animal o mito del fondo lleva exactamente el `tono` de su plano, nunca uno más oscuro (Oscar, 23/12). Si no se lee, se le
  abre un claro entre los troncos; no se lo oscurece.
- **Lo gigante de adelante nunca molesta (Oscar, 23/12).** Los animales de tierra que pasan pegados a la cámara muestran solo
  el lomo (20 %) por encima del pasto, nunca panza ni patas; pasan solo con el niño a nivel del suelo y si toda la pantalla es
  suelo parejo, sin pozo, barranco ni charco a la vista (`CruceFrente`, `cruces_frente`). Los árboles gigantes desenfocados dan
  profundidad, pero no tapan nada que se salte, se trepe o se resuelva: `Frente` los corre solo al claro más cercano
  (`ZonasClave`, `arboles_frente`). Comprobar con `herramientas/probar_frente.gd` y mirando capturas.
- **Una escena de fauna a la vez en todo el fondo.** Puede intervenir un animal
  solo, una manada o varios animales que interactúan. Evitá que se crucen especies
  sin reaccionar entre sí, como un jaguar y un aguará guazú que se ignoran.
- **Todo entra y sale de la pantalla (Oscar, 23/12).** Ningún animal ni mito, tampoco en los planos del fondo, aparece ni desaparece a la
  vista ni con transparencia: entra desde afuera y sale por sus propios medios. Usá `Vista`, nunca una distancia fija. Comprobar con
  `herramientas/probar_fondo.gd`.
- **Variá al azar la escena y la pausa entre apariciones.** Esperá a que termine
  la acción y salgan de cuadro sus protagonistas antes de iniciar la siguiente.
  El niño puede seguir avanzando mientras tanto.

Ejemplo de secuencia posible, sin imponer un orden fijo:

1. El jaguar persigue y caza al ciervo. Durante toda la cacería solo se ven ellos dos en el fondo.
2. Tras una pausa, un tapir cruza corriendo y sale de cuadro solo.
3. Más tarde aparece un aguará guazú (lobo de crin). Se detiene, observa, da un salto y se va.
4. A lo lejos cruza una manada de pecaríes sobre su propia base. Usá el sonido
   característico de los pecaríes que ya tiene el juego.

### Cómo construir un recorrido natural

- Revisá todo el catálogo del proyecto y `fuentes/` antes de elegir. Aprovechá los
  recursos existentes. No descartes un árbol porque todavía no tenga ramas marcadas.
- Usá los árboles de Oscar de `vegetacion/arboles/` y sus ramas reales. Los grandes
  deben ser trepables y los medianos también pueden serlo. Prepará los agarres
  sobre la silueta y respetá el salto real del niño.
- Si la primera rama queda alta, resolvé el acceso con piedras, troncos, lianas
  o el borde de un barranco desde donde se pueda saltar al árbol.
- El entorno puede abrir el camino. Una ráfaga o un temblor puede hacer caer un
  tronco apoyado contra un árbol y formar una rampa o un puente. También puede
  soltarse una liana o rodar una piedra hasta quedar al pie del árbol como apoyo.
- Integrá cada obstáculo al paisaje. Nada de piedras cuadradas, rectangulares
  o triangulares, plataformas de palos, ramas equidistantes ni laderas en escalera.

- **Ninguna liana cuelga de la nada (Oscar, 25/12).** Su punta de arriba va metida en una rama o roca dibujada, o queda siempre fuera de
  cuadro. Comprobar con `herramientas/probar_colgadas.gd`.
- **Los animales saltan los pozos (Oscar, 25/12).** Ninguno sigue corriendo por el aire: despega en el borde, vuela estirado y cae en tierra
  (`AnimalHuye`).
- **Nada cortado arriba.** Todo cerro, techo o terreno superior sigue hasta salir de cuadro o termina en un borde natural
  apoyado. Mirá cada tramo también desde abajo: si se ve un pedazo suelto o recto en el aire, está mal.

- **Cuevas (Oscar, 23/12).** Una cueva va dentro de un cerro que sale de cuadro: nunca se ve el cielo por detrás ni la entrada y la
  salida a la vez. Toda cueva, sin excepción, lleva en la pared del fondo grabados reales del Paraguay, como raspados
  (`grabados`). No inventar signos: salen de `crear_grabados.py`, que cita los estudios. Distintos en cada cueva. Desde afuera se tiene que
  entender que es una cueva: por la boca entra apenas la luz de afuera (en la del Pombero, mundo 5, no: es un hueco sin luna; Oscar, 24/12). La oscura es la cueva, nunca la pantalla entera.
- **Color de la luz (Oscar, 24/12).** Lo que toca el fuego se ve amarillento (`Nino.FUEGO`); lo que toca la luna, blanquecino (`Nino.LUNA`).
  Ningún degradé muestra rayas: los de textura van con `Tramado.poner` y los de shader con `tramar()` (`shaders/tramado.gdshaderinc`).
- **Pollitos = Pombero (Oscar, 24/12).** Antes de verlo se oye piar pollitos, despacito (`Pollitos`). No usar ese sonido para otra cosa.

- **Revivir a salvo (Oscar, 23/12).** Al morir se vuelve a un lugar fijo donde se pueda seguir jugando, nunca en medio de lo que mató.
  Lo que persigue o arrasa va en el grupo `peligros` y contesta `acecha()`: mientras tanto no se guarda el punto de control ni
  empieza otro peligro (`Peligros`). Al reaparecer cada peligro arranca de cero y el que ya se pasó no vuelve; una persecución
  recién sale cuando el niño se mueve. Comprobar con `herramientas/probar_revivir.gd`.
- **El fuego nunca nace de la nada (Oscar, 23/12).** Crece siempre desde uno que ya existe: alguien que arde toca a otro o a una mata, y de
  ahí a la de al lado. En el cerco de los Yvy Póra el niño nunca pierde el control y es él quien quema al primero. Los relatos de Oscar se
  hacen en su orden y completos: si algo no se entiende se pregunta, no se reemplaza.
- **Nadie es intocable (Oscar, 23/12).** Todo lo que hace daño lo hace si el niño está a su alcance, esté agarrando algo, sacudiendo la leña o
  subiendo. Se mide con `Alcance.llega`, nunca con `nino.trepando` (esa marca solo dice que está ocupado). Lo salva la altura de verdad.
  Los gestos son rápidos porque se les sacan las pausas (`"orden"` y `"libre"` en anim.json), no por pasarlos acelerados. Sacudir la leña no
  frena: `antorcha_agitar` (parado) y `antorcha_agitar_correr`. El fuego también mata al que se queda (`Espinal`, `Incendio`).
- **Qué mata en una manada:** del pecarí para arriba matan; los animales chicos solo hacen trastabillar.

### Acertijos y encuentros

- Hacé que el niño observe, pruebe, vuelva sobre sus pasos y vea qué cambió.
  Una liana corta puede colgar de una rama real. Un tronco puede ceder al trepar
  o al golpearlo con piedras. Dejá una salida para reintentar desde el fondo del pozo.
- **No es un juego de solo correr, saltar y sortear obstáculos:** avanzar requiere
  descubrir situaciones vivas del monte, 100 % naturales (nada construido por humanos).
  Incluí sorpresas físicas y de fauna: rocas o troncos que caen de golpe, animales que
  asustan y obligan a escapar, laderas/barrancos donde el niño se desliza rápido hacia
  un abismo y debe saltar justo antes para agarrarse a una liana, piedritas bien visibles
  para tirar y resolver pasos, e interacciones encadenadas de la naturaleza (ej.: usar un
  peligro del entorno como abejas/avispas y refugiarse en el agua o agachado para que
  espanten a un animal que bloquea el camino).
- Evitá armas, luces artificiales, escaleras, muebles y objetos fabricados.
  Las ideas de la cabaña, insectos y natación quedan para evaluar más adelante.
- Cada mito entra de manera memorable y ayuda con una acción visible que el niño
  pueda entender o repetir. Kurupi camina con su yaguareté. Usá siluetas negras
  plenas, sin detalles internos. Verificá los apoyos con el juego en movimiento.
- La arpía se posa sobre ramas reales. Al correr, grita, ataca y hace retroceder
  al niño sin matarlo. Cambia de árbol al volver. El sigilo permite pasar.
  No dibujes miras ni indicadores de ataque sobre el suelo.
- Reutilizá movimientos de Mixamo y mallas livianas. Omití texturas cuando
  baste la silueta. Si hacen falta, priorizá 512 px o 1K y revisá el costo.
- Para probar el sigilo, los puentes y el encuentro de D48 usá la orden del
  encabezado de `herramientas/probar_monte.gd` y verificá que informe cero errores.

### Controles táctiles · Esquema completo de Oscar

El dedo representa la mano / el agarre del niño. Implementado en `gestos.gd`, `juego.gd`, `lanzar.gd` y los módulos de `nino`.

- **Dos manos (Oscar, 23/12).** Los dos dedos nunca chocan. El primero que avanza (izquierdo o derecho) manda y solo se para al
  levantar ese. El otro salta y se sujeta, y no lo frena aunque salga torcido o se apoye antes. Colgado de rama o liana se puede
  levantar cualquiera de los dos; al levantar todos, cae. Sigilo: parado, un dedo quieto lo mantiene y el otro avanza; al soltar el
  del sigilo, corre. En las lianas de ladera alcanza un dedo. En el código cada dedo guarda lo que pide y `Gestos._aplicar` los junta:
  ningún dedo aprieta ni suelta acciones directo. Comprobar con `herramientas/probar_dedo.gd` (dos, sigilo, liana).
- **Base.** Deslizar a un lado y mantener = correr; mantener quieto = agacharse; desde ahí deslizar a un lado = sigilo despacio; arriba = saltar.
- **Lianas.** Saltar y soltar no agarra; tocar y mantener al pasar al alcance = se sujeta y no se suelta mientras mantengas el dedo. Manteniendo: balancear (izq/der) y subir/bajar (arriba/abajo). Deslizar a un costado y soltar = salta hacia ese lado (se puede encadenar otra liana/rama/borde volviendo a mantener). Soltar sin costado = cae. Las 3 variantes trenzadas anchas en ochos de `fuentes/vegetacion/lianas_12_oscar.png` no se usan como lianas colgantes (se reservan para usar acostadas sobre el monte ocultando puntas).
- **Ramas y bordes salientes.** Saltar y soltar = salta y cae sin agarrarse. Saltar y mantener (o mantener al pasar al alcance) = se agarra y queda colgado. Colgado: deslizar hacia arriba = sube y queda arriba; soltar = cae. Arriba de rama o borde: deslizar abajo y soltar = baja y cae; deslizar abajo y mantener = baja y queda colgado.
- **Doble toque.** Agarra objeto disponible (piedra, leña) o enciende la fogata. Con leña/palo en mano: doble toque (y toques seguidos) golpea/defiende. Con piedra en mano: doble toque la suelta. Junto a una liana de ladera: doble toque se agarra y queda en posición de escalar.
- **Escalar es siempre con rama y lianas** (Oscar, 22/12). Nunca una pared, roca o piedritas sin liana. Toda ladera que se sube lleva la rama que
  sale del borde y sus lianas (`RamaPared_*` y `LianaPared_*`). Hay seis juegos distintos (a..f, `herramientas/crear_pared_liana.py`): no repetir
  ninguno dentro de un mundo; se puede repetir en otro. Comprobar con `herramientas/probar_lianas.gd`.
- **Liana de ladera.** Al soltar el dedo queda quieto (no cae). Deslizar arriba y mantener = sube; abajo y mantener = baja (al tocar el piso se suelta solo); abajo y soltar = se suelta y cae, salvo que la caída lo mate (ahí sigue sujeto y hay que mantener abajo para bajar); hacia atrás (lado opuesto a la pared) = se suelta y salta hacia ese lado.
- **Lanzar objetos.** Todo lo agarrado con doble toque (piedra, leña, etc.) se lanza manteniendo presionado, deslizando en la dirección deseada (adelante, atrás, arriba, abajo, diagonal) y soltando, sin mira en pantalla.
- **Bajar por una liana de ladera.** Parado en el borde, deslizar abajo = baja y queda sujeto a la liana; mantener abajo = sigue bajando hasta el piso.
- **Empujar y estirar (Oscar, 22/12): solo con doble toque.** Avanzar contra un objeto no empuja nada. Doble toque al lado = apoya las manos y queda en posición; desde ahí, mantener hacia adelante empuja (`nino_empujar.gd`, hecho) y mantener hacia atrás estira (pendiente: falta la animación; por ahora lo suelta). Saltar u otro doble toque lo suelta. Si es pesado/fijo hace el gesto de esfuerzo sin moverlo.

## Al empezar

1. GitHub es la referencia. El repositorio es `oevillajip-lab/tove` y la única rama de trabajo es
   **`main`**. Las referencias a otras ramas en mensajes históricos ya no se aplican.
2. Antes de editar, verificá `git remote get-url origin`, `git status -sb`, `git fetch origin main`
   y `git rev-list --left-right --count HEAD...origin/main`. Si la copia está limpia en `main`
   y solo avanzó GitHub, actualizá con `git merge --ff-only origin/main`.
3. Oscar también edita en Godot. Revisá los cambios locales y quién trabaja en cada archivo.
   Preservá lo ajeno. Si hay cambios incompatibles, detené solo la parte afectada y avisá.
   Nunca fuerces un envío, descartes trabajo ni borres la copia local por rutina.
4. Verificá el estado real en el código y en GitHub. Los planes y mensajes viejos no prueban
   que una función esté implementada. Si no tenés acceso a una copia, decilo.

## La escena guardada manda

- Godot 4.8, GL Compatibility. Abrí `escenas/mundo_XX/mundo.tscn`. A1, B4, C20 y D1
  identifican tramos de 1000 px de los mundos 1, 2, 3 y 4 respectivamente.
- Respetá la posición y el tamaño guardados, incluido el desplazamiento del grupo.
  El apoyo de árboles, plantas, rocas y troncos editables ya está incorporado.
  No los vuelvas a desplazar, hundir ni agrandar al ejecutar. La colocación automática
  se reserva para piezas sin posición manual. No regeneres mundos editados ni reemplaces
  `project.godot` con el de un ZIP.
- Si tocás escenas o la carga de piezas, ejecutá desde la raíz
  `godot --headless --path . --script res://herramientas/probar_posiciones.gd`.
  Esperá cero diferencias. Revisá también capturas de 780 × 360 y probá el tramo en juego.

## Al terminar

- Registrá decisiones compartidas en esta guía y avances comprobados en `COORDINACION.md`.
  No copies la misma política en cada archivo. Separá lo probado de lo pendiente.
- Publicá solo cambios autorizados y revisados en `main`. Comprobá el commit remoto.
  Para cambios del juego, verificá la compilación y la [demo por mundos](https://oevillajip-lab.github.io/tove-demo/mundos.html)
  antes de anunciar que se puede probar. En cambios exclusivos de documentación usá `[skip ci]`.
- No publiques secretos, cachés ni archivos privados. Mantené la respuesta breve y enlazá los detalles.

## Producción de arte y ahorro de créditos
Oscar delega la preparación de recursos en el equipo. Don Arandú coordina y revisa primero el repositorio y fuentes/. Reutilizá modelos, esqueletos y movimientos. Priorizá una silueta clara y movimiento natural vistos de costado a 780 × 360. Evitá detalles que se pierden en negro.
Si falta una referencia, pedila a Don Germán cuando tenga generación de imágenes disponible. Usá Tripo solo si el movimiento requiere un modelo nuevo. Verificá el costo y el presupuesto autorizado antes de generar. Usá Mixamo para humanoides compatibles y Blender para ajustar y renderizar los cuadros. Conservá los originales para reutilizarlos.
Don Arandú entrega a Don Claudio rutas, escala, ancla y movimiento esperado. Don Claudio integra en Godot, prueba y verifica capturas antes de publicar. Indicá qué etapas se ejecutaron y cuáles siguen pendientes.
Para Tripo y Mixamo usá Microsoft Edge, donde Oscar tiene sus sesiones. No uses Chrome. Comprobá el acceso antes de iniciar una tarea.

## Producción de los ocho mundos
Oscar autorizó coordinar a Don Claudio, Don Germán y Don Arandú para avanzar de forma autónoma. Leé documentacion/ocho-mundos.md. Primero cerrar 2 y 3 y comprobar 1. Avisar por Telegram solo cuando la demo publicada sea jugable y esté verificada. Seguir después con 4 a 8. Antes de publicar un cambio de juego verificá los apoyos con capturas, las decisiones de retroceso y espera y el reintento tras cada puzle.
Antes de publicar los mundos 2 y 3 aplicá documentacion/correcciones-02-03.md. Tienen prioridad el ritmo y encuadre del Pombero y el ascenso natural sin pilares ni ramas de escalera. Avisá por Telegram del consumo verificable y de bloqueos de cuota, sin inventar cifras.
