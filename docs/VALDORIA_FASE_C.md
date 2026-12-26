# Valdoria rehecha — Fase C (entregada, pendiente de aprobación)

Fecha: 25/12/2026. Semilla fija: **20261225**. No toca `game/world.json` ni `game/data.json`; sin RPC; sin commit.

## Qué incluye

- **Barrio de las Campanas**: 50 casas (10 de cada tipo, 5 de cada variante; paletas blanco_teja_gris 15, crema_teja_azul 13, lavanda_campanas 12, blanco_rojo 10; filas cp_baja_norte/sur 13+13 y cp_alta_norte/sur 12+12 en terrazas de 7,6 y 9,2 m). Se fusionan por centroide en las 100 mallas de bloque `game/city/meshes/bNN.res` (sin nodos nuevos de casa): 93.640 triángulos de casas, 1.873 de media, 8–11 detalles distintos por casa (mínimo 8), 0 conflictos entre las contiguas.
- **Ventanas encendidas**: 72 de 216 acristaladas = **33,33 %** (rango pedido 25–40 %), con la regla `next_window()`: encendida si `(win_i + lit_phase) % 3 == 0`; 6 casas tipo 4 sin acristalar tienen 0 ventanas y no entran en el ratio. Categoría nueva `celosia` en el kit (marcos con papel apagado).
- **Calles y callejones**: 15 calles/paseos del barrio (`calle_campanas_sur`, `calle_campanas_norte`, 2 callejones, `calle_mayor_alta`, 4 calles secundarias altas, 2 paseos sur y 4 paseos laterales), más una explanada ajardinada a ambos lados de la Calle Mayor alta (z −192..−158) y camas de flores al pie de los muros. **376 props de calle** en 1.272,4 m (3,384 m/prop; rango 3–4 m; 78 en cada calle principal, 31 por callejón/paseo largo), **38 props de plaza** (414 en total); **111 árboles** (hueco máximo 24,31 m ≤ 25 m; mínimo interior 16,31 m; 6 en la plaza); **177 macetas** (mínimo 4 y máximo 5 por casa: 3 MultiMesh + 1 jardinera geométrica + 1 detalle opcional; 150 en MultiMesh y 27 en pies de escaleras/rampas); **70 parterres/camas** y **23 inlays** de pavimento por capas en la plaza.
- **Decoración de callejones**: enredaderas con celosía de madera, jardineras colgantes, farolillos de pared (material `farol` emisivo), tablillas y barriles/macetas con arbusto en los muros ciegos que dan a los dos callejones (21 casas; se omiten las 5 tipo 4 abiertas). +11.740 triángulos, sin nodos ni colisiones nuevas.
- **Plaza de las Campanas** (x −22..22, z −144..−122): pavimento por capas, pabellón de doble techo en (−11,5, −133, 0) (base 8,12 m, 10,3 m de alto), arco de entrada en (0, −142,8) con dos postes sólidos, 2 leones, incensario, estatua, pozo, 6 árboles, 4 parterres, bancos, maceteros, faroles de piedra y columnas de avisos.
- **Luces**: 14 `OmniLight3D` en total (9 en Campanas: 7 con «campanas» en el nombre + `luz_callejon_oeste`/`luz_callejon_este`) más faroles y farolillos emisivos como brillos falsos (51 faroles de piedra y 18 farolillos contados como props, además de los de pared).
- **Escena** (`game/city/city.tscn`): 955 nodos, 100 mallas externas, 137 MultiMesh, 100 ocluidores, 100 `StaticBody3D` con 399 formas, 224 sólidos (171 de la Fase B + 50 casas + pabellón + 2 postes del arco), 211.572 triángulos. `game/city/` ocupa 15,89 MB.
- **Optimización de dibujado**: las categorías opacas de cada bloque se fusionan en una sola superficie (`CiudadOpaca`, doble cara, rugosidad 0,86); emisiva, farol y agua siguen aparte. Árboles y macetas usan MultiMesh de una sola superficie y las macetas no proyectan sombra. Distancia de sombra solar: 110 m. `samples.tscn` conserva sus materiales por categoría.

## Puerta de calidad (6/6 criterios)

| # | Criterio | Resultado | Límite |
|---|---|---|---|
| 1 | Tramo de suelo plano y vacío | Máximo **5,28 m** en [−33, −160]; 0 muestras > 6 m de 14.938 (media 1,17 m); revisado en capturas | ≤ 6 m |
| 2 | Alturas visibles desde la plaza | **8**: Ribera 0, Mercado 3,6, Oficios 4,6, plaza 7,6, Campanas alta 9,2, Colina 12,5 / 15 / 18 m (rayos AABB) | ≥ 3 |
| 3 | Casas contiguas con el mismo aspecto | **0 conflictos** entre las 50 casas | 0 |
| 4 | Árboles y macetas | **111 árboles** (hueco máx. 24,31 m; mín. interior 16,31 m) y **177 macetas** (mín. 4, máx. 5 por casa) | árbol cada 15–25 m; ≥ 3 por casa |
| 5 | Detalles y props de calle | **8–11 detalles** por casa (mín. 8) y **1 prop cada 3,384 m** (376 props; rango 3–4 m) | ≥ 8; 1 cada 3–4 m |
| 6 | Rendimiento | Ver tabla; presupuesto **OK** (`measure_campanas.json`) | Dentro de presupuesto |

## Rendimiento (sonda de ventana real)

Ventana real 1280×720, VSync desactivado, GPU RTX 3060 Laptop (Vulkan Forward+), 13 vistas × 300 frames tras 1,1 s de calentamiento. Carga de la escena: **281 ms** (límite 5 s). Memoria: vídeo **193,1 MB** (≤ 700), estática **114,2 MB** (≤ 650). Nodos: 955 en escena (989 con cámara y lluvia de la sonda; ≤ 14.000).

| Vista | Modo | FPS medio | 1 % bajo | p95 ms | Draw calls | Primitivas |
|---|---|---|---|---|---|---|
| aérea | día | 580,7 | 425,1 | 1,78 | 263 | 318.796 |
| plaza | día | 553,2 | 419,3 | 1,87 | 306 | 381.697 |
| calle sur este | día | 570,8 | 444,2 | 1,81 | 344 | 430.566 |
| calle sur oeste | día | 585,6 | 455,2 | 1,76 | 387 | 449.770 |
| calle norte | día | 575,9 | 435,5 | 1,81 | 324 | 406.379 |
| callejón | día | 597,0 | 470,4 | 1,72 | 164 | 235.204 |
| patio / explanada | día | 596,6 | 471,9 | 1,72 | 319 | 377.550 |
| cruce con escalera | día | 597,7 | 467,0 | 1,72 | 237 | 363.430 |
| cruce con escalera (alto) | día | 614,6 | 466,3 | 1,68 | 333 | 315.265 |
| plaza | noche | 547,7 | 439,7 | 1,88 | 306 | 381.697 |
| calle sur | noche | 566,1 | 439,5 | 1,82 | 344 | 430.566 |
| calle sur | lluvia | 551,4 | 426,3 | 1,86 | 345 | 545.766 |
| plaza | lluvia | 538,2 | 409,4 | 1,91 | 307 | 496.897 |

Resumen: FPS medio mínimo **538,2** (mínimo 60; objetivo 75), 1 % bajo mínimo **409,4** (≥ 45), p95 máximo **1,91 ms** (≤ 20), draw calls a pie 164–387, media 309,7, pico 387 (presupuesto medio 900, pico 1.400; aérea 263 ≤ 1.800), primitivas a pie máx. 545.766 (≤ 750.000; aérea 318.796 ≤ 1,2 M). La fusión de superficies opacas y MultiMesh bajó las llamadas de dibujo de 936–1.352 a 164–387 en las mismas vistas.

## Pruebas y determinismo

- `bash tools/test_campanas.sh` → **PASS 88 / FAIL 0** (recalcula criterios 1 y 2 con `city_barrio_check.gd`, ventanas, conflictos, huecos de árboles, macetas, props, plaza y suelos, luces, sólidos, escena y presupuestos).
- `bash tools/test_city_gen.sh` → **PASS 93 / FAIL 0**.
- `tools/test_systems.gd` → **244/244**; `tools/test_footsteps.gd` → **327/327**.
- Tres ejecuciones del generador → `game/city_meta.json` idéntico:
  - SHA-256 del archivo: `de038c589584a7622efb37ed46db16406e5eb192f1f09e3d428429dcbfb3d5e1`
  - `manifest_sha256`: `52ccc8d491733b7039d08768c85dbe29743d617f5bd42b550636f414e3e5b2df`
  - `source_sha256`: `95bff75298af7e93ae5f1e58c32167c1bd1167cdef6dd2e96aac7d195ba469cf`
  - Las 100 mallas `.res` son idénticas; `city.tscn` y `samples.tscn` solo difieren en `unique_id` y en los IDs de recurso aleatorios de `PackedScene` (iguales al normalizarlos).
- `game/world.json` sigue con SHA-256 `7cd4dc67f63ca393b3e63ec8da1b0525cc5ecaa29820d7524f8bd7802edba392`.
- Logs, manifiesto, sonda JSON, capturas y copias de scripts en `backups/valdoria_rehecha_faseC_20261225/`.

## Capturas (ventana real, 1280×720)

- `docs/valdoria_faseC_aerea.png` — vista aérea de día: barrio completo, plaza, pabellón, calles y jardines.
- `docs/valdoria_faseC_aerea_noche.png` — vista aérea de noche con ventanas y faroles encendidos.
- `docs/valdoria_faseC_plaza.png` — Plaza de las Campanas de día (pabellón, arco, leones, faroles de piedra).
- `docs/valdoria_faseC_plaza_noche.png` — la plaza de noche.
- `docs/valdoria_faseC_plaza_lluvia.png` — la plaza con lluvia.
- `docs/valdoria_faseC_calle_sur.png` — calle de las Campanas sur, tramo este.
- `docs/valdoria_faseC_calle_sur_oeste.png` — calle de las Campanas sur, tramo oeste.
- `docs/valdoria_faseC_calle_norte.png` — calle de las Campanas norte (terraza alta).
- `docs/valdoria_faseC_callejon.png` — callejón oeste con enredaderas, jardineras, farolillos y pórtico.
- `docs/valdoria_faseC_patio.png` — patio/explanada ajardinada de la Calle Mayor alta.
- `docs/valdoria_faseC_escalera.png` — cruce de la Calle Mayor alta con la escalera central (11 peldaños, 7,6→9,2 m).
- `docs/valdoria_faseC_calle_noche.png` — calle sur de noche.
- `docs/valdoria_faseC_calle_lluvia.png` — calle sur con lluvia.

## Parcial y notas

- Solo está construido el Barrio de las Campanas (50 de las 250 casas); los otros 7 barrios, la Plaza de Alba y el eje principal quedan para la Fase D.
- Sin integración con `preview.gd`, `world.json` ni navegación (Fase E). Sin RPC nuevas; los 10 puntos de aparición preservados y el casco antiguo no se tocan.
- No hay ciclo día-noche en la escena: las ventanas y los farolillos son materiales emisivos estáticos. Las vistas de noche y lluvia de las capturas y de la sonda las crea la sonda (cielo, sol, ambiente, niebla y `GPUParticles3D` de lluvia); la luz de día es la del entorno de la escena.
- Los props de calle no tienen colisión individual; solo son sólidos las casas, el pabellón, los postes del arco y la base de la Fase B (224 en total).
- El material opaco fusionado de los bloques es de doble cara y rugosidad única (0,86); las muestras de los 5 tipos (`samples.tscn`) mantienen sus materiales por categoría.
- El generador se ejecuta en ventana real (obligatorio para los buffers MultiMesh); las pruebas son headless. `tools/measure_campanas.gd` y `tools/shot_campanas.gd` son las sondas de medida y capturas (se copian a `game/_<sonda>.gd` al usarlas).

## Propuesta: Fase D — resto de la ciudad, barrio a barrio

Construir las 200 casas restantes y el detalle final de cada zona en el orden del plan: Plaza de Alba y eje principal (incluye la plaza preservada y el eje hasta el canal), Puerta Sur, Calle de los Oficios, Mercado, Ribera, Colina alta, Barrio Viejo y Murallas Este y Oeste. Cada barrio con su identidad de paleta, árboles, flores y tipo de calle de la tabla de la sección 3 del plan, con capturas y medición de rendimiento al terminar cada uno. A la espera de aprobación.
