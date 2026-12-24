# Aldea Alba / Aetherion — Documento completo de mecánicas

Documento pensado para que otra IA (o una persona) analice el juego sin abrir el código.
Describe solo lo que existe en el proyecto a la fecha (23/12/2026). Lo que está preparado pero no tiene interfaz se indica como tal.

---

## 1. Ficha técnica y resumen

- **Nombre del juego**: AETHERION (nombre visible en `project.godot`; el documento maestro lo titula «AETHERION — Los siete Vínculos»); mundo: **Aldea Alba**, moneda: **Aureus**, territorio: **Aetherion**.
- **Género**: MMORPG cooperativo pequeño en HD-2D (estilo Octopath Traveler): escenario 3D con luces, niebla, profundidad de campo y clima; personajes en pixel-art con billboard y 8 direcciones.
- **Motor**: Godot 4.8 (Forward+, Vulkan). Escena principal `game/preview.tscn` → `game/preview.gd`.
- **Idioma**: toda la interfaz y los textos están en español.
- **Red**: ENet integrado de Godot, puerto **7777**, modo anfitrión autoritativo (`--host`), clientes (`--join IP`) y servidor dedicado sin ventana (`--server`/`--dedicated`; `Godot --headless --path game -- --server`), sin jugador local. Máximo 7 clientes (`create_server(7777, 8)` desde la Fase A: 7 clientes y un slot extra para rechazar al 8.º con mensaje claro).
- **Sin dependencias externas**: sin bibliotecas de terceros; el guardado usa una base SQLite 3 (`aetherion.db`, Fase 5) escrita por `game/sqlite_store.gd`, sin JSON. Incluye la Fase 3 en versión mínima: 2 NPC con diálogo, 1 misión y 1 tienda de NPC. En red hay chat global y de grupo, grupos de hasta 4 jugadores, validación de movimiento en el anfitrión, cuentas de cliente guardadas en el anfitrión/servidor (`--user/--pass`) y comercio seguro entre jugadores (`I`) (Fase 5). Un jugador y el anfitrión guardan y cargan su personaje (aspecto, inventario, equipo, Aureus, misiones, nivel y XP); los clientes de red con cuenta guardan su perfil en el anfitrión/servidor y los invitados sin `--user` no tienen guardado. El sonido está completo (Fases A–F, sección 9 terdecies) y los pasos por superficie y sonidos del personaje (Fases A–E, sección 9 quaterdecies): 13 efectos base, 45 WAV de pasos y 24 efectos propios del personaje en `game/assets/sfx/`, buses `Master/Music/Ambience/SFX/UI`, música por prioridad con capas de clima/combate/fases de jefe, ambiente por zona con 3 fuentes 3D y truenos, 7 motivos y stingers; ahora mismo suenan marcadores WAV en `game/audio/` a la espera de los OGG finales (2–4 min, 44,1 kHz). Los efectos pixel-art (sección 9 sexdecies) son 19 hojas PNG+JSON de pixelfx (MIT, © 2026 Patch y Hugo Duprez; créditos en el juego y en `licenses/pixelfx/`): 12 efectos base y 7 variantes rúnicas de los Primordiales, dibujadas en local por el autoload `FxManager` sin RPC nuevas; el juego no lleva Node ni plugins.
- **Resolución base**: 1280×720, estirado con `canvas_items`.
- **No se debe tocar** `game/world.json` ni regenerar el mapa (sobrescribe `preview.gd`).

### Archivos de código

| Archivo | Líneas aprox. | Función |
|---|---|---|
| `game/preview.gd` | 7660 | Escena principal: héroe, cámara, entrada, combate, muerte/reaparición, botín, NPC/diálogos/misiones/tienda, contexto de audio, red y RPC (chat, grupos, validación de movimiento, cuentas y comercio), guardado persistente y servidor dedicado. |
| `game/audio_manager.gd` | 1211 | Autoload `AudioManager`: temas base por prioridad, capas (combate, clima, fases de jefe), fundidos, ducking, silencios, stingers, motivos, ambiente en loops y fuentes 3D, truenos, sonidos de prueba. |
| `game/client_options.gd` | 280 | Opciones locales (`user://client_options.json`): volúmenes de efectos, música y ambiente, pantalla, resolución, calidad, escala UI y preferencias; nunca contraseñas. |
| `game/save_game.gd` | 498 | Guardado persistente (Fase 5): perfiles y cuentas en SQLite (`aetherion.db`), tablas relacionales, instantánea y aplicación con saneado. |
| `game/sqlite_store.gd` | 589 | Lector/escritor mínimo de archivos SQLite 3 (cabecera, b-tree, registros y `sqlite_master`) sin dependencias. |
| `game/combat.gd` | 637 | Estadísticas, inventario, equipo, monedero Aureus, estados de muerte, compra/venta, nivel y XP. |
| `game/life.gd` | 1757 | Criaturas (IA, estados, animaciones, respawn), bolsas de botín, clima, tiempo, decoración. |
| `game/town.gd` | 1858 | Relleno del pueblo y campos, texturas, aldeanos, animales, efectos de clima, colisiones de props, NPC con nombre (`build_named_npcs`). |
| `game/hud.gd` | 251 | HUD: tarjeta de estado, panel de ambiente, aviso emergente, aviso de interacción con NPC, ayuda de teclas. |
| `game/chat_window.gd` | 200 | Ventana de chat (Fase 5): registro de las últimas 8 líneas con colores y campo de texto (`Y` abre, `Enter` envía, `Esc` cierra). |
| `game/group_window.gd` | 230 | Ventana de grupo (Fase 5): invitaciones, miembros, invitar, salir y cerrar (`P` abre/cierra, `Esc` cierra). |
| `game/trade_window.gd` | 362 | Ventana INTERCAMBIO (Fase 5): oferta propia y ajena, Aureus (-10/-1/+1/+10), mochila paginada, Confirmar/Cancelar (`I` abre/cierra, `Esc` cierra). |
| `game/char_window.gd` | 735 | Ventana de personaje: pestañas Equipo (muñeco + 8 ranuras + mochila) y Aspecto. |
| `game/loot_window.gd` | 521 | Ventana BOTÍN: retrato, caducidad, valor de venta, rejilla de botín, mochila, TOMAR TODO, Cerrar. |
| `game/npc_window.gd` | 213 | Ventana DIÁLOGO: retrato, nombre, título, texto envuelto y opciones clicables. |
| `game/shop_window.gd` | 399 | Ventana TIENDA: COMPRAR (stock), VENDER · MOCHILA (paginada), Aureus, mochila, detalle, CERRAR. |
| `game/quests.gd` | 85 | Estado de misiones (`none/active/done`), progreso por derrotas, entrega y serialización. |
| `game/sfx.gd` | 102 | Efectos de sonido: carga los WAV de `assets/sfx/` y los reproduce con un pool de 10 reproductores SFX y 4 de UI (`play_ui`), tono opcional y contadores. |
| `game/footsteps.gd` | 783 | Zonas y superficies de paso (`data.json → footsteps`), prioridad, caché por celdas, clima/charco/montura/equipo pesado y selección de muestras. |
| `game/footstep_audio.gd` | 365 | Reproductor de pasos local (pool 2D de Sfx) y remoto (8 `AudioStreamPlayer3D`), capas mojada/charco/montura/tintineo y contadores. |
| `game/sfx_cues.gd` | 184 | Catálogo de 26 cues de efectos (`data.json → sfx`), resolución a recurso reutilizado o WAV propio (con respaldo opcional `_marcador`) y mapas de armas, impactos y criaturas. |
| `game/fx_sheet.gd` | 152 | Cargador de hojas pixelfx: lee el JSON (fotogramas, tamaño, pivote, fps, bucle, imagen), valida y calcula duraciones y fotogramas. |
| `game/fx_manager.gd` | 438 | Autoload `FxManager`: catálogo `fx` de `data.json`, reproducción en el mundo (`play_at`, `play_on`) y en pantalla (`play_screen`), reserva de nodos, mezcla aditiva/normal y limpieza. |
| `game/game_data.gd` | 96 | Lector con caché de `game/data.json` (incluye `audio`, `npcs`, `quests`, `shops`, `fx`), `audio()`, `audio_boss_phase()` y `fx()`. |
| `game/data.json` | 565 | Tiempos, economía, progresión, criaturas, spawns, tablas de botín, NPC, misiones, tiendas y tablas `footsteps`, `sfx`, `fx` y `audio` completa. |
| `game/audio/` | — | `music/` (20 marcadores WAV), `ambience/` (16), `motifs/` (7), `LEEME.md` (lista, duración, uso y formato final) y `fichas_compositor.md` (5 encargos). |
| `game/hd2d_light.gd` | 114 | Ajustes de luz y profundidad de campo. |
| `game/world.json`, `game/walk-data.json` | — | Mapa validado: suelos, sólidos, luces, 10 puntos de aparición. |
| `game/shaders/*` | — | `pond.gdshader`, `puddle.gdshader`, `ground.gdshader`. |

---

## 2. Cómo se ejecuta y controles

```sh
# Un jugador
tools/Godot_v4.8-stable_win64_console.exe --path game

# Anfitrión (abre el puerto 7777)
tools/Godot_v4.8-stable_win64_console.exe --path game -- --host --name Ana

# Cliente con cuenta (se crea en el primer inicio de sesión; el anfitrión/servidor guarda su perfil)
tools/Godot_v4.8-stable_win64_console.exe --path game -- --join 127.0.0.1 --name Beto --user beto --pass clave1234

# Servidor dedicado sin ventana (puerto 7777; también --dedicated)
tools/Godot_v4.8-stable_win64_console.exe --headless --path game -- --server
```

Argumentos de usuario: `--host`, `--join <IP>`, `--name <texto>`, `--server` (o `--dedicated`), `--user <cuenta>` y `--pass <clave>` (estos dos últimos en clientes `--join`). Sin nombre usa "Anfitrion", "Invitado", "Servidor" o "Viajero". Sin `--host`/`--join` el juego es de un jugador (`net_status = "un jugador"`).

Guardado (Fase 5): un jugador y el anfitrión usan el perfil derivado de `--name` (minúsculas, `[a-z0-9_-]`, máximo 32; por defecto `viajero`) en la base SQLite `user://saves/aetherion.db` (tablas `profiles`, `inventory`, `equipped`, `quests` y `accounts`); los clientes `--join` no leen ni escriben guardado local: con `--user`/`--pass` su cuenta y su perfil (`acc_<cuenta>`) se guardan en la base SQLite del anfitrión/servidor, y sin `--user` juegan como invitados sin persistencia (modo de prueba que se retirará en la versión final; el cliente se autentica sin cuenta por `c2s_auth_login` con usuario y clave vacíos). El modo `--server` no guarda perfil local propio, solo las cuentas de los clientes. `AETHERION_SAVE_DIR=<carpeta>` cambia la carpeta de guardado y `AETHERION_NO_SAVE=1` lo desactiva (lo usan las herramientas de prueba y captura).

### Teclas

| Tecla | Acción |
|---|---|
| WASD / flechas | Mover (relativo a la cámara) |
| Shift | Correr |
| Botón derecho + arrastrar | Girar cámara (captura el ratón mientras se mantiene) |
| Espacio o J | Atacar |
| X | Abrir el botín más cercano / cerrar la ventana de botín; también cierra diálogo y tienda |
| Clic izquierdo | En cadáver/bolsa de botín (a ≤ 54 px en pantalla) la abre; en un NPC (≤ 52 px) habla o avisa de que está lejos; en el suelo fija el destino y el personaje camina hasta ahí (`try_click_move`) |
| Enter | Hablar con el NPC más cercano (a ≤ 3 m) |
| E | Abrir/cerrar ventana de Personaje (pestaña Equipo) |
| O | Abrir ventana de Aspecto si está cerrada; con la ventana abierta, cambia el conjunto |
| Esc | Cerrar ventana de botín, de personaje, diálogo, tienda, grupo o comercio; con el chat abierto, cerrar el campo de texto |
| 1–8 | Con la ventana de personaje abierta: cambia el objeto de esa ranura |
| 1–7 | Sin ventana de equipo abierta: 7 ajustes de luz (neutral, snow, forest, coast, overcast, lantern, cavern) |
| C / V / Q / M / G | Cambio rápido: ropa, peinado, color de pelo, máscara, montura |
| T | Velocidad del tiempo (normal / rápido / muy rápido) |
| L | Clima (auto / soleado / nublado / neblina / lluvia / tormenta / nieve) |
| F | Activar/desactivar profundidad de campo |
| B | Vista general / vista cercana |
| R | Ir al punto de aparición 0 (Puerta Sur); en un cliente de red se lo pide al anfitrión (`c2s_warp`) |
| N | Siguiente punto de aparición; en un cliente de red se lo pide al anfitrión (`c2s_warp`) |
| Y | Abrir el chat (campo de texto); `Enter` envía; `/g texto` escribe al grupo |
| P | Abrir/cerrar la ventana de grupo (invitaciones, invitar, salir) |
| I | Abrir/cerrar la ventana de comercio: envía una oferta al jugador más cercano (≤ 3,5 m) o abre la oferta pendiente / el intercambio |
| H | Ocultar/mostrar el HUD |

### Entrada en ventanas y estados

- Con la ventana de personaje o de botín abierta, el clic izquierdo no abre botín (las ventanas tienen `mouse_filter = STOP` y consumen el evento).
- Si el personaje no está `ALIVE` (muerto, moribundo o reapareciendo): no se mueve, no ataca, no abre ventanas ni botín, no cambia aspecto; solo Escape (cerrar) y H responden.
- `E` y `O` llaman a `toggle_window`, que antes cierra el botín y el diálogo/tienda.
- Los atajos de aspecto (`cycle_look`) no hacen nada si el personaje no puede actuar.
- Con el diálogo o la tienda abiertos (`any_modal_open()`): el personaje no se mueve, no ataca, no abre botín ni personaje; las opciones se eligen con clic izquierdo; Esc o X cierran; también se cierran al alejarse más de 4 m del NPC (`TALK_REACH + 1.0`), al morir o al abrir otra ventana.
- Con el chat abierto (`chat_win.is_open()`): el personaje no se mueve ni ataca y el teclado escribe en el campo; `Enter` envía el mensaje y `Esc` cierra el campo.
- La ventana de grupo está incluida en `any_modal_open()`: mientras está visible bloquea movimiento, ataque, botín y otras ventanas; `P` o `Esc` la cierran; los botones (Aceptar, Rechazar, Invitar, Salir, Cerrar) se pulsan con clic izquierdo.
- La ventana de comercio también está incluida en `any_modal_open()`: bloquea movimiento, ataque, botín y otras ventanas; `I` o `Esc` la cierran; los botones (Aceptar, Rechazar, -10/-1/+1/+10, Confirmar, Cancelar intercambio, quitar objeto) se pulsan con clic izquierdo.

---

## 3. Mundo, movimiento, cámara, tiempo y clima

### Mapa

- **Aldea Alba** (pueblo amurallado) + **Camino Sur** (calle de 8 m entre muros, x −4..4, z 14..26) + **Campos del Sur** (pradera de 60×44 m, x −30..30, z 26..70) con molino, torre vigía, estanque, cultivos, pinos, rocas.
- Puntos de aparición (índice, nombre, x, z, altura):
  0 Puerta Sur (0, 22, 0) · 1 Plaza Mayor (0, 8, 0) · 2 Fuente (−4.5, 0, 0) · 3 Terraza (0, −15.5, 1.8) · 4 Campanario (0, −17.5, 1.8) · 5 Tienda (−7.5, 3.2, 0) · 6 Posada (7.5, −5, 0) · 7 Campos del Sur (0, 30, 0) · 8 Molino (9, 42, 0) · 9 Torre vigía (−14.5, 46.5, 0).
- Punto de reaparición del jugador: índice `player_respawn_spot = 0` (Puerta Sur).
- Colisiones: `walk()` mueve en pasos pequeños, comprueba altura de suelo (`ground`) con radio del jugador (8 puntos del borde) y `town.blocked()` (estanque, props, decoración). El jugador no atraviesa props; puede rozarlos.

### Movimiento y montura

- 8 direcciones; el sprite usa filas S, SE, E, NE, N, NW, W, SW.
- Velocidad a pie: **4.5 m/s** andando, **7.4 m/s** corriendo (Shift).
- Montado (`look.mount != "ninguna"`): `[andar, correr]` en m/s: caballo 6.4/10.0, caballo blanco 6.4/10.0, caballo negro 6.6/10.2, lobo 7.2/11.0, jabalí 5.8/9.0, vaca 5.2/8.2.
- Montura, ropa, peinado, color de pelo, máscara y conjunto son **cosméticos** (no afectan combate ni inventario). No hay desmontar a mitad de animación: al cambiar `mount` se reconstruye el visual.
- Cámara: FOV 24.5, inclinación 29° (vista normal) o 46° (vista general B), distancia 26.5×altura/1.8 o `extent×3.05/min(aspecto,1)` en vista general. Oclusión: los muros entre cámara y jugador se vuelven transparentes (0.86).
- Sacudida de cámara al golpear (`cam_shake` 0.18 normal, 0.34 si mata).
- **Desplazamiento con clic**: un clic izquierdo en el suelo (`try_click_move`, `click_ground_point`, `_click_move_step`) fija `click_target` y el personaje sigue un camino trazado con A* sobre una rejilla de 0,5 m que rodea edificios, fuentes, props y el estanque y sube escaleras (ver 9 septdecies), a la velocidad de caminar (con montura, la de caminar de la montura), mirando hacia el destino; se detiene al llegar, si se pulsa WASD/flechas, se abre una ventana modal, el chat o la pausa, se muere o se teletransporta. El destino debe ser un suelo pisable de `world.floors` (`ground()` finito, altura a ≤ 0,6 m del impacto y `town.blocked()` falso); el cielo y las zonas bloqueadas se ignoran. En red usa `walk()` y la misma validación del anfitrión; completa el paso `move` del tutorial.

### Tiempo y clima

- Hora inicial 08:00, día 1. Un día completo = **3600 s reales** a velocidad normal (1×); velocidades 1×, 8×, 40× (T).
- Día 06:00–18:00; noche fuera de ese tramo (luciérnagas, ventanas encendidas, etc.).
- Clima: `auto` (ponderado: soleado 0.28, nublado 0.22, neblina 0.12, lluvia 0.16, tormenta 0.06, nieve 0.16; cambia cada 8–20 min reales y no repite el mismo clima soleado/nublado seguido) o manual con L entre soleado, nublado, neblina, lluvia, tormenta, nieve.
- Efectos acumulativos (`settle`, factor 0.32): lluvia moja el suelo y crea charcos con ondas, tormenta añade rayos, nieve cubre tejados/pinos/rocas/suelo y hiela el estanque, neblina añade bancos de niebla. Los efectos suben y bajan gradualmente.
- En red, el anfitrión decide hora, día, clima y velocidad; los clientes solo los muestran (`s2c_world`, y `c2s_world_ctl` para pedir T/L).

### Apariencia (cosmética)

- **Conjunto** (`outfit`): aventurero, guerrero, orco, mago.
- **Ropa** (`clothes`, solo aventurero): verde, azul, rojo, cuero, paladín, negro.
- **Peinado**: corto, largo, mono, cresta, calvo. **Color de pelo**: castaño, negro, rubio, blanco.
- **Máscara**: ninguna, antifaz, calavera, gato, banda.
- **Montura**: ninguna, caballo, caballo blanco, caballo negro, lobo, jabalí, vaca.
- El aspecto viaja en red como código `outfit|clothes|hair|hair_color|mask|mount` y se reconstruye en los demás jugadores.
- El equipo puesto (armadura, casco, botas, escudo, amuleto, arma) también se dibuja en capas sobre el sprite; los jugadores remotos **no** ven el equipo de los demás (solo su aspecto), porque `build_visual` se llama con `with_gear = false` en red.

---

## 4. Personaje: estadísticas y ataque

### Estadísticas base (`combat.gd`)

- PV máximos: **100** · Ataque: **10** · Defensa: **0**.
- Enfriamiento de ataque base: **0.55 s** · Alcance base: **2.2 m**.
- Gracia al recibir daño (`HURT_COOLDOWN`): **0.45 s** (ignora daño durante ese tiempo).
- Regeneración: **3 PV/s** tras **4 s** sin recibir daño (`REGEN_DELAY`), solo estando `ALIVE`.
- Bonificaciones: las 8 ranuras suman `atk`, `def` y `hp`; solo el arma en **mano derecha** define `cd` (espera entre golpes) y `reach` (alcance). Si se cambia `hp_max`, se conserva la proporción de vida (mínimo 1 PV si está vivo).
- Bonificación de nivel (Fase 4): `+10` PV máximos, `+1` ataque y `+1` defensa por nivel por encima del 1 (`progression` en `data.json`); se suma a lo que da el equipo (ver sección 9 ter).
- Con el equipo inicial y nivel 1 (espada de hierro + ropa de viaje + botas de viaje): ataque 18, defensa 0, 100 PV, cd 0.55 s, alcance 2.2 m.

### Ataque del jugador

- `do_attack()` requiere `ALIVE` y `atk_cd <= 0`. Aplica `atk_cd = atk_cd_max`.
- Golpea a la **criatura viva más cercana dentro del alcance** (distancia horizontal ≤ `reach`). **No importa la dirección** a la que mire el personaje; la dirección solo decide la animación.
- Daño = `max(1, ataque − defensa de la criatura)`. No hay críticos, fallos ni esquiva.
- Efectos: animación de barrido de 4 fotogramas (hoja `swing_*`), embestida del sprite (0.26 m de pico), destello de impacto `assets/fx/hit.png` sobre la criatura (1.35× si muere), número flotante `-N`, sacudida de cámara.
- Si la criatura muere: `combat.kills += 1` y la XP (`data.json → creatures[kind].xp`, ver sección 9 ter) solo para quien asesta el golpe final; aviso “Derrotas a X (+N XP). Su botín queda en el suelo”.
- Si no hay criatura en alcance: no pasa nada (ni mensaje ni gasto extra; el enfriamiento sí se aplica).

### Daño recibido

- Las criaturas generan ataques en `life.attacks` (o `creature_attacked_peer` en red para clientes). `preview.gd` los aplica en `_physics_process` si el jugador está `ALIVE` y sin protección.
- Daño = `max(1, ataque enemigo − defensa del jugador)`.
- `take_damage` ignora el golpe si: no está `ALIVE`, tiene protección (`protect_t > 0`) o está en gracia (`hurt_cd > 0`). Fija gracia 0.45 s, reinicia espera de regeneración a 4 s y muestra “Recibes N de daño”.
- Si los PV llegan a 0, devuelve `true` y `preview.gd` inicia la muerte (ver sección 6).

---

## 5. Equipo e inventario

### Inventario único (`combat.gd`)

- Un solo inventario de **35 espacios** (`INVENTORY_CAPACITY`), tipo lista `[{id, qty}]`.
- Objetos de equipo: no se apilan (`qty` 1). Materiales: se apilan hasta **99**. Tesoro `reliquia_alba`: hasta **10**.
- `receive_item(id, qty)` es la única transferencia de entrada: rellena pilas existentes, luego usa espacios libres y devuelve **cuántas unidades entraron realmente** (0 si está lleno). Emite `inventory_changed`.
- `remove_item(id, qty)` quita objetos (para venta/comercio). **No** quita un objeto equipado no apilable.
- Los objetos equipados **siguen dentro del inventario** (ocupan su espacio) pero `bag_entries()` los filtra para dibujar la mochila. La capacidad cuenta todos los espacios de `inventory.size()`, incluidos los equipados.
  - Detalle: la ventana de botín muestra “MOCHILA n/35” con `inventory.size()`; la ventana de personaje muestra “MOCHILA n/35” con `bag_entries().size()` (sin equipados). Los números pueden diferir.
- Inventario inicial: `espada_hierro`, `ropa_viaje`, `botas_viaje` (3 espacios). Equipado inicial: mano derecha `espada_hierro`, armadura `ropa_viaje`, botas `botas_viaje`; el resto de ranuras vacías.

### 8 ranuras (`combat.gd`)

| Índice | Ranura | Acepta |
|---|---|---|
| 0 (`1`) | Cabeza | casco / yelmo |
| 1 (`2`) | Amuleto | amuleto / talismán |
| 2 (`3`) | Armadura | ropa / armadura / coraza |
| 3 (`4`) | Mano derecha | armas (define cd y alcance) |
| 4 (`5`) | Mano izquierda | escudos |
| 5 (`6`) | Anillo 1 | anillos |
| 6 (`7`) | Anillo 2 | anillos |
| 7 (`8`) | Botas | botas / grebas |

- `can_equip(id, slot)`: el tipo del objeto debe coincidir con lo que acepta la ranura y el objeto debe estar en el inventario.
- Los anillos van a la primera ranura libre (`default_slot`); si ambas están ocupadas, a `anillo_1`.
- Un objeto no puede estar en dos ranuras (`equip` lo quita de cualquier otra).
- No hay requisito de nivel, clase ni fuerza.

### Catálogo (30 objetos)

Precio = precio de compra en Aureus (`data.json`). Venta = `floor(precio × 0.4)`.

**Armas** (mano derecha; cd en segundos, alcance en metros)

| id | Nombre | Ataque | Extra | cd | Alcance | Precio |
|---|---|---|---|---|---|---|
| daga | Daga de cazador | 6 | — | 0.30 | 1.8 | 18 |
| espada_hierro | Espada de hierro | 8 | — | 0.55 | 2.2 | 30 |
| lanza | Lanza de cazador | 13 | — | 0.62 | 3.0 | 40 |
| baston_arcano | Bastón arcano | 15 | +10 PV | 0.55 | 2.4 | 80 |
| espada_acero | Espada de acero | 16 | — | 0.50 | 2.3 | 85 |
| mazo | Mazo de piedra | 20 | — | 0.70 | 2.2 | 90 |
| hacha_guerra | Hacha de guerra | 24 | — | 0.72 | 2.2 | 120 |

**Escudos** (mano izquierda): escudo_madera +3 def (25) · escudo_acero +5 def (70) · escudo_torre +8 def (110).

**Cabeza**: casco_cuero +2 def (20) · yelmo_hierro +5 def (65) · yelmo_alba +3 def, +10 PV (95).

**Armadura**: ropa_viaje +0 (5) · armadura_cuero +4 def (45) · coraza_placas +12 def (140).

**Amuletos**: amuleto_fuerza +6 ataque (70) · amuleto_bosque +25 PV (65) · talisman_hierro +5 def (60).

**Anillos**: anillo_fuerza +3 ataque (55) · anillo_vida +15 PV (60) · anillo_acero +3 def (50).

**Botas**: botas_viaje +0 (5) · botas_cuero +2 def (25) · grebas_placas +4 def (80).

**Materiales** (apilables ×99, no se equipan): piel_lobo (8) · colmillo (5) · hierba_silvestre (2) · hueso (1).

**Tesoro** (apilable ×10, no se equipa): reliquia_alba (250). Solo lo suelta el jefe.

### Ventana de personaje (`char_window.gd`)

- Se abre con E (Equipo) u O (Aspecto). Tamaño 780×500 centrada. Pestañas “Equipo” y “Aspecto”.
- **Equipo**: muñeco del personaje en el centro con 8 ranuras cuadradas de 48 px alrededor (izquierda: Cabeza, Armadura, Mano derecha, Anillo 1; derecha: Amuleto, Mano izquierda, Botas, Anillo 2) y flechas para girar la vista del muñeco. A la derecha: estadísticas (PV, ataque, defensa), “Nivel N · XP x/y” arriba a la derecha (Fase 4), mochila 7×5 con iconos y cantidades, y recuadro de detalle del objeto (icono, nombre, tipo, si está equipado o en mochila, bonus, descripción, precio).
- Interacción con ratón:
  - Clic en objeto de la mochila → equipa en su ranura por defecto.
  - Clic en una ranura ocupada → desequipa.
  - Arrastrar de mochila a ranura compatible → equipa en esa ranura (anillo a anillo 1 o 2).
  - Arrastrar de ranura a otra ranura compatible → mueve.
  - Arrastrar de ranura y soltar fuera de las ranuras → desequipa.
  - Teclas 1–8 con la ventana abierta → cicla el objeto de esa ranura entre las opciones válidas de la mochila (incluye “vacío”).
  - Teclas 1–8 también actúan en la pestaña Aspecto mientras la ventana esté abierta (el HUD dice que cambian la ranura con la ventana abierta).
- **Aspecto**: preview animado de 246×352 con «VISTA PREVIA», flechas de dirección (8 direcciones) y notas de teclas debajo; a la derecha, tres tarjetas: **Cuerpo** (Sexo fijo con candado y nota «Se elige al crear el personaje.»; paleta de 12 tonos de piel), **Cabeza** (peinado y barba con flechas; paletas de color de pelo y de barba de 16 muestras —12 naturales y 4 de fantasía atenuadas con candado—, interruptor «Mismo color que el pelo» que atenúa la paleta de barba, y paleta de 10 colores de ojos) y **Estilo** (conjunto, ropa, máscara y montura con flechas en dos columnas). Las muestras de color se pulsan directamente: la elegida se enmarca en oro; al pasar el cursor se muestra su nombre (y «Se consigue jugando» en las bloqueadas); pulsar una bloqueada avisa «Se consigue jugando» sin cambiar el color. El sexo no se cambia desde Aspecto: solo se muestra (Mujer/Hombre, el activo en oro) y al pulsarlo avisa «Se elige al crear el personaje.»; `pick_look_value()` (devuelve `bool`) y `cycle_look_dir()` rechazan `body`. `pick_look_value()` fija un valor concreto y `cycle_look_dir()` avanza con las flechas (`ensure_new_look()` convierte un look antiguo conservando peinado y color). Teclas V/Q/C/M/G/O siguen activas.
- Al cambiar cualquier pieza se reconstruye el visual del personaje (`rebuild_look`), que conserva la animación de muerte si el personaje está muerto.

---

## 6. Muerte y reaparición del jugador

### Estados (`combat.gd`: `State`)

`ALIVE` → `DYING` → `DEAD` → `RESPAWNING` → `ALIVE`. Señal `state_changed(old, new)`. Texto `STATE_NAMES`.

### Secuencia (anfitrión / un jugador), tiempos en `data.json → timings`

1. **ALIVE → DYING** (`begin_death`, 0.75 s): solo si está `ALIVE` (evita secuencias dobles). HP a 0, se cancelan enfriamientos y protección. Se cierra el botín y la ventana de personaje, se cancela el ataque y se limpia la agresión de las criaturas que atacaban a ese jugador (`life.reset_aggro(pid)`). Aviso directo: “Has caído. Reaparecerás en 3 s”. Animación de muerte de 4 fotogramas (columnas 10–13 de la hoja, 9 fps, sin bucle, se queda en el último fotograma).
2. **DYING → DEAD** (2.5 s): el personaje sigue en el suelo; el fundido sube suavemente de 0 a alfa 0.16 en 0.25 s; el HUD muestra “MUERTO · x.x s”.
3. **DEAD → RESPAWNING** (0.7 s): se elige el punto seguro (`player_respawn_spot = 0`, Puerta Sur). Fundido de negro: sube a opaco en la primera mitad; al 50 % se teletransporta al punto seguro, se restaura la vida de reaparición, se limpia la gracia y se limpia la agresión; en la segunda mitad el fundido baja a transparente. El sprite se oculta durante `RESPAWNING`.
4. **RESPAWNING → ALIVE**: HP = `hp_max × player_respawn_hp_ratio` (límite 0.05–1.0; por defecto 1.0 = 100 %), gracia 0, **protección 6.0 s** (`player_spawn_protection`). Aviso directo: “Has reaparecido en Puerta Sur. Protección: 6 s”.

### Protección

- `protect_t` baja con `combat.tick`. Mientras es > 0, `take_damage` ignora el daño y las criaturas no eligen al jugador como objetivo (`_pick_target` filtra `protected`).
- El HUD muestra “PROTEGIDO x.x s”.
- Los ataques de criaturas que llegan durante la protección se descartan.

### Bloqueos mientras no está ALIVE

- No se mueve, no ataca, no abre botín ni ventanas, no cicla aspecto.
- Las ventanas que estuvieran abiertas se cierran al morir.
- Al morir se pierde la agresión de las criaturas hacia ese jugador; al reaparecer también se limpia.

### En red

- **Cliente**: no decide su muerte. Recibe `s2c_player_state(pid, "DYING", ..., state_t)` → `begin_death` local + `state_t` del anfitrión; “DEAD” → estado `DEAD` con el `state_t` del anfitrión. El cliente solo descuenta `state_t` para la UI. Cuando el anfitrión lo decide, envía `s2c_respawn(pos, hp_restore, protect)` → el cliente ejecuta `RESPAWNING` con la transición local (teletransporte al 50 %, fundido) y usa `hp_restore` como vida al terminar; después pasa a `ALIVE` con protección. El anfitrión además envía `s2c_player_state(..., "ALIVE", pos, hp, hp_max, protect)`.
- **Anfitrión**: `_update_peer_vitals(delta)` lleva los estados `DYING → DEAD → RESPAWNING → ALIVE` de cada cliente (la misma secuencia que el jugador local). Al entrar en `RESPAWNING` fija `protect_t = protect_max + respawn_transition`, envía `s2c_respawn` y `s2c_player_state(..., "RESPAWNING", ...)`; al terminar envía `s2c_player_state(..., "ALIVE", pos, hp, hp_max, protect)` con la posición segura y la vida de reaparición. En todos los jugadores remotos: en `DYING`/`DEAD` se muestra la animación de muerte con la etiqueta “(muerto)”; en `RESPAWNING` el actor se oculta y la etiqueta dice “(reapareciendo)”; en `ALIVE` vuelve a mostrarse en la posición segura.
- El propio anfitrión usa la misma secuencia local y avisa a los clientes con `s2c_player_state` (`broadcast_own_state`).
- Daño a clientes: `_host_damage_peer(pid, raw_atk)` aplica `max(1, atk − defensa del cliente)`, ignora si no está `ALIVE` o está protegido; si HP ≤ 0 pasa a `DYING` (con `state_t = 0.75`) y transmite el estado; si no, transmite `ALIVE` con el daño (`dmg`) para que el cliente muestre “Recibes N de daño”, fije gracia y reinicie regeneración.

---

## 7. Criaturas (monstruos)

### Datos y estados

- Configuradas en `data.json → creatures`; los puntos de patrulla en `spawns`.
- Estados internos: `IDLE`, `WALK`, `ATTACK` (`ATTACK_TIME` 0.35 s, animación `attack` + embestida), `HURT` (`HURT_TIME` 0.22 s, animación `hurt` + destello rojo), `DYING` (`monster_death_anim` 0.55 s), `DEAD`.
- Animaciones de las hojas (20 columnas × 32 px): `idle` (0–1, bucle), `walk` (2–5, bucle), `run` (6–9, bucle, al perseguir), `death` (10–13, sin bucle), `attack` (14–17, sin bucle, 12 fps) y `hurt` (18–19, sin bucle, 9 fps). Las columnas 14–19 las genera `tools/combat_frames.py` a partir de la pose de reposo (desplazamiento y escala en la dirección de cada fila). `ATTACK` suma la embestida del sprite (baja de 1 a 0 durante `ATTACK_TIME` y vuelve a cero al terminar) y suena `creature_attack` al iniciar; `HURT` suma el destello rojo. Si una hoja no trae esas columnas, se usa la animación de reposo.
- Etiqueta flotante sobre la criatura: `JEFE · Nombre hp/hp_max` (+ ` ATACA` si está en agresión) · en muerte `Nombre (derrotado)` · cadáver `Nombre (cadáver)` o `Nombre (cadáver · X: botín)`.

### IA (solo anfitrión o un jugador; `update_creatures`)

1. **Elegir objetivo** (`_pick_target`): si ya tiene agresión y objetivo, lo mantiene mientras siga vivo, sin protección y a menos de **7.5 m**; si no, elige al jugador vivo y sin protección **más cercano** dentro de `aggro_range`.
2. **Sin objetivo**: patrulla entre los puntos de su spawn. Espera (`wait`) en cada punto (0.8–1.8 s en el punto inicial, 1.8–4.2 s en los demás) y camina a `speed` m/s con animación `walk`. Si pierde la agresión, borra el objetivo y se actualiza la etiqueta.
3. **Con objetivo**:
   - Se orienta hacia el objetivo; si está a menos de `attack_range`, ataca cuando `attack_cd <= 0`: fija `attack_cd = attack_cd`, estado `ATTACK` 0.35 s, embestida y **aplica el ataque en ese instante** (no hay retraso ni comprobación de distancia posterior).
   - Si está más lejos, persigue a `speed × chase_mult` m/s con animación `run`, sin colisiones con el escenario (`_step_creature` solo ajusta la altura al suelo).
   - La criatura no se aleja más allá de la persecución: si el jugador se aleja más de 7.5 m o muere o queda protegido, pierde la agresión.
4. **Al recibir daño**: `hit_creature(pos, reach, power, attacker_pid)` golpea a la criatura viva más cercana dentro del alcance (otra vez sin importar la dirección). Daño `max(1, power − def)`. Registra el daño por atacante (`damage_by[pid]`), marca `last_attacker`, activa agresión y, si estaba sin objetivo, le asigna ese atacante. Si no muere pasa a `HURT` 0.22 s con la animación `hurt` (interrumpe persecución/ataque).
5. **Muerte** (`_kill_creature`): HP 0, agresión off, estado `DYING` 0.55 s con animación `death`; `respawn_t = respawn_time`; `alive = false`. Al terminar `DYING` → `DEAD` se emite la señal `creature_dust(pos, height)` (nube de polvo `assets/fx/poof.png`) y se crea el botín (`_create_loot`). El cadáver se ve `corpse_time` s; en sus últimos `CORPSE_FADE` = 1.2 s se desvanece (`transparency` del sprite y de la etiqueta) y luego se oculta; la bolsa de botín sigue su propio temporizador.
6. **Reaparición** (`_respawn_creature`): al agotarse `respawn_t`, si el número de criaturas vivas de esa especie (`_alive_count(kind)`) es menor que `max_alive`, reaparece en **el primer punto de su spawn** (`points[0]`), con HP lleno, `IDLE`, espera aleatoria 0.8–1.6 s, sin agresión, sin botín asociado, sin transparencia pendiente y con la etiqueta restablecida. Si ya se alcanzó `max_alive`, reintenta en 1 s (evita duplicados).
- Nota: el primer punto del spawn es a la vez el punto de aparición y el primer punto de patrulla.
- La IA de las criaturas no usa navegación ni colisiones: pueden atravesar props o el estanque al perseguir.

### Catálogo de criaturas (`data.json`)

| Clave | Nombre | Rango | PV | Atk | Def | Vel | Agro (m) | Alcance (m) | Cd ataque (s) | Persec. × | Respawn (s) | Cadáver (s) | Máx vivos | Aureus |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| lobo | Lobo salvaje | normal | 26 | 5 | 0 | 2.3 | 5.0 | 1.25 | 1.2 | 1.8 | 18 | 6 | 2 | 1–5 |
| goblin | Goblin saqueador | normal | 34 | 6 | 1 | 2.0 | 5.2 | 1.3 | 1.4 | 1.7 | 20 | 7 | 2 | 3–10 |
| orco | Grendar | normal | 46 | 8 | 2 | 1.7 | 5.5 | 1.35 | 1.5 | 1.7 | 14 | 8 | 1 | 8–20 |
| trol | Brokhar | normal | 90 | 12 | 5 | 1.15 | 5.5 | 1.35 | 1.6 | 1.7 | 35 | 12 | 1 | 15–40 |
| jefe | Rey Trol Korrath | **boss** | 220 | 20 | 8 | 1.0 | 6.5 | 1.5 | 1.8 | 1.6 | 90 | 20 | 1 | 60–100 |

- Nombres visibles: **Grendar** (clave interna `orco`) y **Brokhar** (clave interna `trol`); las claves internas no cambiaron.
- Tamaño visual (`pixel_size`): lobo 0.06, goblin 0.052, orco 0.068, trol 0.082, jefe 0.105. Color de etiqueta: lobo `d6dcea`, goblin `c8e890`, orco `bfe08a`, trol `d8c19a`, jefe `ffcf6a`.
- Hojas: `assets/lobo_sheet.png`, `assets/goblin_sheet.png`, `assets/orc_sheet.png`, `assets/troll_sheet.png` (el jefe reutiliza la hoja del trol a mayor escala y con otra etiqueta/color). Todas 640×256 (20 columnas × 8 filas de 32 px): 14 columnas base + 4 de ataque (14–17) + 2 de golpe (18–19).
- El rango `boss` solo cambia: prefijo “JEFE · ” en la etiqueta y en la ventana de botín, y los valores propios de la tabla (más PV, daño, botín y respawn). No hay habilidades especiales, fases ni ataques en área.

### Spawns (`data.json → spawns`)

| id | Tipo | Espera inicial (s) | Puntos de patrulla (x, z) |
|---|---|---|---|
| lobo_1 | lobo | 1.0 | (21,44) (22,48) (16,51) (14,48) |
| lobo_2 | lobo | 4.0 | (24,57) (27,61) (26,65) (22,68) |
| goblin_1 | goblin | 0.5 | (2,29) (5,31) (3,34) |
| goblin_2 | goblin | 3.0 | (−6,32) (−3,35) (−8,37) |
| orco_1 | orco | 0.0 | (8,32) (20.5,32.5) (21.5,38) (9,36.5) |
| trol_1 | trol | 1.5 | (−20,62) (−12,67) (−2,64) (−1,59) (−9,60.5) |
| jefe_1 | jefe | 2.5 | (12,62) (22,63) (24,67) (14,67) |

Total: 7 criaturas simultáneas como máximo (2 lobos, 2 goblins, 1 orco, 1 trol, 1 jefe). Todos los puntos están en los Campos del Sur (z ≥ 29).

### Tablas de botín (probabilidad por objeto; cantidad mín–máx)

- **Lobo**: piel_lobo 1–3 (0.9), colmillo 1–2 (0.8), hierba_silvestre 1–2 (0.5), hueso 1–2 (0.35), Aureus 1–5.
- **Goblin**: hierba_silvestre 1–2 (0.65), hueso 1–2 (0.55), colmillo 1–1 (0.3), daga (0.3), casco_cuero (0.15), botas_cuero (0.15), Aureus 3–10.
- **Orco**: espada_acero (0.35), amuleto_fuerza (0.3), armadura_cuero (0.4), daga (0.45), casco_cuero (0.35), botas_cuero (0.4), escudo_madera (0.4), anillo_fuerza (0.3), hierba_silvestre 1–2 (0.6), hueso 1–2 (0.4), Aureus 8–20.
- **Trol**: hacha_guerra (0.3), coraza_placas (0.25), amuleto_bosque (0.3), talisman_hierro (0.3), lanza (0.35), mazo (0.35), baston_arcano (0.3), yelmo_hierro (0.3), yelmo_alba (0.25), grebas_placas (0.3), escudo_acero (0.3), escudo_torre (0.25), anillo_vida (0.3), anillo_acero (0.3), hierba_silvestre 1–2 (0.7), hueso 1–2 (0.5), Aureus 15–40.
- **Jefe**: hacha_guerra (0.85), coraza_placas (0.6), escudo_torre (0.55), yelmo_alba (0.55), amuleto_bosque (0.5), anillo_vida (0.5), reliquia_alba 1–2 (1.0), Aureus 60–100.

Cada objeto se sortea de forma independiente (aleatorio con semilla fija `rng.seed = 20261221` al iniciar). Los objetos que no existen en `combat.ITEMS` se ignoran. Aureus se añade a la bolsa como una entrada más con id `"aureus"`.

### Sincronización de criaturas

- El anfitrión envía `s2c_creatures` a 10 Hz con `[id, pos, dir, state, hp, aggro, anim, visible, etiqueta, state_t, transparency]` por criatura.
- Los clientes (`server_driven = true`) no ejecutan IA: interpolan la posición (`lerp` con factor 14), reproducen `idle`/`walk`/`run`/`attack`/`hurt`/`death` según el estado recibido, muestran la etiqueta enviada y replican los efectos: embestida durante `ATTACK` (según `state_t`), destello rojo durante `HURT`, sonido `creature_attack` al entrar en `ATTACK`, desvanecimiento del cadáver (`transparency`) y nube de polvo al pasar de `DYING` a `DEAD`. `hit_creature` devuelve `{hit:false}` en clientes.
- Al conectarse un cliente, el anfitrión le envía estado del mundo, criaturas, botín y jugadores.

---

## 8. Botín temporal (bolsas en el suelo)

### Creación (`life.gd`)

- Al terminar la animación de muerte (`DYING` → `DEAD`) de una criatura se sortea su botín y, si hay al menos un objeto, se crea una bolsa:
  - `id` = `botin_<id_criatura>_<secuencia>`.
  - `pos` = posición del cadáver.
  - `items` = `[{id, qty}]` (incluye `aureus` con su cantidad).
  - `time_left` = `loot_lifetime` (120 s); `warn` = `loot_warning` (20 s); `ownership_left` = `loot_ownership` (30 s).
  - `owner` = `last_attacker` (o el jugador local en un jugador); `owner_name` = nombre del jugador.
  - `participants` = todos los `pid` que hicieron daño (`damage_by`); `share` = `loot_share_participants` (true).
  - `pending` = 0 (reservas en curso en red).
  - Marcador visual: sprite `assets/fx/loot_bag.png` (billboard) + etiqueta “Botín” sobre la bolsa.
- La bolsa es independiente del cadáver: el cadáver desaparece a los `corpse_time` s, pero la bolsa sigue hasta agotar su tiempo o quedar vacía.

### Reglas de propiedad (`can_take(bag_id, pid)`)

- Devuelve `""` si el jugador puede recoger, `"protected"`, `"empty"` o `"gone"`.
- Si `ownership_left <= 0` → libre para todos.
- Si el `pid` es el dueño → puede.
- Si `share` es true y el `pid` está en `participants` → puede (botín compartido entre quienes dañaron a la criatura).
- En cualquier otro caso → `"protected"` durante los primeros 30 s.
- Tras 30 s la bolsa queda libre para cualquiera hasta que caduque (120 s) o se vacíe.

### Caducidad y retirada

- `update_loot` descuenta `time_left` y `ownership_left` cada frame (en clientes el anfitrión manda instantáneas con los tiempos reales).
- Al llegar `time_left` a 0: se borra la bolsa, se libera su marcador, se avisa “El botín de X ha caducado” (al jugador local y por `s2c_notify` a los clientes).
- La bolsa se elimina cuando no le quedan objetos **y** `pending <= 0`: motivo `"empty"` (recogido) o `"expired"`. Al vaciarse se avisa “Botín recogido”.
- La ventana de botín abierta se cierra sola si la bolsa desaparece.

### Ventana BOTÍN (`loot_window.gd`)

- Tamaño 660×452, centrada. Título “BOTÍN”.
- Cabecera: retrato (primer fotograma de la hoja de la criatura, 32×32 ampliado), nombre del monstruo (con prefijo “JEFE · ” si es jefe), caducidad `Caduca en m:ss` (en naranja con “¡Caduca en m:ss!” cuando queda ≤ 20 s; parpadea en rojo por debajo de 10 s), estado de propiedad:
  - “Protegido para <dueño> · N s” + candado + “PROTEGIDO” si el jugador local no puede tomarlo.
  - “Prioridad de <dueño> · N s” si hay ventana de prioridad y el jugador puede tomarlo.
  - “Libre para todos” cuando expiró la propiedad.
- **Valor de venta**: línea “Valor de venta: N Aureus” (`loot_value` = suma de `sell_price × cantidad` de cada entrada; los Aureus no suman).
- **Rejilla de botín**: 5 columnas × 3 filas (15 slots) con icono, cantidad `xN`, número de atajo 1–15 en la esquina y estado bloqueado (oscurecido + candado) si está protegido. Contador “OBJETOS n / 15”. Si la bolsa tiene más de 15 entradas, las extra no se dibujan ni se pueden pulsar individualmente (sí las recoge TOMAR TODO).
- **Mochila** (derecha): rejilla 7×5 con iconos y cantidades de `combat.bag_entries()` (sin objetos equipados). Contador “MOCHILA n / 35” con `inventory.size()`.
- **Monedero**: icono de Aureus + saldo del jugador.
- **Hover**: al pasar el cursor por una casilla se marca más su fondo; al pasar por TOMAR TODO el botón se ilumina.
- **Tooltip** al pasar el cursor o mientras se arrastra: nombre (con `xN` si cantidad > 1), tipo (Arma, Escudo, Cabeza, Amuleto, Armadura, Anillo, Botas, Material, Tesoro o Moneda), bonus (`+N ataque`, `+N defensa`, `+N PV`, `0.55 s`, `alcance 2.2 m`), descripción, precio de compra en Aureus y “(venta N)” con el precio de venta. Para Aureus: “Moneda oficial de Aetherion. Se guarda en el monedero.”
- **Botones**: “TOMAR TODO” (activo solo si hay objetos y no está protegido; muestra “(N)” con las entradas que se pueden recoger (`takeable_count`: los Aureus siempre cuentan, los objetos solo si caben en la mochila) o “MOCHILA LLENA” si N = 0) y “CERRAR”. Textos de ayuda: “Clic: recoger objeto” y “Arrastra un objeto a la mochila”.
- **Interacción**:
  - Clic simple en un slot → `request_loot_take(bag_id, índice)`: recoge esa entrada completa (toda la pila).
  - Arrastrar un slot y soltarlo sobre el área de la mochila → recoge esa entrada (solo si se suelta dentro; soltar fuera no hace nada). El resaltado de la mochila se ilumina al arrastrar encima.
  - TOMAR TODO → `request_loot_take_all(bag_id)`.
  - Cerrar / Escape / X → cierra la ventana. Abrir otra cosa (ventana de personaje) también la cierra.
- **Abrir botín**: `X` abre la bolsa con objetos más cercana dentro de `loot_reach` (3.2 m); si no hay, aviso “No hay botín cerca”. Clic izquierdo en el mundo (sin ventanas abiertas) abre la bolsa cuyo punto (posición + 0.75 m de altura) esté a menos de 54 px del cursor. Al abrir se comprueba distancia ≤ `loot_reach + 0.75` (3.95 m); si no: “Estás demasiado lejos del botín”. Solo se puede abrir si el personaje está `ALIVE`.

### Recogida (un jugador / anfitrión local: `_local_take`)

1. Comprueba bolsa, índice, acceso (`protected` → aviso “Botín protegido para X (N s)”) y distancia ≤ 3.95 m.
2. Si la entrada es `aureus`: se retira toda la cantidad de la bolsa, se suma al monedero (`add_aureus(qty, "botin")`) y se avisa “Obtienes N Aureus (Total: T)”; ocupa una entrada de la bolsa, no un espacio de la mochila.
3. Si es un objeto: `moved = combat.receive_item(id, qty)`.
   - `moved == qty`: se retira de la bolsa y se avisa “Obtienes Nombre” o “Obtienes Nombre xN”.
   - `0 < moved < qty`: se retira solo lo recogido; queda el resto en la bolsa; aviso “Inventario lleno: recoges M de N”.
   - `moved == 0`: no se toca la bolsa; aviso “Inventario lleno: el objeto sigue en el botín”.
4. Si la bolsa queda vacía y sin reservas, se elimina y se avisa “Botín recogido”.

### TOMAR TODO (`request_loot_take_all`)

- Comprueba acceso y distancia igual que la recogida individual.
- Copia la lista de entradas y recorre todas:
  - Aureus → pasa íntegro al monedero (cuenta como 1 objeto recogido).
  - Objeto → `receive_item`; si entra todo, se retira de la bolsa y cuenta como 1; si entra solo parte, se retira lo que entró y cuenta como 1 recogido + 1 “restante”; si no entra nada, queda en la bolsa y cuenta como restante.
- Aviso agregado (`_notify_take_all_result`; el Aureus no se cuenta como objeto): “Recoges X objeto(s) y N Aureus.” / “Recoges X objeto(s).” / “Recoges N Aureus.”; si queda algo: “Inventario lleno: queda 1 objeto en el botín” o “Inventario lleno: quedan Y objetos en el botín”; si no cabe nada: “Inventario lleno: no cabe nada más en la mochila”.
- No hay auto-botín: todo se recoge manualmente desde esta ventana.

### Botín en red (anfitrión autoritativo)

- El anfitrión manda `s2c_loot_sync` (instantánea de bolsas: id, criatura, nombre, rango, hoja, pos, items, tiempos, dueño, participantes; el marcador no viaja) al crear/cambiar botín y cada 0.5 s (cada 5 ticks), y `s2c_loot_removed(bag_id, reason)`.
- Cliente al abrir una entrada envía `c2s_loot_take(bag_id, item_id)` (por id, no por índice). El anfitrión `_host_validate_and_take(pid, bag_id, item_id)` valida:
  1. Que el `pid` tenga vitales registrados y esté `ALIVE`.
  2. `can_take(bag_id, pid)`: si `protected` → `s2c_notify` “Botín protegido…” + `s2c_loot_denied`; si está vacío/borrado → `s2c_loot_denied`.
  3. Distancia entre la posición del jugador en `net_states[pid]` y la bolsa ≤ `loot_reach + 1.0` (4.2 m); si no → “Estás demasiado lejos del botín” + denegado.
  4. Que exista una entrada con ese `item_id` (la primera); si no → denegado.
  5. **Aureus**: retira de la bolsa y suma al monedero del cliente en el anfitrión (`v["wallet"]`), envía `s2c_wallet(balance, earned, spent)`; borra la bolsa si queda vacía. No usa reserva.
  6. **Objeto**: lo retira de la bolsa y lo **reserva** (`pending += 1`, `pending_pickups[pickup_id] = {pid, bag_id, item_id, qty, index}`); envía `s2c_loot_grant(pickup_id, item_id, qty)`; difunde `s2c_loot_sync`.
- Cliente al recibir `s2c_loot_grant`: `moved = combat.receive_item(item_id, qty)`; avisos de obtenido / inventario lleno / parcial; responde `c2s_loot_result(pickup_id, moved)`.
- Anfitrión al recibir `c2s_loot_result`: comprueba que la reserva es de ese cliente; si `moved < qty`, devuelve `qty − moved` a la bolsa (`bag_put`, en su índice original o sumando a la misma pila); reduce `pending`; borra la bolsa si queda vacía y sin reservas; difunde `s2c_loot_sync`.
- Si un cliente se desconecta con reservas pendientes, el anfitrión le devuelve los objetos a la bolsa (rollback) y actualiza el botín.
- Mientras una bolsa tenga `pending > 0` no se borra aunque no tenga objetos visibles (para no cerrar la ventana del cliente durante la reserva); la instantánea la incluye.
- TOMAR TODO en cliente: envía un `c2s_loot_take` por cada entrada (`loot_batch` con `pending = nº de entradas`, `t = 4 s`). Cada `s2c_loot_grant` / `s2c_loot_denied` / `s2c_wallet` con incremento descuenta el contador; cuando llega a 0 (o a los 4 s) muestra el aviso agregado. Si el servidor deniega, cuenta como “restante”.
- No se pueden duplicar recogidas: el objeto sale de la bolsa en el anfitrión antes de concederlo y solo se concede una vez por `pickup_id`; las reservas huérfanas se devuelven.

---

## 9. Economía: Aureus

- **Moneda**: Aureus (nombre y plural iguales en `data.json`). Icono `assets/ui/icon_aureus.png`. Visible en el HUD (tarjeta de estado), en la ventana de botín (monedero + tooltip) y en la ventana de personaje (cabecera de la mochila).
- **Monedero separado** (`combat.gd`): `aureus` (saldo), `aureus_earned` (ganado acumulado), `aureus_spent` (gastado acumulado). No ocupa espacios de inventario. Señal `wallet_changed(balance, delta, reason)`.
- Saldo inicial: `starting_aureus = 0`.
- **Entrada**: solo mediante `add_aureus` (botín de Aureus, venta, o `set_wallet` desde el servidor). Un jugador de red recibe su monedero por `s2c_wallet` con valores del anfitrión; `set_wallet` fija saldo/ganado/gastado y emite el cambio.
- **Salida**: `spend_aureus` (requiere saldo suficiente).
- **Recompensas por criatura**: rango `Aureus` en `data.json` (ver tabla de criaturas); se sortea al morir la criatura y se añade como entrada `aureus` en su bolsa; se recoge manualmente en la ventana de botín.
- **Precios**: tabla `economy.prices` en `data.json` (ver catálogo). `price_of(id)` los lee; `sell_price(id) = floor(precio × 0.4)` (`sell_ratio`).
- **Compra y venta en la tienda de NPC** (Herrería de Torvald, ver sección 9 bis):
  - `buy_item(id, qty)` valida: cantidad > 0, objeto existe, precio > 0, que quepa en el inventario (`can_receive_amount`) y que haya saldo; gasta, entrega y, si fallara la entrega, reembolsa.
  - `sell_item(id, qty)` valida cantidad y existencia en el inventario (no vende lo equipado), quita el objeto y suma `sell_price × qty` (40 % del precio).
  - `can_afford(amount)`, `stack_count(id)`, `has_item(id)`, `can_receive_amount(id, qty)`.
- **En red**: el anfitrión lleva un monedero por cliente (`peer_vitals[pid].wallet = {balance, earned, spent}`); al unirse un cliente se le envía saldo 0. El monedero cambia por el botín, las recompensas de misión, la tienda (el anfitrión envía `s2c_wallet` o el monedero dentro de `s2c_shop_buy`/`s2c_shop_sell`) y el comercio seguro entre jugadores (sección 9 sexies), que mueve Aureus del monedero sin tocar `aureus_earned`/`aureus_spent`.

---

## 9 bis. NPC, diálogos, misiones y tiendas (Fase 3)

### NPC (`data.json → npcs`, `town.gd → build_named_npcs`)

| id | Nombre | Título | Hoja | Posición | Papel |
|---|---|---|---|---|---|
| `torvald` | Torvald | Herrero de Aldea Alba | `villager_red` | `[3.8, 2.8]` (junto a la fuente) | Diálogo, misión `caza_grendar`, tienda `herreria` |
| `maren` | Maren | Cronista de Aldea Alba | `villager_purple` | `[3.4, 10.2]` | Diálogo e historias de Grendar y Brokhar |

- Son NPC fijos (no caminan ni tienen horario), con bloqueo circular de 0.42 m en `town.blocked()` y etiqueta `Label3D` sobre la cabeza con `Nombre · Herrero` / `Nombre · Cronista` (34 px, `pixel_size` 0.0062, y = 2.2).
- `town.npcs_named[id] = {id, node, sprite, label, pos, def}`.
- Alcance de conversación: `TALK_REACH = 3.0` m (el HUD muestra "Enter o clic: hablar con <Nombre>, <Título>" cuando `nearest_npc()` lo detecta). El clic sobre el NPC usa un radio de 54 px en pantalla (`try_click_npc`).

### Diálogo (`game/npc_window.gd`, `preview.gd`)

- Se abre con Enter (`interact_npc()`) o clic sobre el NPC (`try_click_npc`); `talk_npc_id` guarda el NPC activo. Suena `loot_open`.
- Opciones según el NPC y el estado de la misión:
  - Torvald: `quest_offer` ("Misión: La amenaza de Grendar") si está sin aceptar, `quest_active` (recordatorio) si está en curso, o `quest_claim` ("Entregar misión: La amenaza de Grendar (+60 Aureus)") si está lista; `lore` ("¿Qué sabes de Grendar y Brokhar?"); `shop` ("Comprar y vender"); `bye` ("Adiós").
  - Maren: `story_grendar`, `story_brokhar`, `bye`; dentro de una historia, `back` ("Volver") y `bye`.
- `show_dialogue_node(node)` rellena cuerpo y opciones (saludo, oferta, misión activa/lista/entregada, historia, tienda, adiós); `dialogue_choose(option_id)` ejecuta la opción; `close_talk()` cierra y limpia `talk_npc_id`/`shop_npc_id`.
- Cierre: Esc, X, clic en Adiós, alejarse > 4 m, morir o abrir botín/personaje.

### Misión "La amenaza de Grendar" (`game/quests.gd`, `data.json → quests`)

- Definición: `title` "La amenaza de Grendar", `npc` `torvald`, `kind` `orco`, `need` 1, `reward_aureus` 60, textos `offer`, `active`, `ready`, `claimed`.
- Estados: `none` → `active` (aceptar con Torvald) → `done` (entregar). `accept(id)`, `add_kill(kind)`, `kills(id)`, `need(id)`, `is_ready(id)`, `turn_in(id)`, `export_state()`, `apply_state(state)`.
- Cada derrota de una criatura del tipo pedido (`_quest_kill`, llamada desde `_after_hit` y desde el golpe validado del anfitrión) suma 1 hasta `need` y avisa "Misión: La amenaza de Grendar (1/1). Vuelve con Torvald".
- Entregar: `claim_quest(qid)` comprueba `is_ready`; en un jugador o anfitrión llama a `turn_in`, abona la recompensa con `combat.add_aureus(reward, "mision:<id>")` y avisa "Misión completada: … (+60 Aureus)" (suenan `take_all` y `aureus`). Si no está lista, suena `error` y avisa el progreso.
- La misión no se puede repetir en la misma partida: al entregarla queda en `done`. No se guarda al cerrar.

### Tienda "Herrería de Torvald" (`game/shop_window.gd`, `data.json → shops`)

- `shops.herreria = {name: "Herrería de Torvald", items: [daga, espada_hierro, lanza, espada_acero, casco_cuero, escudo_madera, armadura_cuero, hierba_silvestre]}`.
- Se abre desde la opción `shop` del diálogo (`open_shop_for(npc_id)`), que cierra el diálogo y abre la tienda con `shop_npc_id = npc_id`; suena `loot_open`. Aureus y mochila se muestran en la cabecera.
- **COMPRAR**: 8 filas con icono, nombre y precio; clic = `request_shop_buy(item_id)` (1 unidad). Valida que el objeto esté en el stock, el precio, el saldo ("No tienes Aureus suficientes") y el hueco ("Mochila llena: no cabe …"); después `combat.buy_item(item_id, 1)`, aviso "Compras <objeto> por N Aureus (Total: T)" y sonido `aureus`.
- **VENDER · MOCHILA**: lista `sell_items()` = entradas de `combat.bag_entries()` con `sell_price > 0` (excluye lo equipado; los objetos sin precio no aparecen); 8 filas por página con botones `<`/`>` y rueda del ratón; clic = `request_shop_sell(item_id)` (1 unidad): `combat.sell_item(item_id, 1)`, aviso "Vendes <objeto> por N Aureus (Total: T)", sonido `aureus`.
- Detalle al pasar el cursor (pie de la ventana): nombre, bonus, descripción del objeto o "precio de venta" para materiales; CERRAR o Esc/X cierran. Si el jugador se aleja > 3.75 m (`TALK_REACH + 0.75`), se cierra con aviso "Estás demasiado lejos del mercader".

### En red (anfitrión autoritativo)

- Misiones: `quests_remote[pid]` guarda el estado de cada cliente. `c2s_quest(action, qid)` (`accept`/`claim`) valida remitente, estado `ALIVE`, cercanía al NPC de la misión (≤ 3.75 m) y estado actual; cambiar de estado o entregar envía `s2c_quest` (y `s2c_wallet` + `s2c_notify` al cobrar). El cliente aplica el estado con `quests.apply_state()`; aceptar es inmediato en local y se revierte si el anfitrión rechaza. `_quest_kill` en el anfitrión suma el progreso al cliente que dio el golpe letal y avisa con `s2c_notify`.
- Compra: `c2s_shop_buy(item_id)` valida remitente, `ALIVE`, cercanía a un NPC con tienda (≤ 3.75 m), stock y saldo; cobra en `peer_vitals[pid].wallet`, reserva en `pending_buys[buy_seq]` y envía `s2c_shop_buy(seq, item_id, balance, earned, spent)`. El cliente fija el monedero, recibe el objeto y confirma con `c2s_shop_buy_result(seq, moved)`; si no cupo (`moved == 0`), el anfitrión reembolsa y avisa "Mochila llena: compra reembolsada".
- Venta: `c2s_shop_sell(item_id)` valida remitente, `ALIVE`, cercanía a un NPC con tienda, precio de venta > 0 y que el objeto esté en el espejo de mochila del cliente (`remote_bags[pid]`; si no, avisa "No tienes ese objeto en la mochila" y no abona nada); abona el 40 % en el monedero del cliente y envía `s2c_shop_sell(item_id, gain, balance, earned, spent)`; el cliente quita el objeto de la mochila al recibirlo.
- Espejo de mochila (`remote_bags`): diccionario por cliente (`id → cantidad`) con lo que el anfitrión le ha entregado (botín confirmado en `c2s_loot_result`, compras confirmadas en `c2s_shop_buy_result`) menos lo vendido. No conoce los objetos equipados por el cliente. Al desconectarse un cliente se borran `quests_remote[pid]`, sus `pending_buys` y `remote_bags[pid]`.
- Limitación de red: como el espejo no distingue objetos equipados, un cliente modificado podría vender una vez un objeto equipado que hubiera obtenido sin perderlo (la interfaz nunca ofrece lo equipado).

---

## 9 ter. Experiencia y niveles (Fase 4)

### Datos (`data.json → progression` y `xp` por criatura)

- `progression`: `max_level` 10, `xp_base` 100, `xp_growth` 1.5, `hp_per_level` 10, `atk_per_level` 1, `def_per_level` 1.
- XP por criatura (`creatures[kind].xp`): lobo 12, goblin 18, Grendar (`orco`) 35, Brokhar (`trol`) 70, Rey Trol Korrath (`jefe`) 180.
- `game_data.gd`: `progression()`, `progression_value(key, fallback)`, `max_level()`, `xp_to_next(level)` = `round(xp_base × xp_growth^(level−1))` (0 en el nivel máximo; 100, 150, 225, 337…), `creature_xp(kind)`.

### Reglas (`combat.gd`)

- `level` (empieza en 1) y `xp` (empieza en 0). `xp_to_next()` da la XP que falta para el siguiente nivel.
- `add_xp(amount)`: suma la XP; mientras `xp >= xp_to_next()` y `level < max_level` sube de nivel y resta la XP necesaria (puede subir varios niveles de golpe); al llegar al nivel máximo la XP queda en 0 y no se acumula más. Devuelve `{gained, levels, old_level, new_level, xp}`; si sube, llama a `recalc()` y emite `leveled_up(old_level, new_level)`.
- Bonificación: `level_bonus_hp/atk/def() = (level − 1) × per_level`; `recalc()` la suma a `BASE_HP`/`BASE_ATK`/`BASE_DEF` antes del equipo (conserva la proporción de vida). `level_gain_text(levels)` = “+10 PV, +1 ataque, +1 defensa” × niveles.
- `set_progress(level, xp)`: aplica el nivel y la XP validados por el anfitrión (clientes) y llama a `recalc()`.
- `progress_text()`: “Nivel N · XP x/y” o “Nivel N (máximo)”.
- `_kill_xp(res)` (preview) devuelve la XP de la criatura del golpe letal; `_award_xp(attacker_pid, res)` la entrega solo al golpe final.

### Avisos y ventana (`levelup_window.gd`, `preview.gd`)

- Aviso de derrota propia: “Derrotas a X (+N XP). Su botín queda en el suelo” (también en clientes con `s2c_hit`).
- Al subir de nivel: suenan `take_all` y `pickup`, aviso “¡Subes a nivel N! +10 PV, +1 ataque, +1 defensa” y se abre `levelup_window.gd` (“SUBIDA DE NIVEL”, “¡Nivel N!”, filas PV máximos/Ataque/Defensa con lo ganado, “XP para el nivel N+1: x / y” o “Nivel máximo alcanzado” y botón Continuar).
- La ventana no bloquea el juego (`any_modal_open()` no la incluye): se cierra sola a los 5 s (`LEVELUP_SHOW_TIME`), con Enter, Esc o E, o con clic en Continuar o dentro del panel (`on_press`). Los clics fuera del panel siguen funcionando normal.
- HUD: la tarjeta de estado añade nivel, XP y barra fina de XP. Ventana de personaje: “Nivel N · XP x/y” arriba a la derecha.

### En red (anfitrión autoritativo)

- La XP solo se concede por muertes que el anfitrión ya valida (`c2s_attack` → `_after_hit`); también el anfitrión gana su propia XP al matar.
- `progress_remote[pid] = {level, xp}` guarda el nivel y la XP de cada cliente (se crea al unirse y se borra en `on_peer_left`). Al cambiar, el anfitrión envía `s2c_progress(level, xp)`; el cliente aplica `combat.set_progress` y, si el nivel sube, abre la ventana y avisa. El cliente nunca suma XP por su cuenta.
- Las estadísticas del cliente (incluida la bonificación de nivel) viajan en `c2s_state → stats` con los topes existentes (`hp_max` ≤ 100000, `atk` ≤ 1000, `def` ≤ 1000).

---

## 9 quater. Guardado persistente (Fase 5)

- `game/sqlite_store.gd` (RefCounted estático, nuevo): códec SQLite 3 propio, sin JSON ni bibliotecas externas. Escribe la cabecera de 100 bytes, `sqlite_master` en la página 1, tablas rowid con páginas hoja (0x0D) e interiores (0x05), registros con varints y celdas con desbordamiento; páginas de 4096 bytes. `write_file(path, schema, tables)` arma la base completa en `<archivo>.tmp` y la renombra; `read_file(path, schema)` valida cabecera, codificación UTF-8, `sqlite_master`, páginas y esquema, y devuelve `{"ok", "tables"}`. Esquema: `[{"name", "columns", "sql"}]`.
- `game/game_db.gd` (nuevo, Fase A): esquema SQLite v2 compartido con `schema_version` y `MIGRATIONS` numeradas (1 `base_local`, 2 `auth_characters_security`), migración de bases antiguas de 5/6 tablas (archiva las viejas cuentas SHA-256 en `legacy_accounts`), escritura atómica y `backup_daily` con rotación de 7 copias. `game/save_game.gd` (RefCounted estático): `VERSION = 1`, `DEFAULT_PROFILE = "viajero"`, `PROFILE_MAX = 32`, `DB_FILE = "aetherion.db"`, `LOOK_KEYS`; variables estáticas `disabled` y `override_dir`; los perfiles se leen/escriben con `GameDB` (las cuentas viven en `game/auth_store.gd`).
- `save_dir()`: `override_dir` si está definido; si no, `AETHERION_SAVE_DIR`; si no, `user://saves`. `profile_slug(name)`: pasa a minúsculas y deja solo `[a-z0-9_-]` (vacío → `viajero`, máximo 32). `db_path() = save_dir()/aetherion.db`: una base SQLite por carpeta, compartida por todos los perfiles.
- Tablas v2 (Fase A): `schema_version(version, applied_at)`, `meta`, `profiles`, `inventory`, `equipped`, `quests`, `legacy_accounts(account, pass_salt, pass_hash, name, created_at)`, `accounts(id, username, password_hash, salt, iterations, recovery_hash, recovery_salt, created_at, last_login, failed_attempts, locked_until, banned)`, `characters(id, account_id, name, appearance_json, created_at, last_played, play_time_seconds, intro_seen, tutorial_state, tutorial_step, pos_x, pos_y, pos_z, hp, aureus_balance, aureus_total_earned, aureus_total_spent, inventory_json, equipment_json)` y `security_log(id, time, event, account_id, peer_ip, detail)`. Las bases antiguas se migran automáticamente; las cuentas y el login por PBKDF2 están en la sección 9 septies.
- `exists` (hay fila en `profiles`), `read` (devuelve `{}` si falta la base, está corrupta o no es SQLite, el perfil no existe o la versión no coincide), `write` (crea o reemplaza solo las filas de ese perfil conservando los demás; guarda en temporal y renombra), `delete` (borra solo las filas del perfil; `false` si no existe).
- `collect(combat, quests, look, name)`: instantánea con `version`, `name`, `saved_at`, `level`, `xp`, `kills`, `aureus`, `aureus_earned`, `aureus_spent`, `inventory`, `equipped`, `look` y `quests` (`export_state`). No guarda la posición en el mundo.
- `apply(data, combat, quests)`: valida la versión y sanea todo: `set_progress` (nivel 1–`max_level`, XP del tramo), derrotas ≥ 0, inventario solo con ids de `ITEMS` (pilas con tope `stack`, máximo 35 entradas, `_add_stack` fusiona), equipo solo en ranuras de `SLOTS` con el objeto en el inventario y sin repetir id (`can_equip`), `recalc()`, vida llena, monedero ≥ 0 con `set_wallet`, y misiones solo con ids de `data.json → quests`, estado `none/active/done` y derrotas limitadas a 0..`need` (`_sanitize_quests`). Devuelve `true` si aplicó.
- Integración en `preview.gd`: `AUTOSAVE_INTERVAL = 10.0`; `save_profile_name` (slug de `net_name`), `save_env_off`, `autosave_t`; `saves_enabled()` es verdadero en un jugador y anfitrión (nunca en `--join`, ni con `SaveGame.disabled`, ni con `AETHERION_NO_SAVE=1`).
- Al arrancar (`_ready`, después de `start_network()`): si hay guardado, `load_profile()` aplica el estado, valida el aspecto con `_apply_save_look` contra las listas `LOOK_OUTFIT_NAMES`, `LOOK_CLOTHES_NAMES`, `LOOK_HAIR_NAMES`, `LOOK_HAIR_COLOR_NAMES`, `LOOK_MASK_NAMES` y `LOOK_MOUNT_NAMES` (valores desconocidos se ignoran), reconstruye el sprite (`rebuild_look`), deja la vida llena y `ALIVE`, y avisa "Partida cargada: Nombre · Nivel N · N Aureus".
- `save_now()` guarda el perfil actual; se llama cada 10 s en `_physics_process`, al salir del árbol (`_exit_tree`) y al cerrar la ventana (`NOTIFICATION_WM_CLOSE_REQUEST`).
- El panel de ambiente del HUD muestra "• Guardado: <perfil>" o "• Guardado: no".
- En red: un jugador y el anfitrión usan la base local para su perfil; el anfitrión/servidor guarda además los perfiles de los clientes con cuenta (`acc_<cuenta>`) en la misma base; los clientes no leen ni escriben la base local. En modo dedicado no se guarda perfil local de jugador, solo las cuentas de los clientes.

---

## 9 quinquies. Chat, grupos y validación de movimiento (Fase 5)

### Chat (`game/chat_window.gd`)

- `chat_log` guarda las últimas `CHAT_HISTORY = 40` entradas `{channel, pid, name, text}` (canal `all` o `group`). `CHAT_MAX_LEN = 140`; `sanitize_chat_text` cambia caracteres de control por espacios y recorta; `CHAT_MIN_INTERVAL_MS = 350` limita la frecuencia por cliente.
- `send_chat(raw)`: recorta el texto; si empieza por `/g ` (sin distinguir mayúsculas) usa el canal de grupo; vacío → no envía. En un jugador registra el mensaje en local; el anfitrión llama a `_host_chat`; el cliente envía `c2s_chat(channel, text)`.
- `_host_chat(pid, channel, raw)`: aplica frecuencia (salvo al anfitrión), sanea, toma el nombre de `peer_vitals` (nunca del cliente), exige grupo para el canal `group` y reparte `s2c_chat`: el global a todos los peers y a `chat_log`; el de grupo solo a los miembros (`_group_member_pids`). Si el cliente no está en un grupo, `send_chat` avisa "No estás en un grupo".
- `c2s_chat(channel, text)` valida que el remitente exista en `peer_vitals` y que el canal sea `all` o `group`. `s2c_chat(channel, pid, from_name, text)` valida el canal, sanea y añade a `chat_log`.
- Ventana `ChatWindow`: registro abajo a la izquierda con las últimas 8 líneas envueltas (global en crema, grupo en cian, prefijo `[Grupo]`) y campo `LineEdit` debajo; `open_input()`, `close_input()`, `is_open()`, `set_text(t)`, `submit()`; `Y` abre (cierra la ventana de grupo si estaba abierta), `Enter` envía, `Esc` cierra.

### Grupos (`game/group_window.gd`)

- Autoridad del anfitrión: `groups = {gid: {leader, members}}`, `peer_group`, `group_invites` (caducan a los `GROUP_INVITE_MS = 15000` ms), `group_seq`, `GROUP_MAX = 4`.
- Acciones por `group_do(action, target)` → `c2s_group` → `_host_group_action(pid, action, target)`: `invite` (no a sí mismo, destino existente y libre, grupo destinatario no lleno; guarda invitación, avisa al emisor y al destinatario), `accept` (crea el grupo y hace líder al invitador si aún no tenía; une al destino; comprueba tope de 4), `decline` (borra la invitación y avisa al invitador) y `leave` (`_host_group_remove`).
- `_host_group_remove`: si quedan 1 o menos miembros, disuelve el grupo y avisa "El grupo se ha disuelto"; si se va el líder, el siguiente miembro pasa a líder ("Ahora lideras el grupo"); avisa "X ha salido del grupo".
- `_host_group_forget(pid)` (en `on_peer_left`): borra sus invitaciones (enviadas o recibidas) y lo saca del grupo. `chat_last_ms`, `peer_move`, `peer_grace`, `move_rejects` también se borran al desconectar.
- Estado enviado con `s2c_group({"groups", "peer_group", "names", "invite"})` tras cada cambio (`_host_group_sync`, que además caduca invitaciones vencidas o de jugadores ausentes). El cliente guarda el espejo `group_view`, avisa una sola vez "Invitación de grupo de X · pulsa P para responder" al aparecer una invitación nueva de otro emisor y usa `my_group_members()` (`[{pid, name, leader}]`), `group_players()` (`[{pid, name, status}]` con `free/same/other`), `group_pending_invite()`, `group_do()` y `group_max()`.
- Ventana `GroupWindow` (panel 600×590): "TU GRUPO (n/4)" con miembros y ★ en el líder (o "Sin grupo"); fila de invitación con Aceptar y Rechazar; lista JUGADORES con botón Invitar, "En tu grupo" u "Otro grupo"; botones Salir del grupo y Cerrar. `P` abre/cierra, `Esc` cierra; `action_rect(id, pid)` y `on_press(pos)` resuelven los clics. El HUD añade la línea "Grupo: N jugadores" cuando estás en un grupo y los controles "Y: chat · P: grupo".

### Validación de movimiento en el anfitrión

- Constantes: `NET_MAX_SPEED = 12.5` m/s, `NET_MOVE_MARGIN = 0.75` m, `NET_LAG_CREDIT = 0.35` s y `NET_WARP_GRACE_MS = 600` ms.
- `_valid_peer_pos(pos)`: coordenadas finitas, `|y| ≤ 200`, `ground(x, z, y)` no infinito y `town.blocked(x, z)` falso (si existe el pueblo).
- `_host_accept_position(pid, pos, state_code)` (desde `c2s_state`): si es el primer estado, acepta si es válido; si no, manda al cliente a su punto de reaparición con `s2c_pos_correct(home, false)`. Si `state_code != "ALIVE"`, conserva la última posición válida. Con `ALIVE`: desplazamiento horizontal permitido = `NET_MAX_SPEED × tiempo_transcurrido + NET_MOVE_MARGIN`, con el tiempo limitado a `NET_LAG_CREDIT` (crédito de retraso); si el punto es válido y cabe, lo acepta; si no, conserva la última posición válida, suma `move_rejects[pid]` y envía `s2c_pos_correct(prev, true)` (el cliente avisa "Posición corregida por el anfitrión").
- `peer_grace[pid]`: tras un teletransporte ordenado por el anfitrión se ignoran durante 600 ms los estados en vuelo; se admite un estado válido si no se aleja más de `NET_MOVE_MARGIN` de la posición nueva.
- `host_teleport_peer(pid, pos)`: teletransporte autoritativo (reaparición, `R`/`N` de clientes y pruebas). Si `pos` no es válida usa el punto de reaparición; fija `peer_move`, la gracia, `net_states[pid]["pos"]` y el actor remoto; envía `s2c_pos_correct(pos, false)` sin aviso.
- `c2s_warp(index)`: valida remitente con `peer_vitals`, estado `ALIVE` e índice dentro de `world.spots`; llama a `host_teleport_peer` en el punto de aparición. En un cliente, `R` y `N` piden `c2s_warp` en vez de teletransportarse en local; en un jugador o anfitrión `warp(index)` sigue siendo local.
- Límite conocido: se valida velocidad y punto de llegada, no la trayectoria intermedia (un cliente podría cruzar props con pasos pequeños) ni las estadísticas declaradas.

---

## 9 sexies. Cuentas de cliente, comercio seguro y servidor dedicado (Fase 5)

### Cuentas de cliente (`game/save_game.gd`, `game/preview.gd`)

> **Actualizado en la Fase A (22/12/2026):** el login SHA-256 y `c2s_login`/`s2c_login` descritos en esta subsección fueron sustituidos por PBKDF2 y `c2s_auth_*` (ver sección 9 septies). Se conserva el texto como historial de la Fase 5.

- Tabla `accounts(account, pass_salt, pass_hash, name, created_at)` en la misma base SQLite (`user://saves/aetherion.db` o la carpeta de `AETHERION_SAVE_DIR`). La contraseña se guardaba como SHA-256 con sal aleatoria, nunca en claro (sustituido por PBKDF2 en la Fase A).
- Reglas (`account_slug`): cuenta de 3 a 24 caracteres `[a-z0-9_-]` (`ACCOUNT_MIN_NAME = 3`, `ACCOUNT_MAX_NAME = 24`); contraseña de 4 a 64 (`ACCOUNT_MIN_PASS = 4`, `ACCOUNT_MAX_PASS = 64`). Perfil asociado: `account_profile(account)` = `acc_<cuenta>` en las tablas de perfiles.
- API: `account_exists(account)`, `account_create(account, password, display_name = "")`, `account_auth(account, password, auto_create = false, display_name = "")` (valida o, con `auto_create`, crea la cuenta si no existe; devuelve `{ok, error, account, profile, name, created}` con errores como «Contraseña incorrecta» o «Esa cuenta ya existe»), `account_remove(account)` y `account_hash(salt, password)`.
- Cliente: flags `--user <cuenta>` y `--pass <clave>` junto a `--join`; al conectarse envía `c2s_login(user, password, display_name)` y repite cada 0,75 s mientras `account_state == "pending"`; `s2c_login(ok, error, display_name, data, created)` aplica el perfil con `SaveGame.apply` + `_apply_save_look` + `rebuild_look`, deja la vida llena y avisa «Cuenta creada: <cuenta> · <nombre>» o «Sesión iniciada: <cuenta> · Nivel N · N Aureus»; si falla, avisa «Cuenta rechazada: <motivo>». El HUD muestra «Cuenta: <cuenta>».
- Anfitrión/servidor (`accounts_enabled()`: modo anfitrión con guardado activo, también en servidor dedicado): comprueba formato, rechaza con «La cuenta ya está conectada» si otro cliente ya usa la cuenta, valida/autocrea con `SaveGame.account_auth(..., true, display_name)` y, si la cuenta es nueva, crea el perfil inicial (nivel 1, `Combat.START_ITEMS`, equipo por defecto) o lee `acc_<cuenta>`. `_host_account_apply` carga en el estado autoritativo el nombre, el monedero, `progress_remote {level, xp, kills}`, `remote_bags`, `equipped` y `quests_remote`.
- Persistencia: `_host_account_profile_data(pid)` reconstruye el perfil desde el estado autoritativo (incluye aspecto `look_from_code`, equipo, mochila, monedero, misiones, nivel, XP y derrotas). `_host_save_account(pid)` guarda al desconectarse (`on_peer_left`) y `_host_save_accounts()` en el autoguardado de cada 10 s, en `_exit_tree` y al cerrar la ventana. Sin `--user` se juega como invitado sin persistencia. El anfitrión con `--name` sigue teniendo su propio perfil local.

### Fase A: autenticación y base versionada (`game/game_db.gd`, `game/auth_store.gd`, `game/preview.gd`)

- **Esquema y migraciones**: `schema_version(version, applied_at)` registra las migraciones 1 (`base_local`) y 2 (`auth_characters_security`). Las bases antiguas de 5 tablas o 6 con la vieja `accounts` SHA-256 se migran al abrirse: se conservan `meta/profiles/inventory/equipped/quests`, las cuentas viejas pasan a `legacy_accounts` y se crean `accounts`, `characters` y `security_log`. Al entrar una cuenta antigua (SHA-256 + sal) se verifica su hash, se migra a PBKDF2 y recibe una clave de recuperación nueva.
- **Consultas y guardado**: filtros y valores enlazados como datos (`find_row`, `find_rows`, `insert_row`, `update_rows`, `delete_rows`), nunca texto del jugador concatenado; unicidad y claves foráneas validadas en la aplicación (el códec `sqlite_store.gd` no es un motor SQL). Cada guardado reescribe la base completa en un temporal y la renombra (transacción atómica); antes se hace la copia diaria en `<carpeta>/backups/aetherion-AAAA-MM-DD.db` y se conservan 7 copias. La base v2 añade REAL (serial 7) y BOOL (serial 8/9) al códec.
- **Contraseñas**: PBKDF2-HMAC-SHA256 con `Crypto.hmac_digest`, sal aleatoria única de 16 bytes por cuenta y clave de recuperación; iteraciones calibradas para ~200 ms en el anfitrión (54 000 en este equipo, ~183 ms) y guardadas en cada fila para poder subirlas; `verify_secret` compara en tiempo constante. Nunca se guardan ni registran contraseñas en claro. Opción mejor sin dependencias (Argon2id) queda propuesta, no usada.
- **Clave de recuperación**: 16 caracteres legibles del alfabeto `23456789ABCDEFGHJKMNPQRSTUVWXYZ` (sin 0/O, 1/l, I/L), mostrada como `XXXX-XXXX-XXXX-XXXX`; en la base solo queda su hash PBKDF2 con sal propia. `recover(usuario, clave, nueva_contraseña)` valida y regenera la clave (la usada y la contraseña vieja dejan de valer).
- **Reglas**: cuenta 3–16 `[A-Za-z0-9_]` (canónica en minúsculas, única sin distinguir mayúsculas); contraseña 8–64 con al menos una letra y un número; sin correo. Login correcto/incorrecto devuelve siempre «Cuenta o contraseña incorrectas» (también cuenta inexistente). 5 fallos seguidos bloquean 60 s y cada bloqueo repetido duplica el tiempo (120, 240… hasta 3600 s); límite por IP: 15 fallos en 5 min bloquean la IP 60 s. Cuenta suspendida (`banned`) responde «Cuenta suspendida». `security_log` registra register, login_ok, login_failed, account_locked, login_locked, ip_blocked, recovery_*, password_recovered, legacy_upgrade, migration, session_duplicate, session_takeover, unauth_rpc, version_mismatch, server_full, auth_timeout, disconnect y character_*; nunca secretos.
- **Personajes** (base para Fases C/E): `character_create` valida nombre 3–16 con letras/números/espacios, sin símbolos, lista de palabras bloqueadas, único sin distinguir mayúsculas, máximo 3 por cuenta y FK `account_id`; campos por defecto `tutorial_state = not_started`, `tutorial_step = 0`, `intro_seen = 0`, `pos_*`/`hp` REAL; `character_set_tutorial` acepta `not_started/in_progress/done`; `characters_for_account`, `character_find`, `character_touch` (marca `last_played`) y `character_delete`.
- **RPC y sesiones** (`preview.gd`): `c2s_auth_login/register/recover/takeover` con `client_version` → `s2c_auth_result(ok, code, message, data)`. Los 14 `c2s_*` de juego exigen `_auth_ok(sender)`; si no hay sesión autenticada se ignoran y se registra `unauth_rpc` una vez por peer y RPC. Tiempo máximo de autenticación 30 s (`AUTH_TIMEOUT_MS`, luego `auth_timeout` y desconexión). Una sesión por cuenta: el segundo login recibe `session_open` («La cuenta ya está conectada en otra sesión.») y `c2s_auth_takeover` («Cerrar la otra sesión») guarda y cierra la anterior (`session_takeover`). Versión del cliente leída de `application/config/version` (`project.godot`: `0.7.0`); si difiere se rechaza con «Versión distinta: …». Servidor lleno: `create_server(7777, 8)` (7 clientes + 1 slot de rechazo) responde «Servidor lleno (máximo 7 jugadores)». Mundo, criaturas, botín y billetera solo se envían tras autenticar (`_host_begin_session`); el cliente no envía `c2s_state` sin sesión. El cliente CLI con `--user/--pass` hace login y, si recibe credenciales genéricas, intenta registrarse una sola vez; tras el alta imprime/avisa la clave de recuperación.
- **Transporte**: ENet sigue sin cifrar. El cliente muestra «Conexión sin cifrar: solo para pruebas» en HUD y consola; DTLS no está expuesto por `ENetMultiplayerPeer` en Godot 4.8 (pendiente de decisión antes de internet).
- **Pruebas**: `tools/test_auth.gd` (nuevo, 5 papeles/4 procesos, 123 comprobaciones), `tools/test_systems.gd` sección 12 reescrita (224/224), `tools/test_net.gd` fase O adaptada (108 + 158), `tools/test_server.gd` (13 + 10) y `tools/test_save.gd` (8 + 12).

### Comercio seguro (`game/trade_window.gd`, `game/preview.gd`)

- Solo en red (`--host` o `--server` con clientes `--join`). Tecla `I`: si no hay intercambio en curso, busca al jugador más cercano (≤ `TRADE_REACH = 3.5` m; `trade_players_near()`, `nearest_trade_player()`) y envía una petición (`request`); con una oferta pendiente o un intercambio abierto, abre la ventana.
- Autoridad del anfitrión: `trades` (`{id, a, b, offer_a, offer_b, confirm_a, confirm_b, opened}`), `trade_of` (pid → id), `trade_invites` (caducan a `TRADE_INVITE_MS = 20000` ms), `trade_seq` y `pending_trade_results`. Acciones por `c2s_trade(action, payload)` → `_host_trade_action(pid, action, payload)` → `s2c_trade(view)` con `{state: none|invite|open, from, name, other_pid, other_name, my_offer, their_offer, my_confirm, their_confirm}`.
- Acciones: `request` (valida destino existente, libre, vivos y a ≤ 3,5 m; crea invitación y avisa «Oferta de intercambio de X · pulsa I para responder»), `accept` (crea el intercambio y avisa «Intercambio iniciado con X»), `decline`, `offer_item` (objetos de `trade_bag_entries()`, nunca equipados; el anfitrión rechaza objetos no poseídos; máximo `TRADE_OFFER_TYPES = 6` tipos), `offer_gold` (Aureus del monedero, nunca más del saldo), `confirm` y `cancel`.
- Cualquier cambio en la oferta reinicia las confirmaciones de ambos. Al confirmar los dos, el anfitrión valida de nuevo (vivos, a ≤ 3,5 m, oferta válida, saldo y hueco con `bag_slots_needed`) y ejecuta el intercambio de forma atómica sobre su estado autoritativo (`_trade_apply_side`, aplica monedero y mochilas de ambos); envía `s2c_trade_result(seq, removed, rem_gold, added, add_gold, balance, earned, spent)` a cada cliente. El cliente aplica el resultado y responde `c2s_trade_result(seq, leftover)`; si algo no cupo en su mochila, el anfitrión devuelve el sobrante a la bolsa correspondiente. Si la validación final falla, cancela con aviso «Intercambio cancelado: …».
- Cancelación: `cancel`, muerte (`abort_local_trade()`), alejarse más de `TRADE_REACH`, desconexión (`_host_trade_forget(pid)`) o caducidad de la invitación; `_host_trade_tick()` se ejecuta cada 0,5 s. La ventana se cierra sola cuando el estado pasa a `none`.
- Ventana `TradeWindow` (720×590, cinta «INTERCAMBIO»): con una oferta pendiente muestra quién ofrece y los botones Aceptar / Rechazar; con el intercambio abierto muestra «Comerciando con <nombre>», TU OFERTA (objetos con clic para quitar y Aureus con botones -10/-1/+1/+10), OFERTA DE <nombre>, TU MOCHILA paginada de 6 filas (clic para ofrecer), Confirmar / Cancelar intercambio y el estado de las confirmaciones («Sin confirmar», «<nombre> ha confirmado · falta tu confirmación», etc.). Métodos: `open()`, `close()`, `is_open()`, `current_state()`, `build_layout()`, `action_rect(id, arg = "")` (`confirm`, `cancel`, `accept`, `decline`, `gold` + `"+10"`, `add_item`/`remove_item` + id), `on_press(pos)`. Está incluida en `any_modal_open()`.
- Pruebas: `tools/test_systems.gd` sección 12 (comercio en un jugador), `tools/test_net.gd` fase N (oferta inválida rechazada, anti-duplicación con cancelación en la validación final, intercambio real 1 daga ↔ 10 Aureus), `tools/live_net_check.gd` (intercambio con ventana real y clics) y `tools/live_two_clients_check.gd` (2 clientes con ventana real: comercio entre ellos y guardado de ambas cuentas).

### Servidor dedicado (`--server` / `--dedicated`)

- `parse_args` activa `dedicated = true`, `net_mode = "host"` y nombre por defecto «Servidor»; `start_network()` abre ENet en el puerto 7777 (`create_server(7777, 8)`: 7 clientes y un slot extra para rechazar al 8.º con mensaje claro, Fase A) e imprime «AETHERION servidor dedicado en el puerto 7777». Uso: `Godot --headless --path game -- --server`.
- No hay jugador local: no se difunde estado de pid 1 (`broadcast_own_state()` no hace nada), no aparece en `group_players()` ni en grupos, `_host_pid_exists(1)` es falso, `chat_name_for(1)` y `_group_name(1)` devuelven «Servidor», las criaturas atacan a los clientes conectados (objetivos de `player_targets` tomados de `peer_vitals`/`net_states`, sin pid 1) y `host_status_text()` devuelve «servidor dedicado, puerto 7777 (N conectados)».
- `saves_enabled()` es falso en modo dedicado (no se guarda perfil local), pero las cuentas y perfiles de los clientes con `--user` sí se guardan en la base SQLite del servidor.
- Pruebas: `tools/test_server.gd` (2 procesos headless: servidor 13/13 y cliente 10/10 con cuenta) y arranque real con `--headless -- --server`.

---

## 9 septies. Pantallas de arranque, menú y opciones (Fase B)

- **Cuándo aparece el menú**: al lanzar el juego normal (sin `--join`, `--host`, `--server/--dedicated`, `--script` ni `--name`); `--skip-menu` o `--menu` fuerzan el arranque directo o el menú. El servidor dedicado y los clientes de consola mantienen el flujo anterior.
- **Pantallas** (`game/login_ui.gd`, textos en `game/es.json` vía `game/texts.gd`): arranque con logo (~2 s, omitible), Inicio (Jugar, Opciones, Créditos, Salir), Servidor (IP, puerto 7777, «Probar conexión» con indicador verde/ámbar/rojo, servidores recientes, «Alojar partida local»), Iniciar sesión (mostrar/ocultar contraseña, «Recordar cuenta» solo el nombre, Enter/Tab/Esc, botones bloqueados con Cancelar), Crear cuenta (fuerza y validación en vivo, condiciones), Recuperar contraseña, Guarda tu clave (no se cierra sin marcar «La he guardado»; Copiar y Guardar en .txt), Opciones, Créditos, ayuda F1/«?» y errores con acción (servidor no encontrado, tiempo agotado, versión distinta, servidor lleno, cuenta bloqueada con cuenta atrás, suspendida, sesión abierta con confirmación de takeover, error de BD, conexión perdida). Foco inicial en el campo vacío; tooltips por campo.
- **Fondo**: Valdoria real al anochecer (hora 17.82, neblina, cámara orbitando la plaza/fuente/campanario, luz cálida, viñeta), luciérnagas ámbar y zorro Ámbar en el borde de la fuente con un halo de luz de área suave a su alrededor (sin foco puntual). Transiciones con fundido (0.4–0.7 s).
- **Opciones locales del cliente** (`game/client_options.gd`, `user://client_options.json`, nunca contraseñas): volumen de efectos (bus `SFX`; la UI va en su hijo `UI`), música (bus `Music`) y ambiente (bus `Ambience`), pantalla completa, resolución (1280x720/1600x900/1920x1080), calidad HD-2D (baja/media/alta), escala de interfaz (100/115/130 %), «Ver introducción» (reproduce la introducción y vuelve a Opciones), restablecer (conserva cuenta recordada y servidores recientes). Los tres sliders reproducen un sonido de prueba al soltar (`AudioManager.audition_bus`).
- **Red**: la UI usa los RPC de la Fase A (`ui_submit_login/register/recover`, takeover y cancelación); «Alojar partida local» inicia anfitrión en el puerto 7777 sin login. Al entrar en partida se restaura cámara, HUD, tiempo y clima y se borra la contraseña de memoria.
- **Parcial**: sin DTLS; UI dibujada a medida; la introducción es de texto y símbolos (sin cinemática animada).

## 9 octies. Personajes de la cuenta (Fase C)

- **Alcance**: tras iniciar sesión o crear la cuenta (y tras guardar la clave de recuperación) se muestra la pantalla «Personajes» de la cuenta; al elegir un personaje se entra en la partida. Los flujos de consola (`--join --user/--pass`) y «Alojar partida local» siguen entrando directos sin pasar por personajes.
- **RPC** (`game/preview.gd`, todos exigen `_auth_ok`): `c2s_char_list()` → `s2c_char_result(true, "list", "", {characters, max})`; `c2s_char_create(name, appearance)` → `created` con la lista y `created_id` (valida nombre 3–16, único, máximo 3 y el aspecto con `CharacterLooks.validate_new`, que rechaza `locked_item` o `invalid_appearance`); `c2s_char_delete(char_id)` → `deleted` (solo personajes de la cuenta; borra también sus desbloqueos); `c2s_char_select(char_id)` → `selected` con `character` y `profile_data` (aplica nombre, aspecto numérico y perfil del personaje al peer y manda la sesión con `_host_begin_session`). Errores: `invalid_name`, `name_taken`, `character_limit`, `not_found`, `db_error`, `locked_item` («Ese objeto aún está bloqueado: se consigue jugando») e `invalid_appearance`; el cliente los muestra en el campo de nombre, en avisos o en la pantalla de error. Se registra `character_selected` en `security_log` y se actualiza `last_played` (`AuthStore.character_find`, `AuthStore.character_touch`).
- **Aspecto v1** (`game/character_looks.gd`): `appearance_json` guarda IDs numéricos con `"version": 1` (`body` 0–1: 0 Mujer, 1 Hombre; `skin` 0–11, `hair` 0–9, `hair_color` 0–15, `beard` 0–7, `beard_color` 0–15, `beard_match` 0/1, `eyes` 0–9). Cualquier cuerpo combina con cualquier peinado y barba. Pelo: 10 estilos (0 calvo, 1 corto, 2 largo, 3 mono, 4 cresta, 5 rizado, 6 ondas, 7 coleta, 8 trenza, 9 despeinado), 12 colores naturales (0–11) desbloqueados y 4 de fantasía (12–15) bloqueados; capa «pelo atrás» para los estilos 2, 6, 7 y 8. Barba: 8 estilos (0 sin barba, 1 sombra, 2 bigote, 3 chivo, 4 corta, 5 media, 6 larga, 7 patillas), 12 colores de barba bloqueados/desbloqueados igual que el pelo e interruptor «mismo color que el pelo» (`beard_match`). Ojos: 10 colores, 1 píxel por ojo y solo en direcciones frontales. Piel: 12 tonos. Defecto: aventurero, ropa verde, sexo Mujer, piel 0, pelo corto castaño, sin barba, ojos 0.
- **Desbloqueos y base v3**: tabla `character_unlocks(character_id, item_type, item_id, source, unlocked_at)` y 8 columnas nuevas en `profiles` (esquema SQLite v3, migración desde v1/v2). Cada personaje nuevo recibe 66 desbloqueos `source="default"` (2 cuerpos + 12 piel + 10 pelo + 12 colores de pelo + 8 barbas + 12 colores de barba + 10 ojos). El anfitrión rechaza cualquier objeto no desbloqueado. `AuthStore.character_unlocks`, `character_has_unlock` y `character_grant_unlock(character_id, item_type, item_id, source="gameplay")` quedan preparados para el barbero NPC (constantes `BARBER_NPC_ID="barbero"`, `BARBER_COST_AUREUS=50` y `barber_cost()` en `preview.gd`; sin NPC construido todavía).
- **Perfiles**: cada personaje guarda su progreso en la tabla `profiles` con la clave `char_<id>` (misma persistencia y autoguardado que las cuentas); al elegirlo se lee `char_<id>` o se crea un perfil nuevo con su nombre y aspecto. El aspecto numérico viaja en el `look` del juego (claves `body`, `skin`, `hair_id`, `hair_color_id`, `beard`, `beard_color_id`, `beard_match`, `eyes`, manteniendo las claves antiguas) y `look_code` pasa a 14 campos cuando hay aspecto nuevo (`look_from_code` acepta 6 o 14). Los looks sin claves nuevas conservan el render antiguo.
- **Pantallas** (`game/login_ui.gd`, textos en `game/es.json`): «Personajes» (cuenta, 3 espacios, nombre, nivel y conjunto, botones Jugar/Borrar por personaje, Crear personaje, Volver; con 3 personajes el botón queda deshabilitado; «Volver» o Esc cierran la sesión y vuelven a Servidor) y «Crear personaje» (panel 560×676: nombre con validación en vivo de `AuthStore.character_name_error` y tooltip; pestañas Apariencia activa y Conjuntos/Máscaras/Monturas bloqueadas con candado y aviso «Se consigue jugando»; vista previa 2D con las capas reales —pelo atrás, cuerpo A/B, ojos, ropa, pelo, barba— en 8 direcciones; selectores Sexo (Mujer/Hombre), Peinado y Barba; paletas de piel (12), pelo (12 naturales + 4 con candado), barba (12 + 4 con candado, deshabilitada con «Mismo color que el pelo»), ojos (10); botones Girar, Aleatorio (solo objetos desbloqueados) y Confirmar, más Volver; errores del servidor en el campo o como aviso). El borrado pide confirmación en un modal con Esc/Enter. Ayuda F1/«?» propia de cada pantalla.
- **Arte y render**: `tools/make_char.py` genera las hojas en gris de 14×8 celdas de 32 px (`char_body_a/b`, `char_eyes`, `char_hair_1..9`, `char_hairback_2/6/7/8`, `char_beard_1..7`) y las ropas `clothes_<color>_b.png`; `game/char_tex.gd` aplica la paleta en CPU para la UI y `game/shaders/char_palette.gdshader` en los sprites 3D (billboard fijo en Y, paleta de 3 tonos, passthrough para pantalón/botas, modo sin paleta para ropa/equipo y `layer_bias` por capa para ordenar las capas coplanares). `game/char_window.gd` dibuja también el aspecto nuevo con `CharTex`. Vistas previas: `docs/character_preview.png` y capturas `shot_*.png`.
- **Pruebas**: `tools/test_ui.gd` lógica **149/149** (listas, acciones, modal, pestañas bloqueadas, paletas con candados y aviso, interruptor de barba, Girar 8 direcciones, Aleatorio con semilla, capas de vista previa, validación de aspecto y rechazo de bloqueados, errores y `look_code` de 14 campos), red registro **40/40** (aspecto numérico guardado en servidor, aplicado en partida, rechazo de nombre repetido y de color bloqueado por el anfitrión) y login **18/18**. `test_auth` **104/7/6/3/7** (esquema v3, 66 desbloqueos por defecto, desbloqueo de fantasía por barbero y borrado limpio), `test_save` **8/8 + 13/13** (aspecto numérico guardado y leído), `test_systems` **224/224**, `test_net` **108/108 + 158/158**, `test_server` **13/13 + 10/10**. Capturas reales revisadas: Personajes, Crear personaje (cuerpo B, pelo largo, barba larga, giro, candados, aviso «Se consigue jugando», Aleatorio), partida con shader (frente, cámara girada 57° y caminando) y ventana Personaje/Aspecto.

## 9 nonies. Introducción (Fase D)

- **Pantalla** (`game/login_ui.gd`, pantalla `"intro"`): 6 diapositivas sobre el fondo real de Valdoria atenuado, con bandas de cine y siete rombos de colores (los Vínculos); contador «Introducción · n de 6», título, texto centrado, indicador de diapositivas y botones «Saltar introducción», «Anterior» (desde la 2.ª) y «Siguiente»/«Comenzar» en la última; teclado Enter/Espacio/→ avanza, ← retrocede y Esc salta. Textos en `game/es.json` (`intro.title`, `intro.counter`, `intro.skip`, `intro.prev`, `intro.next`, `intro.begin`, `intro.hint` y `intro.slide.0..5.title/text`). Contenido: origen de Aetherion y los siete Primordiales, Nihkar y los siete Vínculos, el despertar, Zareth, Valdoria y comienzo de la aventura.
- **Cuándo se muestra**: al pulsar «Ver introducción» en Opciones (vuelve a Opciones al terminar o saltar) y, una sola vez, al elegir un personaje con `intro_seen == 0` (personaje nuevo): al terminar o saltar se llama a `ui_char_intro_seen(cid)` y se entra en la partida con `enter_game()`. Los flujos de consola y «Alojar partida local» no la muestran.
- **Persistencia y red**: `AuthStore.character_set_intro_seen(character_id)` pone `intro_seen = 1` en `characters`; RPC `c2s_char_intro_seen(char_id)` exige `_auth_ok` y que `char_id` sea el personaje activo del peer; registra `intro_seen` en `security_log` e imprime `INTRO_VISTA`. La lista de personajes (`_char_public`) incluye `intro_seen`.
- **Sexo fijo**: en Aspecto el sexo solo se muestra (Mujer/Hombre con candado, el activo en oro) con la nota «Se elige al crear el personaje.» y aviso al pulsar; `pick_look_value()` (ahora devuelve `bool`) y `cycle_look_dir()` rechazan `body`. El sexo se elige en «Crear personaje»; un cambio por NPC no está implementado.
- **Pruebas**: `tools/test_ui.gd` lógica **165/165** (introducción desde Opciones, anterior/siguiente/saltar, introducción de personaje nuevo y entrada en partida), red registro **43/43** (aparece la introducción con personaje nuevo y «Saltar» entra en la partida) y login **19/19** (el personaje ya la vio y no se repite); `test_auth` host **106/106** (incluye `character_set_intro_seen`); `test_systems` **244/244** (sexo bloqueado en Aspecto). Capturas reales revisadas: diapositivas 1, 2 y 6 de la introducción y pestaña Aspecto con sexo fijo y aviso.

## 9 decies. Tutorial guiado (Fase E)

- **Cuándo**: solo para personajes de cuenta. Un personaje nuevo empieza en `tutorial_state = not_started`; al elegirlo, `c2s_char_select` lo pasa a `in_progress` con paso 0. Invitados, consola y «Alojar partida local» no tienen tutorial.
- **Tour inicial** (`TUTORIAL_TOUR_COUNT=5`, `tutorial_tour`): al entrar en la partida con el tutorial en paso 0 (`s2c_char_result` → `tutorial_tour_open()`), se abre un tour modal animado de 5 diapositivas en `game/hud.gd` (`draw_tutorial_tour()`): 1 Explora Valdoria (WASD/Shift en secuencia, ratón girando la cámara, camino y héroe en movimiento), 2 Tu personaje (espada viajando de la mochila al equipo, barras de Ataque/Defensa, teclas E/O), 3 Habla y acepta misiones (retrato de Torvald, bocadillo animado, opción de misión resaltada con flecha y Enter), 4 Combate y botín (tajo con destello, criatura, bolsa y monedas, teclas Espacio/J/X), 5 Juega en compañía (tres avatares, chat, intercambio de bolsa por Aureus, teclas Y/P/I y siete rombos de los Vínculos). Botones «Saltar tour» y «Siguiente»/«Empezar a jugar» (`tutorial_tour_skip_rect()`, `tutorial_tour_next_rect()`); Enter/Espacio/→ avanza, Esc salta y el clic en los botones también. Mientras el tour está abierto se bloquean movimiento (`_physics_process`), giro de cámara, clics y teclas de juego (`_unhandled_input`/`_unhandled_key_input`); al cerrarlo (terminado o saltado) vuelve la tarjeta del paso 0 con el toast correspondiente. Textos en `tutorial.tour.*`.
- **Pasos** (`TUTORIAL_STEPS` en `game/preview.gd`, 6): 1 `move` (caminar 2,5 m con WASD/flechas), 2 `camera` (clic derecho + mover el ratón 40 px acumulados), 3 `equip` (abrir la ventana de personaje con E), 4 `talk_torvald` (hablar con Torvald con Enter o clic), 5 `quest` (aceptar la misión «La amenaza de Grendar» en su diálogo), 6 `attack` (atacar con Espacio o J). Textos en `game/es.json` (`tutorial.step.N.title/text/hint`, `tutorial.counter`, `tutorial.skip`).
- **Detección**: `tutorial_event(kind)` marca la acción hecha en `tutorial_flags`; `_tutorial_advance()` completa el paso actual y los siguientes ya apuntados (si el jugador se adelanta, no se atasca). `_tutorial_tick()` comprueba por frame la distancia recorrida en `move`, la ventana abierta en `equip` y la misión ya aceptada (o hablada con Torvald) en `talk_torvald`/`quest`. Los disparadores reales están en `_physics_process`, `_unhandled_input` (clic en Saltar y giro de cámara), `toggle_window`, `interact_npc`, `accept_quest` y `do_attack`.
- **HUD** (`game/hud.gd`): tarjeta de 356×176 bajo la ficha de estado con «Tutorial · n de 6», título, texto envuelto, pista de teclas, 6 rombos de progreso y botón «Saltar tutorial» (`tutorial_skip_rect()`; el clic se atiende en `_unhandled_input` de `preview.gd` y el hover en `refresh`). Debajo, panel de demostración animada de 356×232 (`TUTORIAL_DEMO`, `draw_tutorial_demo()`): en `move` teclas W/A/S/D + Shift iluminándose y héroe por un camino punteado; en `camera` ratón con botón derecho pulsante y arcos de giro; en `equip` rejilla de equipo con la espada viajando de la mochila al arma, teclas E/O y marco dorado pulsante en la ficha de estado; en `talk_torvald` retrato de Torvald (`villager_red.png`) con flecha, bocadillo animado y tecla Enter; en `quest` mini-diálogo con la opción de misión resaltada, flecha y «Todavía no»; en `attack` héroe con espada, arcos de tajo, criatura con destello y teclas Espacio/J/X. En el tour, `TOUR_PANEL` 940×612 con `TOUR_STAGE` 852×296, contador, título, siete rombos, texto envuelto, pista, indicador de diapositivas y botones.
- **Señalamientos**: baliza 3D dorada sobre Torvald en `move`, `talk_torvald` y `quest` (dos anillos TorusMesh pulsantes, haz cilíndrico con blending aditivo, rombo flotante Sprite3D con textura de diamante generada por código y partículas ascendentes); anillo 3D pulsante a los pies del jugador en `move`, `camera`, `equip` y `attack` (salvo con modal abierto); en `talk_torvald`/`quest` sin diálogo, flecha y chevrons HUD más chip «Torvald, el herrero · N m» (`tutorial.torvald_label`) sobre la posición proyectada con `cam.unproject_position(npc_pos + Vector3(0,2.05,0))`; si Torvald queda fuera de pantalla o detrás de la cámara (`is_position_behind`), la flecha se ancla al borde con dirección hacia él. En `game/npc_window.gd`, la opción `quest_offer`/`quest_accept` recibe marco dorado pulsante, flecha a la izquierda y etiqueta «TUTORIAL» (`tutorial_highlight`, fijado desde `refresh` solo en el paso `quest` con el diálogo abierto). Todos los nodos 3D cuelgan de `TutorialFx` (`_ensure_tutorial_fx()`) y se ocultan al cerrar el tour, saltar, terminar o resetear.
- **Efectos**: al completar un paso, `_tutorial_burst()` lanza un anillo expansivo y partículas doradas one-shot (0,65 s) en el jugador o en Torvald (pasos `talk_torvald`/`quest`), suena `confirm`, se ilumina la tarjeta (`tutorial_flash_t`) y se muestra el toast de paso completado; en el tour, `click` al avanzar y `confirm`/`back` al cerrar o saltar.
- **Persistencia y red**: estado local `tutorial_state` (`none`/`in_progress`/`done`) y `tutorial_step`; el tour no se guarda: al volver a entrar en el paso 0 se reabre. RPC `c2s_char_tutorial(char_id, state, step)` exige `_auth_ok`, que `char_id` sea el personaje activo del peer, estado `in_progress` o `done`, paso dentro de 0–6 y que no retroceda ni cambie si ya está `done`; escribe con `AuthStore.character_set_tutorial`, registra `tutorial` en `security_log` e imprime `TUTORIAL`. El servidor devuelve `tutorial_state` y `tutorial_step` en la lista de personajes (`_char_public`), así que al volver a entrar el tutorial sigue en el paso guardado o no se repite si está hecho.
- **Pruebas**: `tools/test_ui.gd` lógica **223/223** (textos del tutorial, del tour y de señalamientos; tarjeta del HUD; disparadores reales —caminar 3 m, clic derecho + ratón, E, hablar con Torvald, aceptar la misión, atacar con Espacio—; orden libre; salto con clic en «Saltar tutorial»; tour: apertura, bloqueo de teclas y cámara, avance con Enter/clic/Espacio, salto con Esc, cierre con «Empezar a jugar», vuelta a la tarjeta; baliza/anillo/partículas, estallido de 0,65 s, puntero con distancia, resaltado de `quest_offer` y `quest_accept` en diálogo y limpieza al cerrar; reset), red registro **52/52** (tour abierto al entrar, E bloqueada, recorrido con Enter, tarjeta y baliza tras el tour, avance y salto en el paso 2) y login **21/21** (el tutorial hecho persiste y no se repite); `test_systems` **244/244** y `test_auth` 106/7/6/3/7. Capturas reales revisadas: tour 1–5, pasos 0–5, baliza/haz/partículas y flecha de Torvald, anillo del jugador, opciones de misión con etiqueta «TUTORIAL» y estallido de chispas.

## 9 undecies. Menú de pausa y cerrar sesión

- **Pausa** (`game/login_ui.gd`, pantalla `"pause"`; `game/preview.gd` `pause_open`, `open_pause_menu`, `close_pause_menu`): en partida, `Esc` sin ninguna ventana abierta abre un panel centrado de 440×300 sobre el juego atenuado con el título «Pausa», la sesión («Sesión: usuario · Personaje: nombre» si hay cuenta; «Partida local como anfitrión» o «Partida en un jugador» si no) y tres botones: «Reanudar» (también `Esc` o `Enter`), «Cerrar sesión» y «Salir del juego». Textos en `game/es.json` (`pause.title`, `pause.resume`, `pause.logout`, `pause.quit`, `pause.session`, `pause.local_host`, `pause.local`, `pause.note`, `pause.hint` y `help.pause`). Mientras está abierto bloquea movimiento (`_physics_process`), clics y giro de cámara (`_unhandled_input`) y teclas de juego (`_unhandled_key_input`); el mundo sigue simulándose. En el servidor dedicado no se abre.
- **Cerrar sesión** (`ui_logout`): guarda el perfil local si aplica, en anfitrión guarda las cuentas de los clientes (`_host_save_accounts`), cierra la conexión (cliente: `_close_client_peer`; anfitrión: cierra el peer y suelta `multiplayer_peer`), limpia la sesión (`net_mode`, `net_user`, `net_pass`, `account_state`, `account_name`, `account_id`, `character_id`), el tutorial y las tablas de red (`_reset_net_tables`: grupos, comercio, chat, estados remotos, `quests_remote`, `remote_bags`, `progress_remote`, lotes pendientes) y vuelve al menú de inicio. En el servidor, `on_peer_left` guarda y limpia la cuenta del cliente que se desconecta. Los clientes de un anfitrión que cierra sesión reciben «Conexión perdida». Antes de esta pantalla, la sesión ya se podía cerrar desde «Personajes» con «Volver» (vuelve a Servidor).
- **Pruebas**: `tools/test_ui.gd` lógica **230/230** (pausa abre, botones, bloqueo de teclas y cámara, cierre con Esc/Reanudar, Cerrar sesión vuelve al inicio y limpia la sesión); capturas reales revisadas del menú de pausa y del inicio tras cerrar sesión. Red reejecutada el 23/12/2026: registro **52/52** y login **21/21** PASS, `test_net` **108/108 + 158/158** PASS, `test_server` **13/13 + 10/10** PASS y `test_save` **8/8 + 13/13** PASS.

## 9 duodecies. Desplazamiento con clic y cursor (23/12/2026)

- **Clic para moverse** (`game/preview.gd`): `click_move_active`, `click_target`, `click_stuck_t`; `click_ground_point(screen_pos)` intersecta el rayo de cámara con los suelos de `world.floors` (planos o inclinados) y exige `ground()` finito, altura a ≤ 0,6 m y `town.blocked()` falso; `try_click_move(screen_pos)` fija el destino (bloqueado en menú, tour, pausa o chat, o si no puede actuar); `_click_move_step(delta)` mueve con `walk()` a velocidad de caminar (o de la montura), orienta `facing` y `motion = "walk"`, se detiene al llegar; el trayecto usa A* y rodea obstáculos en vez de quedarse bloqueado (ver 9 septdecies). `_physics_process` lo ejecuta si no hay entrada de teclado y lo cancela al abrir una ventana modal, el chat, la pausa, al morir, al teletransportar o en `_enter_menu_mode`. `_unhandled_input` prueba botín → NPC → suelo (`try_click_npc` devuelve `bool`). Completa el paso `move` del tutorial y funciona igual en un jugador, anfitrión y clientes.
- **Cursor**: `tools/make_cursor.py` genera `game/assets/ui/cursor_arrow.png` (32×32, flecha dorada con contorno oscuro, brillo, gema rubí y vista previa en `docs/cursor_preview.png`); `_setup_cursor()` en `_ready` aplica `Input.set_custom_mouse_cursor(tex, Input.CURSOR_ARROW, Vector2(1, 1))` salvo en headless. Textos `tutorial.step.0.text/hint` y ayuda del HUD mencionan el clic.
- **Pruebas**: `tools/test_ui.gd` lógica **240/240** (cursor 32×32 cargado, clic fija destino y camina, clic en cielo no mueve, cancelación con modal y pausa, paso Muévete con clic); `test_systems` PASS. No verificado con ratón físico en ventana real. Copia previa en `backups/click_cursor_20261223/`.

## 9 terdecies. Audio y música (Fases A–F, 23/12/2026)

- **Buses y opciones**: `Master`, `Music`, `Ambience`, `SFX` y `UI` (hija de `SFX`, 0 dB); `ClientOptions` guarda `sfx_volume` 80, `music_volume` 60 y `ambience_volume` 70 y aplica atenuación/mute a los buses (`apply_audio`); los sliders de Opciones llaman a `AudioManager.audition_bus(bus)` al soltar y `last_audition` registra el bus.
- **Gestor** (`game/audio_manager.gd`, autoload `AudioManager`): lee la tabla `audio` de `data.json`. **Temas base** por prioridad y condiciones (`zone`, `time`, `weather`, `state`, `dawn`): jefe 100 > Bruma 80 > intro 65 > menú/personajes/tutorial 60 > zona/hora 50; hold de 3 s (`state_hold_sec`) contra oscilaciones y fundido cruzado de 2 s (`crossfade_sec`) con dos reproductores. **Capas** (`layer: true`) por `layer_group`: `combat` (percusión, 90, sobre zona y Bruma; nunca corta la melodía), `weather` (tormenta 74 / lluvia 72, solo sobre zona; Bruma las suprime) y `boss_phase` (fases 1/2/3, 110/120/130, según `boss_hp_ratio` con umbrales `boss_phase_ratios` 0,66/0,33), con hold de 3 s y fundido de 2 s (`layer_fade_sec`). La salida de la capa de combate y el cambio de base jefe→zona usan 4 s (`combat_return_fade_sec`). **Ducking** de 7 dB (`duck_db`, 0,25 s) por `duck(source, enabled)` o por las fuentes automáticas de preview (`dialogue`, `window`). **Silencios de exploración**: los temas base de zona (`exploration: true`) suenan una pasada y entran en silencio aleatorio de 30–90 s (`silence_min_sec`/`silence_max_sec`); el combate puede sonar como capa durante el silencio. **Stingers** (`victory` 5 s, `defeat` 3 s) en reproductor propio sobre `Music` sin cortar el tema. **Motivos** de 4 notas sintetizados en runtime (`AudioStreamWAV` mono 22050 Hz, sin bucle, bus `Music`; `play_motif`, `motif_stream`, `last_motif`, `motif_count`). **Truenos** por evento (`on_lightning()` con `delay_sec` 0,25 s; `thunder_count`). **Archivos ausentes**: se omite el tema/capa/loop/fuente, se registra un aviso único (`missing_themes`, `missing_theme`) y, si falta el OGG, se usa el `marker`.
- **Contexto** (`game/preview.gd`): `audio_zone()` devuelve `valdoria` (pueblo y Camino Sur), `verdan` (z≥26), `pinar` (z≥63) o `bruma` (x≤−22 y z≥56); `audio_context()` añade `dawn` (06:00–08:00 desde `life.day_phase()`) y, en jefe, `boss_hp_ratio` y `boss_phase` (`GameData.audio_boss_phase`); `audio_combat_info()`/`audio_combat_kind()` leen criaturas con aggro (jefe con ratio de vida); `life.lightning_struck` se conecta a `_on_lightning_struck()` → `AudioManager.on_lightning()`; `_audio_stinger("defeat")` al iniciar la muerte del jugador y `_audio_stinger("victory")` al matar una criatura de rango jefe. Sin RPC nuevas: todo es local y solo lee estado ya sincronizado.
- **Ambiente** (bus `Ambience`): 12 loops en `AudioStreamPlayer` con fundido de 1,5 s condicionados por zona/hora/clima/amanecer (`valdoria_voces`, `valdoria_campana` al amanecer, `campos_viento`, `campos_aves` de día, `campos_grillos` de noche, `pinar_hojas`, `pinar_crujidos`, `pinar_buhos` de noche, `lluvia_gotas`, `lluvia_charcos` con lluvia/tormenta, `bruma_silencio`, `bruma_susurros`; sin aves/grillos/búhos con lluvia o tormenta y solo en su zona). 3 fuentes fijas 3D (`AudioStreamPlayer3D`, atenuación inversa y distancia máxima): `fuente` en `[0.0, 1.5, 1.0]`, `herreria` en `[-11.5, 1.6, -5.8]` y `molino` en `[14.5, 4.0, 42.5]`, activas en partida. Trueno `trueno` (4,5 s) por rayo con retardo.
- **Datos y marcadores**: `data.json` define 18 temas (12 base + 6 capas), 2 stingers, 3 fuentes, 12 loops, trueno y 7 motivos (Solkar, Sylvara, Ignath, Thalassa, Chronar, Aeralis y Umbros; 4 notas cada uno). Cada entrada tiene `file` (OGG final, aún inexistente) y `marker` (WAV de respaldo). `game/audio/music/` contiene 20 marcadores (temas de 20–24 s, victoria 5 s, derrota 3 s), `game/audio/ambience/` 16 (loops/fuentes de 8–10 s y trueno 4,5 s) y `game/audio/motifs/` 7 (1,68 s). `game/audio/LEEME.md` lista cada archivo con duración, ambiente y uso, y fija el formato final: OGG Vorbis 44,1 kHz estéreo, bucles de 2–4 min sin silencio, percusión de combate aparte con el mismo tempo/duración. `game/audio/fichas_compositor.md` incluye las 5 fichas pedidas (tema principal, Valdoria día, Valdoria noche, combate y Bruma) con referencia, duración, instrumentos y emoción.
- **Pruebas**: `tools/test_audio.gd` **233/233** (buses/opciones, tabla y duraciones reales, prioridad base y capas, hold, fundidos 2/4 s, ducking en base y capas, silencios, combate durante silencio, ambiente por zona/hora/clima, fuentes 3D, truenos, motivos, stingers, archivos ausentes, respaldo de marcador y contexto de preview); `tools/live_audio_check.gd` en 2 ventanas WASAPI simultáneas (`AETHERION_NO_SAVE=1`, `SHOT_TIME/SHOT_WEATHER`): noche con tormenta **19/19** (`valdoria_noche` + `clima_tormenta` + voces/gotas/charcos + 3 fuentes + 1 trueno; picos Music −14,3 dB / Ambience −22,5 dB) y día soleado **13/13** (`valdoria_dia` sin capas + voces + 3 fuentes; picos −14,6 / −28,3 dB). `test_ui` **248/248**, `test_systems` **244/244** y `test_net` **108/108 + 158/158** (con `AETHERION_NET_PORT=7788` por estar el 7777 ocupado por una ventana del usuario).
- **Pendiente**: OGG finales (2–4 min, 44,1 kHz, bucle sin silencio) y escucha humana del balance; los marcadores WAV cubren todas las pruebas.

## 9 quaterdecies. Pasos por superficie y sonidos del personaje (Fases A–E, 23/12/2026)

- **Superficies y zonas** (`game/footsteps.gd`, `game/data.json → footsteps`): 19 zonas con `surface`, `priority`, `rect` o `polygon`; gana la prioridad mayor y, a igual prioridad, la definida después. Superficies: `hierba` (por defecto), `tierra`, `piedra`, `madera`, `barro` y `agua_poco_profunda`, cada una con su volumen base y sus 5 muestras `step_<superficie>_1..5`. Caché por celdas de 0,5 m (solo zonas uniformes). `surface_at(x, z)`, `surface_at_weather(x, z, wet)` (con suelo mojado `tierra` → `barro`), visor F3 (`toggle_surface_debug`): relleno, borde y `Label3D` por zona, más una línea del HUD con la superficie efectiva.
- **Reproducción** (`game/footstep_audio.gd`): los pasos **no se sincronizan por red** (sin RPC nuevas); cada proceso los genera desde la posición y la animación ya sincronizadas. Fotogramas de apoyo: 1 y 3 de cada ciclo de 4 (`data.json → footsteps.support_frames`; columnas 3 y 5 al caminar, 7 y 9 al correr). **Local**: pool 2D de `Sfx` en el bus SFX, tono ±5 % y volumen por superficie + refuerzo al correr (+2 dB) ±1 dB. **Remoto**: pool de 8 `AudioStreamPlayer3D` en el bus SFX, atenuación inversa, `unit_size` 4 y `max_distance` 15 m. No se repite la última muestra: local por banco (`local_last`), remoto por emisor (`step_last`).
- **Oyente 3D** (Fase E, `game/preview.gd`): `audio_listener = AudioListener3D` activo (`make_current()`) colocado cada fotograma en la posición del jugador local (+1,5 m, giro `yaw`). Antes el oyente era la cámara (a unos 26,5 m), fuera del alcance de 15 m de los pasos remotos; ahora los pasos remotos y las fuentes 3D se atenúan por la distancia real al jugador.
- **Clima, charcos, montura y equipo pesado (Fase C)**: mojado si `rain + storm × 0,35 ≥ 0,30`; con lluvia o tormenta se añade la capa mojada (`step_mojado_1..4`, −7 dB) salvo dentro de un charco. Charcos deterministas de `game/town.gd` (semilla `20261222`, 46 formas en `puddle_shapes`, `puddle_at(x, z, y)`), activos con `town.puddle ≥ 0,35`. Prioridad: charco (`step_charco_1..4`, −3,5 dB) > montura > superficie. Montura: banco de cascos `step_casco_1..4` (−4 dB) con 2 golpes por apoyo (`beats: 2`, `beat_gap: 0,085`). Equipo pesado (`heavy_gear`: 10 objetos, `min_pieces: 1`): tintineo `step_tintineo_1..3` (−12 dB) al correr y con `min_gap` 0,14 s, local y remoto; el remoto usa la marca `heavy` derivada del equipamiento que el cliente ya envía en `c2s_state` (`_local_stats`) y que el anfitrión guarda en `peer_vitals` y reenvía en `s2c_state` (sin RPC nuevas; espera mínima por emisor en `step_last["jingle_cd"]`).
- **Catálogo de efectos (Fase D)** (`game/sfx_cues.gd`, `data.json → sfx`): 26 cues; 2 reutilizan recursos existentes (`monedas_recibir`, `cursor_click`) y 24 usan WAV propios sintetizados `game/assets/sfx/<cue>.wav` sin marcador (`"marker": false`; `ataque_arma`, `ataque_daga`, `ataque_espada_hierro`, `ataque_lanza`, `ataque_espada_acero`, `ataque_hacha_guerra`, `ataque_baston_arcano`, `ataque_mazo`, `impacto_arma`, `impacto_magico`, `impacto_mazo`, `equipar`, `guardar`, `monedas_pagar`, `ventana_abrir`, `ventana_cerrar`, `campanario`, `grunido_lobo`, `grunido_goblin`, `grunido_orco`, `grunido_trol`, `grunido_jefe`, `grunido_criatura`, `grunido_ambar`). `Sfx.play` y `play_ui` aceptan un 5.º parámetro `pitch_scale` y registran `last_played_name`, `last_was_ui` y `play_calls`.
- **Disparadores de la Fase D**: ataque (`weapon_attack_cue`: cada una de las 7 armas y el ataque sin arma `ataque_arma` tienen su WAV propio `<cue>.wav` con su tono y volumen) e impacto (`weapon_impact_cue`: `impacto_magico` para el bastón arcano, `impacto_mazo` para el mazo e `impacto_arma` propio para el resto); equipar objeto (`equipar`); guardar (`guardar` en `save_now(true)` y `ui_logout`; el autoguardado es silencioso); pagar y recibir en tienda o botín (`monedas_pagar`, `monedas_recibir`); abrir y cerrar ventanas (diálogo, tienda, botín, personaje, chat: `ventana_abrir`, `ventana_cerrar`); campanada al amanecer (06:00, una vez por día, si el jugador está a ≤ 60 m del campanario, con volumen según distancia y hora sincronizada); gruñido al pasar a aggro según el tipo de criatura (local y remoto) y gruñido periódico de Ámbar en el menú (7–12 s, −9 dB).
- **Archivos de sonido**: 30 WAV de pasos (`step_hierba`, `step_tierra`, `step_piedra`, `step_madera`, `step_barro`, `step_agua_poco_profunda` × 5), 15 de capas (`step_mojado_1..4`, `step_charco_1..4`, `step_casco_1..4`, `step_tintineo_1..3`) y 24 WAV de efectos propios del personaje (`ataque_arma`, `ataque_daga`, `ataque_espada_hierro`, `ataque_lanza`, `ataque_espada_acero`, `ataque_hacha_guerra`, `ataque_baston_arcano`, `ataque_mazo`, `impacto_arma`, `impacto_magico`, `impacto_mazo`, `equipar`, `guardar`, `monedas_pagar`, `ventana_abrir`, `ventana_cerrar`, `campanario`, `grunido_lobo`, `grunido_goblin`, `grunido_orco`, `grunido_trol`, `grunido_jefe`, `grunido_criatura`, `grunido_ambar`) en `game/assets/sfx/` (22050 Hz, mono, 16 bits) con su `.import`; `tools/make_sounds.py` los genera (diccionario `CUE_SOUNDS`; filtros `step_*`, `sfx_cues` y `markers` para música y ambiente).
- **Pruebas**: `tools/test_footsteps.gd` **327/327** (zonas, prioridad, empates, caché, visor, muestras y no repetición, fotogramas de apoyo, remoto 3D, lluvia/barro/charco/montura/equipo, tarima del embarcadero pisable, catálogo de 26 cues con WAV propios, tintineo remoto, campanario, gruñidos, Ámbar, guardado y oyente 3D); `tools/test_systems.gd` **244/244**; `tools/test_net.gd` **108/108 + 158/158** con `AETHERION_NET_PORT=7788` y el cliente con `--user cliente_red --pass secreto_123`; verificación real con 2 procesos (`tools/live_footsteps_check.gd`, nuevo): en dos ventanas con WASAPI el anfitrión **189/189** (oye al cliente caminando y corriendo por plaza/piedra, campo/hierba, campo con equipo pesado, terraza/madera, tarima del embarcadero/madera, charco ancho en la plaza con lluvia y campo mojado; distancias 2,4–5,3 m; pico real del bus SFX −14,1 dB) y el cliente **166/166** (genera sus pasos locales correctos), y en headless **188/188 + 166/166**; logs en `backups/pasos_cierre2_*.log`.
- **Tarima del embarcadero**: pisable sobre los tablones (`town.DOCK_RECT`, `town.DOCK_Y` 0,275, `town.on_dock(x, z)`); `blocked()` deja libre solo esa franja (el resto del estanque sigue bloqueado), `place_puddles()` no pone charcos sobre ella y `preview.walk()` sube y baja la altura de los tablones. El HUD y los pasos suenan a madera (`tarima_embarcadero`).
- **Parcial**: no hay escucha humana del balance (verificado con contadores, propiedades y pico real del bus SFX); el impacto mágico solo está configurado para el bastón arcano (único arma mágica).

## 9 quindecies. Ámbar, compañero guía local (23/12/2026)

- **Qué es**: zorro anaranjado que acompaña al jugador local con una luz de área suave que lo hace visible, da consejos y señala a quién hablar o dónde ir. Es **solo local**: `amber_helper` (`AmbarCompanero`) es hijo directo de `preview`, nunca de `remotes_root` ni de `remote_actors`, y no tiene RPC ni estado de red; cada jugador ve únicamente su propio zorro. No cambia `game/world.json`.
- **Compañero en el mundo** (`game/preview.gd`): `_ensure_amber_helper()` crea un `AnimatedSprite3D` con la hoja propia de zorro `assets/ambar_sheet.png` (sin teñir; `tools/make_ambar.py`, 640×256, 20 columnas × 8 filas de 32 px, fila frontal en reposo), luz de área (halo radial aditivo en el suelo y `OmniLight3D` tenue; sin foco puntual pegado al zorro ni cola brillante; ver 9 septdecies). El zorro del menú (`_ensure_amber_fox`) usa la misma hoja con un halo suave en el suelo y `LuzAreaMenu` (`OmniLight3D` cálido y elevado, 0,34 de energía, 3,2 m, sin sombras); vista previa en `docs/ambar_preview.png`. `_amber_helper_tick(delta)` coloca a Ámbar a 1,05 m delante de la cámara (`cam_right`/`cam_back` según `yaw`) con una máquina de estados (`amber_helper_state`: `follow`, `scout`, `wander`, `rest`) y animaciones en 8 direcciones (`idle_N`, `walk_N`, `run_N` según la dirección relativa a la cámara; `_amber_row_for_dir`/`_amber_apply_anim`; en reposo mira a cámara, o al objetivo si está en `rest`): en `follow` trota a 4,9 m/s o corre (8,8 m/s o más según la distancia, hasta 14,5) para alcanzar al jugador; si el jugador está quieto y sin salida inminente, `wander` lo pasea cada ~3,4 s (`AMBER_WANDER_EVERY`) a un punto cercano (1,05–3,2 m, sesgado al lado izquierdo/frontal de la cámara para no cruzar sobre el héroe) a 2,3 m/s y descansa 1–2,2 s; si hay objetivo (Torvald o Grendar), cada ~5,5 s (`AMBER_SCOUT_EVERY`) sale corriendo (~9,6 m/s) hasta 3,4 m hacia él (`_amber_start_scout`, con recortes de 2,5/1,7/1,0 m si hay obstáculo), se para 0,65 s mirando al objetivo y vuelve; salta 0,17 m al cambiar de consejo y cada ~4,5 s estando quieto (`AMBER_HOP_TIME`, `AMBER_HOP_EVERY`); su luz de área se ajusta al día/noche y el halo permanece en el suelo aunque salte. Usa `ground()` para la altura (con reintento a 0,55 m si el punto está bloqueado); al aparecer, al cambiar de zona o si se aleja más de 9 m (`AMBER_FOLLOW_DIST`) vuelve al lado del jugador. Se oculta en el menú, en el servidor dedicado (`dedicated`) y al cerrar sesión; `_enter_menu_mode` también limpia los campos del HUD.
- **Trucos y sustos** (23/12/2026): con el jugador quieto y cerca, cada ~7 s (`AMBER_TRICK_EVERY`, `amber_helper_trick_cd`) hace un truco al azar de `AMBER_TRICKS` (`_amber_trick_time`): `spin` gira persiguiendo su cola 0,9 s cambiando de fila (`run_N`), `jump` da dos saltos de 0,30 m (`run_0`), `bow` hace una reverencia de 0,075 m (`idle_0`) y `sit` se sienta 3,2 s; se cancela si el jugador se mueve. `jump`, `bow`, `sit` y el cambio de consejo a `quest_turnin` muestran un corazón flotante (`amber_helper_heart`, textura 7×6 creada por `_amber_heart_texture`). Se asusta (`amber_helper_scared_t`) si una criatura viva está a ≤ 6 m (`AMBER_SCARE_DIST`, `_amber_scare_threat()`) o si el jugador recibe un golpe (`amber_helper_last_hp`): le sale un «!» (`amber_helper_mark`, textura 5×10 de `_amber_mark_texture`), suena `grunido_ambar` (espera de 3 s), corre a esconderse a 0,95 m del jugador en el lado opuesto a la amenaza y, al llegar, tiembla con la pose `hurt_N` mirando al monstruo (`AMBER_SCARE_TIME` 2,6 s, espera `AMBER_SCARE_COOLDOWN` 1,6 s).
- **Consejos** (`amber_tip_info()`): prioridad `respawn` (estado distinto de `ALIVE`) → `quest_offer` (misión `caza_grendar` en `none`) → `quest_turnin` (`is_ready`) → `low_hp` (vida ≤ 25 %) → `quest_hunt` (misión activa) → consejo general. Los consejos generales (`AMBER_GENERAL_TIPS`) rotan cada 12 s (`AMBER_TIP_SECONDS`): botín, ataque, tienda y Campos del Sur. Textos en `game/es.json` (`amber.title`, `amber.tip.*`).
- **Señalamiento** (`amber_pointer_data()`): para `torvald` proyecta `npc_pos("torvald") + (0, 2,05, 0)` y para `orco_1` la posición de la criatura + su altura; usa `cam.unproject_position()`/`is_position_behind()` y devuelve `kind`, `id`, `label`, `pos`, `behind` y `dist`. Etiquetas `amber.torvald_label` («Torvald, el herrero · N m») y `amber.orc_label` («Grendar, el orco · N m»). La flecha se oculta con ventanas modales abiertas (`any_modal_open()`).
- **HUD** (`game/hud.gd`): `AMBER_CARD = Rect2(18, 486, 356, 108)`; `draw_amber_helper()` dibuja el marco, la insignia de zorro (`draw_amber_badge`, hecha con polígonos) y el texto envuelto; `draw_amber_pointer()` dibuja anillo, chevrons y chip (o flecha en el borde si el objetivo sale de pantalla) con acento naranja para criaturas y dorado para NPC; la etiqueta se aparta del panel de ambiente cuando está arriba. La tarjeta se oculta durante el tour/tutorial y la pausa (`amber_helper_card_on()`).
- **Textos y archivos**: 12 claves `amber.*` en `game/es.json`; cambios en `game/preview.gd`, `game/hud.gd`, `tools/test_ui.gd`; documentación en `HANDOFF.md`, `docs/DISENO_MAESTRO.md` (sección 4, Fase 6 y sección 28) y `AGENTS.md`. Copias previas en `backups/ambar_20261223/`, `backups/ambar_zorro_20261223/`, `backups/ambar_dinamico_20261223/` y `backups/ambar_trucos_20261223/`.
- **Pruebas**: `tools/test_ui.gd` lógica **301/301** (53 comprobaciones de Ámbar; 15 nuevas de sustos y trucos: susto por golpe y por monstruo cerca, esconderse tras el jugador, calma tras el susto, truco automático, giro en el sitio, salto, reverencia, sentarse, corazón visible, fin del truco y cancelación al moverse). Capturas reales en ventana (sonda temporal retirada; `backups/ambar_trucos_20261223/truco_reverencia.png`, `truco_salto.png`, `truco_giro.png`, `truco_sentado.png`, `susto.png`, recortes `crop_*` y `zoom_*`): corazón sobre Ámbar, reverencia, salto, giro, sentado y susto con «!» junto al lobo; además `backups/ambar_dinamico_20261223/`, `backups/ambar_shot/` y `backups/ambar_zorro_20261223/`. Logs en `backups/ambar_trucos_20261223/test_ui.log` y `shot.log`.
- **Parcial**: guía local básico (misión actual); no combate, no interactúa con objetos ni se sincroniza; no verificado con dos ventanas simultáneas que cada jugador vea solo su zorro (se garantiza porque el nodo no está en la red).

## 9 sexdecies. Efectos pixel-art con pixelfx (Fases A–E, 23/12/2026)

- **Paquete y licencias**: efectos de [pixelfx](https://github.com/patch-gg/pixelfx) (v0.3.1, commit `5294518`, MIT © 2026 Patch y Hugo Duprez). Solo se usa en desarrollo con Node (`node tools/render.mjs <efecto> --sheet --out ...`) para exportar hojas PNG+JSON; el juego no lleva Node ni plugins y dibuja las hojas ya generadas. Repo clonado fuera del juego en `C:/git/pixelfx`. `licenses/pixelfx/LICENSE` (MIT, Patch y Hugo Duprez) y `licenses/pixelfx/NOTICE.md` (avisos de Hugo Duprez/Sprite Fusion, Hollow Crown/rehan-remade y fuente de `gallery/fonts` de Patch, no incluida ni usada). Créditos en el juego: `game/es.json → credits.body` («Efectos pixel-art: pixelfx (patch-gg) y Hugo Duprez · licencia MIT.»).
- **Catálogo** (`game/data.json → fx`, 19 entradas): `click_wave` (ripples, aviso simple del clic, escala 0,006, duración 0,45 s, una sola vez; 24/12/2026), `click_rune` (rune-circle, escala 0,008; sigue en el catálogo pero el clic ya no lo usa desde el 24/12/2026), `double_slash` (escala 0,010), `hit_spark` (escala 0,010), `crit_hit` (escala 0,008), `coin_spin`, `chest_open`, `collect_burst`, `poof`, `disintegrate`, `respawn_beam` (`holy/holy-pillar`) y `brazier`; más 7 variantes `rune_solkar`, `rune_sylvara`, `rune_ignath`, `rune_thalassa`, `rune_chronar`, `rune_aeralis` y `rune_umbros`. Cada entrada guarda `file`, `scale`, `height`, `blend` (`add`/`mix`), `duration`, `space` (`billboard`), `top`, `loop` y `screen_scale`; las variantes añaden `primordial`, `element` y `palette` de 8 pasos con el color del Vínculo en el índice 5 (solkar `#f4d696`, sylvara `#8fe08a`, ignath `#ff8a5c`, thalassa `#7cc4ff`, chronar `#c9a2ff`, aeralis `#9ce8ec`, umbros `#8a7a9c`), archivo `res://assets/fx/pixelfx/arcane/rune-circle-<id>/rune-circle-<id>.json`, en bucle, aditivas, `top: true` y `screen_scale: 0.6` (~1,2–1,3 MB por hoja, ~8,5 MB las 7).
- **Cargador y gestor** (`game/fx_sheet.gd`, `game/fx_manager.gd`, autoload `FxManager` en `project.godot`): `FxSheet` lee el JSON de pixelfx (fotogramas, `frameSize`, `pivot`, `fps`, bucle e imagen), valida y calcula `frame_rect`, `frame_index_at` y `total_duration`. `FxManager` lee `GameData.fx()`, cachea hojas en `sheet_for(id)`, anota fallos en `missing` y ofrece `play_at(effect_id, pos, opts)`, `play_on(effect_id, node, opts)`, `play_screen(effect_id, screen_pos, opts)`, `stop(handle)`, `stop_all()`, `clear()`, `playback_duration(id)`, `stats()` y `reload()`. Los efectos 3D son `Sprite3D` billboard con `StandardMaterial3D` sin luz ni sombra, filtro NEAREST y mezcla aditiva o normal según `blend`, con reserva de hasta 48 nodos (`MAX_POOL`) y 96 activos (`MAX_ACTIVE`); los de pantalla (`ScreenFx`, `CanvasLayer` 30) usan `Sprite2D` con `CanvasItemMaterial` y `Sprite2D`/`scale` (`screen_scale` o `opts.scale`). Si una hoja falta, se usa la hoja antigua de respaldo (`assets/fx/hit.png`, `poof.png`) o no se dibuja nada.
- **Disparadores locales (sin RPC nuevas; todo sale de eventos ya sincronizados)**: ataque (`do_attack` → `life.hit_creature` → `_after_hit` en anfitrión/local y `s2c_hit` en cliente → `spawn_hit_fx`: `double_slash`, `hit_spark` y `crit_hit` si `killed`); muerte de criatura (`life.creature_dust` en el anfitrión y al pasar `DYING → DEAD` en `update_creatures_remote` del cliente → `_on_creature_dust` → `spawn_poof_fx`: `poof`); botín nuevo (`_on_loot_created` en el anfitrión y bolsa nueva en `s2c_loot_sync` → `coin_spin`); abrir botín (`open_loot` → `chest_open`); recoger (`_local_take` y `s2c_loot_grant` → `collect_burst`); clic en el suelo (`try_click_move` → `_start_click_fx`: solo `click_wave` una vez, sin bucle ni `click_rune`; 24/12/2026); muerte del jugador (`start_player_death` en local/anfitrión, `s2c_player_state` DYING y `apply_remote_state` DYING → `disintegrate`); reaparición (`_update_player_death` en `RESPAWNING` con progreso ≥ 0,5 → `respawn_beam`, `holy/holy-pillar` sin actor); braseros fijos del mundo (`_setup_lantern_fx` → `brazier` en `[[-3.1, 15.0], [3.15, 19.9], [-3.1, 22.9]]`). Todo es local: cada proceso ve los mismos efectos sin tráfico adicional.
- **Runas de los Primordiales en la introducción** (`game/login_ui.gd`): los 7 círculos rúnicos se dibujan en pantalla bajo los siete rombos (`INTRO_FX_IDS`, `intro_fx`, `intro_fx_pos(i)`: `INTRO_FX_Y = 532`, `INTRO_FX_STEP = 80`, x = 400..880, escala 0,6); `_start_intro_fx()` los crea solo con `screen == "intro"`, sin ayuda abierta y sin transición, y `_stop_intro_fx()` los retira al salir, abrir la ayuda, ocultarse el menú, entrar en la partida (`enter_game()`) o cerrar el nodo (`_exit_tree()`). Avance en bucle y `stop_all()` al retirarlos; son la única variante de color usada del paquete.
- **Archivos**: nuevos `game/fx_sheet.gd`, `game/fx_manager.gd` (+ `.uid`), `game/assets/fx/pixelfx/**` (hojas PNG+JSON+`.import`), `licenses/pixelfx/`, `tools/test_fx.gd` y `tools/live_fx_check.gd`; modificados `game/project.godot` (autoload `FxManager`), `game/data.json` (catálogo `fx`), `game/game_data.gd` (`fx()`), `game/login_ui.gd`, `game/preview.gd`, `game/hud.gd`, `game/es.json` (créditos), `tools/test_ui.gd`, documentación. Copias previas, staging y capturas en `backups/pixelfx_fase{A,B,C,D,E}_20261223/`.
- **Pruebas**: `tools/test_fx.gd` **111/111** (catálogo, cargador, reproducción, reserva, respaldo, variantes y las 19 hojas sin `missing`); `tools/test_ui.gd` **310/310** (7 círculos en la introducción: orden, fila, pausa con ayuda, retirada al salir y al entrar); `tools/test_systems.gd` **244/244**; `tools/test_net.gd` **host 108/108 + cliente 158/158** (`AETHERION_NET_PORT=7788`, `--user cliente_red --pass secreto_123`); `--headless --import` correcto. Verificación real con 2 procesos (`tools/live_fx_check.gd`, nuevo, cliente `efectos_red`): en 2 ventanas **host 22/22 + cliente 17/17** (el cliente golpea a lobo_1 dos veces, el segundo golpe letal; ambos ven doble tajo, destello, crítico, humo y moneda; el anfitrión derriba al cliente y ambos ven la desintegración y el cliente el rayo de reaparición) y en headless **host 22/22 + cliente 17/17**; capturas revisadas en `backups/pixelfx_faseE_20261223/ventana/` (`host_01..04`, `client_01..05`).
- **Parcial**: efectos revisados por capturas en ventana real, sin medición de rendimiento en equipos lentos (las hojas se cargan bajo demanda; las 7 rúnicas suman ~8,5 MB); las animaciones de ataque y golpe de criaturas siguen siendo provisionales; el paquete pixelfx no se modifica ni se usa en tiempo de ejecución (solo las hojas exportadas); sin RPC nuevas.

## 9 septdecies. Camino del clic y luces de área del jugador y Ámbar (23/12/2026)

- **Camino del clic** (`game/preview.gd`): `_nav_ensure_grid()` construye una vez una rejilla de obstáculos de 0,25 m (`nav_blocked`) con los sólidos de `world.solids` y los props de `town.blockers` inflados por el radio del personaje, y una caché de celdas pisables de 0,5 m (`nav_cache`, `NAV_CELL`); `_nav_cell_height(i, j)` valida centro y borde con los suelos de `world.floors`, desniveles ≤ `max_step`, el estanque (`_nav_pond_at`, con la tarima del embarcadero) y la altura del muelle. `_nav_astar(from, to)` busca el camino con A* (8 direcciones, sin cortar esquinas, coste extra por desnivel, `NAV_MAX_EXPAND` 6000); si el destino no es alcanzable termina en la celda alcanzable más cercana. `_click_build_path()` allana el camino con línea de visión (`_nav_segment_clear`) y añade el destino exacto si `_nav_point_height()` (la misma comprobación que `walk()`) lo permite; `click_path`/`click_path_index`/`click_repaths` guardan el trayecto. `try_click_move()` fija `click_target` y llama a `_click_build_path()`; `_click_move_step(delta)` avanza por los puntos del camino con `walk()` y la velocidad de caminar (o de la montura), orienta `facing`/`motion = "walk"`, avanza de punto al llegar y, si se atasca 0,25 s, recalcula el camino hasta 3 veces antes de detenerse. Se cancela igual que antes (WASD/flechas, ventana modal, chat, pausa, muerte, teletransporte). Las rutas típicas tardan 8–90 ms en trazarse (la primera vez incluye construir la rejilla); un destino inalcanzable agota el límite de expansión en ~0,3 s. Sin RPC nuevas: en red el cliente sigue moviéndose con `walk()` y la validación del anfitrión.
- **Luces de área** (`game/preview.gd`): `_make_ground_aura(size, alpha, color)` crea un `QuadMesh` tumbado en el suelo con `GradientTexture2D` radial aditivo y sin sombra (`StandardMaterial3D` unshaded, `BLEND_MODE_ADD`, `cull_disabled`, filtro lineal); `_light_area_night()` lee `life.day_phase()["night"]` para que la luz sea más tenue de día y más clara de noche. **Jugador**: `_ensure_player_light()` añade a `actor` `player_light` (`OmniLight3D` cálido `(1,0, 0,89, 0,72)`, `PLAYER_LIGHT_RANGE` 3,6 m, energía 0,85 × (0,45 + 0,55 × noche), atenuación 1,1, `light_specular` 0,15, sin sombras; a 1,15 m de alto y desplazado 0,55 m hacia la cámara con `cam_back` para iluminar de frente el billboard) y `player_aura` (`AuraJugador`, `PLAYER_AURA_SIZE` 5,6 m, alfa 0,20 × (0,4 + 0,6 × noche), a 0,02 m sobre el suelo); `_update_player_light()` lo actualiza en `refresh()`. **Ámbar**: `_ensure_amber_helper()` crea `amber_helper_light` (`OmniLight3D` cálido a 1,15 m y 0,5 m hacia la cámara con `cam_back`, `AMBER_LIGHT_RANGE` 2,9 m, energía 0,75 × (0,45 + 0,55 × noche) + 0,04 de pulso) y `amber_helper_aura` (`AuraAmbar`, 4,6 m, alfa 0,17 × …), que se mantiene en el suelo (`amber_helper_ground_y + 0,02`) aunque el zorro salte o haga trucos; ya no hay foco puntual pegado al zorro ni sprites de cola brillante que parecían fuego. **Menú**: el zorro `amber_fox` lleva `amber_aura` (`AuraMenu`, 5,4 m, alfa 0,17 × …) sobre el suelo de la plaza y `LuzAreaMenu` (`OmniLight3D` cálido en `(0,35; 1,35; 0,85)` respecto al zorro, `MENU_AMBER_LIGHT_ENERGY` 0,34, `MENU_AMBER_LIGHT_RANGE` 3,2 m, atenuación 1,0, sin sombras): ilumina el pelaje desde el lado de la cámara sin quemarlo (antes había un foco naranja pegado a 0,42 m con energía 1,45). Capturas revisadas: `noche_frente.png` (noche en el mundo), `dia_final2.png` y `menu_luz_area4.png` en `backups/clic_luces_20261223/ventana/`.
- **Archivos**: `game/preview.gd`, `tools/test_ui.gd`, documentación (`docs/MECANICAS.md`, `docs/DISENO_MAESTRO.md`, `HANDOFF.md`, `AGENTS.md`, `README.md`). Copia previa y capturas en `backups/clic_luces_20261223/`.
- **Pruebas**: `tools/test_ui.gd` lógica **318/318** (8 nuevas: camino que rodea la fuente con 5 puntos y 2,75 m de rodeo, llegada al destino rodeándola, luz de área y halo del jugador, de Ámbar y del menú, halo de Ámbar pegado al suelo al saltar, y zorro sin sprites de fuego); `tools/test_systems.gd` **244/244**; `tools/test_fx.gd` **111/111**. Capturas reales en ventana revisadas (`backups/clic_luces_20261223/ventana/`): noche y día con el héroe y Ámbar visibles dentro de un halo suave, y menú con el zorro limpio sin foco quemado. No se reejecutaron `test_net` ni `test_footsteps` (sin cambios en red ni audio).

---

## 10. Interfaz

### HUD (`hud.gd`)

- **Tarjeta de estado** (arriba izquierda, 356×160): nombre del conjunto (titular), estado si no está vivo (`DERRIBADO`, `MUERTO · x.x s`, `REAPARECIENDO`) o `PROTEGIDO x.x s`; corazón + barra de PV con “actual / máximo”; ataque, defensa y saldo de Aureus con icono; nivel, “XP x / y” (o “NIVEL MÁXIMO”) y barra fina de XP (Fase 4).
- **Panel de ambiente** (arriba derecha, 372 px de ancho): título “Aldea Alba · <preset de luz>”; estado del mundo (“Dia N · HH:MM (dia/noche) · Clima · auto/manual · tiempo normal/rápido/muy rápido”); “Red: <estado>”; “Grupo: N jugadores” si estás en un grupo; “Cuenta: <cuenta>” si el cliente inició sesión con `--user`; aspecto actual (conjunto, ropa, peinado, color, máscara, montura, Aureus); línea de depuración (altura, enfoque, “Guardado: <perfil>” o “no”).
- **Aviso emergente** (abajo centro): último mensaje con color y tiempo; se desvanece en los últimos 0.6 s. Fondo de marco 9-slice.
- **Tarjeta de Ámbar** (abajo izquierda, `AMBER_CARD`, 356×108): insignia de zorro, título «ÁMBAR · COMPAÑERO» y consejo contextual; se oculta en tutorial/tour/pausa. `draw_amber_pointer()` añade la flecha y el chip con nombre y distancia al objetivo (Torvald o Grendar). Detalle en 9 quindecies.
- **Aviso de interacción** (`near_hint`, encima del aviso emergente): "Enter o clic: hablar con <Nombre>, <Título>" cuando hay un NPC a ≤ 3 m; lo dibuja `draw_hint()`.
- **Tutorial** (bajo la tarjeta de estado): tarjeta de 356×176 con contador «Tutorial · n de 6», título, texto, pista de teclas, 6 rombos de progreso y botón «Saltar tutorial», más panel de demostración animada de 356×232 debajo; tour modal de 5 diapositivas animadas (`TOUR_PANEL` 940×612) al entrar con personaje nuevo; flecha/chip «Torvald, el herrero · N m» y resaltado «TUTORIAL» en la opción de misión del diálogo; solo con un personaje de cuenta que tenga el tutorial en curso (`draw_tutorial()`, `draw_tutorial_demo()`, `draw_tutorial_pointer()`, `draw_tutorial_tour()`, Fase E).
- **Ayuda de teclas** (abajo izquierda): 3 líneas con todos los controles (incluye Enter para hablar con NPC y clic en cadáver/bolsa/NPC).
- `H` oculta/muestra todo el HUD (no las ventanas).
- **Cursor**: flecha pixel-art dorada de 32×32 (`game/assets/ui/cursor_arrow.png`, generada por `tools/make_cursor.py`, vista previa en `docs/cursor_preview.png`), aplicada al arrancar con `_setup_cursor()` (`Input.set_custom_mouse_cursor`, punto activo en 1,1), también en el menú; en modo headless no se aplica.
- Marcos e iconos: `assets/ui/frame.png`, `ribbon.png`, `bar_bg.png`, `bar_fill.png`, iconos `icon_*.png` (92 archivos en `assets/ui/`), generados por `tools/make_ui.py`.

### Notificaciones (`preview.gd → notify`)

- `notify(texto, color, segundos)` escribe en `combat.message` si el mensaje actual ya casi expiró (`message_time <= 0.15`) o está vacío; si no, encola en `notice_queue` (máximo 8; se descartan los más viejos). `_flush_notices` muestra el siguiente cuando el actual expira.
- Los avisos de muerte y reaparición del propio jugador **no** se encolan: se escriben directo en `combat.message` para verse de inmediato.
- Colores: crema `f2e6c8` (golpes), dorado `ffd27a` (botín/Aureus/derrota), naranja `ffb35c` (avisos/caducidad/inventario lleno), rojo `ff8a72` (daño/muerte/inventario lleno grave), cian `9ce8ec` (reaparición/protección), gris `b8ae94` (sin botín/lejos).
- Eventos con aviso: objeto recogido, inventario lleno (total o parcial), Aureus obtenido, botín recogido, botín caducado, botín protegido, demasiado lejos del botín, no hay botín cerca, personaje muerto, personaje reaparecido (con protección), golpe asestado, criatura derrotada, criatura derrotada por otro, daño recibido, criatura soltó botín (en red).
- En red, el anfitrión envía `s2c_notify(texto, color, segundos)` para los avisos globales (botín soltado, caducado, protegido, lejos).

### Ventana de personaje

Ver sección 5. Colores y marcos compartidos con el HUD.

### Ventana de diálogo (`npc_window.gd`)

- Ventana centrada de 720 px de ancho con cinta "DIÁLOGO", retrato del NPC (primer fotograma de su hoja), nombre, título, texto envuelto (`body_lines`) y opciones en filas clicables (`options` = `[{id, text}]`).
- `show_node(npc_id, node)` (llamado desde `preview.show_dialogue_node`) arma el contenido; `option_rect(i)` devuelve el rectángulo de la opción i; `on_press(local_pos)` avisa a `preview.dialogue_choose(option_id)`; `close()` oculta la ventana. Pie: "Elige una opción · Esc para cerrar".

### Ventana de tienda (`shop_window.gd`)

- Ventana centrada de 800×524 px con cinta "TIENDA", título de la tienda y tendero, y cabecera con Aureus y mochila (`bag_entries().size() / 35`).
- Columna izquierda COMPRAR (hasta 8 filas `buy_row_rect(i)`), columna derecha VENDER · MOCHILA (8 filas por página `sell_row_rect(i)`, botones `<`/`>` `sell_prev_rect()`/`sell_next_rect()`, rueda del ratón, `sell_page_count()`); pie con detalle del objeto bajo el cursor ("Mochila vacía" si no hay nada vendible) y botón CERRAR (`close_rect()`).
- `open(npc_id, shop_id)`, `close()`, `is_open()`, `stock_items()`, `sell_items()`, `hovered_item_id()`, `on_press(local_pos)`; clic en COMPRAR/VENDER llama a `preview.request_shop_buy`/`request_shop_sell`; CERRAR llama a `preview.close_talk()`.

### Ventana de subida de nivel (`levelup_window.gd`)

- Ventana centrada de 520×300 con cinta “SUBIDA DE NIVEL”, “¡Nivel N!”, filas con lo ganado (PV máximos, Ataque, Defensa), “XP para el nivel N+1: x / y” (o “Nivel máximo alcanzado”) y botón Continuar (`continue_rect()`).
- No bloquea el juego (`any_modal_open()` no la incluye). Se cierra sola a los 5 s (`LEVELUP_SHOW_TIME`), con Enter, Esc o E, o con clic en Continuar o dentro del panel (`on_press(pos)` devuelve `true` si el clic cae en el panel). La abre `preview._show_level_up` al subir de nivel.

### Ventana de chat (`chat_window.gd`)

- Registro abajo a la izquierda con las últimas 8 líneas de `preview.chat_log` envueltas y coloreadas (global crema, grupo cian con `[Grupo]`) y campo de texto debajo. `open_input()`, `close_input()`, `is_open()`, `set_text(t)`, `submit()`; al enviar llama a `preview.send_chat(text)`; `Y` abre, `Enter` envía, `Esc` cierra. Se cierra si se abre otra ventana modal.

### Ventana de grupo (`group_window.gd`)

- Panel 600×590 con cinta "GRUPO": "TU GRUPO (n/4)" (miembros y ★ líder), invitación pendiente con Aceptar/Rechazar, lista JUGADORES (`group_players()`) con Invitar / En tu grupo / Otro grupo, Salir del grupo y Cerrar. `P` abre/cierra, `Esc` cierra; `build_layout()`, `action_rect(id, pid)`, `on_press(pos)`; las acciones llaman a `preview.group_do(...)`. Ver sección 9 quinquies.

### Ventana de comercio (`trade_window.gd`)

- Panel 720×590 con cinta "INTERCAMBIO": estado `invite` (quién ofrece, Aceptar / Rechazar) o `open` con "Comerciando con <nombre>", TU OFERTA (objetos con quitar y Aureus con -10/-1/+1/+10), OFERTA DE <nombre>, TU MOCHILA paginada de 6 filas, Confirmar / Cancelar intercambio, línea de estado de las confirmaciones y pie "I / Esc para cerrar · clic en tu mochila para ofrecer · ambos deben confirmar". `I` abre/cierra, `Esc` cierra; `build_layout()`, `action_rect(id, arg)`, `on_press(pos)`; las acciones llaman a `preview.trade_do(...)`. Ver sección 9 sexies.

---

## 11. Multijugador (arquitectura y RPC)

### Modelo

- **Anfitrión autoritativo** (`net_mode = "host"`): simula criaturas, clima/tiempo, botín, reservas, vitales de todos y monederos; retransmite posiciones.
- **Cliente** (`net_mode = "join"`, `local_actor_id() = multiplayer.get_unique_id()`): `life.server_driven = true`, `life.remote = true`; propone su posición, que el anfitrión acepta o corrige (velocidad, suelo pisable y `town.blocked`; ver sección 9 quinquies), y envía su estado con sus estadísticas (`hp_max`, `atk`, `def`, `reach`, `atk_cd_max`), que el anfitrión limita a rangos (hp_max 1–100000, atk/def 0–1000, reach 1–3.6, cd 0.15–3.0). El anfitrión usa su propia copia de vitales para validar ataques y daño.
- **Servidor dedicado** (`--server`/`--dedicated`): `net_mode = "host"` sin jugador local; no difunde estado propio, no aparece en grupos ni jugadores y guarda las cuentas de los clientes (ver sección 9 sexies).
- **Tick**: `NET_TICK = 0.1 s` (10 Hz). El anfitrión envía en cada tick `s2c_state` (propio) y `s2c_creatures`; cada 5 ticks (2 Hz) `s2c_world` y `s2c_loot_sync`. El cliente envía `c2s_state` en cada tick.
- Al unirse un peer (`on_peer_joined`): el anfitrión crea sus vitales base, le envía `s2c_wallet(0,0,0)`, `s2c_world`, `s2c_creatures`, `s2c_loot_sync`, su propio `s2c_state` (salvo en dedicado) y el de todos los clientes ya presentes; sincroniza los grupos (`_host_group_sync`). Si el cliente trae `--user`, después envía `c2s_login`.
- Al salir (`on_peer_left`): guarda la cuenta del cliente si tenía (`_host_save_account(pid)`), borra estado, vitales, misiones, espejo de mochila (`remote_bags`), progreso (`progress_remote`), reservas pendientes (rollback a la bolsa), `chat_last_ms`, `peer_move`, `peer_grace` y `move_rejects`; lo saca del grupo y borra sus invitaciones (`_host_group_forget`), cancela su comercio (`_host_trade_forget`), elimina al jugador remoto, avisa `s2c_gone` y resincroniza los grupos.
- Los jugadores remotos se dibujan con su aspecto (`look_code`), nombre sobre la cabeza (Label3D), animación (`idle/walk/run/death`), sombra y posición interpolada (`1 − exp(−12·delta)`). Durante `RESPAWNING` el actor remoto se oculta y reaparece en `ALIVE`. No muestran equipo ni arma.
- La cámara y el mundo son locales; cada cliente ve el mundo con la misma hora/clima.

### Lista de RPC (`preview.gd`)

| RPC | Quién la llama | Quién la acepta | Contenido | Efecto |
|---|---|---|---|---|
| `c2s_state(pos, dir, anim, tag, code, stats)` | cliente | anfitrión | posición, dirección, animación, nombre, código de aspecto, estadísticas | Acepta la posición con `_host_accept_position` (si no, corrige con `s2c_pos_correct`); actualiza `net_states[pid]`, `peer_vitals` (límites), nombre; reenvía `s2c_state` a los demás clientes. |
| `s2c_state(pid, pos, dir, anim, tag, code, state_code)` | anfitrión | clientes | estado de un jugador | Crea/actualiza el jugador remoto (aspecto, etiqueta, animación, estado). |
| `s2c_gone(pid)` | anfitrión | clientes | id | Elimina al jugador remoto. |
| `s2c_world(state)` | anfitrión | clientes | `[hora, día, clima, modo_clima, velocidad]` | Aplica tiempo/clima. |
| `c2s_world_ctl(what)` | cliente | anfitrión | `"time"` o `"weather"` | Cicla velocidad o clima y reenvía `s2c_world`. |
| `s2c_creatures(list)` | anfitrión | clientes | instantánea de criaturas | `apply_creature_snapshot`. |
| `c2s_attack(face)` | cliente | anfitrión | dirección (no usada para el impacto) | Valida estado `ALIVE`, enfriamiento y rango; `hit_creature(pos, reach+0.45, atk, sender)`; si hay golpe llama a `_after_hit`. |
| `s2c_hit(attacker_pid, res)` | anfitrión | clientes | resultado del golpe | Destello, número flotante y aviso en todos los clientes. |
| `s2c_player_state(pid, state, name, pos, hp, hp_max, protect, state_t, dmg=0)` | anfitrión | clientes | estado vital | Para el propio pid: `ALIVE` actualiza hp/protección/daño; `DYING` inicia muerte; `DEAD` fija estado. Para otros: `apply_remote_state`. |
| `s2c_respawn(pos, hp_restore, protect)` | anfitrión | cliente afectado | punto y protección | Inicia `RESPAWNING` local con teletransporte y fundido. |
| `s2c_loot_sync(list)` | anfitrión | clientes | instantánea de bolsas | `apply_loot_snapshot` (crea/actualiza/borra bolsas y marcadores). |
| `s2c_loot_removed(bag_id, reason)` | anfitrión | clientes | id y motivo | `apply_bag_removed`. |
| `c2s_loot_take(bag_id, item_id)` | cliente | anfitrión | bolsa y objeto | `_host_validate_and_take`. |
| `s2c_loot_grant(pickup_id, item_id, qty)` | anfitrión | cliente | reserva concedida | `receive_item`; responde `c2s_loot_result`. |
| `c2s_loot_result(pickup_id, moved)` | cliente | anfitrión | unidades guardadas | Confirma reserva; devuelve el resto a la bolsa. |
| `s2c_loot_denied()` | anfitrión | cliente | — | Marca la petición como rechazada en `loot_batch`. |
| `s2c_wallet(balance, earned, spent)` | anfitrión | clientes | monedero | `set_wallet`; si sube el saldo, aviso de Aureus obtenidos (o suma al lote de TOMAR TODO). |
| `s2c_quest(state)` | anfitrión | cliente afectado | estado de misiones del cliente | `quests.apply_state(state)`; si el diálogo está abierto, lo refresca. |
| `c2s_quest(action, qid)` | cliente | anfitrión | `"accept"` o `"claim"` y misión | Valida estado `ALIVE`, cercanía al NPC (≤ 3.75 m) y estado; en `claim` abona la recompensa; responde `s2c_quest` (y `s2c_notify`/`s2c_wallet`). |
| `c2s_shop_buy(item_id)` | cliente | anfitrión | objeto | Valida cercanía a tienda, stock y saldo; cobra, reserva en `pending_buys` y envía `s2c_shop_buy`. |
| `s2c_shop_buy(seq, item_id, balance, earned, spent)` | anfitrión | cliente | compra reservada | Fija el monedero, entrega 1 objeto y confirma con `c2s_shop_buy_result`. |
| `c2s_shop_buy_result(seq, moved)` | cliente | anfitrión | confirmación (1 o 0) | Cierra la reserva; si `moved == 0`, reembolsa y avisa "Mochila llena: compra reembolsada". |
| `c2s_shop_sell(item_id)` | cliente | anfitrión | objeto | Valida cercanía a tienda, precio de venta y que el objeto esté en `remote_bags`; abona el 40 % y envía `s2c_shop_sell`. |
| `s2c_shop_sell(item_id, gain, balance, earned, spent)` | anfitrión | cliente | venta validada | Quita 1 objeto de la mochila, fija el monedero y avisa "Vendes …". |
| `s2c_progress(level, xp)` | anfitrión | cliente afectado | nivel y XP validados | `combat.set_progress`; si sube el nivel, ventana de subida y aviso. |
| `s2c_notify(text, color, seconds)` | anfitrión | clientes | aviso | Muestra el aviso en cola. |
| `c2s_chat(channel, text)` | cliente | anfitrión | `"all"` o `"group"` y texto | `_host_chat`: valida remitente, canal, grupo, longitud y frecuencia; reparte `s2c_chat`. |
| `s2c_chat(channel, pid, from_name, text)` | anfitrión | clientes | mensaje | `_push_chat` en `chat_log` (canal `all` o `group`). |
| `c2s_group(action, target)` | cliente | anfitrión | `invite`/`accept`/`decline`/`leave` y pid | `_host_group_action`; cada cambio se reparte con `s2c_group`. |
| `s2c_group(state)` | anfitrión | clientes | `groups`, `peer_group`, `names`, `invite` | Copia en `group_view`; avisa una vez de la invitación nueva. |
| `c2s_login(user, password, display_name)` | cliente | anfitrión/servidor | cuenta y contraseña | Valida formato, sesión única y `account_auth`; crea o carga el perfil y responde `s2c_login`. |
| `s2c_login(ok, error, display_name, data, created)` | anfitrión/servidor | cliente | resultado y perfil | Aplica el perfil con `SaveGame.apply`; avisos «Cuenta creada» / «Sesión iniciada» / «Cuenta rechazada». |
| `c2s_trade(action, payload)` | cliente | anfitrión/servidor | acción y datos | `_host_trade_action`: `request`, `accept`, `decline`, `offer_item`, `offer_gold`, `confirm`, `cancel`. |
| `s2c_trade(view)` | anfitrión/servidor | cliente | estado del intercambio | Copia en `trade_view`; abre/cierra la ventana y avisa de ofertas. |
| `s2c_trade_result(seq, removed, rem_gold, added, add_gold, balance, earned, spent)` | anfitrión/servidor | cliente | resultado del intercambio | Aplica el resultado en el cliente y responde `c2s_trade_result`. |
| `c2s_trade_result(seq, leftover)` | cliente | anfitrión/servidor | sobrantes | Devuelve al anfitrión lo que no cupo en la mochila. |
| `s2c_pos_correct(pos, notice=true)` | anfitrión | cliente afectado | posición aceptada y aviso | Fija `point`; con `notice` muestra "Posición corregida por el anfitrión". |
| `c2s_warp(index)` | cliente | anfitrión | índice de punto de aparición | Valida remitente, estado `ALIVE` e índice; `host_teleport_peer` (corrección sin aviso). |

### Validaciones del anfitrión

- Ataque: remitente válido, `state == "ALIVE"`, `attack_cd <= 0`; fija el enfriamiento al `atk_cd_max` del cliente (limitado por el anfitrión); alcance efectivo = `clamp(reach + 0.45, 1.0, 4.0)` para compensar latencia; ataque efectivo = `clamp(atk, 1.0, 500.0)`.
- Daño a jugadores: solo a `ALIVE` sin protección; defensa restada; mínimo 1; el anfitrión decide muerte y reaparición.
- Botín: estado `ALIVE`, propiedad (`can_take`), distancia ≤ 4.2 m, objeto existe; reserva con confirmación o rollback.
- Monedero: el anfitrión es la única fuente de `s2c_wallet` (los clientes no pueden fijar su saldo).
- Misiones: remitente válido, estado `ALIVE`, misión existente, cercanía al NPC de la misión (≤ 3.75 m) y transición válida (`none → active`, `active → done` solo con `kills >= need`); la recompensa se abona una sola vez.
- Tienda: remitente válido, estado `ALIVE`, cercanía a un NPC con tienda (≤ 3.75 m), objeto en el stock (`c2s_shop_buy`), saldo suficiente, precio > 0 y reserva confirmada; en la venta, precio de venta > 0 y objeto presente en `remote_bags` (espejo de lo que el anfitrión le entregó y no ha vendido). El anfitrión ignora el inventario declarado por el cliente.
- Experiencia y nivel (Fase 4): `progress_remote[pid] = {level, xp}`; solo suma XP por criaturas derrotadas con el ataque validado del cliente (`c2s_attack` → `_after_hit`), con el valor `xp` de `data.json`; el cliente no puede pedir XP y solo aplica `s2c_progress`. Las estadísticas con bonificación de nivel siguen declaradas por el cliente con topes.
- Movimiento: remitente válido, estado `ALIVE`, coordenadas finitas, `|y| ≤ 200`, `ground()` pisable y `town.blocked()` falso; desplazamiento horizontal ≤ `12.5 m/s × tiempo + 0.75 m` (crédito de retraso máximo 0.35 s); si no cumple, conserva la última posición válida y corrige con `s2c_pos_correct`. Los estados no `ALIVE` no mueven la posición. Los teletransportes solo los ordena el anfitrión (reaparición o `c2s_warp` con índice válido y estado `ALIVE`, con 600 ms de gracia). No se valida la trayectoria intermedia.
- Chat: remitente en `peer_vitals`, canal `all` o `group`, pertenencia al grupo en canal de grupo, texto saneado (máx. 140) y 350 ms entre mensajes por cliente; el nombre lo pone el anfitrión.
- Grupos: acciones `invite`, `accept`, `decline`, `leave`; destinos existentes y libres, tope de 4 miembros, invitaciones de 15 s; el anfitrión decide líder, disolución y estado que reciben los clientes.
- Cuentas: formato de cuenta/contraseña, una sesión por cuenta, contraseña verificada en la tabla `accounts` (SHA-256 con sal); el perfil se carga y guarda solo en el anfitrión/servidor.
- Comercio: remitente válido, ambos vivos, a ≤ 3,5 m, sin otro intercambio, ofertas con objetos de la mochila del cliente (nunca equipados; máximo 6 tipos) o Aureus ≤ saldo, confirmaciones reiniciadas al cambiar la oferta, validación final y ejecución atómica; cancelación por muerte, distancia o desconexión.
- Tiempo/clima: solo el anfitrión aplica cambios; los clientes lo piden con `c2s_world_ctl`.
- Sin validación: las **estadísticas** las declara el cliente (con topes, incluida la bonificación de nivel); un cliente puede pedir botín dentro de la distancia que declare su posición aceptada; el espejo de mochila no conoce los objetos equipados del cliente (el comercio seguro valida con ese espejo y el monedero del anfitrión); no hay validación de trayectoria entre estados.

---

## 12. Configuración (`game/data.json`)

```jsonc
{
  "timings": {
    "player_dying_time": 0.75,          // DEAD: animación de muerte
    "player_dead_time": 2.5,            // tiempo en el suelo antes de reaparecer
    "player_respawn_transition": 0.7,   // fundido + teletransporte
    "player_spawn_protection": 6.0,     // protección tras reaparecer (s)
    "player_respawn_spot": 0,           // índice del punto seguro (0 = Puerta Sur)
    "player_respawn_hp_ratio": 1.0,     // fracción de vida al reaparecer (0.05-1.0; 1.0 = 100 %)
    "monster_death_anim": 0.55,         // duración de DYING antes del cadáver/botín
    "loot_lifetime": 120.0,             // caducidad de la bolsa (s)
    "loot_warning": 20.0,               // umbral de aviso naranja (s)
    "loot_ownership": 30.0,             // propiedad temporal (s)
    "loot_reach": 3.2                  // alcance para abrir/recoger botín (m)
  },
  "loot_share_participants": true,      // los que dañaron a la criatura pueden tomar durante la propiedad
  "economy": {
    "currency_name": "Aureus", "currency_plural": "Aureus",
    "starting_aureus": 0, "sell_ratio": 0.4,
    "prices": { /* 30 ids → entero */ }
  },
  "progression": {
    "max_level": 10, "xp_base": 100, "xp_growth": 1.5,
    "hp_per_level": 10, "atk_per_level": 1, "def_per_level": 1
  },
  "creatures": { /* lobo, goblin, orco, trol, jefe; cada uno con "xp" */ },
  "spawns": [ /* 7 spawns */ ],
  "npcs": { /* torvald (pos, facing, sheet, shop, quest, greet, lore), maren (pos, facing, sheet, greet, grendar, brokhar) */ },
  "quests": { /* caza_grendar: title, npc, kind, need, reward_aureus, offer, active, ready, claimed */ },
  "shops": { /* herreria: name, items[8] */ },
  "footsteps": { /* superficies, zonas, weather, wet_layer, puddle, mount, heavy_gear */ },
  "sfx": { /* bus, ui_bus, marker_suffix, cues[26], weapons, impacts, creature_kinds */ },
  "fx": { /* 19 efectos: file, scale, height, blend, duration, space, top, loop, screen_scale; variantes con primordial, element y palette[8] */ }
}
```

- `game/game_data.gd` lee el JSON con caché estático (`all`, `reload`, `timings`, `timing(key, fallback)`, `economy`, `creatures`, `spawns`, `share_participants`, `price(id)`, `npcs`, `npc(id)`, `quests`, `quest(id)`, `shops`, `shop(id)`, `progression`, `progression_value(key, fallback)`, `max_level()`, `xp_to_next(level)`, `creature_xp(kind)`, `audio()`, `audio_boss_phase()`, `sfx()`, `footsteps()`, `fx()`).
- Para añadir criaturas, spawns, objetos de botín, precios, tiempos, progresión, NPC, misiones o tiendas se edita `data.json` (los objetos nuevos también deben existir en `combat.gd → ITEMS` para poder entrar al inventario).

---

## 13. Arte y recursos

- **Héroe y aspecto** (`assets/wardrobe/`, 362 archivos): hojas de 32 px con **14 columnas × 8 filas** (448×256): columnas 0–1 reposo, 2–5 caminar, 6–9 correr, **10–13 muerte**; filas S, SE, E, NE, N, NW, W, SW. Capas a pie: `body`, `clothes_*`, `hair_*`, `mask_*`, `outfit_*`, `equip_*`, `swing_*` (barrido de 4 columnas). Montado: celdas de 48 px (672×384), capas `mount_<montura>_<clave>`, `ride_<clave>`, `ride<equipo>`, `mounthead_*`, `ridehair_*`, `ridemask_*`, `rideswing_*`.
- **Aspecto de creación (Fase C refinada)**: hojas en gris de 14×8 celdas de 32 px `char_body_a/b`, `char_eyes`, `char_hair_1..9`, `char_hairback_2/6/7/8`, `char_beard_1..7` y ropas `clothes_<verde|azul|rojo|cuero|paladin|negro>_b.png`; paleta de 3 tonos con `game/shaders/char_palette.gdshader` (3D) y `game/char_tex.gd` (UI); generador `tools/make_char.py`; vista previa `docs/character_preview.png`.
- **Armas visibles**: `espada_hierro`, `espada_acero`, `hacha_guerra`, `daga`, `lanza`, `mazo`, `baston_arcano` (a pie y montado) + `swing_*`.
- **Equipo visible**: armaduras, cascos, escudos, botas, amuletos, anillos (iconos). Escudo a caballo (`shield_ride`): escudo pequeño pegado al costado del jinete (detrás en lateral y junto a su brazo izquierdo de frente o de espaldas), sin tapar al jinete ni a la montura; vale para los 8 ángulos, las 10 animaciones y todas las monturas y conjuntos.
- **Criaturas**: `assets/hero_sheet.png`, `orc_sheet.png`, `troll_sheet.png`, `goblin_sheet.png`, `lobo_sheet.png` (640×256; 14 columnas base + ataque 14–17 + golpe 18–19; `docs/creatures_combat_preview.png` muestra las columnas nuevas del orco) y `assets/ambar_sheet.png` (hoja propia del zorro Ámbar, generada por `tools/make_ambar.py`; `docs/ambar_preview.png`).
- **Efectos**: `assets/fx/hit.png` (4 fotogramas de 32 px), `assets/fx/poof.png` (nube de polvo de 4 fotogramas de 32 px), `assets/fx/loot_bag.png` (bolsa de botín); `hit.png` y `poof.png` quedan como respaldo si falta pixelfx.
- **Efectos pixelfx** (sección 9 sexdecies): 19 hojas PNG+JSON en `game/assets/fx/pixelfx/<categoría>/<efecto>/<efecto>.{png,json,import}` (12 del paquete y 7 variantes en `arcane/rune-circle-<primordial>/`), exportadas en desarrollo con Node (`tools/render.mjs` del repo `patch-gg/pixelfx`, v0.3.1) y con licencia MIT en `licenses/pixelfx/LICENSE` y `NOTICE.md` (© 2026 Patch y Hugo Duprez; avisos de Hugo Duprez/Sprite Fusion, Hollow Crown/rehan-remade y fuente de `gallery/fonts` no incluida); créditos en `game/es.json → credits.body`.
- **Sonido**: `assets/sfx/*.wav` (87 archivos, 22050 Hz, mono, 16 bits): 13 efectos base (`swing`, `hit`, `creature_hurt`, `creature_death`, `creature_attack`, `player_hurt`, `player_death`, `respawn`, `pickup`, `aureus`, `loot_open`, `take_all`, `error`), 3 de interfaz (`click`, `confirm`, `back`), 45 de pasos y capas (`step_hierba/tierra/piedra/madera/barro/agua_poco_profunda_1..5`, `step_mojado_1..4`, `step_charco_1..4`, `step_casco_1..4`, `step_tintineo_1..3`), 24 efectos propios del personaje (`ataque_arma`, `ataque_daga`, `ataque_espada_hierro`, `ataque_lanza`, `ataque_espada_acero`, `ataque_hacha_guerra`, `ataque_baston_arcano`, `ataque_mazo`, `impacto_arma`, `impacto_magico`, `impacto_mazo`, `equipar`, `guardar`, `monedas_pagar`, `ventana_abrir`, `ventana_cerrar`, `campanario`, `grunido_lobo`, `grunido_goblin`, `grunido_orco`, `grunido_trol`, `grunido_jefe`, `grunido_criatura`, `grunido_ambar`) y 2 de prueba de audio.
- **UI**: `assets/ui/` (92 archivos): marcos `frame.png`, `ribbon.png`, `bar_bg.png`, `bar_fill.png`, iconos `icon_<id>.png` de los 30 objetos, `icon_aureus`, `icon_loot` (provisional), `icon_none`, `icon_sword`, `icon_shield`, `icon_heart`, `icon_clock`, etc.
- **Generadores** (`tools/`): `death_frames.py` (añade las 4 columnas de muerte), `combat_frames.py` (añade ataque y golpe), `make_sounds.py` (efectos base, 45 WAV de pasos y 24 efectos propios del personaje), `make_poof.py` (nube de polvo), `make_hero.py`, `make_monsters.py` (orco, trol, goblin, lobo, jefe; aplica también `add_combat_columns`), `make_wardrobe.py`, `make_equipment.py`, `make_mounts.py`, `make_textures.py`, `make_ui.py`, `make_villagers.py`.
- Tras regenerar arte: `tools/Godot_v4.8-stable_win64_console.exe --headless --import --path game`.
- Vistas previas en `docs/`: `creatures_preview.png`, `creatures_combat_preview.png`, `monsters_x4.png`, `hero_sheet_x4.png`, `wardrobe_preview.png`, `wardrobe_mounts.png`, `equipment_preview.png`, `ui_preview.png`, y capturas `shot_*.png` (combate, loot, char_window, death, world_loot, gear, etc.).

### Fábrica de assets (Asset Factory) — propuesta (23/12/2026)

- **Estado**: propuesta recibida; pendiente de auditoría (Fase 0) y aprobación explícita; **sin implementar** (aún no existen `art/`, `.agents/skills/` ni `tools/asset_factory/`). Documento completo: `docs/ASSET_FACTORY_MASTER.md`; resumen y estructura adaptada: `docs/DISENO_MAESTRO.md` (sección 29).
- **Qué será**: fábrica independiente del gameplay en `tools/asset_factory/` (Python 3.11+, Pillow, API HTTP/WebSocket de ComfyUI local, Blender opcional) que genera, procesa, valida y documenta assets en `art/source/` (originales inmutables), `art/processed/` (regenerable), `art/approved/` (solo con aprobación humana) y `art/manifests/`, con workflows reales exportados de ComfyUI; estado inicial `pending_review`.
- **Reglas**: no reescribir sistemas existentes; no inventar nodos, IDs, modelos ni parámetros de ComfyUI; no aprobar automáticamente; batch size 1 y workflows ligeros (RTX 3060 de 6 GB); modelos pesados y cachés fuera de Git.
- **Convenciones actuales a respetar**: celdas pixel-art de 32 px (aspecto y equipo a pie en hojas de 14 columnas × 8 filas, 448×256; montado con celdas de 48 px, 672×384), criaturas de 20 columnas (640×256: reposo 0–1, caminar 2–5, correr 6–9, muerte 10–13, ataque 14–17, golpe 18–19), 8 direcciones (S, SE, E, NE, N, NW, W, SW), filtro NEAREST e importación con `--headless --import --path game`; generadores actuales en `tools/make_*.py`.

---

## 14. Pruebas existentes

- `tools/test_fx.gd` (Fases B–E, 23/12/2026): **111/111 PASS** (lectura de `data.json → fx`, cargador de hojas, reproducción única y en bucle, reserva de instancias, respaldo, mezcla aditiva/normal, 7 variantes rúnicas y las 19 hojas cargadas sin `missing`). `tools/live_fx_check.gd` (nuevo): verificación real con 2 procesos (anfitrión `--host` con base temporal y cliente con cuenta `efectos_red`): en 2 ventanas reales **host 22/22 + cliente 17/17** y en headless **host 22/22 + cliente 17/17** (golpe, golpe mortal, humo, moneda, desintegración y rayo vistos en ambos; capturas `host_01..04` y `client_01..05` revisadas en `backups/pixelfx_faseE_20261223/ventana/`).
- `tools/test_ui.gd` (Fases B–E; 310/310 el 23/12/2026): lógica **310/310** (pantallas, textos, opciones, validación, cuenta atrás, ayuda y clave; personajes, creación con aspecto v1, paletas, pestañas y colores bloqueados, Aleatorio, Girar, vista previa, envío y errores; introducción: abrir desde Opciones, anterior/siguiente/saltar, primera entrada con personaje nuevo y entrada en partida; tutorial: claves de `es.json` y `hud.gd`, tarjeta y demo del HUD, disparadores reales —caminar, cámara, E, Torvald, misión, ataque—, orden libre, salto con clic y ocultar al terminar; tour animado: apertura, bloqueo de teclas/cámara, avance con Enter/clic/Espacio, Esc, cierre, vuelta a la tarjeta; señalamientos y efectos: baliza, anillo, partículas, estallido de 0,65 s, puntero con distancia, resaltado de opciones en diálogo y limpieza; reset); red real con servidor dedicado aislado: registro **52/52** (personaje nuevo ve la introducción y «Saltar» la marca como vista; tour inicial abierto, E bloqueada, recorrido con Enter, tarjeta y baliza tras el tour, avance y salto en el paso 2) y login **21/21** (la introducción no se repite; el tutorial hecho persiste y no se repite). Se copia a `game/_test_ui.gd` y se borra tras las pruebas.
- `tools/test_systems.gd`: 224 comprobaciones automáticas (en un jugador). Usa una carpeta temporal propia para el guardado (`SaveGame.override_dir`). Cubre estados de muerte, tiempos, reaparición y protección, criaturas (estados, daño, muerte, cadáver, respawn, jefe), botín (creación, caducidad, propiedad, recogida, inventario lleno, TOMAR TODO), Aureus (monedero, compra/venta), HUD/ventanas, datos, la sección 8 de Fase 3 (NPC, diálogo, misión, tienda e historias), la sección 9 de Fase 4 (XP por criatura, subida de nivel, bonificaciones, ventana de nivel, cierre con botón/Esc, tope máximo y recalc), la sección 10 de Fase 5 (guardado: perfil, slug, ida y vuelta de aspecto/inventario/equipo/monedero/nivel/XP/derrotas/misiones, cabecera SQLite 3, sin archivos `.json`, lectura de tablas, dos perfiles en la misma base, `delete` selectivo, base corrupta, perfil de versión 99, saneado de datos manipulados, tope de 35 espacios, aspecto inválido y `SaveGame.disabled`) y la sección 11 de Fase 5 (chat y grupos en un jugador: `sanitize_chat_text`, `send_chat`, `/g` sin grupo, `chat_log`, ventana de chat con `Y`/`Enter`/`Esc`, `group_do` sin red, ventana de grupo con `P`/`Esc` y helpers vacíos), y la sección 12 de Fase 5 (cuentas de cliente: slug, hash con sal, crear/autenticar/eliminar, contraseña incorrecta, compatibilidad con bases de 5 tablas; comercio en un jugador; modo dedicado). Resultado tras Fase A (22/12/2026): **224/224 PASS** (sección 12 reescrita para AuthStore/migración v2). Tras la Fase D (22/12/2026): **244/244 PASS** (bloque de Aspecto con el sexo bloqueado y el cuerpo B conservado). Tras la Fase E (22/12/2026): **244/244 PASS** (regresión de HUD y preview con el tutorial).
- `tools/test_footsteps.gd` (Fases A–E, 23/12/2026): **327/327 PASS** (zonas, prioridad y empates, caché por celdas, visor F3, superficies y archivos, muestras y no repetición, fotogramas de apoyo, pool local/remoto 3D, lluvia y barro, charcos, montura, equipo pesado, tarima del embarcadero pisable, catálogo de 26 cues con WAV propios (ataque de las 7 armas y sin arma, impacto físico y de mazo), tintineo remoto, campanario, gruñidos, Ámbar, guardado y oyente 3D en el jugador). `tools/test_systems.gd` **244/244 PASS** y `tools/test_net.gd` **host 108/108 + cliente 158/158** (23/12/2026, con `AETHERION_NET_PORT=7788` y el cliente con `--user cliente_red --pass secreto_123`). `tools/live_footsteps_check.gd` (nuevo): verificación real con 2 procesos (anfitrión que escucha y cliente que camina y corre con W y Shift inyectados; el anfitrión lo lleva al inicio de cada tramo con `host_teleport_peer`): en 2 ventanas con WASAPI **host 189/189 + cliente 166/166** (plaza/piedra, campo/hierba, campo con equipo pesado, terraza/madera, tarima del embarcadero/madera, charco ancho en la plaza con lluvia y campo mojado con capa `step_mojado_*`; el anfitrión oye las muestras correctas caminando y corriendo a 2,4–5,3 m y el tintineo 3D del equipo pesado, con voces 3D en bus SFX, `max_distance` 15 m y pico real del bus SFX −14,1 dB) y en headless **host 188/188 + cliente 166/166**; logs en `backups/pasos_cierre2_*.log`.
- `tools/test_auth.gd` (Fase A; actualizado a esquema v3): 4 procesos (host con pruebas locales de AuthStore + client_a, client_b, client_version y verify) → host **106/106**, client_a 7/7, client_b 6/6, client_version 3/3, verify 7/7 = **129 PASS**; cubre registro, duplicado, contraseña débil, login correcto/incorrecto, bloqueo 60→120 s, límite IP, recuperación con regeneración de clave, suspensión, personajes, desbloqueos por defecto (66) y desbloqueo de fantasía con `source="barber"`, borrado de desbloqueos, marcado de `intro_seen` como vista (Fase D), migración 1→2→3 y de cuenta SHA-256, copia diaria con rotación de 7, RPC sin autenticar, sesión duplicada con takeover, versión distinta y persistencia en un proceso nuevo.
- `tools/test_net.gd`: prueba con 2 procesos (anfitrión + cliente). Resultado (22/12/2026): **host 108/108 PASS, cliente 158/158 PASS**, sin errores de script; incluye las fases G (misión, compra y venta), H (XP y nivel), I de Fase 5 (chat global y de grupo, saneado, límite de frecuencia, rechazo de canal de grupo sin grupo, invitaciones, aceptar/rechazar, grupo de 2, salida de un miembro, disolución y salida del anfitrión), M de Fase 5 (validación de movimiento: rechazo de salto, posición fuera del mundo, `c2s_warp` válido e inválido, caminata legal aceptada sin rechazos falsos), N de Fase 5 (comercio seguro: oferta inválida rechazada, anti-duplicación con cancelación en la validación final, intercambio real 1 daga ↔ 10 Aureus y ventana abierta) y O de Fase 5 (cuenta de cliente: guardado en el anfitrión con base temporal, contraseña incorrecta rechazada y reingreso con el perfil guardado). Para la puesta en escena de las fases de campo, el anfitrión de pruebas acerca al cliente con `host_teleport_peer`; las caminatas legales se usan en ciudad y en la fase M.
- `tools/live_npc_check.gd`: verificación en vivo de la Fase 3 con ventana real (Vulkan/Forward+) y entrada inyectada (Enter, ratón, Espacio), muestreo de sonidos, pico del bus Master y capturas. Se copia a `game/_live_npc_check.gd` y se ejecuta sin `--headless` con `LIVE_OUT=<carpeta>`. Resultado (22/12/2026): **40/40 PASS**, 10 sonidos reproducidos (`loot_open`, `pickup`, `creature_attack`, `player_hurt`, `swing`, `hit`, `creature_hurt`, `creature_death`, `take_all`, `aureus`), pico del bus Master 0.6 dB; capturas revisadas a ojo.
- `tools/live_net_check.gd`: anfitrión headless junto a Torvald (asigna 100 Aureus de prueba al cliente, le invita a un grupo, le envía un mensaje de chat tras la compra y, cuando el cliente pulsa `I`, acepta el intercambio y le ofrece una daga) + cliente de red con ventana real (Vulkan/Forward+), copiado a `game/_live_net_check.gd` y ejecutado con `TEST_ROLE=host` (con `--headless`) y `TEST_ROLE=client` (sin `--headless`, con `LIVE_OUT=<carpeta>`). El cliente pide el teletransporte al punto 1 (Plaza Mayor) con `c2s_warp` y camina legalmente hasta Torvald (rejilla 1 m + BFS + pasos ≤ 0.2 m, 11 m/s). Resultado (22/12/2026): **37/37 PASS** (cliente conectado, teletransporte y caminata aceptados, anfitrión remoto dibujado, aviso del HUD, diálogo, misión, tienda, compra 100 → 82 y venta 82 → 89, chat global recibido y enviado, invitación de grupo, Aceptar con clic crea el grupo de 2, mensaje `/g` de grupo y cierre con Esc; comercio: `I` abre la ventana con el anfitrión cercano, clic en `+10` ofrece 10 Aureus, ve la daga ofrecida, Confirmar completa el intercambio con +1 daga y −10 Aureus (89 → 79), aviso «Intercambio completado» y la ventana se cierra); capturas 30–40 generadas, revisadas a ojo las 34 y 36–40 (las 30–33 se revisaron en la sesión anterior; la 35 no se revisó).
- `tools/test_server.gd` (nuevo): prueba del servidor dedicado en 2 procesos headless con base de guardado temporal (`AETHERION_TEST_SAVE_DIR`; `TEST_ROLE=server` con `--server` y `TEST_ROLE=client` con `--join --user dedicado --pass clave1234 --name Dedicado`). Resultado (22/12/2026): **servidor 13/13 PASS, cliente 10/10 PASS** (modo dedicado sin perfil local y con cuentas activas, cliente conectado sin actor del servidor, perfil nuevo con objetos iniciales, teletransporte al punto 1 y chat validados por el servidor, HUD «Cuenta: dedicado», y cuenta guardada en SQLite al desconectarse con nombre, nivel y objetos iniciales). Arranque real verificado con `timeout 4 tools/Godot_v4.8-stable_win64_console.exe --headless --path game -- --server`: imprime «AETHERION servidor dedicado en el puerto 7777».
- `tools/live_two_clients_check.gd` (nuevo): verificación con 2 clientes en ventana real simultáneos y anfitrión headless (`TEST_ROLE=host|a|b`; base temporal para el anfitrión). `ClienteA` y `ClienteB` usan cuentas nuevas (`--user cliente_a` / `cliente_b`), reciben 100 y 50 Aureus de prueba, se colocan junto a Torvald, hablan por el chat global, A compra una daga (18 Aureus), A inicia el comercio con `I` y ofrece la daga con clic, B pulsa `I`, acepta con clic, ofrece 10 Aureus con `+10` y confirma; el anfitrión valida el intercambio y guarda ambas cuentas en SQLite al desconectarse. Resultado (22/12/2026): **host 16/16 PASS, ClienteA 20/20 PASS, ClienteB 21/21 PASS**; capturas 60–63 revisadas a ojo y borradas.
- `tools/live_levelup_check.gd`: verificación en vivo de la Fase 4 con ventana real y entrada inyectada (E, Esc y clic en Continuar); se copia a `game/_live_levelup_check.gd` y se ejecuta sin `--headless` con `LIVE_OUT=<carpeta>`. Resultado (22/12/2026): **16/16 PASS** (nivel 1 → 2 → 3 → 10 con `add_xp`, HUD con barra de XP, ventana de personaje con nivel, ventana de subida de nivel, cierre con clic y con Esc); 5 capturas revisadas a ojo y borradas.
- `tools/test_save.gd`: prueba de persistencia de la Fase 5 con 2 procesos que comparten `AETHERION_SAVE_DIR` (copiar a `game/_test_save.gd`, `--headless`, `-- --name Prueba`). `SAVE_PHASE=write` crea el personaje con las funciones del juego (daga equipada, hierba x3, 150 Aureus, nivel 2 con 18/150 XP, misión activa 1/1, aspecto y 3 derrotas) y sale con `quit()` sin llamar a `save_now()` (autoguardado al cerrar); `SAVE_PHASE=read` arranca en un proceso nuevo y comprueba que todo se cargó del disco y que "Partida cargada" avisa. Resultado (22/12/2026, Fase C refinada): **write 8/8 + read 13/13 = 21/21 PASS** (incluye el aspecto numérico en `profiles`). El archivo `aetherion.db` resultante se validó con Python `sqlite3` 3.50.4: `PRAGMA integrity_check` = `ok`, `sqlite_master` con las 5 tablas y lectura SQL de todas las filas del perfil. Prueba de estrés temporal del códec (no guardada): 30 perfiles × 35 objetos → 17 páginas, 1015 filas en `inventory`, raíz interior 0x05, `integrity_check` = `ok`; base mínima con tablas vacías: `ok`.
- `tools/live_save_check.gd`: verificación en vivo de la Fase 5 con ventana real en 2 procesos (`SAVE_PHASE=write|read`, `AETHERION_SAVE_DIR` y `LIVE_OUT`); se copia a `game/_live_save_check.gd` y se ejecuta sin `--headless`. Resultado (22/12/2026): **16/16 PASS** (write 6/6: ventana de nivel cerrada con Esc, HUD "Guardado: viajero" y cierre sin `save_now()`; read 10/10: nivel, XP, Aureus, inventario, equipo, misión, aspecto, aviso de partida cargada y ventana de personaje con E); 3 capturas revisadas a ojo y borradas.
- Prueba ad-hoc de Fase 2 (temporal, no guardada en el repo): 34/34 PASS. Comprueba los 13 sonidos cargados y su reproducción, `attack_0`/`hurt_0` en las hojas, `attack_N` durante `ATTACK` y embestida a cero, `hurt_N` + destello en `HURT`, nube de polvo al caer, desvanecimiento del cadáver y de la etiqueta, reseteo en la reaparición, snapshot de 11 campos, `loot_value`/`takeable_count`, TOMAR TODO con mochila llena (solo recoge Aureus y avisa “Inventario lleno”) y animaciones/desvanecimiento replicados en un cliente de criaturas.
- Para ejecutar los scripts de `tools/` hay que copiarlos a `game/` y lanzarlos con `--headless --path game --script res://<archivo>.gd`; después borrarlos. Las herramientas de captura y pruebas antiguas (`shot.gd`, `shot_new.gd`, `walktest.gd`, `nettest.gd`, `test_net.gd`, `live_check.gd`, `live_npc_check.gd`, `live_net_check.gd`, `live_levelup_check.gd`) ponen `SaveGame.disabled = true` para no tocar partidas reales.
- `tools/shot_new.gd` y `tools/shot.gd`: capturas guiadas por variables de entorno (`SHOT_*`).
- Capturas de evidencia: `docs/shot_loot.png` (ventana de botín del jefe), `docs/shot_char_window.png` (personaje, mochila con pilas y Aureus), `docs/shot_world_loot.png` (cadáver del jefe en el mundo), `docs/shot_death.png` (HUD con “DERRIBADO” y personaje caído).
- `tools/live_check.gd`: verificación en vivo con ventana real (Vulkan/Forward+ y audio WASAPI; sin `--headless`). Se copia a `game/_live_check.gd` y se ejecuta con `LIVE_OUT=<carpeta> tools/Godot_v4.8-stable_win64_console.exe --path game --script res://_live_check.gd`; inyecta teclado y ratón por `Input.parse_input_event`, muestrea los sonidos que suenan, mide el pico del bus Master y guarda capturas. Resultado (22/12/2026): **39/39 PASS**, 13/13 sonidos reproducidos, pico Master próximo a 0 dB (−0,4 y 0,3 dB en dos ejecuciones); capturas revisadas a ojo.

---

## 15. Limitaciones y pendientes conocidos

1. **Fase 3 mínima**: 2 NPC fijos sin horarios, 1 misión (`caza_grendar`, no repetible) y 1 tienda (`herreria`). Desde la Fase 5 las misiones y el inventario sí se guardan en local para un jugador y el anfitrión. El comercio seguro entre jugadores existe en versión mínima desde la Fase 5 (sección 9 sexies); no hay más misiones, NPC ni tiendas. En red, el anfitrión lleva un espejo de la mochila vendible de cada cliente (`remote_bags`) y rechaza vender lo que no esté en él; no conoce los objetos equipados, así que un cliente modificado podría vender una vez un objeto equipado que hubiera obtenido sin perderlo. En la compra sí valida cercanía, stock y saldo, con reembolso si no cabe. La Fase 4 es mínima: solo experiencia y niveles (sin clases, profesiones, fabricación ni reputación; el comercio entre jugadores es la versión mínima de la Fase 5); el nivel y la XP se guardan desde la Fase 5.
2. **Cuentas y persistencia en red básicas**: el guardado usa SQLite (Fase 5, `user://saves/aetherion.db`) para un jugador y el anfitrión; los clientes con `--user/--pass` guardan su perfil en el anfitrión/servidor (`acc_<cuenta>`, tabla `accounts`, SHA-256 con sal) y los invitados sin `--user` no guardan nada (al cerrar pierden lo que el anfitrión les dio). Las cuentas no tienen TLS (ENet en claro), límite de intentos de contraseña, recuperación ni gestión dentro del juego; solo hay una sesión por cuenta. El chat y los grupos existen en red, pero no hay amigos, canales privados, historial persistente ni moderación. No se guarda la posición en el mundo ni el estado del mundo/criaturas; el perfil local depende de `--name` (cambiar de nombre o de carpeta de usuario empieza un perfil nuevo). El comercio seguro es 1 a 1 (≤ 3,5 m, objetos de mochila no equipados y Aureus) y no se persiste si el servidor cae a mitad; el servidor dedicado es un modo sin ventana (`--server`) sin consola de administración ni servicio del sistema.
3. **Música y ambiente con marcadores**: el sistema completo de audio (Fases A–F) funciona con marcadores WAV en `game/audio/` (20–24 s de música, 8–10 s de ambiente, 5/3 s de stingers y 7 motivos); faltan los OGG finales de 2–4 min a 44,1 kHz con bucle sin silencio y la escucha humana del balance. Los volúmenes de efectos, música y ambiente ya son configurables en Opciones.
4. **Animaciones de criaturas provisionales**: las columnas de ataque (14–17) y golpe (18–19) se derivan de la pose de reposo por desplazamiento y escala, sin fotogramas dibujados a mano ni arma en movimiento. El retrato del monstruo es el primer fotograma de su hoja. El jefe comparte hoja con el trol.
5. **Ataque sin dirección**: el golpe del jugador (y el de `hit_creature`) impacta a la criatura viva más cercana dentro del alcance, mire hacia donde mire.
6. **IA sin colisiones ni navegación**: las criaturas pueden cruzar props o el estanque al perseguir. No hay ataques a distancia ni habilidades.
7. **Anticheat limitado**: el anfitrión valida la posición (velocidad máxima 12,5 m/s con margen de 0,75 m y crédito de retraso de 0,35 s, suelo pisable, `town.blocked` en el punto de llegada y teletransportes solo por `c2s_warp` o reaparición), pero no comprueba la trayectoria intermedia ni las estadísticas declaradas por el cliente (con topes, incluida la bonificación de nivel). Los clientes podrían pedir botín dentro de la distancia que permita su posición aceptada. El comercio seguro valida con el espejo `remote_bags` y el monedero del anfitrión, no con el inventario completo del cliente.
8. **Equipo no visible en otros jugadores**: los remotos solo muestran el aspecto (ropa/peinado/máscara/montura), no armadura, casco, escudo ni arma.
9. **Detalles de inventario**: los objetos equipados ocupan espacio en el inventario pero no se muestran en la mochila; la ventana de botín y la de personaje muestran contadores distintos (`inventory.size()` vs `bag_entries().size()`). El botín de una criatura puede superar las 15 entradas visibles en la ventana (solo TOMAR TODO las recoge todas).
10. **Verificación en vivo parcial**: el 22/12/2026 se probó en ventana real con teclado y ratón inyectados: Fase 2 (`tools/live_check.gd`, 39/39 PASS: animaciones, polvo, cadáver, ventana de botín y los 13 sonidos), Fase 3 (`tools/live_npc_check.gd`, 40/40 PASS: diálogo, misión, tienda, historias y 10 sonidos en el bus Master), Fase 4 (`tools/live_levelup_check.gd`, 16/16 PASS: HUD con nivel y barra de XP, ventana de personaje con nivel, ventana de subida de nivel, cierre con clic y Esc), Fase 5 (`tools/live_save_check.gd`, 16/16 PASS en dos procesos: guardado al cerrar y carga con nivel 2, 18 XP, 150 Aureus, inventario, daga equipada, misión activa y aspecto) y un cliente de red con ventana real (`tools/live_net_check.gd`, 37/37 PASS: teletransporte al punto 1, caminata legal hasta Torvald, anfitrión visible, diálogo, misión, compra y venta, chat global y de grupo y comercio seguro con ventana: oferta de daga del anfitrión, 10 Aureus con clic en +10, confirmación, +1 daga, −10 Aureus y cierre; capturas 34 y 36–40 revisadas). El servidor dedicado se comprobó con `tools/test_server.gd` (servidor 13/13, cliente 10/10) y en arranque real `--headless -- --server`. También se probó con 2 clientes de ventana real a la vez (`tools/live_two_clients_check.gd`: host 16/16, ClienteA 20/20, ClienteB 21/21; chat, compra, comercio entre clientes y guardado de ambas cuentas). El 23/12/2026 se verificó además el audio en 2 ventanas reales WASAPI simultáneas (`tools/live_audio_check.gd`): tormenta de noche 19/19 y día soleado 13/13, con picos reales en los buses Music y Ambience. Faltan escucha humana del volumen, un ratón físico real y dos PCs distintas; las pruebas de red son con 2 o 3 procesos en la misma máquina. El 23/12/2026 se verificaron los efectos pixelfx con 2 ventanas reales simultáneas (`tools/live_fx_check.gd`: host 22/22 + cliente 17/17) y en headless (22/22 + 17/17).
11. **Semilla fija** (`rng.seed = 20261221`) en `life.gd`: el orden de botín/patrulla se repite igual en cada partida nueva.
12. **Sin sala de espera ni anti-duplicación de nombres de personaje**: cada cliente elige `--name`; las cuentas (`--user`) sí son únicas y el anfitrión/servidor rechaza una segunda sesión de la misma cuenta.

13. **Pasos y efectos del personaje (Fases A–E)**: verificado con contadores, propiedades y pico real del bus SFX en WASAPI, pero sin escucha humana del balance; los 24 efectos propios son WAV sintetizados (`<cue>.wav`, sin marcadores); cada arma y el ataque sin arma tienen su WAV de ataque y el impacto es mágico para el bastón arcano, contundente para el mazo (`impacto_mazo`) y físico propio para el resto (`impacto_arma`); el tintineo de equipo pesado suena en local y en remoto (marca `heavy` sincronizada por los RPC de estado existentes); la tarima del embarcadero es pisable sobre sus tablones (el resto del estanque sigue bloqueado y sin charcos).

14. **Efectos pixel-art (pixelfx)**: las hojas se dibujan en local desde eventos ya sincronizados (sin RPC nuevas); el arte viene de pixelfx (MIT, © 2026 Patch y Hugo Duprez) y los créditos están en el juego y en `licenses/pixelfx/`; las variantes rúnicas son 7 hojas propias (~8,5 MB) que se cargan bajo demanda; los efectos no se probaron en equipos lentos ni con muchos jugadores simultáneos; el respaldo a las hojas antiguas solo cubre impacto y humo.

15. **Fábrica de assets (Asset Factory)**: solo propuesta (sección 13 y `docs/DISENO_MAESTRO.md`, sección 29); no implementada. Pasos pendientes: auditoría (Fase 0), aprobación, esqueleto Python y prueba de conexión con ComfyUI local (no se detectó ComfyUI en ejecución al revisar), procesamiento y QA, personaje de prueba Forest Guardian y ampliación. Mientras no haya aprobación, el arte se sigue generando con los scripts `tools/make_*.py` y las hojas de pixelfx.

---

## 16. Resumen de fórmulas y constantes útiles

- Daño jugador → criatura: `max(1, atk_jugador − def_criatura)`.
- Daño criatura → jugador: `max(1, atk_criatura − def_jugador)`.
- Gracia al ser golpeado: 0.45 s. Protección tras reaparecer: 6 s. Regeneración: 3 PV/s tras 4 s sin daño.
- Ataque del jugador: cd = `cd` del arma en mano derecha (0.30–0.72 s) o 0.55 s sin arma; alcance = `reach` del arma (1.8–3.0 m) o 2.2 m sin arma.
- Base: 100 PV, 10 atk, 0 def.
- Muerte del jugador: 0.75 s (derribo) + 2.5 s (suelo) + 0.7 s (fundido) → 3.95 s hasta reaparecer, más 6 s de protección.
- Botín: 120 s de vida, aviso a los 20 s restantes, propiedad 30 s (dueño + participantes si `loot_share_participants`), alcance 3.2 m (apertura hasta 3.95 m; validación del anfitrión 4.2 m).
- Cadáver de criatura: `corpse_time` s visible; se desvanece en los últimos `CORPSE_FADE` = 1.2 s (transparencia 0 → 1).
- Inventario: 35 espacios; pilas de 99 (materiales) y 10 (reliquia_alba).
- Venta: 40 % del precio de compra.
- Misión `caza_grendar`: 1 derrota de `orco` → 60 Aureus (recompensa única por partida).
- Nivel: `xp_to_next(n) = round(100 × 1.5^(n−1))` (100, 150, 225, 337…; 0 en el nivel 10). Nivel máximo 10. Por nivel: +10 PV máximos, +1 ataque, +1 defensa. XP por criatura: lobo 12, goblin 18, Grendar 35, Brokhar 70, Rey Trol Korrath 180; solo para el golpe final.
- Conversación: alcance 3.0 m para abrir (`TALK_REACH`); se cierra a > 4.0 m (3.75 m en tienda); validación del anfitrión a ≤ 3.75 m; clic en pantalla a ≤ 54 px.
- Red: puerto 7777, 7 clientes máximo, 10 Hz de estado, 2 Hz de mundo/botín, mundo autoritativo del anfitrión. Servidor dedicado sin jugador local con `--server`.
- Cuentas: usuario de 3 a 24 caracteres `[a-z0-9_-]`, contraseña de 4 a 64; perfil `acc_<cuenta>`; SHA-256 con sal aleatoria.
- Comercio: alcance `TRADE_REACH = 3.5` m, invitación `TRADE_INVITE_MS = 20000` ms, máximo `TRADE_OFFER_TYPES = 6` tipos de objeto por oferta, tick de control 0,5 s.

---

## 17. API interna útil para análisis (por archivo)

- **`combat.gd`**: `ITEMS`, `SLOTS`, `SLOT_ACCEPTS`, `State`, `inventory`, `equipped`, `aureus`, `aureus_earned`, `aureus_spent`, `state`, `protect_t`, `hp`, `hp_max`, `atk`, `def`, `atk_cd_max`, `reach`, `level`, `xp`; funciones `receive_item`, `remove_item`, `add_aureus`, `spend_aureus`, `set_wallet`, `price_of`, `sell_price`, `buy_item`, `sell_item`, `equip`, `unequip`, `can_equip`, `default_slot`, `slot_options`, `cycle_slot`, `bag_items`, `bag_entries`, `max_level`, `xp_to_next`, `level_bonus_hp`, `level_bonus_atk`, `level_bonus_def`, `level_gain_text`, `add_xp`, `set_progress`, `progress_text`, `recalc`, `take_damage`, `revive`, `begin_death`, `start_protection`, `set_state`, `tick`, `state_code`, `state_from_code`; señales `wallet_changed`, `inventory_changed`, `state_changed`, `leveled_up`.
- **`life.gd`**: señales `loot_created(bag)`, `loot_changed`, `loot_removed(bag_id, reason)`, `loot_expired(bag)`, `creature_attacked_peer(pid, atk, nombre)`, `creature_dust(pos, height)`; `creatures`, `creature_by_id`, `player_targets`, `player_names`, `local_pid`, `server_driven`, `sfx`, `sfx_cues`, `remote`, `loot_bags`, `loot_order`, `ANIM_COLUMNS`, `CORPSE_FADE`; funciones `build_creatures`, `update_creatures`, `hit_creature(pos, reach, power, pid)`, `reset_aggro(pid)`, `creature_snapshot`, `apply_creature_snapshot`, `_create_loot`, `bag_by_id`, `bag_has_items`, `nearest_bag`, `can_take`, `bag_take`, `bag_put`, `remove_bag_if_empty`, `loot_snapshot`, `apply_loot_snapshot`, `apply_bag_removed`, `clear_loot`, `cycle_time_speed`, `cycle_weather`, `server_state`, `apply_server_state`, `status_text`.
- **`preview.gd`**: `combat`, `life`, `town`, `hud`, `win`, `loot_win`, `npc_win`, `shop_win`, `quests`; `net_mode` (`""`, `"host"`, `"join"`), `sfx`, `poof_frames`, `net_states`, `peer_vitals`, `pending_pickups`, `remote_actors`, `loot_open_id`, `loot_batch`, `talk_npc_id`, `shop_npc_id`, `quests_remote`, `pending_buys`, `remote_bags`, `progress_remote`, `levelup_win`, `levelup_t`, `buy_seq`, `TALK_REACH`, `LEVELUP_SHOW_TIME`, `save_profile_name`, `save_env_off`, `autosave_t`, `AUTOSAVE_INTERVAL`; funciones `saves_enabled`, `save_now`, `load_profile`, `_apply_save_look`, `do_attack`, `start_player_death`, `_update_player_death`, `_begin_respawn`, `_sfx_play`, `poof_fx_frames`, `spawn_poof_fx`, `notify`, `_flush_notices`, `interact_loot`, `try_click_loot`, `open_loot`, `close_loot`, `request_loot_take`, `request_loot_take_all`, `_local_take`, `_notify_take_all_result`, `_host_validate_and_take`, `_update_peer_vitals`, `_host_damage_peer`, `net_tick`, `on_peer_joined`, `on_peer_left`, `upsert_remote`, `apply_remote_state`, `remove_remote`, `clear_remotes`, `rebuild_look`, `cycle_look`, `cycle_look_dir`, `pick_look_value`, `_apply_aspect_look`, `toggle_window`, `player_can_act`, `npc_pos`, `nearest_npc`, `any_npc_window_open`, `any_modal_open`, `close_talk`, `interact_npc`, `try_click_npc`, `show_dialogue_node`, `dialogue_choose`, `npc_name_for`, `accept_quest`, `claim_quest`, `_quest_kill`, `_kill_xp`, `_award_xp`, `_on_leveled_up`, `_show_level_up`, `_close_level_up`, `open_shop_for`, `request_shop_buy`, `request_shop_sell`, `_near_npc_pos`, `_remote_bag_add`, `_remote_bag_take`; además (Fase 5): `trade_win`, `trade_view`, `trades`, `trade_of`, `trade_invites`, `trade_seq`, `pending_trade_results`, `account_state`, `account_name`, `net_user`, `dedicated`, `TRADE_REACH`, `TRADE_INVITE_MS`, `TRADE_OFFER_TYPES`; `accounts_enabled()`, `host_status_text()`, `c2s_login`, `s2c_login`, `_host_account_new_profile`, `_host_account_apply`, `_host_account_profile_data`, `_host_save_account`, `_host_save_accounts`, `trade_state()`, `trade_do()`, `trade_bag_entries()`, `trade_players_near()`, `nearest_trade_player()`, `open_trade_window()`, `close_trade_window()`, `toggle_trade_window()`, `abort_local_trade()`, `c2s_trade`, `s2c_trade`, `s2c_trade_result`, `c2s_trade_result`, `_host_trade_action`, `_host_trade_request`, `_host_trade_accept`, `_host_trade_decline`, `_host_trade_offer_item`, `_host_trade_offer_gold`, `_host_trade_set_confirm`, `_host_trade_execute`, `_host_trade_cancel`, `_host_trade_forget`, `_host_trade_tick`.
- **`trade_window.gd`**: `open()`, `close()`, `is_open()`, `current_state()`, `offer_lines(offer)`, `bag_rows()`, `bag_page_count()`, `build_layout()`, `action_rect(id, arg = "")`, `on_press(pos)`; ventana INTERCAMBIO (720×590, mochila paginada de 6 filas).
- **`save_game.gd`**: `VERSION`, `DEFAULT_PROFILE`, `PROFILE_MAX`, `DB_FILE`, `LOOK_KEYS`, `SCHEMA`, `SCHEMA_V1`, `disabled`, `override_dir`, `ACCOUNT_MIN_NAME`, `ACCOUNT_MAX_NAME`, `ACCOUNT_MIN_PASS`, `ACCOUNT_MAX_PASS`; `save_dir()`, `profile_slug(name)`, `db_path()`, `exists(profile)`, `read(profile)`, `write(profile, data)`, `delete(profile)`, `collect(combat, quests, look, name)`, `apply(data, combat, quests)`, `_sanitize_quests(raw)`, `_add_stack(inv, id, qty)`, `account_slug(name)`, `account_profile(account)`, `account_hash(salt, password)`, `account_exists(account)`, `account_create(account, password, display_name)`, `account_auth(account, password, auto_create, display_name)`, `account_remove(account)`.
- **`sqlite_store.gd`**: `PAGE_SIZE`, `MAGIC`, `MASTER_COLUMNS`; `write_file(path, schema, tables)`, `read_file(path, schema)` (devuelve `{"ok", "tables"}`); funciones internas de cabecera, varints, registros, páginas hoja/interior y recorrido b-tree.
- **`quests.gd`**: `states`, `status(id)`, `kills(id)`, `need(id)`, `is_ready(id)`, `can_accept(id)`, `accept(id)`, `add_kill(kind)`, `turn_in(id)`, `export_state()`, `apply_state(state)`.
- **`npc_window.gd`**: `open(id)`, `show_node(npc_id, node)`, `close()`, `option_rect(i)`, `on_press(pos)`, campos `npc_id`, `npc_name`, `npc_title`, `body`, `options`, `hover_pos`.
- **`shop_window.gd`**: `open(npc_id, shop_id)`, `close()`, `is_open()`, `shop_def()`, `stock_items()`, `sell_items()`, `sell_page_count()`, `hovered_item_id()`, `on_press(pos)`, `buy_row_rect(i)`, `sell_row_rect(i)`, `sell_prev_rect()`, `sell_next_rect()`, `close_rect()`, campo `sell_page`.
- **`town.gd`**: `npcs_named` (id → `{id, node, sprite, label, pos, def}`), `build_named_npcs()`; charcos de lluvia: `puddle` (0..1), `puddle_shapes` (46 formas deterministas), `puddle_pts`, `puddle_at(x, z, y)`, `place_puddles(root, floor_index, count)`; embarcadero: `DOCK_RECT`, `DOCK_Y` (0,275), `on_dock(x, z)`; `blocked(x, z)` deja libre la franja de tablones (el resto del estanque sigue bloqueado) y `place_puddles` no pone charcos sobre ella.
- **`game_data.gd`**: `npcs()`, `npc(id)`, `quests()`, `quest(id)`, `shops()`, `shop(id)`, `progression()`, `progression_value(key, fallback)`, `max_level()`, `xp_to_next(level)`, `creature_xp(kind)`, `fx()`.
- **`levelup_window.gd`**: `show_level(level, levels)`, `close()`, `on_press(pos)`, `panel_rect()`, `continue_rect()`, campos `level`, `levels`, `visible`.
- **`loot_window.gd`**: `open(id)`, `close()`, `is_open()`, `get_bag()`, `loot_value(items)`, `takeable_count(items)`, `on_press(pos)`, `on_release(pos)`, rectángulos públicos `loot_slot_rect(i)`, `bag_cell_rect(i)`, `take_all_rect()`, `close_rect()`.
- **`sfx.gd`**: `Sfx.new()`, `play(nombre, volume_db = 0.0, pitch_var = 0.06, min_gap = 0.035, pitch_scale = 1.0)`, `play_ui(...)` (misma firma), `has(nombre)`, `stream(nombre)`, `muted`, `last_played_name`, `last_was_ui`, `play_calls`; pool de 10 `AudioStreamPlayer` SFX y 4 UI.
- **`char_window.gd`**: `open(tab)`, `close()`, `tab` (`"equipo"`, `"aspecto"`), `on_press`, `on_release`, `slot_at`, `bag_index_at`, `preview_layers`.
- **`hud.gd`**: campos `combat`, `title`, `env_title`, `env_lines`, `look_lines`, `controls`, `debug_line`, `near_hint`; `draw_hint(W, H)`.
- **`fx_sheet.gd`**: `FxSheet.new()`, `load_json(json_path)`, `valid`, `path`, `image_path`, `texture`, `frames` (`[{rect, duration}]`), `durations`, `starts`, `frame_count`, `columns`, `rows`, `frame_size`, `pivot`, `fps`, `loop`, `total_duration`, `frame_rect(i)`, `frame_duration(i)`, `frame_index_at(t)`.
- **`fx_manager.gd`** (autoload `FxManager`): `config`, `sheets`, `missing`, `MAX_POOL` (48), `MAX_ACTIVE` (96), `created3d`, `created2d`; `play_at(effect_id, world_pos, opts = {})`, `play_on(effect_id, target, opts = {})`, `play_screen(effect_id, screen_pos, opts = {})`, `stop(handle)`, `stop_all(effect_id = "")`, `clear()`, `sheet_for(effect_id)`, `playback_duration(effect_id)`, `active_count()`, `active_ids()`, `stats()`, `reload()`; raíces `WorldFx` y `ScreenFx` (`CanvasLayer` 30).
- **Efectos pixelfx (`preview.gd`, `login_ui.gd`)**: `spawn_hit_fx(pos, target_h, killed)`, `spawn_poof_fx(pos, target_h)`, `_on_creature_dust`, `_start_click_fx`, `_stop_click_fx`, `_setup_lantern_fx`, `fx_list`, `click_fx`, `poof_frames`; `INTRO_FX_IDS`, `INTRO_FX_Y` (532), `INTRO_FX_STEP` (80), `intro_fx`, `intro_fx_pos(i)`, `_start_intro_fx()`, `_stop_intro_fx()`.

- **`footsteps.gd`**: `default_surface`, `surface_defs`, `zones`, `zones_raw`, `step_bus`, `max_distance`, `pitch_variation`, `volume_variation_db`, `run_boost_db`, `min_gap`, `step_frames`, `banks`, `heavy_items`, `wet_threshold`, `puddle_threshold`; `setup(cfg)`, `reload()`, `clear_cache()`, `surface_at(x, z)`, `surface_at_pos(pos)`, `zone_at(x, z)`, `surface_at_weather(x, z, wet)`, `support_frames(anim)`, `step_volume_db(sid, running)`, `bank_volume_db(bank_key, running)`, `pick_step_sample(sid, avoid_index)`, `pick_bank_sample(bank_key, avoid_index)`, `is_wet(rain, storm)`, `mount_beats()`, `mount_beat_gap()`, `heavy_min_gap()`, `is_heavy_gear(equipped)`.
- **`footstep_audio.gd`**: `players_3d` (8), `local_played`, `remote_played`, `wet_played`, `puddle_played`, `hoof_played`, `jingle_played`, `last_local_sample/surface/wet/puddle/running/mounted/heavy`, `last_wet_sample`, `last_puddle_sample`, `last_hoof_sample`, `last_jingle_sample`, `last_remote_sample/surface/volume_db/running/wet/puddle/mounted/pos/heavy`, `remote_jingle_played`, `last_remote_jingle_sample`; `setup(sfx, footsteps)`, `reset_local()`, `play_local(surface_id, running, wet, in_puddle, mounted, heavy)`, `play_remote(surface_id, running, pos, avoid_index, wet, in_puddle, mounted, last_map, heavy)`.
- **`sfx_cues.gd`**: `cues`, `weapons`, `impacts`, `creature_kinds`, `warnings`, `missing_final`; `setup(raw)`, `resolve(cue_id)`, `has_cue(cue_id)`, `cue_ids()`, `marker_cues()` (vacío con los WAV finales; queda el respaldo `_marcador`), `missing_cues()`, `weapon_attack_cue(weapon_id)`, `weapon_impact_cue(weapon_id)`, `creature_growl_cue(kind)`, `play(sfx, cue_id, volume_add, pitch_add)`.
- **`preview.gd` (pasos y efectos, Fases A–E)**: `footsteps`, `footstep_audio`, `sfx_cues`, `audio_listener`, `local_step_state`, `last_bell_day`, `local_attack_weapon`, `amber_growl_t`; `surface_at(x, z)`, `toggle_surface_debug(force)`, `_footstep_emit_local(running)`, `_footsteps_observe_local(delta)`, `_footsteps_observe_remote(r, delta)`, `_weather_wet()`, `_in_puddle_at(pos)`, `_local_mounted()`, `_local_heavy_gear()`, `_remote_heavy_gear(pid)`, `upsert_remote(..., heavy)`, `s2c_state(..., heavy)`, `cue_play(cue_id, volume_add)`, `_impact_cue_for(attacker_pid)`, `_bell_tick()`, `save_now(announce)`. `Sfx` y `life` reciben `sfx_cues`.

---

## 18. Sonido (`game/sfx.gd`)

- `Sfx` es un nodo con un pool de 10 `AudioStreamPlayer` en el bus `SFX` y 4 en el bus `UI` que `preview.gd` crea en `_ready` (`sfx`) y enlaza en `life.sfx`. Carga los WAV de `assets/sfx/<nombre>.wav` de forma perezosa y los guarda en caché (87 archivos: 13 efectos base, 3 de interfaz, 45 de pasos, 24 efectos propios del personaje y 2 de prueba de audio).
- `play(nombre, volume_db = 0.0, pitch_var = 0.06, min_gap = 0.035, pitch_scale = 1.0)` y `play_ui(...)` (misma firma, bus `UI`): ignoran nombres desconocidos y sonidos silenciados (`muted`), evitan repetir el mismo sonido antes de `min_gap` s y usan el siguiente reproductor libre del pool con tono `pitch_scale ± pitch_var` y volumen `volume_db`. Registran `last_played_name`, `last_was_ui` y `play_calls`.
- Dónde suena cada efecto:

| Sonido | Cuándo | Volumen |
|---|---|---|
| `swing` | `do_attack` del jugador (local o cliente) | −3 dB |
| `hit` | Impacto del jugador en `_after_hit` / `s2c_hit` | −1 dB |
| `creature_hurt` | Golpe no letal del jugador a una criatura | −3 dB |
| `creature_death` | Golpe letal del jugador a una criatura | −3 dB |
| `creature_attack` | Criatura entra en `ATTACK` (anfitrión o cliente) | −4 dB |
| `player_hurt` | El jugador local recibe daño no letal | −2 dB |
| `player_death` | Inicio de `DYING` (local o cliente) | −2 dB |
| `respawn` | El jugador local vuelve a `ALIVE` | −2 dB |
| `loot_open` | Se abre la ventana de botín, el diálogo con un NPC o la tienda | −4 dB |
| `pickup` | Se recoge un objeto (local o cliente), se acepta una misión o se sube de nivel | −2 dB (misión: −3 dB) |
| `aureus` | Se recogen Aureus (local, cliente o `s2c_wallet` con subida), se compra o se vende | −2 a −4 dB |
| `take_all` | TOMAR TODO recoge algo, se entrega una misión o se sube de nivel | −2 a −3 dB |
| `error` | Acción inválida: sin botín cerca, demasiado lejos, protegido, mochila llena, denegado en red, sin saldo o misión no completada | −4 a −5 dB |

- Todos los sonidos son locales (cada proceso reproduce los suyos); no viajan por la red.
- **Catálogo de cues y pasos**: `game/sfx_cues.gd` + `data.json → sfx` definen 26 cues (2 reutilizan recursos base y 24 usan WAV propios `<cue>.wav`), con `cue_play`/`sfx_cues.play`; ataque, impacto, equipar, guardar, monedas, ventanas, campanario, gruñidos y Ámbar se describen en la sección 9 quaterdecies. Los pasos por superficie, clima, charco, montura y equipo pesado tienen su propio reproductor (`game/footstep_audio.gd`, 2D local y 3D remoto) y su oyente 3D en el jugador (`audio_listener`). La tarima del embarcadero es pisable en la franja de tablones (`town.on_dock`, `DOCK_Y` 0,275). El tintineo de equipo pesado suena en local y en remoto (marca `heavy` en `s2c_state`).
- **Música, ambiente y motivos**: ver la sección 9 terdecies (`game/audio_manager.gd`, `game/data.json → audio`, `game/audio/`). Los efectos de UI (`Sfx.play_ui`) usan el bus `UI`, hijo de `SFX`, para seguir el volumen de efectos.
