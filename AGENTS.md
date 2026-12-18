# Tové · Don Arandú (Codex)

Leé COORDINACION.md y CLAUDE.md para recuperar el contexto. Oscar dirige el proyecto.
Codex trabaja en apoyo/chatgpt. Don Claudio se ocupa del juego en pruebas/mundo-1-cinematico.

## Cuando Oscar diga «sincronizá»

Ejecutá la sincronización de la copia abierta con la misma rama de GitHub.
Esta operación es independiente de integrar los avances de Don Claudio.
No requiere tareas periódicas ni scripts. No pidas a Oscar que ejecute comandos.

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
