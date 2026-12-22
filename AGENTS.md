# Contexto para agentes (Aldea Alba, Godot 4.8)

Lee **`HANDOFF.md`** al empezar: ahí está el estado completo, lo último hecho y lo pendiente.
Resumen rápido de la última sesión (muerte de jugador/monstruos, loot manual temporal, Aureus, red autoritativa):

- Fase 5 (versión mínima, 22/12/2026): guardado persistente en `game/save_game.gd` + `game/sqlite_store.gd` (base SQLite 3 `user://saves/aetherion.db` con tablas relacionales `meta`, `profiles`, `inventory`, `equipped` y `quests`, sin JSON; `collect`/`apply` con saneado; `AETHERION_SAVE_DIR`, `AETHERION_NO_SAVE=1`, `SaveGame.disabled`/`override_dir`; `db_path()` sustituye a `path_for`), integrado en `game/preview.gd` (`saves_enabled`, `save_now`, `load_profile`, `_apply_save_look`, autoguardado cada 10 s y al cerrar; un jugador y anfitrión guardan, los clientes `--join` no). Pruebas: `test_systems.gd` 185/185, `test_save.gd` 20/20 (2 procesos write/read), `live_save_check.gd` 16/16 (ventana real), `test_net.gd` host 46/46 + cliente 86/86 (anterior a la migración; guardado desactivado en red).

- Fase 4 (versión mínima, 22/12/2026): experiencia y niveles en `combat.gd` (`level`, `xp`, `add_xp`, `set_progress`, señal `leveled_up`), `data.json → progression` y `xp` por criatura, `levelup_window.gd` (ventana "SUBIDA DE NIVEL"), HUD con nivel y barra de XP y `s2c_progress`/`progress_remote` en red. Pruebas: `test_systems.gd` 158/158, `test_net.gd` host 46/46 + cliente 86/86, `tools/live_levelup_check.gd` 16/16.

- Muerte de jugador: estados ALIVE/DYING/DEAD/RESPAWNING en `combat.gd`; secuencia, animación de muerte y fundido en `preview.gd`; tiempos y punto seguro en `game/data.json` (`player_dying_time`, `player_dead_time`, `player_respawn_transition`, `player_spawn_protection`, `player_respawn_spot`).
- Monstruos: `life.gd` con estados IDLE/WALK/ATTACK/HURT/DYING/DEAD, animación death (columnas 10-13 de cada hoja), cadáver y respawn configurables; criaturas, spawns, precios y botín en `game/data.json` (`game/game_data.gd`).
- Loot manual: `loot_window.gd` (X o clic en cadáver/bolsa; clic, arrastre, TOMAR TODO, Cerrar, caducidad, propiedad temporal); bolsas en `life.gd`; inventario único por pilas y monedero Aureus en `combat.gd`.
- Red: el anfitrión valida ataque, daño, muerte, respawn, botín, reservas con rollback y monedero; snapshots de criaturas/botín. RPCs en `preview.gd`: `c2s_attack`, `s2c_hit`, `s2c_player_state`, `s2c_respawn`, `s2c_creatures`, `s2c_loot_sync`, `s2c_loot_removed`, `c2s_loot_take`, `s2c_loot_grant`, `s2c_loot_denied`, `c2s_loot_result`, `s2c_wallet`, `s2c_notify`.
- Pruebas: `tools/test_systems.gd` y `tools/test_net.gd` (copiar a `game/` para ejecutar); capturas `docs/shot_loot.png`, `docs/shot_char_window.png`, `docs/shot_death.png`.

Resumen de la sesión anterior (equipo de 8 ranuras, objetos nuevos y efecto de ataque):

- Ventana de personaje en `game/char_window.gd` (`E` Equipo, `O` Aspecto, `Esc` cerrar): pestaña Equipo con el muñeco en el centro y 8 ranuras cuadradas de 48 px alrededor (izquierda: cabeza, armadura, mano derecha, anillo 1; derecha: amuleto, mano izquierda, botas, anillo 2; teclas 1-8), franja de estadísticas, mochila 7x5 y recuadro de detalle del objeto; clic y arrastrar/soltar. Pestaña Aspecto con preview animado y flechas de dirección. El HUD (`hud.gd`) ya no muestra iconos de equipo debajo de la vida. `combat.gd`: `SLOTS`, `SLOT_ACCEPTS`, `equip`, `unequip`, `can_equip`, `default_slot`, `equipped_slot`, `recalc`; 25 objetos (armas, armaduras, amuletos, cascos, escudos, anillos, botas). Capturas: `docs/shot_win_equipo.png`, `docs/shot_win_aspecto.png`.
- Arte de equipo (`tools/make_equipment.py`): cascos/botas/escudos a pie y montado (`equip_*`, `ride*`, 54 hojas); iconos en `tools/make_ui.py`; destello de impacto en `game/assets/fx/hit.png` (`preview.gd`: `spawn_hit_fx`, `cam_shake`). Capturas: `docs/shot_gear.png`, `docs/shot_gear_ride.png`, `docs/shot_swing.png`.
- Monturas: `rider_legs()` en `tools/make_mounts.py` dibuja las dos piernas simétricas en frontal/trasera (antes faltaba la derecha). Monturas: caballo, blanco, negro, lobo, jabalí y vaca (la vaca es montura, no conjunto; dibujo de frente simétrico).

- HUD temático en `game/hud.gd` (marcos pixel-art en `game/assets/ui/`, generados por `tools/make_ui.py`): tarjeta de estado (sin iconos de equipo), panel de ambiente, aviso y ayuda. Equipo visible en el personaje: `tools/make_equipment.py` genera `equip_*.png` y `ride*.png`; `preview.gd` los apila en `build_visual` (`equip_ids`). Capturas: `docs/shot_hud.png`, `docs/shot_gear.png`, `docs/shot_gear_ride.png`, `docs/shot_equipo.png`.

- Combate y equipamiento: `game/combat.gd` (8 ranuras y 25 objetos), criaturas con PV/agresión/botín en `game/life.gd`, ataque con efecto y ventana en `game/preview.gd` / `game/char_window.gd`. Teclas: `Espacio`/`J` atacar, `E` ventana de equipo, `O` ventana de aspecto, `1`-`8` cambiar ranura con la ventana abierta. Es local, no se sincroniza por red.

- Escena principal `game/preview.gd` (+ `town.gd`, `life.gd`, shaders y assets en `game/`).
- Aspecto del personaje: `C` ropa, `V` peinado, `Q` color de pelo, `M` máscara, `O` conjunto (aventurero, guerrero, orco, mago), `G` montura (ninguna, caballo, caballo blanco, caballo negro, lobo, jabalí, vaca).
- Montado: capas de 48 px `mount_<montura>_<clave>` + `ride_<clave>` + `mounthead_<montura>` + `ridehair_*` + `ridemask_*` (clave = ropa o conjunto). Se conserva la máscara; el jinete usa el conjunto sin mostrar el cuerpo entero.
- Arte de aspecto generado por Python: `python tools/make_wardrobe.py` y `python tools/make_mounts.py`; luego `tools/Godot_v4.8-stable_win64_console.exe --headless --import --path game`.
- Capturas: `tools/shot.gd` con variables `SHOT_GIVE=all`, `SHOT_EQUIP="ranura=id,..."`, `SHOT_OUTFIT/CLOTHES/HAIR/HAIR_COLOR/MASK/MOUNT`, `SHOT_FACE` (0=S,2=E,4=N,6=W), `SHOT_ANIM`, `SHOT_AT`, `SHOT_PANEL` (1 Equipo, 2 Aspecto), `SHOT_FX=1`, `SHOT_OUT`.
- Aviso: si cambia el aspecto en red, reiniciar anfitrión y cliente (ENet, puerto 7777).
- No tocar `game/world.json` ni regenerar el mapa. No hacer commit ni push sin pedirlo.
- Repositorio: https://github.com/jahazielhigareda/aetherion (rama `main`). No se suben `tools/Godot_v4.8-*.exe`, `game/.godot/`, `.claude/` ni logs (ver `.gitignore`).
- Nombres visibles: juego **AETHERION** (`config/name` en `project.godot`); criaturas **Grendar** (clave interna `orco`) y **Brokhar** (clave interna `trol`). No cambiar las claves internas. Documento maestro: `docs/DISENO_MAESTRO.md`.
- Revisar siempre las capturas nuevas antes de dar el trabajo por bueno.
