# Valdoria rehecha — Fase F: pruebas y documentación

Fecha: 26/12/2026. Semilla fija: **20261225**. No toca `game/world.json` ni `game/data.json`; sin RPC nuevas; sin commit ni push. El manifiesto actual sigue siendo el de Fase E (`game/city_meta.json` SHA-256 `a6726f36…`, `manifest_sha256` `c9156b96…`, `source_sha256` `95bff752…`).

## Qué incluye (6 puntos de §8 de `docs/VALDORIA_PLAN.md`)

1. **`tools/test_city.gd`** (28/28 PASS): carga la ciudad en **dos procesos** separados y compara un snapshot SHA-256 (metadatos, configuración, escena, 116 mallas `.res` y 870 posiciones: 21 apariciones, 25 casas visitables, 21 carteles, 495 sólidos y 308 suelos); valida nodos (`city_root=1392`, Valdoria `1709`, escena total `4369`), apariciones (21 = 10 base + 11 nuevas), A* de Puerta Sur a la terraza del campanario `(0,25; 1,8; −15,25)` y a la cima `(−12,5; 18; −270)` con tramos libres, colisiones sin huecos (centro y 4 esquinas de sólidos opacos, `x/X/z/Z`), las 22 calles del minimapa con suelo continuo y sin bloqueo, 5 puentes, 3 portales terrestres, cierre perimetral, 25 frentes visitables y 4 pasarelas. En headless informa de que las llamadas de dibujo reales las mide `measure_fase_f`.
2. **Repetición de pruebas**: `test_systems` **244/244**, `test_net` **host 108/108 + cliente 158/158** (puerto 7814, cliente `cliente_red`), `test_fase_e` **73/73**, `test_fase_d` **111/111**, `test_campanas` **88/88**, `test_npc` **84/84** (omite la Fase B antigua con 1 check informativo). `test_city_gen` y `test_footsteps` no se reejecutaron porque no se tocó el generador ni el sistema de pasos.
3. **Medición en ventana real** (`tools/measure_fase_f.gd/.sh`, juego integrado `preview.tscn` con HUD, minimapa, carteles y población): 1280×720, Forward+, MSAA 2×, VSync desactivado, 1,1 s de calentamiento y 300 fotogramas por vista; 5 lugares × día (10:00) / noche (22:00) = 10 vistas: Plaza de Alba, Campanas, Mercado, Ribera y Colina alta. Resultados en `docs/VALDORIA_RENDIMIENTO.md` y log bruto `backups/valdoria_rehecha_faseF_20261226/logs/medicion_faseF.json`: **FPS medio 156,3–265,5; 1 % bajo 71,4–95,2; p95 8,44–10,92 ms; carga 2.756 ms; vídeo 383,5 MB; estática 213,8 MB; 4.369 nodos**. **Actualización (26/12/2026, HUD nuevo)**: medición repetida con `bash tools/measure_fase_f.sh` en limpio (servidor y cliente cerrados; JSON/log en `backups/valdoria_clic_hud_20261226/medicion_faseF_hud/`): `budget_ok: true`; FPS medio 193,8–359,2; 1 % bajo 84,0–201,5; p95 4,39–8,01 ms; dc a pie media 106,5 / pico 127; Plaza de Alba 1.543,1–1.593,6 de media y 1.722–1.776 de pico; primitivas máx. 362.258; carga 2.925 ms; vídeo 386,7 MB; estática 216,8 MB; 4.369 nodos. Prueba real en ventana con ratón y teclado de Windows en `backups/valdoria_clic_hud_20261226/real_input/` (ver «Prueba real con ratón y teclado» en `docs/VALDORIA_RENDIMIENTO.md`).
4. **Capturas de referencia**: `docs/valdoria_faseF_plano.png` y `docs/valdoria_faseF_perfil.png` (generados desde `city_meta.json` por `tools/draw_fase_f_plan.py`), aéreas día/noche y una vista de cada barrio (Puerta Sur, Barrio Viejo, Ribera, Mercado, Oficios, Campanas, Murallas, Colina alta) en `docs/valdoria_faseF_*.png` (12 archivos), con sonda `tools/shot_fase_f.gd/.sh` y log en `backups/valdoria_rehecha_faseF_20261226/logs/shot_fase_f.log`.
5. **Documentación**: `docs/VALDORIA_RENDIMIENTO.md` (tabla comparativa contra presupuesto), `docs/DISENO_MAESTRO.md` (sección 28, «Valdoria rehecha (Fases A–F)»), `HANDOFF.md` (entrada de Fase F) y `docs/MECANICAS.md` (sección `9 valdoria-rehecha` y pruebas §14).
6. **Solo se declara terminado lo verificado**: los puntos que no se midieron o que superan objetivo se listan abajo en «Parcial y pendiente».

## Rendimiento: qué se corrigió en Fase F

- **Población ambiental (`game/town.gd`)**: la búsqueda de suelo/maniobra libre escaneaba 308 suelos y 495 sólidos por vecino y fotograma (40 vecinos). Se precargan listas (`_city_land_floors`, `_city_solid_list`), se añaden cachés por celda de 0,1 m con margen (`_city_floor_cache`, `_city_free_cache`), caché del conjunto de activos (`_city_pop_active_set`, se recalcula al moverse > 1,5 m) y movimiento a 20 Hz (`_city_pop_move_acc`, `mdt`). Mercado pasó de ~39 a ~250 FPS medios.
- **Luces (`game/preview.gd`)**: `_city_e_light_cull()` (cada 0,2 s) mantiene como máximo **16 Omni/Spot visibles** a la vez: 2 fijas (jugador y Ámbar) + 14 candidatas más cercanas, con **≤ 6 lámparas del casco preservado**; la capa nueva conserva sus 14 luces (encendidas o apagadas por distancia). Antes había **32 Omni activas**. El recuento de la sonda excluye el `SubViewport` del interior (mundo propio) y cuenta activas/visibles: 16 activas (7 nuevas + 6 casco + 3 entre jugador/Ámbar/fuego).
- **Picos periódicos**: `_valdoria_host_tick` recalculaba el horario de los 201 NPC de la Valdoria antigua cada 0,2 s aunque la ciudad rehecha ya estuviera activa; causaba picos de 20–30 ms (1 % bajo ~32 FPS). Con la ciudad nueva activa se omite y el 1 % bajo subió a 71–95 FPS.
- **HUD**: el minimapa estático se dibuja una sola vez en un `SubViewport` (`UPDATE_ONCE`, `game/minimap_static.gd`) y el HUD reutiliza la textura; `preview.gd` cachea `minimap_city` y límites; `hud.queue_redraw()` se limita a ~30 Hz (se fuerza con `delta <= 0` en pruebas/warp). Mercado bajó de 296 a 207 llamadas de dibujo totales y de 197 a 259 FPS medios. (Sustituido el 26/12/2026 por la capa estática completa `game/hud_static.gd`, que también cachea estado, ambiente, Ámbar y minimapa: HUD 18,0 dc en Mercado día; ver `docs/VALDORIA_RENDIMIENTO.md`.)
- **Oclusión**: `occlusion_culling/use_occlusion_culling=true` en `game/project.godot` (los 100 ocluidores del manifiesto; sin cambio apreciable en la vista de Plaza de Alba).

## Pruebas y comandos

| Comando / prueba | Resultado | Notas |
|---|---|---|
| `bash tools/test_city.sh` | **PASS 28 / FAIL 0** | 2 procesos, snapshot SHA-256, navegación, colisiones, apariciones y nodos |
| `bash tools/test_fase_e.sh` | **PASS 73 / FAIL 0** | integración, minimapa, población y transparencia |
| `bash tools/test_fase_d.sh` | **PASS 111 / FAIL 0** | 200 casas y distritos |
| `bash tools/test_campanas.sh` | **PASS 88 / FAIL 0** | puerta de calidad de Campanas |
| `tools/test_systems.gd` (headless) | **244/244** | log `test_systems.log` |
| `tools/test_net.gd` (2 procesos, puerto 7814) | **host 108/108 + cliente 158/158** | logs `test_net_host.log`, `test_net_client.log` |
| `tools/test_npc.gd` (headless) | **84/84** | Fase B antigua omitida al estar activa la ciudad nueva |
| `bash tools/measure_fase_f.sh` | **presupuesto OK** | 10 vistas; con el HUD nuevo (26/12/2026): `budget_ok: true`, dc a pie media 106,5 / pico 127; JSON en `backups/valdoria_clic_hud_20261226/medicion_faseF_hud/`; histórico en `medicion_faseF.json` |
| `bash tools/shot_fase_f.sh` | **12 capturas, err 0** | 1280×720; log `shot_fase_f.log` |
| `python tools/draw_fase_f_plan.py` | **2 imágenes** | `docs/valdoria_faseF_plano.png` (1960×1900) y `docs/valdoria_faseF_perfil.png` (1960×980; corte x = −20 m, 10 casas del manifiesto) |

Comandos de prueba manual (igual que en fases anteriores): copiar el `.gd` a `game/_<nombre>.gd`, ejecutar con `--headless --path game --script res://_<nombre>.gd` y borrar después. `test_city.sh` y `measure_fase_f.sh` hacen la copia y limpieza solos.

## Capturas revisadas

- `docs/valdoria_faseF_aerea_dia.png` y `valdoria_faseF_aerea_noche.png`: vista general con cámara libre a 155 m (enfoque desactivado para la sonda), HUD y minimapa; se ve la ciudad completa, el canal y el casco preservado.
- `valdoria_faseF_puerta_sur_dia.png` — calle de Puerta Sur Oeste con vecinos y puestos.
- `valdoria_faseF_barrio_viejo_dia.png` — calle del Barrio Viejo con cartel «◆ Barrio Viejo».
- `valdoria_faseF_ribera_dia.png` — Ribera con cartel «◆ Ribera», árboles y vecinos.
- `valdoria_faseF_mercado_dia.png` — Mercado con cartel «◆ Mercado», puestos y arcos.
- `valdoria_faseF_oficios_dia.png` — Calle de los Oficios con cartel y escalinata.
- `valdoria_faseF_campanas_dia.png` — calle del Barrio de las Campanas con cartel «◆ Barrio de las Campanas».
- `valdoria_faseF_murallas_dia.png` — calle de la Muralla Oeste con huertos y vecinos.
- `valdoria_faseF_colina_alta_dia.png` — cima de la Colina alta (y 18) con estanque, ting y cartel «◆ Colina alta».
- Se revisaron todas las capturas reducidas a 900 px. La primera versión de la aérea salió borrosa por el enfoque (DOF) y se repitió con `dof_blur_far_enabled = false`; la primera toma de Puerta Sur correspondía al casco antiguo y se sustituyó por la calle nueva de Puerta Sur; Barrio Viejo, Oficios y Murallas se reencuadraron para evitar copas en primer plano.

## Parcial y pendiente (honestidad de cierre)

- **Llamadas de dibujo del HUD** (resuelto el 26/12/2026): en Fase F la sonda medía el total de la escena (mundo + HUD); medido aparte en Mercado día ocultando el HUD: 206 total → 97 sin HUD, es decir **~109 llamadas del HUD** (25 del minimapa y ~84 del resto), por encima del objetivo «HUD ≤ 80 aparte». El 26/12/2026 se sustituyó por la capa estática cacheada `game/hud_static.gd` (sustituye a `minimap_static.gd`): HUD **18,0 dc** en Mercado día (115 total − 97 sin HUD), Plaza 39,5, Colina 18,0 y Campanas noche 18,0; detalle en `docs/VALDORIA_RENDIMIENTO.md`. Medición completa con el HUD nuevo (26/12/2026, `measure_fase_f.sh`): `budget_ok: true`, dc a pie media 106,5 / pico 127, Plaza de Alba 1.543,1–1.593,6 de media (pico 1.722–1.776 ≤ 1.800); prueba real en ventana con ratón y teclado en `backups/valdoria_clic_hud_20261226/real_input/`.
- **Plaza de Alba (vista de medida)**: con la cámara en tercera persona a ~14 m sobre la plaza y encuadre de toda la ciudad, da 1.633–1.687 llamadas de dibujo; se compara con el presupuesto de **vista aérea (≤ 1.800)** y no con el de a pie (≤ 900 de media / pico ≤ 1.400). Las 8 vistas a pie (Campanas, Mercado, Ribera y Colina, día y noche) dan **media 198,3 y pico 220** y primitivas ≤ 205.787. Si se exigiera el presupuesto a pie a la vista de Plaza de Alba, no lo cumple.
- **Medido el 26/12/2026**: RAM total del proceso **1.166,8 MB de pico** (≤ 2.500), 4 vistas de lluvia (FPS 197,5–386,2; dc 115–128 a pie y 1.515,4/1.701 en Plaza de Alba; `budget_ok: true`) y peso de `game/city/`: **47,06 MB** (46,58 MB de 116 mallas `.res`, 0,47 MB `city.tscn`, 4 KB `samples.tscn`; 0 MB de texturas propias) ≤ 80 MB de mallas y ≤ 150 MB total. Sigue **sin medir**: FPS en Intel UHD (≥ 30) y escucha humana; no se probó en otro equipo.
- **Nodos**: la escena integrada tiene 4.369 nodos (Fase E 4.367 + `SubViewport` y capa estática de `hud_static.gd`, antes del minimapa cacheado); sigue muy por debajo de 14.000 y Valdoria en 1.709 ≤ 9.000.
- **Cámara (resuelto el 26/12/2026)**: `_camera_pull_in`/`_cam_aabb_entry` en `preview.gd` acercan la cámara antes del primer sólido entre el jugador y la cámara; sonda de 728 posiciones (200 frentes visitables + 528 puntos de calles): 0 cámaras dentro de sólidos (2 deseadas lo estaban) y ahorro máximo 25,95 m. Sigue sin probarse con ratón físico en ventana real.
- **Casas visitables (26/12/2026)**: las 25 casas visitables abren interior (sala común de 9×6,5 m con placa en `house_interior.gd`) con un NPC local por casa (11 tenderos de servicio y 14 vecinos) con saludo y temas «Su casa»/«El barrio»; aviso «Enter o clic: entrar en <casa>». Parcial: sin tienda, misiones propias ni interiores a medida; el barbero NPC, DTLS, los OGG finales y la escucha humana siguen pendientes. Detalle en `HANDOFF.md` (entrada del 26/12/2026) y `backups/valdoria_todo_20261226/`.
- **Estado de Git**: los cambios de esta sesión se registran en el commit de cierre (ver `git log`); sin push si no se indica. Copia de scripts, documentos, logs, JSON y capturas en `backups/valdoria_rehecha_faseF_20261226/` y `backups/valdoria_todo_20261226/`.
