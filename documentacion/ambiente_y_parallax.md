# Ambiente y parallax de Tové

## Dirección visual
Bosque cinematográfico por capas, niño pequeño frente a la inmensidad natural. Noche azul fría, luna, montañas superpuestas, bruma y vegetación irregular. Referencia visual aprobada como inspiración, no como fondo literal. Camino y personajes en negro pleno; sin vetas ni líneas interiores artificiales.

## Profundidad
Usar Parallax2D existente, ampliándolo sin duplicar sistemas. Valores horizontales iniciales sujetos a prueba:
- Cielo, luna, estrellas: 0.025.
- Montañas: 0.12.
- Bosque lejano: 0.30.
- Bosque intermedio: interpolar entre lejano y cercano.
- Bosque cercano: 0.60.
- Plano jugable: 1.00.
- Primer plano: 1.65.

Parallax vertical independiente y configurable, para revelar copas y cielo al trepar. Niebla intercalada según profundidad. Primer plano negro desenfocado, sin colisiones, oclusiones breves que no comprometan controles ni lectura de peligros. Reutilizar piezas modulares con variaciones orgánicas, evitar repeticiones visibles y fondos gigantes. Extensión mínima de cada capa: desplazamiento de cámara multiplicado por factor más ancho visible y margen.

## Ambiente
Controlador central compartido por mundos, con configuración por escena y transiciones continuas. Separar iluminación, viento, reflejos, atmósfera y ciclo horario en módulos de hasta 300 líneas. Reutilizar shaders existentes antes de crear otros.

### Viento
Dirección, intensidad y ráfagas coordinadas. Troncos inmóviles, ramas flexibles, hojas y copas sutiles, césped ondulado, lianas balanceadas, niebla y partículas arrastradas. Anclajes de raíces y colisiones estables; viento visual no altera física salvo mecánica explícita. Sonido ambiental coordinado.

### Luz
Luz ambiental direccional, fuentes localizadas (fuego), oclusores y máscaras por plano. Rayos, halos y dispersión por shaders. Mantener negro pleno del plano jugable; no pintar luces en sprites. Evaluar DirectionalLight2D, PointLight2D y LightOccluder2D según compatibilidad y rendimiento.

### Reflejos
Agua con captura de capas seleccionadas y distorsión por shader, reflejos de cielo, luna, árboles, personajes y fuego donde corresponda. Ondas por viento y contactos. Limitar resolución y coste; alternativa simplificada para dispositivos lentos. No usar reflejo fijo como sistema principal.

## Implementación
1. Auditar sistemas y recursos existentes, limpiar arte incompatible sin romper referencias.
2. Aislar compilación experimental de la demo estable.
3. Probar parallax y controlador ambiental en un tramo de Mundo 1.
4. Integrar viento, luz, reflejos y atmósfera incrementalmente.
5. Verificar capturas, importación, rendimiento web y Android, y mecánicas intactas.
6. Extender al resto del recorrido.
No publicar desde esta rama sobre la demo estable. Arte provisional reemplazable por ilustrador sin reprogramar sistemas.

## Primer tramo experimental del Mundo 1
En pruebas/mundo-1-cinematico, la apertura hasta el primer barranco incorpora
Monte, una capa sin colisiones con su propio perfil de suelo. El relieve baja
al salir del tramo. La física, los encuentros y mundo.tscn permanecen intactos.
El paralaje se configura por mundo en escena.json, con paralaje en X y vertical
en Y. El fondo combinado usa 0.12/0.035, la luna 0.025/0.015, el arbolado
0.42/0.19, Monte 0.60/0.38 y el frente 1.65/1.12. Estos factores afectan
todo el Mundo 1. La nueva vegetación y los haces se limitan a la apertura.

Las 18 imágenes de tove_vegetacion.zip se conservan en vegetacion/monte.
Cada árbol se define por número, X local y altura. El pie está al centro
inferior del PNG recortado. Monte toma el apoyo más bajo bajo la base, hunde
17 % del árbol y 14 % de las plantas, y limita el viento al 37 % superior
en árboles. La lista de plantas usa semilla fija. Se reserva arbol_05 para
el agua por sus raíces aéreas. Los dos tocones y los troncos caído y hueco
con cortes internos se conservan por referencias del Mundo 2. El gigante
del Mundo 1 tiene silueta plena. No se eliminó arte.

claros.gdshader aporta rayos, bruma y motas sensibles a ráfagas detrás del
camino. La luz se apaga con la hora. Los reflejos del agua no se tocaron.

### Prueba independiente
Con Godot 4.8, plantillas Web y Android debug y SDK configurado, ejecutar
`bash herramientas/experimental.sh` desde la raíz. Incluir antes en el índice
los recursos nuevos. Se copian los archivos de trabajo registrados a un
directorio temporal. Solo ahí cambia el identificador a com.ozz.tove.cinematico.
Resultados en build/cinematico, con web/, Tove-Cine.html y tove-cine.apk.
No publica en GitHub Pages ni en Releases.

Se revisaron capturas de 780×360 en X 637, 1200, 2160 y 3030, el avance del
niño, el arranque WebGL 2 en Chromium por HTTP y la firma v2/v3 del APK ARM64.
Queda probar en teléfono y recorrer el resto del mundo. El cierre automático
de las capturas todavía informa recursos en uso, también en la versión previa.

## Extensión de la siesta y publicación por rama

La capa Monte se extiende hasta X local 14.600 para cubrir la cámara hasta
Luz_21500 con paralaje horizontal 0,60 y margen visible. Se desvanece la luz
durante la transición a la tarde. Los haces y el polen usan coordenadas locales
para mantener su tamaño al alargar el bosque. Hay 33 árboles, con el ejemplar
05 de raíces aéreas detrás del charco. El color se actualiza por pasos de
0,001 de hora para evitar actualizar todos los materiales en cada cuadro.

GitHub Actions publica main en main.html y sus archivos index.* de la raíz,
y pruebas/mundo-1-cinematico en v2/. La portada index.html pertenece a
tove-demo y se conserva en ambos casos. El APK experimental usa el identificador
com.ozz.tove.cinematico. Las publicaciones simultáneas se concilian con rebase.
Cuando se fusione el juego, main recibirá la versión fusionada y v2/ conservará
la última prueba hasta retirar ese botón.

## Copas trepables · Mundo 1

CopaTrepable arma follaje negro detrás del árbol (z 1) y delante del niño
(z 7). Cada pieza se define en copas de escena.json como [modelo vegetal,
x, y, alto, giro en grados]. El punto de unión y el alto se expresan en
píxeles del árbol original. Los grupos heredan espejo, escala, giro y la
sacudida del agarre. El contacto está al 76 % del alto del recorte vegetal.
Se reutilizan las plantas 03, 07 y 11. Las ramas físicas conservan sus JSON.

Para repetir la trepada del charco en Godot 4.8, ejecutar desde la raíz

```sh
godot --resolution 780x360 --fixed-fps 60 -- --captura=/tmp/trepa.png --x=5880 --y=895 --sin_eventos --cuadros=190 --saltar=23 --fotos=20,56,118,160 --registro=15
```

Comprobar el agarre, el balanceo y la subida. La copa cubre parte de la
cabeza en la rama y deja ver el cuerpo al salir. En el árbol inclinado,
revisar la unión de los grupos de hojas al rotar con el tronco.
