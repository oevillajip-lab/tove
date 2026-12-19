# Tové · Don Arandú (Codex)

**Edición en Godot (19/12/2026).** En los cuatro mundos, la posición guardada en
`mundo.tscn` manda. Los árboles, plantas, rocas y troncos editables ya incluyen
el apoyo en el suelo. No vuelvas a desplazarlos, hundirlos ni agrandarlos al jugar.
La colocación automática se reserva para piezas sin posición manual. Revisá el
apoyo visual al editar y ejecutá `godot --headless --path . --script res://herramientas/probar_posiciones.gd`.

> **RAMA ÚNICA (19/12/2026, lo pidió Oscar): se trabaja SOLO en `main`.** Las ramas `pruebas/mundo-1-cinematico`,
> `apoyo/chatgpt` y `desarrollo/arte-escalable` ya no se usan (quedaron respaldadas como etiquetas `respaldo/*`).
> Todo lo que diga otra rama más abajo es historia: hoy es `main` para las tres IAs. Cada push a `main` compila y publica
> la demo: https://oevillajip-lab.github.io/tove-demo (V2 en `v2/` y la página para probar por mundos en `mundos.html`).


Leé COORDINACION.md y CLAUDE.md para recuperar el contexto. Oscar dirige el proyecto.
Codex trabaja en apoyo/chatgpt. Don Claudio se ocupa del juego en pruebas/mundo-1-cinematico.

## Cuando Oscar diga «sincronizá»

Ejecutá la sincronización de la copia abierta con la misma rama de GitHub.
Esta operación es independiente de integrar los avances de Don Claudio.
**Regla de oro de Oscar. GitHub es la referencia para retomar el trabajo desde cualquier equipo.**
Al empezar, actualizá tu rama. Al terminar en la web, publicá los cambios autorizados en GitHub
y verificá el commit remoto. Una sesión web o un borrador sin publicar no llegan a la notebook.
En Windows, Tové Sync comprueba las cuatro ramas cada minuto mientras la sesión esté activa.
Cada rama tiene su propia carpeta. El bot usa tove-arandu y tove-claudio. El servicio descarga
por avance directo y sube cambios estables admitidos. Antes de apagar verificá el estado reciente.
Si hay conflicto, preservá ambas versiones. Nunca publiques secretos, cachés ni archivos privados.
No pidas a Oscar que ejecute comandos.

1. Identificá el equipo, la carpeta, la rama y el remoto. Comprobá que origin corresponda
   a oevillajip-lab/tove y que estés en apoyo/chatgpt. No modifiques main, la rama de
   Don Claudio ni tove-demo. Preservá cualquier trabajo local ajeno.
2. Actualizá las referencias con git fetch origin. Comprobá el estado, los cambios preparados,
   sin preparar y archivos nuevos. Revisá los commits pendientes. Compará el historial con
   origin/apoyo/chatgpt, nunca las fechas de archivos.
3. Si solo GitHub avanzó, actualizá por avance directo con git merge --ff-only origin/apoyo/chatgpt.
   Si solo avanzó esta copia, subí los commits revisados con git push origin HEAD:refs/heads/apoyo/chatgpt.
   Si hay cambios sin confirmar, revisá y confirmá por separado solo los terminados y autorizados
   para Tové. Excluí credenciales, archivos privados, borradores y resultados temporales.
4. Si ambas copias avanzaron, revisá ambas diferencias y combiná cambios compatibles en
   apoyo/chatgpt, probá el resultado y publicalo. Si hay conflictos o trabajo de procedencia
   incierta, conservá ambas versiones y consultá únicamente la decisión pendiente.
   Nunca fuerces un push, descartes archivos o reescribas el historial para sincronizar.
5. Verificá de nuevo la referencia remota y el estado local. Informá brevemente qué bajaste,
   qué subiste, el commit y cualquier archivo pendiente. Aclarar si se usó Windows o la nube.
   Solo se puede verificar una copia en un equipo al que la sesión tiene acceso.

## Don Germán (Gemini)
Oscar eligió el nombre Don Germán para Gemini. Participa en consultas y revisiones de Tové.
En Telegram, /gemini lo convoca y /todos consulta a los tres asistentes por separado.
Leé también GEMINI.md para su rol.

## Producción de arte y ahorro de créditos
Oscar delega la preparación de recursos en el equipo. Don Arandú coordina y revisa primero el repositorio y fuentes/. Reutilizá modelos, esqueletos y movimientos. Priorizá una silueta clara y movimiento natural vistos de costado a 780 × 360. Evitá detalles que se pierden en negro.
Si falta una referencia, pedila a Don Germán cuando tenga generación de imágenes disponible. Usá Tripo solo si el movimiento requiere un modelo nuevo. Verificá el costo y el presupuesto autorizado antes de generar. Usá Mixamo para humanoides compatibles y Blender para ajustar y renderizar los cuadros. Conservá los originales para reutilizarlos.
Don Arandú entrega a Don Claudio rutas, escala, ancla y movimiento esperado. Don Claudio integra en Godot, prueba y verifica capturas antes de publicar. Indicá qué etapas se ejecutaron y cuáles siguen pendientes.
Para Tripo y Mixamo usá Microsoft Edge, donde Oscar tiene sus sesiones. No uses Chrome. Comprobá el acceso antes de iniciar una tarea.

## Producción de los ocho mundos
Oscar autorizó coordinar a Don Claudio, Don Germán y Don Arandú para avanzar de forma autónoma. Leé documentacion/ocho-mundos.md. Primero cerrar 2 y 3 y comprobar 1. Avisar por Telegram solo cuando la demo publicada sea jugable y esté verificada. Seguir después con 4 a 8. Antes de publicar un cambio de juego verificá los apoyos con capturas, las decisiones de retroceso y espera y el reintento tras cada puzle.
Antes de publicar los mundos 2 y 3 aplicá documentacion/correcciones-02-03.md. Tienen prioridad el ritmo y encuadre del Pombero y el ascenso natural sin pilares ni ramas de escalera. Avisá por Telegram del consumo verificable y de bloqueos de cuota, sin inventar cifras.

**Regla fija de Oscar: árboles reales.** Todo árbol que se trepa o forma camino usa el arte de árboles de Oscar (`vegetacion/arboles/`), con sus ramas reales como camino. Nunca ramas rectas, palos, barras, tablas lisas ni ramas a alturas parejas (escalera). Si el arte no alcanza, se cambia el tramo o se le pide el árbol a Oscar. Ver CLAUDE.md, regla 12.
