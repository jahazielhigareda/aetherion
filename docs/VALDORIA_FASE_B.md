# Valdoria rehecha — Fase B (entregada, pendiente de aprobación)

Fecha: 25/12/2026. Semilla fija: **20261225**. No toca `game/world.json` ni `game/data.json`; sin RPC; sin commit.

## Qué incluye

- **Configuración** (`game/city_config.json`): ciudad 300×300 m (x −150..150, z −286..14), 10 terrazas (0 a 18 m), canal de 8 m, 25 escaleras, 14 rampas, 5 puentes, 5 puertas, 22 calles, 3 plazas, 10 paletas, 5 estados, 16 detalles, 5 tipos × 10 variantes, 27 filas y 8 barrios.
- **Reparto** (250 lotes): puerta_sur 30, viejo 20, ribera 30, mercado 40, oficios 40, campanas 50, colina 20, murallas 20; 50 casas de cada tipo; las 50 combinaciones tipo × variante tienen casa; 0 conflictos de `[type, variant, palette, roof, state]` entre las 8 vecinas más cercanas; 8–11 detalles distintos por lote.
- **Generador determinista**: `tools/city_plan.gd`, `tools/city_geo.gd`, `tools/city_house_kit.gd`, `tools/city_house_types_a.gd`, `tools/city_house_types_b.gd`, `tools/city_terrain.gd`, `tools/city_terrain_geo.gd`, `tools/city_gen.gd`; lanzadores `tools/city_gen.sh` y `tools/city_gen.cmd`.
- **Relieve real** (`game/city/city.tscn`): suelos por terraza con huecos para escaleras y rampas y sin suelo sobre el casco preservado (x −14..14, z −25..14) ni sobre el canal (z −37..−29); 47 muros de contención con huecos; 26 tramos de muralla de 6 m con almenas y vanos en Puerta Sur, Norte, Este, Oeste y pasos de agua; 5 puentes (3 de piedra + 2 de madera) con dos tramos inclinados, barandillas, arcos y farolillos en el Puente Mayor; 171 sólidos; 68 árboles y 88 macetas en MultiMesh; 14 OmniLight3D; 100 bloques 10×10 de 32 m (última fila/columna 12 m).
- **Muestras** (`game/city/samples.tscn`): una casa de cada tipo (Tipo 1 patio, Tipo 2 aldea, Tipo 3 taller con soportal, Tipo 4 pabellón, Tipo 5 casa de esquina) con etiqueta y plataforma en dos alturas.
- **Manifiesto** (`game/city_meta.json`): lotes, variantes, terreno (floors, land_floors, slopes, puentes, muros, sólidos, árboles, macetas, luces, bloques), apariciones preservadas, escena y muestras; `manifest_sha256` sobre el JSON canónico sin ese campo y `source_sha256` = SHA-256 de `game/city_config.json`.

## Medidas

| Concepto | Valor |
|---|---|
| Nodos `city.tscn` | 816 (presupuesto ≤ 14.000) |
| Mallas externas de bloque | 100 (`game/city/meshes/b00..b99.res`) |
| Triángulos de relieve | 27.564 |
| MultiMesh (árboles + macetas) | 86 |
| Ocluidores | 100 |
| OmniLight3D | 14 (presupuesto ≤ 14) |
| StaticBody3D / formas | 100 / 311 |
| Suelos (`floors` / `land_floors`) | 299 / 250 |
| Sólidos | 171 |
| Disco `game/city/` | 3,5 MB (3,1 MB de mallas) |
| Manifiesto | 502 KB |

Variantes validadas al construir: 50/50 con triángulos > 0 y ≥ 8 detalles.

## Pruebas y determinismo

- `bash tools/test_city_gen.sh` → **PASS 93 / FAIL 0** (config, hashes, lotes, reparto, huellas fuera de casco/calles/escaleras/canal, anti-repetición, variantes, terrazas, huecos, muros, muralla, puentes, apariciones, `world.json` intacto y escenas).
- Dos ejecuciones seguidas del generador → `game/city_meta.json` idéntico:
  - SHA-256 del archivo: `e52ac9f0c1c398eec7711896927ef9697b7702edf0a50f7ed222298b9b1f4029`
  - `manifest_sha256`: `ee0e07639e7c9571271ebdaa7ea66cb86c61093f74261d486fc036c45cc0e584`
  - `source_sha256`: `95bff75298af7e93ae5f1e58c32167c1bd1167cdef6dd2e96aac7d195ba469cf`
- `game/world.json` sigue con SHA-256 `7cd4dc67f63ca393b3e63ec8da1b0525cc5ecaa29820d7524f8bd7802edba392`.
- Logs, manifiesto y capturas en `backups/valdoria_rehecha_faseB_20261225/`.

## Capturas (ventana real, 1280×720, RTX 3060)

- `docs/valdoria_faseB_tipos.png` — los 5 tipos de casa.
- `docs/valdoria_faseB_aerea.png` — vista aérea del relieve y los bloques.
- `docs/valdoria_faseB_puente_canal.png` — Puente Mayor, canal, ribera y muros.
- `docs/valdoria_faseB_escalinatas.png` — escalinatas laterales y terrazas.
- `docs/valdoria_faseB_colina.png` — colina alta, plaza y puerta norte.
- `docs/valdoria_faseB_mercado.png` — calle del Mercado y muro de contención.

## Parcial y notas

- `city.tscn` contiene solo el relieve y los elementos de calle; las 250 casas por barrio se construyen en las Fases C y D.
- Sin integración con `preview.gd`, `world.json` ni navegación (Fase E). Sin medir FPS en partida todavía.
- El salto Mercado–Ribera (3,6 m en 30 m) solo tiene escalinatas; las rampas de colina_3 quedan a 1:9.
- Los muros de las puertas tienen vano libre (sin cancelas).
- El generador se ejecuta en ventana real (sin `--headless`) porque el servidor de render vacío no guarda los buffers de MultiMesh; la prueba sí es headless.
- `tools/shot_city.gd` es la sonda de capturas (se copia a `game/_shot_city.gd` al usarla).

## Propuesta: Fase C — Barrio de las Campanas

Solo el Barrio de las Campanas (50 casas entre las terrazas 7,6 y 9,2 m) con detalle final y puerta de calidad de 6 criterios: sin tramos vacíos > 6 m, ≥ 3 alturas visibles desde la plaza, sin casas contiguas iguales, árbol cada 15–25 m y ≥ 3 macetas/jardineras/flores por casa, ≥ 8 detalles por casa y 1 prop de calle cada 3–4 m, y rendimiento dentro de presupuesto. Capturas: aérea, 3 calles, patio, cruce con escalera y día/noche/lluvia. A la espera de aprobación.
