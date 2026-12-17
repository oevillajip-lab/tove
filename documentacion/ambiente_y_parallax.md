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
