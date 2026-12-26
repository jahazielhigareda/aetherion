# Valdoria — rendimiento (Fase F)

Medición integrada de `preview.tscn` en ventana real 1280×720, Forward+, MSAA 2×, VSync desactivado, 1,1 s de calentamiento y 300 fotogramas por vista (RTX 3060 Laptop). Sonda: `tools/measure_fase_f.sh` (`tools/measure_fase_f.gd`). **Referencia actual (26/12/2026)**: medición completa repetida con el HUD nuevo (`game/hud_static.gd`) y servidor y cliente cerrados; JSON y log en `backups/valdoria_clic_hud_20261226/medicion_faseF_hud/medicion_faseF.json/.log` (primera sección). La medición limpia previa al HUD y la tabla de Fase F se conservan como histórico.

## Intel UHD: medición real y calidad Baja (26/12/2026)

El portátil de referencia lista dos dispositivos Vulkan: #0 `NVIDIA GeForce RTX 3060 Laptop GPU` y #1 `Intel(R) UHD Graphics`. `tools/measure_fase_f.sh` acepta ahora `CITY_F_GPU_INDEX` (pasa `--gpu-index`), `CITY_F_VERBOSE` y `CITY_F_QUALITY` (0/1/2; `tools/measure_fase_f.gd` aplica la calidad al rig con `ClientOptions.apply_quality`). Medición completa 14 vistas × 300 fotogramas en ventana 1280×720 con `CITY_F_GPU_INDEX=1` (Intel UHD); JSON y logs en `backups/valdoria_mision_20261226/medicion_intel_uhd/`.

- **`apply_quality` (nuevo comportamiento)**: calidad 0 (Baja) → sin sombra solar, sin SSAO/glow, sin MSAA y `scaling_3d_scale` 0,5 (render 3D a media resolución; HUD a resolución completa); calidad 1 (Media) → 0,75 sin MSAA; calidad 2 (Alta, por defecto) → 1,0 y MSAA 2×. `test_ui` 320/320 comprueba Baja y la restauración de Alta. La calidad Alta por defecto no cambia respecto a las mediciones RTX anteriores (no se repitió la medición RTX).

| Vista / calidad en Intel UHD | FPS medio | 1 % bajo | p95 (ms) | dc medio / pico | Primitivas pico |
|---|---:|---:|---:|---:|---:|
| Calidad Alta (MSAA 2×, 1280×720): 14 vistas, rango | 20,8–24,0 | 11,4–20,5 | 45,60–51,31 | a pie 112,6 de media / 310 pico; altas 1.596,1 / 1.779 | 365.564 |
| Calidad Baja, pasada 2 (`budget_ok: true`): 14 vistas, rango | **95,5–125,6** | **68,7–83,7** | 10,48–13,40 | a pie 61,5 de media / 249 pico; altas 619,7 / 799 | 182.359 |

- **Calidad Alta en Intel UHD** (`medicion_faseF_intel_uhd.json/.log`): FPS 20,8–24,0; 1 % bajo 11,4–20,5; p95 45,60–51,31 ms; dc a pie media 112,6/pico 310 y altas 1.596,1/1.779; primitivas máx. 365.564; vídeo 381,5 MB; estática 190,8 MB; carga 7.113 ms; RAM working set 1.392,2 MB y pico 1.649,9 MB; `budget_ok: false` (incumple FPS ≥ 60, p1 ≥ 45, p95 ≤ 20 ms y carga ≤ 5 s; el presupuesto de ≥ 30 FPS del plan §7 para Intel UHD en calidad baja tampoco se cumple en Alta).
- **Calidad Baja en Intel UHD** (`medicion_faseF_intel_uhd_baja2.json/.log`): FPS medio **95,5–125,6** (mínimo 95,5 en Plaza de Alba lluvia día; 96,0 en Plaza día/noche; 115,9–125,6 en el resto), 1 % bajo **68,7–83,7**, p95 **10,48–13,40 ms**, dc a pie media **61,5** y pico **249** (11 vistas), altas **619,7/799**, primitivas máx. **182.359**, vídeo 282,4 MB, estática 193,7 MB, carga **3.118 ms**, RAM working set 1.349,7 MB y pico 1.349,8 MB, **`budget_ok: true`**. Cumple el objetivo de ≥ 30 FPS en Intel UHD (calidad baja) con margen amplio.
- **Primera pasada con calidad Baja** (`medicion_faseF_intel_uhd_baja.json/.log`): FPS 93,0–125,1, p95 ≤ 13,40 ms, pero `budget_ok: false` solo por `fps_p1 20,3 < 45` en `plaza_central_dia` (primera vista tras la carga; `proc=74 ms` de media en esa vista frente a 8–12 ms en el resto, indicio de compilación/arranque en frío). La repetición con las mismas condiciones dio p1 68,7–83,7 y `budget_ok: true`.
- **Nota**: el 1 % bajo de la primera pasada muestra que el primer tramo medido tras cargar puede sufrir un tirón puntual en Intel UHD; el resto de vistas y la repetición completa cumplen. La calidad Media (1) no se midió. La calidad Baja también reduce el render 3D del menú si se elige.

## Medición con HUD nuevo (26/12/2026)

`bash tools/measure_fase_f.sh` con servidor y cliente cerrados, `preview.tscn` actual y la capa estática `game/hud_static.gd` activa; 10 vistas × 300 fotogramas. JSON y log: `backups/valdoria_clic_hud_20261226/medicion_faseF_hud/medicion_faseF.json/.log`.

| Vista | Tipo | FPS medio | 1 % bajo | p95 (ms) | dc medio | dc pico | Primitivas pico |
|---|---|---:|---:|---:|---:|---:|---:|
| Plaza de Alba, día | alta | 193,8 | 84,0 | 8,01 | 1.543,1 | 1.722 | 357.432 |
| Plaza de Alba, noche | alta | 207,5 | 117,9 | 6,50 | 1.593,6 | 1.776 | 362.258 |
| Campanas, día | a pie | 349,6 | 165,9 | 4,49 | 113,0 | 113 | 149.836 |
| Campanas, noche | a pie | 308,6 | 109,2 | 5,46 | 127,0 | 127 | 190.659 |
| Mercado, día | a pie | 359,2 | 183,8 | 4,39 | 116,0 | 116 | 191.171 |
| Mercado, noche | a pie | 347,3 | 193,1 | 4,57 | 120,0 | 120 | 203.040 |
| Ribera, día | a pie | 318,7 | 146,5 | 4,95 | 110,0 | 110 | 179.674 |
| Ribera, noche | a pie | 322,3 | 137,4 | 4,85 | 115,0 | 115 | 187.452 |
| Colina alta, día | a pie | 342,2 | 201,5 | 4,61 | 74,0 | 74 | 35.818 |
| Colina alta, noche | a pie | 341,5 | 197,4 | 4,67 | 77,0 | 77 | 38.264 |

- Resumen: FPS medio mínimo 193,8; 1 % bajo mínimo 84,0; p95 máximo 8,01 ms; dc a pie media 106,5 y pico 127; Plaza de Alba (vista alta) media 1.543,1–1.593,6 y pico 1.722–1.776; primitivas máx. 362.258; carga 2.925 ms; 4.369 nodos; vídeo 386,7 MB; estática 216,8 MB; `budget_ok: true`.
- Comparación con la medición limpia previa: las 8 vistas a pie bajan ~92 dc de media (198,5 → 106,5; pico 220 → 127) por el HUD nuevo; en Plaza de Alba la media baja de ~1.634 a 1.543,1–1.593,6 dc, aunque el pico sube a 1.722–1.776 (fotogramas puntuales por encima de la media; la causa no se desglosó). FPS y primitivas varían entre pasadas (misma escena y shader; 193,8–359,2 FPS frente a 196,1–406,3 en la previa y 156,3–265,5 en Fase F).
- **HUD 18,0 dc en Mercado día** (≤ 80; `probe_hud_dc_final.log`); datos de presupuesto en la comparativa siguiente.

## Medición con lluvia, RAM y cámara con choque (26/12/2026)

`bash tools/measure_fase_f.sh` con el HUD nuevo y la cámara con choque (`_camera_pull_in`), 14 vistas × 300 fotogramas (las 10 de día/noche y 4 de lluvia); servidor y cliente cerrados. JSON/log: `backups/valdoria_todo_20261226/medicion_faseF_extra.json/.log`. `budget_ok: true`.

| Vista | Tipo | FPS medio | 1 % bajo | p95 (ms) | dc medio | dc pico | Primitivas pico |
|---|---|---:|---:|---:|---:|---:|---:|
| Plaza de Alba, día | alta | 190,4 | 82,8 | 8,64 | 1.542,7 | 1.722 | 357.432 |
| Plaza de Alba, noche | alta | 196,0 | 85,4 | 8,85 | 1.593,8 | 1.776 | 362.258 |
| Campanas, día | a pie | 380,8 | 133,1 | 4,35 | 113,0 | 113 | 149.836 |
| Campanas, noche | a pie | 390,5 | 192,7 | 4,44 | 127,0 | 127 | 190.659 |
| Mercado, día | a pie | 360,6 | 105,8 | 4,88 | 116,0 | 116 | 191.171 |
| Mercado, noche | a pie | 410,8 | 198,0 | 4,25 | 120,3 | 121 | 203.052 |
| Ribera, día | a pie | 393,0 | 197,4 | 4,38 | 110,0 | 110 | 179.674 |
| Ribera, noche | a pie | 343,0 | 117,0 | 5,68 | 115,0 | 115 | 187.452 |
| Colina alta, día | a pie | 420,8 | 191,9 | 4,06 | 74,0 | 74 | 35.818 |
| Colina alta, noche | a pie | 422,7 | 200,7 | 4,21 | 77,0 | 77 | 38.264 |
| Plaza de Alba, lluvia día | alta | 197,5 | 89,0 | 8,52 | 1.515,4 | 1.701 | 367.668 |
| Campanas, lluvia noche | a pie | 383,5 | 182,4 | 4,46 | 128,0 | 128 | 199.413 |
| Mercado, lluvia día | a pie | 386,2 | 186,1 | 4,48 | 116,0 | 116 | 199.907 |
| Ribera, lluvia noche | a pie | 361,7 | 125,3 | 4,72 | 115,0 | 115 | 194.046 |

- Resumen: FPS medio mínimo 190,4; 1 % bajo mínimo 82,8; p95 máximo 8,85 ms; dc a pie media 110,1 y pico 128 (11 vistas); vistas altas media 1.515,4–1.593,8 y pico 1.701–1.776; primitivas máx. 367.668; carga 2.567 ms; 4.369 nodos; vídeo 386,7 MB; estática 216,9 MB; `budget_ok: true`.
- **Lluvia (4 vistas)**: FPS 197,5–386,2; 1 % bajo 89,0–186,1; p95 4,46–8,52 ms; dc 115–128 a pie y 1.515,4/1.701 en Plaza de Alba; primitivas máx. 367.668 ≤ 1,2 M (alta) y 199.907 ≤ 750.000 (a pie). Cumple.
- **RAM total del proceso**: working set 1.165,0 MB al final y **pico 1.166,8 MB** (1.160,1 MB tras la carga), medido con `Get-Process` del propio PID por PowerShell (`_ram_info` en la sonda); presupuesto `ram_mb` 2.500 → cumple. La RAM incluye Godot y el juego; el sistema no se midió con otros programas abiertos.
- **Peso de `game/city/`**: 47,06 MB decimales (47.055.897 B): 116 mallas `.res` 46,58 MB (99,0 %), `city.tscn` 0,47 MB, `samples.tscn` 4 KB; sin texturas propias en la carpeta (las texturas del shader están en `game/assets/tex/`, fuera de `game/city/`). Mallas 46,58 MB ≤ 80 MB, texturas propias 0 MB ≤ 64 MB, total ≤ 150 MB → cumple.
- **Cámara en calles estrechas (26/12/2026)**: `game/preview.gd` añade `_camera_pull_in(target, desired)` y `_cam_aabb_entry(o, dv, mn, mx)`; en `refresh()`, fuera de `overview`, la cámara se acerca al primer sólido (cajas de `world.solids` ampliadas 0,35 m, entrada de rayo exacta, distancia mínima 0,55 m) y nunca se queda dentro; `_cam_solids` se cachea. Sonda `backups/valdoria_todo_20261226/probe_camara.gd` (`probe_camara.log`), 8 giros por punto: frentes visitables 200 muestras → 1 cámara deseada dentro de un sólido y **0** tras el arreglo; calles del minimapa 528 muestras → 1 deseada dentro y **0** tras el arreglo; ahorro máximo 25,48 m (frentes) y 25,95 m (calles) en los casos con un edificio entre el jugador y la cámara. Sin probar con ratón físico en ventana real.

## Medición limpia previa al HUD nuevo (26/12/2026)

`bash tools/measure_fase_f.sh` con servidor y cliente cerrados, `preview.tscn` y `city_detail.gdshader` de entonces (HUD antiguo, ~109 dc incluidos en cada vista); 10 vistas × 300 fotogramas. JSON y log: `backups/valdoria_calles_rendimiento_20261226/medicion_final.json/.log`.

| Vista | Tipo | FPS medio | 1 % bajo | p95 (ms) | dc pico | Primitivas pico |
|---|---|---:|---:|---:|---:|---:|
| Plaza de Alba, día | alta | 196,1 | 99,3 | 8,18 | 1.634 | 352.816 |
| Plaza de Alba, noche | alta | 201,7 | 107,3 | 8,03 | 1.687 | 357.348 |
| Campanas, día | a pie | 310,4 | 89,0 | 6,23 | 204 | 152.663 |
| Campanas, noche | a pie | 376,4 | 136,5 | 5,94 | 220 | 193.502 |
| Mercado, día | a pie | 375,1 | 147,4 | 5,77 | 207 | 193.902 |
| Mercado, noche | a pie | 323,5 | 89,5 | 6,24 | 213 | 205.787 |
| Ribera, día | a pie | 381,6 | 154,6 | 5,81 | 201 | 182.397 |
| Ribera, noche | a pie | 389,3 | 153,8 | 5,82 | 208 | 190.191 |
| Colina alta, día | a pie | 326,5 | 94,0 | 6,38 | 165 | 38.577 |
| Colina alta, noche | a pie | 406,3 | 148,0 | 5,71 | 170 | 41.039 |

- Resumen: FPS medio mínimo 196,1; 1 % bajo mínimo 89,0; p95 máximo 8,18 ms; dc a pie media 198,5 y pico 220; Plaza de Alba 1.634–1.687 dc; primitivas máx. 357.348; carga 2.618 ms; 4.369 nodos; vídeo 383,5 MB; estática 216,6 MB; `budget_ok: true`.
- **HUD 18,0 dc en Mercado día (≤ 80 cumplido el 26/12/2026; antes ~109)**; RAM total, Intel UHD y lluvia sin medir.
- La comparativa siguiente (Fase F) se conserva como histórico de la primera medición integrada.

## Caminos del clic y coste de colisión (26/12/2026)

- Antes: `_click_build_path` tardaba hasta 52.408 ms (`puerta_sur→colina`) y los caminos pasaban a 0,34–0,47 m de muros y por huecos de 1,0 m entre casas; `walk()` costaba 4,52 ms/llamada y `ground()` 0,463 ms en la ciudad nueva.
- Después: 5 trayectos completos simulados (`puerta_sur→mercado`, `puerta_sur→colina`, `mercado→campanas`, `puerta_sur→ribera_oeste`, `campanas→colina`) llegan con `repaths=0`, desvío ≤ 0,05 m y holgura mínima 0,44–1,49 m; peor trazo 437 ms en frío; `walk()` 0,057 ms/llamada (×79) y `ground()` 0,005 ms (×93); `refresh` 0,50–0,63 ms; `_city_e_transparency` 0,25–0,27 ms. Detalle en `HANDOFF.md` y `docs/MECANICAS.md` (9 valdoria-rehecha); logs `probe_nav_antes.log` y `probe_nav_final.log` en `backups/valdoria_calles_rendimiento_20261226/`.
- Ajuste (26/12/2026) — clic en desniveles y huecos angostos: la rejilla principal de 0,5 m con holgura 0,44 y `NAV_NARROW_COST = 30` no cambia; se añade `_nav_fine_escape()` (Dijkstra local en rejilla de 0,25 m, ventana ±14 m, holgura 0,34) solo para los extremos fuera de la rejilla (huecos de 1,0 y 0,84 m entre casas) y se sustituye la rejilla raster de bloqueo por holgura exacta + `_nav_blockers_free` (caja `nav_block_bounds`). `click_ground_point()` usa la altura del suelo clicado (`ground(hp.x, hp.z, hp.y)`), con lo que el clic funciona en escaleras, rampas, puentes y terrazas. Sondas `probe_time.gd`/`probe_final.gd`/`probe_huecos.gd` (`backups/valdoria_calles_angostos_20261226/*_despues.log`): rejilla 1 ms; A* 259/670/146 ms y `_click_build_path` 217/916/522 ms (Puerta Sur→Mercado / →Colina / Campanas→Colina; frente a 218/665/152 y 219/736/494 ms antes del ajuste, ~20–25 % más por `_nav_blockers_free`); clic real en frío (`try_click_move` + `click_ground_point` + trazado) 413/1373/532 ms, peor caso ~1,4 s en `Puerta Sur→Colina`. Clic real: 7/7 mismo nivel, 16/16 escaleras y terrazas, 10/10 rampas, 3/3 puentes, 25/25 puertas visitables; 27 huecos de la muestra (19 de 1,0 m y los 8 de 0,84 m) entrar 27/27 y salir 27/27, `repaths=0`. Pruebas: `test_fase_e` 73/73, `test_city` 28/28, `test_campanas` 88/88, `test_systems` 244/244, `test_npc` 84/84, `test_ui` 318/318 y `test_footsteps` 327/327. Parcial: sin ensanchar calles ni huecos; sin probar con ratón físico en ventana real.

## Clic lejano y coste del HUD (26/12/2026)

Sonda del HUD: `probe_hud_dc.gd` en ventana real 1280×720 con `preview.tscn` (oculta el HUD para restar la escena). Antes: `probe_hud_dc_antes.log`; después: `probe_hud_dc_final.log` (ambos en `backups/valdoria_clic_hud_20261226/`).

| Vista | Total antes | HUD antes | Total después | HUD después | HUD sin mapa | Mapa |
|---|---:|---:|---:|---:|---:|---:|
| Mercado, día | 206 | 109,0 | 115 | **18,0** | 14,0 | 4,0 |
| Plaza de Alba, día | 1.633,2 | 130,2 | 1.542,5 | **39,5** | 35,0 | 4,5 |
| Colina alta, día | 164 | 109,0 | 73 | **18,0** | 14,0 | 4,0 |
| Campanas, noche | 210 | 112,0 | 117 | **18,0** | 15,0 | 3,0 |

- **Qué se cambió en el HUD**: `game/hud_static.gd` (nuevo, sustituye a `game/minimap_static.gd`) dibuja en una textura cacheada (`SubViewport` transparente con `render_target_update_mode = UPDATE_ONCE` y un hijo `Control` del tamaño del HUD) las partes que no cambian cada fotograma: tarjeta de estado, panel de ambiente, tarjeta de Ámbar y el panel completo del minimapa nuevo (marco, título, distrito, mapa a 1×, norte y leyenda). `game/hud.gd` (`_draw_static`, `_static_data`, `_static_update`) pinta esa textura (1 llamada) y encima lo animado: jugador y marco del minimapa nuevo, aviso emergente, aviso de interacción, tarjeta y demo del tutorial, señalamientos, puntero de Ámbar, ayuda de teclas y tour. La clave de la caché incluye tamaño y datos con valores redondeados (`ratio_hp`/`xp_ratio` a 0,002, `xp` entero, `prot` a 0,1 s), así que la textura solo se rehace cuando cambia algo visible, no cada fotograma. Se conserva `draw_minimap()` legado (minimapa de la Valdoria antigua) y la API de campos y rects que usan las pruebas.
- **Límite**: la textura ocupa el tamaño del HUD (1280×720, ~3,7 MB RGBA) y se redibuja cuando cambia cualquier dato visible (vida, XP, reloj, aspecto, consejo, distrito, controles…), no por fotograma.
- **Capturas revisadas** (`backups/valdoria_clic_hud_20261226/shots/`, ventana real 1280×720, log `shots_hud.log`): `hud_mercado_dia.png` (comparada con `docs/valdoria_faseF_mercado_dia.png`), `hud_mercado_noche.png`, `hud_plaza_dia.png`, `hud_campanas_noche.png` y `hud_tutorial_paso0.png`; textos, iconos, marcos, minimapa y superposiciones se ven igual que antes.
- **Clic lejano** (`game/preview.gd`, mismas condiciones de ruta): `probe_time2` ruta Puerta Sur→Colina en frío `try_click` **932 → 212 ms** (`astar` 910 → 237 ms, `smooth` 669 → 134 ms; en caliente Puerta Sur→Mercado 205 → 49 ms y Campanas→Colina 487 → 122 ms). `probe_final` (rayo de cámara → `try_click_move` → movimiento real) **Puerta Sur→Mercado 413 → 96 ms, →Colina 1.373 → 303 ms, Campanas→Colina 532 → 128 ms**; clics reales 61/61, puertas visitables 25/25 y huecos 27/27 entrar y 27/27 salir (`probe_final_paso4.log`, `probe_huecos_paso3.log`). Equivalencia punto a punto (`probe_equiv_paso4.log`): 6.000 puntos de `_nav_fast_height` y 5.000 celdas de `_nav_cell_height` con 0 diferencias de altura y 0 de holgura.
- **Pruebas**: `test_fase_e` 73/73, `test_city` 28/28, `test_campanas` 88/88, `test_systems` 244/244, `test_npc` 84/84, `test_ui` 318/318 y `test_footsteps` 327/327; logs en `backups/valdoria_clic_hud_20261226/`. No reejecutados `test_net`, `test_save`, `test_server`, `test_auth`, `test_fase_d`, `test_city_gen`, `test_fx` ni `test_audio`.

## Comparativa contra presupuesto (§7 de `docs/VALDORIA_PLAN.md`)

| Medida | Línea base (plan §7) | Presupuesto | Fase F (integrado) | Actual, HUD nuevo (26/12/2026) | Estado |
|---|---:|---:|---:|---:|---|
| FPS medio (día y noche) | 115–140 FPS | ≥ 60; objetivo 75 | 156,3–265,5 | **190,4–422,7** (14 vistas, lluvia incluida; 193,8–359,2 en las 10 de día/noche) | Cumple (objetivo incluido) |
| 1 % bajo (FPS) | — | ≥ 45 | 71,4–95,2 | **82,8–200,7** | Cumple |
| p95 de fotograma | — | ≤ 20 ms | 8,44–10,92 ms | **4,06–8,85 ms** | Cumple |
| Llamadas de dibujo a pie | 691–2.217 | media ≤ 900; pico ≤ 1.400 | media 198,3; pico 220 | **media 110,1; pico 128** (11 vistas a pie, con lluvia) | Cumple |
| Llamadas de dibujo vista alta | — | ≤ 1.800 | 1.633–1.687 | **media 1.515,4–1.593,8; pico 1.701–1.776** (Plaza de Alba, 3 vistas con lluvia; cámara a ~14 m) | Cumple con límite aéreo |
| Vistas de lluvia (4, 26/12/2026) | — | igual que su tipo | — | **FPS 197,5–386,2; 1 % 89,0–186,1; p95 ≤ 8,52 ms; dc 115–128 a pie, 1.515,4/1.701 plaza** | Cumple |
| Llamadas de dibujo del HUD | — | ≤ 80 aparte | ~109 | **18,0** en Mercado día (115 total − 97 sin HUD; 14 sin mapa + 4 de mapa) | **Cumple** |
| Primitivas a pie | 39.000–217.000 | ≤ 750.000; pico ≤ 1.000.000 | máx. 205.787 | **máx. 203.052** | Cumple |
| Primitivas vista alta | — | ≤ 1.200.000 | máx. 357.348 | **máx. 367.668** | Cumple |
| Nodos totales de la escena | 25.211 | ≤ 14.000 | 4.369 | **4.369** | Cumple |
| Nodos capa Valdoria nueva | 22.270 | ≤ 9.000 | 1.709 | **1.709** (Valdoria/NPC; `city_root=1392`) | Cumple |
| Luces reales activas | 33 Omni + 2 dir. | ≤ 24 Omni/Spot + 1 dir.; ≤ 16 visibles | 16 Omni activas/visibles | **16 Omni activas/visibles** (7 nuevas + 6 casco + 3 jugador/Ámbar/fuego; 1 direccional) | Cumple |
| Capa nueva de luces | — | ≤ 14 | 14 en escena (7 visibles a la vez en Mercado) | **14** en escena (7 visibles a la vez en Mercado) | Cumple |
| Casco preservado | — | ≤ 6 | 6 visibles | **6** visibles | Cumple |
| Memoria de vídeo | 371,5 MB | ≤ 700 MB | 383,5 MB | **386,7 MB** | Cumple |
| Memoria estática | 465–470 MB | ≤ 650 MB | 213,8 MB | **216,9 MB** | Cumple |
| RAM total del proceso | Sin medir | ≤ 2,5 GB | No medido | **1.166,8 MB de pico** (working set 1.165,0; `Get-Process`) | **Cumple** |
| Tiempo de carga | 4,1 s | ≤ 5 s | 2,756 s | **2,567 s** | Cumple |
| Peso de `game/city/` | — | ≤ 150 MB (texturas ≤ 64; mallas ≤ 80) | 46 MB en disco (sin desglose) | **47,06 MB** (46,58 MB de 116 mallas `.res`, 0,47 MB `city.tscn`, 4 KB `samples.tscn`; 0 MB de texturas propias) | **Cumple** |
| FPS en Intel UHD (calidad baja) | Sin medir | ≥ 30 FPS | No medido | **Calidad Baja: 95,5–125,6 FPS, 1 % 68,7–83,7, p95 ≤ 13,40 ms, `budget_ok: true`** (Alta: 20,8–24,0 FPS, no cumple) | **Cumple en calidad Baja** (26/12/2026, dispositivo Vulkan #1) |

## Prueba real con ratón y teclado (26/12/2026)

Partida real de `preview.tscn` en ventana 1280×720 (Vulkan Forward+), sin sondas ni `--script`: eventos reales de ratón y teclado de Windows enviados por PowerShell (`real_input.ps1`: foco, `SetCursorPos`, `mouse_event`, `keybd_event`) y capturas del área cliente (`CopyFromScreen`). Artefactos en `backups/valdoria_clic_hud_20261226/real_input/` (`real_input.ps1`, `real_game.log`, `real_game_menu.log`, `shots/`, `click1`–`click4/`, `preview/`, `crops/`).

- **Arranque `--skip-menu`** (`AETHERION_NO_SAVE=1`, un jugador, sin tocar guardados):
  - **Clic lejano**: en Puerta Sur, tecla `B` (vista lejana de toda la ciudad) y clic real en la plaza del Mercado (cliente 640,140): la cámara seguía en vista lejana a los 54 ms del clic y ya había vuelto a tercera persona con el personaje caminando a los 136 ms (el trazado se completó en ese intervalo, ~100 ms); el personaje cruzó la plaza y el puente y llegó a Ribera (cartel «◆ Ribera», Torvald a 49 m). Otros tres clics reales en el suelo (a la plaza, al otro lado de la fuente y a la calle del fondo) movieron al personaje; desde Puerta Sur al centro, el personaje ya estaba girando a los 80–165 ms del clic y llegó en ~3,5 s.
  - **HUD y teclado**: `K` oculta y vuelve a mostrar el minimapa; `Tab` abre y cierra el diario; `E` abre Equipo y `Esc` lo cierra; `W` mantenida 2–3,2 s mueve al personaje; `R` vuelve a Puerta Sur; `B` activa la vista lejana. Capturas revisadas: `01_inicio.png`–`18_estado_tras_clic_largo.png`.
- **Arranque normal con menú**: clics reales en «Jugar» y «Alojar partida local»; entra en la partida de anfitrión con HUD (`22_partida_local.png`), `Esc` abre la pausa (`23_esc_pausa.png`) y un clic real en «Reanudar» la cierra (`24_reanudado.png`).
- **Nota**: en el flujo `--skip-menu` no se crea `login_ui` y `Esc` no abre la pausa (comportamiento previo de ese flujo de consola; sin cambios en el código); la pausa funciona en el arranque normal con menú. Logs de las dos partidas sin errores.

## Vistas medidas de Fase F (histórico, 300 fotogramas por vista)

Tabla de la primera medición integrada de Fase F (servidor y cliente abiertos, HUD antiguo); se conserva como histórico. La tabla vigente es la de «Medición con HUD nuevo».

| Vista | Tipo | FPS medio | 1 % bajo | p95 (ms) | dc medio | dc pico | Primitivas medio / pico |
|---|---|---:|---:|---:|---:|---:|---:|
| Plaza de Alba, día (0,0,8) yaw 0 | alta | 156,3 | 71,9 | 10,92 | 1.633,0 | 1.634 | 352.665 / 352.816 |
| Plaza de Alba, noche | alta | 163,7 | 71,4 | 10,54 | 1.684,4 | 1.687 | 357.301 / 357.348 |
| Campanas, día (2; 7,6; −132) | a pie | 258,8 | 94,1 | 8,60 | 203,9 | 204 | 152.663 / 152.663 |
| Campanas, noche | a pie | 265,5 | 85,6 | 8,59 | 219,6 | 220 | 193.500 / 193.502 |
| Mercado, día (0; 3,6; −75) | a pie | 253,7 | 88,0 | 8,74 | 207,0 | 207 | 193.902 / 193.902 |
| Mercado, noche | a pie | 258,9 | 85,6 | 9,36 | 211,9 | 213 | 205.776 / 205.787 |
| Ribera, día (0; 0; −49,8) | a pie | 221,4 | 76,6 | 10,20 | 201,0 | 201 | 182.397 / 182.397 |
| Ribera, noche | a pie | 263,6 | 82,9 | 9,03 | 207,0 | 207 | 190.185 / 190.185 |
| Colina alta, día (−12,5; 18; −270) | a pie | 259,5 | 95,2 | 8,44 | 165,0 | 165 | 38.577 / 38.577 |
| Colina alta, noche | a pie | 263,6 | 94,3 | 8,94 | 170,6 | 171 | 41.043 / 41.045 |

- Resumen: FPS medio mínimo 156,3; 1 % bajo mínimo 71,4; p95 máximo 10,92 ms; carga 2.756 ms; 4.369 nodos; 383,5 MB vídeo; 213,8 MB estática; `budget_ok: true`.
- Plaza de Alba es la vista de **ojo alto**: cámara en tercera persona a ~14 m sobre la plaza, con la ciudad entera en el encuadre. Se compara con el presupuesto de vista aérea (≤ 1.800 dc, ≤ 1,2 M primitivas), no con el de a pie. Las 8 vistas a pie tienen media 198,3 dc y pico 220.
- Capturas de comprobación (`shot_fase_f.log`): aéreas 539–541 dc y ~425.400 primitivas; barrios 159–308 dc y 38.505–356.622 primitivas (los fotogramas de captura no son medición de FPS).

## Luces contadas en la escena integrada

- Nodos Omni/Spot totales en el mundo principal: 31 (32 si se cuenta el interior en `SubViewport`, que no es el mundo principal); el presupuesto aplica a luces reales **activas**: 16 activas/visibles tras `_city_e_light_cull()`.
- Reparto con el jugador en la ciudad: 14 luces en `CiudadNueva/Luces` (7 visibles en Mercado), 26 del casco/antiguas en el árbol pero solo 6 lámparas base visibles, `LuzJugador`, luz de `AmbarCompanero` y un fuego de `CamposExtra`; 1 direccional (sol nuevo; el sol viejo queda oculto).
- Antes de la corrección había 32 Omni activas (14 nuevas + 14 base + jugador + Ámbar + CamposExtra + interior); ver `HANDOFF.md` de Fase F.

## Pruebas y determinismo

- `bash tools/test_city.sh`: **PASS 28 / FAIL 0** (dos procesos con el mismo SHA-256 y 870 posiciones; nodos `city_root=1392`, Valdoria 1.709, total 4.369; navegación, colisiones, apariciones, calles, puentes, portales y visitables).
- `bash tools/test_fase_e.sh` 73/73; `test_fase_d.sh` 111/111; `test_campanas.sh` 88/88; `test_systems.gd` 244/244; `test_net.gd` host 108/108 + cliente 158/158 (puerto 7814); `test_npc.gd` 84/84.
- `test_city_gen.gd` (93/93 en Fase E) y `test_footsteps.gd` (327/327 en Fase E) no se reejecutaron en Fase F porque no se modificaron el generador ni los pasos.
- Actualización (26/12/2026): `test_fase_e` 73/73, `test_city` 28/28, `test_campanas` 88/88, `test_systems` 244/244, `test_npc` 84/84, `test_ui` 318/318 y `test_footsteps` 327/327 tras los cambios de navegación y colisión; no reejecutados `test_net`, `test_save`, `test_server`, `test_auth`, `test_fase_d`, `test_city_gen`, `test_fx` ni `test_audio`. Logs en `backups/valdoria_calles_rendimiento_20261226/`.
- Actualización (26/12/2026, clic lejano y HUD): `test_fase_e` 73/73, `test_city` 28/28, `test_campanas` 88/88, `test_systems` 244/244, `test_npc` 84/84, `test_ui` 318/318 y `test_footsteps` 327/327; logs en `backups/valdoria_clic_hud_20261226/`.
- Mediciones y prueba real (26/12/2026): `bash tools/measure_fase_f.sh` con el HUD nuevo → `budget_ok: true` (`backups/valdoria_clic_hud_20261226/medicion_faseF_hud/`); prueba en ventana real con ratón y teclado de Windows → clic lejano en vista lejana resuelto entre 54 y 136 ms, HUD (K, Tab, E, Esc, W, R, B) y pausa en el flujo normal; capturas y logs en `backups/valdoria_clic_hud_20261226/real_input/`. Sin cambios de código en esta sesión; no se reejecutaron pruebas automáticas.
- Manifiesto sin cambios respecto a Fase E: `manifest_sha256` `c9156b9644ee575c29d3a45e629deb97d98491d90df4c847fabbda1a59c80061`; archivo `game/city_meta.json` `a6726f361f6a2731fd5cefd6bbceb8067209aa65fcd18d64d10c55ca836ec906`; `game/world.json` `7cd4dc67…` y `game/data.json` `9e110632…` intactos. Regeneración: `bash tools/city_gen.sh`.

## Notas y pendientes

- **HUD > 80 (resuelto el 26/12/2026)**: el HUD dibujaba ~109 llamadas (25 del minimapa y ~84 del resto de paneles). Ahora una capa estática cacheada (`game/hud_static.gd`, `SubViewport` `UPDATE_ONCE`) dibuja tarjeta de estado, panel de ambiente, tarjeta de Ámbar y panel del minimapa nuevo, y `hud.gd` pinta la textura y solo lo animado: **18,0 dc en Mercado día** (≤ 80; 14 sin mapa + 4 de mapa), Plaza 39,5, Colina 18,0 y Campanas noche 18,0. Detalle en «Clic lejano y coste del HUD». Medición completa con el HUD nuevo (`measure_fase_f.sh`, 10 vistas): dc a pie media 106,5 y pico 127; `budget_ok: true`.
- Medidos el 26/12/2026: RAM total (pico 1.166,8 MB), 4 vistas de lluvia, peso de `game/city/` e **Intel UHD** (dispositivo Vulkan #1; calidad Alta 20,8–24,0 FPS y calidad Baja 95,5–125,6 FPS con `budget_ok: true`; ver «Intel UHD: medición real y calidad Baja»). Siguen sin medir: calidad Media, escucha humana y otros equipos. Plaza de Alba queda en 1.776 de pico frente a 1.800 (margen 24 dc) y el clic lejano más largo sigue en ~0,3 s en frío.
- La sonda clasifica las vistas en `walk` y `alta`; `medicion_faseF.json` incluye `budget_note` y los campos `dc_walk_mean`, `dc_walk_peak`, `dc_alta_max`.
