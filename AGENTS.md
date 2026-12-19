# Tové · Guía de entrada para cualquier asistente

Oscar dirige Tové. Respondé breve, en español con voseo. Antes de intervenir, leé esta guía,
[el estado del equipo](COORDINACION.md) y [las reglas de juego y pruebas](CLAUDE.md).
Si ya leíste un archivo en esta sesión, no repitas el circuito. Para arte consultá [GEMINI.md](GEMINI.md).
Si Oscar solo pide mirar el repositorio, revisá el estado y resumilo sin cambiar archivos.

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

**Regla fija de Oscar: árboles reales.** Todo árbol que se trepa o forma camino usa el arte de árboles de Oscar (`vegetacion/arboles/`), con sus ramas reales como camino. Nunca ramas rectas, palos, barras, tablas lisas ni ramas a alturas parejas (escalera). Si el arte no alcanza, se cambia el tramo o se le pide el árbol a Oscar. Ver CLAUDE.md, regla 12.
