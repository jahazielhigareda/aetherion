# Valdoria rehecha — Fase A: plan en papel

Fecha: 25/12/2026. Estado: **plan pendiente de aprobación**. Esta fase no genera geometría nueva, no toca `game/world.json`, `game/data.json` ni `game/neighbors.json`, y no avanza a la Fase B hasta recibir aprobación.

Planos de esta fase:

- [Plano de planta](valdoria_plano_faseA.png)
- [Perfil de alturas](valdoria_perfil_faseA.png)

---

## 1. Comprobación previa con git y estado de partida

### Qué cambió la generación anterior

- `game/world.json` **no tiene cambios**: `git diff -- game/world.json` está vacío y su SHA-256 (`7cd4dc67f63ca393b3e63ec8da1b0525cc5ecaa29820d7524f8bd7802edba392`) coincide con `git show HEAD:game/world.json`. El último commit que lo tocó es el inicial (`d7e3a81`). No hace falta restaurarlo.
- `game/data.json` tampoco tiene cambios frente a git.
- La generación anterior de Valdoria está en cambios sin commitear (`game/town.gd`, `game/neighbors.json`, `game/neighbors.gd`, `game/preview.gd`, etc.). Construye una capa aparte en memoria al sur de Campos del Sur (x −160..160, z 78..438) y no modifica `world.json`. El juego anterior (Aldea Alba y Campos del Sur) sigue funcionando.
- Las dos ventanas de prueba del encargo anterior se cerraron para medir sin carga ajena.

### Pruebas base ejecutadas (sin cambios de código)

| Prueba | Resultado | Log |
|---|---|---|
| `tools/test_systems.gd` | **244/244**, 0 fallos (PASS) | `backups/plan_valdoria_20261225/test_systems.log` |
| `tools/test_footsteps.gd` | **327/327**, 0 fallos (PASS); confirma inicio en Puerta Sur (0, 22) y superficie `piedra` | `backups/plan_valdoria_20261225/test_footsteps.log` |
| Sonda de medidas base (ventana real, 1280×720) | Ejecutada; log en `backups/plan_valdoria_20261225/baseline.log` | ver tabla siguiente |
| Sonda de límites del blockout | Ejecutada; log en `backups/plan_valdoria_20261225/bounds.log` | — |

### Medidas base de la ciudad actual (RTX 3060 Laptop, Forward+, 1280×720, HUD oculto, sol)

| Punto | FPS medio | ms/fotograma | Llamadas de dibujo | Primitivas visibles | Memoria de vídeo | Nodos |
|---|---:|---:|---:|---:|---:|---:|
| Plaza vieja, día | 115,5 | 8,66 | 2.138 | 206.918 | 371,5 MB | 25.246 |
| Plaza vieja, noche | 124,2 | 8,05 | 2.217 | 212.200 | 371,5 MB | 25.246 |
| Valdoria actual, Avenida del Sur, día | 137,3 | 7,28 | 698 | 46.052 | 371,5 MB | 25.246 |
| Valdoria actual, Avenida del Sur, noche | 137,9 | 7,25 | 764 | 48.146 | 371,5 MB | 25.246 |
| Valdoria actual, calle del Mercado, día | 140,0 | 7,15 | 966 | 70.778 | 371,5 MB | 25.246 |
| Valdoria actual, norte (puerta), día | 139,3 | 7,18 | 1.392 | 190.323 | 371,5 MB | 25.246 |
| Valdoria actual, sur, día | 139,2 | 7,19 | 691 | 39.272 | 371,5 MB | 25.246 |
| Plaza vieja, lluvia | 117,8 | 8,49 | 2.113 | 216.998 | 371,5 MB | 25.246 |

- Carga de escena: **4,1 s**. Memoria estática: **465–470 MB**. Memoria de vídeo: **371,5 MB**.
- Recuento de la capa Valdoria anterior: **22.270 nodos**, **20.788 mallas** (20.763 visibles), 15 luces `OmniLight3D`, 219 etiquetas 3D. Total de la escena: 25.211 nodos, 23.375 mallas, 33 luces `OmniLight3D` + 2 direccionales.
- Lectura: la GPU tiene margen, pero la ciudad anterior gasta demasiados nodos y llamadas de dibujo porque cada casa son cientos de cajas sueltas. El presupuesto nuevo exige fusionar por bloque y usar `MultiMesh`.

Equipo de referencia: Intel Core i5-10500H (6 núcleos, 12 hilos), 16 GB de RAM, NVIDIA GeForce RTX 3060 Laptop (6 GB) + Intel UHD, Windows 11, Godot 4.8, renderizador Forward+, MSAA 2×.

---

## 2. Terreno disponible, tamaño y lo que se conserva

### Terreno medido

- Mapa base (`blockout.glb` + `world.json`): x −30..30, z −25..70 = **60 × 95 m**.
  - Plaza de Alba (Plaza Mayor): x −14..14, z −10..14, 28 × 24 m, suelo y = 0.
  - Terraza del Campanario: x −14..14, z −25..−13, 28 × 12 m, suelo y = 1,8.
  - Escalera Norte: x −4..4, z −13..−10, 8 × 3 m, de y = 0 a y = 1,8.
  - Campos del Sur: x −30..30, z 26..70, 60 × 44 m, con molino, torre vigía, parcelas y criaturas (spawns en `data.json` entre z 29 y z 68).
- Capa Valdoria anterior (sin commitear): x −160..160, z 78..438 = 320 × 360 m. El terreno de fondo que ya pinta `_build_valdoria_surroundings` cubre aproximadamente x −620..620, z −282..798.
- Suelo pisable actual: x −160..160, z −25..438.

### Tamaño propuesto y encaje en el mapa

**Valdoria nueva ocupa x −150..150, z −286..14 = 300 × 300 m**, con el casco antiguo preservado en el centro-sur (x −14..14, z −25..14) y los Campos del Sur como acceso exterior por el sur (z 14..70).

- En x cabe dentro del ancho ya usado por la capa Valdoria (−160..160), con 10 m de margen a cada lado.
- En z crece hacia el norte desde la Puerta Sur (z = 14) hasta z = −286. Esa zona no tiene suelos, sólidos, casas ni criaturas: solo terreno decorativo. La capa nueva añade allí sus propios suelos y colisiones en memoria, igual que la capa Valdoria anterior hacía al sur.
- Los spawns de criaturas de Campos del Sur (z ≥ 29), el estanque, el molino y la torre vigía quedan intactos.
- La capa Valdoria anterior (z 78..438) se retira de la vista y se sustituye por la nueva; sus archivos de datos de NPC e interiores no se tocan en las Fases A–D.
- **`world.json` no se modifica.** Los suelos, sólidos y puntos de aparición preservados se siguen leyendo de `world.json`; la capa nueva solo añade lo suyo.

### Lo que se conserva (con medidas)

| Elemento | Situación actual en `world.json` | Medida | Tratamiento |
|---|---|---|---|
| Puerta Sur | Muro en z 13,2..14,3, torreones en x −5,2..−4,1 y 4,1..5,2; hueco central de 8,2 m | 28 m de frente antiguo | Se conserva tal cual. La muralla nueva continúa a ambos lados por z = 14 hasta x = ±150. |
| Plaza de Alba y fuente | Plaza x −14..14, z −10..14; fuente x −2..2, z −1..3, alto 1,2 | 28 × 24 m; fuente 4 × 4 m | Se conserva suelo, fuente y solares. Las casas viejas de alrededor se sustituyen por arquitectura china nueva. |
| Escalera Norte | x −4..4, z −13..−10, de y = 0 a y = 1,8 | 8 × 3 m | Se conserva. |
| Terraza del Campanario | x −14..14, z −25..−13, y = 1,8; campanario x −3..3, z −24..−19, cumbre y = 12 | 28 × 12 m; torre 6 × 5 m, 12 m de alto | Se conservan terraza, campanario y sus sólidos. |
| 10 puntos de aparición | Ver tabla siguiente | x −14,5..9; z −17,5..46,5 | Se conservan los 10. En la Fase E se añaden los nuevos, ninguno dentro de una colisión. |

| Índice | Nombre | x | z | y |
|---:|---|---:|---:|---:|
| 0 | Puerta Sur | 0 | 22 | 0 |
| 1 | Plaza Mayor / Plaza de Alba | 0 | 8 | 0 |
| 2 | Fuente | 0 | −4,5 | 0 |
| 3 | Terraza | 0 | −15,5 | 1,8 |
| 4 | Campanario | 0 | −17,5 | 1,8 |
| 5 | Tienda | −7,5 | 3,2 | 0 |
| 6 | Posada | 7,5 | −5 | 0 |
| 7 | Campos del Sur | 0 | 30 | 0 |
| 8 | Molino | 9 | 42 | 0 |
| 9 | Torre vigía | −14,5 | 46,5 | 0 |

### Lo que se puede reemplazar

- Las 8 casas viejas del bloque base (Herrería, Tienda, Taberna, Posada, Mercado, Casa del panadero, Casa del alcalde y Casa de la anciana) y su decoración. Se sustituyen por casas chinas nuevas sin cambiar `world.json`; en la capa se desactiva su pintado y su colisión antigua, y se usan las nuevas.
- Toda la geometría de la capa Valdoria anterior (z 78..438).
- Los suelos y plazas nuevas se definen en la capa; los preservados siguen viniendo de `world.json`.

---

## 3. Plano de planta, barrios y calles

![Plano de planta de Valdoria](valdoria_plano_faseA.png)

Norte = −z (arriba en el plano). Sur = +z (abajo).

### Reparto de las 250 casas

| Barrio | Casas | Rectángulo (x, z) | Suelo (y) | Identidad: suelo, árboles, flores, ambiente |
|---|---:|---|---:|---|
| Puerta Sur | 30 | x −138..−54 y 54..138; z −25..14 | 0 a 1,0 | Espina de pez gris, farolillos rojos, sóforas y flores rojas. Barrio de entrada, con arcos y puestos de bienvenida. |
| Mercado | 40 | x −132..132; z −90..−60 | 3,6 | Adoquín ocre y terracota, toldos, ginkgos, caléndulas. Calle comercial con plazuela del Mercado (x −10..10, z −84..−70). |
| Calle de los Oficios | 40 | x −132..132; z −118..−90 | 4,6 | Losas azul grisáceo, portales de taller, bambú, ciruelos y flores blancas y azules. |
| Barrio de las Campanas | 50 | x −132..132; z −192..−118 | 7,6 (sur) y 9,2 (norte) | Adoquín crema y lavanda, cerezos y osmantos, plazuela con pabellón de campanas (x −22..22, z −144..−122). |
| Ribera | 30 | x −150..150; z −60..−37 | 0 | Muelle de piedra, sauces, cañas, nenúfares, glicinas. Casas blancas de tejado negro. |
| Colina alta | 20 | x −150..150; z −286..−192 | 12,5 / 15 / 18 | Jardines clásicos: rocas, estanque con carpas y lotos, pabellones, puente en zigzag, peonías, ciruelos, cerezos, bambú. Paleta roja, dorada y verde jade. |
| Barrio Viejo | 20 | x −54..−14 y 14..54; z −25..14 | 1,0 a 1,8 | Casco antiguo alrededor de la plaza: muros gastados gris cálido, madera vieja, ciruelos y flores rojas. |
| Murallas Este y Oeste | 20 | x −150..−132 y 132..150; z −192..−60 | 4,6 a 7,6 | 10 casas por lado, calle de ronda, huertos pequeños y árboles frutales en baluartes. |
| **Total** | **250** | **300 × 300 m = 9 ha** | — | **27,8 casas/ha de media**; densidades por zona en el plano. |

Comprobación de la suma: 30 + 40 + 40 + 50 + 30 + 20 + 20 + 20 = **250**.

### Canal y puentes

- **Canal de la Ribera**: cruza toda la ciudad de oeste a este, x −150..150, z −37..−29, **8 m de ancho**, agua a y = −1,1, muelles de piedra de 2 m en ambas orillas. Entra y sale por puertas de agua en las murallas este y oeste.
- **5 puentes** sobre el canal:
  - Puente Mayor en x = 0 (eje), 8 m de ancho, arco de piedra con balaustrada, faroles y ligera comba de 0,45 m.
  - 4 puentes secundarios en x = −78, −28, +28, +78, 4,4 m de ancho; dos de piedra y dos de madera con petos.
- Al norte del canal, la Ribera ocupa la orilla (z −60..−37). Al sur queda el muelle de 4 m (z −29..−25) bajo la terraza preservada, con dos escaleras nuevas a x = ±7 que bajan de la terraza (1,8 m) al muelle (0 m), bordeando el campanario.

### Calles principales

- **Eje sur-norte (Calle Mayor de Alba)**: Campos del Sur → Puerta Sur (x = 0) → Plaza de Alba → Escalera Norte → Terraza y Campanario → escaleras del canal a x = ±7 → Puente Mayor → Calle Mayor (6 m de ancho, x −3..3) por Ribera, Mercado, Oficios y Campanas → rampas y escalinatas del eje en Colina alta → plaza de la cima (x −18..18, z −286..−262).
- **Paseo del Canal**: 2 m en cada orilla, de x −150 a 150.
- **Calle del Mercado**: este-oeste, 5 m, z −79..−74.
- **Calle de los Oficios**: este-oeste, 5 m, z −107..−102.
- **Calles de las Campanas**: dos calles este-oeste, 4 m, en z −148..−144 (terraza baja) y z −177..−173 (terraza alta).
- **Calle de la Muralla**: 4 m por dentro de las murallas este y oeste, x ±146..±142.
- **Calles secundarias norte-sur**: 3,2 m en x = ±56 y ±96; callejones de 2,2 a 3 m en los barrios densos.
- **Reglas de calles y callejones**: ningún callejón termina en fondo de saco de más de 25 m sin una plazoleta o un quiebro; las esquinas se achaflanan o se marcan con un prop; las calles siguen la cota de su terraza y solo cambian de nivel por escalinata o rampa.

### Puertas y murallas nuevas

- Muralla perimetral nueva de 6 m de alto visual (stone wall + almenas + remate de teja) en z = 14 (a ambos lados de la Puerta Sur preservada), x = ±150 y z = −286; torres en esquinas y baluartes cada 40–50 m.
- **Puerta Norte** en x = 0, z = −286 (acceso a la Colina alta).
- **Puerta Este** en x = 150, z = −78 y **Puerta Oeste** en x = −150, z = −78 (nivel de Ciudad baja).
- **Puertas de agua** en x = ±150, z = −33 para el canal.

---

## 4. Perfil de alturas

![Perfil de alturas de Valdoria](valdoria_perfil_faseA.png)

| Capa | Cota de suelo | Zonas y cotas concretas | Transiciones |
|---|---|---|---|
| Ribera | 0 m | Ribera y muelles del canal a 0 m; casco antiguo preservado en su excepción histórica de 0 y 1,8 m (plaza, escalera, terraza, campanario) | Escalera Norte preservada (1,8 m); escaleras nuevas del canal a x = ±7 (1,8 m); puentes con comba de 0,45 m |
| Ciudad baja | 3 a 5 m | Mercado a 3,6 m; Oficios a 4,6 m | Muro de contención de 3,6 m entre Ribera y Mercado; escalinata y rampa en z ≈ −60..−66; escalón de 1,0 m entre Mercado y Oficios en z ≈ −90..−92 |
| Ciudad media | 7 a 10 m | Campanas terraza baja a 7,6 m (z −154..−118); terraza alta a 9,2 m (z −192..−154) | Muro de 3,0 m y escalinata/rampa en z ≈ −118..−125; escalón de 1,6 m en z ≈ −154..−158 |
| Colina alta | 12 a 18 m | Tres terrazas: 12,5 m (z −228..−192), 15,0 m (z −258..−228), 18,0 m (z −286..−258) | Muros de 3,3 m, 2,5 m y 3,0 m con escalinatas y rampas en z ≈ −192..−200, −228..−233 y −258..−263 |

- El casco antiguo preservado (0 y 1,8 m) queda como excepción histórica llana dentro de la banda de Ribera; las cuatro capas de la ciudad nueva se leen hacia el norte: 0 → 3,6/4,6 → 7,6/9,2 → 12,5/15/18 m.
- Desde la Plaza de las Campanas (7,6 m) se ven al menos cuatro alturas de suelo: Ribera/canal (0 m), Mercado (3,6 m), la propia plaza (7,6 m) con la terraza alta (9,2 m) y la Colina alta (12,5–18 m) al fondo.
- Las casas siguen la altura de su terraza: 1 a 3 plantas en los barrios (alero a 3,0–6,5 m sobre la rasante, cumbrera a 4,5–9,5 m), 1 o 2 plantas con pabellones en la Colina alta. La silueta más alta de la ciudad queda en la Colina alta, salvo el campanario preservado (12 m).
- Cada casa se apoya en una plataforma nivelada; si el terreno baja por un lado, se ve un zócalo de piedra de hasta 1 m. Ninguna casa se inclina ni flota.

---

## 5. Desnivel, colisión, navegación, pasos y transparencia

### Cómo se resuelve el desnivel

- **Muros de contención de piedra**: sillería con zócalo, remate de losas, contrafuertes en las esquinas y desagües; de 1,0 a 3,6 m de alto. En algunos tramos llevan hiedra, musgo, macetas colgantes o un banco adosado.
- **Escalinatas**: peldaño de 0,15–0,16 m de alto y 0,30–0,34 m de huella, con descansillo cada 8–10 peldaños. La escalinata principal del eje es de 6 m de ancho; las secundarias, de 2,5 a 3,5 m. La Escalera Norte preservada no se toca.
- **Calles escalonadas**: en la Colina alta y en los callejones empinados, tramos de 3–5 peldaños separados por descansillos pavimentados; el eje de la Colina combina escalinata central y rampas laterales.
- **Rampas**: pendiente 1:10 a 1:12, 2,4–3 m de ancho, junto a cada escalinata principal y en los accesos a los puentes; son la ruta preferida para el clic y para carros.
- **Puentes**: 5 sobre el canal, con arco de piedra o tablero de madera, balaustrada o peto, y comba máxima de 0,45 m resuelta con rampas suaves.
- **Miradores**: 4 (terraza preservada, mirador de la Ribera en z ≈ −60, mirador de las Campanas en z ≈ −154 y mirador de la Colina en z ≈ −192); barandilla de piedra o madera y banco. Todos con colisión en el borde para no caer.

### Colisión

- Suelo por **capas de altura**: cada terraza es un rectángulo de suelo con su cota; escaleras y rampas son rectángulos inclinados con eje y altura final (el mismo formato actual de `floors`); puentes son suelos inclinados sobre el agua.
- Límite de paso: se mantiene el paso máximo de 0,35 m del jugador. Ningún bordillo supera 0,18 m si debe ser pisable.
- Sólidos simples: un prisma por casa (ajustado a su huella real), muros de contención, barandillas, columnas de pórticos, árboles y props grandes. Nada de colisión por cada caja decorativa.
- Se conservan los sólidos de `world.json` para Puerta Sur, fuente, campanario y terraza; las casas viejas sustituidas dejan de bloquear y las bloquea la casa nueva.
- El agua del canal bloquea salvo los peldaños de orilla (`agua_poco_profunda`) y los puentes. Las murallas y el borde del mapa cierran el paso.
- Prueba automática: muestreo de la rejilla de 0,5 m para detectar huecos entre suelos, solapes de sólidos con puntos de aparición y zonas donde el jugador quede atrapado.

### Navegación con clic

- **Navegación por bloques de 32 × 32 m** (10 × 10 bloques como máximo, 100 bloques): cada bloque guarda una rejilla de 0,5 m (64 × 64 celdas) generada una sola vez por la herramienta.
- En tiempo de ejecución no se reconstruye la ciudad ni la rejilla: se carga el dato del bloque. El clic resuelve primero un grafo de bloques con portales (calles y plazas) y luego A* local en las celdas del bloque y de los bloques vecinos.
- Las escaleras y rampas son **enlaces explícitos** entre capas: una celda de escalera conoce su cota de entrada y salida. Solo se cambia de nivel por escalinata, rampa o puente; nunca por un muro de contención.
- La altura de cada celda se toma de la capa de suelo; el agua no es pisable salvo los peldaños de orilla. El clic sobre un tejado o muro no atraviesa la colisión.
- Se mantiene la interfaz actual de clic (`click_ground_point`, camino con A*, recálculo si se atasca): el jugador no nota cambio de control.

### Pasos por superficie

- Zonas de superficie con polígonos y cota (o rango de capas) para que una terraza alta no herede el sonido de la baja:
  - **Piedra**: lajas, espina de pez, adoquín, empedrado, losas de plaza, escalinatas y puentes de piedra.
  - **Madera**: puentes secundarios de tablones, galerías y pórticos de madera.
  - **Hierba**: jardines, laderas de la Colina alta, huertos y bordes de Campos del Sur.
  - **Tierra**: huertos, callejones sin pavimentar, caminos de jardín y Campos del Sur.
  - **Agua poco profunda**: peldaños de orilla del canal y estanques de jardín pisables.
- Prioridad: agua poco profunda > madera > piedra > tierra > hierba. Bajo techo y con lluvia, las zonas cubiertas no se mojan; los charcos solo aparecen en piedra y tierra al aire libre.
- Se conserva la zona `camino_sur` bajo Puerta Sur para no romper `test_footsteps.gd`.

### Transparencia para ver a través

- Cuatro categorías: **árboles**, **tejados**, **muros altos** y **pisos superiores**.
- Cada bloque lleva volúmenes sencillos de oclusión (cajas o prismas, no la malla completa) etiquetados por categoría. Un rayo desde la cámara al jugador detecta qué volumen tapa; el material de esa categoría pasa a semitransparente con tramado suave mientras siga tapando.
- Reglas por nivel: los muros de contención y muros altos se desvanecen si la cámara queda por debajo; los tejados y pisos superiores se desvanecen al subir la cámara o al entrar bajo el alero; de los árboles solo se desvanece la copa, no el tronco.
- La Puerta Sur y el campanario preservados se desvanecen como máximo al 35 % para no perder la referencia. La transparencia no cambia la colisión ni la navegación.

---

## 6. Generador de edificios y cómo evitar el aspecto repetitivo

### Lenguaje arquitectónico común

Arquitectura tradicional china en estilo HD-2D con bloques simples: muros encalados blancos o crema, zócalo de piedra, madera oscura o roja lacada, teja cerámica gris azulada, tejados con esquinas elevadas y aleros con ménsulas simplificadas, hastiales escalonados de caballo (马头墙) en los muros laterales ciegos, ventanas con celosía de papel cálido y puertas de doble hoja con clavos y aldabón. Puertas orientadas al sur siempre que la parcela lo permita; en calles norte-sur, las casas de la acera norte miran al sur y las de la acera sur giran la fachada principal a su calle lateral o patio.

### Cinco tipos × diez variantes = 50 variantes base

Además de la variante, el generador sortea con la semilla: proporciones (3 o 5 crujías, ancho y fondo), número de plantas (1–3; 1–2 en Colina alta), paleta de muro y madera, estado (nuevo, envejecido, restaurado, con musgo, tejas rotas), añadidos (toldo, rótulo, ropa tendida, jaula, cobertizo, tinajas) y orientación.

| Variante | 1. Casa de patio | 2. Casa de aldea | 3. Taller con soportal | 4. Pabellón | 5. Casa de esquina |
|---|---|---|---|---|---|
| V1 | Patio canónico de 3 crujías, ala este y oeste, pantalla ante la puerta | 1 planta, 3 crujías, tejado a dos aguas, muro blanco | 2 plantas, soportal de 3 vanos, tejado a dos aguas | Pabellón cuadrado de 4 columnas, tejado piramidal, base de piedra | Planta en L de 2 plantas, esquina achaflanada con puerta |
| V2 | Sala sur de 5 crujías, 2 plantas, doble alero | 2 plantas con escalera exterior de piedra | 2 plantas, galería de 5 vanos, tejado a cuatro aguas | Sala rectangular de 6 columnas, tejado a cuatro aguas | Torre esquinera de 3 plantas, tejado a cuatro aguas |
| V3 | Patio estrecho de 2 crujías, un ala y patio pequeño | Tejado a cuatro aguas con entramado de madera visto | 3 plantas estrechas, 1 vano de soportal y balcón | Pabellón de 2 plantas con doble alero y columnas rojas | Dos frentes de calle con rótulo y farolillos en ambos lados |
| V4 | Dos patios: servicio delante y jardín detrás, tejado a dos aguas | Casa en L con cobertizo lateral para aperos | Esquina con dos frentes y soportal, toldo de lona | Pabellón junto al agua sobre base de piedra y balcón | Tienda pequeña con soportal que rodea la esquina |
| V5 | Ala en L con galería abierta, tejado a cuatro aguas | Tejado de cresta redondeada, muro de tierra y paja | 3 plantas con balcón corrido y celosía en la esquina | Pabellón mirador de colina con veranda ancha | Planta en cuña para esquina aguda, fachada mínima |
| V6 | Envejecida: humedad, musgo, tejas rotas y muro reparado | Recinto con huerto vallado y cerca baja | Restaurada: soportal de madera nueva y muro viejo | Pabellón de jardín con barandilla y ventana lunar | Esquina ancha con patio trasero y dos alas |
| V7 | Pabellón trasero de 2 plantas con balcón de celosía | Ropa tendida, gallinero y leña junto al cobertizo | Patio lateral con horno o fragua | Santuario con placa y pebetero | Esquina envejecida con balcón y ropa tendida |
| V8 | Ventana de tienda y rótulo en la calle | Envejecida con musgo, parches y tejas rotas | Doble alero, rótulo colgante y dos vanos de taller | Casa de té con medias paredes y celosías | Casa de té esquinera con doble alero y balcón |
| V9 | Patio con puerta lunar y bambú | Casa de orilla con porche sobre pilotes de piedra | Botica o banco con postigos altos, mostrador y placa | Biblioteca con salas laterales y galería | Posada esquinera con toldo y postes para caballos |
| V10 | Patio con árbol, pérgola de glicinas y columnas rojas | Huerto con árbol frutal y pozo | Posada o taberna de 3 plantas, balcón y puerta de caballerizas | Pabellón de fiestas con ristras de farolillos y escenario abierto | Esquina con jardín lateral y fila de macetas |

**Regla anti-repetición**: cada parcela recibe una variante por semilla. Un validador compara cada casa con sus vecinas de parcela o de acera (las 8 más cercanas) y exige que no coincidan a la vez tipo, variante, paleta, tejado y estado. Con 10 variantes por tipo siempre hay margen; si una combinación choca, se avanza a la siguiente variante permitida. Nunca hay dos casas contiguas iguales.

### Cómo entra la semilla y cómo se garantiza la misma ciudad

- Semilla fija: **20261225** en `game/city_config.json` (archivo de datos nuevo; no se toca `data.json`).
- La herramienta de desarrollo (`tools/city_gen.gd`, invocada con un lanzador) se ejecuta una vez y guarda escenas y recursos en `res://city/`. El juego carga `res://city/city.tscn`, nunca genera en el arranque.
- Generador determinista: aleatorio propio sembrado con la semilla, recorrido de claves ordenado, coordenadas redondeadas a 1 cm y sin hora ni `randomize()`. Manifiesto `game/city_meta.json` con recuentos, variantes, puertas, puntos de interés y un SHA-256 de los datos y recursos. Dos ejecuciones con la misma semilla dan el mismo manifiesto y las mismas posiciones.

### Detalles pequeños

- **Por casa, al menos 8 detalles distintos**: linternas, jaula de pájaros, ropa tendida, leña apilada, cestas, tinajas, escobas, cartel o rótulo, aldabas, escalones desgastados, musgo, grietas, macetas en alféizares, enredadera, banco de piedra y canalón de madera. Se eligen por semilla sin repetir el mismo conjunto en dos casas contiguas.
- **Por calle, un prop cada 3–4 m**: faroles de pie y de pared, pozo, puesto con toldo, carreta, barriles, poste para caballos, leones de piedra, incensario, banco, estatua, arco ceremonial (paifang), columna de avisos, macetero grande, bolardos y rejilla de desagüe.
- **Suelos**: lajas, espina de pez, adoquín, empedrado, losas con cenefa, caminos de jardín, bordes de hierba, charcos, tierra apisonada y orillas de canal con peldaños.
- **Desgaste**: variación de tono en muros y tejas por casa y por bloque, manchas de humedad en zócalos, tejas rotas o desplazadas, musgo en muros norte y grietas reparadas.

### Vegetación y jardines

- **Colina alta y Ribera (jardines clásicos)**: rocas de jardín, estanque con carpas y lotos, pabellón, puente en zigzag, bambú, ciruelos, cerezos y peonías.
- **Patios**: árbol central, macetas, banco y trepadoras; pérgolas con glicinas; pequeños huertos en Murallas Este y Oeste.
- **Calles**: un árbol cada 15–25 m, jardinera en cada esquina relevante y flores junto a los muros.
- **Ribera**: sauces llorones, cañas, nenúfares y enredaderas en los muros de contención.
- **Movimiento y noche**: las hojas, flores, cañas, glicinas y ropa tendida se mueven con un shader de viento suave; en jardines de Colina alta y Ribera aparecen luciérnagas de noche (partículas).
- **Paletas por barrio**: cada barrio tiene su propia lista de árboles y flores (tabla de la sección 3).

---

## 7. Presupuestos de rendimiento y medición

### Objetivos para este equipo (RTX 3060 Laptop, 1280×720, Forward+, MSAA 2×)

| Medida | Línea base actual | Presupuesto objetivo |
|---|---:|---:|
| FPS medio (día, noche y lluvia, 8 vistas de referencia) | 115–140 FPS con pocos detalles | **Mínimo 60 FPS** en todas las vistas; objetivo 75 FPS; 1 % bajo ≥ 45 FPS; p95 de fotograma ≤ 20 ms |
| FPS en Intel UHD (calidad baja: sin sombras, sin MSAA, media resolución) | Sin medir | ≥ 30 FPS |
| Nodos totales de la escena | 25.211 (22.270 de Valdoria) | **≤ 14.000** en total; capa Valdoria nueva ≤ 9.000; bloque visible ≤ 1.200 |
| Llamadas de dibujo (mundo) | 691–2.217 | **≤ 900** de media a pie; pico ≤ 1.400; vista aérea ≤ 1.800; HUD ≤ 80 aparte |
| Triángulos visibles (primitivas) | 39.000–217.000 | **≤ 750.000** a pie; pico ≤ 1.000.000; vista aérea ≤ 1.200.000; pase de sombras ≤ 350.000 con mallas simplificadas |
| Luces reales activas | 33 Omni + 2 direccionales | **≤ 24 Omni/Spot + 1 direccional** en total (capa nueva ≤ 14; casco preservado ≤ 6; jugador/Ámbar 2; dinámicas 2); ≤ 16 visibles a la vez; el resto son farolillos emisivos con brillo falso |
| Memoria de vídeo | 371,5 MB | **≤ 700 MB** |
| Memoria estática | 465–470 MB | **≤ 650 MB** |
| RAM total del proceso | Sin medir | ≤ 2,5 GB |
| Tiempo de carga de la escena | 4,1 s | ≤ 5 s en este equipo |
| Peso en disco de la ciudad nueva | — | ≤ 150 MB (texturas ≤ 64 MB; mallas y bloques ≤ 80 MB) |

### Cómo se mide

1. **Sonda de ventana real** `tools/measure_city.gd` (misma familia que la sonda base): 1280×720, VSync desactivado para medir coste real, 1 s de calentamiento y 300 fotogramas por vista. Registra FPS medio, 1 % bajo, p95 de ms, llamadas de dibujo, primitivas, objetos, memoria de vídeo y estática, nodos cargados y luces reales activas.
2. **Vistas de referencia** (día 10:00 despejado, noche 22:00 despejado y lluvia 10:00): Plaza de Alba, Puerta Sur, calle del Mercado, calle de los Oficios, Plaza de las Campanas, Ribera (canal), Colina alta (cima), Murallas (calle de ronda), más una vista aérea general.
3. **Prueba headless** `tools/test_city.gd`: comprueba nodos, luces, bloques, colisiones, navegación, puntos de aparición y determinismo, pero no mide FPS ni llamadas de dibujo reales; eso solo lo da la sonda de ventana.
4. **Registro**: tabla comparativa contra presupuesto en `docs/VALDORIA_RENDIMIENTO.md` y log bruto en `backups/`; si una vista supera el presupuesto, se corrige antes de pasar de fase.

### Estructura por bloques y rendimiento (Fase B)

- 100 bloques de 32 × 32 m (los bordes norte y este ajustan al rectángulo de 300 m).
- Por bloque: mallas fusionadas por material (muro, piedra, madera, teja, celosía emisiva), `MultiMesh` para tejas repetidas, macetas, flores, hierba, árboles y props pequeños; un `OccluderInstance3D` por bloque o por edificio grande; colisión simple por casa; navegación del bloque.
- Sin script individual por casa: los datos de cada casa (variante, puerta, rótulo, estado) viven en `city_meta.json`; el estado dinámico de farolillos, ventanas y puertas se aplica por bloque o por shader.
- Distancia de visibilidad por tipo: casas y bloques enteros hasta 160 m (silueta simplificada más allá), props de calle hasta 70 m, detalles pequeños hasta 35–45 m, árboles hasta 140 m, HUD y lluvia propios aparte. Las ventanas usan un shader con umbral aleatorio por ventana (25–40 % encendidas al anochecer, con variación) sin nodos por ventana.

---

## 8. Camino de las fases B–F (resumen de compromisos)

### Fase B — Herramientas y generación fija

- `game/city_config.json` (semilla 20261225, barrios, calles, alturas, paletas, reglas, presupuestos), `tools/city_gen.gd` + lanzador, `tools/test_city_gen.gd`; recursos generados en `game/city/` y manifiesto `game/city_meta.json`.
- Terreno con relieve real: terrazas, muros de contención, escalinatas, rampas y puentes como geometría y colisión, no un plano con cajas.
- Generador de edificios con los 5 tipos × 10 variantes. **Capturas de un ejemplo de cada tipo antes de pedir aprobación para la Fase C.**
- Prueba de regeneración: dos ejecuciones con la misma semilla producen el mismo manifiesto y el mismo SHA-256.

### Fase C — Puerta de calidad: Barrio de las Campanas (50 casas)

- Se construye solo este barrio con todo el detalle final: calles, callejones, Plaza de las Campanas con pabellón, casas, patios, jardines, suelos, props, faroles y luces (faroles reales limitados + brillos falsos lejanos), ventanas encendidas al anochecer (25–40 %).
- Capturas: vista aérea, tres calles a nivel de jugador, un patio, un cruce con escalera, de día, de noche y con lluvia.
- Criterios de aceptación que se comprueban antes de continuar:
  1. Ninguna vista a nivel de jugador muestra una superficie plana y vacía de más de 6 m sin planta, prop, cambio de suelo o desnivel (muestreo de suelo + revisión de capturas).
  2. Al menos 3 niveles de altura distintos visibles desde la plaza del barrio (se ven Ribera 0 m, Mercado 3,6 m, la plaza 7,6 m, terraza 9,2 m y Colina alta 12,5–18 m; se comprueba con rayos de visibilidad y captura).
  3. Ningún par de casas contiguas con el mismo aspecto (validador del generador + revisión).
  4. Al menos un árbol cada 15–25 m de calle y 3 o más macetas, jardineras o flores por casa visible (contador del generador).
  5. Al menos 8 detalles pequeños distintos por casa y 1 prop de calle cada 3–4 m (contador del generador).
  6. Rendimiento dentro del presupuesto aprobado (sonda de ventana real).
- Si falla cualquier criterio, no se pasa a la Fase D.

### Fase D — Resto de la ciudad, barrio a barrio

Orden obligatorio, con capturas y medición de rendimiento al terminar cada uno:

1. Plaza de Alba y eje principal (incluye la plaza preservada y el eje hasta el canal).
2. Puerta Sur.
3. Calle de los Oficios.
4. Mercado.
5. Ribera.
6. Colina alta.
7. Barrio Viejo.
8. Murallas Este y Oeste.

Cada barrio mantiene su identidad de paleta, árboles, flores y tipo de calle de la tabla de la sección 3.

### Fase E — Integración con el resto del juego

1. Navegación completa por bloques con enlaces para escaleras, rampas y puentes; clic para mover desde Puerta Sur hasta la terraza del campanario y hasta la cima de la Colina alta.
2. Zonas de superficie (piedra, madera, hierba, tierra, agua poco profunda), zonas de música y de ambiente por barrio.
3. Categorías de transparencia (árboles, tejados, muros altos y pisos superiores).
4. Los 10 puntos de aparición originales más los nuevos (plazas, puentes y barrios); ninguno dentro de una colisión.
5. **25 casas visitables** marcadas con su puerta y preparadas para interiores: tienda general, herrería, botica, posada, banco, gremio, santuario, panadería, taberna, casa de té y casa de Kaelen (11) + 14 casas de vecinos. Las otras 225 quedan con puerta cerrada y ventanas encendidas. Los interiores y los NPC se desarrollan en encargos aparte; aquí solo se dejan puertas, identificadores y datos.
6. Minimapa con los 8 barrios (datos preparados en `city_meta.json`: barrios, calles, canal, puentes, plazas y portales) y carteles de barrio y de tienda en las calles, con el nombre en español y los sellos de las runas de los Vínculos ya usadas en el juego. Si el HUD no se toca en esta fase, los datos quedan listos para dibujarlo.
7. Población ambiental ligera: hasta 40 vecinos simples activos cerca del jugador (aparecen y desaparecen por proximidad), animales y pájaros; sin entrar en la escena horneada ni en la red.

### Fase F — Pruebas y documentación

1. `tools/test_city.gd`: la ciudad carga idéntica en dos procesos (mismo SHA-256 y mismas posiciones), los puntos de aparición son válidos, la navegación llega de Puerta Sur a la terraza del campanario (y a la cima), las colisiones no dejan huecos y se cumplen nodos y llamadas de dibujo.
2. Repetir `tools/test_systems.gd` y `tools/test_net.gd`.
3. Medir FPS en la plaza central, el barrio más denso (Campanas y Mercado), la Ribera y la Colina alta, de día y de noche.
4. Capturas de referencia: plano aéreo, perfil de alturas y vistas de cada barrio.
5. Actualizar `docs/DISENO_MAESTRO.md` (sección 28), `HANDOFF.md` y `docs/MECANICAS.md` con estructura, semilla, presupuestos y comando para regenerar.
6. Declarar terminado solo lo verificado en el juego.

---

## 9. Entrega de la Fase A

### Archivos nuevos y modificados

- **Nuevos**: `docs/VALDORIA_PLAN.md`, `docs/valdoria_plano_faseA.png`, `docs/valdoria_perfil_faseA.png`.
- **Modificado**: `HANDOFF.md` (entrada de la Fase A y estado «pendiente de aprobación»).
- **Copia previa y material de medida**: `backups/plan_valdoria_20261225/` (copias de documentación, `measure_baseline.gd`, `measure_bounds.gd`, `draw_plan.py`, logs `baseline.log`, `bounds.log`, `test_systems.log`, `test_footsteps.log`).
- **Sin cambios**: `game/world.json`, `game/data.json`, `game/neighbors.json`, `game/town.gd`, `game/preview.gd`, geometría del juego.

### Pruebas ejecutadas y resultados

- `tools/test_systems.gd`: **244/244**, 0 fallos.
- `tools/test_footsteps.gd`: **327/327**, 0 fallos.
- Sonda de medidas base: ejecutada en ventana real; resultados en la tabla de la sección 1.
- Sonda de límites del blockout: ejecutada; confirma 60 × 95 m de mapa base.
- `git diff -- game/world.json`: vacío; SHA-256 igual al commit inicial.

### Capturas de la fase

- `docs/valdoria_plano_faseA.png` (plano de planta revisado).
- `docs/valdoria_perfil_faseA.png` (perfil de alturas revisado).

### Qué queda parcial

- Todo lo construido: la Fase A es solo plan. No hay geometría, escenas, generador ni cambios de código nuevos.
- La subdivisión exacta de parcelas y los números de variante por casa se fijan en la Fase B/C con la semilla; aquí solo se fijan barrios, calles, alturas, tipos y reglas.
- Las 25 casas visitables, el minimapa pintado y la población ambiental son de la Fase E; los interiores y los NPC son encargos aparte.
- Las runas de los Vínculos existen como arte circular en el juego, no como alfabeto completo; los carteles usarán los sellos rúnicos existentes y el nombre en español.

### Propuesta para la siguiente fase

Fase B: crear `city_config.json` y la herramienta determinista, generar los bloques y el relieve de terrazas con colisión y navegación, y construir una muestra de cada uno de los 5 tipos de casa (con sus variantes) para enseñar capturas antes de continuar. Espero aprobación del plan y de los puntos abiertos (emplazamiento al norte del casco preservado, reparto por barrios y presupuestos) antes de empezar.
