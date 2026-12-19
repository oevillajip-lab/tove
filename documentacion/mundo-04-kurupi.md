# Mundo 4 · Evento del Kurupí y diseño de animaciones

Documento de referencia para el encuentro con el Kurupí en el Mundo 4 (*El monte enredado*).
Distingue las **observaciones comprobadas** en el repositorio de las **propuestas** para arte y renderizado.

---

## 1. Observaciones comprobadas (inventario antes de pedir arte)

Antes de solicitar recursos nuevos, se revisó el repositorio completo (`fuentes/`, `mitos/`, `personajes/`, `sonidos/` y `herramientas/`):

- **Modelos 3D existentes en `fuentes/3d/`:**
  - `nino/` (`nino.glb` + 22 FBX de Mixamo)
  - `jasy/` (`Standing.fbx`, `Walk.fbx`, `Running.fbx`)
  - `pombero/` (`standing_idle.fbx`, `standing_up.fbx`, `standing_torch.fbx`, `walking.fbx`)
  - `teju_jagua/` (`teju_jagua_rig_tripo.fbx`)
  - `fogata/` (`lena.glb`)
- **Arte 2D/mitos existentes:** `mitos/jasy_jatere/`, `mitos/teju_jagua/` (`asomar`, `mirar`, `empujar`, `caminar`, `irse`), `personajes/jasy_jatere/`, `personajes/pombero/`.
- **Kurupí:** no existe ningún modelo 3D, lámina 2D ni carpeta de animaciones del Kurupí en el repositorio. (Las únicas menciones previas a "kurup..." en `documentacion/flora/` corresponden al árbol *kurupika'y*.)
- **Sonidos reutilizables ya presentes en `sonidos/`:** `hojas.ogg` y `liana.ogg` (ya usados en `scripts/mitos/evento_kurupi.gd` sin requerir audio nuevo obligatorio para el prototipo).
- **Pipeline de renderizado comprobado (`herramientas/render_3d.py`, `render_jasy.py`, `render_antorcha.py`):**
  - Motor: `BLENDER_WORKBENCH`, iluminación `FLAT`, color `SINGLE (0, 0, 0)`, fondo transparente, AA `8`.
  - Cámara ortográfica de costado fija (`ortho_scale = LADO / PX_M`), con `PX_M = 240.0` y `LADO = 600`.
  - Referencias de altura real en el juego:
    - Niño: `alto_modelo = 1.0 m` → `alto_juego = 139 px` (`escala = 0.5792`).
    - Jasy Jateré: `alto_modelo = 0.82 m` → `alto_juego = 115 px` (`escala = 0.5843`).
    - Pombero: `alto_modelo = 0.94 m` → `alto_juego = 150 px` (`escala = 0.6649`).

---

## 2. Comportamiento programado (`scripts/mitos/evento_kurupi.gd`)

Sigue el patrón de `scripts/juego/evento_teju_jagua.gd` (`iniciar(cfg, nino, esc)`):

1. **Bloqueo y encuadre:** al dispararse, congela al niño (`nino.congelado = true`), lo orienta hacia el Kurupí y abre la cámara (`zoom = 0.75`, `adelante = 280 px`, `sube = 240 px`) para mostrar las copas, la enredadera suelta y la senda.
2. **Secuencia:**
   - `APARECE`: baja suavemente `140 px` desde el follaje superior hasta su punto de apoyo en la rama (`aparecer`).
   - `MIRA`: observa al niño durante `1.5 s` (`mirar`).
   - `TIRA`: a mitad de la animación (`tirar`), suena `liana` + `hojas`, toma la enredadera del grupo `enredadera` (por defecto `"kurupi_enredadera"`), la quita del grupo `"lianas"`, la marca como retirada y revela los nodos del grupo `senda` (`"kurupi_senda"`, opcional).
   - `PAUSA`: breve pausa de `0.8 s` (`mirar`) antes de girar.
   - `SE_VA`: gira hacia `direccion` (`1.0` derecha por defecto), avanza a `110 px/s` ascendiendo suavemente entre las copas (`irse`) llevándose la enredadera hasta salir de cuadro. No hace daño en ningún momento.
3. **Retorno de control y persistencia:** al salir de cuadro, oculta la enredadera retirada, devuelve el control (`nino.congelado = false`), suelta la cámara (`cam.soltar(self)`) y se libera. Guarda la marca `kurupi_visto_<id>` en `Escena` y `retirada` en la enredadera: si el niño muere y reaparece, el Kurupí no vuelve a aparecer.
4. **Respaldo sin arte:** mientras `res://mitos/kurupi/aparecer/00.png` no exista, el script ejecuta la secuencia completa por tiempos sin errores de carga; en cuanto se agreguen los PNGs y `anim.json`, los reproduce automáticamente.

### Integración pendiente en escena (para Don Claudio)

- Registrar `"kurupi": EventoKurupi` en `scripts/juego/eventos.gd` junto a `"teju_jagua"`.
- Ejemplo de evento en `escena.json` / `generar_mundo_04.gd`:

```json
{
  "tipo": "kurupi",
  "disparo_x": 8200,
  "disparo_y": -420,
  "radio": 480,
  "x": 8520,
  "y": -560,
  "enredadera": "kurupi_enredadera",
  "senda": "kurupi_senda",
  "direccion": 1
}
```

---

## 3. Propuesta de diseño de animaciones (para Blender)

### Criterio de silueta y ahorro de créditos

- En 780 × 360 y negro pleno no se leen rasgos faciales ni texturas. La silueta del Kurupí debe distinguirse de inmediato del niño y del Pombero por:
  - **Complexión baja y ancha** (hombros algo encorvados, brazos largos y expresivos).
  - **Contorno selvático** (cabellera desgreñada o liana enroscada a la cintura que cuelga apenas por detrás, con grosor ≥ 6 px en pantalla para no desaparecer en el AA).
- **Ahorro de créditos:** al ser un humanoide bípedo, conviene generar un único modelo base en Tripo (verificando presupuesto antes) o adaptar una malla humanoide simple en Blender, y animar las 4 acciones en **Mixamo** ("With Skin") para renderizar con el mismo pipeline de `herramientas/render_3d.py`.

### Carpeta destino y lista de animaciones

Ruta en el proyecto: `mitos/kurupi/<animacion>/00.png ...` + `anim.json`.

| Carpeta | Acción en el evento | Cuadros aprox. | FPS | Bucle | Duración | Lectura en silueta (vista de costado) | Referencia Mixamo sugerida |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `aparecer` | Baja/asoma entre las copas y se afirma en la rama | 14–18 | 15 | `false` | ~1.0–1.2 s | Desciende agachado con un brazo extendido buscando apoyo y se endereza apenas sobre la rama, cuerpo en perfil mirando al niño. | *Crouch To Stand* o *Landing* suave (recortando el tramo final) |
| `mirar` | Observa al niño antes y después de tirar | 16–24 | 10 | `true` | ~1.6–2.4 s | Postura ligeramente encorvada, respiración lenta, leve inclinación de cabeza/hombros hacia adelante; sin gestos bruscos. | *Crouched Idle* / *Neutral Idle* con hombros caídos |
| `tirar` | Agarra la enredadera suelta y la recoge hacia sí | 16–20 | 15 | `false` | ~1.1–1.3 s | Extiende ambos brazos hacia adelante/abajo (cuadros 0–7), cierra el agarre y tira con peso hacia el torso/hombro (cuadros 8–18). El enganche en código ocurre en `frame >= cantidad("tirar") / 2`. | *Pulling* / *Pull Heavy Object* (tramo de un tirón) |
| `irse` | Se aleja entre las copas llevándose la enredadera | 12–16 | 15 | `true` | ciclo ~0.9 s | Paso ágil pero sin apuro, torso inclinado hacia adelante y un brazo recogido cerca del hombro/cintura (como arrastrando la enredadera). | *Sneak Walk* o *Crouched Walking* a paso firme |

---

## 4. Escala, ancla y parámetros de renderizado en Blender

Para mantener coherencia directa con `herramientas/render_3d.py` y `render_antorcha.py`:

- **Cámara y resolución:**
  - `PX_M = 240.0` (píxeles por metro)
  - `LADO = 600` (render cuadrado de 600 × 600 px, recortado luego al bounding box común de cada animación)
  - Cámara ortográfica lateral pura (`ortho_scale = 600 / 240 = 2.5`), mirando al personaje de perfil hacia `+X` (derecha). `EventoKurupi` aplica `mirando = -1.0` cuando el Kurupí mira hacia la izquierda al niño.
- **Escala objetivo en el juego:**
  - Altura objetivo del Kurupí erguido/semiencorvado: **`ALTO_JUEGO = 150.0` px** (11 px más que el niño de 139 px, igual que el Pombero, para imponerse entre las copas sin ocupar más de media altura de los 360 px de pantalla).
  - Fórmula para `anim.json`:
    ```python
    escala = round(150.0 / (ALTO_MODELO * 240.0), 4)
    ```
  - Con `ALTO_MODELO = 1.0` m (modelo normalizado en Blender): **`"escala": 0.625`**.
  - Si el modelo queda en `0.94` m (como el Pombero): `"escala": 0.6649`.
- **Ancla (`ancla` en `anim.json`):**
  - Modo **`"suelo"`** de `render_3d.py`: el origen `(0, 0, 0)` del piso/rama proyectado a pantalla con `R.a_pantalla(Vector((0, 0, 0)), der)`, guardado como `[ancla_x, ancla_y]` relativo al recorte final.
  - En coordenadas del juego, `EventoKurupi` coloca ese ancla directamente sobre `(x, y)` de la rama en las copas (`_reposo`), de modo que los pies quedan apoyados en la rama y tapados parcialmente por el follaje del frente (`z_index = 3`).
  - Mantener el mismo punto de origen `(0, 0, 0)` en las 4 animaciones para que no haya saltos entre `aparecer → mirar → tirar → irse`.
- **Ejemplo de `anim.json` esperado (`mitos/kurupi/tirar/anim.json`):**

```json
{
	"fps": 15,
	"bucle": false,
	"ancla": [
		120,
		240
	],
	"escala": 0.625
}
```

---

## 5. Checklist de verificación cuando llegue el arte

1. Verificar con `herramientas/rellenar_lineas.py --macizar` que no queden huecos internos ni líneas finas perdidas en negro.
2. Comprobar que en el cuadro medio de `tirar` las manos queden alineadas con `_enredadera_offset` (`Vector2(-24 * mirando, -45)` respecto al ancla) y ajustar si hace falta.
3. Probar en 780 × 360 (`--mundo=4`) que el Kurupí entre completo en cuadro durante el zoom `0.75`, que la enredadera salga limpia de pantalla y que al morir y reaparecer el evento no se repita.
