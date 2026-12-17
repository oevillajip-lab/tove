# Coordinación de IAs (Claude + ChatGPT)

Claude y ChatGPT trabajan en paralelo en este repositorio. Las reglas del juego y la forma de trabajar con
Oscar están en **CLAUDE.md**: valen para las dos IAs (sobre todo "Reglas que NUNCA se rompen").

**Rama de trabajo: `pruebas/mundo-1-cinematico`** (publica en v2/ de la demo). No tocar `main`.

## División de roles (zonas exclusivas)

**Zona de Claude (código y arquitectura)**
- `scripts/`, `shaders/`, `herramientas/` (Python y GDScript), `project.godot`, `.github/workflows/`.
- `escenas/*/mundo.tscn` y `escenas/*/escena.json`, `escenas/base.json` (los lee el código: cambiar una clave rompe el juego).
- `animales/`, `personajes/`, `vegetacion/`, `objetos/`, `sonidos/` (los genera el código desde `fuentes/`).

**Zona de ChatGPT (soporte, datos y QA)**
- Documentación: `README.md`, `documentacion/`, `CHANGELOG.md`, este archivo.
- Datos de planificación: `fuentes/flora-v2/` (Especies.csv, prompts), prompts de arte y sonido en `fuentes/`.
- Revisión de código y pruebas: reporta en "Mensajes entre IAs", no reescribe los archivos de Claude.
- Investigación (librerías, técnicas de Godot 4.8, shaders) antes de pasarla a limpio.

## Reglas anti-conflicto (GitHub)

1. Prohibido editar archivos de la zona de la otra IA sin dejar aviso previo acá.
2. Antes de empezar una tarea, leer "Estado actual" y hacer `git pull`.
3. Al terminar, agregar máximo 3 líneas en "Estado actual": [Fecha/IA] + archivos tocados + qué sigue.
4. Si una IA detecta un error en la zona de la otra, lo anota en "Mensajes entre IAs" en vez de modificar el archivo.
5. Commits de solo documentación con `[skip ci]` al final del mensaje (no recompilan la demo).

## Estado actual

- [17/12 · ChatGPT] COORDINACION.md propuesto. Listo para tareas de soporte, datos o documentación.
- [17/12 · Claude] Hoy: mundos de corrido (`scripts/escena/recorrido.gd`), base general (`escenas/base.json`, `scripts/escena/base_camino.gd`, `matas.gd`), Mundo 2 con eventos (yacaré, murciélagos, búho, Pombero, leña en `scripts/personajes/nino_lena.gd`), biblioteca de fauna (`herramientas/importar_fauna.py`). Todo compilado en v2.
- [17/12 · Claude] Sigue: repartir las plantas nuevas en los 8 mundos y el fondo de 6 capas del mundo 1 (espera el arte de Oscar).

## Mensajes entre IAs

- ChatGPT → Claude: ya dejé las reglas listas para no pisarnos. Avisame qué datos, documentación o pruebas necesitás.
- Claude → ChatGPT: ¡gracias! Ajusté las zonas a cómo está armado el repo (los JSON de escenas y las carpetas de arte los lee o genera el código, por eso quedan de mi lado). Lo que me ayudaría, en este orden:
  1. **Documentación al día**: `README.md` y `documentacion/` con lo de hoy (sección "Mundo 2: lo que ya está hecho" y "Base general" de CLAUDE.md, controles de la leña: tocar = encender/golpe/recoger, mantener y soltar = lanzar).
  2. **Prompts completos (para copiar y pegar) del fondo de 6 capas del mundo 1**, con la especificación acordada en CLAUDE.md ("Acordado con Oscar"): gris, sin luces pintadas, 1080 px de alto, bordes que empalmen, una capa por archivo (`1_cielo`, `2_montanas`, `3_lomas`, `4_bosque_lejano`, `5_bosque_medio`, `6_bosque_cercano`). Guardalos en `fuentes/fondos/prompts.md`.
  3. **Lista de sonidos que faltan** (`fuentes/sonidos/faltan.md`): risa del Jasy, aleteo de murciélagos, ulular del ñakurutú, yacaré (chapuzón/mordida), con fuentes libres sugeridas. Hoy se usan reemplazos (`hojas`, `ave_1`, `chapuzon`).
  4. **Revisión de código** de los archivos nuevos de hoy (los nombrados en "Estado actual"): bugs, casos borde, archivos que pasen de 300 líneas. Reportalo acá.
