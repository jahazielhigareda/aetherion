# Proyecto: Aldea Alba (base para un MMORPG HD-2D)

## Estado actual

Fase completada: **mapa ampliado con zona de campo**, **héroe pixel-art con 8 direcciones** y **multijugador mínimo** (anfitrión/cliente por red local o IP).
Ahora incluye muerte de jugador y monstruos, loot manual temporal, economía Aureus, multijugador autoritativo, efectos de sonido y animaciones propias de ataque y golpe en criaturas. Las Fases 1 y 2 del documento maestro están aplicadas. Todavía no hay cuentas, guardado, chat, tiendas NPC ni misiones.

## Última sesión (retomar aquí)

- Hecho (22/12/2026): **Fase 2 — Experiencia de combate y botín** (documento maestro, sección 25) y **sección 28 “Estado de implementación”**.
  - Sonido nuevo: `game/sfx.gd` (pool de 10 `AudioStreamPlayer`, `play(nombre, volume_db, pitch_var, min_gap)`, `has`, `stream`, `muted`); 13 WAV sintetizados en `game/assets/sfx/` con `tools/make_sounds.py`. `preview.gd` crea `sfx`, lo enlaza a `life.sfx` y reproduce: ataque del jugador, impacto, criatura herida/muerta, jugador herido/muerto, reaparición, abrir botín, recoger, Aureus, TOMAR TODO y error; las criaturas atacan con sonido en `life.gd` (anfitrión y clientes).
  - Animaciones de criaturas: `tools/combat_frames.py` añade las columnas 14–17 (`attack`, 4 fotogramas, 12 fps, sin bucle) y 18–19 (`hurt`, 2 fotogramas, 9 fps, sin bucle) a las 4 hojas, que pasan a 640×256; `tools/make_monsters.py` las aplica al regenerar (`add_combat_columns`). `life.gd`: `ANIM_COLUMNS` con attack/hurt, `_play_creature_anim` deja en el último fotograma las animaciones sin bucle (death/attack/hurt), `ATTACK` reproduce `attack` y `HURT` reproduce `hurt` con destello; los clientes replican ambas animaciones.
  - Cadáveres: desvanecimiento en los últimos `CORPSE_FADE` = 1.2 s (`transparency` en sprite y etiqueta), nube de polvo `assets/fx/poof.png` (`tools/make_poof.py`) al pasar a `DEAD` mediante la señal `life.creature_dust(pos, height)`; snapshot de criaturas con 11 campos (índice 9 `state_t`, índice 10 `transparency`); el cliente aplica el desvanecimiento y el polvo; la reaparición limpia la transparencia.
  - Botín: `game/loot_window.gd` muestra “Valor de venta: N Aureus” (`loot_value`), hover más marcado, tooltip con “(venta N)” y TOMAR TODO con contador “(N)” de entradas que caben o “MOCHILA LLENA” (`takeable_count`). `preview.gd`: resumen de TOMAR TODO corregido (`_notify_take_all_result`; el Aureus ya no se cuenta como objeto y se conserva “Inventario lleno”).
  - Documentación: `docs/DISENO_MAESTRO.md` (estado de la Fase 2 y nueva sección 28 “Estado de implementación”: implementado / parcial / no implementado), `README.md` (sección “Estado”), `docs/MECANICAS.md` (secciones 1, 7, 8, 13–18), este archivo.
  - Verificado: `tools/test_systems.gd` 88/88 PASS; `tools/test_net.gd` anfitrión 30/30 + cliente 59/59 PASS; prueba ad-hoc (borrada tras ejecutar) 34/34 PASS: 13 sonidos cargados y su reproducción, `attack_0`/`hurt_0` en las hojas, `attack_N` durante `ATTACK` y embestida a cero, `hurt_N` + destello en `HURT`, nube de polvo al caer, desvanecimiento del cadáver y de la etiqueta, reseteo en la reaparición, snapshot de 11 campos, `loot_value`/`takeable_count`, TOMAR TODO con mochila llena (solo Aureus + aviso “Inventario lleno”) y animaciones/desvanecimiento replicados en un cliente de criaturas.
  - No verificado en vivo: no se revisó la ventana del juego tras la Fase 2 (sonido audible, animaciones nuevas en pantalla, ventana de botín); el build de GitHub Actions sigue sin ejecutarse en GitHub.
- Hecho (22/12/2026): **build automático en GitHub Actions**. `.github/workflows/build.yml` compila Windows y Linux con Godot 4.8 (push a `main`, pull requests y ejecución manual) y sube los artefactos `AETHERION-windows` y `AETHERION-linux`; `game/export_presets.cfg` define los presets "Windows Desktop" y "Linux" (x86_64, ejecutable + `.pck`, sin rcedit); `.gitignore` ignora `build/`. Verificado en local: Godot reconoce ambos presets y solo falta la plantilla de exportación (no instalada en esta máquina). El workflow todavía no se ha ejecutado en GitHub.
- Hecho (22/12/2026): **Fase 1 — Consolidación técnica** (documento maestro, sección 25).
  - `game/preview.gd`: `respawn_hp_for()` aplica `player_respawn_hp_ratio` (0.05–1.0, por defecto 1.0) en la reaparición local y en la de clientes en red (antes siempre 100 %); `s2c_respawn` usa `hp_restore`; el fundido en `DEAD` entra suavemente en 0.25 s; los jugadores remotos se ocultan durante `RESPAWNING` y reaparecen en `ALIVE`; el anfitrión lleva a los clientes por `DYING → DEAD → RESPAWNING → ALIVE` (antes saltaba de `DEAD` a `ALIVE`); `c2s_state` sanea nombre (máx. 16 caracteres), animación (solo `idle/walk/run`) y dirección, y retransmite los valores saneados.
  - `game/life.gd`: animación `run` (columnas 6–9) al perseguir (antes solo `idle`/`walk`/`death`); constantes `ATTACK_TIME` 0.35 s y `HURT_TIME` 0.22 s; la embestida de `ATTACK` se calcula con `state_t` y vuelve exactamente a cero al terminar (antes quedaba un resto de desplazamiento); el golpe no letal reinicia el reposo y aplica el destello rojo al instante; el snapshot de criaturas incluye `state_t` (índice 9) y los clientes replican la embestida en `ATTACK` y el destello en `HURT`.
  - Documentación: `docs/MECANICAS.md` (secciones 6, 7, 11, 12, 14 y 15) y `docs/DISENO_MAESTRO.md` (vida al reaparecer configurable; estado de la Fase 1).
  - Verificado: `tools/test_systems.gd` 88/88 PASS; `tools/test_net.gd` anfitrión 30/30 + cliente 59/59 PASS; prueba ad-hoc (borrada tras ejecutar) con `player_respawn_hp_ratio = 0.5` → reaparece con 50/100 PV, `run_2` al perseguir, embestida a cero al salir de `ATTACK`, destello rojo en `HURT` y los mismos efectos en el cliente de criaturas.
  - No verificado en vivo: no se abrió la ventana del juego (sin revisión visual). Las animaciones propias de ataque y golpe de criaturas siguen sin existir en las hojas (se usan embestida y destello); arte nuevo y sonidos pertenecen a la Fase 2.
- Hecho (22/12/2026): **nombres narrativos y documento maestro**. `game/project.godot` usa `config/name="AETHERION"` como nombre visible; `game/data.json` muestra **Grendar** (clave interna `orco`) y **Brokhar** (clave interna `trol`); las claves y los recursos no cambiaron. `docs/DISENO_MAESTRO.md` guarda el documento maestro v1.0 y `README.md` lo enlaza. Prueba: `tools/test_systems.gd` 88/88 PASS (solo cambiaron datos y nombre).
- Hecho y verificado: **muerte de jugador y monstruos, loot manual temporal, economía Aureus y multijugador autoritativo**.
  - Configuración en `game/data.json` + `game/game_data.gd`: tiempos (muerte 0,75 s + 2,5 s + transición 0,7 s, protección 6 s, respawn en Puerta Sur), animación de muerte de monstruo 0,55 s, loot (120 s, aviso 20 s, propiedad 30 s, alcance 3,2 m, botín compartido con participantes), precios y criaturas (lobo, goblin, orco, trol y jefe "Rey Trol Korrath" con rank boss, 90 s de respawn, 220 PV y botín propio; 2 spawns de lobo/goblin y 1 de orco/trol/jefe; rutas verificadas libres).
  - `game/combat.gd`: inventario por pilas (`[{id,qty}]`, 35 espacios, `bag_entries`, `receive_item`, `remove_item`, `stack_count`), monedero Aureus separado (`aureus`, `aureus_earned`, `aureus_spent`, `add_aureus`, `spend_aureus`, `set_wallet`, señal `wallet_changed`), compra/venta preparadas y validadas (`price_of`, `sell_price`, `buy_item`, `sell_item`), estados `ALIVE/DYING/DEAD/RESPAWNING` (`begin_death`, `take_damage` ignora daño si no está ALIVE o está protegido, `start_protection`, `set_state`, `state_code`, señal `state_changed`), `message_color`. 30 objetos (25 de equipo + 5 materiales/tesoro apilables: piel_lobo, colmillo, hierba_silvestre, hueso, reliquia_alba).
  - `game/loot_window.gd` (nuevo): ventana BOTÍN con retrato/nombre del monstruo, caducidad con alerta, prioridad de propiedad, 15 slots con iconos/cantidades, tooltip, clic para recoger, arrastrar a la mochila 7x5, TOMAR TODO, Cerrar y monedero Aureus.
  - `game/life.gd`: criaturas con estados IDLE/WALK/ATTACK/HURT/DYING/DEAD, animación de muerte real (columnas 10-13), cadáver configurable, respawn con tiempo/posición original/máximo de vivos/sin duplicados, snapshots para clientes; botín temporal (`_create_loot`, `loot_bags`, `can_take`, `bag_take`, `bag_put`, `remove_bag_if_empty`, `loot_snapshot`, `apply_loot_snapshot`, `apply_bag_removed`), señales `loot_created`, `loot_changed`, `loot_removed`, `loot_expired`, `creature_attacked_peer`.
  - `game/preview.gd`: muerte del jugador con animación de 8 direcciones y fundido, bloqueo de movimiento/ataque, reaparición y protección; X o clic en cadáver/bolsa abre el botín; la IA recibe `player_targets`; red ENet autoritativa (el anfitrión valida ataque `c2s_attack`, daño/muerte/respawn con `s2c_player_state`/`s2c_respawn`, criaturas `s2c_creatures` 10 Hz, botín `s2c_loot_sync`/`s2c_loot_removed`, reservas `s2c_loot_grant`/`c2s_loot_result` con rollback y `s2c_loot_denied`, monedero por `s2c_wallet`).
  - `game/hud.gd`: estado/protección y Aureus en la tarjeta, color de mensajes, controles en 3 líneas. `game/char_window.gd`: Aureus y mochila con pilas y contadores, precios y descripciones de materiales.
  - Arte: `tools/death_frames.py` añade 4 columnas de muerte a todas las hojas de 32 px (448x256) y montura (672x384); `tools/make_monsters.py` añade goblin, lobo y jefe; `tools/make_ui.py` añade `icon_aureus`, `icon_piel_lobo`, `icon_colmillo`, `icon_hierba_silvestre`, `icon_hueso`, `icon_reliquia_alba`, `icon_loot` provisional y `assets/fx/loot_bag.png`.
  - Pruebas: `tools/test_systems.gd` (88/88 PASS) y `tools/test_net.gd` (anfitrión 30/30 + cliente 59/59 PASS). Capturas: `docs/shot_loot.png`, `docs/shot_char_window.png`, `docs/shot_death.png`, `docs/shot_world_loot.png`, `docs/creatures_preview.png`. Limitaciones: sin animaciones propias de ataque/golpe en criaturas (se usan reposo + embestida/destello); retrato del monstruo = primer fotograma de su hoja; sin tiendas NPC, comercio entre jugadores ni misiones implementados (solo preparados en `combat.gd`); no hay anticheat de posición del cliente. No verificado en vivo con ratón real ni en dos PCs distintas (sí en 2 procesos locales).
- Hecho y verificado con capturas: **interfaz de equipo tipo muñeco

- Hecho y verificado con capturas: **interfaz de equipo tipo muñeco (Tibia/Ragnarok/Elden Ring)**, **objetos nuevos** (cascos, botas, escudos, anillos), **efecto de impacto al atacar** y **arreglo de la pierna derecha en monturas**.
  - `game/char_window.gd`: ventana de personaje (`E` Equipo, `O` Aspecto, `E`/`Esc` cierran). Equipo: muñeco del personaje en el centro de un panel con 8 ranuras cuadradas de 48 px alrededor (columna izquierda: Cabeza 1, Armadura 3, Mano derecha 4, Anillo 1 6; columna derecha: Amuleto 2, Mano izquierda 5, Botas 8, Anillo 2 7; nombre debajo de cada ranura y teclas 1-8 para cambiar la ranura) y flechas de dirección bajo el muñeco. A la derecha: franja de estadísticas (ataque, defensa, PV), mochila 7x5 y recuadro de detalle del objeto (icono, nombre, tipo, si está equipado o en la mochila y bonus en varias líneas; tooltip flotante al arrastrar). Clic equipa en su ranura (los anillos van a la primera libre) o desequipa, arrastrar y soltar entre mochila y ranuras (soltar fuera desequipa). Aspecto: preview grande + filas con flechas.
  - `game/combat.gd`: `SLOTS` (8), `SLOT_NAMES`, `SLOT_ACCEPTS` (arma→mano_derecha, escudo→mano_izquierda, anillo→anillo_1/anillo_2), `equip`, `unequip`, `can_equip`, `equipped_slot`, `default_slot`, `slot_options`, `bag_items`, `recalc()` suma las 8 ranuras (ataque, defensa, PV y cd/alcance del arma en mano derecha).
  - Objetos nuevos (25 en total): cabezas casco_cuero (+2 def), yelmo_hierro (+5), yelmo_alba (+3 def, +10 PV); escudos escudo_madera (+3), escudo_acero (+5), escudo_torre (+8); botas botas_viaje (+0, inicial), botas_cuero (+2), grebas_placas (+4); anillos anillo_fuerza (+3 ataque), anillo_vida (+15 PV), anillo_acero (+3 def). Armas (7): daga, espada_hierro, lanza, espada_acero, baston_arcano, mazo, hacha_guerra. Armaduras (3) y amuletos (3) como antes. Botín: orco añade casco_cuero, botas_cuero, escudo_madera, anillo_fuerza; trol añade yelmo_hierro, yelmo_alba, grebas_placas, escudo_acero, escudo_torre, anillo_vida, anillo_acero (además de armas, armadura y amuletos).
  - Arte (`tools/make_equipment.py`): cascos, botas y escudos a pie (32 px) y montado (48 px): `equip_<id>` / `ride<id>` para casco_cuero, yelmo_hierro, yelmo_alba, botas_cuero, grebas_placas, escudo_madera, escudo_acero, escudo_torre (54 hojas). Iconos nuevos en `tools/make_ui.py` (`make_gear_icons`: icon_casco_*, icon_botas_*, icon_grebas_placas, icon_escudo_*, icon_anillo_*, icon_ring) y `make_fx` → `game/assets/fx/hit.png` (4 fotogramas de destello de 32 px).
  - `game/preview.gd`: `equip_ids`, `build_visual` y `preview_layers` con las 8 ranuras (capas a pie: cuerpo 0, ropa 1, armadura 2, botas 3, pelo 4, máscara 5, escudo 6, casco 7, amuleto 8, arma/barrido 9; montado: montura 0, jinete 1, armadura 2, botas 3, cabeza de montura 4, pelo 5, máscara 6, escudo 7, casco 8, amuleto 9, arma/barrido 10). Ataque: `spawn_hit_fx` crea un `AnimatedSprite3D` billboard con `assets/fx/hit.png` sobre la criatura (1.35x si muere) y sacudida leve de cámara (`cam_shake`), además del barrido y la embestida. `hud.gd` ya no muestra el equipo debajo de la vida: la tarjeta de estado solo tiene título, barra de PV, ataque y defensa (140 px de alto).
  - Monturas: `rider_legs()` en `tools/make_mounts.py` dibuja las dos piernas simétricas en vistas frontal y trasera de todas las monturas (la pierna derecha no se dibujaba porque el rectángulo espejado salía invertido). El escudo montado se dibuja en x0..10 para no tapar la pierna.
  - `tools/shot.gd`: `SHOT_GIVE=all`, `SHOT_EQUIP="ranura=id,..."`, `SHOT_OUTFIT/CLOTHES/HAIR/HAIR_COLOR/MASK/MOUNT`, `SHOT_FX=1`, además de `SHOT_PANEL`, `SHOT_AT`, `SHOT_FACE`, `SHOT_STEPS`, `SHOT_ANIM`.
  - Verificado: `--check-only` sin errores; script headless probó clic para equipar, arrastrar a anillo_2, clic de anillo a anillo_1, arrastre a cabeza, clic y arrastre fuera para desequipar, recálculo con 8 objetos (ataque 43, defensa 27, 125 PV, cd 0.72, alcance 2.2), 10 capas en el preview, efecto de impacto creado y teclas 1-8. Capturas reales: `docs/shot_win_equipo.png`, `docs/shot_win_aspecto.png`, `docs/shot_gear.png`, `docs/shot_gear_ride.png`, `docs/shot_swing.png`, `docs/equipment_preview.png`, `docs/ui_preview.png`.
  - No verificado en vivo: ratón real arrastrando con el cursor, teclas E/O/Esc/1-8 en partida real, ataque montado y en las 8 direcciones, ni el trol con los objetos nuevos.

- Hecho y verificado con capturas: **HUD temático con bordes detallados** y **equipo visible en el personaje**.
  - `game/hud.gd` (nuevo, Control en CanvasLayer): marcos de pixel-art 9-slice (`assets/ui/frame.png`, `ribbon.png`, `bar_bg.png`, `bar_fill.png`) generados por `tools/make_ui.py` (marcos con esquinas ornamentadas con gema y volutas, remaches en los bordes, cinta de título, barra de PV). Tarjeta de estado arriba a la izquierda (título, barra de PV con corazón, ataque/defensa), panel de ambiente arriba a la derecha (lugar, tiempo/clima/red, aspecto y depuración), aviso emergente abajo al centro, ayuda de teclas abajo a la izquierda y panel de equipo (E) con cinta, teclas 1/2/3, icono y bonus de cada objeto y opciones resaltadas. `H` oculta todo el HUD. `shot.gd`: `SHOT_PANEL=1` abre el panel; `SHOT_CYCLE` ahora reconstruye el aspecto.
  - `tools/make_equipment.py` (nuevo): hojas de equipo visibles: `equip_<objeto>.png` (32 px a pie) y `ride<objeto>.png` (48 px jinete montado) para `armadura_cuero`, `coraza_placas`, `amuleto_fuerza`, `amuleto_bosque`, `talisman_hierro`, `espada_hierro`, `espada_acero`, `hacha_guerra`; `docs/equipment_preview.png`. En `preview.gd`: `equip_ids()` y capas nuevas en `build_visual` (armadura sobre el torso, amuleto al cuello, arma en la mano; también montado). Al cambiar de objeto con el panel abierto se llama a `rebuild_look()`.
  - Iconos de objeto en `assets/ui/icon_<id>.png` + `icon_none.png` (también en `tools/make_ui.py`). `docs/ui_preview.png`, `docs/shot_hud.png`, `docs/shot_gear.png`, `docs/shot_gear_side.png`, `docs/shot_gear_ride.png`, `docs/shot_equipo.png`.
  - No verificado en vivo: pulsar teclas reales (E, 1-3, H), animación de andar/correr con equipo en todas las direcciones, aspecto en red con equipo (el equipo es local).

- Hecho y verificado con capturas: **combate y equipamiento**. `game/combat.gd` (objetos, ranuras arma/armadura/amuleto, PV/ataque/defensa, regeneración, daño), `life.gd` (criaturas con PV, agresión/caza/ataque, muerte, reaparición a los 14 s, botín, números flotantes) y `preview.gd` (ataque, HUD con estado, panel de equipo, muerte y vuelta al inicio). Ver `docs/shot_combate.png` y `docs/shot_equipo.png`.
- No verificado: pulsar las teclas en vivo (Espacio/J, E, 1-3 en el panel), el ataque del Trol y la muerte del jugador en partida real; el combate es local (no se sincroniza por red).
- El juego quedó reiniciado con esta versión (proceso Godot en segundo plano).

- Hecho y verificado con capturas: sistema de aspecto (ropa, peinado, color de pelo, máscara, conjunto) y **monturas rehechas** (caballo nuevo de 48 px; jinete en capas `ride_*` + `ridehair_*` + `ridemask_*` + `mounthead_*`). Al montar se conserva la máscara y el jinete lleva el color/detalles del conjunto, sin el cuerpo entero encima.
- Archivos clave: `game/preview.gd` (`build_visual`, `mount_key`, teclas C/V/Q/M/O/G), `tools/make_mounts.py`, `tools/make_wardrobe.py`, `game/assets/wardrobe/`, `docs/wardrobe_mounts.png`, `docs/shot_montura.png`, `docs/shot_montura_outfit.png`.
- No verificado: pulsar las teclas en vivo, sincronización del aspecto entre anfitrión y cliente (reiniciar ambos procesos tras cambiar hojas), animaciones de andar/correr montado.
- Pendiente inmediato si el usuario pide más: ajustar arte de montura/jinete (editar `tools/make_mounts.py` y regenerar), y después la lista de "Pendiente" de abajo (red, cuentas, combate...).

## Qué hay

- `game/` — proyecto de Godot 4.8 (Forward+). Escena principal `preview.tscn`.
  - `world.json`, `routes.json` — datos del mapa (fuente escrita a mano, validada). Si se regenera el mapa, se sobrescribe `preview.gd`: conservar una copia antes.
  - `blockout.glb`, `walk-data.json`, `index.html` — salida del generador de la skill.
  - `assets/hero_sheet.png` — hoja de sprites 320x256 (celdas de 32x32). Columnas: 0-1 reposo, 2-5 caminar, 6-9 correr. Filas: S, SE, E, NE, N, NW, W, SW.
  - `preview.gd` — movimiento, cámara, luces, héroe (`AnimatedSprite3D`, filtro nearest, billboard Y fijo, sombra de contacto), HUD en español y red (ENet, puerto 7777, estado 10 veces por segundo). Los clientes envían su posición al anfitrión y el anfitrión la reparte al resto.
  - `hd2d_light.gd` — 7 ajustes de luz y profundidad de campo de la skill.
  - `life.gd` — vida del mundo: decoración (flores, hierba, arbustos, setas, barriles, cajas, bancos, gavillas, vallas, espantapájaros, faroles, cultivos), criaturas (Grendar y Brokhar, claves internas `orco` y `trol`, que patrullan los Campos del Sur) y sistema de tiempo y clima (día/noche, sol/luna, soleado/nublado/neblina/lluvia/tormenta con relámpagos/nieve, luciérnagas de noche). En red, el anfitrión manda la hora, el día, el clima y la velocidad del tiempo a los clientes (`s2c_world`); un cliente que pulsa T o L envía una petición al anfitrión (`c2s_world_ctl`).
  - `assets/orc_sheet.png`, `assets/troll_sheet.png` — hojas 320x256 con el mismo formato que el héroe (10 columnas x 8 direcciones).
  - `hud.gd` — HUD temático (marcos 9-slice de `assets/ui/` con bordes ornamentados, barra de PV, iconos, panel de equipo). `assets/ui/*.png` los genera `tools/make_ui.py`.
  - `assets/tex/*.png` — texturas pixel-art 64x64 (cobble, dirt, grass, plaster, roof, slate, wood, bark, needles, rock, stone) generadas por `tools/make_textures.py`.
  - `assets/villager_{blue,red,purple,cream,gray}.png` — aldeanos (héroe con la paleta de ropa y pelo cambiada), generados por `tools/make_villagers.py`.
  - `town.gd` — mejoras visuales: aplica texturas y colores al mapa (`material_override` por nombre de nodo), detalle de casas (puertas, ventanas con brillo nocturno, carteles con Label3D, toldos de rayas, chimeneas con humo, estandartes, jardineras, macetas), puestos de mercado, carro, ropa tendida, guirnaldas de farolillos, estanque con agua animada y colisión, aldeanos (8, patrullan y descansan de noche), gallinas, mariposas, pájaros, polen y hojas.
  - `shaders/pond.gdshader` — agua pixel-art del estanque: bandas de profundidad, olas, destellos, espuma en la orilla; se oscurece de noche y con nubes.
  - `preview.gd` — integra `town.gd`, bloquea el paso por el estanque en `walk()` y reduce el desenfoque (`rig.blur = .06`).
- `.claude/skills/hd2d-world-builder/` — skill instalada para agentes.
- `tools/Godot_v4.8-stable_win64.exe` (y consola) — Godot portable.
  - `tools/make_hero.py` — genera `game/assets/hero_sheet.png` y `docs/hero_sheet_x4.png`.
  - `tools/make_monsters.py` — genera las hojas del orco y el trol y `docs/monsters_x4.png`.
  - `tools/make_textures.py` — genera las texturas del mapa en `game/assets/tex/`.
  - `tools/make_villagers.py` — genera las 5 hojas de aldeanos.
  - `tools/make_wardrobe.py` — genera ropa, peinados, máscaras y conjuntos en `game/assets/wardrobe/` y `docs/wardrobe_preview.png` (conserva funciones antiguas de montura sin usar).
  - `tools/make_equipment.py` — genera `equip_<objeto>.png` (32 px) y `ride<objeto>.png` (48 px) con el equipo visible (armaduras, amuletos, armas) y `docs/equipment_preview.png`.
  - `tools/make_ui.py` — genera marcos, cinta, barras e iconos del HUD en `game/assets/ui/` y `docs/ui_preview.png`.
  - `tools/make_mounts.py` — genera montura, jinete, pelo y máscara del jinete (celdas de 48 px) y `docs/wardrobe_mounts.png`. Importar después con `--headless --import --path game`.
  - `tools/walktest.gd` — prueba de caminata en runtime (pueblo y campo).
  - `tools/nettest.gd` — prueba de red con dos procesos (`TEST_ROLE=host|client`).
  - `tools/shot.gd` — captura de pantalla opcional.
- `docs/` — `hero_sheet_x4.png` y `monsters_x4.png` (hojas ampliadas), `shot_hero.png`, `shot_over.png`, `shot_net_client.png`, `shot_net_host.png`, `shot_day.png` (plaza de día), `shot_orc.png`, `shot_troll.png`, `shot_troll_night.png`, `shot_rain.png`, `shot_neblina.png`, `shot_nieve.png`, `shot_tormenta.png`, `shot_plaza_fill.png` (plaza con fuente de agua, puestos, carro, guirnaldas, árboles en maceta) y `shot_pond.png` (estanque y campos), `shot_terraza.png` (terraza norte), `shot_lluvia_fx.png` (lluvia con charcos y ondas de gotas), `shot_nieve_fx.png` (nieve acumulada en pinos, rocas y suelo).

Aspecto del personaje (`preview.gd`, `tools/make_wardrobe.py`, `assets/wardrobe/*.png`): sistema de capas y conjuntos.
- Teclas: `C` ropa (6 colores: verde, azul, rojo, cuero, paladín, negro), `V` peinado (corto, largo, mono, cresta, calvo), `Q` color de pelo (castaño, negro, rubio, blanco), `M` máscara (ninguna, antifaz, calavera, gato, banda), `O` conjunto (aventurero, guerrero, orco, mago), `G` montura (ninguna, caballo, caballo blanco, caballo negro, lobo, jabalí, vaca).
- Montura (`preview.gd`, `tools/make_mounts.py`, `assets/wardrobe/*.png`): al montar se apilan capas de 48 px: `mount_<montura>_<clave>` (caballo + montura), `ride_<clave>` (jinete sentado), `mounthead_<montura>` (cabeza del caballo en primer plano en la vista frontal), `ridehair_<peinado>_<color>` (solo aventurero) y `ridemask_<máscara>`. La clave es la ropa actual o el conjunto (guerrero, orco, mago): el jinete adopta el color/detalles del conjunto en vez de mostrar el cuerpo entero encima de la montura, y conserva pelo y máscara. Monturas: caballo, caballo blanco, caballo negro, lobo, jabalí y vaca (la vaca es montura, no conjunto; 5.2/8.2). La montura acelera (6.4/10.0).
- Rutas de generación: `python tools/make_wardrobe.py` (ropa, peinados, máscaras, conjuntos) y `python tools/make_mounts.py` (monturas, incluida la vaca, jinetes, pelo y máscara del jinete, `docs/wardrobe_mounts.png`). Capturas de la vaca montura: `docs/shot_vaca_front.png`, `docs/shot_vaca_side.png`, `docs/shot_vaca_back.png`, `docs/shot_vaca_guerrero.png` y `docs/shot_win_aspecto.png`.
- El aspecto viaja en la red como código `outfit|clothes|hair|hair_color|mask|mount` en `c2s_state` / `s2c_state` (último parámetro `code`); `upsert_remote` reconstruye las capas del jugador remoto cuando cambia. Los dos procesos deben tener la misma versión.
- `SHOT_LOOKS="outfit=guerrero,clothes=azul,mount=caballo"` en `shot.gd` fija el aspecto para capturas.
- El aldeano rojo ya no inicia su ruta en el punto de aparición (0,10); empieza en (2.6,12.2).

Combate y equipamiento (`combat.gd`, `life.gd`, `preview.gd`):
- Teclas: `Espacio` o `J` ataca; `E` abre/cierra la ventana de equipo y `O` la de aspecto (con la ventana abierta, `1`-`8` cambian cada ranura; `Esc` cierra).
- 8 ranuras: cabeza, amuleto, armadura, mano derecha (arma), mano izquierda (escudo), anillo 1, anillo 2, botas. 25 objetos: 7 armas (daga, espada de hierro, lanza, espada de acero, bastón arcano, mazo, hacha de guerra), 3 armaduras (ropa de viaje +0, armadura de cuero +4, coraza de placas +12), 3 amuletos (fuerza +6 ataque, bosque +25 PV, talismán de hierro +5 def), 3 cascos (cuero +2 def, hierro +5, alba +3 def y +10 PV), 3 escudos (madera +3, acero +5, torre +8), 3 anillos (fuerza +3 ataque, vida +15 PV, acero +3 def) y 3 botas (viaje +0, cuero +2, grebas +4). Base: 100 PV, ataque 10, defensa 0.
- Al empezar llevas Espada de hierro, Ropa de viaje y Botas de viaje. El orco suelta espada_acero, amuleto_fuerza, armadura_cuero, daga, casco_cuero, botas_cuero, escudo_madera y anillo_fuerza; el trol suelta hacha_guerra, coraza_placas, amuleto_bosque, talisman_hierro, lanza, mazo, baston_arcano, yelmo_hierro, yelmo_alba, grebas_placas, escudo_acero, escudo_torre, anillo_vida y anillo_acero.
- El daño usa el alcance y el ataque del arma en mano derecha: el golpe tiene barrido de 4 fotogramas, embestida, destello de impacto sobre la criatura y sacudida leve de cámara.
- Las criaturas te atacan si te acercas a menos de 5,5 m (persiguen y golpean cada 1,5 s al estar a menos de 1,35 m); su etiqueta muestra PV y "ATACA". Daño recibido = ataque enemigo − defensa (mínimo 1), con 0,45 s de gracia; regeneras 3 PV/s tras 4 s sin recibir daño. Si tus PV llegan a 0 vuelves al punto de inicio con vida llena.
- El HUD muestra PV/ataque/defensa, el equipo puesto y el último mensaje (golpe, derrota, botín, daño recibido). El combate es local: las criaturas y el equipo no se sincronizan por red.
- Capturas con `tools/shot.gd`: `SHOT_ATTACK=<n>` ataca n veces, `SHOT_CYCLE="arma,amuleto"` cambia ranuras, `SHOT_PANEL=1` abre el panel; `SHOT_AT="9.5,32.5"` te deja junto al orco.

Clima sobre el mundo (`town.gd`, `shaders/puddle.gdshader`, `shaders/pond.gdshader`): con lluvia o tormenta el suelo se oscurece y brilla, aparecen charcos (`puddle.gdshader`) con ondas en los puntos donde caen las gotas, salpicaduras (partículas) y el agua del estanque se agita; con nieve se acumula nieve poco a poco (`snow_cover`) en tejados, copas de pinos, pinos decorativos, rocas, bancos, gavillas, parterres y suelo, aparece un muñeco de nieve y el estanque se hiela; con neblina salen bancos de niebla baja que se mueven. El suelo usa `shaders/ground.gdshader`: mezcla la textura normal con su versión nevada (`assets/tex/*_snow.png`, generadas por `make_textures.py`) según `snow` (aparece en manchas y luego cubre) y lo oscurece/brilla según `wet`. Todos los efectos suben y bajan progresivamente (lluvia ~5 s, suelo mojado ~15 s en secar, charcos ~20 s, nieve ~17 s en cubrir y ~20 s en derretir; las cantidades de clima en `life.gd` usan `settle` con `0.32`). `SHOT_WEATHER` en las capturas pone el estado ya acumulado.

Relleno y colisiones: `town.gd` añade fuente decorada, parterres, tablón de avisos, postes y carteles, suelo de hierba a los lados del Camino Sur con vallas, caminos de tierra en los Campos del Sur, molino con aspas giratorias, huerto, fuego de campamento, gavillas, ovejas, prados de flores, rocas y pinos decorativos. `town.blocked()` bloquea el estanque, los props nuevos y los de `life.gd` (barriles, cajas, bancos, gavillas, espantapájaros, faroles) con hitboxes ajustadas al tamaño visual (el jugador no los atraviesa pero puede pasar rozando); todos los puntos de aparición se comprobaron libres. Las alturas de pared se calculan con `ROOF_H` (en `world.json`, `top` incluye el tejado): carteles encima del toldo, chimeneas en la cumbre del tejado y sin estandartes flotantes. `shot.gd` acepta `SHOT_YAW` para mirar desde otros lados.

## El mapa: Aldea Alba

- **Pueblo**: puerta sur, plaza con fuente, tienda, posada, herrería, taberna, mercado, casa del panadero, escalera norte y terraza con campanario y dos casas.
- **Camino Sur**: calle de 8 m entre muros que sale por la puerta sur (x -4..4, z 14..26).
- **Campos del Sur**: pradera de 60x44 m (x -30..30, z 26..70) con molino, torre vigía, rocas y 19 pinos.
- 10 puntos de aparición, 24 faroles, 7 rutas de prueba (4 bloqueos esperados).

## Verificación hecha

```sh
node .claude/skills/hd2d-world-builder/scripts/check-world.mjs game/world.json
# spots 10, routes 7, passedSegments 40, blockedAsExpected 3, samples 4019 -> OK
tools/Godot_v4.8-stable_win64_console.exe --headless --path game --script "C:/git/2dGame/tools/walktest.gd"
# village end (0, 1.8, -17.5) y field end (-14.5, 0, 46.5) -> WALK PASS
# Red (dos procesos, un anfitrión y un cliente):
# host: ve al cliente moverse de (0,22) a (-3,22) -> NETTEST host PASS
# client: ve al anfitrión aparecer y moverse de (0,22) a (0,10) -> NETTEST client PASS
```

Capturas reales en Godot (Vulkan): héroe en el juego (`docs/shot_hero.png`) y cliente viendo al anfitrión (`docs/shot_net_client.png`). No se probó el teclado real, ni correr con Shift, ni el resto de direcciones en pantalla, ni el archivo `index.html`.

## Cómo jugar

Doble clic en `tools/Godot_v4.8-stable_win64.exe`, importar `game/project.godot` y pulsar F5 (un jugador).
Teclas: WASD/flechas mover, Shift correr, botón derecho + arrastrar girar cámara, T velocidad del tiempo (normal / rápido / muy rápido), L clima (auto / soleado / nublado / lluvia), N siguiente sitio, R inicio, B vista general, F enfoque, H ocultar HUD, 1–7 ajustes de luz.
El tiempo avanza solo: un día dura 1 hora real a velocidad normal (rápido = 8x, muy rápido = 40x). El clima cambia solo cada 8–20 min en modo auto. El tiempo y el clima los decide el anfitrión y se sincronizan con los clientes. Las criaturas no se sincronizan por red y no hay combate: son ambientación.

**Multijugador** (desde terminal, una instancia por jugador):
```sh
# Anfitrión (abre el puerto 7777):
tools/Godot_v4.8-stable_win64_console.exe --path game -- --host --name Ana
# Cliente en la misma PC:
tools/Godot_v4.8-stable_win64_console.exe --path game -- --join 127.0.0.1 --name Beto
# Cliente en otra PC: usar la IP del anfitrión en --join (y abrir el puerto 7777 en el cortafuegos)
```
El HUD muestra el estado de la red. Cada jugador ve al otro con su héroe y su nombre. El último cliente en conectarse es quien ve aparecer a los que ya estaban.

## Pendiente (en orden para el MMORPG abierto)

1. Interpolación/validación en servidor: hoy el cliente decide su posición (sin anticheat); servidor dedicado sin ventana.
2. Cuentas, guardado de personaje, chat.
3. Modelos detallados y texturas del entorno (casas, campanario, molino, puente); vegetación y faroles en pixel art.
4. Combate, inventario, misiones, base de datos.

## Bloqueos / notas

- Regenerar el mapa con la skill sobrescribe `preview.gd`; guardar copia antes de regenerar.
- La skill no cubre interiores. La hoja de sprites es procedural (32x32); se puede sustituir por arte propio manteniendo el diseño de 10 columnas x 8 filas.
