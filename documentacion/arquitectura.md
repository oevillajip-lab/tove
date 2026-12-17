# Tové — arquitectura artística escalable

Estado: recorrido y base implementados. Las capas propuestas siguen en diseño. Complementa CLAUDE.md sin sustituir sus reglas.

## Principios
- Máximo 300 líneas por archivo de código o documentación mantenido a mano; revisar formatos generados antes de dividirlos.
- Reutilizar sistemas existentes; separar responsabilidades y organizar por función y mundo.
- Proteger main y el Mundo 1 jugable. Consultá las ramas en [COORDINACION.md](../COORDINACION.md).
- Un cambio por vez, validar, compilar y avisar. No publicar una demo experimental sobre la estable.
- Completar el juego con arte IA provisional y sustituirlo posteriormente por ilustración humana.
- Separar identidad, textura, geometría, colisiones, anclajes, animación y comportamiento.
- Registrar dimensiones, origen, escala, capa, referencias y puntos de contacto de cada recurso.

## Terreno y apoyos
- Base física continua según la geometría real del recorrido, con huecos y obstáculos intencionales.
- Conservar PiezaSuelo, terreno.altura_en() y Escena._apoyo() donde sirvan.
- Maleza, pasto y arbustos apoyados en la base, dibujados delante de los pies y patas para ocultar parcialmente sus contactos. No sustituyen la colisión.
- No elevar objetos por el borde transparente de una textura. Definir ancla de apoyo según la geometría visible.
- Árboles de suelo firme: base del tronco y raíces en contacto natural con el terreno; hundimiento cuando corresponda.
- Árboles de raíces altas o largas: reservar preferentemente para agua, charcos o zonas inundadas; raíces conectadas al fondo o margen real. No flotar.
- Revisar apoyo también en pendientes, ramas, copas y capas ambientales. No ocultar errores físicos con vegetación.
- Animales de fondo: puntos de apoyo y trayectorias en coordenadas de su capa; oclusión por troncos y follaje. Sustituir arte ajustando anclajes, no comportamiento.

## Capas propuestas (orden visual de frente a fondo)
1. Primer plano negro desenfocado.
2. Plano jugable negro pleno, con base física y cobertura vegetal frontal.
3. Bosque cercano.
4. Bosque intermedio vivo.
5. Bosque distante.
6. Atmósfera dinámica (puede intercalarse entre capas).
7. Cielo.
Separar luces, niebla, partículas, reflejos y viento del arte. Paralaje horizontal y vertical. Mantener GL Compatibility y comprobar Android/web.

## Mundos
Viaje continuo desde la siesta hasta la noche, amanecer y Yvy Marã’ẽỹ, sin fundido negro entre etapas. Se planifican ocho mundos. Hoy se unen los dos primeros.
Exploración opcional de copas, cuevas y miradores por curiosidad, sin recompensa obligatoria.

## Documentación prevista
- Dirección artística y sistema de capas.
- Iluminación y recursos/anclajes.
- Por mundo: paleta, referencias, capas y parámetros ambientales.
- Registro de cambios y pruebas.
Revisar carpetas existentes antes de mover archivos. Las paletas y referencias concretas se documentarán por mundo conforme se aprueben.

## Primer cambio
2026-12-17: rama experimental y este documento. Sin cambios de código ni recursos gráficos. Pendiente auditar apoyos, raíces, capas y flujo de compilación experimental.

## Recorrido continuo

`Recorrido.unir` recorre `Juego.MUNDOS`, quita la pared final de los tramos intermedios y desplaza el suelo, los eventos, las marcas y los puntos de control. Si el desnivel alcanza 20 px, intenta unir los tramos con una loma. Se conservan el fondo, la luna y las capas del primer mundo. Para probar con `--mundo=2`, contá `--x` desde el inicio de ese mundo.

### Base general

`escenas/base.json` aporta las claves ausentes. Cada pieza sólida recibe el valor de `hundir_solidos` de su mundo (25 % por defecto, 10 % en el primero). Las rocas planas del segundo quedan en 118 px para que el niño pueda treparlas. Los demás obstáculos agrandados tienen un tope de 165 px.

`BaseCamino` usa `Matas.sembrar` para cubrir los pies con matas negras de 55 a 120 px delante de los personajes. Evita agua y pozos. La base lejana comparte la siembra. Hoy el recorrido entero usa la configuración de matas del primer mundo.

### Mundo 2 y fauna

En Eventos, buscá los nodos `noche_*` de `mundo.tscn`. El ñakurutú ulula y se va, el carpincho huye y otros animales cruzan. Hay yacarés en los charcos 1 y 4, pecaríes en el 3 y tres colonias de murciélagos con una marca de retroceso. La fogata del Pombero está en x 18150. Antes de la liana de x 32525, soltá la leña mediante un lanzamiento. Si cae al pozo, se pierde. [Controles](../README.md#mundo-2-la-noche).

Las láminas `fuentes/animales/fauna_1.png` a `fauna_4.png` aportan una fila por animal. La tabla `FAUNA` de `herramientas/importar_fauna.py` asocia filas, escalas y animaciones. Importar una especie la deja disponible en la biblioteca. Su aparición depende de los eventos del mundo.
