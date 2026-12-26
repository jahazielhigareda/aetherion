# Valdoria rehecha — Fase D (entregada, pendiente de aprobación)

Fecha: 25/12/2026. Semilla fija: **20261225**. No toca `game/world.json` ni `game/data.json`; sin RPC nuevas; sin commit.

## Qué incluye

Se construyen las **200 casas restantes** (40 por distrito salvo Puerta Sur 30, Ribera 30, Colina 20, Viejo 20 y Murallas 20; más 8 casas chinas de sustitución en el eje) y el detalle final de los **8 ítems** del plan, en orden:

1. **Plaza de Alba y eje principal** (`tools/city_eje.gd`): 8 casas de sustitución orientadas a la plaza y la terraza (alba_o1..o3, alba_e1..e3, alba_t_o/e; tipos 2/3/5; 10.460 triángulos de casas, 8–8 detalles, 0 conflictos), losa de plaza y terraza, muro frontal con cap, guardacantos, **9 peldaños** de la escalera (z −13..−10, techo 1,78 m), marco y eje solados, 4 parterres, 4 faroles, 2 bancos, 2 ciruelos; terraza con solados, 2 parterres, 2 faroles y 2 bancos; calle Mayor Ribera con solado, 8 parterres, 3 sóforas, 4 faroles; landing del Puente Mayor con faroles, jardineras y bolardos; muelle central con 2 leones, 2 parterres, 2 bancos, 2 faroles y 2 sauces. 7 árboles y 24 macetas MultiMesh + 8 jardineras geométricas. Total 10.724 triángulos del módulo.
2. **Puerta Sur** (30 casas, 43.892 tris): 4 arcos, 2 esplanadas, 14 parterres del muro sur, 8 puestos, faroles, bancos y 4 sóforas extra; 132 props de calle + 20 extras; 3,364 m/prop; 30 sóforas (hueco máx. 22,67 m); 90 macetas; detalles 8–11; ventanas 31,19 %.
3. **Calle de los Oficios** (40 casas, 59.440 tris): 8 parterres, 4 yunques, 2 secaderos, inlays y 2 árboles extra; 102 props + 10 extras; 3,349 m/prop; 23 árboles (bambú 10, ciruelo 13); hueco máx. 24,31 m; 120 macetas; ventanas 32,86 %.
4. **Mercado** (40 casas, 58.368 tris): marco solado de la plaza, pozo en (0, −81,5), carreta, 8 puestos, 2 miradores a la Ribera en x ±96, z −61,6 (banco, macetas, barandilla), 8 ginkgos; 106 props + 8 extras; 3,283 m/prop; 25 ginkgos; hueco máx. 24,31 m; 120 macetas; ventanas 33,33 %.
5. **Ribera** (30 casas, 44.516 tris): 2 embarcaderos en x −52 y 58 (barca y farolillo), 12×4 cañas, 14×2 nenúfares, 24 glicinas en muros traseros, barca libre en x −22; 220 props de calle (4 calles/paseos); 3,745 m/prop; 45 sauces (hueco máx. 23,47 m); 90 macetas; ventanas 34,59 %.
6. **Colina alta** (20 casas, 29.236 tris): estanques en x ±(41..47), z (−201,9..−196,9) con rocas, cañas, nenúfares y avoid; parterres del 1a y del patio; plaza de la cima con estanque de 18×10 m (x −9..9, z −279..−269), puente en zigzag, 2 ting (oeste −13,4, −273,9; este 13,6, −279,7), 6 rocas, 4 cañas, 10 nenúfares, 8 parterres, marco solado, 2 bancos, faroles e incensario; 34 árboles de jardín; 88 props + 3 extras; 3,545 m/prop; 50 árboles (bambú 18, cerezo 11, ciruelo 12, pino 9); hueco máx. 19,5 m; 60 macetas; ventanas 32,89 %.
7. **Barrio Viejo** (20 casas, 28.852 tris): 2 pozos en (±16, 9) con avoid, parterres rojos, bancos, 6 parterres del muro sur, 3 ciruelos y props por lado; 62 props + 8 extras; 3,323 m/prop; 18 ciruelos (hueco máx. 20 m); 60 macetas; ventanas 32,0 %.
8. **Murallas Este y Oeste** (20 casas, 29.416 tris): 32 huertos (4 bandas × 2 lados × 4 parcelas) con valla de madera, tierra, caballones y 2 hileras × 3 plantas variadas; 6 frutales extra; 70 props de calle (8 tramos); 3,577 m/prop; 18 frutales (hueco máx. 18,2 m); 60 macetas; ventanas 35,09 %.

Totales de la ciudad: **250 lotes nuevos** (200 en los 7 distritos + 50 de Campanas) + **8 casas de sustitución** en el eje; **380.388 triángulos de casas** (Campanas 76.208, distritos 293.720, eje 10.460); **1.156 props de calle** (376 de Campanas + 780 de los distritos) y **87 props extra/plaza** contados en el manifiesto, además de extras geométricos (parterres, huertos, estanques, embarcaderos, arcos, ting, puentes); **327 árboles** en 9 especies (111 + 216) y **869 macetas** (750 MultiMesh etiquetadas por lote = 3 por casa, más 119 de escaleras, puentes, plaza y eje); **0 conflictos** entre casas contiguas; detalles **8–11** por casa (mínimo 8); ventanas encendidas 25–40 % en todos los barrios; **14 OmniLight3D** (9 en Campanas + 5 fuera).

## Puerta de calidad por barrio

| Barrio | Casas | Tris casas | Props calle + extras | m/prop | Árboles (especies) | Macetas | Detalles | Ventanas | Conflictos |
|---|---|---|---|---|---|---|---|---|---|
| Puerta Sur | 30 | 43.892 | 132 + 20 | 3,364 | 30 (sófora) | 90 | 8–11 | 31,19 % | 0 |
| Oficios | 40 | 59.440 | 102 + 10 | 3,349 | 23 (bambú 10, ciruelo 13) | 120 | 8–11 | 32,86 % | 0 |
| Mercado | 40 | 58.368 | 106 + 8 | 3,283 | 25 (ginkgo) | 120 | 8–11 | 33,33 % | 0 |
| Ribera | 30 | 44.516 | 220 + 0 | 3,745 | 45 (sauce) | 90 | 8–11 | 34,59 % | 0 |
| Colina alta | 20 | 29.236 | 88 + 3 | 3,545 | 50 (bambú 18, cerezo 11, ciruelo 12, pino 9) | 60 | 8–11 | 32,89 % | 0 |
| Barrio Viejo | 20 | 28.852 | 62 + 8 | 3,323 | 18 (ciruelo) | 60 | 8–11 | 32,00 % | 0 |
| Murallas E/O | 20 | 29.416 | 70 + 0 | 3,577 | 18 (frutal) | 60 | 8–11 | 35,09 % | 0 |

Huecos máximos de árboles por calle: Puerta Sur 22,67 m; Oficios 24,31 m; Mercado 24,31 m; Ribera 23,47 m; Colina 19,5 m; Viejo 20,0 m; Murallas 18,2 m (límite 25 m). Todos los barrios tienen identidad propia de paleta, especies de árbol, flores y solado; el manifiesto declara la identidad textual de cada uno en `fase_d.identity`.

## Escena y optimización

- `game/city/city.tscn`: **1.393 nodos**, 100 mallas externas de bloque, **233 MultiMesh** (9 especies de árbol + macetas), 100 ocluidores, 100 `StaticBody3D` con **741 formas**, **432 sólidos** (258 prismas `casa` incluidos los 8 `plaza_casa_*` del eje), 14 luces, **632.824 triángulos** de bloques; `game/city/` ocupa **45,2 MB**; 9 mallas `arbol_<especie>.res` y `maceta.res`.
- **Ahorro de triángulos y primitivas** (la ciudad completa pasaba de 1,08 M de primitivas en la vista de la Colina): tejados del kit con 4×2 segmentos, columnas de 6 caras, sin remates pequeños de puerta/ventana/tejado, props de calle y `roof_hip` de `PB` simplificados, parterres con menos matas y macetas MultiMesh de 3 cajas (36 tris), árboles con menos cajas y caras, huertos con 2 hileras × 3 plantas y sin largueros bajos, y **sombra solar a 14 m** (antes 110 m) para que la pasada de sombra quepa en presupuesto. Escena final: **632.824 tris** (antes de optimizar 768.508) y primitivas máximas a pie **737.476** (antes 1.087.567).
- La sonda de lluvia (`tools/measure_fase_d.gd`) crea la lluvia con `cast_shadow` desactivado (2.400 gotas × 12 tris = +28.800 primitivas por vista de lluvia), igual que el resto de efectos sin sombra.

## Rendimiento (sonda de ventana real)

Ventana real 1280×720, VSync desactivado, GPU RTX 3060 Laptop (Vulkan Forward+), 24 vistas × 300 fotogramas tras 1,1 s de calentamiento. Carga de la escena: **346 ms** (límite 5 s). Memoria: vídeo **222,1 MB** (≤ 700), estática **126,2 MB** (≤ 650). Nodos: 1.393 en escena (1.427 con la sonda; ≤ 14.000).

| Vista | Modo | FPS medio | 1 % bajo | p95 ms | Draw calls | Primitivas |
|---|---|---|---|---|---|---|
| aérea | día | 472,1 | 350,5 | 2,27 | 458 | 647.045 |
| eje Alba | día | 509,1 | 382,2 | 2,13 | 438 | 659.553 |
| eje muelle | día | 643,4 | 489,6 | 1,60 | 175 | 340.995 |
| eje puente | lluvia | 498,2 | 392,5 | 2,07 | 321 | 613.143 |
| Puerta Sur esplanada | día | 806,7 | 611,0 | 1,28 | 126 | 276.627 |
| Puerta Sur calle | día | 641,1 | 505,9 | 1,62 | 134 | 287.605 |
| Puerta Sur calle | noche | 642,5 | 508,5 | 1,61 | 134 | 287.605 |
| Oficios calle | día | 530,4 | 420,5 | 1,95 | 295 | 528.580 |
| Oficios calle | noche | 527,3 | 392,5 | 1,96 | 295 | 528.580 |
| Mercado plaza | día | 556,1 | 428,4 | 1,86 | 297 | 442.859 |
| Mercado calle | día | 584,6 | 446,8 | 1,78 | 278 | 519.863 |
| Mercado plaza | noche | 548,3 | 425,8 | 1,89 | 297 | 442.859 |
| Ribera canal | día | 572,7 | 442,4 | 1,82 | 277 | 501.649 |
| Ribera puente | lluvia | 492,1 | 377,0 | 2,11 | 323 | 625.975 |
| Colina plaza | día | 429,2 | 318,4 | 2,44 | 493 | 708.676 |
| Colina calle | día | 671,0 | 523,6 | 1,54 | 292 | 430.031 |
| Colina plaza | noche | 422,1 | 346,1 | 2,45 | 493 | 708.676 |
| Colina plaza | lluvia | 413,9 | 288,0 | 2,56 | 494 | 737.476 |
| Viejo calle | día | 628,1 | 474,5 | 1,67 | 191 | 368.573 |
| Viejo calle | noche | 624,2 | 490,9 | 1,65 | 191 | 368.573 |
| Murallas oeste | día | 634,1 | 463,5 | 1,62 | 270 | 404.683 |
| Murallas este | día | 596,1 | 450,3 | 1,84 | 288 | 411.654 |
| Murallas alta | día | 736,7 | 525,8 | 1,41 | 97 | 144.186 |
| Murallas oeste | noche | 617,5 | 461,1 | 1,67 | 224 | 369.378 |

Resumen: FPS medio mínimo **413,9** (mínimo 60; objetivo 75), 1 % bajo mínimo **288,0** (≥ 45), p95 máximo **2,56 ms** (≤ 20), draw calls a pie 97–494, media 279,3, pico 494 (presupuesto medio 900, pico 1.400; aérea 458 ≤ 1.800), primitivas a pie máx. **737.476** (≤ 750.000; aérea 647.045 ≤ 1,2 M), vídeo 222,1 MB, estática 126,2 MB, carga 346 ms; presupuesto **OK** (`measure_faseD_final.json`).

## Pruebas y determinismo

- `bash tools/test_fase_d.sh` → **PASS 111 / FAIL 0** (8 ítems, 250 lotes + 8 casas de eje, reparto e identidad de los 7 barrios, puertas de calidad, ventanas, árboles, macetas, props, extras, sólidos, escena, presupuesto de triángulos y `world.json`/`data.json` intactos).
- `bash tools/test_campanas.sh` → **PASS 88 / FAIL 0** (recalcula los 6 criterios de Campanas dentro de la ciudad de Fase D; se recortan a Campanas las casas/macetas/sólidos de la franja z −191,7..−118,4).
- `bash tools/test_city_gen.sh` → **PASS 93 / FAIL 0**.
- Tres ejecuciones del generador → `game/city_meta.json` idéntico:
  - SHA-256 del archivo: `2f1dc8b4ba65f22051685f4306da32160f9361311f28fc7588e7b5c06446ff57`
  - `manifest_sha256`: `fc11468fbbcecc82ab83a1d795ce7699b71fd6c003e5447663f5df05f7778f2f`
  - Nota: tras la Fase E el manifiesto se regeneró con el bloque `fase_e`; el hash actual es `c9156b9644ee575c29d3a45e629deb97d98491d90df4c847fabbda1a59c80061` (ver `docs/VALDORIA_FASE_E.md`). Los 111 checks de Fase D siguen en verde.
  - `source_sha256`: `95bff75298af7e93ae5f1e58c32167c1bd1167cdef6dd2e96aac7d195ba469cf`
  - Las 100 mallas `.res` (y las de árboles/maceta) son idénticas entre ejecuciones.
- `game/world.json` sigue con SHA-256 `7cd4dc67f63ca393b3e63ec8da1b0525cc5ecaa29820d7524f8bd7802edba392` y `game/data.json` con `9e11063234f717daf539f291483083057ed62388226a0f36a1478134162da94b`; 10 puntos de aparición preservados.
- Logs, manifiesto, medición JSON, capturas y copias de scripts en `backups/valdoria_rehecha_faseD_20261225/`.

## Capturas (ventana real, 1280×720)

- `docs/valdoria_faseD_aerea_dia.png` — ciudad completa desde el sureste: eje, canal, Ribera, Mercado, Oficios, Colina, Viejo, Murallas, huertos y Campanas.
- `docs/valdoria_faseD_aerea_noche.png` — ciudad completa de noche (ventanas y faroles encendidos).
- `docs/valdoria_faseD_eje_alba_dia.png` — Plaza de Alba con las 8 casas nuevas, ciruelos, parterres y escalera.
- `docs/valdoria_faseD_eje_muelle_dia.png` — muelle central con leones, sauces y Puente Mayor.
- `docs/valdoria_faseD_eje_puente_lluvia.png` — eje del canal con lluvia.
- `docs/valdoria_faseD_puerta_sur_calle_dia.png`, `..._noche.png` — calle de Puerta Sur.
- `docs/valdoria_faseD_puerta_sur_esplanada_dia.png` — esplanada sur con arcos, puestos y parterres.
- `docs/valdoria_faseD_oficios_calle_dia.png`, `..._talleres_dia.png`, `..._noche.png` — Calle de los Oficios, talleres y noche.
- `docs/valdoria_faseD_mercado_plaza_dia.png`, `..._calle_dia.png`, `..._plaza_noche.png` — Mercado y su plaza.
- `docs/valdoria_faseD_ribera_canal_dia.png`, `..._embarcadero_dia.png`, `..._puente_lluvia.png` — Ribera, embarcadero y puente con lluvia.
- `docs/valdoria_faseD_colina_plaza_dia.png`, `..._jardines_dia.png`, `..._calle_dia.png`, `..._plaza_noche.png` — Colina alta: plaza con estanque y ting, jardines, calle y noche.
- `docs/valdoria_faseD_viejo_calle_dia.png`, `..._rincon_dia.png`, `..._calle_noche.png` — Barrio Viejo: calle, rincón del pozo y noche.
- `docs/valdoria_faseD_murallas_oeste_dia.png`, `..._este_dia.png`, `..._alta_dia.png`, `..._oeste_noche.png` — Murallas con huertos, frutales y calle de ronda.

## Parcial y notas

- `game/city/city.tscn` es la ciudad nueva aislada: los elementos preservados del casco antiguo (Puerta Sur de `world.json`, fuente, campanario, pinos y piso de la plaza) no se incluyen en la escena hasta la Fase E; por eso no se ven en las capturas de la sonda. `game/world.json` no se ha tocado.
- La sombra solar se limita a **14 m** alrededor de la cámara para cumplir el presupuesto de primitivas; las vistas de noche y lluvia son de la sonda (cielo, sol, ambiente, niebla y partículas), no hay ciclo día-noche en la escena.
- La vista de la plaza de la Colina mira al sur sobre toda la ciudad (es la vista más pesada, 708.676 primitivas de día y 737.476 con lluvia, aún dentro del límite de 750.000).
- `CITY_PD_STAGE=1..8` en `tools/city_gen.sh` permite generar por etapas para desarrollo; sin la variable se genera la ciudad completa. `CITY_PD_VIEW` y `CITY_PD_OUT` filtran las vistas de la sonda de medida; `CITY_PD_STAGE` y `CITY_OUT` hacen lo propio con la de capturas.
- El generador se ejecuta en ventana real (obligatorio para los buffers MultiMesh) y tarda unos 5,4 s; las pruebas son headless. Los avisos «resources still in use at exit» al cerrar el generador son inofensivos.
- Sin integración con `preview.gd`, `world.json`, navegación ni interiores (Fase E). Sin RPC nuevas; sin commit.

## Propuesta: Fase E — integración con el juego

Integrar la ciudad rehecha en `preview.gd`/`town.gd` (colisiones, apariciones, navegación y conservación del casco antiguo con `world.json`), conectar interiores y vecinos, y verificar en ventana real las 250 casas, el ciclo de juego y el rendimiento con la escena completa. A la espera de aprobación.
