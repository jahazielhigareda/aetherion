# Valdoria rehecha — Fase E: integración con el resto del juego

Fecha: 25/12/2026. Semilla fija: **20261225**. No toca `game/world.json` ni `game/data.json`; sin RPC nuevas; sin commit.

## Qué incluye

Los **7 puntos** del plan (§8 de `docs/VALDORIA_PLAN.md`), con el módulo nuevo `game/city_e.gd` (RefCounted estático) como fuente de datos y reglas, y el bloque `fase_e` (`version: faseE-1`) dentro de `tools/city_gen.gd`:

1. **Navegación y enlaces**: grafo de bloques con enlaces de escaleras, rampas y puentes; A* ponderado (×2.4, `NAV_MAX_EXPAND = 30000`) y lectura de sólidos desactivados. `register_world` añade **4 pasarelas** en el muelle (`e_apoyo_*`: x −8.8..−4.0, 4.0..8.8, −21..−16.5 y 16.5..21.0; z −31..−29, y 0) para rodear los pretiles que bloqueaban las escaleras del canal; `town.gd` les da mallas visuales de losas (`_build_city_landings_visual`). Trayectos comprobados: Puerta Sur → terraza campanario (0.25, 1.8, −15.25), → Mercado (0.25, 0, −55.25), → cima Colina (−12.75, 18, −269.75) en ~2 s headless, → Ribera. El clic izquierdo en Puerta Sur lleva a la terraza del campanario y a la cima de la Colina.
2. **Superficies y ambiente por barrio**: `CityE.surface_at` reconoce **piedra, madera, hierba, tierra y agua poco profunda** (92 superficies en el manifiesto) y `preview.surface_at` la consulta antes de caer a `footsteps`; `audio_context()` añade `barrio` y `barrio_nombre`; la música y el ambiente cambian por barrio (8 barrios). La ciudad es zona segura hasta el muro sur (`z <= 14`); Puerta Sur/Camino Sur y Valdoria vieja quedan fuera.
3. **Transparencia por categorías**: 739 volúmenes en el manifiesto (`árboles`, `tejados`, `muros_altos`, `pisos_superiores`). `preview._city_e_transparency` se ejecuta cada fotograma, restaura todo y solo actúa en la ciudad nueva (z ≤ 26, cámara a ≤ 46 m del objetivo), con intersección AABB cámara→jugador a ≤ 14 m del jugador: `muros_altos` solo si la cámara está bajo el muro; `tejados` y `pisos_superiores` solo si la cámara está por encima del jugador. Difumina hasta 2 MultiMesh `Arboles_*` (0.35) y **un solo bloque** `Terreno/<block>/Malla` (0.22), el más cercano, para evitar el efecto fantasma de la primera versión.
4. **Apariciones**: 21 puntos (10 base + 11 nuevas en `fase_e.spawns_new`), ninguna en colisión. Se conservan las 10 originales y las 8 casas viejas del eje sur quedan desactivadas (`disabled = true`, `top = y`) para no duplicar con las casas nuevas.
5. **25 casas visitables**: **11 servicios** (Tienda general, Herrería, Botica, Posada, Banco, Gremio, Santuario, Panadería, Taberna, Casa de té y Casa de Kaelen) y **14 casas de vecinos**; las otras 225 casas siguen cerradas. `nearest_door`, `knock_door`, `interact_door`, `enter_house`, `try_click_door`, `house_door_pos`, `_valdoria_place_name` y `_interior_house_name` reconocen los ids de `CityE`; el aviso muestra «Enter o clic: <nombre> (casa visitable)». En esta fase no se abren interiores ni NPC (fuera de alcance; solo puertas, ids y datos).
6. **Minimapa y carteles**: modo `minimap_new` del HUD con límites `Rect2(-150, -286, 300, 312)` (incluye Camino Sur y Puerta Sur), dibujo de los 8 barrios, casco preservado, calles, plazas, canal, puentes, portales, 25 visitables, jugador, norte y leyenda Servicio/Vecino/tú; nombre de barrio con reserva `district_name(district_at())`. **35 carteles** en escena (21 carteles de barrio/tienda con nombre español y sello rúnico + 14 placas), bajo `Valdoria/CiudadNueva/Carteles`.
7. **Población ambiental ligera**: `Valdoria/CiudadNueva/PoblacionAmbiental` con 64 vecinos candidatos, **40 activos por proximidad**, **12 animales** (con reserva de punto libre) y **10 aves**. No se hornea en `city.tscn` ni entra en la red.

## Integración en escena

- `town.build_city_nueva` instancia `city.tscn` bajo `Valdoria/CiudadNueva`, oculta el Sol antiguo y quita el `WorldEnvironment` viejo, crea carteles y la población ambiental; `_register_valdoria_world` registra los datos de `CityE`.
- Mundo en memoria: **5 suelos base + 299 `terrain.floors` + 4 pasarelas = 308 suelos**; **63 sólidos base + 432 = 495 sólidos**; 8 casas viejas desactivadas; 21 apariciones. `register_world` normaliza `axis/end/thickness` en los suelos.
- `game/life.gd`: `blocked()` ignora los sólidos `disabled`.
- Sombra solar a **14 m** (`sun.directional_shadow_max_distance`), ya usada en Fase D.

## Manifiesto y datos

- `game/city_meta.json`: `version` de Fase E `faseE-1`; se mantiene el bloque Fase D (`faseD-1`).
- `manifest_sha256`: `c9156b9644ee575c29d3a45e629deb97d98491d90df4c847fabbda1a59c80061`
- SHA-256 del archivo `game/city_meta.json`: `a6726f361f6a2731fd5cefd6bbceb8067209aa65fcd18d64d10c55ca836ec906`
- `source_sha256` de `game/city_config.json`: `95bff75298af7e93ae5f1e58c32167c1bd1167cdef6dd2e96aac7d195ba469cf` (sin cambios)
- `fase_e.counts`: `{districts: 8, services: 11, neighbors: 14, visitable: 25, signs: 21, spawns_new: 11, surfaces: 92, transparency_volumes: 739}`
- `fase_e.ambient`: `{max_neighbors: 40, candidate_neighbors: 64, animals: 12, birds: 10, network: false}`
- `game/world.json` SHA-256 `7cd4dc67f63ca393b3e63ec8da1b0525cc5ecaa29820d7524f8bd7802edba392` y `game/data.json` SHA-256 `9e11063234f717daf539f291483083057ed62388226a0f36a1478134162da94b` sin cambios; `game/city/walk-data.json` (5 suelos base, 63 sólidos base) intacto.
- Última regeneración: `bash tools/city_gen.sh` → `city_gen: OK (5.4 s)`; el aviso `1 resources still in use at exit` es inofensivo. Cambio de generador: prioridad 9 para `barrio_murallas` (suelo `tierra` visible sobre la terraza) y datos `fase_e`.

## Pruebas

| Prueba | Resultado | Cubre |
|---|---|---|
| `bash tools/test_fase_e.sh` | **PASS 73 / FAIL 0** | manifiesto/hashes, datos, mundo en memoria, apariciones, A* (terraza/mercado/colina), superficies, zonas/música, `audio_context`, transparencia, puertas visitables, minimapa, población, preservación y ausencia de RPC en `city_e.gd` |
| `bash tools/test_fase_d.sh` | **PASS 111 / FAIL 0** | Fase D sigue en verde con el manifiesto regenerado |
| `bash tools/test_campanas.sh` | **PASS 88 / FAIL 0** | Campanas intacta |
| `bash tools/test_city_gen.sh` | **PASS 93 / FAIL 0** | generador y configuración |
| `test_systems.gd` | **244/244** | sistemas generales |
| `test_footsteps.gd` | **327/327** | superficies y paso |
| `test_npc.gd` | **84/84** | al detectar `town.city_root` omite la Fase B antigua con 1 check informativo; el resto sigue en verde |

## Rendimiento y capturas (ventana real 1280×720, HUD integrado)

Sonda `tools/shot_fase_e.sh` (`tools/shot_fase_e.gd`): 10 vistas en partida real. FPS observados **31–42**, draw calls **249–1.724**, primitivas **43.423–357.730**; log en `backups/valdoria_rehecha_faseE_20261225/logs/shot_fase_e.log`.

- `docs/valdoria_faseE_puerta_sur_dia.png` — Puerta Sur/Camino Sur, HUD y minimapa.
- `docs/valdoria_faseE_plaza_alba_dia.png` — Plaza de Alba con fuente, vecinos y cartel.
- `docs/valdoria_faseE_terraza_dia.png` — terraza del campanario y torre.
- `docs/valdoria_faseE_puente_mayor_dia.png` — Puente Mayor y canal.
- `docs/valdoria_faseE_mercado_dia.png`, `docs/valdoria_faseE_mercado_noche.png` — Mercado de día y de noche, cartel «◆ Mercado».
- `docs/valdoria_faseE_oficios_dia.png` — Calle de los Oficios con cartel y vecinos.
- `docs/valdoria_faseE_colina_cima_dia.png` — cima de la Colina (y 18) con estanque, ting y cartel «◆ Colina alta».
- `docs/valdoria_faseE_ribera_dia.png` — Ribera con cartel «◆ Ribera», copas difuminadas y vecinos.
- `docs/valdoria_faseE_lluvia_mercado.png` — Mercado bajo la lluvia.

Capturas revisadas: puerta sur, Plaza de Alba, terraza, puente, mercado día/noche, oficios, colina, ribera y lluvia. Las vistas de puerta visitable en primera persona se descartaron porque la cámara en tercera persona quedaba dentro del bloque de enfrente; el aviso «Enter o clic: … (casa visitable)» está cubierto por `test_fase_e`.

## Parcial y notas

- Interiores y NPC de las 25 casas visitables: fuera de alcance de Fase E (se entregan puertas, ids y datos; el resto queda para fases posteriores).
- La transparencia difumina la malla fusionada de un bloque completo (suelo, muros y tejado) y la malla completa del árbol (tronco y copa), porque el generador fusiona por bloque y por especie; por eso los valores finales son suaves (0.22 y 0.35).
- La cámara en tercera persona (26,5 m) puede quedar dentro de edificios en calles estrechas; es el comportamiento previo del juego y no se cambió.
- El casco antiguo preservado (Puerta Sur, fuente, campanario, pinos) sigue viniendo de `world.json`; las 8 casas viejas del eje se desactivan por colisión y visibilidad.
- `test_npc` antiguo (Fase B) se omite cuando la ciudad nueva está activa; la cobertura de Fase E está en `test_fase_e`.
- Sin RPC nuevas, sin commit y sin push. Copia de scripts, manifiesto, logs, capturas y documentos en `backups/valdoria_rehecha_faseE_20261225/`.

## Propuesta: Fase F — cierre y verificación final

`tools/test_city.gd` de determinismo entre procesos, repetir `test_systems` y `test_net`, medir FPS por barrio día/noche y actualizar `DISENO_MAESTRO.md`/`HANDOFF.md`/`MECANICAS.md`. A la espera de aprobación.
